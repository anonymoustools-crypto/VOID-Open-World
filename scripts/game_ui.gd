extends CanvasLayer

var player: CharacterBody3D
var status_label: Label
var health_bar: ProgressBar
var pause_panel: PanelContainer
var paused := true
var title_panel: PanelContainer
var in_title := true
var minimap_camera: Camera3D
var objective_dot: ColorRect
var vehicle_prompt: Label
var low_graphics := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()
	_build_minimap()
	_build_title_panel()
	_build_pause_panel()
	get_tree().paused = true
	_load_graphics_setting()

func set_player(value: CharacterBody3D) -> void:
	player = value

func _process(_delta: float) -> void:
	if is_instance_valid(player):
		if minimap_camera != null:
			minimap_camera.global_position = player.global_position + Vector3(0.0, 95.0, 0.0)
		health_bar.value = clampf(float(player.get("health")), 0.0, 100.0)
		status_label.text = "VOID CITY | HP %d | %s%s" % [int(player.get("health")), "DRIVING" if is_instance_valid(player.get("current_vehicle")) else ("PAUSED" if paused else "FREE ROAM"), " | LOW GFX" if low_graphics else ""]
		_update_vehicle_prompt()
		_update_minimap_objective()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()

func _build_hud() -> void:
	health_bar = ProgressBar.new()
	health_bar.position = Vector2(18, 34)
	health_bar.custom_minimum_size = Vector2(190, 12)
	health_bar.min_value = 0.0
	health_bar.max_value = 100.0
	health_bar.value = 100.0
	health_bar.show_percentage = false
	add_child(health_bar)
	status_label = Label.new()
	status_label.position = Vector2(18, 54)
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	add_child(status_label)
	vehicle_prompt = Label.new()
	vehicle_prompt.position = Vector2(18, 82)
	vehicle_prompt.add_theme_font_size_override("font_size", 16)
	vehicle_prompt.add_theme_color_override("font_color", Color(1.0, 0.86, 0.35))
	add_child(vehicle_prompt)
	var pause_button := Button.new()
	pause_button.text = "Ⅱ"
	pause_button.position = Vector2(-76, 18)
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.custom_minimum_size = Vector2(58, 48)
	pause_button.pressed.connect(_toggle_pause)
	add_child(pause_button)




func _update_vehicle_prompt() -> void:
	if is_instance_valid(player.get("current_vehicle")):
		vehicle_prompt.text = "E / EXIT: LEAVE VEHICLE"
		return
	var close_car := false
	for car in get_tree().get_nodes_in_group("driveable_cars"):
		if is_instance_valid(car) and player.global_position.distance_to(car.global_position) < 5.0:
			close_car = true
			break
	vehicle_prompt.text = "E / ENTER: DRIVE" if close_car else ""

func _load_graphics_setting() -> void:
	var config := ConfigFile.new()
	if config.load("user://settings.cfg") == OK:
		low_graphics = bool(config.get_value("graphics", "low_graphics", false))
	_apply_graphics_setting()

func _apply_graphics_setting() -> void:
	for item in get_tree().get_nodes_in_group("optional_world_fx"):
		if is_instance_valid(item):
			for child in item.get_children():
				if child is VisualInstance3D:
					child.visible = not low_graphics
			item.set_process(not low_graphics)
			item.set_physics_process(not low_graphics)

func _toggle_low_graphics() -> void:
	low_graphics = not low_graphics
	var config := ConfigFile.new()
	config.set_value("graphics", "low_graphics", low_graphics)
	config.save("user://settings.cfg")
	for item in get_tree().get_nodes_in_group("optional_world_fx"):
		if is_instance_valid(item):
			for child in item.get_children():
				if child is VisualInstance3D:
					child.visible = not low_graphics
			item.set_process(not low_graphics)
			item.set_physics_process(not low_graphics)
	status_label.text = "LOW GRAPHICS ON" if low_graphics else "NORMAL GRAPHICS ON"

func _build_minimap() -> void:
	var container := SubViewportContainer.new()
	container.anchor_left = 1.0
	container.anchor_right = 1.0
	container.anchor_top = 0.0
	container.anchor_bottom = 0.0
	container.position = Vector2(-202.0, 68.0)
	container.custom_minimum_size = Vector2(180.0, 180.0)
	container.stretch = true
	add_child(container)
	var view := SubViewport.new()
	view.size = Vector2i(180, 180)
	view.transparent_bg = false
	view.world_3d = get_viewport().world_3d
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	container.add_child(view)
	minimap_camera = Camera3D.new()
	minimap_camera.position = Vector3(0.0, 95.0, 0.0)
	minimap_camera.rotation.x = -PI * 0.5
	minimap_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	minimap_camera.size = 115.0
	minimap_camera.far = 250.0
	minimap_camera.current = true
	view.add_child(minimap_camera)
	var player_dot := ColorRect.new()
	player_dot.color = Color(1.0, 0.22, 0.12)
	player_dot.custom_minimum_size = Vector2(9.0, 9.0)
	player_dot.set_anchors_preset(Control.PRESET_CENTER)
	player_dot.position = Vector2(-4.5, -4.5)
	container.add_child(player_dot)
	objective_dot = ColorRect.new()
	objective_dot.color = Color(1.0, 0.82, 0.12)
	objective_dot.custom_minimum_size = Vector2(8.0, 8.0)
	objective_dot.set_anchors_preset(Control.PRESET_CENTER)
	objective_dot.position = Vector2(-4.0, -4.0)
	container.add_child(objective_dot)

