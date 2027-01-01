extends Control

## Einheitlicher, kinderleichter 3-Spalten-Baukasten (v2.0.5) für:
## - Prolog (mode = "prolog")
## - Epilog (mode = "epilog")
## - Zwischensequenzen (mode = "cutscene", gespeichert unter <projekt>/cutscenes/<name>.json)
##
## Features v2.0.5:
## 1. Hauptschritte (1024×768 Szenenbild + Black.bmp-Ausblendung) & Unterschritte (Ereignisse im selben Bild)
## 2. Frei per Maus auf 1024×768 ziehbare Texte (Schrift/Größe/Farbe/Rand/Balken pro Unterschritt)
## 3. Figuren & NPCs OHNE Walkmap (Startpunkt X/Y + Blickrichtung; pro Unterschritt „Stehen & blicken“ oder „Gehen bis Zielpunkt“)
## 4. 3 unabhängige Hintergrund-Audiospuren (Musik 65 %, Umgebung 45 %, Tier/Natur 45 %) + Sprachausgabe (100 %)
## 5. Bestehender Gesamt-Testbutton ganz oben („Prolog testen“) + neuer Button „Ab gewähltem Schritt testen“ direkt unter der Liste!

signal test_sequence_requested(seq_data: Dictionary, start_main_idx: int, start_sub_idx: int, single_section_only: bool, section_is_main_step: bool)
signal window_profile_selected(profile_id: String)
signal window_profile_save_requested(profile_id: String)

const MAX_UNDO := 60

@onready var title_label: Label = %TitleLabel
@onready var undo_btn: Button = %SeqUndoBtn
@onready var redo_btn: Button = %SeqRedoBtn
@onready var test_this_seq_btn: Button = %TestThisSeqBtn
@onready var test_from_selected_btn: Button = %TestFromSelectedBtn
var window_profile_option: OptionButton
var save_window_profile_btn: Button

@onready var cutscene_picker_row: HBoxContainer = %CutscenePickerRow
@onready var seq_select_option: OptionButton = %SeqSelectOption
@onready var new_seq_name_edit: LineEdit = %NewSeqNameEdit
@onready var add_seq_btn: Button = %AddSeqBtn
@onready var del_seq_btn: Button = %DelSeqBtn

@onready var add_main_step_btn: Button = %AddMainStepBtn
@onready var main_up_btn: Button = %MainUpBtn
@onready var main_down_btn: Button = %MainDownBtn
@onready var del_main_btn: Button = %DelMainBtn
@onready var add_sub_step_btn: Button = %AddSubStepBtn
@onready var sub_up_btn: Button = %SubUpBtn
@onready var sub_down_btn: Button = %SubDownBtn
@onready var del_sub_btn: Button = %DelSubBtn
@onready var step_list: ItemList = %StepList

@onready var tool_drag_btn: Button = %ToolDragBtn
@onready var tool_place_char_btn: Button = %ToolPlaceCharBtn
@onready var tool_walk_target_btn: Button = %ToolWalkTargetBtn
@onready var stage_preview: StoryStagePreview = %StagePreview
@onready var info_label: Label = %InfoLabel

@onready var detail_vbox: VBoxContainer = %DetailVBox
@onready var main_title_edit: LineEdit = %MainTitleEdit
@onready var step_image_edit: LineEdit = %StepImageEdit
@onready var browse_img_btn: Button = %BrowseImgBtn
@onready var black_fade_check: CheckBox = %BlackFadeCheck
@onready var room_change_row: HBoxContainer = %RoomChangeRow
@onready var step_change_room_option: OptionButton = %StepChangeRoomOption
@onready var scene_char_picker: OptionButton = %SceneCharPicker
@onready var scene_char_facing_option: OptionButton = %SceneCharFacingOption
@onready var add_scene_char_btn: Button = %AddSceneCharBtn
@onready var scene_char_list: ItemList = %SceneCharList
@onready var remove_scene_char_btn: Button = %RemoveSceneCharBtn

@onready var sub_sec_box: VBoxContainer = %SubSecBox
@onready var speaker_option: OptionButton = %SpeakerOption
@onready var step_text_edit: TextEdit = %StepTextEdit
@onready var show_bar_check: CheckBox = %ShowBarCheck
@onready var step_font_option: OptionButton = %StepFontOption
@onready var step_font_size_spin: SpinBox = %StepFontSizeSpin
@onready var step_text_color_btn: ColorPickerButton = %StepTextColorBtn
@onready var step_outline_color_btn: ColorPickerButton = %StepOutlineColorBtn
@onready var step_outline_size_spin: SpinBox = %StepOutlineSizeSpin
@onready var text_x_spin: SpinBox = %TextXSpin
@onready var text_y_spin: SpinBox = %TextYSpin
@onready var advance_mode_option: OptionButton = %AdvanceModeOption
@onready var duration_spin: SpinBox = %DurationSpin

@onready var actor_char_option: OptionButton = %ActorCharOption
@onready var actor_action_option: OptionButton = %ActorActionOption
@onready var actor_look_row: HBoxContainer = %ActorLookRow
@onready var actor_facing_option: OptionButton = %ActorFacingOption
@onready var actor_walk_box: VBoxContainer = %ActorWalkBox
@onready var walk_target_x_spin: SpinBox = %WalkTargetXSpin
@onready var walk_target_y_spin: SpinBox = %WalkTargetYSpin
@onready var walk_speed_spin: SpinBox = %WalkSpeedSpin
@onready var voice_edit: LineEdit = %VoiceEdit
@onready var browse_voice_btn: Button = %BrowseVoiceBtn
@onready var voice_vol_spin: SpinBox = %VoiceVolSpin

@onready var audio_sec_lbl: Label = %AudioSecLbl
@onready var track_music_action: OptionButton = %TrackMusicAction
@onready var track_music_edit: LineEdit = %TrackMusicEdit
@onready var browse_music_btn: Button = %BrowseMusicBtn
@onready var track_music_vol: SpinBox = %TrackMusicVol
@onready var track_ambient_action: OptionButton = %TrackAmbientAction
@onready var track_ambient_edit: LineEdit = %TrackAmbientEdit
@onready var browse_ambient_btn: Button = %BrowseAmbientBtn
@onready var track_ambient_vol: SpinBox = %TrackAmbientVol
@onready var track_nature_action: OptionButton = %TrackNatureAction
@onready var track_nature_edit: LineEdit = %TrackNatureEdit
@onready var browse_nature_btn: Button = %BrowseNatureBtn
@onready var track_nature_vol: SpinBox = %TrackNatureVol

@onready var image_dialog: FileDialog = %ImageFileDialog
@onready var audio_dialog: FileDialog = %AudioFileDialog

var mode: String = "prolog" # "prolog", "epilog", "cutscene"
var chapter_id: String = "chap_01"
var active_cutscene_id: String = ""

var _selected_main_idx: int = -1
var _selected_sub_idx: int = -1 # -1 = Hauptschritt selbst markiert, >= 0 = konkreter Unterschritt markiert
var _row_meta: Array[Dictionary] = [] # [{kind: "main"|"sub", main_idx, sub_idx}]
var _syncing: bool = false
var _audio_browse_target: String = "music" # "music", "ambient", "nature", "voice"
var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []

# Kompakte ObjektNPC-Baukasten-Steuerelemente (v2.0.6–v2.1.3) für Haupt- & Unterschritte
var _onpc_lib_opt: OptionButton
var _onpc_list: ItemList
var _onpc_name_edit: LineEdit
var _onpc_group_edit: LineEdit
var _onpc_layer_opt: OptionButton
var _onpc_frames_lbl: Label
var _onpc_interval_spin: SpinBox
var _onpc_behavior_opt: OptionButton
var _onpc_path_profile_opt: OptionButton
var _onpc_sx_spin: SpinBox
var _onpc_sy_spin: SpinBox
var _onpc_tx_spin: SpinBox
var _onpc_ty_spin: SpinBox
var _onpc_speed_spin: SpinBox
var _onpc_after_opt: OptionButton
var _onpc_delay_spin: SpinBox
var _onpc_persist_check: CheckBox
var _onpc_text_color_btn: ColorPickerButton
var _onpc_start_preset_opt: OptionButton
var _onpc_img_dialog: FileDialog
var _selected_onpc_idx: int = -1
var _selected_onpc_id: String = ""
var _onpc_row_refs: Array[Dictionary] = [] # [{owner: Dictionary, index: int, entry: Dictionary}]

# v2.1.3: Steuerung bestehender/dauerhafter ObjektNPCs pro Unterschritt (weiterlaufen / ausblenden / neu starten)
var _onpc_ctrl_box: VBoxContainer
var _onpc_ctrl_list: ItemList
var _onpc_ctrl_edit_box: VBoxContainer
var _onpc_ctrl_target_opt: OptionButton
var _onpc_ctrl_action_opt: OptionButton
var _onpc_ctrl_delay_spin: SpinBox
var _selected_onpc_ctrl_idx: int = -1

# v2.1.3: Bis zu 5 freie Szenen-/Ereignis-/Off-Stimmen-Textfelder pro Unterschritt
var _ftxt_box: VBoxContainer
var _ftxt_list: ItemList
var _ftxt_add_btn: Button
var _ftxt_edit_box: VBoxContainer
var _ftxt_text_edit: TextEdit
var _ftxt_font_opt: OptionButton
var _ftxt_size_spin: SpinBox
var _ftxt_color_btn: ColorPickerButton
var _ftxt_out_color_btn: ColorPickerButton
var _ftxt_out_size_spin: SpinBox
var _ftxt_show_bg_check: CheckBox
var _ftxt_bg_color_btn: ColorPickerButton
var _ftxt_bg_alpha_spin: SpinBox
var _ftxt_x_spin: SpinBox
var _ftxt_y_spin: SpinBox
var _ftxt_w_spin: SpinBox
var _ftxt_delay_spin: SpinBox
var _ftxt_dur_spin: SpinBox
var _selected_ftxt_idx: int = -1

# Gegenseitig exklusiver Fokus (v2.0.9–v2.1.0): "" (kein Fokus), "char" (Spielfigur/NPC), "onpc" (ObjektNPC)
var _focus_kind: String = ""
var _selected_char_id: String = ""
var _char_dlg_point_key: String = "start"
var _char_dlg_line_idx: int = -1
var _onpc_dlg_point_key: String = "start"
var _onpc_dlg_line_idx: int = -1
var _char_pdlg_ui: Dictionary = {}
var _onpc_pdlg_ui: Dictionary = {}

# Kompakte Direkt-Steuerung für die aktuell markierte Spielfigur / NPC (sichtbar in Haupt- & Unterschritt!)
var _sel_char_box: VBoxContainer
var _sel_char_hdr_lbl: Label
var _sel_char_sx_spin: SpinBox
var _sel_char_sy_spin: SpinBox
var _sel_char_start_preset_opt: OptionButton
var _sel_char_delay_spin: SpinBox
var _sel_char_facing_opt: OptionButton
var _sel_char_action_opt: OptionButton
var _sel_char_walk_box: VBoxContainer
var _sel_char_tx_spin: SpinBox
var _sel_char_ty_spin: SpinBox
var _sel_char_profile_opt: OptionButton
var _sel_char_speed_spin: SpinBox
var _sel_char_after_opt: OptionButton

# Erweiterte Figuren-Ziel- & Weg-Profile (v2.0.8–v2.1.0) im Unterschritt-Bereich
var _actor_after_reach_opt: OptionButton
var _actor_path_profile_opt: OptionButton

# Sicherheitsabfragen („Sind Sie sicher?“) + Weg-Profil-Speicherdialog (v2.0.8–v2.0.9)
var _confirm_remove_char_dlg: ConfirmationDialog
var _confirm_remove_onpc_dlg: ConfirmationDialog
var _save_profile_dlg: ConfirmationDialog
var _save_profile_name_edit: LineEdit
var _save_profile_target_kind: String = "onpc" # "onpc" oder "char"
var _pending_remove_char_id: String = ""
var _pending_remove_onpc_id: String = ""


func _ready() -> void:
	AppTheme.style_primary_button(test_this_seq_btn)
	AppTheme.style_primary_button(test_from_selected_btn)
	test_from_selected_btn.text = "▶ Nur gewählten Abschnitt testen"
	if walk_target_x_spin != null:
		walk_target_x_spin.min_value = ObjectNpcDocument.OFFSCREEN_MIN_X
		walk_target_x_spin.max_value = ObjectNpcDocument.OFFSCREEN_MAX_X
	if walk_target_y_spin != null:
		walk_target_y_spin.min_value = ObjectNpcDocument.OFFSCREEN_MIN_Y
		walk_target_y_spin.max_value = ObjectNpcDocument.OFFSCREEN_MAX_Y
	_build_v209_selected_char_panel()
	_build_v208_actor_walk_controls()
	_build_v213_free_scene_texts_section()
	_build_story_object_npc_section()
	_build_v208_dialogs()
	_populate_static_options()
	_connect_signals()
	refresh_from_project()


func _connect_signals() -> void:
	undo_btn.pressed.connect(undo_edit)
	redo_btn.pressed.connect(redo_edit)
	test_this_seq_btn.pressed.connect(_on_test_full_sequence)
	test_from_selected_btn.pressed.connect(_on_test_from_selected)

	seq_select_option.item_selected.connect(func(idx: int) -> void:
		if _syncing or idx < 0:
			return
		active_cutscene_id = str(seq_select_option.get_item_metadata(idx))
		_selected_main_idx = 0
		_selected_sub_idx = 0
		_clear_stage_focus()
		_refresh_step_list()
	)
	add_seq_btn.pressed.connect(_on_add_named_cutscene)
	del_seq_btn.pressed.connect(_on_delete_named_cutscene)

	add_main_step_btn.pressed.connect(_on_add_main_step)
	main_up_btn.pressed.connect(func() -> void: _move_main_step(-1))
	main_down_btn.pressed.connect(func() -> void: _move_main_step(1))
	del_main_btn.pressed.connect(_on_delete_main_step)

	add_sub_step_btn.pressed.connect(_on_add_substep)
	sub_up_btn.pressed.connect(func() -> void: _move_substep(-1))
	sub_down_btn.pressed.connect(func() -> void: _move_substep(1))
	del_sub_btn.pressed.connect(_on_delete_substep)

	step_list.item_selected.connect(_on_step_row_selected)

	tool_drag_btn.pressed.connect(func() -> void: _set_preview_tool(StoryStagePreview.PreviewTool.DRAG_ELEMENTS))
	tool_place_char_btn.pressed.connect(func() -> void: _set_preview_tool(StoryStagePreview.PreviewTool.CLICK_CHAR_START))
	tool_walk_target_btn.pressed.connect(func() -> void: _set_preview_tool(StoryStagePreview.PreviewTool.CLICK_WALK_TARGET))

	stage_preview.edit_started.connect(_push_undo)
	stage_preview.empty_stage_clicked.connect(_on_preview_empty_stage_clicked)
	stage_preview.text_pos_changed.connect(_on_preview_text_pos_dragged)
	stage_preview.free_text_selected.connect(_on_preview_free_text_selected)
	stage_preview.free_text_pos_changed.connect(_on_preview_free_text_pos_dragged)
	stage_preview.point_dialog_pos_changed.connect(_on_preview_point_dialog_dragged)
	stage_preview.character_selected.connect(_on_preview_character_selected)
	stage_preview.character_point_selected.connect(_on_preview_character_point_selected)
	stage_preview.scene_char_pos_changed.connect(_on_preview_scene_char_dragged)
	stage_preview.place_char_clicked.connect(_on_preview_place_char_clicked)
	stage_preview.walk_target_clicked.connect(_on_preview_walk_target_clicked)
	stage_preview.actor_target_moved.connect(_on_preview_actor_target_moved)
	stage_preview.actor_waypoint_moved_for.connect(_on_preview_actor_waypoint_moved_for)
	stage_preview.actor_waypoint_added_for.connect(_on_preview_actor_waypoint_added_for)
	stage_preview.actor_waypoint_removed_for.connect(_on_preview_actor_waypoint_removed_for)
	stage_preview.object_npc_selected.connect(_on_preview_object_npc_selected)
	stage_preview.object_npc_point_selected.connect(_on_preview_object_npc_point_selected)
	stage_preview.object_npc_start_moved.connect(_on_preview_object_npc_start_moved)
	stage_preview.object_npc_target_moved.connect(_on_preview_object_npc_target_moved)
	stage_preview.object_npc_waypoint_moved.connect(_on_preview_object_npc_waypoint_moved)
	stage_preview.object_npc_waypoint_added.connect(_on_preview_object_npc_waypoint_added)
	stage_preview.object_npc_waypoint_removed.connect(_on_preview_object_npc_waypoint_removed)

	# v2.1.3 (*X3): Gemeinsame manuelle Fenster-Profile (Standard v2.1.1 + Profil 1–3) in der Kopfzeile!
	if undo_btn != null and undo_btn.get_parent() != null:
		window_profile_option = OptionButton.new()
		window_profile_option.tooltip_text = "Fenster-Profil wählen (Standard v2.1.1 oder manuell gespeicherte Profile 1–3 – gilt gemeinsam für Prolog, Epilog & Zwischensequenzen)"
		window_profile_option.item_selected.connect(func(idx: int) -> void:
			if _syncing or idx < 0:
				return
			var pid := str(window_profile_option.get_item_metadata(idx))
			window_profile_selected.emit(pid)
		)
		save_window_profile_btn = Button.new()
		save_window_profile_btn.text = "📌 Pos. fixieren"
		save_window_profile_btn.tooltip_text = "Aktuelle Fenster-Position & Größe im gewählten Profil (Profil 1–3) dauerhaft speichern (gilt gemeinsam für Prolog, Epilog & Zwischensequenzen!)"
		save_window_profile_btn.pressed.connect(func() -> void:
			var cur_pid := str(window_profile_option.get_item_metadata(window_profile_option.selected)) if window_profile_option.selected >= 0 else "profile_1"
			if cur_pid == "standard":
				cur_pid = "profile_1"
			window_profile_save_requested.emit(cur_pid)
		)
		var bar := undo_btn.get_parent()
		var insert_at := undo_btn.get_index()
		bar.add_child(window_profile_option)
		bar.move_child(window_profile_option, insert_at)
		bar.add_child(save_window_profile_btn)
		bar.move_child(save_window_profile_btn, insert_at + 1)
		refresh_window_profile_dropdown()

	browse_img_btn.pressed.connect(func() -> void: image_dialog.popup_centered(Vector2i(780, 520)))
	image_dialog.file_selected.connect(_on_image_selected)
	audio_dialog.file_selected.connect(_on_audio_selected)

	browse_voice_btn.pressed.connect(func() -> void: _open_audio_picker("voice"))
	browse_music_btn.pressed.connect(func() -> void: _open_audio_picker("music"))
	browse_ambient_btn.pressed.connect(func() -> void: _open_audio_picker("ambient"))
	browse_nature_btn.pressed.connect(func() -> void: _open_audio_picker("nature"))

	add_scene_char_btn.pressed.connect(_on_add_scene_character)
	scene_char_list.item_selected.connect(_on_scene_char_list_selected)
	remove_scene_char_btn.pressed.connect(_on_request_remove_scene_character)

	# Hauptschritt-Felder
	main_title_edit.text_changed.connect(func(_t: String) -> void: _apply_changes())
	step_image_edit.text_changed.connect(func(_t: String) -> void: _apply_changes())
	black_fade_check.toggled.connect(func(_v: bool) -> void: _apply_changes())
	step_change_room_option.item_selected.connect(func(_i: int) -> void: _apply_changes())

	# Unterschritt-Felder
	speaker_option.item_selected.connect(func(_i: int) -> void: _apply_changes())
	step_text_edit.text_changed.connect(_apply_changes)
	show_bar_check.toggled.connect(func(_v: bool) -> void: _apply_changes())
	step_font_option.item_selected.connect(func(_i: int) -> void: _apply_changes())
	step_font_option.tooltip_text = "Mit Maus drüberfahren oder Pfeiltasten Hoch/Runter zeigt die Schrift sofort live im Textfeld & in der 1024×768-Vorschau!"
	FontLivePreviewHelper.bind(
		step_font_option,
		func(fid: String, _idx: int) -> void:
			var b := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
			FontLivePreviewHelper.apply_font_to_control(step_text_edit, fid, b, FontManager.DEFAULT_DIALOG_FONT_ID)
			stage_preview.set_preview_font_override(fid),
		func() -> void:
			var b := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
			var cur_fid := str(step_font_option.get_item_metadata(step_font_option.selected)) if step_font_option.selected >= 0 else ""
			FontLivePreviewHelper.apply_font_to_control(step_text_edit, cur_fid, b, FontManager.DEFAULT_DIALOG_FONT_ID)
			stage_preview.set_preview_font_override("")
	)
	step_font_size_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	step_text_color_btn.color_changed.connect(func(_c: Color) -> void: _apply_changes())
	step_outline_color_btn.color_changed.connect(func(_c: Color) -> void: _apply_changes())
	step_outline_size_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	text_x_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	text_y_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	advance_mode_option.item_selected.connect(func(_i: int) -> void: _apply_changes())
	duration_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())

	actor_char_option.item_selected.connect(_on_actor_char_option_selected)
	actor_action_option.item_selected.connect(func(_i: int) -> void:
		_update_actor_action_visibility()
		_apply_changes()
	)
	actor_facing_option.item_selected.connect(func(_i: int) -> void: _apply_changes())
	walk_target_x_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	walk_target_y_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	walk_speed_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())
	voice_edit.text_changed.connect(func(_t: String) -> void: _apply_changes())
	voice_vol_spin.value_changed.connect(func(_v: float) -> void: _apply_changes())

	# 3 unabhängige Audio-Spuren
	for opt in [track_music_action, track_ambient_action, track_nature_action]:
		opt.item_selected.connect(func(_i: int) -> void: _apply_changes())
	for ed in [track_music_edit, track_ambient_edit, track_nature_edit]:
		ed.text_changed.connect(func(_t: String) -> void: _apply_changes())
	for sp in [track_music_vol, track_ambient_vol, track_nature_vol]:
		sp.value_changed.connect(func(_v: float) -> void: _apply_changes())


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
	_selected_main_idx = 0
	_selected_sub_idx = 0
	refresh_from_project()


func _populate_static_options() -> void:
	advance_mode_option.clear()
	advance_mode_option.add_item("Weiter per Klick")
	advance_mode_option.set_item_metadata(0, "click")
	advance_mode_option.add_item("Automatisch nach Zeit")
	advance_mode_option.set_item_metadata(1, "timer")
	advance_mode_option.add_item("Per Klick ODER Zeit")
	advance_mode_option.set_item_metadata(2, "both")

	for fopt in [scene_char_facing_option, actor_facing_option]:
		fopt.clear()
		for f in [["front", "Vorne"], ["back", "Hinten"], ["left", "Links"], ["right", "Rechts"]]:
			fopt.add_item(str(f[1]))
			fopt.set_item_metadata(fopt.item_count - 1, str(f[0]))

	actor_action_option.clear()
	for a in StorySequenceDocument.ACTOR_ACTIONS:
		actor_action_option.add_item(str(a["label"]))
		actor_action_option.set_item_metadata(actor_action_option.item_count - 1, str(a["id"]))

	for topt in [track_music_action, track_ambient_action, track_nature_action]:
		topt.clear()
		for act in StorySequenceDocument.AUDIO_ACTIONS:
			topt.add_item(str(act["label"]))
			topt.set_item_metadata(topt.item_count - 1, str(act["id"]))


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	var bundle := ProjectManager.current_bundle
	cutscene_picker_row.visible = (mode == "cutscene")
	room_change_row.visible = (mode == "cutscene")
	if mode == "prolog":
		title_label.text = "Prolog bearbeiten"
		test_this_seq_btn.text = "▶ Ganzen Prolog testen"
	elif mode == "epilog":
		title_label.text = "Epilog bearbeiten"
		test_this_seq_btn.text = "▶ Ganzen Epilog testen"
	else:
		title_label.text = "Zwischensequenzen (<projekt>/cutscenes/<name>.json)"
		test_this_seq_btn.text = "▶ Ganze Zwischensequenz testen"

	_syncing = true
	step_font_option.clear()
	for fe in FontManager.get_all_fonts(bundle):
		var idx := step_font_option.item_count
		var cat_lbl := FontManager.get_category_label(str(fe.get("category", "")))
		step_font_option.add_item("[%s] %s" % [cat_lbl, str(fe["name"])] if not cat_lbl.is_empty() else str(fe["name"]))
		step_font_option.set_item_metadata(idx, str(fe["id"]))
	_refresh_pdlg_font_dropdowns(bundle)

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

	speaker_option.clear()
	speaker_option.add_item("Erzähler (kein Sprecher)")
	speaker_option.set_item_metadata(0, "")
	scene_char_picker.clear()
	actor_char_option.clear()
	actor_char_option.add_item("(Keine Figur)")
	actor_char_option.set_item_metadata(0, "")

	for ch in CharacterDocument.get_characters(bundle):
		var cname := str(ch.get("name", ch["id"]))
		var cid := str(ch["id"])
		speaker_option.add_item(cname)
		speaker_option.set_item_metadata(speaker_option.item_count - 1, cid)
		scene_char_picker.add_item(cname)
		scene_char_picker.set_item_metadata(scene_char_picker.item_count - 1, cid)
		actor_char_option.add_item(cname)
		actor_char_option.set_item_metadata(actor_char_option.item_count - 1, cid)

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

	stage_preview.invalidate_textures()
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


