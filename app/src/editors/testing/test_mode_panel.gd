extends Control

## Deutscher Testmodus & Spielstandsverwaltung (Stufe 8 + Update 1.5).
## Ermöglicht:
## - Direktstart in jedes Kapitel & jeden Raum (Prolog/Epilog optional überspringen)
## - Start mit leerem oder vorbereitetem Inventar
## - Schnellspeichern an JEDER Stelle + automatisches Speichern (Auto-Save) pro Szene
## - 12 reguläre Spieler-Speicherplätze (streng getrennt von Test-Snapshots)
## - Live spielbare Test-Bühne mit der aktiven Spiel-Design-Schablone (farbiges Inventar,
##   optionale Öffnen-/Schließen-Verben, unsichtbare Hotspots im Normalbetrieb, echtes
##   Hinlaufen vor Aktionen & konfigurierbare Dialog-Position)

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
@onready var show_hotspots_debug_check: CheckBox = %ShowHotspotsDebugCheck
@onready var lock_status_label: Label = %LockStatusLabel
@onready var phase_status_label: Label = %PhaseStatusLabel

@onready var action_bar_panel: PanelContainer = %TActionBarPanel
@onready var action_grid: GridContainer = %TActionGrid
@onready var inv_frame_panel: PanelContainer = %TInventoryFramePanel
@onready var inv_prev_btn: Button = %TInvPrevButton
@onready var inv_next_btn: Button = %TInvNextButton
@onready var inv_slots_hbox: HBoxContainer = %TInvSlotsHBox

@onready var verb_walk_btn: Button = %TVWalkButton
@onready var verb_look_btn: Button = %TVLookButton
@onready var verb_take_btn: Button = %TVTakeButton
@onready var verb_use_btn: Button = %TVUseButton
@onready var verb_open_btn: Button = %TVOpenButton
@onready var verb_close_btn: Button = %TVCloseButton
@onready var verb_talk_btn: Button = %TVTalkButton
@onready var next_dialog_btn: Button = %NextDialogButton
@onready var trigger_epilog_btn: Button = %TriggerEpilogButton
@onready var log_label: RichTextLabel = %EventLogLabel

signal epilog_test_closed()
signal single_section_test_closed()
signal fullscreen_exit_requested()

