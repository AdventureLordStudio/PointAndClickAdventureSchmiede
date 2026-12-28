extends Control

## Haupt-Einstiegsszene der Point&Click Adventure Schmiede v2.0 Relaise 001.
## - Startet im Maker-Modus DIREKT in die leere Ein-Fenster-Raumansicht (KEIN Spiel-Startmenü!)
## - Setzt den exakten Fenstertitel "Point&Click Adventure Schmiede v2.0 Relaise 001"
## - Skaliert automatisch für FullHD / 2K / 4K via content_scale_factor & Grundschrift >= 15 px
## - Trennt Editor und reinen AdventurePlayer strikt (AdventurePlayer öffnet NIEMALS den Editor!)

@onready var single_window_shell: Control = %SingleWindowShell
@onready var start_screen: Control = %StartScreen
@onready var workspace_shell: Control = %WorkspaceShell
@onready var standalone_player: Control = %StandalonePlayer
@onready var editor_settings_dialog: Window = %EditorSettingsDialog


func _ready() -> void:
	var ed_cfg := MakerSettings.load_settings()
	apply_editor_settings(ed_cfg)
	get_window().title = AppConstants.get_app_title()
	get_window().size_changed.connect(func() -> void:
		if not standalone_player.visible:
			MakerSettings.apply_auto_content_scale(get_window())
	)

	ProjectManager.project_loaded.connect(_on_project_loaded)
	ProjectManager.project_closed.connect(_on_project_closed)
	start_screen.open_editor_settings_requested.connect(func() -> void: editor_settings_dialog.open_dialog())
	workspace_shell.open_editor_settings_requested.connect(func() -> void: editor_settings_dialog.open_dialog())
	editor_settings_dialog.settings_applied.connect(apply_editor_settings)

	if RuntimeBootstrap.is_standalone_player_mode():
		var game_dir := RuntimeBootstrap.resolve_standalone_game_dir()
		if not game_dir.is_empty():
			enter_standalone_player_mode(game_dir)
		else:
			enter_standalone_player_launcher()
		return

	MakerSettings.apply_window_startup_geometry(get_window(), ed_cfg)
	get_tree().set_auto_accept_quit(false)
	_show_single_window_maker()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_perform_clean_shutdown()


func _perform_clean_shutdown() -> void:
	## Verhindert Einfrieren/Hängen beim Beenden nach längerer Arbeit:
	## stoppt laufende Test-Sitzungen, schließt alle Popup-Fenster & leert RAM-Caches sofort!
	if single_window_shell != null and single_window_shell.has_method("prepare_for_shutdown"):
		single_window_shell.prepare_for_shutdown()
	if ProjectManager != null and not ProjectManager.current_bundle.is_empty():
		var cache: Variant = ProjectManager.current_bundle.get("_ram_texture_cache", null)
		if typeof(cache) == TYPE_DICTIONARY:
			(cache as Dictionary).clear()
	get_tree().quit(0)


func apply_editor_settings(settings: Dictionary) -> void:
	theme = MakerSettings.build_editor_theme(settings)
	if workspace_shell != null and workspace_shell.has_method("apply_autosave_settings"):
		workspace_shell.apply_autosave_settings(settings)


func enter_standalone_player_mode(game_dir: String, custom_save_root: String = "") -> Dictionary:
	single_window_shell.visible = false
	start_screen.visible = false
	workspace_shell.visible = false
	standalone_player.visible = true
	return standalone_player.boot_from_game_dir(game_dir, custom_save_root)


func enter_standalone_player_launcher() -> void:
	single_window_shell.visible = false
	start_screen.visible = false
	workspace_shell.visible = false
	standalone_player.visible = true
	standalone_player.enter_launcher_mode()


func _show_single_window_maker() -> void:
	single_window_shell.visible = true
	start_screen.visible = false
	workspace_shell.visible = false
	standalone_player.visible = false
	get_window().title = AppConstants.APP_TITLE


func _on_project_loaded(_bundle: Dictionary) -> void:
	if standalone_player.visible:
		return
	single_window_shell.visible = true
	start_screen.visible = false
	workspace_shell.visible = false
	get_window().title = AppConstants.APP_TITLE


func _on_project_closed() -> void:
	_show_single_window_maker()
