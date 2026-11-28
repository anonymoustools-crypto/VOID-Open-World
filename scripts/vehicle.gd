extends Node3D

@export var route_speed := 5.0
@export var lane_offset := -3.0
@export var vertical_route := false
@export var start_offset := -60.0
var travel := 0.0

func _ready() -> void:
	add_to_group("optional_world_fx")
	travel = start_offset
	_build_vehicle()
	_update_position()

func _process(delta: float) -> void:
	travel += route_speed * delta
	if travel > 200.0:
		travel = -200.0
	_update_position()

func _update_position() -> void:
	if vertical_route:
		position = Vector3(lane_offset, 0.0, travel)
		rotation.y = PI if route_speed >= 0.0 else 0.0
	else:
		position = Vector3(travel, 0.0, lane_offset)
		rotation.y = -PI * 0.5 if route_speed >= 0.0 else PI * 0.5

func _build_vehicle() -> void:
	var body := MeshInstance3D.new()
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(2.0, 0.72, 3.8)
	body.mesh = body_mesh
	body.position.y = 0.72
	body.material_override = _mat(Color(0.12, 0.2, 0.32))
	add_child(body)
	var cabin := MeshInstance3D.new()
	var cabin_mesh := BoxMesh.new()
	cabin_mesh.size = Vector3(1.55, 0.72, 1.8)
	cabin.mesh = cabin_mesh
	cabin.position = Vector3(0.0, 1.38, -0.15)
	cabin.material_override = _mat(Color(0.25, 0.42, 0.55))
	add_child(cabin)
	for x in [-0.92, 0.92]:
		for z in [-1.2, 1.2]:
			var wheel := MeshInstance3D.new()
			var wheel_mesh := CylinderMesh.new()
			wheel_mesh.top_radius = 0.34
			wheel_mesh.bottom_radius = 0.34
			wheel_mesh.height = 0.2
			wheel.mesh = wheel_mesh
			wheel.rotation.z = PI * 0.5
			wheel.position = Vector3(x, 0.38, z)
			wheel.material_override = _mat(Color(0.025, 0.025, 0.03))
			add_child(wheel)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.7
	return material
