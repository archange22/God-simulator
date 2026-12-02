extends Node2D

## Large procedural continent with explorable camera controls.
## The logical viewport stays 960x540; the world itself is 4800x3000.

const WORLD_SIZE := Vector2(4800.0, 3000.0)
const WORLD_CENTER := Vector2(2400.0, 1500.0)
const START_CAMERA := Vector2(1200.0, 750.0)
const DETAIL_SEED := 29112026
const REDRAW_INTERVAL := 0.033333
const SIMULATION_STEP := 0.10
const MAX_SIMULATION_STEPS_PER_FRAME := 3
const BUILDING_OFFSETS := [
	Vector2(-58.0, -20.0), Vector2(58.0, -20.0),
	Vector2(-58.0, 34.0), Vector2(58.0, 34.0),
	Vector2(0.0, -72.0), Vector2(0.0, 72.0),
	Vector2(-105.0, 5.0), Vector2(105.0, 5.0),
	Vector2(0.0, 108.0)
]
const AMBIENCE_SAMPLE_RATE := 22050
const AMBIENCE_DURATION := 6.0
const VillagerAgent = preload("res://scripts/characters/villager.gd")
const PixelArtAtlas = preload("res://legacy_2d/scripts/characters/pixel_art_atlas.gd")
const TerrainTileAtlas = preload("res://legacy_2d/scripts/world/terrain_tile_atlas.gd")
const SocietySystem = preload("res://scripts/society/society_system.gd")
const WorldHUD = preload("res://scripts/ui/world_hud.gd")

var continent_outline := PackedVector2Array()
var forest_regions: Array[PackedVector2Array] = []
var marsh_region := PackedVector2Array()
var desert_regions: Array[PackedVector2Array] = []
var southern_marsh_region := PackedVector2Array()
var river_points := PackedVector2Array()
var eastern_river_points := PackedVector2Array()
var mountain_peaks: Array[Vector2] = []
var lake_areas: Array[Rect2] = []

var grass_details: Array[Vector2] = []
var forest_trees: Array[Vector2] = []
var desert_rocks: Array[Vector2] = []
var ocean_waves: Array[Vector2] = []
var bird_origins: Array[Vector2] = []
var resource_nodes: Array[Dictionary] = []

var simulation_paused := false
var simulation_speed := 1.0
var selected_settlement_index := 0
var status_visible := true
var system_menu_open := false

var water_time := 0.0
var redraw_accumulator := 0.0
var simulation_accumulator := 0.0
var hud_accumulator := 0.0
var villager_atlas: Texture2D
var terrain_atlas: Texture2D
var ambience_player: AudioStreamPlayer
var map_camera: Camera2D
var hud: Control
var dragging_mouse := false
var mouse_press_position := Vector2.ZERO
var mouse_dragged := false
var dragging_touch := false
var active_touches: Dictionary = {}
var touch_start_positions: Dictionary = {}
var last_touch_position := Vector2.ZERO
var previous_pinch_distance := 0.0

var villagers: Array = []
var settlements: Array[Dictionary] = []
var founding_chronicle: Array[Dictionary] = []
var society = SocietySystem.new()


func _ready() -> void:
	_build_world_shape()
	_build_terrain_regions()
	_build_decoration()
	_build_villagers()
	villager_atlas = PixelArtAtlas.create_texture()
	terrain_atlas = TerrainTileAtlas.create_texture()
	society.assign_society(villagers)
	settlements = society.create_settlements()
	_build_resource_nodes()
	founding_chronicle = society.get_chronicle()
	_setup_camera()
	_setup_hud()
	if DisplayServer.get_name() != "headless":
		_setup_ambience()
	queue_redraw()


func _exit_tree() -> void:
	if ambience_player != null:
		ambience_player.stop()
		ambience_player.stream = null


func _process(delta: float) -> void:
	_handle_camera_keyboard(delta)
	# Simulation speed affects the world simulation, not camera or interface responsiveness.
	if not simulation_paused:
		simulation_accumulator += delta * simulation_speed
		var simulation_steps := 0
		while simulation_accumulator >= SIMULATION_STEP and simulation_steps < MAX_SIMULATION_STEPS_PER_FRAME:
			for villager in villagers:
				var assignment := _get_villager_assignment(villager)
				villager.advance(SIMULATION_STEP, _get_villager_bounds(villager), assignment)
				society.resolve_villager_logistics(villager, resource_nodes, settlements)
			_regenerate_resource_nodes(SIMULATION_STEP)
			var new_residents: Array[Dictionary] = society.advance_society(villagers, SIMULATION_STEP, settlements)
			for resident_data in new_residents:
				var new_villager = VillagerAgent.new()
				new_villager.setup(resident_data)
				villagers.append(new_villager)
				society.assign_new_villager(new_villager, villagers)
			simulation_accumulator -= SIMULATION_STEP
			simulation_steps += 1
		if simulation_steps == MAX_SIMULATION_STEPS_PER_FRAME and simulation_accumulator >= SIMULATION_STEP:
			# Drop excess whole steps after a severe stall, but preserve the fractional remainder.
			simulation_accumulator = fposmod(simulation_accumulator, SIMULATION_STEP)

	redraw_accumulator += delta
	if redraw_accumulator >= REDRAW_INTERVAL:
		water_time += redraw_accumulator
		redraw_accumulator = 0.0
		queue_redraw()

	hud_accumulator += delta
	if hud_accumulator >= 0.75:
		hud_accumulator = 0.0
		_update_hud()


func _setup_camera() -> void:
	map_camera = Camera2D.new()
	map_camera.name = "ContinentCamera"
	map_camera.position = START_CAMERA
	map_camera.zoom = Vector2(0.62, 0.62)
	map_camera.position_smoothing_enabled = true
	map_camera.position_smoothing_speed = 8.0
	add_child(map_camera)
	map_camera.make_current()
	_clamp_camera()


func _setup_hud() -> void:
	var hud_layer := CanvasLayer.new()
	hud_layer.name = "WorldHUDLayer"
	hud_layer.layer = 5
	add_child(hud_layer)

	hud = WorldHUD.new()
	hud.name = "WorldHUD"
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_layer.add_child(hud)
	hud.connect("pause_requested", Callable(self, "_toggle_pause"))
	hud.connect("speed_step_requested", Callable(self, "_cycle_simulation_speed"))
	hud.connect("zoom_requested", Callable(self, "_zoom_camera"))
	hud.connect("center_requested", Callable(self, "_focus_next_settlement"))
	hud.connect("status_visibility_toggled", Callable(self, "_set_status_visibility"))
	hud.connect("system_menu_toggled", Callable(self, "_on_system_menu_toggled"))
	hud.connect("settlement_selected", Callable(self, "_on_population_settlement_selected"))
	hud.call("set_simulation_state", simulation_paused, simulation_speed)
	if not settlements.is_empty():
		hud.call("set_selected_settlement", str(settlements[0].get("name", "Village")))
	_update_hud()


func _update_hud() -> void:
	if hud == null:
		return
	hud.call("set_resource_values", society.get_total_resources())
	hud.call("set_population_summary", _get_population_summary())
	hud.call("set_population_data", society.get_demographic_data(villagers, settlements))


func _get_population_summary() -> String:
	var summary := "Habitants : " + str(villagers.size())
	for settlement in settlements:
		var population := 0
		for villager in villagers:
			if villager.settlement_name == str(settlement["name"]):
				population += 1
		var name := str(settlement["name"])
		var short_name := name.substr(0, mini(3, name.length()))
		summary += "  |  " + short_name + " " + str(population) + " (N" + str(settlement.get("level", 1)) + ")"
	return summary

func _get_villager_bounds(villager) -> Rect2:
	for settlement in settlements:
		if str(settlement["name"]) == villager.settlement_name:
			var center: Vector2 = settlement["center"]
			return Rect2(center - Vector2(175.0, 160.0), Vector2(350.0, 320.0))
	return Rect2(Vector2(230.0, 240.0), Vector2(350.0, 320.0))


func _find_settlement(settlement_name: String) -> Dictionary:
	for settlement in settlements:
		if str(settlement.get("name", "")) == settlement_name:
			return settlement
	return {}


func _get_building_anchor(settlement: Dictionary, building_type: String) -> Vector2:
	var center: Vector2 = settlement.get("center", Vector2.ZERO)
	var offsets := {
		"farm": Vector2(-58.0, -12.0),
		"lumber_camp": Vector2(58.0, -12.0),
		"quarry": Vector2(58.0, 43.0),
		"market": Vector2(-58.0, 43.0),
		"forge": Vector2(0.0, -62.0),
		"warehouse": Vector2(0.0, 68.0),
		"workshop": Vector2(-88.0, -58.0),
		"construction_yard": Vector2(0.0, 12.0),
		"watch_post": Vector2(-88.0, 68.0)
	}
	return center + offsets.get(building_type, Vector2.ZERO)


func _get_villager_assignment(villager) -> Dictionary:
	var settlement := _find_settlement(villager.settlement_name)
	if settlement.is_empty():
		return {}
	var assignment: Dictionary = society.get_worker_assignment(villager, settlement)
	var center: Vector2 = settlement["center"]
	var building_type := str(assignment.get("building_type", ""))
	var building_position := _get_building_anchor(settlement, building_type)
	assignment["workplace_position"] = building_position + Vector2(16.0, 28.0)
	assignment["home_position"] = center + Vector2(
		float(posmod(villager.identifier, 4) - 1.5) * 13.0,
		48.0 + float(posmod(villager.identifier, 2)) * 8.0
	)
	var stockpile_position := center + Vector2(0.0, 47.0)
	var buildings: Array = settlement.get("buildings", [])
	if buildings.has("warehouse"):
		stockpile_position = _get_building_anchor(settlement, "warehouse") + Vector2(19.0, 28.0)
	assignment["stockpile_position"] = stockpile_position
	var resource_type := str(assignment.get("resource_type", ""))
	if not resource_type.is_empty():
		var node := _get_nearest_resource_node(villager, resource_type)
		if not node.is_empty():
			assignment["resource_position"] = node["position"]
			assignment["resource_node_id"] = str(node["id"])
			assignment["resource_available"] = float(node.get("amount", 0.0)) >= 0.5
		else:
			assignment["resource_position"] = assignment["workplace_position"]
			assignment["resource_node_id"] = ""
			assignment["resource_available"] = false
	else:
		assignment["resource_position"] = assignment["workplace_position"]
		assignment["resource_node_id"] = ""
		assignment["resource_available"] = false
	return assignment


