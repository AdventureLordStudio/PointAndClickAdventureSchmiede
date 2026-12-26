extends Control

## Ein-Fenster-Baukasten (v2.0 Relaise 001):
## - Startet direkt in die leere 1024×768-Raumansicht (KEIN Spiel-Startmenü!)
## - Schmale Kopfzeile mit allen Hauptaktionen & Popup-Fenstern
## - Kontext-Werkzeug-Ablage rechts (zeigt nur die Felder für das aktuell ausgewählte Element)
## - Globales Undo/Redo (mindestens 60 Schritte, Strg+Z / Strg+Y)
## - Strikter Lösch-Schutz: Entf & „Ausgewähltes Feld löschen“ löschen NIEMALS den Raum;
##   „Aktuellen Raum löschen“ liegt getrennt in der Kopfzeile mit Bestätigungsabfrage!

const MAX_UNDO_STEPS := 60

@onready var new_project_btn: Button = %NewProjectBtn
@onready var open_project_btn: Button = %OpenProjectBtn
@onready var save_project_btn: Button = %SaveProjectBtn
@onready var global_undo_btn: Button = %GlobalUndoBtn
@onready var global_redo_btn: Button = %GlobalRedoBtn
@onready var chapter_option: OptionButton = %ChapterOption
@onready var add_chapter_btn: Button = %AddChapterBtn
@onready var prev_room_btn: Button = %PrevRoomBtn
@onready var room_counter_label: Label = %RoomCounterLabel
@onready var next_room_btn: Button = %NextRoomBtn
@onready var add_room_btn: Button = %AddRoomBtn
@onready var delete_current_room_btn: Button = %DeleteCurrentRoomBtn
@onready var test_with_prolog_btn: Button = %TestWithPrologBtn
@onready var test_without_prolog_btn: Button = %TestWithoutPrologBtn
@onready var test_epilog_only_btn: Button = %TestEpilogOnlyBtn

@onready var pop_paint_btn: Button = %PopPaintBtn
@onready var pop_prolog_btn: Button = %PopPrologBtn
@onready var pop_cutscenes_btn: Button = %PopCutscenesBtn
@onready var pop_epilog_btn: Button = %PopEpilogBtn
@onready var pop_start_menu_btn: Button = %PopStartMenuBtn
@onready var pop_fonts_btn: Button = %PopFontsBtn
@onready var pop_inv_styles_btn: Button = %PopInventoryStylesBtn
@onready var pop_audio_btn: Button = %PopAudioBtn
@onready var pop_puzzles_btn: Button = %PopPuzzlesBtn
@onready var pop_items_btn: Button = %PopItemsBtn
@onready var pop_characters_btn: Button = %PopCharactersBtn
@onready var pop_dialogs_btn: Button = %PopDialogsBtn
@onready var pop_events_btn: Button = %PopEventsBtn
@onready var pop_export_btn: Button = %PopExportBtn

@onready var mode_select_btn: Button = %ModeSelectBtn
@onready var mode_gray_btn: Button = %ModeGrayFieldBtn
@onready var mode_start_btn: Button = %ModeStartPointBtn
@onready var mode_npc_btn: Button = %ModeNpcBtn
@onready var mode_exit_btn: Button = %ModeExitBtn
@onready var mode_walk_green_btn: Button = %ModeWalkGreenBtn
@onready var mode_obst_rect_btn: Button = %ModeObstRectBtn
@onready var mode_obst_poly_btn: Button = %ModeObstPolyBtn
@onready var pop_last_vertex_btn: Button = %PopLastVertexBtn
@onready var state_a_btn: Button = %StateABtn
@onready var state_b_btn: Button = %StateBBtn
@onready var load_bg_quick_btn: Button = %LoadBgQuickBtn
@onready var exit_templates_bar: HFlowContainer = %ExitTemplatesBar

@onready var room_viewport: RoomViewport = %RoomViewport
@onready var inspector_title: Label = %InspectorTitle
@onready var room_section: VBoxContainer = %RoomSection
@onready var room_name_edit: LineEdit = %RoomNameEdit
@onready var room_state_hint: Label = %RoomStateHint
@onready var room_bg_btn: Button = %RoomBgBtn
@onready var room_bg_path_label: Label = %RoomBgPathLabel
@onready var room_state_b_check: CheckBox = %RoomStateBEnabledCheck
@onready var clear_walk_btn: Button = %ClearWalkBtn
@onready var clear_obstacles_btn: Button = %ClearObstaclesBtn

@onready var object_section: VBoxContainer = %ObjectSection
@onready var obj_name_edit: LineEdit = %ObjNameEdit
@onready var obj_tooltip_edit: LineEdit = %ObjTooltipEdit
@onready var obj_depth_option: OptionButton = %ObjDepthOption
@onready var obj_blocks_below_check: CheckBox = %ObjBlocksBelowCheck
@onready var obj_state_option: OptionButton = %ObjStateOption
@onready var obj_load_image_btn: Button = %ObjLoadImageBtn
@onready var obj_cutscene_option: OptionButton = %ObjCutsceneOption
@onready var obj_test_cutscene_btn: Button = %ObjTestCutsceneBtn
@onready var obj_puzzle_profile_option: OptionButton = %ObjPuzzleProfileOption
@onready var obj_delete_field_btn: Button = %ObjDeleteFieldBtn

@onready var exit_section: VBoxContainer = %ExitSection
@onready var exit_template_option: OptionButton = %ExitTemplateOption
@onready var exit_name_edit: LineEdit = %ExitNameEdit
@onready var exit_target_room_option: OptionButton = %ExitTargetRoomOption
@onready var exit_cutscene_option: OptionButton = %ExitCutsceneOption
@onready var exit_test_cutscene_btn: Button = %ExitTestCutsceneBtn
@onready var exit_cursor_lbl: Label = %ExitCursorLbl
@onready var exit_delete_field_btn: Button = %ExitDeleteFieldBtn

@onready var start_point_section: VBoxContainer = %StartPointSection
@onready var start_x_spin: SpinBox = %StartXSpin
@onready var start_y_spin: SpinBox = %StartYSpin
@onready var start_facing_option: OptionButton = %StartFacingOption

@onready var npc_section: VBoxContainer = %NpcSection
@onready var npc_name_edit: LineEdit = %NpcNameEdit
@onready var npc_char_option: OptionButton = %NpcCharOption
@onready var npc_font_option: OptionButton = %NpcFontOption
@onready var npc_font_size_spin: SpinBox = %NpcFontSizeSpin
@onready var npc_text_color_btn: ColorPickerButton = %NpcTextColorBtn
@onready var npc_outline_color_btn: ColorPickerButton = %NpcOutlineColorBtn
@onready var npc_outline_size_spin: SpinBox = %NpcOutlineSizeSpin
@onready var npc_cond_mode_option: OptionButton = %NpcCondModeOption
@onready var npc_cond_flag_edit: LineEdit = %NpcCondFlagEdit
@onready var npc_draw_bounds_btn: Button = %NpcDrawBoundsBtn
@onready var npc_delete_field_btn: Button = %NpcDeleteFieldBtn

