extends Control

## Deutscher grafischer Dialogeditor (Stufe 5).

@onready var dialog_list_box: VBoxContainer = %DialogListBox
@onready var add_dialog_btn: Button = %AddDialogButton
@onready var del_dialog_btn: Button = %DelDialogButton
@onready var dialog_title_input: LineEdit = %DialogTitleInput
@onready var repeat_mode_option: OptionButton = %RepeatModeOption

@onready var node_list_box: VBoxContainer = %NodeListBox
@onready var add_node_btn: Button = %AddNodeButton
@onready var up_node_btn: Button = %UpNodeButton
@onready var down_node_btn: Button = %DownNodeButton
@onready var del_node_btn: Button = %DelNodeButton
@onready var preview_speaker_label: Label = %PreviewSpeakerLabel
@onready var preview_text_label: Label = %PreviewTextLabel

@onready var node_props_box: VBoxContainer = %NodePropsBox
@onready var speaker_option: OptionButton = %SpeakerOption
@onready var line_text_edit: TextEdit = %LineTextEdit
@onready var custom_color_check: CheckBox = %CustomColorCheck
@onready var custom_color_picker: ColorPickerButton = %CustomColorPicker
@onready var display_mode_option: OptionButton = %DisplayModeOption
@onready var label_x_spin: SpinBox = %LabelXSpin
@onready var label_y_spin: SpinBox = %LabelYSpin
@onready var duration_spin: SpinBox = %DurationSpin
@onready var delay_spin: SpinBox = %DelaySpin
@onready var speaker_facing_option: OptionButton = %SpeakerFacingOption
@onready var facing_target_option: OptionButton = %FacingTargetOption
@onready var other_char_option: OptionButton = %OtherCharOption
@onready var other_facing_option: OptionButton = %OtherFacingOption
@onready var anim_input: LineEdit = %AnimInput
@onready var voice_file_input: LineEdit = %VoiceFileInput
@onready var sfx_input: LineEdit = %SfxInput
@onready var save_btn: Button = %SaveDialogsButton
@onready var feedback_label: Label = %FeedbackLabel

var _selected_dialog_id: String = ""
var _selected_node_idx: int = -1
var _char_ids: Array[String] = []
var _updating_ui: bool = false


func _ready() -> void:
	AppTheme.style_primary_button(save_btn)
	_populate_static_options()

	add_dialog_btn.pressed.connect(_on_add_dialog)
	del_dialog_btn.pressed.connect(_on_delete_dialog)
	dialog_title_input.text_changed.connect(func(_t: String) -> void: _apply_dialog_meta())
	repeat_mode_option.item_selected.connect(func(_i: int) -> void: _apply_dialog_meta())

	add_node_btn.pressed.connect(_on_add_node)
	up_node_btn.pressed.connect(func() -> void: _move_selected_node(-1))
	down_node_btn.pressed.connect(func() -> void: _move_selected_node(1))
	del_node_btn.pressed.connect(_on_delete_node)
	save_btn.pressed.connect(func() -> void: ProjectManager.save_current_project())

	var apply_node := func(_unused: Variant = null) -> void: _apply_node_props()
	speaker_option.item_selected.connect(apply_node)
	line_text_edit.text_changed.connect(func() -> void: _apply_node_props())
	custom_color_check.toggled.connect(apply_node)
	custom_color_picker.color_changed.connect(apply_node)
	display_mode_option.item_selected.connect(apply_node)
	label_x_spin.value_changed.connect(apply_node)
	label_y_spin.value_changed.connect(apply_node)
	duration_spin.value_changed.connect(apply_node)
	delay_spin.value_changed.connect(apply_node)
	speaker_facing_option.item_selected.connect(apply_node)
	facing_target_option.item_selected.connect(apply_node)
	other_char_option.item_selected.connect(apply_node)
	other_facing_option.item_selected.connect(apply_node)
	anim_input.text_changed.connect(apply_node)
	voice_file_input.text_changed.connect(apply_node)
	sfx_input.text_changed.connect(apply_node)

	refresh_from_project()


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	_refresh_character_dropdowns()
	var dialogs := DialogDocument.get_dialogs(ProjectManager.current_bundle)
	if not dialogs.is_empty() and DialogDocument.find_dialog(ProjectManager.current_bundle, _selected_dialog_id).is_empty():
		_selected_dialog_id = str(dialogs[0]["id"])
		_selected_node_idx = 0
	elif dialogs.is_empty():
		_selected_dialog_id = ""
		_selected_node_idx = -1

	_rebuild_dialog_list()
	_load_selected_dialog()