func _get_nearest_resource_node(villager, resource_type: String) -> Dictionary:
	# Keep the current node while it still contains resources to avoid target switching.
	for node in resource_nodes:
		if str(node.get("id", "")) == str(villager.resource_node_id) and str(node.get("type", "")) == resource_type:
			if float(node.get("amount", 0.0)) >= 0.5:
				return node

	var nearest_available: Dictionary = {}
	var available_distance := INF
	var nearest_depleted: Dictionary = {}
	var depleted_distance := INF
	for node in resource_nodes:
		if str(node.get("settlement_name", "")) != villager.settlement_name:
			continue
		if str(node.get("type", "")) != resource_type:
			continue
		var node_position: Vector2 = node["position"]
		var distance: float = villager.position.distance_squared_to(node_position)
		if float(node.get("amount", 0.0)) >= 0.5:
			if distance < available_distance:
				available_distance = distance
				nearest_available = node
		elif distance < depleted_distance:
			depleted_distance = distance
			nearest_depleted = node
	if not nearest_available.is_empty():
		return nearest_available
	return nearest_depleted


func _build_resource_nodes() -> void:
	resource_nodes.clear()
	var resource_layout := {
		"wood": [Vector2(-148.0, -34.0), Vector2(-132.0, -55.0)],
		"stone": [Vector2(148.0, -34.0), Vector2(132.0, -55.0)],
		"food": [Vector2(0.0, 137.0), Vector2(-28.0, 126.0)]
	}
	for settlement in settlements:
		var settlement_name := str(settlement["name"])
		var center: Vector2 = settlement["center"]
		for resource_type in resource_layout.keys():
			var offsets: Array = resource_layout[resource_type]
			for node_index in range(offsets.size()):
				resource_nodes.append({
					"id": settlement_name + "_" + str(resource_type) + "_" + str(node_index),
					"settlement_name": settlement_name,
					"type": str(resource_type),
					"position": center + offsets[node_index],
					"amount": 18.0 if resource_type == "wood" else (16.0 if resource_type == "stone" else 22.0),
					"max_amount": 22.0 if resource_type == "wood" else (20.0 if resource_type == "stone" else 28.0),
					"regeneration": 0.14 if resource_type == "wood" else (0.10 if resource_type == "stone" else 0.24)
				})


func _regenerate_resource_nodes(delta: float) -> void:
	for node_index in range(resource_nodes.size()):
		var node: Dictionary = resource_nodes[node_index]
		var amount := float(node.get("amount", 0.0))
		var maximum := float(node.get("max_amount", 16.0))
		amount = minf(maximum, amount + delta * float(node.get("regeneration", 0.14)))
		node["amount"] = amount
		resource_nodes[node_index] = node


func _unhandled_input(event: InputEvent) -> void:
	if map_camera == null:
		return

	if event is InputEventKey:
		var key_event := event as InputEventKey
		if key_event.pressed and not key_event.echo:
			match key_event.keycode:
				KEY_SPACE:
					_toggle_pause()
					get_viewport().set_input_as_handled()
				KEY_1:
					_set_simulation_speed(1.0)
					get_viewport().set_input_as_handled()
				KEY_2:
					_set_simulation_speed(2.0)
					get_viewport().set_input_as_handled()
				KEY_3:
					_set_simulation_speed(3.0)
					get_viewport().set_input_as_handled()
				KEY_EQUAL, KEY_KP_ADD:
					_zoom_camera(1.12)
					get_viewport().set_input_as_handled()
				KEY_MINUS, KEY_KP_SUBTRACT:
					_zoom_camera(0.89)
					get_viewport().set_input_as_handled()
				KEY_TAB:
					_focus_next_settlement()
					get_viewport().set_input_as_handled()
				KEY_H:
					_set_status_visibility(not status_visible)
					get_viewport().set_input_as_handled()
				KEY_ESCAPE:
					if hud != null:
						hud.call("toggle_system_menu")
					get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_LEFT:
			if mouse_button.pressed:
				dragging_mouse = true
				mouse_press_position = mouse_button.position
				mouse_dragged = false
			else:
				dragging_mouse = false
				if not mouse_dragged:
					_select_settlement_at_screen(mouse_button.position)
		elif mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(1.12)
		elif mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(0.89)
	elif event is InputEventMouseMotion and dragging_mouse:
		var mouse_motion := event as InputEventMouseMotion
		if mouse_motion.position.distance_to(mouse_press_position) > 7.0:
			mouse_dragged = true
		map_camera.position -= mouse_motion.relative / map_camera.zoom.x
		_clamp_camera()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			active_touches[touch.index] = touch.position
			touch_start_positions[touch.index] = touch.position
			if active_touches.size() == 1:
				dragging_touch = true
				last_touch_position = touch.position
			elif active_touches.size() == 2:
				dragging_touch = false
				previous_pinch_distance = _get_pinch_distance()
		else:
			var touch_start: Vector2 = touch_start_positions.get(touch.index, touch.position)
			if active_touches.size() == 1 and touch.position.distance_to(touch_start) < 12.0:
				_select_settlement_at_screen(touch.position)
			active_touches.erase(touch.index)
			touch_start_positions.erase(touch.index)
			previous_pinch_distance = 0.0
			if active_touches.size() == 1:
				last_touch_position = active_touches.values()[0]
				dragging_touch = true
			else:
				dragging_touch = false
	elif event is InputEventScreenDrag:
		var touch_drag := event as InputEventScreenDrag
		if active_touches.has(touch_drag.index):
			active_touches[touch_drag.index] = touch_drag.position
		if active_touches.size() >= 2:
			dragging_touch = false
			var pinch_distance := _get_pinch_distance()
			if previous_pinch_distance > 0.0 and pinch_distance > 0.0:
				_zoom_camera(pinch_distance / previous_pinch_distance)
			previous_pinch_distance = pinch_distance
		elif dragging_touch:
			var movement := touch_drag.position - last_touch_position
			last_touch_position = touch_drag.position
			map_camera.position -= movement / map_camera.zoom.x
			_clamp_camera()
	elif event is InputEventMagnifyGesture:
		var magnify := event as InputEventMagnifyGesture
		_zoom_camera(magnify.factor)


func _handle_camera_keyboard(delta: float) -> void:
	if map_camera == null or system_menu_open:
		return
	var direction := Vector2.ZERO
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction.y += 1.0
	if direction == Vector2.ZERO:
		return
	var camera_speed := 560.0 / map_camera.zoom.x
	map_camera.position += direction.normalized() * camera_speed * delta
	_clamp_camera()


func _toggle_pause() -> void:
	simulation_paused = not simulation_paused
	if hud != null:
		hud.call("set_simulation_state", simulation_paused, simulation_speed)


func _set_simulation_speed(value: float) -> void:
	simulation_speed = clampf(value, 1.0, 3.0)
	if hud != null:
		hud.call("set_simulation_state", simulation_paused, simulation_speed)


func _cycle_simulation_speed() -> void:
	if simulation_speed < 1.5:
		_set_simulation_speed(2.0)
	elif simulation_speed < 2.5:
		_set_simulation_speed(3.0)
	else:
		_set_simulation_speed(1.0)


func _focus_next_settlement() -> void:
	if settlements.is_empty() or map_camera == null:
		return
	selected_settlement_index = posmod(selected_settlement_index + 1, settlements.size())
	var selected: Dictionary = settlements[selected_settlement_index]
	map_camera.position = selected["center"]
	_clamp_camera()
	if hud != null:
		hud.call("set_selected_settlement", str(selected.get("name", "Village")) )


func _select_settlement_at_screen(screen_position: Vector2) -> void:
	if system_menu_open or map_camera == null:
		return
	var world_position := get_viewport().get_canvas_transform().affine_inverse() * screen_position
	for index in range(settlements.size()):
		var settlement: Dictionary = settlements[index]
		var center: Vector2 = settlement.get("center", Vector2.ZERO)
		if world_position.distance_to(center) <= 105.0:
			selected_settlement_index = index
			map_camera.position = center
			_clamp_camera()
			var village_name := str(settlement.get("name", "Village"))
			if hud != null:
				hud.call("set_selected_settlement", village_name)
				hud.call("show_population_panel")
			return


func _on_population_settlement_selected(settlement_name: String) -> void:
	for index in range(settlements.size()):
		if str(settlements[index].get("name", "")) == settlement_name:
			selected_settlement_index = index
			map_camera.position = settlements[index]["center"]
			_clamp_camera()
			if hud != null:
				hud.call("set_selected_settlement", settlement_name)
			return


func _set_status_visibility(visible: bool) -> void:
	status_visible = visible
	if hud != null:
		hud.call("set_status_visible", visible)


func _on_system_menu_toggled(is_open: bool) -> void:
	system_menu_open = is_open
	if is_open:
		dragging_mouse = false
		dragging_touch = false
		active_touches.clear()
		touch_start_positions.clear()
		previous_pinch_distance = 0.0


func _get_pinch_distance() -> float:
	if active_touches.size() < 2:
		return 0.0
	var touch_positions: Array = active_touches.values()
	var first_position: Vector2 = touch_positions[0]
	var second_position: Vector2 = touch_positions[1]
	return first_position.distance_to(second_position)


func _zoom_camera(factor: float) -> void:
	var zoom_value := clampf(map_camera.zoom.x * factor, 0.42, 1.55)
	map_camera.zoom = Vector2(zoom_value, zoom_value)
	_clamp_camera()


func _clamp_camera() -> void:
	if map_camera == null:
		return
	var half_view := get_viewport_rect().size / (2.0 * map_camera.zoom.x)
	var min_x := half_view.x
	var min_y := half_view.y
	var max_x := WORLD_SIZE.x - half_view.x
	var max_y := WORLD_SIZE.y - half_view.y
	if max_x < min_x:
		min_x = WORLD_SIZE.x * 0.5
		max_x = min_x
	if max_y < min_y:
		min_y = WORLD_SIZE.y * 0.5
		max_y = min_y
	map_camera.position = Vector2(
		clampf(map_camera.position.x, min_x, max_x),
		clampf(map_camera.position.y, min_y, max_y)
	)


func _build_world_shape() -> void:
	# This is a mapped section of a continental mainland, not an enclosed island.
	# The western coast is inside the playable map; land continues beyond its
	# northern, eastern and southern borders.
	continent_outline = PackedVector2Array([
		Vector2(440.0, -850.0),
		Vector2(5200.0, -850.0),
		Vector2(5200.0, 3850.0),
		Vector2(360.0, 3850.0),
		Vector2(250.0, 3370.0),
		Vector2(430.0, 3130.0),
		Vector2(230.0, 2920.0),
		Vector2(480.0, 2700.0),
		Vector2(250.0, 2480.0),
		Vector2(500.0, 2260.0),
		Vector2(285.0, 2040.0),
		Vector2(520.0, 1820.0),
		Vector2(300.0, 1600.0),
		Vector2(590.0, 1390.0),
		Vector2(350.0, 1200.0),
		Vector2(600.0, 1000.0),
		Vector2(380.0, 820.0),
		Vector2(640.0, 620.0),
		Vector2(420.0, 410.0),
		Vector2(680.0, 210.0)
	])

