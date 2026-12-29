extends Control

## Eigenständiger Adventure-Player (Stufe 9 + Update 1.1).
## Läuft komplett OHNE Maker-Oberfläche, wenn ein exportiertes Windows-Spiel
## (<Spielname>.exe + game_data/) gestartet wird.
## Enthält:
## - Titelbildschirm mit Titelmusik VOR dem Prolog + 3 Lautstärkereglern (Musik / Dialog / Geräusche)
## - Prolog-Musik während des Prologs & Raum-/Kapitelmusik im Spiel
## - Anpassbare Inventar- & Aktionsleisten-Schablone (6–16 farbige Fächer mit Rahmen + ◀/▶ Pfeile)
## - Eigene .cur/.png-Mauszeiger pro Aktion, Hover-Tooltips & 12 Speicherplätze

@onready var title_bg_color: ColorRect = %TitleBgColor
@onready var title_bg_image: TextureRect = %TitleBgImage
@onready var title_overlay: PanelContainer = %TitleOverlay
@onready var game_title_label: Label = %GameTitleLabel
@onready var game_desc_label: Label = %GameDescLabel
@onready var open_pack_btn: Button = %OpenPackButton
@onready var open_pack_dialog: FileDialog = %OpenPackDialog
@onready var new_game_btn: Button = %NewGameButton
@onready var open_load_btn: Button = %OpenLoadButton
@onready var chapter_buttons_vbox: VBoxContainer = %ChapterButtonsVBox
@onready var walk_speed_row: HBoxContainer = %WalkSpeedRow
@onready var walk_speed_label: Label = %WalkSpeedLabel
@onready var walk_speed_option: OptionButton = %WalkSpeedOption
@onready var toggle_fs_btn: Button = %ToggleFullscreenButton
@onready var quit_btn: Button = %QuitGameButton
@onready var title_music_vol_slider: HSlider = %PTitleMusicVolSlider
@onready var title_voice_vol_slider: HSlider = %PTitleVoiceVolSlider
@onready var title_sfx_vol_slider: HSlider = %PTitleSfxVolSlider
@onready var title_vol_summary: Label = %PTitleVolSummary

@onready var play_container: VBoxContainer = %PlayContainer
@onready var room_title_label: Label = %PlayerRoomTitleLabel
@onready var menu_btn: Button = %InGameMenuButton
@onready var save_menu_btn: Button = %OpenSaveMenuButton
@onready var stage_view: AdventureStageView = %StandaloneStageView
@onready var action_bar_panel: PanelContainer = %PActionBarPanel
@onready var action_grid: GridContainer = %ActionGrid
@onready var inv_frame_panel: PanelContainer = %PInventoryFramePanel
@onready var inv_prev_btn: Button = %PInvPrevButton
@onready var inv_next_btn: Button = %PInvNextButton
@onready var inv_slots_hbox: HBoxContainer = %PInvSlotsHBox
@onready var verb_walk_btn: Button = %PVWalkButton
@onready var verb_look_btn: Button = %PVLookButton
@onready var verb_take_btn: Button = %PVTakeButton
@onready var verb_use_btn: Button = %PVUseButton
@onready var verb_open_btn: Button = %PVOpenButton
@onready var verb_close_btn: Button = %PVCloseButton
@onready var verb_talk_btn: Button = %PVTalkButton
@onready var next_dialog_btn: Button = %PNextDialogButton

@onready var save_overlay: PanelContainer = %SaveLoadOverlay
@onready var save_slot_list: ItemList = %PSaveSlotList
@onready var do_save_btn: Button = %PDoSaveButton
@onready var do_load_btn: Button = %PDoLoadButton
@onready var close_save_btn: Button = %PCloseSaveButton
@onready var save_feedback_label: Label = %PSaveFeedbackLabel

@onready var music_player: AudioStreamPlayer = %MusicPlayer
@onready var voice_player: AudioStreamPlayer = %VoicePlayer
@onready var sfx_player: AudioStreamPlayer = %SfxPlayer

var session: AdventureSession = AdventureSession.new()
var loaded_bundle: Dictionary = {}
var player_save_root: String = ""
var current_music_id: String = ""
var _active_verb: String = "walk"
var _selected_inv_item_id: String = ""
var _inv_page_offset: int = 0
var _dialog_timer_sec: float = 0.0
var _syncing_sliders: bool = false
var _selected_walk_speed: String = "medium"


