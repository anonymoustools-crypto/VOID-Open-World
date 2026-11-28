extends CharacterBody3D

const DRIVE_SPEED := 17.0
const REVERSE_SPEED := 7.0
const ACCELERATION := 22.0
const TURN_SPEED := 1.8
var driver: CharacterBody3D
var car_mesh_root: Node3D

func _ready() -> void:
	add_to_group("driveable_cars")
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.1, 1.25, 4.0)
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.75
	add_child(collision)
	_build_car()

func _process(_delta: float) -> void:
	if is_instance_valid(driver):
		driver.global_position = global_position

func try_enter(player: CharacterBody3D) -> bool:
	if is_instance_valid(driver):
		return false
	if global_position.distance_to(player.global_position) > 4.0:
		return false
	driver = player
	player.call("enter_vehicle", self)
	return true

func drive(delta: float) -> void:
	if not is_instance_valid(driver):
		return
	var throttle := Input.get_action_strength("move_forward") - Input.get_action_strength("move_back")
	var steering := Input.get_action_strength("move_right") - Input.get_action_strength("move_left")
	var target_speed := throttle * (REVERSE_SPEED if throttle < 0.0 else DRIVE_SPEED)
	var forward := -global_transform.basis.z
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var desired := forward * target_speed
	velocity.x = move_toward(velocity.x, desired.x, ACCELERATION * delta)
	velocity.z = move_toward(velocity.z, desired.z, ACCELERATION * delta)
	if horizontal_speed > 0.8:
		rotation.y -= steering * TURN_SPEED * delta * sign(throttle if abs(throttle) > 0.1 else 1.0)
	velocity.y = -0.5
	move_and_slide()

func exit_driver() -> void:
	if not is_instance_valid(driver):
		return
	var old_driver := driver
	driver = null
	old_driver.call("exit_vehicle", self)

func _build_car() -> void:
	car_mesh_root = Node3D.new()
	add_child(car_mesh_root)
	_add_box(Vector3(0.0, 0.72, 0.0), Vector3(2.0, 0.65, 3.8), Color(0.12, 0.24, 0.42))
	_add_box(Vector3(0.0, 1.28, -0.18), Vector3(1.55, 0.62, 1.85), Color(0.25, 0.42, 0.55))
	for x in [-1.02, 1.02]:
		for z in [-1.25, 1.25]:
			var wheel := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.34
			mesh.bottom_radius = 0.34
			mesh.height = 0.22
			wheel.mesh = mesh
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(x, 0.38, z)
			var material := StandardMaterial3D.new()
			material.albedo_color = Color(0.025, 0.025, 0.03)
			wheel.material_override = material
			car_mesh_root.add_child(wheel)

func _add_box(pos: Vector3, size: Vector3, color: Color) -> void:
	var item := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	item.mesh = mesh
	item.position = pos
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	item.material_override = material
	car_mesh_root.add_child(item)
