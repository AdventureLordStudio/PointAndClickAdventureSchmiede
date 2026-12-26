extends Control

## Kinderleichter Ein-Fenster-Popup-Editor für:
## - Prolog (mode = "prolog")
## - Epilog (mode = "epilog")
## - Einzeln gespeicherte & direkt testbare Zwischensequenzen (mode = "cutscene")

signal test_sequence_requested(seq_data: Dictionary)

const MAX_UNDO := 60

@onready var title_label: Label = %TitleLabel
@onready var undo_btn: Button = %SeqUndoBtn
@onready var redo_btn: Button = %SeqRedoBtn
@onready var test_this_seq_btn: Button = %TestThisSeqBtn
@onready var cutscene_picker_row: HBoxContainer = %CutscenePickerRow
@onready var seq_select_option: OptionButton = %SeqSelectOption
@onready var new_seq_name_edit: LineEdit = %NewSeqNameEdit
@onready var add_seq_btn: Button = %AddSeqBtn
@onready var del_seq_btn: Button = %DelSeqBtn
@onready var music_lbl: Label = %MusicLbl
@onready var music_path_edit: LineEdit = %MusicPathEdit
@onready var browse_music_btn: Button = %BrowseMusicBtn
@onready var step_list: ItemList = %StepList
@onready var add_step_btn: Button = %AddStepBtn
@onready var move_up_btn: Button = %MoveUpBtn
@onready var move_down_btn: Button = %MoveDownBtn
@onready var del_step_btn: Button = %DelStepBtn

@onready var step_image_edit: LineEdit = %StepImageEdit
@onready var browse_img_btn: Button = %BrowseImgBtn
@onready var step_text_edit: TextEdit = %StepTextEdit
@onready var show_bar_check: CheckBox = %ShowBarCheck
@onready var step_font_option: OptionButton = %StepFontOption
@onready var step_font_size_spin: SpinBox = %StepFontSizeSpin
@onready var step_text_color_btn: ColorPickerButton = %StepTextColorBtn
@onready var step_outline_color_btn: ColorPickerButton = %StepOutlineColorBtn
@onready var step_outline_size_spin: SpinBox = %StepOutlineSizeSpin
@onready var advance_mode_option: OptionButton = %AdvanceModeOption
@onready var duration_spin: SpinBox = %DurationSpin
@onready var cutscene_extras_box: VBoxContainer = %CutsceneExtrasBox
@onready var step_audio_edit: LineEdit = %StepAudioEdit
@onready var browse_step_audio_btn: Button = %BrowseStepAudioBtn
@onready var step_change_room_option: OptionButton = %StepChangeRoomOption
@onready var step_char_option: OptionButton = %StepCharOption
@onready var step_char_x_spin: SpinBox = %StepCharXSpin
@onready var step_char_y_spin: SpinBox = %StepCharYSpin
@onready var step_char_facing_option: OptionButton = %StepCharFacingOption
@onready var info_label: Label = %InfoLabel
@onready var image_dialog: FileDialog = %ImageFileDialog
@onready var audio_dialog: FileDialog = %AudioFileDialog

var mode: String = "prolog" # "prolog", "epilog", "cutscene"
var chapter_id: String = "chap_01"
var active_cutscene_id: String = ""
var _selected_step_idx: int = -1
var _syncing: bool = false
var _audio_target: String = "music" # "music" or "step_audio"
var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []


