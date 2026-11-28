extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const NPC_SCRIPT = preload("res://scripts/npc.gd")
const VEHICLE_SCRIPT = preload("res://scripts/vehicle.gd")
const MISSION_SCRIPT = preload("res://scripts/mission_manager.gd")

func _ready() -> void:
	_build_environment()
	_build_city()
	_spawn_player()
	_spawn_npcs()
	_spawn_traffic()
	_spawn_mission()

func _build_environment() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	add_child(sun)

	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.sky.sky_material = ProceduralSkyMaterial.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.62, 0.68, 0.78)
	environment.ambient_light_energy = 0.65
	world.environment = environment
	add_child(world)

	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(180.0, 180.0)
	ground.mesh = ground_mesh
	ground.material_override = _mat(Color(0.24, 0.34, 0.27))
	ground.position.y = -0.12
	add_child(ground)

	var floor_body := StaticBody3D.new()
	floor_body.position.y = -0.2
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(180.0, 0.2, 180.0)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	add_child(floor_body)

func _build_city() -> void:
	var road_mat := _mat(Color(0.075, 0.085, 0.10))
	var road := MeshInstance3D.new()
	var road_mesh := BoxMesh.new()
	road_mesh.size = Vector3(180.0, 0.08, 13.0)
	road.mesh = road_mesh
	road.material_override = road_mat
	road.position.y = -0.02
	add_child(road)

	var cross_road := MeshInstance3D.new()
	var cross_mesh := BoxMesh.new()
	cross_mesh.size = Vector3(13.0, 0.085, 180.0)
	cross_road.mesh = cross_mesh
	cross_road.material_override = road_mat
	cross_road.position.y = -0.015
	add_child(cross_road)

	var colors: Array[Color] = [
		Color(0.48, 0.53, 0.59),
		Color(0.62, 0.54, 0.43),
		Color(0.38, 0.46, 0.52),
		Color(0.66, 0.65, 0.59),
		Color(0.42, 0.49, 0.43)
	]
	for x in range(-3, 4):
		for z in range(-3, 4):
			if abs(x) <= 1 and abs(z) <= 1:
				continue
			var height := 5.0 + float(abs(x * 3 + z * 5) % 5) * 2.0
			var building_body := StaticBody3D.new()
			building_body.position = Vector3(float(x) * 18.0, height * 0.5, float(z) * 18.0)
			var building := MeshInstance3D.new()
			var building_mesh := BoxMesh.new()
			building_mesh.size = Vector3(8.0, height, 8.0)
			building.mesh = building_mesh
			building.material_override = _mat(colors[abs(x + z) % colors.size()])
			building_body.add_child(building)
			var building_collision := CollisionShape3D.new()
			var building_shape := BoxShape3D.new()
			building_shape.size = Vector3(8.0, height, 8.0)
			building_collision.shape = building_shape
			building_body.add_child(building_collision)
			add_child(building_body)

func _spawn_player() -> void:
	var player := CharacterBody3D.new()
	player.set_script(PLAYER_SCRIPT)
	player.name = "Player"
	player.position = Vector3(0.0, 1.0, 9.0)
	add_child(player)

func _mat(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material

func _spawn_npcs() -> void:
	var positions := [
		Vector3(10.0, 0.0, 8.0),
		Vector3(-10.0, 0.0, -8.0),
		Vector3(22.0, 0.0, 12.0),
		Vector3(-22.0, 0.0, -12.0),
		Vector3(8.0, 0.0, -24.0)
	]
	for i in range(positions.size()):
		var npc := CharacterBody3D.new()
		npc.set_script(NPC_SCRIPT)
		npc.name = "Pedestrian_%02d" % i
		npc.position = positions[i]
		add_child(npc)

func _spawn_traffic() -> void:
	for i in range(4):
		var vehicle := Node3D.new()
		vehicle.set_script(VEHICLE_SCRIPT)
		vehicle.name = "TrafficVehicle_%02d" % i
		vehicle.set("vertical_route", i >= 2)
		vehicle.set("lane_offset", -3.0 if i % 2 == 0 else 3.0)
		vehicle.set("start_offset", -55.0 + float(i % 2) * 55.0)
		add_child(vehicle)

func _spawn_mission() -> void:
	var manager := Node.new()
	manager.set_script(MISSION_SCRIPT)
	manager.name = "MissionManager"
	add_child(manager)
	manager.set_player(get_node("Player"))
