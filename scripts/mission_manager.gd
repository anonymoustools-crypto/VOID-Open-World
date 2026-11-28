extends Node

signal mission_updated(title: String, progress: String)

var objectives: Array[Vector3] = [
	Vector3(24.0, 0.0, 0.0),
	Vector3(0.0, 0.0, -48.0),
	Vector3(-48.0, 0.0, 48.0)
]
var current_objective := 0
var objective_names: Array[String] = ["Visit downtown plaza", "Reach the north avenue", "Explore the park district"]
var player: Node3D
var marker: MeshInstance3D
var hud_label: Label

func _ready() -> void:
	_create_marker()
	_create_hud()
	_update_hud()

func _process(_delta: float) -> void:
	if not is_instance_valid(player) or current_objective >= objectives.size():
		return
	var target := objectives[current_objective]
	marker.position = target + Vector3.UP * (0.8 + sin(Time.get_ticks_msec() * 0.004) * 0.18)
	if player.global_position.distance_to(target) < 2.5:
		current_objective += 1
		_update_hud()

func set_player(value: Node3D) -> void:
	player = value

func _create_marker() -> void:
	marker = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.7
	mesh.bottom_radius = 0.7
	mesh.height = 0.12
	marker.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.78, 0.12)
	material.emission_enabled = true
	material.emission = Color(1.0, 0.55, 0.05)
	marker.material_override = material
	add_child(marker)

func _create_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud_label = Label.new()
	hud_label.position = Vector2(18.0, 112.0)
	hud_label.add_theme_font_size_override("font_size", 22)
	hud_label.add_theme_color_override("font_color", Color.WHITE)
	layer.add_child(hud_label)

func _update_hud() -> void:
	marker.visible = current_objective < objectives.size()
	if current_objective >= objectives.size():
		hud_label.text = "CITY TOUR COMPLETE!"
	else:
		hud_label.text = "OBJECTIVE %d/%d  •  %s" % [current_objective + 1, objectives.size(), objective_names[current_objective]]
