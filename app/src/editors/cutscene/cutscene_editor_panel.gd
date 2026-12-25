extends Control

## Deutscher Zwischensequenzeditor (Stufe 7) – einfache Schritt-Zeitleiste ohne Videoschnitt-Ballast.

@onready var cutscene_list_box: VBoxContainer = %CutsceneListBox
@onready var add_cut_btn: Button = %AddCutButton
@onready var preset_lost_key_btn: Button = %PresetLostKeyButton
@onready var del_cut_btn: Button = %DelCutButton
@onready var editor_scroll: ScrollContainer = %EditorScroll
@onready var empty_label: Label = %EmptyLabel

@onready var cut_name_input: LineEdit = %CutNameInput
@onready var trigger_option: OptionButton = %TriggerOption
@onready var trigger_target_input: LineEdit = %TriggerTargetInput
@onready var music_input: LineEdit = %MusicInput
@onready var play_once_check: CheckBox = %PlayOnceCheck

@onready var step_list_box: VBoxContainer = %StepListBox
@onready var new_step_type: OptionButton = %NewStepType
@onready var new_step_target: LineEdit = %NewStepTarget
@onready var new_step_value: LineEdit = %NewStepValue
@onready var new_step_x: SpinBox = %NewStepX
@onready var new_step_y: SpinBox = %NewStepY
@onready var new_step_dur: SpinBox = %NewStepDur
@onready var add_step_btn: Button = %AddStepButton

@onready var save_btn: Button = %SaveCutscenesButton
@onready var feedback_label: Label = %FeedbackLabel

var _selected_cut_id: String = ""
var _updating_ui: bool = false


func _ready() -> void:
	AppTheme.style_primary_button(save_btn)
	_populate_static_options()

	add_cut_btn.pressed.connect(func() -> void: _create_cutscene(false))
	preset_lost_key_btn.pressed.connect(func() -> void: _create_cutscene(true))
	del_cut_btn.pressed.connect(_on_delete_cutscene)
	add_step_btn.pressed.connect(_on_add_step)
	save_btn.pressed.connect(func() -> void: ProjectManager.save_current_project())

	var apply := func(_unused: Variant = null) -> void: _apply_meta()
	cut_name_input.text_changed.connect(apply)
	trigger_option.item_selected.connect(apply)
	trigger_target_input.text_changed.connect(apply)
	music_input.text_changed.connect(apply)
	play_once_check.toggled.connect(apply)

	refresh_from_project()


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	var list := CutsceneDocument.get_cutscenes(ProjectManager.current_bundle)
	if not list.is_empty() and CutsceneDocument.find_cutscene(ProjectManager.current_bundle, _selected_cut_id).is_empty():
		_selected_cut_id = str(list[0]["id"])
	elif list.is_empty():
		_selected_cut_id = ""
	_rebuild_cutscene_list()
	_load_selected_cutscene()


func _populate_static_options() -> void:
	trigger_option.clear()
	for t in CutsceneDocument.TRIGGER_TYPES:
		trigger_option.add_item(str(t["label"]))

	new_step_type.clear()
	for s in CutsceneDocument.STEP_TYPES:
		new_step_type.add_item(str(s["label"]))


func _rebuild_cutscene_list() -> void:
	for c in cutscene_list_box.get_children():
		c.queue_free()
	for cut in CutsceneDocument.get_cutscenes(ProjectManager.current_bundle):
		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = (str(cut["id"]) == _selected_cut_id)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s (%d Schritte)" % [str(cut["name"]), cut.get("steps", []).size()]
		var cid := str(cut["id"])
		btn.pressed.connect(func() -> void:
			_selected_cut_id = cid
			_rebuild_cutscene_list()
			_load_selected_cutscene()
		)
		cutscene_list_box.add_child(btn)
	del_cut_btn.disabled = _selected_cut_id.is_empty()


func _load_selected_cutscene() -> void:
	var cut := CutsceneDocument.find_cutscene(ProjectManager.current_bundle, _selected_cut_id)
	var has_c := not cut.is_empty()
	editor_scroll.visible = has_c
	empty_label.visible = not has_c
	if not has_c:
		return

	CutsceneDocument.ensure_cutscene_defaults(cut)
	_updating_ui = true
	cut_name_input.text = str(cut["name"])
	var trig := str(cut["trigger"])
	for i in range(CutsceneDocument.TRIGGER_TYPES.size()):
		if str(CutsceneDocument.TRIGGER_TYPES[i]["id"]) == trig:
			trigger_option.select(i)
			break
	trigger_target_input.text = str(cut.get("trigger_target", ""))
	music_input.text = str(cut.get("music_id", ""))
	play_once_check.button_pressed = bool(cut.get("play_once", true))
	_updating_ui = false

	_rebuild_timeline(cut)