func _populate_static_options() -> void:
	repeat_mode_option.clear()
	for r in DialogDocument.REPEAT_MODES:
		repeat_mode_option.add_item(str(r["label"]))

	display_mode_option.clear()
	for d in DialogDocument.DISPLAY_MODES:
		display_mode_option.add_item(str(d["label"]))

	speaker_facing_option.clear()
	other_facing_option.clear()
	for f in DialogDocument.FACING_MODES:
		speaker_facing_option.add_item(str(f["label"]))
		other_facing_option.add_item(str(f["label"]))


func _refresh_character_dropdowns() -> void:
	speaker_option.clear()
	facing_target_option.clear()
	other_char_option.clear()
	_char_ids.clear()

	speaker_option.add_item("(Erzähler / Keine Figur)")
	facing_target_option.add_item("(Keine Ziel-Figur)")
	other_char_option.add_item("(Keine weitere Figur)")
	_char_ids.append("")

	for ch in CharacterDocument.get_characters(ProjectManager.current_bundle):
		var label := str(ch.get("name", ch.get("id", "Figur")))
		speaker_option.add_item(label)
		facing_target_option.add_item(label)
		other_char_option.add_item(label)
		_char_ids.append(str(ch["id"]))


func _get_active_dialog() -> Dictionary:
	return DialogDocument.find_dialog(ProjectManager.current_bundle, _selected_dialog_id)


func _rebuild_dialog_list() -> void:
	for c in dialog_list_box.get_children():
		c.queue_free()
	for d in DialogDocument.get_dialogs(ProjectManager.current_bundle):
		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = (str(d["id"]) == _selected_dialog_id)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%s (%d Zeilen)" % [str(d.get("title", "Dialog")), d.get("nodes", []).size()]
		var did := str(d["id"])
		btn.pressed.connect(func() -> void:
			_selected_dialog_id = did
			_selected_node_idx = 0
			_rebuild_dialog_list()
			_load_selected_dialog()
		)
		dialog_list_box.add_child(btn)
	del_dialog_btn.disabled = _selected_dialog_id.is_empty()


func _load_selected_dialog() -> void:
	var dlg := _get_active_dialog()
	var has_dlg := not dlg.is_empty()
	add_node_btn.disabled = not has_dlg
	if not has_dlg:
		node_props_box.visible = false
		_rebuild_node_list([])
		preview_speaker_label.text = ""
		preview_text_label.text = "Lege links zuerst einen neuen Dialog an."
		return

	_updating_ui = true
	dialog_title_input.text = str(dlg.get("title", ""))
	var rm := str(dlg.get("repeat_mode", "always_same"))
	for i in range(DialogDocument.REPEAT_MODES.size()):
		if str(DialogDocument.REPEAT_MODES[i]["id"]) == rm:
			repeat_mode_option.select(i)
			break
	_updating_ui = false

	var nodes: Array = dlg.get("nodes", [])
	if nodes.is_empty():
		_selected_node_idx = -1
	else:
		_selected_node_idx = clampi(_selected_node_idx, 0, nodes.size() - 1)
	_rebuild_node_list(nodes)
	_load_selected_node()


func _rebuild_node_list(nodes: Array) -> void:
	for c in node_list_box.get_children():
		c.queue_free()
	for i in range(nodes.size()):
		var n: Dictionary = nodes[i]
		var sp_id := str(n.get("speaker_id", ""))
		var sp_char := CharacterDocument.find_character(ProjectManager.current_bundle, sp_id)
		var sp_name := str(sp_char.get("name", "Erzähler")) if not sp_char.is_empty() else "Erzähler"
		var snippet := str(n.get("text", "")).replace("\n", " ")
		if snippet.length() > 38:
			snippet = snippet.substr(0, 38) + "…"
		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = (i == _selected_node_idx)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.text = "%d. %s: %s" % [i + 1, sp_name, snippet]
		var idx := i
		btn.pressed.connect(func() -> void:
			_selected_node_idx = idx
			_rebuild_node_list(nodes)
			_load_selected_node()
		)
		node_list_box.add_child(btn)


