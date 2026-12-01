extends Control

signal pause_requested
signal speed_step_requested
signal zoom_requested(factor: float)
signal center_requested
signal status_visibility_toggled(visible: bool)
signal system_menu_toggled(is_open: bool)
signal settlement_selected(settlement_name: String)

const SETTINGS_PATH := "user://god_simulator_settings.cfg"
const LAYOUT_LEFT := "left"
const LAYOUT_RIGHT := "right"
const LAYOUT_BOTTOM := "bottom"

var resource_summary := "Chargement des ressources..."
var population_summary := "Habitants : 7"
var selected_settlement := "Village"
var status_visible := true
var system_menu_open := false
var control_layout := LAYOUT_RIGHT

var pause_button: Button
var speed_button: Button
var menu_button: Button
var status_button: Button
var controls_panel: PanelContainer
var system_panel: PanelContainer
var layout_picker: OptionButton
var population_panel: PanelContainer
var population_village_picker: OptionButton
var population_summary_label: Label
var population_family_label: Label
var family_tree: Tree
var population_list: ItemList
var population_profile_label: Label
var population_data: Dictionary = {}
var visible_resident_rows: Array[Dictionary] = []
var selected_resident_name := ""
var population_panel_open := false


func _ready() -> void:
	_load_settings()
	_build_gameplay_controls()
	_apply_control_layout()


func _build_gameplay_controls() -> void:
	controls_panel = _make_panel()
	controls_panel.custom_minimum_size = Vector2(132.0, 0.0)
	add_child(controls_panel)

	var controls_column := VBoxContainer.new()
	controls_column.add_theme_constant_override("separation", 5)
	controls_panel.add_child(controls_column)

	pause_button = _make_button("Pause", Vector2(116.0, 40.0))
	pause_button.pressed.connect(_on_pause_pressed)
	controls_column.add_child(pause_button)

	speed_button = _make_button("Vitesse x1", Vector2(116.0, 40.0))
	speed_button.pressed.connect(_on_speed_pressed)
	controls_column.add_child(speed_button)

	var center_button := _make_button("Village", Vector2(116.0, 40.0))
	center_button.pressed.connect(_on_center_pressed)
	controls_column.add_child(center_button)

	menu_button = _make_button("Paramètres", Vector2(116.0, 40.0))
	menu_button.pressed.connect(toggle_system_menu)
	controls_column.add_child(menu_button)

	var zoom_in := _make_button("Zoom +", Vector2(116.0, 40.0))
	zoom_in.pressed.connect(_on_zoom_in_pressed)
	controls_column.add_child(zoom_in)

	var zoom_out := _make_button("Zoom -", Vector2(116.0, 40.0))
	zoom_out.pressed.connect(_on_zoom_out_pressed)
	controls_column.add_child(zoom_out)

	status_button = _make_button("Infos : ON", Vector2(116.0, 40.0))
	status_button.pressed.connect(_on_status_pressed)
	controls_column.add_child(status_button)

	var population_button := _make_button("Population", Vector2(116.0, 40.0))
	population_button.pressed.connect(toggle_population_panel)
	controls_column.add_child(population_button)

	system_panel = _make_panel()
	system_panel.set_anchors_preset(Control.PRESET_CENTER)
	system_panel.offset_left = -205.0
	system_panel.offset_top = -170.0
	system_panel.offset_right = 205.0
	system_panel.offset_bottom = 170.0
	system_panel.custom_minimum_size = Vector2(410.0, 340.0)
	system_panel.visible = false
	add_child(system_panel)

	var system_column := VBoxContainer.new()
	system_column.add_theme_constant_override("separation", 9)
	system_panel.add_child(system_column)

	var heading := Label.new()
	heading.text = "PARAMÈTRES DU JEU"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color("#f5e7c7"))
	heading.add_theme_font_size_override("font_size", 21)
	system_column.add_child(heading)

	var layout_label := Label.new()
	layout_label.text = "Position des boutons de gameplay"
	layout_label.add_theme_color_override("font_color", Color("#e1d5b7"))
	system_column.add_child(layout_label)

	layout_picker = OptionButton.new()
	layout_picker.add_item("À gauche — vertical", 0)
	layout_picker.add_item("À droite — vertical", 1)
	layout_picker.add_item("En bas — vertical", 2)
	layout_picker.add_theme_font_size_override("font_size", 14)
	layout_picker.item_selected.connect(_on_layout_selected)
	system_column.add_child(layout_picker)

	var help := Label.new()
	help.text = "PC : WASD / flèches pour bouger\nEspace : pause | 1, 2, 3 : vitesse\n+ / - : zoom | Tab : village\nH : infos | Échap : fermer"
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_color_override("font_color", Color("#e1d5b7"))
	help.add_theme_font_size_override("font_size", 13)
	system_column.add_child(help)

	var resume_button := _make_button("Reprendre / Pause", Vector2(360.0, 40.0))
	resume_button.pressed.connect(_on_pause_pressed)
	system_column.add_child(resume_button)

	var close_button := _make_button("Fermer", Vector2(360.0, 40.0))
	close_button.pressed.connect(toggle_system_menu)
	system_column.add_child(close_button)

	layout_picker.select(_layout_to_index(control_layout))
	_build_population_panel()


