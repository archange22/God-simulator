extends Control

signal pause_requested
signal speed_step_requested
signal zoom_requested(factor: float)
signal center_requested
signal status_visibility_toggled(visible: bool)
signal system_menu_toggled(is_open: bool)

var resource_summary := "Chargement des ressources..."
var population_summary := "Habitants : 7"
var selected_settlement := "Village"
var status_visible := true
var system_menu_open := false

var pause_button: Button
var speed_button: Button
var menu_button: Button
var status_button: Button
var system_panel: PanelContainer


func _ready() -> void:
	_build_gameplay_controls()


func _build_gameplay_controls() -> void:
	var top_panel := _make_panel()
	top_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	top_panel.offset_left = -414.0
	top_panel.offset_top = 14.0
	top_panel.offset_right = -14.0
	top_panel.offset_bottom = 70.0
	top_panel.custom_minimum_size = Vector2(400.0, 56.0)
	add_child(top_panel)

	var top_row := HBoxContainer.new()
	top_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top_row.add_theme_constant_override("separation", 6)
	top_panel.add_child(top_row)

	pause_button = _make_button("Pause", Vector2(88.0, 42.0))
	pause_button.pressed.connect(_on_pause_pressed)
	top_row.add_child(pause_button)

	speed_button = _make_button("Vitesse x1", Vector2(112.0, 42.0))
	speed_button.pressed.connect(_on_speed_pressed)
	top_row.add_child(speed_button)

	var center_button := _make_button("Village", Vector2(82.0, 42.0))
	center_button.pressed.connect(_on_center_pressed)
	top_row.add_child(center_button)

	menu_button = _make_button("Menu", Vector2(82.0, 42.0))
	menu_button.pressed.connect(toggle_system_menu)
	top_row.add_child(menu_button)

	var zoom_panel := _make_panel()
	zoom_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	zoom_panel.offset_left = -122.0
	zoom_panel.offset_top = -116.0
	zoom_panel.offset_right = -14.0
	zoom_panel.offset_bottom = -14.0
	zoom_panel.custom_minimum_size = Vector2(108.0, 102.0)
	add_child(zoom_panel)

	var zoom_column := VBoxContainer.new()
	zoom_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	zoom_column.add_theme_constant_override("separation", 5)
	zoom_panel.add_child(zoom_column)

	var zoom_in := _make_button("Zoom +", Vector2(96.0, 44.0))
	zoom_in.pressed.connect(_on_zoom_in_pressed)
	zoom_column.add_child(zoom_in)

	var zoom_out := _make_button("Zoom -", Vector2(96.0, 44.0))
	zoom_out.pressed.connect(_on_zoom_out_pressed)
	zoom_column.add_child(zoom_out)

	var status_panel := _make_panel()
	status_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	status_panel.offset_left = 14.0
	status_panel.offset_top = -64.0
	status_panel.offset_right = 122.0
	status_panel.offset_bottom = -14.0
	status_panel.custom_minimum_size = Vector2(108.0, 50.0)
	add_child(status_panel)

	status_button = _make_button("Infos : ON", Vector2(96.0, 42.0))
	status_button.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	status_button.pressed.connect(_on_status_pressed)
	status_panel.add_child(status_button)

	system_panel = _make_panel()
	system_panel.set_anchors_preset(Control.PRESET_CENTER)
	system_panel.offset_left = -190.0
	system_panel.offset_top = -150.0
	system_panel.offset_right = 190.0
	system_panel.offset_bottom = 150.0
	system_panel.custom_minimum_size = Vector2(380.0, 300.0)
	system_panel.visible = false
	add_child(system_panel)

	var system_column := VBoxContainer.new()
	system_column.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	system_column.add_theme_constant_override("separation", 9)
	system_panel.add_child(system_column)

	var heading := Label.new()
	heading.text = "SYSTEME"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color("#f5e7c7"))
	heading.add_theme_font_size_override("font_size", 22)
	system_column.add_child(heading)

	var help := Label.new()
	help.text = "PC : WASD / fleches pour bouger\nEspace : pause   |   1, 2, 3 : vitesse\n+ / - : zoom   |   Tab : village\nH : afficher les informations   |   Echap : fermer"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_color_override("font_color", Color("#e1d5b7"))
	help.add_theme_font_size_override("font_size", 14)
	system_column.add_child(help)

	var resume_button := _make_button("Reprendre / Pause", Vector2(340.0, 42.0))
	resume_button.pressed.connect(_on_pause_pressed)
	system_column.add_child(resume_button)

	var close_button := _make_button("Fermer le menu", Vector2(340.0, 42.0))
	close_button.pressed.connect(toggle_system_menu)
	system_column.add_child(close_button)


func _make_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.085, 0.075, 0.94)
	style.border_color = Color("#b89c69")
	style.set_border_width_all(2)
	style.set_corner_radius_all(7)
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	panel.add_theme_stylebox_override("panel", style)
	return panel


func _make_button(label_text: String, minimum_size: Vector2) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = minimum_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", Color("#f5e7c7"))
	button.add_theme_color_override("font_hover_color", Color("#ffffff"))
	button.add_theme_color_override("font_pressed_color", Color("#ffffff"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#344d3d")
	normal.border_color = Color("#9b895f")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#49684d")
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#24392e")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	return button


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


func set_simulation_state(paused: bool, speed: float) -> void:
	if pause_button != null:
		pause_button.text = "Reprendre" if paused else "Pause"
	if speed_button != null:
		speed_button.text = "Vitesse x" + str(int(speed))


func set_selected_settlement(settlement_name: String) -> void:
	selected_settlement = settlement_name
	queue_redraw()


func set_status_visible(visible: bool) -> void:
	status_visible = visible
	if status_button != null:
		status_button.text = "Infos : ON" if visible else "Infos : OFF"
	queue_redraw()


func toggle_system_menu() -> void:
	system_menu_open = not system_menu_open
	if system_panel != null:
		system_panel.visible = system_menu_open
	system_menu_toggled.emit(system_menu_open)


func _on_pause_pressed() -> void:
	pause_requested.emit()


func _on_speed_pressed() -> void:
	speed_step_requested.emit()


func _on_center_pressed() -> void:
	center_requested.emit()


func _on_zoom_in_pressed() -> void:
	zoom_requested.emit(1.12)


func _on_zoom_out_pressed() -> void:
	zoom_requested.emit(0.89)


func _on_status_pressed() -> void:
	set_status_visible(not status_visible)
	status_visibility_toggled.emit(status_visible)


func _draw() -> void:
	if not status_visible:
		return
	var panel := Rect2(Vector2(14.0, 14.0), Vector2(510.0, 108.0))
	draw_rect(panel, Color(0.06, 0.10, 0.09, 0.90))
	draw_rect(Rect2(panel.position, Vector2(panel.size.x, 3.0)), Color("#d7c18c"))
	draw_string(ThemeDB.fallback_font, Vector2(26.0, 39.0), "GOD SIMULATOR  •  CONTINENT", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 17, Color("#f5e7c7"))
	draw_string(ThemeDB.fallback_font, Vector2(26.0, 61.0), resource_summary, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color("#e1d5b7"))
	draw_string(ThemeDB.fallback_font, Vector2(26.0, 83.0), population_summary, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("#d8cfae"))
	draw_string(ThemeDB.fallback_font, Vector2(26.0, 104.0), "Village : " + selected_settlement + "  |  Glisse pour explorer", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 11, Color("#c7d5c0"))