@onready var status_hint_label: Label = %StatusHintLabel
@onready var coords_label: Label = %CoordsLabel
@onready var new_project_dialog: Window = %NewProjectDialog
@onready var open_project_dialog: FileDialog = %OpenProjectDialog
@onready var import_image_dialog: FileDialog = %ImportImageDialog
@onready var confirm_room_delete_dialog: ConfirmationDialog = %ConfirmRoomDeleteDialog
@onready var confirm_clear_walk_dialog: ConfirmationDialog = %ConfirmClearWalkDialog

var _active_chapter_id: String = "chap_01"
var _active_room_id: String = ""
var _active_state_key: String = "A"
var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []
var _syncing_ui: bool = false
var _import_target_kind: String = "background" # "background" oder "object"
var _pending_clear_kind: String = ""
var _exit_template_buttons: Dictionary = {}
var _popup_windows: Dictionary = {} # key -> Window


func _ready() -> void:
	AppTheme.style_primary_button(save_project_btn)
	AppTheme.style_primary_button(test_without_prolog_btn)

	_populate_static_options()
	_build_exit_template_buttons()
	_connect_signals()
	_ensure_scratch_project_ready()
	_select_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
	_set_room_state_key("A")
	_refresh_all()


func _populate_static_options() -> void:

	obj_depth_option.clear()
	for opt in RoomDocument.LAYER_DEPTH_OPTIONS:
		obj_depth_option.add_item(str(opt["label"]))

	obj_state_option.clear()
	obj_state_option.add_item("Zustand A & B (Immer)")
	obj_state_option.add_item("Nur Zustand A")
	obj_state_option.add_item("Nur Zustand B")

	exit_template_option.clear()
	for tmpl in RoomDocument.EXIT_TEMPLATES:
		exit_template_option.add_item("%s %s" % [str(tmpl["icon"]), str(tmpl["name"])])

	start_facing_option.clear()
	for f in [["front", "Vorne (zum Spieler)"], ["back", "Hinten (in den Raum)"], ["left", "Links"], ["right", "Rechts"]]:
		start_facing_option.add_item(str(f[1]))
		start_facing_option.set_item_metadata(start_facing_option.item_count - 1, str(f[0]))

	npc_cond_mode_option.clear()
	npc_cond_mode_option.add_item("Immer in diesem Raum sichtbar")
	npc_cond_mode_option.add_item("Nur sichtbar wenn Ereignis-Schalter AN ist")
	npc_cond_mode_option.add_item("Ausblenden sobald Ereignis-Schalter AN ist")


func _build_exit_template_buttons() -> void:
	for tmpl in RoomDocument.EXIT_TEMPLATES:
		var tid := str(tmpl["id"])
		var btn := Button.new()
		btn.toggle_mode = true
		btn.text = "%s %s" % [str(tmpl["icon"]), str(tmpl["name"])]
		btn.tooltip_text = "Ausgangs-Vorlage „%s“ (Mauszeiger: %s) – auf der Kulisse aufziehen" % [str(tmpl["name"]), str(tmpl["hover_cursor"])]
		btn.pressed.connect(func() -> void:
			room_viewport.active_exit_template_id = tid
			_select_edit_mode(RoomViewport.EditMode.DRAW_EXIT)
			_update_exit_template_button_states()
			_set_status("Ausgang „%s“ gewählt – ziehe jetzt das Ausgangs-Feld auf der Kulisse auf." % str(tmpl["name"]))
		)
		exit_templates_bar.add_child(btn)
		_exit_template_buttons[tid] = btn
	_update_exit_template_button_states()


func _update_exit_template_button_states() -> void:
	for tid in _exit_template_buttons.keys():
		(_exit_template_buttons[tid] as Button).button_pressed = (str(tid) == room_viewport.active_exit_template_id)


