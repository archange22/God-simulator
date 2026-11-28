extends Node2D

## Procedural island prototype. All decoration is generated once so redraws stay deterministic.
## Uses primitive drawing only: no external textures or runtime downloads.

const VIEW_SIZE := Vector2(960.0, 540.0)
const CENTER := Vector2(480.0, 270.0)
const SEGMENTS := 96
const DETAIL_SEED := 22062026
const WATER_REDRAW_INTERVAL := 0.16

var island_outline := PackedVector2Array()
var beach_details: Array[Vector2] = []
var grass_details: Array[Vector2] = []
var wave_details: Array[Vector2] = []
var water_time := 0.0
var redraw_accumulator := 0.0


func _ready() -> void:
	_build_island_outline()
	_build_decoration()
	queue_redraw()


func _process(delta: float) -> void:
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
		wobble += 0.045 * sin(angle * 3.0 + 0.6)
		wobble += 0.025 * sin(angle * 7.0 - 1.1)
		wobble += 0.012 * cos(angle * 11.0)
		island_outline.append(CENTER + Vector2(cos(angle) * 205.0 * wobble, sin(angle) * 148.0 * wobble))


func _build_decoration() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = DETAIL_SEED
	beach_details.clear()
	grass_details.clear()
	wave_details.clear()

	for i in range(125):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(0.865, 0.935)
		beach_details.append(CENTER + Vector2(cos(angle) * 205.0 * radius, sin(angle) * 148.0 * radius))

	for i in range(230):
		var angle := rng.randf_range(0.0, TAU)
		var radius := sqrt(rng.randf()) * 0.75
		grass_details.append(CENTER + Vector2(cos(angle) * 164.0 * radius, sin(angle) * 118.0 * radius))

	for i in range(34):
		wave_details.append(Vector2(rng.randf_range(18.0, 930.0), rng.randf_range(18.0, 520.0)))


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
	_draw_grass_details()
	_draw_trees()
	_draw_small_rocks()


func _draw_ocean() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), Color("#205f78"))
	# Broad, quiet color bands give the water depth without expensive effects.
	draw_rect(Rect2(Vector2(0, 0), Vector2(960, 115)), Color("#246b83"))
	draw_rect(Rect2(Vector2(0, 390), Vector2(960, 150)), Color("#1c566f"))
	for i in range(wave_details.size()):
		var base: Vector2 = wave_details[i]
		var drift := fposmod(base.x + water_time * (8.0 + float(i % 4) * 2.0), 1000.0) - 20.0
		var wave_color := Color("#39869a") if i % 3 == 0 else Color("#2d788e")
		draw_rect(Rect2(Vector2(drift, base.y), Vector2(18.0, 3.0)), wave_color)
		draw_rect(Rect2(Vector2(drift + 5.0, base.y + 4.0), Vector2(10.0, 2.0)), wave_color.darkened(0.10))
	_draw_ellipse(Vector2(112.0, 132.0), Vector2(13.0, 5.0), Color("#174d65"))
	_draw_ellipse(Vector2(830.0, 390.0), Vector2(17.0, 6.0), Color("#174d65"))
	_draw_ellipse(Vector2(755.0, 92.0), Vector2(9.0, 4.0), Color("#174d65"))


func _draw_reef() -> void:
	_draw_ellipse(Vector2(480.0, 270.0), Vector2(250.0, 184.0), Color("#287b78"))
	_draw_ellipse(Vector2(480.0, 270.0), Vector2(237.0, 173.0), Color("#2c8580"))


