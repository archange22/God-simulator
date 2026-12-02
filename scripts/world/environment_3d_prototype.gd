extends Node3D

## First isolated 3D environment prototype for Lost World.
## This scene is deliberately separate from the current 2D main scene.
## It validates terrain scale, lighting, water, vegetation and camera controls.

const TERRAIN_SIZE := 84.0
const TERRAIN_RESOLUTION := 72
const TREE_COUNT := 115
const ROCK_COUNT := 32
const WATER_LEVEL := 1.0

var terrain_noise := FastNoiseLite.new()
var camera: Camera3D
var camera_pivot := Vector3(0.0, 0.0, 0.0)
var camera_distance := 48.0
var camera_yaw := 0.0
var camera_pitch := -0.62
var dragging_camera := false
var last_mouse_position := Vector2.ZERO
var random := RandomNumberGenerator.new()


func _ready() -> void:
	random.seed = 29112026
	terrain_noise.seed = 29112026
	terrain_noise.frequency = 0.035
	terrain_noise.fractal_octaves = 4
	terrain_noise.fractal_gain = 0.48
	terrain_noise.fractal_lacunarity = 2.0

	_create_environment()
	_create_lighting()
	_create_terrain()
	_create_water()
	_create_vegetation()
	_create_rocks()
	_create_camera()


func _process(delta: float) -> void:
	_update_camera_controls(delta)


func _create_environment() -> void:
	var world_environment := WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.16, 0.34, 0.58)
	sky_material.sky_horizon_color = Color(0.72, 0.82, 0.91)
	sky_material.ground_bottom_color = Color(0.12, 0.16, 0.13)
	sky_material.ground_horizon_color = Color(0.48, 0.55, 0.49)
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.72, 0.79, 0.88)
	environment.ambient_light_energy = 0.55
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	world_environment.environment = environment
	add_child(world_environment)


func _create_lighting() -> void:
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.91, 0.78)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)


func _height_at(x: float, z: float) -> float:
	var broad := terrain_noise.get_noise_2d(x, z) * 3.8
	var detail := terrain_noise.get_noise_2d(x * 2.3 + 91.0, z * 2.3 - 47.0) * 0.8
	var lake_distance := Vector2(x + 13.0, z - 5.0).length()
	var lake_basin := exp(-lake_distance * lake_distance / 115.0) * 3.4
	var valley := exp(-pow((z + 19.0) / 8.0, 2.0)) * 1.2
	return 2.4 + broad + detail - lake_basin - valley


func _create_terrain() -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_size := TERRAIN_SIZE * 0.5
	var step := TERRAIN_SIZE / float(TERRAIN_RESOLUTION)

	for z_index in range(TERRAIN_RESOLUTION):
		for x_index in range(TERRAIN_RESOLUTION):
			var x0 := -half_size + float(x_index) * step
			var x1 := x0 + step
			var z0 := -half_size + float(z_index) * step
			var z1 := z0 + step
			var a := Vector3(x0, _height_at(x0, z0), z0)
			var b := Vector3(x1, _height_at(x1, z0), z0)
			var c := Vector3(x0, _height_at(x0, z1), z1)
			var d := Vector3(x1, _height_at(x1, z1), z1)
			_add_terrain_vertex(surface, a)
			_add_terrain_vertex(surface, c)
			_add_terrain_vertex(surface, b)
			_add_terrain_vertex(surface, b)
			_add_terrain_vertex(surface, c)
			_add_terrain_vertex(surface, d)

	surface.generate_normals()
	var terrain_mesh := surface.commit()
	var terrain_material := StandardMaterial3D.new()
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 1.0
	terrain_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	terrain_mesh.surface_set_material(0, terrain_material)
	var terrain_instance := MeshInstance3D.new()
	terrain_instance.name = "ProceduralTerrain"
	terrain_instance.mesh = terrain_mesh
	add_child(terrain_instance)


func _add_terrain_vertex(surface: SurfaceTool, vertex: Vector3) -> void:
	var slope_tint := clampf((vertex.y - 1.0) / 7.0, 0.0, 1.0)
	var color := Color(0.19, 0.34, 0.16).lerp(Color(0.43, 0.43, 0.29), slope_tint)
	if vertex.y > 5.3:
		color = color.lerp(Color(0.48, 0.47, 0.41), 0.35)
	surface.set_color(color)
	surface.add_vertex(vertex)


func _create_water() -> void:
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(13.5, 10.5)
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.10, 0.39, 0.55, 0.82)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.18
	water_material.metallic = 0.08
	water_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	water_mesh.material = water_material
	var lake := MeshInstance3D.new()
	lake.name = "Lake"
	lake.mesh = water_mesh
	lake.position = Vector3(-13.0, WATER_LEVEL, 5.0)
	add_child(lake)


