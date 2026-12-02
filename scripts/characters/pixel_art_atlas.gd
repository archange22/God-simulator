extends RefCounted
## Runtime-generated 16x20 pixel-art sprite atlas.
## Four races, four directions and two walking frames per race.

const CELL_W := 16
const CELL_H := 20
const FRAMES := 2

static func create_texture() -> ImageTexture:
	var image := Image.create(CELL_W * 4 * FRAMES, CELL_H * 4, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for race in range(4):
		for direction in range(4):
			for frame in range(FRAMES):
				_draw_character(image, race, direction, frame)
	return ImageTexture.create_from_image(image)


static func _rect(image: Image, origin: Vector2i, x: int, y: int, width: int, height: int, color: Color) -> void:
	for py in range(y, y + height):
		for px in range(x, x + width):
			image.set_pixel(origin.x + px, origin.y + py, color)


static func _pixel(image: Image, origin: Vector2i, x: int, y: int, color: Color) -> void:
	image.set_pixel(origin.x + x, origin.y + y, color)


static func _draw_character(image: Image, race: int, direction: int, frame: int) -> void:
	var origin := Vector2i((race * FRAMES + frame) * CELL_W, direction * CELL_H)
	var outline := Color("#493b36")
	var skin: Color = [Color("#d9a477"), Color("#e3c6a0"), Color("#83a65d"), Color("#91b66a")][race]
	var clothes: Color = [Color("#4c78a8"), Color("#4e8a62"), Color("#80533d"), Color("#9271a6")][race]
	var hair: Color = [Color("#49352b"), Color("#d5bd75"), Color("#352f2b"), Color("#51433a")][race]
	var leg_offset := 1 if frame == 1 else 0
	_rect(image, origin, 4, 16 + leg_offset, 3, 3, outline)
	_rect(image, origin, 9, 16 - leg_offset, 3, 3, outline)
	_rect(image, origin, 5, 16 + leg_offset, 2, 2, Color("#a17b53"))
	_rect(image, origin, 9, 16 - leg_offset, 2, 2, Color("#a17b53"))
	_rect(image, origin, 3, 9, 10, 8, outline)
	_rect(image, origin, 4, 10, 8, 6, clothes)
	_rect(image, origin, 2, 11, 2, 5, skin)
	_rect(image, origin, 12, 11, 2, 5, skin)
	_rect(image, origin, 5, 14, 6, 1, clothes.lightened(0.3))
	_rect(image, origin, 4, 2, 8, 8, outline)
	_rect(image, origin, 5, 3, 6, 6, skin)
	_rect(image, origin, 4, 1, 8, 3, outline)
	_rect(image, origin, 5, 2, 6, 2, hair)
	if race == 1 or race == 3:
		_rect(image, origin, 1, 4, 4, 2, skin)
		_rect(image, origin, 11, 4, 4, 2, skin)
	elif race == 2:
		_pixel(image, origin, 5, 8, Color("#f2e8ce"))
		_pixel(image, origin, 10, 8, Color("#f2e8ce"))
	if direction == 0:
		_pixel(image, origin, 6, 6, outline)
		_pixel(image, origin, 9, 6, outline)
	elif direction == 1:
		_pixel(image, origin, 6, 6, outline)
	elif direction == 2:
		_pixel(image, origin, 9, 6, outline)
	else:
		_rect(image, origin, 5, 4, 6, 4, hair)
	_rect(image, origin, 5, 11, 2, 2, clothes.lightened(0.24))
