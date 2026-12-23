extends Node3D

## First isolated 3D environment prototype for Lost World.
## This scene is deliberately separate from the current 2D main scene.
## It validates terrain scale, lighting, water, vegetation and camera controls.

const TERRAIN_SIZE := 84.0
const TERRAIN_RESOLUTION := 72
const TREE_COUNT := 145
const GRASS_COUNT := 1100
const ROCK_COUNT := 38
const RIVER_WIDTH := 2.15
var river_path_points := PackedVector2Array([
	Vector2(-38.0, 34.0),
	Vector2(-31.0, 25.0),
	Vector2(-25.0, 17.0),
	Vector2(-20.0, 9.0),
	Vector2(-15.0, 3.0),
	Vector2(-9.0, -3.0),
	Vector2(-4.0, -10.0),
	Vector2(5.0, -16.0),
	Vector2(15.0, -22.0),
	Vector2(26.0, -29.0),
	Vector2(37.0, -37.0)
])

var terrain_noise := FastNoiseLite.new()
var camera: Camera3D
var camera_pivot := Vector3(0.0, 0.0, 0.0)
var camera_distance := 48.0
var camera_yaw := 0.0
var camera_pitch := -0.62
var dragging_camera := false
var last_mouse_position := Vector2.ZERO
var touch_positions: Dictionary = {}
var last_touch_pinch_distance := 0.0
var last_touch_centroid := Vector2.ZERO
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
	_create_reeds()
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


func _distance_to_river(point: Vector2) -> float:
	var nearest_squared := INF
	for index in range(river_path_points.size() - 1):
		var start: Vector2 = river_path_points[index]
		var finish: Vector2 = river_path_points[index + 1]
		var segment := finish - start
		var segment_length_squared := segment.length_squared()
		if segment_length_squared <= 0.0001:
			continue
		var amount := clampf((point - start).dot(segment) / segment_length_squared, 0.0, 1.0)
		var closest := start + segment * amount
		nearest_squared = minf(nearest_squared, point.distance_squared_to(closest))
	return sqrt(nearest_squared)


func _height_at(x: float, z: float) -> float:
	var broad := terrain_noise.get_noise_2d(x, z) * 3.8
	var detail := terrain_noise.get_noise_2d(x * 2.3 + 91.0, z * 2.3 - 47.0) * 0.8
	var lake_distance := Vector2(x + 13.0, z - 5.0).length()
	var lake_basin := exp(-lake_distance * lake_distance / 115.0) * 3.4
	var river_distance := _distance_to_river(Vector2(x, z))
	var river_channel := exp(-pow(river_distance / 2.7, 2.0)) * 2.7
	# Let the river enter the lake without carving a second, deeper basin through it.
	river_channel *= clampf(lake_distance / 8.0, 0.0, 1.0)
	var valley := exp(-pow((z + 19.0) / 8.0, 2.0)) * 1.2
	return 2.4 + broad + detail - lake_basin - river_channel - valley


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
	var terrain_body := StaticBody3D.new()
	terrain_body.name = "TerrainBody"
	var terrain_instance := MeshInstance3D.new()
	terrain_instance.name = "ProceduralTerrain"
	terrain_instance.mesh = terrain_mesh
	terrain_body.add_child(terrain_instance)

	var terrain_collision := CollisionShape3D.new()
	terrain_collision.name = "TerrainCollision"
	terrain_collision.shape = terrain_mesh.create_trimesh_shape()
	terrain_body.add_child(terrain_collision)
	add_child(terrain_body)


func _add_terrain_vertex(surface: SurfaceTool, vertex: Vector3) -> void:
	var elevation_tint := clampf((vertex.y - 1.0) / 8.0, 0.0, 1.0)
	var patch_noise := terrain_noise.get_noise_2d(vertex.x * 0.42 + 170.0, vertex.z * 0.42 - 93.0)
	var moisture := clampf(0.5 + patch_noise * 0.5, 0.0, 1.0)
	var grass_color := Color(0.16, 0.31, 0.14).lerp(Color(0.29, 0.39, 0.18), moisture)
	var dry_color := Color(0.38, 0.36, 0.23)
	var color := grass_color.lerp(dry_color, clampf((0.28 - moisture) * 1.4, 0.0, 0.55))
	color = color.lerp(Color(0.43, 0.43, 0.38), elevation_tint * 0.72)
	if vertex.y > 6.5:
		color = color.lerp(Color(0.55, 0.54, 0.48), 0.38)
	surface.set_color(color)
	surface.add_vertex(vertex)