func _connect_signals() -> void:
	new_project_btn.pressed.connect(func() -> void: new_project_dialog.open_wizard(false))
	open_project_btn.pressed.connect(func() -> void:
		var root_dir := AppConstants.get_default_projects_root()
		if DirAccess.dir_exists_absolute(root_dir):
			open_project_dialog.current_dir = root_dir
		open_project_dialog.popup_centered(Vector2i(820, 540))
	)
	save_project_btn.pressed.connect(_on_save_pressed)
	global_undo_btn.pressed.connect(undo_edit)
	global_redo_btn.pressed.connect(redo_edit)

	chapter_option.item_selected.connect(_on_chapter_selected)
	add_chapter_btn.pressed.connect(_on_add_chapter)
	prev_room_btn.pressed.connect(func() -> void: _step_room(-1))
	next_room_btn.pressed.connect(func() -> void: _step_room(1))
	add_room_btn.pressed.connect(_on_add_room)
	delete_current_room_btn.pressed.connect(_on_request_delete_current_room)
	confirm_room_delete_dialog.confirmed.connect(_on_confirm_delete_current_room)
	confirm_clear_walk_dialog.confirmed.connect(_on_confirm_clear_walk)
	test_with_prolog_btn.pressed.connect(func() -> void: _run_test_mode("with_prolog"))
	test_without_prolog_btn.pressed.connect(func() -> void: _run_test_mode("without_prolog"))
	test_epilog_only_btn.pressed.connect(func() -> void: _run_test_mode("epilog_only"))

	pop_paint_btn.pressed.connect(func() -> void: open_popup("paint", "Grafik-Editor", "res://src/editors/paint/paint_editor_panel.tscn", Vector2i(1240, 800)))
	pop_prolog_btn.pressed.connect(func() -> void: _open_story_popup("prolog", "Prolog bearbeiten"))
	pop_cutscenes_btn.pressed.connect(func() -> void: _open_story_popup("cutscene", "Zwischensequenzen"))
	pop_epilog_btn.pressed.connect(func() -> void: _open_story_popup("epilog", "Epilog bearbeiten"))
	pop_start_menu_btn.pressed.connect(func() -> void: open_popup("start_menu", "Startmenü (nur für den Player)", "res://src/editors/startmenu/start_menu_editor_panel.tscn", Vector2i(1040, 760)))
	pop_fonts_btn.pressed.connect(func() -> void: open_popup("fonts", "Schriften (Editor & Spiel)", "res://src/editors/ui_style/ui_style_editor_panel.tscn", Vector2i(1180, 780)))
	pop_inv_styles_btn.pressed.connect(func() -> void: open_popup("ui_style", "Inventar-Stile & Schablonen", "res://src/editors/ui_style/ui_style_editor_panel.tscn", Vector2i(1180, 780)))
	pop_audio_btn.pressed.connect(func() -> void: open_popup("audio", "Audio-Browser & Stimmen", "res://src/editors/audio/audio_browser_panel.tscn", Vector2i(1120, 740)))
	pop_puzzles_btn.pressed.connect(func() -> void: open_popup("puzzles", "Rätsel-Profile", "res://src/editors/puzzle/puzzle_profile_panel.tscn", Vector2i(1120, 760)))
	pop_items_btn.pressed.connect(func() -> void: open_popup("items", "Gegenstände & Inventar", "res://src/editors/item/item_editor_panel.tscn", Vector2i(1120, 740)))
	pop_characters_btn.pressed.connect(func() -> void: open_popup("characters", "Figuren & Animationen", "res://src/editors/character/character_editor_panel.tscn", Vector2i(1120, 740)))
	pop_dialogs_btn.pressed.connect(func() -> void: open_popup("dialogs", "Dialoge", "res://src/editors/dialog/dialog_editor_panel.tscn", Vector2i(1120, 740)))
	pop_events_btn.pressed.connect(func() -> void: open_popup("events", "Aktionen & Bedingungen", "res://src/editors/event/event_editor_panel.tscn", Vector2i(1140, 740)))
	pop_export_btn.pressed.connect(func() -> void: open_popup("export", "Fertiges Spiel exportieren", "res://src/editors/export/export_panel.tscn", Vector2i(1020, 720)))

	mode_select_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.SELECT_MOVE))
	mode_gray_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.DRAW_GRAY_FIELD))
	mode_start_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.PLACE_START_POINT))
	mode_npc_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.PLACE_NPC))
	mode_exit_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.DRAW_EXIT))
	mode_walk_green_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.DRAW_WALKABLE))
	mode_obst_rect_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.DRAW_OBSTACLE_RECT))
	mode_obst_poly_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.DRAW_OBSTACLE))
	pop_last_vertex_btn.pressed.connect(func() -> void:
		if not room_viewport.undo_last_polygon_point():
			_set_status("Gerade wird keine neue Fläche gezeichnet. Rechtsklick direkt auf einen Punkt löscht ihn.")
	)
	state_a_btn.pressed.connect(func() -> void: _set_room_state_key("A"))
	state_b_btn.pressed.connect(func() -> void: _set_room_state_key("B"))
	load_bg_quick_btn.pressed.connect(func() -> void: _open_image_import("background"))
	room_bg_btn.pressed.connect(func() -> void: _open_image_import("background"))
	obj_load_image_btn.pressed.connect(func() -> void: _open_image_import("object"))

	room_viewport.about_to_modify.connect(_push_undo_snapshot)
	room_viewport.room_modified.connect(_on_viewport_room_modified)
	room_viewport.selection_changed.connect(func(_k: String, _id: String) -> void: _refresh_inspector())
	room_viewport.cursor_moved.connect(func(p: Vector2) -> void: coords_label.text = "%d × %d px" % [int(p.x), int(p.y)])
	room_viewport.navigation_feedback.connect(_set_status)

	# Rechte Werkzeug-Ablage
	room_name_edit.text_submitted.connect(_on_room_name_changed)
	room_name_edit.focus_exited.connect(func() -> void: _on_room_name_changed(room_name_edit.text))
	room_state_b_check.toggled.connect(func(v: bool) -> void:
		if _syncing_ui:
			return
		var r := _get_active_room()
		if not r.is_empty():
			_push_undo_snapshot()
			RoomDocument.ensure_v2_room_fields(r)
			r["room_states"]["B"]["enabled"] = v
			ProjectManager.mark_dirty()
	)
	clear_walk_btn.pressed.connect(func() -> void:
		_pending_clear_kind = "walkable"
		confirm_clear_walk_dialog.dialog_text = "Soll der grüne Laufbereich in Zustand %s wirklich geleert werden?" % _active_state_key
		confirm_clear_walk_dialog.popup_centered(Vector2i(440, 140))
	)
	clear_obstacles_btn.pressed.connect(func() -> void:
		_pending_clear_kind = "obstacles"
		confirm_clear_walk_dialog.dialog_text = "Sollen alle roten Sperr-Inseln in Zustand %s wirklich geleert werden?" % _active_state_key
		confirm_clear_walk_dialog.popup_centered(Vector2i(440, 140))
	)

	obj_name_edit.text_changed.connect(_on_obj_props_changed)
	obj_tooltip_edit.text_changed.connect(_on_obj_props_changed)
	obj_depth_option.item_selected.connect(func(_i: int) -> void: _on_obj_props_changed(""))
	obj_blocks_below_check.toggled.connect(func(_v: bool) -> void: _on_obj_props_changed(""))
	obj_state_option.item_selected.connect(func(_i: int) -> void: _on_obj_props_changed(""))
	obj_cutscene_option.item_selected.connect(func(_i: int) -> void: _on_obj_props_changed(""))
	obj_puzzle_profile_option.item_selected.connect(func(_i: int) -> void: _on_obj_props_changed(""))
	obj_test_cutscene_btn.pressed.connect(_on_test_linked_object_cutscene)
	obj_delete_field_btn.pressed.connect(delete_selected_element)

	exit_template_option.item_selected.connect(_on_exit_template_changed)
	exit_name_edit.text_changed.connect(func(_t: String) -> void: _on_exit_props_changed())
	exit_target_room_option.item_selected.connect(func(_i: int) -> void: _on_exit_props_changed())
	exit_cutscene_option.item_selected.connect(func(_i: int) -> void: _on_exit_props_changed())
	exit_test_cutscene_btn.pressed.connect(_on_test_linked_exit_cutscene)
	exit_delete_field_btn.pressed.connect(delete_selected_element)

	start_x_spin.value_changed.connect(func(_v: float) -> void: _on_start_props_changed())
	start_y_spin.value_changed.connect(func(_v: float) -> void: _on_start_props_changed())
	start_facing_option.item_selected.connect(func(_i: int) -> void: _on_start_props_changed())

	npc_name_edit.text_changed.connect(func(_t: String) -> void: _on_npc_props_changed())
	npc_char_option.item_selected.connect(func(_i: int) -> void: _on_npc_props_changed())
	npc_font_option.item_selected.connect(func(_i: int) -> void: _on_npc_props_changed())
	npc_font_size_spin.value_changed.connect(func(_v: float) -> void: _on_npc_props_changed())
	npc_text_color_btn.color_changed.connect(func(_c: Color) -> void: _on_npc_props_changed())
	npc_outline_color_btn.color_changed.connect(func(_c: Color) -> void: _on_npc_props_changed())
	npc_outline_size_spin.value_changed.connect(func(_v: float) -> void: _on_npc_props_changed())
	npc_cond_mode_option.item_selected.connect(func(_i: int) -> void: _on_npc_props_changed())
	npc_cond_flag_edit.text_changed.connect(func(_t: String) -> void: _on_npc_props_changed())
	npc_draw_bounds_btn.pressed.connect(func() -> void:
		_select_edit_mode(RoomViewport.EditMode.DRAW_NPC_BOUNDS)
		_set_status("Ziehe jetzt auf der Kulisse ein Rechteck für den Bewegungsbereich dieses NPCs auf.")
	)
	npc_delete_field_btn.pressed.connect(delete_selected_element)

	new_project_dialog.project_requested.connect(_on_new_project_requested)
	open_project_dialog.file_selected.connect(func(p: String) -> void:
		var res := ProjectManager.open_project(p)
		if not res["ok"]:
			_set_status(str(res["error"]))
	)
	import_image_dialog.file_selected.connect(_on_image_import_selected)

	ProjectManager.project_loaded.connect(func(_b: Dictionary) -> void:
		_undo_stack.clear()
		_redo_stack.clear()
		_active_room_id = ""
		_refresh_all()
	)
	ProjectManager.status_message.connect(func(msg: String, _err: bool) -> void: _set_status(msg))


