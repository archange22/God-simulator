extends Node3D

## A minimal autonomous person for the first Lost World exploration prototype.
## Each person keeps private memories and chooses routes that favour unfamiliar ground.

signal learned(agent_id: int, discovery_id: String, discovery_label: String)

const WALK_SPEED := 1.45
const ARRIVAL_DISTANCE := 1.25
const DETECTION_RADIUS := 8.5
const MEMORY_SAMPLE_INTERVAL := 3.5
const WORLD_LIMIT := 38.0

var _world: Node3D
var _agent_id := 0
var _rng := RandomNumberGenerator.new()
var _elapsed := 0.0
var _observation_timer := 0.0
var _memory_timer := 0.0
var _target := Vector3.ZERO
var _known_discoveries: Dictionary = {}
var _visited_positions: Array[Vector2] = []
var _visual_root: Node3D
var _left_arm: MeshInstance3D
var _right_arm: MeshInstance3D
var _left_leg: MeshInstance3D
var _right_leg: MeshInstance3D
var _head: MeshInstance3D
var _is_walking := false


func configure(world: Node3D, agent_id: int, spawn_position: Vector3, seed_value: int) -> void:
	_world = world
	_agent_id = agent_id
	_rng.seed = seed_value
	global_position = spawn_position
	_build_appearance()
	_choose_new_destination()


func _process(delta: float) -> void:
	if _world == null:
		return

	_elapsed += delta
	_observation_timer += delta
	_memory_timer += delta

	_update_exploration(delta)
	_animate_walking(_is_walking)

	if _observation_timer >= 0.35:
		_observation_timer = 0.0
		_observe_surroundings()

	if _memory_timer >= MEMORY_SAMPLE_INTERVAL:
		_memory_timer = 0.0
		_remember_current_place()


func get_known_discoveries() -> Dictionary:
	return _known_discoveries.duplicate(true)


func _update_exploration(delta: float) -> void:
	_is_walking = false
	var horizontal_target := Vector2(_target.x, _target.z)
	var current_position := Vector2(global_position.x, global_position.z)
	var difference := horizontal_target - current_position

	if difference.length() <= ARRIVAL_DISTANCE:
		_choose_new_destination()
		return

	var direction_2d := difference.normalized()
	var next_x := global_position.x + direction_2d.x * WALK_SPEED * delta
	var next_z := global_position.z + direction_2d.y * WALK_SPEED * delta

	if not _is_walkable(next_x, next_z):
		_choose_new_destination()
		return

	var surface_height := float(_world.call("_height_at", next_x, next_z))
	global_position = Vector3(next_x, surface_height, next_z)

	var facing_angle := atan2(-direction_2d.x, -direction_2d.y)
	rotation.y = lerp_angle(rotation.y, facing_angle, clampf(delta * 6.0, 0.0, 1.0))
	_is_walking = true


func _choose_new_destination() -> void:
	var best_candidate := Vector2(global_position.x, global_position.z)
	var best_score := -INF

	for attempt in range(20):
		var angle := _rng.randf_range(0.0, TAU)
		var distance := _rng.randf_range(9.0, 17.0)
		var candidate := Vector2(
			global_position.x + cos(angle) * distance,
			global_position.z + sin(angle) * distance
		)
		if not _is_walkable(candidate.x, candidate.y):
			continue

		var novelty := 22.0
		if not _visited_positions.is_empty():
			novelty = INF
			for remembered_position in _visited_positions:
				novelty = minf(novelty, candidate.distance_to(remembered_position))

		var score := novelty + _rng.randf_range(-2.5, 2.5)
		if score > best_score:
			best_score = score
			best_candidate = candidate

	if best_score == -INF:
		_animate_walking(false)
		_target = global_position
		return

	var target_height := float(_world.call("_height_at", best_candidate.x, best_candidate.y))
	_target = Vector3(best_candidate.x, target_height, best_candidate.y)


func _is_walkable(x: float, z: float) -> bool:
	if absf(x) > WORLD_LIMIT or absf(z) > WORLD_LIMIT:
		return false

	var height := float(_world.call("_height_at", x, z))
	if height < 1.2:
		return false

	var river_distance := float(_world.call("_distance_to_river", Vector2(x, z)))
	if river_distance < 1.9:
		return false

	var lake_distance := Vector2(x + 13.0, z - 5.0).length()
	if lake_distance < 7.7:
		return false

	return true


