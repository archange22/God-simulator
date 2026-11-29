extends RefCounted
## Small original terrain atlas generated at runtime; each tile is 32x32 pixels.

const TILE_SIZE := 32
const TILE_COUNT := 4

static func create_texture() -> ImageTexture:
	var image := Image.create(TILE_SIZE * TILE_COUNT, TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 1))
	_draw_grass(image, 0)
	_draw_forest(image, 1)
	_draw_sand(image, 2)
	_draw_marsh(image, 3)
	return ImageTexture.create_from_image(image)


static func _pixel(image: Image, tile: int, x: int, y: int, color: Color) -> void:
	image.set_pixel(tile * TILE_SIZE + x, y, color)


static func _rect(image: Image, tile: int, x: int, y: int, width: int, height: int, color: Color) -> void:
	for py in range(y, y + height):
		for px in range(x, x + width):
			_pixel(image, tile, px, py, color)


static func _draw_grass(image: Image, tile: int) -> void:
	_rect(image, tile, 0, 0, 32, 32, Color("#78a94f"))
	for i in range(18):
		var x := (i * 13 + 3) % 30
		var y := (i * 19 + 5) % 30
		_pixel(image, tile, x, y, Color("#91bd60") if i % 3 == 0 else Color("#5f9347"))
		if i % 4 == 0:
			_pixel(image, tile, x + 1, y, Color("#b3cb70"))


static func _draw_forest(image: Image, tile: int) -> void:
	_rect(image, tile, 0, 0, 32, 32, Color("#477b48"))
	for i in range(24):
		var x := (i * 11 + 2) % 30
		var y := (i * 17 + 4) % 30
		_pixel(image, tile, x, y, Color("#65944e") if i % 2 == 0 else Color("#356b43"))
		if i % 5 == 0:
			_rect(image, tile, x, y + 1, 2, 2, Color("#83aa59"))


static func _draw_sand(image: Image, tile: int) -> void:
	_rect(image, tile, 0, 0, 32, 32, Color("#cdb477"))
	for i in range(22):
		var x := (i * 7 + 5) % 31
		var y := (i * 23 + 1) % 31
		_pixel(image, tile, x, y, Color("#e3ce91") if i % 2 == 0 else Color("#b69b63"))


static func _draw_marsh(image: Image, tile: int) -> void:
	_rect(image, tile, 0, 0, 32, 32, Color("#668b64"))
	for i in range(16):
		var x := (i * 17 + 3) % 30
		var y := (i * 9 + 7) % 30
		_rect(image, tile, x, y, 2, 3, Color("#477b70"))
		if i % 3 == 0:
			_pixel(image, tile, x + 2, y, Color("#a6b66c"))
