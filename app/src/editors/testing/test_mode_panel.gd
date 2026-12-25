extends Control

## Deutscher Testmodus & Spielstandsverwaltung (Stufe 8).
## Ermöglicht:
## - Direktstart in jedes Kapitel & jeden Raum (Prolog/Epilog optional überspringen)
## - Start mit leerem oder vorbereitetem Inventar
## - Schnellspeichern an JEDER Stelle + automatisches Speichern (Auto-Save) pro Szene
## - 12 reguläre Spieler-Speicherplätze (streng getrennt von Test-Snapshots)
## - Live spielbare Test-Bühne mit klassischer Aktionsleiste & harter Aktionssperre

@onready var chapter_option: OptionButton = %TestChapterOption
@onready var room_option: OptionButton = %TestRoomOption
@onready var skip_prolog_check: CheckBox = %SkipPrologCheck
@onready var skip_epilog_check: CheckBox = %SkipEpilogCheck
@onready var auto_save_check: CheckBox = %AutoSaveCheck
@onready var start_inv_box: VBoxContainer = %StartInventoryBox
@onready var start_test_btn: Button = %StartTestButton
@onready var stop_test_btn: Button = %StopTestButton

@onready var snap_label_edit: LineEdit = %SnapshotLabelEdit
@onready var quick_save_btn: Button = %QuickSaveButton
@onready var snap_list: ItemList = %SnapshotList
@onready var load_snap_btn: Button = %LoadSnapshotButton
@onready var del_snap_btn: Button = %DeleteSnapshotButton

@onready var slot_list: ItemList = %SaveSlotList
@onready var save_slot_btn: Button = %SaveSlotButton
@onready var load_slot_btn: Button = %LoadSlotButton

@onready var stage_view: AdventureStageView = %AdventureStageView
@onready var lock_status_label: Label = %LockStatusLabel
@onready var phase_status_label: Label = %PhaseStatusLabel
@onready var verb_walk_btn: Button = %VerbWalkButton
@onready var verb_look_btn: Button = %VerbLookButton
@onready var verb_take_btn: Button = %VerbTakeButton
@onready var verb_use_btn: Button = %VerbUseButton
@onready var verb_talk_btn: Button = %VerbTalkButton
@onready var next_dialog_btn: Button = %NextDialogButton
@onready var trigger_epilog_btn: Button = %TriggerEpilogButton
@onready var inventory_list: ItemList = %LiveInventoryList
@onready var log_label: RichTextLabel = %EventLogLabel

var session: AdventureSession = AdventureSession.new()
var _active_verb: String = "walk"
var _selected_inventory_item_id: String = ""
var _start_inv_checks: Dictionary = {} # item_id -> CheckBox


func _ready() -> void:
	AppTheme.style_primary_button(start_test_btn)
	AppTheme.style_primary_button(quick_save_btn)

	start_test_btn.pressed.connect(_on_start_test)
	stop_test_btn.pressed.connect(_on_stop_test)
	quick_save_btn.pressed.connect(_on_quick_save)
	load_snap_btn.pressed.connect(_on_load_snapshot)
	del_snap_btn.pressed.connect(_on_delete_snapshot)
	save_slot_btn.pressed.connect(_on_save_player_slot)
	load_slot_btn.pressed.connect(_on_load_player_slot)

	verb_walk_btn.pressed.connect(func() -> void: _set_verb("walk"))
	verb_look_btn.pressed.connect(func() -> void: _set_verb("look"))
	verb_take_btn.pressed.connect(func() -> void: _set_verb("take"))
	verb_use_btn.pressed.connect(func() -> void: _set_verb("use"))
	verb_talk_btn.pressed.connect(func() -> void: _set_verb("talk"))
	next_dialog_btn.pressed.connect(func() -> void:
		session.advance_dialog()
		_refresh_live_ui()
	)
	trigger_epilog_btn.pressed.connect(func() -> void:
		session.trigger_chapter_epilog()
		_refresh_live_ui()
	)
	inventory_list.item_selected.connect(func(idx: int) -> void:
		_selected_inventory_item_id = str(inventory_list.get_item_metadata(idx)) if idx >= 0 else ""
	)

	stage_view.bind_session(session)
	stage_view.stage_clicked.connect(_on_stage_clicked)

	session.state_changed.connect(_refresh_live_ui)
	session.snapshot_created.connect(func(_info: Dictionary) -> void: _refresh_snapshots_and_slots())
	session.log_event.connect(func(_msg: String) -> void: _refresh_log())

	_set_verb("walk")


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	var bundle := ProjectManager.current_bundle
	var test_cfg: Dictionary = bundle.get("config", {}).get("test_mode_settings", {})
	auto_save_check.button_pressed = bool(test_cfg.get("auto_save_on_room_change", true))

	chapter_option.clear()
	for ch in ChapterDocument.get_chapters(bundle):
		var idx := chapter_option.item_count
		chapter_option.add_item("%s (%s)" % [str(ch.get("title", ch["id"])), str(ch["id"])])
		chapter_option.set_item_metadata(idx, str(ch["id"]))

	room_option.clear()
	room_option.add_item("(Startraum des gewählten Kapitels)")
	room_option.set_item_metadata(0, "")
	var rooms: Dictionary = bundle.get("rooms", {})
	var keys := rooms.keys()
	keys.sort()
	for k in keys:
		var rid := str(k)
		var idx := room_option.item_count
		room_option.add_item("%s (%s)" % [str(rooms[rid].get("name", rid)), rid])
		room_option.set_item_metadata(idx, rid)

	for child in start_inv_box.get_children():
		child.queue_free()
	_start_inv_checks.clear()
	for item in ItemDocument.get_items(bundle):
		var iid := str(item["id"])
		var cb := CheckBox.new()
		cb.text = str(item.get("name", iid))
		start_inv_box.add_child(cb)
		_start_inv_checks[iid] = cb

	_refresh_snapshots_and_slots()
	_refresh_live_ui()


