extends Control

## Deutscher Wenn-Dann-Ereignis- & Bedingungseditor (Stufe 5).
## Ermöglicht komplette Spiellogik per Klick (UND/ODER) ohne eine einzige Zeile Code.

@onready var rule_list_box: VBoxContainer = %RuleListBox
@onready var add_rule_btn: Button = %AddRuleButton
@onready var up_rule_btn: Button = %UpRuleButton
@onready var down_rule_btn: Button = %DownRuleButton
@onready var del_rule_btn: Button = %DelRuleButton
@onready var editor_scroll: ScrollContainer = %EditorScroll
@onready var empty_label: Label = %EmptyLabel

@onready var rule_name_input: LineEdit = %RuleNameInput
@onready var trigger_option: OptionButton = %TriggerOption
@onready var room_option: OptionButton = %RoomOption
@onready var target_id_input: LineEdit = %TargetIdInput
@onready var with_item_option: OptionButton = %WithItemOption
@onready var stop_match_check: CheckBox = %StopMatchCheck

@onready var logic_mode_option: OptionButton = %LogicModeOption
@onready var cond_list_box: VBoxContainer = %CondListBox
@onready var new_cond_type: OptionButton = %NewCondType
@onready var new_cond_subject: LineEdit = %NewCondSubject
@onready var new_cond_op: OptionButton = %NewCondOp
@onready var new_cond_value: LineEdit = %NewCondValue
@onready var add_cond_btn: Button = %AddCondButton

@onready var act_list_box: VBoxContainer = %ActListBox
@onready var new_act_type: OptionButton = %NewActType
@onready var new_act_target: LineEdit = %NewActTarget
@onready var new_act_value: LineEdit = %NewActValue
@onready var add_act_btn: Button = %AddActButton

@onready var save_btn: Button = %SaveEventsButton
@onready var feedback_label: Label = %FeedbackLabel

var _selected_rule_idx: int = -1
var _room_ids: Array[String] = []
var _item_ids: Array[String] = []
var _updating_ui: bool = false


func _ready() -> void:
	AppTheme.style_primary_button(save_btn)
	_populate_static_options()

	add_rule_btn.pressed.connect(_on_add_rule)
	up_rule_btn.pressed.connect(func() -> void: _move_rule(-1))
	down_rule_btn.pressed.connect(func() -> void: _move_rule(1))
	del_rule_btn.pressed.connect(_on_delete_rule)
	add_cond_btn.pressed.connect(_on_add_condition)
	add_act_btn.pressed.connect(_on_add_action)
	save_btn.pressed.connect(func() -> void: ProjectManager.save_current_project())

	var apply_rule := func(_unused: Variant = null) -> void: _apply_rule_meta()
	rule_name_input.text_changed.connect(apply_rule)
	trigger_option.item_selected.connect(apply_rule)
	room_option.item_selected.connect(apply_rule)
	target_id_input.text_changed.connect(apply_rule)
	with_item_option.item_selected.connect(apply_rule)
	stop_match_check.toggled.connect(apply_rule)
	logic_mode_option.item_selected.connect(apply_rule)
	new_act_type.item_selected.connect(func(_i: int) -> void: _update_action_placeholders())

	_update_action_placeholders()
	refresh_from_project()


func _update_action_placeholders() -> void:
	var atype := str(EventDocument.ACTION_TYPES[clampi(new_act_type.selected, 0, EventDocument.ACTION_TYPES.size() - 1)]["id"])
	match atype:
		"set_room_background":
			new_act_target.placeholder_text = "Varianten-Name (z. B. 5b oder offen)"
			new_act_value.placeholder_text = "(leer lassen)"
		"play_background_sequence":
			new_act_target.placeholder_text = "Verzögerung Sek. (z. B. 0.4, optional)"
			new_act_value.placeholder_text = "Varianten-Folge (z. B. 4b, 4c oder halb:0.4, offen:0.5)"
		"animate_object_states":
			new_act_target.placeholder_text = "Objekt-ID im Raum (z. B. obj_schrank)"
			new_act_value.placeholder_text = "Zustandsfolge (z. B. 1, 2 oder 1:0.3, 2:0.4)"
		_:
			new_act_target.placeholder_text = "Ziel-ID (Dialog, Objekt, Flag, Raum)"
			new_act_value.placeholder_text = "Wert (z. B. true, 1)"


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	_refresh_dynamic_dropdowns()
	var rules := EventDocument.get_rules(ProjectManager.current_bundle)
	if rules.is_empty():
		_selected_rule_idx = -1
	else:
		_selected_rule_idx = clampi(_selected_rule_idx if _selected_rule_idx >= 0 else 0, 0, rules.size() - 1)
	_rebuild_rule_list()
	_load_selected_rule()


