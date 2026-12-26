extends Control

## Popup-Editor für speicherbare Rätsel-Profile (<projekt>/profiles/*.json).

@onready var undo_btn: Button = %PpUndoBtn
@onready var redo_btn: Button = %PpRedoBtn
@onready var add_seq_btn: Button = %AddSeqPresetBtn
@onready var add_slot_btn: Button = %AddSlotPresetBtn
@onready var profile_list: ItemList = %ProfileList
@onready var del_btn: Button = %DelProfileBtn
@onready var detail_vbox: VBoxContainer = %DetailVBox
@onready var name_edit: LineEdit = %NameEdit
@onready var type_label: Label = %TypeLabel
@onready var seq_box: VBoxContainer = %SeqBox
@onready var steps_edit: LineEdit = %StepsEdit
@onready var notes_edit: LineEdit = %NotesEdit
@onready var limit_spin: SpinBox = %LimitSpin
@onready var locked_text_edit: LineEdit = %LockedTextEdit
@onready var unlocked_text_edit: LineEdit = %UnlockedTextEdit
@onready var slot_box: VBoxContainer = %SlotBox
@onready var check_order_check: CheckBox = %CheckOrderCheck
@onready var wrong_size_edit: LineEdit = %WrongSizeEdit
@onready var wrong_slot_edit: LineEdit = %WrongSlotEdit
@onready var slots_summary_label: Label = %SlotsSummaryLabel
@onready var solved_text_edit: LineEdit = %SolvedTextEdit
@onready var solved_flag_edit: LineEdit = %SolvedFlagEdit
@onready var unlock_exit_edit: LineEdit = %UnlockExitEdit
@onready var info_label: Label = %InfoLabel

var _active_id: String = ""
var _syncing: bool = false
var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []


func _ready() -> void:
	AppTheme.style_primary_button(add_seq_btn)
	undo_btn.pressed.connect(undo_edit)
	redo_btn.pressed.connect(redo_edit)
	add_seq_btn.pressed.connect(_on_add_seq_preset)
	add_slot_btn.pressed.connect(_on_add_slot_preset)
	del_btn.pressed.connect(_on_delete_profile)
	profile_list.item_selected.connect(func(idx: int) -> void:
		_active_id = str(profile_list.get_item_metadata(idx)) if idx >= 0 else ""
		_refresh_detail()
	)
	for le in [name_edit, steps_edit, notes_edit, locked_text_edit, unlocked_text_edit, wrong_size_edit, wrong_slot_edit, solved_text_edit, solved_flag_edit, unlock_exit_edit]:
		(le as LineEdit).text_changed.connect(func(_t: String) -> void: _save_detail())
	limit_spin.value_changed.connect(func(_v: float) -> void: _save_detail())
	check_order_check.toggled.connect(func(_v: bool) -> void: _save_detail())
	refresh_from_project()


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	var map := PuzzleProfileDocument.ensure_profiles(ProjectManager.current_bundle)
	profile_list.clear()
	var keys := map.keys()
	keys.sort()
	var sel_idx := -1
	for i in range(keys.size()):
		var pid := str(keys[i])
		var p: Dictionary = map[pid]
		var tag := "Reihenfolge" if str(p.get("type", "")) == PuzzleProfileDocument.TYPE_SEQUENCE else "Slot-Einsetzen"
		profile_list.add_item("%s [%s]" % [str(p.get("name", pid)), tag])
		profile_list.set_item_metadata(i, pid)
		if pid == _active_id:
			sel_idx = i
	if sel_idx < 0 and profile_list.item_count > 0:
		sel_idx = 0
		_active_id = str(profile_list.get_item_metadata(0))
	if sel_idx >= 0:
		profile_list.select(sel_idx)
	_refresh_detail()
	_update_undo_btns()


func _push_undo() -> void:
	if not ProjectManager.is_project_open:
		return
	_undo_stack.append(PuzzleProfileDocument.ensure_profiles(ProjectManager.current_bundle).duplicate(true))
	while _undo_stack.size() > 60:
		_undo_stack.pop_front()
	_redo_stack.clear()
	_update_undo_btns()


func undo_edit() -> bool:
	if _undo_stack.is_empty():
		return false
	_redo_stack.append(PuzzleProfileDocument.ensure_profiles(ProjectManager.current_bundle).duplicate(true))
	ProjectManager.current_bundle["puzzle_profiles"] = _undo_stack.pop_back()
	ProjectManager.mark_dirty()
	refresh_from_project()
	return true


func redo_edit() -> bool:
	if _redo_stack.is_empty():
		return false
	_undo_stack.append(PuzzleProfileDocument.ensure_profiles(ProjectManager.current_bundle).duplicate(true))
	ProjectManager.current_bundle["puzzle_profiles"] = _redo_stack.pop_back()
	ProjectManager.mark_dirty()
	refresh_from_project()
	return true


func _update_undo_btns() -> void:
	undo_btn.disabled = _undo_stack.is_empty()
	redo_btn.disabled = _redo_stack.is_empty()