func _on_start_test() -> void:
	if not ProjectManager.is_project_open:
		return
	var chap_id := str(chapter_option.get_item_metadata(chapter_option.selected)) if chapter_option.selected >= 0 else ""
	var room_id := str(room_option.get_item_metadata(room_option.selected)) if room_option.selected >= 0 else ""
	var start_inv: Array[String] = []
	for iid in _start_inv_checks.keys():
		if (_start_inv_checks[iid] as CheckBox).button_pressed:
			start_inv.append(str(iid))

	var opts := {
		"chapter_id": chap_id,
		"room_id": room_id,
		"skip_prolog": skip_prolog_check.button_pressed,
		"skip_epilog": skip_epilog_check.button_pressed,
		"starting_inventory": start_inv,
		"auto_save_on_room_change": auto_save_check.button_pressed,
		"auto_save_on_major_event": auto_save_check.button_pressed,
	}
	var res := session.start_test_session(ProjectManager.current_bundle, opts, ActionLockManager)
	if not res["ok"]:
		ProjectManager.status_message.emit(str(res["error"]), true)
		return
	ProjectManager.status_message.emit("Testmodus gestartet (normaler Spielablauf bleibt unverändert).", false)
	_refresh_snapshots_and_slots()
	_refresh_live_ui()


func _on_stop_test() -> void:
	session.stop_session()
	_refresh_live_ui()


func _on_quick_save() -> void:
	if not session.is_active:
		ProjectManager.status_message.emit("Starte zuerst den Testmodus, um einen Schnellspeicherpunkt anzulegen.", true)
		return
	var res := session.quick_save_test_snapshot(snap_label_edit.text)
	if res["ok"]:
		snap_label_edit.text = ""
		_refresh_snapshots_and_slots()
		ProjectManager.status_message.emit("Test-Schnellspeicherpunkt erfolgreich gespeichert!", false)
	else:
		ProjectManager.status_message.emit(str(res["error"]), true)


func _on_load_snapshot() -> void:
	var sel := snap_list.get_selected_items()
	if sel.is_empty():
		return
	var path := str(snap_list.get_item_metadata(sel[0]))
	if not session.is_active and ProjectManager.is_project_open:
		session.bundle = ProjectManager.current_bundle
		session.lock_manager = ActionLockManager
		session.is_test_mode = true
		session.save_root_dir = ProjectManager.get_project_dir()
	var res := session.load_test_snapshot(path)
	if res["ok"]:
		ProjectManager.status_message.emit("Test-Snapshot geladen – du bist direkt wieder an dieser Stelle!", false)
		_refresh_live_ui()
	else:
		ProjectManager.status_message.emit(str(res["error"]), true)


func _on_delete_snapshot() -> void:
	var sel := snap_list.get_selected_items()
	if sel.is_empty():
		return
	var path := str(snap_list.get_item_metadata(sel[0]))
	SaveManager.delete_test_snapshot(path)
	_refresh_snapshots_and_slots()


func _on_save_player_slot() -> void:
	var sel := slot_list.get_selected_items()
	if sel.is_empty() or not session.is_active:
		ProjectManager.status_message.emit("Bitte zuerst Test starten und einen der 12 Speicherplätze markieren.", true)
		return
	var slot_num := int(slot_list.get_item_metadata(sel[0]))
	var room_name := str(session.get_current_room().get("name", "Raum"))
	var res := session.save_to_player_slot(slot_num, "Platz %02d – %s" % [slot_num, room_name])
	if res["ok"]:
		_refresh_snapshots_and_slots()
		ProjectManager.status_message.emit("Spielstand in Platz %02d gespeichert." % slot_num, false)
	else:
		ProjectManager.status_message.emit(str(res["error"]), true)


