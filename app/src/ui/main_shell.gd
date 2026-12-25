extends Control

## Haupt-Einstiegsszene der Point&Click Adventure Schmiede 1.0.
## Schaltet zwischen Startbildschirm und Arbeitsbereich um (und prüft auf eigenständigen Player-Modus).

@onready var start_screen: Control = %StartScreen
@onready var workspace_shell: Control = %WorkspaceShell
@onready var standalone_player: Control = %StandalonePlayer


func _ready() -> void:
	theme = AppTheme.build_theme()
	get_window().title = AppConstants.APP_TITLE

	ProjectManager.project_loaded.connect(_on_project_loaded)
	ProjectManager.project_closed.connect(_on_project_closed)
	workspace_shell.back_to_start_requested.connect(_show_start_screen)

	if RuntimeBootstrap.is_standalone_player_mode():
		var game_dir := RuntimeBootstrap.resolve_standalone_game_dir()
		if not game_dir.is_empty():
			enter_standalone_player_mode(game_dir)
			return

	_show_start_screen()


func enter_standalone_player_mode(game_dir: String, custom_save_root: String = "") -> Dictionary:
	start_screen.visible = false
	workspace_shell.visible = false
	standalone_player.visible = true
	return standalone_player.boot_from_game_dir(game_dir, custom_save_root)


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