func _ready() -> void:
	AppTheme.style_primary_button(new_game_btn)
	AppTheme.style_primary_button(open_pack_btn)
	open_pack_btn.pressed.connect(func() -> void: open_pack_dialog.popup_centered(Vector2i(820, 520)))
	open_pack_dialog.file_selected.connect(_on_pack_file_selected)
	new_game_btn.pressed.connect(_on_new_game)
	open_load_btn.pressed.connect(func() -> void: _open_save_overlay(false))
	toggle_fs_btn.pressed.connect(func() -> void: DisplaySettingsHelper.toggle_fullscreen(get_window()))
	quit_btn.pressed.connect(func() -> void: get_tree().quit())

	walk_speed_option.clear()
	walk_speed_option.add_item("Langsam")
	walk_speed_option.set_item_metadata(0, "slow")
	walk_speed_option.add_item("Mittel")
	walk_speed_option.set_item_metadata(1, "medium")
	walk_speed_option.add_item("Schnell")
	walk_speed_option.set_item_metadata(2, "fast")
	walk_speed_option.select(1)
	walk_speed_option.item_selected.connect(func(idx: int) -> void:
		_selected_walk_speed = str(walk_speed_option.get_item_metadata(idx))
		session.mover.walk_speed = StartMenuDocument.get_walk_speed_px(_selected_walk_speed)
	)

	title_music_vol_slider.value_changed.connect(func(_v: float) -> void: _on_volume_sliders_changed())
	title_voice_vol_slider.value_changed.connect(func(_v: float) -> void: _on_volume_sliders_changed())
	title_sfx_vol_slider.value_changed.connect(func(_v: float) -> void: _on_volume_sliders_changed())

	menu_btn.pressed.connect(_show_title_menu)
	save_menu_btn.pressed.connect(func() -> void: _open_save_overlay(true))
	do_save_btn.pressed.connect(_on_save_slot)
	do_load_btn.pressed.connect(_on_load_slot)
	close_save_btn.pressed.connect(func() -> void: save_overlay.visible = false)

	verb_walk_btn.pressed.connect(func() -> void: _set_verb("walk"))
	verb_look_btn.pressed.connect(func() -> void: _set_verb("look"))
	verb_take_btn.pressed.connect(func() -> void: _set_verb("take"))
	verb_use_btn.pressed.connect(func() -> void: _set_verb("use"))
	verb_open_btn.pressed.connect(func() -> void: _set_verb("open"))
	verb_close_btn.pressed.connect(func() -> void: _set_verb("close"))
	verb_talk_btn.pressed.connect(func() -> void: _set_verb("talk"))
	next_dialog_btn.pressed.connect(_advance_dialog_line)
	inv_prev_btn.pressed.connect(func() -> void:
		_inv_page_offset = maxi(0, _inv_page_offset - 1)
		_rebuild_inventory_slots()
	)
	inv_next_btn.pressed.connect(func() -> void:
		_inv_page_offset += 1
		_rebuild_inventory_slots()
	)

	stage_view.show_debug_hotspots = false
	stage_view.bind_session(session)
	stage_view.stage_clicked.connect(_on_stage_clicked)
	session.state_changed.connect(_refresh_hud)
	session.phase_changed.connect(_on_phase_changed)
	session.room_entered.connect(func(_rid: String, _p: Dictionary) -> void: _sync_music_for_current_state())
	session.dialog_runner.line_started.connect(_on_dialog_line_started)
	var story_mixer := StoryAudioMixer.new()
	story_mixer.name = "StoryAudioMixer"
	add_child(story_mixer)
	session.story_audio_state_initialized.connect(func(init_tracks: Dictionary) -> void:
		music_player.stop()
		story_mixer.apply_initial_track_state(loaded_bundle, init_tracks)
	)
	session.story_step_changed.connect(_on_story_step_changed)
	session.story_sequence_finished.connect(func(_seq: Dictionary) -> void:
		story_mixer.stop_all()
		_sync_music_for_current_state()
	)
	_set_verb("walk")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F11 or (event.alt_pressed and event.keycode == KEY_ENTER):
			DisplaySettingsHelper.toggle_fullscreen(get_window())
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE and play_container.visible:
			if save_overlay.visible:
				save_overlay.visible = false
			else:
				_open_save_overlay(true)
			get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible or not session.is_active:
		return
	if session.dialog_runner.is_active and _dialog_timer_sec > 0.0:
		_dialog_timer_sec -= delta
		if _dialog_timer_sec <= 0.0:
			_advance_dialog_line()


