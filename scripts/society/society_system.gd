extends RefCounted

## Culture, role-to-building assignments, resource logistics and settlement growth.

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
		"jobs": ["éclaireur", "artisan du bois", "herboriste", "bâtisseur sylvestre"]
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
	"Humain": ["farm", "construction_yard", "lumber_camp", "quarry", "workshop", "market", "warehouse"],
	"Elfe": ["farm", "construction_yard", "lumber_camp", "quarry", "watch_post", "workshop", "warehouse"],
	"Orc": ["quarry", "construction_yard", "forge", "farm", "lumber_camp", "watch_post", "warehouse", "market"],
	"Gobelin": ["construction_yard", "workshop", "farm", "lumber_camp", "quarry", "market", "warehouse"]
}
const BUILDING_COSTS := {
	"farm": {"wood": 4.0, "materials": 2.0},
	"construction_yard": {"wood": 4.0, "materials": 3.0},
	"lumber_camp": {"wood": 5.0, "materials": 2.0},
	"quarry": {"wood": 5.0, "materials": 4.0},
	"watch_post": {"wood": 4.0, "materials": 4.0},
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
var marriage_timer: float = 0.0
var economy_timer: float = 0.0
var construction_timer: float = 0.0
var development_timer: float = 0.0
var construction_events: Array[String] = []
var wedding_events: Array[Dictionary] = []
var settlement_economies: Dictionary = {}
var next_villager_identifier: int = 7
const AGE_YEARS_PER_SIMULATION_SECOND := 1.0 / 120.0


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
	return {
		"id": identifier,
		"race": race,
		"name": settlement_name,
		"center": center,
		"color": color,
		"houses": house_count,
		"buildings": [],
		"population": 0,
		"development": 0.0,
		"growth_progress": 0.0,
		"level": 1,
		"delivered_total": 0.0,
		"birth_count": 0,
		"starting_population": 0,
		"demographic_history": []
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

	var family_members: Dictionary = {}
	for villager in villagers:
		var village_key := str(villager.settlement_name)
		if not family_members.has(village_key):
			family_members[village_key] = []
		family_members[village_key].append(villager)
	for village_key in family_members.keys():
		var members: Array = family_members[village_key]
		for member in members:
			member.family_id = "lineage-" + str(village_key).to_lower().replace(" ", "-") + "-" + str(member.identifier)
			member.family_name = "Maison " + str(member.display_name)
			member.parents.clear()
			member.children.clear()
			member.partner_id = -1
			member.life_stage = "Adulte"

	next_villager_identifier = 7
	for villager in villagers:
		next_villager_identifier = maxi(next_villager_identifier, int(villager.identifier) + 1)

	for villager in villagers:
		villager.relationships.clear()
		villager.rivalries.clear()
		for other in villagers:
			if villager.identifier == other.identifier:
				continue
			var opinion := _initial_opinion(villager, other)
			villager.relationships[other.identifier] = opinion
			if opinion < 0.0:
				villager.rivalries.append(other.identifier)


func _life_stage_for_age(age_years: float) -> String:
	if age_years < 13.0:
		return "Enfant"
	if age_years < 18.0:
		return "Adolescent"
	if age_years < 60.0:
		return "Adulte"
	return "Aîné"


func get_demographic_data(villagers: Array, settlements: Array[Dictionary]) -> Dictionary:
	var village_rows: Array[Dictionary] = []
	var resident_rows: Array[Dictionary] = []
	var resident_names_by_id: Dictionary = {}
	var children_by_parent: Dictionary = {}
	for villager in villagers:
		resident_names_by_id[int(villager.identifier)] = str(villager.display_name)
		for parent_id in villager.parents:
			if not children_by_parent.has(int(parent_id)):
				children_by_parent[int(parent_id)] = []
			children_by_parent[int(parent_id)].append(int(villager.identifier))
	for settlement in settlements:
		var village_name := str(settlement.get("name", ""))
		var profession_counts: Dictionary = {}
		var family_counts: Dictionary = {}
		var population := 0
		for villager in villagers:
			if str(villager.settlement_name) != village_name:
				continue
			population += 1
			var job_name := str(villager.job)
			profession_counts[job_name] = int(profession_counts.get(job_name, 0)) + 1
			var family_label := str(villager.family_name) if not str(villager.family_name).is_empty() else "Sans famille"
			family_counts[family_label] = int(family_counts.get(family_label, 0)) + 1
			var parent_names: Array[String] = []
			for parent_id in villager.parents:
				if resident_names_by_id.has(int(parent_id)):
					parent_names.append(str(resident_names_by_id[int(parent_id)]))
			var child_names: Array[String] = []
			for child_id in villager.children:
				if resident_names_by_id.has(int(child_id)):
					child_names.append(str(resident_names_by_id[int(child_id)]))
			var sibling_ids: Dictionary = {}
			for parent_id in villager.parents:
				for sibling_id in children_by_parent.get(int(parent_id), []):
					if int(sibling_id) != int(villager.identifier):
						sibling_ids[int(sibling_id)] = true
			var sibling_names: Array[String] = []
			for sibling_id in sibling_ids.keys():
				if resident_names_by_id.has(int(sibling_id)):
					sibling_names.append(str(resident_names_by_id[int(sibling_id)]))
			sibling_names.sort()
			var partner_name := str(resident_names_by_id.get(int(villager.partner_id), "")) if villager.partner_id >= 0 else ""
			var relationship_count := villager.relationships.size()
			var rivalry_count := villager.rivalries.size()
			resident_rows.append({
				"id": int(villager.identifier),
				"name": str(villager.display_name), "race": str(villager.race),
					"job": job_name, "village": village_name,
					"family": family_label, "family_id": str(villager.family_id),
					"life_stage": str(villager.life_stage),
					"age_years": float(villager.age_years),
					"parent_ids": villager.parents.duplicate(),
					"child_ids": villager.children.duplicate(),
					"partner_id": int(villager.partner_id),
					"partner": partner_name,
					"siblings": sibling_names,
					"parents": parent_names, "children": child_names,
					"current_goal": str(villager.current_goal),
					"work_state": str(villager.work_state),
					"hunger": float(villager.hunger), "tiredness": float(villager.tiredness),
					"curiosity": float(villager.curiosity),
					"sociability": float(villager.sociability),
					"courage": float(villager.courage),
					"culture": str(villager.culture_name),
					"values": str(villager.cultural_values),
					"relationship_count": relationship_count,
					"rivalry_count": rivalry_count,
					"memories": villager.memories.duplicate()
			})
		var initial_population := int(settlement.get("starting_population", population))
		village_rows.append({
			"name": village_name, "race": str(settlement.get("race", "")),
				"population": population, "level": int(settlement.get("level", 1)),
				"births": int(settlement.get("birth_count", 0)),
				"change": population - initial_population,
				"professions": profession_counts, "families": family_counts,
				"history": settlement.get("demographic_history", [])
		})
	return {"villages": village_rows, "residents": resident_rows, "total_population": villagers.size()}


func _initial_opinion(first, second) -> float:
	var opinion := 0.15
	if first.race == second.race:
		opinion = 0.55
	elif first.courage > 0.8 and second.courage > 0.8:
		opinion = 0.25
	elif first.sociability > 0.8 or second.sociability > 0.8:
		opinion = 0.35
	if absf(first.courage - second.courage) > 0.55 and minf(first.sociability, second.sociability) < 0.65:
		opinion = -0.2
	return opinion


func get_worker_assignment(villager, settlement: Dictionary) -> Dictionary:
	if float(villager.age_years) < 16.0:
		return {}
	var profile := _get_profession_profile(str(villager.job))
	var building_type := str(profile["building"])
	var buildings: Array = settlement.get("buildings", [])
	var stock: Dictionary = settlement_economies.get(villager.settlement_name, {})
	var resource_type := str(profile["resource_type"])
	if str(profile["mode"]) == "builder":
		var active_gathering_states := ["to_source", "harvesting", "waiting_harvest", "to_stockpile", "waiting_delivery"]
		if str(villager.work_state) in active_gathering_states and not str(villager.task_resource).is_empty():
			resource_type = str(villager.task_resource)
		else:
			var population := maxi(1, int(settlement.get("population", 1)))
			resource_type = _choose_builder_resource(stock, population)
	return {
		"building_type": building_type,
		"work_mode": str(profile["mode"]),
		"resource_type": resource_type,
		"activity": str(profile["activity"]),
		"harvest_yield": float(profile["yield"]),
		"workplace_active": building_type == "construction_yard" or buildings.has(building_type)
	}


func _get_profession_profile(job: String) -> Dictionary:
	var profession := job.to_lower()
	if profession.contains("cultivateur") or profession.contains("cultivatrice") or profession.contains("herboriste") or profession.contains("cueilleur") or profession.contains("chasseur"):
		return {"building": "farm", "mode": "gather", "resource_type": "food", "activity": "cultivating", "yield": 3.0}
	if profession.contains("artisan du bois") or profession.contains("collecteur") or profession.contains("bûcheron"):
		return {"building": "lumber_camp", "mode": "gather", "resource_type": "wood", "activity": "chopping", "yield": 2.5}
	if profession.contains("tailleur") or profession.contains("mineur"):
		return {"building": "quarry", "mode": "gather", "resource_type": "stone", "activity": "mining", "yield": 2.2}
	if profession.contains("forgeron"):
		return {"building": "forge", "mode": "craft", "resource_type": "", "activity": "forging", "yield": 0.0}
	if profession.contains("marchand"):
		return {"building": "market", "mode": "craft", "resource_type": "", "activity": "trading", "yield": 0.0}
	if profession.contains("éclaireur") or profession.contains("eclaireur"):
		return {"building": "watch_post", "mode": "craft", "resource_type": "", "activity": "scouting", "yield": 0.0}
	if profession.contains("artisan") or profession.contains("inventeur"):
		return {"building": "workshop", "mode": "craft", "resource_type": "", "activity": "building", "yield": 0.0}
	if profession.contains("bâtisseur") or profession.contains("bâtisseuse"):
		return {"building": "construction_yard", "mode": "builder", "resource_type": "wood", "activity": "building", "yield": 2.2}
	return {"building": "warehouse", "mode": "gather", "resource_type": "food", "activity": "cultivating", "yield": 2.0}


func _choose_builder_resource(stock: Dictionary, population: int) -> String:
	var food_target := maxf(4.0, float(population) * 4.0)
	var food_ratio := float(stock.get("food", 0.0)) / food_target
	var wood_ratio := float(stock.get("wood", 0.0)) / 12.0
	var stone_ratio := float(stock.get("materials", 0.0)) / 10.0
	if food_ratio <= wood_ratio and food_ratio <= stone_ratio:
		return "food"
	if wood_ratio <= stone_ratio:
		return "wood"
	return "stone"


func resolve_villager_logistics(villager, resource_nodes: Array[Dictionary], settlements: Array[Dictionary]) -> void:
	if villager.harvest_pending:
		var selected_index := -1
		for node_index in range(resource_nodes.size()):
			var node: Dictionary = resource_nodes[node_index]
			if str(node.get("id", "")) == villager.resource_node_id:
				selected_index = node_index
				break
		if selected_index >= 0:
			var selected_node: Dictionary = resource_nodes[selected_index]
			var available := float(selected_node.get("amount", 0.0))
			var harvested := minf(villager.harvest_yield, available)
			if harvested >= 0.5:
				selected_node["amount"] = maxf(0.0, available - harvested)
				resource_nodes[selected_index] = selected_node
				villager.carried_resource = str(selected_node.get("type", ""))
				villager.carried_amount = harvested
				villager.work_state = "to_stockpile"
				villager.target = villager.stockpile_position
				villager._remember("J'ai récolté " + villager.carried_resource + " et je le transporte.")
			villager.harvest_pending = false
			villager.work_timer = 1.0
		else:
			villager.harvest_pending = false
			villager.work_timer = 1.0

	if villager.delivery_pending and villager.carried_amount > 0.0:
		if not settlement_economies.has(villager.settlement_name):
			return
		var resource := str(villager.carried_resource)
		if resource == "stone":
			resource = "materials"
		if settlement_economies[villager.settlement_name].has(resource):
			var stock: Dictionary = settlement_economies[villager.settlement_name]
			var delivered := float(villager.carried_amount)
			var village: Dictionary = {}
			for settlement_value in settlements:
				if str(settlement_value.get("name", "")) == villager.settlement_name:
					village = settlement_value
					break
			var storage_limit := 50.0
			if not village.is_empty() and village.get("buildings", []).has("warehouse"):
				storage_limit = 100.0
			stock[resource] = minf(storage_limit, float(stock[resource]) + delivered)
			settlement_economies[villager.settlement_name] = stock
			if not village.is_empty():
				village["delivered_total"] = float(village.get("delivered_total", 0.0)) + delivered
			var settlement_name := villager.settlement_name
			villager._remember("J'ai livré " + resource + " au dépôt.")
			_register_construction(settlement_name + " reçoit " + str(snappedf(delivered, 0.1)) + " de " + resource + ".")
		villager.carried_amount = 0.0
		villager.carried_resource = ""
		villager.delivery_pending = false


func advance_society(villagers: Array, delta: float, settlements: Array[Dictionary]) -> Array[Dictionary]:
	_advance_wedding_events(delta)
	for villager in villagers:
		var previous_stage := str(villager.life_stage)
		villager.age_years += delta * AGE_YEARS_PER_SIMULATION_SECOND
		var updated_stage := _life_stage_for_age(villager.age_years)
		if updated_stage != previous_stage:
			villager.life_stage = updated_stage
			villager._remember("Je passe à une nouvelle étape de ma vie : " + updated_stage + ".")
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
		return _advance_settlement_development(villagers, settlements)
	var no_new_residents: Array[Dictionary] = []
	return no_new_residents


func _advance_relationships(villagers: Array) -> void:
	const CELL_SIZE := 48.0
	var spatial_cells: Dictionary = {}
	for villager in villagers:
		var cell := Vector2i(
			floori(villager.position.x / CELL_SIZE),
			floori(villager.position.y / CELL_SIZE)
		)
		if not spatial_cells.has(cell):
			spatial_cells[cell] = []
		spatial_cells[cell].append(villager)

	for villager in villagers:
		var current_cell := Vector2i(
			floori(villager.position.x / CELL_SIZE),
			floori(villager.position.y / CELL_SIZE)
		)
		for offset_y in range(-1, 2):
			for offset_x in range(-1, 2):
				var nearby_cell := current_cell + Vector2i(offset_x, offset_y)
				var nearby_villagers: Array = spatial_cells.get(nearby_cell, [])
				for other in nearby_villagers:
					if villager.identifier == other.identifier:
						continue
					if villager.position.distance_squared_to(other.position) > 2304.0:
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

	marriage_timer += 3.0
	if marriage_timer >= 18.0:
		marriage_timer = 0.0
		_form_marriages(villagers)


func _form_marriages(villagers: Array) -> void:
	for first in villagers:
		if first.partner_id >= 0 or float(first.age_years) < 18.0:
			continue
		var best_partner = null
		var best_score := 0.78
		for second in villagers:
			if int(second.identifier) <= int(first.identifier):
				continue
			if second.partner_id >= 0 or float(second.age_years) < 18.0:
				continue
			if str(first.settlement_name) != str(second.settlement_name) or str(first.race) != str(second.race):
				continue
			if absf(float(first.age_years) - float(second.age_years)) > 18.0:
				continue
			if first.parents.has(int(second.identifier)) or second.parents.has(int(first.identifier)):
				continue
			var shared_parent := false
			for parent_id in first.parents:
				if second.parents.has(int(parent_id)):
					shared_parent = true
					break
			if shared_parent:
				continue
			var opinion := minf(float(first.relationships.get(second.identifier, 0.0)), float(second.relationships.get(first.identifier, 0.0)))
			if opinion > best_score:
				best_score = opinion
				best_partner = second
		if best_partner == null:
			continue
		first.partner_id = int(best_partner.identifier)
		best_partner.partner_id = int(first.identifier)
		var old_first_family := str(first.family_id)
		var old_second_family := str(best_partner.family_id)
		var inherited_family_id := old_first_family
		var inherited_family_name := str(first.family_name)
		for resident in villagers:
			if str(resident.family_id) == old_first_family or str(resident.family_id) == old_second_family:
				resident.family_id = inherited_family_id
				resident.family_name = inherited_family_name
		first._remember("Je me marie avec " + str(best_partner.display_name) + ". Notre foyer porte le nom " + inherited_family_name + ".")
		best_partner._remember("Je me marie avec " + str(first.display_name) + ". Je rejoins " + inherited_family_name + ".")
		var ceremony_position: Vector2 = (first.position + best_partner.position) * 0.5
		wedding_events.append({
			"position": ceremony_position,
			"remaining": 18.0,
			"duration": 18.0,
			"first_name": str(first.display_name),
			"second_name": str(best_partner.display_name)
		})
		if wedding_events.size() > 8:
			wedding_events.pop_front()


func _advance_wedding_events(delta: float) -> void:
	for event_index in range(wedding_events.size() - 1, -1, -1):
		var event: Dictionary = wedding_events[event_index]
		event["remaining"] = float(event.get("remaining", 0.0)) - delta
		if float(event["remaining"]) <= 0.0:
			wedding_events.remove_at(event_index)
		else:
			wedding_events[event_index] = event


func get_wedding_events() -> Array[Dictionary]:
	return wedding_events.duplicate(true)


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
		var current_houses := int(settlement["houses"])
		var population_houses := maxi(1, int(ceil(float(population) / 2.0)))
		var prosperity_bonus := int(floor(development / 16.0))
		var target_house_count := mini(6, population_houses + prosperity_bonus)
		# Once every existing bed is occupied, prosperity can unlock another house.
		if population >= current_houses * 2 and development >= 2.0:
			target_house_count = maxi(target_house_count, mini(6, current_houses + 1))
		if current_houses >= target_house_count:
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


func _advance_settlement_development(villagers: Array, settlements: Array[Dictionary]) -> Array[Dictionary]:
	var new_residents: Array[Dictionary] = []
	for settlement in settlements:
		var settlement_name := str(settlement["name"])
		var population := 0
		for villager in villagers:
			if villager.settlement_name == settlement_name:
				population += 1
		settlement["population"] = population
		if int(settlement.get("starting_population", 0)) == 0 and population > 0:
			settlement["starting_population"] = population
		var history: Array = settlement.get("demographic_history", [])
		if history.is_empty() or int(history[history.size() - 1].get("population", -1)) != population:
			history.append({"population": population, "births": int(settlement.get("birth_count", 0))})
			if history.size() > 12:
				history.pop_front()
			settlement["demographic_history"] = history
		var stock: Dictionary = settlement_economies.get(settlement_name, {})
		var food_secure := float(stock.get("food", 0.0)) >= float(population) * 2.0
		var deliveries := float(settlement.get("delivered_total", 0.0))
		var development := float(settlement.get("development", 0.0))
		if food_secure and deliveries >= float(population) * 2.0:
			development += 0.8
			settlement["growth_progress"] = float(settlement.get("growth_progress", 0.0)) + 1.0
		else:
			development = maxf(0.0, development - 0.08)
			settlement["growth_progress"] = maxf(0.0, float(settlement.get("growth_progress", 0.0)) - 0.25)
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

		var capacity := int(settlement.get("houses", 1)) * 2
		var growth_progress := float(settlement.get("growth_progress", 0.0))
		if growth_progress >= 8.0 and population < capacity and float(stock.get("food", 0.0)) >= float(population + 1) * 2.0:
			var parent_ids := _select_parent_pair(villagers, settlement_name)
			if parent_ids.size() == 2:
				var first_parent = _find_villager_by_id(villagers, parent_ids[0])
				if first_parent != null:
					stock["food"] = maxf(0.0, float(stock["food"]) - 2.0)
					settlement_economies[settlement_name] = stock
					settlement["growth_progress"] = 0.0
					new_residents.append(_make_resident_data(settlement, population, parent_ids, str(first_parent.family_id), str(first_parent.family_name)))
					settlement["birth_count"] = int(settlement.get("birth_count", 0)) + 1
					_register_construction(settlement_name + " accueille une naissance.")
	return new_residents


func _select_parent_pair(villagers: Array, settlement_name: String) -> Array[int]:
	var candidates: Array = []
	for villager in villagers:
		if str(villager.settlement_name) != settlement_name or float(villager.age_years) < 18.0:
			continue
		if int(villager.partner_id) <= int(villager.identifier):
			continue
		var partner = _find_villager_by_id(villagers, int(villager.partner_id))
		if partner == null or int(partner.partner_id) != int(villager.identifier):
			continue
		if float(partner.age_years) < 18.0 or str(partner.settlement_name) != settlement_name:
			continue
		candidates.append({"ids": [int(villager.identifier), int(partner.identifier)], "children": villager.children.size() + partner.children.size()})
	if candidates.is_empty():
		return []
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["children"]) == int(b["children"]):
			return int(a["ids"][0]) < int(b["ids"][0])
		return int(a["children"]) < int(b["children"])
	)
	var chosen: Array[int] = []
	chosen.assign(candidates[0]["ids"])
	return chosen


