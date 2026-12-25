extends Control

## Haupt-Arbeitsbereich der Point&Click Adventure Schmiede 1.0.

signal back_to_start_requested()
signal open_editor_settings_requested()

@onready var app_badge: Label = %AppBadge
@onready var sidebar_panel: PanelContainer = %SidebarPanel
@onready var project_title_label: Label = %ProjectTitleLabel
@onready var dirty_badge_label: Label = %DirtyBadgeLabel
@onready var editor_settings_top_button: Button = %EditorSettingsTopButton
@onready var save_button: Button = %SaveButton
@onready var close_button: Button = %CloseButton
@onready var nav_list: VBoxContainer = %NavList
@onready var overview_panel: ScrollContainer = %ProjectOverviewPanel
@onready var room_editor_panel: Control = %RoomEditorPanel
@onready var paint_editor_panel: Control = %PaintEditorPanel
@onready var character_editor_panel: Control = %CharacterEditorPanel
@onready var item_editor_panel: Control = %ItemEditorPanel
@onready var dialog_editor_panel: Control = %DialogEditorPanel
@onready var event_editor_panel: Control = %EventEditorPanel
@onready var puzzle_editor_panel: Control = %PuzzleEditorPanel
@onready var cutscene_editor_panel: Control = %CutsceneEditorPanel
@onready var chapter_editor_panel: Control = %ChapterEditorPanel
@onready var test_mode_panel: Control = %TestModePanel
@onready var audio_editor_panel: Control = %AudioEditorPanel
@onready var export_panel: Control = %ExportPanel
@onready var ui_style_editor_panel: Control = %UiStyleEditorPanel
@onready var placeholder_panel: ScrollContainer = %StagePlaceholderPanel
@onready var status_label: Label = %StatusLabel
@onready var unsaved_dialog: ConfirmationDialog = %UnsavedDialog
@onready var autosave_timer: Timer = %AutoSaveTimer

var _nav_buttons: Dictionary = {}
var _active_section_id: String = "project"
var _autosave_minutes: int = 3
var _max_backups: int = 5


func _ready() -> void:
	app_badge.text = AppConstants.APP_SHORT_TITLE
	AppTheme.style_primary_button(save_button)
	editor_settings_top_button.pressed.connect(func() -> void: open_editor_settings_requested.emit())
	save_button.pressed.connect(_on_save_pressed)
	close_button.pressed.connect(_on_close_pressed)
	unsaved_dialog.confirmed.connect(_close_without_saving)
	autosave_timer.timeout.connect(_on_autosave_timeout)

	paint_editor_panel.asset_saved_to_project.connect(func(rel_path: String) -> void:
		_on_status_message("Grafik gespeichert (%s) – jetzt im Raumeditor verfügbar." % rel_path, false)
	)

	ProjectManager.project_loaded.connect(_on_project_loaded)
	ProjectManager.project_saved.connect(_on_project_saved)
	ProjectManager.project_dirty_changed.connect(_update_dirty_badge)
	ProjectManager.status_message.connect(_on_status_message)

	apply_autosave_settings(MakerSettings.load_settings())
	_build_sidebar()
	select_section("project")


func apply_autosave_settings(settings: Dictionary) -> void:
	_autosave_minutes = clampi(int(settings.get("autosave_interval_minutes", 3)), 0, 60)
	_max_backups = clampi(int(settings.get("max_project_backups", 5)), 1, 20)
	var fsize := clampi(int(settings.get("editor_font_size", 15)), MakerSettings.MIN_FONT_SIZE, MakerSettings.MAX_FONT_SIZE)
	if sidebar_panel != null:
		sidebar_panel.custom_minimum_size.x = float(maxi(270, int(roundf(float(fsize) * 18.5))))
	if autosave_timer == null:
		return
	if _autosave_minutes <= 0:
		autosave_timer.stop()
	else:
		autosave_timer.wait_time = float(_autosave_minutes * 60)
		if autosave_timer.is_stopped():
			autosave_timer.start()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not ProjectManager.is_project_open:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed and event.keycode == KEY_S:
			_on_save_pressed()
			get_viewport().set_input_as_handled()


func refresh_workspace() -> void:
	if not ProjectManager.is_project_open:
		return
	var config := ProjectManager.get_config()
	project_title_label.text = str(config.get("title", "Unbenanntes Adventure"))
	_update_dirty_badge(ProjectManager.is_dirty)
	overview_panel.refresh_from_project()
	chapter_editor_panel.refresh_from_project()
	room_editor_panel.refresh_from_project()
	character_editor_panel.refresh_from_project()
	item_editor_panel.refresh_from_project()
	dialog_editor_panel.refresh_from_project()
	event_editor_panel.refresh_from_project()
	puzzle_editor_panel.refresh_from_project()
	cutscene_editor_panel.refresh_from_project()
	ui_style_editor_panel.refresh_from_project()
	audio_editor_panel.refresh_from_project()
	test_mode_panel.refresh_from_project()
	export_panel.refresh_from_project()
	select_section(_active_section_id)


