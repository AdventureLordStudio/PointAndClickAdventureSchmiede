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
@onready var verb_open_edit: LineEdit = %VerbOpenEdit
@onready var verb_close_edit: LineEdit = %VerbCloseEdit
@onready var verb_talk_edit: LineEdit = %VerbTalkEdit
@onready var verb_look_edit: LineEdit = %VerbLookEdit
@onready var enable_open_close_check: CheckBox = %EnableOpenCloseCheck

@onready var title_font_option: OptionButton = %TitleFontOption
@onready var dialog_font_option: OptionButton = %DialogFontOption
@onready var dialog_font_size_spin: SpinBox = %DialogFontSizeSpin
@onready var player_ui_font_option: OptionButton = %PlayerUiFontOption
@onready var player_ui_font_size_spin: SpinBox = %PlayerUiFontSizeSpin
@onready var dialog_pos_option: OptionButton = %DialogPositionOption
@onready var import_font_btn: Button = %ImportFontButton
@onready var font_catalog_info_label: Label = %FontCatalogInfoLabel
@onready var title_font_preview_label: Label = %TitleFontPreviewLabel
@onready var dialog_font_preview_label: Label = %DialogFontPreviewLabel
@onready var player_ui_font_preview_label: Label = %PlayerUiFontPreviewLabel
@onready var font_file_dialog: FileDialog = %FontFileDialog

@onready var cursor_action_option: OptionButton = %CursorActionOption
@onready var pick_cursor_btn: Button = %PickCursorButton
@onready var clear_cursor_btn: Button = %ClearCursorButton
@onready var cursor_info_label: Label = %CursorInfoLabel
@onready var cursor_dialog: FileDialog = %CursorFileDialog

var _selected_style_id: String = ""
var _rebuilding: bool = false

# v2.1.1: Dialog-Stil (4 Varianten), Figuren-Namen-Anzeige (Standard: Tooltip) & Sprecher-Präfix
var dialog_box_style_option: OptionButton
var char_name_mode_option: OptionButton
var show_speaker_prefix_check: CheckBox


func _ready() -> void:
	AppTheme.style_primary_button(save_btn)
	AppTheme.style_primary_button(set_active_btn)

	cursor_action_option.clear()
	for cs in UiStyleDocument.CURSOR_SLOTS:
		var idx := cursor_action_option.item_count
		cursor_action_option.add_item(str(cs["label"]))
		cursor_action_option.set_item_metadata(idx, str(cs["id"]))

	dialog_pos_option.clear()
	for dp in UiStyleDocument.DIALOG_POSITIONS:
		var idx := dialog_pos_option.item_count
		dialog_pos_option.add_item(str(dp["label"]))
		dialog_pos_option.set_item_metadata(idx, str(dp["id"]))

	_build_v211_dialog_and_name_controls()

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

	title_font_option.item_selected.connect(func(_i: int) -> void: _apply_changes())
	dialog_font_option.item_selected.connect(func(_i: int) -> void: _apply_changes())
	dialog_font_size_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	player_ui_font_option.item_selected.connect(func(_i: int) -> void: _apply_changes())
	player_ui_font_size_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	dialog_pos_option.item_selected.connect(func(_i: int) -> void: _apply_changes())
	enable_open_close_check.toggled.connect(func(_v: bool) -> void: _apply_changes())
	import_font_btn.pressed.connect(func() -> void: font_file_dialog.popup_centered(Vector2i(780, 520)))
	font_file_dialog.file_selected.connect(_on_font_file_picked)

	# v2.1.1: Live-Schriftvorschau beim Drüberfahren mit der Maus & Pfeiltasten Hoch/Runter!
	FontLivePreviewHelper.bind(
		title_font_option,
		func(fid: String, _idx: int) -> void: _preview_single_font(title_font_preview_label, fid, -1),
		func() -> void: _refresh_font_previews(_get_selected_style())
	)
	FontLivePreviewHelper.bind(
		dialog_font_option,
		func(fid: String, _idx: int) -> void: _preview_single_font(dialog_font_preview_label, fid, clampi(int(dialog_font_size_spin.value), 14, 34)),
		func() -> void: _refresh_font_previews(_get_selected_style())
	)
	FontLivePreviewHelper.bind(
		player_ui_font_option,
		func(fid: String, _idx: int) -> void: _preview_single_font(player_ui_font_preview_label, fid, clampi(int(player_ui_font_size_spin.value), 12, 24)),
		func() -> void: _refresh_font_previews(_get_selected_style())
	)

	for picker in [inv_bg_picker, slot_fill_picker, slot_border_picker, outer_frame_picker, action_bg_picker, action_btn_picker, action_txt_picker, tt_bg_picker, tt_txt_picker]:
		(picker as ColorPickerButton).color_changed.connect(func(_c: Color) -> void: _apply_changes())

	for edit in [verb_walk_edit, verb_take_edit, verb_use_edit, verb_open_edit, verb_close_edit, verb_talk_edit, verb_look_edit]:
		(edit as LineEdit).text_changed.connect(func(_t: String) -> void: _apply_changes())

	cursor_action_option.item_selected.connect(func(_i: int) -> void: _refresh_cursor_label())
	pick_cursor_btn.pressed.connect(func() -> void: cursor_dialog.popup_centered(Vector2i(780, 520)))
	cursor_dialog.file_selected.connect(_on_cursor_file_picked)
	clear_cursor_btn.pressed.connect(_on_clear_cursor)