func _create_vegetation() -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.25
	trunk_mesh.height = 2.2
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.25, 0.15, 0.09)
	trunk_material.roughness = 1.0
	trunk_mesh.material = trunk_material

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.0
	crown_mesh.height = 1.9
	var crown_material := StandardMaterial3D.new()
	crown_material.albedo_color = Color(0.15, 0.31, 0.13)
	crown_material.roughness = 1.0
	crown_mesh.material = crown_material

	var forest_root := Node3D.new()
	forest_root.name = "Trees"
	add_child(forest_root)

	var placed := 0
	var attempts := 0
	while placed < TREE_COUNT and attempts < TREE_COUNT * 8:
		attempts += 1
		var x := random.randf_range(-TERRAIN_SIZE * 0.46, TERRAIN_SIZE * 0.46)
		var z := random.randf_range(-TERRAIN_SIZE * 0.46, TERRAIN_SIZE * 0.46)
		var height := _height_at(x, z)
		if height < 1.7 or Vector2(x + 13.0, z - 5.0).length() < 9.0:
			continue
		if random.randf() < 0.28:
			continue
		var tree := Node3D.new()
		tree.position = Vector3(x, height, z)
		tree.rotation.y = random.randf_range(0.0, TAU)
		var scale_factor := random.randf_range(0.72, 1.35)
		tree.scale = Vector3.ONE * scale_factor
		var trunk := MeshInstance3D.new()
		trunk.mesh = trunk_mesh
		trunk.position.y = 1.05
		tree.add_child(trunk)
		var crown := MeshInstance3D.new()
		crown.mesh = crown_mesh
		crown.position.y = 2.35
		crown.scale = Vector3(1.0, 1.25, 1.0)
		tree.add_child(crown)
		forest_root.add_child(tree)
		placed += 1


func _create_rocks() -> void:
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.8
	rock_mesh.height = 1.1
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color(0.39, 0.39, 0.36)
	rock_material.roughness = 1.0
	rock_mesh.material = rock_material
	var rocks_root := Node3D.new()
	rocks_root.name = "Rocks"
	add_child(rocks_root)

	for index in range(ROCK_COUNT):
		var x := random.randf_range(-TERRAIN_SIZE * 0.45, TERRAIN_SIZE * 0.45)
		var z := random.randf_range(-TERRAIN_SIZE * 0.45, TERRAIN_SIZE * 0.45)
		if Vector2(x + 13.0, z - 5.0).length() < 10.0:
			continue
		var rock := MeshInstance3D.new()
		rock.mesh = rock_mesh
		rock.position = Vector3(x, _height_at(x, z) + 0.35, z)
		rock.rotation = Vector3(
			random.randf_range(-0.3, 0.3),
			random.randf_range(0.0, TAU),
			random.randf_range(-0.3, 0.3)
		)
		rock.scale = Vector3(
			random.randf_range(0.65, 1.5),
			random.randf_range(0.5, 1.0),
			random.randf_range(0.7, 1.4)
		)
		rocks_root.add_child(rock)


func _create_camera() -> void:
	camera = Camera3D.new()
	camera.name = "EnvironmentCamera"
	camera.current = true
	camera.fov = 58.0
	add_child(camera)
	_update_camera_transform()


func _update_camera_transform() -> void:
	var horizontal_distance := camera_distance * cos(camera_pitch)
	var offset := Vector3(
		sin(camera_yaw) * horizontal_distance,
		-camera_distance * sin(camera_pitch),
		cos(camera_yaw) * horizontal_distance
	)
	camera.position = camera_pivot + offset
	camera.look_at(camera_pivot + Vector3(0.0, 1.0, 0.0), Vector3.UP)


func _update_camera_controls(delta: float) -> void:
	var movement := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		movement.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		movement.z += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		movement.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		movement.x += 1.0
	if movement.length_squared() > 0.0:
		var basis := Basis(Vector3.UP, camera_yaw)
		camera_pivot += basis * movement.normalized() * delta * camera_distance * 0.65
		_update_camera_transform()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_button := event as InputEventMouseButton
		if mouse_button.button_index == MOUSE_BUTTON_RIGHT:
			dragging_camera = mouse_button.pressed
			last_mouse_position = mouse_button.position
		elif mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_distance = maxf(14.0, camera_distance - 3.0)
			_update_camera_transform()
		elif mouse_button.pressed and mouse_button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_distance = minf(78.0, camera_distance + 3.0)
			_update_camera_transform()
	elif event is InputEventMouseMotion and dragging_camera:
		var motion := event as InputEventMouseMotion
		var difference := motion.position - last_mouse_position
		last_mouse_position = motion.position
		camera_yaw -= difference.x * 0.006
		camera_pitch = clampf(camera_pitch - difference.y * 0.004, -1.05, -0.25)
		_update_camera_transform()