func _find_villager_by_id(villagers: Array, identifier: int):
	for villager in villagers:
		if int(villager.identifier) == identifier:
			return villager
	return null


func _make_resident_data(settlement: Dictionary, current_population: int, parent_ids: Array[int], inherited_family_id: String, inherited_family_name: String) -> Dictionary:
	var identifier := next_villager_identifier
	next_villager_identifier += 1
	var race := str(settlement["race"])
	var name_sets := {
		"Humain": ["Lina", "Noé", "Alix", "Milo", "Sana"],
		"Elfe": ["Aëlin", "Sylva", "Erynd", "Leth", "Nim"],
		"Orc": ["Ruk", "Mara", "Drok", "Usha", "Karg"],
		"Gobelin": ["Nix", "Zik", "Moki", "Tika", "Pip"]
	}
	var names: Array = name_sets.get(race, name_sets["Humain"])
	var skin_palette := {
		"Humain": Color("#d9a477"),
		"Elfe": Color("#e3c6a0"),
		"Orc": Color("#83a65d"),
		"Gobelin": Color("#91b66a")
	}
	var clothes_palette := {
		"Humain": Color("#4c78a8"),
		"Elfe": Color("#4e8a62"),
		"Orc": Color("#80533d"),
		"Gobelin": Color("#9271a6")
	}
	var hair_palette := {
		"Humain": Color("#49352b"),
		"Elfe": Color("#d5bd75"),
		"Orc": Color("#352f2b"),
		"Gobelin": Color("#51433a")
	}
	var center: Vector2 = settlement["center"]
	return {
		"id": identifier,
		"name": str(names[posmod(current_population, names.size())]) + str(identifier),
		"race": race,
		"position": center + Vector2(float(current_population % 3) * 8.0 - 8.0, 25.0),
		"skin": skin_palette.get(race, Color("#d9a477")),
		"clothes": clothes_palette.get(race, Color("#4c78a8")),
		"hair": hair_palette.get(race, Color("#49352b")),
		"curiosity": 0.45 + float(posmod(identifier * 7, 45)) / 100.0,
		"sociability": 0.4 + float(posmod(identifier * 11, 50)) / 100.0,
		"courage": 0.35 + float(posmod(identifier * 13, 55)) / 100.0,
		"family_id": inherited_family_id,
		"family_name": inherited_family_name,
		"parents": parent_ids,
		"children": [],
		"partner_id": -1,
		"life_stage": "Enfant",
		"age_years": 0.0
	}


