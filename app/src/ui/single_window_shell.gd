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
@onready var close_project_btn: Button = %CloseProjectBtn
@onready var global_undo_btn: Button = %GlobalUndoBtn
@onready var global_redo_btn: Button = %GlobalRedoBtn
@onready var chapter_option: OptionButton = %ChapterOption
@onready var add_chapter_btn: Button = %AddChapterBtn
@onready var remove_chapter_btn: Button = %RemoveChapterBtn
@onready var lock_chapter_btn: Button = %LockChapterBtn
@onready var prev_room_btn: Button = %PrevRoomBtn
@onready var room_select_option: OptionButton = %RoomSelectOption
@onready var room_counter_label: Label = %RoomCounterLabel
@onready var next_room_btn: Button = %NextRoomBtn
@onready var add_room_btn: Button = %AddRoomBtn
@onready var header_panel: PanelContainer = %HeaderPanel
@onready var main_columns: HBoxContainer = %MainColumns
@onready var left_tools_scroll: ScrollContainer = %LeftToolsScroll
@onready var inspector_scroll: ScrollContainer = %InspectorScroll

@onready var delete_current_room_btn: Button = %DeleteCurrentRoomBtn
@onready var tools_menu_btn: MenuButton = %ToolsMenuBtn
@onready var active_project_label: Label = %ActiveProjectLabel
@onready var header_bg_file_label: Label = %HeaderBgFileLabel
@onready var test_with_prolog_btn: Button = %TestWithPrologBtn
@onready var test_without_prolog_btn: Button = %TestWithoutPrologBtn
@onready var test_epilog_only_btn: Button = %TestEpilogOnlyBtn
@onready var pop_export_btn: Button = %PopExportBtn

@onready var mode_select_btn: Button = %ModeSelectBtn
@onready var mode_gray_btn: Button = %ModeGrayFieldBtn
@onready var mode_item_btn: Button = %ModeItemFieldBtn
@onready var mode_start_btn: Button = %ModeStartPointBtn
@onready var mode_npc_btn: Button = %ModeNpcBtn
@onready var mode_exit_btn: Button = %ModeExitBtn
@onready var mode_walk_green_btn: Button = %ModeWalkGreenBtn
@onready var mode_obst_rect_btn: Button = %ModeObstRectBtn
@onready var mode_obst_poly_btn: Button = %ModeObstPolyBtn
@onready var mode_obst_circle_btn: Button = %ModeObstCircleBtn
@onready var pop_last_vertex_btn: Button = %PopLastVertexBtn
@onready var state_a_btn: Button = %StateABtn
@onready var state_b_btn: Button = %StateBBtn
@onready var state_c_btn: Button = %StateCBtn
@onready var state_d_btn: Button = %StateDBtn
@onready var load_bg_quick_btn: Button = %LoadBgQuickBtn
@onready var batch_load_bg_btn: Button = %BatchLoadBgBtn
@onready var exit_templates_bar: GridContainer = %ExitTemplatesBar

@onready var room_viewport: RoomViewport = %RoomViewport
@onready var inspector_title: Label = %InspectorTitle
@onready var room_section: VBoxContainer = %RoomSection
@onready var room_name_edit: LineEdit = %RoomNameEdit
@onready var set_start_room_btn: Button = %SetStartRoomBtn
@onready var start_room_badge_label: Label = %StartRoomBadgeLabel
@onready var room_state_hint: Label = %RoomStateHint
@onready var room_bg_btn: Button = %RoomBgBtn
@onready var room_bg_path_label: Label = %RoomBgPathLabel
@onready var room_state_b_check: CheckBox = %RoomStateBEnabledCheck
@onready var max_chapters_spin: SpinBox = %MaxChaptersSpin
@onready var max_obj_layers_spin: SpinBox = %MaxObjLayersSpin
@onready var save_slots_spin: SpinBox = %SaveSlotsSpin
@onready var save_thumbs_check: CheckBox = %SaveThumbsCheck
@onready var clear_walk_btn: Button = %ClearWalkBtn
@onready var clear_obstacles_btn: Button = %ClearObstaclesBtn

@onready var object_section: VBoxContainer = %ObjectSection
@onready var obj_name_edit: LineEdit = %ObjNameEdit
@onready var obj_linked_item_option: OptionButton = %ObjLinkedItemOption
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
var _npc_font_preview_label: Label
@onready var npc_text_color_btn: ColorPickerButton = %NpcTextColorBtn
@onready var npc_outline_color_btn: ColorPickerButton = %NpcOutlineColorBtn
@onready var npc_outline_size_spin: SpinBox = %NpcOutlineSizeSpin
@onready var npc_cond_mode_option: OptionButton = %NpcCondModeOption
@onready var npc_cond_flag_edit: LineEdit = %NpcCondFlagEdit
@onready var npc_draw_bounds_btn: Button = %NpcDrawBoundsBtn
@onready var npc_delete_field_btn: Button = %NpcDeleteFieldBtn

@onready var status_hint_label: Label = %StatusHintLabel
@onready var project_info_label: Label = %ProjectInfoLabel
@onready var coords_label: Label = %CoordsLabel
@onready var new_project_dialog: Window = %NewProjectDialog
@onready var open_project_dialog: FileDialog = %OpenProjectDialog
@onready var import_image_dialog: FileDialog = %ImportImageDialog
@onready var batch_import_bg_dialog: FileDialog = %BatchImportBgDialog
@onready var confirm_room_delete_dialog: ConfirmationDialog = %ConfirmRoomDeleteDialog
@onready var confirm_chapter_delete_dialog: ConfirmationDialog = %ConfirmChapterDeleteDialog
@onready var confirm_new_project_dialog: ConfirmationDialog = %ConfirmNewProjectDialog
@onready var confirm_close_project_dialog: ConfirmationDialog = %ConfirmCloseProjectDialog
@onready var confirm_clear_walk_dialog: ConfirmationDialog = %ConfirmClearWalkDialog
@onready var info_notice_dialog: AcceptDialog = %InfoNoticeDialog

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
var last_notice_message: String = ""

# v2.0.6 UI-Erweiterungen (Zustände E–H, Übernahme-Buttons, ObjektNPC, globale Ausgangs-Vorlagen, Weg-Blockade, [A..H] Checkboxen)
var _state_extra_btns: Dictionary = {} # "E".."H" -> Button
var _mode_object_npc_btn: Button
var _add_custom_exit_btn: Button
var _custom_exit_dialog: ConfirmationDialog
var _custom_exit_name_edit: LineEdit
var _custom_exit_cursor_edit: LineEdit
var _custom_exit_text_edit: LineEdit

var _room_state_cond_box: VBoxContainer
var _room_state_flag_edit: LineEdit
var _room_state_val_edit: LineEdit
var _room_state_prio_spin: SpinBox
var _room_copy_src_option: OptionButton
var _room_copy_linked_check: CheckBox
var _room_copy_walk_btn: Button
var _room_copy_obst_btn: Button

var _active_states_box: VBoxContainer
var _active_state_checks: Dictionary = {} # "A".."H" -> CheckBox

var _blockade_box: VBoxContainer
var _block_enabled_check: CheckBox
var _block_exit_option: OptionButton
var _block_refusal_edit: TextEdit
var _block_set_flag_edit: LineEdit
var _block_return_check: CheckBox
var _block_disable_flag_edit: LineEdit

var _object_npc_section: VBoxContainer
var _onpc_name_edit: LineEdit
var _onpc_frames_lbl: Label
var _onpc_interval_spin: SpinBox
var _onpc_behavior_opt: OptionButton
var _onpc_sx_spin: SpinBox
var _onpc_sy_spin: SpinBox
var _onpc_tx_spin: SpinBox
var _onpc_ty_spin: SpinBox
var _onpc_speed_spin: SpinBox
var _onpc_after_opt: OptionButton
var _onpc_trigger_opt: OptionButton
var _onpc_flag_edit: LineEdit
var _onpc_img_dialog: FileDialog

const TOOLS_MENU_ITEMS := [
	{"id": 0, "label": "Grafik-Editor"},
	{"id": 1, "label": "Prolog"},
	{"id": 2, "label": "Zwischensequenzen"},
	{"id": 3, "label": "Epilog"},
	{"id": 4, "label": "Startmenü (Player)"},
	{"id": 5, "label": "Schriften"},
	{"id": 6, "label": "Inventar-Stile"},
	{"id": 7, "label": "Audio"},
	{"id": 8, "label": "Rätsel-Profile"},
	{"id": 9, "label": "Gegenstände"},
	{"id": 10, "label": "Figuren"},
	{"id": 13, "label": "ObjektNPC (Tiere, Wetter & Effekte)"},
	{"id": 11, "label": "Dialoge"},
	{"id": 12, "label": "Aktionen"},
]


func _ready() -> void:
	AppTheme.style_primary_button(save_project_btn)
	AppTheme.style_primary_button(test_without_prolog_btn)

	_build_v206_ui_controls()
	_populate_static_options()
	_setup_tools_menu()
	_build_exit_template_buttons()
	_connect_signals()
	_ensure_scratch_project_ready()
	_select_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
	_set_room_state_key("A")
	_refresh_all()


func _setup_tools_menu() -> void:
	var pop := tools_menu_btn.get_popup()
	pop.clear()
	for entry in TOOLS_MENU_ITEMS:
		pop.add_item(str(entry["label"]), int(entry["id"]))
	if not pop.id_pressed.is_connected(open_tool_by_id):
		pop.id_pressed.connect(open_tool_by_id)


func open_tool_by_id(tool_id: int) -> void:
	match tool_id:
		0: open_popup("paint", "Grafik-Editor", "res://src/editors/paint/paint_editor_panel.tscn", Vector2i(1240, 800))
		1: _open_story_popup("prolog", "Prolog bearbeiten")
		2: _open_story_popup("cutscene", "Zwischensequenzen")
		3: _open_story_popup("epilog", "Epilog bearbeiten")
		4: open_popup("start_menu", "Startmenü (nur für den Player)", "res://src/editors/startmenu/start_menu_editor_panel.tscn", Vector2i(1040, 760))
		5: open_popup("fonts", "Schriften (Editor & Spiel)", "res://src/editors/ui_style/ui_style_editor_panel.tscn", Vector2i(1180, 780))
		6: open_popup("ui_style", "Inventar-Stile & Schablonen", "res://src/editors/ui_style/ui_style_editor_panel.tscn", Vector2i(1180, 780))
		7: open_popup("audio", "Audio-Browser & Stimmen", "res://src/editors/audio/audio_browser_panel.tscn", Vector2i(1120, 740))
		8: open_popup("puzzles", "Rätsel-Profile", "res://src/editors/puzzle/puzzle_profile_panel.tscn", Vector2i(1120, 760))
		9:
			if ItemDocument.get_items(ProjectManager.current_bundle).is_empty():
				_set_status("Hinweis: Es ist noch kein Gegenstand vorhanden – lege hier neue Gegenstände an oder lade Bilder.")
			open_popup("items", "Gegenstände & Inventar", "res://src/editors/item/item_editor_panel.tscn", Vector2i(1120, 740))
		10: open_popup("characters", "Figuren & Animationen", "res://src/editors/character/character_editor_panel.tscn", Vector2i(1120, 740))
		13: open_popup("object_npcs", "ObjektNPCs & Animationen", "res://src/editors/object_npc/object_npc_editor_panel.tscn", Vector2i(1120, 740))
		11: open_popup("dialogs", "Dialoge", "res://src/editors/dialog/dialog_editor_panel.tscn", Vector2i(1120, 740))
		12: open_popup("events", "Aktionen & Bedingungen", "res://src/editors/event/event_editor_panel.tscn", Vector2i(1140, 740))


func _populate_static_options() -> void:
	_rebuild_obj_depth_options(5)

	obj_state_option.clear()
	obj_state_option.add_item("Alle Zustände (A–H)")
	for sk in RoomDocument.ROOM_STATE_KEYS:
		obj_state_option.add_item("Nur Zustand %s" % sk)

	_rebuild_exit_template_option()

	start_facing_option.clear()
	for f in [["front", "Vorne (zum Spieler)"], ["back", "Hinten (in den Raum)"], ["left", "Links"], ["right", "Rechts"]]:
		start_facing_option.add_item(str(f[1]))
		start_facing_option.set_item_metadata(start_facing_option.item_count - 1, str(f[0]))

	npc_cond_mode_option.clear()
	npc_cond_mode_option.add_item("Immer in diesem Raum sichtbar")
	npc_cond_mode_option.add_item("Nur sichtbar wenn Ereignis-Schalter AN ist")
	npc_cond_mode_option.add_item("Ausblenden sobald Ereignis-Schalter AN ist")


