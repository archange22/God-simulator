extends Node2D

## Lightweight procedural island scene. Decorations are generated once from a fixed seed.
## Landscape composition: 960x540 logical pixels, with no external assets.

const VIEW_SIZE := Vector2(960.0, 540.0)
const CENTER := Vector2(480.0, 270.0)
const SEGMENTS := 112
const DETAIL_SEED := 22062026
const WATER_REDRAW_INTERVAL := 0.05
const AMBIENCE_SAMPLE_RATE := 22050
const AMBIENCE_DURATION := 6.0
const VillagerAgent = preload("res://scripts/characters/villager.gd")
const VillagerAgent = preload("res://scripts/characters/villager.gd")

var island_outline := PackedVector2Array()
var beach_details: Array[Vector2] = []
var grass_details: Array[Vector2] = []
var dry_grass_details: Array[Vector2] = []
var wave_details: Array[Vector2] = []
var butterfly_details: Array[Vector2] = []
var leaf_details: Array[Vector2] = []
var water_time := 0.0
var redraw_accumulator := 0.0
var ambience_player: AudioStreamPlayer
var villagers: Array = []
var villagers: Array = []


func _ready() -> void:
	_build_island_outline()
	_build_decoration()
	_build_villagers()
	_build_villagers()
	# Headless CI has no real audio output; avoid playback being cut off at shutdown.
	if DisplayServer.get_name() != "headless":
		_setup_ambience()
	queue_redraw()


func _exit_tree() -> void:
	# Stop playback explicitly before the scene is destroyed to release WAV resources.
	if ambience_player != null:
		ambience_player.stop()
		ambience_player.stream = null


func _process(delta: float) -> void:
	for villager in villagers:
		villager.advance(delta, Rect2(Vector2(285.0, 175.0), Vector2(390.0, 200.0)))
	redraw_accumulator += delta
	for villager in villagers:
		villager.advance(delta, Rect2(Vector2(285.0, 175.0), Vector2(390.0, 200.0)))
	redraw_accumulator += delta
	if redraw_accumulator >= WATER_REDRAW_INTERVAL:
		water_time += redraw_accumulator
		redraw_accumulator = 0.0
		queue_redraw()


func _build_island_outline() -> void:
	island_outline.clear()
	for i in range(SEGMENTS):
		var angle := TAU * float(i) / float(SEGMENTS)
		var wobble := 1.0
		wobble += 0.050 * sin(angle * 3.0 + 0.6)
		wobble += 0.030 * sin(angle * 7.0 - 1.1)
		wobble += 0.014 * cos(angle * 11.0)
		island_outline.append(CENTER + Vector2(cos(angle) * 286.0 * wobble, sin(angle) * 199.0 * wobble))


func _build_decoration() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = DETAIL_SEED
	beach_details.clear()
	grass_details.clear()
	dry_grass_details.clear()
	wave_details.clear()
	butterfly_details.clear()
	leaf_details.clear()

	for i in range(175):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(0.865, 0.945)
		beach_details.append(CENTER + Vector2(cos(angle) * 286.0 * radius, sin(angle) * 199.0 * radius))

	for i in range(340):
		var angle := rng.randf_range(0.0, TAU)
		var radius := sqrt(rng.randf()) * 0.77
		grass_details.append(CENTER + Vector2(cos(angle) * 205.0 * radius, sin(angle) * 148.0 * radius))

	# Sparse dry tufts are concentrated around the poor-soil clearings.
	for i in range(48):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(0.0, 1.0)
		dry_grass_details.append(Vector2(405.0 + cos(angle) * 54.0 * radius, 260.0 + sin(angle) * 27.0 * radius))
	for i in range(34):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(0.0, 1.0)
		dry_grass_details.append(Vector2(565.0 + cos(angle) * 43.0 * radius, 320.0 + sin(angle) * 22.0 * radius))

	for i in range(42):
		wave_details.append(Vector2(rng.randf_range(0.0, 960.0), rng.randf_range(12.0, 528.0)))

	for i in range(9):
		butterfly_details.append(Vector2(rng.randf_range(350.0, 620.0), rng.randf_range(175.0, 365.0)))
	for i in range(7):
		leaf_details.append(Vector2(rng.randf_range(320.0, 640.0), rng.randf_range(150.0, 370.0)))


