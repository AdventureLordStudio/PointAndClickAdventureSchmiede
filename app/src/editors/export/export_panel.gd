extends Control

## Deutscher Einstellungs- & Export-Assistent (Stufe 9).
## - Spielauflösung (1024×768 bis 4K), Fenstermodus/Vollbild & 4:3-Anpassung
## - Export als eigenständiges Windows-10/11-Spiel (ohne Adventure Schmiede spielbar)
## - Optionale Linux-Exportprüfung

@onready var resolution_option: OptionButton = %ExpResolutionOption
@onready var aspect_option: OptionButton = %ExpAspectOption
@onready var fullscreen_check: CheckBox = %ExpFullscreenCheck
@onready var legacy_43_check: CheckBox = %ExpLegacy43Check
@onready var test_fullscreen_btn: Button = %TestFullscreenButton

@onready var platform_option: OptionButton = %ExpPlatformOption
@onready var target_dir_edit: LineEdit = %ExpTargetDirEdit
@onready var browse_dir_btn: Button = %ExpBrowseDirButton
@onready var icon_path_edit: LineEdit = %ExpIconPathEdit
@onready var browse_icon_btn: Button = %ExpBrowseIconButton
@onready var clear_icon_btn: Button = %ExpClearIconButton
@onready var desktop_shortcut_check: CheckBox = %ExpDesktopShortcutCheck
@onready var exclude_snaps_check: CheckBox = %ExpExcludeSnapsCheck
@onready var exclude_saves_check: CheckBox = %ExpExcludeSavesCheck
@onready var pack_single_file_check: CheckBox = %ExpPackSingleFileCheck
@onready var template_status_label: Label = %TemplateStatusLabel
@onready var exe_preview_label: Label = %ExePreviewLabel
@onready var export_btn: Button = %RunExportButton
@onready var export_log_label: RichTextLabel = %ExportLogLabel
@onready var dir_dialog: FileDialog = %ExportDirDialog
@onready var icon_dialog: FileDialog = %ExportIconDialog

var _rebuilding: bool = false


func _ready() -> void:
	AppTheme.style_primary_button(export_btn)
	_populate_static_options()

	resolution_option.item_selected.connect(_on_display_changed)
	aspect_option.item_selected.connect(_on_display_changed)
	fullscreen_check.toggled.connect(func(_v: bool) -> void: _on_display_changed(0))
	legacy_43_check.toggled.connect(func(_v: bool) -> void: _on_display_changed(0))
	test_fullscreen_btn.pressed.connect(func() -> void: DisplaySettingsHelper.toggle_fullscreen(get_window()))

	platform_option.item_selected.connect(func(_i: int) -> void: _refresh_template_status())
	pack_single_file_check.toggled.connect(func(_v: bool) -> void: _refresh_template_status())
	browse_dir_btn.pressed.connect(func() -> void: dir_dialog.popup_centered(Vector2i(820, 520)))
	dir_dialog.dir_selected.connect(func(d: String) -> void: target_dir_edit.text = d)
	browse_icon_btn.pressed.connect(func() -> void: icon_dialog.popup_centered(Vector2i(780, 500)))
	icon_dialog.file_selected.connect(func(p: String) -> void: icon_path_edit.text = p)
	clear_icon_btn.pressed.connect(func() -> void: icon_path_edit.text = "")
	export_btn.pressed.connect(_on_run_export)


func refresh_from_project() -> void:
	if not ProjectManager.is_project_open:
		return
	_rebuilding = true
	var cfg: Dictionary = ProjectManager.current_bundle.get("config", {})
	var disp: Dictionary = cfg.get("display", {})
	var res_arr: Array = disp.get("resolution", [1920, 1080])
	var res_id := "%dx%d" % [int(res_arr[0]), int(res_arr[1])]
	for i in range(resolution_option.item_count):
		if str(resolution_option.get_item_metadata(i)) == res_id:
			resolution_option.select(i)
			break

	var amode := str(disp.get("aspect_mode", "keep_with_bars"))
	for i in range(aspect_option.item_count):
		if str(aspect_option.get_item_metadata(i)) == amode:
			aspect_option.select(i)
			break

	fullscreen_check.button_pressed = bool(disp.get("fullscreen", false))
	legacy_43_check.button_pressed = bool(disp.get("support_legacy_4_3", true))

	if target_dir_edit.text.strip_edges().is_empty():
		var exe_base := ExportManager.sanitize_executable_name(str(cfg.get("title", "MeinAdventure")))
		target_dir_edit.text = ProjectManager.get_project_dir().get_base_dir().path_join(exe_base + "_Export")

	_refresh_template_status()
	_rebuilding = false


func _populate_static_options() -> void:
	resolution_option.clear()
	for r in AppConstants.SUPPORTED_RESOLUTIONS:
		var idx := resolution_option.item_count
		resolution_option.add_item(str(r["label"]))
		resolution_option.set_item_metadata(idx, str(r["id"]))

	aspect_option.clear()
	for a in AppConstants.ASPECT_MODES:
		var idx := aspect_option.item_count
		aspect_option.add_item(str(a["label"]))
		aspect_option.set_item_metadata(idx, str(a["id"]))

	platform_option.clear()
	for p in ExportManager.SUPPORTED_PLATFORMS:
		var idx := platform_option.item_count
		platform_option.add_item(str(p["label"]))
		platform_option.set_item_metadata(idx, str(p["id"]))