func _ensure_scratch_project_ready() -> void:
	## Startet den Maker direkt in einer leeren, sofort bedienbaren 1024×768-Raumansicht!
	if ProjectManager.is_project_open:
		return
	var cfg := ProjectSchema.create_default_project("Neues Adventure", "", Vector2i(1024, 768), "keep_with_bars", "cartoon", false)
	var rooms: Dictionary = {
		"room_start": ProjectSchema.create_default_room("room_start", "chap_01", "Startraum")
	}
	RoomDocument.ensure_v2_room_fields(rooms["room_start"])
	ProjectManager.current_bundle = {
		"project_dir": "",
		"config": cfg,
		"chapters": ProjectSchema.create_default_chapters("room_start"),
		"rooms": rooms,
		"items": ProjectSchema.create_empty_collection("items"),
		"characters": ProjectSchema.create_default_characters(true),
		"dialogs": ProjectSchema.create_empty_collection("dialogs"),
		"events": ProjectSchema.create_empty_collection("events"),
		"puzzles": ProjectSchema.create_empty_collection("puzzles"),
		"cutscenes": ProjectSchema.create_empty_collection("cutscenes"),
		"variables": ProjectSchema.create_default_variables(),
		"audio_library": AudioCatalogSchema.create_default_project_audio_library(),
		"voice_profiles": AudioCatalogSchema.create_default_project_voice_profiles(),
		"ui_styles": UiStyleDocument.create_default_ui_styles(),
		"startmenu": StartMenuDocument.create_default("Neues Adventure"),
		"story_sequences": {"prologs": {}, "epilogs": {}, "named_cutscenes": {}},
		"puzzle_profiles": {},
	}
	ProjectManager.is_project_open = true
	ProjectManager.is_dirty = false


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed and event.keycode == KEY_Z:
			undo_edit()
			get_viewport().set_input_as_handled()
		elif event.ctrl_pressed and event.keycode == KEY_Y:
			redo_edit()
			get_viewport().set_input_as_handled()
		elif event.ctrl_pressed and event.keycode == KEY_S:
			_on_save_pressed()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_DELETE:
			# Strikter Lösch-Schutz: Entf löscht AUSSCHLIESSLICH das markierte Feld / den Wegpunkt – NIEMALS den Raum!
			var focused := get_viewport().gui_get_focus_owner()
			if not (focused is LineEdit or focused is TextEdit):
				if delete_selected_element():
					get_viewport().set_input_as_handled()
		elif event.keycode == KEY_BACKSPACE:
			var focused2 := get_viewport().gui_get_focus_owner()
			if not (focused2 is LineEdit or focused2 is TextEdit):
				if room_viewport.undo_last_polygon_point():
					get_viewport().set_input_as_handled()


func delete_selected_element() -> bool:
	var ok := room_viewport.delete_selected_element()
	if ok:
		_refresh_inspector()
	return ok


func _push_undo_snapshot() -> void:
	var room := _get_active_room()
	if room.is_empty():
		return
	_undo_stack.append({"room_id": _active_room_id, "room_copy": room.duplicate(true)})
	while _undo_stack.size() > MAX_UNDO_STEPS:
		_undo_stack.pop_front()
	_redo_stack.clear()
	_update_undo_buttons()


func undo_edit() -> bool:
	if _undo_stack.is_empty() or not ProjectManager.is_project_open:
		return false
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	var entry: Dictionary = _undo_stack.pop_back()
	var rid := str(entry["room_id"])
	if not rooms.has(rid):
		_update_undo_buttons()
		return false
	_redo_stack.append({"room_id": rid, "room_copy": (rooms[rid] as Dictionary).duplicate(true)})
	rooms[rid] = entry["room_copy"]
	_active_room_id = rid
	ProjectManager.mark_dirty()
	_load_active_room()
	_update_undo_buttons()
	_set_status("↶ Rückgängig ausgeführt.")
	return true


func redo_edit() -> bool:
	if _redo_stack.is_empty() or not ProjectManager.is_project_open:
		return false
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	var entry: Dictionary = _redo_stack.pop_back()
	var rid := str(entry["room_id"])
	if not rooms.has(rid):
		_update_undo_buttons()
		return false
	_undo_stack.append({"room_id": rid, "room_copy": (rooms[rid] as Dictionary).duplicate(true)})
	rooms[rid] = entry["room_copy"]
	_active_room_id = rid
	ProjectManager.mark_dirty()
	_load_active_room()
	_update_undo_buttons()
	_set_status("↷ Wiederhergestellt.")
	return true


func _update_undo_buttons() -> void:
	global_undo_btn.disabled = _undo_stack.is_empty()
	global_redo_btn.disabled = _redo_stack.is_empty()


func _select_edit_mode(mode_id: int) -> void:
	room_viewport.cancel_active_polygon()
	room_viewport.edit_mode = mode_id
	mode_select_btn.button_pressed = (mode_id == RoomViewport.EditMode.SELECT_MOVE)
	mode_gray_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_GRAY_FIELD)
	mode_start_btn.button_pressed = (mode_id == RoomViewport.EditMode.PLACE_START_POINT)
	mode_npc_btn.button_pressed = (mode_id == RoomViewport.EditMode.PLACE_NPC)
	mode_exit_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_EXIT)
	mode_walk_green_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_WALKABLE)
	mode_obst_rect_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_OBSTACLE_RECT)
	mode_obst_poly_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_OBSTACLE)
	exit_templates_bar.visible = (mode_id == RoomViewport.EditMode.DRAW_EXIT)


