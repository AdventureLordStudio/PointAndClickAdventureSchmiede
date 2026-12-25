extends Control

## Deutscher Rätselleditor (Stufe 6).
## Unterstützt Reihenfolge-Rätsel (inkl. automatischer Regelkonflikt-Warnung ohne
## eigenmächtige Änderung) sowie Sockel-/Kristallrätsel (2 groß + 5 klein).

@onready var puzzle_list_box: VBoxContainer = %PuzzleListBox
@onready var add_seq_btn: Button = %AddSeqButton
@onready var add_sock_btn: Button = %AddSockButton
@onready var preset_pillars_btn: Button = %PresetPillarsButton
@onready var preset_crystals_btn: Button = %PresetCrystalsButton
@onready var del_puzzle_btn: Button = %DelPuzzleButton
@onready var editor_scroll: ScrollContainer = %EditorScroll
@onready var empty_label: Label = %EmptyLabel

@onready var puzzle_name_input: LineEdit = %PuzzleNameInput
@onready var room_option: OptionButton = %RoomOption
@onready var solved_flag_input: LineEdit = %SolvedFlagInput

@onready var seq_card: PanelContainer = %SeqCard
@onready var seq_display_label: Label = %SeqDisplayLabel
@onready var add_left_btn: Button = %AddLeftButton
@onready var add_right_btn: Button = %AddRightButton
@onready var pop_step_btn: Button = %PopStepButton
@onready var clear_seq_btn: Button = %ClearSeqButton
@onready var max_run_spin: SpinBox = %MaxRunSpin
@onready var conflict_warning_label: Label = %ConflictWarningLabel
@onready var clue_flags_input: LineEdit = %ClueFlagsInput
@onready var miss_fb1_input: LineEdit = %MissFb1Input
@onready var miss_fb2_input: LineEdit = %MissFb2Input

@onready var sock_card: PanelContainer = %SockCard
@onready var socket_list_box: VBoxContainer = %SocketListBox
@onready var add_large_sock_btn: Button = %AddLargeSockButton
@onready var add_small_sock_btn: Button = %AddSmallSockButton
@onready var lock_correct_check: CheckBox = %LockCorrectCheck
@onready var remove_wrong_check: CheckBox = %RemoveWrongCheck
@onready var fade_solve_check: CheckBox = %FadeSolveCheck
@onready var fb_wrong_size_input: LineEdit = %FbWrongSizeInput
@onready var fb_wrong_sock_input: LineEdit = %FbWrongSockInput
@onready var fb_correct_sock_input: LineEdit = %FbCorrectSockInput
@onready var fb_all_solved_input: LineEdit = %FbAllSolvedInput
@onready var door_id_input: LineEdit = %DoorIdInput
@onready var variant_input: LineEdit = %VariantInput

@onready var save_btn: Button = %SavePuzzlesButton
@onready var feedback_label: Label = %FeedbackLabel

var _selected_puzzle_id: String = ""
var _room_ids: Array[String] = []
var _updating_ui: bool = false


