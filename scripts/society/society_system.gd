extends RefCounted

## Small deterministic culture, economy and settlement layer.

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

var social_timer: float = 0.0
var economy_timer: float = 0.0
var construction_timer: float = 0.0
var population_timer: float = 0.0
var construction_events: Array[String] = []
var settlement_economies: Dictionary = {}

const BUILDING_PLANS := {
	"Humain": ["farm", "market", "warehouse", "workshop", "lumber_camp", "quarry", "forge", "watch_post"],
	"Elfe": ["lumber_camp", "farm", "workshop", "warehouse", "watch_post", "quarry", "market", "forge"],
	"Orc": ["quarry", "forge", "warehouse", "market", "lumber_camp", "workshop", "watch_post", "farm"],
	"Gobelin": ["workshop", "lumber_camp", "farm", "market", "warehouse", "quarry", "watch_post", "forge"]
}
const BUILDING_COSTS := {
	"farm": {"wood": 4.0, "materials": 2.0},
	"market": {"wood": 6.0, "materials": 3.0},
	"forge": {"wood": 4.0, "materials": 6.0},
	"warehouse": {"wood": 5.0, "materials": 4.0},
	"workshop": {"wood": 5.0, "materials": 3.0},
	"lumber_camp": {"wood": 4.0, "materials": 2.0},
	"quarry": {"wood": 4.0, "materials": 4.0},
	"watch_post": {"wood": 5.0, "materials": 2.0}
}
const JOB_BUILDINGS := {
	"cultivateur": "farm",
	"cultivatrice": "farm",
	"herboriste": "farm",
	"cueilleur": "farm",
	"chasseur": "farm",
	"artisan": "workshop",
	"artisane": "workshop",
	"inventeur": "workshop",
	"artisan du bois": "lumber_camp",
	"collecteur": "lumber_camp",
	"tailleur de pierre": "quarry",
	"forgeron": "forge",
	"marchand": "market",
	"marchande": "market",
	"bâtisseur": "construction_yard",
	"bâtisseuse": "construction_yard",
	"bâtisseur sylvestre": "construction_yard",
	"bâtisseur gobelin": "construction_yard",
	"éclaireur": "watch_post"
}

const FOUNDING_CHRONICLE := [
	{"year": 1, "title": "Le premier continent", "text": "Les premiers habitants découvrent une vaste terre inconnue."},
	{"year": 2, "title": "Les peuples se rencontrent", "text": "Humains, elfes, orcs et gobelins commencent à partager le territoire."},
	{"year": 3, "title": "Les premiers foyers", "text": "Chaque peuple choisit une région où établir son foyer."}
]


func create_settlements() -> Array[Dictionary]:
	settlement_economies = {
		"Clairval": {"food": 12.0, "wood": 8.0, "materials": 3.0, "goods": 0.0},
		"Feuillelune": {"food": 12.0, "wood": 10.0, "materials": 2.0, "goods": 0.0},
		"Rochebrune": {"food": 12.0, "wood": 5.0, "materials": 8.0, "goods": 0.0},
		"Trou-Vert": {"food": 8.0, "wood": 6.0, "materials": 3.0, "goods": 0.0}
	}
	return [
		{"id": "humans", "race": "Humain", "name": "Clairval", "center": Vector2(990.0, 765.0), "color": Color("#b77d52"), "houses": 2, "buildings": ["construction_yard"]},
		{"id": "elves", "race": "Elfe", "name": "Feuillelune", "center": Vector2(620.0, 480.0), "color": Color("#668b63"), "houses": 2, "buildings": ["construction_yard"]},
		{"id": "orcs", "race": "Orc", "name": "Rochebrune", "center": Vector2(1650.0, 585.0), "color": Color("#98704f"), "houses": 2, "buildings": ["construction_yard"]},
		{"id": "goblins", "race": "Gobelin", "name": "Trou-Vert", "center": Vector2(1215.0, 1060.0), "color": Color("#8b78a8"), "houses": 1, "buildings": ["construction_yard"]}
	]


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


func advance_society(villagers: Array, delta: float, settlements: Array[Dictionary]) -> Array[Dictionary]:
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

	population_timer += delta
	if population_timer >= 90.0:
		population_timer = 0.0
		return _advance_population(villagers, settlements)
	return []