func _set_room_state_key(key: String) -> void:
	_active_state_key = "B" if key == "B" else "A"
	state_a_btn.button_pressed = (_active_state_key == "A")
	state_b_btn.button_pressed = (_active_state_key == "B")
	room_viewport.set_active_state_key(_active_state_key)
	_refresh_inspector()


func _get_active_room() -> Dictionary:
	if not ProjectManager.is_project_open:
		return {}
	return ProjectManager.current_bundle.get("rooms", {}).get(_active_room_id, {})


func _get_chapter_room_ids() -> Array[String]:
	var out: Array[String] = []
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	var keys := rooms.keys()
	keys.sort()
	for k in keys:
		var r: Dictionary = rooms[k]
		if str(r.get("chapter_id", "chap_01")) == _active_chapter_id:
			out.append(str(k))
	if out.is_empty():
		for k in keys:
			out.append(str(k))
	return out


func _refresh_all() -> void:
	if not ProjectManager.is_project_open:
		return
	var bundle := ProjectManager.current_bundle
	_syncing_ui = true
	chapter_option.clear()
	var chaps := ChapterDocument.get_chapters(bundle)
	var sel_idx := 0
	for i in range(chaps.size()):
		var ch: Dictionary = chaps[i]
		var cid := str(ch["id"])
		chapter_option.add_item("%s (kapitel_%02d)" % [str(ch.get("title", cid)), i + 1])
		chapter_option.set_item_metadata(i, cid)
		if cid == _active_chapter_id:
			sel_idx = i
	if chapter_option.item_count > 0:
		chapter_option.select(sel_idx)
		_active_chapter_id = str(chapter_option.get_item_metadata(sel_idx))
	_syncing_ui = false

	var rids := _get_chapter_room_ids()
	if rids.is_empty():
		var created := RoomDocument.create_room_in_bundle(bundle, "Startraum", _active_chapter_id)
		_active_room_id = str(created["id"])
	elif not rids.has(_active_room_id):
		_active_room_id = rids[0]

	_load_active_room()
	_update_undo_buttons()


func _load_active_room() -> void:
	var rids := _get_chapter_room_ids()
	var idx := rids.find(_active_room_id)
	var room := _get_active_room()
	if room.is_empty():
		return
	RoomDocument.ensure_v2_room_fields(room)
	room_counter_label.text = "%s (%d/%d)" % [str(room.get("name", _active_room_id)), maxi(1, idx + 1), maxi(1, rids.size())]
	prev_room_btn.disabled = (rids.size() <= 1)
	next_room_btn.disabled = (rids.size() <= 1)
	delete_current_room_btn.disabled = (ProjectManager.current_bundle.get("rooms", {}).size() <= 1)

	var disp: Dictionary = ProjectManager.get_config().get("display", {})
	room_viewport.load_room(room, ProjectManager.get_project_dir(), Vector2(1024, 768), str(disp.get("aspect_mode", "keep_with_bars")))
	room_viewport.set_active_state_key(_active_state_key)
	_refresh_inspector()


func _refresh_inspector() -> void:
	var room := _get_active_room()
	if room.is_empty():
		return
	_syncing_ui = true
	room_section.visible = false
	object_section.visible = false
	exit_section.visible = false
	start_point_section.visible = false
	npc_section.visible = false

	var kind := room_viewport.selected_kind
	var sid := room_viewport.selected_id

	if kind == "object" and not sid.is_empty():
		var obj := RoomDocument.find_object(room, sid)
		if not obj.is_empty():
			inspector_title.text = "Objektfeld bearbeiten"
			object_section.visible = true
			obj_name_edit.text = str(obj.get("name", ""))
			obj_tooltip_edit.text = str(obj.get("tooltip_text", obj.get("name", "")))
			var depth := str(obj.get("layer_depth", "middle"))
			obj_depth_option.select(0 if depth == "back" else (2 if depth == "front" else 1))
			obj_blocks_below_check.button_pressed = bool(obj.get("blocks_objects_below", false))
			var ostate := str(obj.get("only_in_state", ""))
			obj_state_option.select(1 if ostate == "A" else (2 if ostate == "B" else 0))
			_fill_cutscene_option(obj_cutscene_option, str(obj.get("linked_cutscene_id", "")))
			obj_test_cutscene_btn.disabled = str(obj.get("linked_cutscene_id", "")).strip_edges().is_empty()
			_fill_puzzle_profile_option(obj_puzzle_profile_option, str(obj.get("linked_puzzle_profile_id", "")))
			_syncing_ui = false
			return

	if kind == "exit" and not sid.is_empty():
		var ex := RoomDocument.find_exit(room, sid)
		if not ex.is_empty():
			inspector_title.text = "Ausgang bearbeiten"
			exit_section.visible = true
			var tid := str(ex.get("template_id", "tuer"))
			for i in range(RoomDocument.EXIT_TEMPLATES.size()):
				if str(RoomDocument.EXIT_TEMPLATES[i]["id"]) == tid:
					exit_template_option.select(i)
					break
			exit_name_edit.text = str(ex.get("name", ""))
			exit_cursor_lbl.text = "Hover-Mauszeiger: %s" % str(ex.get("hover_cursor", "exit_door"))
			exit_target_room_option.clear()
			exit_target_room_option.add_item("(Noch keinen Zielraum gewählt)")
			exit_target_room_option.set_item_metadata(0, "")
			var sel_r := 0
			var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
			var rkeys := rooms.keys()
			rkeys.sort()
			for rk in rkeys:
				var r_id := str(rk)
				var r_idx := exit_target_room_option.item_count
				exit_target_room_option.add_item(str(rooms[r_id].get("name", r_id)))
				exit_target_room_option.set_item_metadata(r_idx, r_id)
				if r_id == str(ex.get("target_room_id", "")):
					sel_r = r_idx
			exit_target_room_option.select(sel_r)
			_fill_cutscene_option(exit_cutscene_option, str(ex.get("linked_cutscene_id", "")))
			exit_test_cutscene_btn.disabled = str(ex.get("linked_cutscene_id", "")).strip_edges().is_empty()
			_syncing_ui = false
			return

	if kind == "start_point":
		inspector_title.text = "Startpunkt der Spielfigur"
		start_point_section.visible = true
		var ps := RoomDocument.get_player_start(room)
		var sp: Array = ps.get("position", [512, 580])
		start_x_spin.value = float(sp[0]) if sp.size() >= 2 else 512.0
		start_y_spin.value = float(sp[1]) if sp.size() >= 2 else 580.0
		var fac := str(ps.get("facing", "front"))
		for i in range(start_facing_option.item_count):
			if str(start_facing_option.get_item_metadata(i)) == fac:
				start_facing_option.select(i)
				break
		_syncing_ui = false
		return

	if kind == "npc" and not sid.is_empty():
		var npc := RoomDocument.find_npc(room, sid)
		if not npc.is_empty():
			inspector_title.text = "NPC bearbeiten"
			npc_section.visible = true
			npc_name_edit.text = str(npc.get("name", ""))
			npc_char_option.clear()
			npc_char_option.add_item("(Einfache Figur)")
			npc_char_option.set_item_metadata(0, "")
			var sel_c := 0
			for ch in CharacterDocument.get_characters(ProjectManager.current_bundle):
				if bool(ch.get("is_playable", false)):
					continue
				var idx_c := npc_char_option.item_count
				npc_char_option.add_item(str(ch.get("name", ch["id"])))
				npc_char_option.set_item_metadata(idx_c, str(ch["id"]))
				if str(ch["id"]) == str(npc.get("character_id", "")):
					sel_c = idx_c
			npc_char_option.select(sel_c)
			_fill_font_option(npc_font_option, str(npc.get("dialog_font_id", "")))
			npc_font_size_spin.value = float(npc.get("dialog_font_size", 18))
			npc_text_color_btn.color = Color.html(str(npc.get("text_color", "#A7D8FF")))
			npc_outline_color_btn.color = Color.html(str(npc.get("outline_color", "#000000")))
			npc_outline_size_spin.value = float(npc.get("outline_size", 2))
			var vc: Dictionary = npc.get("visible_condition", {})
			var mode := str(vc.get("mode", "always"))
			npc_cond_mode_option.select(1 if mode == "flag_true" else (2 if mode == "flag_false" else 0))
			npc_cond_flag_edit.text = str(vc.get("flag_name", ""))
			npc_cond_flag_edit.visible = (mode != "always")
			_syncing_ui = false
			return

	# Standard: Raum-Einstellungen
	inspector_title.text = "Raum-Einstellungen (Zustand %s)" % _active_state_key
	room_section.visible = true
	room_name_edit.text = str(room.get("name", ""))
	room_state_hint.text = "Du bearbeitest gerade Zustand %s (%s)." % [_active_state_key, "Standard" if _active_state_key == "A" else "Verändert"]
	var bg := RoomDocument.get_state_background(room, _active_state_key)
	room_bg_path_label.text = bg if not bg.is_empty() else "Noch kein Hintergrundbild für Zustand %s gewählt." % _active_state_key
	room_state_b_check.button_pressed = bool(room.get("room_states", {}).get("B", {}).get("enabled", false))
	_syncing_ui = false