func _build_population_panel() -> void:
	population_panel = _make_panel()
	population_panel.set_anchors_preset(Control.PRESET_CENTER)
	population_panel.offset_left = -270.0
	population_panel.offset_top = -240.0
	population_panel.offset_right = 270.0
	population_panel.offset_bottom = 240.0
	population_panel.custom_minimum_size = Vector2(540.0, 480.0)
	population_panel.visible = false
	add_child(population_panel)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	population_panel.add_child(scroll)

	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 7)
	scroll.add_child(column)

	var heading := Label.new()
	heading.text = "REGISTRE DE LA POPULATION"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", Color("#f5e7c7"))
	heading.add_theme_font_size_override("font_size", 19)
	column.add_child(heading)

	population_village_picker = OptionButton.new()
	population_village_picker.item_selected.connect(_on_population_village_selected)
	column.add_child(population_village_picker)

	population_summary_label = Label.new()
	population_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	population_summary_label.add_theme_color_override("font_color", Color("#e1d5b7"))
	column.add_child(population_summary_label)

	var resident_heading := Label.new()
	resident_heading.text = "HABITANTS — sélectionner une personne"
	resident_heading.add_theme_color_override("font_color", Color("#f5e7c7"))
	column.add_child(resident_heading)

	population_list = ItemList.new()
	population_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	population_list.custom_minimum_size = Vector2(490.0, 130.0)
	population_list.add_theme_font_size_override("font_size", 13)
	population_list.item_selected.connect(_on_resident_selected)
	column.add_child(population_list)

	population_profile_label = Label.new()
	population_profile_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	population_profile_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	population_profile_label.custom_minimum_size = Vector2(490.0, 110.0)
	population_profile_label.add_theme_color_override("font_color", Color("#f0dfbd"))
	column.add_child(population_profile_label)

	population_family_label = Label.new()
	population_family_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	population_family_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	population_family_label.custom_minimum_size = Vector2(490.0, 90.0)
	population_family_label.add_theme_color_override("font_color", Color("#d8cfae"))
	column.add_child(population_family_label)

	var tree_heading := Label.new()
	tree_heading.text = "ARBRE GÉNÉALOGIQUE — familles du village"
	tree_heading.add_theme_color_override("font_color", Color("#f5e7c7"))
	column.add_child(tree_heading)

	family_tree = Tree.new()
	family_tree.hide_root = true
	family_tree.columns = 1
	family_tree.select_mode = Tree.SELECT_ROW
	family_tree.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	family_tree.custom_minimum_size = Vector2(490.0, 190.0)
	family_tree.add_theme_font_size_override("font_size", 13)
	family_tree.item_selected.connect(_on_family_tree_item_selected)
	column.add_child(family_tree)

	var close_button := _make_button("Fermer le registre", Vector2(490.0, 36.0))
	close_button.pressed.connect(toggle_population_panel)
	column.add_child(close_button)


func _on_resident_selected(index: int) -> void:
	if index < 0 or index >= visible_resident_rows.size():
		return
	selected_resident_name = str(visible_resident_rows[index].get("name", ""))
	_render_resident_profile(index)