func _build_villagers() -> void:
	villagers.clear()
	var residents := [
		{"id": 0, "name": "Aren", "race": "Humain", "position": Vector2(450, 250), "skin": Color("#d9a477"), "clothes": Color("#4c78a8"), "hair": Color("#49352b"), "curiosity": 0.72, "sociability": 0.82, "courage": 0.48},
		{"id": 1, "name": "Mira", "race": "Humaine", "position": Vector2(520, 275), "skin": Color("#efc39a"), "clothes": Color("#a85d55"), "hair": Color("#563b2d"), "curiosity": 0.58, "sociability": 0.91, "courage": 0.52},
		{"id": 2, "name": "Elyra", "race": "Elfe", "position": Vector2(390, 225), "skin": Color("#e3c6a0"), "clothes": Color("#4e8a62"), "hair": Color("#d5bd75"), "curiosity": 0.96, "sociability": 0.55, "courage": 0.62},
		{"id": 3, "name": "Thalen", "race": "Elfe", "position": Vector2(580, 235), "skin": Color("#c99d79"), "clothes": Color("#477c78"), "hair": Color("#8b6947"), "curiosity": 0.88, "sociability": 0.66, "courage": 0.7},
		{"id": 4, "name": "Gor", "race": "Orc", "position": Vector2(425, 315), "skin": Color("#83a65d"), "clothes": Color("#80533d"), "hair": Color("#352f2b"), "curiosity": 0.42, "sociability": 0.48, "courage": 0.94},
		{"id": 5, "name": "Usha", "race": "Orc", "position": Vector2(550, 335), "skin": Color("#9bb66b"), "clothes": Color("#8c6847"), "hair": Color("#49352b"), "curiosity": 0.51, "sociability": 0.73, "courage": 0.88},
		{"id": 6, "name": "Pip", "race": "Gobelin", "position": Vector2(485, 355), "skin": Color("#91b66a"), "clothes": Color("#9271a6"), "hair": Color("#51433a"), "curiosity": 0.93, "sociability": 0.61, "courage": 0.31}
	]
	for resident in residents:
		var villager = VillagerAgent.new()
		villager.setup(resident)
		villagers.append(villager)


func _scaled_outline(scale_x: float, scale_y: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in island_outline:
		var offset := point - CENTER
		result.append(CENTER + Vector2(offset.x * scale_x, offset.y * scale_y))
	return result


func _closed_line(points: PackedVector2Array, color: Color, width: float) -> void:
	if points.is_empty():
		return
	var closed := points.duplicate()
	closed.append(closed[0])
	draw_polyline(closed, color, width, false)


func _draw() -> void:
	_draw_ocean()
	_draw_reef()
	_draw_island()
	_draw_beach_details()
	_draw_poor_soil()
	_draw_grass_details()
	_draw_trees()
	_draw_bushes()
	_draw_small_rocks()
	_draw_shore_foam()
	_draw_birds()
	_draw_butterflies()
	_draw_falling_leaves()
	_draw_villagers()
	_draw_villagers()


func _draw_ocean() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), Color("#205b75"))
	draw_rect(Rect2(Vector2(0, 0), Vector2(960, 125)), Color("#246b83"))
	draw_rect(Rect2(Vector2(0, 400), Vector2(960, 140)), Color("#194f68"))

	for i in range(wave_details.size()):
		var base: Vector2 = wave_details[i]
		var speed := 6.0 + float(i % 5) * 2.0
		var drift := fposmod(base.x + water_time * speed, 1000.0) - 20.0
		var wave_color := Color("#438da0") if i % 4 == 0 else Color("#2d788e")
		draw_rect(Rect2(Vector2(drift, base.y), Vector2(20.0, 3.0)), wave_color)
		draw_rect(Rect2(Vector2(drift + 6.0, base.y + 4.0), Vector2(10.0, 2.0)), wave_color.darkened(0.12))

	_draw_ellipse(Vector2(95.0, 125.0), Vector2(17.0, 6.0), Color("#174d65"))
	_draw_ellipse(Vector2(855.0, 390.0), Vector2(21.0, 7.0), Color("#174d65"))
	_draw_ellipse(Vector2(770.0, 75.0), Vector2(11.0, 4.0), Color("#174d65"))


func _draw_reef() -> void:
	_draw_ellipse(CENTER, Vector2(300.0, 218.0), Color("#287b78"))
	_draw_ellipse(CENTER, Vector2(286.0, 207.0), Color("#2e8980"))
	_draw_ellipse(Vector2(480.0, 270.0), Vector2(270.0, 194.0), Color("#36958a"))