func _create_water() -> void:
	var water_material := StandardMaterial3D.new()
	water_material.albedo_color = Color(0.12, 0.43, 0.62, 0.84)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_material.roughness = 0.16
	water_material.metallic = 0.12
	water_material.cull_mode = BaseMaterial3D.CULL_DISABLED

	var lake_mesh := SphereMesh.new()
	lake_mesh.radius = 1.0
	lake_mesh.height = 0.12
	lake_mesh.radial_segments = 48
	lake_mesh.rings = 12
	lake_mesh.material = water_material
	var lake := MeshInstance3D.new()
	lake.name = "Lake"
	lake.mesh = lake_mesh
	lake.position = Vector3(-13.0, _height_at(-13.0, 5.0) + 0.38, 5.0)
	lake.scale = Vector3(6.6, 1.0, 4.9)
	lake.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lake)

	_create_river(water_material)


func _create_river(water_material: StandardMaterial3D) -> void:
	var river_points: Array[Vector2] = []
	for segment_index in range(river_path_points.size() - 1):
		var start: Vector2 = river_path_points[segment_index]
		var finish: Vector2 = river_path_points[segment_index + 1]
		for sample_index in range(6):
			var amount := float(sample_index) / 6.0
			river_points.append(start.lerp(finish, amount))
	river_points.append(river_path_points[river_path_points.size() - 1])

	var river_surface := SurfaceTool.new()
	river_surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(river_points.size() - 1):
		var current := river_points[index]
		var following := river_points[index + 1]
		var tangent := (following - current).normalized()
		var side := Vector2(-tangent.y, tangent.x) * (RIVER_WIDTH * 0.5)
		var left_a := current + side
		var right_a := current - side
		var left_b := following + side
		var right_b := following - side
		var a := Vector3(left_a.x, _height_at(left_a.x, left_a.y) + 0.28, left_a.y)
		var b := Vector3(right_a.x, _height_at(right_a.x, right_a.y) + 0.28, right_a.y)
		var c := Vector3(left_b.x, _height_at(left_b.x, left_b.y) + 0.28, left_b.y)
		var d := Vector3(right_b.x, _height_at(right_b.x, right_b.y) + 0.28, right_b.y)
		river_surface.add_vertex(a)
		river_surface.add_vertex(c)
		river_surface.add_vertex(b)
		river_surface.add_vertex(c)
		river_surface.add_vertex(d)
		river_surface.add_vertex(b)

	river_surface.generate_normals()
	var river_mesh := river_surface.commit()
	river_mesh.surface_set_material(0, water_material)
	var river := MeshInstance3D.new()
	river.name = "River"
	river.mesh = river_mesh
	river.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(river)