func _rebuild_exit_template_option() -> void:
	exit_template_option.clear()
	for tmpl in GlobalExitTemplates.get_all_templates():
		var idx := exit_template_option.item_count
		exit_template_option.add_item("%s %s" % [str(tmpl.get("icon", "🚪")), str(tmpl.get("name", ""))])
		exit_template_option.set_item_metadata(idx, str(tmpl.get("id", "tuer")))


func _rebuild_obj_depth_options(max_layers: int) -> void:
	var count := clampi(max_layers, 3, 10)
	obj_depth_option.clear()
	for lvl in range(1, count + 1):
		var lbl := "Ebene %d" % lvl
		if lvl == 1:
			lbl += " (Ganz hinten)"
		elif lvl == count:
			lbl += " (Ganz vorne)"
		obj_depth_option.add_item(lbl)
		obj_depth_option.set_item_metadata(lvl - 1, lvl)


func _build_exit_template_buttons() -> void:
	for c in exit_templates_bar.get_children():
		exit_templates_bar.remove_child(c)
		c.queue_free()
	_exit_template_buttons.clear()
	for tmpl in GlobalExitTemplates.get_all_templates():
		var tid := str(tmpl["id"])
		var btn := Button.new()
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.clip_text = true
		btn.text = "%s %s" % [str(tmpl.get("icon", "🚪")), str(tmpl.get("name", tid))]
		btn.tooltip_text = "Ausgangs-Vorlage „%s“ (Mauszeiger: %s) – auf der Kulisse aufziehen" % [str(tmpl.get("name", tid)), str(tmpl.get("hover_cursor", "exit_door"))]
		btn.pressed.connect(func() -> void:
			room_viewport.active_exit_template_id = tid
			_select_edit_mode(RoomViewport.EditMode.DRAW_EXIT)
			_update_exit_template_button_states()
			_set_status("Ausgang „%s“ gewählt – ziehe jetzt das Ausgangs-Feld auf der Kulisse auf." % str(tmpl.get("name", tid)))
		)
		exit_templates_bar.add_child(btn)
		_exit_template_buttons[tid] = btn
	_update_exit_template_button_states()


func _update_exit_template_button_states() -> void:
	for tid in _exit_template_buttons.keys():
		(_exit_template_buttons[tid] as Button).button_pressed = (str(tid) == room_viewport.active_exit_template_id)


func _connect_signals() -> void:
	new_project_btn.pressed.connect(_on_new_project_btn_pressed)
	confirm_new_project_dialog.confirmed.connect(func() -> void: new_project_dialog.open_wizard(false))
	open_project_btn.pressed.connect(func() -> void:
		var root_dir := AppConstants.get_default_projects_root()
		if DirAccess.dir_exists_absolute(root_dir):
			open_project_dialog.current_dir = root_dir
		open_project_dialog.popup_centered(Vector2i(820, 540))
	)
	save_project_btn.pressed.connect(_on_save_pressed)
	close_project_btn.pressed.connect(_on_close_project_btn_pressed)
	confirm_close_project_dialog.confirmed.connect(close_project_and_reset)
	global_undo_btn.pressed.connect(undo_edit)
	global_redo_btn.pressed.connect(redo_edit)

	chapter_option.item_selected.connect(_on_chapter_selected)
	add_chapter_btn.pressed.connect(_on_add_chapter)
	remove_chapter_btn.pressed.connect(_on_request_remove_chapter)
	lock_chapter_btn.toggled.connect(_on_lock_chapter_toggled)
	confirm_chapter_delete_dialog.confirmed.connect(_on_confirm_remove_chapter)
	prev_room_btn.pressed.connect(func() -> void: _step_room(-1))
	next_room_btn.pressed.connect(func() -> void: _step_room(1))
	room_select_option.item_selected.connect(_on_room_dropdown_selected)
	add_room_btn.pressed.connect(_on_add_room)
	delete_current_room_btn.pressed.connect(_on_request_delete_current_room)
	confirm_room_delete_dialog.confirmed.connect(_on_confirm_delete_current_room)
	confirm_clear_walk_dialog.confirmed.connect(_on_confirm_clear_walk)
	test_with_prolog_btn.pressed.connect(func() -> void: _run_test_mode("with_prolog"))
	test_without_prolog_btn.pressed.connect(func() -> void: _run_test_mode("without_prolog"))
	test_epilog_only_btn.pressed.connect(func() -> void: _run_test_mode("epilog_only"))
	pop_export_btn.pressed.connect(func() -> void: open_popup("export", "Fertiges Spiel exportieren", "res://src/editors/export/export_panel.tscn", Vector2i(1020, 720)))

	mode_select_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.SELECT_MOVE))
	mode_gray_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.DRAW_GRAY_FIELD))
	mode_item_btn.pressed.connect(_on_mode_item_btn_pressed)
	mode_start_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.PLACE_START_POINT))
	mode_npc_btn.pressed.connect(_on_mode_npc_btn_pressed)
	mode_exit_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.DRAW_EXIT))
	mode_walk_green_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.DRAW_WALKABLE))
	mode_obst_rect_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.DRAW_OBSTACLE_RECT))
	mode_obst_poly_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.DRAW_OBSTACLE))
	mode_obst_circle_btn.pressed.connect(func() -> void: _select_edit_mode(RoomViewport.EditMode.DRAW_OBSTACLE_CIRCLE))
	pop_last_vertex_btn.pressed.connect(func() -> void:
		if not room_viewport.undo_last_polygon_point():
			_set_status("Gerade wird keine neue Fläche gezeichnet. Rechtsklick direkt auf einen Punkt löscht ihn.")
	)
	state_a_btn.pressed.connect(func() -> void: _set_room_state_key("A"))
	state_b_btn.pressed.connect(func() -> void: _set_room_state_key("B"))
	state_c_btn.pressed.connect(func() -> void: _set_room_state_key("C"))
	state_d_btn.pressed.connect(func() -> void: _set_room_state_key("D"))
	load_bg_quick_btn.pressed.connect(func() -> void: _open_image_import("background"))
	batch_load_bg_btn.pressed.connect(_open_batch_bg_import)
	room_bg_btn.pressed.connect(func() -> void: _open_image_import("background"))
	obj_load_image_btn.pressed.connect(func() -> void: _open_image_import("object"))

	room_viewport.about_to_modify.connect(_push_undo_snapshot)
	room_viewport.room_modified.connect(_on_viewport_room_modified)
	room_viewport.selection_changed.connect(func(_k: String, _id: String) -> void: _refresh_inspector())
	room_viewport.cursor_moved.connect(func(p: Vector2) -> void: coords_label.text = "%d × %d px" % [int(p.x), int(p.y)])
	room_viewport.navigation_feedback.connect(_set_status)
	room_viewport.npc_place_requested.connect(_on_npc_place_requested)
	room_viewport.item_place_requested.connect(_on_item_place_requested)
	room_viewport.object_npc_place_requested.connect(_on_object_npc_place_requested)
	room_viewport.object_created.connect(func(_oid: String) -> void: _select_edit_mode(RoomViewport.EditMode.SELECT_MOVE))

	# Rechte Werkzeug-Ablage
	room_name_edit.text_submitted.connect(_on_room_name_changed)
	room_name_edit.focus_exited.connect(func() -> void: _on_room_name_changed(room_name_edit.text))
	set_start_room_btn.pressed.connect(_on_set_current_as_start_room)
	room_state_b_check.toggled.connect(func(v: bool) -> void:
		if _syncing_ui or _active_state_key == "A":
			return
		var r := _get_active_room()
		if not r.is_empty():
			_push_undo_snapshot()
			RoomDocument.ensure_v2_room_fields(r)
			r["room_states"][_active_state_key]["enabled"] = v
			ProjectManager.mark_dirty()
	)
	max_chapters_spin.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		ChapterDocument.set_max_chapters(ProjectManager.current_bundle, int(v))
		ProjectManager.mark_dirty()
		_set_status("Maximale Kapitelanzahl auf %d festgelegt." % int(v))
	)
	max_obj_layers_spin.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		var r := _get_active_room()
		if not r.is_empty():
			RoomDocument.set_max_object_layers(r, int(v))
			_rebuild_obj_depth_options(int(v))
			ProjectManager.mark_dirty()
			_set_status("Maximale Objekt-Ebenen in diesem Raum auf %d gesetzt." % int(v))
	)
	save_slots_spin.value_changed.connect(func(v: float) -> void:
		if _syncing_ui:
			return
		SaveManager.set_slot_count(ProjectManager.current_bundle, int(v))
		ProjectManager.mark_dirty()
		_set_status("Spieler-Speicherplätze auf %d eingestellt (max. 99)." % int(v))
	)
	save_thumbs_check.toggled.connect(func(v: bool) -> void:
		if _syncing_ui:
			return
		SaveManager.set_thumbnails_enabled(ProjectManager.current_bundle, v)
		ProjectManager.mark_dirty()
		_set_status("Vorschaubild pro Speicherplatz %s." % ("aktiviert" if v else "deaktiviert"))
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
	obj_linked_item_option.item_selected.connect(_on_obj_linked_item_changed)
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
	npc_font_option.tooltip_text = "Mit Maus drüberfahren oder Pfeiltasten Hoch/Runter zeigt die Schrift sofort live darunter!"
	_build_npc_font_live_preview()
	npc_font_size_spin.value_changed.connect(func(_v: float) -> void: _on_npc_props_changed())
	npc_text_color_btn.color_changed.connect(func(_c: Color) -> void: _on_npc_props_changed())
	npc_outline_color_btn.color_changed.connect(func(_c: Color) -> void: _on_npc_props_changed())
	npc_outline_size_spin.value_changed.connect(func(_v: float) -> void: _on_npc_props_changed())
	npc_cond_mode_option.item_selected.connect(func(_i: int) -> void: _on_npc_props_changed())
	npc_cond_flag_edit.text_changed.connect(func(_t: String) -> void: _on_npc_props_changed())
	npc_draw_bounds_btn.pressed.connect(func() -> void:
		_select_edit_mode(RoomViewport.EditMode.DRAW_NPC_BOUNDS)
		_set_status("Ziehe ein Rechteck – oder klicke im Modus „Auswählen“ direkt auf den NPC-Rahmen / seine Ecken!")
	)
	npc_delete_field_btn.pressed.connect(delete_selected_element)

	new_project_dialog.project_requested.connect(_on_new_project_requested)
	open_project_dialog.file_selected.connect(func(p: String) -> void:
		var res := ProjectManager.open_project(p)
		if not res["ok"]:
			_show_notice("Projekt öffnen fehlgeschlagen", str(res["error"]))
	)
	import_image_dialog.file_selected.connect(_on_image_import_selected)
	batch_import_bg_dialog.files_selected.connect(func(paths: PackedStringArray) -> void:
		import_room_backgrounds_batch(paths)
	)

	ProjectManager.project_loaded.connect(func(_b: Dictionary) -> void:
		_reset_editor_state_for_loaded_project()
	)
	ProjectManager.project_dirty_changed.connect(func(_d: bool) -> void:
		_update_project_info_bar()
	)
	ProjectManager.status_message.connect(func(msg: String, _err: bool) -> void: _set_status(msg))


func _reset_editor_state_for_loaded_project() -> void:
	## Setzt beim Erstellen, Öffnen oder Schließen eines Projekts ALLE Kapitel, Räume, Zustände, Undo-Verlauf & Popups sauber zurück!
	_undo_stack.clear()
	_redo_stack.clear()
	_active_chapter_id = "chap_01"
	_active_room_id = ""
	_active_state_key = "A"
	_close_all_popup_windows()
	_select_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
	_set_room_state_key("A")
	_refresh_all()


func _close_all_popup_windows() -> void:
	for key in _popup_windows.keys():
		var w: Variant = _popup_windows[key]
		if is_instance_valid(w):
			var win: Window = w
			if win.get_child_count() > 0 and win.get_child(0).has_method("stop_for_shutdown"):
				win.get_child(0).stop_for_shutdown()
			win.hide()
			win.queue_free()
	_popup_windows.clear()


func prepare_for_shutdown() -> void:
	## Verhindert Einfrieren/Hängen beim Beenden nach längerer Arbeit:
	## stoppt aktive Test-Sitzungen, schließt alle Popups & leert Textur-Caches sofort!
	for key in _popup_windows.keys():
		var w: Variant = _popup_windows[key]
		if is_instance_valid(w):
			var win: Window = w
			if win.get_child_count() > 0 and win.get_child(0).has_method("stop_for_shutdown"):
				win.get_child(0).stop_for_shutdown()
			win.hide()
			win.free()
	_popup_windows.clear()
	if room_viewport != null:
		room_viewport.invalidate_textures()
	_undo_stack.clear()
	_redo_stack.clear()


func close_project_and_reset() -> void:
	## Schließt das aktuell geöffnete Projekt sauber und startet eine komplett leere Arbeitsfläche.
	ProjectManager.close_current_project()
	_ensure_scratch_project_ready()
	_reset_editor_state_for_loaded_project()
	_set_status("Projekt geschlossen – leere Arbeitsfläche (Kapitel 1, Raum 1) ist bereit.")


func _ensure_scratch_project_ready() -> void:
	## Startet den Maker direkt in einer leeren, sofort bedienbaren 1024×768-Raumansicht!
	if ProjectManager.is_project_open:
		return
	var cfg := ProjectSchema.create_default_project("Neues Adventure", "", Vector2i(1024, 768), "keep_with_bars", "cartoon", false)
	var rooms: Dictionary = {
		"room_start": ProjectSchema.create_default_room("room_start", "chap_01", "Raum 1")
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
	mode_item_btn.button_pressed = (mode_id == RoomViewport.EditMode.PLACE_ITEM)
	mode_start_btn.button_pressed = (mode_id == RoomViewport.EditMode.PLACE_START_POINT)
	mode_npc_btn.button_pressed = (mode_id == RoomViewport.EditMode.PLACE_NPC)
	if _mode_object_npc_btn != null:
		_mode_object_npc_btn.button_pressed = (mode_id == RoomViewport.EditMode.PLACE_OBJECT_NPC)
	mode_exit_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_EXIT)
	mode_walk_green_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_WALKABLE)
	mode_obst_rect_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_OBSTACLE_RECT)
	mode_obst_poly_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_OBSTACLE)
	mode_obst_circle_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_OBSTACLE_CIRCLE)
	exit_templates_bar.visible = (mode_id == RoomViewport.EditMode.DRAW_EXIT)
	if _add_custom_exit_btn != null:
		_add_custom_exit_btn.visible = (mode_id == RoomViewport.EditMode.DRAW_EXIT)


