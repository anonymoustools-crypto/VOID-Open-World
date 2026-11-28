extends CharacterBody3D

const MOVE_SPEED := 5.0
const RUN_SPEED := 8.0
const JUMP_VELOCITY := 5.2
const GRAVITY := 18.0
var health := 100.0
var body_collision: CollisionShape3D
var current_vehicle: Node3D
var interact_button: Button

var camera_pivot: Node3D
var visual_root: Node3D
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var left_leg_pivot: Node3D
var right_leg_pivot: Node3D
var animation_clock := 0.0
var camera_yaw := 0.0
var camera_pitch := -0.18
var touch_look_id := -1
var jump_anim := 0.0

func _ready() -> void:
	_setup_input_map()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	body_collision = CollisionShape3D.new()
	body_collision.shape = capsule
	body_collision.position.y = 0.9
	add_child(body_collision)
	_build_human_visual()
	_build_camera()
	_build_touch_controls()

func _physics_process(delta: float) -> void:
	animation_clock += delta
	if interact_button != null:
		interact_button.text = "EXIT" if is_instance_valid(current_vehicle) else "ENTER"
	if is_instance_valid(current_vehicle):
		if Input.is_action_just_pressed("interact"):
			current_vehicle.call("exit_driver")
			return
		current_vehicle.call("drive", delta)
		global_position = current_vehicle.global_position
		return
	if Input.is_action_just_pressed("interact"):
		_try_enter_vehicle()
	jump_anim = move_toward(jump_anim, 1.0 if not is_on_floor() else 0.0, delta * 4.0)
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
	_update_character_animation(input_vector.length() > 0.05, speed, delta)


func _try_enter_vehicle() -> void:
	var nearest: Node3D = null
	var nearest_distance := 4.0
	for candidate in get_tree().get_nodes_in_group("driveable_cars"):
		if not is_instance_valid(candidate):
			continue
		var distance := global_position.distance_to(candidate.global_position)
		if distance < nearest_distance:
			nearest = candidate
			nearest_distance = distance
	if nearest != null:
		nearest.call("try_enter", self)

func enter_vehicle(vehicle: Node3D) -> void:
	current_vehicle = vehicle
	visual_root.visible = false
	body_collision.set_deferred("disabled", true)
	camera_pivot.reparent(vehicle, false)
	camera_pivot.position = Vector3(0.0, 2.2, 6.5)
	camera_pivot.rotation = Vector3(-0.12, camera_yaw, 0.0)

func exit_vehicle(vehicle: Node3D) -> void:
	global_position = vehicle.global_position + vehicle.global_transform.basis.x * 2.2 + Vector3.UP * 0.2
	velocity = Vector3.ZERO
	camera_pivot.reparent(self, false)
	camera_pivot.position = Vector3(0.0, 1.55, 0.0)
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0.0)
	body_collision.set_deferred("disabled", false)
	visual_root.visible = true
	current_vehicle = null

func _setup_input_map() -> void:
	var bindings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"sprint": [KEY_SHIFT],
		"jump": [KEY_SPACE],
		"interact": [KEY_E]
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

	# Body and head
	_add_capsule(Vector3(0.0, 1.18, 0.0), 0.31, 0.72, shirt)
	_add_sphere(Vector3(0.0, 1.78, 0.0), Vector3(0.22, 0.25, 0.22), skin)

	# Pivoted arms: pivots let the animation swing the whole limb
	left_arm_pivot = Node3D.new()
	left_arm_pivot.position = Vector3(-0.36, 1.48, 0.0)
	visual_root.add_child(left_arm_pivot)
	_add_limb_capsule(left_arm_pivot, Vector3(0.0, -0.29, 0.0), 0.105, 0.62, shirt)
	_add_limb_sphere(left_arm_pivot, Vector3(0.0, -0.62, 0.0), Vector3(0.11, 0.12, 0.11), skin)

	right_arm_pivot = Node3D.new()
	right_arm_pivot.position = Vector3(0.36, 1.48, 0.0)
	visual_root.add_child(right_arm_pivot)
	_add_limb_capsule(right_arm_pivot, Vector3(0.0, -0.29, 0.0), 0.105, 0.62, shirt)
	_add_limb_sphere(right_arm_pivot, Vector3(0.0, -0.62, 0.0), Vector3(0.11, 0.12, 0.11), skin)

	# Pivoted legs
	left_leg_pivot = Node3D.new()
	left_leg_pivot.position = Vector3(-0.19, 0.88, 0.0)
	visual_root.add_child(left_leg_pivot)
	_add_limb_capsule(left_leg_pivot, Vector3(0.0, -0.30, 0.0), 0.13, 0.66, pants)
	_add_limb_box(left_leg_pivot, Vector3(0.0, -0.70, 0.08), Vector3(0.24, 0.13, 0.42), shoes)

	right_leg_pivot = Node3D.new()
	right_leg_pivot.position = Vector3(0.19, 0.88, 0.0)
	visual_root.add_child(right_leg_pivot)
	_add_limb_capsule(right_leg_pivot, Vector3(0.0, -0.30, 0.0), 0.13, 0.66, pants)
	_add_limb_box(right_leg_pivot, Vector3(0.0, -0.70, 0.08), Vector3(0.24, 0.13, 0.42), shoes)