func _on_add_seq_preset() -> void:
	_push_undo()
	var map := PuzzleProfileDocument.ensure_profiles(ProjectManager.current_bundle)
	var p := PuzzleProfileDocument.create_sequence_profile("Zwei-Säulen-Rätsel %d" % (map.size() + 1))
	_active_id = PuzzleProfileDocument.upsert_profile(ProjectManager.current_bundle, p)
	ProjectManager.mark_dirty()
	refresh_from_project()
	info_label.text = "Reihenfolge-Profil mit 15 Schritten angelegt (profiles/%s.json)." % _active_id


func _on_add_slot_preset() -> void:
	_push_undo()
	var map := PuzzleProfileDocument.ensure_profiles(ProjectManager.current_bundle)
	var p := PuzzleProfileDocument.create_slot_insert_profile("Sieben-Kristalle-Rätsel %d" % (map.size() + 1))
	_active_id = PuzzleProfileDocument.upsert_profile(ProjectManager.current_bundle, p)
	ProjectManager.mark_dirty()
	refresh_from_project()
	info_label.text = "Slot-Einsetzen-Profil (2× Groß, 5× Klein) angelegt (profiles/%s.json)." % _active_id


func _on_delete_profile() -> void:
	if _active_id.is_empty():
		return
	_push_undo()
	PuzzleProfileDocument.delete_profile(ProjectManager.current_bundle, _active_id)
	_active_id = ""
	ProjectManager.mark_dirty()
	refresh_from_project()


func _refresh_detail() -> void:
	var map := PuzzleProfileDocument.ensure_profiles(ProjectManager.current_bundle)
	var p: Dictionary = map.get(_active_id, {})
	detail_vbox.visible = not p.is_empty()
	if p.is_empty():
		return
	_syncing = true
	name_edit.text = str(p.get("name", ""))
	var is_seq := (str(p.get("type", "")) == PuzzleProfileDocument.TYPE_SEQUENCE)
	type_label.text = "Typ: Reihenfolge (z. B. 2 Säulen)" if is_seq else "Typ: Slot-Einsetzen (z. B. 7 Kristalle)"
	seq_box.visible = is_seq
	slot_box.visible = not is_seq
	if is_seq:
		steps_edit.text = ",".join(PackedStringArray(p.get("steps", [])))
		notes_edit.text = ",".join(PackedStringArray(p.get("required_note_flags", [])))
		limit_spin.value = int(p.get("max_wrong_attempts", 2))
		locked_text_edit.text = str(p.get("locked_text", ""))
		unlocked_text_edit.text = str(p.get("unlocked_text", ""))
	else:
		check_order_check.button_pressed = bool(p.get("check_order", false))
		wrong_size_edit.text = str(p.get("wrong_size_text", ""))
		wrong_slot_edit.text = str(p.get("wrong_slot_text", ""))
		var lines: Array[String] = []
		for sl in p.get("slots", []):
			var sz := "Groß" if str(sl.get("size", "")) == "large" else "Klein"
			lines.append("• %s (%s) → erwartet: %s | Text: „%s“" % [str(sl.get("label", "")), sz, str(sl.get("expected_item_id", "")), str(sl.get("correct_text", ""))])
		slots_summary_label.text = "\n".join(lines)
	solved_text_edit.text = str(p.get("solved_text", ""))
	solved_flag_edit.text = str(p.get("solved_flag", ""))
	unlock_exit_edit.text = str(p.get("unlock_exit_id", ""))
	_syncing = false


func _save_detail() -> void:
	if _syncing or _active_id.is_empty():
		return
	var map := PuzzleProfileDocument.ensure_profiles(ProjectManager.current_bundle)
	var p: Dictionary = map.get(_active_id, {})
	if p.is_empty():
		return
	p["name"] = name_edit.text
	if str(p.get("type", "")) == PuzzleProfileDocument.TYPE_SEQUENCE:
		var raw_steps: Array[String] = []
		for s in steps_edit.text.split(","):
			var cl := s.strip_edges().to_upper()
			if not cl.is_empty():
				raw_steps.append(cl)
		p["steps"] = raw_steps
		var raw_notes: Array[String] = []
		for n in notes_edit.text.split(","):
			var cn := n.strip_edges()
			if not cn.is_empty():
				raw_notes.append(cn)
		p["required_note_flags"] = raw_notes
		p["max_wrong_attempts"] = int(limit_spin.value)
		p["locked_text"] = locked_text_edit.text
		p["unlocked_text"] = unlocked_text_edit.text
	else:
		p["check_order"] = check_order_check.button_pressed
		p["wrong_size_text"] = wrong_size_edit.text
		p["wrong_slot_text"] = wrong_slot_edit.text
	p["solved_text"] = solved_text_edit.text
	p["solved_flag"] = solved_flag_edit.text.strip_edges()
	p["unlock_exit_id"] = unlock_exit_edit.text.strip_edges()
	ProjectManager.mark_dirty()
