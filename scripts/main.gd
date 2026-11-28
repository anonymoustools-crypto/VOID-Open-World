extends Node3D

const PLAYER_SCRIPT = preload("res://scripts/player.gd")
const NPC_SCRIPT = preload("res://scripts/npc.gd")
const VEHICLE_SCRIPT = preload("res://scripts/vehicle.gd")
const DRIVEABLE_CAR_SCRIPT = preload("res://scripts/driveable_car.gd")
const MISSION_SCRIPT = preload("res://scripts/mission_manager.gd")
const GAME_UI_SCRIPT = preload("res://scripts/game_ui.gd")

var sun_light: DirectionalLight3D
var environment_resource: Environment
var sky_material: ProceduralSkyMaterial
var day_clock := PI * 0.5

func _process(delta: float) -> void:
	day_clock = fmod(day_clock + delta * 0.01, TAU)
	var daylight := 0.5 + 0.5 * sin(day_clock)
	if sun_light != null:
		sun_light.rotation_degrees.x = -35.0 - daylight * 35.0
		sun_light.light_energy = 0.08 + daylight * 0.92
	if environment_resource != null:
		environment_resource.ambient_light_energy = 0.2 + daylight * 0.6
	if sky_material != null:
		sky_material.sky_top_color = Color(0.025, 0.045, 0.12).lerp(Color(0.15, 0.38, 0.68), daylight)
		sky_material.sky_horizon_color = Color(0.08, 0.10, 0.16).lerp(Color(0.70, 0.80, 0.90), daylight)

func _ready() -> void:
	_build_environment()
	_build_world_bounds()
	_build_city()
	_build_landmarks()
	_build_street_lights()
	_spawn_player()
	_spawn_npcs()
	_spawn_traffic()
	_spawn_driveable_cars()
	_spawn_mission()
	_spawn_game_ui()

func _build_environment() -> void:
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun_light.light_energy = 1.0
	sun_light.shadow_enabled = false
	add_child(sun_light)

	var world := WorldEnvironment.new()
	environment_resource = Environment.new()
	environment_resource.background_mode = Environment.BG_SKY
	sky_material = ProceduralSkyMaterial.new()
	environment_resource.sky = Sky.new()
	environment_resource.sky.sky_material = sky_material
	environment_resource.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment_resource.ambient_light_color = Color(0.58, 0.65, 0.72)
	environment_resource.ambient_light_energy = 0.8
	world.environment = environment_resource
	add_child(world)

	var ground := MeshInstance3D.new()
	var ground_mesh := PlaneMesh.new()
	ground_mesh.size = Vector2(520.0, 520.0)
	ground.mesh = ground_mesh
	ground.material_override = _mat(Color(0.28, 0.38, 0.27))
	ground.position = Vector3(0.0, -0.12, 0.0)
	add_child(ground)

	var floor_body := StaticBody3D.new()
	floor_body.position.y = -0.2
	var floor_collision := CollisionShape3D.new()
	var floor_shape := BoxShape3D.new()
	floor_shape.size = Vector3(520.0, 0.2, 520.0)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)
	add_child(floor_body)

	# Ocean and sandy coastline on the east edge of the map.
	var ocean := MeshInstance3D.new()
	var ocean_mesh := PlaneMesh.new()
	ocean_mesh.size = Vector2(110.0, 520.0)
	ocean.mesh = ocean_mesh
	ocean.position = Vector3(260.0, -0.05, 0.0)
	ocean.material_override = _mat(Color(0.10, 0.34, 0.48))
	add_child(ocean)

	var beach := MeshInstance3D.new()
	var beach_mesh := BoxMesh.new()
	beach_mesh.size = Vector3(18.0, 0.12, 520.0)
	beach.mesh = beach_mesh
	beach.position = Vector3(202.0, -0.02, 0.0)
	beach.material_override = _mat(Color(0.72, 0.63, 0.43))
	add_child(beach)