func _create_vegetation() -> void:
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.25
	trunk_mesh.height = 2.2
	trunk_mesh.radial_segments = 7
	var trunk_material := StandardMaterial3D.new()
	trunk_material.albedo_color = Color(0.25, 0.15, 0.09)
	trunk_material.roughness = 1.0
	trunk_mesh.material = trunk_material

	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.0
	crown_mesh.height = 1.9
	crown_mesh.radial_segments = 10
	crown_mesh.rings = 6
	var crown_material := StandardMaterial3D.new()
	crown_material.albedo_color = Color.WHITE
	crown_material.roughness = 1.0
	crown_mesh.material = crown_material

	var forest_root := Node3D.new()
	forest_root.name = "Trees"
	add_child(forest_root)

	var trunk_multimesh := MultiMesh.new()
	trunk_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	trunk_multimesh.mesh = trunk_mesh
	var crown_multimesh := MultiMesh.new()
	crown_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	crown_multimesh.use_colors = true
	crown_multimesh.mesh = crown_mesh

	var trunk_transforms: Array[Transform3D] = []
	var crown_transforms: Array[Transform3D] = []
	var crown_colors: Array[Color] = []
	var placed := 0
	var attempts := 0
	while placed < TREE_COUNT and attempts < TREE_COUNT * 12:
		attempts += 1
		var x := random.randf_range(-TERRAIN_SIZE * 0.46, TERRAIN_SIZE * 0.46)
		var z := random.randf_range(-TERRAIN_SIZE * 0.46, TERRAIN_SIZE * 0.46)
		var point := Vector2(x, z)
		var height := _height_at(x, z)
		if height < 1.7:
			continue
		if Vector2(x + 13.0, z - 5.0).length() < 10.0:
			continue
		if _distance_to_river(point) < 3.4 or random.randf() < 0.24:
			continue

		var scale_factor := random.randf_range(0.72, 1.38)
		var yaw := random.randf_range(0.0, TAU)
		var trunk_basis := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scale_factor)
		trunk_transforms.append(Transform3D(trunk_basis, Vector3(x, height + 1.1 * scale_factor, z)))

		var central_offset := Vector3(0.0, 2.38, 0.0)
		var left_offset := Vector3(-0.62, 2.12, 0.12)
		var right_offset := Vector3(0.56, 2.18, -0.18)
		var central_scale := Vector3(0.92, 1.05, 0.92)
		var side_scale := Vector3(0.66, 0.76, 0.68)
		var cluster_offsets: Array[Vector3] = [central_offset, left_offset, right_offset]
		var cluster_scales: Array[Vector3] = [central_scale, side_scale, side_scale]
		var cluster_colors: Array[Color] = [
			Color(0.58, 0.75, 0.40),
			Color(0.47, 0.66, 0.33),
			Color(0.64, 0.79, 0.44)
		]
		# A subtle per-tree palette shift breaks up repeated canopy colors without
		# adding materials, meshes, draw calls or per-frame work.
		var palette_shift := random.randf_range(-0.12, 0.12)
		var palette_target := Color(0.30, 0.46, 0.25) if palette_shift < 0.0 else Color(0.76, 0.79, 0.48)
		for cluster_index in range(3):
			var offset: Vector3 = cluster_offsets[cluster_index]
			var local_scale: Vector3 = cluster_scales[cluster_index] * scale_factor
			var cluster_basis := Basis(Vector3.UP, yaw + float(cluster_index) * 0.8).scaled(local_scale)
			var cluster_position := Vector3(x, height, z) + Basis(Vector3.UP, yaw) * (offset * scale_factor)
			crown_transforms.append(Transform3D(cluster_basis, cluster_position))
			crown_colors.append(cluster_colors[cluster_index].lerp(palette_target, absf(palette_shift)))
		placed += 1

	trunk_multimesh.instance_count = placed
	crown_multimesh.instance_count = crown_transforms.size()
	for index in range(placed):
		trunk_multimesh.set_instance_transform(index, trunk_transforms[index])
	for index in range(crown_transforms.size()):
		crown_multimesh.set_instance_transform(index, crown_transforms[index])
		crown_multimesh.set_instance_color(index, crown_colors[index])

	var trunks := MultiMeshInstance3D.new()
	trunks.name = "TreeTrunks"
	trunks.multimesh = trunk_multimesh
	forest_root.add_child(trunks)
	var crowns := MultiMeshInstance3D.new()
	crowns.name = "TreeCanopies"
	crowns.multimesh = crown_multimesh
	forest_root.add_child(crowns)

	_create_grass()
	_create_shrubs()


