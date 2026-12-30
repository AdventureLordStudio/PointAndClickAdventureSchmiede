class_name AppConstants
extends RefCounted

const APP_NAME_BASE := "Point&Click Adventure Schmiede"
const VERSION_FILE_PATH := "res://version.json"
const APP_RELEASE := "v2.0.9"
const APP_TITLE := "Point&Click Adventure Schmiede v2.0.9"
const APP_SHORT_TITLE := "Adventure Schmiede v2.0.9"
const APP_VERSION := "2.0.9"
const SCHEMA_VERSION := 1
const PROJECT_FILENAME := "project.pnc.json"
const DEFAULT_SAVE_SLOTS := 12
const MAX_SAVE_SLOTS := 99


static func load_version_info(path: String = VERSION_FILE_PATH) -> Dictionary:
	## Liest major/minor/patch zentral aus res://version.json (mit sicherem Fallback).
	var fallback := {"major": 2, "minor": 0, "patch": 5}
	if not FileAccess.file_exists(path):
		return fallback
	var txt := FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return fallback
	var d: Dictionary = parsed
	return {
		"major": int(d.get("major", 2)),
		"minor": int(d.get("minor", 0)),
		"patch": int(d.get("patch", 5)),
	}


static func get_version_string(path: String = VERSION_FILE_PATH) -> String:
	var v := load_version_info(path)
	return "v%d.%d.%d" % [int(v["major"]), int(v["minor"]), int(v["patch"])]


static func get_app_title(path: String = VERSION_FILE_PATH) -> String:
	return "%s %s" % [APP_NAME_BASE, get_version_string(path)]

const SUPPORTED_RESOLUTIONS := [
	{"id": "1024x768", "label": "1024 × 768 (4:3 Klassik – ideal für vorhandene BMPs)", "width": 1024, "height": 768},
	{"id": "1280x720", "label": "1280 × 720 (HD – 16:9)", "width": 1280, "height": 720},
	{"id": "1920x1080", "label": "1920 × 1080 (Full HD – Empfohlen)", "width": 1920, "height": 1080},
	{"id": "2560x1440", "label": "2560 × 1440 (QHD / 2K – 16:9)", "width": 2560, "height": 1440},
	{"id": "3840x2160", "label": "3840 × 2160 (4K UHD – 16:9)", "width": 3840, "height": 2160},
]

const ASPECT_MODES := [
	{
		"id": "keep_with_bars",
		"label": "Seitenverhältnis beibehalten mit Rändern (Empfohlen für 4:3 / 1024×768)",
	},
	{
		"id": "fit_proportional",
		"label": "Proportional einpassen (ohne Verzerrung)",
	},
	{
		"id": "expand_canvas",
		"label": "Sichtbereich erweitern (kein Rand, keine Verzerrung)",
	},
]

const ART_STYLES := [
	{"id": "cartoon", "label": "Normal gezeichnet / Cartoon"},
	{"id": "pixel", "label": "Pixelgrafik (scharfe Kanten)"},
	{"id": "mixed", "label": "Gemischt (Cartoon & Pixelgrafik)"},
]

const AUDIO_FOLDER_CATEGORIES := [
	{"id": "stimmen_weiblich", "label": "Stimmen · Weiblich", "folder": "assets/audio/stimmen/weiblich"},
	{"id": "stimmen_maennlich", "label": "Stimmen · Männlich", "folder": "assets/audio/stimmen/maennlich"},
	{"id": "stimmen_alt", "label": "Stimmen · Alt", "folder": "assets/audio/stimmen/alt"},
	{"id": "stimmen_jung", "label": "Stimmen · Jung", "folder": "assets/audio/stimmen/jung"},
	{"id": "stimmen_kraechzend", "label": "Stimmen · Krächzend", "folder": "assets/audio/stimmen/kraechzend"},
	{"id": "stimmen_quietschend", "label": "Stimmen · Quietschend", "folder": "assets/audio/stimmen/quietschend"},
	{"id": "stimmen_boese", "label": "Stimmen · Böse", "folder": "assets/audio/stimmen/boese"},
	{"id": "stimmen_hexe", "label": "Stimmen · Hexe", "folder": "assets/audio/stimmen/hexe"},
	{"id": "stimmen_zauberer", "label": "Stimmen · Zauberer", "folder": "assets/audio/stimmen/zauberer"},
	{"id": "stimmen_vampir", "label": "Stimmen · Vampir", "folder": "assets/audio/stimmen/vampir"},
	{"id": "stimmen_werwolf", "label": "Stimmen · Werwolf", "folder": "assets/audio/stimmen/werwolf"},
	{"id": "stimmen_horror", "label": "Stimmen · Horror", "folder": "assets/audio/stimmen/horror"},
	{"id": "stimmen_fantasy", "label": "Stimmen · Fantasy", "folder": "assets/audio/stimmen/fantasy"},
	{"id": "wetter", "label": "Wetter (Regen, Wind, Donner)", "folder": "assets/audio/wetter"},
	{"id": "tiere", "label": "Tiere (Vögel, Wolf, Eule …)", "folder": "assets/audio/tiere"},
	{"id": "effekte", "label": "Geräusche & Effekte (Türen, Schritte …)", "folder": "assets/audio/effekte"},
]

