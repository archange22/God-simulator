extends Node3D

## Coordinates a small population of autonomous explorers.
## This first slice contains no jobs, households, settlements or economy.

const EXPLORER_SCRIPT := preload("res://scripts/agents/explorer_agent.gd")
const EXPLORER_COUNT := 5
const WORLD_SEED := 29112026

var _world: Node3D
var _explorers: Array[Node] = []
var _discovery_count := 0
var _status_label: Label


func _ready() -> void:
	# The parent environment builds its terrain in _ready; defer until it is complete.
	call_deferred("_initialize_exploration")


func _initialize_exploration() -> void:
	_world = get_parent() as Node3D
	if _world == null or not _world.has_method("_height_at"):
		push_error("ExplorationSimulation requires the 3D environment parent.")
		return

	_create_discovery_sites()
	_spawn_explorers()
	_create_status_overlay()
	_refresh_status()


func _create_discovery_sites() -> void:
	_add_discovery_site("freshwater_lake", "Un lac d'eau douce", Vector2(-13.0, 5.0), 10.5)
	_add_discovery_site("winding_river", "Un cours d'eau", Vector2(-25.0, 17.0), 8.0)
	_add_discovery_site("woodland", "Une zone boisée", Vector2(22.0, 13.0), 9.0)
	_add_discovery_site("rocky_ground", "Un terrain rocheux", Vector2(29.0, -25.0), 8.5)
	_add_discovery_site("high_ground", "Un relief élevé", Vector2(-29.0, -25.0), 8.5)


func _add_discovery_site(
	discovery_id: String,
	discovery_label: String,
	map_position: Vector2,
	detection_radius: float
) -> void:
	var site := Node3D.new()
	site.name = "Discovery_" + discovery_id
	site.add_to_group("world_discovery_sites")
	site.set_meta("discovery_id", discovery_id)
	site.set_meta("discovery_label", discovery_label)
	site.set_meta("discovery_radius", detection_radius)
	var height := float(_world.call("_height_at", map_position.x, map_position.y))
	site.position = Vector3(map_position.x, height, map_position.y)
	add_child(site)


func _spawn_explorers() -> void:
	var starting_positions: Array[Vector2] = [
		Vector2(7.0, 10.0),
		Vector2(9.0, 10.0),
		Vector2(7.0, 12.0),
		Vector2(10.0, 12.0),
		Vector2(8.0, 8.0)
	]

	for index in range(EXPLORER_COUNT):
		var map_position: Vector2 = starting_positions[index]
		var height := float(_world.call("_height_at", map_position.x, map_position.y))
		var explorer := Node3D.new()
		explorer.name = "Homme_%02d" % (index + 1)
		explorer.set_script(EXPLORER_SCRIPT)
		add_child(explorer)
		explorer.connect("learned", Callable(self, "_on_explorer_learned"))
		explorer.call(
			"configure",
			_world,
			index + 1,
			Vector3(map_position.x, height, map_position.y),
			WORLD_SEED + (index + 1) * 7919
		)
		_explorers.append(explorer)


func _create_status_overlay() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "ExplorationStatus"
	add_child(canvas)

	var panel := PanelContainer.new()
	panel.position = Vector2(16.0, 16.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.035, 0.055, 0.045, 0.78)
	panel_style.set_content_margin_all(12.0)
	panel_style.corner_radius_top_left = 8
	panel_style.corner_radius_top_right = 8
	panel_style.corner_radius_bottom_left = 8
	panel_style.corner_radius_bottom_right = 8
	panel.add_theme_stylebox_override("panel", panel_style)
	canvas.add_child(panel)

	_status_label = Label.new()
	_status_label.name = "StatusText"
	_status_label.add_theme_font_size_override("font_size", 16)
	_status_label.add_theme_color_override("font_color", Color(0.92, 0.94, 0.88))
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_status_label)


func _on_explorer_learned(agent_id: int, discovery_id: String, discovery_label: String) -> void:
	_discovery_count += 1
	print("Homme %02d découvre : %s (%s)" % [agent_id, discovery_label, discovery_id])
	_refresh_status()


func _refresh_status() -> void:
	if _status_label == null:
		return
	_status_label.text = "LOST WORLD — EXPLORATION\n%d hommes\n%d découvertes mémorisées" % [
		_explorers.size(),
		_discovery_count
	]