func _create_grass() -> void:
	var blade_mesh := CylinderMesh.new()
	blade_mesh.top_radius = 0.008
	blade_mesh.bottom_radius = 0.045
	blade_mesh.height = 0.34
	blade_mesh.radial_segments = 5
	var grass_material := StandardMaterial3D.new()
	grass_material.albedo_color = Color.WHITE
	grass_material.roughness = 1.0
	blade_mesh.material = grass_material

	var grass_multimesh := MultiMesh.new()
	grass_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	grass_multimesh.use_colors = true
	grass_multimesh.mesh = blade_mesh

	var grass_transforms: Array[Transform3D] = []
	var grass_colors: Array[Color] = []
	var placed := 0
	var attempts := 0
	while placed < GRASS_COUNT and attempts < GRASS_COUNT * 5:
		attempts += 1
		var x := random.randf_range(-TERRAIN_SIZE * 0.47, TERRAIN_SIZE * 0.47)
		var z := random.randf_range(-TERRAIN_SIZE * 0.47, TERRAIN_SIZE * 0.47)
		var point := Vector2(x, z)
		if _height_at(x, z) < 1.25:
			continue
		if Vector2(x + 13.0, z - 5.0).length() < 8.0 or _distance_to_river(point) < 1.8:
			continue
		var scale_factor := random.randf_range(0.65, 1.35)
		var yaw := random.randf_range(0.0, TAU)
		var basis := Basis(Vector3.UP, yaw).scaled(Vector3(scale_factor, scale_factor, scale_factor))
		grass_transforms.append(Transform3D(basis, Vector3(x, _height_at(x, z) + 0.16, z)))
		var tint_roll := random.randf()
		var tint := Color(0.56, 0.72, 0.38)
		if tint_roll > 0.66:
			tint = Color(0.43, 0.61, 0.29)
		elif tint_roll < 0.18:
			tint = Color(0.68, 0.75, 0.42)
		grass_colors.append(tint)
		placed += 1

	grass_multimesh.instance_count = placed
	for index in range(placed):
		grass_multimesh.set_instance_transform(index, grass_transforms[index])
		grass_multimesh.set_instance_color(index, grass_colors[index])
	var grass_instance := MultiMeshInstance3D.new()
	grass_instance.name = "GrassClumps"
	grass_instance.multimesh = grass_multimesh
	add_child(grass_instance)



func _create_shrubs() -> void:
	var shrub_mesh := SphereMesh.new()
	shrub_mesh.radius = 1.0
	shrub_mesh.height = 1.55
	shrub_mesh.radial_segments = 8
	shrub_mesh.rings = 5
	var shrub_material := StandardMaterial3D.new()
	shrub_material.albedo_color = Color.WHITE
	shrub_material.roughness = 1.0
	shrub_mesh.material = shrub_material

	var shrub_multimesh := MultiMesh.new()
	shrub_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	shrub_multimesh.use_colors = true
	shrub_multimesh.mesh = shrub_mesh
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []

	var placed := 0
	var attempts := 0
	while placed < 72 and attempts < 72 * 10:
		attempts += 1
		var x := random.randf_range(-TERRAIN_SIZE * 0.46, TERRAIN_SIZE * 0.46)
		var z := random.randf_range(-TERRAIN_SIZE * 0.46, TERRAIN_SIZE * 0.46)
		var point := Vector2(x, z)
		if _height_at(x, z) < 1.5:
			continue
		if Vector2(x + 13.0, z - 5.0).length() < 9.5 or _distance_to_river(point) < 3.0:
			continue
		var size_factor := random.randf_range(0.55, 1.05)
		var yaw := random.randf_range(0.0, TAU)
		var clump_offsets: Array[Vector3] = [
			Vector3(0.0, 0.32, 0.0),
			Vector3(-0.34, 0.25, 0.12),
			Vector3(0.28, 0.28, -0.18)
		]
		for clump_index in range(clump_offsets.size()):
			var offset: Vector3 = clump_offsets[clump_index] * size_factor
			var clump_scale := Vector3(0.48, 0.48, 0.48) * size_factor
			if clump_index > 0:
				clump_scale *= 0.82
			var basis := Basis(Vector3.UP, yaw + float(clump_index)).scaled(clump_scale)
			transforms.append(Transform3D(basis, Vector3(x, _height_at(x, z), z) + offset))
			var tint := Color(0.42, 0.60, 0.28)
			if clump_index == 1:
				tint = Color(0.34, 0.52, 0.24)
			elif clump_index == 2:
				tint = Color(0.51, 0.66, 0.31)
			colors.append(tint)
		placed += 1

	shrub_multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		shrub_multimesh.set_instance_transform(index, transforms[index])
		shrub_multimesh.set_instance_color(index, colors[index])

	var shrubs := MultiMeshInstance3D.new()
	shrubs.name = "Shrubs"
	shrubs.multimesh = shrub_multimesh
	add_child(shrubs)


