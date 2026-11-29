extends RefCounted

## Autonomous inhabitant with a staffed workplace, resource hauling and rest cycle.

var identifier: int
var display_name: String
var race: String
var position: Vector2
var target: Vector2
var skin_color: Color
var clothing_color: Color
var hair_color: Color
var curiosity: float
var sociability: float
var courage: float
var hunger: float = 0.0
var tiredness: float = 0.0
var current_goal: String = "explore"
var is_moving: bool = false
var facing_direction: Vector2 = Vector2.DOWN
var memories: Array[String] = []
var culture_name: String = ""
var cultural_values: String = ""
var settlement_name: String = ""
var job: String = "sans métier"
var house_color: Color = Color("#9b8055")
var relationships: Dictionary = {}
var rivalries: Array[int] = []
var rng := RandomNumberGenerator.new()

var assigned_building: String = ""
var work_mode: String = "gather"
var task_resource: String = "food"
var work_animation: String = "idle"
var work_state: String = "to_source"
var is_working: bool = false
var workplace_active: bool = false
var work_timer: float = 0.0
var rest_timer: float = 0.0
var home_position: Vector2 = Vector2.ZERO
var workplace_position: Vector2 = Vector2.ZERO
var source_position: Vector2 = Vector2.ZERO
var delivery_position: Vector2 = Vector2.ZERO
var carried_resource: String = ""
var carried_amount: float = 0.0
var harvest_yield: float = 2.0
var harvest_pending: bool = false
var delivery_pending: bool = false
var routine_initialized: bool = false


func setup(data: Dictionary) -> void:
	identifier = int(data["id"])
	display_name = str(data["name"])
	race = str(data["race"])
	position = data["position"]
	target = position
	skin_color = data["skin"]
	clothing_color = data["clothes"]
	hair_color = data["hair"]
	curiosity = float(data["curiosity"])
	sociability = float(data["sociability"])
	courage = float(data["courage"])
	rng.seed = 7301 + identifier * 997
	_remember("Je découvre ce continent.")


func advance(delta: float, bounds: Rect2, settlement_center: Vector2) -> void:
	hunger = minf(100.0, hunger + delta * (0.22 + (1.0 - courage) * 0.04))
	tiredness = minf(100.0, tiredness + delta * 0.12)

	if not routine_initialized:
		home_position = settlement_center + Vector2(0.0, 42.0)
		workplace_position = settlement_center
		source_position = settlement_center + Vector2(-40.0, -20.0)
		delivery_position = settlement_center
		routine_initialized = true

	if assigned_building != "construction_yard" and not workplace_active:
		work_state = "waiting_for_building"
		target = home_position
		is_working = false
		work_animation = "idle"
	elif work_state == "waiting_for_building" and workplace_active:
		work_state = "to_source" if work_mode == "gather" or work_mode == "builder" else "to_workplace"

	match work_state:
		"waiting_for_building":
			target = home_position
			is_working = false
			work_animation = "idle"
		"to_source":
			target = source_position
			if position.distance_to(source_position) < 4.0:
				work_state = "harvesting"
				work_timer = 3.6 if task_resource == "food" else 4.4
				is_working = true
				work_animation = _get_harvest_animation()
				current_goal = "récolter " + task_resource
		"harvesting":
			target = source_position
			is_working = true
			work_animation = _get_harvest_animation()
			work_timer -= delta
			if work_timer <= 0.0:
				harvest_pending = true
				work_state = "waiting_harvest"
				work_timer = 1.0
				is_working = false
				work_animation = "idle"
		"waiting_harvest":
			target = source_position
			is_working = false
			work_animation = "idle"
			work_timer -= delta
			if work_timer <= 0.0 and not harvest_pending:
				harvest_pending = true
				work_timer = 1.0
		"to_delivery":
			target = delivery_position
			work_animation = "carry"
			if position.distance_to(delivery_position) < 4.0:
				delivery_pending = true
				work_state = "waiting_delivery"
				is_working = assigned_building == "construction_yard"
				work_animation = "build" if is_working else "idle"
				current_goal = "livrer " + carried_resource
		"waiting_delivery":
			target = delivery_position
			if carried_amount <= 0.0 and not delivery_pending:
				if work_mode == "builder":
					work_state = "working"
					work_timer = 3.8
					is_working = true
					work_animation = "build"
					current_goal = "construire"
				else:
					work_state = "going_home"
					target = home_position
					is_working = false
					work_animation = "idle"
		"to_workplace":
			target = workplace_position
			if position.distance_to(workplace_position) < 4.0 and workplace_active:
				work_state = "working"
				work_timer = 8.0
				is_working = true
				work_animation = _get_building_animation()
				current_goal = "travailler comme " + job
		"working":
			target = workplace_position if work_mode != "builder" else delivery_position
			is_working = true
			work_animation = "build" if work_mode == "builder" else _get_building_animation()
			work_timer -= delta
			if work_timer <= 0.0:
				work_state = "going_home"
				target = home_position
				is_working = false
				work_animation = "idle"
				current_goal = "rentrer chez soi"
				_remember("Ma tâche est terminée, je rentre me reposer.")
		"going_home":
			target = home_position
			is_working = false
			work_animation = "idle"
			if position.distance_to(home_position) < 4.0:
				work_state = "resting"
				rest_timer = 4.0 if work_mode == "builder" else 5.0
				tiredness = maxf(0.0, tiredness - 8.0)
		"resting":
			target = home_position
			is_working = false
			work_animation = "idle"
			rest_timer -= delta
			if rest_timer <= 0.0:
				if work_mode == "gather" or work_mode == "builder":
					work_state = "to_source"
					target = source_position
				else:
					work_state = "to_workplace"
					target = workplace_position
				_remember("Je reprends mon travail.")

	var direction := target - position
	is_moving = direction.length() > 1.0
	if is_moving:
		var normalized_direction := direction.normalized()
		if absf(normalized_direction.x) > absf(normalized_direction.y):
			facing_direction = Vector2.RIGHT if normalized_direction.x > 0.0 else Vector2.LEFT
		else:
			facing_direction = Vector2.DOWN if normalized_direction.y > 0.0 else Vector2.UP
		var speed := 11.0 + curiosity * 4.0
		var next_position := position + normalized_direction * minf(direction.length(), speed * delta)
		var low := bounds.position + Vector2(3.0, 3.0)
		var high := bounds.end - Vector2(3.0, 3.0)
		position = Vector2(clampf(next_position.x, low.x, high.x), clampf(next_position.y, low.y, high.y))


func _get_harvest_animation() -> String:
	match task_resource:
		"food":
			return "farm"
		"wood":
			return "chop"
		"materials":
			return "mine"
	return "gather"


func _get_building_animation() -> String:
	match assigned_building:
		"forge":
			return "forge"
		"workshop":
			return "craft"
		"market":
			return "trade"
		"farm":
			return "farm"
		"lumber_camp":
			return "chop"
		"quarry":
			return "mine"
	return "idle"


func _remember(entry: String) -> void:
	memories.append(entry)
	if memories.size() > 5:
		memories.pop_front()