func _load_selected_node() -> void:
	var dlg := _get_active_dialog()
	var nodes: Array = dlg.get("nodes", []) if not dlg.is_empty() else []
	var has_node := _selected_node_idx >= 0 and _selected_node_idx < nodes.size()
	node_props_box.visible = has_node
	up_node_btn.disabled = not has_node or _selected_node_idx <= 0
	down_node_btn.disabled = not has_node or _selected_node_idx >= nodes.size() - 1
	del_node_btn.disabled = not has_node
	if not has_node:
		preview_speaker_label.text = ""
		preview_text_label.text = "Klicke auf „+ Dialogzeile hinzufügen“."
		return

	var n: Dictionary = DialogDocument.ensure_node_defaults(nodes[_selected_node_idx])
	_updating_ui = true

	var sp_idx := _char_ids.find(str(n["speaker_id"]))
	speaker_option.select(sp_idx if sp_idx >= 0 else 0)
	line_text_edit.text = str(n["text"])

	var override_col := str(n["text_color_override"]).strip_edges()
	custom_color_check.button_pressed = not override_col.is_empty()
	if not override_col.is_empty():
		custom_color_picker.color = Color(override_col)

	var dm := str(n["display_mode"])
	for i in range(DialogDocument.DISPLAY_MODES.size()):
		if str(DialogDocument.DISPLAY_MODES[i]["id"]) == dm:
			display_mode_option.select(i)
			break
	var lpos: Array = n.get("label_position", [512, 110])
	label_x_spin.value = float(lpos[0]) if lpos.size() >= 2 else 512.0
	label_y_spin.value = float(lpos[1]) if lpos.size() >= 2 else 110.0
	duration_spin.value = float(n["duration_sec"])
	delay_spin.value = float(n["auto_delay_before_sec"])

	_select_facing(speaker_facing_option, str(n["speaker_facing"]))
	var ft_idx := _char_ids.find(str(n["facing_target_id"]))
	facing_target_option.select(ft_idx if ft_idx >= 0 else 0)

	var others: Array = n.get("other_facings", [])
	if not others.is_empty() and typeof(others[0]) == TYPE_DICTIONARY:
		var oc_idx := _char_ids.find(str(others[0].get("character_id", "")))
		other_char_option.select(oc_idx if oc_idx >= 0 else 0)
		_select_facing(other_facing_option, str(others[0].get("facing", "keep")))
	else:
		other_char_option.select(0)
		other_facing_option.select(0)

	anim_input.text = str(n["animation"])
	voice_file_input.text = str(n["voice_audio_file"])
	sfx_input.text = str(n["sfx_id"])
	_updating_ui = false
	_update_preview(n)


func _update_preview(n: Dictionary) -> void:
	var sp_id := str(n.get("speaker_id", ""))
	var sp_char := CharacterDocument.find_character(ProjectManager.current_bundle, sp_id)
	var sp_name := str(sp_char.get("name", "Erzähler")) if not sp_char.is_empty() else "Erzähler"
	var col_hex := str(n.get("text_color_override", "")).strip_edges()
	if col_hex.is_empty():
		col_hex = str(sp_char.get("text_color", "#FFE066")) if not sp_char.is_empty() else "#F3F4F6"
	preview_speaker_label.text = "%s spricht (%s):" % [sp_name, "Sprechblase" if str(n["display_mode"]) == "speech_bubble" else "Textzeile"]
	preview_text_label.text = "„%s“" % str(n.get("text", ""))
	preview_text_label.add_theme_color_override("font_color", Color(col_hex))


func _apply_dialog_meta() -> void:
	if _updating_ui:
		return
	var dlg := _get_active_dialog()
	if dlg.is_empty():
		return
	var t := dialog_title_input.text.strip_edges()
	if not t.is_empty():
		dlg["title"] = t
	dlg["repeat_mode"] = str(DialogDocument.REPEAT_MODES[clampi(repeat_mode_option.selected, 0, DialogDocument.REPEAT_MODES.size() - 1)]["id"])
	ProjectManager.mark_dirty()
	_rebuild_dialog_list()