func _create_reeds() -> void:
	var reed_mesh := CylinderMesh.new()
	reed_mesh.top_radius = 0.012
	reed_mesh.bottom_radius = 0.035
	reed_mesh.height = 0.95
	reed_mesh.radial_segments = 5
	var reed_material := StandardMaterial3D.new()
	reed_material.albedo_color = Color.WHITE
	reed_material.roughness = 1.0
	reed_mesh.material = reed_material

	var reed_multimesh := MultiMesh.new()
	reed_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	reed_multimesh.use_colors = true
	reed_multimesh.mesh = reed_mesh
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []

	for clump_index in range(28):
		var segment_index := random.randi_range(0, river_path_points.size() - 2)
		var start: Vector2 = river_path_points[segment_index]
		var finish: Vector2 = river_path_points[segment_index + 1]
		var tangent := (finish - start).normalized()
		var bank_direction := Vector2(-tangent.y, tangent.x)
		var center := start.lerp(finish, random.randf_range(0.12, 0.88))
		var bank_side := -1.0 if random.randf() < 0.5 else 1.0
		center += bank_direction * bank_side * random.randf_range(1.35, 2.2)
		if Vector2(center.x + 13.0, center.y - 5.0).length() < 8.5:
			continue
		for reed_index in range(4):
			var x := center.x + random.randf_range(-0.3, 0.3)
			var z := center.y + random.randf_range(-0.3, 0.3)
			var height := random.randf_range(0.72, 1.12)
			var yaw := random.randf_range(0.0, TAU)
			var tilt := random.randf_range(-0.12, 0.12)
			var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
			basis = basis.scaled(Vector3.ONE * height)
			transforms.append(Transform3D(basis, Vector3(x, _height_at(x, z) + 0.42, z)))
			var reed_tint := Color(0.48, 0.55, 0.27)
			if reed_index % 2 == 0:
				reed_tint = Color(0.62, 0.61, 0.33)
			colors.append(reed_tint)

	reed_multimesh.instance_count = transforms.size()
	for index in range(transforms.size()):
		reed_multimesh.set_instance_transform(index, transforms[index])
		reed_multimesh.set_instance_color(index, colors[index])

	var reeds := MultiMeshInstance3D.new()
	reeds.name = "RiverbankReeds"
	reeds.multimesh = reed_multimesh
	add_child(reeds)


func _create_rocks() -> void:
	var rock_mesh := SphereMesh.new()
	rock_mesh.radius = 0.8
	rock_mesh.height = 1.1
	rock_mesh.radial_segments = 8
	rock_mesh.rings = 5
	var rock_material := StandardMaterial3D.new()
	rock_material.albedo_color = Color.WHITE
	rock_material.vertex_color_use_as_albedo = true
	rock_material.roughness = 1.0
	rock_mesh.material = rock_material

	var rock_multimesh := MultiMesh.new()
	rock_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	rock_multimesh.use_colors = true
	rock_multimesh.mesh = rock_mesh
	var rock_transforms: Array[Transform3D] = []
	var rock_colors: Array[Color] = []
	var placed := 0
	var attempts := 0
	while placed < ROCK_COUNT and attempts < ROCK_COUNT * 5:
		attempts += 1
		var x := random.randf_range(-TERRAIN_SIZE * 0.45, TERRAIN_SIZE * 0.45)
		var z := random.randf_range(-TERRAIN_SIZE * 0.45, TERRAIN_SIZE * 0.45)
		var point := Vector2(x, z)
		if Vector2(x + 13.0, z - 5.0).length() < 10.0 or _distance_to_river(point) < 2.0:
			continue
		var rock_scale := Vector3(
			random.randf_range(0.65, 1.5),
			random.randf_range(0.5, 1.0),
			random.randf_range(0.7, 1.4)
		)
		var yaw := random.randf_range(0.0, TAU)
		var tilt := random.randf_range(-0.3, 0.3)
		var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, tilt)
		basis = basis.scaled(rock_scale)
		rock_transforms.append(Transform3D(basis, Vector3(x, _height_at(x, z) + 0.35, z)))
		var palette_roll := random.randf()
		var rock_color := Color(0.48, 0.47, 0.43)
		if palette_roll < 0.24:
			rock_color = Color(0.37, 0.40, 0.40)
		elif palette_roll > 0.78:
			rock_color = Color(0.55, 0.51, 0.44)
		rock_colors.append(rock_color)
		placed += 1

	rock_multimesh.instance_count = placed
	for index in range(placed):
		rock_multimesh.set_instance_transform(index, rock_transforms[index])
		rock_multimesh.set_instance_color(index, rock_colors[index])

	var rocks := MultiMeshInstance3D.new()
	rocks.name = "Rocks"
	rocks.multimesh = rock_multimesh
	add_child(rocks)

	# Keep rock rendering batched while giving explorers solid obstacles.
	# One shared convex resource is reused by every collision node.
	var rock_shape := rock_mesh.create_convex_shape(true, true)
	var rock_collision_body := StaticBody3D.new()
	rock_collision_body.name = "RockCollisions"
	for index in range(placed):
		var rock_collision := CollisionShape3D.new()
		rock_collision.name = "RockCollision_%02d" % index
		rock_collision.shape = rock_shape
		rock_collision.transform = rock_transforms[index]
		rock_collision_body.add_child(rock_collision)
	add_child(rock_collision_body)