func _update_minimap_objective() -> void:
	var mission := get_parent().get_node_or_null("MissionManager")
	if mission == null:
		objective_dot.visible = false
		return
	var step := int(mission.get("current_objective"))
	var targets: Array = mission.get("objectives")
	if step >= targets.size():
		objective_dot.visible = false
		return
	var offset: Vector3 = targets[step] - player.global_position
	var pixels_per_unit := 180.0 / 115.0
	var marker_offset := Vector2(offset.x * pixels_per_unit, -offset.z * pixels_per_unit)
	objective_dot.position = marker_offset - Vector2(4.0, 4.0)
	objective_dot.visible = abs(marker_offset.x) < 90.0 and abs(marker_offset.y) < 90.0

func _build_title_panel() -> void:
	title_panel = PanelContainer.new()
	title_panel.set_anchors_preset(Control.PRESET_CENTER)
	title_panel.position = Vector2(-210, -190)
	title_panel.custom_minimum_size = Vector2(420, 380)
	add_child(title_panel)
	var box := VBoxContainer.new()
	title_panel.add_child(box)
	var title := Label.new()
	title.text = "VOID\nOPEN WORLD"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	box.add_child(title)
	var subtitle := Label.new()
	subtitle.text = "COASTAL CITY • FREE ROAM"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(subtitle)
	var controls := Label.new()
	controls.text = "MOBILE: LEFT PAD MOVE • SWIPE RIGHT TO LOOK\nRUN / JUMP / ENTER BUTTONS\nPC: WASD MOVE • SHIFT RUN • SPACE JUMP • E DRIVE"
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_theme_font_size_override("font_size", 14)
	box.add_child(controls)
	_add_menu_button(box, "START GAME", _start_game)
	_add_menu_button(box, "TOGGLE LOW GRAPHICS", _toggle_low_graphics)
	_add_menu_button(box, "QUIT", _quit_game)

func _start_game() -> void:
	in_title = false
	paused = false
	title_panel.visible = false
	get_tree().paused = false

func _quit_game() -> void:
	get_tree().quit()

func _build_pause_panel() -> void:
	pause_panel = PanelContainer.new()
	pause_panel.set_anchors_preset(Control.PRESET_CENTER)
	pause_panel.position = Vector2(-150, -150)
	pause_panel.custom_minimum_size = Vector2(300, 300)
	add_child(pause_panel)
	var box := VBoxContainer.new()
	pause_panel.add_child(box)
	var title := Label.new()
	title.text = "VOID CITY"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	_add_menu_button(box, "RESUME", _toggle_pause)
	_add_menu_button(box, "SAVE GAME", _save_game)
	_add_menu_button(box, "LOAD GAME", _load_game)
	_add_menu_button(box, "HEAL PLAYER", _heal_player)
	_add_menu_button(box, "TOGGLE LOW GRAPHICS", _toggle_low_graphics)
	pause_panel.visible = false

func _add_menu_button(parent: VBoxContainer, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(260, 48)
	button.pressed.connect(callback)
	parent.add_child(button)

func _toggle_pause() -> void:
	if in_title:
		return
	paused = not paused
	get_tree().paused = paused
	pause_panel.visible = paused and not in_title

func _save_game() -> void:
	if not is_instance_valid(player):
		return
	var mission := get_parent().get_node_or_null("MissionManager")
	var mission_step := int(mission.get("current_objective")) if mission != null else 0
	var save_position := player.global_position
	if is_instance_valid(player.get("current_vehicle")):
		var vehicle: Node3D = player.get("current_vehicle")
		save_position = vehicle.global_position + vehicle.global_transform.basis.x * 2.2 + Vector3.UP * 0.2
	var data := {"player_position": [save_position.x, save_position.y, save_position.z], "health": player.get("health"), "mission_step": mission_step}
	var file := FileAccess.open("user://void_save.json", FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))
		status_label.text = "GAME SAVED"

func _load_game() -> void:
	if not is_instance_valid(player) or not FileAccess.file_exists("user://void_save.json"):
		status_label.text = "NO SAVE FOUND"
		return
	var file := FileAccess.open("user://void_save.json", FileAccess.READ)
	if not file:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY and parsed.has("player_position"):
		if is_instance_valid(player.get("current_vehicle")):
			player.get("current_vehicle").call("exit_driver")
		var p: Array = parsed["player_position"]
		if p.size() == 3:
			player.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
			player.velocity = Vector3.ZERO
		player.set("health", float(parsed.get("health", 100.0)))
		var mission := get_parent().get_node_or_null("MissionManager")
		if mission != null:
			mission.set("current_objective", clampi(int(parsed.get("mission_step", 0)), 0, 3))
			mission.call("_update_hud")
		status_label.text = "GAME LOADED"

func _heal_player() -> void:
	if is_instance_valid(player):
		player.set("health", 100.0)
		status_label.text = "HEALTH RESTORED"