func _set_preview_tool(tool_id: int) -> void:
	tool_drag_btn.set_pressed_no_signal(tool_id == StoryStagePreview.PreviewTool.DRAG_ELEMENTS)
	tool_place_char_btn.set_pressed_no_signal(tool_id == StoryStagePreview.PreviewTool.CLICK_CHAR_START)
	tool_walk_target_btn.set_pressed_no_signal(tool_id == StoryStagePreview.PreviewTool.CLICK_WALK_TARGET)
	stage_preview.preview_tool = tool_id
	if tool_id == StoryStagePreview.PreviewTool.CLICK_CHAR_START:
		info_label.text = "Klicke jetzt auf die 1024×768-Kulisse, um den Startpunkt der gewählten Figur (ohne Walkmap) zu setzen."
	elif tool_id == StoryStagePreview.PreviewTool.CLICK_WALK_TARGET:
		info_label.text = "Klicke jetzt auf die 1024×768-Kulisse, um den Geh-Zielpunkt (X/Y) für diesen Unterschritt festzulegen."
	else:
		info_label.text = "Tipp: Ziehe Texte, Figuren, ObjektNPCs, Zielpunkte oder Wegpunkte direkt mit der Maus (Doppelklick auf Linie = Wegpunkt, Pfeiltasten = Feinjustierung)."


func _refresh_step_list() -> void:
	var seq := _get_active_sequence()
	var main_steps := StorySequenceDocument.ensure_v205_structure(seq)
	_syncing = true
	step_list.clear()
	_row_meta.clear()

	var select_row := -1
	for mi in range(main_steps.size()):
		var ms: Dictionary = main_steps[mi]
		var img_name := str(ms.get("image", "")).get_file()
		var fade_tag := " [Black.bmp]" if bool(ms.get("fade_with_black_bmp", false)) else ""
		var m_lbl := "🎬 %d. %s%s%s" % [
			mi + 1,
			str(ms.get("title", "Szene %d" % (mi + 1))),
			(" (%s)" % img_name) if not img_name.is_empty() else "",
			fade_tag,
		]
		var m_row := step_list.item_count
		step_list.add_item(m_lbl)
		_row_meta.append({"kind": "main", "main_idx": mi, "sub_idx": -1})
		if mi == _selected_main_idx and _selected_sub_idx == -1:
			select_row = m_row

		var subs: Array = ms.get("substeps", [])
		for si in range(subs.size()):
			var sub: Dictionary = subs[si]
			var preview := str(sub.get("text", "")).replace("\n", " ").strip_edges()
			if preview.length() > 24:
				preview = preview.substr(0, 24) + "…"
			var act := str(sub.get("actor_action", "none"))
			var act_tag := ""
			if act == "stand_look":
				act_tag = "[Blick] "
			elif act == "walk_to":
				act_tag = "[Gehen] "
			var s_row := step_list.item_count
			step_list.add_item("   ↳ %d.%d %s%s" % [mi + 1, si + 1, act_tag, preview if not preview.is_empty() else "(Aktion / Ton)"])
			_row_meta.append({"kind": "sub", "main_idx": mi, "sub_idx": si})
			if mi == _selected_main_idx and si == _selected_sub_idx:
				select_row = s_row

	if main_steps.is_empty():
		_selected_main_idx = -1
		_selected_sub_idx = -1
	else:
		if select_row < 0:
			_selected_main_idx = clampi(_selected_main_idx, 0, main_steps.size() - 1)
			var subs0: Array = main_steps[_selected_main_idx].get("substeps", [])
			_selected_sub_idx = 0 if not subs0.is_empty() else -1
			for ri in range(_row_meta.size()):
				if int(_row_meta[ri]["main_idx"]) == _selected_main_idx and int(_row_meta[ri]["sub_idx"]) == _selected_sub_idx:
					select_row = ri
					break
		if select_row >= 0 and select_row < step_list.item_count:
			step_list.select(select_row)
	_syncing = false
	_refresh_detail_and_preview()


func _on_step_row_selected(row_idx: int) -> void:
	if _syncing or row_idx < 0 or row_idx >= _row_meta.size():
		return
	_selected_main_idx = int(_row_meta[row_idx]["main_idx"])
	_selected_sub_idx = int(_row_meta[row_idx]["sub_idx"])
	_refresh_detail_and_preview()


func _get_selected_main_step() -> Dictionary:
	var seq := _get_active_sequence()
	var main_steps := StorySequenceDocument.ensure_v205_structure(seq)
	if _selected_main_idx < 0 or _selected_main_idx >= main_steps.size():
		return {}
	return main_steps[_selected_main_idx]


func _get_selected_substep() -> Dictionary:
	var ms := _get_selected_main_step()
	if ms.is_empty():
		return {}
	var subs: Array = ms.get("substeps", [])
	if _selected_sub_idx < 0 or _selected_sub_idx >= subs.size():
		return {}
	return subs[_selected_sub_idx]


func _get_motion_substep(create_if_missing: bool = false) -> Dictionary:
	## Liefert den gewählten Unterschritt – oder bei markiertem Hauptschritt automatisch den 1. Unterschritt,
	## damit Figuren-Strichlinien & Zielpunkte immer sofort sichtbar und bearbeitbar sind!
	var sub := _get_selected_substep()
	if not sub.is_empty():
		return sub
	var ms := _get_selected_main_step()
	if ms.is_empty():
		return {}
	var subs: Array = ms.get("substeps", [])
	if subs.is_empty() and create_if_missing:
		var created := StorySequenceDocument.create_default_substep("")
		created["show_text_bar"] = false
		subs.append(created)
		ms["substeps"] = subs
	return subs[0] if not subs.is_empty() else {}


func _find_scene_char_entry(ms: Dictionary, char_id: String) -> Dictionary:
	if ms.is_empty() or char_id.is_empty():
		return {}
	for sc in ms.get("scene_characters", []):
		if typeof(sc) == TYPE_DICTIONARY and str(sc.get("character_id", "")) == char_id:
			return sc
	return {}


func _is_later_substep() -> bool:
	## True ab Unterschritt x.2 (sub_idx >= 1): Änderungen an Figuren-Position/Hinzufügen/Entfernen
	## gelten dann exklusiv ab DIESEM Unterschritt und überschreiben niemals Unterschritt x.1!
	return _selected_sub_idx >= 1 and not _get_selected_substep().is_empty()


func _get_resolved_characters_here() -> Array[Dictionary]:
	var seq := _get_active_sequence()
	if seq.is_empty() or _selected_main_idx < 0:
		return []
	return StorySequenceDocument.resolve_characters_for_substep(seq, _selected_main_idx, _selected_sub_idx)


func _find_resolved_char_entry(char_id: String) -> Dictionary:
	if char_id.is_empty():
		return {}
	for sc in _get_resolved_characters_here():
		if str(sc.get("character_id", "")) == char_id:
			return sc
	return {}


func _refresh_detail_and_preview() -> void:
	var seq := _get_active_sequence()
	var ms := _get_selected_main_step()
	var has_main := not ms.is_empty()
	detail_vbox.visible = has_main
	test_from_selected_btn.disabled = not has_main
	if not has_main:
		stage_preview.set_preview_state("", [], {}, {}, false)
		return

	var sub := _get_selected_substep()
	var has_sub := not sub.is_empty()
	var motion_sub := _get_motion_substep(false)
	sub_sec_box.visible = has_sub

	var resolved_chars := _get_resolved_characters_here()

	# Sicherstellen, dass eine markierte Figur auch in DIESEM Abschnitt sichtbar ist
	if _focus_kind == "char" and _find_resolved_char_entry(_selected_char_id).is_empty():
		_focus_kind = ""
		_selected_char_id = ""

	_syncing = true
	_rebuild_all_path_profile_dropdowns()
	_refresh_object_npc_library_dropdown()
	main_title_edit.text = str(ms.get("title", ""))
	step_image_edit.text = str(ms.get("image", ""))
	black_fade_check.button_pressed = bool(ms.get("fade_with_black_bmp", false))
	_select_option_by_meta(step_change_room_option, str(ms.get("change_room_id", "")))

	scene_char_list.clear()
	var char_sel_row := -1
	var motion_map := StorySequenceDocument.get_substep_actor_motions(motion_sub) if not motion_sub.is_empty() else {}
	for sc in resolved_chars:
		var cid_row := str(sc.get("character_id", ""))
		var sp: Array = sc.get("start_pos", [512, 580])
		var sx := int(sp[0]) if sp.size() >= 2 else 512
		var sy := int(sp[1]) if sp.size() >= 2 else 580
		var m_tag := ""
		if motion_map.has(cid_row):
			var ma := str(motion_map[cid_row].get("action", "none"))
			if ma == "walk_to":
				m_tag = " · Gehen"
			elif ma == "stand_look":
				m_tag = " · Blick"
			var pmap_c: Dictionary = motion_map[cid_row].get("point_dialogs", {})
			if not pmap_c.is_empty():
				m_tag += " 💬"
		var idx_row := scene_char_list.item_count
		scene_char_list.add_item("%s (%d, %d · %s%s)" % [str(sc.get("name", "Figur")), sx, sy, str(sc.get("start_facing", "front")), m_tag])
		scene_char_list.set_item_metadata(idx_row, cid_row)
		if _focus_kind == "char" and cid_row == _selected_char_id:
			char_sel_row = idx_row
	if char_sel_row >= 0:
		scene_char_list.select(char_sel_row)
	else:
		scene_char_list.deselect_all()

	_sync_selected_char_panel(ms, motion_sub)

	if has_sub:
		_select_option_by_meta(speaker_option, str(sub.get("speaker_character_id", "")))
		step_text_edit.text = str(sub.get("text", ""))
		show_bar_check.button_pressed = bool(sub.get("show_text_bar", true))
		var cur_sub_fid := str(sub.get("font_id", FontManager.DEFAULT_DIALOG_FONT_ID))
		_select_option_by_meta(step_font_option, cur_sub_fid)
		FontLivePreviewHelper.apply_font_to_control(step_text_edit, cur_sub_fid, ProjectManager.current_bundle, FontManager.DEFAULT_DIALOG_FONT_ID)
		stage_preview.set_preview_font_override("")
		step_font_size_spin.value = int(sub.get("font_size", 22))
		step_text_color_btn.color = Color.html(str(sub.get("text_color", "#FFFFFF")))
		step_outline_color_btn.color = Color.html(str(sub.get("outline_color", "#000000")))
		step_outline_size_spin.value = int(sub.get("outline_size", 3))
		var tpa: Array = sub.get("text_pos", [512.0, 645.0])
		text_x_spin.value = float(tpa[0]) if tpa.size() >= 2 else 512.0
		text_y_spin.value = float(tpa[1]) if tpa.size() >= 2 else 645.0
		_select_option_by_meta(advance_mode_option, str(sub.get("advance_mode", "click")))
		duration_spin.value = float(sub.get("duration_sec", 4.0))

		# Im Abschnitt „3. Figuren-Aktion“ immer das eigene Profil der gewählten Figur anzeigen!
		var ui_actor_id := _selected_char_id if (_focus_kind == "char" and not _selected_char_id.is_empty()) else str(sub.get("actor_character_id", ""))
		if ui_actor_id.is_empty() and not motion_map.is_empty():
			ui_actor_id = str(motion_map.keys()[0])
		_select_option_by_meta(actor_char_option, ui_actor_id)
		var start_for_ui := _get_char_start_pos(ui_actor_id)
		var md := StorySequenceDocument.get_actor_motion(sub, ui_actor_id, start_for_ui) if not ui_actor_id.is_empty() else {
			"action": "none", "facing": "front", "target_pos": [640.0, 580.0], "walk_speed": 180.0, "after_reach": "stay", "path_profile": "straight", "waypoints": [], "point_dialogs": {}, "start_delay_sec": 0.0
		}
		_select_option_by_meta(actor_action_option, str(md.get("action", "none")))
		_select_option_by_meta(actor_facing_option, str(md.get("facing", "front")))
		var wpa: Array = md.get("target_pos", [640.0, 580.0])
		walk_target_x_spin.value = float(wpa[0]) if wpa.size() >= 2 else 640.0
		walk_target_y_spin.value = float(wpa[1]) if wpa.size() >= 2 else 580.0
		walk_speed_spin.value = float(md.get("walk_speed", 180.0))
		if _actor_after_reach_opt != null:
			_select_option_by_meta(_actor_after_reach_opt, str(md.get("after_reach", "stay")))
		if _actor_path_profile_opt != null:
			_select_option_by_meta(_actor_path_profile_opt, str(md.get("path_profile", "straight")))
		voice_edit.text = str(sub.get("voice_file", ""))
		voice_vol_spin.value = int(sub.get("voice_volume_pct", 100))
		_update_actor_action_visibility()

	# 3 Hintergrund-Audiospuren (gelten für gewählten Unterschritt, oder Hauptschritt wenn Hauptschritt markiert)
	var audio_owner: Dictionary = sub if has_sub else ms
	audio_sec_lbl.text = "4. Hintergrund-Audio (%s)" % (
		"Unterschritt %d.%d" % [_selected_main_idx + 1, _selected_sub_idx + 1] if has_sub else "Hauptschritt %d" % (_selected_main_idx + 1)
	)
	var tracks := StorySequenceDocument.ensure_audio_tracks(audio_owner)
	_sync_track_controls(tracks["music"], track_music_action, track_music_edit, track_music_vol)
	_sync_track_controls(tracks["ambient"], track_ambient_action, track_ambient_edit, track_ambient_vol)
	_sync_track_controls(tracks["nature"], track_nature_action, track_nature_edit, track_nature_vol)
	_syncing = false

	# Live-1024×768-Vorschau mit exakt aufgelösten Figuren-Positionen & Live-Blickrichtung dieses Abschnitts!
	var sim_chars: Dictionary = {}
	for sc_r in resolved_chars:
		var rcid := str(sc_r.get("character_id", ""))
		var rsp: Array = sc_r.get("start_pos", [512.0, 580.0])
		var rfac := _get_live_preview_facing_for_char(rcid, str(sc_r.get("start_facing", "front")), motion_map)
		sim_chars[rcid] = {
			"character_id": rcid,
			"name": str(sc_r.get("name", "Figur")),
			"pos": Vector2(float(rsp[0]), float(rsp[1])) if rsp.size() >= 2 else Vector2(512.0, 580.0),
			"facing": rfac,
		}

	var preview_onpcs: Array = []
	for ref in _collect_visible_story_onpc_refs():
		preview_onpcs.append(ref["entry"])
	_refresh_story_object_npc_ui()
	_refresh_free_scene_texts_ui(sub if has_sub else {})
	_refresh_onpc_controls_ui(sub if has_sub else {})

	stage_preview.set_selected_point_key(_char_dlg_point_key if _focus_kind == "char" else (_onpc_dlg_point_key if _focus_kind == "onpc" else "start"))
	stage_preview.set_selected_free_text_idx(_selected_ftxt_idx if has_sub else -1)
	stage_preview.set_preview_state(
		str(ms.get("image", "")),
		resolved_chars,
		sim_chars,
		sub if has_sub else {},
		bool(ms.get("fade_with_black_bmp", false)),
		preview_onpcs,
		_selected_onpc_id if _focus_kind == "onpc" else "",
		_selected_char_id if _focus_kind == "char" else "",
		motion_map
	)
	_sync_stage_point_dialog_preview()
	_sync_stage_live_character_facing()


func _sync_track_controls(td: Dictionary, act_opt: OptionButton, ed: LineEdit, vol_spin: SpinBox) -> void:
	_select_option_by_meta(act_opt, str(td.get("action", "keep")))
	ed.text = str(td.get("file", ""))
	vol_spin.value = int(td.get("volume_pct", 50))


func _read_track_controls(td: Dictionary, act_opt: OptionButton, ed: LineEdit, vol_spin: SpinBox) -> void:
	if act_opt.selected >= 0:
		td["action"] = str(act_opt.get_item_metadata(act_opt.selected))
	td["file"] = ed.text.strip_edges()
	td["loop"] = (str(td["action"]) == "start_loop")
	td["volume_pct"] = int(vol_spin.value)


func _update_actor_action_visibility() -> void:
	var act := str(actor_action_option.get_item_metadata(actor_action_option.selected)) if actor_action_option.selected >= 0 else "none"
	actor_look_row.visible = (act == "stand_look")
	actor_walk_box.visible = (act == "walk_to")


func _select_option_by_meta(opt: OptionButton, target_meta: String) -> void:
	if opt.item_count == 0:
		return
	opt.select(0)
	for i in range(opt.item_count):
		if str(opt.get_item_metadata(i)) == target_meta:
			opt.select(i)
			return


func _apply_changes() -> void:
	if _syncing:
		return
	var seq := _get_active_sequence()
	var ms := _get_selected_main_step()
	if ms.is_empty():
		return
	ms["title"] = main_title_edit.text.strip_edges() if not main_title_edit.text.strip_edges().is_empty() else "Szene %d" % (_selected_main_idx + 1)
	ms["image"] = step_image_edit.text.strip_edges()
	ms["fade_with_black_bmp"] = black_fade_check.button_pressed
	if step_change_room_option.selected >= 0:
		ms["change_room_id"] = str(step_change_room_option.get_item_metadata(step_change_room_option.selected))

	var sub := _get_selected_substep()
	if not sub.is_empty():
		if speaker_option.selected >= 0:
			sub["speaker_character_id"] = str(speaker_option.get_item_metadata(speaker_option.selected))
		sub["text"] = step_text_edit.text
		sub["show_text_bar"] = show_bar_check.button_pressed
		if step_font_option.selected >= 0:
			var picked_fid := str(step_font_option.get_item_metadata(step_font_option.selected))
			sub["font_id"] = picked_fid
			FontLivePreviewHelper.apply_font_to_control(step_text_edit, picked_fid, ProjectManager.current_bundle, FontManager.DEFAULT_DIALOG_FONT_ID)
			stage_preview.set_preview_font_override("")
		sub["font_size"] = int(step_font_size_spin.value)
		sub["text_color"] = "#" + step_text_color_btn.color.to_html(false).to_upper()
		sub["outline_color"] = "#" + step_outline_color_btn.color.to_html(false).to_upper()
		sub["outline_size"] = int(step_outline_size_spin.value)
		sub["text_pos"] = [roundf(text_x_spin.value), roundf(text_y_spin.value)]
		if advance_mode_option.selected >= 0:
			sub["advance_mode"] = str(advance_mode_option.get_item_metadata(advance_mode_option.selected))
		sub["duration_sec"] = float(duration_spin.value)
		var aid := str(actor_char_option.get_item_metadata(actor_char_option.selected)) if actor_char_option.selected >= 0 else ""
		if not aid.is_empty():
			var prev_m := StorySequenceDocument.get_actor_motion(sub, aid, _get_char_start_pos(aid))
			var act := str(actor_action_option.get_item_metadata(actor_action_option.selected)) if actor_action_option.selected >= 0 else "none"
			var fac := str(actor_facing_option.get_item_metadata(actor_facing_option.selected)) if actor_facing_option.selected >= 0 else "front"
			var new_t := Vector2(roundf(walk_target_x_spin.value), roundf(walk_target_y_spin.value))
			var prof := str(_actor_path_profile_opt.get_item_metadata(_actor_path_profile_opt.selected)) if (_actor_path_profile_opt != null and _actor_path_profile_opt.selected >= 0) else str(prev_m.get("path_profile", "straight"))
			var wps: Array = prev_m.get("waypoints", [])
			if prof != "straight" and prof != "custom":
				wps = ObjectNpcDocument.generate_profile_waypoints(_get_char_start_pos(aid), new_t, prof)
			elif prof == "straight":
				wps = []
			var ar := str(_actor_after_reach_opt.get_item_metadata(_actor_after_reach_opt.selected)) if (_actor_after_reach_opt != null and _actor_after_reach_opt.selected >= 0) else str(prev_m.get("after_reach", "stay"))
			StorySequenceDocument.set_actor_motion(sub, aid, {
				"action": act,
				"facing": fac,
				"target_pos": [new_t.x, new_t.y],
				"walk_speed": float(walk_speed_spin.value),
				"after_reach": ar,
				"path_profile": prof,
				"waypoints": wps,
				"point_dialogs": prev_m.get("point_dialogs", {}),
				"start_delay_sec": float(prev_m.get("start_delay_sec", 0.0)),
			})
		sub["voice_file"] = voice_edit.text.strip_edges()
		sub["voice_volume_pct"] = int(voice_vol_spin.value)

	var audio_owner: Dictionary = sub if not sub.is_empty() else ms
	var tracks := StorySequenceDocument.ensure_audio_tracks(audio_owner)
	_read_track_controls(tracks["music"], track_music_action, track_music_edit, track_music_vol)
	_read_track_controls(tracks["ambient"], track_ambient_action, track_ambient_edit, track_ambient_vol)
	_read_track_controls(tracks["nature"], track_nature_action, track_nature_edit, track_nature_vol)

	StorySequenceDocument.sync_legacy_steps_mirror(seq)
	ProjectManager.mark_dirty()
	_refresh_step_list_labels_only()
	_refresh_detail_and_preview()


func _refresh_step_list_labels_only() -> void:
	var seq := _get_active_sequence()
	var main_steps := StorySequenceDocument.ensure_v205_structure(seq)
	for ri in range(_row_meta.size()):
		if ri >= step_list.item_count:
			break
		var meta := _row_meta[ri]
		var mi := int(meta["main_idx"])
		if mi < 0 or mi >= main_steps.size():
			continue
		var ms: Dictionary = main_steps[mi]
		if str(meta["kind"]) == "main":
			var img_name := str(ms.get("image", "")).get_file()
			var fade_tag := " [Black.bmp]" if bool(ms.get("fade_with_black_bmp", false)) else ""
			step_list.set_item_text(ri, "🎬 %d. %s%s%s" % [
				mi + 1,
				str(ms.get("title", "Szene %d" % (mi + 1))),
				(" (%s)" % img_name) if not img_name.is_empty() else "",
				fade_tag,
			])
		else:
			var si := int(meta["sub_idx"])
			var subs: Array = ms.get("substeps", [])
			if si >= 0 and si < subs.size():
				var sub: Dictionary = subs[si]
				var preview := str(sub.get("text", "")).replace("\n", " ").strip_edges()
				if preview.length() > 24:
					preview = preview.substr(0, 24) + "…"
				var act := str(sub.get("actor_action", "none"))
				var act_tag := "[Blick] " if act == "stand_look" else ("[Gehen] " if act == "walk_to" else "")
				step_list.set_item_text(ri, "   ↳ %d.%d %s%s" % [mi + 1, si + 1, act_tag, preview if not preview.is_empty() else "(Aktion / Ton)"])


# ------------------------------------------------------------------------------
# Haupt- & Unterschritt-Buttons
# ------------------------------------------------------------------------------
func _on_add_main_step() -> void:
	var seq := _get_active_sequence()
	if seq.is_empty():
		return
	_push_undo()
	StorySequenceDocument.add_main_step(seq)
	var main_steps := StorySequenceDocument.ensure_v205_structure(seq)
	_selected_main_idx = main_steps.size() - 1
	_selected_sub_idx = 0
	ProjectManager.mark_dirty()
	_refresh_step_list()


func _move_main_step(delta: int) -> void:
	var seq := _get_active_sequence()
	if seq.is_empty() or _selected_main_idx < 0:
		return
	_push_undo()
	if StorySequenceDocument.move_main_step(seq, _selected_main_idx, delta):
		_selected_main_idx += delta
		ProjectManager.mark_dirty()
		_refresh_step_list()


func _on_delete_main_step() -> void:
	var seq := _get_active_sequence()
	if seq.is_empty() or _selected_main_idx < 0:
		return
	_push_undo()
	StorySequenceDocument.remove_main_step(seq, _selected_main_idx)
	_selected_sub_idx = 0
	ProjectManager.mark_dirty()
	_refresh_step_list()