var preload_stats: Dictionary = {}


func enter_launcher_mode() -> void:
	## Reiner Player-Startbildschirm, wenn AdventurePlayer.exe direkt ohne game_data.pncpack
	## gestartet wird – öffnet NIEMALS den Maker-Editor!
	loaded_bundle = {}
	title_bg_color.visible = true
	title_bg_image.visible = false
	title_overlay.visible = true
	play_container.visible = false
	save_overlay.visible = false
	open_pack_btn.visible = true
	new_game_btn.visible = false
	open_load_btn.visible = false
	walk_speed_row.visible = false
	for c in chapter_buttons_vbox.get_children():
		chapter_buttons_vbox.remove_child(c)
		c.queue_free()
	game_title_label.text = "AdventurePlayer"
	game_desc_label.text = "Reiner Spiel-Player (ohne Editor).\nWähle eine gepackte Spiel-Datei (game_data.pncpack) oder eine Projektdatei (project.pnc.json), um dein Adventure zu spielen."
	get_window().title = "AdventurePlayer – Point&Click Adventure Schmiede"


func _on_pack_file_selected(file_path: String) -> void:
	var target := file_path
	if file_path.ends_with(AppConstants.PROJECT_FILENAME):
		target = file_path.get_base_dir()
	boot_from_game_dir(target)


func boot_from_game_dir(game_dir_or_pack: String, custom_save_root: String = "") -> Dictionary:
	var res: Dictionary
	if game_dir_or_pack.to_lower().ends_with(".pncpack") and FileAccess.file_exists(game_dir_or_pack):
		res = GamePackage.load_bundle_from_pack(game_dir_or_pack)
	elif FileAccess.file_exists(game_dir_or_pack.path_join(GamePackage.PACK_FILENAME)):
		res = GamePackage.load_bundle_from_pack(game_dir_or_pack.path_join(GamePackage.PACK_FILENAME))
	else:
		res = ProjectRepository.load_project(game_dir_or_pack)

	if not res["ok"]:
		game_title_label.text = "Spiel konnte nicht geladen werden"
		game_desc_label.text = str(res["error"])
		open_pack_btn.visible = true
		new_game_btn.visible = false
		open_load_btn.visible = false
		_show_title_menu()
		return res
	loaded_bundle = res["bundle"]
	# Figuren-Gehanimationen, Items & Mauszeiger einmalig beim Spielstart in den RAM laden!
	preload_stats = GamePackage.preload_runtime_assets(loaded_bundle)

	var proj_id := str(loaded_bundle["config"].get("project_id", "adventure"))
	player_save_root = custom_save_root if not custom_save_root.is_empty() else ProjectSettings.globalize_path("user://saves/" + proj_id)
	DirAccess.make_dir_recursive_absolute(player_save_root)

	DisplaySettingsHelper.apply_to_window(get_window(), loaded_bundle["config"].get("display", {}))
	game_title_label.text = str(loaded_bundle["config"].get("title", "Point&Click Adventure"))
	game_desc_label.text = str(loaded_bundle["config"].get("description", "Ein klassisches Point-and-Click-Adventure."))
	get_window().title = game_title_label.text

	open_pack_btn.visible = RuntimeBootstrap.is_player_only_binary() and RuntimeBootstrap.resolve_standalone_game_dir().is_empty()
	new_game_btn.visible = true
	open_load_btn.visible = true

	_sync_volume_sliders_from_bundle()
	_apply_active_ui_style()
	_apply_start_menu_config()
	_show_title_menu()
	return {"ok": true, "title": game_title_label.text, "preload_stats": preload_stats}


