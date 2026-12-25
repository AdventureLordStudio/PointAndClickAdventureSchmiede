class_name ExportManager
extends RefCounted

## Export-Manager für eigenständige Windows-10/11-Spiele (Stufe 9).
## Erstellt einen sauberen, eigenständig spielbaren Spiel-Ordner:
##   <ExportOrdner>/
##     ├── <Spielname>.exe         (sofern Player-Vorlage vorhanden)
##     ├── game_data/              (komplettes Adventure ohne Test-Snapshots & .bak-Dateien)
##     ├── export_manifest.json    (Metadaten, Auflösung, Vollbild, Plattform)
##     └── LIESMICH_SPIELEN.txt    (einfache deutsche Startanleitung)
## Spieler benötigen die Adventure Schmiede NICHT zum Spielen!

const SUPPORTED_PLATFORMS := [
	{"id": "windows_x86_64", "label": "Windows 10 / 11+ (64-Bit) – Priorität", "ext": ".exe"},
	{"id": "linux_x86_64", "label": "Linux (64-Bit) – Optional", "ext": ".x86_64"},
]


static func sanitize_executable_name(title: String) -> String:
	var clean := title.strip_edges()
	if clean.is_empty():
		return "MeinAdventure"
	var out := ""
	for i in range(clean.length()):
		var ch := clean.substr(i, 1)
		match ch:
			"ä": out += "ae"
			"ö": out += "oe"
			"ü": out += "ue"
			"Ä": out += "Ae"
			"Ö": out += "Oe"
			"Ü": out += "Ue"
			"ß": out += "ss"
			" ", "-", ".": out += "_"
			_:
				var code := ch.unicode_at(0)
				if (code >= 48 and code <= 57) or (code >= 65 and code <= 90) or (code >= 97 and code <= 122) or ch == "_":
					out += ch
	while out.contains("__"):
		out = out.replace("__", "_")
	out = out.strip_edges().trim_prefix("_").trim_suffix("_")
	return out if not out.is_empty() else "MeinAdventure"


static func find_player_template_binary(platform_id: String = "windows_x86_64", custom_template_path: String = "") -> String:
	if not custom_template_path.strip_edges().is_empty() and FileAccess.file_exists(custom_template_path):
		return custom_template_path
	var candidates: Array[String] = []
	var exe_dir := OS.get_executable_path().get_base_dir()
	var proj_root := ProjectSettings.globalize_path("res://").get_base_dir()
	var filename := "AdventurePlayer.exe" if platform_id == "windows_x86_64" else "AdventurePlayer.x86_64"
	var subdir := "windows" if platform_id == "windows_x86_64" else "linux"

	candidates.append(exe_dir.path_join("templates").path_join(subdir).path_join(filename))
	candidates.append(proj_root.path_join("templates").path_join(subdir).path_join(filename))
	candidates.append(proj_root.get_base_dir().path_join("templates").path_join(subdir).path_join(filename))

	for c in candidates:
		if FileAccess.file_exists(c):
			return c
	return ""