func _on_add_substep() -> void:
	var seq := _get_active_sequence()
	if seq.is_empty():
		return
	var main_steps := StorySequenceDocument.ensure_v205_structure(seq)
	if main_steps.is_empty():
		_on_add_main_step()
		return
	if _selected_main_idx < 0:
		_selected_main_idx = 0
	_push_undo()
	StorySequenceDocument.add_substep(seq, _selected_main_idx, "Neuer Text …")
	_selected_sub_idx = (main_steps[_selected_main_idx]["substeps"] as Array).size() - 1
	ProjectManager.mark_dirty()
	_refresh_step_list()


func _move_substep(delta: int) -> void:
	var seq := _get_active_sequence()
	if seq.is_empty() or _selected_main_idx < 0 or _selected_sub_idx < 0:
		return
	_push_undo()
	if StorySequenceDocument.move_substep(seq, _selected_main_idx, _selected_sub_idx, delta):
		_selected_sub_idx += delta
		ProjectManager.mark_dirty()
		_refresh_step_list()


func _on_delete_substep() -> void:
	var seq := _get_active_sequence()
	if seq.is_empty() or _selected_main_idx < 0 or _selected_sub_idx < 0:
		return
	_push_undo()
	StorySequenceDocument.remove_substep(seq, _selected_main_idx, _selected_sub_idx)
	_selected_sub_idx = maxi(-1, _selected_sub_idx - 1)
	ProjectManager.mark_dirty()
	_refresh_step_list()


func _on_add_named_cutscene() -> void:
	var seq := StorySequenceDocument.create_named_cutscene(ProjectManager.current_bundle, new_seq_name_edit.text)
	new_seq_name_edit.text = ""
	active_cutscene_id = str(seq["id"])
	_selected_main_idx = 0
	_selected_sub_idx = 0
	ProjectManager.mark_dirty()
	refresh_from_project()
	info_label.text = "Neue Zwischensequenz „%s“ angelegt (cutscenes/%s.json)." % [str(seq["name"]), active_cutscene_id]


func _on_delete_named_cutscene() -> void:
	if active_cutscene_id.is_empty():
		return
	StorySequenceDocument.delete_named_cutscene(ProjectManager.current_bundle, active_cutscene_id)
	active_cutscene_id = ""
	ProjectManager.mark_dirty()
	refresh_from_project()


# ------------------------------------------------------------------------------
# Fokus-Verwaltung (v2.0.9): Gegenseitig exklusiv + Klick in leere Fläche hebt Fokus auf!
# ------------------------------------------------------------------------------
func _focus_character(char_id: String) -> void:
	if char_id.is_empty():
		_clear_stage_focus()
		return
	_focus_kind = "char"
	_selected_char_id = char_id
	_selected_onpc_id = ""
	_selected_onpc_idx = -1
	if _onpc_list != null:
		_onpc_list.deselect_all()
	stage_preview.set_selected_character_id(char_id)


func _focus_object_npc(onpc_id: String) -> void:
	if onpc_id.is_empty():
		_clear_stage_focus()
		return
	_focus_kind = "onpc"
	_selected_onpc_id = onpc_id
	_selected_char_id = ""
	scene_char_list.deselect_all()
	stage_preview.set_selected_object_npc_id(onpc_id)


func _clear_stage_focus() -> void:
	_focus_kind = ""
	_selected_char_id = ""
	_selected_onpc_id = ""
	_selected_onpc_idx = -1
	if stage_preview != null:
		stage_preview.set_preview_point_dialog({})
		stage_preview.set_point_dialog_font_override("")
	scene_char_list.deselect_all()
	if _onpc_list != null:
		_onpc_list.deselect_all()
	stage_preview.clear_selection()


func _on_preview_empty_stage_clicked() -> void:
	_clear_stage_focus()
	_refresh_detail_and_preview()
	info_label.text = "Fokus aufgehoben – klicke eine Figur, einen ObjektNPC oder Text an, um ihn zu bearbeiten."


func _on_preview_character_selected(char_id: String) -> void:
	_focus_character(char_id)
	_refresh_detail_and_preview()


func _on_preview_character_point_selected(char_id: String, point_key: String) -> void:
	_char_dlg_point_key = point_key if not point_key.is_empty() else "start"
	_char_dlg_line_idx = -1
	_focus_character(char_id)
	_refresh_detail_and_preview()


func _on_preview_object_npc_point_selected(onpc_id: String, point_key: String) -> void:
	_onpc_dlg_point_key = point_key if not point_key.is_empty() else "start"
	_onpc_dlg_line_idx = -1
	_focus_object_npc(onpc_id)
	_refresh_detail_and_preview()


func _on_scene_char_list_selected(idx: int) -> void:
	if _syncing or idx < 0 or idx >= scene_char_list.item_count:
		return
	var cid := str(scene_char_list.get_item_metadata(idx))
	_focus_character(cid)
	_refresh_detail_and_preview()


func _on_actor_char_option_selected(idx: int) -> void:
	if _syncing or idx < 0:
		return
	var cid := str(actor_char_option.get_item_metadata(idx))
	if not cid.is_empty():
		_focus_character(cid)
	_refresh_detail_and_preview()


func _get_char_start_pos(char_id: String) -> Vector2:
	var resolved := _find_resolved_char_entry(char_id)
	if not resolved.is_empty():
		var sp: Array = resolved.get("start_pos", [512.0, 580.0])
		if sp.size() >= 2:
			return Vector2(float(sp[0]), float(sp[1]))
	var ms := _get_selected_main_step()
	var sc := _find_scene_char_entry(ms, char_id)
	if not sc.is_empty():
		var sp2: Array = sc.get("start_pos", [512.0, 580.0])
		if sp2.size() >= 2:
			return Vector2(float(sp2[0]), float(sp2[1]))
	return Vector2(512.0, 580.0)


func _build_v209_selected_char_panel() -> void:
	## Kompakte Direkt-Bearbeitung für die aktuell ausgewählte Spielfigur / NPC (direkt unter SceneCharList,
	## sowohl bei markiertem Hauptschritt als auch bei markiertem Unterschritt sichtbar!).
	if detail_vbox == null or remove_scene_char_btn == null:
		return
	_sel_char_box = VBoxContainer.new()
	_sel_char_box.add_theme_constant_override("separation", 4)
	_sel_char_box.visible = false

	_sel_char_hdr_lbl = Label.new()
	_sel_char_hdr_lbl.text = "Ausgewählte Figur:"
	_sel_char_hdr_lbl.add_theme_color_override("font_color", Color("#FACC15"))
	_sel_char_box.add_child(_sel_char_hdr_lbl)

	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 4)
	var sl := Label.new()
	sl.text = "Start X/Y:"
	_sel_char_sx_spin = _make_char_coord_spin(ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X, 512.0)
	_sel_char_sy_spin = _make_char_coord_spin(ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y, 580.0)
	s_row.add_child(sl)
	s_row.add_child(_sel_char_sx_spin)
	s_row.add_child(_sel_char_sy_spin)
	_sel_char_box.add_child(s_row)

	var pre_row := HBoxContainer.new()
	pre_row.add_theme_constant_override("separation", 4)
	_sel_char_start_preset_opt = OptionButton.new()
	_sel_char_start_preset_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pr in ObjectNpcDocument.OFFSCREEN_START_PRESETS:
		_sel_char_start_preset_opt.add_item(str(pr["label"]))
		_sel_char_start_preset_opt.set_item_metadata(_sel_char_start_preset_opt.item_count - 1, str(pr["id"]))
	_sel_char_start_preset_opt.item_selected.connect(_on_sel_char_start_preset_selected)
	var dl_lbl := Label.new()
	dl_lbl.text = "Verzög.:"
	_sel_char_delay_spin = SpinBox.new()
	_sel_char_delay_spin.min_value = 0.0
	_sel_char_delay_spin.max_value = 30.0
	_sel_char_delay_spin.step = 0.2
	_sel_char_delay_spin.suffix = "s"
	_sel_char_delay_spin.value = 0.0
	_sel_char_delay_spin.tooltip_text = "Optional: Figur wartet X Sekunden, bevor sie startet (z. B. NPC kommt erst kurz später herein)"
	_sel_char_delay_spin.value_changed.connect(func(_v: float) -> void: _apply_selected_char_panel_changes())
	pre_row.add_child(_sel_char_start_preset_opt)
	pre_row.add_child(dl_lbl)
	pre_row.add_child(_sel_char_delay_spin)
	_sel_char_box.add_child(pre_row)

	var f_row := HBoxContainer.new()
	f_row.add_theme_constant_override("separation", 4)
	var fl := Label.new()
	fl.text = "Blick:"
	_sel_char_facing_opt = OptionButton.new()
	_sel_char_facing_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for f in [["front", "Vorne"], ["back", "Hinten"], ["left", "Links"], ["right", "Rechts"]]:
		_sel_char_facing_opt.add_item(str(f[1]))
		_sel_char_facing_opt.set_item_metadata(_sel_char_facing_opt.item_count - 1, str(f[0]))
	_sel_char_facing_opt.item_selected.connect(func(_i: int) -> void: _apply_selected_char_panel_changes())
	f_row.add_child(fl)
	f_row.add_child(_sel_char_facing_opt)
	_sel_char_box.add_child(f_row)

	var a_row := HBoxContainer.new()
	a_row.add_theme_constant_override("separation", 4)
	var al := Label.new()
	al.text = "Aktion:"
	_sel_char_action_opt = OptionButton.new()
	_sel_char_action_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for a in StorySequenceDocument.ACTOR_ACTIONS:
		_sel_char_action_opt.add_item(str(a["label"]))
		_sel_char_action_opt.set_item_metadata(_sel_char_action_opt.item_count - 1, str(a["id"]))
	_sel_char_action_opt.item_selected.connect(func(_i: int) -> void: _apply_selected_char_panel_changes())
	a_row.add_child(al)
	a_row.add_child(_sel_char_action_opt)
	_sel_char_box.add_child(a_row)

	_sel_char_walk_box = VBoxContainer.new()
	_sel_char_walk_box.add_theme_constant_override("separation", 4)
	_sel_char_walk_box.visible = false

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 4)
	var tl := Label.new()
	tl.text = "Ziel X/Y:"
	_sel_char_tx_spin = _make_char_coord_spin(ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X, 660.0)
	_sel_char_ty_spin = _make_char_coord_spin(ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y, 580.0)
	t_row.add_child(tl)
	t_row.add_child(_sel_char_tx_spin)
	t_row.add_child(_sel_char_ty_spin)
	_sel_char_walk_box.add_child(t_row)

	var p_row := HBoxContainer.new()
	p_row.add_theme_constant_override("separation", 4)
	var pl := Label.new()
	pl.text = "Weg-Profil:"
	_sel_char_profile_opt = OptionButton.new()
	_sel_char_profile_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sel_char_profile_opt.item_selected.connect(_on_sel_char_path_profile_selected)
	p_row.add_child(pl)
	p_row.add_child(_sel_char_profile_opt)
	_sel_char_walk_box.add_child(p_row)

	var wp_row := HBoxContainer.new()
	wp_row.add_theme_constant_override("separation", 4)
	var add_wp_b := Button.new()
	add_wp_b.text = "+ Wegpunkt"
	add_wp_b.tooltip_text = "Fügt einen ziehbaren Zwischenpunkt auf der eigenen Strich-Linie dieser Figur ein"
	add_wp_b.pressed.connect(_on_sel_char_add_midpoint_waypoint)
	var clr_wp_b := Button.new()
	clr_wp_b.text = "Gerade"
	clr_wp_b.tooltip_text = "Alle Zwischenpunkte dieser Figur entfernen"
	clr_wp_b.pressed.connect(_on_sel_char_clear_waypoints)
	var save_wp_b := Button.new()
	save_wp_b.text = "💾 Profil"
	save_wp_b.tooltip_text = "Aktuelle Kurve dieser Figur als eigenes Weg-Profil speichern"
	save_wp_b.pressed.connect(_on_request_save_char_custom_path_profile)
	wp_row.add_child(add_wp_b)
	wp_row.add_child(clr_wp_b)
	wp_row.add_child(save_wp_b)
	_sel_char_walk_box.add_child(wp_row)

	var sp_row := HBoxContainer.new()
	sp_row.add_theme_constant_override("separation", 4)
	var spl := Label.new()
	spl.text = "Tempo:"
	_sel_char_speed_spin = SpinBox.new()
	_sel_char_speed_spin.min_value = 20.0
	_sel_char_speed_spin.max_value = 600.0
	_sel_char_speed_spin.step = 10.0
	_sel_char_speed_spin.value = 180.0
	_sel_char_speed_spin.value_changed.connect(func(_v: float) -> void: _apply_selected_char_panel_changes())
	_sel_char_after_opt = OptionButton.new()
	_sel_char_after_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ao in ObjectNpcDocument.ACTOR_AFTER_REACH_MODES:
		_sel_char_after_opt.add_item(str(ao["label"]))
		_sel_char_after_opt.set_item_metadata(_sel_char_after_opt.item_count - 1, str(ao["id"]))
	_sel_char_after_opt.item_selected.connect(func(_i: int) -> void: _apply_selected_char_panel_changes())
	sp_row.add_child(spl)
	sp_row.add_child(_sel_char_speed_spin)
	sp_row.add_child(_sel_char_after_opt)
	_sel_char_walk_box.add_child(sp_row)

	_sel_char_box.add_child(_sel_char_walk_box)

	# Kompakter Wegpunkt-/Startpunkt-Dialog-Baukasten direkt für die ausgewählte Figur (v2.1.0!)
	_char_pdlg_ui = _build_point_dialog_editor_box("char")
	_sel_char_box.add_child(_char_pdlg_ui["root"])

	detail_vbox.add_child(_sel_char_box)
	detail_vbox.move_child(_sel_char_box, remove_scene_char_btn.get_index() + 1)


func _make_char_coord_spin(min_v: float, max_v: float, init_v: float) -> SpinBox:
	var sp := SpinBox.new()
	sp.min_value = min_v
	sp.max_value = max_v
	sp.step = 1.0
	sp.value = init_v
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.value_changed.connect(func(_v: float) -> void: _apply_selected_char_panel_changes())
	return sp


func _on_sel_char_start_preset_selected(idx: int) -> void:
	if _syncing or idx < 0 or _focus_kind != "char" or _selected_char_id.is_empty():
		return
	var preset_id := str(_sel_char_start_preset_opt.get_item_metadata(idx))
	if preset_id == "inside":
		return
	var cur := _get_char_start_pos(_selected_char_id)
	var np := ObjectNpcDocument.compute_offscreen_start_point(preset_id, cur)
	_push_undo()
	_syncing = true
	_sel_char_sx_spin.value = np.x
	_sel_char_sy_spin.value = np.y
	_syncing = false
	_apply_selected_char_panel_changes()
	info_label.text = "Startpunkt außerhalb des Bildschirms gesetzt (%d, %d) – Figur läuft realistisch ins Bild!" % [int(np.x), int(np.y)]


func _sync_selected_char_panel(_ms: Dictionary, motion_sub: Dictionary) -> void:
	if _sel_char_box == null:
		return
	var sc := _find_resolved_char_entry(_selected_char_id) if _focus_kind == "char" else {}
	if sc.is_empty():
		_sel_char_box.visible = false
		return
	_sel_char_box.visible = true
	var sp: Array = sc.get("start_pos", [512.0, 580.0])
	var sv := Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(512.0, 580.0)
	var sub_tag := " (Unterschritt %d.%d)" % [_selected_main_idx + 1, _selected_sub_idx + 1] if _is_later_substep() else ""
	_sel_char_hdr_lbl.text = "★ Ausgewählte Figur: %s%s" % [str(sc.get("name", "Figur")), sub_tag]
	_sel_char_sx_spin.value = sv.x
	_sel_char_sy_spin.value = sv.y
	if _sel_char_start_preset_opt != null:
		var pres := "left" if sv.x < 0.0 else ("right" if sv.x > 1024.0 else ("top" if sv.y < 0.0 else ("bottom" if sv.y > 768.0 else "inside")))
		_select_option_by_meta(_sel_char_start_preset_opt, pres)
	_select_option_by_meta(_sel_char_facing_opt, str(sc.get("start_facing", "front")))

	var md := StorySequenceDocument.get_actor_motion(motion_sub, _selected_char_id, sv) if not motion_sub.is_empty() else StorySequenceDocument.get_actor_motion({}, _selected_char_id, sv)
	var act := str(md.get("action", "none"))
	_select_option_by_meta(_sel_char_action_opt, act)
	_sel_char_walk_box.visible = (act == "walk_to")
	var tp: Array = md.get("target_pos", [clampf(sv.x + 150.0, 40.0, 984.0), sv.y])
	_sel_char_tx_spin.value = float(tp[0]) if tp.size() >= 2 else clampf(sv.x + 150.0, 40.0, 984.0)
	_sel_char_ty_spin.value = float(tp[1]) if tp.size() >= 2 else sv.y
	_select_option_by_meta(_sel_char_profile_opt, str(md.get("path_profile", "straight")))
	_sel_char_speed_spin.value = float(md.get("walk_speed", 180.0))
	_select_option_by_meta(_sel_char_after_opt, str(md.get("after_reach", "stay")))
	if _sel_char_delay_spin != null:
		_sel_char_delay_spin.value = float(md.get("start_delay_sec", 0.0))

	var wp_cnt := 0
	if act == "walk_to":
		var full_c := ObjectNpcDocument.build_full_path_points(sv, Vector2(_sel_char_tx_spin.value, _sel_char_ty_spin.value), str(md.get("path_profile", "straight")), md.get("waypoints", []))
		wp_cnt = maxi(0, full_c.size() - 2)
	_sync_point_dialog_ui("char", md.get("point_dialogs", {}), wp_cnt, act == "walk_to")


func _apply_selected_char_panel_changes() -> void:
	if _syncing or _focus_kind != "char" or _selected_char_id.is_empty():
		return
	var ms := _get_selected_main_step()
	var sub := _get_selected_substep()
	if ms.is_empty():
		return
	var new_start := Vector2(roundf(_sel_char_sx_spin.value), roundf(_sel_char_sy_spin.value))
	var fac := str(_sel_char_facing_opt.get_item_metadata(_sel_char_facing_opt.selected)) if _sel_char_facing_opt.selected >= 0 else "front"

	if _is_later_substep():
		StorySequenceDocument.set_substep_char_start_override(sub, _selected_char_id, new_start)
		StorySequenceDocument.set_substep_char_facing_override(sub, _selected_char_id, fac)
	else:
		var sc := _find_scene_char_entry(ms, _selected_char_id)
		if sc.is_empty():
			return
		sc["start_pos"] = [new_start.x, new_start.y]
		sc["start_facing"] = fac

	var act := str(_sel_char_action_opt.get_item_metadata(_sel_char_action_opt.selected)) if _sel_char_action_opt.selected >= 0 else "none"
	var msub := _get_motion_substep(act != "none")
	if not msub.is_empty():
		var prev_m := StorySequenceDocument.get_actor_motion(msub, _selected_char_id, new_start)
		var new_t := Vector2(roundf(_sel_char_tx_spin.value), roundf(_sel_char_ty_spin.value))
		# Wenn eben erst von „Keine Aktion“ auf „Gehen bis Zielpunkt“ umgestellt wurde und Ziel == Start, automatisch gut sichtbares Ziel vorschlagen!
		if act == "walk_to" and str(prev_m.get("action", "none")) != "walk_to" and new_t.distance_to(new_start) < 20.0:
			new_t = Vector2(clampf(new_start.x + (160.0 if new_start.x < 780.0 else -160.0), 40.0, 984.0), clampf(new_start.y, 40.0, 720.0))
		var prof := str(_sel_char_profile_opt.get_item_metadata(_sel_char_profile_opt.selected)) if _sel_char_profile_opt.selected >= 0 else str(prev_m.get("path_profile", "straight"))
		var wps: Array = prev_m.get("waypoints", [])
		if prof != "straight" and prof != "custom":
			wps = ObjectNpcDocument.generate_profile_waypoints(new_start, new_t, prof)
		elif prof == "straight":
			wps = []
		var ar := str(_sel_char_after_opt.get_item_metadata(_sel_char_after_opt.selected)) if _sel_char_after_opt.selected >= 0 else "stay"
		var dly := float(_sel_char_delay_spin.value) if _sel_char_delay_spin != null else float(prev_m.get("start_delay_sec", 0.0))
		StorySequenceDocument.set_actor_motion(msub, _selected_char_id, {
			"action": act,
			"facing": fac,
			"target_pos": [new_t.x, new_t.y],
			"walk_speed": float(_sel_char_speed_spin.value),
			"after_reach": ar,
			"path_profile": prof,
			"waypoints": wps,
			"point_dialogs": prev_m.get("point_dialogs", {}),
			"start_delay_sec": dly,
		})
	StorySequenceDocument.sync_legacy_steps_mirror(_get_active_sequence())
	ProjectManager.mark_dirty()
	_refresh_step_list_labels_only()
	_refresh_detail_and_preview()


func _on_sel_char_path_profile_selected(idx: int) -> void:
	if _syncing or idx < 0 or _focus_kind != "char" or _selected_char_id.is_empty():
		return
	var msub := _get_motion_substep(true)
	if msub.is_empty():
		return
	_push_undo()
	var pid := str(_sel_char_profile_opt.get_item_metadata(idx))
	var start_v := _get_char_start_pos(_selected_char_id)
	var md := StorySequenceDocument.get_actor_motion(msub, _selected_char_id, start_v)
	var tp: Array = md.get("target_pos", [clampf(start_v.x + 150.0, 40.0, 984.0), start_v.y])
	var target_v := Vector2(float(tp[0]), float(tp[1])) if tp.size() >= 2 else Vector2(640.0, 580.0)
	md["action"] = "walk_to"
	md["path_profile"] = pid
	if pid == "straight":
		md["waypoints"] = []
	elif pid != "custom":
		md["waypoints"] = ObjectNpcDocument.generate_profile_waypoints(start_v, target_v, pid)
	StorySequenceDocument.set_actor_motion(msub, _selected_char_id, md)
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _on_sel_char_add_midpoint_waypoint() -> void:
	if _focus_kind != "char" or _selected_char_id.is_empty():
		return
	var msub := _get_motion_substep(true)
	if msub.is_empty():
		return
	_push_undo()
	var start_v := _get_char_start_pos(_selected_char_id)
	var md := StorySequenceDocument.get_actor_motion(msub, _selected_char_id, start_v)
	md["action"] = "walk_to"
	var tp: Array = md.get("target_pos", [clampf(start_v.x + 150.0, 40.0, 984.0), start_v.y])
	var full := ObjectNpcDocument.build_full_path_points(start_v, Vector2(float(tp[0]), float(tp[1])), str(md.get("path_profile", "straight")), md.get("waypoints", []))
	var mid := full[full.size() - 2].lerp(full[full.size() - 1], 0.5)
	var tmp := {
		"start_pos": [start_v.x, start_v.y],
		"target_pos": [float(tp[0]), float(tp[1])],
		"path_profile": str(md.get("path_profile", "straight")),
		"waypoints": (md.get("waypoints", []) as Array).duplicate(true),
	}
	ObjectNpcDocument.insert_waypoint_on_path(tmp, mid)
	md["waypoints"] = tmp["waypoints"]
	md["path_profile"] = "custom"
	StorySequenceDocument.set_actor_motion(msub, _selected_char_id, md)
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()
	info_label.text = "Wegpunkt auf dem Pfad der Figur eingefügt – ziehe den orangenen Punkt direkt mit der Maus!"


func _on_sel_char_clear_waypoints() -> void:
	if _focus_kind != "char" or _selected_char_id.is_empty():
		return
	var msub := _get_motion_substep(false)
	if msub.is_empty():
		return
	_push_undo()
	var md := StorySequenceDocument.get_actor_motion(msub, _selected_char_id, _get_char_start_pos(_selected_char_id))
	md["waypoints"] = []
	md["path_profile"] = "straight"
	StorySequenceDocument.set_actor_motion(msub, _selected_char_id, md)
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _on_request_save_char_custom_path_profile() -> void:
	if _focus_kind != "char" or _selected_char_id.is_empty():
		return
	var msub := _get_motion_substep(false)
	if msub.is_empty():
		return
	var start_v := _get_char_start_pos(_selected_char_id)
	var md := StorySequenceDocument.get_actor_motion(msub, _selected_char_id, start_v)
	var tp: Array = md.get("target_pos", [640.0, 580.0])
	var full := ObjectNpcDocument.build_full_path_points(start_v, Vector2(float(tp[0]), float(tp[1])), str(md.get("path_profile", "straight")), md.get("waypoints", []))
	if full.size() <= 2:
		info_label.text = "Bitte zuerst mindestens einen Wegpunkt auf der Linie dieser Figur setzen."
		return
	_save_profile_target_kind = "char"
	var sc := _find_resolved_char_entry(_selected_char_id)
	_save_profile_name_edit.text = str(sc.get("name", "Figur")) + "-Weg"
	_save_profile_dlg.popup_centered(Vector2i(420, 150))


