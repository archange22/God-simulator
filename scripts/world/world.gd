extends Node2D

## Large procedural mainland. The visible camera window is only one region of a much wider world.

const VIEW_SIZE := Vector2(960.0, 540.0)
const START_CAMERA := Vector2(920.0, 1120.0)
const DETAIL_SEED := 29112026
const WATER_REDRAW_INTERVAL := 0.05
const AMBIENCE_SAMPLE_RATE := 22050
const AMBIENCE_DURATION := 6.0
const MIN_CAMERA_ZOOM := 0.55
const MAX_CAMERA_ZOOM := 1.8
const VillagerAgent = preload("res://scripts/characters/villager.gd")
const SocietySystem = preload("res://scripts/society/society_system.gd")

var continent_outline := PackedVector2Array()
var grass_details: Array[Vector2] = []
var dry_grass_details: Array[Vector2] = []
var tree_details: Array[Vector2] = []
var bush_details: Array[Vector2] = []
var rock_details: Array[Vector2] = []
var wave_details: Array[Vector2] = []
var leaf_details: Array[Vector2] = []
var water_time := 0.0
var redraw_accumulator := 0.0
var ambience_player: AudioStreamPlayer
var world_camera: Camera2D
var villagers: Array = []
var settlements: Array[Dictionary] = []
var founding_chronicle: Array[Dictionary] = []
var society = SocietySystem.new()
var touch_positions: Dictionary = {}
var previous_pinch_distance := 0.0


func _ready() -> void:
	_build_continent_outline()
	_build_villagers()
	society.assign_society(villagers)
	settlements = society.create_settlements()
	_build_decoration()
	_setup_camera()
	if DisplayServer.get_name() != "headless":
		_setup_ambience()
	founding_chronicle = society.get_chronicle()
	queue_redraw()


func _exit_tree() -> void:
	if ambience_player != null:
		ambience_player.stop()
		ambience_player.stream = null


func _process(delta: float) -> void:
	var settlement_region := Rect2(Vector2(690.0, 820.0), Vector2(1000.0, 820.0))
	for villager in villagers:
		villager.advance(delta, settlement_region)
	society.advance_society(villagers, delta, settlements)
	redraw_accumulator += delta
	if redraw_accumulator >= WATER_REDRAW_INTERVAL:
		water_time += redraw_accumulator
		redraw_accumulator = 0.0
		queue_redraw()


func _build_continent_outline() -> void:
	# The landmass continues beyond the northern, eastern and southern map limits.
	# Only its irregular western coastline is visible near the starting settlements.
	continent_outline = PackedVector2Array([
		Vector2(540.0, -500.0),
		Vector2(2800.0, -500.0),
		Vector2(3550.0, -200.0),
		Vector2(4100.0, 250.0),
		Vector2(4550.0, 1000.0),
		Vector2(4400.0, 1900.0),
		Vector2(3900.0, 2600.0),
		Vector2(3250.0, 3100.0),
		Vector2(2300.0, 3400.0),
		Vector2(-300.0, 3400.0),
		Vector2(250.0, 2940.0),
		Vector2(390.0, 2700.0),
		Vector2(205.0, 2490.0),
		Vector2(470.0, 2280.0),
		Vector2(260.0, 2040.0),
		Vector2(450.0, 1840.0),
		Vector2(270.0, 1610.0),
		Vector2(560.0, 1420.0),
		Vector2(330.0, 1210.0),
		Vector2(560.0, 1010.0),
		Vector2(380.0, 820.0),
		Vector2(620.0, 620.0),
		Vector2(420.0, 410.0),
		Vector2(680.0, 210.0)
	])