func assign_new_villager(new_villager, villagers: Array) -> void:
	var culture: Dictionary = RACE_CULTURES.get(new_villager.race, RACE_CULTURES["Humain"])
	new_villager.culture_name = str(culture["people_name"])
	new_villager.cultural_values = str(culture["values"])
	new_villager.settlement_name = str(culture["village_name"])
	new_villager.house_color = culture["house_color"]
	var jobs: Array = culture["jobs"]
	new_villager.job = str(jobs[int(new_villager.identifier) % jobs.size()])
	new_villager._remember("Je rejoins " + new_villager.settlement_name + " comme " + new_villager.job + ".")
	for parent_id in new_villager.parents:
		for parent in villagers:
			if int(parent.identifier) == int(parent_id):
				new_villager.family_id = str(parent.family_id)
				new_villager.family_name = str(parent.family_name)
				parent.children.append(int(new_villager.identifier))
				parent._remember(str(new_villager.display_name) + " est né dans ma famille.")
	new_villager.work_state = "to_source" if _get_profession_profile(new_villager.job)["mode"] in ["gather", "builder"] else "to_workplace"
	new_villager.routine_initialized = false
	for other in villagers:
		if other.identifier == new_villager.identifier:
			continue
		var opinion := _initial_opinion(new_villager, other)
		new_villager.relationships[other.identifier] = opinion
		other.relationships[new_villager.identifier] = opinion
		if opinion < 0.0:
			new_villager.rivalries.append(other.identifier)
			if not other.rivalries.has(new_villager.identifier):
				other.rivalries.append(new_villager.identifier)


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
		"construction_yard": "un chantier",
		"lumber_camp": "un camp de bûcherons",
		"quarry": "une carrière",
		"watch_post": "un poste de garde",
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