# ------------------------------------------------------------------------------
# Szenen-Figuren (ohne Walkmap!) & 1024×768-Mausinteraktionen
# ------------------------------------------------------------------------------
func _on_add_scene_character() -> void:
	var ms := _get_selected_main_step()
	if ms.is_empty() or scene_char_picker.selected < 0:
		return
	_push_undo()
	var cid := str(scene_char_picker.get_item_metadata(scene_char_picker.selected))
	var cname := scene_char_picker.get_item_text(scene_char_picker.selected)
	var fac := str(scene_char_facing_option.get_item_metadata(scene_char_facing_option.selected)) if scene_char_facing_option.selected >= 0 else "front"
	# Leicht versetzte Standard-Startposition, falls bereits Figuren in der Szene stehen
	var existing_cnt := _get_resolved_characters_here().size()
	var init_x := clampf(420.0 + float(existing_cnt) * 110.0, 120.0, 880.0)
	if _is_later_substep():
		StorySequenceDocument.add_substep_character(_get_selected_substep(), cid, cname, Vector2(init_x, 580.0), fac)
	else:
		StorySequenceDocument.set_scene_character(ms, cid, cname, Vector2(init_x, 580.0), fac)
	# Direkt eigene Strich-Linie / Zielpunkt-Fähigkeit bereitstellen und Fokus SOFORT auf diese Figur setzen!
	_focus_character(cid)
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()
	info_label.text = "Figur „%s“ eingesetzt & fokussiert – ziehe sie mit der Maus oder wähle „Gehen bis Zielpunkt“ für ihre eigene Strich-Linie." % cname


func _on_request_remove_scene_character() -> void:
	var ms := _get_selected_main_step()
	if ms.is_empty():
		return
	var cid := ""
	var cname := "Figur"
	var sel := scene_char_list.get_selected_items()
	if not sel.is_empty():
		cid = str(scene_char_list.get_item_metadata(sel[0]))
		cname = scene_char_list.get_item_text(sel[0]).split(" (")[0]
	elif _focus_kind == "char" and not _selected_char_id.is_empty():
		cid = _selected_char_id
		var sc := _find_resolved_char_entry(cid)
		cname = str(sc.get("name", "Figur"))
	if cid.is_empty():
		return
	_pending_remove_char_id = cid
	if _confirm_remove_char_dlg != null:
		var scope_txt := "aus Unterschritt %d.%d (frühere Unterschritte bleiben unverändert)" % [_selected_main_idx + 1, _selected_sub_idx + 1] if _is_later_substep() else "aus dieser Szene"
		_confirm_remove_char_dlg.dialog_text = "Sind Sie sicher, dass Sie „%s“ %s entfernen möchten?" % [cname, scope_txt]
		_confirm_remove_char_dlg.popup_centered()
	else:
		_confirm_remove_scene_character()


func _confirm_remove_scene_character() -> void:
	var ms := _get_selected_main_step()
	if ms.is_empty() or _pending_remove_char_id.is_empty():
		return
	_push_undo()
	var removed_id := _pending_remove_char_id
	if _is_later_substep():
		StorySequenceDocument.remove_substep_character(_get_selected_substep(), removed_id)
	else:
		StorySequenceDocument.remove_scene_character(ms, removed_id)
	_pending_remove_char_id = ""
	if _selected_char_id == removed_id:
		_clear_stage_focus()
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()
	info_label.text = "Figur wurde aus diesem Abschnitt entfernt (frühere Unterschritte unverändert)." if _is_later_substep() else "Figur wurde aus dieser Szene entfernt."


func _on_preview_text_pos_dragged(new_pos: Vector2) -> void:
	var sub := _get_selected_substep()
	if sub.is_empty():
		return
	sub["text_pos"] = [roundf(new_pos.x), roundf(new_pos.y)]
	_syncing = true
	text_x_spin.value = roundf(new_pos.x)
	text_y_spin.value = roundf(new_pos.y)
	_syncing = false
	StorySequenceDocument.sync_legacy_steps_mirror(_get_active_sequence())
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _on_preview_scene_char_dragged(char_id: String, new_pos: Vector2) -> void:
	var ms := _get_selected_main_step()
	if ms.is_empty():
		return
	var rounded := Vector2(roundf(new_pos.x), roundf(new_pos.y))
	if _is_later_substep():
		StorySequenceDocument.set_substep_char_start_override(_get_selected_substep(), char_id, rounded)
	else:
		for sc in ms.get("scene_characters", []):
			if typeof(sc) == TYPE_DICTIONARY and str(sc.get("character_id", "")) == char_id:
				sc["start_pos"] = [rounded.x, rounded.y]
				break
	# Wenn diese Figur ein Kurven-Profil (nicht „custom“) aktiv hat, Kurve direkt ab dem neuen Startpunkt neu berechnen!
	var msub := _get_motion_substep(false)
	if not msub.is_empty():
		var motions := StorySequenceDocument.get_substep_actor_motions(msub)
		if motions.has(char_id):
			var md: Dictionary = motions[char_id]
			var prof := str(md.get("path_profile", "straight"))
			if prof != "straight" and prof != "custom":
				var tp: Array = md.get("target_pos", [640.0, 580.0])
				md["waypoints"] = ObjectNpcDocument.generate_profile_waypoints(rounded, Vector2(float(tp[0]), float(tp[1])), prof)
				StorySequenceDocument.set_actor_motion(msub, char_id, md)
	_focus_character(char_id)
	StorySequenceDocument.sync_legacy_steps_mirror(_get_active_sequence())
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _on_preview_place_char_clicked(stage_pos: Vector2) -> void:
	var ms := _get_selected_main_step()
	if ms.is_empty() or scene_char_picker.selected < 0:
		return
	_push_undo()
	var cid := str(scene_char_picker.get_item_metadata(scene_char_picker.selected))
	var cname := scene_char_picker.get_item_text(scene_char_picker.selected)
	var fac := str(scene_char_facing_option.get_item_metadata(scene_char_facing_option.selected)) if scene_char_facing_option.selected >= 0 else "front"
	if _is_later_substep():
		StorySequenceDocument.add_substep_character(_get_selected_substep(), cid, cname, stage_pos, fac)
	else:
		StorySequenceDocument.set_scene_character(ms, cid, cname, stage_pos, fac)
	_focus_character(cid)
	StorySequenceDocument.sync_legacy_steps_mirror(_get_active_sequence())
	ProjectManager.mark_dirty()
	_set_preview_tool(StoryStagePreview.PreviewTool.DRAG_ELEMENTS)
	_refresh_detail_and_preview()
	info_label.text = "Startpunkt für „%s“ auf (%d, %d) gesetzt." % [cname, int(stage_pos.x), int(stage_pos.y)]


func _on_preview_walk_target_clicked(stage_pos: Vector2) -> void:
	var ms := _get_selected_main_step()
	var msub := _get_motion_substep(true)
	if ms.is_empty() or msub.is_empty():
		return
	# Zielpunkt immer exklusiv für die aktuell fokussierte Figur (oder aus Liste/Dropdown) setzen!
	var cid := _selected_char_id if (_focus_kind == "char" and not _selected_char_id.is_empty()) else ""
	if cid.is_empty() and actor_char_option.selected >= 0:
		cid = str(actor_char_option.get_item_metadata(actor_char_option.selected))
	if cid.is_empty():
		var schars := _get_resolved_characters_here()
		if not schars.is_empty():
			cid = str(schars[0].get("character_id", ""))
	if cid.is_empty():
		info_label.text = "Bitte zuerst eine Spielfigur oder einen NPC in diese Szene setzen."
		_set_preview_tool(StoryStagePreview.PreviewTool.DRAG_ELEMENTS)
		return
	_push_undo()
	_on_preview_actor_target_moved(cid, stage_pos)
	_set_preview_tool(StoryStagePreview.PreviewTool.DRAG_ELEMENTS)
	info_label.text = "Eigener Geh-Zielpunkt auf (%d, %d) gesetzt (ohne Walkmap)." % [int(stage_pos.x), int(stage_pos.y)]


func _on_preview_actor_target_moved(char_id: String, new_pos: Vector2) -> void:
	var msub := _get_motion_substep(true)
	if msub.is_empty() or char_id.is_empty():
		return
	var start_v := _get_char_start_pos(char_id)
	var md := StorySequenceDocument.get_actor_motion(msub, char_id, start_v)
	var rounded := Vector2(roundf(new_pos.x), roundf(new_pos.y))
	md["action"] = "walk_to"
	md["target_pos"] = [rounded.x, rounded.y]
	var prof := str(md.get("path_profile", "straight"))
	if prof != "straight" and prof != "custom":
		md["waypoints"] = ObjectNpcDocument.generate_profile_waypoints(start_v, rounded, prof)
	StorySequenceDocument.set_actor_motion(msub, char_id, md)
	_focus_character(char_id)
	StorySequenceDocument.sync_legacy_steps_mirror(_get_active_sequence())
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _on_preview_actor_waypoint_moved_for(char_id: String, wp_idx: int, new_pos: Vector2) -> void:
	var msub := _get_motion_substep(false)
	if msub.is_empty() or char_id.is_empty():
		return
	var start_v := _get_char_start_pos(char_id)
	var md := StorySequenceDocument.get_actor_motion(msub, char_id, start_v)
	var wps: Array = md.get("waypoints", [])
	if wps.is_empty():
		var tp: Array = md.get("target_pos", [640.0, 580.0])
		wps = ObjectNpcDocument.generate_profile_waypoints(start_v, Vector2(float(tp[0]), float(tp[1])), str(md.get("path_profile", "straight")))
	if wp_idx >= 0 and wp_idx < wps.size():
		wps[wp_idx] = [roundf(new_pos.x), roundf(new_pos.y)]
		md["waypoints"] = wps
		md["path_profile"] = "custom"
		StorySequenceDocument.set_actor_motion(msub, char_id, md)
		_focus_character(char_id)
		ProjectManager.mark_dirty()
		_refresh_detail_and_preview()


func _on_preview_actor_waypoint_added_for(char_id: String, stage_pos: Vector2) -> void:
	var msub := _get_motion_substep(true)
	if msub.is_empty() or char_id.is_empty():
		return
	var start_v := _get_char_start_pos(char_id)
	var md := StorySequenceDocument.get_actor_motion(msub, char_id, start_v)
	var tp: Array = md.get("target_pos", [640.0, 580.0])
	var tmp := {
		"start_pos": [start_v.x, start_v.y],
		"target_pos": [float(tp[0]), float(tp[1])],
		"path_profile": str(md.get("path_profile", "straight")),
		"waypoints": (md.get("waypoints", []) as Array).duplicate(true),
	}
	ObjectNpcDocument.insert_waypoint_on_path(tmp, stage_pos)
	md["action"] = "walk_to"
	md["waypoints"] = tmp["waypoints"]
	md["path_profile"] = "custom"
	StorySequenceDocument.set_actor_motion(msub, char_id, md)
	_focus_character(char_id)
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()
	info_label.text = "Neuer Zwischen-Wegpunkt auf dem eigenen Geh-Pfad der Figur eingefügt!"


func _on_preview_actor_waypoint_removed_for(char_id: String, wp_idx: int) -> void:
	var msub := _get_motion_substep(false)
	if msub.is_empty() or char_id.is_empty():
		return
	var md := StorySequenceDocument.get_actor_motion(msub, char_id, _get_char_start_pos(char_id))
	var wps: Array = md.get("waypoints", [])
	if wp_idx >= 0 and wp_idx < wps.size():
		wps.remove_at(wp_idx)
		md["waypoints"] = wps
		md["path_profile"] = "straight" if wps.is_empty() else "custom"
		StorySequenceDocument.set_actor_motion(msub, char_id, md)
		ProjectManager.mark_dirty()
		_refresh_detail_and_preview()


# ------------------------------------------------------------------------------
# Datei-Dialoge (Bild & 3 Audio-Spuren + Sprachausgabe)
# ------------------------------------------------------------------------------
func _open_audio_picker(target_slot: String) -> void:
	_audio_browse_target = target_slot
	audio_dialog.popup_centered(Vector2i(780, 520))


func _on_image_selected(file_path: String) -> void:
	var pdir := ProjectManager.get_project_dir()
	var rel := file_path
	if not pdir.is_empty():
		var imp := ImageAssetLoader.import_into_project(file_path, pdir, "assets/backgrounds")
		if bool(imp.get("ok", false)):
			rel = str(imp["relative_path"])
	step_image_edit.text = rel
	_apply_changes()
	stage_preview.invalidate_textures()
	info_label.text = "Szenenbild geladen: %s" % rel.get_file()


func _on_audio_selected(file_path: String) -> void:
	var pdir := ProjectManager.get_project_dir()
	var rel := file_path
	if not pdir.is_empty():
		var is_voice_slot := _audio_browse_target in ["voice", "char_point_voice", "onpc_point_voice"]
		var target_sub := "audio/music" if _audio_browse_target == "music" else (
			"audio/voice" if is_voice_slot else (
				"assets/audio/wetter" if _audio_browse_target == "ambient" else "assets/audio/tiere"
			)
		)
		var dst_dir := pdir.path_join(target_sub)
		DirAccess.make_dir_recursive_absolute(dst_dir)
		var fn := IdGenerator.slugify(file_path.get_file().get_basename()) + "." + file_path.get_extension().to_lower()
		DirAccess.copy_absolute(file_path, dst_dir.path_join(fn))
		rel = target_sub.path_join(fn)

	match _audio_browse_target:
		"char_point_voice":
			if _char_pdlg_ui.has("voice_edit"):
				(_char_pdlg_ui["voice_edit"] as LineEdit).text = rel
				_apply_point_dialog_line_edit("char")
			info_label.text = "Sprachdatei für Figuren-Wegpunkt übernommen: %s" % rel.get_file()
			return
		"onpc_point_voice":
			if _onpc_pdlg_ui.has("voice_edit"):
				(_onpc_pdlg_ui["voice_edit"] as LineEdit).text = rel
				_apply_point_dialog_line_edit("onpc")
			info_label.text = "Sprachdatei für ObjektNPC-Punkt übernommen: %s" % rel.get_file()
			return
		"voice":
			voice_edit.text = rel
		"music":
			track_music_edit.text = rel
			if track_music_action.selected == 0:
				_select_option_by_meta(track_music_action, "start_loop")
		"ambient":
			track_ambient_edit.text = rel
			if track_ambient_action.selected == 0:
				_select_option_by_meta(track_ambient_action, "start_loop")
		"nature":
			track_nature_edit.text = rel
			if track_nature_action.selected == 0:
				_select_option_by_meta(track_nature_action, "start_loop")
	_apply_changes()
	info_label.text = "Audiodatei übernommen: %s" % rel.get_file()


# ------------------------------------------------------------------------------
# Testen: Gesamt (oben) & Nur gewählter Abschnitt (unter der Liste!)
# ------------------------------------------------------------------------------
func _on_test_full_sequence() -> void:
	var seq := _get_active_sequence()
	if seq.is_empty():
		return
	test_sequence_requested.emit(seq.duplicate(true), 0, 0, false, false)


func _on_test_from_selected() -> void:
	var seq := _get_active_sequence()
	if seq.is_empty():
		return
	var start_m := maxi(0, _selected_main_idx)
	var start_s := maxi(0, _selected_sub_idx)
	test_sequence_requested.emit(seq.duplicate(true), start_m, start_s, true, (_selected_sub_idx < 0))


# ------------------------------------------------------------------------------
# v2.0.8–v2.0.9 Erweiterungen: Figuren-Zielverhalten („Am Ziel ausblenden“), Weg-Profile & Bestätigungen
# ------------------------------------------------------------------------------
func _build_v208_actor_walk_controls() -> void:
	if actor_walk_box == null:
		return
	var ar_row := HBoxContainer.new()
	ar_row.add_theme_constant_override("separation", 4)
	var ar_lbl := Label.new()
	ar_lbl.text = "Am Ziel:"
	_actor_after_reach_opt = OptionButton.new()
	_actor_after_reach_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ao in ObjectNpcDocument.ACTOR_AFTER_REACH_MODES:
		_actor_after_reach_opt.add_item(str(ao["label"]))
		_actor_after_reach_opt.set_item_metadata(_actor_after_reach_opt.item_count - 1, str(ao["id"]))
	_actor_after_reach_opt.item_selected.connect(func(_i: int) -> void: _apply_changes())
	ar_row.add_child(ar_lbl)
	ar_row.add_child(_actor_after_reach_opt)
	actor_walk_box.add_child(ar_row)

	var pp_row := HBoxContainer.new()
	pp_row.add_theme_constant_override("separation", 4)
	var pp_lbl := Label.new()
	pp_lbl.text = "Weg-Profil:"
	_actor_path_profile_opt = OptionButton.new()
	_actor_path_profile_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actor_path_profile_opt.item_selected.connect(_on_actor_path_profile_selected)
	pp_row.add_child(pp_lbl)
	pp_row.add_child(_actor_path_profile_opt)
	actor_walk_box.add_child(pp_row)


func _on_actor_path_profile_selected(idx: int) -> void:
	if _syncing or idx < 0:
		return
	var sub := _get_selected_substep()
	if sub.is_empty():
		return
	var aid := str(actor_char_option.get_item_metadata(actor_char_option.selected)) if actor_char_option.selected >= 0 else ""
	if aid.is_empty():
		return
	_push_undo()
	var pid := str(_actor_path_profile_opt.get_item_metadata(idx))
	var start_v := _get_char_start_pos(aid)
	var md := StorySequenceDocument.get_actor_motion(sub, aid, start_v)
	md["action"] = "walk_to"
	md["path_profile"] = pid
	var tp: Array = md.get("target_pos", [640.0, 580.0])
	var target_v := Vector2(float(tp[0]), float(tp[1])) if tp.size() >= 2 else Vector2(640.0, 580.0)
	if pid == "straight":
		md["waypoints"] = []
	elif pid != "custom":
		md["waypoints"] = ObjectNpcDocument.generate_profile_waypoints(start_v, target_v, pid)
	StorySequenceDocument.set_actor_motion(sub, aid, md)
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _build_v208_dialogs() -> void:
	_confirm_remove_char_dlg = ConfirmationDialog.new()
	_confirm_remove_char_dlg.title = "Figur aus Szene entfernen?"
	_confirm_remove_char_dlg.ok_button_text = "Ja, entfernen"
	_confirm_remove_char_dlg.cancel_button_text = "Abbrechen"
	_confirm_remove_char_dlg.confirmed.connect(_confirm_remove_scene_character)
	add_child(_confirm_remove_char_dlg)

	_confirm_remove_onpc_dlg = ConfirmationDialog.new()
	_confirm_remove_onpc_dlg.title = "ObjektNPC entfernen?"
	_confirm_remove_onpc_dlg.ok_button_text = "Ja, entfernen"
	_confirm_remove_onpc_dlg.cancel_button_text = "Abbrechen"
	_confirm_remove_onpc_dlg.confirmed.connect(_confirm_remove_story_object_npc)
	add_child(_confirm_remove_onpc_dlg)

	_save_profile_dlg = ConfirmationDialog.new()
	_save_profile_dlg.title = "Eigenes Wegpunkt-Profil speichern"
	_save_profile_dlg.ok_button_text = "Profil speichern"
	_save_profile_dlg.cancel_button_text = "Abbrechen"
	var svb := VBoxContainer.new()
	var slbl := Label.new()
	slbl.text = "Name für dieses wiederverwendbare Weg-Profil (z. B. Sturzflug links):"
	slbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_save_profile_name_edit = LineEdit.new()
	_save_profile_name_edit.placeholder_text = "z. B. Krähen-Sturzflug"
	svb.add_child(slbl)
	svb.add_child(_save_profile_name_edit)
	_save_profile_dlg.add_child(svb)
	_save_profile_dlg.confirmed.connect(_confirm_save_custom_path_profile)
	add_child(_save_profile_dlg)


