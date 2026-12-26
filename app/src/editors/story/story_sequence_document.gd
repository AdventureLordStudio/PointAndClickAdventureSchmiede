class_name StorySequenceDocument
extends RefCounted

## Einheitliches, kinderleichtes Schritt-Datenmodell für:
## - Prolog (<projekt>/chapters/kapitel_XX/prolog.json)
## - Epilog (<projekt>/chapters/kapitel_XX/epilog.json)
## - Einzeln gespeicherte Zwischensequenzen (<projekt>/cutscenes/<name>.json)
## Jede einzelne Zeile unterstützt eine eigene Schriftart, Größe, Farbe, Umrandung & Weiter-Art.


static func create_empty_sequence(seq_kind: String, title: String = "Neue Sequenz") -> Dictionary:
	var clean := title.strip_edges()
	if clean.is_empty():
		clean = "Neue Sequenz"
	var slug := IdGenerator.slugify(clean)
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"id": slug,
		"kind": seq_kind, # "prolog", "epilog", "cutscene"
		"name": clean,
		"music_file": "",
		"steps": [],
	}


static func create_default_step(text: String = "Hier steht dein Text …") -> Dictionary:
	return {
		"id": IdGenerator.generate("step", "zeile"),
		"image": "", # 1024x768 Bild (für Prolog/Epilog oder optional bei Sequenz)
		"text": text,
		"show_text_bar": true,
		"font_id": FontManager.DEFAULT_DIALOG_FONT_ID,
		"font_size": 22,
		"text_color": "#FFFFFF",
		"outline_color": "#000000",
		"outline_size": 3,
		"audio_file": "",
		"music_file": "",
		"change_room_id": "",
		"advance_mode": "click", # "click", "timer", "both"
		"duration_sec": 4.0,
		"participants": [], # [{character_id, name, position: [x,y], facing}]
	}


static func ensure_story_data(bundle: Dictionary) -> Dictionary:
	if not bundle.has("story_sequences") or typeof(bundle["story_sequences"]) != TYPE_DICTIONARY:
		bundle["story_sequences"] = {}
	var ss: Dictionary = bundle["story_sequences"]
	if not ss.has("prologs") or typeof(ss["prologs"]) != TYPE_DICTIONARY:
		ss["prologs"] = {}
	if not ss.has("epilogs") or typeof(ss["epilogs"]) != TYPE_DICTIONARY:
		ss["epilogs"] = {}
	if not ss.has("named_cutscenes") or typeof(ss["named_cutscenes"]) != TYPE_DICTIONARY:
		ss["named_cutscenes"] = {}
	return ss


static func get_chapter_prolog(bundle: Dictionary, chapter_id: String = "chap_01") -> Dictionary:
	var ss := ensure_story_data(bundle)
	var cid := chapter_id if not chapter_id.is_empty() else "chap_01"
	if not ss["prologs"].has(cid):
		ss["prologs"][cid] = create_empty_sequence("prolog", "Prolog")
	return ss["prologs"][cid]


static func get_chapter_epilog(bundle: Dictionary, chapter_id: String = "chap_01") -> Dictionary:
	var ss := ensure_story_data(bundle)
	var cid := chapter_id if not chapter_id.is_empty() else "chap_01"
	if not ss["epilogs"].has(cid):
		ss["epilogs"][cid] = create_empty_sequence("epilog", "Epilog")
	return ss["epilogs"][cid]


static func get_named_cutscenes(bundle: Dictionary) -> Dictionary:
	return ensure_story_data(bundle)["named_cutscenes"]


static func create_named_cutscene(bundle: Dictionary, seq_name: String) -> Dictionary:
	var map := get_named_cutscenes(bundle)
	var clean := seq_name.strip_edges() if not seq_name.strip_edges().is_empty() else "Sequenz %d" % (map.size() + 1)
	var slug := IdGenerator.slugify(clean)
	var unique := slug
	var n := 2
	while map.has(unique):
		unique = "%s_%d" % [slug, n]
		n += 1
	var seq := create_empty_sequence("cutscene", clean)
	seq["id"] = unique
	seq["steps"].append(create_default_step("Die Figur betritt den Raum …"))
	map[unique] = seq
	return seq


static func find_named_cutscene(bundle: Dictionary, seq_id: String) -> Dictionary:
	var map := get_named_cutscenes(bundle)
	return map.get(seq_id, {})


static func delete_named_cutscene(bundle: Dictionary, seq_id: String) -> bool:
	var map := get_named_cutscenes(bundle)
	if not map.has(seq_id):
		return false
	map.erase(seq_id)
	return true


static func add_step(seq: Dictionary, text: String = "Neue Textzeile") -> Dictionary:
	if not seq.has("steps") or typeof(seq["steps"]) != TYPE_ARRAY:
		seq["steps"] = []
	var st := create_default_step(text)
	seq["steps"].append(st)
	return st


static func move_step(seq: Dictionary, idx: int, delta: int) -> bool:
	var steps: Array = seq.get("steps", [])
	var target := idx + delta
	if idx < 0 or idx >= steps.size() or target < 0 or target >= steps.size():
		return false
	var item: Variant = steps[idx]
	steps.remove_at(idx)
	steps.insert(target, item)
	return true


static func remove_step(seq: Dictionary, idx: int) -> bool:
	var steps: Array = seq.get("steps", [])
	if idx < 0 or idx >= steps.size():
		return false
	steps.remove_at(idx)
	return true