func _observe_surroundings() -> void:
	var sites := get_tree().get_nodes_in_group("world_discovery_sites")
	for site in sites:
		if not site is Node3D:
			continue

		var discovery_id := str(site.get_meta("discovery_id", ""))
		if discovery_id.is_empty() or _known_discoveries.has(discovery_id):
			continue

		var radius := float(site.get_meta("discovery_radius", DETECTION_RADIUS))
		var distance := global_position.distance_to((site as Node3D).global_position)
		if distance > radius:
			continue

		var discovery_label := str(site.get_meta("discovery_label", "Lieu inconnu"))
		_known_discoveries[discovery_id] = {
			"label": discovery_label,
			"position": (site as Node3D).global_position,
			"first_observed_at": _elapsed
		}
		learned.emit(_agent_id, discovery_id, discovery_label)


func _remember_current_place() -> void:
	var remembered := Vector2(global_position.x, global_position.z)
	_visited_positions.append(remembered)
	if _visited_positions.size() > 18:
		_visited_positions.pop_front()


func _build_appearance() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "HumanBody"
	add_child(_visual_root)

	var skin_tones: Array[Color] = [
		Color(0.48, 0.30, 0.20),
		Color(0.62, 0.41, 0.29),
		Color(0.72, 0.52, 0.38),
		Color(0.38, 0.23, 0.16),
		Color(0.56, 0.36, 0.25)
	]
	var tunic_colors: Array[Color] = [
		Color(0.30, 0.25, 0.17),
		Color(0.27, 0.31, 0.20),
		Color(0.35, 0.24, 0.18),
		Color(0.28, 0.28, 0.25),
		Color(0.38, 0.30, 0.18)
	]
	var skin_material := _make_material(skin_tones[_agent_id % skin_tones.size()])
	var tunic_material := _make_material(tunic_colors[_agent_id % tunic_colors.size()])

	_add_capsule("Torso", 0.25, 0.88, Vector3(0.0, 1.02, 0.0), tunic_material)
	_head = _add_sphere("Head", 0.19, Vector3(0.0, 1.66, 0.0), skin_material)
	_left_arm = _add_capsule("LeftArm", 0.085, 0.68, Vector3(-0.32, 1.02, 0.0), skin_material)
	_right_arm = _add_capsule("RightArm", 0.085, 0.68, Vector3(0.32, 1.02, 0.0), skin_material)
	_left_leg = _add_capsule("LeftLeg", 0.105, 0.72, Vector3(-0.13, 0.40, 0.0), tunic_material)
	_right_leg = _add_capsule("RightLeg", 0.105, 0.72, Vector3(0.13, 0.40, 0.0), tunic_material)

	_left_arm.rotation.z = deg_to_rad(-9.0)
	_right_arm.rotation.z = deg_to_rad(9.0)


func _add_capsule(
	part_name: String,
	radius: float,
	height: float,
	offset: Vector3,
	material: Material
) -> MeshInstance3D:
	var capsule := CapsuleMesh.new()
	capsule.radius = radius
	capsule.height = height
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = capsule
	instance.position = offset
	instance.material_override = material
	_visual_root.add_child(instance)
	return instance


func _add_sphere(
	part_name: String,
	radius: float,
	offset: Vector3,
	material: Material
) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	var instance := MeshInstance3D.new()
	instance.name = part_name
	instance.mesh = sphere
	instance.position = offset
	instance.material_override = material
	_visual_root.add_child(instance)
	return instance


func _make_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.92
	return material


func _animate_walking(is_walking: bool) -> void:
	if _visual_root == null:
		return

	var phase := _elapsed * 8.0 + float(_agent_id) * 0.8
	var arm_swing := 0.42 if is_walking else 0.025
	var leg_swing := arm_swing * 0.72
	_left_arm.rotation.x = sin(phase) * arm_swing
	_right_arm.rotation.x = -sin(phase) * arm_swing
	_left_leg.rotation.x = -sin(phase) * leg_swing
	_right_leg.rotation.x = sin(phase) * leg_swing
	_head.rotation.y = sin(_elapsed * 0.8 + float(_agent_id)) * 0.10
	_head.rotation.x = sin(_elapsed * 1.35 + float(_agent_id) * 0.7) * 0.035
	if is_walking:
		_visual_root.position.y = absf(sin(phase * 2.0)) * 0.025
		_visual_root.rotation.z = sin(phase) * 0.018
	else:
		_visual_root.position.y = sin(_elapsed * 2.1 + float(_agent_id)) * 0.012
		_visual_root.rotation.z = 0.0
