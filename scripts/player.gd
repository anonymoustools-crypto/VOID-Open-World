extends CharacterBody3D

const MOVE_SPEED := 5.0
const RUN_SPEED := 8.0
const JUMP_VELOCITY := 5.2
const GRAVITY := 18.0

var camera_pivot: Node3D
var visual_root: Node3D

func _ready() -> void:
	_setup_input_map()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = 0.9
	add_child(collision)
	_build_human_visual()
	_build_camera()
	_build_touch_controls()

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = JUMP_VELOCITY

	var input_vector := Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward")
	).normalized()

	var basis := camera_pivot.global_transform.basis
	var forward := -basis.z
	var right := basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	var direction := (right * input_vector.x + forward * input_vector.y).normalized()

	var speed := RUN_SPEED if Input.is_action_pressed("sprint") else MOVE_SPEED
	if direction.length() > 0.05:
		velocity.x = direction.x * speed
		velocity.z = direction.z * speed
		visual_root.rotation.y = atan2(direction.x, direction.z)
	else:
		velocity.x = move_toward(velocity.x, 0.0, MOVE_SPEED * 5.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, MOVE_SPEED * 5.0 * delta)
	move_and_slide()

func _setup_input_map() -> void:
	var bindings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT],
		"jump": [KEY_SPACE]
	}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for keycode in bindings[action]:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			InputMap.action_add_event(action, event)

func _build_human_visual() -> void:
	visual_root = Node3D.new()
	add_child(visual_root)
	var skin := _mat(Color(0.72, 0.49, 0.34))
	var shirt := _mat(Color(0.12, 0.18, 0.25))
	var pants := _mat(Color(0.10, 0.12, 0.16))
	var shoes := _mat(Color(0.035, 0.04, 0.05))
	_add_capsule(Vector3(0.0, 1.18, 0.0), 0.31, 0.72, shirt)
	_add_sphere(Vector3(0.0, 1.78, 0.0), Vector3(0.22, 0.25, 0.22), skin)
	_add_capsule(Vector3(-0.19, 0.58, 0.0), 0.13, 0.66, pants)
	_add_capsule(Vector3(0.19, 0.58, 0.0), 0.13, 0.66, pants)
	_add_box(Vector3(-0.19, 0.13, 0.08), Vector3(0.24, 0.13, 0.42), shoes)
	_add_box(Vector3(0.19, 0.13, 0.08), Vector3(0.24, 0.13, 0.42), shoes)
	_add_capsule(Vector3(-0.39, 1.2, 0.0), 0.105, 0.62, shirt)
	_add_capsule(Vector3(0.39, 1.2, 0.0), 0.105, 0.62, shirt)
	_add_sphere(Vector3(-0.39, 0.86, 0.0), Vector3(0.11, 0.12, 0.11), skin)
	_add_sphere(Vector3(0.39, 0.86, 0.0), Vector3(0.11, 0.12, 0.11), skin)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0.0, 1.55, 0.0)
	add_child(camera_pivot)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 2.2, 5.8)
	camera.rotation_degrees.x = -12.0
	camera.current = true
	camera_pivot.add_child(camera)

func _build_touch_controls() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_add_button(layer, "▲", "move_forward", Vector2(94, -174), false)
	_add_button(layer, "▼", "move_back", Vector2(94, -62), false)
	_add_button(layer, "◀", "move_left", Vector2(36, -118), false)
	_add_button(layer, "▶", "move_right", Vector2(152, -118), false)
	_add_button(layer, "RUN", "sprint", Vector2(-170, -118), true)
	_add_button(layer, "JUMP", "jump", Vector2(-78, -118), true)

func _add_button(layer: CanvasLayer, label: String, action: String, offset: Vector2, right_side: bool) -> void:
	var button := Button.new()
	button.text = label
	button.custom_minimum_size = Vector2(54, 54)
	button.add_theme_font_size_override("font_size", 18)
	button.modulate = Color(1.0, 1.0, 1.0, 0.82)
	button.anchor_left = 1.0 if right_side else 0.0
	button.anchor_right = button.anchor_left
	button.anchor_top = 1.0
	button.anchor_bottom = 1.0
	button.position = offset
	button.button_down.connect(func(): Input.action_press(action))
	button.button_up.connect(func(): Input.action_release(action))
	layer.add_child(button)

func _add_capsule(pos: Vector3, radius: float, height: float, material: Material) -> void:
	var item := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	item.mesh = mesh
	item.material_override = material
	item.position = pos
	visual_root.add_child(item)

func _add_sphere(pos: Vector3, scale_value: Vector3, material: Material) -> void:
	var item := MeshInstance3D.new()
	item.mesh = SphereMesh.new()
	item.scale = scale_value
	item.material_override = material
	item.position = pos
	visual_root.add_child(item)

func _add_box(pos: Vector3, size_value: Vector3, material: Material) -> void:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size_value
	item.mesh = mesh
	item.material_override = material
	item.position = pos
	visual_root.add_child(item)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	return material