static func export_standalone_game(
	bundle: Dictionary,
	target_dir: String,
	options: Dictionary = {}
) -> Dictionary:
	var project_dir := str(bundle.get("project_dir", "")).strip_edges()
	if project_dir.is_empty():
		return {"ok": false, "error": "Bitte speichere das Projekt zuerst, bevor du es exportierst."}

	var clean_target := target_dir.strip_edges()
	if clean_target.is_empty():
		return {"ok": false, "error": "Bitte wähle einen gültigen Zielordner für den Export aus."}

	var platform_id := str(options.get("platform", "windows_x86_64"))
	var exclude_test_snapshots := bool(options.get("exclude_test_snapshots", true))
	var exclude_player_saves := bool(options.get("exclude_player_saves", true))
	var pack_single_file := bool(options.get("pack_single_file", true))
	var custom_template := str(options.get("template_binary_path", ""))
	var custom_icon_path := str(options.get("icon_path", "")).strip_edges()
	var create_desktop_shortcut := bool(options.get("create_desktop_shortcut", false))

	# Zuerst aktuellen Projektstand sauber speichern
	var save_res := ProjectRepository.save_project(bundle)
	if not save_res["ok"]:
		return {"ok": false, "error": "Projekt konnte vor dem Export nicht gespeichert werden: %s" % str(save_res["error"])}

	var mk_err := DirAccess.make_dir_recursive_absolute(clean_target)
	if mk_err != OK:
		return {"ok": false, "error": "Exportordner konnte nicht erstellt werden: %s" % clean_target}

	var game_data_dir := clean_target.path_join("game_data")
	var pack_out_path := ""
	var files_count := 0
	if pack_single_file:
		pack_out_path = clean_target.path_join(GamePackage.PACK_FILENAME)
		var pack_res := GamePackage.pack_directory_to_file(
			project_dir, pack_out_path, exclude_test_snapshots, exclude_player_saves
		)
		if not pack_res["ok"]:
			return {"ok": false, "error": str(pack_res["error"])}
		files_count = int(pack_res["files_packed"])
	else:
		var copy_stats := {"files_copied": 0, "skipped": 0}
		var copy_err := _copy_project_dir_clean(
			project_dir, game_data_dir, exclude_test_snapshots, exclude_player_saves, copy_stats
		)
		if not copy_err.is_empty():
			return {"ok": false, "error": copy_err}
		files_count = int(copy_stats["files_copied"])

	var cfg: Dictionary = bundle.get("config", {})
	var game_title := str(cfg.get("title", "Mein Adventure"))
	var exe_base := sanitize_executable_name(game_title)
	var exe_ext := ".exe" if platform_id == "windows_x86_64" else ".x86_64"
	var exe_filename := exe_base + exe_ext
	var exe_out_path := clean_target.path_join(exe_filename)

	var template_path := find_player_template_binary(platform_id, custom_template)
	var bundled_executable := false
	if not template_path.is_empty():
		if DirAccess.copy_absolute(template_path, exe_out_path) == OK:
			bundled_executable = true
			var tpl_pck := template_path.get_basename() + ".pck"
			if FileAccess.file_exists(tpl_pck):
				DirAccess.copy_absolute(tpl_pck, clean_target.path_join(exe_base + ".pck"))

	# Optionales Spiel-Icon (.ico) mitkopieren
	var copied_icon_path := ""
	if not custom_icon_path.is_empty() and FileAccess.file_exists(custom_icon_path):
		var icon_dest := clean_target.path_join("game_icon." + custom_icon_path.get_extension().to_lower())
		if DirAccess.copy_absolute(custom_icon_path, icon_dest) == OK:
			copied_icon_path = icon_dest

	# Windows Desktop-Icon-Helfer-Batch erzeugen + optional direkt Desktop-Verknüpfung erstellen
	var shortcut_bat_path := ""
	var desktop_shortcut_created := false
	if platform_id == "windows_x86_64":
		shortcut_bat_path = _write_windows_shortcut_helper(clean_target, game_title, exe_filename, copied_icon_path.get_file())
		if create_desktop_shortcut and bundled_executable:
			desktop_shortcut_created = create_windows_desktop_shortcut(game_title, exe_out_path, copied_icon_path)

	var manifest := {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"exported_by": AppConstants.APP_TITLE,
		"exported_utc": Time.get_datetime_string_from_system(true, true),
		"platform": platform_id,
		"game_title": game_title,
		"executable_name": exe_filename,
		"executable_bundled": bundled_executable,
		"packed_single_file": pack_single_file,
		"package_filename": GamePackage.PACK_FILENAME if pack_single_file else "",
		"icon_file": copied_icon_path.get_file(),
		"shortcut_helper_bat": shortcut_bat_path.get_file(),
		"desktop_shortcut_created": desktop_shortcut_created,
		"display": cfg.get("display", {}).duplicate(true),
		"voice_enabled": bool(cfg.get("audio_settings", {}).get("voice_enabled", false)),
		"files_copied": files_count,
		"windows_compatibility_note": "Unterstützt Windows 10 und Windows 11+ (64-Bit). Windows 7 wird von Godot 4.8 nicht unterstützt.",
	}
	var man_err := ProjectRepository._write_json_safe(clean_target.path_join("export_manifest.json"), manifest)
	if not man_err.is_empty():
		return {"ok": false, "error": man_err}

	_write_readme(clean_target, game_title, exe_filename, bundled_executable, platform_id, pack_single_file)

	return {
		"ok": true,
		"export_dir": clean_target,
		"game_data_dir": game_data_dir if not pack_single_file else "",
		"pack_path": pack_out_path,
		"packed_single_file": pack_single_file,
		"executable_path": exe_out_path if bundled_executable else "",
		"executable_bundled": bundled_executable,
		"shortcut_helper_bat": shortcut_bat_path,
		"desktop_shortcut_created": desktop_shortcut_created,
		"files_copied": files_count,
		"manifest": manifest,
		"error": "",
	}