func _build_v211_dialog_and_name_controls() -> void:
	var row_parent := dialog_pos_option.get_parent()
	if row_parent == null:
		return
	var host := row_parent.get_parent() if row_parent is HBoxContainer else row_parent
	var insert_at := (row_parent.get_index() + 1) if (row_parent is HBoxContainer and host != null) else (dialog_pos_option.get_index() + 1)
	if host == null:
		return

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 5)

	var style_row := HBoxContainer.new()
	style_row.add_theme_constant_override("separation", 6)
	var style_lbl := Label.new()
	style_lbl.text = "Dialog-Stil:"
	style_lbl.custom_minimum_size = Vector2(150, 0)
	dialog_box_style_option = OptionButton.new()
	dialog_box_style_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ds in UiStyleDocument.DIALOG_BOX_STYLES:
		var idx := dialog_box_style_option.item_count
		dialog_box_style_option.add_item(str(ds["label"]))
		dialog_box_style_option.set_item_metadata(idx, str(ds["id"]))
	dialog_box_style_option.item_selected.connect(func(_i: int) -> void: _apply_changes())
	style_row.add_child(style_lbl)
	style_row.add_child(dialog_box_style_option)
	box.add_child(style_row)

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 6)
	var name_lbl := Label.new()
	name_lbl.text = "Figuren-Namen:"
	name_lbl.custom_minimum_size = Vector2(150, 0)
	char_name_mode_option = OptionButton.new()
	char_name_mode_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	char_name_mode_option.tooltip_text = "Gilt für Kulissen UND für Prolog, Epilog und Zwischensequenzen!"
	for nm in UiStyleDocument.CHARACTER_NAME_DISPLAY_MODES:
		var idx := char_name_mode_option.item_count
		char_name_mode_option.add_item(str(nm["label"]))
		char_name_mode_option.set_item_metadata(idx, str(nm["id"]))
	char_name_mode_option.item_selected.connect(func(_i: int) -> void: _apply_changes())
	name_row.add_child(name_lbl)
	name_row.add_child(char_name_mode_option)
	box.add_child(name_row)

	show_speaker_prefix_check = CheckBox.new()
	show_speaker_prefix_check.text = "Sprechername vor Text über der Figur anzeigen (z. B. „Herbert: …“)"
	show_speaker_prefix_check.button_pressed = false
	show_speaker_prefix_check.toggled.connect(func(_v: bool) -> void: _apply_changes())
	box.add_child(show_speaker_prefix_check)

	host.add_child(box)
	host.move_child(box, clampi(insert_at, 0, host.get_child_count() - 1))