func get_worker_assignment(villager, settlement: Dictionary) -> Dictionary:
	if settlement.is_empty():
		return {}
	var profession := str(villager.job).to_lower()
	var building_type := str(JOB_BUILDINGS.get(profession, ""))
	if building_type.is_empty():
		return {}
	var current_buildings: Array = settlement.get("buildings", [])
	var resource_type := ""
	var activity := "working"
	if building_type == "farm":
		resource_type = "food"
		activity = "cultivating"
	elif building_type == "lumber_camp":
		resource_type = "wood"
		activity = "chopping"
	elif building_type == "quarry":
		resource_type = "stone"
		activity = "mining"
	elif building_type == "forge":
		resource_type = "stone"
		activity = "forging"
	elif building_type == "workshop":
		resource_type = "wood"
		activity = "crafting"
	elif building_type == "market":
		activity = "trading"
	elif building_type == "watch_post":
		resource_type = "food"
		activity = "scouting"
	elif building_type == "construction_yard":
		activity = "building"
		var stock: Dictionary = settlement_economies.get(villager.settlement_name, {})
		var race := str(settlement.get("race", "Humain"))
		var next_building := _get_next_building(race, settlement.get("buildings", []))
		var next_cost: Dictionary = BUILDING_COSTS.get(next_building, {"wood": 4.0, "materials": 3.0})
		if float(stock.get("food", 0.0)) < 12.0:
			resource_type = "food"
		elif float(stock.get("wood", 0.0)) < float(next_cost.get("wood", 4.0)):
			resource_type = "wood"
		elif float(stock.get("materials", 0.0)) < float(next_cost.get("materials", 3.0)):
			resource_type = "stone"
		elif float(stock.get("wood", 0.0)) < float(stock.get("materials", 0.0)):
			resource_type = "wood"
		else:
			resource_type = "stone"
	return {
		"building_type": building_type,
		"resource_type": resource_type,
		"activity": activity,
		"building_available": current_buildings.has(building_type)
	}


func resolve_villager_logistics(villager, resource_nodes: Array[Dictionary]) -> void:
	if villager.pending_harvest:
		var harvested := 0.0
		for node_index in range(resource_nodes.size()):
			var node: Dictionary = resource_nodes[node_index]
			if str(node.get("id", "")) != villager.resource_node_id:
				continue
			harvested = minf(4.0, float(node.get("amount", 0.0)))
			node["amount"] = maxf(0.0, float(node.get("amount", 0.0)) - harvested)
			resource_nodes[node_index] = node
			break
		villager.pending_harvest = false
		if harvested > 0.0:
			villager.carried_resource = villager.assigned_resource_type
			villager.carried_amount = harvested
			villager.work_state = "to_stockpile"
			villager._remember("J'emporte " + str(int(harvested)) + " unité(s) de " + villager.carried_resource + " vers le village.")
		else:
			villager.work_state = "waiting_for_resource"
			villager.action_timer = 4.0

	if villager.pending_delivery:
		var stock: Dictionary = settlement_economies.get(villager.settlement_name, {})
		if not stock.is_empty() and villager.carried_amount > 0.0:
			var resource_key := "materials" if villager.carried_resource == "stone" else villager.carried_resource
			var storage_limit := 100.0 if float(stock.get("storage_limit", 50.0)) >= 100.0 else 50.0
			stock[resource_key] = minf(storage_limit, float(stock.get(resource_key, 0.0)) + villager.carried_amount)
			settlement_economies[villager.settlement_name] = stock
			villager._remember("Je dépose " + str(int(villager.carried_amount)) + " unité(s) de " + villager.carried_resource + " dans le stock.")
		villager.carried_resource = ""
		villager.carried_amount = 0.0
		villager.pending_delivery = false
		villager.work_state = "return_to_building"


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
		if population >= housing_capacity or not settlement_economies.has(settlement_name):
			continue
		var stock: Dictionary = settlement_economies[settlement_name]
		if float(stock["food"]) < 12.0 or float(stock["wood"]) < 8.0 or float(stock["materials"]) < 4.0:
			continue
		var settlement_buildings: Array = settlement.get("buildings", [])
		if settlement_buildings.is_empty():
			continue

		stock["food"] = float(stock["food"]) - 6.0
		stock["wood"] = float(stock["wood"]) - 2.0
		stock["materials"] = float(stock["materials"]) - 1.0
		settlement_economies[settlement_name] = stock
		new_residents.append(_make_resident_data(next_identifier, str(settlement["race"]), settlement["center"]))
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


