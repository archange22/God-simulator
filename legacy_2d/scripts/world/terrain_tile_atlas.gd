extends RefCounted
## Runtime-generated terrain atlas: four biomes with four seamless visual variants each.

const TILE_SIZE := 32
const VARIANTS_PER_BIOME := 4
const BIOME_COUNT := 5
const TILE_COUNT := VARIANTS_PER_BIOME * BIOME_COUNT


static func create_texture() -> ImageTexture:
	var image := Image.create(TILE_SIZE * TILE_COUNT, TILE_SIZE, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 1))
	for variant in range(VARIANTS_PER_BIOME):
		_draw_grass(image, variant, variant)
		_draw_forest(image, VARIANTS_PER_BIOME + variant, variant)
		_draw_sand(image, VARIANTS_PER_BIOME * 2 + variant, variant)
		_draw_marsh(image, VARIANTS_PER_BIOME * 3 + variant, variant)
		_draw_beach(image, VARIANTS_PER_BIOME * 4 + variant, variant)
	return ImageTexture.create_from_image(image)


static func _pixel(image: Image, tile: int, x: int, y: int, color: Color) -> void:
	image.set_pixel(tile * TILE_SIZE + x, y, color)


static func _rect(image: Image, tile: int, x: int, y: int, width: int, height: int, color: Color) -> void:
	for py in range(y, y + height):
		for px in range(x, x + width):
			_pixel(image, tile, px, py, color)


static func _draw_grass(image: Image, tile: int, variant: int) -> void:
	var palettes := [Color("#78a94f"), Color("#80ad53"), Color("#70a04c"), Color("#86b45a")]
	_rect(image, tile, 0, 0, 32, 32, palettes[variant])
	for i in range(18):
		var x := (i * 13 + 3 + variant * 7) % 30
		var y := (i * 19 + 5 + variant * 11) % 30
		_pixel(image, tile, x, y, Color("#91bd60") if i % 3 == 0 else Color("#5f9347"))
		if i % 4 == 0:
			_pixel(image, tile, x + 1, y, Color("#b3cb70"))


static func _draw_forest(image: Image, tile: int, variant: int) -> void:
	var palettes := [Color("#477b48"), Color("#4c8049"), Color("#416f45"), Color("#54834b")]
	_rect(image, tile, 0, 0, 32, 32, palettes[variant])
	for i in range(24):
		var x := (i * 11 + 2 + variant * 5) % 30
		var y := (i * 17 + 4 + variant * 9) % 30
		_pixel(image, tile, x, y, Color("#65944e") if i % 2 == 0 else Color("#356b43"))
		if i % 5 == 0:
			_rect(image, tile, x, y + 1, 2, 2, Color("#83aa59"))


static func _draw_sand(image: Image, tile: int, variant: int) -> void:
	var palettes := [Color("#cdb477"), Color("#d3bb80"), Color("#c5a96d"), Color("#d8c087")]
	_rect(image, tile, 0, 0, 32, 32, palettes[variant])
	for i in range(22):
		var x := (i * 7 + 5 + variant * 9) % 31
		var y := (i * 23 + 1 + variant * 5) % 31
		_pixel(image, tile, x, y, Color("#e3ce91") if i % 2 == 0 else Color("#b69b63"))


static func _draw_marsh(image: Image, tile: int, variant: int) -> void:
	var palettes := [Color("#668b64"), Color("#6d9068"), Color("#5f8566"), Color("#73936b")]
	_rect(image, tile, 0, 0, 32, 32, palettes[variant])
	for i in range(16):
		var x := (i * 17 + 3 + variant * 6) % 30
		var y := (i * 9 + 7 + variant * 13) % 30
		_rect(image, tile, x, y, 2, 3, Color("#477b70"))
		if i % 3 == 0:
			_pixel(image, tile, x + 2, y, Color("#a6b66c"))


static func _draw_beach(image: Image, tile: int, variant: int) -> void:
	var palettes := [Color("#d9c18a"), Color("#e0ca96"), Color("#d2b77e"), Color("#e5d09c")]
	_rect(image, tile, 0, 0, 32, 32, palettes[variant])
	for i in range(20):
		var x := (i * 9 + 4 + variant * 7) % 31
		var y := (i * 15 + 2 + variant * 11) % 31
		_pixel(image, tile, x, y, Color("#f0dfb1") if i % 3 == 0 else Color("#bba16d"))
		if i % 6 == 0:
			_rect(image, tile, x, y + 1, 2, 1, Color("#9dbb9a"))