func _fill_cutscene_option(opt: OptionButton, selected_id: String) -> void:
	opt.clear()
	opt.add_item("(Keine Zwischensequenz)")
	opt.set_item_metadata(0, "")
	var sel := 0
	var cuts := StorySequenceDocument.get_named_cutscenes(ProjectManager.current_bundle)
	var keys := cuts.keys()
	keys.sort()
	for ck in keys:
		var cid := str(ck)
		var idx := opt.item_count
		opt.add_item(str(cuts[cid].get("name", cid)))
		opt.set_item_metadata(idx, cid)
		if cid == selected_id:
			sel = idx
	opt.select(sel)


func _fill_puzzle_profile_option(opt: OptionButton, selected_id: String) -> void:
	opt.clear()
	opt.add_item("(Kein Rätsel-Profil)")
	opt.set_item_metadata(0, "")
	var sel := 0
	var profs := PuzzleProfileDocument.ensure_profiles(ProjectManager.current_bundle)
	var keys := profs.keys()
	keys.sort()
	for pk in keys:
		var pid := str(pk)
		var idx := opt.item_count
		opt.add_item(str(profs[pid].get("name", pid)))
		opt.set_item_metadata(idx, pid)
		if pid == selected_id:
			sel = idx
	opt.select(sel)


func _fill_font_option(opt: OptionButton, selected_id: String) -> void:
	opt.clear()
	opt.add_item("(Globale Dialog-Standardschrift)")
	opt.set_item_metadata(0, "")
	var sel := 0
	for f in FontManager.get_all_fonts(ProjectManager.current_bundle):
		var fid := str(f.get("id", ""))
		var idx := opt.item_count
		opt.add_item(str(f.get("name", f.get("label", fid))))
		opt.set_item_metadata(idx, fid)
		if fid == selected_id:
			sel = idx
	opt.select(sel)


func _on_viewport_room_modified() -> void:
	ProjectManager.mark_dirty()
	_refresh_inspector()


func _on_room_name_changed(new_name: String) -> void:
	if _syncing_ui:
		return
	var r := _get_active_room()
	var clean := new_name.strip_edges()
	if r.is_empty() or clean.is_empty() or str(r.get("name", "")) == clean:
		return
	_push_undo_snapshot()
	r["name"] = clean
	ProjectManager.mark_dirty()
	var rids := _get_chapter_room_ids()
	room_counter_label.text = "%s (%d/%d)" % [clean, maxi(1, rids.find(_active_room_id) + 1), maxi(1, rids.size())]


func _on_obj_props_changed(_unused: String) -> void:
	if _syncing_ui or room_viewport.selected_kind != "object":
		return
	var r := _get_active_room()
	var obj := RoomDocument.find_object(r, room_viewport.selected_id)
	if obj.is_empty():
		return
	obj["name"] = obj_name_edit.text
	obj["tooltip_text"] = obj_tooltip_edit.text
	var depth_ids := ["back", "middle", "front"]
	RoomDocument.set_object_layer_depth(r, room_viewport.selected_id, depth_ids[clampi(obj_depth_option.selected, 0, 2)])
	RoomDocument.set_object_blocks_below(r, room_viewport.selected_id, obj_blocks_below_check.button_pressed)
	var state_vals := ["", "A", "B"]
	obj["only_in_state"] = state_vals[clampi(obj_state_option.selected, 0, 2)]
	var lcid := str(obj_cutscene_option.get_item_metadata(obj_cutscene_option.selected)) if obj_cutscene_option.selected >= 0 else ""
	obj["linked_cutscene_id"] = lcid
	obj_test_cutscene_btn.disabled = lcid.is_empty()
	if obj_puzzle_profile_option.selected >= 0:
		obj["linked_puzzle_profile_id"] = str(obj_puzzle_profile_option.get_item_metadata(obj_puzzle_profile_option.selected))
	ProjectManager.mark_dirty()
	room_viewport.queue_redraw()


