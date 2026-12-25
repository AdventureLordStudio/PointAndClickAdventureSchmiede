extends Window

## Dialog für portabel gespeicherte Editor-Einstellungen (Update 1.4):
## Schriftgröße (12–24 pt unabhängig von Windows), Editor-Schriftart, Auto-Speichern & Backups.

signal settings_applied(settings: Dictionary)

@onready var bg_panel: PanelContainer = %BgPanel
@onready var preview_card: PanelContainer = %PreviewCard
@onready var font_option: OptionButton = %EditorFontOption
@onready var size_slider: HSlider = %EditorFontSizeSlider
@onready var size_value_label: Label = %EditorFontSizeValueLabel
@onready var autosave_option: OptionButton = %AutoSaveOption
@onready var backup_option: OptionButton = %BackupCountOption
@onready var start_max_check: CheckBox = %StartMaxCheck
@onready var preview_label: Label = %FontPreviewLabel
@onready var portable_info_label: Label = %PortableInfoLabel
@onready var reset_btn: Button = %ResetButton
@onready var cancel_btn: Button = %CancelButton
@onready var apply_btn: Button = %ApplySaveButton


func _ready() -> void:
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = AppTheme.COLOR_BG
	bg_sb.set_content_margin_all(0)
	bg_panel.add_theme_stylebox_override("panel", bg_sb)
	AppTheme.style_card_panel(preview_card)
	AppTheme.style_primary_button(apply_btn)

	_populate_options()
	font_option.item_selected.connect(func(_i: int) -> void: _update_preview())
	size_slider.value_changed.connect(func(_v: float) -> void: _update_preview())
	reset_btn.pressed.connect(_on_reset_defaults)
	cancel_btn.pressed.connect(hide)
	apply_btn.pressed.connect(_on_apply_pressed)
	close_requested.connect(hide)


func open_dialog() -> void:
	_populate_options()
	var cfg := MakerSettings.load_settings()
	_load_into_ui(cfg)
	portable_info_label.text = "Portabler Speicherort: %s  |  Projekte: %s  |  Eigene Schriften: %s" % [
		MakerSettings.get_settings_path(),
		AppConstants.get_default_projects_root(),
		AppConstants.get_portable_fonts_dir(),
	]
	popup_centered(Vector2i(760, 560))


func _populate_options() -> void:
	font_option.clear()
	var fonts := FontManager.get_all_fonts({}, "editor")
	# Zusätzlich auch alle weiteren Schriften anbieten, falls der Nutzer etwas Besonderes mag
	var all_fonts := FontManager.get_all_fonts({})
	var added_ids := {}
	for f in fonts:
		var fid := str(f["id"])
		added_ids[fid] = true
		var idx := font_option.item_count
		font_option.add_item("★ " + str(f["name"]))
		font_option.set_item_metadata(idx, fid)
	for f in all_fonts:
		var fid := str(f["id"])
		if added_ids.has(fid):
			continue
		var idx := font_option.item_count
		font_option.add_item("[%s] %s" % [FontManager.get_category_label(str(f.get("category", ""))), str(f["name"])])
		font_option.set_item_metadata(idx, fid)

	autosave_option.clear()
	for entry in MakerSettings.AUTOSAVE_INTERVAL_OPTIONS:
		var idx := autosave_option.item_count
		autosave_option.add_item(str(entry["label"]))
		autosave_option.set_item_metadata(idx, int(entry["minutes"]))

	backup_option.clear()
	for cnt in MakerSettings.BACKUP_COUNT_OPTIONS:
		var idx := backup_option.item_count
		backup_option.add_item("Letzte %d Sicherungen behalten" % int(cnt))
		backup_option.set_item_metadata(idx, int(cnt))


func _load_into_ui(cfg: Dictionary) -> void:
	var target_fid := str(cfg.get("editor_font_id", FontManager.DEFAULT_EDITOR_FONT_ID))
	for i in range(font_option.item_count):
		if str(font_option.get_item_metadata(i)) == target_fid:
			font_option.select(i)
			break
	size_slider.value = float(clampi(int(cfg.get("editor_font_size", 15)), MakerSettings.MIN_FONT_SIZE, MakerSettings.MAX_FONT_SIZE))
	var target_auto := int(cfg.get("autosave_interval_minutes", 3))
	for i in range(autosave_option.item_count):
		if int(autosave_option.get_item_metadata(i)) == target_auto:
			autosave_option.select(i)
			break
	var target_bak := int(cfg.get("max_project_backups", 5))
	for i in range(backup_option.item_count):
		if int(backup_option.get_item_metadata(i)) == target_bak:
			backup_option.select(i)
			break
	start_max_check.button_pressed = bool(cfg.get("start_maximized", true))
	_update_preview()


func _update_preview() -> void:
	var fsize := int(roundf(size_slider.value))
	size_value_label.text = "%d pt" % fsize
	preview_label.add_theme_font_size_override("font_size", fsize)
	var fid := str(font_option.get_item_metadata(font_option.selected)) if font_option.selected >= 0 else FontManager.DEFAULT_EDITOR_FONT_ID
	var fnt := FontManager.load_font(fid)
	if fnt != null:
		preview_label.add_theme_font_override("font", fnt)
	else:
		preview_label.remove_theme_font_override("font")


func _on_reset_defaults() -> void:
	_load_into_ui(MakerSettings.get_default_settings())


func _on_apply_pressed() -> void:
	var new_cfg := MakerSettings.load_settings()
	new_cfg["editor_font_id"] = str(font_option.get_item_metadata(font_option.selected)) if font_option.selected >= 0 else FontManager.DEFAULT_EDITOR_FONT_ID
	new_cfg["editor_font_size"] = int(roundf(size_slider.value))
	new_cfg["autosave_interval_minutes"] = int(autosave_option.get_item_metadata(autosave_option.selected)) if autosave_option.selected >= 0 else 3
	new_cfg["max_project_backups"] = int(backup_option.get_item_metadata(backup_option.selected)) if backup_option.selected >= 0 else 5
	new_cfg["start_maximized"] = start_max_check.button_pressed
	var saved := MakerSettings.save_settings(new_cfg)
	if saved["ok"]:
		settings_applied.emit(saved["settings"])
	hide()
