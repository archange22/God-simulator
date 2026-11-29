extends RefCounted

## Culture, resource logistics, staffed buildings and village development.

const RACE_CULTURES := {
	"Humain": {
		"people_name": "Confédération humaine",
		"village_name": "Clairval",
		"values": "adaptation, échange et entraide",
		"house_color": Color("#b77d52"),
		"jobs": ["cultivateur", "artisan", "marchand", "bâtisseur"]
	},
	"Humaine": {
		"people_name": "Confédération humaine",
		"village_name": "Clairval",
		"values": "adaptation, échange et entraide",
		"house_color": Color("#b77d52"),
		"jobs": ["cultivatrice", "bâtisseuse", "marchande", "artisane"]
	},
	"Elfe": {
		"people_name": "Cercle sylvestre",
		"village_name": "Feuillelune",
		"values": "harmonie avec la forêt, savoir et patience",
		"house_color": Color("#668b63"),
		"jobs": ["herboriste", "éclaireur", "artisan du bois", "bâtisseur sylvestre"]
	},
	"Orc": {
		"people_name": "Clan de la Pierre-Rouge",
		"village_name": "Rochebrune",
		"values": "loyauté, courage et mérite",
		"house_color": Color("#98704f"),
		"jobs": ["tailleur de pierre", "bâtisseur", "forgeron", "chasseur"]
	},
	"Gobelin": {
		"people_name": "Petite ligue des terriers",
		"village_name": "Trou-Vert",
		"values": "ingéniosité, curiosité et récupération",
		"house_color": Color("#8b78a8"),
		"jobs": ["inventeur", "collecteur", "bâtisseur gobelin", "cueilleur"]
	}
}

const BUILDING_PLANS := {
	"Humain": ["farm", "lumber_camp", "quarry", "market", "warehouse"],
	"Elfe": ["farm", "lumber_camp", "quarry", "workshop", "warehouse"],
	"Orc": ["forge", "quarry", "lumber_camp", "warehouse", "market"],
	"Gobelin": ["workshop", "lumber_camp", "quarry", "market", "warehouse"]
}
const BUILDING_COSTS := {
	"farm": {"wood": 4.0, "materials": 2.0},
	"lumber_camp": {"wood": 5.0, "materials": 2.0},
	"quarry": {"wood": 5.0, "materials": 4.0},
	"market": {"wood": 6.0, "materials": 3.0},
	"forge": {"wood": 4.0, "materials": 6.0},
	"warehouse": {"wood": 5.0, "materials": 4.0},
	"workshop": {"wood": 5.0, "materials": 3.0}
}

const FOUNDING_CHRONICLE := [
	{"year": 1, "title": "Le premier continent", "text": "Les premiers habitants découvrent une vaste terre inconnue."},
	{"year": 2, "title": "Les peuples se rencontrent", "text": "Humains, elfes, orcs et gobelins commencent à partager le territoire."},
	{"year": 3, "title": "Les premiers foyers", "text": "Chaque peuple choisit une région où établir son foyer."}
]

var social_timer: float = 0.0
var economy_timer: float = 0.0
var construction_timer: float = 0.0
var development_timer: float = 0.0
var population_timer: float = 0.0
var construction_events: Array[String] = []
var settlement_economies: Dictionary = {}


func create_settlements() -> Array[Dictionary]:
	settlement_economies = {
		"Clairval": {"food": 12.0, "wood": 8.0, "materials": 3.0, "goods": 0.0},
		"Feuillelune": {"food": 12.0, "wood": 10.0, "materials": 2.0, "goods": 0.0},
		"Rochebrune": {"food": 12.0, "wood": 5.0, "materials": 8.0, "goods": 0.0},
		"Trou-Vert": {"food": 8.0, "wood": 6.0, "materials": 3.0, "goods": 0.0}
	}
	return [
		_create_settlement("humans", "Humain", "Clairval", Vector2(990.0, 765.0), Color("#b77d52"), 2),
		_create_settlement("elves", "Elfe", "Feuillelune", Vector2(620.0, 480.0), Color("#668b63"), 2),
		_create_settlement("orcs", "Orc", "Rochebrune", Vector2(1650.0, 585.0), Color("#98704f"), 2),
		_create_settlement("goblins", "Gobelin", "Trou-Vert", Vector2(1215.0, 1060.0), Color("#8b78a8"), 1)
	]


