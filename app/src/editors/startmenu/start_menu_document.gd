class_name StartMenuDocument
extends RefCounted

## Datenmodell für das konfigurierbare Startmenü (NUR für den eigenständigen Player).
## Wird rein datengetrieben unter <projekt>/startmenu.json gespeichert und erscheint
## NIEMALS beim Start des Makers!

const FILENAME := "startmenu.json"

const WALK_SPEED_PRESETS := {
	"slow": {"label": "Langsam", "speed": 150.0},
	"medium": {"label": "Mittel", "speed": 230.0},
	"fast": {"label": "Schnell", "speed": 340.0},
}


static func create_default(project_title: String = "Mein Adventure") -> Dictionary:
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"title_text": project_title,
		"subtitle_text": "Ein klassisches Point-and-Click-Adventure",
		"title_color": "#FBBF24",
		"background_image": "",
		"background_color": "#111827",
		"button_texts": {
			"new_game": "Neues Spiel starten",
			"load_game": "Spielstand laden",
			"chapter_select": "Kapitel wählen",
			"walk_speed": "Laufgeschwindigkeit",
			"quit": "Beenden",
		},
		"button_colors": {
			"bg_color": "#252D3D",
			"text_color": "#F3F4F6",
			"border_color": "#F59E0B",
		},
		"button_positions": {
			"layout": "center", # "center", "left", "right"
			"offset_x": 0,
			"offset_y": 0,
		},
		"show_walk_speed_option": true,
		"default_walk_speed": "medium",
		"chapters": [
			{
				"chapter_id": "chap_01",
				"label": "Kapitel 1",
				"allow_prolog_start": true,
				"allow_load_save": true,
			}
		],
	}


static func ensure_startmenu(bundle: Dictionary) -> Dictionary:
	var title := str(bundle.get("config", {}).get("title", "Mein Adventure"))
	if not bundle.has("startmenu") or typeof(bundle["startmenu"]) != TYPE_DICTIONARY:
		bundle["startmenu"] = create_default(title)
	var sm: Dictionary = bundle["startmenu"]
	var def := create_default(title)
	for k in def.keys():
		if not sm.has(k):
			sm[k] = def[k]
	if typeof(sm["button_texts"]) != TYPE_DICTIONARY:
		sm["button_texts"] = def["button_texts"]
	if typeof(sm["button_colors"]) != TYPE_DICTIONARY:
		sm["button_colors"] = def["button_colors"]
	if typeof(sm["button_positions"]) != TYPE_DICTIONARY:
		sm["button_positions"] = def["button_positions"]
	if typeof(sm["chapters"]) != TYPE_ARRAY:
		sm["chapters"] = []
	return sm


static func get_walk_speed_px(speed_key: String) -> float:
	if WALK_SPEED_PRESETS.has(speed_key):
		return float(WALK_SPEED_PRESETS[speed_key]["speed"])
	return 230.0
