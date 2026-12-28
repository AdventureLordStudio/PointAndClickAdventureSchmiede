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
	{"id": 11, "label": "Dialoge"},
	{"id": 12, "label": "Aktionen"},
]


func _ready() -> void:
	AppTheme.style_primary_button(save_project_btn)
	AppTheme.style_primary_button(test_without_prolog_btn)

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
		11: open_popup("dialogs", "Dialoge", "res://src/editors/dialog/dialog_editor_panel.tscn", Vector2i(1120, 740))
		12: open_popup("events", "Aktionen & Bedingungen", "res://src/editors/event/event_editor_panel.tscn", Vector2i(1140, 740))


func _populate_static_options() -> void:
	_rebuild_obj_depth_options(5)

	obj_state_option.clear()
	obj_state_option.add_item("Alle Zustände (A–D)")
	obj_state_option.add_item("Nur Zustand A")
	obj_state_option.add_item("Nur Zustand B")
	obj_state_option.add_item("Nur Zustand C")
	obj_state_option.add_item("Nur Zustand D")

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
	for tmpl in RoomDocument.EXIT_TEMPLATES:
		var tid := str(tmpl["id"])
		var btn := Button.new()
		btn.toggle_mode = true
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.clip_text = true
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
	mode_exit_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_EXIT)
	mode_walk_green_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_WALKABLE)
	mode_obst_rect_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_OBSTACLE_RECT)
	mode_obst_poly_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_OBSTACLE)
	mode_obst_circle_btn.button_pressed = (mode_id == RoomViewport.EditMode.DRAW_OBSTACLE_CIRCLE)
	exit_templates_bar.visible = (mode_id == RoomViewport.EditMode.DRAW_EXIT)


func _set_room_state_key(key: String) -> void:
	_active_state_key = RoomDocument.normalize_state_key(key)
	state_a_btn.button_pressed = (_active_state_key == "A")
	state_b_btn.button_pressed = (_active_state_key == "B")
	state_c_btn.button_pressed = (_active_state_key == "C")
	state_d_btn.button_pressed = (_active_state_key == "D")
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
			var state_idx := ["", "A", "B", "C", "D"].find(ostate)
			obj_state_option.select(maxi(0, state_idx))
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
	var active_ch := ChapterDocument.find_chapter(ProjectManager.current_bundle, _active_chapter_id)
	var start_rid := str(active_ch.get("start_room_id", "room_start"))
	var is_start := (start_rid == _active_room_id)
	set_start_room_btn.disabled = is_start
	if is_start:
		start_room_badge_label.text = "★ Dies ist der Startraum (Spielfigur startet hier)"
	else:
		var sr: Dictionary = ProjectManager.current_bundle.get("rooms", {}).get(start_rid, {})
		start_room_badge_label.text = "Aktueller Startraum: %s" % str(sr.get("name", start_rid))
	room_state_hint.text = "Du bearbeitest gerade Zustand %s (%s)." % [_active_state_key, "Standardbild" if _active_state_key == "A" else "Alternativbild"]
	var bg := RoomDocument.get_state_background(room, _active_state_key)
	room_bg_path_label.text = ("Datei: %s\n(%s)" % [bg.get_file(), bg]) if not bg.is_empty() else "Noch kein Hintergrundbild für Zustand %s gewählt." % _active_state_key
	room_state_b_check.visible = (_active_state_key != "A")
	if _active_state_key != "A":
		room_state_b_check.text = "Zustand %s aktivieren (Alternativbild)" % _active_state_key
		room_state_b_check.button_pressed = bool(room.get("room_states", {}).get(_active_state_key, {}).get("enabled", false))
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
	var created := RoomDocument.add_item_field(r, first_item, rect, "")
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
		"front"
	)
	room_viewport.set_selection("npc", str(created_npc["id"]))
	_select_edit_mode(RoomViewport.EditMode.SELECT_MOVE)
	ProjectManager.mark_dirty()
	_refresh_inspector()
	room_viewport.queue_redraw()
	_set_status("NPC „%s“ im Raum platziert – rechts kannst du Figur, Textfarbe & Bedingung wählen." % str(created_npc["name"]))


func _on_set_current_as_start_room() -> void:
	if _active_room_id.is_empty():
		return
	var ch := ChapterDocument.find_chapter(ProjectManager.current_bundle, _active_chapter_id)
	if ch.is_empty():
		return
	ch["start_room_id"] = _active_room_id
	ProjectManager.mark_dirty()
	_refresh_inspector()
	_update_project_info_bar()
	var r := _get_active_room()
	_set_status("★ „%s“ ist jetzt der Startraum (hier erscheint die Spielfigur beim Start)." % str(r.get("name", _active_room_id)))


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
	var state_vals := ["", "A", "B", "C", "D"]
	obj["only_in_state"] = state_vals[clampi(obj_state_option.selected, 0, state_vals.size() - 1)]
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


func _open_story_popup(seq_kind: String, title_text: String) -> void:
	var win := open_popup("story_" + seq_kind, title_text, "res://src/editors/story/story_sequence_editor_panel.tscn", Vector2i(1240, 780))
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


func _run_single_sequence_test(seq_data: Dictionary, start_main_idx: int = 0, start_sub_idx: int = 0) -> void:
	var title_txt := "Sequenz testen – %s" % str(seq_data.get("name", "Sequenz"))
	var win := open_popup("testing", title_txt, "res://src/editors/testing/test_mode_panel.tscn", Vector2i(1240, 820))
	if win == null or win.get_child_count() == 0:
		return
	var panel := win.get_child(0)
	if panel.has_method("launch_single_cutscene"):
		panel.launch_single_cutscene(seq_data, _active_chapter_id, _active_room_id, start_main_idx, start_sub_idx)


func _on_epilog_test_finished() -> void:
	## Nach "Nur Epilog testen" sauber zurück in den Editor kehren!
	if _popup_windows.has("testing") and is_instance_valid(_popup_windows["testing"]):
		(_popup_windows["testing"] as Window).hide()
	_set_status("Epilog-Test abgeschlossen – willkommen zurück im Editor!")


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
