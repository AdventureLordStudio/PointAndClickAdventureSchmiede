extends Control

## Deutscher Editor für Inventar- & Aktionsleisten-Schablonen sowie eigene .cur-Mauszeiger (Update 1.1).

@onready var style_list: ItemList = %StyleList
@onready var new_style_btn: Button = %NewStyleButton
@onready var dup_style_btn: Button = %DupStyleButton
@onready var set_active_btn: Button = %SetActiveStyleButton
@onready var del_style_btn: Button = %DelStyleButton
@onready var save_btn: Button = %SaveStylesButton

@onready var preview_view: UiStylePreview = %UiStylePreview
@onready var style_name_edit: LineEdit = %StyleNameEdit
@onready var slot_count_spin: SpinBox = %SlotCountSpin
@onready var outer_width_spin: SpinBox = %OuterFrameWidthSpin
@onready var slot_width_spin: SpinBox = %SlotBorderWidthSpin

@onready var inv_bg_picker: ColorPickerButton = %InvBgPicker
@onready var slot_fill_picker: ColorPickerButton = %SlotFillPicker
@onready var slot_border_picker: ColorPickerButton = %SlotBorderPicker
@onready var outer_frame_picker: ColorPickerButton = %OuterFramePicker
@onready var action_bg_picker: ColorPickerButton = %ActionBgPicker
@onready var action_btn_picker: ColorPickerButton = %ActionBtnPicker
@onready var action_txt_picker: ColorPickerButton = %ActionTxtPicker
@onready var tt_bg_picker: ColorPickerButton = %TooltipBgPicker
@onready var tt_txt_picker: ColorPickerButton = %TooltipTxtPicker

@onready var verb_walk_edit: LineEdit = %VerbWalkEdit
@onready var verb_take_edit: LineEdit = %VerbTakeEdit
@onready var verb_use_edit: LineEdit = %VerbUseEdit
@onready var verb_talk_edit: LineEdit = %VerbTalkEdit
@onready var verb_look_edit: LineEdit = %VerbLookEdit

@onready var cursor_action_option: OptionButton = %CursorActionOption
@onready var pick_cursor_btn: Button = %PickCursorButton
@onready var clear_cursor_btn: Button = %ClearCursorButton
@onready var cursor_info_label: Label = %CursorInfoLabel
@onready var cursor_dialog: FileDialog = %CursorFileDialog

var _selected_style_id: String = ""
var _rebuilding: bool = false


func _ready() -> void:
	AppTheme.style_primary_button(save_btn)
	AppTheme.style_primary_button(set_active_btn)

	cursor_action_option.clear()
	for cs in UiStyleDocument.CURSOR_SLOTS:
		var idx := cursor_action_option.item_count
		cursor_action_option.add_item(str(cs["label"]))
		cursor_action_option.set_item_metadata(idx, str(cs["id"]))

	style_list.item_selected.connect(func(idx: int) -> void:
		if _rebuilding or idx < 0:
			return
		_selected_style_id = str(style_list.get_item_metadata(idx))
		_refresh_detail()
	)
	new_style_btn.pressed.connect(_on_new_style)
	dup_style_btn.pressed.connect(_on_duplicate_style)
	set_active_btn.pressed.connect(_on_set_active_style)
	del_style_btn.pressed.connect(_on_delete_style)
	save_btn.pressed.connect(func() -> void: ProjectManager.save_current_project())

	style_name_edit.text_changed.connect(func(_v: String) -> void: _apply_changes())
	slot_count_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	outer_width_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	slot_width_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())

	for picker in [inv_bg_picker, slot_fill_picker, slot_border_picker, outer_frame_picker, action_bg_picker, action_btn_picker, action_txt_picker, tt_bg_picker, tt_txt_picker]:
		(picker as ColorPickerButton).color_changed.connect(func(_c: Color) -> void: _apply_changes())

	for edit in [verb_walk_edit, verb_take_edit, verb_use_edit, verb_talk_edit, verb_look_edit]:
		(edit as LineEdit).text_changed.connect(func(_t: String) -> void: _apply_changes())

	cursor_action_option.item_selected.connect(func(_i: int) -> void: _refresh_cursor_label())
	pick_cursor_btn.pressed.connect(func() -> void: cursor_dialog.popup_centered(Vector2i(780, 520)))
	cursor_dialog.file_selected.connect(_on_cursor_file_picked)
	clear_cursor_btn.pressed.connect(_on_clear_cursor)


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	var active := UiStyleDocument.get_active_style(ProjectManager.current_bundle)
	if _selected_style_id.is_empty() or UiStyleDocument.find_style(ProjectManager.current_bundle, _selected_style_id).is_empty():
		_selected_style_id = str(active["id"])
	_rebuild_list()
	_refresh_detail()