func _draw_island() -> void:
	var shadow := _scaled_outline(1.045, 1.075)
	for i in range(shadow.size()):
		shadow[i] += Vector2(0.0, 9.0)
	draw_colored_polygon(shadow, Color("#123f4b"))

	var shore := _scaled_outline(1.0, 1.0)
	draw_colored_polygon(shore, Color("#b9955f"))
	_closed_line(shore, Color("#f0d49a"), 5.0)
	draw_colored_polygon(_scaled_outline(0.965, 0.955), Color("#d8b879"))
	draw_colored_polygon(_scaled_outline(0.925, 0.90), Color("#efd49a"))

	var grass_edge := _scaled_outline(0.865, 0.855)
	draw_colored_polygon(grass_edge, Color("#386b43"))
	_closed_line(grass_edge, Color("#315f3d"), 3.0)
	draw_colored_polygon(_scaled_outline(0.835, 0.825), Color("#54894a"))
	draw_colored_polygon(_scaled_outline(0.775, 0.755), Color("#609650"))


func _draw_beach_details() -> void:
	for i in range(beach_details.size()):
		var pos: Vector2 = beach_details[i]
		var sand_color := Color("#f2d99f") if i % 4 == 0 else Color("#c8a66d")
		draw_rect(Rect2(pos, Vector2(3.0, 2.0)), sand_color)
		if i % 7 == 0:
			draw_rect(Rect2(pos + Vector2(4.0, 2.0), Vector2(2.0, 2.0)), Color("#e5c88d"))


func _draw_grass_details() -> void:
	for i in range(grass_details.size()):
		var pos: Vector2 = grass_details[i]
		var color := Color("#78a95b") if i % 4 == 0 else Color("#477b43")
		draw_rect(Rect2(pos, Vector2(3.0, 3.0)), color)
		if i % 11 == 0:
			draw_rect(Rect2(pos + Vector2(3.0, -2.0), Vector2(2.0, 2.0)), Color("#9bbd68"))


func _draw_trees() -> void:
	var tree_positions: Array[Vector2] = [
		Vector2(390, 190), Vector2(430, 165), Vector2(520, 175),
		Vector2(570, 220), Vector2(355, 275), Vector2(600, 295),
		Vector2(455, 340), Vector2(535, 350), Vector2(325, 225),
		Vector2(640, 255), Vector2(405, 365), Vector2(485, 215),
		Vector2(555, 285), Vector2(370, 325)
	]
	for i in range(tree_positions.size()):
		_draw_tree(tree_positions[i], i % 3)


func _draw_tree(pos: Vector2, variant: int) -> void:
	# Ground shadow, trunk and layered canopy create a readable top-down sprite.
	_draw_ellipse(pos + Vector2(8, 20), Vector2(13, 5), Color("#345c3e"))
	draw_rect(Rect2(pos + Vector2(6, 12), Vector2(5, 11)), Color("#765033"))
	var canopy_color := Color("#286344")
	if variant == 1:
		canopy_color = Color("#34734a")
	elif variant == 2:
		canopy_color = Color("#3d8050")
	draw_rect(Rect2(pos + Vector2(1, 5), Vector2(17, 12)), canopy_color)
	draw_rect(Rect2(pos + Vector2(4, 1), Vector2(11, 16)), canopy_color)
	draw_rect(Rect2(pos + Vector2(4, 4), Vector2(5, 5)), Color("#78ad60"))
	draw_rect(Rect2(pos + Vector2(12, 10), Vector2(4, 4)), Color("#24583c"))


func _draw_small_rocks() -> void:
	var rocks: Array[Vector2] = [
		Vector2(285, 300), Vector2(675, 205), Vector2(490, 390),
		Vector2(360, 155), Vector2(620, 335), Vector2(300, 245),
		Vector2(555, 145), Vector2(445, 295), Vector2(650, 285)
	]
	for pos in rocks:
		draw_rect(Rect2(pos + Vector2(1, 3), Vector2(9, 5)), Color("#405b49"))
		draw_rect(Rect2(pos, Vector2(8, 5)), Color("#929783"))
		draw_rect(Rect2(pos + Vector2(1, 0), Vector2(4, 2)), Color("#c4c3a5"))


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(20):
		var angle := TAU * float(i) / 20.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
