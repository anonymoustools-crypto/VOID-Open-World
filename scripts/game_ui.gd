extends CanvasLayer

var player: CharacterBody3D
var status_label: Label
var pause_panel: PanelContainer
var paused := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()
	_build_pause_panel()

func set_player(value: CharacterBody3D) -> void:
	player = value

func _process(_delta: float) -> void:
	if is_instance_valid(player):
		status_label.text = "VOID CITY   |   HEALTH %d   |   %s" % [int(player.get("health")), "DRIVING" if is_instance_valid(player.get("current_vehicle")) else ("PAUSED" if paused else "FREE ROAM")]

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()

func _build_hud() -> void:
	status_label = Label.new()
	status_label.position = Vector2(18, 54)
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	add_child(status_label)
	var pause_button := Button.new()
	pause_button.text = "Ⅱ"
	pause_button.position = Vector2(-76, 18)
	pause_button.anchor_left = 1.0
	pause_button.anchor_right = 1.0
	pause_button.custom_minimum_size = Vector2(58, 48)
	pause_button.pressed.connect(_toggle_pause)
	add_child(pause_button)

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
	pause_panel.visible = false

func _add_menu_button(parent: VBoxContainer, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(260, 48)
	button.pressed.connect(callback)
	parent.add_child(button)

func _toggle_pause() -> void:
	paused = not paused
	get_tree().paused = paused
	pause_panel.visible = paused

func _save_game() -> void:
	if not is_instance_valid(player):
		return
	var data := {"player_position": [player.global_position.x, player.global_position.y, player.global_position.z], "health": player.get("health")}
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
		var p: Array = parsed["player_position"]
		if p.size() == 3:
			player.global_position = Vector3(float(p[0]), float(p[1]), float(p[2]))
			player.velocity = Vector3.ZERO
		player.set("health", float(parsed.get("health", 100.0)))
		status_label.text = "GAME LOADED"

func _heal_player() -> void:
	if is_instance_valid(player):
		player.set("health", 100.0)
		status_label.text = "HEALTH RESTORED"