func _build_decoration() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = DETAIL_SEED
	grass_details.clear()
	dry_grass_details.clear()
	tree_details.clear()
	bush_details.clear()
	rock_details.clear()
	wave_details.clear()
	leaf_details.clear()

	var attempts := 0
	while grass_details.size() < 820 and attempts < 5000:
		attempts += 1
		var candidate := Vector2(rng.randf_range(620.0, 3900.0), rng.randf_range(-100.0, 2850.0))
		if _is_land(candidate):
			grass_details.append(candidate)

	var forest_centers: Array[Vector2] = [
		Vector2(1260.0, 690.0),
		Vector2(1550.0, 1120.0),
		Vector2(2060.0, 880.0),
		Vector2(2700.0, 1460.0),
		Vector2(1450.0, 1910.0),
		Vector2(3260.0, 760.0),
		Vector2(3500.0, 2200.0)
	]
	for i in range(165):
		var forest_center: Vector2 = forest_centers[i % forest_centers.size()]
		var angle := rng.randf_range(0.0, TAU)
		var radius := sqrt(rng.randf()) * rng.randf_range(110.0, 260.0)
		var tree_position := forest_center + Vector2(cos(angle), sin(angle)) * radius
		if _is_land(tree_position):
			tree_details.append(tree_position)

	attempts = 0
	while bush_details.size() < 115 and attempts < 1000:
		attempts += 1
		var candidate := Vector2(rng.randf_range(650.0, 3800.0), rng.randf_range(0.0, 2800.0))
		if _is_land(candidate):
			bush_details.append(candidate)

	attempts = 0
	while rock_details.size() < 105 and attempts < 1000:
		attempts += 1
		var candidate := Vector2(rng.randf_range(650.0, 3900.0), rng.randf_range(0.0, 2900.0))
		if _is_land(candidate):
			rock_details.append(candidate)

	for i in range(66):
		var dry_position := Vector2(1760.0 + rng.randf_range(-180.0, 180.0), 1850.0 + rng.randf_range(-110.0, 110.0))
		if _is_land(dry_position):
			dry_grass_details.append(dry_position)

	for i in range(95):
		var candidate := Vector2(rng.randf_range(80.0, 690.0), rng.randf_range(0.0, 2900.0))
		if not _is_land(candidate):
			wave_details.append(candidate)

	for i in range(28):
		if not tree_details.is_empty():
			leaf_details.append(tree_details[rng.randi_range(0, tree_details.size() - 1)])


func _is_land(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point, continent_outline)


func _build_villagers() -> void:
	villagers.clear()
	var residents := [
		{"id": 0, "name": "Aren", "race": "Humain", "position": Vector2(960.0, 1060.0), "skin": Color("#d9a477"), "clothes": Color("#4c78a8"), "hair": Color("#49352b"), "curiosity": 0.72, "sociability": 0.82, "courage": 0.48},
		{"id": 1, "name": "Mira", "race": "Humaine", "position": Vector2(1010.0, 1095.0), "skin": Color("#efc39a"), "clothes": Color("#a85d55"), "hair": Color("#563b2d"), "curiosity": 0.58, "sociability": 0.91, "courage": 0.52},
		{"id": 2, "name": "Elyra", "race": "Elfe", "position": Vector2(805.0, 935.0), "skin": Color("#e3c6a0"), "clothes": Color("#4e8a62"), "hair": Color("#d5bd75"), "curiosity": 0.96, "sociability": 0.55, "courage": 0.62},
		{"id": 3, "name": "Thalen", "race": "Elfe", "position": Vector2(855.0, 980.0), "skin": Color("#c99d79"), "clothes": Color("#477c78"), "hair": Color("#8b6947"), "curiosity": 0.88, "sociability": 0.66, "courage": 0.7},
		{"id": 4, "name": "Gor", "race": "Orc", "position": Vector2(1160.0, 1165.0), "skin": Color("#83a65d"), "clothes": Color("#80533d"), "hair": Color("#352f2b"), "curiosity": 0.42, "sociability": 0.48, "courage": 0.94},
		{"id": 5, "name": "Usha", "race": "Orc", "position": Vector2(1210.0, 1210.0), "skin": Color("#9bb66b"), "clothes": Color("#8c6847"), "hair": Color("#49352b"), "curiosity": 0.51, "sociability": 0.73, "courage": 0.88},
		{"id": 6, "name": "Pip", "race": "Gobelin", "position": Vector2(1080.0, 1290.0), "skin": Color("#91b66a"), "clothes": Color("#9271a6"), "hair": Color("#51433a"), "curiosity": 0.93, "sociability": 0.61, "courage": 0.31}
	]
	for resident in residents:
		var villager = VillagerAgent.new()
		villager.setup(resident)
		villagers.append(villager)


