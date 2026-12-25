extends Control

## Haupt-Einstiegsszene der Point&Click Adventure Schmiede 1.0 (Update 1.4).
## - Wendet portabel gespeicherte Editor-Schriftgröße & Schriftart an
## - Passt die Fenstergröße beim Start automatisch an FullHD / 2K / 4K an
## - Trennt Editor und reinen AdventurePlayer strikt (AdventurePlayer öffnet NIEMALS den Editor!)

@onready var start_screen: Control = %StartScreen
@onready var workspace_shell: Control = %WorkspaceShell
@onready var standalone_player: Control = %StandalonePlayer
@onready var editor_settings_dialog: Window = %EditorSettingsDialog


func _ready() -> void:
	var ed_cfg := MakerSettings.load_settings()
	apply_editor_settings(ed_cfg)
	get_window().title = AppConstants.APP_TITLE

	ProjectManager.project_loaded.connect(_on_project_loaded)
	ProjectManager.project_closed.connect(_on_project_closed)
	workspace_shell.back_to_start_requested.connect(_show_start_screen)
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
	_show_start_screen()


func apply_editor_settings(settings: Dictionary) -> void:
	theme = MakerSettings.build_editor_theme(settings)
	if workspace_shell != null and workspace_shell.has_method("apply_autosave_settings"):
		workspace_shell.apply_autosave_settings(settings)


func enter_standalone_player_mode(game_dir: String, custom_save_root: String = "") -> Dictionary:
	start_screen.visible = false
	workspace_shell.visible = false
	standalone_player.visible = true
	return standalone_player.boot_from_game_dir(game_dir, custom_save_root)


func enter_standalone_player_launcher() -> void:
	start_screen.visible = false
	workspace_shell.visible = false
	standalone_player.visible = true
	standalone_player.enter_launcher_mode()


func _show_start_screen() -> void:
	start_screen.visible = true
	workspace_shell.visible = false
	standalone_player.visible = false
	start_screen.refresh_recent_list()
	get_window().title = AppConstants.APP_TITLE


func _on_project_loaded(bundle: Dictionary) -> void:
	start_screen.visible = false
	standalone_player.visible = false
	workspace_shell.visible = true
	workspace_shell.refresh_workspace()
	var proj_title := str(bundle.get("config", {}).get("title", "Adventure"))
	get_window().title = "%s – %s" % [proj_title, AppConstants.APP_TITLE]


func _on_project_closed() -> void:
	_show_start_screen()