func _create_settlement(identifier: String, race: String, settlement_name: String, center: Vector2, color: Color, house_count: int) -> Dictionary:
	var building_positions := {
		"farm": center + Vector2(-58.0, -12.0),
		"lumber_camp": center + Vector2(58.0, -12.0),
		"quarry": center + Vector2(58.0, 43.0),
		"market": center + Vector2(-58.0, 43.0),
		"forge": center + Vector2(0.0, -62.0),
		"warehouse": center + Vector2(0.0, 68.0),
		"workshop": center + Vector2(-88.0, -58.0),
		"construction_yard": center + Vector2(0.0, 12.0)
	}
	var resource_nodes := {
		"wood": {"position": center + Vector2(-148.0, -34.0), "stock": 18.0, "capacity": 22.0, "regeneration": 0.14},
		"materials": {"position": center + Vector2(148.0, -34.0), "stock": 16.0, "capacity": 20.0, "regeneration": 0.10},
		"food": {"position": center + Vector2(0.0, 137.0), "stock": 22.0, "capacity": 28.0, "regeneration": 0.24}
	}
	return {
		"id": identifier,
		"race": race,
		"name": settlement_name,
		"center": center,
		"color": color,
		"houses": house_count,
		"buildings": ["construction_yard"],
		"building_positions": building_positions,
		"resource_nodes": resource_nodes,
		"population": 0,
		"development": 0.0,
		"level": 1,
		"delivered_total": 0.0
	}


func assign_society(villagers: Array) -> void:
	for villager in villagers:
		var culture: Dictionary = RACE_CULTURES.get(villager.race, RACE_CULTURES["Humain"])
		villager.culture_name = str(culture["people_name"])
		villager.cultural_values = str(culture["values"])
		villager.settlement_name = str(culture["village_name"])
		villager.house_color = culture["house_color"]
		var jobs: Array = culture["jobs"]
		var job_index := int(villager.identifier) % jobs.size()
		villager.job = str(jobs[job_index])
		villager._remember("Mon peuple valorise " + villager.cultural_values + ".")
		villager._remember("Mon métier est : " + villager.job + ".")

	for villager in villagers:
		villager.relationships.clear()
		villager.rivalries.clear()
		for other in villagers:
			if villager.identifier == other.identifier:
				continue
			var opinion := 0.15
			if villager.race == other.race:
				opinion = 0.55
			elif villager.courage > 0.8 and other.courage > 0.8:
				opinion = 0.25
			elif villager.sociability > 0.8 or other.sociability > 0.8:
				opinion = 0.35
			if absf(villager.courage - other.courage) > 0.55 and minf(villager.sociability, other.sociability) < 0.65:
				opinion = -0.2
			villager.relationships[other.identifier] = opinion
			if opinion < 0.0:
				villager.rivalries.append(other.identifier)


func assign_workforce(villagers: Array, settlements: Array[Dictionary]) -> void:
	for villager in villagers:
		var settlement := _find_settlement(settlements, villager.settlement_name)
		if settlement.is_empty():
			continue
		var profile := _get_profession_profile(str(villager.job))
		villager.assigned_building = str(profile["building"])
		villager.work_mode = str(profile["mode"])
		villager.task_resource = str(profile["resource"])
		villager.harvest_yield = float(profile["yield"])
		villager.work_animation = str(profile["animation"])
		villager.routine_initialized = true
		_update_villager_positions(villager, settlement, true)
		if villager.work_mode == "gather" or villager.work_mode == "builder":
			villager.work_state = "to_source"
		else:
			villager.work_state = "to_workplace"
		villager._remember("Mon poste est lié à : " + villager.assigned_building + ".")