func _build_terrain_regions() -> void:
	forest_regions.clear()
	forest_regions.append(PackedVector2Array([
		Vector2(315, 300), Vector2(515, 235), Vector2(760, 260),
		Vector2(900, 390), Vector2(845, 590), Vector2(700, 720),
		Vector2(470, 685), Vector2(300, 565), Vector2(250, 415)
	]))
	forest_regions.append(PackedVector2Array([
		Vector2(1510, 365), Vector2(1685, 295), Vector2(1850, 390),
		Vector2(1870, 555), Vector2(1730, 665), Vector2(1550, 620),
		Vector2(1450, 490)
	]))
	forest_regions.append(PackedVector2Array([
		Vector2(820, 1010), Vector2(1010, 920), Vector2(1185, 955),
		Vector2(1290, 1115), Vector2(1185, 1270), Vector2(970, 1275),
		Vector2(820, 1155)
	]))
	forest_regions.append(PackedVector2Array([
		Vector2(2510, 340), Vector2(2850, 230), Vector2(3210, 390),
		Vector2(3380, 690), Vector2(3180, 990), Vector2(2820, 1030),
		Vector2(2540, 810), Vector2(2410, 570)
	]))
	forest_regions.append(PackedVector2Array([
		Vector2(420, 2110), Vector2(760, 1920), Vector2(1130, 2040),
		Vector2(1320, 2350), Vector2(1120, 2650), Vector2(700, 2730),
		Vector2(390, 2450), Vector2(300, 2260)
	]))
	forest_regions.append(PackedVector2Array([
		Vector2(2230, 2090), Vector2(2570, 1940), Vector2(2920, 2070),
		Vector2(3090, 2370), Vector2(2840, 2660), Vector2(2450, 2630),
		Vector2(2180, 2390)
	]))
	forest_regions.append(PackedVector2Array([
		Vector2(3650, 300), Vector2(4050, 260), Vector2(4450, 470),
		Vector2(4520, 820), Vector2(4220, 1040), Vector2(3820, 900),
		Vector2(3590, 610)
	]))

	marsh_region = PackedVector2Array([
		Vector2(1030, 930), Vector2(1260, 915), Vector2(1430, 1035),
		Vector2(1395, 1245), Vector2(1205, 1340), Vector2(1010, 1255),
		Vector2(925, 1085)
	])
	desert_regions.clear()
	desert_regions.append(PackedVector2Array([
		Vector2(1640, 815), Vector2(1840, 745), Vector2(2115, 835),
		Vector2(2205, 1035), Vector2(2100, 1215), Vector2(1870, 1285),
		Vector2(1685, 1150), Vector2(1570, 970)
	]))
	desert_regions.append(PackedVector2Array([
		Vector2(3410, 1370), Vector2(3800, 1250), Vector2(4270, 1370),
		Vector2(4620, 1680), Vector2(4520, 2110), Vector2(4200, 2450),
		Vector2(3760, 2370), Vector2(3470, 2050), Vector2(3320, 1660)
	]))

	southern_marsh_region = PackedVector2Array([
		Vector2(1510, 2180), Vector2(1810, 2040), Vector2(2110, 2160),
		Vector2(2220, 2450), Vector2(1980, 2730), Vector2(1640, 2700),
		Vector2(1430, 2440)
	])

	river_points = PackedVector2Array([
		Vector2(1320, 260), Vector2(1260, 390), Vector2(1300, 505),
		Vector2(1205, 610), Vector2(1160, 725), Vector2(1040, 810),
		Vector2(1010, 925), Vector2(890, 1000), Vector2(755, 1075),
		Vector2(650, 1110)
	])
	eastern_river_points = PackedVector2Array([
		Vector2(3180, -100), Vector2(3220, 180), Vector2(3080, 410),
		Vector2(3230, 650), Vector2(3110, 870), Vector2(3290, 1090),
		Vector2(3150, 1320), Vector2(3330, 1540), Vector2(3200, 1770),
		Vector2(3370, 2010), Vector2(3210, 2260), Vector2(3000, 2480)
	])

	mountain_peaks = [
		Vector2(1110, 315), Vector2(1190, 275), Vector2(1275, 335),
		Vector2(1365, 260), Vector2(1455, 320), Vector2(1535, 390),
		Vector2(1605, 470), Vector2(1415, 440), Vector2(1245, 435),
		Vector2(1090, 475), Vector2(1510, 535), Vector2(1335, 545),
		Vector2(2650, 280), Vector2(2760, 210), Vector2(2870, 310),
		Vector2(2990, 190), Vector2(3110, 260), Vector2(3240, 180),
		Vector2(3370, 300), Vector2(3500, 245), Vector2(3650, 370),
		Vector2(3810, 300), Vector2(3950, 430), Vector2(4110, 390),
		Vector2(4270, 520), Vector2(2910, 620), Vector2(3120, 710)
	]
	lake_areas = [
		Rect2(Vector2(760, 805), Vector2(118, 66)),
		Rect2(Vector2(1445, 760), Vector2(88, 52)),
		Rect2(Vector2(520, 900), Vector2(70, 42)),
		Rect2(Vector2(2450, 1150), Vector2(170, 90)),
		Rect2(Vector2(2820, 1740), Vector2(135, 78)),
		Rect2(Vector2(1810, 1880), Vector2(170, 88)),
		Rect2(Vector2(3670, 920), Vector2(120, 65)),
		Rect2(Vector2(4200, 2630), Vector2(180, 95))
	]

func _build_decoration() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = DETAIL_SEED
	grass_details.clear()
	forest_trees.clear()
	desert_rocks.clear()
	ocean_waves.clear()
	bird_origins.clear()

	for i in range(260):
		ocean_waves.append(Vector2(rng.randf_range(20.0, WORLD_SIZE.x - 20.0), rng.randf_range(20.0, WORLD_SIZE.y - 20.0)))

	var grass_attempts := 0
	while grass_details.size() < 1250 and grass_attempts < 10000:
		grass_attempts += 1
		var point := Vector2(rng.randf_range(210.0, 4700.0), rng.randf_range(100.0, 2900.0))
		if _is_land_point(point) and not _is_desert_point(point):
			grass_details.append(point)

	var tree_attempts := 0
	while forest_trees.size() < 420 and tree_attempts < 7000:
		tree_attempts += 1
		var point := Vector2(rng.randf_range(240.0, 4600.0), rng.randf_range(100.0, 2900.0))
		if _is_land_point(point) and _is_forest_point(point):
			forest_trees.append(point)

	var rock_attempts := 0
	while desert_rocks.size() < 190 and rock_attempts < 4000:
		rock_attempts += 1
		var point := Vector2(rng.randf_range(1500.0, 4700.0), rng.randf_range(700.0, 2850.0))
		if _is_land_point(point) and _is_desert_point(point):
			desert_rocks.append(point)

	for i in range(22):
		bird_origins.append(Vector2(rng.randf_range(150.0, WORLD_SIZE.x - 100.0), rng.randf_range(100.0, WORLD_SIZE.y - 100.0)))

func _is_land_point(point: Vector2) -> bool:
	if not Geometry2D.is_point_in_polygon(point, continent_outline):
		return false
	for lake in lake_areas:
		var center := lake.get_center()
		var radii := lake.size * 0.5
		var normalized := Vector2((point.x - center.x) / radii.x, (point.y - center.y) / radii.y)
		if normalized.length_squared() < 1.0:
			return false
	return true


func _is_desert_point(point: Vector2) -> bool:
	for region in desert_regions:
		if Geometry2D.is_point_in_polygon(point, region):
			return true
	return false

func _is_forest_point(point: Vector2) -> bool:
	for region in forest_regions:
		if Geometry2D.is_point_in_polygon(point, region):
			return true
	return false


func _build_villagers() -> void:
	villagers.clear()
	var residents := [
		{"id": 0, "name": "Aren", "race": "Humain", "position": Vector2(965, 760), "skin": Color("#d9a477"), "clothes": Color("#4c78a8"), "hair": Color("#49352b"), "curiosity": 0.72, "sociability": 0.82, "courage": 0.48},
		{"id": 1, "name": "Mira", "race": "Humaine", "position": Vector2(1015, 795), "skin": Color("#efc39a"), "clothes": Color("#a85d55"), "hair": Color("#563b2d"), "curiosity": 0.58, "sociability": 0.91, "courage": 0.52},
		{"id": 2, "name": "Elyra", "race": "Elfe", "position": Vector2(590, 455), "skin": Color("#e3c6a0"), "clothes": Color("#4e8a62"), "hair": Color("#d5bd75"), "curiosity": 0.96, "sociability": 0.55, "courage": 0.62},
		{"id": 3, "name": "Thalen", "race": "Elfe", "position": Vector2(645, 495), "skin": Color("#c99d79"), "clothes": Color("#477c78"), "hair": Color("#8b6947"), "curiosity": 0.88, "sociability": 0.66, "courage": 0.7},
		{"id": 4, "name": "Gor", "race": "Orc", "position": Vector2(1630, 555), "skin": Color("#83a65d"), "clothes": Color("#80533d"), "hair": Color("#352f2b"), "curiosity": 0.42, "sociability": 0.48, "courage": 0.94},
		{"id": 5, "name": "Usha", "race": "Orc", "position": Vector2(1680, 600), "skin": Color("#9bb66b"), "clothes": Color("#8c6847"), "hair": Color("#49352b"), "curiosity": 0.51, "sociability": 0.73, "courage": 0.88},
		{"id": 6, "name": "Pip", "race": "Gobelin", "position": Vector2(1210, 1070), "skin": Color("#91b66a"), "clothes": Color("#9271a6"), "hair": Color("#51433a"), "curiosity": 0.93, "sociability": 0.61, "courage": 0.31}
	]
	for resident in residents:
		var villager = VillagerAgent.new()
		villager.setup(resident)
		villagers.append(villager)