var session: AdventureSession = AdventureSession.new()
var _active_verb: String = "walk"
var _selected_inventory_item_id: String = ""
var _inv_page_offset: int = 0
var _start_inv_checks: Dictionary = {} # item_id -> CheckBox
var _story_fullscreen_active: bool = false
var _exit_fullscreen_btn: Button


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

	show_hotspots_debug_check.button_pressed = false
	stage_view.show_debug_hotspots = false
	show_hotspots_debug_check.toggled.connect(func(v: bool) -> void:
		stage_view.show_debug_hotspots = v
		stage_view.queue_redraw()
	)

	# v2.1.2: Vollbild-Beenden-Button in der Kopfzeile der Test-Bühne (für Prolog/Epilog/Zwischensequenz-Vollbild)
	if phase_status_label != null and phase_status_label.get_parent() != null:
		_exit_fullscreen_btn = Button.new()
		_exit_fullscreen_btn.text = "✕ Vollbild beenden (Esc)"
		_exit_fullscreen_btn.visible = false
		_exit_fullscreen_btn.pressed.connect(func() -> void:
			session.stop_session()
			fullscreen_exit_requested.emit()
		)
		phase_status_label.get_parent().add_child(_exit_fullscreen_btn)

	verb_walk_btn.pressed.connect(func() -> void: _set_verb("walk"))
	verb_look_btn.pressed.connect(func() -> void: _set_verb("look"))
	verb_take_btn.pressed.connect(func() -> void: _set_verb("take"))
	verb_use_btn.pressed.connect(func() -> void: _set_verb("use"))
	verb_open_btn.pressed.connect(func() -> void: _set_verb("open"))
	verb_close_btn.pressed.connect(func() -> void: _set_verb("close"))
	verb_talk_btn.pressed.connect(func() -> void: _set_verb("talk"))
	next_dialog_btn.pressed.connect(func() -> void:
		session.advance_active_dialog_or_sequence()
		_refresh_live_ui()
	)
	trigger_epilog_btn.pressed.connect(func() -> void:
		session.trigger_chapter_epilog()
		_refresh_live_ui()
	)
	inv_prev_btn.pressed.connect(func() -> void:
		_inv_page_offset = maxi(0, _inv_page_offset - 1)
		_rebuild_inventory_slots()
	)
	inv_next_btn.pressed.connect(func() -> void:
		_inv_page_offset += 1
		_rebuild_inventory_slots()
	)

	stage_view.bind_session(session)
	stage_view.stage_clicked.connect(_on_stage_clicked)

	var story_audio_mixer := StoryAudioMixer.new()
	story_audio_mixer.name = "StoryAudioMixer"
	add_child(story_audio_mixer)

	session.state_changed.connect(_refresh_live_ui)
	session.story_audio_state_initialized.connect(func(init_tracks: Dictionary) -> void:
		story_audio_mixer.apply_initial_track_state(session.bundle, init_tracks)
	)
	session.story_step_changed.connect(func(step: Dictionary) -> void:
		story_audio_mixer.apply_step_audio(session.bundle, step)
	)
	session.story_voice_requested.connect(func(voice_path: String, vol_pct: int) -> void:
		story_audio_mixer.play_voice_clip(session.bundle, voice_path, vol_pct)
	)
	session.story_sequence_finished.connect(func(_seq: Dictionary) -> void:
		story_audio_mixer.stop_all()
	)
	session.epilog_test_finished.connect(func() -> void: epilog_test_closed.emit())
	session.single_section_test_finished.connect(func() -> void: single_section_test_closed.emit())
	session.snapshot_created.connect(func(_info: Dictionary) -> void: _refresh_snapshots_and_slots())
	session.log_event.connect(func(_msg: String) -> void: _refresh_log())

	_set_verb("walk")


func _unhandled_input(event: InputEvent) -> void:
	if not _story_fullscreen_active or not is_visible_in_tree():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		session.stop_session()
		fullscreen_exit_requested.emit()
		get_viewport().set_input_as_handled()


func set_story_fullscreen_presentation(enabled: bool) -> void:
	## Blendet im Vollbild-Test von Prolog / Epilog / Zwischensequenzen die linke Debug-Leiste
	## & das Ereignisprotokoll aus, damit die 1024×768-Sequenz bildschirmfüllend abgespielt wird.
	_story_fullscreen_active = enabled
	var left_scroll := get_node_or_null("RootMargin/Columns/LeftScroll")
	if left_scroll is Control:
		(left_scroll as Control).visible = not enabled
	if log_label != null and log_label.get_parent() is Control:
		(log_label.get_parent() as Control).visible = not enabled
	if show_hotspots_debug_check != null:
		show_hotspots_debug_check.visible = not enabled
	if lock_status_label != null:
		lock_status_label.visible = not enabled
	if trigger_epilog_btn != null:
		trigger_epilog_btn.visible = not enabled
	if _exit_fullscreen_btn != null:
		_exit_fullscreen_btn.visible = enabled
	if stage_view != null:
		stage_view.queue_redraw()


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

	_apply_active_ui_style(bundle)
	_refresh_snapshots_and_slots()
	_refresh_live_ui()


func apply_active_ui_style_for_bundle(bundle: Dictionary) -> void:
	_apply_active_ui_style(bundle)