func _apply_start_menu_config() -> void:
	## Lädt die rein datengetriebene Startmenü-Konfiguration aus <projekt>/startmenu.json!
	if loaded_bundle.is_empty():
		return
	var sm := StartMenuDocument.ensure_startmenu(loaded_bundle)
	game_title_label.text = str(sm.get("title_text", loaded_bundle["config"].get("title", "Mein Adventure")))
	game_desc_label.text = str(sm.get("subtitle_text", loaded_bundle["config"].get("description", "")))
	game_title_label.add_theme_color_override("font_color", Color.html(str(sm.get("title_color", "#FBBF24"))))

	title_bg_color.color = Color.html(str(sm.get("background_color", "#111827")))
	var bg_img_rel := str(sm.get("background_image", "")).strip_edges()
	var bg_tex := GamePackage.load_texture_from_bundle(loaded_bundle, bg_img_rel) if not bg_img_rel.is_empty() else null
	title_bg_image.texture = bg_tex
	title_bg_image.visible = (bg_tex != null)

	var btexts: Dictionary = sm.get("button_texts", {})
	new_game_btn.text = str(btexts.get("new_game", "Neues Spiel starten"))
	open_load_btn.text = str(btexts.get("load_game", "Spielstand laden"))
	walk_speed_label.text = str(btexts.get("walk_speed", "Laufgeschwindigkeit")) + ":"
	quit_btn.text = str(btexts.get("quit", "Beenden"))

	var bcols: Dictionary = sm.get("button_colors", {})
	var m_sb := StyleBoxFlat.new()
	m_sb.bg_color = Color.html(str(bcols.get("bg_color", "#252D3D")))
	m_sb.set_border_width_all(2)
	m_sb.border_color = Color.html(str(bcols.get("border_color", "#F59E0B")))
	m_sb.set_corner_radius_all(6)
	m_sb.set_content_margin_all(8)
	var m_fg := Color.html(str(bcols.get("text_color", "#F3F4F6")))
	for mb in [new_game_btn, open_load_btn, toggle_fs_btn, quit_btn]:
		(mb as Button).add_theme_stylebox_override("normal", m_sb)
		(mb as Button).add_theme_color_override("font_color", m_fg)

	# Positionierung (Mitte / Links / Rechts + X/Y-Versatz)
	var bpos: Dictionary = sm.get("button_positions", {})
	var layout_str := str(bpos.get("layout", "center"))
	var ox := float(bpos.get("offset_x", 0))
	var oy := float(bpos.get("offset_y", 0))
	var anchor_x := 0.5
	if layout_str == "left":
		anchor_x = 0.28
	elif layout_str == "right":
		anchor_x = 0.72
	title_overlay.anchor_left = anchor_x
	title_overlay.anchor_right = anchor_x
	title_overlay.offset_left = -300.0 + ox
	title_overlay.offset_right = 300.0 + ox
	title_overlay.offset_top = -280.0 + oy
	title_overlay.offset_bottom = 280.0 + oy

	# Laufgeschwindigkeit (Langsam / Mittel / Schnell) an/aus
	walk_speed_row.visible = bool(sm.get("show_walk_speed_option", true))
	_selected_walk_speed = str(sm.get("default_walk_speed", "medium"))
	for i in range(walk_speed_option.item_count):
		if str(walk_speed_option.get_item_metadata(i)) == _selected_walk_speed:
			walk_speed_option.select(i)
			break
	session.mover.walk_speed = StartMenuDocument.get_walk_speed_px(_selected_walk_speed)

	# Dynamische Liste von 0 bis N Kapiteln (mit optionalem Prolog-Start & Spielstand-Laden)
	for c in chapter_buttons_vbox.get_children():
		chapter_buttons_vbox.remove_child(c)
		c.queue_free()
	var chaps: Array = sm.get("chapters", [])
	chapter_buttons_vbox.visible = not chaps.is_empty()
	for entry in chaps:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var chap_id := str(entry.get("chapter_id", "chap_01"))
		var chap_label := str(entry.get("label", chap_id))
		var allow_prolog := bool(entry.get("allow_prolog_start", true))
		var allow_load := bool(entry.get("allow_load_save", true))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var start_btn := Button.new()
		start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		start_btn.custom_minimum_size = Vector2(0, 36)
		start_btn.text = "▶ %s" % chap_label
		start_btn.add_theme_stylebox_override("normal", m_sb)
		start_btn.add_theme_color_override("font_color", m_fg)
		start_btn.pressed.connect(func() -> void: _start_chapter_from_menu(chap_id, allow_prolog))
		row.add_child(start_btn)
		if allow_load:
			var load_cbtn := Button.new()
			load_cbtn.custom_minimum_size = Vector2(96, 36)
			load_cbtn.text = "Laden"
			load_cbtn.add_theme_stylebox_override("normal", m_sb)
			load_cbtn.add_theme_color_override("font_color", m_fg)
			load_cbtn.pressed.connect(func() -> void: _open_save_overlay(false))
			row.add_child(load_cbtn)
		chapter_buttons_vbox.add_child(row)