func _ready() -> void:
	AppTheme.style_primary_button(save_btn)
	add_seq_btn.pressed.connect(func() -> void: _create_puzzle("sequence", false))
	add_sock_btn.pressed.connect(func() -> void: _create_puzzle("socket_match", false))
	preset_pillars_btn.pressed.connect(func() -> void: _create_puzzle("sequence", true))
	preset_crystals_btn.pressed.connect(func() -> void: _create_puzzle("socket_match", true))
	del_puzzle_btn.pressed.connect(_on_delete_puzzle)
	save_btn.pressed.connect(func() -> void: ProjectManager.save_current_project())

	add_left_btn.pressed.connect(func() -> void: _append_seq_step("left"))
	add_right_btn.pressed.connect(func() -> void: _append_seq_step("right"))
	pop_step_btn.pressed.connect(_pop_seq_step)
	clear_seq_btn.pressed.connect(_clear_seq)
	add_large_sock_btn.pressed.connect(func() -> void: _add_socket_pair("large"))
	add_small_sock_btn.pressed.connect(func() -> void: _add_socket_pair("small"))

	var apply := func(_unused: Variant = null) -> void: _apply_props()
	puzzle_name_input.text_changed.connect(apply)
	room_option.item_selected.connect(apply)
	solved_flag_input.text_changed.connect(apply)
	max_run_spin.value_changed.connect(apply)
	clue_flags_input.text_changed.connect(apply)
	miss_fb1_input.text_changed.connect(apply)
	miss_fb2_input.text_changed.connect(apply)
	lock_correct_check.toggled.connect(apply)
	remove_wrong_check.toggled.connect(apply)
	fade_solve_check.toggled.connect(apply)
	fb_wrong_size_input.text_changed.connect(apply)
	fb_wrong_sock_input.text_changed.connect(apply)
	fb_correct_sock_input.text_changed.connect(apply)
	fb_all_solved_input.text_changed.connect(apply)
	door_id_input.text_changed.connect(apply)
	variant_input.text_changed.connect(apply)

	refresh_from_project()


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	_refresh_room_dropdown()
	var list := PuzzleDocument.get_puzzles(ProjectManager.current_bundle)
	if not list.is_empty() and PuzzleDocument.find_puzzle(ProjectManager.current_bundle, _selected_puzzle_id).is_empty():
		_selected_puzzle_id = str(list[0]["id"])
	elif list.is_empty():
		_selected_puzzle_id = ""
	_rebuild_puzzle_list()
	_load_selected_puzzle()


func _refresh_room_dropdown() -> void:
	room_option.clear()
	_room_ids.clear()
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	for rid in rooms.keys():
		room_option.add_item(str(rooms[rid].get("name", rid)))
		_room_ids.append(str(rid))
	if _room_ids.is_empty():
		room_option.add_item("(Kein Raum)")
		_room_ids.append("")


func _rebuild_puzzle_list() -> void:
	for c in puzzle_list_box.get_children():
		c.queue_free()
	for p in PuzzleDocument.get_puzzles(ProjectManager.current_bundle):
		var btn := Button.new()
		btn.toggle_mode = true
		btn.button_pressed = (str(p["id"]) == _selected_puzzle_id)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var tag := "Reihenfolge" if str(p["type"]) == "sequence" else "Sockel"
		btn.text = "%s [%s]" % [str(p["name"]), tag]
		var pid := str(p["id"])
		btn.pressed.connect(func() -> void:
			_selected_puzzle_id = pid
			_rebuild_puzzle_list()
			_load_selected_puzzle()
		)
		puzzle_list_box.add_child(btn)
	del_puzzle_btn.disabled = _selected_puzzle_id.is_empty()


func _load_selected_puzzle() -> void:
	var p := PuzzleDocument.find_puzzle(ProjectManager.current_bundle, _selected_puzzle_id)
	var has_p := not p.is_empty()
	editor_scroll.visible = has_p
	empty_label.visible = not has_p
	if not has_p:
		return

	PuzzleDocument.ensure_puzzle_defaults(p)
	_updating_ui = true
	puzzle_name_input.text = str(p["name"])
	var r_idx := _room_ids.find(str(p.get("room_id", "")))
	room_option.select(r_idx if r_idx >= 0 else 0)
	solved_flag_input.text = str(p.get("solved_flag", ""))

	var is_seq := (str(p["type"]) == "sequence")
	seq_card.visible = is_seq
	sock_card.visible = not is_seq

	if is_seq:
		max_run_spin.value = float(p.get("max_consecutive_per_element", 3))
		var clues: Array = p.get("required_clue_flags", [])
		var clue_strs: PackedStringArray = PackedStringArray()
		for fl in clues:
			clue_strs.append(str(fl))
		clue_flags_input.text = ", ".join(clue_strs)
		var fbs: Array = p.get("missing_clue_feedbacks", [])
		miss_fb1_input.text = str(fbs[0]) if fbs.size() >= 1 else ""
		miss_fb2_input.text = str(fbs[1]) if fbs.size() >= 2 else ""
		_refresh_sequence_view(p)
	else:
		lock_correct_check.button_pressed = bool(p.get("lock_on_correct", true))
		remove_wrong_check.button_pressed = bool(p.get("allow_remove_on_wrong", true))
		fade_solve_check.button_pressed = bool(p.get("fade_screen_on_solve", true))
		fb_wrong_size_input.text = str(p.get("feedback_wrong_size", ""))
		fb_wrong_sock_input.text = str(p.get("feedback_wrong_socket", "Dummp"))
		fb_correct_sock_input.text = str(p.get("feedback_correct_socket", "Klick"))
		fb_all_solved_input.text = str(p.get("feedback_all_solved", "RUMMMMS"))
		door_id_input.text = str(p.get("open_door_object_id", "obj_kristalltor"))
		variant_input.text = str(p.get("opened_scene_variant", "tor_offen"))
		_rebuild_socket_list(p)

	_updating_ui = false