const PROJECT_SUBDIRS := [
	"backups",
	"profiles",
	"chapters",
	"chapters/kapitel_01",
	"chapters/kapitel_01/rooms",
	"rooms",
	"items",
	"characters",
	"dialogs",
	"events",
	"puzzles",
	"cutscenes",
	"variables",
	"audio",
	"audio/sfx",
	"audio/ambience",
	"audio/music",
	"audio/voice",
	"assets",
	"assets/backgrounds",
	"assets/objects",
	"assets/characters",
	"assets/cursors",
	"assets/ui",
	"assets/fonts",
	"assets/audio",
	"assets/audio/stimmen",
	"assets/audio/stimmen/weiblich",
	"assets/audio/stimmen/maennlich",
	"assets/audio/stimmen/alt",
	"assets/audio/stimmen/jung",
	"assets/audio/stimmen/kraechzend",
	"assets/audio/stimmen/quietschend",
	"assets/audio/stimmen/boese",
	"assets/audio/stimmen/hexe",
	"assets/audio/stimmen/zauberer",
	"assets/audio/stimmen/vampir",
	"assets/audio/stimmen/werwolf",
	"assets/audio/stimmen/horror",
	"assets/audio/stimmen/fantasy",
	"assets/audio/wetter",
	"assets/audio/tiere",
	"assets/audio/effekte",
	"saves",
	"saves/slots",
	"saves/test_snapshots",
	"ui_styles",
]

const WORKSPACE_SECTIONS := [
	{"id": "project", "title": "Projektverwaltung", "stage": 1, "ready": true, "summary": "Grundeinstellungen, Auflösung, 4:3-Anpassung, Testmodus-Auto-Speichern und Sprachausgabe-Option."},
	{"id": "chapters", "title": "Kapitelverwaltung", "stage": 8, "ready": true, "summary": "Kapitel mit eigenem Prolog, Raumliste und eigenem Epilog verwalten."},
	{"id": "rooms", "title": "Szenen- & Raumeditor", "stage": 2, "ready": true, "summary": "Hintergründe (BMP/PNG), Hintergrund-Varianten (4b/4c/5b), Möbel, Vordergründe, Transparenz, Tooltips, Hotspots und Laufbereiche."},
	{"id": "paint", "title": "Grafik- & Zeicheneditor", "stage": 2, "ready": true, "summary": "Einfacher Paint-Editor mit Ebenen, Transparenz, Stift, Pinsel, Radierer, Füllen, Formen, Text, Zoom und Rückgängig."},
	{"id": "characters", "title": "Figuren & Animationen", "stage": 3, "ready": true, "summary": "Spielfiguren und NPCs aus Einzelbildern zusammenstellen, Laufrichtungen (vorne/hinten/links/rechts) und Textfarben."},
	{"id": "items", "title": "Gegenstände & Inventar", "stage": 4, "ready": true, "summary": "Verbrauchbare/wiederverwendbare Gegenstände, Verlieren & Wiederfinden, Dunkelheit und aufladbare Lichtquellen."},
	{"id": "dialogs", "title": "Dialogeditor", "stage": 5, "ready": true, "summary": "Grafische Dialoge mit Sprecherfarben, Blickrichtungen, Textposition, Wiederholungsmodus und optionaler Sprachdatei."},
	{"id": "events", "title": "Ereignisse & Bedingungen", "stage": 5, "ready": true, "summary": "Einfache Wenn-Dann-Regeln (UND/ODER) komplett ohne Programmierung und zentrale Aktionssperre."},
	{"id": "puzzles", "title": "Rätselleditor", "stage": 6, "ready": true, "summary": "Reihenfolge-Rätsel (z. B. Säulen inkl. Regelkonflikt-Warnung) und Sockel-/Kristallrätsel mit Fixierung."},
	{"id": "cutscenes", "title": "Zwischensequenzen", "stage": 7, "ready": true, "summary": "Einfache Schritt-Zeitleiste für Bewegungen, Dialoge, Ausblenden, Gegenstandsverlust und Soundeffekte."},
	{"id": "ui_style", "title": "Spiel-Design & Schriften", "stage": 9, "ready": true, "summary": "Inventar- & Aktionsleisten-Schablonen (Farben, Rahmen, 6–16 Fächer), Genre-Schriften für Titel/Dialoge/Player & eigene .cur-Mauszeiger."},
	{"id": "audio", "title": "Audio & Stimmen", "stage": 9, "ready": true, "summary": "Titel-/Prolog-Musik, Lautstärkeregler (Musik/Dialog/Geräusche), Geräuschbibliothek & erweiterbare Stimmenprofile."},
	{"id": "testing", "title": "Testmodus & Spielstände", "stage": 8, "ready": true, "summary": "Direktstart in jedes Kapitel/jeden Raum, Schnellspeichern an jeder Stelle, Auto-Save pro Szene und 12 Spielstände."},
	{"id": "export", "title": "Einstellungen & Export", "stage": 9, "ready": true, "summary": "Fenster-/Vollbildmodus, Desktop-Icon und Export als eigenständiges Windows-Spiel (ohne Adventure Schmiede spielbar)."},
]