func _scaled_outline(scale_x: float, scale_y: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in continent_outline:
		var offset := point - WORLD_CENTER
		result.append(WORLD_CENTER + Vector2(offset.x * scale_x, offset.y * scale_y))
	return result


func _closed_line(points: PackedVector2Array, color: Color, width: float) -> void:
	if points.is_empty():
		return
	var closed := points.duplicate()
	closed.append(closed[0])
	draw_polyline(closed, color, width, false)


func _visible_world_rect(margin: float = 120.0) -> Rect2:
	if map_camera == null:
		return Rect2(Vector2.ZERO, WORLD_SIZE)
	var view_size := get_viewport_rect().size / map_camera.zoom.x
	return Rect2(map_camera.get_screen_center_position() - view_size * 0.5 - Vector2.ONE * margin, view_size + Vector2.ONE * margin * 2.0)


func _is_visible_world_point(point: Vector2, margin: float = 80.0) -> bool:
	return _visible_world_rect(margin).has_point(point)


func _draw() -> void:
	_draw_ocean()
	_draw_continent()
	_draw_biomes()
	_draw_terrain_tiles()
	_draw_region_labels()
	_draw_lakes_and_river()
	_draw_mountains()
	_draw_grass_details()
	_draw_trees()
	_draw_desert_details()
	_draw_settlements()
	_draw_resource_nodes()
	_draw_villagers()
	_draw_wedding_ceremonies()
	_draw_coast_foam()
	_draw_birds()


func _draw_ocean() -> void:
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color("#1d5874"))
	draw_rect(Rect2(Vector2(0, 0), Vector2(WORLD_SIZE.x, 170)), Color("#236a83"))
	draw_rect(Rect2(Vector2(0, 2820), Vector2(WORLD_SIZE.x, 180)), Color("#174b68"))

	var visible := _visible_world_rect(40.0)
	for i in range(ocean_waves.size()):
		var base: Vector2 = ocean_waves[i]
		if not visible.has_point(base):
			continue
		var drift := fposmod(base.x + water_time * (7.0 + float(i % 5) * 1.7), WORLD_SIZE.x)
		var wave_color := Color("#438da0") if i % 4 == 0 else Color("#2d788e")
		draw_rect(Rect2(Vector2(drift, base.y), Vector2(24.0, 3.0)), wave_color)
		if i % 3 == 0:
			draw_rect(Rect2(Vector2(drift + 7.0, base.y + 5.0), Vector2(12.0, 2.0)), wave_color.darkened(0.15))

	# Small islands sit off the western continental coast, not around the whole map.
	_draw_offshore_island(Vector2(105, 520), Vector2(58, 35))
	_draw_offshore_island(Vector2(110, 1510), Vector2(72, 38))
	_draw_offshore_island(Vector2(95, 2460), Vector2(66, 30))

func _draw_offshore_island(center: Vector2, size: Vector2) -> void:
	_draw_ellipse(center + Vector2(0, 7), size * 1.08, Color("#123f4b"))
	_draw_ellipse(center, size, Color("#c9ad76"))
	_draw_ellipse(center - Vector2(0, 2), size * 0.77, Color("#66924d"))
	_draw_ellipse(center + Vector2(-size.x * 0.14, -size.y * 0.18), size * 0.23, Color("#3d7546"))


func _draw_continent() -> void:
	var shadow := continent_outline.duplicate()
	for i in range(shadow.size()):
		shadow[i] += Vector2(0.0, 18.0)
	draw_colored_polygon(shadow, Color("#123f4b"))
	draw_colored_polygon(continent_outline, Color("#6b9650"))
	_closed_line(continent_outline, Color("#b18b58"), 12.0)
	_closed_line(continent_outline, Color("#f1d59a"), 5.0)

func _draw_biomes() -> void:
	# Forests, wetlands and drylands now continue across the expanded mainland.
	for i in range(forest_regions.size()):
		var forest_color := Color("#426f47") if i % 2 == 0 else Color("#4a7746")
		draw_colored_polygon(forest_regions[i], forest_color)

	draw_colored_polygon(marsh_region, Color("#5e8460"))
	draw_colored_polygon(southern_marsh_region, Color("#557b61"))
	for region in desert_regions:
		draw_colored_polygon(region, Color("#c3a66b"))

	var highland := PackedVector2Array([
		Vector2(1020, 220), Vector2(1210, 155), Vector2(1450, 190),
		Vector2(1645, 350), Vector2(1680, 535), Vector2(1510, 655),
		Vector2(1280, 620), Vector2(1100, 520), Vector2(1000, 370)
	])
	draw_colored_polygon(highland, Color("#8c9a68"))

	var central_plain := PackedVector2Array([
		Vector2(760, 595), Vector2(1000, 555), Vector2(1190, 660),
		Vector2(1170, 845), Vector2(980, 915), Vector2(790, 845),
		Vector2(700, 710)
	])
	draw_colored_polygon(central_plain, Color("#87a75c"))

	var eastern_highlands := PackedVector2Array([
		Vector2(2380, 680), Vector2(2700, 560), Vector2(3020, 660),
		Vector2(3260, 910), Vector2(3120, 1190), Vector2(2800, 1270),
		Vector2(2510, 1080), Vector2(2330, 850)
	])
	draw_colored_polygon(eastern_highlands, Color("#8c9a68"))

	var southern_grasslands := PackedVector2Array([
		Vector2(1500, 1680), Vector2(1900, 1570), Vector2(2240, 1690),
		Vector2(2360, 1950), Vector2(2120, 2180), Vector2(1740, 2140),
		Vector2(1480, 1940)
	])
	draw_colored_polygon(southern_grasslands, Color("#91a85d"))

	var far_eastern_plain := PackedVector2Array([
		Vector2(3320, 500), Vector2(3630, 430), Vector2(3950, 570),
		Vector2(4010, 850), Vector2(3790, 1030), Vector2(3470, 950),
		Vector2(3260, 730)
	])
	draw_colored_polygon(far_eastern_plain, Color("#829d56"))










func _draw_region_labels() -> void:
	_draw_region_label(Vector2(425, 355), "FORÊT DES MURMURES", Color("#d6e3b0"))
	_draw_region_label(Vector2(1150, 190), "LES HAUTES-CIMES", Color("#e7e1c7"))
	_draw_region_label(Vector2(1790, 930), "TERRES DORÉES", Color("#f2dfae"))
	_draw_region_label(Vector2(1040, 1190), "MARAIS D'AZUR", Color("#d4e0bd"))
	_draw_region_label(Vector2(2860, 520), "GRANDE FORÊT ORIENTALE", Color("#d6e3b0"))
	_draw_region_label(Vector2(780, 2320), "BOIS DU SUD", Color("#d6e3b0"))
	_draw_region_label(Vector2(3860, 1740), "PLATEAU DES SABLES", Color("#f2dfae"))
	_draw_region_label(Vector2(1740, 2370), "MARAIS DU SUD", Color("#d4e0bd"))


func _draw_region_label(position: Vector2, value: String, color: Color) -> void:
	draw_string(ThemeDB.fallback_font, position, value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, color)


func _draw_terrain_tiles() -> void:
	# Render a deterministic 32px tile grid only inside the mainland and current view.
	# The polygon map remains the geographic boundary; these tiles provide its surface.
	if terrain_atlas == null:
		return
	var visible := _visible_world_rect(32.0).intersection(Rect2(Vector2.ZERO, WORLD_SIZE))
	if visible.size.x <= 0.0 or visible.size.y <= 0.0:
		return
	var first_x := maxi(0, int(floor(visible.position.x / 32.0)))
	var first_y := maxi(0, int(floor(visible.position.y / 32.0)))
	var last_x := mini(int(ceil(WORLD_SIZE.x / 32.0)), int(ceil(visible.end.x / 32.0)))
	var last_y := mini(int(ceil(WORLD_SIZE.y / 32.0)), int(ceil(visible.end.y / 32.0)))
	for tile_y in range(first_y, last_y):
		for tile_x in range(first_x, last_x):
			var tile_position := Vector2(float(tile_x * 32), float(tile_y * 32))
			var tile_center := tile_position + Vector2(16.0, 16.0)
			if not _is_land_point(tile_center):
				continue
			var biome_index := 0
			if _is_desert_point(tile_center):
				biome_index = 2
			elif Geometry2D.is_point_in_polygon(tile_center, marsh_region) or Geometry2D.is_point_in_polygon(tile_center, southern_marsh_region):
				biome_index = 3
			elif _is_forest_point(tile_center):
				biome_index = 1
			# A narrow sandy transition softens the boundary between land and water.
			if _is_shore_tile(tile_center):
				biome_index = 4
			# Stable coordinate hashing selects a variant without runtime randomness.
			var variant_index := posmod(tile_x * 17 + tile_y * 31 + tile_x * tile_y * 3, 4)
			var tile_index := biome_index * 4 + variant_index
			var source := Rect2(Vector2(tile_index * 32, 0), Vector2(32, 32))
			var destination := Rect2(tile_position, Vector2(32, 32))
			draw_texture_rect_region(terrain_atlas, destination, source, Color.WHITE, false, true)


func _is_shore_tile(center: Vector2) -> bool:
	# Cardinal samples detect nearby ocean or lake water without a costly distance scan.
	var shore_offset := 24.0
	var directions := [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]
	for direction in directions:
		if not _is_land_point(center + direction * shore_offset):
			return true
	return false


func _draw_lakes_and_river() -> void:
	for lake in lake_areas:
		_draw_ellipse(lake.get_center() + Vector2(0, 4), lake.size * 0.52, Color("#47704e"))
		_draw_ellipse(lake.get_center(), lake.size * 0.5, Color("#337f91"))
		_draw_ellipse(lake.get_center() + Vector2(-8, -7), lake.size * 0.23, Color("#5ca5aa"))

	draw_polyline(river_points, Color("#47734f"), 28.0, false)
	draw_polyline(river_points, Color("#3e8fa0"), 19.0, false)
	draw_polyline(river_points, Color("#67b0b2"), 3.0, false)
	draw_polyline(eastern_river_points, Color("#47734f"), 32.0, false)
	draw_polyline(eastern_river_points, Color("#3e8fa0"), 22.0, false)
	draw_polyline(eastern_river_points, Color("#67b0b2"), 3.0, false)

func _draw_mountains() -> void:
	var visible := _visible_world_rect(70.0)
	for i in range(mountain_peaks.size()):
		var peak: Vector2 = mountain_peaks[i]
		var width := 52.0 + float(i % 3) * 12.0
		var height := 54.0 + float(i % 4) * 13.0
		var mountain_bounds := Rect2(peak - Vector2(width, height), Vector2(width * 2.0, height * 2.0))
		if not visible.intersects(mountain_bounds):
			continue
		var mountain := PackedVector2Array([
			peak + Vector2(-width, height),
			peak + Vector2(0.0, -height),
			peak + Vector2(width, height)
		])
		draw_colored_polygon(mountain, Color("#69766b"))
		var lit_side := PackedVector2Array([
			peak + Vector2(-width, height),
			peak + Vector2(0.0, -height),
			peak + Vector2(7.0, height * 0.55)
		])
		draw_colored_polygon(lit_side, Color("#a7a995"))
		var snow := PackedVector2Array([
			peak + Vector2(-width * 0.29, -height * 0.30),
			peak + Vector2(0.0, -height),
			peak + Vector2(width * 0.25, -height * 0.26),
			peak + Vector2(4.0, -height * 0.12)
		])
		draw_colored_polygon(snow, Color("#e3e2d2"))
		draw_line(peak + Vector2(-width * 0.7, height * 0.55), peak + Vector2(width * 0.55, height * 0.55), Color("#566a5c"), 3.0)