func _render_resident_profile(index: int) -> void:
	if index < 0 or index >= visible_resident_rows.size():
		population_profile_label.text = "Sélectionne un habitant pour consulter sa fiche."
		return
	var resident: Dictionary = visible_resident_rows[index]
	var parents: Array = resident.get("parents", [])
	var children: Array = resident.get("children", [])
	var memories: Array = resident.get("memories", [])
	var recent_memories: Array[String] = []
	var first_memory := maxi(0, memories.size() - 3)
	for memory_index in range(first_memory, memories.size()):
		recent_memories.append(str(memories[memory_index]))
	var siblings: Array = resident.get("siblings", [])
	var partner_name := str(resident.get("partner", ""))
	var family_links := "Parents : " + (str(parents) if not parents.is_empty() else "non renseignés")
	family_links += " | Fratrie : " + (str(siblings) if not siblings.is_empty() else "aucune connue")
	family_links += " | Conjoint : " + (partner_name if not partner_name.is_empty() else "aucun")
	family_links += " | Enfants : " + (str(children) if not children.is_empty() else "aucun enregistré")
	var needs := "Faim : %.0f/100 | Fatigue : %.0f/100" % [
		float(resident.get("hunger", 0.0)),
		float(resident.get("tiredness", 0.0))
	]
	var personality := "Curiosité : %.2f | Sociabilité : %.2f | Courage : %.2f" % [
		float(resident.get("curiosity", 0.0)),
		float(resident.get("sociability", 0.0)),
		float(resident.get("courage", 0.0))
	]
	var social := "Relations : %d | Rivalités : %d" % [
		int(resident.get("relationship_count", 0)),
		int(resident.get("rivalry_count", 0))
	]
	var profile_format := "Âge : %.1f ans — %s | Métier : %s | Race : %s\nVillage : %s | Culture : %s\n%s\n%s\n%s\nObjectif : %s | Activité : %s\n%s\nSouvenirs récents : %s"
	population_profile_label.text = "FICHE DE " + str(resident.get("name", "Habitant")) + "\n" + (profile_format % [
		float(resident.get("age_years", 0.0)),
		str(resident.get("life_stage", "")),
		str(resident.get("job", "")),
		str(resident.get("race", "")),
		str(resident.get("village", "")),
		str(resident.get("culture", "")),
		family_links,
		needs,
		personality,
		social,
		str(resident.get("current_goal", "")),
		str(resident.get("work_state", "")),
		str(resident.get("values", "")),
		str(recent_memories)
	])
	population_profile_label.text += "\nGénération : %d | Né en année %d | Longévité estimée : %.0f ans" % [int(resident.get("generation", 1)), int(resident.get("birth_year", 1)), float(resident.get("lifespan_years", 0.0))]
	var dynasty_role := str(resident.get("dynasty_role", ""))
	if not dynasty_role.is_empty():
		population_profile_label.text += "\nRôle familial : " + dynasty_role


func show_population_panel() -> void:
	population_panel_open = true
	if population_panel != null:
		population_panel.visible = true


func toggle_population_panel() -> void:
	population_panel_open = not population_panel_open
	if population_panel != null:
		population_panel.visible = population_panel_open


func set_population_data(data: Dictionary) -> void:
	population_data = data
	if population_village_picker == null:
		return
	var villages: Array = data.get("villages", [])
	var previous_name := selected_settlement
	population_village_picker.clear()
	var selected_index := 0
	for index in range(villages.size()):
		var village: Dictionary = villages[index]
		var village_name := str(village.get("name", "Village"))
		population_village_picker.add_item(village_name + " (" + str(village.get("population", 0)) + ")")
		if village_name == previous_name:
			selected_index = index
	if not villages.is_empty():
		population_village_picker.select(selected_index)
		_render_population_village(selected_index)


func _on_population_village_selected(index: int) -> void:
	var villages: Array = population_data.get("villages", [])
	if index < 0 or index >= villages.size():
		return
	var village_name := str(villages[index].get("name", "Village"))
	selected_settlement = village_name
	_render_population_village(index)
	settlement_selected.emit(village_name)


