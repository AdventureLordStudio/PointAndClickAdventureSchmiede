extends Control

## Startmenü-Popup (NUR für den Player, rein datengetrieben in <projekt>/startmenu.json).

@onready var undo_btn: Button = %SmUndoBtn
@onready var redo_btn: Button = %SmRedoBtn
@onready var title_edit: LineEdit = %SmTitleEdit
@onready var title_color_btn: ColorPickerButton = %SmTitleColorBtn
@onready var sub_edit: LineEdit = %SubEdit
@onready var bg_image_edit: LineEdit = %SmBgImageEdit
@onready var browse_bg_btn: Button = %SmBrowseBgBtn
@onready var bg_color_btn: ColorPickerButton = %SmBgColorBtn
@onready var walk_speed_check: CheckBox = %WalkSpeedCheck
@onready var btn_new_edit: LineEdit = %BtnNewEdit
@onready var btn_load_edit: LineEdit = %BtnLoadEdit
@onready var btn_quit_edit: LineEdit = %BtnQuitEdit
@onready var btn_bg_color: ColorPickerButton = %BtnBgColor
@onready var btn_text_color: ColorPickerButton = %BtnTextColor
@onready var btn_border_color: ColorPickerButton = %BtnBorderColor
@onready var layout_option: OptionButton = %LayoutOption
@onready var offset_x_spin: SpinBox = %OffsetXSpin
@onready var offset_y_spin: SpinBox = %OffsetYSpin
@onready var add_sm_chap_btn: Button = %AddSmChapterBtn
@onready var chapters_box: VBoxContainer = %SmChaptersListBox
@onready var info_label: Label = %SmInfoLabel
@onready var bg_dialog: FileDialog = %SmBgDialog

var _syncing: bool = false
var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []


func _ready() -> void:
	layout_option.clear()
	layout_option.add_item("Mittig", 0)
	layout_option.add_item("Links", 1)
	layout_option.add_item("Rechts", 2)

	undo_btn.pressed.connect(undo_edit)
	redo_btn.pressed.connect(redo_edit)
	browse_bg_btn.pressed.connect(func() -> void: bg_dialog.popup_centered(Vector2i(780, 520)))
	bg_dialog.file_selected.connect(_on_bg_selected)
	add_sm_chap_btn.pressed.connect(_on_add_chapter_entry)

	for le in [title_edit, sub_edit, bg_image_edit, btn_new_edit, btn_load_edit, btn_quit_edit]:
		(le as LineEdit).text_changed.connect(func(_t: String) -> void: _save_fields())
	for cp in [title_color_btn, bg_color_btn, btn_bg_color, btn_text_color, btn_border_color]:
		(cp as ColorPickerButton).color_changed.connect(func(_c: Color) -> void: _save_fields())
	walk_speed_check.toggled.connect(func(_v: bool) -> void: _save_fields())
	layout_option.item_selected.connect(func(_i: int) -> void: _save_fields())
	offset_x_spin.value_changed.connect(func(_v: float) -> void: _save_fields())
	offset_y_spin.value_changed.connect(func(_v: float) -> void: _save_fields())

	refresh_from_project()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed and event.keycode == KEY_Z:
			undo_edit()
			get_viewport().set_input_as_handled()
		elif event.ctrl_pressed and event.keycode == KEY_Y:
			redo_edit()
			get_viewport().set_input_as_handled()


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	var sm := StartMenuDocument.ensure_startmenu(ProjectManager.current_bundle)
	_syncing = true
	title_edit.text = str(sm.get("title_text", ""))
	title_color_btn.color = Color.html(str(sm.get("title_color", "#FBBF24")))
	sub_edit.text = str(sm.get("subtitle_text", ""))
	bg_image_edit.text = str(sm.get("background_image", ""))
	bg_color_btn.color = Color.html(str(sm.get("background_color", "#111827")))
	walk_speed_check.button_pressed = bool(sm.get("show_walk_speed_option", true))

	var bt: Dictionary = sm.get("button_texts", {})
	btn_new_edit.text = str(bt.get("new_game", "Neues Spiel starten"))
	btn_load_edit.text = str(bt.get("load_game", "Spielstand laden"))
	btn_quit_edit.text = str(bt.get("quit", "Beenden"))

	var bc: Dictionary = sm.get("button_colors", {})
	btn_bg_color.color = Color.html(str(bc.get("bg_color", "#252D3D")))
	btn_text_color.color = Color.html(str(bc.get("text_color", "#F3F4F6")))
	btn_border_color.color = Color.html(str(bc.get("border_color", "#F59E0B")))

	var bp: Dictionary = sm.get("button_positions", {})
	var lay := str(bp.get("layout", "center"))
	layout_option.select(1 if lay == "left" else (2 if lay == "right" else 0))
	offset_x_spin.value = int(bp.get("offset_x", 0))
	offset_y_spin.value = int(bp.get("offset_y", 0))
	_syncing = false
	_rebuild_chapter_rows()
	_update_undo_btns()


func _push_undo() -> void:
	if not ProjectManager.is_project_open:
		return
	var sm := StartMenuDocument.ensure_startmenu(ProjectManager.current_bundle)
	_undo_stack.append(sm.duplicate(true))
	while _undo_stack.size() > 60:
		_undo_stack.pop_front()
	_redo_stack.clear()
	_update_undo_btns()