func _draw_grass_details() -> void:
	var visible := _visible_world_rect()
	for i in range(grass_details.size()):
		var point: Vector2 = grass_details[i]
		if not visible.has_point(point):
			continue
		var color := Color("#a8c875") if i % 5 == 0 else Color("#477d45")
		draw_rect(Rect2(point, Vector2(3.0, 2.0)), color)
		draw_rect(Rect2(point + Vector2(2.0, -2.0), Vector2(2.0, 4.0)), color.lightened(0.10))
		if i % 17 == 0:
			draw_rect(Rect2(point + Vector2(4.0, -3.0), Vector2(3.0, 3.0)), Color("#e1ce78"))


func _draw_trees() -> void:
	var visible := _visible_world_rect(52.0)
	for i in range(forest_trees.size()):
		var point: Vector2 = forest_trees[i]
		if not visible.has_point(point):
			continue
		# A stable species assignment avoids visual changes between redraws.
		var species := posmod(i * 7 + int(point.x / 32.0), 4)
		var sway := sin(water_time * (0.8 + float(i % 4) * 0.07) + float(i) * 1.7) * 1.15
		_draw_tree(point, species, sway)


func _draw_tree(position: Vector2, variant: int, sway: float) -> void:
	# Four distinct silhouettes keep forests from looking like repeated stamps.
	# All shapes use flat pixel-art layers to keep the renderer inexpensive.
	_draw_ellipse(position + Vector2(10, 25), Vector2(16, 5), Color("#294d38"))
	draw_rect(Rect2(position + Vector2(8, 13), Vector2(6, 14)), Color("#68452f"))
	draw_rect(Rect2(position + Vector2(9, 15), Vector2(4, 10)), Color("#91613b"))

	var canopy := Color("#286344")
	var mid := Color("#34784a")
	var light := Color("#78ad58")
	var shadow := Color("#204d39")
	match variant:
		1:
			# Tall conifer with stepped branches.
			canopy = Color("#245744")
			mid = Color("#347653")
			light = Color("#70a96b")
			shadow = Color("#1d493c")
			draw_rect(Rect2(position + Vector2(2.0 + sway, 13), Vector2(21, 4)), shadow)
			draw_rect(Rect2(position + Vector2(5.0 + sway, 7), Vector2(15, 7)), canopy)
			draw_rect(Rect2(position + Vector2(8.0 + sway, 1), Vector2(9, 9)), mid)
			draw_rect(Rect2(position + Vector2(10.0 + sway, -3), Vector2(5, 6)), light)
			draw_rect(Rect2(position + Vector2(6.0 + sway, 9), Vector2(5, 3)), light)
		2:
			# Wide, rounded crown with a darker lower rim.
			canopy = Color("#285d50")
			mid = Color("#347e68")
			light = Color("#83bd88")
			shadow = Color("#214b43")
			draw_rect(Rect2(position + Vector2(0.0 + sway, 10), Vector2(26, 13)), shadow)
			draw_rect(Rect2(position + Vector2(3.0 + sway, 5), Vector2(20, 14)), canopy)
			draw_rect(Rect2(position + Vector2(7.0 + sway, 1), Vector2(13, 11)), mid)
			draw_rect(Rect2(position + Vector2(5.0 + sway, 7), Vector2(7, 5)), light)
			draw_rect(Rect2(position + Vector2(16.0 + sway, 11), Vector2(6, 4)), mid.darkened(0.16))
		3:
			# Bright woodland tree with an irregular, layered crown.
			canopy = Color("#477044")
			mid = Color("#6b984b")
			light = Color("#b4c96b")
			shadow = Color("#355d3e")
			draw_rect(Rect2(position + Vector2(1.0 + sway, 11), Vector2(24, 12)), shadow)
			draw_rect(Rect2(position + Vector2(4.0 + sway, 5), Vector2(18, 14)), mid)
			draw_rect(Rect2(position + Vector2(8.0 + sway, 0), Vector2(11, 10)), light.darkened(0.12))
			draw_rect(Rect2(position + Vector2(3.0 + sway, 8), Vector2(7, 5)), light)
			draw_rect(Rect2(position + Vector2(16.0 + sway, 7), Vector2(5, 5)), canopy)
		_:
			# Classic broadleaf crown.
			draw_rect(Rect2(position + Vector2(1.0 + sway, 8), Vector2(23, 14)), canopy)
			draw_rect(Rect2(position + Vector2(4.0 + sway, 2), Vector2(17, 17)), mid)
			draw_rect(Rect2(position + Vector2(7.0 + sway, -2), Vector2(10, 9)), mid.lightened(0.05))
			draw_rect(Rect2(position + Vector2(5.0 + sway, 5), Vector2(6, 6)), light)
			draw_rect(Rect2(position + Vector2(14.0 + sway, 10), Vector2(6, 5)), canopy.darkened(0.12))
			draw_rect(Rect2(position + Vector2(2.0 + sway, 17), Vector2(7, 4)), shadow)
			draw_rect(Rect2(position + Vector2(12.0 + sway, 3), Vector2(5, 3)), light.lightened(0.08))


func _draw_desert_details() -> void:
	var visible := _visible_world_rect()
	for i in range(desert_rocks.size()):
		var point: Vector2 = desert_rocks[i]
		if not visible.has_point(point):
			continue
		draw_rect(Rect2(point + Vector2(2, 5), Vector2(13, 6)), Color("#92784d"))
		draw_rect(Rect2(point + Vector2(2, 2), Vector2(10, 5)), Color("#d4bd82"))
		draw_rect(Rect2(point + Vector2(4, 2), Vector2(5, 2)), Color("#ead6a0"))
		if i % 4 == 0:
			draw_line(point + Vector2(18, 0), point + Vector2(35, 5), Color("#dfc68c"), 2.0)

	for region_index in range(desert_regions.size()):
		var region_center := Vector2(1870.0, 1020.0) if region_index == 0 else Vector2(3960.0, 1850.0)
		for i in range(28):
			var point := region_center + Vector2(float((i * 67) % 420) - 210.0, float((i * 43) % 320) - 160.0)
			if _is_desert_point(point):
				draw_rect(Rect2(point, Vector2(4, 9)), Color("#6b7848"))
				draw_rect(Rect2(point + Vector2(-3, 3), Vector2(10, 3)), Color("#7e8950"))

func _draw_settlements() -> void:
	var visible := _visible_world_rect(180.0)
	for settlement in settlements:
		var center: Vector2 = settlement["center"]
		if not visible.intersects(Rect2(center - Vector2(170.0, 155.0), Vector2(340.0, 310.0))):
			continue
		var race := str(settlement.get("race", "Humain"))
		var house_color: Color = settlement["color"]
		var count := int(settlement["houses"])
		var family_houses: Array[Dictionary] = society.get_family_house_data(villagers, str(settlement.get("name", "")))
		_draw_village_ground(center, race, house_color)
		_draw_village_path(center, count, race)
		for house_index in range(count):
			var angle := TAU * float(house_index) / 6.0
			var offset := Vector2(cos(angle) * 31.0, sin(angle) * 23.0)
			var family_data: Dictionary = {}
			if not family_houses.is_empty():
				family_data = family_houses[house_index % family_houses.size()]
			_draw_village_house(center + offset, house_color, race, house_index, family_data)
		for building_value in settlement.get("buildings", []):
			var building_type := str(building_value)
			var building_position := _get_building_anchor(settlement, building_type)
			_draw_village_building(building_position, building_type, house_color)
		draw_rect(Rect2(center + Vector2(-4.0, -55.0), Vector2(8.0, 8.0)), house_color)
		var population := int(settlement.get("population", 0))
		var stage := _settlement_stage_label(int(settlement.get("level", 1)))
		var village_label := str(settlement["name"]) + " • " + stage + " • " + str(population) + " hab."
		draw_string(ThemeDB.fallback_font, center + Vector2(-70.0, -62.0), village_label, HORIZONTAL_ALIGNMENT_LEFT, 210.0, 14, Color("#fff0ca"))


func _settlement_stage_label(level: int) -> String:
	match level:
		2:
			return "Hameau"
		3:
			return "Village"
		4:
			return "Bourg"
		5:
			return "Petite ville"
	return "Campement"


func _draw_village_ground(center: Vector2, race: String, house_color: Color) -> void:
	# Each settlement has a small, race-specific communal space.
	_draw_ellipse(center + Vector2(0, 22), Vector2(76, 43), Color("#3b6244"))
	_draw_ellipse(center + Vector2(0, 18), Vector2(68, 36), Color("#78945a"))
	draw_rect(Rect2(center + Vector2(-13, 10), Vector2(26, 17)), Color("#bca879"))
	draw_rect(Rect2(center + Vector2(-9, 13), Vector2(18, 11)), Color("#d5c18f"))
	match race:
		"Elfe":
			# Herb beds change from new sprouts to mature plants over time.
			for i in range(4):
				var bed := center + Vector2(-65.0 + float(i % 2) * 23.0, 35.0 + float(i / 2) * 15.0)
				draw_rect(Rect2(bed, Vector2(17, 5)), Color("#765d43"))
				_draw_growing_plants(bed + Vector2(2, 0), 3, 5.0, float(i) * 3.1, Color("#8fc16a"))
			_draw_ellipse(center + Vector2(55, -28), Vector2(8, 5), Color("#6ba5a0"))
		"Orc":
			# Stone-working yard and stacked blocks.
			for i in range(4):
				var block := center + Vector2(48.0 + float(i % 2) * 10.0, 25.0 + float(i / 2) * 8.0)
				draw_rect(Rect2(block, Vector2(9, 7)), Color("#777c75"))
				draw_rect(Rect2(block + Vector2(1, 1), Vector2(6, 2)), Color("#a8aaa0"))
			draw_line(center + Vector2(-65, 45), center + Vector2(-45, 30), Color("#a18a68"), 3.0)
		"Gobelin":
			# Reclaimed timber and mushroom beds.
			for i in range(5):
				var mushroom := center + Vector2(-60.0 + float(i) * 12.0, 39.0 + float(i % 2) * 7.0)
				draw_rect(Rect2(mushroom + Vector2(3, 2), Vector2(2, 5)), Color("#e0d2a6"))
				draw_rect(Rect2(mushroom, Vector2(8, 3)), Color("#c36f75"))
				draw_rect(Rect2(mushroom + Vector2(2, 1), Vector2(2, 1)), Color("#f0d6ad"))
			draw_rect(Rect2(center + Vector2(48, -32), Vector2(15, 4)), Color("#8b6846"))
		_:
			# Human vegetable rows have three visible growth stages.
			for row in range(3):
				draw_line(center + Vector2(-65, 30 + row * 7), center + Vector2(-37, 30 + row * 7), Color("#765b3d"), 2.0)
				_draw_growing_plants(center + Vector2(-63, 25 + row * 7), 4, 7.0, float(row) * 4.0, Color("#86aa54"))
	_draw_ellipse(center + Vector2(-52, -28), Vector2(7, 4), Color("#34583b"))
	draw_rect(Rect2(center + Vector2(-55, -43), Vector2(6, 16)), Color("#725037"))
	draw_rect(Rect2(center + Vector2(-62, -49), Vector2(20, 12)), house_color.darkened(0.10))