func _set_room_state_key(key: String) -> void:
	_active_state_key = RoomDocument.normalize_state_key(key)
	state_a_btn.button_pressed = (_active_state_key == "A")
	state_b_btn.button_pressed = (_active_state_key == "B")
	state_c_btn.button_pressed = (_active_state_key == "C")
	state_d_btn.button_pressed = (_active_state_key == "D")
	for sk in _state_extra_btns.keys():
		(_state_extra_btns[sk] as Button).button_pressed = (_active_state_key == str(sk))
	room_viewport.set_active_state_key(_active_state_key)
	_refresh_inspector()
	_update_project_info_bar()


func _get_active_room() -> Dictionary:
	if not ProjectManager.is_project_open:
		return {}
	return ProjectManager.current_bundle.get("rooms", {}).get(_active_room_id, {})


func _get_chapter_room_ids() -> Array[String]:
	var out: Array[String] = []
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	var keys := rooms.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool:
		var sa := str(a)
		var sb := str(b)
		if sa == "room_start":
			return true
		if sb == "room_start":
			return false
		var na := str(rooms[sa].get("name", sa))
		var nb := str(rooms[sb].get("name", sb))
		return na.naturalnocasecmp_to(nb) < 0
	)
	for k in keys:
		var r: Dictionary = rooms[k]
		if str(r.get("chapter_id", "chap_01")) == _active_chapter_id:
			out.append(str(k))
	if out.is_empty():
		for k in keys:
			out.append(str(k))
	return out


func _sync_chapter_lock_ui() -> void:
	var ch := ChapterDocument.find_chapter(ProjectManager.current_bundle, _active_chapter_id)
	var locked := ChapterDocument.is_chapter_locked(ch) if not ch.is_empty() else false
	var chaps := ChapterDocument.get_chapters(ProjectManager.current_bundle)
	_syncing_ui = true
	lock_chapter_btn.button_pressed = locked
	lock_chapter_btn.text = "🔒" if locked else "🔓"
	lock_chapter_btn.tooltip_text = "Kapitel ist GESPERRT (klicken zum Entsperren)" if locked else "Kapitel ist entsperrt (klicken zum Sperren)"
	remove_chapter_btn.disabled = (chaps.size() <= 1 or locked)
	_syncing_ui = false


func _rebuild_room_select_dropdown(rids: Array[String]) -> void:
	_syncing_ui = true
	room_select_option.clear()
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	var sel_idx := 0
	for i in range(rids.size()):
		var rid := rids[i]
		var r: Dictionary = rooms.get(rid, {})
		var rname := str(r.get("name", rid))
		var bg := RoomDocument.get_state_background(r, _active_state_key)
		var label := "%s (%s)" % [rname, bg.get_file()] if not bg.is_empty() else rname
		room_select_option.add_item(label)
		room_select_option.set_item_metadata(i, rid)
		if rid == _active_room_id:
			sel_idx = i
	if room_select_option.item_count > 0:
		room_select_option.select(sel_idx)
	_syncing_ui = false


func _on_room_dropdown_selected(idx: int) -> void:
	if _syncing_ui or idx < 0:
		return
	var target_rid := str(room_select_option.get_item_metadata(idx))
	if not target_rid.is_empty() and target_rid != _active_room_id:
		_active_room_id = target_rid
		_load_active_room()


func _refresh_all() -> void:
	if not ProjectManager.is_project_open:
		return
	var bundle := ProjectManager.current_bundle
	ChapterDocument.sort_chapters_by_number(bundle)
	_syncing_ui = true
	chapter_option.clear()
	var chaps := ChapterDocument.get_chapters(bundle)
	var sel_idx := 0
	for i in range(chaps.size()):
		var ch: Dictionary = chaps[i]
		var cid := str(ch["id"])
		var cnum := ChapterDocument.get_chapter_number(ch)
		var lock_icon := "🔒 " if ChapterDocument.is_chapter_locked(ch) else ""
		chapter_option.add_item("%s%s (kapitel_%02d)" % [lock_icon, str(ch.get("title", cid)), cnum])
		chapter_option.set_item_metadata(i, cid)
		if cid == _active_chapter_id:
			sel_idx = i
	if chapter_option.item_count > 0:
		chapter_option.select(sel_idx)
		_active_chapter_id = str(chapter_option.get_item_metadata(sel_idx))
	max_chapters_spin.value = float(ChapterDocument.get_max_chapters(bundle))
	save_slots_spin.value = float(SaveManager.get_slot_count(bundle))
	save_thumbs_check.button_pressed = SaveManager.is_thumbnails_enabled(bundle)
	_syncing_ui = false
	_sync_chapter_lock_ui()

	var rids := _get_chapter_room_ids()
	if rids.is_empty():
		var created := RoomDocument.create_room_in_bundle(bundle, "Raum 1", _active_chapter_id)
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
	_rebuild_room_select_dropdown(rids)
	prev_room_btn.disabled = (rids.size() <= 1)
	next_room_btn.disabled = (rids.size() <= 1)
	delete_current_room_btn.disabled = (ProjectManager.current_bundle.get("rooms", {}).size() <= 1)

	var disp: Dictionary = ProjectManager.get_config().get("display", {})
	room_viewport.load_room(room, ProjectManager.get_project_dir(), Vector2(1024, 768), str(disp.get("aspect_mode", "keep_with_bars")))
	room_viewport.set_active_state_key(_active_state_key)
	_refresh_inspector()
	_update_project_info_bar()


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
	if _object_npc_section != null:
		_object_npc_section.visible = false
	if _active_states_box != null:
		_active_states_box.visible = false
	if _blockade_box != null:
		_blockade_box.visible = false

	var kind := room_viewport.selected_kind
	var sid := room_viewport.selected_id

	if kind == "object" and not sid.is_empty():
		var obj := RoomDocument.find_object(room, sid)
		if not obj.is_empty():
			var is_item_field := (str(obj.get("category", "")) == "item_field" or not str(obj.get("linked_item_id", "")).is_empty())
			inspector_title.text = "Gegenstand-Feld bearbeiten" if is_item_field else "Objekt-Feld bearbeiten"
			object_section.visible = true
			obj_name_edit.text = str(obj.get("name", ""))
			_fill_linked_item_option(obj_linked_item_option, str(obj.get("linked_item_id", "")))
			obj_tooltip_edit.text = str(obj.get("tooltip_text", obj.get("name", "")))
			var max_lvls := RoomDocument.get_max_object_layers(room)
			_rebuild_obj_depth_options(max_lvls)
			var cur_lvl := RoomDocument.get_object_layer_level(obj, max_lvls)
			obj_depth_option.select(clampi(cur_lvl - 1, 0, max_lvls - 1))
			obj_blocks_below_check.button_pressed = bool(obj.get("blocks_objects_below", false))
			var ostate := str(obj.get("only_in_state", "")).to_upper()
			var all_state_vals: Array[String] = [""]
			for sk in RoomDocument.ROOM_STATE_KEYS:
				all_state_vals.append(sk)
			var state_idx := all_state_vals.find(ostate)
			obj_state_option.select(maxi(0, state_idx))
			_fill_cutscene_option(obj_cutscene_option, str(obj.get("linked_cutscene_id", "")))
			obj_test_cutscene_btn.disabled = str(obj.get("linked_cutscene_id", "")).strip_edges().is_empty()
			_fill_puzzle_profile_option(obj_puzzle_profile_option, str(obj.get("linked_puzzle_profile_id", "")))
			_sync_active_states_checkboxes(obj)
			_sync_blockade_ui(obj, false)
			_syncing_ui = false
			return

	if kind == "exit" and not sid.is_empty():
		var ex := RoomDocument.find_exit(room, sid)
		if not ex.is_empty():
			inspector_title.text = "Ausgang bearbeiten"
			exit_section.visible = true
			_rebuild_exit_template_option()
			var tid := str(ex.get("template_id", "tuer"))
			for i in range(exit_template_option.item_count):
				if str(exit_template_option.get_item_metadata(i)) == tid:
					exit_template_option.select(i)
					break
			exit_name_edit.text = str(ex.get("name", ""))
			exit_cursor_lbl.text = "Hover-Mauszeiger: %s" % str(ex.get("hover_cursor", "exit_door"))
			exit_target_room_option.clear()
			exit_target_room_option.add_item("(Noch keinen Zielraum gewählt)")
			exit_target_room_option.set_item_metadata(0, "")
			exit_target_room_option.add_item("🎬 Epilog starten (Ende dieses Kapitels)")
			exit_target_room_option.set_item_metadata(1, "__epilog__")
			var sel_r := 1 if str(ex.get("target_room_id", "")) == "__epilog__" else 0
			var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
			var rkeys := rooms.keys()
			rkeys.sort_custom(func(a: Variant, b: Variant) -> bool:
				return str(rooms[str(a)].get("name", str(a))).naturalnocasecmp_to(str(rooms[str(b)].get("name", str(b)))) < 0
			)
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
			_sync_active_states_checkboxes(ex)
			_sync_blockade_ui(ex, true)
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
				if CharacterDocument.is_main_hero(ch):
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
			_refresh_npc_font_preview(str(npc.get("dialog_font_id", "")))
			var vc: Dictionary = npc.get("visible_condition", {})
			var mode := str(vc.get("mode", "always"))
			npc_cond_mode_option.select(1 if mode == "flag_true" else (2 if mode == "flag_false" else 0))
			npc_cond_flag_edit.text = str(vc.get("flag_name", ""))
			npc_cond_flag_edit.visible = (mode != "always")
			_sync_active_states_checkboxes(npc)
			_sync_blockade_ui(npc, false)
			_syncing_ui = false
			return

	if kind == "object_npc" and not sid.is_empty():
		var onpc := RoomDocument.find_object_npc(room, sid)
		if not onpc.is_empty() and _object_npc_section != null:
			ObjectNpcDocument.ensure_defaults(onpc)
			inspector_title.text = "ObjektNPC (Tier / beweglich)"
			_object_npc_section.visible = true
			_onpc_name_edit.text = str(onpc.get("name", "ObjektNPC"))
			_onpc_frames_lbl.text = "%d Bild(er) geladen" % (onpc.get("frames", []) as Array).size()
			_onpc_interval_spin.value = float(onpc.get("frame_interval_sec", 0.25))
			_select_opt_meta(_onpc_behavior_opt, str(onpc.get("behavior", "animate_in_place")))
			var osp: Array = onpc.get("start_pos", [360.0, 220.0])
			var otp: Array = onpc.get("target_pos", [620.0, 140.0])
			_onpc_sx_spin.value = float(osp[0]) if osp.size() >= 2 else 360.0
			_onpc_sy_spin.value = float(osp[1]) if osp.size() >= 2 else 220.0
			_onpc_tx_spin.value = float(otp[0]) if otp.size() >= 2 else 620.0
			_onpc_ty_spin.value = float(otp[1]) if otp.size() >= 2 else 140.0
			_onpc_speed_spin.value = float(onpc.get("move_speed", 180.0))
			_select_opt_meta(_onpc_after_opt, str(onpc.get("after_reach", "hide")))
			_select_opt_meta(_onpc_trigger_opt, str(onpc.get("trigger", "on_enter")))
			_onpc_flag_edit.text = str(onpc.get("set_flag_name", ""))
			_sync_active_states_checkboxes(onpc)
			_syncing_ui = false
			return

	# Standard: Raum-Einstellungen
	inspector_title.text = "Raum-Einstellungen (Zustand %s)" % _active_state_key
	room_section.visible = true
	room_name_edit.text = str(room.get("name", ""))
	var active_ch := ChapterDocument.find_chapter(ProjectManager.current_bundle, _active_chapter_id)
	var start_rid := CharacterDocument.get_hero_start_room_id(ProjectManager.current_bundle)
	if start_rid.is_empty():
		start_rid = str(active_ch.get("start_room_id", "room_start"))
	var is_start := (start_rid == _active_room_id)
	set_start_room_btn.disabled = is_start
	if is_start:
		start_room_badge_label.text = "★ Dies ist der Startraum (Spielfigur startet hier)"
	else:
		var sr: Dictionary = ProjectManager.current_bundle.get("rooms", {}).get(start_rid, {})
		start_room_badge_label.text = "Aktueller Startraum: %s" % str(sr.get("name", start_rid))
	room_state_hint.text = "Du bearbeitest gerade Zustand %s (%s)." % [_active_state_key, "Hauptzustand" if _active_state_key == "A" else "Nebenzustand"]
	var bg := RoomDocument.get_state_background(room, _active_state_key)
	room_bg_path_label.text = ("Datei: %s\n(%s)" % [bg.get_file(), bg]) if not bg.is_empty() else "Noch kein Hintergrundbild für Zustand %s gewählt." % _active_state_key
	room_state_b_check.visible = (_active_state_key != "A")
	if _room_state_cond_box != null:
		_room_state_cond_box.visible = (_active_state_key != "A")
	if _active_state_key != "A":
		var st_dict: Dictionary = room.get("room_states", {}).get(_active_state_key, {})
		room_state_b_check.text = "Zustand %s aktivieren (Alternativbild)" % _active_state_key
		room_state_b_check.button_pressed = bool(st_dict.get("enabled", false))
		if _room_state_cond_box != null:
			_room_state_flag_edit.text = str(st_dict.get("condition_flag", ""))
			_room_state_val_edit.text = str(st_dict.get("condition_value", "true"))
			_room_state_prio_spin.value = float(st_dict.get("priority", RoomDocument.ROOM_STATE_DEFAULT_PRIORITIES.get(_active_state_key, 20)))
			_update_copy_buttons_label()
	max_chapters_spin.value = float(ChapterDocument.get_max_chapters(ProjectManager.current_bundle))
	max_obj_layers_spin.value = float(RoomDocument.get_max_object_layers(room))
	save_slots_spin.value = float(SaveManager.get_slot_count(ProjectManager.current_bundle))
	save_thumbs_check.button_pressed = SaveManager.is_thumbnails_enabled(ProjectManager.current_bundle)
	_syncing_ui = false