func _draw_island() -> void:
	var shadow := _scaled_outline(1.045, 1.075)
	for i in range(shadow.size()):
		shadow[i] += Vector2(0.0, 10.0)
	draw_colored_polygon(shadow, Color("#123f4b"))

	var shore := _scaled_outline(1.0, 1.0)
	draw_colored_polygon(shore, Color("#b18b58"))
	_closed_line(shore, Color("#f2d9a2"), 5.0)
	draw_colored_polygon(_scaled_outline(0.975, 0.965), Color("#d2ae72"))
	draw_colored_polygon(_scaled_outline(0.935, 0.915), Color("#efd39a"))

	var grass_edge := _scaled_outline(0.875, 0.865)
	draw_colored_polygon(grass_edge, Color("#315e3d"))
	_closed_line(grass_edge, Color("#294f37"), 3.0)
	draw_colored_polygon(_scaled_outline(0.845, 0.835), Color("#4d8248"))
	draw_colored_polygon(_scaled_outline(0.785, 0.775), Color("#639653"))
	# Slightly darker interior gives the ground a natural color variation.
	draw_colored_polygon(_scaled_outline(0.68, 0.67), Color("#5b8b4d"))


func _draw_beach_details() -> void:
	for i in range(beach_details.size()):
		var pos: Vector2 = beach_details[i]
		var sand_color := Color("#f6dfaa") if i % 4 == 0 else Color("#c7a36b")
		draw_rect(Rect2(pos, Vector2(3.0, 2.0)), sand_color)
		if i % 7 == 0:
			draw_rect(Rect2(pos + Vector2(4.0, 2.0), Vector2(2.0, 2.0)), Color("#e5c88d"))


func _draw_poor_soil() -> void:
	# Dry, compacted earth patches break up the fertile green ground.
	_draw_ellipse(Vector2(405.0, 260.0), Vector2(57.0, 29.0), Color("#806b4b"))
	_draw_ellipse(Vector2(405.0, 257.0), Vector2(49.0, 22.0), Color("#9b8055"))
	_draw_ellipse(Vector2(565.0, 320.0), Vector2(47.0, 25.0), Color("#806b4b"))
	_draw_ellipse(Vector2(565.0, 317.0), Vector2(40.0, 19.0), Color("#a58a5b"))
	_draw_ellipse(Vector2(500.0, 205.0), Vector2(28.0, 13.0), Color("#9a8055"))

	# Small cracks and stones are intentionally sparse.
	draw_line(Vector2(382, 258), Vector2(391, 254), Color("#6c593f"), 2.0)
	draw_line(Vector2(391, 254), Vector2(397, 258), Color("#6c593f"), 2.0)
	draw_line(Vector2(420, 267), Vector2(429, 263), Color("#6c593f"), 2.0)
	draw_line(Vector2(548, 318), Vector2(557, 314), Color("#705b40"), 2.0)
	draw_line(Vector2(557, 314), Vector2(564, 318), Color("#705b40"), 2.0)
	for pos in dry_grass_details:
		draw_rect(Rect2(pos, Vector2(2.0, 5.0)), Color("#b7a06a"))
		draw_rect(Rect2(pos + Vector2(2.0, 1.0), Vector2(2.0, 4.0)), Color("#8e8950"))


func _draw_grass_details() -> void:
	for i in range(grass_details.size()):
		var pos: Vector2 = grass_details[i]
		var color := Color("#82ae60") if i % 5 == 0 else Color("#477b43")
		draw_rect(Rect2(pos, Vector2(3.0, 3.0)), color)
		if i % 13 == 0:
			draw_rect(Rect2(pos + Vector2(3.0, -2.0), Vector2(2.0, 2.0)), Color("#a3bf6c"))


func _draw_trees() -> void:
	var tree_positions: Array[Vector2] = [
		Vector2(365, 190), Vector2(430, 155), Vector2(520, 165),
		Vector2(590, 205), Vector2(330, 275), Vector2(620, 285),
		Vector2(455, 365), Vector2(535, 365), Vector2(300, 225),
		Vector2(655, 245), Vector2(390, 385), Vector2(485, 220),
		Vector2(555, 285), Vector2(355, 330), Vector2(470, 305),
		Vector2(600, 350), Vector2(405, 205)
	]
	for i in range(tree_positions.size()):
		var phase := water_time * (1.15 + float(i % 4) * 0.09) + float(i) * 1.73
		var sway := sin(phase) * (1.1 + float(i % 3) * 0.25)
		_draw_tree(tree_positions[i], i % 3, sway)