func _apply_active_ui_style(bundle: Dictionary) -> void:
	if bundle.is_empty():
		return
	var st := UiStyleDocument.get_active_style(bundle)
	var ui_font := FontManager.load_font(str(st.get("ui_font_id", FontManager.DEFAULT_PLAYER_UI_FONT_ID)), bundle)
	var ui_size := clampi(int(st.get("ui_font_size", 15)), 12, 24)
	var bar_theme := AppTheme.build_theme(ui_size, ui_font)
	action_bar_panel.theme = bar_theme
	inv_frame_panel.theme = bar_theme

	var vl: Dictionary = st.get("verb_labels", {})
	verb_walk_btn.text = str(vl.get("walk", "Gehe"))
	verb_take_btn.text = str(vl.get("take", "Nimm"))
	verb_use_btn.text = str(vl.get("use", "Benutzen"))
	verb_open_btn.text = str(vl.get("open", "Öffne"))
	verb_close_btn.text = str(vl.get("close", "Schließe"))
	verb_talk_btn.text = str(vl.get("talk", "Rede"))
	verb_look_btn.text = str(vl.get("look", "Schaue"))
	next_dialog_btn.text = "Weiter"
	# Genau 8 feste Aktions-Buttons (Gehe, Nimm, Benutzen, Öffne, Rede, Schaue, Schließe, Weiter)
	verb_open_btn.visible = true
	verb_close_btn.visible = true
	action_grid.columns = 4
	action_bar_panel.custom_minimum_size = Vector2(360, 0)

	var action_sb := StyleBoxFlat.new()
	action_sb.bg_color = Color.html(str(st.get("action_bar_bg_color", "#DCDCDC")))
	action_sb.set_border_width_all(2)
	action_sb.border_color = Color(0.15, 0.15, 0.15)
	action_sb.set_content_margin_all(6)
	action_bar_panel.add_theme_stylebox_override("panel", action_sb)

	var btn_sb := StyleBoxFlat.new()
	btn_sb.bg_color = Color.html(str(st.get("action_button_bg_color", "#EFEFEF")))
	btn_sb.set_border_width_all(1)
	btn_sb.border_color = Color(0.25, 0.25, 0.25)
	var btn_pressed_sb := StyleBoxFlat.new()
	btn_pressed_sb.bg_color = Color.html(str(st.get("outer_frame_color", "#E5A93B")))
	btn_pressed_sb.set_border_width_all(2)
	btn_pressed_sb.border_color = Color(0.1, 0.1, 0.1)
	var btn_fg := Color.html(str(st.get("action_button_text_color", "#181818")))
	for b in [verb_walk_btn, verb_look_btn, verb_take_btn, verb_use_btn, verb_open_btn, verb_close_btn, verb_talk_btn]:
		(b as Button).add_theme_stylebox_override("normal", btn_sb)
		(b as Button).add_theme_stylebox_override("pressed", btn_pressed_sb)
		(b as Button).add_theme_color_override("font_color", btn_fg)
		(b as Button).add_theme_color_override("font_pressed_color", Color(0.08, 0.08, 0.08))

	var inv_sb := StyleBoxFlat.new()
	inv_sb.bg_color = Color.html(str(st.get("inventory_bg_color", "#0A0A0A")))
	inv_sb.set_border_width_all(int(st.get("outer_frame_width", 3)))
	inv_sb.border_color = Color.html(str(st.get("outer_frame_color", "#E5A93B")))
	inv_sb.set_content_margin_all(6)
	inv_frame_panel.add_theme_stylebox_override("panel", inv_sb)

	_rebuild_inventory_slots(bundle)


