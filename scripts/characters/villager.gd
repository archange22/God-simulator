extends RefCounted

## Autonomous inhabitant with assigned work, visible hauling and rest cycles.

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
var is_working: bool = false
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

# The active assignment is refreshed by the world each simulation step.
var assigned_building: String = ""
var work_mode: String = "gather"
var assigned_activity: String = ""
var activity: String = ""
var resource_type: String = ""
var resource_node_id: String = ""
var resource_available: bool = false
var workplace_active: bool = false
var work_state: String = "to_source"
var work_timer: float = 0.0
var rest_timer: float = 0.0
var home_position: Vector2 = Vector2.ZERO
var workplace_position: Vector2 = Vector2.ZERO
var resource_position: Vector2 = Vector2.ZERO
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
	_remember("Je découvre ce continent.")


func advance(delta: float, bounds: Rect2, assignment: Dictionary) -> void:
	hunger = minf(100.0, hunger + delta * (0.22 + (1.0 - courage) * 0.04))
	tiredness = minf(100.0, tiredness + delta * 0.12)
	if assignment.is_empty():
		is_moving = false
		is_working = false
		activity = ""
		return

	assigned_building = str(assignment.get("building_type", assigned_building))
	work_mode = str(assignment.get("work_mode", work_mode))
	assigned_activity = str(assignment.get("activity", assigned_activity))
	resource_type = str(assignment.get("resource_type", resource_type))
	resource_node_id = str(assignment.get("resource_node_id", resource_node_id))
	resource_available = bool(assignment.get("resource_available", false))
	workplace_active = bool(assignment.get("workplace_active", false))
	harvest_yield = float(assignment.get("harvest_yield", harvest_yield))
	workplace_position = assignment.get("workplace_position", workplace_position)
	home_position = assignment.get("home_position", home_position)
	resource_position = assignment.get("resource_position", workplace_position)
	stockpile_position = assignment.get("stockpile_position", workplace_position)

	if not routine_initialized:
		work_state = "to_source" if work_mode == "gather" or work_mode == "builder" else "to_workplace"
		routine_initialized = true

	if not workplace_active:
		work_state = "waiting_for_building"
		target = home_position
		is_working = false
		activity = ""
	elif work_state == "waiting_for_building":
		work_state = "to_source" if work_mode == "gather" or work_mode == "builder" else "to_workplace"

	match work_state:
		"waiting_for_building":
			target = home_position
			is_working = false
			activity = ""
		"to_source":
			is_working = false
			activity = ""
			target = resource_position
			if resource_type.is_empty():
				work_state = "to_workplace"
				target = workplace_position
			elif position.distance_to(resource_position) < 4.0 and resource_available:
				work_state = "harvesting"
				work_timer = 3.6 if resource_type == "food" else 4.4
				is_working = true
				activity = assigned_activity
				current_goal = "récolter " + resource_type
		"harvesting":
			target = resource_position
			is_working = true
			activity = assigned_activity
			work_timer -= delta
			if work_timer <= 0.0:
				harvest_pending = true
				work_state = "waiting_harvest"
				work_timer = 1.0
				is_working = false
				activity = ""
		"waiting_harvest":
			is_working = false
			activity = ""
			if carried_amount > 0.0:
				work_state = "to_stockpile"
				target = stockpile_position
			else:
				work_timer -= delta
				if work_timer <= 0.0:
					if resource_available:
						harvest_pending = true
					else:
						work_state = "to_source"
						target = resource_position
					work_timer = 1.0
		"to_stockpile":
			is_working = false
			activity = ""
			target = stockpile_position
			if position.distance_to(stockpile_position) < 4.0:
				delivery_pending = true
				work_state = "waiting_delivery"
				current_goal = "livrer " + carried_resource
		"waiting_delivery":
			target = stockpile_position
			is_working = false
			activity = ""
			if carried_amount <= 0.0 and not delivery_pending:
				if work_mode == "builder":
					work_state = "to_workplace"
					target = workplace_position
				else:
					work_state = "going_home"
					target = home_position
					_remember("J'ai livré mes ressources au village.")
		"to_workplace":
			is_working = false
			activity = ""
			target = workplace_position
			if position.distance_to(workplace_position) < 4.0 and workplace_active:
				work_state = "working"
				work_timer = 4.0 if work_mode == "builder" else 8.0
				is_working = true
				activity = assigned_activity
				current_goal = "travailler comme " + job
		"working":
			target = workplace_position
			is_working = workplace_active
			activity = assigned_activity if is_working else ""
			work_timer -= delta
			if work_timer <= 0.0:
				work_state = "going_home"
				target = home_position
				is_working = false
				activity = ""
				current_goal = "rentrer chez soi"
				_remember("Ma tâche est terminée, je rentre me reposer.")
		"going_home":
			target = home_position
			is_working = false
			activity = ""
			if position.distance_to(home_position) < 4.0:
				work_state = "resting"
				rest_timer = 4.0 if work_mode == "builder" else 5.0
				tiredness = maxf(0.0, tiredness - 8.0)
		"resting":
			target = home_position
			is_working = false
			activity = ""
			rest_timer -= delta
			if rest_timer <= 0.0:
				if work_mode == "gather" or work_mode == "builder":
					work_state = "to_source"
					target = resource_position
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


func _remember(entry: String) -> void:
	memories.append(entry)
	if memories.size() > 5:
		memories.pop_front()