func _rebuild_list() -> void:
	_rebuilding = true
	style_list.clear()
	var active_id := str(UiStyleDocument.ensure_ui_styles(ProjectManager.current_bundle).get("active_style_id", ""))
	var styles := UiStyleDocument.get_styles(ProjectManager.current_bundle)
	var sel := 0
	for i in range(styles.size()):
		var st: Dictionary = styles[i]
		var sid := str(st["id"])
		var star := "★ [Aktiv] " if sid == active_id else ""
		style_list.add_item("%s%s (%d Fächer)" % [star, str(st.get("name", sid)), int(st.get("inventory_slot_count", 10))])
		style_list.set_item_metadata(i, sid)
		if sid == _selected_style_id:
			sel = i
	if style_list.item_count > 0:
		style_list.select(sel)
	_rebuilding = false


func _refresh_detail() -> void:
	var st := _get_selected_style()
	if st.is_empty():
		return
	_rebuilding = true
	style_name_edit.text = str(st.get("name", ""))
	slot_count_spin.value = float(st.get("inventory_slot_count", 10))
	outer_width_spin.value = float(st.get("outer_frame_width", 3))
	slot_width_spin.value = float(st.get("slot_border_width", 2))

	inv_bg_picker.color = Color.html(str(st.get("inventory_bg_color", "#0A0A0A")))
	slot_fill_picker.color = Color.html(str(st.get("slot_fill_color", "#A66B4C")))
	slot_border_picker.color = Color.html(str(st.get("slot_border_color", "#7A1818")))
	outer_frame_picker.color = Color.html(str(st.get("outer_frame_color", "#E5A93B")))
	action_bg_picker.color = Color.html(str(st.get("action_bar_bg_color", "#DCDCDC")))
	action_btn_picker.color = Color.html(str(st.get("action_button_bg_color", "#EFEFEF")))
	action_txt_picker.color = Color.html(str(st.get("action_button_text_color", "#181818")))
	tt_bg_picker.color = Color.html(str(st.get("tooltip_bg_color", "#FFF7CC")))
	tt_txt_picker.color = Color.html(str(st.get("tooltip_text_color", "#111111")))

	var vl: Dictionary = st.get("verb_labels", {})
	verb_walk_edit.text = str(vl.get("walk", "Gehe"))
	verb_take_edit.text = str(vl.get("take", "Nimm"))
	verb_use_edit.text = str(vl.get("use", "Benütze"))
	verb_talk_edit.text = str(vl.get("talk", "Rede"))
	verb_look_edit.text = str(vl.get("look", "Schaue"))

	preview_view.set_style_data(st)
	_refresh_cursor_label()
	_rebuilding = false


func _apply_changes() -> void:
	if _rebuilding or not ProjectManager.is_project_open:
		return
	var st := _get_selected_style()
	if st.is_empty():
		return
	if not style_name_edit.text.strip_edges().is_empty():
		st["name"] = style_name_edit.text.strip_edges()
	st["inventory_slot_count"] = int(slot_count_spin.value)
	st["outer_frame_width"] = int(outer_width_spin.value)
	st["slot_border_width"] = int(slot_width_spin.value)
	st["inventory_bg_color"] = "#" + inv_bg_picker.color.to_html(false)
	st["slot_fill_color"] = "#" + slot_fill_picker.color.to_html(false)
	st["slot_border_color"] = "#" + slot_border_picker.color.to_html(false)
	st["outer_frame_color"] = "#" + outer_frame_picker.color.to_html(false)
	st["action_bar_bg_color"] = "#" + action_bg_picker.color.to_html(false)
	st["action_button_bg_color"] = "#" + action_btn_picker.color.to_html(false)
	st["action_button_text_color"] = "#" + action_txt_picker.color.to_html(false)
	st["tooltip_bg_color"] = "#" + tt_bg_picker.color.to_html(false)
	st["tooltip_text_color"] = "#" + tt_txt_picker.color.to_html(false)
	st["verb_labels"] = {
		"walk": verb_walk_edit.text.strip_edges() if not verb_walk_edit.text.strip_edges().is_empty() else "Gehe",
		"take": verb_take_edit.text.strip_edges() if not verb_take_edit.text.strip_edges().is_empty() else "Nimm",
		"use": verb_use_edit.text.strip_edges() if not verb_use_edit.text.strip_edges().is_empty() else "Benütze",
		"talk": verb_talk_edit.text.strip_edges() if not verb_talk_edit.text.strip_edges().is_empty() else "Rede",
		"look": verb_look_edit.text.strip_edges() if not verb_look_edit.text.strip_edges().is_empty() else "Schaue",
	}
	preview_view.set_style_data(st)
	ProjectManager.mark_dirty()
	_rebuild_list()