func select_section(section_id: String) -> void:
	_active_section_id = section_id
	var selected_section: Dictionary = AppConstants.WORKSPACE_SECTIONS[0]
	for sec in AppConstants.WORKSPACE_SECTIONS:
		if str(sec["id"]) == section_id:
			selected_section = sec
			break

	for key in _nav_buttons.keys():
		var btn: Button = _nav_buttons[key]
		btn.button_pressed = (key == section_id)

	overview_panel.visible = false
	chapter_editor_panel.visible = false
	room_editor_panel.visible = false
	paint_editor_panel.visible = false
	character_editor_panel.visible = false
	item_editor_panel.visible = false
	dialog_editor_panel.visible = false
	event_editor_panel.visible = false
	puzzle_editor_panel.visible = false
	cutscene_editor_panel.visible = false
	ui_style_editor_panel.visible = false
	audio_editor_panel.visible = false
	test_mode_panel.visible = false
	export_panel.visible = false
	placeholder_panel.visible = false

	match section_id:
		"project":
			overview_panel.visible = true
			overview_panel.refresh_from_project()
		"chapters":
			chapter_editor_panel.visible = true
			chapter_editor_panel.refresh_from_project()
		"rooms":
			room_editor_panel.visible = true
			room_editor_panel.refresh_from_project()
		"paint":
			paint_editor_panel.visible = true
		"characters":
			character_editor_panel.visible = true
			character_editor_panel.refresh_from_project()
		"items":
			item_editor_panel.visible = true
			item_editor_panel.refresh_from_project()
		"dialogs":
			dialog_editor_panel.visible = true
			dialog_editor_panel.refresh_from_project()
		"events":
			event_editor_panel.visible = true
			event_editor_panel.refresh_from_project()
		"puzzles":
			puzzle_editor_panel.visible = true
			puzzle_editor_panel.refresh_from_project()
		"cutscenes":
			cutscene_editor_panel.visible = true
			cutscene_editor_panel.refresh_from_project()
		"ui_style":
			ui_style_editor_panel.visible = true
			ui_style_editor_panel.refresh_from_project()
		"audio":
			audio_editor_panel.visible = true
			audio_editor_panel.refresh_from_project()
		"testing":
			test_mode_panel.visible = true
			test_mode_panel.refresh_from_project()
		"export":
			export_panel.visible = true
			export_panel.refresh_from_project()
		_:
			placeholder_panel.visible = true
			placeholder_panel.configure(selected_section)


func _build_sidebar() -> void:
	for child in nav_list.get_children():
		child.queue_free()
	_nav_buttons.clear()

	for sec in AppConstants.WORKSPACE_SECTIONS:
		var btn := Button.new()
		btn.toggle_mode = true
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.clip_text = true
		btn.custom_minimum_size = Vector2(0, 38)
		btn.text = str(sec["title"])
		btn.tooltip_text = str(sec["title"])
		var sec_id := str(sec["id"])
		btn.pressed.connect(func() -> void: select_section(sec_id))
		nav_list.add_child(btn)
		_nav_buttons[sec_id] = btn


func _on_save_pressed() -> void:
	if _active_section_id == "project":
		overview_panel.apply_form_to_project()
	var res := ProjectManager.save_current_project()
	if bool(res.get("ok", false)):
		var bres := ProjectRepository.create_project_backup(ProjectManager.current_bundle, _max_backups)
		if bool(bres.get("ok", false)):
			_on_status_message("✓ Projekt gespeichert & Sicherungskopie in _backups/ aktualisiert.", false)


func _on_autosave_timeout() -> void:
	if not visible or not ProjectManager.is_project_open or not ProjectManager.is_dirty:
		return
	if _active_section_id == "project":
		overview_panel.apply_form_to_project()
	var res := ProjectManager.save_current_project()
	if bool(res.get("ok", false)):
		ProjectRepository.create_project_backup(ProjectManager.current_bundle, _max_backups)
		var now_t := Time.get_time_string_from_system().substr(0, 5)
		_on_status_message("✓ Automatisches Speichern & Backup erstellt (%s Uhr)." % now_t, false)


func _on_close_pressed() -> void:
	if ProjectManager.is_dirty:
		unsaved_dialog.popup_centered()
	else:
		_close_without_saving()


func _close_without_saving() -> void:
	ProjectManager.close_current_project()
	back_to_start_requested.emit()


func _on_project_loaded(_bundle: Dictionary) -> void:
	refresh_workspace()


func _on_project_saved(_project_dir: String) -> void:
	var config := ProjectManager.get_config()
	project_title_label.text = str(config.get("title", "Unbenanntes Adventure"))
	_update_dirty_badge(ProjectManager.is_dirty)
	if _active_section_id == "project":
		overview_panel.refresh_from_project()


func _update_dirty_badge(dirty: bool) -> void:
	if dirty:
		dirty_badge_label.text = "● Ungespeicherte Änderungen"
		dirty_badge_label.add_theme_color_override("font_color", AppTheme.COLOR_ACCENT)
	else:
		dirty_badge_label.text = "✓ Alle Änderungen gespeichert"
		dirty_badge_label.add_theme_color_override("font_color", AppTheme.COLOR_SUCCESS)


func _on_status_message(text: String, is_error: bool) -> void:
	status_label.text = text
	status_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_MUTED)