func _rebuild_inventory_slots(override_bundle: Dictionary = {}) -> void:
	for c in inv_slots_hbox.get_children():
		inv_slots_hbox.remove_child(c)
		c.queue_free()
	var bundle := override_bundle
	if bundle.is_empty():
		bundle = session.bundle if not session.bundle.is_empty() else ProjectManager.current_bundle
	if bundle.is_empty():
		return

	var st := UiStyleDocument.get_active_style(bundle)
	var visible_slots := clampi(int(st.get("inventory_slot_count", 10)), 6, 16)
	var inv_ids: Array = session.save_data.get("player", {}).get("inventory_item_ids", []) if session.is_active else []
	var max_offset := maxi(0, inv_ids.size() - visible_slots)
	_inv_page_offset = clampi(_inv_page_offset, 0, max_offset)
	inv_prev_btn.disabled = (_inv_page_offset <= 0)
	inv_next_btn.disabled = (_inv_page_offset >= max_offset)

	var slot_sb := StyleBoxFlat.new()
	slot_sb.bg_color = Color.html(str(st.get("slot_fill_color", "#A66B4C")))
	slot_sb.set_border_width_all(int(st.get("slot_border_width", 2)))
	slot_sb.border_color = Color.html(str(st.get("slot_border_color", "#7A1818")))
	var slot_sel_sb := StyleBoxFlat.new()
	slot_sel_sb.bg_color = Color.html(str(st.get("slot_fill_color", "#A66B4C"))).lightened(0.22)
	slot_sel_sb.set_border_width_all(int(st.get("slot_border_width", 2)) + 1)
	slot_sel_sb.border_color = Color.html(str(st.get("outer_frame_color", "#E5A93B")))

	for i in range(visible_slots):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn.clip_text = true
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.add_theme_stylebox_override("normal", slot_sb)
		btn.add_theme_stylebox_override("pressed", slot_sel_sb)
		var item_idx := _inv_page_offset + i
		if item_idx < inv_ids.size():
			var iid := str(inv_ids[item_idx])
			var item := ItemDocument.find_item(bundle, iid)
			var icon_tex := GamePackage.load_texture_from_bundle(bundle, str(item.get("icon", item.get("scene_image", ""))))
			if icon_tex != null:
				btn.icon = icon_tex
				btn.text = ""
			else:
				btn.text = str(item.get("name", iid))
			btn.tooltip_text = "%s – %s" % [str(item.get("name", iid)), str(item.get("description", ""))]
			btn.toggle_mode = true
			btn.button_pressed = (iid == _selected_inventory_item_id)
			btn.pressed.connect(func() -> void:
				_selected_inventory_item_id = "" if _selected_inventory_item_id == iid else iid
				if not _selected_inventory_item_id.is_empty():
					_set_verb("use")
				_rebuild_inventory_slots()
			)
		else:
			btn.text = ""
			btn.disabled = true
		inv_slots_hbox.add_child(btn)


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
	_selected_inventory_item_id = ""
	_inv_page_offset = 0
	_apply_active_ui_style(ProjectManager.current_bundle)
	ProjectManager.status_message.emit("Testmodus gestartet (normaler Spielablauf bleibt unverändert).", false)
	_refresh_snapshots_and_slots()
	_refresh_live_ui()


func _on_stop_test() -> void:
	session.stop_session()
	_selected_inventory_item_id = ""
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
		_apply_active_ui_style(ProjectManager.current_bundle)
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
		ProjectManager.status_message.emit("Bitte zuerst Test starten und einen Speicherplatz markieren.", true)
		return
	var slot_num := int(slot_list.get_item_metadata(sel[0]))
	var room_name := str(session.get_current_room().get("name", "Raum"))
	var thumb := stage_view.capture_stage_thumbnail() if SaveManager.is_thumbnails_enabled(ProjectManager.current_bundle) else null
	var res := session.save_to_player_slot(slot_num, "Platz %02d – %s" % [slot_num, room_name], false, thumb)
	if res["ok"]:
		_refresh_snapshots_and_slots()
		ProjectManager.status_message.emit("Spielstand in Platz %02d gespeichert." % slot_num, false)
	else:
		ProjectManager.status_message.emit(str(res["error"]), true)


func stop_for_shutdown() -> void:
	var sm := get_node_or_null("StoryAudioMixer")
	if sm != null and sm.has_method("stop_all"):
		sm.stop_all()
	if session != null and session.is_active:
		session.stop_session()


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
		_apply_active_ui_style(ProjectManager.current_bundle)
		_refresh_live_ui()
	else:
		ProjectManager.status_message.emit(str(res["error"]), true)