func _refresh_sequence_view(p: Dictionary) -> void:
	var seq: Array = p.get("target_sequence", [])
	if seq.is_empty():
		seq_display_label.text = "Noch keine Schritte – klicke auf „+ Links“ oder „+ Rechts“."
	else:
		var parts: PackedStringArray = PackedStringArray()
		for i in range(seq.size()):
			var lbl := "L" if str(seq[i]) == "left" else ("R" if str(seq[i]) == "right" else str(seq[i]))
			parts.append("%d:%s" % [i + 1, lbl])
		seq_display_label.text = "Folge (%d Schritte): %s" % [seq.size(), "  →  ".join(parts)]

	var warnings := PuzzleDocument.detect_sequence_conflicts(p)
	if warnings.is_empty():
		conflict_warning_label.visible = false
		conflict_warning_label.text = ""
	else:
		conflict_warning_label.visible = true
		conflict_warning_label.text = "⚠ " + "\n⚠ ".join(warnings)


func _rebuild_socket_list(p: Dictionary) -> void:
	for c in socket_list_box.get_children():
		c.queue_free()
	var sockets: Array = p.get("sockets", [])
	if sockets.is_empty():
		var lbl := Label.new()
		lbl.text = "Noch keine Sockel vorhanden."
		lbl.add_theme_color_override("font_color", AppTheme.COLOR_MUTED)
		socket_list_box.add_child(lbl)
		return
	for i in range(sockets.size()):
		var s: Dictionary = sockets[i]
		var row := HBoxContainer.new()
		var sz := "GROSS" if str(s.get("accepted_size", "small")) == "large" else "KLEIN"
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%d. %s [%s] ← erwartet: %s" % [i + 1, str(s.get("label", "")), sz, str(s.get("expected_item_id", ""))]
		row.add_child(lbl)
		var del_b := Button.new()
		del_b.text = "✕"
		var idx := i
		del_b.pressed.connect(func() -> void:
			sockets.remove_at(idx)
			ProjectManager.mark_dirty()
			_rebuild_socket_list(p)
		)
		row.add_child(del_b)
		socket_list_box.add_child(row)


func _create_puzzle(ptype: String, with_preset: bool) -> void:
	if not ProjectManager.is_project_open:
		return
	var default_room := _room_ids[0] if not _room_ids.is_empty() else ""
	var created: Dictionary
	if ptype == "sequence":
		var title := "Zwei-Säulen-Rätsel (15 Schritte)" if with_preset else "Neues Reihenfolge-Rätsel"
		created = PuzzleDocument.create_sequence_puzzle_in_bundle(ProjectManager.current_bundle, title, default_room, with_preset)
	else:
		var title := "Sieben-Kristalle-Rätsel" if with_preset else "Neues Sockel-Rätsel"
		created = PuzzleDocument.create_socket_puzzle_in_bundle(ProjectManager.current_bundle, title, default_room, with_preset)
	_selected_puzzle_id = str(created["id"])
	ProjectManager.mark_dirty()
	refresh_from_project()
	_set_feedback("Rätsel „%s“ angelegt." % created["name"])