# ------------------------------------------------------------------------------
# ObjektNPCs in Prolog / Epilog / Zwischensequenz (Tiere, Wetter & bewegliche Objekte)
# ------------------------------------------------------------------------------
func _build_story_object_npc_section() -> void:
	var sep := HSeparator.new()
	detail_vbox.add_child(sep)

	var hdr := Label.new()
	hdr.text = "5. ObjektNPCs im Abschnitt (Tiere / Wetter / Effekte)"
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_vbox.add_child(hdr)

	# Bibliothek-Auswahl (aus Werkzeuge -> ObjektNPC)
	var lib_row := HBoxContainer.new()
	lib_row.add_theme_constant_override("separation", 4)
	_onpc_lib_opt = OptionButton.new()
	_onpc_lib_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ins_lib_b := Button.new()
	ins_lib_b.text = "+ Einfügen"
	ins_lib_b.tooltip_text = "Ausgewählten ObjektNPC aus der Bibliothek (Werkzeuge → ObjektNPC) hier einfügen"
	ins_lib_b.pressed.connect(_on_story_insert_library_object_npc)
	lib_row.add_child(_onpc_lib_opt)
	lib_row.add_child(ins_lib_b)
	detail_vbox.add_child(lib_row)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 4)
	var add_b := Button.new()
	add_b.text = "+ Neuer ObjektNPC"
	add_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_b.pressed.connect(_on_story_add_object_npc)
	var del_b := Button.new()
	del_b.text = "✕"
	del_b.tooltip_text = "Markierten ObjektNPC entfernen (mit Bestätigung)"
	del_b.pressed.connect(_on_request_remove_story_object_npc)
	btn_row.add_child(add_b)
	btn_row.add_child(del_b)
	detail_vbox.add_child(btn_row)

	_onpc_list = ItemList.new()
	_onpc_list.custom_minimum_size = Vector2(0, 72)
	_onpc_list.item_selected.connect(func(idx: int) -> void:
		if _syncing:
			return
		_selected_onpc_idx = idx
		if idx >= 0 and idx < _onpc_row_refs.size():
			_focus_object_npc(str(_onpc_row_refs[idx]["entry"].get("id", "")))
		_refresh_detail_and_preview()
	)
	detail_vbox.add_child(_onpc_list)

	var name_row := HBoxContainer.new()
	var nl := Label.new()
	nl.text = "Name:"
	_onpc_name_edit = LineEdit.new()
	_onpc_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_onpc_name_edit.text_changed.connect(func(_t: String) -> void: _apply_story_object_npc_changes())
	name_row.add_child(nl)
	name_row.add_child(_onpc_name_edit)
	detail_vbox.add_child(name_row)

	var grp_row := HBoxContainer.new()
	grp_row.add_theme_constant_override("separation", 4)
	var gl := Label.new()
	gl.text = "Gruppe:"
	_onpc_group_edit = LineEdit.new()
	_onpc_group_edit.placeholder_text = "Optional (z. B. Schneeflocken)"
	_onpc_group_edit.tooltip_text = "Gleicher Gruppenname erlaubt es, mehrere ObjektNPCs in späteren Unterschritten gemeinsam auszublenden oder neu zu starten!"
	_onpc_group_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_onpc_group_edit.text_changed.connect(func(_t: String) -> void: _apply_story_object_npc_changes())
	grp_row.add_child(gl)
	grp_row.add_child(_onpc_group_edit)
	detail_vbox.add_child(grp_row)

	var layer_row := HBoxContainer.new()
	layer_row.add_theme_constant_override("separation", 4)
	var lyl := Label.new()
	lyl.text = "Ebene:"
	_onpc_layer_opt = OptionButton.new()
	_onpc_layer_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_onpc_layer_opt.tooltip_text = "Hinter Figuren = Boden/Schnee (NPCs laufen drüber); Vor Figuren = Wolken/Vögel/Vordergrund"
	for lo in ObjectNpcDocument.STORY_LAYER_OPTIONS:
		_onpc_layer_opt.add_item(str(lo["label"]))
		_onpc_layer_opt.set_item_metadata(_onpc_layer_opt.item_count - 1, int(lo["level"]))
	_onpc_layer_opt.item_selected.connect(func(_i: int) -> void: _apply_story_object_npc_changes())
	layer_row.add_child(lyl)
	layer_row.add_child(_onpc_layer_opt)
	detail_vbox.add_child(layer_row)

	var img_row := HBoxContainer.new()
	_onpc_frames_lbl = Label.new()
	_onpc_frames_lbl.text = "0 Bilder"
	_onpc_frames_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var add_img_b := Button.new()
	add_img_b.text = "+ Bilder (BMP/PNG/GIF)"
	add_img_b.pressed.connect(func() -> void: _onpc_img_dialog.popup_centered(Vector2i(760, 500)))
	img_row.add_child(_onpc_frames_lbl)
	img_row.add_child(add_img_b)
	detail_vbox.add_child(img_row)

	var int_row := HBoxContainer.new()
	var il := Label.new()
	il.text = "Bildwechsel (Sek.):"
	_onpc_interval_spin = SpinBox.new()
	_onpc_interval_spin.min_value = 0.04
	_onpc_interval_spin.max_value = 5.0
	_onpc_interval_spin.step = 0.04
	_onpc_interval_spin.value = 0.25
	_onpc_interval_spin.value_changed.connect(func(_v: float) -> void: _apply_story_object_npc_changes())
	int_row.add_child(il)
	int_row.add_child(_onpc_interval_spin)
	detail_vbox.add_child(int_row)

	_onpc_behavior_opt = OptionButton.new()
	for bopt in ObjectNpcDocument.BEHAVIORS:
		_onpc_behavior_opt.add_item(str(bopt["label"]))
		_onpc_behavior_opt.set_item_metadata(_onpc_behavior_opt.item_count - 1, str(bopt["id"]))
	_onpc_behavior_opt.item_selected.connect(func(_i: int) -> void: _apply_story_object_npc_changes())
	detail_vbox.add_child(_onpc_behavior_opt)

	var s_row := HBoxContainer.new()
	var sl := Label.new()
	sl.text = "Start X/Y:"
	_onpc_sx_spin = _make_coord_spin(ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X, 360.0)
	_onpc_sy_spin = _make_coord_spin(ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y, 220.0)
	s_row.add_child(sl)
	s_row.add_child(_onpc_sx_spin)
	s_row.add_child(_onpc_sy_spin)
	detail_vbox.add_child(s_row)

	var op_row := HBoxContainer.new()
	op_row.add_theme_constant_override("separation", 4)
	_onpc_start_preset_opt = OptionButton.new()
	_onpc_start_preset_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pr in ObjectNpcDocument.OFFSCREEN_START_PRESETS:
		_onpc_start_preset_opt.add_item(str(pr["label"]))
		_onpc_start_preset_opt.set_item_metadata(_onpc_start_preset_opt.item_count - 1, str(pr["id"]))
	_onpc_start_preset_opt.item_selected.connect(_on_story_onpc_start_preset_selected)
	var od_lbl := Label.new()
	od_lbl.text = "Verzög.:"
	_onpc_delay_spin = SpinBox.new()
	_onpc_delay_spin.min_value = 0.0
	_onpc_delay_spin.max_value = 30.0
	_onpc_delay_spin.step = 0.2
	_onpc_delay_spin.suffix = "s"
	_onpc_delay_spin.value = 0.0
	_onpc_delay_spin.value_changed.connect(func(_v: float) -> void: _apply_story_object_npc_changes())
	op_row.add_child(_onpc_start_preset_opt)
	op_row.add_child(od_lbl)
	op_row.add_child(_onpc_delay_spin)
	detail_vbox.add_child(op_row)

	var t_row := HBoxContainer.new()
	var tl := Label.new()
	tl.text = "Ziel X/Y:"
	_onpc_tx_spin = _make_coord_spin(ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X, 680.0)
	_onpc_ty_spin = _make_coord_spin(ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y, 120.0)
	t_row.add_child(tl)
	t_row.add_child(_onpc_tx_spin)
	t_row.add_child(_onpc_ty_spin)
	detail_vbox.add_child(t_row)

	# Wegpunkt-Profil & Pfad-Biegen (v2.0.8)
	var prof_row := HBoxContainer.new()
	prof_row.add_theme_constant_override("separation", 4)
	var plbl := Label.new()
	plbl.text = "Weg-Profil:"
	_onpc_path_profile_opt = OptionButton.new()
	_onpc_path_profile_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_onpc_path_profile_opt.item_selected.connect(_on_story_onpc_path_profile_selected)
	prof_row.add_child(plbl)
	prof_row.add_child(_onpc_path_profile_opt)
	detail_vbox.add_child(prof_row)

	var wp_row := HBoxContainer.new()
	wp_row.add_theme_constant_override("separation", 4)
	var add_wp_b := Button.new()
	add_wp_b.text = "+ Wegpunkt"
	add_wp_b.tooltip_text = "Fügt einen ziehbaren Zwischenpunkt auf der Pfadlinie ein (oder Doppelklick auf Linie)"
	add_wp_b.pressed.connect(_on_story_onpc_add_midpoint_waypoint)
	var clr_wp_b := Button.new()
	clr_wp_b.text = "Gerade"
	clr_wp_b.tooltip_text = "Alle Zwischenpunkte entfernen (wieder gerade Linie)"
	clr_wp_b.pressed.connect(_on_story_onpc_clear_waypoints)
	var save_wp_b := Button.new()
	save_wp_b.text = "💾 Profil"
	save_wp_b.tooltip_text = "Aktuelle Kurve als eigenes Weg-Profil für alle Projekte speichern"
	save_wp_b.pressed.connect(_on_request_save_custom_path_profile)
	wp_row.add_child(add_wp_b)
	wp_row.add_child(clr_wp_b)
	wp_row.add_child(save_wp_b)
	detail_vbox.add_child(wp_row)

	var sp_row := HBoxContainer.new()
	var spl := Label.new()
	spl.text = "Tempo:"
	_onpc_speed_spin = SpinBox.new()
	_onpc_speed_spin.min_value = 20.0
	_onpc_speed_spin.max_value = 1200.0
	_onpc_speed_spin.step = 10.0
	_onpc_speed_spin.value = 180.0
	_onpc_speed_spin.value_changed.connect(func(_v: float) -> void: _apply_story_object_npc_changes())
	_onpc_after_opt = OptionButton.new()
	_onpc_after_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for aopt in ObjectNpcDocument.AFTER_REACH_MODES:
		_onpc_after_opt.add_item(str(aopt["label"]))
		_onpc_after_opt.set_item_metadata(_onpc_after_opt.item_count - 1, str(aopt["id"]))
	_onpc_after_opt.item_selected.connect(func(_i: int) -> void: _apply_story_object_npc_changes())
	sp_row.add_child(spl)
	sp_row.add_child(_onpc_speed_spin)
	sp_row.add_child(_onpc_after_opt)
	detail_vbox.add_child(sp_row)

	var extra_row := HBoxContainer.new()
	extra_row.add_theme_constant_override("separation", 6)
	_onpc_persist_check = CheckBox.new()
	_onpc_persist_check.text = "In weiteren Unterschritten weiterlaufen"
	_onpc_persist_check.tooltip_text = "z. B. Schneeflocken ab 2.3 fallen auch in 2.4 nahtlos weiter!"
	_onpc_persist_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_onpc_persist_check.toggled.connect(func(_v: bool) -> void: _apply_story_object_npc_changes())
	var col_lbl := Label.new()
	col_lbl.text = "Farbe:"
	_onpc_text_color_btn = ColorPickerButton.new()
	_onpc_text_color_btn.color = Color.html("#67E8F9")
	_onpc_text_color_btn.custom_minimum_size = Vector2(34, 24)
	_onpc_text_color_btn.tooltip_text = "Dialog-Textfarbe für diesen ObjektNPC (z. B. fliegender Zauberstab / Sandwirbelwind)"
	_onpc_text_color_btn.color_changed.connect(func(_c: Color) -> void: _apply_story_object_npc_changes())
	extra_row.add_child(_onpc_persist_check)
	extra_row.add_child(col_lbl)
	extra_row.add_child(_onpc_text_color_btn)
	detail_vbox.add_child(extra_row)

	# Kompakter Wegpunkt-/Flug-Dialog-Baukasten auch für ObjektNPCs (v2.1.0!)
	_onpc_pdlg_ui = _build_point_dialog_editor_box("onpc")
	detail_vbox.add_child(_onpc_pdlg_ui["root"])

	# v2.1.3: Steuerung bestehender ObjektNPCs / Gruppen in späteren Unterschritten (liegen lassen / ausblenden / neu starten)
	_build_v213_onpc_controls_section()

	_onpc_img_dialog = FileDialog.new()
	_onpc_img_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	_onpc_img_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_onpc_img_dialog.filters = PackedStringArray(["*.png, *.bmp, *.gif ; Bilder & GIF-Animationen"])
	_onpc_img_dialog.files_selected.connect(_on_story_object_npc_files_selected)
	add_child(_onpc_img_dialog)


func _rebuild_all_path_profile_dropdowns() -> void:
	var all_p := ObjectNpcDocument.get_all_path_profiles()
	for opt in [_onpc_path_profile_opt, _actor_path_profile_opt, _sel_char_profile_opt]:
		if opt == null:
			continue
		var prev_id := str(opt.get_item_metadata(opt.selected)) if opt.selected >= 0 else "straight"
		opt.clear()
		for p in all_p:
			opt.add_item(str(p.get("label", p.get("id", ""))))
			opt.set_item_metadata(opt.item_count - 1, str(p.get("id", "straight")))
		_select_option_by_meta(opt, prev_id)


func _refresh_object_npc_library_dropdown() -> void:
	if _onpc_lib_opt == null or not ProjectManager.is_project_open:
		return
	var prev := str(_onpc_lib_opt.get_item_metadata(_onpc_lib_opt.selected)) if _onpc_lib_opt.selected >= 0 else ""
	_onpc_lib_opt.clear()
	var lib := ObjectNpcDocument.get_library(ProjectManager.current_bundle)
	if lib.is_empty():
		_onpc_lib_opt.add_item("(Werkzeuge → ObjektNPC noch leer)")
		_onpc_lib_opt.set_item_metadata(0, "")
		return
	for e in lib:
		if typeof(e) == TYPE_DICTIONARY:
			_onpc_lib_opt.add_item("🐦 %s (%d Bilder)" % [str(e.get("name", "ObjektNPC")), (e.get("frames", []) as Array).size()])
			_onpc_lib_opt.set_item_metadata(_onpc_lib_opt.item_count - 1, str(e.get("id", "")))
	if not prev.is_empty():
		_select_option_by_meta(_onpc_lib_opt, prev)


func _make_coord_spin(min_v: float, max_v: float, init_v: float) -> SpinBox:
	var sp := SpinBox.new()
	sp.min_value = min_v
	sp.max_value = max_v
	sp.step = 1.0
	sp.value = init_v
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.value_changed.connect(func(_v: float) -> void: _apply_story_object_npc_changes())
	return sp


func _on_story_onpc_start_preset_selected(idx: int) -> void:
	if _syncing or idx < 0:
		return
	var ref := _get_selected_story_onpc_ref()
	if ref.is_empty():
		return
	var preset_id := str(_onpc_start_preset_opt.get_item_metadata(idx))
	if preset_id == "inside":
		return
	var o: Dictionary = ref["entry"]
	var sp: Array = o.get("start_pos", [360.0, 220.0])
	var cur := Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(360.0, 220.0)
	var np := ObjectNpcDocument.compute_offscreen_start_point(preset_id, cur)
	_push_undo()
	_syncing = true
	_onpc_sx_spin.value = np.x
	_onpc_sy_spin.value = np.y
	_syncing = false
	_apply_story_object_npc_changes()
	info_label.text = "ObjektNPC-Startpunkt außerhalb des Bildschirms gesetzt (%d, %d)." % [int(np.x), int(np.y)]


func _get_story_object_npc_owner() -> Dictionary:
	var ms := _get_selected_main_step()
	var sub := _get_selected_substep()
	if not sub.is_empty():
		if not sub.has("object_npcs") or typeof(sub["object_npcs"]) != TYPE_ARRAY:
			sub["object_npcs"] = []
		return sub
	if not ms.is_empty():
		if not ms.has("object_npcs") or typeof(ms["object_npcs"]) != TYPE_ARRAY:
			ms["object_npcs"] = []
		return ms
	return {}


func _collect_visible_story_onpc_refs() -> Array[Dictionary]:
	## Sammelt alle sichtbaren ObjektNPCs des gewählten Haupt- und Unterschritts
	## (inkl. persist_across_substeps ObjektNPCs aus früheren Unterschritten derselben Szene, z. B. Schneeflocken!).
	var out: Array[Dictionary] = []
	var seen_ids: Dictionary = {}
	var ms := _get_selected_main_step()
	if not ms.is_empty():
		var arr1: Array = ms.get("object_npcs", [])
		for i in range(arr1.size()):
			if typeof(arr1[i]) == TYPE_DICTIONARY:
				var oid1 := str((arr1[i] as Dictionary).get("id", ""))
				seen_ids[oid1] = true
				out.append({"owner": ms, "index": i, "entry": arr1[i], "tag": "Szene"})
		if _selected_sub_idx > 0:
			var subs: Array = ms.get("substeps", [])
			for prev_si in range(mini(_selected_sub_idx, subs.size())):
				if typeof(subs[prev_si]) != TYPE_DICTIONARY:
					continue
				var prev_sub: Dictionary = subs[prev_si]
				var parr: Array = prev_sub.get("object_npcs", [])
				for pi in range(parr.size()):
					if typeof(parr[pi]) == TYPE_DICTIONARY and bool((parr[pi] as Dictionary).get("persist_across_substeps", false)):
						var poid := str((parr[pi] as Dictionary).get("id", ""))
						if not seen_ids.has(poid):
							seen_ids[poid] = true
							out.append({"owner": prev_sub, "index": pi, "entry": parr[pi], "tag": "↻ Weiter"})
	var sub := _get_selected_substep()
	if not sub.is_empty():
		var arr2: Array = sub.get("object_npcs", [])
		for i in range(arr2.size()):
			if typeof(arr2[i]) == TYPE_DICTIONARY:
				var oid2 := str((arr2[i] as Dictionary).get("id", ""))
				if not seen_ids.has(oid2):
					seen_ids[oid2] = true
					out.append({"owner": sub, "index": i, "entry": arr2[i], "tag": "Schritt"})
	return out


func _find_visible_story_onpc_ref(onpc_id: String) -> Dictionary:
	for r in _collect_visible_story_onpc_refs():
		if str(r["entry"].get("id", "")) == onpc_id:
			return r
	return {}


func _get_selected_story_onpc_ref() -> Dictionary:
	if _focus_kind != "onpc":
		return {}
	if _selected_onpc_idx >= 0 and _selected_onpc_idx < _onpc_row_refs.size():
		return _onpc_row_refs[_selected_onpc_idx]
	if not _selected_onpc_id.is_empty():
		return _find_visible_story_onpc_ref(_selected_onpc_id)
	return {}


func _refresh_story_object_npc_ui() -> void:
	if _onpc_list == null:
		return
	var prev_sync := _syncing
	_syncing = true
	_onpc_row_refs = _collect_visible_story_onpc_refs()
	_onpc_list.clear()
	var match_idx := -1
	for i in range(_onpc_row_refs.size()):
		var o: Dictionary = _onpc_row_refs[i]["entry"]
		ObjectNpcDocument.ensure_defaults(o)
		var oid := str(o.get("id", ""))
		var grp := str(o.get("group_name", "")).strip_edges()
		var g_tag := " [%s]" % grp if not grp.is_empty() else ""
		var l_tag := " ⬇" if int(o.get("layer_level", 4)) <= 3 else ""
		var d_tag := " 💬" if not (o.get("point_dialogs", {}) as Dictionary).is_empty() else ""
		var p_tag := " ↻" if bool(o.get("persist_across_substeps", false)) else ""
		_onpc_list.add_item("🐦 %s%s (%d Bilder%s%s%s)" % [str(o.get("name", "ObjektNPC")), g_tag, (o.get("frames", []) as Array).size(), l_tag, d_tag, p_tag])
		_onpc_list.set_item_metadata(i, oid)
		if _focus_kind == "onpc" and oid == _selected_onpc_id:
			match_idx = i
	# WICHTIG (v2.0.9): Niemals automatisch einen ObjektNPC fokussieren, wenn gerade eine Figur/NPC oder leere Fläche fokussiert ist!
	if _focus_kind == "onpc" and match_idx >= 0:
		_selected_onpc_idx = match_idx
		_selected_onpc_id = str(_onpc_row_refs[match_idx]["entry"].get("id", ""))
		_onpc_list.select(_selected_onpc_idx)
	else:
		_selected_onpc_idx = -1
		if _focus_kind == "onpc":
			_focus_kind = ""
			_selected_onpc_id = ""
		_onpc_list.deselect_all()
	_syncing = prev_sync
	_sync_selected_story_object_npc()


func _sync_selected_story_object_npc() -> void:
	var ref := _get_selected_story_onpc_ref()
	var has_sel := not ref.is_empty()
	for ctrl in [_onpc_name_edit, _onpc_group_edit, _onpc_layer_opt, _onpc_interval_spin, _onpc_behavior_opt, _onpc_path_profile_opt, _onpc_sx_spin, _onpc_sy_spin, _onpc_tx_spin, _onpc_ty_spin, _onpc_speed_spin, _onpc_after_opt, _onpc_start_preset_opt, _onpc_delay_spin, _onpc_persist_check, _onpc_text_color_btn]:
		if ctrl != null:
			ctrl.visible = has_sel
	_onpc_frames_lbl.visible = has_sel
	if _onpc_pdlg_ui.has("root"):
		(_onpc_pdlg_ui["root"] as Control).visible = has_sel
	if not has_sel:
		return
	var o: Dictionary = ref["entry"]
	ObjectNpcDocument.ensure_defaults(o)
	var prev_sync := _syncing
	_syncing = true
	_onpc_name_edit.text = str(o.get("name", "ObjektNPC"))
	if _onpc_group_edit != null and _onpc_group_edit.text != str(o.get("group_name", "")):
		_onpc_group_edit.text = str(o.get("group_name", ""))
	if _onpc_layer_opt != null:
		var lv := 2 if int(o.get("layer_level", 4)) <= 3 else 4
		_select_option_by_meta(_onpc_layer_opt, str(lv))
	_onpc_frames_lbl.text = "%d Bilder geladen" % (o.get("frames", []) as Array).size()
	_onpc_interval_spin.value = float(o.get("frame_interval_sec", 0.25))
	var beh := str(o.get("behavior", "animate_in_place"))
	_select_option_by_meta(_onpc_behavior_opt, beh)
	if _onpc_path_profile_opt != null:
		_select_option_by_meta(_onpc_path_profile_opt, str(o.get("path_profile", "straight")))
	var sp: Array = o.get("start_pos", [360.0, 220.0])
	var tp: Array = o.get("target_pos", [620.0, 140.0])
	var sv := Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(360.0, 220.0)
	var tv := Vector2(float(tp[0]), float(tp[1])) if tp.size() >= 2 else Vector2(620.0, 140.0)
	_onpc_sx_spin.value = sv.x
	_onpc_sy_spin.value = sv.y
	_onpc_tx_spin.value = tv.x
	_onpc_ty_spin.value = tv.y
	if _onpc_start_preset_opt != null:
		var pres := "left" if sv.x < 0.0 else ("right" if sv.x > 1024.0 else ("top" if sv.y < 0.0 else ("bottom" if sv.y > 768.0 else "inside")))
		_select_option_by_meta(_onpc_start_preset_opt, pres)
	if _onpc_delay_spin != null:
		_onpc_delay_spin.value = float(o.get("start_delay_sec", 0.0))
	if _onpc_persist_check != null:
		_onpc_persist_check.button_pressed = bool(o.get("persist_across_substeps", false))
	if _onpc_text_color_btn != null:
		_onpc_text_color_btn.color = Color.html(str(o.get("text_color", "#67E8F9")))
	_onpc_speed_spin.value = float(o.get("move_speed", 180.0))
	_select_option_by_meta(_onpc_after_opt, str(o.get("after_reach", "hide_at_target")))
	var wp_cnt := 0
	if beh == "move_to_target":
		var full_o := ObjectNpcDocument.build_full_path_points(sv, tv, str(o.get("path_profile", "straight")), o.get("waypoints", []))
		wp_cnt = maxi(0, full_o.size() - 2)
	_sync_point_dialog_ui("onpc", o.get("point_dialogs", {}), wp_cnt, beh == "move_to_target")
	_syncing = prev_sync


func _on_story_insert_library_object_npc() -> void:
	if _onpc_lib_opt == null or _onpc_lib_opt.selected < 0:
		return
	var tpl_id := str(_onpc_lib_opt.get_item_metadata(_onpc_lib_opt.selected))
	if tpl_id.is_empty():
		info_label.text = "Bitte lege zuerst unter „Werkzeuge → ObjektNPC“ mindestens einen ObjektNPC an."
		return
	var tpl := ObjectNpcDocument.find_library_entry(ProjectManager.current_bundle, tpl_id)
	var owner := _get_story_object_npc_owner()
	if tpl.is_empty() or owner.is_empty():
		return
	_push_undo()
	var created := ObjectNpcDocument.instantiate_from_library(tpl, Vector2(220.0, 220.0), "A")
	ObjectNpcDocument.sync_start_target_to_state_a(created)
	(owner["object_npcs"] as Array).append(created)
	_focus_object_npc(str(created["id"]))
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()
	info_label.text = "ObjektNPC „%s“ aus Bibliothek eingefügt – ziehe Start-, Ziel- oder Wegpunkte direkt mit der Maus!" % str(created["name"])


func _on_story_add_object_npc() -> void:
	var owner := _get_story_object_npc_owner()
	if owner.is_empty():
		return
	_push_undo()
	var arr: Array = owner["object_npcs"]
	var created := ObjectNpcDocument.create_object_npc("ObjektNPC %d" % (arr.size() + 1), Vector2(360.0, 200.0))
	ObjectNpcDocument.sync_start_target_to_state_a(created)
	arr.append(created)
	_focus_object_npc(str(created["id"]))
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _on_request_remove_story_object_npc() -> void:
	var ref := _get_selected_story_onpc_ref()
	if ref.is_empty():
		return
	var o: Dictionary = ref["entry"]
	_pending_remove_onpc_id = str(o.get("id", ""))
	if _confirm_remove_onpc_dlg != null:
		_confirm_remove_onpc_dlg.dialog_text = "Sind Sie sicher, dass Sie den ObjektNPC „%s“ aus diesem Abschnitt entfernen möchten?" % str(o.get("name", "ObjektNPC"))
		_confirm_remove_onpc_dlg.popup_centered()
	else:
		_confirm_remove_story_object_npc()


func _confirm_remove_story_object_npc() -> void:
	if _pending_remove_onpc_id.is_empty():
		return
	var ref := _find_visible_story_onpc_ref(_pending_remove_onpc_id)
	_pending_remove_onpc_id = ""
	if ref.is_empty():
		return
	_push_undo()
	var owner: Dictionary = ref["owner"]
	var arr: Array = owner.get("object_npcs", [])
	var idx := int(ref["index"])
	if idx >= 0 and idx < arr.size():
		arr.remove_at(idx)
	_clear_stage_focus()
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()
	info_label.text = "ObjektNPC wurde entfernt."