func _refresh_cursor_label() -> void:
	var st := _get_selected_style()
	if st.is_empty() or cursor_action_option.selected < 0:
		return
	var act_id := str(cursor_action_option.get_item_metadata(cursor_action_option.selected))
	var cur := str(st.get("cursors", {}).get(act_id, ""))
	cursor_info_label.text = "Aktueller Mauszeiger für „%s“: %s" % [
		cursor_action_option.get_item_text(cursor_action_option.selected),
		cur if not cur.is_empty() else "(Standard-Systemzeiger)",
	]


func _on_cursor_file_picked(file_path: String) -> void:
	if not ProjectManager.is_project_open or _selected_style_id.is_empty():
		return
	var imp := ImageAssetLoader.import_into_project(file_path, ProjectManager.get_project_dir(), "assets/cursors")
	if not imp["ok"]:
		ProjectManager.status_message.emit(str(imp["error"]), true)
		return
	var act_id := str(cursor_action_option.get_item_metadata(cursor_action_option.selected))
	UiStyleDocument.set_cursor_for_action(ProjectManager.current_bundle, _selected_style_id, act_id, str(imp["relative_path"]))
	ProjectManager.mark_dirty()
	_refresh_cursor_label()
	ProjectManager.status_message.emit("Mauszeiger importiert (%s) – Hotspot automatisch übernommen!" % str(imp["relative_path"]).get_file(), false)


func _on_clear_cursor() -> void:
	if not ProjectManager.is_project_open or _selected_style_id.is_empty():
		return
	var act_id := str(cursor_action_option.get_item_metadata(cursor_action_option.selected))
	UiStyleDocument.set_cursor_for_action(ProjectManager.current_bundle, _selected_style_id, act_id, "")
	ProjectManager.mark_dirty()
	_refresh_cursor_label()


func _on_new_style() -> void:
	if not ProjectManager.is_project_open:
		return
	var st := UiStyleDocument.create_style(ProjectManager.current_bundle, "Neue Inventar-Schablone")
	_selected_style_id = str(st["id"])
	ProjectManager.mark_dirty()
	_rebuild_list()
	_refresh_detail()


func _on_duplicate_style() -> void:
	if not ProjectManager.is_project_open or _selected_style_id.is_empty():
		return
	var cur := _get_selected_style()
	var st := UiStyleDocument.create_style(ProjectManager.current_bundle, str(cur.get("name", "Schablone")) + " (Kopie)", _selected_style_id)
	_selected_style_id = str(st["id"])
	ProjectManager.mark_dirty()
	_rebuild_list()
	_refresh_detail()


func _on_set_active_style() -> void:
	if not ProjectManager.is_project_open or _selected_style_id.is_empty():
		return
	UiStyleDocument.set_active_style(ProjectManager.current_bundle, _selected_style_id)
	ProjectManager.mark_dirty()
	_rebuild_list()
	ProjectManager.status_message.emit("Inventar- & Aktionsleisten-Schablone aktiviert!", false)


func _on_delete_style() -> void:
	if not ProjectManager.is_project_open or _selected_style_id.is_empty():
		return
	if not UiStyleDocument.delete_style(ProjectManager.current_bundle, _selected_style_id):
		ProjectManager.status_message.emit("Es muss mindestens eine Schablone vorhanden bleiben.", true)
		return
	_selected_style_id = str(UiStyleDocument.get_active_style(ProjectManager.current_bundle)["id"])
	ProjectManager.mark_dirty()
	_rebuild_list()
	_refresh_detail()


func _get_selected_style() -> Dictionary:
	if not ProjectManager.is_project_open or _selected_style_id.is_empty():
		return {}
	return UiStyleDocument.find_style(ProjectManager.current_bundle, _selected_style_id)