func _on_delete_puzzle() -> void:
	if PuzzleDocument.delete_puzzle_from_bundle(ProjectManager.current_bundle, _selected_puzzle_id):
		_selected_puzzle_id = ""
		ProjectManager.mark_dirty()
		refresh_from_project()
		_set_feedback("Rätsel entfernt.")


func _append_seq_step(el_id: String) -> void:
	var p := PuzzleDocument.find_puzzle(ProjectManager.current_bundle, _selected_puzzle_id)
	if p.is_empty():
		return
	p["target_sequence"].append(el_id)
	ProjectManager.mark_dirty()
	_refresh_sequence_view(p)


func _pop_seq_step() -> void:
	var p := PuzzleDocument.find_puzzle(ProjectManager.current_bundle, _selected_puzzle_id)
	if p.is_empty() or p["target_sequence"].is_empty():
		return
	p["target_sequence"].pop_back()
	ProjectManager.mark_dirty()
	_refresh_sequence_view(p)


func _clear_seq() -> void:
	var p := PuzzleDocument.find_puzzle(ProjectManager.current_bundle, _selected_puzzle_id)
	if p.is_empty():
		return
	p["target_sequence"] = []
	ProjectManager.mark_dirty()
	_refresh_sequence_view(p)


func _add_socket_pair(size_id: String) -> void:
	var p := PuzzleDocument.find_puzzle(ProjectManager.current_bundle, _selected_puzzle_id)
	if p.is_empty():
		return
	var num: int = p["sockets"].size() + 1
	var prefix := "g" if size_id == "large" else "k"
	var sz_word := "Großer" if size_id == "large" else "Kleiner"
	var item_id := "item_kristall_%s%d" % [prefix, num]
	var sock_id := "sock_%s%d" % [prefix, num]
	p["items"].append({"item_id": item_id, "name": "%s Kristall %d" % [sz_word, num], "size": size_id})
	p["sockets"].append({
		"socket_id": sock_id,
		"label": "%s Sockel %d" % [sz_word, num],
		"accepted_size": size_id,
		"expected_item_id": item_id,
		"position": [220 + num * 75, 460],
	})
	ProjectManager.mark_dirty()
	_rebuild_socket_list(p)


func _apply_props() -> void:
	if _updating_ui or _selected_puzzle_id.is_empty():
		return
	var p := PuzzleDocument.find_puzzle(ProjectManager.current_bundle, _selected_puzzle_id)
	if p.is_empty():
		return
	var nm := puzzle_name_input.text.strip_edges()
	if not nm.is_empty():
		p["name"] = nm
	p["room_id"] = _room_ids[clampi(room_option.selected, 0, _room_ids.size() - 1)]
	p["solved_flag"] = solved_flag_input.text.strip_edges()

	if str(p["type"]) == "sequence":
		p["max_consecutive_per_element"] = int(max_run_spin.value)
		var parsed_clues: Array = []
		for part in clue_flags_input.text.split(","):
			var c := part.strip_edges()
			if not c.is_empty():
				parsed_clues.append(c)
		p["required_clue_flags"] = parsed_clues
		p["missing_clue_feedbacks"] = [miss_fb1_input.text, miss_fb2_input.text]
		_refresh_sequence_view(p)
	else:
		p["lock_on_correct"] = lock_correct_check.button_pressed
		p["allow_remove_on_wrong"] = remove_wrong_check.button_pressed
		p["fade_screen_on_solve"] = fade_solve_check.button_pressed
		p["feedback_wrong_size"] = fb_wrong_size_input.text
		p["feedback_wrong_socket"] = fb_wrong_sock_input.text
		p["feedback_correct_socket"] = fb_correct_sock_input.text
		p["feedback_all_solved"] = fb_all_solved_input.text
		p["open_door_object_id"] = door_id_input.text.strip_edges()
		p["opened_scene_variant"] = variant_input.text.strip_edges()

	ProjectManager.mark_dirty()
	_rebuild_puzzle_list()


func _set_feedback(msg: String, is_error: bool = false) -> void:
	feedback_label.text = msg
	feedback_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_SUCCESS)