func launch_quick_test_mode(chap_id: String, room_id: String, mode: String = "without_prolog") -> void:
	## Direktstart aus der Kopfzeile: "with_prolog", "without_prolog", "epilog_only"
	## Bugfix v2.0.6: "Ohne Prolog testen" startet IMMER im Startraum der Hauptfigur (inkl. Startpunkt),
	## unabhängig davon, welcher Raum gerade im Editor angezeigt wird!
	if not ProjectManager.is_project_open:
		return
	refresh_from_project()
	var effective_room := room_id
	var use_hero_start := (mode == "without_prolog")
	if use_hero_start:
		var hero_start := CharacterDocument.get_hero_start_room_id(ProjectManager.current_bundle)
		if not hero_start.is_empty():
			effective_room = hero_start
	var opts := {
		"chapter_id": chap_id,
		"room_id": effective_room,
		"use_hero_start_room": use_hero_start,
		"skip_prolog": (mode != "with_prolog"),
		"skip_epilog": false,
		"epilog_only": (mode == "epilog_only"),
		"auto_save_on_room_change": auto_save_check.button_pressed,
		"auto_save_on_major_event": auto_save_check.button_pressed,
	}
	var res := session.start_test_session(ProjectManager.current_bundle, opts, ActionLockManager)
	if res["ok"]:
		_apply_active_ui_style(ProjectManager.current_bundle)
		_refresh_snapshots_and_slots()
		_refresh_live_ui()


func launch_single_cutscene(
	seq_data: Dictionary,
	chap_id: String = "",
	room_id: String = "",
	start_main_idx: int = 0,
	start_sub_idx: int = 0,
	single_section_only: bool = false,
	section_is_main_step: bool = false
) -> Dictionary:
	## Spielt entweder die gesamte Sequenz oder ausschließlich den aktuell markierten Abschnitt
	## (Haupt- oder Unterschritt) mit Figuren, ObjektNPCs, Texten & 3 Audio-Spuren ab!
	if not ProjectManager.is_project_open:
		return {"ok": false, "error": "Kein Projekt geöffnet."}
	refresh_from_project()
	var opts := {
		"chapter_id": chap_id,
		"room_id": room_id,
		"skip_prolog": true,
		"skip_epilog": true,
		"auto_save_on_room_change": false,
		"auto_save_on_major_event": false,
	}
	var start_res := session.start_test_session(ProjectManager.current_bundle, opts, ActionLockManager)
	if not start_res["ok"]:
		return start_res
	var rmode := "single_section" if single_section_only else "cutscene"
	var seq_res := session.start_story_sequence(
		seq_data, rmode, start_main_idx, start_sub_idx, single_section_only, section_is_main_step
	)
	_apply_active_ui_style(ProjectManager.current_bundle)
	_refresh_live_ui()
	return seq_res


func _on_stage_clicked(logical_pos: Vector2, hit_target_id: String, hit_kind: String) -> void:
	if not session.is_active:
		return
	if session.is_action_bar_locked():
		return
	if hit_target_id.is_empty():
		session.click_walk_to(logical_pos)
		return
	if hit_kind == "exit" and _active_verb == "walk":
		session.walk_to_exit_and_transition(hit_target_id)
		_refresh_live_ui()
		return
	if hit_kind == "object_npc":
		var onpc_item := _selected_inventory_item_id if (_active_verb == "use" and not _selected_inventory_item_id.is_empty()) else ""
		if session.trigger_room_object_npc(hit_target_id, onpc_item):
			_refresh_live_ui()
			return
	var walk_pos := session.get_target_walk_position(hit_target_id, hit_kind, logical_pos)
	if _active_verb == "walk":
		if session.has_rule_for_target("walk", hit_target_id):
			session.walk_and_perform_verb("walk", hit_target_id, walk_pos)
		else:
			session.click_walk_to(logical_pos)
		_refresh_live_ui()
		return
	var trigger := _active_verb
	var with_item := ""
	if _active_verb == "use" and not _selected_inventory_item_id.is_empty():
		trigger = "use_item_on_npc" if hit_kind == "npc" else "use_item_on_object"
		with_item = _selected_inventory_item_id
	session.walk_and_perform_verb(trigger, hit_target_id, walk_pos, with_item)
	_refresh_live_ui()


