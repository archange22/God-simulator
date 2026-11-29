extends RefCounted

## Deterministic culture, settlement and economy layer for the first continent.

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
var construction_events: Array[String] = []
var settlement_economies: Dictionary = {}

const FOUNDING_CHRONICLE := [
	{"year": 1, "title": "Le premier rivage", "text": "Les premiers habitants découvrent un vaste continent inconnu."},
	{"year": 2, "title": "Les peuples se rencontrent", "text": "Humains, elfes, orcs et gobelins commencent à explorer le continent."},
	{"year": 3, "title": "Les premiers foyers", "text": "Chaque peuple fonde un premier village dans la région occidentale."}
]


func create_settlements() -> Array[Dictionary]:
	settlement_economies = {
		"Clairval": {"food": 12.0, "wood": 8.0, "materials": 3.0, "goods": 0.0},
		"Feuillelune": {"food": 12.0, "wood": 10.0, "materials": 2.0, "goods": 0.0},
		"Rochebrune": {"food": 12.0, "wood": 5.0, "materials": 8.0, "goods": 0.0},
		"Trou-Vert": {"food": 8.0, "wood": 6.0, "materials": 3.0, "goods": 0.0}
	}
	return [
		{"id": "humans", "race": "Humain", "name": "Clairval", "center": Vector2(980.0, 1080.0), "color": Color("#b77d52"), "houses": 2},
		{"id": "elves", "race": "Elfe", "name": "Feuillelune", "center": Vector2(830.0, 955.0), "color": Color("#668b63"), "houses": 2},
		{"id": "orcs", "race": "Orc", "name": "Rochebrune", "center": Vector2(1190.0, 1190.0), "color": Color("#98704f"), "houses": 2},
		{"id": "goblins", "race": "Gobelin", "name": "Trou-Vert", "center": Vector2(1090.0, 1290.0), "color": Color("#8b78a8"), "houses": 1}
	]


func assign_society(villagers: Array) -> void:
	var job_counts: Dictionary = {}
	for villager in villagers:
		var culture: Dictionary = RACE_CULTURES.get(villager.race, RACE_CULTURES["Humain"])
		villager.culture_name = str(culture["people_name"])
		villager.cultural_values = str(culture["values"])
		villager.settlement_name = str(culture["village_name"])
		villager.house_color = culture["house_color"]
		var jobs: Array = culture["jobs"]
		var job_index := int(villager.identifier) % jobs.size()
		villager.job = str(jobs[job_index])
		job_counts[villager.settlement_name] = int(job_counts.get(villager.settlement_name, 0)) + 1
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



func advance_society(villagers: Array, delta: float, settlements: Array[Dictionary]) -> void:
	social_timer += delta
	if social_timer >= 3.0:
		social_timer = 0.0
		_advance_relationships(villagers)

	economy_timer += delta
	if economy_timer >= 5.0:
		economy_timer = 0.0
		_advance_economies(villagers)

	construction_timer += delta
	if construction_timer >= 15.0:
		construction_timer = 0.0
		_advance_construction(villagers, settlements)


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


func _advance_economies(villagers: Array) -> void:
	# Every profession contributes to its village stock every five simulation seconds.
	for villager in villagers:
		if not settlement_economies.has(villager.settlement_name):
			continue
		var stock: Dictionary = settlement_economies[villager.settlement_name]
		stock["food"] = float(stock["food"]) + 0.25
		var profession := villager.job.to_lower()
		if profession.contains("cultivateur") or profession.contains("cultivatrice"):
			stock["food"] = float(stock["food"]) + 1.4
		elif profession.contains("herboriste") or profession.contains("cueilleur") or profession.contains("chasseur"):
			stock["food"] = float(stock["food"]) + 0.8
		elif profession.contains("collecteur"):
			stock["wood"] = float(stock["wood"]) + 0.7
		elif profession.contains("tailleur") or profession.contains("forgeron"):
			stock["materials"] = float(stock["materials"]) + 0.8
		elif profession.contains("artisan") or profession.contains("inventeur") or profession.contains("réparateur"):
			stock["goods"] = float(stock["goods"]) + 0.6
		elif (profession.contains("bâtisseur") or profession.contains("bâtisseuse")):
			stock["materials"] = float(stock["materials"]) + 0.5
			stock["wood"] = float(stock["wood"]) + 0.3
		settlement_economies[villager.settlement_name] = stock

	# Food shortages increase hunger; food consumption reduces it.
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
			if villager.settlement_name == settlement_name and (villager.job.to_lower().contains("bâtisseur") or villager.job.to_lower().contains("bâtisseuse")):
				builders += 1
		if builders == 0 or int(settlement["houses"]) >= 6:
			continue
		if not settlement_economies.has(settlement_name):
			continue
		var stock: Dictionary = settlement_economies[settlement_name]
		var wood_cost := 5.0
		var material_cost := 3.0
		if float(stock["wood"]) < wood_cost or float(stock["materials"]) < material_cost:
			continue
		stock["wood"] = float(stock["wood"]) - wood_cost
		stock["materials"] = float(stock["materials"]) - material_cost
		settlement_economies[settlement_name] = stock
		settlement["houses"] = int(settlement["houses"]) + 1
		var event_text := settlement_name + " construit une nouvelle maison."
		construction_events.append(event_text)
		if construction_events.size() > 12:
			construction_events.pop_front()
		for villager in villagers:
			if villager.settlement_name == settlement_name:
				villager._remember("Une nouvelle maison est construite dans mon village.")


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