func _ready() -> void:
	AppTheme.style_primary_button(test_this_seq_btn)
	_populate_static_options()

	undo_btn.pressed.connect(undo_edit)
	redo_btn.pressed.connect(redo_edit)
	test_this_seq_btn.pressed.connect(func() -> void:
		var seq := _get_active_sequence()
		if not seq.is_empty():
			test_sequence_requested.emit(seq.duplicate(true))
	)
	seq_select_option.item_selected.connect(func(idx: int) -> void:
		if _syncing or idx < 0:
			return
		active_cutscene_id = str(seq_select_option.get_item_metadata(idx))
		_selected_step_idx = 0
		_refresh_step_list()
	)
	add_seq_btn.pressed.connect(_on_add_named_cutscene)
	del_seq_btn.pressed.connect(_on_delete_named_cutscene)
	browse_music_btn.pressed.connect(func() -> void:
		_audio_target = "music"
		audio_dialog.popup_centered(Vector2i(780, 520))
	)
	browse_step_audio_btn.pressed.connect(func() -> void:
		_audio_target = "step_audio"
		audio_dialog.popup_centered(Vector2i(780, 520))
	)
	browse_img_btn.pressed.connect(func() -> void: image_dialog.popup_centered(Vector2i(780, 520)))
	image_dialog.file_selected.connect(_on_image_selected)
	audio_dialog.file_selected.connect(_on_audio_selected)

	step_list.item_selected.connect(func(idx: int) -> void:
		_selected_step_idx = idx
		_refresh_step_detail()
	)
	add_step_btn.pressed.connect(_on_add_step)
	move_up_btn.pressed.connect(func() -> void: _move_step(-1))
	move_down_btn.pressed.connect(func() -> void: _move_step(1))
	del_step_btn.pressed.connect(_on_delete_step)

	music_path_edit.text_changed.connect(func(_t: String) -> void: _apply_music_change())
	step_image_edit.text_changed.connect(func(_t: String) -> void: _apply_step_changes())
	step_text_edit.text_changed.connect(_apply_step_changes)
	show_bar_check.toggled.connect(func(_v: bool) -> void: _apply_step_changes())
	step_font_option.item_selected.connect(func(_i: int) -> void: _apply_step_changes())
	step_font_size_spin.value_changed.connect(func(_v: float) -> void: _apply_step_changes())
	step_text_color_btn.color_changed.connect(func(_c: Color) -> void: _apply_step_changes())
	step_outline_color_btn.color_changed.connect(func(_c: Color) -> void: _apply_step_changes())
	step_outline_size_spin.value_changed.connect(func(_v: float) -> void: _apply_step_changes())
	advance_mode_option.item_selected.connect(func(_i: int) -> void: _apply_step_changes())
	duration_spin.value_changed.connect(func(_v: float) -> void: _apply_step_changes())
	step_audio_edit.text_changed.connect(func(_t: String) -> void: _apply_step_changes())
	step_change_room_option.item_selected.connect(func(_i: int) -> void: _apply_step_changes())
	step_char_option.item_selected.connect(func(_i: int) -> void: _apply_step_changes())
	step_char_x_spin.value_changed.connect(func(_v: float) -> void: _apply_step_changes())
	step_char_y_spin.value_changed.connect(func(_v: float) -> void: _apply_step_changes())
	step_char_facing_option.item_selected.connect(func(_i: int) -> void: _apply_step_changes())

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


func setup_mode(p_mode: String, p_chapter_id: String = "chap_01") -> void:
	mode = p_mode
	chapter_id = p_chapter_id if not p_chapter_id.is_empty() else "chap_01"
	_undo_stack.clear()
	_redo_stack.clear()
	refresh_from_project()