func _apply_story_object_npc_changes() -> void:
	if _syncing:
		return
	var ref := _get_selected_story_onpc_ref()
	if ref.is_empty():
		return
	var o: Dictionary = ref["entry"]
	o["name"] = _onpc_name_edit.text.strip_edges() if not _onpc_name_edit.text.strip_edges().is_empty() else "ObjektNPC"
	if _onpc_group_edit != null:
		o["group_name"] = _onpc_group_edit.text.strip_edges()
	if _onpc_layer_opt != null and _onpc_layer_opt.selected >= 0:
		o["layer_level"] = int(_onpc_layer_opt.get_item_metadata(_onpc_layer_opt.selected))
	o["frame_interval_sec"] = float(_onpc_interval_spin.value)
	if _onpc_behavior_opt.selected >= 0:
		o["behavior"] = str(_onpc_behavior_opt.get_item_metadata(_onpc_behavior_opt.selected))
	o["start_pos"] = [float(_onpc_sx_spin.value), float(_onpc_sy_spin.value)]
	o["target_pos"] = [float(_onpc_tx_spin.value), float(_onpc_ty_spin.value)]
	ObjectNpcDocument.sync_start_target_to_state_a(o)
	var prof := str(o.get("path_profile", "straight"))
	if prof != "straight" and prof != "custom":
		o["waypoints"] = ObjectNpcDocument.generate_profile_waypoints(
			Vector2(float(o["start_pos"][0]), float(o["start_pos"][1])),
			Vector2(float(o["target_pos"][0]), float(o["target_pos"][1])),
			prof
		)
	o["move_speed"] = float(_onpc_speed_spin.value)
	if _onpc_after_opt.selected >= 0:
		o["after_reach"] = str(_onpc_after_opt.get_item_metadata(_onpc_after_opt.selected))
	if _onpc_delay_spin != null:
		o["start_delay_sec"] = float(_onpc_delay_spin.value)
	if _onpc_persist_check != null:
		o["persist_across_substeps"] = _onpc_persist_check.button_pressed
	if _onpc_text_color_btn != null:
		o["text_color"] = "#" + _onpc_text_color_btn.color.to_html(false).to_upper()
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _on_story_onpc_path_profile_selected(idx: int) -> void:
	if _syncing or idx < 0:
		return
	var ref := _get_selected_story_onpc_ref()
	if ref.is_empty():
		return
	_push_undo()
	var o: Dictionary = ref["entry"]
	var pid := str(_onpc_path_profile_opt.get_item_metadata(idx))
	o["path_profile"] = pid
	var sp: Array = o.get("start_pos", [360.0, 220.0])
	var tp: Array = o.get("target_pos", [620.0, 140.0])
	var sv := Vector2(float(sp[0]), float(sp[1]))
	var tv := Vector2(float(tp[0]), float(tp[1]))
	if pid == "straight":
		o["waypoints"] = []
	elif pid != "custom":
		o["waypoints"] = ObjectNpcDocument.generate_profile_waypoints(sv, tv, pid)
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()
	info_label.text = "Weg-Profil „%s“ angewendet – ziehe die orangenen Punkte bei Bedarf beliebig weiter!" % _onpc_path_profile_opt.get_item_text(idx)


func _on_story_onpc_add_midpoint_waypoint() -> void:
	var ref := _get_selected_story_onpc_ref()
	if ref.is_empty():
		return
	_push_undo()
	var o: Dictionary = ref["entry"]
	var sp: Array = o.get("start_pos", [360.0, 220.0])
	var tp: Array = o.get("target_pos", [620.0, 140.0])
	var full := ObjectNpcDocument.build_full_path_points(Vector2(float(sp[0]), float(sp[1])), Vector2(float(tp[0]), float(tp[1])), str(o.get("path_profile", "straight")), o.get("waypoints", []))
	var mid := full[full.size() - 2].lerp(full[full.size() - 1], 0.5)
	ObjectNpcDocument.insert_waypoint_on_path(o, mid)
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()
	info_label.text = "Wegpunkt eingefügt – ziehe den orangenen Punkt direkt mit der Maus auf der Kulisse!"


func _on_story_onpc_clear_waypoints() -> void:
	var ref := _get_selected_story_onpc_ref()
	if ref.is_empty():
		return
	_push_undo()
	var o: Dictionary = ref["entry"]
	o["waypoints"] = []
	o["path_profile"] = "straight"
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _on_request_save_custom_path_profile() -> void:
	var ref := _get_selected_story_onpc_ref()
	if ref.is_empty():
		return
	var o: Dictionary = ref["entry"]
	var sp: Array = o.get("start_pos", [360.0, 220.0])
	var tp: Array = o.get("target_pos", [620.0, 140.0])
	var full := ObjectNpcDocument.build_full_path_points(Vector2(float(sp[0]), float(sp[1])), Vector2(float(tp[0]), float(tp[1])), str(o.get("path_profile", "straight")), o.get("waypoints", []))
	if full.size() <= 2:
		info_label.text = "Bitte zuerst mindestens einen Wegpunkt auf der Linie setzen (z. B. „+ Wegpunkt“ oder Doppelklick auf die Linie)."
		return
	_save_profile_target_kind = "onpc"
	_save_profile_name_edit.text = str(o.get("name", "Weg")) + "-Profil"
	_save_profile_dlg.popup_centered(Vector2i(420, 150))


func _confirm_save_custom_path_profile() -> void:
	if _save_profile_target_kind == "char":
		if _selected_char_id.is_empty():
			return
		var msub := _get_motion_substep(false)
		if msub.is_empty():
			return
		var start_v := _get_char_start_pos(_selected_char_id)
		var md := StorySequenceDocument.get_actor_motion(msub, _selected_char_id, start_v)
		var tp_c: Array = md.get("target_pos", [640.0, 580.0])
		var wps_c: Array = md.get("waypoints", [])
		if wps_c.is_empty():
			wps_c = ObjectNpcDocument.generate_profile_waypoints(start_v, Vector2(float(tp_c[0]), float(tp_c[1])), str(md.get("path_profile", "straight")))
		var res_c := ObjectNpcDocument.save_custom_path_profile(_save_profile_name_edit.text, start_v, Vector2(float(tp_c[0]), float(tp_c[1])), wps_c)
		if bool(res_c.get("ok", false)):
			md["path_profile"] = str(res_c["profile"]["id"])
			StorySequenceDocument.set_actor_motion(msub, _selected_char_id, md)
			_refresh_detail_and_preview()
			info_label.text = "Eigenes Weg-Profil „%s“ gespeichert!" % str(res_c["profile"]["name"])
		else:
			info_label.text = str(res_c.get("error", "Speichern fehlgeschlagen."))
		return

	var ref := _get_selected_story_onpc_ref()
	if ref.is_empty():
		return
	var o: Dictionary = ref["entry"]
	var sp: Array = o.get("start_pos", [360.0, 220.0])
	var tp: Array = o.get("target_pos", [620.0, 140.0])
	var wps: Array = o.get("waypoints", [])
	if wps.is_empty():
		wps = ObjectNpcDocument.generate_profile_waypoints(Vector2(float(sp[0]), float(sp[1])), Vector2(float(tp[0]), float(tp[1])), str(o.get("path_profile", "straight")))
	var res := ObjectNpcDocument.save_custom_path_profile(_save_profile_name_edit.text, Vector2(float(sp[0]), float(sp[1])), Vector2(float(tp[0]), float(tp[1])), wps)
	if bool(res.get("ok", false)):
		o["path_profile"] = str(res["profile"]["id"])
		_refresh_detail_and_preview()
		info_label.text = "Eigenes Weg-Profil „%s“ gespeichert und ab sofort für alle ObjektNPCs & Figuren verfügbar!" % str(res["profile"]["name"])
	else:
		info_label.text = str(res.get("error", "Speichern fehlgeschlagen."))


func _on_preview_object_npc_selected(onpc_id: String) -> void:
	_focus_object_npc(onpc_id)
	_refresh_detail_and_preview()


func _on_preview_object_npc_start_moved(onpc_id: String, new_pos: Vector2) -> void:
	var ref := _find_visible_story_onpc_ref(onpc_id)
	if ref.is_empty():
		return
	var o: Dictionary = ref["entry"]
	var rounded := Vector2(roundf(new_pos.x), roundf(new_pos.y))
	o["start_pos"] = [rounded.x, rounded.y]
	ObjectNpcDocument.sync_start_target_to_state_a(o)
	var prof := str(o.get("path_profile", "straight"))
	if prof != "straight" and prof != "custom":
		var tp: Array = o.get("target_pos", [620.0, 140.0])
		o["waypoints"] = ObjectNpcDocument.generate_profile_waypoints(rounded, Vector2(float(tp[0]), float(tp[1])), prof)
	_focus_object_npc(onpc_id)
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _on_preview_object_npc_target_moved(onpc_id: String, new_pos: Vector2) -> void:
	var ref := _find_visible_story_onpc_ref(onpc_id)
	if ref.is_empty():
		return
	var o: Dictionary = ref["entry"]
	var rounded := Vector2(roundf(new_pos.x), roundf(new_pos.y))
	o["target_pos"] = [rounded.x, rounded.y]
	ObjectNpcDocument.sync_start_target_to_state_a(o)
	var prof := str(o.get("path_profile", "straight"))
	if prof != "straight" and prof != "custom":
		var sp: Array = o.get("start_pos", [360.0, 220.0])
		o["waypoints"] = ObjectNpcDocument.generate_profile_waypoints(Vector2(float(sp[0]), float(sp[1])), rounded, prof)
	_focus_object_npc(onpc_id)
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _on_preview_object_npc_waypoint_moved(onpc_id: String, wp_idx: int, new_pos: Vector2) -> void:
	var ref := _find_visible_story_onpc_ref(onpc_id)
	if ref.is_empty():
		return
	var o: Dictionary = ref["entry"]
	var wps: Array = o.get("waypoints", [])
	if wps.is_empty():
		var sp: Array = o.get("start_pos", [360.0, 220.0])
		var tp: Array = o.get("target_pos", [620.0, 140.0])
		wps = ObjectNpcDocument.generate_profile_waypoints(Vector2(float(sp[0]), float(sp[1])), Vector2(float(tp[0]), float(tp[1])), str(o.get("path_profile", "straight")))
		o["waypoints"] = wps
	if wp_idx >= 0 and wp_idx < wps.size():
		wps[wp_idx] = [roundf(new_pos.x), roundf(new_pos.y)]
		o["path_profile"] = "custom"
		_focus_object_npc(onpc_id)
		ProjectManager.mark_dirty()
		_refresh_detail_and_preview()


func _on_preview_object_npc_waypoint_added(onpc_id: String, stage_pos: Vector2) -> void:
	var ref := _find_visible_story_onpc_ref(onpc_id)
	if ref.is_empty():
		return
	var o: Dictionary = ref["entry"]
	ObjectNpcDocument.insert_waypoint_on_path(o, stage_pos)
	_focus_object_npc(onpc_id)
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()
	info_label.text = "Neuer Wegpunkt auf der Linie von „%s“ eingefügt – ziehe ihn zum Biegen der Bahn!" % str(o.get("name", "ObjektNPC"))


func _on_preview_object_npc_waypoint_removed(onpc_id: String, wp_idx: int) -> void:
	var ref := _find_visible_story_onpc_ref(onpc_id)
	if ref.is_empty():
		return
	var o: Dictionary = ref["entry"]
	var wps: Array = o.get("waypoints", [])
	if wp_idx >= 0 and wp_idx < wps.size():
		wps.remove_at(wp_idx)
		o["path_profile"] = "straight" if wps.is_empty() else "custom"
		ProjectManager.mark_dirty()
		_refresh_detail_and_preview()


func _on_story_object_npc_files_selected(paths: PackedStringArray) -> void:
	var ref := _get_selected_story_onpc_ref()
	if ref.is_empty():
		return
	var o: Dictionary = ref["entry"]
	var pdir := ProjectManager.get_project_dir()
	var added := 0
	for p in paths:
		var imp := ObjectNpcDocument.import_media_as_frames(p, pdir)
		if bool(imp.get("ok", false)):
			for rel in imp.get("paths", []):
				(o["frames"] as Array).append(str(rel))
				added += 1
	if added > 0:
		ProjectManager.mark_dirty()
		stage_preview.invalidate_textures()
		_refresh_detail_and_preview()
		info_label.text = "%d Bild(er) zum ObjektNPC hinzugefügt." % added


# ==============================================================================
# v2.1.0: Einheitlicher Wegpunkt- & Startpunkt-Dialog-Baukasten
# (für Figuren, NPCs UND fliegende/schwebende ObjektNPCs in Prolog, Epilog & Zwischensequenzen!)
# ==============================================================================
func _build_point_dialog_editor_box(target_kind: String) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)

	var sep := HSeparator.new()
	box.add_child(sep)

	var hdr := Label.new()
	hdr.text = "💬 Dialoge an Start / Wegpunkten:" if target_kind == "char" else "💬 Dialoge an Start / Flugpunkten:"
	hdr.add_theme_color_override("font_color", Color("#7DD3FC"))
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hdr)

	var pt_row := HBoxContainer.new()
	pt_row.add_theme_constant_override("separation", 4)
	var pt_lbl := Label.new()
	pt_lbl.text = "Punkt:"
	var pt_opt := OptionButton.new()
	pt_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pt_opt.tooltip_text = "Wähle Start, einen Wegpunkt (P1, P2, …) oder Ziel – oder klicke den Punkt direkt in der Vorschau!"
	pt_opt.item_selected.connect(func(idx: int) -> void:
		if _syncing or idx < 0:
			return
		var pk := str(pt_opt.get_item_metadata(idx))
		if target_kind == "char":
			_char_dlg_point_key = pk
			_char_dlg_line_idx = -1
		else:
			_onpc_dlg_point_key = pk
			_onpc_dlg_line_idx = -1
		_refresh_detail_and_preview()
	)
	pt_row.add_child(pt_lbl)
	pt_row.add_child(pt_opt)
	box.add_child(pt_row)

	var line_list := ItemList.new()
	line_list.custom_minimum_size = Vector2(0, 62)
	line_list.item_selected.connect(func(idx: int) -> void:
		if _syncing:
			return
		if target_kind == "char":
			_char_dlg_line_idx = idx
		else:
			_onpc_dlg_line_idx = idx
		_sync_point_dialog_line_fields(target_kind)
	)
	box.add_child(line_list)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 4)
	var add_b := Button.new()
	add_b.text = "+ Zeile"
	add_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_b.pressed.connect(func() -> void: _on_pdlg_add_line(target_kind))
	var up_b := Button.new()
	up_b.text = "▲"
	up_b.pressed.connect(func() -> void: _on_pdlg_move_line(target_kind, -1))
	var dn_b := Button.new()
	dn_b.text = "▼"
	dn_b.pressed.connect(func() -> void: _on_pdlg_move_line(target_kind, 1))
	var del_b := Button.new()
	del_b.text = "✕"
	del_b.pressed.connect(func() -> void: _on_pdlg_remove_line(target_kind))
	btn_row.add_child(add_b)
	btn_row.add_child(up_b)
	btn_row.add_child(dn_b)
	btn_row.add_child(del_b)
	box.add_child(btn_row)

	var edit_box := VBoxContainer.new()
	edit_box.add_theme_constant_override("separation", 3)
	edit_box.visible = false

	var facing_opt: OptionButton = null
	if target_kind == "char":
		var fac_row := HBoxContainer.new()
		fac_row.add_theme_constant_override("separation", 4)
		var flbl := Label.new()
		flbl.text = "Blick:"
		facing_opt = OptionButton.new()
		facing_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for f in [["front", "Vorne"], ["back", "Hinten"], ["left", "Links"], ["right", "Rechts"]]:
			facing_opt.add_item(str(f[1]))
			facing_opt.set_item_metadata(facing_opt.item_count - 1, str(f[0]))
		facing_opt.item_selected.connect(func(_i: int) -> void: _apply_point_dialog_line_edit(target_kind))
		fac_row.add_child(flbl)
		fac_row.add_child(facing_opt)
		edit_box.add_child(fac_row)

	var time_row := HBoxContainer.new()
	time_row.add_theme_constant_override("separation", 4)
	var tlbl := Label.new()
	tlbl.text = "Zeit:"
	var dur_spin := SpinBox.new()
	dur_spin.min_value = 0.5
	dur_spin.max_value = 30.0
	dur_spin.step = 0.5
	dur_spin.suffix = "s"
	dur_spin.value = 3.0
	dur_spin.value_changed.connect(func(_v: float) -> void: _apply_point_dialog_line_edit(target_kind))
	var pause_chk := CheckBox.new()
	pause_chk.text = "Anhalten" if target_kind == "char" else "Am Punkt schweben"
	pause_chk.tooltip_text = "Angehakt = bleibt beim Sprechen an diesem Punkt stehen/schweben; Aus = spricht während des Laufens/Fliegens weiter!"
	pause_chk.button_pressed = true
	pause_chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pause_chk.toggled.connect(func(_v: bool) -> void: _apply_point_dialog_line_edit(target_kind))
	time_row.add_child(tlbl)
	time_row.add_child(dur_spin)
	time_row.add_child(pause_chk)
	edit_box.add_child(time_row)

	var font_row := HBoxContainer.new()
	font_row.add_theme_constant_override("separation", 4)
	var fn_lbl := Label.new()
	fn_lbl.text = "Schrift:"
	var font_opt := OptionButton.new()
	font_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	font_opt.tooltip_text = "Mit Maus drüberfahren oder Pfeiltasten Hoch/Runter zeigt die Schrift sofort live im Textfeld & direkt in der 1024×768-Kulisse!"
	font_opt.item_selected.connect(func(_i: int) -> void: _apply_point_dialog_line_edit(target_kind))
	var fsize_spin := SpinBox.new()
	fsize_spin.min_value = 0
	fsize_spin.max_value = 56
	fsize_spin.step = 1
	fsize_spin.value = 0
	fsize_spin.suffix = " px"
	fsize_spin.custom_minimum_size = Vector2(78, 0)
	fsize_spin.tooltip_text = "Schriftgröße dieser Dialogzeile (0 = Standardgröße der Figur, sonst 10–56 px)"
	fsize_spin.value_changed.connect(func(_v: float) -> void: _apply_point_dialog_line_edit(target_kind))
	font_row.add_child(fn_lbl)
	font_row.add_child(font_opt)
	font_row.add_child(fsize_spin)
	edit_box.add_child(font_row)

	var text_edit := LineEdit.new()
	text_edit.placeholder_text = "Dialogtext für diese Zeile …"
	text_edit.text_changed.connect(func(_t: String) -> void: _apply_point_dialog_line_edit(target_kind))
	edit_box.add_child(text_edit)

	var pos_row := HBoxContainer.new()
	pos_row.add_theme_constant_override("separation", 4)
	var pos_lbl := Label.new()
	pos_lbl.text = "Dialog-Pos.: Auto (über Kopf – in Kulisse ziehbar)"
	pos_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pos_lbl.clip_text = true
	var reset_pos_btn := Button.new()
	reset_pos_btn.text = "↺ Über Kopf"
	reset_pos_btn.tooltip_text = "Verschobenes Dialogfeld wieder automatisch über den Kopf setzen"
	reset_pos_btn.pressed.connect(func() -> void: _on_pdlg_reset_pos(target_kind))
	pos_row.add_child(pos_lbl)
	pos_row.add_child(reset_pos_btn)
	edit_box.add_child(pos_row)

	FontLivePreviewHelper.bind(
		font_opt,
		func(fid: String, _idx: int) -> void:
			_apply_pdlg_live_font(target_kind, fid)
			stage_preview.set_point_dialog_font_override(fid),
		func() -> void:
			var cur_fid := str(font_opt.get_item_metadata(font_opt.selected)) if font_opt.selected >= 0 else ""
			_apply_pdlg_live_font(target_kind, cur_fid)
			stage_preview.set_point_dialog_font_override("")
	)

	var voice_row := HBoxContainer.new()
	voice_row.add_theme_constant_override("separation", 4)
	var vlbl := Label.new()
	vlbl.text = "Sprache:"
	var voice_ed := LineEdit.new()
	voice_ed.placeholder_text = "Optional (MP3/OGG/WAV)"
	voice_ed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	voice_ed.text_changed.connect(func(_t: String) -> void: _apply_point_dialog_line_edit(target_kind))
	var vb_btn := Button.new()
	vb_btn.text = "…"
	vb_btn.pressed.connect(func() -> void: _open_audio_picker("char_point_voice" if target_kind == "char" else "onpc_point_voice"))
	voice_row.add_child(vlbl)
	voice_row.add_child(voice_ed)
	voice_row.add_child(vb_btn)
	edit_box.add_child(voice_row)

	box.add_child(edit_box)
	var ui_dict := {
		"root": box,
		"point_opt": pt_opt,
		"line_list": line_list,
		"edit_box": edit_box,
		"facing_opt": facing_opt,
		"dur_spin": dur_spin,
		"pause_chk": pause_chk,
		"font_opt": font_opt,
		"font_size_spin": fsize_spin,
		"pos_lbl": pos_lbl,
		"reset_pos_btn": reset_pos_btn,
		"text_edit": text_edit,
		"voice_edit": voice_ed,
	}
	_populate_single_pdlg_font_opt(font_opt, ProjectManager.current_bundle if ProjectManager.is_project_open else {})
	return ui_dict


func _populate_single_pdlg_font_opt(font_opt: OptionButton, bundle: Dictionary) -> void:
	if font_opt == null:
		return
	var prev_id := str(font_opt.get_item_metadata(font_opt.selected)) if font_opt.selected >= 0 else ""
	font_opt.clear()
	font_opt.add_item("(Standard der Figur)")
	font_opt.set_item_metadata(0, "")
	for fe in FontManager.get_all_fonts(bundle):
		var idx := font_opt.item_count
		var cat_lbl := FontManager.get_category_label(str(fe.get("category", "")))
		font_opt.add_item("[%s] %s" % [cat_lbl, str(fe["name"])] if not cat_lbl.is_empty() else str(fe["name"]))
		font_opt.set_item_metadata(idx, str(fe["id"]))
	_select_option_by_meta(font_opt, prev_id)


func _refresh_pdlg_font_dropdowns(bundle: Dictionary) -> void:
	for ui in [_char_pdlg_ui, _onpc_pdlg_ui]:
		if not ui.is_empty() and ui.has("font_opt"):
			_populate_single_pdlg_font_opt(ui["font_opt"] as OptionButton, bundle)
	if _ftxt_font_opt != null:
		var prev_ft := str(_ftxt_font_opt.get_item_metadata(_ftxt_font_opt.selected)) if _ftxt_font_opt.selected >= 0 else FontManager.DEFAULT_DIALOG_FONT_ID
		_ftxt_font_opt.clear()
		for fe in FontManager.get_all_fonts(bundle):
			var idx := _ftxt_font_opt.item_count
			var cat_lbl := FontManager.get_category_label(str(fe.get("category", "")))
			_ftxt_font_opt.add_item("[%s] %s" % [cat_lbl, str(fe["name"])] if not cat_lbl.is_empty() else str(fe["name"]))
			_ftxt_font_opt.set_item_metadata(idx, str(fe["id"]))
		_select_option_by_meta(_ftxt_font_opt, prev_ft)


func _resolve_pdlg_fallback_font_id(target_kind: String) -> String:
	var bundle := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
	if not bundle.is_empty():
		if target_kind == "char" and not _selected_char_id.is_empty():
			var ch := CharacterDocument.find_character(bundle, _selected_char_id)
			var cfid := str(ch.get("dialog_font_id", "")).strip_edges()
			if not cfid.is_empty():
				return cfid
		var st := UiStyleDocument.get_active_style(bundle)
		return str(st.get("dialog_font_id", FontManager.DEFAULT_DIALOG_FONT_ID))
	return FontManager.DEFAULT_DIALOG_FONT_ID


func _apply_pdlg_live_font(target_kind: String, font_id_override: String) -> void:
	var ui := _get_pdlg_state_ui(target_kind)
	if ui.is_empty() or not ui.has("text_edit"):
		return
	var bundle := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
	var fb := _resolve_pdlg_fallback_font_id(target_kind)
	FontLivePreviewHelper.apply_font_to_control(ui["text_edit"] as Control, font_id_override, bundle, fb)


func _resolve_point_anchor_pos(target_kind: String, point_key: String) -> Vector2:
	if target_kind == "char" and not _selected_char_id.is_empty():
		var start_p := _get_char_start_pos(_selected_char_id)
		var msub := _get_motion_substep(false)
		if msub.is_empty() or point_key == "start":
			return start_p
		var md := StorySequenceDocument.get_actor_motion(msub, _selected_char_id, start_p)
		var tpa: Array = md.get("target_pos", [start_p.x, start_p.y])
		var tgt_p := Vector2(float(tpa[0]), float(tpa[1])) if tpa.size() >= 2 else start_p
		if point_key == "target":
			return tgt_p
		if point_key.begins_with("wp_"):
			var wi := int(point_key.substr(3))
			var pts := ObjectNpcDocument.build_full_path_points(start_p, tgt_p, str(md.get("path_profile", "straight")), md.get("waypoints", []))
			if wi + 1 >= 0 and wi + 1 < pts.size():
				return pts[wi + 1]
		return start_p
	if target_kind == "onpc":
		var ref := _get_selected_story_onpc_ref()
		if ref.is_empty():
			return Vector2(512.0, 300.0)
		var o: Dictionary = ref["entry"]
		var osp: Array = o.get("start_pos", [360.0, 220.0])
		var otp: Array = o.get("target_pos", [620.0, 140.0])
		var sv := Vector2(float(osp[0]), float(osp[1])) if osp.size() >= 2 else Vector2(360.0, 220.0)
		var tv := Vector2(float(otp[0]), float(otp[1])) if otp.size() >= 2 else Vector2(620.0, 140.0)
		if point_key == "start":
			return sv
		if point_key == "target":
			return tv
		if point_key.begins_with("wp_"):
			var wi := int(point_key.substr(3))
			var pts := ObjectNpcDocument.build_full_path_points(sv, tv, str(o.get("path_profile", "straight")), o.get("waypoints", []))
			if wi + 1 >= 0 and wi + 1 < pts.size():
				return pts[wi + 1]
		return sv
	return Vector2(512.0, 480.0)


