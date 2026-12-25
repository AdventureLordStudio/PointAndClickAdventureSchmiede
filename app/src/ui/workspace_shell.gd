extends Control

## Haupt-Arbeitsbereich der Point&Click Adventure Schmiede 1.0.

signal back_to_start_requested()

@onready var project_title_label: Label = %ProjectTitleLabel
@onready var dirty_badge_label: Label = %DirtyBadgeLabel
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

var _nav_buttons: Dictionary = {}
var _active_section_id: String = "project"


func _ready() -> void:
	AppTheme.style_primary_button(save_button)
	save_button.pressed.connect(_on_save_pressed)
	close_button.pressed.connect(_on_close_pressed)
	unsaved_dialog.confirmed.connect(_close_without_saving)

	paint_editor_panel.asset_saved_to_project.connect(func(rel_path: String) -> void:
		_on_status_message("Grafik gespeichert (%s) – jetzt im Raumeditor verfügbar." % rel_path, false)
	)

	ProjectManager.project_loaded.connect(_on_project_loaded)
	ProjectManager.project_saved.connect(_on_project_saved)
	ProjectManager.project_dirty_changed.connect(_update_dirty_badge)
	ProjectManager.status_message.connect(_on_status_message)

	_build_sidebar()
	select_section("project")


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
		btn.custom_minimum_size = Vector2(0, 40)
		var tag := "Aktiv" if bool(sec["ready"]) else "Stufe %d" % int(sec["stage"])
		btn.text = "%s  [%s]" % [str(sec["title"]), tag]
		var sec_id := str(sec["id"])
		btn.pressed.connect(func() -> void: select_section(sec_id))
		nav_list.add_child(btn)
		_nav_buttons[sec_id] = btn


func _on_save_pressed() -> void:
	if _active_section_id == "project":
		overview_panel.apply_form_to_project()
	ProjectManager.save_current_project()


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
