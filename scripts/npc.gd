extends CharacterBody3D

const SPEED := 1.5
const GRAVITY := 18.0
var direction := Vector3.ZERO
var change_timer := 0.0

func _ready() -> void:
	add_to_group("optional_world_fx")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.32
	shape.height = 1.7
	var collision := CollisionShape3D.new()
	collision.shape = shape
	collision.position.y = 0.85
	add_child(collision)
	_make_part(Vector3(0, 1.05, 0), Vector3(0.48, 0.7, 0.3), Color(0.15, 0.32, 0.55))
	_make_part(Vector3(0, 1.62, 0), Vector3(0.32, 0.34, 0.32), Color(0.68, 0.48, 0.34))
	_pick_direction()

func _physics_process(delta: float) -> void:
	change_timer -= delta
	if change_timer <= 0.0:
		_pick_direction()
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	velocity.x = direction.x * SPEED
	velocity.z = direction.z * SPEED
	if direction.length() > 0.1:
		rotation.y = atan2(direction.x, direction.z)
	move_and_slide()
	if get_slide_collision_count() > 0:
		_pick_direction()
	if abs(global_position.x) > 235.0 or abs(global_position.z) > 235.0:
		direction = Vector3(-global_position.x, 0.0, -global_position.z).normalized()
		change_timer = 1.0

func _pick_direction() -> void:
	var angle := randf_range(0.0, TAU)
	direction = Vector3(cos(angle), 0.0, sin(angle))
	change_timer = randf_range(2.0, 5.0)

func _make_part(pos: Vector3, size: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	var mesh := CapsuleMesh.new()
	mesh.radius = size.x * 0.5
	mesh.height = size.y
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	mesh_instance.material_override = material
	mesh_instance.position = pos
	add_child(mesh_instance)