func _sync_stage_point_dialog_preview() -> void:
	if stage_preview == null:
		return
	var target_kind := _focus_kind
	if target_kind != "char" and target_kind != "onpc":
		stage_preview.set_preview_point_dialog({})
		return
	var pmap := _read_point_dialogs_map(target_kind)
	var pk := _get_pdlg_point_key(target_kind)
	var lines: Array = pmap.get(pk, []) if pmap.has(pk) else []
	var idx := _get_pdlg_line_idx(target_kind)
	if idx < 0 or idx >= lines.size():
		stage_preview.set_preview_point_dialog({})
		return
	var ln: Dictionary = lines[idx]
	var txt := str(ln.get("text", "")).strip_edges()
	if txt.is_empty():
		stage_preview.set_preview_point_dialog({})
		return
	var bundle := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
	var owner_id := _selected_char_id if target_kind == "char" else _selected_onpc_id
	var owner_name := "Figur"
	var col := str(ln.get("text_color", "")).strip_edges()
	var out_col := "#000000"
	var out_sz := 3
	var fsize := int(ln.get("font_size", 0))
	if target_kind == "char" and not _selected_char_id.is_empty():
		var ch := CharacterDocument.find_character(bundle, _selected_char_id)
		if not ch.is_empty():
			owner_name = str(ch.get("name", "Figur"))
			if col.is_empty():
				col = str(ch.get("text_color", "#FFF1A8"))
			if fsize <= 0:
				fsize = int(ch.get("dialog_font_size", 20))
			out_col = str(ch.get("outline_color", "#000000"))
			out_sz = int(ch.get("outline_size", 3))
	elif target_kind == "onpc":
		var ref := _get_selected_story_onpc_ref()
		if not ref.is_empty():
			var o: Dictionary = ref["entry"]
			owner_name = str(o.get("name", "ObjektNPC"))
			if col.is_empty():
				col = str(o.get("text_color", "#67E8F9"))
		if fsize <= 0:
			fsize = 19
	if col.is_empty():
		col = "#FFF1A8"
	if fsize <= 0:
		fsize = 20
	var raw_cpos: Variant = ln.get("custom_pos", [])
	var cpos: Array = raw_cpos if (typeof(raw_cpos) == TYPE_ARRAY and (raw_cpos as Array).size() >= 2) else []
	stage_preview.set_preview_point_dialog({
		"kind": target_kind,
		"owner_id": owner_id,
		"name": owner_name,
		"point_key": pk,
		"line_idx": idx,
		"anchor_pos": _resolve_point_anchor_pos(target_kind, pk),
		"custom_pos": cpos,
		"text": txt,
		"font_id": str(ln.get("font_id", "")).strip_edges(),
		"fallback_font_id": _resolve_pdlg_fallback_font_id(target_kind),
		"font_size": clampi(fsize, 10, 56),
		"color": col,
		"outline_color": out_col,
		"outline_size": out_sz,
	})


func _on_preview_point_dialog_dragged(new_pos: Vector2) -> void:
	var target_kind := _focus_kind
	if target_kind != "char" and target_kind != "onpc":
		return
	var pmap := _read_point_dialogs_map(target_kind)
	var pk := _get_pdlg_point_key(target_kind)
	var lines: Array = pmap.get(pk, []) if pmap.has(pk) else []
	var idx := _get_pdlg_line_idx(target_kind)
	if idx < 0 or idx >= lines.size():
		return
	var ln: Dictionary = lines[idx]
	ln["custom_pos"] = [roundf(new_pos.x), roundf(new_pos.y)]
	lines[idx] = ln
	pmap[pk] = lines
	_write_point_dialogs_map(target_kind, pmap)
	var ui := _get_pdlg_state_ui(target_kind)
	if ui.has("pos_lbl") and ui["pos_lbl"] != null:
		(ui["pos_lbl"] as Label).text = "Dialog-Pos.: %d, %d (frei)" % [int(roundf(new_pos.x)), int(roundf(new_pos.y))]
	_sync_stage_point_dialog_preview()


func _on_pdlg_reset_pos(target_kind: String) -> void:
	var pmap := _read_point_dialogs_map(target_kind)
	var pk := _get_pdlg_point_key(target_kind)
	var lines: Array = pmap.get(pk, []) if pmap.has(pk) else []
	var idx := _get_pdlg_line_idx(target_kind)
	if idx < 0 or idx >= lines.size():
		return
	_push_undo()
	var ln: Dictionary = lines[idx]
	ln["custom_pos"] = []
	lines[idx] = ln
	pmap[pk] = lines
	_write_point_dialogs_map(target_kind, pmap)
	_sync_point_dialog_line_fields(target_kind)


func _get_pdlg_state_ui(target_kind: String) -> Dictionary:
	return _char_pdlg_ui if target_kind == "char" else _onpc_pdlg_ui


func _get_pdlg_point_key(target_kind: String) -> String:
	return _char_dlg_point_key if target_kind == "char" else _onpc_dlg_point_key


func _get_pdlg_line_idx(target_kind: String) -> int:
	return _char_dlg_line_idx if target_kind == "char" else _onpc_dlg_line_idx


func _set_pdlg_line_idx(target_kind: String, idx: int) -> void:
	if target_kind == "char":
		_char_dlg_line_idx = idx
	else:
		_onpc_dlg_line_idx = idx


func _read_point_dialogs_map(target_kind: String) -> Dictionary:
	if target_kind == "char":
		if _focus_kind != "char" or _selected_char_id.is_empty():
			return {}
		var msub := _get_motion_substep(false)
		if msub.is_empty():
			return {}
		var md := StorySequenceDocument.get_actor_motion(msub, _selected_char_id, _get_char_start_pos(_selected_char_id))
		return ObjectNpcDocument.normalize_point_dialogs(md.get("point_dialogs", {}))
	var ref := _get_selected_story_onpc_ref()
	if ref.is_empty():
		return {}
	return ObjectNpcDocument.normalize_point_dialogs((ref["entry"] as Dictionary).get("point_dialogs", {}))


func _write_point_dialogs_map(target_kind: String, pmap: Dictionary) -> void:
	var clean := ObjectNpcDocument.normalize_point_dialogs(pmap)
	if target_kind == "char":
		if _focus_kind != "char" or _selected_char_id.is_empty():
			return
		var msub := _get_motion_substep(true)
		if msub.is_empty():
			return
		var md := StorySequenceDocument.get_actor_motion(msub, _selected_char_id, _get_char_start_pos(_selected_char_id))
		md["point_dialogs"] = clean
		StorySequenceDocument.set_actor_motion(msub, _selected_char_id, md)
	else:
		var ref := _get_selected_story_onpc_ref()
		if ref.is_empty():
			return
		(ref["entry"] as Dictionary)["point_dialogs"] = clean
	StorySequenceDocument.sync_legacy_steps_mirror(_get_active_sequence())
	ProjectManager.mark_dirty()


func _sync_point_dialog_ui(target_kind: String, raw_pmap: Variant, waypoint_count: int, include_target: bool) -> void:
	var ui := _get_pdlg_state_ui(target_kind)
	if ui.is_empty():
		return
	var pmap := ObjectNpcDocument.normalize_point_dialogs(raw_pmap)
	var keys: Array[String] = ["start"]
	if include_target:
		keys = ObjectNpcDocument.get_point_keys_for_waypoint_count(waypoint_count)
	var cur_key := _get_pdlg_point_key(target_kind)
	if not (cur_key in keys):
		cur_key = "start"
		if target_kind == "char":
			_char_dlg_point_key = cur_key
		else:
			_onpc_dlg_point_key = cur_key

	var prev_sync := _syncing
	_syncing = true
	var pt_opt: OptionButton = ui["point_opt"]
	pt_opt.clear()
	for k in keys:
		var cnt := (pmap.get(k, []) as Array).size() if pmap.has(k) else 0
		var lbl := ObjectNpcDocument.get_point_label(k)
		if cnt > 0:
			lbl += " (💬%d)" % cnt
		pt_opt.add_item(lbl)
		pt_opt.set_item_metadata(pt_opt.item_count - 1, k)
	_select_option_by_meta(pt_opt, cur_key)

	var line_list: ItemList = ui["line_list"]
	line_list.clear()
	var lines: Array = pmap.get(cur_key, []) if pmap.has(cur_key) else []
	for i in range(lines.size()):
		var ln: Dictionary = lines[i]
		var txt := str(ln.get("text", "")).strip_edges()
		if txt.length() > 24:
			txt = txt.substr(0, 24) + "…"
		var fac_lbl := ""
		if target_kind == "char":
			fac_lbl = str({"front": "Vorne", "back": "Hinten", "left": "Links", "right": "Rechts"}.get(str(ln.get("facing", "front")), "Vorne")) + " · "
		var pause_lbl := "" if bool(ln.get("pause_movement", true)) else " [weiterfliegen]"
		line_list.add_item("%d. [%s%.1fs]%s %s" % [i + 1, fac_lbl, float(ln.get("duration_sec", 3.0)), pause_lbl, txt if not txt.is_empty() else "(leer)"])

	var sel_idx := _get_pdlg_line_idx(target_kind)
	if lines.is_empty():
		sel_idx = -1
	else:
		sel_idx = clampi(sel_idx if sel_idx >= 0 else 0, 0, lines.size() - 1)
		line_list.select(sel_idx)
	_set_pdlg_line_idx(target_kind, sel_idx)
	_syncing = prev_sync
	_sync_point_dialog_line_fields(target_kind)


func _sync_point_dialog_line_fields(target_kind: String) -> void:
	var ui := _get_pdlg_state_ui(target_kind)
	if ui.is_empty():
		return
	var pmap := _read_point_dialogs_map(target_kind)
	var pk := _get_pdlg_point_key(target_kind)
	var lines: Array = pmap.get(pk, []) if pmap.has(pk) else []
	var idx := _get_pdlg_line_idx(target_kind)
	var edit_box: Control = ui["edit_box"]
	if idx < 0 or idx >= lines.size():
		edit_box.visible = false
		if _focus_kind == target_kind:
			_sync_stage_point_dialog_preview()
			if target_kind == "char":
				_sync_stage_live_character_facing()
		return
	edit_box.visible = true
	var ln: Dictionary = lines[idx]
	var prev_sync := _syncing
	_syncing = true
	if ui["facing_opt"] != null:
		_select_option_by_meta(ui["facing_opt"] as OptionButton, str(ln.get("facing", "front")))
	(ui["dur_spin"] as SpinBox).value = float(ln.get("duration_sec", 3.0))
	(ui["pause_chk"] as CheckBox).button_pressed = bool(ln.get("pause_movement", true))
	var lf_id := str(ln.get("font_id", ""))
	if ui.has("font_opt") and ui["font_opt"] != null:
		_select_option_by_meta(ui["font_opt"] as OptionButton, lf_id)
	if ui.has("font_size_spin") and ui["font_size_spin"] != null:
		(ui["font_size_spin"] as SpinBox).value = int(ln.get("font_size", 0))
	if ui.has("pos_lbl") and ui["pos_lbl"] != null:
		var cpos_v: Variant = ln.get("custom_pos", [])
		if typeof(cpos_v) == TYPE_ARRAY and (cpos_v as Array).size() >= 2:
			(ui["pos_lbl"] as Label).text = "Dialog-Pos.: %d, %d (frei)" % [int(roundf(float(cpos_v[0]))), int(roundf(float(cpos_v[1])))]
		else:
			(ui["pos_lbl"] as Label).text = "Dialog-Pos.: Auto (über Kopf – ziehbar)"
	var te: LineEdit = ui["text_edit"]
	if te.text != str(ln.get("text", "")):
		te.text = str(ln.get("text", ""))
	var ve: LineEdit = ui["voice_edit"]
	if ve.text != str(ln.get("voice_file", "")):
		ve.text = str(ln.get("voice_file", ""))
	_syncing = prev_sync
	_apply_pdlg_live_font(target_kind, lf_id)
	stage_preview.set_point_dialog_font_override("")
	if _focus_kind == target_kind:
		_sync_stage_point_dialog_preview()
		if target_kind == "char":
			_sync_stage_live_character_facing()


func _on_pdlg_add_line(target_kind: String) -> void:
	_push_undo()
	var pmap := _read_point_dialogs_map(target_kind)
	var pk := _get_pdlg_point_key(target_kind)
	var lines: Array = pmap.get(pk, []) if pmap.has(pk) else []
	var new_ln := ObjectNpcDocument.create_point_dialog_line("Neuer Satz …", "front", 3.0, "", true)
	lines.append(new_ln)
	pmap[pk] = lines
	_set_pdlg_line_idx(target_kind, lines.size() - 1)
	_write_point_dialogs_map(target_kind, pmap)
	_refresh_detail_and_preview()


func _on_pdlg_move_line(target_kind: String, delta: int) -> void:
	var pmap := _read_point_dialogs_map(target_kind)
	var pk := _get_pdlg_point_key(target_kind)
	var lines: Array = pmap.get(pk, []) if pmap.has(pk) else []
	var idx := _get_pdlg_line_idx(target_kind)
	var tgt := idx + delta
	if idx < 0 or idx >= lines.size() or tgt < 0 or tgt >= lines.size():
		return
	_push_undo()
	var item: Variant = lines[idx]
	lines.remove_at(idx)
	lines.insert(tgt, item)
	pmap[pk] = lines
	_set_pdlg_line_idx(target_kind, tgt)
	_write_point_dialogs_map(target_kind, pmap)
	_refresh_detail_and_preview()


func _on_pdlg_remove_line(target_kind: String) -> void:
	var pmap := _read_point_dialogs_map(target_kind)
	var pk := _get_pdlg_point_key(target_kind)
	var lines: Array = pmap.get(pk, []) if pmap.has(pk) else []
	var idx := _get_pdlg_line_idx(target_kind)
	if idx < 0 or idx >= lines.size():
		return
	_push_undo()
	lines.remove_at(idx)
	if lines.is_empty():
		pmap.erase(pk)
		_set_pdlg_line_idx(target_kind, -1)
	else:
		pmap[pk] = lines
		_set_pdlg_line_idx(target_kind, mini(idx, lines.size() - 1))
	_write_point_dialogs_map(target_kind, pmap)
	_refresh_detail_and_preview()


func _apply_point_dialog_line_edit(target_kind: String) -> void:
	if _syncing:
		return
	var ui := _get_pdlg_state_ui(target_kind)
	var pmap := _read_point_dialogs_map(target_kind)
	var pk := _get_pdlg_point_key(target_kind)
	var lines: Array = pmap.get(pk, []) if pmap.has(pk) else []
	var idx := _get_pdlg_line_idx(target_kind)
	if idx < 0 or idx >= lines.size():
		return
	var ln: Dictionary = lines[idx]
	ln["text"] = (ui["text_edit"] as LineEdit).text
	ln["duration_sec"] = float((ui["dur_spin"] as SpinBox).value)
	ln["pause_movement"] = (ui["pause_chk"] as CheckBox).button_pressed
	ln["voice_file"] = (ui["voice_edit"] as LineEdit).text.strip_edges()
	var lf_id := ""
	if ui.has("font_opt") and ui["font_opt"] != null:
		var fopt: OptionButton = ui["font_opt"]
		if fopt.selected >= 0:
			lf_id = str(fopt.get_item_metadata(fopt.selected))
	ln["font_id"] = lf_id
	if ui.has("font_size_spin") and ui["font_size_spin"] != null:
		var fsv := int((ui["font_size_spin"] as SpinBox).value)
		ln["font_size"] = clampi(fsv, 10, 56) if fsv > 0 else 0
	_apply_pdlg_live_font(target_kind, lf_id)
	stage_preview.set_point_dialog_font_override("")
	if ui["facing_opt"] != null:
		var fo: OptionButton = ui["facing_opt"]
		if fo.selected >= 0:
			ln["facing"] = str(fo.get_item_metadata(fo.selected))
	lines[idx] = ln
	pmap[pk] = lines
	_write_point_dialogs_map(target_kind, pmap)
	var line_list: ItemList = ui["line_list"]
	if idx >= 0 and idx < line_list.item_count:
		var txt := str(ln.get("text", "")).strip_edges()
		if txt.length() > 24:
			txt = txt.substr(0, 24) + "…"
		var fac_lbl := ""
		if target_kind == "char":
			fac_lbl = str({"front": "Vorne", "back": "Hinten", "left": "Links", "right": "Rechts"}.get(str(ln.get("facing", "front")), "Vorne")) + " · "
		var pause_lbl := "" if bool(ln.get("pause_movement", true)) else " [weiterfliegen]"
		line_list.set_item_text(idx, "%d. [%s%.1fs]%s %s" % [idx + 1, fac_lbl, float(ln.get("duration_sec", 3.0)), pause_lbl, txt if not txt.is_empty() else "(leer)"])
	_sync_stage_point_dialog_preview()
	if target_kind == "char":
		_sync_stage_live_character_facing()
	stage_preview.queue_redraw()


# ==============================================================================
# v2.1.3: Fenster-Profile (*X3), Live-Blickrichtung, Freie Szenen-Textfelder (max 5)
# & Steuerung bestehender/dauerhafter ObjektNPCs pro Unterschritt
# ==============================================================================
func refresh_window_profile_dropdown(select_id: String = "", store_path: String = "") -> void:
	if window_profile_option == null:
		return
	var target := select_id if not select_id.is_empty() else StoryWindowProfiles.get_active_profile_id(store_path)
	var prev_sync := _syncing
	_syncing = true
	window_profile_option.clear()
	for pid in StoryWindowProfiles.PROFILE_IDS:
		window_profile_option.add_item(StoryWindowProfiles.get_profile_display_label(pid, store_path))
		window_profile_option.set_item_metadata(window_profile_option.item_count - 1, pid)
	_select_option_by_meta(window_profile_option, target)
	_syncing = prev_sync


func _get_live_preview_facing_for_char(cid: String, default_facing: String, motion_map: Dictionary) -> String:
	var fac := default_facing if default_facing in ["front", "back", "left", "right"] else "front"
	if motion_map.has(cid) and str(motion_map[cid].get("action", "none")) == "stand_look":
		var mf := str(motion_map[cid].get("facing", fac))
		if mf in ["front", "back", "left", "right"]:
			fac = mf
	if _focus_kind == "char" and cid == _selected_char_id and not cid.is_empty():
		var pmap := _read_point_dialogs_map("char")
		var lines: Array = pmap.get(_char_dlg_point_key, []) if pmap.has(_char_dlg_point_key) else []
		if _char_dlg_line_idx >= 0 and _char_dlg_line_idx < lines.size():
			var ln: Dictionary = lines[_char_dlg_line_idx]
			var lf := str(ln.get("facing", ""))
			if lf in ["front", "back", "left", "right"]:
				return lf
	return fac


func _sync_stage_live_character_facing() -> void:
	if stage_preview == null or _focus_kind != "char" or _selected_char_id.is_empty():
		return
	var msub := _get_motion_substep(false)
	var motion_map := StorySequenceDocument.get_substep_actor_motions(msub) if not msub.is_empty() else {}
	var base_fac := "front"
	for sc in stage_preview.scene_characters:
		if typeof(sc) == TYPE_DICTIONARY and str(sc.get("character_id", "")) == _selected_char_id:
			base_fac = str(sc.get("start_facing", "front"))
			break
	var live_fac := _get_live_preview_facing_for_char(_selected_char_id, base_fac, motion_map)
	stage_preview.set_character_live_facing(_selected_char_id, live_fac)