func _set_verb(v: String) -> void:
	_active_verb = v
	stage_view.active_verb = v
	verb_walk_btn.button_pressed = (v == "walk")
	verb_look_btn.button_pressed = (v == "look")
	verb_take_btn.button_pressed = (v == "take")
	verb_use_btn.button_pressed = (v == "use")
	verb_open_btn.button_pressed = (v == "open")
	verb_close_btn.button_pressed = (v == "close")
	verb_talk_btn.button_pressed = (v == "talk")
	if v != "use":
		_selected_inventory_item_id = ""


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
	slot_list.fixed_icon_size = Vector2i(48, 36)
	var max_slots := SaveManager.get_slot_count(ProjectManager.current_bundle)
	var show_thumbs := SaveManager.is_thumbnails_enabled(ProjectManager.current_bundle)
	for sl in SaveManager.list_slots(pdir, max_slots):
		var idx := slot_list.item_count
		var text := "Platz %02d: %s" % [int(sl["slot_number"]), str(sl["label"])]
		if bool(sl["occupied"]):
			text += " [%s]" % str(sl["room_id"])
		var thumb_tex: Texture2D = SaveManager.load_slot_thumbnail(str(sl.get("thumbnail_path", ""))) if show_thumbs else null
		if thumb_tex != null:
			slot_list.add_item(text, thumb_tex)
		else:
			slot_list.add_item(text)
		slot_list.set_item_metadata(idx, int(sl["slot_number"]))


func _refresh_live_ui() -> void:
	var locked := session.is_action_bar_locked()
	if locked:
		var reason := ActionLockManager.get_active_reason() if ActionLockManager.is_locked() else "Dialog/Sequenz"
		lock_status_label.text = "🔒 7 Aktionen gesperrt – nur „Weiter“ aktiv (%s)" % reason
		lock_status_label.add_theme_color_override("font_color", AppTheme.COLOR_ACCENT)
	else:
		lock_status_label.text = "🔓 Steuerung frei"
		lock_status_label.add_theme_color_override("font_color", AppTheme.COLOR_SUCCESS)

	for b in [verb_walk_btn, verb_look_btn, verb_take_btn, verb_use_btn, verb_open_btn, verb_close_btn, verb_talk_btn]:
		(b as Button).disabled = (not session.is_active) or locked

	next_dialog_btn.disabled = not session.can_advance_weiter()
	trigger_epilog_btn.disabled = (not session.is_active) or (session.phase != "gameplay") or locked
	quick_save_btn.disabled = not session.is_active

	if session.is_active:
		var cur_room := session.get_current_room()
		var rname := str(cur_room.get("name", session.save_data.get("current_room_id", "")))
		var rstate_key := session.get_active_room_state_key()
		var bg_rel := RoomDocument.get_state_background(cur_room, rstate_key)
		var bg_file := bg_rel.get_file() if not bg_rel.is_empty() else "(kein Bild)"
		phase_status_label.text = "Phase: %s | Kapitel: %s | Raum: %s (Zustand %s) | Bild: %s" % [
			session.phase, str(session.save_data.get("current_chapter_id", "")), rname, rstate_key, bg_file
		]
	else:
		phase_status_label.text = "Testmodus inaktiv – starte links ein Kapitel oder lade einen Snapshot."

	_rebuild_inventory_slots()
	_refresh_log()


func _refresh_log() -> void:
	log_label.text = "\n".join(session.event_log)
