extends Control

## Deutscher Gegenstands- & Inventareditor (Stufe 4).
## Ermöglicht das vollständige Konfigurieren von Gegenständen, Verbrauchsregeln,
## Verlieren/Wiederfinden, Licht-/Ladungseigenschaften und Kombinationen ohne Code.

@onready var item_list_box: VBoxContainer = %ItemListBox
@onready var add_item_btn: Button = %AddItemButton
@onready var del_item_btn: Button = %DelItemButton
@onready var combo_list_box: VBoxContainer = %ComboListBox
@onready var props_scroll: ScrollContainer = %PropsScroll
@onready var empty_label: Label = %EmptyLabel

@onready var name_input: LineEdit = %NameInput
@onready var desc_input: TextEdit = %DescInput
@onready var icon_preview: TextureRect = %IconPreview
@onready var icon_path_label: Label = %IconPathLabel
@onready var pick_icon_btn: Button = %PickIconButton
@onready var scene_img_label: Label = %SceneImgLabel
@onready var pick_scene_img_btn: Button = %PickSceneImgButton

@onready var state_option: OptionButton = %StateOption
@onready var room_option: OptionButton = %RoomOption
@onready var pos_x_spin: SpinBox = %PosXSpin
@onready var pos_y_spin: SpinBox = %PosYSpin
@onready var hidden_check: CheckBox = %HiddenCheck
@onready var reveal_flag_input: LineEdit = %RevealFlagInput
@onready var reveal_light_spin: SpinBox = %RevealLightSpin

@onready var reusable_check: CheckBox = %ReusableCheck
@onready var consume_check: CheckBox = %ConsumeCheck
@onready var keep_check: CheckBox = %KeepCheck
@onready var can_combine_check: CheckBox = %CanCombineCheck
@onready var can_give_check: CheckBox = %CanGiveCheck
@onready var can_lose_check: CheckBox = %CanLoseCheck
@onready var recoverable_check: CheckBox = %RecoverableCheck

@onready var emits_light_check: CheckBox = %EmitsLightCheck
@onready var light_strength_spin: SpinBox = %LightStrengthSpin
@onready var emits_heat_check: CheckBox = %EmitsHeatCheck
@onready var limited_charge_check: CheckBox = %LimitedChargeCheck
@onready var charge_spin: SpinBox = %ChargeSpin
@onready var max_charge_spin: SpinBox = %MaxChargeSpin
@onready var rechargeable_check: CheckBox = %RechargeableCheck
@onready var recharge_cond_input: LineEdit = %RechargeCondInput
@onready var active_default_check: CheckBox = %ActiveDefaultCheck

@onready var combo_a_option: OptionButton = %ComboAOption
@onready var combo_b_option: OptionButton = %ComboBOption
@onready var combo_res_option: OptionButton = %ComboResOption
@onready var combo_consume_a: CheckBox = %ComboConsumeA
@onready var combo_consume_b: CheckBox = %ComboConsumeB
@onready var combo_text_input: LineEdit = %ComboTextInput
@onready var add_combo_btn: Button = %AddComboButton

@onready var save_btn: Button = %SaveItemsButton
@onready var feedback_label: Label = %FeedbackLabel
@onready var image_dialog: FileDialog = %ImageDialog

var _selected_item_id: String = ""
var _room_ids: Array[String] = []
var _item_ids_for_combo: Array[String] = []
var _image_intent: String = "icon"
var _updating_ui: bool = false


func _ready() -> void:
	AppTheme.style_primary_button(save_btn)
	_populate_static_options()

	add_item_btn.pressed.connect(_on_add_item)
	del_item_btn.pressed.connect(_on_delete_item)
	save_btn.pressed.connect(func() -> void: ProjectManager.save_current_project())
	pick_icon_btn.pressed.connect(func() -> void: _open_image_dialog("icon"))
	pick_scene_img_btn.pressed.connect(func() -> void: _open_image_dialog("scene_image"))
	image_dialog.file_selected.connect(_on_image_selected)
	add_combo_btn.pressed.connect(_on_add_combination)

	_connect_property_signals()
	refresh_from_project()


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	_refresh_room_dropdown()
	var items := ItemDocument.get_items(ProjectManager.current_bundle)
	if not items.is_empty() and ItemDocument.find_item(ProjectManager.current_bundle, _selected_item_id).is_empty():
		_selected_item_id = str(items[0]["id"])
	elif items.is_empty():
		_selected_item_id = ""

	_rebuild_item_list()
	_refresh_combo_dropdowns()
	_rebuild_combo_list()
	_load_selected_item()