func _show_title_menu() -> void:
	title_bg_color.visible = true
	title_bg_image.visible = (title_bg_image.texture != null)
	title_overlay.visible = true
	play_container.visible = false
	save_overlay.visible = false
	if not loaded_bundle.is_empty():
		_play_music_by_id(AudioAssetManager.resolve_music_id_for_phase(loaded_bundle, "title"))


func _on_new_game() -> void:
	_start_chapter_from_menu("", true)


func _start_chapter_from_menu(chapter_id: String, with_prolog: bool) -> void:
	if loaded_bundle.is_empty():
		return
	var opts := {
		"chapter_id": chapter_id,
		"skip_prolog": not with_prolog,
		"walk_speed": _selected_walk_speed,
	}
	var res := session.start_normal_game(loaded_bundle, ActionLockManager, player_save_root, opts)
	if not res["ok"]:
		game_desc_label.text = str(res["error"])
		return
	title_bg_color.visible = false
	title_bg_image.visible = false
	title_overlay.visible = false
	play_container.visible = true
	save_overlay.visible = false
	_apply_active_ui_style()
	_sync_music_for_current_state()
	_refresh_hud()


func _on_phase_changed(_new_phase: String, _chap_id: String) -> void:
	_sync_music_for_current_state()


func _sync_music_for_current_state() -> void:
	if loaded_bundle.is_empty() or not session.is_active:
		return
	var chap_id := str(session.save_data.get("current_chapter_id", ""))
	var room_id := str(session.save_data.get("current_room_id", ""))
	var desired := AudioAssetManager.resolve_music_id_for_phase(loaded_bundle, session.phase, chap_id, room_id)
	_play_music_by_id(desired)


func _play_music_by_id(music_id: String) -> void:
	if music_id == current_music_id:
		return
	current_music_id = music_id
	if music_id.is_empty():
		music_player.stop()
		return
	var entry := AudioAssetManager.find_entry(loaded_bundle, music_id)
	if entry.is_empty():
		return
	var loaded := GamePackage.load_audio_from_bundle(loaded_bundle, str(entry.get("file", "")))
	if loaded["ok"]:
		music_player.stream = loaded["stream"]
		music_player.play()


func _sync_volume_sliders_from_bundle() -> void:
	_syncing_sliders = true
	var vols := AudioAssetManager.get_audio_volumes(loaded_bundle)
	title_music_vol_slider.value = roundf(float(vols["music_volume"]) * 100.0)
	title_voice_vol_slider.value = roundf(float(vols["voice_volume"]) * 100.0)
	title_sfx_vol_slider.value = roundf(float(vols["sfx_volume"]) * 100.0)
	_apply_volumes_to_players(float(vols["music_volume"]), float(vols["voice_volume"]), float(vols["sfx_volume"]))
	_syncing_sliders = false


func _on_volume_sliders_changed() -> void:
	var mv := title_music_vol_slider.value / 100.0
	var vv := title_voice_vol_slider.value / 100.0
	var sv := title_sfx_vol_slider.value / 100.0
	_apply_volumes_to_players(mv, vv, sv)
	if not _syncing_sliders and not loaded_bundle.is_empty():
		AudioAssetManager.set_audio_volumes(loaded_bundle, mv, vv, sv)


