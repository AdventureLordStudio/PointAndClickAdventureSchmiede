class_name MakerSettings
extends RefCounted

## Portabel gespeicherte Editor-Einstellungen (Update 1.4):
## - Schriftgröße im gesamten Editor (12–24 pt, unabhängig von Windows-Einstellungen!)
## - Editor-Schriftart (aus den mitgelieferten lizenzfreien Schriften oder ./fonts/)
## - Automatisches Speichern (Intervall in Minuten) & Anzahl rotierender Projekt-Backups
## - Fenster beim Start automatisch maximieren (ideal für FullHD / 2K / 4K)
## - Portabler Speicherort: `./config/editor_settings.json` direkt neben der .exe!

const MIN_FONT_SIZE := 15
const MAX_FONT_SIZE := 24
const AUTOSAVE_INTERVAL_OPTIONS := [
	{"minutes": 0, "label": "Aus (nur manuell mit Strg+S)"},
	{"minutes": 2, "label": "Alle 2 Minuten (sehr sicher)"},
	{"minutes": 3, "label": "Alle 3 Minuten (Empfohlen)"},
	{"minutes": 5, "label": "Alle 5 Minuten"},
	{"minutes": 10, "label": "Alle 10 Minuten"},
]
const BACKUP_COUNT_OPTIONS := [3, 5, 10]


static func get_default_settings() -> Dictionary:
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"editor_font_id": FontManager.DEFAULT_EDITOR_FONT_ID,
		"editor_font_size": 15,
		"autosave_interval_minutes": 3,
		"max_project_backups": 10,
		"start_maximized": true,
		"portable_projects_enabled": true,
	}


static func get_settings_path(custom_path: String = "") -> String:
	if not custom_path.strip_edges().is_empty():
		return custom_path
	return AppConstants.get_portable_config_dir().path_join("editor_settings.json")


static func load_settings(custom_path: String = "") -> Dictionary:
	var defaults := get_default_settings()
	var path := get_settings_path(custom_path)
	if not FileAccess.file_exists(path):
		return defaults
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return defaults
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return defaults
	for k in defaults.keys():
		if not parsed.has(k):
			parsed[k] = defaults[k]
	parsed["editor_font_size"] = clampi(int(parsed.get("editor_font_size", 15)), MIN_FONT_SIZE, MAX_FONT_SIZE)
	parsed["autosave_interval_minutes"] = clampi(int(parsed.get("autosave_interval_minutes", 3)), 0, 60)
	parsed["max_project_backups"] = clampi(int(parsed.get("max_project_backups", 10)), 1, 20)
	return parsed


static func save_settings(settings: Dictionary, custom_path: String = "") -> Dictionary:
	var path := get_settings_path(custom_path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var clean := get_default_settings()
	for k in clean.keys():
		if settings.has(k):
			clean[k] = settings[k]
	clean["editor_font_size"] = clampi(int(clean["editor_font_size"]), MIN_FONT_SIZE, MAX_FONT_SIZE)
	clean["autosave_interval_minutes"] = clampi(int(clean["autosave_interval_minutes"]), 0, 60)
	clean["max_project_backups"] = clampi(int(clean["max_project_backups"]), 1, 20)

	var tmp_path := path + ".tmp"
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "Einstellungen konnten nicht geschrieben werden: %s" % path}
	f.store_string(JSON.stringify(clean, "\t", false) + "\n")
	f.flush()
	f.close()
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	if DirAccess.rename_absolute(tmp_path, path) != OK:
		return {"ok": false, "error": "Einstellungsdatei konnte nicht gespeichert werden."}
	return {"ok": true, "path": path, "settings": clean, "error": ""}


static func build_editor_theme(settings: Dictionary = {}) -> Theme:
	var cfg := settings if not settings.is_empty() else load_settings()
	var fsize := clampi(int(cfg.get("editor_font_size", 15)), MIN_FONT_SIZE, MAX_FONT_SIZE)
	var fid := str(cfg.get("editor_font_id", FontManager.DEFAULT_EDITOR_FONT_ID))
	var custom_font := FontManager.load_font(fid)
	return AppTheme.build_theme(fsize, custom_font)


static func compute_auto_content_scale(screen_scale: float, window_height: int) -> float:
	## Berechnet den optimalen content_scale_factor für FullHD (1080p), 2K (1440p) und 4K (2160p).
	var by_dpi := clampf(screen_scale, 1.0, 2.5) if screen_scale > 0.1 else 1.0
	var by_height := 1.0
	if window_height >= 2000:
		by_height = 1.65
	elif window_height >= 1350:
		by_height = 1.25
	elif window_height >= 1000:
		by_height = 1.0
	else:
		by_height = 0.95
	return clampf(maxf(by_dpi, by_height), 0.9, 2.25)


static func apply_auto_content_scale(win: Window) -> float:
	if win == null or DisplayServer.get_name() == "headless":
		return 1.0
	var screen_idx := win.current_screen
	var s_scale := DisplayServer.screen_get_scale(screen_idx)
	var h := win.size.y
	if h <= 0:
		h = DisplayServer.screen_get_usable_rect(screen_idx).size.y
	var factor := compute_auto_content_scale(s_scale, h)
	win.content_scale_factor = factor
	return factor


static func apply_window_startup_geometry(win: Window, settings: Dictionary = {}) -> void:
	## Passt das Editor-Fenster beim Start automatisch an FullHD / 2K / 4K an und setzt content_scale_factor.
	if win == null or DisplayServer.get_name() == "headless":
		return
	var cfg := settings if not settings.is_empty() else load_settings()
	var screen_idx := win.current_screen
	var usable := DisplayServer.screen_get_usable_rect(screen_idx)
	if bool(cfg.get("start_maximized", true)):
		win.mode = Window.MODE_MAXIMIZED
	elif usable.size.x >= 1200 and usable.size.y >= 720:
		var target_w := mini(1680, int(roundf(float(usable.size.x) * 0.90)))
		var target_h := mini(1020, int(roundf(float(usable.size.y) * 0.90)))
		win.size = Vector2i(target_w, target_h)
		win.position = usable.position + (usable.size - win.size) / 2
	apply_auto_content_scale(win)
