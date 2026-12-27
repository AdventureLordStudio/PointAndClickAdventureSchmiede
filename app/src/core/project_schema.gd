class_name ProjectSchema
extends RefCounted


static func create_default_project(
	title: String,
	author: String = "",
	resolution: Vector2i = Vector2i(1920, 1080),
	aspect_mode: String = "keep_with_bars",
	art_style: String = "cartoon",
	voice_enabled: bool = false
) -> Dictionary:
	var clean_title := title.strip_edges()
	if clean_title.is_empty():
		clean_title = "Neues Adventure"
	var now_iso := Time.get_datetime_string_from_system(true, true)
	var first_chapter_id := "chap_01"
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"maker_version": AppConstants.APP_VERSION,
		"project_id": IdGenerator.generate("proj", clean_title),
		"title": clean_title,
		"author": author.strip_edges(),
		"description": "",
		"language": "de",
		"art_style": art_style,
		"created_utc": now_iso,
		"updated_utc": now_iso,
		"display": {
			"resolution": [resolution.x, resolution.y],
			"fullscreen": false,
			"aspect_mode": aspect_mode,
			"support_legacy_4_3": true,
		},
		"audio_settings": {
			"voice_enabled": voice_enabled,
			"default_text_duration_sec": 3.5,
			"sync_text_to_voice": true,
			"title_music_id": "",
			"prolog_music_id": "",
			"music_volume": 0.8,
			"voice_volume": 1.0,
			"sfx_volume": 0.9,
		},
		"test_mode_settings": {
			"auto_save_on_room_change": true,
			"auto_save_on_major_event": true,
			"max_auto_snapshots": 50,
		},
		"save_slot_count": AppConstants.DEFAULT_SAVE_SLOTS,
		"start_chapter_id": first_chapter_id,
		"start_room_id": "room_start",
	}


static func create_default_chapters(first_room_id: String = "room_start") -> Dictionary:
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"chapters": [
			{
				"id": "chap_01",
				"title": "Kapitel 1",
				"description": "Das erste Kapitel deines Adventures.",
				"prolog_cutscene_id": "",
				"epilog_cutscene_id": "",
				"start_room_id": first_room_id,
				"room_ids": [first_room_id],
				"music_id": "",
			}
		],
	}


static func create_default_room(
	room_id: String = "room_start",
	chapter_id: String = "chap_01",
	room_name: String = "Raum 1",
	logical_size: Vector2i = Vector2i(1024, 768)
) -> Dictionary:
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"id": room_id,
		"chapter_id": chapter_id,
		"name": room_name,
		"logical_size": [logical_size.x, logical_size.y],
		"scroll_mode": "fixed",
		"background_image": "",
		"default_ambience_id": "",
		"default_music_id": "",
		"is_dark": false,
		"required_light_level": 0,
		"layers": [
			{"id": "layer_bg", "name": "Hintergrund", "z_index": 0, "opacity": 1.0, "visible": true},
			{"id": "layer_mid", "name": "Möbel & Gegenstände", "z_index": 10, "opacity": 1.0, "visible": true},
			{"id": "layer_fg", "name": "Vordergrund", "z_index": 20, "opacity": 1.0, "visible": true},
		],
		"objects": [],
		"placed_characters": [],
		"walkable_polygons": [],
		"obstacle_polygons": [],
		"exits": [],
		"spawn_points": {"default": [int(logical_size.x / 2), int(logical_size.y * 0.72)]},
	}


static func create_empty_collection(key: String) -> Dictionary:
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		key: [],
	}


static func create_default_variables() -> Dictionary:
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"global_flags": {},
		"global_counters": {},
		"room_variable_templates": {},
	}


static func create_default_characters(with_example_hero: bool = true) -> Dictionary:
	var chars: Array = []
	if with_example_hero:
		chars.append({
			"id": "char_hauptfigur",
			"name": "Hauptfigur",
			"is_playable": true,
			"text_color": "#FFE066",
			"voice_profile_id": "voice_female_neutral",
			"default_facing": "front",
			"animations": {
				"idle_front": {"frames": [], "fps": 6.0, "loop": true},
				"idle_back": {"frames": [], "fps": 6.0, "loop": true},
				"idle_left": {"frames": [], "fps": 6.0, "loop": true},
				"idle_right": {"frames": [], "fps": 6.0, "loop": true},
				"walk_front": {"frames": [], "fps": 8.0, "loop": true},
				"walk_back": {"frames": [], "fps": 8.0, "loop": true},
				"walk_left": {"frames": [], "fps": 8.0, "loop": true},
				"walk_right": {"frames": [], "fps": 8.0, "loop": true},
				"talk_front": {"frames": [], "fps": 8.0, "loop": true},
				"talk_back": {"frames": [], "fps": 8.0, "loop": true},
				"talk_left": {"frames": [], "fps": 8.0, "loop": true},
				"talk_right": {"frames": [], "fps": 8.0, "loop": true},
				"talk": {"frames": [], "fps": 8.0, "loop": true},
			},
		})
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"characters": chars,
	}


static func validate_project_config(data: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(data) != TYPE_DICTIONARY:
		errors.append("Projektdatei enthält kein gültiges JSON-Objekt.")
		return errors
	var dict: Dictionary = data
	var required_keys := ["schema_version", "project_id", "title", "display", "audio_settings", "test_mode_settings"]
	for key in required_keys:
		if not dict.has(key):
			errors.append("Pflichtfeld fehlt in Projektdatei: %s" % key)
	if dict.has("schema_version") and int(dict["schema_version"]) > AppConstants.SCHEMA_VERSION:
		errors.append("Projekt wurde mit einer neueren Schema-Version (%s) erstellt." % str(dict["schema_version"]))
	if dict.has("title") and str(dict["title"]).strip_edges().is_empty():
		errors.append("Der Projektname darf nicht leer sein.")
	if dict.has("display") and typeof(dict["display"]) == TYPE_DICTIONARY:
		var res = dict["display"].get("resolution", [])
		if typeof(res) != TYPE_ARRAY or res.size() != 2 or int(res[0]) < 320 or int(res[1]) < 240:
			errors.append("Ungültige Spielauflösung in den Anzeigeeinstellungen.")
	else:
		errors.append("Anzeigeeinstellungen (display) sind ungültig.")
	return errors