func _on_display_changed(_unused: int) -> void:
	if _rebuilding or not ProjectManager.is_project_open:
		return
	var res_id := str(resolution_option.get_item_metadata(resolution_option.selected)) if resolution_option.selected >= 0 else "1920x1080"
	var res_info := AppConstants.get_resolution_by_id(res_id)
	var disp: Dictionary = ProjectManager.current_bundle["config"]["display"]
	disp["resolution"] = [int(res_info["width"]), int(res_info["height"])]
	disp["aspect_mode"] = str(aspect_option.get_item_metadata(aspect_option.selected)) if aspect_option.selected >= 0 else "keep_with_bars"
	disp["fullscreen"] = fullscreen_check.button_pressed
	disp["support_legacy_4_3"] = legacy_43_check.button_pressed
	ProjectManager.mark_dirty()


func _refresh_template_status() -> void:
	if not ProjectManager.is_project_open:
		return
	var plat := str(platform_option.get_item_metadata(platform_option.selected)) if platform_option.selected >= 0 else "windows_x86_64"
	var title := str(ProjectManager.current_bundle.get("config", {}).get("title", "MeinAdventure"))
	var ext := ".exe" if plat == "windows_x86_64" else ".x86_64"
	var pack_label := "(+ 1 Archivdatei %s)" % GamePackage.PACK_FILENAME if pack_single_file_check.button_pressed else "(+ Ordner game_data/)"
	exe_preview_label.text = "Spiel-Programmname: %s%s  %s" % [ExportManager.sanitize_executable_name(title), ext, pack_label]

	var tpl := ExportManager.find_player_template_binary(plat)
	if not tpl.is_empty():
		template_status_label.text = "✓ Reine AdventurePlayer-Vorlage gefunden (%s) – eigenständige %s wird direkt erzeugt!" % [tpl.get_file(), ext]
		template_status_label.add_theme_color_override("font_color", AppTheme.COLOR_SUCCESS)
	else:
		template_status_label.text = "Hinweis: Es wird das komplette Spielpaket (%s + LIESMICH_SPIELEN.txt) erstellt. Sobald unter templates/windows/AdventurePlayer.exe die Player-Vorlage liegt, wird die %s automatisch mitgepackt." % [GamePackage.PACK_FILENAME if pack_single_file_check.button_pressed else "game_data/", ext]
		template_status_label.add_theme_color_override("font_color", AppTheme.COLOR_ACCENT)


func _on_run_export() -> void:
	if not ProjectManager.is_project_open:
		return
	var plat := str(platform_option.get_item_metadata(platform_option.selected)) if platform_option.selected >= 0 else "windows_x86_64"
	var res := ExportManager.export_standalone_game(ProjectManager.current_bundle, target_dir_edit.text, {
		"platform": plat,
		"exclude_test_snapshots": exclude_snaps_check.button_pressed,
		"exclude_player_saves": exclude_saves_check.button_pressed,
		"pack_single_file": pack_single_file_check.button_pressed,
		"icon_path": icon_path_edit.text.strip_edges(),
		"create_desktop_shortcut": desktop_shortcut_check.button_pressed,
	})
	if not res["ok"]:
		export_log_label.text = "FEHLER beim Export:\n" + str(res["error"])
		ProjectManager.status_message.emit(str(res["error"]), true)
		return

	var data_line := "Gepacktes Spielarchiv: %s (%d Dateien in 1 Datei gepackt)" % [str(res["pack_path"]), int(res["files_copied"])] if bool(res["packed_single_file"]) else "Spieldaten-Ordner: %s (%d Dateien kopiert)" % [str(res["game_data_dir"]), int(res["files_copied"])]
	var shortcut_line := ""
	if bool(res.get("desktop_shortcut_created", false)):
		shortcut_line = "Desktop-Icon: ✓ Direkt auf deinem Windows-Desktop erstellt (plus Desktop_Icon_erstellen.bat im Spielordner)."
	elif not str(res.get("shortcut_helper_bat", "")).is_empty():
		shortcut_line = "Desktop-Icon-Helfer: %s (Doppelklick legt jederzeit das Desktop-Icon an)." % str(res["shortcut_helper_bat"]).get_file()

	var lines: Array[String] = [
		"✓ Export erfolgreich abgeschlossen!",
		"Zielordner: %s" % str(res["export_dir"]),
		data_line,
		"Eigenständige Programmdatei enthalten: %s" % ("Ja (%s)" % str(res["executable_path"]) if bool(res["executable_bundled"]) else "Noch nicht (Player-Vorlage fehlt – siehe LIESMICH_SPIELEN.txt)"),
	]
	if not shortcut_line.is_empty():
		lines.append(shortcut_line)
	lines.append("RAM-Optimierung: Figuren-Gehanimationen, Gegenstände & Mauszeiger werden beim Start einmalig in den Arbeitsspeicher geladen.")
	lines.append("Windows-Hinweis: Unterstützt Windows 10 und Windows 11+ (64-Bit). Windows 7 wird von Godot 4.8 nicht unterstützt.")
	export_log_label.text = "\n".join(lines)
	ProjectManager.status_message.emit("Adventure erfolgreich exportiert nach: %s" % str(res["export_dir"]), false)