func _preview_single_font(lbl: Label, font_id: String, font_size: int) -> void:
	var bundle := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
	FontLivePreviewHelper.apply_font_to_control(lbl, font_id, bundle)
	if font_size > 0:
		lbl.add_theme_font_size_override("font_size", font_size)


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	var active := UiStyleDocument.get_active_style(ProjectManager.current_bundle)
	if _selected_style_id.is_empty() or UiStyleDocument.find_style(ProjectManager.current_bundle, _selected_style_id).is_empty():
		_selected_style_id = str(active["id"])
	_populate_font_options()
	_rebuild_list()
	_refresh_detail()


func _populate_font_options() -> void:
	var bundle := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
	var all_fonts := FontManager.get_all_fonts(bundle)
	for opt in [title_font_option, dialog_font_option, player_ui_font_option]:
		var o := opt as OptionButton
		o.clear()
		for f in all_fonts:
			var cat_lbl := FontManager.get_category_label(str(f.get("category", "")))
			var idx := o.item_count
			o.add_item("[%s] %s" % [cat_lbl, str(f.get("name", f.get("id", "")))])
			o.set_item_metadata(idx, str(f.get("id", "")))
	font_catalog_info_label.text = "%d Schriften verfügbar (alle lizenzfrei + eigene Projekt-Schriften)" % all_fonts.size()


func _select_option_by_meta(opt: OptionButton, target_id: String, fallback_id: String) -> void:
	var fallback_idx := 0
	for i in range(opt.item_count):
		var meta := str(opt.get_item_metadata(i))
		if meta == target_id:
			opt.select(i)
			return
		if meta == fallback_id:
			fallback_idx = i
	if opt.item_count > 0:
		opt.select(fallback_idx)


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

	_select_option_by_meta(title_font_option, str(st.get("title_font_id", FontManager.DEFAULT_TITLE_FONT_ID)), FontManager.DEFAULT_TITLE_FONT_ID)
	_select_option_by_meta(dialog_font_option, str(st.get("dialog_font_id", FontManager.DEFAULT_DIALOG_FONT_ID)), FontManager.DEFAULT_DIALOG_FONT_ID)
	dialog_font_size_spin.value = float(st.get("dialog_font_size", 22))
	_select_option_by_meta(player_ui_font_option, str(st.get("ui_font_id", FontManager.DEFAULT_PLAYER_UI_FONT_ID)), FontManager.DEFAULT_PLAYER_UI_FONT_ID)
	player_ui_font_size_spin.value = float(st.get("ui_font_size", 15))
	_select_option_by_meta(dialog_pos_option, str(st.get("dialog_position_mode", "bottom")), "bottom")
	if dialog_box_style_option != null:
		_select_option_by_meta(dialog_box_style_option, str(st.get("dialog_box_style", "shadow_box")), "shadow_box")
	if char_name_mode_option != null:
		_select_option_by_meta(char_name_mode_option, str(st.get("character_name_display_mode", "hover_tooltip")), "hover_tooltip")
	if show_speaker_prefix_check != null:
		show_speaker_prefix_check.button_pressed = bool(st.get("show_speaker_prefix_above_head", false))
	enable_open_close_check.button_pressed = bool(st.get("enable_open_close_verbs", true))
	verb_open_edit.editable = enable_open_close_check.button_pressed
	verb_close_edit.editable = enable_open_close_check.button_pressed
	_refresh_font_previews(st)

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
	verb_open_edit.text = str(vl.get("open", "Öffne"))
	verb_close_edit.text = str(vl.get("close", "Schließe"))
	verb_talk_edit.text = str(vl.get("talk", "Rede"))
	verb_look_edit.text = str(vl.get("look", "Schaue"))

	preview_view.set_style_data(st)
	_refresh_cursor_label()
	_rebuilding = false