func _populate_static_options() -> void:
	state_option.clear()
	for st in ItemDocument.INITIAL_STATES:
		state_option.add_item(str(st["label"]))


func _refresh_room_dropdown() -> void:
	room_option.clear()
	_room_ids.clear()
	room_option.add_item("(Kein Raum ausgewählt)")
	_room_ids.append("")
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	for rid in rooms.keys():
		room_option.add_item(str(rooms[rid].get("name", rid)))
		_room_ids.append(str(rid))


func _refresh_combo_dropdowns() -> void:
	combo_a_option.clear()
	combo_b_option.clear()
	combo_res_option.clear()
	_item_ids_for_combo.clear()
	for item in ItemDocument.get_items(ProjectManager.current_bundle):
		var label := str(item.get("name", item.get("id", "")))
		combo_a_option.add_item(label)
		combo_b_option.add_item(label)
		combo_res_option.add_item(label)
		_item_ids_for_combo.append(str(item["id"]))


func _rebuild_item_list() -> void:
	for c in item_list_box.get_children():
		c.queue_free()
	var items := ItemDocument.get_items(ProjectManager.current_bundle)
	for item in items:
		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = (str(item["id"]) == _selected_item_id)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var badge := "Licht" if bool(item.get("properties", {}).get("emits_light", false)) else ("Verbrauch" if bool(item.get("consume_on_use", false)) else "Standard")
		btn.text = "%s  [%s]" % [str(item.get("name", "Gegenstand")), badge]
		var iid := str(item["id"])
		btn.pressed.connect(func() -> void:
			_selected_item_id = iid
			_rebuild_item_list()
			_load_selected_item()
		)
		item_list_box.add_child(btn)
	del_item_btn.disabled = _selected_item_id.is_empty()


func _rebuild_combo_list() -> void:
	for c in combo_list_box.get_children():
		c.queue_free()
	var combos := ItemDocument.get_combinations(ProjectManager.current_bundle)
	if combos.is_empty():
		var lbl := Label.new()
		lbl.text = "Noch keine Kombinationen angelegt."
		lbl.add_theme_color_override("font_color", AppTheme.COLOR_MUTED)
		lbl.add_theme_font_size_override("font_size", 12)
		combo_list_box.add_child(lbl)
		return

	for combo in combos:
		var row := HBoxContainer.new()
		var na := str(ItemDocument.find_item(ProjectManager.current_bundle, str(combo.get("item_a_id", ""))).get("name", "?"))
		var nb := str(ItemDocument.find_item(ProjectManager.current_bundle, str(combo.get("item_b_id", ""))).get("name", "?"))
		var nr := str(ItemDocument.find_item(ProjectManager.current_bundle, str(combo.get("result_item_id", ""))).get("name", "?"))
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s + %s → %s" % [na, nb, nr]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lbl)

		var del_b := Button.new()
		del_b.text = "✕"
		var cid := str(combo["id"])
		del_b.pressed.connect(func() -> void:
			ItemDocument.remove_combination(ProjectManager.current_bundle, cid)
			ProjectManager.mark_dirty()
			_rebuild_combo_list()
		)
		row.add_child(del_b)
		combo_list_box.add_child(row)