func _draw_growing_plants(origin: Vector2, plant_count: int, spacing: float, phase_offset: float, leaf_color: Color) -> void:
	# Each plant advances through seedling, leafy and mature stages on a slow loop.
	# Per-plant offsets prevent every crop from changing at the same instant.
	for i in range(plant_count):
		var cycle := fposmod(water_time + phase_offset + float(i) * 2.3, 24.0)
		var stage := int(cycle / 8.0)
		var plant_position := origin + Vector2(float(i) * spacing, 0.0)
		if stage == 0:
			draw_rect(Rect2(plant_position + Vector2(1, 0), Vector2(2, 2)), leaf_color.darkened(0.18))
		elif stage == 1:
			draw_rect(Rect2(plant_position + Vector2(1, -2), Vector2(2, 4)), leaf_color)
			draw_rect(Rect2(plant_position + Vector2(-1, -1), Vector2(2, 2)), leaf_color.lightened(0.12))
		else:
			draw_rect(Rect2(plant_position + Vector2(1, -4), Vector2(2, 6)), leaf_color)
			draw_rect(Rect2(plant_position + Vector2(-1, -2), Vector2(3, 3)), leaf_color.lightened(0.16))
			draw_rect(Rect2(plant_position + Vector2(2, -2), Vector2(2, 3)), leaf_color.darkened(0.12))


func _draw_village_building(position: Vector2, building_type: String, house_color: Color) -> void:
	# Functional buildings have distinct silhouettes so village progress is readable.
	_draw_ellipse(position + Vector2(14, 22), Vector2(21, 6), Color("#34583b"))
	match building_type:
		"farm":
			# Barn and a small fenced crop patch.
			draw_rect(Rect2(position + Vector2(3, 3), Vector2(23, 17)), Color("#b98b5a"))
			var roof := PackedVector2Array([position + Vector2(0, 7), position + Vector2(14, -3), position + Vector2(29, 7)])
			draw_colored_polygon(roof, Color("#8c5141"))
			draw_rect(Rect2(position + Vector2(11, 11), Vector2(7, 9)), Color("#634632"))
			for row in range(2):
				draw_line(position + Vector2(31, 10 + row * 6), position + Vector2(43, 10 + row * 6), Color("#765b3d"), 2.0)
				for crop in range(3):
					draw_rect(Rect2(position + Vector2(33 + crop * 4, 6 + row * 6), Vector2(2, 4)), Color("#86aa54"))
		"market":
			# Open stall with striped canopy and visible goods.
			draw_rect(Rect2(position + Vector2(4, 8), Vector2(26, 13)), Color("#8b6846"))
			draw_line(position + Vector2(6, 8), position + Vector2(6, 23), Color("#ead8b5"), 2.0)
			draw_line(position + Vector2(28, 8), position + Vector2(28, 23), Color("#ead8b5"), 2.0)
			draw_rect(Rect2(position + Vector2(2, 2), Vector2(30, 7)), house_color)
			for stripe in range(3):
				draw_rect(Rect2(position + Vector2(4 + stripe * 9, 2), Vector2(4, 7)), Color("#ead8b5"))
			draw_rect(Rect2(position + Vector2(10, 13), Vector2(5, 4)), Color("#d6b45e"))
			draw_rect(Rect2(position + Vector2(19, 13), Vector2(6, 4)), Color("#9e6651"))
		"forge":
			# Stone forge with chimney and warm furnace opening.
			draw_rect(Rect2(position + Vector2(4, 8), Vector2(26, 14)), Color("#777c75"))
			draw_rect(Rect2(position + Vector2(7, 10), Vector2(20, 9)), Color("#a8aaa0"))
			draw_rect(Rect2(position + Vector2(22, -5), Vector2(7, 14)), Color("#625b54"))
			draw_rect(Rect2(position + Vector2(10, 14), Vector2(9, 8)), Color("#4b3931"))
			draw_rect(Rect2(position + Vector2(12, 16), Vector2(5, 4)), Color("#e39a4d"))
		"warehouse":
			# Broad storage shed with crates outside.
			draw_rect(Rect2(position + Vector2(3, 5), Vector2(28, 17)), Color("#b49a72"))
			var storage_roof := PackedVector2Array([position + Vector2(0, 7), position + Vector2(17, -2), position + Vector2(34, 7)])
			draw_colored_polygon(storage_roof, Color("#655b50"))
			draw_rect(Rect2(position + Vector2(13, 12), Vector2(8, 10)), Color("#654632"))
			draw_rect(Rect2(position + Vector2(34, 15), Vector2(7, 7)), Color("#987044"))
			draw_line(position + Vector2(34, 18), position + Vector2(41, 18), Color("#d4b47b"), 1.0)
		"workshop":
			# Crafting shed with a workbench and tools.
			draw_rect(Rect2(position + Vector2(4, 5), Vector2(26, 17)), Color("#c3a77c"))
			var workshop_roof := PackedVector2Array([position + Vector2(1, 7), position + Vector2(17, -3), position + Vector2(33, 7)])
			draw_colored_polygon(workshop_roof, house_color.darkened(0.25))
			draw_rect(Rect2(position + Vector2(9, 14), Vector2(16, 4)), Color("#765239"))
			draw_line(position + Vector2(13, 10), position + Vector2(13, 14), Color("#777c75"), 2.0)
			_draw_ellipse(position + Vector2(29, 17), Vector2(3, 3), Color("#d5c18f"))
		"lumber_camp":
			draw_rect(Rect2(position + Vector2(3, 8), Vector2(27, 13)), Color("#9a704a"))
			var lumber_roof := PackedVector2Array([position + Vector2(0, 8), position + Vector2(16, -3), position + Vector2(33, 8)])
			draw_colored_polygon(lumber_roof, Color("#5c4936"))
			for log_index in range(3):
				draw_rect(Rect2(position + Vector2(31, 12 + log_index * 4), Vector2(12, 3)), Color("#b17a47"))
				draw_circle(position + Vector2(43, 13 + log_index * 4), 1.5, Color("#ead1a0"))
		"quarry":
			draw_rect(Rect2(position + Vector2(3, 10), Vector2(28, 12)), Color("#777c75"))
			draw_rect(Rect2(position + Vector2(7, 5), Vector2(10, 8)), Color("#a8aaa0"))
			draw_rect(Rect2(position + Vector2(18, 7), Vector2(12, 7)), Color("#8c928a"))
			draw_line(position + Vector2(8, 4), position + Vector2(23, 1), Color("#5b625c"), 2.0)
			draw_line(position + Vector2(23, 1), position + Vector2(28, 5), Color("#5b625c"), 2.0)
		"watch_post":
			draw_rect(Rect2(position + Vector2(10, 5), Vector2(13, 18)), Color("#9a704a"))
			draw_rect(Rect2(position + Vector2(5, 2), Vector2(23, 5)), Color("#65513d"))
			draw_rect(Rect2(position + Vector2(15, 8), Vector2(4, 5)), Color("#83b5c0"))
			draw_line(position + Vector2(17, 2), position + Vector2(17, -8), Color("#604a36"), 2.0)
			draw_line(position + Vector2(17, -8), position + Vector2(26, -5), Color("#d7c18c"), 2.0)
		"construction_yard":
			draw_rect(Rect2(position + Vector2(3, 9), Vector2(28, 13)), Color("#b99a6b"))
			draw_line(position + Vector2(3, 8), position + Vector2(30, 8), Color("#654632"), 3.0)
			draw_line(position + Vector2(7, 5), position + Vector2(7, 19), Color("#765239"), 2.0)
			draw_line(position + Vector2(26, 5), position + Vector2(26, 19), Color("#765239"), 2.0)
			draw_rect(Rect2(position + Vector2(34, 13), Vector2(8, 8)), Color("#9a704a"))
			draw_line(position + Vector2(34, 13), position + Vector2(42, 21), Color("#d1b07a"), 1.0)
		_:
			draw_rect(Rect2(position + Vector2(4, 5), Vector2(26, 17)), house_color)


func _draw_village_path(center: Vector2, house_count: int, race: String) -> void:
	var path_color := Color("#c4ad7d")
	if race == "Gobelin":
		path_color = Color("#a28a65")
	draw_line(center + Vector2(0, 18), center + Vector2(0, 54), path_color, 8.0)
	draw_line(center + Vector2(-3, 24), center + Vector2(3, 54), Color("#dfc99a"), 2.0)
	for i in range(house_count):
		var angle := TAU * float(i) / 6.0
		var end_point := center + Vector2(cos(angle) * 31.0, sin(angle) * 23.0) + Vector2(8, 10)
		draw_line(center + Vector2(0, 18), end_point, path_color, 5.0)