func _setup_camera() -> void:
	world_camera = Camera2D.new()
	world_camera.name = "ContinentCamera"
	world_camera.position = START_CAMERA
	world_camera.zoom = Vector2.ONE
	world_camera.position_smoothing_enabled = false
	add_child(world_camera)
	world_camera.make_current()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			touch_positions[event.index] = event.position
		else:
			touch_positions.erase(event.index)
			if touch_positions.size() < 2:
				previous_pinch_distance = 0.0
	elif event is InputEventScreenDrag:
		if touch_positions.has(event.index):
			touch_positions[event.index] = event.position
		if touch_positions.size() >= 2:
			var touch_ids: Array = touch_positions.keys()
			var first_touch: Vector2 = touch_positions[touch_ids[0]]
			var second_touch: Vector2 = touch_positions[touch_ids[1]]
			var pinch_distance := first_touch.distance_to(second_touch)
			if previous_pinch_distance > 0.0 and pinch_distance > 0.0:
				_zoom_camera(previous_pinch_distance / pinch_distance)
			previous_pinch_distance = pinch_distance
		else:
			world_camera.position -= event.relative / world_camera.zoom.x
			_clamp_camera()
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(0.9)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(1.1)
	elif event is InputEventMouseMotion:
		if (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			world_camera.position -= event.relative / world_camera.zoom.x
			_clamp_camera()


func _zoom_camera(factor: float) -> void:
	var next_zoom := clampf(world_camera.zoom.x * factor, MIN_CAMERA_ZOOM, MAX_CAMERA_ZOOM)
	world_camera.zoom = Vector2.ONE * next_zoom
	_clamp_camera()


func _clamp_camera() -> void:
	world_camera.position.x = clampf(world_camera.position.x, -100.0, 4500.0)
	world_camera.position.y = clampf(world_camera.position.y, -300.0, 3300.0)


func _draw() -> void:
	_draw_ocean()
	_draw_continent()
	_draw_rivers_and_lakes()
	_draw_mountains()
	_draw_ground_details()
	_draw_trees()
	_draw_bushes()
	_draw_small_rocks()
	_draw_coast_foam()
	_draw_birds()
	_draw_falling_leaves()
	_draw_settlements()
	_draw_villagers()
	_draw_economy_hud()


func _draw_ocean() -> void:
	draw_rect(Rect2(Vector2(-1000.0, -1000.0), Vector2(6500.0, 5000.0)), Color("#205b75"))
	for i in range(wave_details.size()):
		var base: Vector2 = wave_details[i]
		var drift := fposmod(base.x + water_time * (5.0 + float(i % 5) * 1.7), 760.0) - 30.0
		var wave_color := Color("#438da0") if i % 4 == 0 else Color("#2d788e")
		draw_rect(Rect2(Vector2(drift, base.y), Vector2(20.0, 3.0)), wave_color)
		draw_rect(Rect2(Vector2(drift + 6.0, base.y + 4.0), Vector2(10.0, 2.0)), wave_color.darkened(0.12))


func _draw_continent() -> void:
	draw_colored_polygon(_offset_outline(Vector2(0.0, 14.0)), Color("#123f4b"))
	draw_colored_polygon(continent_outline, Color("#5a884b"))
	_closed_line(continent_outline, Color("#a98658"), 13.0)
	_closed_line(continent_outline, Color("#e6cc91"), 5.0)

	# Broad terrain regions give the mainland a changing palette rather than one flat field.
	_draw_ellipse(Vector2(1190.0, 780.0), Vector2(560.0, 310.0), Color("#648f4e"))
	_draw_ellipse(Vector2(2180.0, 1150.0), Vector2(680.0, 430.0), Color("#4f7f49"))
	_draw_ellipse(Vector2(3050.0, 1850.0), Vector2(620.0, 510.0), Color("#668a4a"))
	_draw_ellipse(Vector2(1260.0, 2030.0), Vector2(490.0, 310.0), Color("#8e9a54"))
	_draw_ellipse(Vector2(1810.0, 1850.0), Vector2(390.0, 250.0), Color("#a58a56"))
	_draw_ellipse(Vector2(3300.0, 530.0), Vector2(430.0, 270.0), Color("#537d4b"))


func _draw_rivers_and_lakes() -> void:
	var main_river := PackedVector2Array([
		Vector2(1510.0, -80.0), Vector2(1570.0, 170.0), Vector2(1470.0, 370.0),
		Vector2(1590.0, 560.0), Vector2(1450.0, 740.0), Vector2(1500.0, 900.0),
		Vector2(1320.0, 1030.0), Vector2(1380.0, 1180.0), Vector2(1210.0, 1300.0),
		Vector2(1160.0, 1450.0), Vector2(960.0, 1590.0), Vector2(760.0, 1740.0),
		Vector2(540.0, 1900.0)
	])
	draw_polyline(main_river, Color("#356b72"), 22.0, false)
	draw_polyline(main_river, Color("#4d9aa0"), 15.0, false)
	draw_polyline(main_river, Color("#7bc0b5"), 2.0, false)

	var eastern_river := PackedVector2Array([
		Vector2(2860.0, 500.0), Vector2(2710.0, 720.0), Vector2(2570.0, 900.0),
		Vector2(2390.0, 1040.0), Vector2(2240.0, 1270.0), Vector2(2050.0, 1450.0),
		Vector2(1840.0, 1580.0)
	])
	draw_polyline(eastern_river, Color("#356b72"), 19.0, false)
	draw_polyline(eastern_river, Color("#4d9aa0"), 12.0, false)

	_draw_ellipse(Vector2(1810.0, 1080.0), Vector2(100.0, 64.0), Color("#356b72"))
	_draw_ellipse(Vector2(1810.0, 1075.0), Vector2(88.0, 54.0), Color("#4d9aa0"))
	_draw_ellipse(Vector2(2640.0, 1680.0), Vector2(145.0, 92.0), Color("#356b72"))
	_draw_ellipse(Vector2(2640.0, 1675.0), Vector2(132.0, 82.0), Color("#4d9aa0"))


func _draw_mountains() -> void:
	# A long mountain chain forms a natural boundary between the western plains and the interior.
	var peaks: Array[Dictionary] = [
		{"p": Vector2(1870.0, 650.0), "w": 190.0, "h": 165.0},
		{"p": Vector2(2070.0, 620.0), "w": 230.0, "h": 230.0},
		{"p": Vector2(2310.0, 680.0), "w": 210.0, "h": 190.0},
		{"p": Vector2(2530.0, 610.0), "w": 250.0, "h": 260.0},
		{"p": Vector2(2790.0, 720.0), "w": 220.0, "h": 205.0},
		{"p": Vector2(2990.0, 800.0), "w": 200.0, "h": 160.0},
		{"p": Vector2(1640.0, 790.0), "w": 155.0, "h": 120.0}
	]
	for peak in peaks:
		_draw_mountain_peak(peak["p"], float(peak["w"]), float(peak["h"]))


func _draw_mountain_peak(base: Vector2, width: float, height: float) -> void:
	var summit := base + Vector2(0.0, -height)
	var left := base + Vector2(-width * 0.5, 0.0)
	var right := base + Vector2(width * 0.5, 0.0)
	var mountain := PackedVector2Array([left, summit, right])
	draw_colored_polygon(mountain, Color("#6b7468"))
	var sunlit_face := PackedVector2Array([
		left, summit, base + Vector2(width * 0.08, 0.0), base + Vector2(-width * 0.08, height * 0.12)
	])
	draw_colored_polygon(sunlit_face, Color("#8c927b"))
	var snow := PackedVector2Array([
		summit,
		summit + Vector2(-width * 0.12, height * 0.22),
		summit + Vector2(-width * 0.025, height * 0.17),
		summit + Vector2(width * 0.08, height * 0.25)
	])
	draw_colored_polygon(snow, Color("#d9ddc8"))
	draw_line(left, right, Color("#4b5c50"), 3.0)


func _draw_ground_details() -> void:
	for i in range(grass_details.size()):
		var position: Vector2 = grass_details[i]
		var grass_color := Color("#82ae60") if i % 5 == 0 else Color("#477b43")
		draw_rect(Rect2(position, Vector2(3.0, 3.0)), grass_color)
		if i % 17 == 0:
			draw_rect(Rect2(position + Vector2(3.0, -2.0), Vector2(2.0, 2.0)), Color("#a3bf6c"))

	for position in dry_grass_details:
		draw_rect(Rect2(position, Vector2(3.0, 6.0)), Color("#b7a06a"))
		draw_rect(Rect2(position + Vector2(3.0, 1.0), Vector2(2.0, 5.0)), Color("#8e8950"))


func _draw_trees() -> void:
	for i in range(tree_details.size()):
		var position: Vector2 = tree_details[i]
		var phase := water_time * (1.15 + float(i % 4) * 0.09) + float(i) * 1.73
		var sway := sin(phase) * (1.1 + float(i % 3) * 0.25)
		_draw_tree(position, i % 3, sway)


func _draw_tree(position: Vector2, variant: int, sway: float) -> void:
	_draw_ellipse(position + Vector2(9.0, 21.0), Vector2(15.0, 6.0), Color("#34583b"))
	draw_rect(Rect2(position + Vector2(6.0, 12.0), Vector2(6.0, 12.0)), Color("#765033"))
	var canopy_color := Color("#286344")
	if variant == 1:
		canopy_color = Color("#34734a")
	elif variant == 2:
		canopy_color = Color("#3d8050")
	draw_rect(Rect2(position + Vector2(sway * 0.45, 6.0), Vector2(19.0, 13.0)), canopy_color)
	draw_rect(Rect2(position + Vector2(4.0 + sway, 1.0), Vector2(13.0, 18.0)), canopy_color)
	draw_rect(Rect2(position + Vector2(4.0 + sway * 1.2, 4.0), Vector2(6.0, 6.0)), Color("#83b968"))
	draw_rect(Rect2(position + Vector2(13.0 + sway * 0.8, 10.0), Vector2(4.0, 5.0)), Color("#24583c"))
	draw_rect(Rect2(position + Vector2(2.0 + sway * 0.5, 15.0), Vector2(5.0, 3.0)), canopy_color.lightened(0.08))


func _draw_bushes() -> void:
	for i in range(bush_details.size()):
		var position: Vector2 = bush_details[i]
		var bush_color := Color("#3b7544") if i % 2 == 0 else Color("#477f49")
		draw_rect(Rect2(position, Vector2(10.0, 7.0)), bush_color)
		draw_rect(Rect2(position + Vector2(3.0, -3.0), Vector2(7.0, 8.0)), bush_color)
		draw_rect(Rect2(position + Vector2(2.0, 0.0), Vector2(3.0, 2.0)), Color("#83ad5d"))


func _draw_small_rocks() -> void:
	for position in rock_details:
		draw_rect(Rect2(position + Vector2(1.0, 3.0), Vector2(10.0, 6.0)), Color("#405b49"))
		draw_rect(Rect2(position, Vector2(9.0, 6.0)), Color("#929783"))
		draw_rect(Rect2(position + Vector2(1.0, 0.0), Vector2(5.0, 2.0)), Color("#c4c3a5"))


func _draw_coast_foam() -> void:
	for i in range(1, continent_outline.size(), 2):
		var position: Vector2 = continent_outline[i]
		var pulse := sin(water_time * 1.7 + float(i) * 1.9) * 1.5
		var foam_color := Color("#f4e4bd")
		foam_color.a = 0.48 + 0.22 * sin(water_time * 2.0 + float(i))
		draw_rect(Rect2(position + Vector2(pulse, 0.0), Vector2(5.0, 2.0)), foam_color)


func _draw_birds() -> void:
	for i in range(5):
		var x := fposmod(620.0 + float(i) * 410.0 + water_time * (15.0 + float(i) * 3.0), 3900.0)
		var y := 180.0 + float(i % 3) * 210.0 + sin(water_time * 1.3 + float(i) * 2.0) * 5.0
		var flap := sin(water_time * 7.0 + float(i) * 1.7) * 3.0
		var bird_color := Color("#183e4c")
		draw_line(Vector2(x - 6.0, y + flap), Vector2(x, y), bird_color, 2.0)
		draw_line(Vector2(x, y), Vector2(x + 6.0, y + flap), bird_color, 2.0)


func _draw_falling_leaves() -> void:
	for i in range(leaf_details.size()):
		var base: Vector2 = leaf_details[i]
		var fall := fposmod(water_time * (10.0 + float(i % 3) * 2.0) + float(i) * 29.0, 72.0)
		var x := base.x + sin(water_time * 2.2 + float(i)) * 8.0
		var y := base.y + fall
		draw_rect(Rect2(Vector2(x, y), Vector2(3.0, 2.0)), Color("#b6a34f"))


func _draw_settlements() -> void:
	for settlement in settlements:
		var center: Vector2 = settlement["center"]
		var house_color: Color = settlement["color"]
		var count := int(settlement["houses"])
		for house_index in range(count):
			var angle := TAU * float(house_index) / 6.0
			var offset := Vector2(cos(angle) * 15.0, sin(angle) * 11.0)
			var house_position := center + offset
			_draw_ellipse(house_position + Vector2(7.0, 13.0), Vector2(10.0, 3.0), Color("#34583b"))
			draw_rect(Rect2(house_position, Vector2(14.0, 10.0)), Color("#e0c99b"))
			draw_rect(Rect2(house_position + Vector2(2.0, 3.0), Vector2(10.0, 7.0)), house_color.lightened(0.12))
			var roof := PackedVector2Array([
				house_position + Vector2(-2.0, 2.0),
				house_position + Vector2(7.0, -6.0),
				house_position + Vector2(16.0, 2.0)
			])
			draw_colored_polygon(roof, house_color.darkened(0.22))
			draw_rect(Rect2(house_position + Vector2(6.0, 6.0), Vector2(3.0, 4.0)), Color("#654632"))
		draw_string(ThemeDB.fallback_font, center + Vector2(-28.0, -22.0), str(settlement["name"]), HORIZONTAL_ALIGNMENT_LEFT, 100.0, 10, Color("#fff0cc"))


func _draw_villagers() -> void:
	for villager in villagers:
		_draw_villager(villager)


func _draw_economy_hud() -> void:
	var resources: Dictionary = society.get_total_resources()
	var ui_scale := 1.0 / world_camera.zoom.x
	var view_top_left := world_camera.get_screen_center_position() - VIEW_SIZE * 0.5 * ui_scale
	var panel_position := view_top_left + Vector2(14.0, 14.0) * ui_scale
	var panel_size := Vector2(300.0, 38.0) * ui_scale
	var panel := Rect2(panel_position, panel_size)
	draw_rect(panel, Color(0.08, 0.12, 0.10, 0.88))
	draw_rect(Rect2(panel.position, Vector2(panel.size.x, 2.0 * ui_scale)), Color("#d7c18c"))
	var summary := "CONTINENT   Nourriture %.0f   Bois %.0f" % [float(resources["food"]), float(resources["wood"])]
	draw_string(ThemeDB.fallback_font, panel_position + Vector2(10.0, 25.0) * ui_scale, summary, HORIZONTAL_ALIGNMENT_LEFT, -1.0, int(13.0 * ui_scale), Color("#f4e7c8"))


func _draw_villager(villager) -> void:
	var position: Vector2 = villager.position
	_draw_ellipse(position + Vector2(1.0, 7.0), Vector2(5.0, 2.0), Color("#294b39"))
	draw_rect(Rect2(position + Vector2(-3.0, -2.0), Vector2(7.0, 8.0)), villager.clothing_color)
	draw_rect(Rect2(position + Vector2(-3.0, -8.0), Vector2(7.0, 6.0)), villager.skin_color)
	draw_rect(Rect2(position + Vector2(-4.0, -9.0), Vector2(8.0, 3.0)), villager.hair_color)
	draw_rect(Rect2(position + Vector2(-2.0, 9.0), Vector2(2.0, 3.0)), Color("#493b32"))
	draw_rect(Rect2(position + Vector2(2.0, 9.0), Vector2(2.0, 3.0)), Color("#493b32"))
	if villager.race == "Elfe":
		draw_line(position + Vector2(-3.0, -6.0), position + Vector2(-7.0, -8.0), villager.skin_color, 2.0)
		draw_line(position + Vector2(3.0, -6.0), position + Vector2(7.0, -8.0), villager.skin_color, 2.0)
	elif villager.race == "Orc":
		draw_rect(Rect2(position + Vector2(-3.0, -3.0), Vector2(2.0, 2.0)), Color("#f2e8ce"))
		draw_rect(Rect2(position + Vector2(3.0, -3.0), Vector2(2.0, 2.0)), Color("#f2e8ce"))
	elif villager.race == "Gobelin":
		draw_rect(Rect2(position + Vector2(-5.0, -8.0), Vector2(3.0, 2.0)), villager.skin_color)
		draw_rect(Rect2(position + Vector2(4.0, -8.0), Vector2(3.0, 2.0)), villager.skin_color)


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(24):
		var angle := TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)


func _offset_outline(offset: Vector2) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in continent_outline:
		result.append(point + offset)
	return result


func _closed_line(points: PackedVector2Array, color: Color, width: float) -> void:
	if points.is_empty():
		return
	var closed := points.duplicate()
	closed.append(closed[0])
	draw_polyline(closed, color, width, false)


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