func assign_new_villager(villager, all_villagers: Array) -> void:
	var culture: Dictionary = RACE_CULTURES.get(villager.race, RACE_CULTURES["Humain"])
	villager.culture_name = str(culture["people_name"])
	villager.cultural_values = str(culture["values"])
	villager.settlement_name = str(culture["village_name"])
	villager.house_color = culture["house_color"]
	var jobs: Array = culture["jobs"]
	villager.job = str(jobs[int(villager.identifier) % jobs.size()])
	villager._remember("Mon peuple valorise " + villager.cultural_values + ".")
	villager._remember("Mon métier est : " + villager.job + ".")
	for other in all_villagers:
		if other.identifier == villager.identifier:
			continue
		var opinion := 0.55 if other.race == villager.race else 0.15
		villager.relationships[other.identifier] = opinion
		other.relationships[villager.identifier] = opinion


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
	# Production now requires a worker at the correct building.
	for villager in villagers:
		if not villager.is_working or not settlement_economies.has(villager.settlement_name):
			continue
		var stock: Dictionary = settlement_economies[villager.settlement_name]
		match str(villager.activity):
			"forging":
				if float(stock["materials"]) >= 0.4:
					stock["materials"] = float(stock["materials"]) - 0.4
					stock["goods"] = float(stock["goods"]) + 0.7
			"crafting":
				if float(stock["wood"]) >= 0.3:
					stock["wood"] = float(stock["wood"]) - 0.3
					stock["goods"] = float(stock["goods"]) + 0.5
			"trading":
				if float(stock["food"]) >= 0.5:
					stock["food"] = float(stock["food"]) - 0.5
					stock["goods"] = float(stock["goods"]) + 0.3
		settlement_economies[villager.settlement_name] = stock

	for settlement in settlements:
		var settlement_name := str(settlement["name"])
		if not settlement_economies.has(settlement_name):
			continue
		var stock: Dictionary = settlement_economies[settlement_name]
		var settlement_buildings: Array = settlement.get("buildings", [])
		var storage_limit := 100.0 if settlement_buildings.has("warehouse") else 50.0
		stock["food"] = minf(float(stock["food"]), storage_limit)
		stock["wood"] = minf(float(stock["wood"]), storage_limit)
		stock["materials"] = minf(float(stock["materials"]), storage_limit)
		stock["goods"] = minf(float(stock["goods"]), storage_limit)
		stock["storage_limit"] = storage_limit
		settlement_economies[settlement_name] = stock

	# Every inhabitant consumes food, including builders and workers on a break.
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
		for villager in villagers:
			var profession: String = str(villager.job).to_lower()
			if villager.settlement_name == settlement_name and (profession.contains("bâtisseur") or profession.contains("bâtisseuse")):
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

		var village_population := 0
		for resident in villagers:
			if resident.settlement_name == settlement_name:
				village_population += 1
		var current_houses := int(settlement["houses"])
		if current_houses >= 8 or village_population < current_houses * 2:
			continue
		var wood_cost := 5.0
		var material_cost := 3.0
		if float(stock["wood"]) < wood_cost or float(stock["materials"]) < material_cost:
			continue
		stock["wood"] = float(stock["wood"]) - wood_cost
		stock["materials"] = float(stock["materials"]) - material_cost
		settlement_economies[settlement_name] = stock
		settlement["houses"] = int(settlement["houses"]) + 1
		_register_construction(settlement_name + " construit une nouvelle maison.")
		for villager in villagers:
			if villager.settlement_name == settlement_name:
				villager._remember("Une nouvelle maison est construite dans mon village.")


func _get_next_building(race: String, existing: Array) -> String:
	var plan: Array = BUILDING_PLANS.get(race, BUILDING_PLANS["Humain"])
	for building in plan:
		if not existing.has(building):
			return str(building)
	return ""


func _building_display_name(building: String) -> String:
	var names := {"farm": "une ferme", "market": "un marché", "forge": "une forge", "warehouse": "un entrepôt", "workshop": "un atelier", "lumber_camp": "un camp de bûcherons", "quarry": "une carrière", "watch_post": "un poste de guet", "construction_yard": "un chantier"}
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