func _draw_village_house(position: Vector2, house_color: Color, race: String, house_index: int, family_data: Dictionary = {}) -> void:
	var width := 19.0
	var height := 14.0
	var wall := Color("#ead8b5")
	var roof_color := house_color.darkened(0.28)
	_draw_ellipse(position + Vector2(9, 15), Vector2(13, 5), Color("#34583b"))
	match race:
		"Elfe":
			# Curved-looking timber cottage with a leaf canopy roof.
			width = 18.0
			height = 13.0
			wall = Color("#c9d2a1")
			roof_color = Color("#47764c")
			draw_rect(Rect2(position + Vector2(2, 1), Vector2(15, 13)), wall)
			draw_rect(Rect2(position + Vector2(4, 3), Vector2(11, 9)), Color("#a8bd82"))
			var leaf_roof := PackedVector2Array([
				position + Vector2(-2, 5), position + Vector2(4, -5),
				position + Vector2(13, -7), position + Vector2(21, 5),
				position + Vector2(15, 3), position + Vector2(5, 3)
			])
			draw_colored_polygon(leaf_roof, roof_color)
			draw_line(position + Vector2(4, 1), position + Vector2(13, -5), Color("#9fc46b"), 2.0)
		"Orc":
			# Heavy stone walls and a broad, dark roof.
			width = 21.0
			height = 15.0
			wall = Color("#8d9185")
			roof_color = Color("#665b50")
			draw_rect(Rect2(position + Vector2(1, 1), Vector2(19, 14)), wall)
			draw_rect(Rect2(position + Vector2(3, 3), Vector2(15, 10)), Color("#a8a99b"))
			for seam in range(3):
				draw_line(position + Vector2(3, 5 + seam * 4), position + Vector2(17, 5 + seam * 4), Color("#777d75"), 1.0)
			draw_rect(Rect2(position + Vector2(-2, -3), Vector2(24, 6)), roof_color)
			draw_rect(Rect2(position + Vector2(2, -5), Vector2(16, 3)), roof_color.lightened(0.15))
		"Gobelin":
			# Low burrow-like hut with patched timber roof.
			width = 17.0
			height = 12.0
			wall = Color("#b5a17b")
			roof_color = Color("#77604a")
			draw_rect(Rect2(position + Vector2(3, 3), Vector2(13, 11)), wall)
			draw_rect(Rect2(position + Vector2(1, 0), Vector2(17, 5)), roof_color)
			draw_rect(Rect2(position + Vector2(4, -2), Vector2(7, 3)), house_color)
			draw_rect(Rect2(position + Vector2(10, 1), Vector2(5, 3)), Color("#9b7956"))
		_:
			# Human timber-and-plaster cottage with a pitched roof.
			draw_rect(Rect2(position + Vector2(2, 2), Vector2(16, 12)), wall)
			draw_rect(Rect2(position + Vector2(4, 4), Vector2(12, 8)), house_color.lightened(0.28))
			var roof := PackedVector2Array([
				position + Vector2(-2, 4), position + Vector2(10, -7),
				position + Vector2(22, 4)
			])
			draw_colored_polygon(roof, roof_color)
			draw_line(position + Vector2(-1, 4), position + Vector2(10, -7), house_color.lightened(0.25), 2.0)
			draw_line(position + Vector2(10, -7), position + Vector2(21, 4), house_color.darkened(0.42), 2.0)

	# Shared readable details: windows, door and a small roof highlight.
	draw_rect(Rect2(position + Vector2(5, 7), Vector2(3, 3)), Color("#83b5c0"))
	draw_rect(Rect2(position + Vector2(width - 7, 7), Vector2(3, 3)), Color("#83b5c0"))
	draw_rect(Rect2(position + Vector2(width * 0.5 - 1, height - 4), Vector2(3, 5)), Color("#654632"))
	if race == "Gobelin" and house_index % 2 == 0:
		draw_rect(Rect2(position + Vector2(2, 6), Vector2(3, 2)), Color("#d9b26e"))

	# Some human and orc homes have a subtle, animated hearth chimney.
	# The effect is deterministic per house and uses only a handful of draw calls.
	if (race == "Humain" or race == "Orc") and house_index % 2 == 0:
		var chimney_position := position + Vector2(15.0, -6.0)
		if race == "Orc":
			chimney_position.y -= 4.0
		draw_rect(Rect2(chimney_position, Vector2(5.0, 7.0)), Color("#695747"))
		draw_rect(Rect2(chimney_position + Vector2(0.0, 0.0), Vector2(5.0, 2.0)), Color("#473d36"))
		_draw_chimney_smoke(chimney_position + Vector2(2.0, -2.0), house_index)
	_draw_family_house_details(position, family_data)


func _draw_family_house_details(position: Vector2, family_data: Dictionary) -> void:
	if family_data.is_empty():
		return
	var family_id := str(family_data.get("family_id", ""))
	var living_members := int(family_data.get("living_members", 0))
	var generation := int(family_data.get("generation", 1))
	var hue := float(posmod(family_id.hash(), 360)) / 360.0
	var crest_color := Color.from_hsv(hue, 0.48, 0.92)
	# Each lineage receives a persistent roof pennant, making family homes readable.
	draw_line(position + Vector2(10.0, -7.0), position + Vector2(10.0, -18.0), Color("#4c4738"), 1.5)
	var pennant := PackedVector2Array([
		position + Vector2(10.0, -18.0),
		position + Vector2(18.0, -16.0),
		position + Vector2(10.0, -12.0)
	])
	draw_colored_polygon(pennant, crest_color)
	if generation >= 3:
		draw_line(position + Vector2(7.0, -2.0), position + Vector2(13.0, -2.0), Color("#e6c66f"), 1.5)
	if living_members >= 3:
		# A growing household adds a small side room to its original home.
		draw_rect(Rect2(position + Vector2(17.0, 8.0), Vector2(7.0, 7.0)), Color("#b7a17c"))
		draw_rect(Rect2(position + Vector2(16.0, 6.0), Vector2(9.0, 3.0)), crest_color.darkened(0.2))
	if living_members >= 5 or generation >= 4:
		# Older or larger houses gain a raised attic and a second family window.
		draw_rect(Rect2(position + Vector2(5.0, -1.0), Vector2(8.0, 5.0)), Color("#d6c29b"))
		draw_rect(Rect2(position + Vector2(7.0, 0.0), Vector2(4.0, 3.0)), crest_color)
	if generation >= 7:
		var dynasty_crown := PackedVector2Array([
			position + Vector2(5.0, -20.0),
			position + Vector2(7.0, -24.0),
			position + Vector2(10.0, -21.0),
			position + Vector2(13.0, -24.0),
			position + Vector2(16.0, -20.0)
		])
		draw_colored_polygon(dynasty_crown, Color("#e9c86e"))


func _draw_chimney_smoke(origin: Vector2, house_index: int) -> void:
	# Three staggered puffs rise and fade; no particles or per-frame state are allocated.
	var phase_seed := float(house_index) * 1.73 + origin.x * 0.013 + origin.y * 0.009
	var cycle := fposmod(water_time + phase_seed, 3.6)
	for puff_index in range(3):
		var age := fposmod(cycle + float(puff_index) * 1.2, 3.6)
		if age > 2.4:
			continue
		var drift := sin(age * 1.8 + phase_seed * 0.7) * 1.8 + age * 1.2
		var rise := age * 3.5
		var alpha := 0.22 * (1.0 - age / 2.4)
		var puff_size: float = 2.0 + floor(age)
		var smoke_color := Color(0.78, 0.82, 0.79, alpha)
		draw_rect(Rect2(origin + Vector2(drift, -rise), Vector2(puff_size, puff_size)), smoke_color)


func _draw_resource_nodes() -> void:
	var visible := _visible_world_rect(55.0)
	for node in resource_nodes:
		var position: Vector2 = node["position"]
		if not visible.has_point(position):
			continue
		var node_type := str(node["type"])
		var amount := float(node["amount"])
		var maximum := maxf(1.0, float(node["max_amount"]))
		match node_type:
			"wood":
				_draw_ellipse(position + Vector2(5, 9), Vector2(13, 4), Color("#31553a"))
				draw_rect(Rect2(position + Vector2(-7, 1), Vector2(14, 4)), Color("#a77948"))
				draw_rect(Rect2(position + Vector2(-4, -2), Vector2(12, 4)), Color("#c18a50"))
				draw_rect(Rect2(position + Vector2(0, -15), Vector2(6, 15)), Color("#765037"))
				draw_rect(Rect2(position + Vector2(-5, -20), Vector2(16, 10)), Color("#39794b"))
				draw_rect(Rect2(position + Vector2(-2, -25), Vector2(10, 8)), Color("#5b9854"))
			"stone":
				_draw_ellipse(position + Vector2(4, 8), Vector2(14, 4), Color("#465447"))
				draw_rect(Rect2(position + Vector2(-8, 0), Vector2(12, 8)), Color("#858b82"))
				draw_rect(Rect2(position + Vector2(1, -3), Vector2(13, 11)), Color("#9da198"))
				draw_rect(Rect2(position + Vector2(4, -6), Vector2(6, 4)), Color("#c0c1b1"))
			"food":
				draw_rect(Rect2(position + Vector2(-12, 3), Vector2(26, 9)), Color("#765b3d"))
				for row in range(2):
					draw_line(position + Vector2(-10, 5 + row * 5), position + Vector2(12, 5 + row * 5), Color("#c1a16d"), 1.5)
					for plant in range(4):
						var plant_position := position + Vector2(-8 + plant * 6, 4 + row * 5)
						draw_rect(Rect2(plant_position + Vector2(1, -5), Vector2(2, 6)), Color("#79a951"))
						draw_rect(Rect2(plant_position + Vector2(-1, -3), Vector2(3, 2)), Color("#a6c66b"))
		draw_rect(Rect2(position + Vector2(-10, 17), Vector2(22, 3)), Color("#253c32"))
		draw_rect(Rect2(position + Vector2(-10, 17), Vector2(22.0 * amount / maximum, 3)), Color("#d8c27d"))


func _draw_villagers() -> void:
	var visible := _visible_world_rect(24.0)
	for villager in villagers:
		if visible.has_point(villager.position):
			_draw_villager(villager)