func _populate_static_options() -> void:
	advance_mode_option.clear()
	advance_mode_option.add_item("Weiter per Klick (Weiter-Button)")
	advance_mode_option.set_item_metadata(0, "click")
	advance_mode_option.add_item("Automatisch nach Zeit")
	advance_mode_option.set_item_metadata(1, "timer")
	advance_mode_option.add_item("Per Klick ODER nach Zeit")
	advance_mode_option.set_item_metadata(2, "both")

	step_char_facing_option.clear()
	for f in [["front", "Vorne"], ["back", "Hinten"], ["left", "Links"], ["right", "Rechts"]]:
		step_char_facing_option.add_item(str(f[1]))
		step_char_facing_option.set_item_metadata(step_char_facing_option.item_count - 1, str(f[0]))


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	var bundle := ProjectManager.current_bundle
	cutscene_picker_row.visible = (mode == "cutscene")
	cutscene_extras_box.visible = (mode == "cutscene")
	if mode == "prolog":
		title_label.text = "Prolog bearbeiten"
		music_lbl.text = "Titelmusik:"
		test_this_seq_btn.text = "▶ Diesen Prolog testen"
	elif mode == "epilog":
		title_label.text = "Epilog bearbeiten"
		music_lbl.text = "Abschlussmusik:"
		test_this_seq_btn.text = "▶ Diesen Epilog testen"
	else:
		title_label.text = "Zwischensequenzen (<projekt>/cutscenes/<name>.json)"
		music_lbl.text = "Sequenz-Musik:"
		test_this_seq_btn.text = "▶ Diese Zwischensequenz testen"

	_syncing = true
	step_font_option.clear()
	for fe in FontManager.get_all_fonts(bundle):
		var idx := step_font_option.item_count
		step_font_option.add_item("%s (%s)" % [str(fe["name"]), str(fe.get("category_label", ""))])
		step_font_option.set_item_metadata(idx, str(fe["id"]))

	step_change_room_option.clear()
	step_change_room_option.add_item("(Kein Raumwechsel)")
	step_change_room_option.set_item_metadata(0, "")
	var rooms: Dictionary = bundle.get("rooms", {})
	var rkeys := rooms.keys()
	rkeys.sort()
	for rk in rkeys:
		var idx2 := step_change_room_option.item_count
		step_change_room_option.add_item(str(rooms[rk].get("name", rk)))
		step_change_room_option.set_item_metadata(idx2, str(rk))

	step_char_option.clear()
	step_char_option.add_item("(Keine Figur einblenden)")
	step_char_option.set_item_metadata(0, "")
	for ch in CharacterDocument.get_characters(bundle):
		var idx3 := step_char_option.item_count
		step_char_option.add_item(str(ch.get("name", ch["id"])))
		step_char_option.set_item_metadata(idx3, str(ch["id"]))

	if mode == "cutscene":
		var map := StorySequenceDocument.get_named_cutscenes(bundle)
		if map.is_empty():
			var created := StorySequenceDocument.create_named_cutscene(bundle, "Erste Sequenz")
			active_cutscene_id = str(created["id"])
		seq_select_option.clear()
		var skeys := map.keys()
		skeys.sort()
		var sel_i := 0
		for si in range(skeys.size()):
			var sid := str(skeys[si])
			seq_select_option.add_item("%s (%s.json)" % [str(map[sid].get("name", sid)), sid])
			seq_select_option.set_item_metadata(si, sid)
			if sid == active_cutscene_id:
				sel_i = si
		if seq_select_option.item_count > 0:
			seq_select_option.select(sel_i)
			active_cutscene_id = str(seq_select_option.get_item_metadata(sel_i))
	_syncing = false

	_refresh_step_list()
	_update_undo_buttons()


func _get_active_sequence() -> Dictionary:
	if not ProjectManager.is_project_open:
		return {}
	var bundle := ProjectManager.current_bundle
	if mode == "prolog":
		return StorySequenceDocument.get_chapter_prolog(bundle, chapter_id)
	if mode == "epilog":
		return StorySequenceDocument.get_chapter_epilog(bundle, chapter_id)
	return StorySequenceDocument.find_named_cutscene(bundle, active_cutscene_id)


func _push_undo() -> void:
	var seq := _get_active_sequence()
	if seq.is_empty():
		return
	_undo_stack.append(seq.duplicate(true))
	while _undo_stack.size() > MAX_UNDO:
		_undo_stack.pop_front()
	_redo_stack.clear()
	_update_undo_buttons()


func undo_edit() -> bool:
	if _undo_stack.is_empty() or not ProjectManager.is_project_open:
		return false
	var cur := _get_active_sequence()
	_redo_stack.append(cur.duplicate(true))
	var prev: Dictionary = _undo_stack.pop_back()
	_replace_active_sequence(prev)
	_refresh_step_list()
	_update_undo_buttons()
	return true


func redo_edit() -> bool:
	if _redo_stack.is_empty() or not ProjectManager.is_project_open:
		return false
	var cur := _get_active_sequence()
	_undo_stack.append(cur.duplicate(true))
	var nxt: Dictionary = _redo_stack.pop_back()
	_replace_active_sequence(nxt)
	_refresh_step_list()
	_update_undo_buttons()
	return true


func _replace_active_sequence(data: Dictionary) -> void:
	var ss := StorySequenceDocument.ensure_story_data(ProjectManager.current_bundle)
	if mode == "prolog":
		ss["prologs"][chapter_id] = data
	elif mode == "epilog":
		ss["epilogs"][chapter_id] = data
	else:
		ss["named_cutscenes"][active_cutscene_id] = data
	ProjectManager.mark_dirty()


func _update_undo_buttons() -> void:
	undo_btn.disabled = _undo_stack.is_empty()
	redo_btn.disabled = _redo_stack.is_empty()