func _update_project_info_bar() -> void:
	if not ProjectManager.is_project_open:
		return
	var active_ch := ChapterDocument.find_chapter(ProjectManager.current_bundle, _active_chapter_id)
	var start_rid := str(active_ch.get("start_room_id", "room_start"))
	var rooms: Dictionary = ProjectManager.current_bundle.get("rooms", {})
	var start_room: Dictionary = rooms.get(start_rid, {})
	var start_name := str(start_room.get("name", "Raum 1"))
	var cur_room := _get_active_room()
	var bg_rel := RoomDocument.get_state_background(cur_room, _active_state_key) if not cur_room.is_empty() else ""
	var bg_file := bg_rel.get_file() if not bg_rel.is_empty() else "(kein Bild)"
	if project_info_label != null:
		project_info_label.text = "★ Startraum: %s | Bild: %s | Zustand %s" % [start_name, bg_file, _active_state_key]
	if header_bg_file_label != null:
		header_bg_file_label.text = "Kulisse (%s): %s" % [_active_state_key, bg_file]
	if active_project_label != null:
		var proj_title := str(ProjectManager.get_config().get("title", "Neues Adventure"))
		var has_dir := not str(ProjectManager.get_project_dir()).strip_edges().is_empty()
		var dirty_mark := " *" if ProjectManager.is_dirty else ""
		active_project_label.text = "📁 %s%s" % [proj_title if has_dir else (proj_title + " (ungespeichert)"), dirty_mark]


func _show_notice(title_txt: String, body_txt: String) -> void:
	last_notice_message = body_txt
	_set_status(body_txt.replace("\n", " "))
	if info_notice_dialog != null:
		info_notice_dialog.title = title_txt
		info_notice_dialog.dialog_text = body_txt
		if DisplayServer.get_name() != "headless":
			info_notice_dialog.popup_centered(Vector2i(500, 175))


func get_available_npcs() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for ch in CharacterDocument.get_characters(ProjectManager.current_bundle):
		if not CharacterDocument.is_main_hero(ch):
			out.append(ch)
	return out


func check_items_available_or_notify() -> bool:
	if ItemDocument.get_items(ProjectManager.current_bundle).is_empty():
		_show_notice(
			"Kein Gegenstand vorhanden",
			"Es ist noch kein Gegenstand vorhanden oder importiert.\n\nBitte öffne zuerst oben „Werkzeuge → Gegenstände“ und lege dort Gegenstände an."
		)
		return false
	return true


func _on_mode_item_btn_pressed() -> void:
	if not check_items_available_or_notify():
		_select_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
		return
	_select_edit_mode(RoomViewport.EditMode.PLACE_ITEM)
	_set_status("Klicke einmal auf die Kulisse, um ein Gegenstand-Feld zu platzieren (rechts Gegenstand & Ebene wählbar).")


func _on_item_place_requested(stage_pos: Vector2) -> void:
	if not check_items_available_or_notify():
		_select_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
		return
	var r := _get_active_room()
	if r.is_empty():
		return
	var items := ItemDocument.get_items(ProjectManager.current_bundle)
	var first_item: Dictionary = items[0]
	_push_undo_snapshot()
	var rect := Rect2(stage_pos - Vector2(40, 40), Vector2(80, 80))
	var created := RoomDocument.add_item_field(r, first_item, rect, _active_state_key)
	first_item["initial_room_id"] = _active_room_id
	first_item["initial_position"] = [roundf(stage_pos.x), roundf(stage_pos.y)]
	room_viewport.set_selection("object", str(created["id"]))
	_select_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
	ProjectManager.mark_dirty()
	_refresh_inspector()
	room_viewport.invalidate_textures()
	room_viewport.queue_redraw()
	_set_status("Gegenstand-Feld „%s“ platziert – rechts Gegenstand & Objekt-Ebene wählen!" % str(first_item.get("name", "Gegenstand")))


func _fill_linked_item_option(opt: OptionButton, selected_item_id: String) -> void:
	opt.clear()
	opt.add_item("(Kein Gegenstand / reines Objekt-Feld)")
	opt.set_item_metadata(0, "")
	var sel := 0
	for it in ItemDocument.get_items(ProjectManager.current_bundle):
		var iid := str(it.get("id", ""))
		var idx := opt.item_count
		opt.add_item(str(it.get("name", iid)))
		opt.set_item_metadata(idx, iid)
		if iid == selected_item_id:
			sel = idx
	opt.select(sel)


func _on_obj_linked_item_changed(idx: int) -> void:
	if _syncing_ui or room_viewport.selected_kind != "object" or idx < 0:
		return
	var r := _get_active_room()
	var obj := RoomDocument.find_object(r, room_viewport.selected_id)
	if obj.is_empty():
		return
	var iid := str(obj_linked_item_option.get_item_metadata(idx))
	obj["linked_item_id"] = iid
	if not iid.is_empty():
		var it := ItemDocument.find_item(ProjectManager.current_bundle, iid)
		if not it.is_empty():
			obj["category"] = "item_field"
			obj["name"] = str(it.get("name", obj.get("name", "Gegenstand")))
			obj["tooltip_text"] = str(it.get("name", ""))
			var img_rel := str(it.get("scene_image", it.get("icon", "")))
			if not img_rel.is_empty():
				obj["image"] = img_rel
			var pos := RoomDocument.get_object_position(obj)
			it["initial_room_id"] = _active_room_id
			it["initial_position"] = [roundf(pos.x), roundf(pos.y)]
	else:
		obj["category"] = "gray_field"
	ProjectManager.mark_dirty()
	room_viewport.invalidate_textures()
	_refresh_inspector()
	room_viewport.queue_redraw()


func _on_mode_npc_btn_pressed() -> void:
	var npcs := get_available_npcs()
	if npcs.is_empty():
		_show_notice(
			"Kein NPC vorhanden",
			"Es ist noch kein NPC vorhanden oder importiert.\n\nBitte öffne zuerst oben „Werkzeuge → Figuren“ und lege dort mindestens einen NPC (nicht spielbar) an."
		)
		_select_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
		return
	_select_edit_mode(RoomViewport.EditMode.PLACE_NPC)
	_set_status("Klicke einmal auf die Kulisse, um einen NPC zu platzieren (danach wird automatisch auf „Auswählen“ zurückgeschaltet).")


func _on_npc_place_requested(stage_pos: Vector2) -> void:
	var npcs := get_available_npcs()
	if npcs.is_empty():
		_show_notice(
			"Kein NPC vorhanden",
			"Es ist noch kein NPC vorhanden oder importiert.\n\nBitte öffne zuerst oben „Werkzeuge → Figuren“ und lege dort mindestens einen NPC (nicht spielbar) an."
		)
		_select_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
		return
	var r := _get_active_room()
	if r.is_empty():
		return
	_push_undo_snapshot()
	var first_npc: Dictionary = npcs[0]
	var created_npc := RoomDocument.add_npc_to_room(
		r,
		str(first_npc.get("name", "NPC")),
		str(first_npc.get("id", "")),
		stage_pos,
		"front",
		_active_state_key
	)
	room_viewport.set_selection("npc", str(created_npc["id"]))
	_select_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
	ProjectManager.mark_dirty()
	_refresh_inspector()
	room_viewport.queue_redraw()
	_set_status("NPC „%s“ für Zustand %s platziert – rechts Figur, Zustände A–H & Weg-Blockade wählbar." % [str(created_npc["name"]), _active_state_key])


func _on_set_current_as_start_room() -> void:
	if _active_room_id.is_empty():
		return
	var ch := ChapterDocument.find_chapter(ProjectManager.current_bundle, _active_chapter_id)
	if not ch.is_empty():
		ch["start_room_id"] = _active_room_id
	CharacterDocument.set_hero_start_room_id(ProjectManager.current_bundle, _active_room_id)
	ProjectManager.mark_dirty()
	_refresh_inspector()
	_update_project_info_bar()
	var r := _get_active_room()
	_set_status("★ „%s“ ist jetzt der Startraum der Hauptfigur (hier startet „Ohne Prolog testen“)." % str(r.get("name", _active_room_id)))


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


func _build_npc_font_live_preview() -> void:
	_npc_font_preview_label = Label.new()
	_npc_font_preview_label.text = "Vorschau: „So spricht dieser NPC im Spiel.“"
	_npc_font_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_npc_font_preview_label.custom_minimum_size = Vector2(0, 24)
	var p := npc_font_option.get_parent()
	if p != null:
		var host := p.get_parent() if p is HBoxContainer else p
		var idx := (p.get_index() + 1) if (p is HBoxContainer and host != null) else (npc_font_option.get_index() + 1)
		if host != null:
			host.add_child(_npc_font_preview_label)
			host.move_child(_npc_font_preview_label, clampi(idx, 0, host.get_child_count() - 1))
	FontLivePreviewHelper.bind(
		npc_font_option,
		func(fid: String, _i: int) -> void: _refresh_npc_font_preview(fid),
		func() -> void:
			var cur := str(npc_font_option.get_item_metadata(npc_font_option.selected)) if npc_font_option.selected >= 0 else ""
			_refresh_npc_font_preview(cur)
	)