func _load_selected_item() -> void:
	var item := ItemDocument.find_item(ProjectManager.current_bundle, _selected_item_id)
	var has_item := not item.is_empty()
	props_scroll.visible = has_item
	empty_label.visible = not has_item
	if not has_item:
		return

	ItemDocument.ensure_item_defaults(item)
	_updating_ui = true

	name_input.text = str(item["name"])
	desc_input.text = str(item["description"])
	var icon_rel := str(item["icon"])
	icon_path_label.text = icon_rel if not icon_rel.is_empty() else "(kein Symbol gewählt)"
	_update_icon_preview(icon_rel)
	var scene_rel := str(item["scene_image"])
	scene_img_label.text = scene_rel if not scene_rel.is_empty() else "(kein Raumbild gewählt)"

	var init_st := str(item["initial_state"])
	for i in range(ItemDocument.INITIAL_STATES.size()):
		if str(ItemDocument.INITIAL_STATES[i]["id"]) == init_st:
			state_option.select(i)
			break

	var loc: Dictionary = item["initial_location"]
	var rid := str(loc.get("room_id", ""))
	var r_idx := _room_ids.find(rid)
	room_option.select(r_idx if r_idx >= 0 else 0)
	var pos: Array = loc.get("position", [360, 500])
	pos_x_spin.value = float(pos[0]) if pos.size() >= 2 else 360.0
	pos_y_spin.value = float(pos[1]) if pos.size() >= 2 else 500.0

	hidden_check.button_pressed = bool(item["hidden_by_default"])
	var req: Dictionary = item["reveal_requirements"]
	reveal_flag_input.text = str(req.get("required_flag", ""))
	reveal_light_spin.value = float(req.get("min_light_level", 0))

	reusable_check.button_pressed = bool(item["reusable"])
	consume_check.button_pressed = bool(item["consume_on_use"])
	keep_check.button_pressed = bool(item["keep_in_inventory"])
	can_combine_check.button_pressed = bool(item["can_combine"])
	can_give_check.button_pressed = bool(item["can_give_to_npc"])
	can_lose_check.button_pressed = bool(item["can_be_lost"])
	recoverable_check.button_pressed = bool(item["recoverable_after_loss"])

	var props: Dictionary = item["properties"]
	emits_light_check.button_pressed = bool(props["emits_light"])
	light_strength_spin.value = float(props["light_strength"])
	emits_heat_check.button_pressed = bool(props["emits_heat"])
	limited_charge_check.button_pressed = bool(props["has_limited_charge"])
	charge_spin.value = float(props["charge"])
	max_charge_spin.value = float(props["max_charge"])
	rechargeable_check.button_pressed = bool(props["rechargeable"])
	recharge_cond_input.text = str(props["recharge_condition"])
	active_default_check.button_pressed = bool(props["active_by_default"])

	_updating_ui = false


func _update_icon_preview(rel_path: String) -> void:
	if rel_path.is_empty() or not ProjectManager.is_project_open:
		icon_preview.texture = null
		return
	var loaded := ImageAssetLoader.load_texture_any(ProjectManager.get_project_dir().path_join(rel_path))
	icon_preview.texture = loaded["texture"] if loaded["ok"] else null


func _connect_property_signals() -> void:
	var apply := func(_unused: Variant = null) -> void: _apply_item_props()
	name_input.text_changed.connect(apply)
	desc_input.text_changed.connect(func() -> void: _apply_item_props())
	state_option.item_selected.connect(apply)
	room_option.item_selected.connect(apply)
	pos_x_spin.value_changed.connect(apply)
	pos_y_spin.value_changed.connect(apply)
	hidden_check.toggled.connect(apply)
	reveal_flag_input.text_changed.connect(apply)
	reveal_light_spin.value_changed.connect(apply)
	reusable_check.toggled.connect(apply)
	consume_check.toggled.connect(apply)
	keep_check.toggled.connect(apply)
	can_combine_check.toggled.connect(apply)
	can_give_check.toggled.connect(apply)
	can_lose_check.toggled.connect(apply)
	recoverable_check.toggled.connect(apply)
	emits_light_check.toggled.connect(apply)
	light_strength_spin.value_changed.connect(apply)
	emits_heat_check.toggled.connect(apply)
	limited_charge_check.toggled.connect(apply)
	charge_spin.value_changed.connect(apply)
	max_charge_spin.value_changed.connect(apply)
	rechargeable_check.toggled.connect(apply)
	recharge_cond_input.text_changed.connect(apply)
	active_default_check.toggled.connect(apply)