func _on_test_linked_object_cutscene() -> void:
	var r := _get_active_room()
	var obj := RoomDocument.find_object(r, room_viewport.selected_id)
	var lcid := str(obj.get("linked_cutscene_id", "")).strip_edges()
	var seq := StorySequenceDocument.find_named_cutscene(ProjectManager.current_bundle, lcid)
	if seq.is_empty():
		_set_status("Bitte wähle zuerst eine gespeicherte Zwischensequenz aus.")
		return
	_run_single_sequence_test(seq)


func _on_test_linked_exit_cutscene() -> void:
	var r := _get_active_room()
	var ex := RoomDocument.find_exit(r, room_viewport.selected_id)
	var lcid := str(ex.get("linked_cutscene_id", "")).strip_edges()
	var seq := StorySequenceDocument.find_named_cutscene(ProjectManager.current_bundle, lcid)
	if seq.is_empty():
		_set_status("Bitte wähle zuerst eine gespeicherte Zwischensequenz aus.")
		return
	_run_single_sequence_test(seq)


func _on_exit_template_changed(idx: int) -> void:
	if _syncing_ui or room_viewport.selected_kind != "exit":
		return
	var r := _get_active_room()
	var ex := RoomDocument.find_exit(r, room_viewport.selected_id)
	if ex.is_empty() or idx < 0 or idx >= RoomDocument.EXIT_TEMPLATES.size():
		return
	_push_undo_snapshot()
	var tmpl: Dictionary = RoomDocument.EXIT_TEMPLATES[idx]
	ex["template_id"] = str(tmpl["id"])
	ex["name"] = str(tmpl["name"])
	ex["hover_cursor"] = str(tmpl["hover_cursor"])
	ex["target_facing"] = str(tmpl["default_facing"])
	ProjectManager.mark_dirty()
	_refresh_inspector()
	room_viewport.queue_redraw()


func _on_exit_props_changed() -> void:
	if _syncing_ui or room_viewport.selected_kind != "exit":
		return
	var r := _get_active_room()
	var ex := RoomDocument.find_exit(r, room_viewport.selected_id)
	if ex.is_empty():
		return
	ex["name"] = exit_name_edit.text
	if exit_target_room_option.selected >= 0:
		ex["target_room_id"] = str(exit_target_room_option.get_item_metadata(exit_target_room_option.selected))
	var lcid := str(exit_cutscene_option.get_item_metadata(exit_cutscene_option.selected)) if exit_cutscene_option.selected >= 0 else ""
	ex["linked_cutscene_id"] = lcid
	exit_test_cutscene_btn.disabled = lcid.is_empty()
	ProjectManager.mark_dirty()
	room_viewport.queue_redraw()


func _on_start_props_changed() -> void:
	if _syncing_ui:
		return
	var r := _get_active_room()
	if r.is_empty():
		return
	var fac := str(start_facing_option.get_item_metadata(start_facing_option.selected)) if start_facing_option.selected >= 0 else "front"
	RoomDocument.set_player_start(r, Vector2(start_x_spin.value, start_y_spin.value), fac)
	ProjectManager.mark_dirty()
	room_viewport.queue_redraw()


func _on_npc_props_changed() -> void:
	if _syncing_ui or room_viewport.selected_kind != "npc":
		return
	var r := _get_active_room()
	var npc := RoomDocument.find_npc(r, room_viewport.selected_id)
	if npc.is_empty():
		return
	npc["name"] = npc_name_edit.text
	if npc_char_option.selected >= 0:
		npc["character_id"] = str(npc_char_option.get_item_metadata(npc_char_option.selected))
	if npc_font_option.selected >= 0:
		npc["dialog_font_id"] = str(npc_font_option.get_item_metadata(npc_font_option.selected))
	npc["dialog_font_size"] = int(npc_font_size_spin.value)
	npc["text_color"] = "#" + npc_text_color_btn.color.to_html(false).to_upper()
	npc["outline_color"] = "#" + npc_outline_color_btn.color.to_html(false).to_upper()
	npc["outline_size"] = int(npc_outline_size_spin.value)
	var modes := ["always", "flag_true", "flag_false"]
	var m: String = modes[clampi(npc_cond_mode_option.selected, 0, 2)]
	npc["visible_condition"] = {"mode": m, "flag_name": npc_cond_flag_edit.text.strip_edges()}
	npc_cond_flag_edit.visible = (m != "always")
	ProjectManager.mark_dirty()
	room_viewport.queue_redraw()


func _on_chapter_selected(idx: int) -> void:
	if _syncing_ui or idx < 0:
		return
	_active_chapter_id = str(chapter_option.get_item_metadata(idx))
	_active_room_id = ""
	_refresh_all()


func _on_add_chapter() -> void:
	var chaps := ChapterDocument.get_chapters(ProjectManager.current_bundle)
	var num := chaps.size() + 1
	var created := ChapterDocument.create_chapter(ProjectManager.current_bundle, "Kapitel %d" % num)
	_active_chapter_id = str(created["id"])
	var r := RoomDocument.create_room_in_bundle(ProjectManager.current_bundle, "Kapitel %d – Startraum" % num, _active_chapter_id)
	created["start_room_id"] = str(r["id"])
	_active_room_id = str(r["id"])
	ProjectManager.mark_dirty()
	_refresh_all()
	_set_status("Kapitel %d angelegt (Ordner chapters/kapitel_%02d/)." % [num, num])


func _step_room(delta: int) -> void:
	var rids := _get_chapter_room_ids()
	if rids.size() <= 1:
		return
	var cur := rids.find(_active_room_id)
	var nxt := (cur + delta + rids.size()) % rids.size()
	_active_room_id = rids[nxt]
	_load_active_room()


func _on_add_room() -> void:
	var count: int = (ProjectManager.current_bundle.get("rooms", {}) as Dictionary).size() + 1
	var created := RoomDocument.create_room_in_bundle(ProjectManager.current_bundle, "Raum %d" % count, _active_chapter_id)
	_active_room_id = str(created["id"])
	ProjectManager.mark_dirty()
	_load_active_room()
	_set_status("Neuer Raum „%s“ angelegt." % str(created["name"]))


func _on_request_delete_current_room() -> void:
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	if rooms.size() <= 1:
		_set_status("Mindestens ein Raum muss im Projekt bleiben.")
		return
	var r := _get_active_room()
	confirm_room_delete_dialog.dialog_text = "Soll der Raum „%s“ wirklich gelöscht werden? Alle Felder und Wegpunkte dieses Raumes gehen verloren." % str(r.get("name", _active_room_id))
	confirm_room_delete_dialog.popup_centered(Vector2i(480, 150))