func _refresh_npc_font_preview(font_id_override: String = "") -> void:
	if _npc_font_preview_label == null:
		return
	var bundle := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
	var fb := FontManager.DEFAULT_DIALOG_FONT_ID
	if not bundle.is_empty():
		fb = str(UiStyleDocument.get_active_style(bundle).get("dialog_font_id", fb))
	FontLivePreviewHelper.apply_font_to_control(_npc_font_preview_label, font_id_override, bundle, fb)
	var nm := npc_name_edit.text.strip_edges()
	if nm.is_empty():
		nm = "NPC"
	_npc_font_preview_label.text = "%s: „So sieht mein Dialogtext aus.“" % nm
	_npc_font_preview_label.add_theme_color_override("font_color", npc_text_color_btn.color)
	_npc_font_preview_label.add_theme_font_size_override("font_size", clampi(int(npc_font_size_spin.value), 12, 22))


func _on_viewport_room_modified() -> void:
	ProjectManager.mark_dirty()
	_refresh_inspector()
	_update_project_info_bar()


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
	_update_project_info_bar()


func _on_obj_props_changed(_unused: String) -> void:
	if _syncing_ui or room_viewport.selected_kind != "object":
		return
	var r := _get_active_room()
	var obj := RoomDocument.find_object(r, room_viewport.selected_id)
	if obj.is_empty():
		return
	obj["name"] = obj_name_edit.text
	obj["tooltip_text"] = obj_tooltip_edit.text
	var chosen_lvl := obj_depth_option.selected + 1
	RoomDocument.set_object_layer_level(r, room_viewport.selected_id, chosen_lvl)
	RoomDocument.set_object_blocks_below(r, room_viewport.selected_id, obj_blocks_below_check.button_pressed)
	var state_vals: Array[String] = [""]
	for sk in RoomDocument.ROOM_STATE_KEYS:
		state_vals.append(sk)
	var chosen_state: String = state_vals[clampi(obj_state_option.selected, 0, state_vals.size() - 1)]
	if chosen_state.is_empty():
		RoomDocument.set_entry_active_states(obj, RoomDocument.ROOM_STATE_KEYS)
	else:
		RoomDocument.set_entry_active_states(obj, [chosen_state])
	var lcid := str(obj_cutscene_option.get_item_metadata(obj_cutscene_option.selected)) if obj_cutscene_option.selected >= 0 else ""
	obj["linked_cutscene_id"] = lcid
	obj_test_cutscene_btn.disabled = lcid.is_empty()
	if obj_puzzle_profile_option.selected >= 0:
		obj["linked_puzzle_profile_id"] = str(obj_puzzle_profile_option.get_item_metadata(obj_puzzle_profile_option.selected))
	ProjectManager.mark_dirty()
	_sync_active_states_checkboxes(obj)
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
	if ex.is_empty() or idx < 0 or idx >= exit_template_option.item_count:
		return
	_push_undo_snapshot()
	var tid := str(exit_template_option.get_item_metadata(idx))
	var tmpl := GlobalExitTemplates.find_template(tid)
	ex["template_id"] = str(tmpl.get("id", tid))
	ex["name"] = str(tmpl.get("default_text", tmpl.get("name", "Ausgang")))
	ex["hover_cursor"] = str(tmpl.get("hover_cursor", "exit_door"))
	ex["target_facing"] = str(tmpl.get("default_facing", "front"))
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
	_refresh_npc_font_preview(str(npc.get("dialog_font_id", "")))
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


func _on_lock_chapter_toggled(locked: bool) -> void:
	if _syncing_ui:
		return
	ChapterDocument.set_chapter_locked(ProjectManager.current_bundle, _active_chapter_id, locked)
	ProjectManager.mark_dirty()
	_refresh_all()
	_set_status("Aktuelles Kapitel wurde %s." % ("gesperrt (🔒 – gegen Löschen geschützt)" if locked else "entsperrt (🔓)"))


func _on_add_chapter() -> void:
	var chaps := ChapterDocument.get_chapters(ProjectManager.current_bundle)
	var max_ch := ChapterDocument.get_max_chapters(ProjectManager.current_bundle)
	if chaps.size() >= max_ch:
		_show_notice(
			"Kapitel-Limit erreicht",
			"Aktuell sind maximal %d Kapitel eingestellt.\n\nDu kannst das Limit rechts unter „Max. Kapitel“ erhöhen oder mit „− Kapitel“ ein entsperrtes Kapitel entfernen." % max_ch
		)
		return
	var next_num := ChapterDocument.find_next_free_chapter_number(ProjectManager.current_bundle)
	var created := ChapterDocument.create_chapter(ProjectManager.current_bundle, "Kapitel %d" % next_num, "", "", next_num)
	_active_chapter_id = str(created["id"])
	var r := RoomDocument.create_room_in_bundle(ProjectManager.current_bundle, "Raum 1", _active_chapter_id)
	created["start_room_id"] = str(r["id"])
	_active_room_id = str(r["id"])
	ProjectManager.mark_dirty()
	_refresh_all()
	_set_status("Kapitel %d angelegt und sauber einsortiert (Ordner chapters/kapitel_%02d/)." % [next_num, next_num])


func _on_request_remove_chapter() -> void:
	var chaps := ChapterDocument.get_chapters(ProjectManager.current_bundle)
	if chaps.size() <= 1:
		_show_notice("Mindestens 1 Kapitel nötig", "Mindestens ein Kapitel muss im Projekt vorhanden bleiben.")
		return
	var cur := ChapterDocument.find_chapter(ProjectManager.current_bundle, _active_chapter_id)
	if ChapterDocument.is_chapter_locked(cur):
		_show_notice(
			"Kapitel ist gesperrt (🔒)",
			"Das Kapitel „%s“ ist gegen versehentliches Löschen gesperrt.\n\nKlicke zuerst oben auf den Schloss-Button 🔒, um es zu entsperren." % str(cur.get("title", _active_chapter_id))
		)
		return
	confirm_chapter_delete_dialog.dialog_text = "Soll das Kapitel „%s“ wirklich entfernt werden? Zugehörige Räume dieses Kapitels werden mit entfernt." % str(cur.get("title", _active_chapter_id))
	if DisplayServer.get_name() != "headless":
		confirm_chapter_delete_dialog.popup_centered(Vector2i(480, 160))


func _on_confirm_remove_chapter() -> void:
	var old_ch := ChapterDocument.find_chapter(ProjectManager.current_bundle, _active_chapter_id)
	if ChapterDocument.is_chapter_locked(old_ch):
		_show_notice("Kapitel ist gesperrt (🔒)", "Bitte entsperre dieses Kapitel zuerst über 🔒.")
		return
	var old_title := str(old_ch.get("title", _active_chapter_id))
	if ChapterDocument.delete_chapter(ProjectManager.current_bundle, _active_chapter_id, true):
		var remaining := ChapterDocument.get_chapters(ProjectManager.current_bundle)
		_active_chapter_id = str(remaining[0]["id"]) if not remaining.is_empty() else "chap_01"
		_active_room_id = ""
		ProjectManager.mark_dirty()
		_refresh_all()
		_set_status("Kapitel „%s“ wurde entfernt." % old_title)


func _step_room(delta: int) -> void:
	var rids := _get_chapter_room_ids()
	if rids.size() <= 1:
		return
	var cur := rids.find(_active_room_id)
	var nxt := (cur + delta + rids.size()) % rids.size()
	_active_room_id = rids[nxt]
	_load_active_room()


func _on_add_room() -> void:
	var count: int = _get_chapter_room_ids().size() + 1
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


func _on_close_project_btn_pressed() -> void:
	if should_confirm_new_project():
		if DisplayServer.get_name() != "headless":
			confirm_close_project_dialog.popup_centered(Vector2i(520, 175))
		return
	close_project_and_reset()


func should_confirm_new_project() -> bool:
	if not ProjectManager.is_project_open:
		return false
	if not str(ProjectManager.get_project_dir()).strip_edges().is_empty():
		return true
	if ProjectManager.is_dirty:
		return true
	if (ProjectManager.current_bundle.get("rooms", {}) as Dictionary).size() > 1:
		return true
	if ChapterDocument.get_chapters(ProjectManager.current_bundle).size() > 1:
		return true
	if not _undo_stack.is_empty():
		return true
	return false


func _on_new_project_btn_pressed() -> void:
	if should_confirm_new_project():
		if DisplayServer.get_name() != "headless":
			confirm_new_project_dialog.popup_centered(Vector2i(520, 180))
		return
	new_project_dialog.open_wizard(false)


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
		_show_notice("Neues Projekt konnte nicht angelegt werden", str(res["error"]))
		return
	_reset_editor_state_for_loaded_project()


func _open_image_import(target_kind: String) -> void:
	if str(ProjectManager.get_project_dir()).strip_edges().is_empty():
		_show_notice("Projekt zuerst anlegen", "Erstelle oder speichere zuerst ein Projekt (oben links „Neues Projekt“), damit Bilder in <projekt>/assets/ gespeichert werden können.")
		return
	_import_target_kind = target_kind
	import_image_dialog.popup_centered(Vector2i(800, 520))


func _open_batch_bg_import() -> void:
	if str(ProjectManager.get_project_dir()).strip_edges().is_empty():
		_show_notice("Projekt zuerst anlegen", "Erstelle oder speichere zuerst ein Projekt (oben links „Neues Projekt“), bevor du mehrere Kulissen importierst.")
		return
	batch_import_bg_dialog.popup_centered(Vector2i(820, 540))


func import_room_backgrounds_batch(file_paths: PackedStringArray) -> Dictionary:
	## Importiert beliebig viele Raum-Kulissen (z. B. 80+ BMP-Dateien) in natürlicher Zahlenreihenfolge
	## (Raum 1.bmp, Raum 2.bmp, ..., Raum 10.bmp, ..., Raum 80.bmp) auf einmal!
	var pdir := ProjectManager.get_project_dir()
	if pdir.is_empty():
		return {"ok": false, "imported": 0, "room_ids": [], "error": "Kein Projektordner geöffnet."}
	var sorted_paths: Array[String] = []
	for fp in file_paths:
		if not str(fp).strip_edges().is_empty():
			sorted_paths.append(str(fp))
	if sorted_paths.is_empty():
		return {"ok": false, "imported": 0, "room_ids": [], "error": "Keine Dateien ausgewählt."}
	sorted_paths.sort_custom(func(a: String, b: String) -> bool:
		return a.get_file().naturalnocasecmp_to(b.get_file()) < 0
	)

	var imported_count := 0
	var created_room_ids: Array[String] = []
	var active_room := _get_active_room()
	var can_reuse_first := (
		not active_room.is_empty()
		and RoomDocument.get_state_background(active_room, "A").is_empty()
		and (active_room.get("objects", []) as Array).is_empty()
		and RoomDocument.get_exits(active_room).is_empty()
		and RoomDocument.get_npcs(active_room).is_empty()
	)

	for i in range(sorted_paths.size()):
		var fp: String = sorted_paths[i]
		var res := ImageAssetLoader.import_into_project(fp, pdir, "assets/backgrounds")
		if not res["ok"]:
			continue
		var stem := fp.get_file().get_basename().strip_edges()
		var display_name := stem if stem.to_lower().begins_with("raum") else ("Raum %d – %s" % [_get_chapter_room_ids().size() + (0 if (i == 0 and can_reuse_first) else 1), stem])
		var target_room: Dictionary
		if i == 0 and can_reuse_first:
			target_room = active_room
			target_room["name"] = display_name if not stem.is_empty() else "Raum 1"
			can_reuse_first = false
		else:
			target_room = RoomDocument.create_room_in_bundle(ProjectManager.current_bundle, display_name, _active_chapter_id)
		RoomDocument.set_state_background(target_room, "A", str(res["relative_path"]))
		created_room_ids.append(str(target_room["id"]))
		imported_count += 1

	if imported_count > 0:
		_active_room_id = created_room_ids[0]
		_active_state_key = "A"
		ProjectManager.mark_dirty()
		_refresh_all()
		_set_status("%d Kulissen-Bilder in richtiger Reihenfolge als Räume importiert!" % imported_count)
	return {"ok": imported_count > 0, "imported": imported_count, "room_ids": created_room_ids}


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
		_set_status("Hintergrundbild für Zustand %s geladen (%s)." % [_active_state_key, str(res["relative_path"]).get_file()])
	elif room_viewport.selected_kind == "object":
		var obj := RoomDocument.find_object(r, room_viewport.selected_id)
		if not obj.is_empty():
			obj["image"] = str(res["relative_path"])
			_set_status("Objektbild geladen (%s)." % str(res["relative_path"]).get_file())
	ProjectManager.mark_dirty()
	room_viewport.invalidate_textures()
	_refresh_inspector()
	_update_project_info_bar()


