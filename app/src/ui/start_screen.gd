extends Control

## Deutscher Startbildschirm der Point&Click Adventure Schmiede 1.0.

signal open_project_selected(path_or_dir: String)
signal open_editor_settings_requested()

@onready var title_label: Label = %TitleLabel
@onready var new_project_button: Button = %NewProjectButton
@onready var open_project_button: Button = %OpenProjectButton
@onready var sample_project_button: Button = %SampleProjectButton
@onready var editor_settings_button: Button = %EditorSettingsButton
@onready var quick_recent_sep: HSeparator = %QuickRecentSep
@onready var quick_recent_header: Label = %QuickRecentHeader
@onready var quick_recent_box: VBoxContainer = %QuickRecentBox
@onready var recent_list_box: VBoxContainer = %RecentListBox
@onready var empty_recent_label: Label = %EmptyRecentLabel
@onready var feedback_label: Label = %FeedbackLabel
@onready var actions_card: PanelContainer = %ActionsCard
@onready var recent_card: PanelContainer = %RecentCard
@onready var new_project_dialog: Window = %NewProjectDialog
@onready var open_project_dialog: FileDialog = %OpenProjectDialog


func _ready() -> void:
	title_label.text = AppConstants.APP_TITLE
	AppTheme.style_primary_button(new_project_button)
	AppTheme.style_card_panel(actions_card)
	AppTheme.style_card_panel(recent_card)

	new_project_button.pressed.connect(func() -> void: new_project_dialog.open_wizard(false))
	sample_project_button.pressed.connect(func() -> void: new_project_dialog.open_wizard(true))
	editor_settings_button.pressed.connect(func() -> void: open_editor_settings_requested.emit())
	open_project_button.pressed.connect(_on_open_project_pressed)
	open_project_dialog.file_selected.connect(_on_project_file_selected)
	new_project_dialog.project_requested.connect(_on_project_requested)

	refresh_recent_list()


func refresh_recent_list() -> void:
	for child in recent_list_box.get_children():
		child.queue_free()
	for qchild in quick_recent_box.get_children():
		qchild.queue_free()

	var entries := ProjectManager.get_recent_projects()
	empty_recent_label.visible = entries.is_empty()

	# Letzte 3 Projekte direkt im Schnellstart anzeigen (1-Klick-Weiterarbeiten!)
	var show_quick := not entries.is_empty()
	quick_recent_sep.visible = show_quick
	quick_recent_header.visible = show_quick
	quick_recent_box.visible = show_quick
	for qi in range(mini(3, entries.size())):
		var qentry: Dictionary = entries[qi]
		var qpath := str(qentry.get("path", ""))
		var qtitle := str(qentry.get("title", qpath.get_file()))
		var qbtn := Button.new()
		qbtn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		qbtn.text = "▶ %s" % qtitle
		qbtn.tooltip_text = qpath
		qbtn.clip_text = true
		qbtn.pressed.connect(func() -> void: _try_open_project(qpath))
		quick_recent_box.add_child(qbtn)

	for entry in entries:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)

		var open_btn := Button.new()
		open_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		open_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		open_btn.clip_text = true
		var proj_path := str(entry.get("path", ""))
		var proj_title := str(entry.get("title", proj_path.get_file()))
		open_btn.text = "%s\n%s" % [proj_title, proj_path]
		open_btn.tooltip_text = proj_path
		open_btn.pressed.connect(func() -> void: _try_open_project(proj_path))
		row.add_child(open_btn)

		var remove_btn := Button.new()
		remove_btn.text = "Entfernen"
		remove_btn.tooltip_text = "Nur aus der Liste entfernen (Dateien bleiben erhalten)"
		remove_btn.pressed.connect(func() -> void:
			ProjectManager.remove_recent_project(proj_path)
			refresh_recent_list()
		)
		row.add_child(remove_btn)
		recent_list_box.add_child(row)


func show_feedback(message: String, is_error: bool) -> void:
	feedback_label.text = message
	feedback_label.visible = not message.is_empty()
	feedback_label.add_theme_color_override("font_color", AppTheme.COLOR_ERROR if is_error else AppTheme.COLOR_SUCCESS)


func _on_open_project_pressed() -> void:
	var default_root := AppConstants.get_default_projects_root()
	if DirAccess.dir_exists_absolute(default_root):
		open_project_dialog.current_dir = default_root
	open_project_dialog.popup_centered(Vector2i(780, 540))


func _on_project_file_selected(file_path: String) -> void:
	_try_open_project(file_path)


func _try_open_project(path_or_dir: String) -> void:
	var res := ProjectManager.open_project(path_or_dir)
	if res["ok"]:
		show_feedback("", false)
		open_project_selected.emit(path_or_dir)
	else:
		show_feedback(res["error"], true)


func _on_project_requested(options: Dictionary) -> void:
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
		show_feedback(res["error"], true)
	else:
		show_feedback("", false)