func _apply_node_props() -> void:
	if _updating_ui:
		return
	var dlg := _get_active_dialog()
	var nodes: Array = dlg.get("nodes", []) if not dlg.is_empty() else []
	if _selected_node_idx < 0 or _selected_node_idx >= nodes.size():
		return
	var n: Dictionary = nodes[_selected_node_idx]
	n["speaker_id"] = _char_ids[clampi(speaker_option.selected, 0, _char_ids.size() - 1)]
	n["text"] = line_text_edit.text
	n["text_color_override"] = ("#" + custom_color_picker.color.to_html(false)) if custom_color_check.button_pressed else ""
	n["display_mode"] = str(DialogDocument.DISPLAY_MODES[clampi(display_mode_option.selected, 0, DialogDocument.DISPLAY_MODES.size() - 1)]["id"])
	n["label_position"] = [roundf(label_x_spin.value), roundf(label_y_spin.value)]
	n["duration_sec"] = duration_spin.value
	n["auto_delay_before_sec"] = delay_spin.value
	n["speaker_facing"] = str(DialogDocument.FACING_MODES[clampi(speaker_facing_option.selected, 0, DialogDocument.FACING_MODES.size() - 1)]["id"])
	n["facing_target_id"] = _char_ids[clampi(facing_target_option.selected, 0, _char_ids.size() - 1)]

	var other_cid := _char_ids[clampi(other_char_option.selected, 0, _char_ids.size() - 1)]
	var other_f := str(DialogDocument.FACING_MODES[clampi(other_facing_option.selected, 0, DialogDocument.FACING_MODES.size() - 1)]["id"])
	if not other_cid.is_empty() and other_f != "keep":
		n["other_facings"] = [{"character_id": other_cid, "facing": other_f, "target_id": n["speaker_id"]}]
	else:
		n["other_facings"] = []

	n["animation"] = anim_input.text.strip_edges()
	n["voice_audio_file"] = voice_file_input.text.strip_edges()
	n["sfx_id"] = sfx_input.text.strip_edges()
	ProjectManager.mark_dirty()
	_rebuild_node_list(nodes)
	_update_preview(n)


func _on_add_dialog() -> void:
	if not ProjectManager.is_project_open:
		return
	var created := DialogDocument.create_dialog_in_bundle(ProjectManager.current_bundle, "")
	_selected_dialog_id = str(created["id"])
	var default_speaker := _char_ids[1] if _char_ids.size() > 1 else ""
	DialogDocument.add_node(created, default_speaker, "Hallo! Hier steht deine erste Dialogzeile.")
	_selected_node_idx = 0
	ProjectManager.mark_dirty()
	refresh_from_project()
	_set_feedback("Neuer Dialog „%s“ angelegt." % created["title"])


func _on_delete_dialog() -> void:
	if DialogDocument.delete_dialog_from_bundle(ProjectManager.current_bundle, _selected_dialog_id):
		_selected_dialog_id = ""
		_selected_node_idx = -1
		ProjectManager.mark_dirty()
		refresh_from_project()
		_set_feedback("Dialog entfernt.")


func _on_add_node() -> void:
	var dlg := _get_active_dialog()
	if dlg.is_empty():
		return
	var default_speaker := _char_ids[1] if _char_ids.size() > 1 else ""
	DialogDocument.add_node(dlg, default_speaker, "Neue Dialogzeile …")
	_selected_node_idx = dlg["nodes"].size() - 1
	ProjectManager.mark_dirty()
	_rebuild_dialog_list()
	_load_selected_dialog()


func _move_selected_node(delta: int) -> void:
	var dlg := _get_active_dialog()
	if DialogDocument.move_node(dlg, _selected_node_idx, delta):
		_selected_node_idx += delta
		ProjectManager.mark_dirty()
		_load_selected_dialog()


func _on_delete_node() -> void:
	var dlg := _get_active_dialog()
	if DialogDocument.remove_node(dlg, _selected_node_idx):
		_selected_node_idx = maxi(0, _selected_node_idx - 1)
		ProjectManager.mark_dirty()
		_rebuild_dialog_list()
		_load_selected_dialog()


func _select_facing(opt: OptionButton, facing_id: String) -> void:
	for i in range(DialogDocument.FACING_MODES.size()):
		if str(DialogDocument.FACING_MODES[i]["id"]) == facing_id:
			opt.select(i)
			return
	opt.select(0)


func _set_feedback(msg: String, is_error: bool = false) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_SUCCESS)