func _populate_static_options() -> void:
	trigger_option.clear()
	for t in EventDocument.TRIGGER_ACTIONS:
		trigger_option.add_item(str(t["label"]))

	logic_mode_option.clear()
	for l in EventDocument.LOGIC_MODES:
		logic_mode_option.add_item(str(l["label"]))

	new_cond_type.clear()
	for c in EventDocument.CONDITION_TYPES:
		new_cond_type.add_item(str(c["label"]))

	new_cond_op.clear()
	for o in EventDocument.OPERATORS:
		new_cond_op.add_item(str(o["label"]))

	new_act_type.clear()
	for a in EventDocument.ACTION_TYPES:
		new_act_type.add_item(str(a["label"]))


func _refresh_dynamic_dropdowns() -> void:
	room_option.clear()
	_room_ids.clear()
	room_option.add_item("(In jedem Raum gültig)")
	_room_ids.append("")
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	for rid in rooms.keys():
		room_option.add_item(str(rooms[rid].get("name", rid)))
		_room_ids.append(str(rid))

	with_item_option.clear()
	_item_ids.clear()
	with_item_option.add_item("(Kein Inventargegenstand)")
	_item_ids.append("")
	for item in ItemDocument.get_items(ProjectManager.current_bundle):
		with_item_option.add_item(str(item.get("name", item["id"])))
		_item_ids.append(str(item["id"]))


func _get_selected_rule() -> Dictionary:
	var rules := EventDocument.get_rules(ProjectManager.current_bundle)
	if _selected_rule_idx < 0 or _selected_rule_idx >= rules.size():
		return {}
	return rules[_selected_rule_idx]


func _rebuild_rule_list() -> void:
	for c in rule_list_box.get_children():
		c.queue_free()
	var rules := EventDocument.get_rules(ProjectManager.current_bundle)
	for i in range(rules.size()):
		var r: Dictionary = rules[i]
		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = (i == _selected_rule_idx)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%d. %s [%s]" % [i + 1, str(r.get("name", "Regel")), str(r.get("trigger", "look"))]
		var idx := i
		btn.pressed.connect(func() -> void:
			_selected_rule_idx = idx
			_rebuild_rule_list()
			_load_selected_rule()
		)
		rule_list_box.add_child(btn)
	up_rule_btn.disabled = _selected_rule_idx <= 0
	down_rule_btn.disabled = _selected_rule_idx < 0 or _selected_rule_idx >= rules.size() - 1
	del_rule_btn.disabled = _selected_rule_idx < 0


func _load_selected_rule() -> void:
	var rule := _get_selected_rule()
	var has_rule := not rule.is_empty()
	editor_scroll.visible = has_rule
	empty_label.visible = not has_rule
	if not has_rule:
		return

	_updating_ui = true
	rule_name_input.text = str(rule["name"])
	_select_by_id(trigger_option, EventDocument.TRIGGER_ACTIONS, str(rule["trigger"]))
	var r_idx := _room_ids.find(str(rule["room_id"]))
	room_option.select(r_idx if r_idx >= 0 else 0)
	target_id_input.text = str(rule["target_id"])
	var i_idx := _item_ids.find(str(rule["with_item_id"]))
	with_item_option.select(i_idx if i_idx >= 0 else 0)
	stop_match_check.button_pressed = bool(rule.get("stop_after_match", true))
	_select_by_id(logic_mode_option, EventDocument.LOGIC_MODES, str(rule.get("logic_mode", "AND")))
	_updating_ui = false

	_rebuild_condition_list(rule)
	_rebuild_action_list(rule)


func _rebuild_condition_list(rule: Dictionary) -> void:
	for c in cond_list_box.get_children():
		c.queue_free()
	var conds: Array = rule.get("conditions", [])
	if conds.is_empty():
		var lbl := Label.new()
		lbl.text = "Keine Bedingungen – Regel wird bei diesem Auslöser immer ausgeführt."
		lbl.add_theme_color_override("font_color", AppTheme.COLOR_MUTED)
		cond_list_box.add_child(lbl)
		return
	for i in range(conds.size()):
		var cond: Dictionary = conds[i]
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "WENN %s („%s“) %s %s" % [
			str(cond.get("type", "")),
			str(cond.get("subject", "")),
			str(cond.get("operator", "==")),
			str(cond.get("value", "")),
		]
		row.add_child(lbl)
		var del_b := Button.new()
		del_b.text = "✕"
		var idx := i
		del_b.pressed.connect(func() -> void:
			conds.remove_at(idx)
			ProjectManager.mark_dirty()
			_rebuild_condition_list(rule)
		)
		row.add_child(del_b)
		cond_list_box.add_child(row)


func _rebuild_action_list(rule: Dictionary) -> void:
	for c in act_list_box.get_children():
		c.queue_free()
	var acts: Array = rule.get("actions", [])
	if acts.is_empty():
		var lbl := Label.new()
		lbl.text = "Noch keine DANN-Aktionen hinzugefügt."
		lbl.add_theme_color_override("font_color", AppTheme.COLOR_MUTED)
		act_list_box.add_child(lbl)
		return
	for i in range(acts.size()):
		var act: Dictionary = acts[i]
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "DANN %s → Ziel: „%s“  Wert: %s" % [
			str(act.get("type", "")),
			str(act.get("target", "")),
			str(act.get("value", "")),
		]
		row.add_child(lbl)
		var del_b := Button.new()
		del_b.text = "✕"
		var idx := i
		del_b.pressed.connect(func() -> void:
			acts.remove_at(idx)
			ProjectManager.mark_dirty()
			_rebuild_action_list(rule)
		)
		row.add_child(del_b)
		act_list_box.add_child(row)