func _on_load_player_slot() -> void:
	var sel := slot_list.get_selected_items()
	if sel.is_empty() or not ProjectManager.is_project_open:
		return
	var slot_num := int(slot_list.get_item_metadata(sel[0]))
	if not session.is_active:
		session.bundle = ProjectManager.current_bundle
		session.lock_manager = ActionLockManager
		session.is_test_mode = true
		session.save_root_dir = ProjectManager.get_project_dir()
	var res := session.load_from_player_slot(slot_num)
	if res["ok"]:
		ProjectManager.status_message.emit("Spielstand aus Platz %02d geladen." % slot_num, false)
		_refresh_live_ui()
	else:
		ProjectManager.status_message.emit(str(res["error"]), true)


func _on_stage_clicked(logical_pos: Vector2, hit_target_id: String, hit_kind: String) -> void:
	if not session.is_active:
		return
	if _active_verb == "walk" or hit_target_id.is_empty():
		session.click_walk_to(logical_pos)
		return
	var trigger := _active_verb
	var with_item := ""
	if _active_verb == "use" and not _selected_inventory_item_id.is_empty():
		trigger = "use_item_on_npc" if hit_kind == "npc" else "use_item_on_object"
		with_item = _selected_inventory_item_id
	session.perform_verb(trigger, hit_target_id, with_item)
	_refresh_live_ui()


func _set_verb(v: String) -> void:
	_active_verb = v
	stage_view.active_verb = v
	verb_walk_btn.button_pressed = (v == "walk")
	verb_look_btn.button_pressed = (v == "look")
	verb_take_btn.button_pressed = (v == "take")
	verb_use_btn.button_pressed = (v == "use")
	verb_talk_btn.button_pressed = (v == "talk")


func _refresh_snapshots_and_slots() -> void:
	if not ProjectManager.is_project_open:
		return
	var pdir := ProjectManager.get_project_dir()
	snap_list.clear()
	for s in SaveManager.list_test_snapshots(pdir):
		var tag := "[Auto]" if bool(s["is_auto"]) else "[Manuell]"
		var idx := snap_list.item_count
		snap_list.add_item("%s %s (%s)" % [tag, str(s["label"]), str(s["room_id"])])
		snap_list.set_item_metadata(idx, str(s["path"]))

	slot_list.clear()
	var max_slots := SaveManager.get_slot_count(ProjectManager.current_bundle)
	for sl in SaveManager.list_slots(pdir, max_slots):
		var idx := slot_list.item_count
		var text := "Platz %02d: %s" % [int(sl["slot_number"]), str(sl["label"])]
		if bool(sl["occupied"]):
			text += " [%s]" % str(sl["room_id"])
		slot_list.add_item(text)
		slot_list.set_item_metadata(idx, int(sl["slot_number"]))


func _refresh_live_ui() -> void:
	var locked := ActionLockManager.is_locked()
	if locked:
		lock_status_label.text = "🔒 Aktionsleiste gesperrt (%s)" % ActionLockManager.get_active_reason()
		lock_status_label.add_theme_color_override("font_color", AppTheme.COLOR_ACCENT)
	else:
		lock_status_label.text = "🔓 Steuerung frei"
		lock_status_label.add_theme_color_override("font_color", AppTheme.COLOR_SUCCESS)

	for b in [verb_walk_btn, verb_look_btn, verb_take_btn, verb_use_btn, verb_talk_btn]:
		(b as Button).disabled = (not session.is_active) or locked

	next_dialog_btn.disabled = not session.dialog_runner.is_active
	trigger_epilog_btn.disabled = (not session.is_active) or (session.phase != "gameplay") or locked
	quick_save_btn.disabled = not session.is_active

	if session.is_active:
		var rname := str(session.get_current_room().get("name", session.save_data.get("current_room_id", "")))
		phase_status_label.text = "Phase: %s | Kapitel: %s | Raum: %s" % [
			session.phase, str(session.save_data.get("current_chapter_id", "")), rname
		]
	else:
		phase_status_label.text = "Testmodus inaktiv – starte links ein Kapitel oder lade einen Snapshot."

	inventory_list.clear()
	if session.is_active:
		var inv_ids: Array = session.save_data.get("player", {}).get("inventory_item_ids", [])
		for iid in inv_ids:
			var item := ItemDocument.find_item(session.bundle, str(iid))
			var idx := inventory_list.item_count
			inventory_list.add_item(str(item.get("name", iid)))
			inventory_list.set_item_metadata(idx, str(iid))
	_refresh_log()


func _refresh_log() -> void:
	log_label.text = "\n".join(session.event_log)