func undo_edit() -> bool:
	if _undo_stack.is_empty() or not ProjectManager.is_project_open:
		return false
	_redo_stack.append(StartMenuDocument.ensure_startmenu(ProjectManager.current_bundle).duplicate(true))
	ProjectManager.current_bundle["startmenu"] = _undo_stack.pop_back()
	ProjectManager.mark_dirty()
	refresh_from_project()
	return true


func redo_edit() -> bool:
	if _redo_stack.is_empty() or not ProjectManager.is_project_open:
		return false
	_undo_stack.append(StartMenuDocument.ensure_startmenu(ProjectManager.current_bundle).duplicate(true))
	ProjectManager.current_bundle["startmenu"] = _redo_stack.pop_back()
	ProjectManager.mark_dirty()
	refresh_from_project()
	return true


func _update_undo_btns() -> void:
	undo_btn.disabled = _undo_stack.is_empty()
	redo_btn.disabled = _redo_stack.is_empty()


func _save_fields() -> void:
	if _syncing or not ProjectManager.is_project_open:
		return
	var sm := StartMenuDocument.ensure_startmenu(ProjectManager.current_bundle)
	sm["title_text"] = title_edit.text
	sm["title_color"] = "#" + title_color_btn.color.to_html(false).to_upper()
	sm["subtitle_text"] = sub_edit.text
	sm["background_image"] = bg_image_edit.text.strip_edges()
	sm["background_color"] = "#" + bg_color_btn.color.to_html(false).to_upper()
	sm["show_walk_speed_option"] = walk_speed_check.button_pressed
	sm["button_texts"]["new_game"] = btn_new_edit.text
	sm["button_texts"]["load_game"] = btn_load_edit.text
	sm["button_texts"]["quit"] = btn_quit_edit.text
	sm["button_colors"]["bg_color"] = "#" + btn_bg_color.color.to_html(false).to_upper()
	sm["button_colors"]["text_color"] = "#" + btn_text_color.color.to_html(false).to_upper()
	sm["button_colors"]["border_color"] = "#" + btn_border_color.color.to_html(false).to_upper()
	var lays := ["center", "left", "right"]
	sm["button_positions"]["layout"] = lays[clampi(layout_option.selected, 0, 2)]
	sm["button_positions"]["offset_x"] = int(offset_x_spin.value)
	sm["button_positions"]["offset_y"] = int(offset_y_spin.value)
	ProjectManager.mark_dirty()


func _rebuild_chapter_rows() -> void:
	for c in chapters_box.get_children():
		chapters_box.remove_child(c)
		c.queue_free()
	var sm := StartMenuDocument.ensure_startmenu(ProjectManager.current_bundle)
	var list: Array = sm.get("chapters", [])
	for i in range(list.size()):
		var entry: Dictionary = list[i]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var name_ed := LineEdit.new()
		name_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_ed.text = str(entry.get("label", "Kapitel %d" % (i + 1)))
		var idx_ref := i
		name_ed.text_changed.connect(func(t: String) -> void:
			entry["label"] = t
			ProjectManager.mark_dirty()
		)
		row.add_child(name_ed)

		var prolog_cb := CheckBox.new()
		prolog_cb.text = "Mit Prolog"
		prolog_cb.button_pressed = bool(entry.get("allow_prolog_start", true))
		prolog_cb.toggled.connect(func(v: bool) -> void:
			entry["allow_prolog_start"] = v
			ProjectManager.mark_dirty()
		)
		row.add_child(prolog_cb)

		var load_cb := CheckBox.new()
		load_cb.text = "Laden"
		load_cb.button_pressed = bool(entry.get("allow_load_save", true))
		load_cb.toggled.connect(func(v: bool) -> void:
			entry["allow_load_save"] = v
			ProjectManager.mark_dirty()
		)
		row.add_child(load_cb)

		var del_btn := Button.new()
		del_btn.text = "Entfernen"
		del_btn.pressed.connect(func() -> void:
			_push_undo()
			list.remove_at(idx_ref)
			ProjectManager.mark_dirty()
			_rebuild_chapter_rows()
		)
		row.add_child(del_btn)
		chapters_box.add_child(row)


func _on_add_chapter_entry() -> void:
	_push_undo()
	var sm := StartMenuDocument.ensure_startmenu(ProjectManager.current_bundle)
	var list: Array = sm["chapters"]
	var n := list.size() + 1
	list.append({
		"chapter_id": "chap_%02d" % n,
		"label": "Kapitel %d" % n,
		"allow_prolog_start": true,
		"allow_load_save": true,
	})
	ProjectManager.mark_dirty()
	_rebuild_chapter_rows()


func _on_bg_selected(file_path: String) -> void:
	_push_undo()
	var pdir := ProjectManager.get_project_dir()
	if not pdir.is_empty():
		var imp := ImageAssetLoader.import_into_project(file_path, pdir, "assets/ui")
		if imp["ok"]:
			bg_image_edit.text = str(imp["relative_path"])
			_save_fields()
			info_label.text = "Startmenü-Hintergrund gespeichert: %s" % str(imp["relative_path"])
			return
	bg_image_edit.text = file_path
	_save_fields()