func _refresh_step_list() -> void:
	var seq := _get_active_sequence()
	_syncing = true
	step_list.clear()
	music_path_edit.text = str(seq.get("music_file", ""))
	var steps: Array = seq.get("steps", [])
	for i in range(steps.size()):
		var st: Dictionary = steps[i]
		var preview := str(st.get("text", "")).replace("\n", " ").strip_edges()
		if preview.length() > 34:
			preview = preview.substr(0, 34) + "…"
		step_list.add_item("%d. %s" % [i + 1, preview if not preview.is_empty() else "(Leere Zeile)"])
	if steps.is_empty():
		_selected_step_idx = -1
	else:
		_selected_step_idx = clampi(_selected_step_idx, 0, steps.size() - 1)
		step_list.select(_selected_step_idx)
	_syncing = false
	_refresh_step_detail()


func _refresh_step_detail() -> void:
	var seq := _get_active_sequence()
	var steps: Array = seq.get("steps", [])
	var valid := (_selected_step_idx >= 0 and _selected_step_idx < steps.size())
	%DetailVBox.visible = valid
	if not valid:
		return
	var st: Dictionary = steps[_selected_step_idx]
	_syncing = true
	step_image_edit.text = str(st.get("image", ""))
	step_text_edit.text = str(st.get("text", ""))
	show_bar_check.button_pressed = bool(st.get("show_text_bar", true))
	var fid := str(st.get("font_id", FontManager.DEFAULT_DIALOG_FONT_ID))
	for i in range(step_font_option.item_count):
		if str(step_font_option.get_item_metadata(i)) == fid:
			step_font_option.select(i)
			break
	step_font_size_spin.value = int(st.get("font_size", 22))
	step_text_color_btn.color = Color.html(str(st.get("text_color", "#FFFFFF")))
	step_outline_color_btn.color = Color.html(str(st.get("outline_color", "#000000")))
	step_outline_size_spin.value = int(st.get("outline_size", 3))
	var adv := str(st.get("advance_mode", "click"))
	for i in range(advance_mode_option.item_count):
		if str(advance_mode_option.get_item_metadata(i)) == adv:
			advance_mode_option.select(i)
			break
	duration_spin.value = float(st.get("duration_sec", 4.0))
	step_audio_edit.text = str(st.get("audio_file", ""))
	var crid := str(st.get("change_room_id", ""))
	step_change_room_option.select(0)
	for i in range(step_change_room_option.item_count):
		if str(step_change_room_option.get_item_metadata(i)) == crid:
			step_change_room_option.select(i)
			break
	var parts: Array = st.get("participants", [])
	step_char_option.select(0)
	if not parts.is_empty() and typeof(parts[0]) == TYPE_DICTIONARY:
		var p0: Dictionary = parts[0]
		var pcid := str(p0.get("character_id", ""))
		for i in range(step_char_option.item_count):
			if str(step_char_option.get_item_metadata(i)) == pcid:
				step_char_option.select(i)
				break
		var pos_a: Array = p0.get("position", [480, 580])
		step_char_x_spin.value = float(pos_a[0]) if pos_a.size() >= 2 else 480.0
		step_char_y_spin.value = float(pos_a[1]) if pos_a.size() >= 2 else 580.0
		var fac := str(p0.get("facing", "front"))
		for i in range(step_char_facing_option.item_count):
			if str(step_char_facing_option.get_item_metadata(i)) == fac:
				step_char_facing_option.select(i)
				break
	_syncing = false


func _on_add_step() -> void:
	var seq := _get_active_sequence()
	if seq.is_empty():
		return
	_push_undo()
	StorySequenceDocument.add_step(seq, "Neue Zeile %d …" % ((seq.get("steps", []) as Array).size() + 1))
	_selected_step_idx = (seq["steps"] as Array).size() - 1
	ProjectManager.mark_dirty()
	_refresh_step_list()


func _move_step(delta: int) -> void:
	var seq := _get_active_sequence()
	if seq.is_empty():
		return
	_push_undo()
	if StorySequenceDocument.move_step(seq, _selected_step_idx, delta):
		_selected_step_idx += delta
		ProjectManager.mark_dirty()
		_refresh_step_list()


func _on_delete_step() -> void:
	var seq := _get_active_sequence()
	if seq.is_empty() or _selected_step_idx < 0:
		return
	_push_undo()
	StorySequenceDocument.remove_step(seq, _selected_step_idx)
	ProjectManager.mark_dirty()
	_refresh_step_list()