func _draw_tree(pos: Vector2, variant: int, sway: float) -> void:
	# The trunk and ground shadow stay fixed; separate crown layers drift in the wind.
	_draw_ellipse(pos + Vector2(9, 21), Vector2(15, 6), Color("#34583b"))
	draw_rect(Rect2(pos + Vector2(6, 12), Vector2(6, 12)), Color("#765033"))
	var canopy_color := Color("#286344")
	if variant == 1:
		canopy_color = Color("#34734a")
	elif variant == 2:
		canopy_color = Color("#3d8050")

	draw_rect(Rect2(pos + Vector2(sway * 0.45, 6), Vector2(19, 13)), canopy_color)
	draw_rect(Rect2(pos + Vector2(4.0 + sway, 1), Vector2(13, 18)), canopy_color)
	draw_rect(Rect2(pos + Vector2(4.0 + sway * 1.2, 4), Vector2(6, 6)), Color("#83b968"))
	draw_rect(Rect2(pos + Vector2(13.0 + sway * 0.8, 10), Vector2(4, 5)), Color("#24583c"))
	draw_rect(Rect2(pos + Vector2(2.0 + sway * 0.5, 15), Vector2(5, 3)), canopy_color.lightened(0.08))


func _draw_bushes() -> void:
	var bushes: Array[Vector2] = [
		Vector2(345, 245), Vector2(570, 180), Vector2(625, 320),
		Vector2(440, 330), Vector2(520, 385), Vector2(385, 300),
		Vector2(585, 250), Vector2(465, 180)
	]
	for i in range(bushes.size()):
		var p: Vector2 = bushes[i]
		var bush_color := Color("#3b7544") if i % 2 == 0 else Color("#477f49")
		draw_rect(Rect2(p, Vector2(10, 7)), bush_color)
		draw_rect(Rect2(p + Vector2(3, -3), Vector2(7, 8)), bush_color)
		draw_rect(Rect2(p + Vector2(2, 0), Vector2(3, 2)), Color("#83ad5d"))


func _draw_small_rocks() -> void:
	var rocks: Array[Vector2] = [
		Vector2(285, 300), Vector2(690, 205), Vector2(490, 405),
		Vector2(350, 155), Vector2(650, 350), Vector2(295, 245),
		Vector2(555, 145), Vector2(445, 295), Vector2(670, 285),
		Vector2(515, 390), Vector2(370, 355), Vector2(600, 175)
	]
	for pos in rocks:
		draw_rect(Rect2(pos + Vector2(1, 3), Vector2(10, 6)), Color("#405b49"))
		draw_rect(Rect2(pos, Vector2(9, 6)), Color("#929783"))
		draw_rect(Rect2(pos + Vector2(1, 0), Vector2(5, 2)), Color("#c4c3a5"))


func _draw_shore_foam() -> void:
	# Tiny moving foam marks follow the outer edge without expensive particles.
	for i in range(18):
		var angle := TAU * float(i) / 18.0
		var pulse := sin(water_time * 1.7 + float(i) * 1.9) * 2.0
		var radius := 1.015 + pulse * 0.001
		var p := CENTER + Vector2(cos(angle) * 252.0 * radius, sin(angle) * 181.0 * radius)
		var foam_color := Color("#f4e4bd")
		foam_color.a = 0.48 + 0.22 * sin(water_time * 2.0 + float(i))
		draw_rect(Rect2(p, Vector2(5.0, 2.0)), foam_color)


func _draw_birds() -> void:
	# Small distant silhouettes cross the open sky and ocean at different speeds.
	for i in range(4):
		var x := fposmod(80.0 + float(i) * 245.0 + water_time * (15.0 + float(i) * 3.0), 1080.0) - 40.0
		var y := 62.0 + float(i % 3) * 27.0 + sin(water_time * 1.3 + float(i) * 2.0) * 5.0
		var flap := sin(water_time * 7.0 + float(i) * 1.7) * 3.0
		var bird_color := Color("#183e4c")
		draw_line(Vector2(x - 6.0, y + flap), Vector2(x, y), bird_color, 2.0)
		draw_line(Vector2(x, y), Vector2(x + 6.0, y + flap), bird_color, 2.0)


