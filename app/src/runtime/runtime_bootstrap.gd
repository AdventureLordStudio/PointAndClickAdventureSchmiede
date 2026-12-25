class_name RuntimeBootstrap
extends RefCounted

## Erkennt beim Programmstart, ob die Anwendung im Maker-Modus (Editor)
## oder im eigenständigen Spiel-Modus (exportiertes Windows-Adventure ohne Maker)
## gestartet wurde. Unterstützt sowohl das Ein-Datei-Archiv `game_data.pncpack`
## als auch einen offenen `game_data/`-Ordner.


static func is_player_only_binary() -> bool:
	if OS.has_feature("standalone_player_only"):
		return true
	var exe_name := OS.get_executable_path().get_file().to_lower()
	return exe_name.begins_with("adventureplayer")


static func is_standalone_player_mode(args: PackedStringArray = OS.get_cmdline_args()) -> bool:
	if is_player_only_binary():
		return true
	for arg in args:
		if arg == "--player-mode" or arg.begins_with("--game-dir=") or arg.begins_with("--game-pack="):
			return true
	var exe_dir := OS.get_executable_path().get_base_dir()
	if not exe_dir.is_empty():
		if FileAccess.file_exists(exe_dir.path_join(GamePackage.PACK_FILENAME)):
			return true
		if FileAccess.file_exists(exe_dir.path_join("game_data/" + AppConstants.PROJECT_FILENAME)):
			return true
	return false


static func resolve_standalone_game_dir(args: PackedStringArray = OS.get_cmdline_args()) -> String:
	for arg in args:
		if arg.begins_with("--game-pack="):
			return arg.substr("--game-pack=".length()).strip_edges()
		if arg.begins_with("--game-dir="):
			return arg.substr("--game-dir=".length()).strip_edges()
	var exe_dir := OS.get_executable_path().get_base_dir()
	var packed := exe_dir.path_join(GamePackage.PACK_FILENAME)
	if FileAccess.file_exists(packed):
		return packed
	var bundled := exe_dir.path_join("game_data")
	if FileAccess.file_exists(bundled.path_join(AppConstants.PROJECT_FILENAME)):
		return bundled
	return ""
