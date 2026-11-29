extends RefCounted

## Small deterministic culture and settlement layer for the first island society.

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
		"jobs": ["cultivatrice", "artisane", "marchande", "bâtisseuse"]
	},
	"Elfe": {
		"people_name": "Cercle sylvestre",
		"village_name": "Feuillelune",
		"values": "harmonie avec la forêt, savoir et patience",
		"house_color": Color("#668b63"),
		"jobs": ["herboriste", "éclaireur", "artisan du bois", "gardien du bosquet"]
	},
	"Orc": {
		"people_name": "Clan de la Pierre-Rouge",
		"village_name": "Rochebrune",
		"values": "loyauté, courage et mérite",
		"house_color": Color("#98704f"),
		"jobs": ["tailleur de pierre", "garde", "forgeron", "chasseur"]
	},
	"Gobelin": {
		"people_name": "Petite ligue des terriers",
		"village_name": "Trou-Vert",
		"values": "ingéniosité, curiosité et récupération",
		"house_color": Color("#8b78a8"),
		"jobs": ["inventeur", "collecteur", "réparateur", "cueilleur"]
	}
}

var social_timer: float = 0.0

const FOUNDING_CHRONICLE := [
	{"year": 1, "title": "Le premier rivage", "text": "Les premiers habitants découvrent une île inconnue."},
	{"year": 2, "title": "Les peuples se rencontrent", "text": "Humains, elfes, orcs et gobelin commencent à partager le territoire."},
	{"year": 3, "title": "Les premiers foyers", "text": "Chaque peuple choisit un lieu où établir son foyer."}
]


func create_settlements() -> Array[Dictionary]:
	return [
		{"id": "humans", "race": "Humain", "name": "Clairval", "center": Vector2(430.0, 270.0), "color": Color("#b77d52"), "houses": 2},
		{"id": "elves", "race": "Elfe", "name": "Feuillelune", "center": Vector2(385.0, 215.0), "color": Color("#668b63"), "houses": 2},
		{"id": "orcs", "race": "Orc", "name": "Rochebrune", "center": Vector2(545.0, 325.0), "color": Color("#98704f"), "houses": 2},
		{"id": "goblins", "race": "Gobelin", "name": "Trou-Vert", "center": Vector2(510.0, 365.0), "color": Color("#8b78a8"), "houses": 1}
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



func advance_society(villagers: Array, delta: float) -> void:
	social_timer += delta
	if social_timer < 3.0:
		return
	social_timer = 0.0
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


func get_chronicle() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for entry in FOUNDING_CHRONICLE:
		entries.append(entry.duplicate(true))
	return entries