func _draw_butterflies() -> void:
	for i in range(butterfly_details.size()):
		var base: Vector2 = butterfly_details[i]
		var x := base.x + sin(water_time * (0.8 + float(i % 3) * 0.12) + float(i)) * 13.0
		var y := base.y + cos(water_time * 1.1 + float(i) * 1.6) * 9.0
		var flap := 1.0 + absf(sin(water_time * 10.0 + float(i))) * 2.0
		var wing_color := Color("#e8b85f") if i % 2 == 0 else Color("#d98b75")
		draw_rect(Rect2(Vector2(x - 3.0, y - flap), Vector2(3.0, 3.0)), wing_color)
		draw_rect(Rect2(Vector2(x + 1.0, y - flap), Vector2(3.0, 3.0)), wing_color)
		draw_rect(Rect2(Vector2(x, y - 1.0), Vector2(2.0, 5.0)), Color("#493d32"))


func _draw_falling_leaves() -> void:
	for i in range(leaf_details.size()):
		var base: Vector2 = leaf_details[i]
		var fall := fposmod(water_time * (10.0 + float(i % 3) * 2.0) + float(i) * 29.0, 72.0)
		var x := base.x + sin(water_time * 2.2 + float(i)) * 8.0
		var y := base.y + fall
		draw_rect(Rect2(Vector2(x, y), Vector2(3.0, 2.0)), Color("#b6a34f"))


func _draw_villagers() -> void:
	for villager in villagers:
		_draw_villager(villager)


func _draw_villager(villager) -> void:
	var p: Vector2 = villager.position
	_draw_ellipse(p + Vector2(1.0, 7.0), Vector2(5.0, 2.0), Color("#294b39"))
	draw_rect(Rect2(p + Vector2(-3.0, -2.0), Vector2(7.0, 8.0)), villager.clothing_color)
	draw_rect(Rect2(p + Vector2(-3.0, -8.0), Vector2(7.0, 6.0)), villager.skin_color)
	draw_rect(Rect2(p + Vector2(-4.0, -9.0), Vector2(8.0, 3.0)), villager.hair_color)
	draw_rect(Rect2(p + Vector2(-2.0, 9.0), Vector2(2.0, 3.0)), Color("#493b32"))
	draw_rect(Rect2(p + Vector2(2.0, 9.0), Vector2(2.0, 3.0)), Color("#493b32"))
	if villager.race == "Elfe":
		draw_line(p + Vector2(-3.0, -6.0), p + Vector2(-7.0, -8.0), villager.skin_color, 2.0)
		draw_line(p + Vector2(3.0, -6.0), p + Vector2(7.0, -8.0), villager.skin_color, 2.0)
	elif villager.race == "Orc":
		draw_rect(Rect2(p + Vector2(-3.0, -3.0), Vector2(2.0, 2.0)), Color("#f2e8ce"))
		draw_rect(Rect2(p + Vector2(3.0, -3.0), Vector2(2.0, 2.0)), Color("#f2e8ce"))
	elif villager.race == "Gobelin":
		draw_rect(Rect2(p + Vector2(-5.0, -8.0), Vector2(3.0, 2.0)), villager.skin_color)
		draw_rect(Rect2(p + Vector2(4.0, -8.0), Vector2(3.0, 2.0)), villager.skin_color)