func _apply_volumes_to_players(music_vol: float, voice_vol: float, sfx_vol: float) -> void:
	music_player.volume_db = AudioAssetManager.linear_volume_to_db(music_vol)
	voice_player.volume_db = AudioAssetManager.linear_volume_to_db(voice_vol)
	sfx_player.volume_db = AudioAssetManager.linear_volume_to_db(sfx_vol)
	title_vol_summary.text = "Lautstärke – Musik: %d%% · Dialoge: %d%% · Geräusche: %d%%" % [
		int(roundf(music_vol * 100.0)), int(roundf(voice_vol * 100.0)), int(roundf(sfx_vol * 100.0))
	]


func _apply_active_ui_style() -> void:
	if loaded_bundle.is_empty():
		return
	var st := UiStyleDocument.get_active_style(loaded_bundle)
	# Player-Oberflächen-Schriftart & -Größe sowie Titel-Schriftart anwenden (Update 1.4)
	var ui_font := FontManager.load_font(str(st.get("ui_font_id", FontManager.DEFAULT_PLAYER_UI_FONT_ID)), loaded_bundle)
	var ui_size := clampi(int(st.get("ui_font_size", 15)), 12, 24)
	theme = AppTheme.build_theme(ui_size, ui_font)
	var title_font := FontManager.load_font(str(st.get("title_font_id", FontManager.DEFAULT_TITLE_FONT_ID)), loaded_bundle)
	if title_font != null:
		game_title_label.add_theme_font_override("font", title_font)
	else:
		game_title_label.remove_theme_font_override("font")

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

	UiStyleDocument.apply_cursor_for_verb(loaded_bundle, _active_verb)
	_rebuild_inventory_slots()


func _rebuild_inventory_slots() -> void:
	for c in inv_slots_hbox.get_children():
		inv_slots_hbox.remove_child(c)
		c.queue_free()
	if loaded_bundle.is_empty():
		return
	var st := UiStyleDocument.get_active_style(loaded_bundle)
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
			var item := ItemDocument.find_item(loaded_bundle, iid)
			var icon_tex := GamePackage.load_texture_from_bundle(loaded_bundle, str(item.get("icon", item.get("scene_image", ""))))
			if icon_tex != null:
				btn.icon = icon_tex
				btn.text = ""
			else:
				btn.text = str(item.get("name", iid))
			btn.tooltip_text = "%s – %s" % [str(item.get("name", iid)), str(item.get("description", ""))]
			btn.toggle_mode = true
			btn.button_pressed = (iid == _selected_inv_item_id)
			btn.pressed.connect(func() -> void:
				_selected_inv_item_id = "" if _selected_inv_item_id == iid else iid
				if not _selected_inv_item_id.is_empty():
					_set_verb("use")
				_rebuild_inventory_slots()
			)
		else:
			btn.text = ""
			btn.disabled = true
		inv_slots_hbox.add_child(btn)


func _on_stage_clicked(logical_pos: Vector2, hit_target_id: String, hit_kind: String) -> void:
	if not session.is_active or session.is_action_bar_locked():
		return
	if hit_target_id.is_empty():
		session.click_walk_to(logical_pos)
		return
	if hit_kind == "exit" and _active_verb == "walk":
		session.walk_to_exit_and_transition(hit_target_id)
		_refresh_hud()
		return
	if hit_kind == "object_npc":
		var onpc_item := _selected_inv_item_id if (_active_verb == "use" and not _selected_inv_item_id.is_empty()) else ""
		if session.trigger_room_object_npc(hit_target_id, onpc_item):
			_refresh_hud()
			return
	var walk_pos := session.get_target_walk_position(hit_target_id, hit_kind, logical_pos)
	if _active_verb == "walk":
		if session.has_rule_for_target("walk", hit_target_id):
			session.walk_and_perform_verb("walk", hit_target_id, walk_pos)
		else:
			session.click_walk_to(logical_pos)
		_refresh_hud()
		return
	var trigger := _active_verb
	var with_item := ""
	if _active_verb == "use" and not _selected_inv_item_id.is_empty():
		trigger = "use_item_on_npc" if hit_kind == "npc" else "use_item_on_object"
		with_item = _selected_inv_item_id
	session.walk_and_perform_verb(trigger, hit_target_id, walk_pos, with_item)
	_refresh_hud()