func _build_city() -> void:
	var road_material := _mat(Color(0.075, 0.085, 0.095))
	var sidewalk_material := _mat(Color(0.48, 0.48, 0.44))
	# Wide avenues form a simple grid across the city.
	for lane in range(-4, 5):
		var road_position := float(lane) * 48.0
		_add_road(Vector3(road_position, -0.025, 0.0), Vector3(11.0, 0.08, 420.0), road_material)
		_add_road(Vector3(0.0, -0.02, road_position), Vector3(420.0, 0.08, 11.0), road_material)
		_add_road(Vector3(road_position + 7.0, 0.005, 0.0), Vector3(2.0, 0.06, 420.0), sidewalk_material)
		_add_road(Vector3(0.0, 0.005, road_position + 7.0), Vector3(420.0, 0.06, 2.0), sidewalk_material)

	var building_colors: Array[Color] = [
		Color(0.48, 0.53, 0.59), Color(0.62, 0.54, 0.43),
		Color(0.38, 0.46, 0.52), Color(0.66, 0.65, 0.59),
		Color(0.42, 0.49, 0.43), Color(0.56, 0.48, 0.43)
	]
	# Low-poly downtown blocks; the center remains open for the starting plaza.
	for x in range(-4, 5):
		for z in range(-4, 5):
			if abs(x) <= 1 and abs(z) <= 1:
				continue
			var base := Vector3(float(x) * 48.0 + 24.0, 0.0, float(z) * 48.0 + 24.0)
			var height := 10.0 + float(abs(x * 7 + z * 11) % 6) * 5.0
			if abs(x) <= 1:
				height *= 1.5
			_add_building(base, Vector3(22.0, height, 22.0), building_colors[abs(x * 3 + z) % building_colors.size()])
			# A smaller second structure makes suburban blocks less repetitive.
			if (x + z) % 2 == 0:
				var second := base + Vector3(-13.0, 0.0, -12.0)
				var second_height := 5.0 + float(abs(x * 5 - z * 3) % 4) * 2.0
				_add_building(second, Vector3(7.0, second_height, 8.0), building_colors[abs(x + z + 2) % building_colors.size()])

	# A small green park in the southern district.
	var park := MeshInstance3D.new()
	var park_mesh := BoxMesh.new()
	park_mesh.size = Vector3(34.0, 0.12, 34.0)
	park.mesh = park_mesh
	park.position = Vector3(-72.0, 0.0, 120.0)
	park.material_override = _mat(Color(0.18, 0.34, 0.19))
	add_child(park)
	for i in range(8):
		var tree := MeshInstance3D.new()
		var trunk_mesh := CylinderMesh.new()
		trunk_mesh.top_radius = 0.25
		trunk_mesh.bottom_radius = 0.35
		trunk_mesh.height = 2.2
		tree.mesh = trunk_mesh
		tree.position = Vector3(-84.0 + float(i % 4) * 8.0, 1.1, 108.0 + float(i / 4) * 12.0)
		tree.material_override = _mat(Color(0.30, 0.20, 0.12))
		add_child(tree)
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 2.0
		crown.mesh = crown_mesh
		crown.position = tree.position + Vector3(0.0, 2.0, 0.0)
		crown.material_override = _mat(Color(0.16, 0.32, 0.17))
		add_child(crown)

	# Distant low-poly hills to frame the western edge.
	for i in range(9):
		var hill := MeshInstance3D.new()
		var hill_mesh := SphereMesh.new()
		hill_mesh.radius = 1.0
		hill.mesh = hill_mesh
		hill.scale = Vector3(22.0 + float(i % 3) * 8.0, 12.0 + float(i % 4) * 4.0, 34.0)
		hill.position = Vector3(-235.0, 4.0, -180.0 + float(i) * 45.0)
		hill.material_override = _mat(Color(0.24, 0.34, 0.25))
		add_child(hill)

func _add_road(pos: Vector3, size: Vector3, material: Material) -> void:
	var road := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	road.mesh = mesh
	road.position = pos
	road.material_override = material
	add_child(road)