func _get_profession_profile(job: String) -> Dictionary:
	var profession := job.to_lower()
	if profession.contains("cultivateur") or profession.contains("cultivatrice") or profession.contains("herboriste") or profession.contains("cueilleur") or profession.contains("chasseur"):
		return {"building": "farm", "mode": "gather", "resource": "food", "animation": "farm", "yield": 3.0}
	if profession.contains("artisan du bois") or profession.contains("collecteur") or profession.contains("bûcheron"):
		return {"building": "lumber_camp", "mode": "gather", "resource": "wood", "animation": "chop", "yield": 2.5}
	if profession.contains("tailleur") or profession.contains("mineur"):
		return {"building": "quarry", "mode": "gather", "resource": "materials", "animation": "mine", "yield": 2.2}
	if profession.contains("forgeron"):
		return {"building": "forge", "mode": "craft", "resource": "goods", "animation": "forge", "yield": 0.0}
	if profession.contains("marchand"):
		return {"building": "market", "mode": "craft", "resource": "goods", "animation": "trade", "yield": 0.0}
	if profession.contains("artisan") or profession.contains("inventeur"):
		return {"building": "workshop", "mode": "craft", "resource": "goods", "animation": "craft", "yield": 0.0}
	if profession.contains("bâtisseur") or profession.contains("bâtisseuse"):
		return {"building": "construction_yard", "mode": "builder", "resource": "wood", "animation": "build", "yield": 2.2}
	return {"building": "warehouse", "mode": "gather", "resource": "food", "animation": "gather", "yield": 2.0}


func _find_settlement(settlements: Array[Dictionary], settlement_name: String) -> Dictionary:
	for settlement in settlements:
		if str(settlement.get("name", "")) == settlement_name:
			return settlement
	return {}


func _update_villager_positions(villager, settlement: Dictionary, initialize_home: bool = false) -> void:
	var center: Vector2 = settlement["center"]
	var positions: Dictionary = settlement["building_positions"]
	var buildings: Array = settlement.get("buildings", [])
	var resource_nodes: Dictionary = settlement["resource_nodes"]
	villager.workplace_position = positions.get(villager.assigned_building, center)
	villager.workplace_active = villager.assigned_building == "construction_yard" or buildings.has(villager.assigned_building)
	if initialize_home:
		var slot := float(posmod(villager.identifier, 4)) - 1.5
		villager.home_position = center + Vector2(slot * 13.0, 48.0 + float(posmod(villager.identifier, 2)) * 8.0)
	if resource_nodes.has(villager.task_resource):
		var node: Dictionary = resource_nodes[villager.task_resource]
		villager.source_position = node["position"]
	if villager.work_mode == "builder":
		villager.delivery_position = positions["construction_yard"]
	elif villager.workplace_active:
		villager.delivery_position = villager.workplace_position
	else:
		villager.delivery_position = center


func _choose_builder_resource(stock: Dictionary, population: int) -> String:
	var food_target := maxf(8.0, float(population) * 5.0)
	if float(stock.get("food", 0.0)) <= food_target:
		return "food"
	var food_ratio := float(stock.get("food", 0.0)) / food_target
	var wood_ratio := float(stock.get("wood", 0.0)) / 12.0
	var stone_ratio := float(stock.get("materials", 0.0)) / 10.0
	if food_ratio <= wood_ratio and food_ratio <= stone_ratio:
		return "food"
	if wood_ratio <= stone_ratio:
		return "wood"
	return "materials"


func _update_workforce_assignments(villagers: Array, settlements: Array[Dictionary]) -> void:
	for villager in villagers:
		var settlement := _find_settlement(settlements, villager.settlement_name)
		if settlement.is_empty():
			continue
		if villager.work_mode == "builder" and villager.work_state == "to_source":
			var stock: Dictionary = settlement_economies.get(villager.settlement_name, {})
			var population := 0
			for resident in villagers:
				if resident.settlement_name == villager.settlement_name:
					population += 1
			villager.task_resource = _choose_builder_resource(stock, population)
		_update_villager_positions(villager, settlement)


func advance_society(villagers: Array, delta: float, settlements: Array[Dictionary]) -> Array[Dictionary]:
	_active_settlements = settlements
	_update_workforce_assignments(villagers, settlements)
	_advance_resource_nodes(delta, settlements)
	_process_harvest_requests(villagers, settlements)
	_process_deliveries(villagers)

	social_timer += delta
	if social_timer >= 3.0:
		social_timer = 0.0
		_advance_relationships(villagers)

	economy_timer += delta
	if economy_timer >= 5.0:
		economy_timer = 0.0
		_advance_economies(villagers, settlements)

	construction_timer += delta
	if construction_timer >= 15.0:
		construction_timer = 0.0
		_advance_construction(villagers, settlements)

	development_timer += delta
	if development_timer >= 10.0:
		development_timer = 0.0
		_advance_settlement_development(villagers, settlements)

	population_timer += delta
	if population_timer >= 120.0:
		population_timer = 0.0
		return _advance_population(villagers, settlements)
	var no_new_residents: Array[Dictionary] = []
	return no_new_residents