func _on_dialog_line_started(line_info: Dictionary) -> void:
	voice_player.stop()
	var asets: Dictionary = loaded_bundle.get("config", {}).get("audio_settings", {})
	var sync_res := AudioAssetManager.compute_dialog_display_duration(
		line_info, str(loaded_bundle.get("project_dir", "")), asets, loaded_bundle
	)
	_dialog_timer_sec = float(sync_res["duration_sec"])
	if sync_res["stream"] != null:
		voice_player.stream = sync_res["stream"]
		voice_player.play()


func _on_story_step_changed(step: Dictionary) -> void:
	if loaded_bundle.is_empty():
		return
	var sm := get_node_or_null("StoryAudioMixer")
	if sm != null and sm.has_method("apply_step_audio"):
		sm.apply_step_audio(loaded_bundle, step)


func _advance_dialog_line() -> void:
	_dialog_timer_sec = 0.0
	voice_player.stop()
	session.advance_active_dialog_or_sequence()
	_refresh_hud()


func _open_save_overlay(allow_saving: bool) -> void:
	save_overlay.visible = true
	do_save_btn.visible = allow_saving
	save_feedback_label.text = ""
	save_slot_list.clear()
	save_slot_list.fixed_icon_size = Vector2i(48, 36)
	var count := SaveManager.get_slot_count(loaded_bundle)
	var show_thumbs := SaveManager.is_thumbnails_enabled(loaded_bundle)
	for sl in SaveManager.list_slots(player_save_root, count):
		var idx := save_slot_list.item_count
		var text := "Platz %02d: %s" % [int(sl["slot_number"]), str(sl["label"])]
		var thumb_tex: Texture2D = SaveManager.load_slot_thumbnail(str(sl.get("thumbnail_path", ""))) if show_thumbs else null
		if thumb_tex != null:
			save_slot_list.add_item(text, thumb_tex)
		else:
			save_slot_list.add_item(text)
		save_slot_list.set_item_metadata(idx, int(sl["slot_number"]))


func _on_save_slot() -> void:
	var sel := save_slot_list.get_selected_items()
	if sel.is_empty():
		save_feedback_label.text = "Bitte wähle einen Speicherplatz aus."
		return
	var slot_num := int(save_slot_list.get_item_metadata(sel[0]))
	var rname := str(session.get_current_room().get("name", "Raum"))
	var thumb := stage_view.capture_stage_thumbnail() if SaveManager.is_thumbnails_enabled(loaded_bundle) else null
	var res := session.save_to_player_slot(slot_num, "Platz %02d – %s" % [slot_num, rname], false, thumb)
	if res["ok"]:
		save_feedback_label.text = "Spielstand in Platz %02d gespeichert." % slot_num
		_open_save_overlay(true)
	else:
		save_feedback_label.text = str(res["error"])


func _on_load_slot() -> void:
	var sel := save_slot_list.get_selected_items()
	if sel.is_empty():
		return
	var slot_num := int(save_slot_list.get_item_metadata(sel[0]))
	if not session.is_active:
		session.bundle = loaded_bundle
		session.lock_manager = ActionLockManager
		session.save_root_dir = player_save_root
	var res := session.load_from_player_slot(slot_num)
	if res["ok"]:
		title_bg_color.visible = false
		title_bg_image.visible = false
		title_overlay.visible = false
		play_container.visible = true
		save_overlay.visible = false
		session.mover.walk_speed = StartMenuDocument.get_walk_speed_px(_selected_walk_speed)
		_sync_music_for_current_state()
		_refresh_hud()
	else:
		save_feedback_label.text = str(res["error"])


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
		_selected_inv_item_id = ""
	if not loaded_bundle.is_empty():
		UiStyleDocument.apply_cursor_for_verb(loaded_bundle, v)


func _refresh_hud() -> void:
	if not session.is_active:
		return
	var rname := str(session.get_current_room().get("name", ""))
	room_title_label.text = "%s – %s" % [str(loaded_bundle.get("config", {}).get("title", "")), rname]
	var locked := session.is_action_bar_locked()
	for b in [verb_walk_btn, verb_look_btn, verb_take_btn, verb_use_btn, verb_open_btn, verb_close_btn, verb_talk_btn]:
		(b as Button).disabled = locked
	next_dialog_btn.disabled = not session.can_advance_weiter()
	_rebuild_inventory_slots()