func compute_story_partial_fullscreen_rect(
	main_win_pos: Vector2i,
	main_win_size: Vector2i,
	left_sidebar_px: int,
	row1_height_px: int,
	full_header_height_px: int,
	status_bar_px: int
) -> Rect2i:
	## Berechnet das Teils-Vollbild-Rechteck für das Prolog-/Epilog-/Zwischensequenzen-Fenster:
	## - Lässt oben Reihe 1 (Neues Projekt / Öffnen / Speichern / ...) UND „☰ Werkzeuge ▾“
	##   (unterhalb von „Neues Projekt“) komplett frei sichtbar!
	## - Bei genügend Fensterbreite (>= 1380 px) bleibt zusätzlich die linke Raum-Werkzeugleiste frei
	##   (wie in der Benutzer-Vorlage); bei schmaleren Bildschirmen startet es unterhalb der Kopfzeile
	##   über die volle Breite, damit im Editor nichts abgeschnitten wird.
	var pad := 4
	var min_inner_w := 1140
	var use_side_layout := (main_win_size.x - left_sidebar_px - pad * 2) >= min_inner_w
	var rx := main_win_pos.x + (left_sidebar_px + pad if use_side_layout else pad)
	var ry := main_win_pos.y + (maxi(row1_height_px + 2, 38) if use_side_layout else maxi(full_header_height_px + 2, 78))
	var rw := maxi(760, main_win_pos.x + main_win_size.x - rx - pad)
	var rh := maxi(520, main_win_pos.y + main_win_size.y - ry - maxi(status_bar_px, 24) - pad)
	return Rect2i(rx, ry, rw, rh)


func apply_story_popup_layout(win: Window, partial_fullscreen: bool) -> Rect2i:
	if win == null or not is_instance_valid(win):
		return Rect2i()
	var main_win := get_window()
	if not partial_fullscreen or main_win == null:
		var safe_size := _compute_safe_popup_size(Vector2i(1240, 780))
		win.mode = Window.MODE_WINDOWED
		win.size = safe_size
		win.popup_centered(safe_size)
		return Rect2i(win.position, win.size)

	var csf := maxf(0.5, main_win.content_scale_factor)
	var row1 := get_node_or_null("RootVBox/HeaderPanel/HeaderVBox/Row1") as Control
	var hdr := get_node_or_null("RootVBox/HeaderPanel") as Control
	var tools_btn := get_node_or_null("%ToolsMenuBtn") as Control
	var left_tools := mode_select_btn.get_parent().get_parent() as Control if (mode_select_btn != null and mode_select_btn.get_parent() != null and mode_select_btn.get_parent().get_parent() is Control) else null
	var status_ctrl := status_hint_label.get_parent() as Control if (status_hint_label != null and status_hint_label.get_parent() is Control) else null

	var row1_h := int(ceil((row1.get_global_rect().end.y if row1 != null else 38.0) * csf))
	var hdr_h := int(ceil((hdr.get_global_rect().end.y if hdr != null else 76.0) * csf))
	var left_w := 206
	if left_tools != null:
		left_w = maxi(left_w, int(ceil(left_tools.get_global_rect().end.x * csf)))
	if tools_btn != null:
		left_w = maxi(left_w, int(ceil((tools_btn.get_global_rect().end.x + 8.0) * csf)))
	var status_h := int(ceil((status_ctrl.size.y if status_ctrl != null else 26.0) * csf))

	var target_rect := compute_story_partial_fullscreen_rect(main_win.position, main_win.size, left_w, row1_h, hdr_h, status_h)
	win.mode = Window.MODE_WINDOWED
	win.size = target_rect.size
	win.position = target_rect.position
	return target_rect


func _open_story_popup(seq_kind: String, title_text: String) -> void:
	var win := open_popup("story_" + seq_kind, title_text, "res://src/editors/story/story_sequence_editor_panel.tscn", Vector2i(1240, 780))
	if win == null or win.get_child_count() == 0:
		return
	var panel := win.get_child(0)
	if panel.has_method("setup_mode"):
		panel.setup_mode(seq_kind, _active_chapter_id)
	if panel.has_signal("test_sequence_requested") and not panel.test_sequence_requested.is_connected(_run_single_sequence_test):
		panel.test_sequence_requested.connect(_run_single_sequence_test)
	if panel.has_signal("partial_fullscreen_toggled"):
		if not win.has_meta("_partial_fs_bound"):
			win.set_meta("_partial_fs_bound", true)
			panel.partial_fullscreen_toggled.connect(func(enabled: bool) -> void:
				apply_story_popup_layout(win, enabled)
			)
		if panel.get("partial_fullscreen_btn") != null and (panel.get("partial_fullscreen_btn") as Button).button_pressed:
			apply_story_popup_layout(win, true)


func _set_testing_window_fullscreen(win: Window, enable_fullscreen: bool) -> void:
	if win == null or not is_instance_valid(win):
		return
	win.set_meta("_wants_fullscreen_test", enable_fullscreen)
	if DisplayServer.get_name() == "headless":
		return
	if enable_fullscreen:
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED


func _close_testing_window(status_msg: String = "") -> void:
	if _popup_windows.has("testing") and is_instance_valid(_popup_windows["testing"]):
		var win: Window = _popup_windows["testing"]
		if DisplayServer.get_name() != "headless":
			win.mode = Window.MODE_WINDOWED
		win.hide()
	if not status_msg.is_empty():
		_set_status(status_msg)


func _run_test_mode(mode_str: String) -> void:
	var title_map := {
		"with_prolog": "Adventure testen – Mit Prolog",
		"without_prolog": "Adventure testen – Ohne Prolog",
		"epilog_only": "Adventure testen – Nur Epilog",
	}
	var is_story_fs := mode_str in ["with_prolog", "epilog_only"]
	var win := open_popup("testing", str(title_map.get(mode_str, "Adventure testen")), "res://src/editors/testing/test_mode_panel.tscn", Vector2i(1240, 820))
	if win == null or win.get_child_count() == 0:
		return
	var panel := win.get_child(0)
	if panel.has_signal("epilog_test_closed") and not panel.epilog_test_closed.is_connected(_on_epilog_test_finished):
		panel.epilog_test_closed.connect(_on_epilog_test_finished)
	if panel.has_signal("single_section_test_closed") and not panel.single_section_test_closed.is_connected(_on_single_section_test_finished):
		panel.single_section_test_closed.connect(_on_single_section_test_finished)
	if panel.has_signal("fullscreen_exit_requested") and not panel.fullscreen_exit_requested.is_connected(_on_fullscreen_test_exit_requested):
		panel.fullscreen_exit_requested.connect(_on_fullscreen_test_exit_requested)
	if panel.has_method("set_story_fullscreen_presentation"):
		panel.set_story_fullscreen_presentation(is_story_fs)
	_set_testing_window_fullscreen(win, is_story_fs)
	if panel.has_method("launch_quick_test_mode"):
		var target_room := _active_room_id
		if mode_str == "without_prolog":
			var hero_start := CharacterDocument.get_hero_start_room_id(ProjectManager.current_bundle)
			if not hero_start.is_empty():
				target_room = hero_start
		panel.launch_quick_test_mode(_active_chapter_id, target_room, mode_str)


func _run_single_sequence_test(
	seq_data: Dictionary,
	start_main_idx: int = 0,
	start_sub_idx: int = 0,
	single_section_only: bool = false,
	section_is_main_step: bool = false
) -> void:
	var title_txt := ("Einzel-Abschnitt testen – %s" if single_section_only else "Sequenz testen – %s") % str(seq_data.get("name", "Sequenz"))
	var win := open_popup("testing", title_txt, "res://src/editors/testing/test_mode_panel.tscn", Vector2i(1240, 820))
	if win == null or win.get_child_count() == 0:
		return
	var panel := win.get_child(0)
	if panel.has_signal("single_section_test_closed") and not panel.single_section_test_closed.is_connected(_on_single_section_test_finished):
		panel.single_section_test_closed.connect(_on_single_section_test_finished)
	if panel.has_signal("fullscreen_exit_requested") and not panel.fullscreen_exit_requested.is_connected(_on_fullscreen_test_exit_requested):
		panel.fullscreen_exit_requested.connect(_on_fullscreen_test_exit_requested)
	if panel.has_method("set_story_fullscreen_presentation"):
		panel.set_story_fullscreen_presentation(true)
	_set_testing_window_fullscreen(win, true)
	if panel.has_method("launch_single_cutscene"):
		panel.launch_single_cutscene(seq_data, _active_chapter_id, _active_room_id, start_main_idx, start_sub_idx, single_section_only, section_is_main_step)


func _on_fullscreen_test_exit_requested() -> void:
	_close_testing_window("Vollbild-Test beendet – zurück im Editor.")


func _on_epilog_test_finished() -> void:
	## Nach "Nur Epilog testen" sauber zurück in den Editor kehren!
	_close_testing_window("Epilog-Test abgeschlossen – willkommen zurück im Editor!")


func _on_single_section_test_finished() -> void:
	## Nach "Nur gewählten Abschnitt testen" sofort zurück in den Editor kehren!
	_close_testing_window("Einzel-Abschnitt-Test abgeschlossen – zurück im Editor.")


func _compute_safe_popup_size(requested: Vector2i) -> Vector2i:
	var main_win := get_window()
	if main_win == null:
		return requested
	var max_w := maxi(760, int(round(float(main_win.size.x) * 0.92)))
	var max_h := maxi(520, int(round(float(main_win.size.y) * 0.90)))
	return Vector2i(mini(requested.x, max_w), mini(requested.y, max_h))


