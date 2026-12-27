extends Window

## Einfacher Assistent zum Anlegen eines neuen Adventure-Projekts („wie für Dummies“).
## Verwendet ein eigenes Window mit Scrollbereich + fest verankerter Fußzeile,
## damit die Schaltflächen „Adventure anlegen“ und „Abbrechen“ bei jeder Bildschirmgröße sichtbar bleiben!

signal project_requested(options: Dictionary)

const DEFAULT_EMPTY_TITLE := "Mein erstes Adventure"
const DEFAULT_SAMPLE_TITLE := "Flucht aus der finsteren Höhle"

@onready var bg_panel: PanelContainer = %BgPanel
@onready var extra_options_card: PanelContainer = %ExtraOptionsCard
@onready var title_input: LineEdit = %TitleInput
@onready var author_input: LineEdit = %AuthorInput
@onready var base_dir_input: LineEdit = %BaseDirInput
@onready var browse_button: Button = %BrowseButton
@onready var folder_preview_label: Label = %FolderPreviewLabel
@onready var resolution_option: OptionButton = %ResolutionOption
@onready var aspect_option: OptionButton = %AspectOption
@onready var art_style_option: OptionButton = %ArtStyleOption
@onready var voice_later_check: CheckBox = %VoiceLaterCheck
@onready var sample_check: CheckBox = %SampleCheck
@onready var sample_info_label: Label = %SampleInfoLabel
@onready var error_label: Label = %ErrorLabel
@onready var cancel_button: Button = %CancelButton
@onready var create_button: Button = %CreateButton
@onready var dir_dialog: FileDialog = %DirDialog


func _ready() -> void:
	title = "Neues Adventure erstellen"
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = AppTheme.COLOR_BG
	bg_sb.set_content_margin_all(0)
	bg_panel.add_theme_stylebox_override("panel", bg_sb)
	AppTheme.style_card_panel(extra_options_card)
	AppTheme.style_primary_button(create_button)

	_populate_dropdowns()
	browse_button.pressed.connect(_on_browse_pressed)
	title_input.text_changed.connect(_on_path_inputs_changed)
	title_input.text_submitted.connect(func(_t: String) -> void: _on_confirmed())
	base_dir_input.text_changed.connect(_on_path_inputs_changed)
	sample_check.toggled.connect(_on_sample_toggled)
	dir_dialog.dir_selected.connect(_on_dir_selected)
	cancel_button.pressed.connect(hide)
	create_button.pressed.connect(_on_confirmed)
	close_requested.connect(hide)
	_reset_defaults(false)


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		hide()
		get_viewport().set_input_as_handled()


func open_wizard(default_sample: bool = false) -> void:
	_reset_defaults(default_sample)
	var win_size := Vector2i(860, 580)
	var parent_win := get_parent().get_window() if get_parent() != null else null
	if parent_win != null:
		var max_w := maxi(680, parent_win.size.x - 40)
		var max_h := maxi(500, parent_win.size.y - 40)
		win_size = Vector2i(mini(860, max_w), mini(600, max_h))
	popup_centered(win_size)
	title_input.grab_focus()


func _populate_dropdowns() -> void:
	resolution_option.clear()
	for entry in AppConstants.SUPPORTED_RESOLUTIONS:
		resolution_option.add_item(entry["label"])
	resolution_option.select(2) # 1920x1080 Empfohlen

	aspect_option.clear()
	for entry in AppConstants.ASPECT_MODES:
		aspect_option.add_item(entry["label"])
	aspect_option.select(0)

	art_style_option.clear()
	for entry in AppConstants.ART_STYLES:
		art_style_option.add_item(entry["label"])
	art_style_option.select(0)


func _reset_defaults(default_sample: bool = false, override_root: String = "") -> void:
	var base_root := override_root if not override_root.strip_edges().is_empty() else AppConstants.get_default_projects_root()
	var base_title := DEFAULT_SAMPLE_TITLE if default_sample else DEFAULT_EMPTY_TITLE
	var chosen_title := base_title
	var suffix := 2
	while FileAccess.file_exists(base_root.path_join(IdGenerator.slugify(chosen_title)).path_join(AppConstants.PROJECT_FILENAME)):
		chosen_title = "%s %d" % [base_title, suffix]
		suffix += 1
	title_input.text = chosen_title
	author_input.text = ""
	base_dir_input.text = base_root
	resolution_option.select(2)
	aspect_option.select(0)
	art_style_option.select(0)
	voice_later_check.button_pressed = true
	sample_check.set_pressed_no_signal(default_sample)
	sample_info_label.visible = default_sample
	error_label.text = ""
	error_label.visible = false
	_update_folder_preview()


func _on_sample_toggled(pressed_now: bool) -> void:
	sample_info_label.visible = pressed_now
	var cur := title_input.text.strip_edges()
	if pressed_now and (cur.is_empty() or cur == DEFAULT_EMPTY_TITLE):
		title_input.text = DEFAULT_SAMPLE_TITLE
	elif not pressed_now and cur == DEFAULT_SAMPLE_TITLE:
		title_input.text = DEFAULT_EMPTY_TITLE
	_update_folder_preview()


func _on_browse_pressed() -> void:
	var start_dir := base_dir_input.text.strip_edges()
	if DirAccess.dir_exists_absolute(start_dir):
		dir_dialog.current_dir = start_dir
	dir_dialog.popup_centered(Vector2i(760, 520))


func _on_dir_selected(dir_path: String) -> void:
	base_dir_input.text = dir_path
	_update_folder_preview()


func _on_path_inputs_changed(_new_text: String) -> void:
	_update_folder_preview()


func _compute_target_dir() -> String:
	var base := base_dir_input.text.strip_edges()
	var slug := IdGenerator.slugify(title_input.text)
	return base.path_join(slug)


func _update_folder_preview() -> void:
	folder_preview_label.text = "Projektordner: %s" % _compute_target_dir()


func _on_confirmed() -> void:
	var proj_title := title_input.text.strip_edges()
	var base := base_dir_input.text.strip_edges()
	if proj_title.is_empty():
		_show_error("Bitte gib einen Namen für dein Adventure ein.")
		return
	if base.is_empty():
		_show_error("Bitte wähle einen Speicherordner aus.")
		return

	var res_entry: Dictionary = AppConstants.SUPPORTED_RESOLUTIONS[resolution_option.selected]
	var aspect_entry: Dictionary = AppConstants.ASPECT_MODES[aspect_option.selected]
	var style_entry: Dictionary = AppConstants.ART_STYLES[art_style_option.selected]

	hide()
	project_requested.emit({
		"target_dir": _compute_target_dir(),
		"title": proj_title,
		"author": author_input.text.strip_edges(),
		"resolution": Vector2i(int(res_entry["width"]), int(res_entry["height"])),
		"aspect_mode": str(aspect_entry["id"]),
		"art_style": str(style_entry["id"]),
		"voice_enabled": not voice_later_check.button_pressed,
		"create_starter_sample": sample_check.button_pressed,
	})


func _show_error(message: String) -> void:
	error_label.text = message
	error_label.visible = true