func _advance_population(villagers: Array, settlements: Array[Dictionary]) -> Array[Dictionary]:
	var new_residents: Array[Dictionary] = []
	var next_identifier := 0
	for villager in villagers:
		next_identifier = maxi(next_identifier, int(villager.identifier) + 1)

	for settlement in settlements:
		var settlement_name := str(settlement["name"])
		var population := 0
		for villager in villagers:
			if villager.settlement_name == settlement_name:
				population += 1
		var housing_capacity := int(settlement.get("houses", 1)) * 2
		if population >= housing_capacity:
			continue
		if float(settlement.get("development", 0.0)) < 8.0:
			continue
		var stock: Dictionary = settlement_economies.get(settlement_name, {})
		if stock.is_empty():
			continue
		var food_requirement := maxf(12.0, float(population) * 4.0)
		if float(stock.get("food", 0.0)) < food_requirement:
			continue
		if float(stock.get("wood", 0.0)) < 5.0 or float(stock.get("materials", 0.0)) < 3.0:
			continue
		if float(settlement.get("delivered_total", 0.0)) < 8.0:
			continue

		stock["food"] = float(stock["food"]) - 6.0
		stock["wood"] = float(stock["wood"]) - 2.0
		stock["materials"] = float(stock["materials"]) - 1.0
		settlement_economies[settlement_name] = stock
		new_residents.append(_make_resident_data(next_identifier, str(settlement["race"]), settlement["center"]))
		_register_construction(settlement_name + " accueille un nouvel habitant.")
		for villager in villagers:
			if villager.settlement_name == settlement_name:
				villager._remember("Une nouvelle personne rejoint notre communauté.")
		next_identifier += 1
	return new_residents


func _make_resident_data(identifier: int, settlement_race: String, center: Vector2) -> Dictionary:
	var race := settlement_race
	var skin := Color("#d9a477")
	var clothes := Color("#4c78a8")
	var hair := Color("#49352b")
	match settlement_race:
		"Humain":
			race = "Humaine" if identifier % 2 == 1 else "Humain"
			skin = Color("#e6b58b") if identifier % 2 == 1 else Color("#c98d67")
			clothes = Color("#a85d55") if identifier % 2 == 1 else Color("#4c78a8")
		"Elfe":
			skin = Color("#e3c6a0")
			clothes = Color("#4e8a62")
			hair = Color("#d5bd75") if identifier % 2 == 0 else Color("#8b6947")
		"Orc":
			skin = Color("#91ad67")
			clothes = Color("#80533d")
			hair = Color("#352f2b")
		"Gobelin":
			skin = Color("#91b66a")
			clothes = Color("#9271a6")
			hair = Color("#51433a")
	return {
		"id": identifier,
		"name": "Habitant %02d" % (identifier + 1),
		"race": race,
		"position": center + Vector2(float(posmod(identifier, 3) - 1) * 12.0, 38.0 + float(posmod(identifier, 2)) * 8.0),
		"skin": skin,
		"clothes": clothes,
		"hair": hair,
		"curiosity": 0.45 + float(posmod(identifier * 7, 45)) / 100.0,
		"sociability": 0.45 + float(posmod(identifier * 11, 45)) / 100.0,
		"courage": 0.40 + float(posmod(identifier * 13, 50)) / 100.0
	}


func assign_new_villager(villager, all_villagers: Array, settlements: Array[Dictionary]) -> void:
	var culture: Dictionary = RACE_CULTURES.get(villager.race, RACE_CULTURES["Humain"])
	villager.culture_name = str(culture["people_name"])
	villager.cultural_values = str(culture["values"])
	villager.settlement_name = str(culture["village_name"])
	villager.house_color = culture["house_color"]
	var jobs: Array = culture["jobs"]
	villager.job = str(jobs[int(villager.identifier) % jobs.size()])
	for other in all_villagers:
		if other.identifier == villager.identifier:
			continue
		var opinion := 0.55 if other.race == villager.race else 0.15
		villager.relationships[other.identifier] = opinion
		other.relationships[villager.identifier] = opinion
	villager._remember("Mon peuple valorise " + villager.cultural_values + ".")
	villager._remember("Mon métier est : " + villager.job + ".")
	assign_workforce([villager], settlements)