func _apply_item_props() -> void:
	if _updating_ui or _selected_item_id.is_empty():
		return
	var item := ItemDocument.find_item(ProjectManager.current_bundle, _selected_item_id)
	if item.is_empty():
		return

	var clean := name_input.text.strip_edges()
	if not clean.is_empty():
		item["name"] = clean
	item["description"] = desc_input.text
	item["initial_state"] = str(ItemDocument.INITIAL_STATES[clampi(state_option.selected, 0, ItemDocument.INITIAL_STATES.size() - 1)]["id"])
	var chosen_room := _room_ids[clampi(room_option.selected, 0, _room_ids.size() - 1)] if not _room_ids.is_empty() else ""
	item["initial_location"]["room_id"] = chosen_room
	item["initial_location"]["position"] = [roundf(pos_x_spin.value), roundf(pos_y_spin.value)]

	item["hidden_by_default"] = hidden_check.button_pressed
	item["reveal_requirements"]["required_flag"] = reveal_flag_input.text.strip_edges()
	item["reveal_requirements"]["min_light_level"] = int(reveal_light_spin.value)

	item["reusable"] = reusable_check.button_pressed
	item["consume_on_use"] = consume_check.button_pressed
	item["keep_in_inventory"] = keep_check.button_pressed
	item["can_combine"] = can_combine_check.button_pressed
	item["can_give_to_npc"] = can_give_check.button_pressed
	item["can_be_lost"] = can_lose_check.button_pressed
	item["recoverable_after_loss"] = recoverable_check.button_pressed

	var props: Dictionary = item["properties"]
	props["emits_light"] = emits_light_check.button_pressed
	props["light_strength"] = int(light_strength_spin.value)
	props["emits_heat"] = emits_heat_check.button_pressed
	props["has_limited_charge"] = limited_charge_check.button_pressed
	props["charge"] = int(charge_spin.value)
	props["max_charge"] = int(max_charge_spin.value)
	props["rechargeable"] = rechargeable_check.button_pressed
	props["recharge_condition"] = recharge_cond_input.text.strip_edges()
	props["active_by_default"] = active_default_check.button_pressed

	ProjectManager.mark_dirty()
	_rebuild_item_list()
	_refresh_combo_dropdowns()


func _on_add_item() -> void:
	if not ProjectManager.is_project_open:
		return
	var created := ItemDocument.create_item_in_bundle(ProjectManager.current_bundle, "")
	_selected_item_id = str(created["id"])
	ProjectManager.mark_dirty()
	refresh_from_project()
	_set_feedback("Neuer Gegenstand „%s“ angelegt." % created["name"])


func _on_delete_item() -> void:
	if ItemDocument.delete_item_from_bundle(ProjectManager.current_bundle, _selected_item_id):
		_selected_item_id = ""
		ProjectManager.mark_dirty()
		refresh_from_project()
		_set_feedback("Gegenstand entfernt.")


func _open_image_dialog(intent: String) -> void:
	_image_intent = intent
	var sub := "assets/ui" if intent == "icon" else "assets/objects"
	var folder := ProjectManager.get_project_dir().path_join(sub)
	if DirAccess.dir_exists_absolute(folder):
		image_dialog.current_dir = folder
	image_dialog.popup_centered(Vector2i(760, 520))


func _on_image_selected(file_path: String) -> void:
	var item := ItemDocument.find_item(ProjectManager.current_bundle, _selected_item_id)
	if item.is_empty():
		return
	var proj_dir := ProjectManager.get_project_dir()
	var rel := ""
	if file_path.begins_with(proj_dir):
		rel = file_path.substr(proj_dir.length()).trim_prefix("/")
	else:
		var sub := "assets/ui" if _image_intent == "icon" else "assets/objects"
		var imp := ImageAssetLoader.import_into_project(file_path, proj_dir, sub)
		if not imp["ok"]:
			_set_feedback(imp["error"], true)
			return
		rel = str(imp["relative_path"])

	item[_image_intent] = rel
	ProjectManager.mark_dirty()
	_load_selected_item()
	_set_feedback("Grafik zugewiesen: %s" % rel)


func _on_add_combination() -> void:
	if _item_ids_for_combo.size() < 2:
		_set_feedback("Lege zuerst mindestens 2 Gegenstände an, um sie zu kombinieren.", true)
		return
	var id_a := _item_ids_for_combo[clampi(combo_a_option.selected, 0, _item_ids_for_combo.size() - 1)]
	var id_b := _item_ids_for_combo[clampi(combo_b_option.selected, 0, _item_ids_for_combo.size() - 1)]
	var id_r := _item_ids_for_combo[clampi(combo_res_option.selected, 0, _item_ids_for_combo.size() - 1)]
	if id_a == id_b:
		_set_feedback("Bitte zwei unterschiedliche Gegenstände für die Kombination wählen.", true)
		return
	var msg := combo_text_input.text.strip_edges()
	if msg.is_empty():
		msg = "Die Gegenstände wurden kombiniert!"
	ItemDocument.add_combination(ProjectManager.current_bundle, id_a, id_b, id_r, combo_consume_a.button_pressed, combo_consume_b.button_pressed, msg)
	ProjectManager.mark_dirty()
	_rebuild_combo_list()
	_set_feedback("Neue Gegenstands-Kombination gespeichert.")


func _set_feedback(msg: String, is_error: bool = false) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_SUCCESS)