func _create_camera() -> void:
	camera = Camera3D.new()
	camera.name = "EnvironmentCamera"
	camera.current = true
	camera.fov = 58.0
	add_child(camera)
	_update_camera_transform()


func _clamp_camera_pivot() -> void:
	# Keep keyboard and touch panning inside the generated terrain footprint.
	var limit := TERRAIN_SIZE * 0.5 - 4.0
	camera_pivot.x = clampf(camera_pivot.x, -limit, limit)
	camera_pivot.z = clampf(camera_pivot.z, -limit, limit)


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
		_clamp_camera_pivot()
		_update_camera_transform()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			touch_positions[touch.index] = touch.position
			_reset_touch_gesture_baseline()
		else:
			touch_positions.erase(touch.index)
			_reset_touch_gesture_baseline()
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if not touch_positions.has(drag.index):
			return
		touch_positions[drag.index] = drag.position
		if touch_positions.size() == 1:
			camera_yaw -= drag.relative.x * 0.006
			camera_pitch = clampf(camera_pitch - drag.relative.y * 0.004, -1.05, -0.25)
			_update_camera_transform()
		elif touch_positions.size() >= 2:
			var positions: Array = touch_positions.values()
			var first_position: Vector2 = positions[0]
			var second_position: Vector2 = positions[1]
			var pinch_distance := first_position.distance_to(second_position)
			var centroid := (first_position + second_position) * 0.5
			if last_touch_pinch_distance > 0.0:
				camera_distance = clampf(
					camera_distance - (pinch_distance - last_touch_pinch_distance) * 0.035,
					14.0,
					78.0
				)
				var pan_delta := centroid - last_touch_centroid
				var camera_right := camera.global_transform.basis.x
				var camera_forward := -camera.global_transform.basis.z
				var ground_forward := Vector3(camera_forward.x, 0.0, camera_forward.z).normalized()
				camera_pivot -= camera_right * pan_delta.x * camera_distance * 0.0015
				camera_pivot += ground_forward * pan_delta.y * camera_distance * 0.0015
				_clamp_camera_pivot()
			last_touch_pinch_distance = pinch_distance
			last_touch_centroid = centroid
			_update_camera_transform()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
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



func _reset_touch_gesture_baseline() -> void:
	if touch_positions.size() >= 2:
		var positions: Array = touch_positions.values()
		var first_position: Vector2 = positions[0]
		var second_position: Vector2 = positions[1]
		last_touch_pinch_distance = first_position.distance_to(second_position)
		last_touch_centroid = (first_position + second_position) * 0.5
	else:
		last_touch_pinch_distance = 0.0
		last_touch_centroid = Vector2.ZERO
