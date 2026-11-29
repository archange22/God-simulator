extends RefCounted

## Autonomous inhabitant with a work assignment and a visible resource-delivery loop.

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

var assigned_building_type: String = ""
var assigned_resource_type: String = ""
var assigned_activity: String = ""
var work_state: String = "waiting_for_building"
var activity: String = ""
var is_working: bool = false
var action_timer: float = 0.0
var home_position: Vector2 = Vector2.ZERO
var workplace_position: Vector2 = Vector2.ZERO
var resource_position: Vector2 = Vector2.ZERO
var stockpile_position: Vector2 = Vector2.ZERO
var resource_node_id: String = ""
var resource_available: bool = false
var carried_resource: String = ""
var carried_amount: float = 0.0
var pending_harvest: bool = false
var pending_delivery: bool = false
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
		is_working = false
		activity = ""
		return

	assigned_building_type = str(assignment.get("building_type", ""))
	assigned_resource_type = str(assignment.get("resource_type", ""))
	assigned_activity = str(assignment.get("activity", ""))
	workplace_position = assignment.get("workplace_position", position)
	resource_position = assignment.get("resource_position", workplace_position)
	stockpile_position = assignment.get("stockpile_position", position)
	resource_node_id = str(assignment.get("resource_node_id", ""))
	resource_available = bool(assignment.get("resource_available", false))
	if not routine_initialized:
		home_position = assignment.get("home_position", position)
		routine_initialized = true

	if not bool(assignment.get("building_available", false)):
		work_state = "waiting_for_building"
		target = home_position
		is_working = false
		activity = ""
	else:
		_advance_work_cycle(delta, assignment)

	_move_toward_target(delta, bounds)


func _advance_work_cycle(delta: float, assignment: Dictionary) -> void:
	match work_state:
		"waiting_for_building":
			work_state = "to_building"
			target = workplace_position
		"to_building":
			target = workplace_position
			if position.distance_to(workplace_position) < 4.0:
				work_state = "working_at_building"
				action_timer = 3.0
				activity = assigned_activity
				is_working = true
				_remember("Je prends mon poste à " + assigned_building_type + ".")
		"working_at_building":
			target = workplace_position
			activity = assigned_activity
			is_working = true
			action_timer -= delta
			if action_timer <= 0.0:
				if assigned_resource_type.is_empty():
					action_timer = 3.0
				else:
					is_working = false
					activity = ""
					work_state = "to_resource"
		"to_resource":
			target = resource_position
			is_working = false
			activity = ""
			if position.distance_to(resource_position) < 4.0:
				if resource_available and not resource_node_id.is_empty():
					work_state = "gathering"
					action_timer = 3.5
					activity = _get_gathering_activity(assigned_resource_type)
				else:
					work_state = "waiting_for_resource"
					action_timer = 3.0
		"waiting_for_resource":
			target = position
			is_working = false
			activity = ""
			action_timer -= delta
			if action_timer <= 0.0:
				work_state = "to_resource"
		"gathering":
			target = resource_position
			is_working = true
			activity = _get_gathering_activity(assigned_resource_type)
			action_timer -= delta
			if action_timer <= 0.0:
				is_working = false
				activity = ""
				pending_harvest = true
				work_state = "awaiting_harvest"
		"awaiting_harvest":
			target = resource_position
			is_working = false
			activity = ""
		"to_stockpile":
			target = stockpile_position
			is_working = false
			activity = ""
			if position.distance_to(stockpile_position) < 4.0:
				work_state = "delivering"
				action_timer = 1.0
				activity = "delivering"
		"delivering":
			target = stockpile_position
			is_working = false
			activity = "delivering"
			action_timer -= delta
			if action_timer <= 0.0:
				pending_delivery = true
				work_state = "awaiting_delivery"
				activity = ""
		"awaiting_delivery":
			target = stockpile_position
			is_working = false
			activity = ""
		"return_to_building":
			target = workplace_position
			is_working = false
			activity = ""
			if position.distance_to(workplace_position) < 4.0:
				work_state = "working_at_building"
				action_timer = 3.0
				activity = assigned_activity
				is_working = true
		_:
			work_state = "to_building"
			target = workplace_position


func _get_gathering_activity(resource_type: String) -> String:
	match resource_type:
		"wood":
			return "chopping"
		"stone":
			return "mining"
		"food":
			return "cultivating"
	return "gathering"


func _move_toward_target(delta: float, bounds: Rect2) -> void:
	var direction := target - position
	is_moving = direction.length() > 1.0
	if not is_moving:
		return

	var normalized_direction := direction.normalized()
	if absf(normalized_direction.x) > absf(normalized_direction.y):
		facing_direction = Vector2.RIGHT if normalized_direction.x > 0.0 else Vector2.LEFT
	else:
		facing_direction = Vector2.DOWN if normalized_direction.y > 0.0 else Vector2.UP
	var speed := 9.0 + curiosity * 5.0
	var next_position := position + normalized_direction * minf(direction.length(), speed * delta)
	var low := bounds.position + Vector2(3.0, 3.0)
	var high := bounds.end - Vector2(3.0, 3.0)
	position = Vector2(
		clampf(next_position.x, low.x, high.x),
		clampf(next_position.y, low.y, high.y)
	)


func _remember(entry: String) -> void:
	memories.append(entry)
	if memories.size() > 5:
		memories.pop_front()
