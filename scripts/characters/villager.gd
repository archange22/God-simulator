extends RefCounted

## Autonomous inhabitant with assigned work, resource hauling and rest cycles.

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
var family_id: String = ""
var family_name: String = ""
var parents: Array[int] = []
var children: Array[int] = []
var partner_id: int = -1
var life_stage: String = "Adulte"
var age_years: float = 24.0
var birth_year: int = 1
var lifespan_years: float = 90.0
var generation: int = 1
var job: String = "sans métier"
var house_color: Color = Color("#9b8055")
var relationships: Dictionary = {}
var rivalries: Array[int] = []
var rng := RandomNumberGenerator.new()

var assigned_building: String = ""
var work_mode: String = "gather"
var task_resource: String = ""
var work_animation: String = "idle"
var work_state: String = "waiting_for_building"
var is_working: bool = false
var workplace_active: bool = false
var resource_available: bool = false
var resource_node_id: String = ""
var work_timer: float = 0.0
var rest_timer: float = 0.0
var home_position: Vector2 = Vector2.ZERO
var workplace_position: Vector2 = Vector2.ZERO
var source_position: Vector2 = Vector2.ZERO
var stockpile_position: Vector2 = Vector2.ZERO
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
	family_id = str(data.get("family_id", ""))
	family_name = str(data.get("family_name", ""))
	parents.assign(data.get("parents", []))
	children.assign(data.get("children", []))
	age_years = maxf(0.0, float(data.get("age_years", 18.0 + float(posmod(identifier * 7, 35)))))
	birth_year = int(data.get("birth_year", 1 - int(floor(age_years))))
	lifespan_years = maxf(age_years + 1.0, float(data.get("lifespan_years", _default_lifespan_for_race())))
	generation = maxi(1, int(data.get("generation", 1)))
	life_stage = str(data.get("life_stage", "Adulte"))
	_remember("Je découvre ce continent.")


func advance(delta: float, bounds: Rect2, assignment: Dictionary) -> void:
	hunger = minf(100.0, hunger + delta * (0.22 + (1.0 - courage) * 0.04))
	tiredness = minf(100.0, tiredness + delta * 0.12)
	if assignment.is_empty():
		is_moving = false
		is_working = false
		work_animation = "idle"
		return

	assigned_building = str(assignment.get("building_type", assigned_building))
	work_mode = str(assignment.get("work_mode", work_mode))
	task_resource = str(assignment.get("resource_type", task_resource))
	work_animation = str(work_animation)
	workplace_active = bool(assignment.get("workplace_active", false))
	resource_available = bool(assignment.get("resource_available", false))
	resource_node_id = str(assignment.get("resource_node_id", ""))
	harvest_yield = float(assignment.get("harvest_yield", harvest_yield))
	workplace_position = assignment.get("workplace_position", workplace_position)
	home_position = assignment.get("home_position", home_position)
	source_position = assignment.get("resource_position", workplace_position)
	stockpile_position = assignment.get("stockpile_position", workplace_position)

	if not routine_initialized:
		work_state = "to_source" if work_mode == "gather" or work_mode == "builder" else "to_workplace"
		routine_initialized = true

	if assigned_building != "construction_yard" and not workplace_active and work_state not in ["to_stockpile", "waiting_delivery"]:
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
			is_working = false
			work_animation = "idle"
			if position.distance_to(source_position) < 4.0 and resource_available:
				work_state = "harvesting"
				work_timer = 3.6 if task_resource == "food" else 4.4
				is_working = true
				work_animation = _get_harvest_animation()
				current_goal = "récolter " + task_resource
		"harvesting":
			target = source_position
			is_working = resource_available
			work_animation = _get_harvest_animation() if resource_available else "idle"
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
			if work_timer <= 0.0 and not harvest_pending and resource_available:
				harvest_pending = true
				work_timer = 1.0
		"to_stockpile":
			target = stockpile_position
			is_working = false
			work_animation = "carry"
			if position.distance_to(stockpile_position) < 4.0:
				delivery_pending = true
				work_state = "waiting_delivery"
				current_goal = "livrer " + carried_resource
		"waiting_delivery":
			target = stockpile_position
			is_working = false
			work_animation = "idle"
			if carried_amount <= 0.0 and not delivery_pending:
				if work_mode == "builder":
					work_state = "to_workplace"
					target = workplace_position
				else:
					work_state = "going_home"
					target = home_position
					_remember("J'ai livré mes ressources au dépôt.")
		"to_workplace":
			target = workplace_position
			is_working = false
			work_animation = "idle"
			if position.distance_to(workplace_position) < 4.0 and workplace_active:
				work_state = "working"
				work_timer = 8.0
				is_working = true
				work_animation = _get_building_animation()
				current_goal = "travailler comme " + job
		"working":
			target = workplace_position
			is_working = workplace_active
			work_animation = _get_building_animation() if is_working else "idle"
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


func _default_lifespan_for_race() -> float:
	var minimum_age := 72
	var lifespan_span := 25
	match race:
		"Elfe":
			minimum_age = 110
			lifespan_span = 45
		"Orc":
			minimum_age = 62
			lifespan_span = 27
		"Gobelin":
			minimum_age = 54
			lifespan_span = 23
	return float(minimum_age + posmod(identifier * 19 + 7, lifespan_span))


func _get_harvest_animation() -> String:
	match task_resource:
		"food":
			return "farm"
		"wood":
			return "chop"
		"stone", "materials":
			return "mine"
	return "idle"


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
		"construction_yard":
			return "build"
		"watch_post":
			return "craft"
	return "idle"


func _remember(entry: String) -> void:
	memories.append(entry)
	if memories.size() > 5:
		memories.pop_front()