func open_popup(key: String, title_text: String, scene_path: String, win_size: Vector2i) -> Window:
	var safe_size := _compute_safe_popup_size(win_size)
	if _popup_windows.has(key) and is_instance_valid(_popup_windows[key]):
		var existing: Window = _popup_windows[key]
		existing.title = title_text
		if get_window() != null:
			existing.content_scale_factor = get_window().content_scale_factor
		if existing.get_child_count() > 0 and existing.get_child(0).has_method("refresh_from_project"):
			existing.get_child(0).refresh_from_project()
		existing.popup_centered(safe_size)
		existing.grab_focus()
		return existing

	var packed: PackedScene = load(scene_path)
	if packed == null:
		_set_status("Werkzeug konnte nicht geladen werden: %s" % scene_path)
		return null
	var win := Window.new()
	win.title = title_text
	win.size = safe_size
	win.min_size = Vector2i(760, 520)
	if get_window() != null:
		win.content_scale_factor = get_window().content_scale_factor
	win.close_requested.connect(func() -> void:
		if DisplayServer.get_name() != "headless":
			win.mode = Window.MODE_WINDOWED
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
	win.popup_centered(safe_size)
	return win


func _set_status(msg: String) -> void:
	if status_hint_label != null:
		status_hint_label.text = msg


# ------------------------------------------------------------------------------
# v2.0.6 UI-Baukasten: Zustände E–H, Übernahme-Buttons, globale Ausgangs-Vorlagen,
# ObjektNPC-Werkzeug, Aktiv-in-Zustand-[A..H]-Checkboxen & allgemeine Weg-Blockade
# ------------------------------------------------------------------------------
func _build_v206_ui_controls() -> void:
	# 1. Links: Button „ObjektNPC (Tier/Objekt)“ direkt nach „NPC setzen“
	var tools_parent := mode_npc_btn.get_parent()
	if tools_parent != null:
		_mode_object_npc_btn = Button.new()
		_mode_object_npc_btn.toggle_mode = true
		_mode_object_npc_btn.text = "🐦 ObjektNPC"
		_mode_object_npc_btn.tooltip_text = "Einfacher ObjektNPC (z. B. fliegende Krähe, flatternder Vogel, weglaufender Hase) – frei im Raum & in der Luft!"
		_mode_object_npc_btn.pressed.connect(func() -> void:
			_select_edit_mode(RoomViewport.EditMode.PLACE_OBJECT_NPC)
			_set_status("Klicke auf die Kulisse (auch in der Luft!), um einen neuen ObjektNPC zu platzieren.")
		)
		tools_parent.add_child(_mode_object_npc_btn)
		tools_parent.move_child(_mode_object_npc_btn, mode_npc_btn.get_index() + 1)

	# 2. Links: Button „+ Eigene Ausgangs-Vorlage“ direkt unter exit_templates_bar
	var exit_bar_parent := exit_templates_bar.get_parent()
	if exit_bar_parent != null:
		_add_custom_exit_btn = Button.new()
		_add_custom_exit_btn.text = "+ Eigene Ausgangs-Vorlage"
		_add_custom_exit_btn.visible = false
		_add_custom_exit_btn.pressed.connect(_open_custom_exit_template_dialog)
		exit_bar_parent.add_child(_add_custom_exit_btn)
		exit_bar_parent.move_child(_add_custom_exit_btn, exit_templates_bar.get_index() + 1)

	# 3. Links: Zustände E, F, G, H direkt unter der A–D-Reihe
	var state_row_parent := state_d_btn.get_parent()
	if state_row_parent != null and state_row_parent.get_parent() != null:
		var extra_row := HBoxContainer.new()
		extra_row.add_theme_constant_override("separation", 4)
		for sk in ["E", "F", "G", "H"]:
			var sb := Button.new()
			sb.toggle_mode = true
			sb.text = sk
			sb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sb.tooltip_text = "Kulissen-Zustand %s bearbeiten" % sk
			var key_copy: String = sk
			sb.pressed.connect(func() -> void: _set_room_state_key(key_copy))
			extra_row.add_child(sb)
			_state_extra_btns[sk] = sb
		state_row_parent.get_parent().add_child(extra_row)
		state_row_parent.get_parent().move_child(extra_row, state_row_parent.get_index() + 1)

	# 4. Rechts im RoomSection: Bedingung & Übernahme-Buttons für Zustände B–H
	_room_state_cond_box = VBoxContainer.new()
	_room_state_cond_box.add_theme_constant_override("separation", 4)
	_room_state_cond_box.visible = false
	var cond_hdr := Label.new()
	cond_hdr.text = "Ereignis-Bedingung für diesen Zustand:"
	cond_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_room_state_cond_box.add_child(cond_hdr)
	var cf_row := HBoxContainer.new()
	_room_state_flag_edit = LineEdit.new()
	_room_state_flag_edit.placeholder_text = "Flag (z. B. hebel_umgelegt)"
	_room_state_flag_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_state_flag_edit.text_changed.connect(func(_t: String) -> void: _apply_room_state_condition())
	_room_state_val_edit = LineEdit.new()
	_room_state_val_edit.placeholder_text = "true"
	_room_state_val_edit.custom_minimum_size = Vector2(58, 0)
	_room_state_val_edit.text_changed.connect(func(_t: String) -> void: _apply_room_state_condition())
	cf_row.add_child(_room_state_flag_edit)
	cf_row.add_child(_room_state_val_edit)
	_room_state_cond_box.add_child(cf_row)

	var pr_row := HBoxContainer.new()
	var pr_lbl := Label.new()
	pr_lbl.text = "Priorität:"
	_room_state_prio_spin = SpinBox.new()
	_room_state_prio_spin.min_value = 1
	_room_state_prio_spin.max_value = 999
	_room_state_prio_spin.value = 20
	_room_state_prio_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room_state_prio_spin.value_changed.connect(func(_v: float) -> void: _apply_room_state_condition())
	pr_row.add_child(pr_lbl)
	pr_row.add_child(_room_state_prio_spin)
	_room_state_cond_box.add_child(pr_row)

	var copy_src_row := HBoxContainer.new()
	var src_lbl := Label.new()
	src_lbl.text = "Quelle:"
	_room_copy_src_option = OptionButton.new()
	_room_copy_src_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for sk in RoomDocument.ROOM_STATE_KEYS:
		_room_copy_src_option.add_item("Zustand %s" % sk)
		_room_copy_src_option.set_item_metadata(_room_copy_src_option.item_count - 1, sk)
	_room_copy_src_option.item_selected.connect(func(_i: int) -> void: _update_copy_buttons_label())
	_room_copy_linked_check = CheckBox.new()
	_room_copy_linked_check.text = "Verknüpft"
	copy_src_row.add_child(src_lbl)
	copy_src_row.add_child(_room_copy_src_option)
	copy_src_row.add_child(_room_copy_linked_check)
	_room_state_cond_box.add_child(copy_src_row)

	_room_copy_walk_btn = Button.new()
	_room_copy_walk_btn.text = "Laufbereich aus Zustand A übernehmen"
	_room_copy_walk_btn.pressed.connect(_on_copy_walkable_from_source)
	_room_copy_obst_btn = Button.new()
	_room_copy_obst_btn.text = "Sperr-Inseln aus Zustand A übernehmen"
	_room_copy_obst_btn.pressed.connect(_on_copy_obstacles_from_source)
	_room_state_cond_box.add_child(_room_copy_walk_btn)
	_room_state_cond_box.add_child(_room_copy_obst_btn)
	room_section.add_child(_room_state_cond_box)
	room_section.move_child(_room_state_cond_box, room_state_b_check.get_index() + 1)

	# 5. Rechts im Inspector-Haupt-VBox: Gemeinsame Sektion für ObjektNPC, [A..H]-Checkboxen & Weg-Blockade
	var insp_parent := room_section.get_parent()
	if insp_parent != null:
		_build_object_npc_inspector(insp_parent)
		_build_active_states_box(insp_parent)
		_build_blockade_box(insp_parent)

	# 6. Popup für „+ Eigene Ausgangs-Vorlage“
	_custom_exit_dialog = ConfirmationDialog.new()
	_custom_exit_dialog.title = "Eigene Ausgangs-Vorlage anlegen (projektübergreifend)"
	var dl_v := VBoxContainer.new()
	dl_v.add_theme_constant_override("separation", 6)
	_custom_exit_name_edit = LineEdit.new()
	_custom_exit_name_edit.placeholder_text = "Name der Vorlage (z. B. Geheimgang)"
	_custom_exit_cursor_edit = LineEdit.new()
	_custom_exit_cursor_edit.placeholder_text = "Standard-Hover-Cursor (z. B. exit_passage)"
	_custom_exit_cursor_edit.text = "exit_door"
	_custom_exit_text_edit = LineEdit.new()
	_custom_exit_text_edit.placeholder_text = "Standard-Text beim Überfahren (z. B. Geheimgang)"
	for pair in [["Vorlagen-Name:", _custom_exit_name_edit], ["Hover-Cursor:", _custom_exit_cursor_edit], ["Standard-Text:", _custom_exit_text_edit]]:
		var l := Label.new()
		l.text = str(pair[0])
		dl_v.add_child(l)
		dl_v.add_child(pair[1])
	_custom_exit_dialog.add_child(dl_v)
	_custom_exit_dialog.confirmed.connect(_on_confirm_custom_exit_template)
	add_child(_custom_exit_dialog)

	_onpc_img_dialog = FileDialog.new()
	_onpc_img_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	_onpc_img_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_onpc_img_dialog.filters = PackedStringArray(["*.png, *.bmp, *.gif ; Bilder & GIF-Animationen"])
	_onpc_img_dialog.files_selected.connect(_on_room_object_npc_files_selected)
	add_child(_onpc_img_dialog)


func _build_active_states_box(insp_parent: Node) -> void:
	_active_states_box = VBoxContainer.new()
	_active_states_box.visible = false
	_active_states_box.add_theme_constant_override("separation", 4)
	_active_states_box.add_child(HSeparator.new())
	var lbl := Label.new()
	lbl.text = "Aktiv in Zustand:"
	_active_states_box.add_child(lbl)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 2)
	for sk in RoomDocument.ROOM_STATE_KEYS:
		var cb := CheckBox.new()
		cb.text = sk
		var k_copy: String = sk
		cb.toggled.connect(func(v: bool) -> void: _on_active_state_checkbox_toggled(k_copy, v))
		grid.add_child(cb)
		_active_state_checks[sk] = cb
	_active_states_box.add_child(grid)
	insp_parent.add_child(_active_states_box)


func _build_blockade_box(insp_parent: Node) -> void:
	_blockade_box = VBoxContainer.new()
	_blockade_box.visible = false
	_blockade_box.add_theme_constant_override("separation", 4)
	_blockade_box.add_child(HSeparator.new())
	var hdr := Label.new()
	hdr.text = "Weg- / Ausgangs-Blockade:"
	_blockade_box.add_child(hdr)
	_block_enabled_check = CheckBox.new()
	_block_enabled_check.text = "Weg / Ausgang blockieren"
	_block_enabled_check.toggled.connect(func(_v: bool) -> void: _apply_blockade_changes())
	_blockade_box.add_child(_block_enabled_check)
	_block_exit_option = OptionButton.new()
	_block_exit_option.item_selected.connect(func(_i: int) -> void: _apply_blockade_changes())
	_blockade_box.add_child(_block_exit_option)
	var rl := Label.new()
	rl.text = "Weigerungstext (mehrzeilig möglich):"
	_blockade_box.add_child(rl)
	_block_refusal_edit = TextEdit.new()
	_block_refusal_edit.custom_minimum_size = Vector2(0, 62)
	_block_refusal_edit.text_changed.connect(_apply_blockade_changes)
	_blockade_box.add_child(_block_refusal_edit)
	_block_set_flag_edit = LineEdit.new()
	_block_set_flag_edit.placeholder_text = "Flag setzen (z. B. exit_door_tried)"
	_block_set_flag_edit.text_changed.connect(func(_t: String) -> void: _apply_blockade_changes())
	_blockade_box.add_child(_block_set_flag_edit)
	_block_disable_flag_edit = LineEdit.new()
	_block_disable_flag_edit.placeholder_text = "Freigabe-Flag (Blockade aus wenn true)"
	_block_disable_flag_edit.text_changed.connect(func(_t: String) -> void: _apply_blockade_changes())
	_blockade_box.add_child(_block_disable_flag_edit)
	_block_return_check = CheckBox.new()
	_block_return_check.text = "Hauptfigur zum Startpunkt zurückschicken"
	_block_return_check.button_pressed = true
	_block_return_check.toggled.connect(func(_v: bool) -> void: _apply_blockade_changes())
	_blockade_box.add_child(_block_return_check)
	insp_parent.add_child(_blockade_box)


func _build_object_npc_inspector(insp_parent: Node) -> void:
	_object_npc_section = VBoxContainer.new()
	_object_npc_section.visible = false
	_object_npc_section.add_theme_constant_override("separation", 5)

	var nl := Label.new()
	nl.text = "Name (z. B. Krähe, Vogel, Hase):"
	_onpc_name_edit = LineEdit.new()
	_onpc_name_edit.text_changed.connect(func(_t: String) -> void: _apply_room_object_npc_changes())
	_object_npc_section.add_child(nl)
	_object_npc_section.add_child(_onpc_name_edit)

	var img_row := HBoxContainer.new()
	_onpc_frames_lbl = Label.new()
	_onpc_frames_lbl.text = "0 Bilder"
	_onpc_frames_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var add_img_b := Button.new()
	add_img_b.text = "+ Bilder…"
	add_img_b.pressed.connect(func() -> void: _onpc_img_dialog.popup_centered(Vector2i(760, 500)))
	img_row.add_child(_onpc_frames_lbl)
	img_row.add_child(add_img_b)
	_object_npc_section.add_child(img_row)

	var int_row := HBoxContainer.new()
	var il := Label.new()
	il.text = "Bildwechsel (Sek.):"
	_onpc_interval_spin = SpinBox.new()
	_onpc_interval_spin.min_value = 0.05
	_onpc_interval_spin.max_value = 5.0
	_onpc_interval_spin.step = 0.05
	_onpc_interval_spin.value = 0.25
	_onpc_interval_spin.value_changed.connect(func(_v: float) -> void: _apply_room_object_npc_changes())
	int_row.add_child(il)
	int_row.add_child(_onpc_interval_spin)
	_object_npc_section.add_child(int_row)

	_onpc_behavior_opt = OptionButton.new()
	for bo in ObjectNpcDocument.BEHAVIORS:
		_onpc_behavior_opt.add_item(str(bo["label"]))
		_onpc_behavior_opt.set_item_metadata(_onpc_behavior_opt.item_count - 1, str(bo["id"]))
	_onpc_behavior_opt.item_selected.connect(func(_i: int) -> void: _apply_room_object_npc_changes())
	_object_npc_section.add_child(_onpc_behavior_opt)

	var s_row := HBoxContainer.new()
	var sl := Label.new()
	sl.text = "Start X/Y:"
	_onpc_sx_spin = _make_onpc_spin(1024.0, 360.0)
	_onpc_sy_spin = _make_onpc_spin(768.0, 220.0)
	s_row.add_child(sl)
	s_row.add_child(_onpc_sx_spin)
	s_row.add_child(_onpc_sy_spin)
	_object_npc_section.add_child(s_row)

	var t_row := HBoxContainer.new()
	var tl := Label.new()
	tl.text = "Ziel X/Y:"
	_onpc_tx_spin = _make_onpc_spin(1024.0, 620.0)
	_onpc_ty_spin = _make_onpc_spin(768.0, 140.0)
	t_row.add_child(tl)
	t_row.add_child(_onpc_tx_spin)
	t_row.add_child(_onpc_ty_spin)
	_object_npc_section.add_child(t_row)

	var spd_row := HBoxContainer.new()
	var spl := Label.new()
	spl.text = "Tempo:"
	_onpc_speed_spin = SpinBox.new()
	_onpc_speed_spin.min_value = 20.0
	_onpc_speed_spin.max_value = 1200.0
	_onpc_speed_spin.step = 10.0
	_onpc_speed_spin.value = 180.0
	_onpc_speed_spin.value_changed.connect(func(_v: float) -> void: _apply_room_object_npc_changes())
	spd_row.add_child(spl)
	spd_row.add_child(_onpc_speed_spin)
	_object_npc_section.add_child(spd_row)

	_onpc_after_opt = OptionButton.new()
	for ao in ObjectNpcDocument.AFTER_REACH_MODES:
		_onpc_after_opt.add_item(str(ao["label"]))
		_onpc_after_opt.set_item_metadata(_onpc_after_opt.item_count - 1, str(ao["id"]))
	_onpc_after_opt.item_selected.connect(func(_i: int) -> void: _apply_room_object_npc_changes())
	_object_npc_section.add_child(_onpc_after_opt)

	_onpc_trigger_opt = OptionButton.new()
	for to in ObjectNpcDocument.ROOM_TRIGGERS:
		_onpc_trigger_opt.add_item(str(to["label"]))
		_onpc_trigger_opt.set_item_metadata(_onpc_trigger_opt.item_count - 1, str(to["id"]))
	_onpc_trigger_opt.item_selected.connect(func(_i: int) -> void: _apply_room_object_npc_changes())
	_object_npc_section.add_child(_onpc_trigger_opt)

	_onpc_flag_edit = LineEdit.new()
	_onpc_flag_edit.placeholder_text = "Optionales Flag setzen (z. B. kraehe_weg)"
	_onpc_flag_edit.text_changed.connect(func(_t: String) -> void: _apply_room_object_npc_changes())
	_object_npc_section.add_child(_onpc_flag_edit)

	var del_b := Button.new()
	del_b.text = "ObjektNPC löschen"
	del_b.pressed.connect(func() -> void: room_viewport.delete_selected_element())
	_object_npc_section.add_child(del_b)

	insp_parent.add_child(_object_npc_section)