func _advance_resource_nodes(delta: float, settlements: Array[Dictionary]) -> void:
	for settlement in settlements:
		var nodes: Dictionary = settlement["resource_nodes"]
		var buildings: Array = settlement.get("buildings", [])
		for resource_name in nodes.keys():
			var node: Dictionary = nodes[resource_name]
			var regeneration := float(node["regeneration"])
			if resource_name == "food" and buildings.has("farm"):
				regeneration *= 1.65
			elif resource_name == "wood" and buildings.has("lumber_camp"):
				regeneration *= 1.55
			elif resource_name == "materials" and buildings.has("quarry"):
				regeneration *= 1.5
			node["stock"] = minf(float(node["capacity"]), float(node["stock"]) + regeneration * delta)
			nodes[resource_name] = node
		settlement["resource_nodes"] = nodes


func _process_harvest_requests(villagers: Array, settlements: Array[Dictionary]) -> void:
	for villager in villagers:
		if not villager.harvest_pending:
			continue
		var settlement := _find_settlement(settlements, villager.settlement_name)
		if settlement.is_empty():
			villager.harvest_pending = false
			continue
		var nodes: Dictionary = settlement["resource_nodes"]
		if not nodes.has(villager.task_resource):
			villager.harvest_pending = false
			villager.work_timer = 1.0
			continue
		var node: Dictionary = nodes[villager.task_resource]
		var available := float(node["stock"])
		var amount := minf(villager.harvest_yield, available)
		if amount <= 0.05:
			villager.harvest_pending = false
			villager.work_timer = 1.0
			continue
		node["stock"] = maxf(0.0, available - amount)
		nodes[villager.task_resource] = node
		settlement["resource_nodes"] = nodes
		villager.carried_resource = villager.task_resource
		villager.carried_amount = amount
		villager.harvest_pending = false
		villager.work_state = "to_delivery"
		villager.delivery_pending = false
		villager.is_working = false
		villager.work_animation = "carry"
		villager.target = villager.delivery_position
		villager._remember("J'ai récolté " + villager.carried_resource + " et je le transporte.")


func _process_deliveries(villagers: Array) -> void:
	for villager in villagers:
		if not villager.delivery_pending or villager.carried_amount <= 0.0:
			continue
		if not settlement_economies.has(villager.settlement_name):
			continue
		var stock: Dictionary = settlement_economies[villager.settlement_name]
		var resource := villager.carried_resource
		if not stock.has(resource):
			villager.delivery_pending = false
			villager.carried_amount = 0.0
			villager.carried_resource = ""
			continue
		var delivered := villager.carried_amount
		stock[resource] = float(stock[resource]) + delivered
		var settlement := _find_settlement_from_name(villager.settlement_name)
		if not settlement.is_empty():
			settlement["delivered_total"] = float(settlement.get("delivered_total", 0.0)) + delivered
		var settlement := _find_settlement_from_name(villager.settlement_name)
		var storage_limit := 50.0
		if not settlement.is_empty() and settlement.get("buildings", []).has("warehouse"):
			storage_limit = 100.0
		stock[resource] = minf(float(stock[resource]), storage_limit)
		settlement_economies[villager.settlement_name] = stock
		villager.carried_amount = 0.0
		villager.carried_resource = ""
		villager.delivery_pending = false
		villager.work_animation = "build" if villager.work_mode == "builder" else "idle"
		villager._remember("J'ai livré ma cargaison au village.")


func _find_settlement_from_name(settlement_name: String) -> Dictionary:
	# Settlement dictionaries are reference types; this helper is used only to update metadata.
	for key in settlement_economies.keys():
		if str(key) == settlement_name:
			break
	for settlement in _active_settlements:
		if str(settlement.get("name", "")) == settlement_name:
			return settlement
	return {}


var _active_settlements: Array[Dictionary] = []