# --- Bis zu 5 freie Szenen-/Ereignis-/Off-Stimmen-Textfelder (v2.1.3) ---
func _build_v213_free_scene_texts_section() -> void:
	if sub_sec_box == null:
		return
	_ftxt_box = VBoxContainer.new()
	_ftxt_box.add_theme_constant_override("separation", 4)
	_ftxt_box.add_child(HSeparator.new())

	var hdr := Label.new()
	hdr.text = "✦ Freie Szenen-Textfelder (max. 5 – Effekte / Off-Stimmen)"
	hdr.add_theme_color_override("font_color", Color("#E9D5FF"))
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ftxt_box.add_child(hdr)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 4)
	_ftxt_add_btn = Button.new()
	_ftxt_add_btn.text = "+ Szenen-Textfeld (max. 5)"
	_ftxt_add_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ftxt_add_btn.pressed.connect(_on_add_free_scene_text)
	var del_b := Button.new()
	del_b.text = "✕"
	del_b.tooltip_text = "Markiertes Szenen-Textfeld entfernen"
	del_b.pressed.connect(_on_remove_free_scene_text)
	btn_row.add_child(_ftxt_add_btn)
	btn_row.add_child(del_b)
	_ftxt_box.add_child(btn_row)

	_ftxt_list = ItemList.new()
	_ftxt_list.custom_minimum_size = Vector2(0, 62)
	_ftxt_list.item_selected.connect(func(idx: int) -> void:
		if _syncing:
			return
		_selected_ftxt_idx = idx
		stage_preview.set_selected_free_text_idx(idx)
		_sync_selected_free_scene_text()
	)
	_ftxt_box.add_child(_ftxt_list)

	_ftxt_edit_box = VBoxContainer.new()
	_ftxt_edit_box.add_theme_constant_override("separation", 4)
	_ftxt_edit_box.visible = false

	_ftxt_text_edit = TextEdit.new()
	_ftxt_text_edit.custom_minimum_size = Vector2(0, 48)
	_ftxt_text_edit.placeholder_text = "z. B. * * DOING * * oder Stimme aus dem Nebenzimmer …"
	_ftxt_text_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_ftxt_text_edit.text_changed.connect(_apply_free_scene_text_changes)
	_ftxt_edit_box.add_child(_ftxt_text_edit)

	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 4)
	var fl := Label.new()
	fl.text = "Schrift:"
	_ftxt_font_opt = OptionButton.new()
	_ftxt_font_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ftxt_font_opt.tooltip_text = "Maus drüberfahren oder Pfeiltasten zeigt Schrift sofort live im Textfeld & auf der Kulisse!"
	_ftxt_font_opt.item_selected.connect(func(_i: int) -> void: _apply_free_scene_text_changes())
	_ftxt_size_spin = SpinBox.new()
	_ftxt_size_spin.min_value = 10
	_ftxt_size_spin.max_value = 64
	_ftxt_size_spin.value = 24
	_ftxt_size_spin.suffix = " px"
	_ftxt_size_spin.custom_minimum_size = Vector2(78, 0)
	_ftxt_size_spin.value_changed.connect(func(_v: float) -> void: _apply_free_scene_text_changes())
	frow.add_child(fl)
	frow.add_child(_ftxt_font_opt)
	frow.add_child(_ftxt_size_spin)
	_ftxt_edit_box.add_child(frow)

	FontLivePreviewHelper.bind(
		_ftxt_font_opt,
		func(fid: String, _idx: int) -> void:
			var b := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
			FontLivePreviewHelper.apply_font_to_control(_ftxt_text_edit, fid, b, FontManager.DEFAULT_DIALOG_FONT_ID)
			stage_preview.set_free_text_font_override(_selected_ftxt_idx, fid),
		func() -> void:
			var b := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
			var cur_fid := str(_ftxt_font_opt.get_item_metadata(_ftxt_font_opt.selected)) if _ftxt_font_opt.selected >= 0 else FontManager.DEFAULT_DIALOG_FONT_ID
			FontLivePreviewHelper.apply_font_to_control(_ftxt_text_edit, cur_fid, b, FontManager.DEFAULT_DIALOG_FONT_ID)
			stage_preview.set_free_text_font_override(-1, "")
	)

	var col_row := HBoxContainer.new()
	col_row.add_theme_constant_override("separation", 4)
	var tc_l := Label.new()
	tc_l.text = "Text:"
	_ftxt_color_btn = ColorPickerButton.new()
	_ftxt_color_btn.color = Color.html("#FFF1A8")
	_ftxt_color_btn.custom_minimum_size = Vector2(32, 24)
	_ftxt_color_btn.color_changed.connect(func(_c: Color) -> void: _apply_free_scene_text_changes())
	var oc_l := Label.new()
	oc_l.text = "Rand:"
	_ftxt_out_color_btn = ColorPickerButton.new()
	_ftxt_out_color_btn.color = Color.html("#000000")
	_ftxt_out_color_btn.custom_minimum_size = Vector2(32, 24)
	_ftxt_out_color_btn.color_changed.connect(func(_c: Color) -> void: _apply_free_scene_text_changes())
	_ftxt_out_size_spin = SpinBox.new()
	_ftxt_out_size_spin.min_value = 0
	_ftxt_out_size_spin.max_value = 12
	_ftxt_out_size_spin.value = 3
	_ftxt_out_size_spin.suffix = " px"
	_ftxt_out_size_spin.value_changed.connect(func(_v: float) -> void: _apply_free_scene_text_changes())
	col_row.add_child(tc_l)
	col_row.add_child(_ftxt_color_btn)
	col_row.add_child(oc_l)
	col_row.add_child(_ftxt_out_color_btn)
	col_row.add_child(_ftxt_out_size_spin)
	_ftxt_edit_box.add_child(col_row)

	var bg_row := HBoxContainer.new()
	bg_row.add_theme_constant_override("separation", 4)
	_ftxt_show_bg_check = CheckBox.new()
	_ftxt_show_bg_check.text = "Hintergrund"
	_ftxt_show_bg_check.button_pressed = true
	_ftxt_show_bg_check.toggled.connect(func(_v: bool) -> void: _apply_free_scene_text_changes())
	_ftxt_bg_color_btn = ColorPickerButton.new()
	_ftxt_bg_color_btn.color = Color.html("#0A0F1A")
	_ftxt_bg_color_btn.custom_minimum_size = Vector2(32, 24)
	_ftxt_bg_color_btn.color_changed.connect(func(_c: Color) -> void: _apply_free_scene_text_changes())
	_ftxt_bg_alpha_spin = SpinBox.new()
	_ftxt_bg_alpha_spin.min_value = 0
	_ftxt_bg_alpha_spin.max_value = 100
	_ftxt_bg_alpha_spin.step = 5
	_ftxt_bg_alpha_spin.value = 84
	_ftxt_bg_alpha_spin.suffix = " %"
	_ftxt_bg_alpha_spin.value_changed.connect(func(_v: float) -> void: _apply_free_scene_text_changes())
	bg_row.add_child(_ftxt_show_bg_check)
	bg_row.add_child(_ftxt_bg_color_btn)
	bg_row.add_child(_ftxt_bg_alpha_spin)
	_ftxt_edit_box.add_child(bg_row)

	var pos_row := HBoxContainer.new()
	pos_row.add_theme_constant_override("separation", 4)
	var pl := Label.new()
	pl.text = "X/Y/B:"
	_ftxt_x_spin = SpinBox.new()
	_ftxt_x_spin.min_value = 36
	_ftxt_x_spin.max_value = 988
	_ftxt_x_spin.value = 512
	_ftxt_x_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ftxt_x_spin.value_changed.connect(func(_v: float) -> void: _apply_free_scene_text_changes())
	_ftxt_y_spin = SpinBox.new()
	_ftxt_y_spin.min_value = 28
	_ftxt_y_spin.max_value = 740
	_ftxt_y_spin.value = 220
	_ftxt_y_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ftxt_y_spin.value_changed.connect(func(_v: float) -> void: _apply_free_scene_text_changes())
	_ftxt_w_spin = SpinBox.new()
	_ftxt_w_spin.min_value = 120
	_ftxt_w_spin.max_value = 960
	_ftxt_w_spin.step = 10
	_ftxt_w_spin.value = 380
	_ftxt_w_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ftxt_w_spin.value_changed.connect(func(_v: float) -> void: _apply_free_scene_text_changes())
	pos_row.add_child(pl)
	pos_row.add_child(_ftxt_x_spin)
	pos_row.add_child(_ftxt_y_spin)
	pos_row.add_child(_ftxt_w_spin)
	_ftxt_edit_box.add_child(pos_row)

	var tm_row := HBoxContainer.new()
	tm_row.add_theme_constant_override("separation", 4)
	var dl := Label.new()
	dl.text = "Start nach:"
	_ftxt_delay_spin = SpinBox.new()
	_ftxt_delay_spin.min_value = 0.0
	_ftxt_delay_spin.max_value = 60.0
	_ftxt_delay_spin.step = 0.2
	_ftxt_delay_spin.suffix = "s"
	_ftxt_delay_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ftxt_delay_spin.value_changed.connect(func(_v: float) -> void: _apply_free_scene_text_changes())
	var dur_l := Label.new()
	dur_l.text = "Dauer:"
	_ftxt_dur_spin = SpinBox.new()
	_ftxt_dur_spin.min_value = 0.0
	_ftxt_dur_spin.max_value = 60.0
	_ftxt_dur_spin.step = 0.5
	_ftxt_dur_spin.suffix = "s"
	_ftxt_dur_spin.tooltip_text = "0 s = bleibt den gesamten Unterschritt sichtbar; > 0 = blendet danach automatisch aus"
	_ftxt_dur_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ftxt_dur_spin.value_changed.connect(func(_v: float) -> void: _apply_free_scene_text_changes())
	tm_row.add_child(dl)
	tm_row.add_child(_ftxt_delay_spin)
	tm_row.add_child(dur_l)
	tm_row.add_child(_ftxt_dur_spin)
	_ftxt_edit_box.add_child(tm_row)

	_ftxt_box.add_child(_ftxt_edit_box)
	sub_sec_box.add_child(_ftxt_box)


func _refresh_free_scene_texts_ui(sub: Dictionary) -> void:
	if _ftxt_box == null:
		return
	var has_sub := not sub.is_empty()
	_ftxt_box.visible = has_sub
	if not has_sub:
		_selected_ftxt_idx = -1
		return
	StorySequenceDocument.ensure_substep_defaults(sub)
	var arr: Array = sub.get("free_texts", [])
	var prev_sync := _syncing
	_syncing = true
	_ftxt_list.clear()
	for i in range(arr.size()):
		var ft: Dictionary = arr[i]
		var preview := str(ft.get("text", "")).replace("\n", " ").strip_edges()
		if preview.length() > 22:
			preview = preview.substr(0, 22) + "…"
		var pa: Array = ft.get("pos", [512, 220])
		_ftxt_list.add_item("#%d %s (%d,%d)" % [i + 1, preview if not preview.is_empty() else "(leer)", int(pa[0]), int(pa[1])])
	if _ftxt_add_btn != null:
		_ftxt_add_btn.disabled = (arr.size() >= StorySequenceDocument.MAX_FREE_SCENE_TEXTS)
		_ftxt_add_btn.text = "+ Szenen-Textfeld (%d/%d)" % [arr.size(), StorySequenceDocument.MAX_FREE_SCENE_TEXTS]
	if arr.is_empty():
		_selected_ftxt_idx = -1
	else:
		_selected_ftxt_idx = clampi(_selected_ftxt_idx, 0, arr.size() - 1) if _selected_ftxt_idx >= 0 else 0
		_ftxt_list.select(_selected_ftxt_idx)
	_syncing = prev_sync
	_sync_selected_free_scene_text()


func _sync_selected_free_scene_text() -> void:
	if _ftxt_edit_box == null:
		return
	var sub := _get_selected_substep()
	var arr: Array = sub.get("free_texts", []) if not sub.is_empty() else []
	if _selected_ftxt_idx < 0 or _selected_ftxt_idx >= arr.size():
		_ftxt_edit_box.visible = false
		return
	_ftxt_edit_box.visible = true
	var ft: Dictionary = arr[_selected_ftxt_idx]
	var prev_sync := _syncing
	_syncing = true
	if _ftxt_text_edit.text != str(ft.get("text", "")):
		_ftxt_text_edit.text = str(ft.get("text", ""))
	var fid := str(ft.get("font_id", FontManager.DEFAULT_DIALOG_FONT_ID))
	_select_option_by_meta(_ftxt_font_opt, fid)
	_ftxt_size_spin.value = int(ft.get("font_size", 24))
	_ftxt_color_btn.color = Color.html(str(ft.get("text_color", "#FFF1A8")))
	_ftxt_out_color_btn.color = Color.html(str(ft.get("outline_color", "#000000")))
	_ftxt_out_size_spin.value = int(ft.get("outline_size", 3))
	_ftxt_show_bg_check.button_pressed = bool(ft.get("show_bg", true))
	_ftxt_bg_color_btn.color = Color.html(str(ft.get("bg_color", "#0A0F1A")))
	_ftxt_bg_alpha_spin.value = int(roundf(float(ft.get("bg_alpha", 0.84)) * 100.0))
	var pa: Array = ft.get("pos", [512.0, 220.0])
	_ftxt_x_spin.value = float(pa[0]) if pa.size() >= 2 else 512.0
	_ftxt_y_spin.value = float(pa[1]) if pa.size() >= 2 else 220.0
	_ftxt_w_spin.value = float(ft.get("width", 380.0))
	_ftxt_delay_spin.value = float(ft.get("start_delay_sec", 0.0))
	_ftxt_dur_spin.value = float(ft.get("duration_sec", 0.0))
	_syncing = prev_sync
	var b := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
	FontLivePreviewHelper.apply_font_to_control(_ftxt_text_edit, fid, b, FontManager.DEFAULT_DIALOG_FONT_ID)
	stage_preview.set_free_text_font_override(-1, "")


func _on_add_free_scene_text() -> void:
	var sub := _get_selected_substep()
	if sub.is_empty():
		return
	var arr: Array = sub.get("free_texts", [])
	if arr.size() >= StorySequenceDocument.MAX_FREE_SCENE_TEXTS:
		info_label.text = "Maximal 5 freie Szenen-Textfelder pro Unterschritt möglich."
		return
	_push_undo()
	StorySequenceDocument.add_free_scene_text(sub, "* * EFFEKT %d * *" % (arr.size() + 1))
	_selected_ftxt_idx = (sub["free_texts"] as Array).size() - 1
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()
	info_label.text = "Freies Szenen-Textfeld #%d angelegt – ziehe es direkt in der 1024×768-Kulisse an die gewünschte Stelle!" % (_selected_ftxt_idx + 1)


func _on_remove_free_scene_text() -> void:
	var sub := _get_selected_substep()
	if sub.is_empty() or _selected_ftxt_idx < 0:
		return
	_push_undo()
	StorySequenceDocument.remove_free_scene_text(sub, _selected_ftxt_idx)
	var rem_sz := (sub.get("free_texts", []) as Array).size()
	_selected_ftxt_idx = mini(_selected_ftxt_idx, rem_sz - 1) if rem_sz > 0 else -1
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _apply_free_scene_text_changes() -> void:
	if _syncing:
		return
	var sub := _get_selected_substep()
	if sub.is_empty():
		return
	var arr: Array = sub.get("free_texts", [])
	if _selected_ftxt_idx < 0 or _selected_ftxt_idx >= arr.size():
		return
	var ft: Dictionary = arr[_selected_ftxt_idx]
	ft["text"] = _ftxt_text_edit.text
	if _ftxt_font_opt.selected >= 0:
		var fid := str(_ftxt_font_opt.get_item_metadata(_ftxt_font_opt.selected))
		ft["font_id"] = fid
		var b := ProjectManager.current_bundle if ProjectManager.is_project_open else {}
		FontLivePreviewHelper.apply_font_to_control(_ftxt_text_edit, fid, b, FontManager.DEFAULT_DIALOG_FONT_ID)
		stage_preview.set_free_text_font_override(-1, "")
	ft["font_size"] = int(_ftxt_size_spin.value)
	ft["text_color"] = "#" + _ftxt_color_btn.color.to_html(false).to_upper()
	ft["outline_color"] = "#" + _ftxt_out_color_btn.color.to_html(false).to_upper()
	ft["outline_size"] = int(_ftxt_out_size_spin.value)
	ft["show_bg"] = _ftxt_show_bg_check.button_pressed
	ft["bg_color"] = "#" + _ftxt_bg_color_btn.color.to_html(false).to_upper()
	ft["bg_alpha"] = clampf(float(_ftxt_bg_alpha_spin.value) / 100.0, 0.0, 1.0)
	ft["pos"] = [roundf(_ftxt_x_spin.value), roundf(_ftxt_y_spin.value)]
	ft["width"] = float(_ftxt_w_spin.value)
	ft["start_delay_sec"] = float(_ftxt_delay_spin.value)
	ft["duration_sec"] = float(_ftxt_dur_spin.value)
	arr[_selected_ftxt_idx] = ft
	if _selected_ftxt_idx < _ftxt_list.item_count:
		var preview := str(ft["text"]).replace("\n", " ").strip_edges()
		if preview.length() > 22:
			preview = preview.substr(0, 22) + "…"
		_ftxt_list.set_item_text(_selected_ftxt_idx, "#%d %s (%d,%d)" % [_selected_ftxt_idx + 1, preview if not preview.is_empty() else "(leer)", int(ft["pos"][0]), int(ft["pos"][1])])
	ProjectManager.mark_dirty()
	stage_preview.queue_redraw()


func _on_preview_free_text_selected(ft_idx: int) -> void:
	_selected_ftxt_idx = ft_idx
	if _ftxt_list != null and ft_idx >= 0 and ft_idx < _ftxt_list.item_count:
		var prev_sync := _syncing
		_syncing = true
		_ftxt_list.select(ft_idx)
		_syncing = prev_sync
	_sync_selected_free_scene_text()


func _on_preview_free_text_pos_dragged(ft_idx: int, new_pos: Vector2) -> void:
	var sub := _get_selected_substep()
	if sub.is_empty():
		return
	var arr: Array = sub.get("free_texts", [])
	if ft_idx < 0 or ft_idx >= arr.size():
		return
	var ft: Dictionary = arr[ft_idx]
	ft["pos"] = [roundf(new_pos.x), roundf(new_pos.y)]
	arr[ft_idx] = ft
	_selected_ftxt_idx = ft_idx
	var prev_sync := _syncing
	_syncing = true
	if _ftxt_x_spin != null:
		_ftxt_x_spin.value = roundf(new_pos.x)
	if _ftxt_y_spin != null:
		_ftxt_y_spin.value = roundf(new_pos.y)
	_syncing = prev_sync
	if ft_idx < _ftxt_list.item_count:
		var preview := str(ft.get("text", "")).replace("\n", " ").strip_edges()
		if preview.length() > 22:
			preview = preview.substr(0, 22) + "…"
		_ftxt_list.set_item_text(ft_idx, "#%d %s (%d,%d)" % [ft_idx + 1, preview if not preview.is_empty() else "(leer)", int(new_pos.x), int(new_pos.y)])
	ProjectManager.mark_dirty()
	stage_preview.queue_redraw()


# --- Steuerung bestehender / dauerhafter ObjektNPCs in späteren Unterschritten (v2.1.3) ---
func _build_v213_onpc_controls_section() -> void:
	_onpc_ctrl_box = VBoxContainer.new()
	_onpc_ctrl_box.add_theme_constant_override("separation", 4)
	_onpc_ctrl_box.add_child(HSeparator.new())

	var hdr := Label.new()
	hdr.text = "⚙ Steuerung laufender ObjektNPCs in diesem Unterschritt"
	hdr.add_theme_color_override("font_color", Color("#5EEAD4"))
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_onpc_ctrl_box.add_child(hdr)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 4)
	var add_b := Button.new()
	add_b.text = "+ Regel (Ausblenden / Neu starten)"
	add_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_b.pressed.connect(_on_add_onpc_control)
	var del_b := Button.new()
	del_b.text = "✕"
	del_b.pressed.connect(_on_remove_onpc_control)
	brow.add_child(add_b)
	brow.add_child(del_b)
	_onpc_ctrl_box.add_child(brow)

	_onpc_ctrl_list = ItemList.new()
	_onpc_ctrl_list.custom_minimum_size = Vector2(0, 54)
	_onpc_ctrl_list.item_selected.connect(func(idx: int) -> void:
		if _syncing:
			return
		_selected_onpc_ctrl_idx = idx
		_sync_selected_onpc_control()
	)
	_onpc_ctrl_box.add_child(_onpc_ctrl_list)

	_onpc_ctrl_edit_box = VBoxContainer.new()
	_onpc_ctrl_edit_box.add_theme_constant_override("separation", 4)
	_onpc_ctrl_edit_box.visible = false

	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 4)
	var tl := Label.new()
	tl.text = "Ziel:"
	_onpc_ctrl_target_opt = OptionButton.new()
	_onpc_ctrl_target_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_onpc_ctrl_target_opt.item_selected.connect(func(_i: int) -> void: _apply_onpc_control_changes())
	trow.add_child(tl)
	trow.add_child(_onpc_ctrl_target_opt)
	_onpc_ctrl_edit_box.add_child(trow)

	var arow := HBoxContainer.new()
	arow.add_theme_constant_override("separation", 4)
	_onpc_ctrl_action_opt = OptionButton.new()
	_onpc_ctrl_action_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ca in ObjectNpcDocument.CONTROL_ACTIONS:
		_onpc_ctrl_action_opt.add_item(str(ca["label"]))
		_onpc_ctrl_action_opt.set_item_metadata(_onpc_ctrl_action_opt.item_count - 1, str(ca["id"]))
	_onpc_ctrl_action_opt.item_selected.connect(func(_i: int) -> void: _apply_onpc_control_changes())
	var dl := Label.new()
	dl.text = "Nach:"
	_onpc_ctrl_delay_spin = SpinBox.new()
	_onpc_ctrl_delay_spin.min_value = 0.0
	_onpc_ctrl_delay_spin.max_value = 60.0
	_onpc_ctrl_delay_spin.step = 0.2
	_onpc_ctrl_delay_spin.suffix = "s"
	_onpc_ctrl_delay_spin.value_changed.connect(func(_v: float) -> void: _apply_onpc_control_changes())
	arow.add_child(_onpc_ctrl_action_opt)
	arow.add_child(dl)
	arow.add_child(_onpc_ctrl_delay_spin)
	_onpc_ctrl_edit_box.add_child(arow)

	_onpc_ctrl_box.add_child(_onpc_ctrl_edit_box)
	detail_vbox.add_child(_onpc_ctrl_box)


func _refresh_onpc_controls_ui(sub: Dictionary) -> void:
	if _onpc_ctrl_box == null:
		return
	var has_sub := not sub.is_empty()
	_onpc_ctrl_box.visible = has_sub
	if not has_sub:
		_selected_onpc_ctrl_idx = -1
		return
	StorySequenceDocument.ensure_substep_defaults(sub)
	var prev_sync := _syncing
	_syncing = true

	# Ziel-Dropdown mit allen vorhandenen Gruppen & einzelnen ObjektNPCs der Szene befüllen
	_onpc_ctrl_target_opt.clear()
	var seen_groups: Dictionary = {}
	var visible_refs := _collect_visible_story_onpc_refs()
	for r in visible_refs:
		var o: Dictionary = r["entry"]
		var grp := str(o.get("group_name", "")).strip_edges()
		if not grp.is_empty() and not seen_groups.has(grp.to_lower()):
			seen_groups[grp.to_lower()] = true
			_onpc_ctrl_target_opt.add_item("Gruppe: %s" % grp)
			_onpc_ctrl_target_opt.set_item_metadata(_onpc_ctrl_target_opt.item_count - 1, "group:" + grp)
	for r in visible_refs:
		var o: Dictionary = r["entry"]
		var oid := str(o.get("id", ""))
		_onpc_ctrl_target_opt.add_item("ObjektNPC: %s" % str(o.get("name", "ObjektNPC")))
		_onpc_ctrl_target_opt.set_item_metadata(_onpc_ctrl_target_opt.item_count - 1, "id:" + oid)
	if _onpc_ctrl_target_opt.item_count == 0:
		_onpc_ctrl_target_opt.add_item("(Noch keine ObjektNPCs in dieser Szene)")
		_onpc_ctrl_target_opt.set_item_metadata(0, "")

	var ctrls: Array = sub.get("object_npc_controls", [])
	_onpc_ctrl_list.clear()
	var act_names := {"keep": "Weiter", "hide": "Ausblenden", "restart": "Neu starten"}
	for i in range(ctrls.size()):
		var c: Dictionary = ctrls[i]
		var tgt_txt := str(c.get("target_value", "(offen)"))
		if str(c.get("target_mode", "group")) == "id":
			for r in visible_refs:
				if str(r["entry"].get("id", "")) == tgt_txt:
					tgt_txt = str(r["entry"].get("name", tgt_txt))
					break
		var dly := float(c.get("delay_sec", 0.0))
		var d_suf := " nach %.1fs" % dly if dly > 0.0 else ""
		_onpc_ctrl_list.add_item("%d. %s → %s%s" % [i + 1, tgt_txt, str(act_names.get(str(c.get("action", "keep")), "Weiter")), d_suf])

	if ctrls.is_empty():
		_selected_onpc_ctrl_idx = -1
	else:
		_selected_onpc_ctrl_idx = clampi(_selected_onpc_ctrl_idx, 0, ctrls.size() - 1) if _selected_onpc_ctrl_idx >= 0 else 0
		_onpc_ctrl_list.select(_selected_onpc_ctrl_idx)
	_syncing = prev_sync
	_sync_selected_onpc_control()


func _sync_selected_onpc_control() -> void:
	if _onpc_ctrl_edit_box == null:
		return
	var sub := _get_selected_substep()
	var ctrls: Array = sub.get("object_npc_controls", []) if not sub.is_empty() else []
	if _selected_onpc_ctrl_idx < 0 or _selected_onpc_ctrl_idx >= ctrls.size():
		_onpc_ctrl_edit_box.visible = false
		return
	_onpc_ctrl_edit_box.visible = true
	var c: Dictionary = ctrls[_selected_onpc_ctrl_idx]
	var prev_sync := _syncing
	_syncing = true
	var meta_key := "%s:%s" % [str(c.get("target_mode", "group")), str(c.get("target_value", ""))]
	_select_option_by_meta(_onpc_ctrl_target_opt, meta_key)
	_select_option_by_meta(_onpc_ctrl_action_opt, str(c.get("action", "hide")))
	_onpc_ctrl_delay_spin.value = float(c.get("delay_sec", 0.0))
	_syncing = prev_sync


func _on_add_onpc_control() -> void:
	var sub := _get_selected_substep()
	if sub.is_empty():
		return
	StorySequenceDocument.ensure_substep_defaults(sub)
	_push_undo()
	var tmode := "group"
	var tval := ""
	if _onpc_ctrl_target_opt != null and _onpc_ctrl_target_opt.item_count > 0:
		var m := str(_onpc_ctrl_target_opt.get_item_metadata(0))
		if m.begins_with("group:"):
			tmode = "group"
			tval = m.substr(6)
		elif m.begins_with("id:"):
			tmode = "id"
			tval = m.substr(3)
	var rule := StorySequenceDocument.create_object_npc_control(tmode, tval, "hide", 0.0)
	(sub["object_npc_controls"] as Array).append(rule)
	_selected_onpc_ctrl_idx = (sub["object_npc_controls"] as Array).size() - 1
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _on_remove_onpc_control() -> void:
	var sub := _get_selected_substep()
	if sub.is_empty() or _selected_onpc_ctrl_idx < 0:
		return
	var ctrls: Array = sub.get("object_npc_controls", [])
	if _selected_onpc_ctrl_idx >= ctrls.size():
		return
	_push_undo()
	ctrls.remove_at(_selected_onpc_ctrl_idx)
	_selected_onpc_ctrl_idx = mini(_selected_onpc_ctrl_idx, ctrls.size() - 1) if not ctrls.is_empty() else -1
	ProjectManager.mark_dirty()
	_refresh_detail_and_preview()


func _apply_onpc_control_changes() -> void:
	if _syncing:
		return
	var sub := _get_selected_substep()
	if sub.is_empty():
		return
	var ctrls: Array = sub.get("object_npc_controls", [])
	if _selected_onpc_ctrl_idx < 0 or _selected_onpc_ctrl_idx >= ctrls.size():
		return
	var c: Dictionary = ctrls[_selected_onpc_ctrl_idx]
	if _onpc_ctrl_target_opt.selected >= 0:
		var m := str(_onpc_ctrl_target_opt.get_item_metadata(_onpc_ctrl_target_opt.selected))
		if m.begins_with("group:"):
			c["target_mode"] = "group"
			c["target_value"] = m.substr(6)
		elif m.begins_with("id:"):
			c["target_mode"] = "id"
			c["target_value"] = m.substr(3)
	if _onpc_ctrl_action_opt.selected >= 0:
		c["action"] = str(_onpc_ctrl_action_opt.get_item_metadata(_onpc_ctrl_action_opt.selected))
	c["delay_sec"] = float(_onpc_ctrl_delay_spin.value)
	ctrls[_selected_onpc_ctrl_idx] = c
	ProjectManager.mark_dirty()
	_refresh_onpc_controls_ui(sub)


