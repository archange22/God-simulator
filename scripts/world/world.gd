extends Node2D

## First God Simulator world: a small, self-contained island.
## Scenery is drawn procedurally, with no external asset dependencies.

const VIEW_SIZE := Vector2(960.0, 540.0)
const CENTER := Vector2(480.0, 270.0)
const SEGMENTS := 72

var rng := RandomNumberGenerator.new()
var island_outline := PackedVector2Array()


func _ready() -> void:
	rng.seed = 22062026
	_build_island_outline()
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


func _scaled_outline(scale_x: float, scale_y: float) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point in island_outline:
		var offset := point - CENTER
		result.append(CENTER + Vector2(offset.x * scale_x, offset.y * scale_y))
	return result


func _closed_line(points: PackedVector2Array, color: Color, width: float) -> void:
	var closed := points.duplicate()
	if not closed.is_empty():
		closed.append(closed[0])
	draw_polyline(closed, color, width, false)


func _draw() -> void:
	_draw_ocean()
	_draw_island()
	_draw_beach_details()
	_draw_grass_details()
	_draw_trees()
	_draw_small_rocks()


func _draw_ocean() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW_SIZE), Color("#246b83"))
	for row in range(8):
		var y := 38.0 + float(row) * 66.0
		for col in range(7):
			var x := 35.0 + float(col) * 148.0 + (28.0 if row % 2 == 0 else 0.0)
			var wave_color := Color("#2b7890") if (row + col) % 2 == 0 else Color("#317f94")
			draw_rect(Rect2(Vector2(x, y), Vector2(22.0, 3.0)), wave_color)
			draw_rect(Rect2(Vector2(x + 8.0, y + 4.0), Vector2(14.0, 2.0)), wave_color.darkened(0.08))
	_draw_ellipse(Vector2(112.0, 132.0), Vector2(13.0, 5.0), Color("#1d596d"))
	_draw_ellipse(Vector2(830.0, 390.0), Vector2(17.0, 6.0), Color("#1d596d"))
	_draw_ellipse(Vector2(755.0, 92.0), Vector2(9.0, 4.0), Color("#1d596d"))


func _draw_island() -> void:
	var shadow := _scaled_outline(1.035, 1.055)
	for i in range(shadow.size()):
		shadow[i] += Vector2(0.0, 7.0)
	draw_colored_polygon(shadow, Color("#174d55"))
	var shore := _scaled_outline(1.0, 1.0)
	draw_colored_polygon(shore, Color("#c9a568"))
	_closed_line(shore, Color("#e6c783"), 4.0)
	draw_colored_polygon(_scaled_outline(0.94, 0.92), Color("#e8cb8b"))
	var grass := _scaled_outline(0.84, 0.82)
	draw_colored_polygon(grass, Color("#548b4b"))
	_closed_line(grass, Color("#3f713f"), 3.0)
	draw_colored_polygon(_scaled_outline(0.78, 0.75), Color("#60964f"))


func _draw_beach_details() -> void:
	for i in range(105):
		var angle := rng.randf_range(0.0, TAU)
		var radius := rng.randf_range(0.86, 0.94)
		var pos := CENTER + Vector2(cos(angle) * 205.0 * radius, sin(angle) * 148.0 * radius)
		draw_rect(Rect2(pos, Vector2(3.0, 3.0)), Color("#d7b879"))


func _draw_grass_details() -> void:
	for i in range(170):
		var angle := rng.randf_range(0.0, TAU)
		var radius := sqrt(rng.randf()) * 0.75
		var pos := CENTER + Vector2(cos(angle) * 164.0 * radius, sin(angle) * 118.0 * radius)
		var color := Color("#70a65a") if i % 3 == 0 else Color("#4b8246")
		draw_rect(Rect2(pos, Vector2(3.0, 3.0)), color)


func _draw_trees() -> void:
	var tree_positions := [
		Vector2(390, 190), Vector2(430, 165), Vector2(520, 175),
		Vector2(570, 220), Vector2(355, 275), Vector2(600, 295),
		Vector2(455, 340), Vector2(535, 350), Vector2(325, 225),
		Vector2(640, 255), Vector2(405, 365)
	]
	for i in range(tree_positions.size()):
		_draw_tree(tree_positions[i], i % 3)


func _draw_tree(pos: Vector2, variant: int) -> void:
	var canopy_color := Color("#286344") if variant == 0 else Color("#34734a")
	if variant == 2:
		canopy_color = Color("#3d8050")
	draw_rect(Rect2(pos + Vector2(5, 12), Vector2(5, 11)), Color("#765033"))
	draw_rect(Rect2(pos + Vector2(1, 3), Vector2(14, 12)), canopy_color)
	draw_rect(Rect2(pos + Vector2(4, 0), Vector2(10, 15)), canopy_color)
	draw_rect(Rect2(pos + Vector2(4, 3), Vector2(4, 4)), Color("#69a85b"))
	draw_rect(Rect2(pos + Vector2(11, 8), Vector2(3, 4)), Color("#24583c"))


func _draw_small_rocks() -> void:
	var rocks := [
		Vector2(285, 300), Vector2(675, 205), Vector2(490, 390),
		Vector2(360, 155), Vector2(620, 335), Vector2(300, 245)
	]
	for pos in rocks:
		draw_rect(Rect2(pos, Vector2(7, 5)), Color("#9b9a80"))
		draw_rect(Rect2(pos + Vector2(1, 0), Vector2(4, 2)), Color("#c2bda0"))


func _draw_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(16):
		var angle := TAU * float(i) / 16.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)
