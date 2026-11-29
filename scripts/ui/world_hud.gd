extends Control

var resource_summary := "Chargement des ressources..."
var population_summary := "Habitants : 7"


func set_resource_values(resources: Dictionary) -> void:
	resource_summary = "Nourriture %.0f   Bois %.0f   Pierre %.0f   Objets %.0f" % [
		float(resources.get("food", 0.0)),
		float(resources.get("wood", 0.0)),
		float(resources.get("materials", 0.0)),
		float(resources.get("goods", 0.0))
	]
	queue_redraw()


func set_population_summary(summary: String) -> void:
	population_summary = summary
	queue_redraw()


func _draw() -> void:
	var panel := Rect2(Vector2(14.0, 14.0), Vector2(580.0, 108.0))
	draw_rect(panel, Color(0.06, 0.10, 0.09, 0.90))
	draw_rect(Rect2(panel.position, Vector2(panel.size.x, 3.0)), Color("#d7c18c"))
	draw_string(ThemeDB.fallback_font, Vector2(26.0, 39.0), "GOD SIMULATOR  •  CONTINENT", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, Color("#f5e7c7"))
	draw_string(ThemeDB.fallback_font, Vector2(26.0, 61.0), resource_summary, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color("#e1d5b7"))
	draw_string(ThemeDB.fallback_font, Vector2(26.0, 83.0), population_summary, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("#d8cfae"))
	draw_string(ThemeDB.fallback_font, Vector2(26.0, 104.0), "Glisse pour explorer  |  Pince ou molette pour zoomer", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("#c7d5c0"))