func _apply_rule_meta() -> void:
	if _updating_ui:
		return
	var rule := _get_selected_rule()
	if rule.is_empty():
		return
	var nm := rule_name_input.text.strip_edges()
	if not nm.is_empty():
		rule["name"] = nm
	rule["trigger"] = str(EventDocument.TRIGGER_ACTIONS[clampi(trigger_option.selected, 0, EventDocument.TRIGGER_ACTIONS.size() - 1)]["id"])
	rule["room_id"] = _room_ids[clampi(room_option.selected, 0, _room_ids.size() - 1)]
	rule["target_id"] = target_id_input.text.strip_edges()
	rule["with_item_id"] = _item_ids[clampi(with_item_option.selected, 0, _item_ids.size() - 1)]
	rule["stop_after_match"] = stop_match_check.button_pressed
	rule["logic_mode"] = str(EventDocument.LOGIC_MODES[clampi(logic_mode_option.selected, 0, EventDocument.LOGIC_MODES.size() - 1)]["id"])
	ProjectManager.mark_dirty()
	_rebuild_rule_list()


func _on_add_rule() -> void:
	if not ProjectManager.is_project_open:
		return
	EventDocument.create_rule_in_bundle(ProjectManager.current_bundle, "Neue Wenn-Dann-Regel")
	_selected_rule_idx = EventDocument.get_rules(ProjectManager.current_bundle).size() - 1
	ProjectManager.mark_dirty()
	refresh_from_project()
	_set_feedback("Neue Regel angelegt.")


func _move_rule(delta: int) -> void:
	if EventDocument.move_rule(ProjectManager.current_bundle, _selected_rule_idx, delta):
		_selected_rule_idx += delta
		ProjectManager.mark_dirty()
		_rebuild_rule_list()


func _on_delete_rule() -> void:
	var rule := _get_selected_rule()
	if not rule.is_empty() and EventDocument.delete_rule_from_bundle(ProjectManager.current_bundle, str(rule["id"])):
		_selected_rule_idx = maxi(0, _selected_rule_idx - 1)
		ProjectManager.mark_dirty()
		refresh_from_project()
		_set_feedback("Regel gelöscht.")


func _on_add_condition() -> void:
	var rule := _get_selected_rule()
	if rule.is_empty():
		return
	var ctype := str(EventDocument.CONDITION_TYPES[clampi(new_cond_type.selected, 0, EventDocument.CONDITION_TYPES.size() - 1)]["id"])
	var op := str(EventDocument.OPERATORS[clampi(new_cond_op.selected, 0, EventDocument.OPERATORS.size() - 1)]["id"])
	var subj := new_cond_subject.text.strip_edges()
	var val_str := new_cond_value.text.strip_edges()
	var parsed_val: Variant = val_str
	if val_str.to_lower() in ["true", "ja", "wahr"]:
		parsed_val = true
	elif val_str.to_lower() in ["false", "nein", "falsch"]:
		parsed_val = false
	elif val_str.is_valid_int():
		parsed_val = int(val_str)

	rule["conditions"].append(EventDocument.make_condition(ctype, subj, parsed_val, op))
	new_cond_subject.text = ""
	new_cond_value.text = ""
	ProjectManager.mark_dirty()
	_rebuild_condition_list(rule)
	_set_feedback("Bedingung hinzugefügt.")


func _on_add_action() -> void:
	var rule := _get_selected_rule()
	if rule.is_empty():
		return
	var atype := str(EventDocument.ACTION_TYPES[clampi(new_act_type.selected, 0, EventDocument.ACTION_TYPES.size() - 1)]["id"])
	var target := new_act_target.text.strip_edges()
	var val_str := new_act_value.text.strip_edges()
	var parsed_val: Variant = val_str
	if val_str.to_lower() in ["true", "ja", "wahr"]:
		parsed_val = true
	elif val_str.to_lower() in ["false", "nein", "falsch"]:
		parsed_val = false
	elif val_str.is_valid_int():
		parsed_val = int(val_str)

	rule["actions"].append(EventDocument.make_action(atype, target, parsed_val))
	new_act_target.text = ""
	new_act_value.text = ""
	ProjectManager.mark_dirty()
	_rebuild_action_list(rule)
	_set_feedback("Aktion hinzugefügt.")


func _select_by_id(opt: OptionButton, list: Array, target_id: String) -> void:
	for i in range(list.size()):
		if str(list[i]["id"]) == target_id:
			opt.select(i)
			return
	if list.size() > 0:
		opt.select(0)


func _set_feedback(msg: String, is_error: bool = false) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_SUCCESS)