static func create_windows_desktop_shortcut(game_title: String, exe_abs_path: String, icon_abs_path: String = "") -> bool:
	## Erzeugt unter Windows 10/11 eine echte .lnk-Verknüpfung auf dem Benutzer-Desktop.
	if OS.get_name() != "Windows":
		return false
	var safe_title := game_title.strip_edges().replace("\"", "").replace("'", "")
	if safe_title.is_empty():
		safe_title = "Mein Adventure"
	var exe_win := exe_abs_path.replace("/", "\\")
	var dir_win := exe_abs_path.get_base_dir().replace("/", "\\")
	var ico_win := icon_abs_path.replace("/", "\\") if (not icon_abs_path.is_empty() and icon_abs_path.to_lower().ends_with(".ico")) else exe_win
	var ps := "$s=(New-Object -COM WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop') + '\\%s.lnk'); $s.TargetPath='%s'; $s.WorkingDirectory='%s'; $s.IconLocation='%s'; $s.Save()" % [
		safe_title, exe_win.replace("'", "''"), dir_win.replace("'", "''"), ico_win.replace("'", "''")
	]
	var out: Array = []
	var code := OS.execute("powershell.exe", ["-NoProfile", "-ExecutionPolicy", "Bypass", "-Command", ps], out, true)
	return code == 0


static func _write_windows_shortcut_helper(export_dir: String, game_title: String, exe_name: String, icon_file: String = "") -> String:
	var bat_path := export_dir.path_join("Desktop_Icon_erstellen.bat")
	var safe_title := game_title.strip_edges().replace("\"", "").replace("'", "")
	if safe_title.is_empty():
		safe_title = "Mein Adventure"
	var icon_expr := "%~dp0" + icon_file if (not icon_file.is_empty() and icon_file.to_lower().ends_with(".ico")) else "%~dp0" + exe_name
	var lines: Array[String] = [
		"@echo off",
		"chcp 65001 >nul",
		"set \"TARGET=%~dp0" + exe_name + "\"",
		"set \"WORKDIR=%~dp0\"",
		"set \"ICON=" + icon_expr + "\"",
		"powershell -NoProfile -ExecutionPolicy Bypass -Command \"$s=(New-Object -COM WScript.Shell).CreateShortcut([Environment]::GetFolderPath('Desktop') + '\\" + safe_title + ".lnk'); $s.TargetPath=$env:TARGET; $s.WorkingDirectory=$env:WORKDIR; $s.IconLocation=$env:ICON; $s.Save()\"",
		"echo Desktop-Verknuepfung fuer '" + safe_title + "' wurde erstellt!",
		"pause",
	]
	var f := FileAccess.open(bat_path, FileAccess.WRITE)
	if f != null:
		f.store_string("\r\n".join(lines) + "\r\n")
		f.close()
	return bat_path