func _render_population_village(index: int) -> void:
	var villages: Array = population_data.get("villages", [])
	if index < 0 or index >= villages.size():
		return
	var village: Dictionary = villages[index]
	var population := int(village.get("population", 0))
	var change := int(village.get("change", 0))
	var change_text := "+" + str(change) if change > 0 else str(change)
	population_summary_label.text = str(village.get("name", "Village")) + " — " + str(village.get("race", "")) + "\nAnnée du monde : " + str(population_data.get("world_year", 1)) + " | Population : " + str(population) + " | Décès : " + str(village.get("deaths", 0)) + "\nNiveau : " + str(village.get("level", 1)) + " | Naissances : " + str(village.get("births", 0)) + " | Évolution : " + change_text

	population_list.clear()
	visible_resident_rows.clear()
	var families: Dictionary = village.get("families", {})
	var professions: Dictionary = village.get("professions", {})
	var selected_index := -1
	for resident in population_data.get("residents", []):
		if str(resident.get("village", "")) != str(village.get("name", "")):
			continue
		visible_resident_rows.append(resident)
		var resident_age := float(resident.get("age_years", 0.0))
		var row_text := str(resident.get("name", "")) + " — " + str(resident.get("life_stage", "")) + " (%.1f ans)" % resident_age
		row_text += " — " + str(resident.get("race", "")) + " — " + str(resident.get("job", ""))
		population_list.add_item(row_text)
		if str(resident.get("name", "")) == selected_resident_name:
			selected_index = visible_resident_rows.size() - 1

	if selected_index < 0 and not visible_resident_rows.is_empty():
		selected_index = 0
		selected_resident_name = str(visible_resident_rows[0].get("name", ""))
	if selected_index >= 0:
		population_list.select(selected_index)
		_render_resident_profile(selected_index)
	else:
		population_profile_label.text = "Aucun habitant enregistré dans ce village."

	var family_text := "Familles :"
	for family_name in families.keys():
		family_text += "\n" + str(family_name) + " (" + str(families[family_name]) + " membre(s))"
	var history_text := "Évolution démographique :"
	var history: Array = village.get("history", [])
	for entry in history:
		history_text += "  " + str(entry.get("population", 0))
	if history.is_empty():
		history_text += "  " + str(population)
	var profession_text := "Métiers :"
	for job_name in professions.keys():
		profession_text += "\n" + str(job_name) + " : " + str(professions[job_name])
	var dynasty_text := "DYNASTIES :"
	for dynasty in population_data.get("dynasties", []):
		if str(dynasty.get("village", "")) != str(village.get("name", "")):
			continue
		var dynasty_line := str(dynasty.get("family_name", "Maison inconnue"))
		dynasty_line += " — génération " + str(dynasty.get("generation", 1))
		dynasty_line += " — chef : " + str(dynasty.get("head", "Aucun"))
		dynasty_line += " — héritier : " + str(dynasty.get("heir", "Non désigné"))
		dynasty_line += " — vivants/défunts : " + str(dynasty.get("living_members", 0)) + "/" + str(dynasty.get("deceased_members", 0))
		dynasty_line += " — " + str(dynasty.get("status", "Active"))
		dynasty_text += "\n" + dynasty_line
	var chronicle_text := "CHRONIQUE DES FAMILLES :"
	for event in population_data.get("chronicle", []):
		if str(event.get("village", "")) != str(village.get("name", "")):
			continue
		chronicle_text += "\nAn " + str(event.get("year", 1)) + " — " + str(event.get("title", "Événement"))
	population_family_label.text = family_text + "\n" + dynasty_text + "\n" + history_text + "\n" + profession_text + "\n" + chronicle_text
	_render_family_tree(str(village.get("name", "")))


func _render_family_tree(village_name: String) -> void:
	if family_tree == null:
		return
	family_tree.clear()
	var tree_root := family_tree.create_item()
	var members_by_id: Dictionary = {}
	var family_members: Dictionary = {}
	var family_records: Array = []
	family_records.append_array(population_data.get("residents", []))
	family_records.append_array(population_data.get("deceased", []))
	for resident in family_records:
		if str(resident.get("village", "")) != village_name:
			continue
		var resident_id := int(resident.get("id", -1))
		members_by_id[resident_id] = resident
		var family_id := str(resident.get("family_id", ""))
		if family_id.is_empty():
			family_id = str(resident.get("family", "Sans famille"))
		if not family_members.has(family_id):
			family_members[family_id] = []
		family_members[family_id].append(resident_id)

	var family_ids: Array = family_members.keys()
	family_ids.sort()
	for family_id in family_ids:
		var family_item := family_tree.create_item(tree_root)
		family_item.set_text(0, str(members_by_id[family_members[family_id][0]].get("family", family_id)))
		family_item.set_selectable(0, false)
		var visited: Dictionary = {}
		var roots: Array[int] = []
		for resident_id in family_members[family_id]:
			var resident: Dictionary = members_by_id[resident_id]
			var has_parent_in_family := false
			for parent_id in resident.get("parent_ids", []):
				if family_members[family_id].has(int(parent_id)):
					has_parent_in_family = true
					break
			if not has_parent_in_family:
				roots.append(int(resident_id))
		roots.sort()
		for root_id in roots:
			_add_family_tree_branch(family_item, root_id, members_by_id, family_members[family_id], visited)
		for resident_id in family_members[family_id]:
			if not visited.has(int(resident_id)):
				_add_family_tree_branch(family_item, int(resident_id), members_by_id, family_members[family_id], visited)