func _make_onpc_spin(max_v: float, init_v: float) -> SpinBox:
	var sp := SpinBox.new()
	sp.min_value = 0.0
	sp.max_value = max_v
	sp.step = 2.0
	sp.value = init_v
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.value_changed.connect(func(_v: float) -> void: _apply_room_object_npc_changes())
	return sp


func _select_opt_meta(opt: OptionButton, target_meta: String) -> void:
	if opt == null or opt.item_count == 0:
		return
	opt.select(0)
	for i in range(opt.item_count):
		if str(opt.get_item_metadata(i)) == target_meta:
			opt.select(i)
			return


func _update_copy_buttons_label() -> void:
	if _room_copy_src_option == null:
		return
	var src := str(_room_copy_src_option.get_item_metadata(maxi(0, _room_copy_src_option.selected)))
	_room_copy_walk_btn.text = "Laufbereich aus Zustand %s übernehmen" % src
	_room_copy_obst_btn.text = "Sperr-Inseln aus Zustand %s übernehmen" % src


func _apply_room_state_condition() -> void:
	if _syncing_ui or _active_state_key == "A":
		return
	var r := _get_active_room()
	if r.is_empty():
		return
	RoomDocument.ensure_v2_room_fields(r)
	var sd: Dictionary = r["room_states"][_active_state_key]
	sd["condition_flag"] = _room_state_flag_edit.text.strip_edges()
	var raw_val := _room_state_val_edit.text.strip_edges()
	if raw_val.to_lower() == "true" or raw_val.is_empty():
		sd["condition_value"] = true
	elif raw_val.to_lower() == "false":
		sd["condition_value"] = false
	else:
		sd["condition_value"] = raw_val
	sd["priority"] = int(_room_state_prio_spin.value)
	ProjectManager.mark_dirty()


func _on_copy_walkable_from_source() -> void:
	var r := _get_active_room()
	if r.is_empty() or _active_state_key == "A":
		return
	var src := str(_room_copy_src_option.get_item_metadata(maxi(0, _room_copy_src_option.selected)))
	var linked := _room_copy_linked_check.button_pressed
	_push_undo_snapshot()
	RoomDocument.copy_or_link_walkable(r, _active_state_key, src, linked)
	room_viewport.rebuild_navigation()
	room_viewport.queue_redraw()
	ProjectManager.mark_dirty()
	_set_status("Laufbereich von Zustand %s nach %s übernommen (%s)." % [src, _active_state_key, "verknüpft" if linked else "Kopie"])


func _on_copy_obstacles_from_source() -> void:
	var r := _get_active_room()
	if r.is_empty() or _active_state_key == "A":
		return
	var src := str(_room_copy_src_option.get_item_metadata(maxi(0, _room_copy_src_option.selected)))
	var linked := _room_copy_linked_check.button_pressed
	_push_undo_snapshot()
	RoomDocument.copy_or_link_obstacles(r, _active_state_key, src, linked)
	room_viewport.rebuild_navigation()
	room_viewport.queue_redraw()
	ProjectManager.mark_dirty()
	_set_status("Sperr-Inseln von Zustand %s nach %s übernommen (%s)." % [src, _active_state_key, "verknüpft" if linked else "Kopie"])


func _open_custom_exit_template_dialog() -> void:
	_custom_exit_name_edit.text = ""
	_custom_exit_cursor_edit.text = "exit_door"
	_custom_exit_text_edit.text = ""
	if DisplayServer.get_name() != "headless":
		_custom_exit_dialog.popup_centered(Vector2i(440, 240))


func _on_confirm_custom_exit_template() -> void:
	var tname := _custom_exit_name_edit.text.strip_edges()
	if tname.is_empty():
		return
	var tcur := _custom_exit_cursor_edit.text.strip_edges()
	var ttxt := _custom_exit_text_edit.text.strip_edges()
	var created := GlobalExitTemplates.add_custom_template(tname, tcur if not tcur.is_empty() else "exit_door", ttxt if not ttxt.is_empty() else tname)
	_build_exit_template_buttons()
	_rebuild_exit_template_option()
	if bool(created.get("ok", false)) and created.has("template"):
		room_viewport.active_exit_template_id = str((created["template"] as Dictionary).get("id", "tuer"))
	_update_exit_template_button_states()
	_set_status("Eigene Ausgangs-Vorlage „%s“ global gespeichert (in allen Projekten verfügbar)." % tname)


func _on_object_npc_place_requested(stage_pos: Vector2) -> void:
	var r := _get_active_room()
	if r.is_empty():
		return
	_push_undo_snapshot()
	var count := RoomDocument.get_object_npcs(r).size() + 1
	var created := ObjectNpcDocument.create_object_npc("ObjektNPC %d" % count, stage_pos, _active_state_key)
	RoomDocument.add_object_npc(r, created)
	room_viewport.set_selection("object_npc", str(created["id"]))
	_select_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
	ProjectManager.mark_dirty()
	_refresh_inspector()
	room_viewport.queue_redraw()
	_set_status("ObjektNPC „%s“ platziert – rechts Bilder (BMP/PNG/GIF), Verhalten & Auslöser wählen." % str(created["name"]))


func _apply_room_object_npc_changes() -> void:
	if _syncing_ui or room_viewport.selected_kind != "object_npc":
		return
	var r := _get_active_room()
	var onpc := RoomDocument.find_object_npc(r, room_viewport.selected_id)
	if onpc.is_empty():
		return
	onpc["name"] = _onpc_name_edit.text.strip_edges() if not _onpc_name_edit.text.strip_edges().is_empty() else "ObjektNPC"
	onpc["frame_interval_sec"] = float(_onpc_interval_spin.value)
	if _onpc_behavior_opt.selected >= 0:
		onpc["behavior"] = str(_onpc_behavior_opt.get_item_metadata(_onpc_behavior_opt.selected))
	onpc["start_pos"] = [float(_onpc_sx_spin.value), float(_onpc_sy_spin.value)]
	onpc["target_pos"] = [float(_onpc_tx_spin.value), float(_onpc_ty_spin.value)]
	RoomDocument.set_entry_transform_for_state(onpc, _active_state_key, Vector2(float(_onpc_sx_spin.value), float(_onpc_sy_spin.value)))
	onpc["move_speed"] = float(_onpc_speed_spin.value)
	if _onpc_after_opt.selected >= 0:
		onpc["after_reach"] = str(_onpc_after_opt.get_item_metadata(_onpc_after_opt.selected))
	if _onpc_trigger_opt.selected >= 0:
		onpc["trigger"] = str(_onpc_trigger_opt.get_item_metadata(_onpc_trigger_opt.selected))
	onpc["set_flag_name"] = _onpc_flag_edit.text.strip_edges()
	ProjectManager.mark_dirty()
	room_viewport.queue_redraw()


func _on_room_object_npc_files_selected(paths: PackedStringArray) -> void:
	if room_viewport.selected_kind != "object_npc":
		return
	var r := _get_active_room()
	var onpc := RoomDocument.find_object_npc(r, room_viewport.selected_id)
	if onpc.is_empty():
		return
	var pdir := ProjectManager.get_project_dir()
	var added := 0
	for p in paths:
		var imp := ObjectNpcDocument.import_media_as_frames(p, pdir)
		if bool(imp.get("ok", false)):
			for rel in imp.get("paths", []):
				(onpc["frames"] as Array).append(str(rel))
				added += 1
	if added > 0:
		ProjectManager.mark_dirty()
		room_viewport.invalidate_textures()
		_refresh_inspector()
		_set_status("%d Bild(er) zum ObjektNPC hinzugefügt." % added)


func _get_selected_entry_for_state_or_blockade() -> Dictionary:
	var r := _get_active_room()
	if r.is_empty():
		return {}
	match room_viewport.selected_kind:
		"object": return RoomDocument.find_object(r, room_viewport.selected_id)
		"exit": return RoomDocument.find_exit(r, room_viewport.selected_id)
		"npc": return RoomDocument.find_npc(r, room_viewport.selected_id)
		"object_npc": return RoomDocument.find_object_npc(r, room_viewport.selected_id)
	return {}


func _sync_active_states_checkboxes(entry: Dictionary) -> void:
	if _active_states_box == null:
		return
	_active_states_box.visible = true
	var active := RoomDocument.get_entry_active_states(entry)
	for sk in RoomDocument.ROOM_STATE_KEYS:
		if _active_state_checks.has(sk):
			(_active_state_checks[sk] as CheckBox).set_pressed_no_signal(active.has(sk))


func _on_active_state_checkbox_toggled(state_key: String, checked: bool) -> void:
	if _syncing_ui:
		return
	var entry := _get_selected_entry_for_state_or_blockade()
	if entry.is_empty():
		return
	RoomDocument.set_entry_active_in_state(entry, state_key, checked)
	ProjectManager.mark_dirty()
	room_viewport.queue_redraw()


func _sync_blockade_ui(entry: Dictionary, is_exit_itself: bool) -> void:
	if _blockade_box == null:
		return
	_blockade_box.visible = true
	_block_enabled_check.set_pressed_no_signal(bool(entry.get("block_enabled", false)))
	_block_exit_option.visible = not is_exit_itself
	if not is_exit_itself:
		_block_exit_option.clear()
		_block_exit_option.add_item("(Alle Ausgänge dieses Raums)")
		_block_exit_option.set_item_metadata(0, "")
		var cur_ex := str(entry.get("block_exit_id", ""))
		var sel := 0
		for ex in RoomDocument.get_exits(_get_active_room()):
			if typeof(ex) == TYPE_DICTIONARY:
				var eid := str(ex.get("id", ""))
				var idx := _block_exit_option.item_count
				_block_exit_option.add_item("Ausgang: %s" % str(ex.get("name", eid)))
				_block_exit_option.set_item_metadata(idx, eid)
				if eid == cur_ex:
					sel = idx
		_block_exit_option.select(sel)
	_block_refusal_edit.text = str(entry.get("block_refusal_text", ""))
	_block_set_flag_edit.text = str(entry.get("block_set_flag", ""))
	_block_disable_flag_edit.text = str(entry.get("block_disable_flag", ""))
	_block_return_check.set_pressed_no_signal(bool(entry.get("block_return_to_start", true)))


func _apply_blockade_changes() -> void:
	if _syncing_ui:
		return
	var entry := _get_selected_entry_for_state_or_blockade()
	if entry.is_empty():
		return
	var ex_id := ""
	if _block_exit_option.visible and _block_exit_option.selected >= 0:
		ex_id = str(_block_exit_option.get_item_metadata(_block_exit_option.selected))
	RoomDocument.set_entry_blockade(
		entry,
		_block_enabled_check.button_pressed,
		ex_id,
		_block_refusal_edit.text,
		_block_set_flag_edit.text.strip_edges(),
		true,
		_block_return_check.button_pressed,
		_block_disable_flag_edit.text.strip_edges(),
		true
	)
	ProjectManager.mark_dirty()
	room_viewport.queue_redraw()