func _draw_wedding_ceremonies() -> void:
	for event in society.get_wedding_events():
		var center: Vector2 = event.get("position", Vector2.ZERO)
		var duration := maxf(0.1, float(event.get("duration", 18.0)))
		var remaining := clampf(float(event.get("remaining", 0.0)), 0.0, duration)
		var progress := 1.0 - remaining / duration
		var pulse := 0.5 + 0.5 * sin(water_time * 5.0)
		var fade := clampf(minf(progress * 5.0, remaining / 3.0), 0.0, 1.0)
		var petal_color := Color("#f1d5a5")
		petal_color.a = fade
		var gold_color := Color("#f4d16d")
		gold_color.a = fade
		# A small flower arch and a ceremonial carpet mark the wedding site.
		_draw_ellipse(center + Vector2(0.0, 8.0), Vector2(34.0, 13.0), Color(0.16, 0.24, 0.16, 0.45 * fade))
		draw_line(center + Vector2(-22.0, 1.0), center + Vector2(-22.0, -23.0), petal_color, 3.0)
		draw_line(center + Vector2(22.0, 1.0), center + Vector2(22.0, -23.0), petal_color, 3.0)
		draw_line(center + Vector2(-22.0, -23.0), center + Vector2(-13.0, -34.0), petal_color, 3.0)
		draw_line(center + Vector2(-13.0, -34.0), center + Vector2(0.0, -38.0), petal_color, 3.0)
		draw_line(center + Vector2(0.0, -38.0), center + Vector2(13.0, -34.0), petal_color, 3.0)
		draw_line(center + Vector2(13.0, -34.0), center + Vector2(22.0, -23.0), petal_color, 3.0)
		for side in [-1.0, 1.0]:
			for flower_index in range(3):
				var flower_position := center + Vector2(side * (18.0 + float(flower_index % 2) * 5.0), -7.0 - float(flower_index) * 8.0)
				draw_rect(Rect2(flower_position, Vector2(4.0, 4.0)), Color("#e9b7bd", fade))
				draw_rect(Rect2(flower_position + Vector2(1.0, 1.0), Vector2(2.0, 2.0)), gold_color)
		# Two linked golden rings and a floating pixel heart identify the event.
		var ring_y := center.y - 49.0 - pulse * 2.0
		draw_arc(center + Vector2(-5.0, ring_y), 5.0, 0.0, TAU, 12, gold_color, 2.0)
		draw_arc(center + Vector2(5.0, ring_y), 5.0, 0.0, TAU, 12, gold_color, 2.0)
		var heart_position := center + Vector2(-3.0, -65.0 - pulse * 5.0)
		draw_rect(Rect2(heart_position, Vector2(3.0, 3.0)), Color("#e88b9b", fade))
		draw_rect(Rect2(heart_position + Vector2(6.0, 0.0), Vector2(3.0, 3.0)), Color("#e88b9b", fade))
		draw_rect(Rect2(heart_position + Vector2(2.0, 3.0), Vector2(8.0, 3.0)), Color("#e88b9b", fade))
		draw_rect(Rect2(heart_position + Vector2(4.0, 6.0), Vector2(4.0, 3.0)), Color("#e88b9b", fade))
		draw_string(ThemeDB.fallback_font, center + Vector2(-62.0, -75.0), "MARIAGE", HORIZONTAL_ALIGNMENT_LEFT, 124.0, 11, Color(1.0, 0.91, 0.68, fade))


func _draw_villager(villager) -> void:
	# Each inhabitant uses a real pixel texture region from the generated atlas.
	# Two frames are used only while moving; idle inhabitants keep a stable pose.
	var race_index := 0
	match villager.race:
		"Elfe":
			race_index = 1
		"Orc":
			race_index = 2
		"Gobelin":
			race_index = 3

	var direction_index := 0
	if villager.facing_direction == Vector2.LEFT:
		direction_index = 1
	elif villager.facing_direction == Vector2.RIGHT:
		direction_index = 2
	elif villager.facing_direction == Vector2.UP:
		direction_index = 3

	var frame_index := 0
	if villager.is_moving or villager.is_working:
		frame_index = int(floor(water_time * 7.0 + float(villager.identifier) * 0.5)) % 2

	var source := Rect2(
		Vector2((race_index * 2 + frame_index) * 16, direction_index * 20),
		Vector2(16, 20)
	)
	# A compact ground shadow anchors each sprite without adding scene nodes.
	draw_rect(Rect2(villager.position + Vector2(-6.0, 5.0), Vector2(12.0, 3.0)), Color(0.12, 0.16, 0.12, 0.28))
	var destination := Rect2(villager.position - Vector2(16, 32), Vector2(32, 40))
	draw_texture_rect_region(villager_atlas, destination, source, Color.WHITE, false, true)
	_draw_villager_action(villager)
	_draw_carried_resource(villager)


func _draw_villager_action(villager) -> void:
	var action := str(villager.work_animation)
	match action:
		"chop":
			action = "chopping"
		"farm":
			action = "cultivating"
		"forge":
			action = "forging"
		"build":
			action = "building"
		"mine":
			action = "mining"
		"trade":
			action = "trading"
		"craft":
			action = "building"
	if action.is_empty() or action == "idle" or action == "carry":
		return
	var phase := sin(water_time * 10.0 + float(villager.identifier) * 1.7)
	var hand: Vector2 = villager.position + Vector2(23.0, -18.0)
	match action:
		"chopping":
			var axe_tip: Vector2 = hand + Vector2(7.0 + phase * 4.0, -9.0 + absf(phase) * 3.0)
			draw_line(hand, axe_tip, Color("#765239"), 2.0)
			draw_rect(Rect2(axe_tip + Vector2(-2.0, -2.0), Vector2(6.0, 3.0)), Color("#b7c1b1"))
		"cultivating":
			var hoe_tip: Vector2 = hand + Vector2(8.0 + phase * 3.0, 5.0)
			draw_line(hand, hoe_tip, Color("#765239"), 2.0)
			draw_line(hoe_tip, hoe_tip + Vector2(5, 0), Color("#c0b99f"), 2.0)
			draw_rect(Rect2(villager.position + Vector2(24, -4), Vector2(3, 3)), Color("#9ac66b"))
		"forging":
			draw_rect(Rect2(villager.position + Vector2(22, -2), Vector2(10, 5)), Color("#6b6257"))
			draw_line(hand, hand + Vector2(5.0, -8.0 + phase * 3.0), Color("#765239"), 3.0)
			if int(water_time * 12.0 + float(villager.identifier)) % 3 == 0:
				draw_line(villager.position + Vector2(29, -12), villager.position + Vector2(34, -17), Color("#f0c66d"), 2.0)
				draw_rect(Rect2(villager.position + Vector2(34, -10), Vector2(3, 3)), Color("#f0c66d"))
		"building":
			draw_rect(Rect2(villager.position + Vector2(22, 1), Vector2(8, 7)), Color("#b99a6b"))
			draw_line(hand, hand + Vector2(7.0, -7.0 + phase * 3.0), Color("#765239"), 3.0)
			draw_rect(Rect2(villager.position + Vector2(28, -9), Vector2(5, 3)), Color("#b7c1b1"))
		"mining":
			var pick_tip: Vector2 = hand + Vector2(9.0, -8.0 + phase * 3.0)
			draw_line(hand, pick_tip, Color("#765239"), 2.0)
			draw_line(pick_tip + Vector2(-4, -2), pick_tip + Vector2(5, 2), Color("#b7c1b1"), 2.0)
		"trading":
			draw_rect(Rect2(villager.position + Vector2(23, -4), Vector2(7, 6)), Color("#d6b45e"))
			draw_rect(Rect2(villager.position + Vector2(31, -4), Vector2(5, 6)), Color("#9e6651"))
		"scouting":
			draw_line(hand, hand + Vector2(8, -7), Color("#765239"), 2.0)
			draw_rect(Rect2(hand + Vector2(6, -11), Vector2(4, 4)), Color("#d7c18c"))


func _draw_carried_resource(villager) -> void:
	if float(villager.carried_amount) <= 0.0:
		return
	var marker_position: Vector2 = villager.position + Vector2(21.0, -33.0)
	match str(villager.carried_resource):
		"wood":
			draw_rect(Rect2(marker_position, Vector2(9, 4)), Color("#b17a47"))
			draw_line(marker_position + Vector2(2, 1), marker_position + Vector2(7, 1), Color("#e0bd80"), 1.0)
		"stone", "materials":
			draw_rect(Rect2(marker_position, Vector2(8, 6)), Color("#9da198"))
			draw_rect(Rect2(marker_position + Vector2(2, -2), Vector2(4, 3)), Color("#c0c1b1"))
		"food":
			draw_rect(Rect2(marker_position + Vector2(2, 1), Vector2(4, 6)), Color("#8b6846"))
			draw_rect(Rect2(marker_position, Vector2(8, 3)), Color("#8fb85a"))


func _draw_coast_foam() -> void:
	for i in range(36):
		var index := int(float(i) / 36.0 * float(continent_outline.size()))
		var next_index := (index + 1) % continent_outline.size()
		var point: Vector2 = continent_outline[index].lerp(continent_outline[next_index], 0.5)
		var normal := (point - WORLD_CENTER).normalized()
		var pulse := sin(water_time * 1.8 + float(i) * 1.4) * 2.0
		var foam := point + normal * (7.0 + pulse)
		var foam_color := Color("#f4e4bd")
		foam_color.a = 0.45 + 0.2 * sin(water_time * 2.0 + float(i))
		draw_rect(Rect2(foam, Vector2(7.0, 3.0)), foam_color)


func _draw_birds() -> void:
	var visible := _visible_world_rect(60.0)
	for i in range(bird_origins.size()):
		var base: Vector2 = bird_origins[i]
		if not visible.has_point(base):
			continue
		var x := fposmod(base.x + water_time * (12.0 + float(i) * 2.0), WORLD_SIZE.x)
		var y := base.y + sin(water_time * 1.1 + float(i) * 2.0) * 8.0
		var flap := sin(water_time * 6.0 + float(i) * 1.6) * 3.0
		draw_line(Vector2(x - 6.0, y + flap), Vector2(x, y), Color("#24495a"), 2.0)
		draw_line(Vector2(x, y), Vector2(x + 6.0, y + flap), Color("#24495a"), 2.0)


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(24):
		var angle := TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)


func _setup_ambience() -> void:
	var stream := AudioStreamWAV.new()
	var sample_count := int(AMBIENCE_SAMPLE_RATE * AMBIENCE_DURATION)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)

	for i in range(sample_count):
		var t := float(i) / float(AMBIENCE_SAMPLE_RATE)
		var surf := sin(TAU * (2.0 / 6.0) * t) * 0.12
		surf += sin(TAU * (4.0 / 6.0) * t + 0.8) * 0.055
		surf += sin(TAU * (8.0 / 6.0) * t + 1.7) * 0.025
		var wind := sin(TAU * (1.0 / 6.0) * t + 0.4) * 0.045
		wind += sin(TAU * (3.0 / 6.0) * t + 2.1) * 0.025
		var gentle_rustle := sin(TAU * 18.0 / 6.0 * t) * sin(TAU * (1.0 / 6.0) * t) * 0.018
		var bird_calls := sin(TAU * 660.0 * t) * 0.012 * maxf(0.0, sin(TAU * (2.0 / 6.0) * t))
		bird_calls += sin(TAU * 880.0 * t + 0.5) * 0.008 * maxf(0.0, sin(TAU * (1.0 / 6.0) * t + 1.0))
		var insect_tone := sin(TAU * 1320.0 * t) * 0.004 * (0.5 + 0.5 * sin(TAU * (1.0 / 6.0) * t))
		var sample := clampf(surf + wind + gentle_rustle + bird_calls + insect_tone, -0.35, 0.35)
		pcm.encode_s16(i * 2, int(sample * 32767.0))

	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = AMBIENCE_SAMPLE_RATE
	stream.stereo = false
	stream.data = pcm
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count

	ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "ContinentAmbience"
	ambience_player.stream = stream
	ambience_player.volume_db = -17.0
	add_child(ambience_player)
	ambience_player.play()