func _add_family_tree_branch(parent_item: TreeItem, resident_id: int, members_by_id: Dictionary, family_member_ids: Array, visited: Dictionary) -> void:
	if visited.has(resident_id) or not members_by_id.has(resident_id):
		return
	visited[resident_id] = true
	var resident: Dictionary = members_by_id[resident_id]
	var tree_item := family_tree.create_item(parent_item)
	var label := str(resident.get("name", "Habitant"))
	if bool(resident.get("is_deceased", false)):
		label += " — † décédé à %.1f ans (an %d)" % [float(resident.get("age_years", 0.0)), int(resident.get("death_year", 1))]
	else:
		label += " — %.1f ans — %s" % [float(resident.get("age_years", 0.0)), str(resident.get("life_stage", ""))]
	label += " — génération %d" % int(resident.get("generation", 1))
	var partner_name := str(resident.get("partner", ""))
	if not partner_name.is_empty():
		label += " — Marié(e) à " + partner_name
	var parent_names: Array = resident.get("parents", [])
	if not parent_names.is_empty():
		label += " | parents : " + str(parent_names)
	tree_item.set_text(0, label)
	if not bool(resident.get("is_deceased", false)):
		tree_item.set_metadata(0, resident_id)
		tree_item.set_tooltip_text(0, "Sélectionner pour ouvrir la fiche de cet habitant")
	else:
		tree_item.set_selectable(0, false)
		tree_item.set_tooltip_text(0, "Ancêtre conservé dans la chronique familiale")
	var child_ids: Array = resident.get("child_ids", [])
	child_ids.sort()
	for child_id_value in child_ids:
		var child_id := int(child_id_value)
		if family_member_ids.has(child_id):
			_add_family_tree_branch(tree_item, child_id, members_by_id, family_member_ids, visited)


func _on_family_tree_item_selected() -> void:
	var selected_item := family_tree.get_selected()
	if selected_item == null:
		return
	var resident_id := int(selected_item.get_metadata(0))
	for index in range(visible_resident_rows.size()):
		if int(visible_resident_rows[index].get("id", -1)) == resident_id:
			selected_resident_name = str(visible_resident_rows[index].get("name", ""))
			population_list.select(index)
			_render_resident_profile(index)
			return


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


func _load_settings() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		var saved_layout := str(config.get_value("interface", "control_layout", LAYOUT_RIGHT))
		if saved_layout in [LAYOUT_LEFT, LAYOUT_RIGHT, LAYOUT_BOTTOM]:
			control_layout = saved_layout


func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("interface", "control_layout", control_layout)
	config.save(SETTINGS_PATH)


func _layout_to_index(layout: String) -> int:
	match layout:
		LAYOUT_LEFT:
			return 0
		LAYOUT_BOTTOM:
			return 2
	return 1


func _on_layout_selected(index: int) -> void:
	match index:
		0:
			control_layout = LAYOUT_LEFT
		1:
			control_layout = LAYOUT_RIGHT
		2:
			control_layout = LAYOUT_BOTTOM
	_apply_control_layout()
	_save_settings()


func _apply_control_layout() -> void:
	if controls_panel == null:
		return
	controls_panel.anchor_left = 0.0
	controls_panel.anchor_right = 0.0
	controls_panel.anchor_top = 0.0
	controls_panel.anchor_bottom = 0.0
	if control_layout == LAYOUT_LEFT:
		controls_panel.offset_left = 12.0
		controls_panel.offset_top = 128.0
		controls_panel.offset_right = 144.0
		controls_panel.offset_bottom = 500.0
	elif control_layout == LAYOUT_RIGHT:
		controls_panel.anchor_left = 1.0
		controls_panel.anchor_right = 1.0
		controls_panel.offset_left = -144.0
		controls_panel.offset_top = 128.0
		controls_panel.offset_right = -12.0
		controls_panel.offset_bottom = 500.0
	else:
		controls_panel.anchor_left = 0.5
		controls_panel.anchor_right = 0.5
		controls_panel.anchor_top = 1.0
		controls_panel.anchor_bottom = 1.0
		controls_panel.offset_left = -80.0
		controls_panel.offset_top = -390.0
		controls_panel.offset_right = 80.0
		controls_panel.offset_bottom = -10.0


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