func _refresh_font_previews(st: Dictionary) -> void:
	var bundle := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
	var t_font := FontManager.load_font(str(st.get("title_font_id", FontManager.DEFAULT_TITLE_FONT_ID)), bundle)
	if t_font != null:
		title_font_preview_label.add_theme_font_override("font", t_font)
	else:
		title_font_preview_label.remove_theme_font_override("font")

	var d_font := FontManager.load_font(str(st.get("dialog_font_id", FontManager.DEFAULT_DIALOG_FONT_ID)), bundle)
	if d_font != null:
		dialog_font_preview_label.add_theme_font_override("font", d_font)
	else:
		dialog_font_preview_label.remove_theme_font_override("font")
	dialog_font_preview_label.add_theme_font_size_override("font_size", clampi(int(st.get("dialog_font_size", 22)), 14, 34))

	var u_font := FontManager.load_font(str(st.get("ui_font_id", FontManager.DEFAULT_PLAYER_UI_FONT_ID)), bundle)
	if u_font != null:
		player_ui_font_preview_label.add_theme_font_override("font", u_font)
	else:
		player_ui_font_preview_label.remove_theme_font_override("font")
	player_ui_font_preview_label.add_theme_font_size_override("font_size", clampi(int(st.get("ui_font_size", 15)), 12, 24))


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

	if title_font_option.selected >= 0:
		st["title_font_id"] = str(title_font_option.get_item_metadata(title_font_option.selected))
	if dialog_font_option.selected >= 0:
		st["dialog_font_id"] = str(dialog_font_option.get_item_metadata(dialog_font_option.selected))
	st["dialog_font_size"] = int(dialog_font_size_spin.value)
	if player_ui_font_option.selected >= 0:
		st["ui_font_id"] = str(player_ui_font_option.get_item_metadata(player_ui_font_option.selected))
	st["ui_font_size"] = int(player_ui_font_size_spin.value)
	if dialog_pos_option.selected >= 0:
		st["dialog_position_mode"] = str(dialog_pos_option.get_item_metadata(dialog_pos_option.selected))
	if dialog_box_style_option != null and dialog_box_style_option.selected >= 0:
		st["dialog_box_style"] = str(dialog_box_style_option.get_item_metadata(dialog_box_style_option.selected))
	if char_name_mode_option != null and char_name_mode_option.selected >= 0:
		st["character_name_display_mode"] = str(char_name_mode_option.get_item_metadata(char_name_mode_option.selected))
	if show_speaker_prefix_check != null:
		st["show_speaker_prefix_above_head"] = show_speaker_prefix_check.button_pressed
	st["enable_open_close_verbs"] = enable_open_close_check.button_pressed
	verb_open_edit.editable = enable_open_close_check.button_pressed
	verb_close_edit.editable = enable_open_close_check.button_pressed
	_refresh_font_previews(st)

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
		"open": verb_open_edit.text.strip_edges() if not verb_open_edit.text.strip_edges().is_empty() else "Öffne",
		"close": verb_close_edit.text.strip_edges() if not verb_close_edit.text.strip_edges().is_empty() else "Schließe",
		"talk": verb_talk_edit.text.strip_edges() if not verb_talk_edit.text.strip_edges().is_empty() else "Rede",
		"look": verb_look_edit.text.strip_edges() if not verb_look_edit.text.strip_edges().is_empty() else "Schaue",
	}
	preview_view.set_style_data(st)
	ProjectManager.mark_dirty()
	_rebuild_list()


func _on_font_file_picked(file_path: String) -> void:
	if not ProjectManager.is_project_open:
		return
	var res := FontManager.import_project_font(ProjectManager.current_bundle, file_path)
	if not bool(res.get("ok", false)):
		ProjectManager.status_message.emit(str(res.get("error", "Schrift-Import fehlgeschlagen.")), true)
		return
	_populate_font_options()
	var st := _get_selected_style()
	if not st.is_empty():
		st["dialog_font_id"] = str(res["font_id"])
		ProjectManager.mark_dirty()
		_refresh_detail()
	ProjectManager.status_message.emit("✓ Eigene Schrift importiert (%s) – jetzt in allen Auswahlfeldern verfügbar!" % str(res["name"]), false)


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