func _advance_relationships(villagers: Array) -> void:
	for villager in villagers:
		for other in villagers:
			if villager.identifier == other.identifier:
				continue
			var distance: float = villager.position.distance_to(other.position)
			if distance > 48.0:
				continue
			var previous_opinion := float(villager.relationships.get(other.identifier, 0.0))
			var opinion := previous_opinion
			var change: float = 0.015 * (villager.sociability + other.sociability)
			if opinion < 0.0:
				change = 0.03 * ((villager.sociability + other.sociability) * 0.5 - 0.65)
			opinion = clampf(opinion + change, -1.0, 1.0)
			villager.relationships[other.identifier] = opinion
			if opinion <= -0.35 and not villager.rivalries.has(other.identifier):
				villager.rivalries.append(other.identifier)
				villager._remember("Une rivalité grandit avec " + other.display_name + ".")
			elif opinion > -0.1 and villager.rivalries.has(other.identifier):
				villager.rivalries.erase(other.identifier)
				villager._remember("La tension avec " + other.display_name + " diminue.")
			elif previous_opinion < 0.75 and opinion >= 0.75:
				villager._remember("Je commence à faire confiance à " + other.display_name + ".")


func _advance_economies(villagers: Array, settlements: Array[Dictionary]) -> void:
	for villager in villagers:
		if not villager.is_working or villager.work_mode != "craft":
			continue
		if not settlement_economies.has(villager.settlement_name):
			continue
		var stock: Dictionary = settlement_economies[villager.settlement_name]
		match villager.assigned_building:
			"forge":
				if float(stock["materials"]) >= 0.5:
					stock["materials"] = float(stock["materials"]) - 0.5
					stock["goods"] = float(stock["goods"]) + 0.8
			"workshop":
				if float(stock["wood"]) >= 0.2 and float(stock["materials"]) >= 0.1:
					stock["wood"] = float(stock["wood"]) - 0.2
					stock["materials"] = float(stock["materials"]) - 0.1
					stock["goods"] = float(stock["goods"]) + 0.5
			"market":
				if float(stock["food"]) >= 0.25:
					stock["food"] = float(stock["food"]) - 0.25
					stock["goods"] = float(stock["goods"]) + 0.3
		settlement_economies[villager.settlement_name] = stock

	# The warehouse raises storage capacity; every resident consumes food.
	for settlement in settlements:
		var settlement_name := str(settlement["name"])
		if not settlement_economies.has(settlement_name):
			continue
		var stock: Dictionary = settlement_economies[settlement_name]
		var storage_limit := 100.0 if settlement.get("buildings", []).has("warehouse") else 50.0
		for resource in ["food", "wood", "materials", "goods"]:
			stock[resource] = minf(float(stock.get(resource, 0.0)), storage_limit)
		settlement_economies[settlement_name] = stock

	for villager in villagers:
		if not settlement_economies.has(villager.settlement_name):
			continue
		var village_stock: Dictionary = settlement_economies[villager.settlement_name]
		if float(village_stock["food"]) >= 0.25:
			village_stock["food"] = float(village_stock["food"]) - 0.25
			villager.hunger = maxf(0.0, villager.hunger - 4.0)
		else:
			villager.hunger = minf(100.0, villager.hunger + 3.0)
		settlement_economies[villager.settlement_name] = village_stock