func _on_confirm_delete_current_room() -> void:
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	if rooms.size() <= 1 or not rooms.has(_active_room_id):
		return
	var old_name := str(rooms[_active_room_id].get("name", _active_room_id))
	rooms.erase(_active_room_id)
	_active_room_id = ""
	ProjectManager.mark_dirty()
	_refresh_all()
	_set_status("Raum „%s“ gelöscht." % old_name)


func _on_confirm_clear_walk() -> void:
	var r := _get_active_room()
	if r.is_empty():
		return
	_push_undo_snapshot()
	var container := RoomDocument.get_state_polygon_container(r, _active_state_key)
	if _pending_clear_kind == "walkable":
		container["walkable_polygons"] = []
	elif _pending_clear_kind == "obstacles":
		container["obstacle_polygons"] = []
	room_viewport.rebuild_navigation()
	room_viewport.queue_redraw()
	ProjectManager.mark_dirty()
	_set_status("Flächen für Zustand %s geleert (Strg+Z macht es rückgängig)." % _active_state_key)


func _on_save_pressed() -> void:
	if str(ProjectManager.get_project_dir()).strip_edges().is_empty():
		new_project_dialog.open_wizard(false)
		_set_status("Wähle zuerst einen Projektordner zum Speichern.")
		return
	ProjectManager.save_current_project()


func _on_new_project_requested(options: Dictionary) -> void:
	var res := ProjectManager.create_project(
		options["target_dir"],
		options["title"],
		options["author"],
		options["resolution"],
		options["aspect_mode"],
		options["art_style"],
		options["voice_enabled"],
		options["create_starter_sample"]
	)
	if not res["ok"]:
		_set_status(str(res["error"]))


func _open_image_import(target_kind: String) -> void:
	if str(ProjectManager.get_project_dir()).strip_edges().is_empty():
		_set_status("Speichere oder erstelle zuerst ein Projekt (oben links), damit Bilder in <projekt>/assets/ abgelegt werden können.")
		return
	_import_target_kind = target_kind
	import_image_dialog.popup_centered(Vector2i(800, 520))


func _on_image_import_selected(file_path: String) -> void:
	var pdir := ProjectManager.get_project_dir()
	var sub := "assets/backgrounds" if _import_target_kind == "background" else "assets/objects"
	var res := ImageAssetLoader.import_into_project(file_path, pdir, sub)
	if not res["ok"]:
		_set_status(str(res["error"]))
		return
	var r := _get_active_room()
	if r.is_empty():
		return
	_push_undo_snapshot()
	if _import_target_kind == "background":
		RoomDocument.set_state_background(r, _active_state_key, str(res["relative_path"]))
		_set_status("Hintergrundbild für Zustand %s geladen (%s)." % [_active_state_key, str(res["relative_path"])])
	elif room_viewport.selected_kind == "object":
		var obj := RoomDocument.find_object(r, room_viewport.selected_id)
		if not obj.is_empty():
			obj["image"] = str(res["relative_path"])
			_set_status("Objektbild geladen (%s)." % str(res["relative_path"]))
	ProjectManager.mark_dirty()
	room_viewport.invalidate_textures()
	_refresh_inspector()


func _open_story_popup(seq_kind: String, title_text: String) -> void:
	var win := open_popup("story_" + seq_kind, title_text, "res://src/editors/story/story_sequence_editor_panel.tscn", Vector2i(1120, 760))
	if win == null or win.get_child_count() == 0:
		return
	var panel := win.get_child(0)
	if panel.has_method("setup_mode"):
		panel.setup_mode(seq_kind, _active_chapter_id)
	if panel.has_signal("test_sequence_requested") and not panel.test_sequence_requested.is_connected(_run_single_sequence_test):
		panel.test_sequence_requested.connect(_run_single_sequence_test)


func _run_test_mode(mode_str: String) -> void:
	var title_map := {
		"with_prolog": "Adventure testen – Mit Prolog",
		"without_prolog": "Adventure testen – Ohne Prolog",
		"epilog_only": "Adventure testen – Nur Epilog",
	}
	var win := open_popup("testing", str(title_map.get(mode_str, "Adventure testen")), "res://src/editors/testing/test_mode_panel.tscn", Vector2i(1240, 820))
	if win == null or win.get_child_count() == 0:
		return
	var panel := win.get_child(0)
	if panel.has_signal("epilog_test_closed") and not panel.epilog_test_closed.is_connected(_on_epilog_test_finished):
		panel.epilog_test_closed.connect(_on_epilog_test_finished)
	if panel.has_method("launch_quick_test_mode"):
		panel.launch_quick_test_mode(_active_chapter_id, _active_room_id, mode_str)


func _run_single_sequence_test(seq_data: Dictionary) -> void:
	var title_txt := "Zwischensequenz testen – %s" % str(seq_data.get("name", "Sequenz"))
	var win := open_popup("testing", title_txt, "res://src/editors/testing/test_mode_panel.tscn", Vector2i(1240, 820))
	if win == null or win.get_child_count() == 0:
		return
	var panel := win.get_child(0)
	if panel.has_method("launch_single_cutscene"):
		panel.launch_single_cutscene(seq_data, _active_chapter_id, _active_room_id)


func _on_epilog_test_finished() -> void:
	## Nach "Nur Epilog testen" sauber zurück in den Editor kehren!
	if _popup_windows.has("testing") and is_instance_valid(_popup_windows["testing"]):
		(_popup_windows["testing"] as Window).hide()
	_set_status("Epilog-Test abgeschlossen – willkommen zurück im Editor!")


func open_popup(key: String, title_text: String, scene_path: String, win_size: Vector2i) -> Window:
	if _popup_windows.has(key) and is_instance_valid(_popup_windows[key]):
		var existing: Window = _popup_windows[key]
		existing.title = title_text
		if existing.get_child_count() > 0 and existing.get_child(0).has_method("refresh_from_project"):
			existing.get_child(0).refresh_from_project()
		existing.popup_centered(win_size)
		existing.grab_focus()
		return existing

	var packed: PackedScene = load(scene_path)
	if packed == null:
		_set_status("Werkzeug konnte nicht geladen werden: %s" % scene_path)
		return null
	var win := Window.new()
	win.title = title_text
	win.size = win_size
	win.min_size = Vector2i(760, 520)
	win.close_requested.connect(func() -> void:
		win.hide()
		_refresh_inspector()
		room_viewport.invalidate_textures()
	)
	var content := packed.instantiate()
	win.add_child(content)
	add_child(win)
	if content.has_method("refresh_from_project"):
		content.refresh_from_project()
	_popup_windows[key] = win
	win.popup_centered(win_size)
	return win


func _set_status(msg: String) -> void:
	if status_hint_label != null:
		status_hint_label.text = msg