static func _copy_project_dir_clean(
	src_dir: String,
	dst_dir: String,
	exclude_test_snapshots: bool,
	exclude_player_saves: bool,
	stats: Dictionary,
	rel_prefix: String = ""
) -> String:
	var mk := DirAccess.make_dir_recursive_absolute(dst_dir)
	if mk != OK:
		return "Zielunterordner konnte nicht erstellt werden: %s" % dst_dir
	var dir := DirAccess.open(src_dir)
	if dir == null:
		return "Quellordner konnte nicht gelesen werden: %s" % src_dir

	dir.list_dir_begin()
	var item := dir.get_next()
	while not item.is_empty():
		if item == "." or item == "..":
			item = dir.get_next()
			continue
		var rel := item if rel_prefix.is_empty() else (rel_prefix + "/" + item)
		var src_path := src_dir.path_join(item)
		var dst_path := dst_dir.path_join(item)

		if dir.current_is_dir():
			if rel == "_backups" or item == "_backups":
				stats["skipped"] = int(stats["skipped"]) + 1
				item = dir.get_next()
				continue
			if exclude_test_snapshots and rel == "saves/test_snapshots":
				stats["skipped"] = int(stats["skipped"]) + 1
				item = dir.get_next()
				continue
			if exclude_player_saves and rel == "saves/slots":
				DirAccess.make_dir_recursive_absolute(dst_path)
				stats["skipped"] = int(stats["skipped"]) + 1
				item = dir.get_next()
				continue
			var sub_err := _copy_project_dir_clean(src_path, dst_path, exclude_test_snapshots, exclude_player_saves, stats, rel)
			if not sub_err.is_empty():
				dir.list_dir_end()
				return sub_err
		else:
			if item.ends_with(".bak") or item.ends_with(".tmp"):
				stats["skipped"] = int(stats["skipped"]) + 1
				item = dir.get_next()
				continue
			var cp := DirAccess.copy_absolute(src_path, dst_path)
			if cp != OK:
				dir.list_dir_end()
				return "Datei konnte nicht kopiert werden: %s" % rel
			stats["files_copied"] = int(stats["files_copied"]) + 1
		item = dir.get_next()
	dir.list_dir_end()
	return ""


static func _write_readme(export_dir: String, game_title: String, exe_name: String, has_exe: bool, platform_id: String, packed_single_file: bool = true) -> void:
	var data_desc := "in der einzigen gepackten Archivdatei „%s“" % GamePackage.PACK_FILENAME if packed_single_file else "im Ordner „game_data/“"
	var lines: Array[String] = [
		"============================================================",
		"  %s" % game_title,
		"  Erstellt mit %s" % AppConstants.APP_TITLE,
		"============================================================",
		"",
	]
	if has_exe:
		lines.append("SO STARTEST DU DAS SPIEL (OHNE ADVENTURE SCHMIEDE):")
		lines.append("  1. Entpacke diesen gesamten Ordner auf deinen PC.")
		lines.append("  2. Doppelklick auf „%s“." % exe_name)
		lines.append("     (Alle Bilder, Animationen, Sounds & Texte liegen %s.)" % data_desc)
		lines.append("  3. Optional: Doppelklick auf „Desktop_Icon_erstellen.bat“ legt dir ein Desktop-Icon an.")
		lines.append("  4. Mit F11 oder Alt+Enter kannst du jederzeit zwischen Fenster und Vollbild wechseln.")
	else:
		lines.append("HINWEIS ZUM EIGENSTÄNDIGEN STARTEN:")
		lines.append("  Alle Spieldaten liegen vollständig und sauber %s." % data_desc)
		lines.append("  Um die eigenständige „%s“ automatisch mitzupacken, lege einmalig" % exe_name)
		lines.append("  die exportierte Godot-4.8-Player-Datei unter „templates/windows/AdventurePlayer.exe“ ab")
		lines.append("  und klicke erneut auf Exportieren – oder starte per:")
		if packed_single_file:
			lines.append("    godot --path <app-ordner> -- --player-mode --game-pack=\"%s\"" % export_dir.path_join(GamePackage.PACK_FILENAME))
		else:
			lines.append("    godot --path <app-ordner> -- --player-mode --game-dir=\"%s\"" % export_dir.path_join("game_data"))
	lines.append("")
	if platform_id == "windows_x86_64":
		lines.append("Systemvoraussetzung: Windows 10 oder Windows 11+ (64-Bit).")
		lines.append("(Hinweis: Windows 7 wird von Godot 4.8 nicht unterstützt.)")
	else:
		lines.append("Plattform: Linux (64-Bit, optional).")

	var f := FileAccess.open(export_dir.path_join("LIESMICH_SPIELEN.txt"), FileAccess.WRITE)
	if f != null:
		f.store_string("\n".join(lines) + "\n")
		f.close()