func _advance_construction(villagers: Array, settlements: Array[Dictionary]) -> void:
	for settlement in settlements:
		var settlement_name := str(settlement["name"])
		var builders := 0
		var population := 0
		for villager in villagers:
			if villager.settlement_name != settlement_name:
				continue
			population += 1
			if villager.work_mode == "builder":
				builders += 1
		if builders == 0 or not settlement_economies.has(settlement_name):
			continue

		var stock: Dictionary = settlement_economies[settlement_name]
		var buildings: Array = settlement.get("buildings", [])
		var race := str(settlement.get("race", "Humain"))
		var next_building := _get_next_building(race, buildings)
		if not next_building.is_empty():
			var cost: Dictionary = BUILDING_COSTS[next_building]
			if float(stock["wood"]) < float(cost["wood"]) or float(stock["materials"]) < float(cost["materials"]):
				continue
			stock["wood"] = float(stock["wood"]) - float(cost["wood"])
			stock["materials"] = float(stock["materials"]) - float(cost["materials"])
			buildings.append(next_building)
			settlement["buildings"] = buildings
			settlement_economies[settlement_name] = stock
			_register_construction(settlement_name + " construit : " + _building_display_name(next_building) + ".")
			for villager in villagers:
				if villager.settlement_name == settlement_name:
					villager._remember("Un nouveau bâtiment, " + _building_display_name(next_building) + ", ouvre dans mon village.")
			continue

		var development := float(settlement.get("development", 0.0))
		var population_houses := maxi(1, int(ceil(float(population) / 2.0)))
		var prosperity_bonus := int(floor(development / 18.0))
		var target_house_count := mini(6, population_houses + prosperity_bonus)
		if int(settlement["houses"]) >= target_house_count:
			continue
		if float(stock["wood"]) < 5.0 or float(stock["materials"]) < 3.0:
			continue
		stock["wood"] = float(stock["wood"]) - 5.0
		stock["materials"] = float(stock["materials"]) - 3.0
		settlement_economies[settlement_name] = stock
		settlement["houses"] = int(settlement["houses"]) + 1
		_register_construction(settlement_name + " construit une nouvelle maison pour sa population.")
		for villager in villagers:
			if villager.settlement_name == settlement_name:
				villager._remember("Une nouvelle maison est construite dans mon village.")


func _advance_settlement_development(villagers: Array, settlements: Array[Dictionary]) -> void:
	for settlement in settlements:
		var settlement_name := str(settlement["name"])
		var population := 0
		for villager in villagers:
			if villager.settlement_name == settlement_name:
				population += 1
		settlement["population"] = population
		var stock: Dictionary = settlement_economies.get(settlement_name, {})
		var sustainable_food := float(stock.get("food", 0.0)) >= float(population) * 2.0
		var active_deliveries := float(settlement.get("delivered_total", 0.0))
		var development := float(settlement.get("development", 0.0))
		if sustainable_food and active_deliveries > 0.0:
			development += 0.8 + minf(active_deliveries / 100.0, 0.5)
		else:
			development = maxf(0.0, development - 0.08)
		settlement["development"] = development

		var building_count: int = settlement.get("buildings", []).size()
		var score := float(population) * 2.0 + float(building_count) * 3.0 + development * 0.45
		var level := 1
		if score >= 8.0:
			level = 2
		if score >= 16.0:
			level = 3
		if score >= 28.0:
			level = 4
		if score >= 42.0:
			level = 5
		if level > int(settlement.get("level", 1)):
			settlement["level"] = level
			var stage_name := _settlement_stage_name(level)
			_register_construction(settlement_name + " évolue : " + stage_name + ".")
			for villager in villagers:
				if villager.settlement_name == settlement_name:
					villager._remember("Mon village devient " + stage_name + ".")


func _settlement_stage_name(level: int) -> String:
	match level:
		2:
			return "un hameau"
		3:
			return "un village"
		4:
			return "une bourgade"
		5:
			return "une petite ville"
	return "un campement"


func _get_next_building(race: String, existing: Array) -> String:
	var plan: Array = BUILDING_PLANS.get(race, BUILDING_PLANS["Humain"])
	for building in plan:
		if not existing.has(building):
			return str(building)
	return ""


func _building_display_name(building: String) -> String:
	var names := {
		"farm": "une ferme",
		"lumber_camp": "un camp de bûcherons",
		"quarry": "une carrière",
		"market": "un marché",
		"forge": "une forge",
		"warehouse": "un entrepôt",
		"workshop": "un atelier"
	}
	return str(names.get(building, "un bâtiment"))


func _register_construction(event_text: String) -> void:
	construction_events.append(event_text)
	if construction_events.size() > 12:
		construction_events.pop_front()


func get_construction_events() -> Array[String]:
	return construction_events.duplicate()


func get_total_resources() -> Dictionary:
	var totals := {"food": 0.0, "wood": 0.0, "materials": 0.0, "goods": 0.0}
	for stock_value in settlement_economies.values():
		var stock: Dictionary = stock_value
		for resource in totals.keys():
			totals[resource] = float(totals[resource]) + float(stock.get(resource, 0.0))
	return totals


func get_chronicle() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for entry in FOUNDING_CHRONICLE:
		entries.append(entry.duplicate(true))
	return entries