static func get_resolution_by_id(res_id: String) -> Dictionary:
	for entry in SUPPORTED_RESOLUTIONS:
		if entry["id"] == res_id:
			return entry
	return SUPPORTED_RESOLUTIONS[2]


static func get_portable_app_dir() -> String:
	## Gibt im portablen Export-Betrieb den Ordner der PointAndClickAdventureSchmiede.exe zurück
	## (im Godot-Editor-Entwicklungsmodus den Projekt-Überordner).
	if not OS.has_feature("editor"):
		var exe_dir := OS.get_executable_path().get_base_dir()
		if not exe_dir.is_empty() and _is_dir_writable(exe_dir):
			return exe_dir
	var dev_root := ProjectSettings.globalize_path("res://").get_base_dir()
	if not dev_root.is_empty() and _is_dir_writable(dev_root):
		return dev_root
	return ""


static func get_portable_config_dir() -> String:
	var portable := get_portable_app_dir()
	if not portable.is_empty():
		var cfg := portable.path_join("config")
		if DirAccess.make_dir_recursive_absolute(cfg) == OK:
			return cfg
	return ProjectSettings.globalize_path("user://config")


static func get_portable_fonts_dir() -> String:
	var portable := get_portable_app_dir()
	if not portable.is_empty():
		return portable.path_join("fonts")
	return ProjectSettings.globalize_path("user://fonts")


static func get_default_projects_root() -> String:
	## Portabel: Standardmäßig im Unterordner „Projekte“ direkt neben PointAndClickAdventureSchmiede.exe!
	## Ideal für USB-Stick und einfache Komplett-Backups.
	var portable := get_portable_app_dir()
	if not portable.is_empty():
		return portable.path_join("Projekte")
	var docs := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS)
	if docs.is_empty():
		return ProjectSettings.globalize_path("user://Projekte")
	return docs.path_join("AdventureSchmiede_Projekte")


static func get_character_library_root() -> String:
	## Portabler Bibliotheks-Ordner für fertige, projektübergreifend wiederverwendbare Figuren (.pncchar.json + Bilder).
	var portable := get_portable_app_dir()
	if not portable.is_empty():
		return portable.path_join("Figuren_Bibliothek")
	return ProjectSettings.globalize_path("user://Figuren_Bibliothek")


static func _is_dir_writable(dir_path: String) -> bool:
	if dir_path.is_empty() or not DirAccess.dir_exists_absolute(dir_path):
		return false
	var probe := dir_path.path_join(".pnc_write_probe_%d" % Time.get_ticks_usec())
	var f := FileAccess.open(probe, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(probe)
	return true