func _add_building(pos: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = pos + Vector3(0.0, size.y * 0.5, 0.0)
	var building := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	building.mesh = mesh
	var material := _mat(color)
	building.material_override = material
	body.add_child(building)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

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
		vehicle.set("start_offset", -150.0 + float(i % 2) * 100.0)
		add_child(vehicle)

func _spawn_mission() -> void:
	var manager := Node.new()
	manager.set_script(MISSION_SCRIPT)
	manager.name = "MissionManager"
	add_child(manager)
	manager.call("set_player", get_node("Player"))

func _spawn_game_ui() -> void:
	var game_ui := CanvasLayer.new()
	game_ui.set_script(GAME_UI_SCRIPT)
	game_ui.name = "GameUI"
	add_child(game_ui)
	game_ui.call("set_player", get_node("Player"))

func _build_street_lights() -> void:
	var pole_material := _mat(Color(0.16, 0.17, 0.18))
	var lamp_material := StandardMaterial3D.new()
	lamp_material.albedo_color = Color(1.0, 0.82, 0.48)
	lamp_material.emission_enabled = true
	lamp_material.emission = Color(0.8, 0.55, 0.22)
	for lane in range(-3, 4):
		for side in [-1.0, 1.0]:
			var pole := MeshInstance3D.new()
			var pole_mesh := CylinderMesh.new()
			pole_mesh.top_radius = 0.10
			pole_mesh.bottom_radius = 0.14
			pole_mesh.height = 5.5
			pole.mesh = pole_mesh
			pole.position = Vector3(float(lane) * 48.0 + side * 9.0, 2.75, float(lane) * 24.0)
			pole.material_override = pole_material
			add_child(pole)
			var arm := MeshInstance3D.new()
			var arm_mesh := BoxMesh.new()
			arm_mesh.size = Vector3(1.2, 0.12, 0.12)
			arm.mesh = arm_mesh
			arm.position = pole.position + Vector3(-side * 0.55, 2.55, 0.0)
			arm.material_override = pole_material
			add_child(arm)
			var bulb := MeshInstance3D.new()
			var bulb_mesh := SphereMesh.new()
			bulb_mesh.radius = 0.22
			bulb.mesh = bulb_mesh
			bulb.position = arm.position + Vector3(-side * 0.55, -0.12, 0.0)
			bulb.material_override = lamp_material
			add_child(bulb)

func _spawn_driveable_cars() -> void:
	var car_positions := [
		Vector3(-3.0, 0.0, 8.0),
		Vector3(14.0, 0.0, -8.0),
		Vector3(8.0, 0.0, 14.0)
	]
	for i in range(car_positions.size()):
		var car := CharacterBody3D.new()
		car.set_script(DRIVEABLE_CAR_SCRIPT)
		car.name = "PlayerCar_%02d" % i
		car.position = car_positions[i]
		add_child(car)

func _build_landmarks() -> void:
	# Small low-poly service station in the western district.
	var station := StaticBody3D.new()
	station.position = Vector3(-14.0, 0.0, -14.0)
	var shop := MeshInstance3D.new()
	var shop_mesh := BoxMesh.new()
	shop_mesh.size = Vector3(13.0, 4.0, 9.0)
	shop.mesh = shop_mesh
	shop.position = Vector3(0.0, 2.0, 0.0)
	shop.material_override = _mat(Color(0.68, 0.62, 0.48))
	station.add_child(shop)
	var shop_collision := CollisionShape3D.new()
	var shop_shape := BoxShape3D.new()
	shop_shape.size = shop_mesh.size
	shop_collision.shape = shop_shape
	shop_collision.position = shop.position
	station.add_child(shop_collision)
	add_child(station)

	var canopy := MeshInstance3D.new()
	var canopy_mesh := BoxMesh.new()
	canopy_mesh.size = Vector3(18.0, 0.45, 10.0)
	canopy.mesh = canopy_mesh
	canopy.position = Vector3(-14.0, 4.2, -2.0)
	canopy.material_override = _mat(Color(0.78, 0.16, 0.12))
	add_child(canopy)
	for x in [-21.0, -7.0]:
		for z in [-5.0, 1.0]:
			var support := MeshInstance3D.new()
			var support_mesh := BoxMesh.new()
			support_mesh.size = Vector3(0.35, 4.0, 0.35)
			support.mesh = support_mesh
			support.position = Vector3(x, 2.0, z)
			support.material_override = _mat(Color(0.65, 0.65, 0.62))
			add_child(support)

	# A simple wooden pier reaches from the beach toward the water.
	var pier := MeshInstance3D.new()
	var pier_mesh := BoxMesh.new()
	pier_mesh.size = Vector3(7.0, 0.45, 42.0)
	pier.mesh = pier_mesh
	pier.position = Vector3(218.0, 0.15, 0.0)
	pier.material_override = _mat(Color(0.38, 0.25, 0.14))
	add_child(pier)
	for side in [-1.0, 1.0]:
		for i in range(7):
			var post := MeshInstance3D.new()
			var post_mesh := BoxMesh.new()
			post_mesh.size = Vector3(0.35, 2.0, 0.35)
			post.mesh = post_mesh
			post.position = Vector3(218.0 + side * 3.0, -0.65, -18.0 + float(i) * 6.0)
			post.material_override = _mat(Color(0.30, 0.20, 0.12))
			add_child(post)

func _build_world_bounds() -> void:
	var bounds := [
		[Vector3(-259.0, 5.0, 0.0), Vector3(2.0, 10.0, 520.0)],
		[Vector3(259.0, 5.0, 0.0), Vector3(2.0, 10.0, 520.0)],
		[Vector3(0.0, 5.0, -259.0), Vector3(520.0, 10.0, 2.0)],
		[Vector3(0.0, 5.0, 259.0), Vector3(520.0, 10.0, 2.0)]
	]
	for boundary in bounds:
		var wall := StaticBody3D.new()
		wall.position = boundary[0]
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = boundary[1]
		collision.shape = shape
		wall.add_child(collision)
		add_child(wall)