func _on_add_named_cutscene() -> void:
	var seq := StorySequenceDocument.create_named_cutscene(ProjectManager.current_bundle, new_seq_name_edit.text)
	new_seq_name_edit.text = ""
	active_cutscene_id = str(seq["id"])
	_selected_step_idx = 0
	ProjectManager.mark_dirty()
	refresh_from_project()
	info_label.text = "Neue Zwischensequenz „%s“ angelegt (wird als cutscenes/%s.json gespeichert)." % [str(seq["name"]), active_cutscene_id]


func _on_delete_named_cutscene() -> void:
	if active_cutscene_id.is_empty():
		return
	StorySequenceDocument.delete_named_cutscene(ProjectManager.current_bundle, active_cutscene_id)
	active_cutscene_id = ""
	ProjectManager.mark_dirty()
	refresh_from_project()


func _apply_music_change() -> void:
	if _syncing:
		return
	var seq := _get_active_sequence()
	if not seq.is_empty():
		seq["music_file"] = music_path_edit.text.strip_edges()
		ProjectManager.mark_dirty()


func _apply_step_changes() -> void:
	if _syncing:
		return
	var seq := _get_active_sequence()
	var steps: Array = seq.get("steps", [])
	if _selected_step_idx < 0 or _selected_step_idx >= steps.size():
		return
	var st: Dictionary = steps[_selected_step_idx]
	st["image"] = step_image_edit.text.strip_edges()
	st["text"] = step_text_edit.text
	st["show_text_bar"] = show_bar_check.button_pressed
	if step_font_option.selected >= 0:
		st["font_id"] = str(step_font_option.get_item_metadata(step_font_option.selected))
	st["font_size"] = int(step_font_size_spin.value)
	st["text_color"] = "#" + step_text_color_btn.color.to_html(false).to_upper()
	st["outline_color"] = "#" + step_outline_color_btn.color.to_html(false).to_upper()
	st["outline_size"] = int(step_outline_size_spin.value)
	if advance_mode_option.selected >= 0:
		st["advance_mode"] = str(advance_mode_option.get_item_metadata(advance_mode_option.selected))
	st["duration_sec"] = float(duration_spin.value)
	st["audio_file"] = step_audio_edit.text.strip_edges()
	if step_change_room_option.selected >= 0:
		st["change_room_id"] = str(step_change_room_option.get_item_metadata(step_change_room_option.selected))
	if step_char_option.selected > 0:
		var pcid := str(step_char_option.get_item_metadata(step_char_option.selected))
		var fac := str(step_char_facing_option.get_item_metadata(step_char_facing_option.selected)) if step_char_facing_option.selected >= 0 else "front"
		st["participants"] = [{
			"character_id": pcid,
			"name": step_char_option.get_item_text(step_char_option.selected),
			"position": [roundf(step_char_x_spin.value), roundf(step_char_y_spin.value)],
			"facing": fac,
		}]
	else:
		st["participants"] = []
	ProjectManager.mark_dirty()
	var preview := step_text_edit.text.replace("\n", " ").strip_edges()
	if preview.length() > 34:
		preview = preview.substr(0, 34) + "…"
	step_list.set_item_text(_selected_step_idx, "%d. %s" % [_selected_step_idx + 1, preview if not preview.is_empty() else "(Leere Zeile)"])


func _on_image_selected(file_path: String) -> void:
	var pdir := ProjectManager.get_project_dir()
	if pdir.is_empty():
		step_image_edit.text = file_path
		_apply_step_changes()
		return
	var imp := ImageAssetLoader.import_into_project(file_path, pdir, "assets/backgrounds")
	if imp["ok"]:
		step_image_edit.text = str(imp["relative_path"])
		_apply_step_changes()
		info_label.text = "Bild für diese Zeile geladen: %s" % str(imp["relative_path"])


func _on_audio_selected(file_path: String) -> void:
	var pdir := ProjectManager.get_project_dir()
	var rel := file_path
	if not pdir.is_empty():
		var target_sub := "audio/music" if _audio_target == "music" else "assets/audio/effekte"
		var dst_dir := pdir.path_join(target_sub)
		DirAccess.make_dir_recursive_absolute(dst_dir)
		var fn := IdGenerator.slugify(file_path.get_file().get_basename()) + "." + file_path.get_extension().to_lower()
		DirAccess.copy_absolute(file_path, dst_dir.path_join(fn))
		rel = target_sub.path_join(fn)
	if _audio_target == "music":
		music_path_edit.text = rel
		_apply_music_change()
	else:
		step_audio_edit.text = rel
		_apply_step_changes()
	info_label.text = "Audio übernommen: %s" % rel