func _rebuild_timeline(cut: Dictionary) -> void:
	for c in step_list_box.get_children():
		c.queue_free()
	var steps: Array = cut.get("steps", [])
	if steps.is_empty():
		var lbl := Label.new()
		lbl.text = "Noch keine Handlungsschritte – füge unten Schritte zur Zeitleiste hinzu."
		lbl.add_theme_color_override("font_color", AppTheme.COLOR_MUTED)
		step_list_box.add_child(lbl)
		return

	for i in range(steps.size()):
		var s: Dictionary = steps[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var detail_parts: PackedStringArray = PackedStringArray()
		if not str(s.get("target", "")).is_empty():
			detail_parts.append("Ziel: " + str(s["target"]))
		if not str(s.get("value", "")).is_empty():
			detail_parts.append("Wert: " + str(s["value"]))
		var dur := float(s.get("duration_sec", 0.0))
		if dur > 0.0:
			detail_parts.append("%.1fs" % dur)
		var detail := (" (" + ", ".join(detail_parts) + ")") if not detail_parts.is_empty() else ""
		lbl.text = "Schritt %d: %s%s" % [i + 1, CutsceneDocument.get_step_label(str(s.get("type", ""))), detail]
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(lbl)

		var up_b := Button.new()
		up_b.text = "↑"
		up_b.disabled = (i == 0)
		var idx_u := i
		up_b.pressed.connect(func() -> void:
			CutsceneDocument.move_step(cut, idx_u, -1)
			ProjectManager.mark_dirty()
			_rebuild_timeline(cut)
		)
		row.add_child(up_b)

		var down_b := Button.new()
		down_b.text = "↓"
		down_b.disabled = (i == steps.size() - 1)
		var idx_d := i
		down_b.pressed.connect(func() -> void:
			CutsceneDocument.move_step(cut, idx_d, 1)
			ProjectManager.mark_dirty()
			_rebuild_timeline(cut)
		)
		row.add_child(down_b)

		var del_b := Button.new()
		del_b.text = "✕"
		var idx_x := i
		del_b.pressed.connect(func() -> void:
			steps.remove_at(idx_x)
			ProjectManager.mark_dirty()
			_rebuild_cutscene_list()
			_rebuild_timeline(cut)
		)
		row.add_child(del_b)
		step_list_box.add_child(row)


func _create_cutscene(with_preset: bool) -> void:
	if not ProjectManager.is_project_open:
		return
	var title := "Schlüsselverlust in der dunklen Kammer (Beispiel)" if with_preset else "Neue Zwischensequenz"
	var created := CutsceneDocument.create_cutscene_in_bundle(ProjectManager.current_bundle, title, "manual", "", with_preset)
	_selected_cut_id = str(created["id"])
	ProjectManager.mark_dirty()
	refresh_from_project()
	_set_feedback("Zwischensequenz „%s“ angelegt." % created["name"])


func _on_delete_cutscene() -> void:
	if CutsceneDocument.delete_cutscene_from_bundle(ProjectManager.current_bundle, _selected_cut_id):
		_selected_cut_id = ""
		ProjectManager.mark_dirty()
		refresh_from_project()
		_set_feedback("Zwischensequenz entfernt.")


func _on_add_step() -> void:
	var cut := CutsceneDocument.find_cutscene(ProjectManager.current_bundle, _selected_cut_id)
	if cut.is_empty():
		return
	var stype := str(CutsceneDocument.STEP_TYPES[clampi(new_step_type.selected, 0, CutsceneDocument.STEP_TYPES.size() - 1)]["id"])
	var step := CutsceneDocument.make_step(
		stype,
		new_step_target.text.strip_edges(),
		new_step_value.text.strip_edges(),
		Vector2(new_step_x.value, new_step_y.value),
		new_step_dur.value
	)
	cut["steps"].append(step)
	new_step_target.text = ""
	new_step_value.text = ""
	ProjectManager.mark_dirty()
	_rebuild_cutscene_list()
	_rebuild_timeline(cut)
	_set_feedback("Handlungsschritt zur Zeitleiste hinzugefügt.")


func _apply_meta() -> void:
	if _updating_ui or _selected_cut_id.is_empty():
		return
	var cut := CutsceneDocument.find_cutscene(ProjectManager.current_bundle, _selected_cut_id)
	if cut.is_empty():
		return
	var nm := cut_name_input.text.strip_edges()
	if not nm.is_empty():
		cut["name"] = nm
	cut["trigger"] = str(CutsceneDocument.TRIGGER_TYPES[clampi(trigger_option.selected, 0, CutsceneDocument.TRIGGER_TYPES.size() - 1)]["id"])
	cut["trigger_target"] = trigger_target_input.text.strip_edges()
	cut["music_id"] = music_input.text.strip_edges()
	cut["play_once"] = play_once_check.button_pressed
	ProjectManager.mark_dirty()
	_rebuild_cutscene_list()


func _set_feedback(msg: String, is_error: bool = false) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_SUCCESS)