func _update_character_animation(is_moving: bool, speed: float, delta: float) -> void:
	var blend := 1.0 if is_moving and is_on_floor() else 0.0
	var swing_speed := 9.0 if speed >= RUN_SPEED else 6.0
	var swing := sin(animation_clock * swing_speed) * 0.62 * blend
	var arm_swing := swing * 0.8
	if left_leg_pivot != null:
		left_leg_pivot.rotation.x = lerp_angle(left_leg_pivot.rotation.x, swing, delta * 12.0)
		right_leg_pivot.rotation.x = lerp_angle(right_leg_pivot.rotation.x, -swing, delta * 12.0)
		left_arm_pivot.rotation.x = lerp_angle(left_arm_pivot.rotation.x, -arm_swing, delta * 12.0)
		right_arm_pivot.rotation.x = lerp_angle(right_arm_pivot.rotation.x, arm_swing, delta * 12.0)
		var jump_pose := -0.45 * jump_anim
		left_leg_pivot.rotation.x = lerp_angle(left_leg_pivot.rotation.x, swing + jump_pose, delta * 10.0)
		right_leg_pivot.rotation.x = lerp_angle(right_leg_pivot.rotation.x, -swing + jump_pose, delta * 10.0)
		left_arm_pivot.rotation.x = lerp_angle(left_arm_pivot.rotation.x, -arm_swing - jump_anim * 0.9, delta * 10.0)
		right_arm_pivot.rotation.x = lerp_angle(right_arm_pivot.rotation.x, arm_swing - jump_anim * 0.9, delta * 10.0)
		if not is_moving:
			visual_root.position.y = lerp(visual_root.position.y, 0.0, delta * 10.0)
		else:
			visual_root.position.y = lerp(visual_root.position.y, abs(sin(animation_clock * swing_speed * 2.0)) * 0.045, delta * 10.0)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.position = Vector3(0.0, 1.55, 0.0)
	add_child(camera_pivot)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 0.0, 5.8)
	camera.rotation_degrees.x = 0.0
	camera.current = true
	camera_pivot.add_child(camera)
	camera_pivot.rotation.y = camera_yaw
	camera.rotation.x = camera_pitch

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and event.position.x > get_viewport().get_visible_rect().size.x * 0.38:
			touch_look_id = event.index
		elif not event.pressed and event.index == touch_look_id:
			touch_look_id = -1
	elif event is InputEventScreenDrag and event.index == touch_look_id:
		camera_yaw -= event.relative.x * 0.005
		camera_pitch = clamp(camera_pitch - event.relative.y * 0.003, -0.75, 0.25)
		camera_pivot.rotation.y = camera_yaw
		if camera_pivot.get_child_count() > 0:
			camera_pivot.get_child(0).rotation.x = camera_pitch

func _build_touch_controls() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_add_button(layer, "▲", "move_forward", Vector2(94, -174), false)
	_add_button(layer, "▼", "move_back", Vector2(94, -62), false)
	_add_button(layer, "◀", "move_left", Vector2(36, -118), false)
	_add_button(layer, "▶", "move_right", Vector2(152, -118), false)
	_add_button(layer, "RUN", "sprint", Vector2(-170, -118), true)
	_add_button(layer, "JUMP", "jump", Vector2(-78, -118), true)
	interact_button = _add_button(layer, "ENTER", "interact", Vector2(-78, -190), true)

func _add_button(layer: CanvasLayer, label: String, action: String, offset: Vector2, right_side: bool) -> Button:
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
	return button


func _add_limb_capsule(parent: Node3D, pos: Vector3, radius: float, height: float, material: Material) -> void:
	var item := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	item.mesh = mesh
	item.material_override = material
	item.position = pos
	parent.add_child(item)

func _add_limb_sphere(parent: Node3D, pos: Vector3, scale_value: Vector3, material: Material) -> void:
	var item := MeshInstance3D.new()
	item.mesh = SphereMesh.new()
	item.scale = scale_value
	item.material_override = material
	item.position = pos
	parent.add_child(item)

func _add_limb_box(parent: Node3D, pos: Vector3, size_value: Vector3, material: Material) -> void:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size_value
	item.mesh = mesh
	item.material_override = material
	item.position = pos
	parent.add_child(item)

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