func _build_villagers() -> void:
	villagers.clear()
	var residents := [
		{"id": 0, "name": "Aren", "race": "Humain", "position": Vector2(450, 250), "skin": Color("#d9a477"), "clothes": Color("#4c78a8"), "hair": Color("#49352b"), "curiosity": 0.72, "sociability": 0.82, "courage": 0.48},
		{"id": 1, "name": "Mira", "race": "Humaine", "position": Vector2(520, 275), "skin": Color("#efc39a"), "clothes": Color("#a85d55"), "hair": Color("#563b2d"), "curiosity": 0.58, "sociability": 0.91, "courage": 0.52},
		{"id": 2, "name": "Elyra", "race": "Elfe", "position": Vector2(390, 225), "skin": Color("#e3c6a0"), "clothes": Color("#4e8a62"), "hair": Color("#d5bd75"), "curiosity": 0.96, "sociability": 0.55, "courage": 0.62},
		{"id": 3, "name": "Thalen", "race": "Elfe", "position": Vector2(580, 235), "skin": Color("#c99d79"), "clothes": Color("#477c78"), "hair": Color("#8b6947"), "curiosity": 0.88, "sociability": 0.66, "courage": 0.7},
		{"id": 4, "name": "Gor", "race": "Orc", "position": Vector2(425, 315), "skin": Color("#83a65d"), "clothes": Color("#80533d"), "hair": Color("#352f2b"), "curiosity": 0.42, "sociability": 0.48, "courage": 0.94},
		{"id": 5, "name": "Usha", "race": "Orc", "position": Vector2(550, 335), "skin": Color("#9bb66b"), "clothes": Color("#8c6847"), "hair": Color("#49352b"), "curiosity": 0.51, "sociability": 0.73, "courage": 0.88},
		{"id": 6, "name": "Pip", "race": "Gobelin", "position": Vector2(485, 355), "skin": Color("#91b66a"), "clothes": Color("#9271a6"), "hair": Color("#51433a"), "curiosity": 0.93, "sociability": 0.61, "courage": 0.31}
	]
	for resident in residents:
		var villager = VillagerAgent.new()
		villager.setup(resident)
		villagers.append(villager)

func _draw_villagers() -> void:
	for villager in villagers:
		var p: Vector2 = villager.position
		_draw_ellipse(p + Vector2(1.0, 7.0), Vector2(5.0, 2.0), Color("#294b39"))
		draw_rect(Rect2(p + Vector2(-3.0, -2.0), Vector2(7.0, 8.0)), villager.clothing_color)
		draw_rect(Rect2(p + Vector2(-3.0, -8.0), Vector2(7.0, 6.0)), villager.skin_color)
		draw_rect(Rect2(p + Vector2(-4.0, -9.0), Vector2(8.0, 3.0)), villager.hair_color)
		draw_rect(Rect2(p + Vector2(-2.0, 9.0), Vector2(2.0, 3.0)), Color("#493b32"))
		draw_rect(Rect2(p + Vector2(2.0, 9.0), Vector2(2.0, 3.0)), Color("#493b32"))
		if villager.race == "Elfe":
			draw_line(p + Vector2(-3.0, -6.0), p + Vector2(-7.0, -8.0), villager.skin_color, 2.0)
			draw_line(p + Vector2(3.0, -6.0), p + Vector2(7.0, -8.0), villager.skin_color, 2.0)
		elif villager.race == "Orc":
			draw_rect(Rect2(p + Vector2(-3.0, -3.0), Vector2(2.0, 2.0)), Color("#f2e8ce"))
			draw_rect(Rect2(p + Vector2(3.0, -3.0), Vector2(2.0, 2.0)), Color("#f2e8ce"))
		elif villager.race == "Gobelin":
			draw_rect(Rect2(p + Vector2(-5.0, -8.0), Vector2(3.0, 2.0)), villager.skin_color)
			draw_rect(Rect2(p + Vector2(4.0, -8.0), Vector2(3.0, 2.0)), villager.skin_color)

func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(24):
		var angle := TAU * float(i) / 24.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)


func _setup_ambience() -> void:
	# A small generated looping ambience avoids external audio files and network access.
	var stream := AudioStreamWAV.new()
	var sample_count := int(AMBIENCE_SAMPLE_RATE * AMBIENCE_DURATION)
	var pcm := PackedByteArray()
	pcm.resize(sample_count * 2)

	for i in range(sample_count):
		var t := float(i) / float(AMBIENCE_SAMPLE_RATE)
		# Soft layered surf and wind tones, deliberately kept quiet.
		var surf := sin(TAU * (2.0 / 6.0) * t) * 0.12
		surf += sin(TAU * (4.0 / 6.0) * t + 0.8) * 0.055
		surf += sin(TAU * (8.0 / 6.0) * t + 1.7) * 0.025
		var wind := sin(TAU * (1.0 / 6.0) * t + 0.4) * 0.045
		wind += sin(TAU * (3.0 / 6.0) * t + 2.1) * 0.025
		var gentle_rustle := sin(TAU * 18.0 / 6.0 * t) * sin(TAU * (1.0 / 6.0) * t) * 0.018
		# High, quiet periodic tones suggest distant birds and insects; all loops align to six seconds.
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
	ambience_player.name = "IslandAmbience"
	ambience_player.stream = stream
	ambience_player.volume_db = -17.0
	add_child(ambience_player)
	ambience_player.play()
