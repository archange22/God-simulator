extends RefCounted

## Lightweight autonomous inhabitant: needs, traits, goal and a short memory log.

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
var decision_timer: float = 0.0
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


func advance(delta: float, bounds: Rect2) -> void:
	hunger = minf(100.0, hunger + delta * (0.22 + (1.0 - courage) * 0.04))
	tiredness = minf(100.0, tiredness + delta * 0.12)
	decision_timer -= delta

	if decision_timer <= 0.0 or position.distance_to(target) < 4.0:
		_choose_goal(bounds)

	var direction := target - position
	is_moving = direction.length() > 1.0
	if is_moving:
		var normalized_direction := direction.normalized()
		if absf(normalized_direction.x) > absf(normalized_direction.y):
			facing_direction = Vector2.RIGHT if normalized_direction.x > 0.0 else Vector2.LEFT
		else:
			facing_direction = Vector2.DOWN if normalized_direction.y > 0.0 else Vector2.UP
		var speed := 9.0 + curiosity * 5.0
		position += normalized_direction * minf(direction.length(), speed * delta)


func _choose_goal(bounds: Rect2) -> void:
	decision_timer = rng.randf_range(2.0, 5.0)
	if hunger > 65.0:
		current_goal = "chercher de la nourriture"
		_remember("J'ai faim, je cherche à manger.")
	elif tiredness > 72.0:
		current_goal = "se reposer"
		_remember("Je cherche un endroit calme pour me reposer.")
	elif not rivalries.is_empty() and rng.randf() < 0.12:
		current_goal = "éviter une rivalité"
		_remember("Je préfère garder mes distances avec quelqu'un avec qui je suis en désaccord.")
	elif sociability > 0.62 and rng.randf() < 0.55:
		current_goal = "rencontrer quelqu'un"
		_remember("J'aimerais parler à quelqu'un.")
	elif curiosity > 0.58:
		current_goal = "explorer"
		_remember("Je veux explorer un nouvel endroit.")
	else:
		current_goal = "vaquer à ses occupations"

	var margin := 35.0
	target = Vector2(
		rng.randf_range(bounds.position.x + margin, bounds.end.x - margin),
		rng.randf_range(bounds.position.y + margin, bounds.end.y - margin)
	)


func _remember(entry: String) -> void:
	memories.append(entry)
	if memories.size() > 5:
		memories.pop_front()
