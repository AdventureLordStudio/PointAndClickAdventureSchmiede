class_name ChapterDocument
extends RefCounted

## Datenlogik für die Kapitelverwaltung (Stufe 8).
## Jedes Kapitel besitzt einen eigenen Prolog, seine eigenen Räume und Rätsel
## sowie einen eigenen Epilog. Ein Epilog beendet NICHT automatisch das gesamte
## Spiel – danach kann das nächste Kapitel (mit eigenem Prolog) folgen.


static func get_chapters(bundle: Dictionary) -> Array:
	if not bundle.has("chapters") or typeof(bundle["chapters"]) != TYPE_DICTIONARY:
		bundle["chapters"] = ProjectSchema.create_default_chapters()
	var container: Dictionary = bundle["chapters"]
	if not container.has("chapters") or typeof(container["chapters"]) != TYPE_ARRAY:
		container["chapters"] = []
	return container["chapters"]


static func find_chapter(bundle: Dictionary, chapter_id: String) -> Dictionary:
	for chap in get_chapters(bundle):
		if typeof(chap) == TYPE_DICTIONARY and str(chap.get("id", "")) == chapter_id:
			return chap
	return {}


static func find_chapter_index(bundle: Dictionary, chapter_id: String) -> int:
	var arr := get_chapters(bundle)
	for i in range(arr.size()):
		if typeof(arr[i]) == TYPE_DICTIONARY and str(arr[i].get("id", "")) == chapter_id:
			return i
	return -1


static func create_chapter(
	bundle: Dictionary,
	title: String,
	description: String = "",
	start_room_id: String = ""
) -> Dictionary:
	var arr := get_chapters(bundle)
	var clean_title := title.strip_edges()
	if clean_title.is_empty():
		clean_title = "Kapitel %d" % (arr.size() + 1)

	var room_ids: Array = []
	var chosen_start := start_room_id.strip_edges()
	if not chosen_start.is_empty():
		room_ids.append(chosen_start)

	var chap := {
		"id": IdGenerator.generate("chap", clean_title),
		"title": clean_title,
		"description": description.strip_edges(),
		"prolog_cutscene_id": "",
		"epilog_cutscene_id": "",
		"start_room_id": chosen_start,
		"room_ids": room_ids,
		"music_id": "",
		"next_chapter_id": "",
		"ends_game_after_epilog": false,
	}
	arr.append(chap)
	return chap


const DEFAULT_MAX_CHAPTERS := 3


static func get_max_chapters(bundle: Dictionary) -> int:
	var cfg: Dictionary = bundle.get("config", {})
	return clampi(int(cfg.get("max_chapters", DEFAULT_MAX_CHAPTERS)), 1, 10)


static func set_max_chapters(bundle: Dictionary, max_chapters: int) -> void:
	if not bundle.has("config") or typeof(bundle["config"]) != TYPE_DICTIONARY:
		bundle["config"] = {}
	bundle["config"]["max_chapters"] = clampi(max_chapters, 1, 10)


static func delete_chapter(bundle: Dictionary, chapter_id: String) -> bool:
	var arr := get_chapters(bundle)
	if arr.size() <= 1:
		return false
	for i in range(arr.size()):
		if str(arr[i].get("id", "")) == chapter_id:
			arr.remove_at(i)
			var fallback_cid := str(arr[0].get("id", "chap_01"))
			var cfg: Dictionary = bundle.get("config", {})
			if str(cfg.get("start_chapter_id", "")) == chapter_id and not arr.is_empty():
				cfg["start_chapter_id"] = fallback_cid
			# Räume dieses gelöschten Kapitels entfernen (sofern noch Räume im Projekt bleiben), sonst dem ersten Kapitel zuordnen
			var rooms: Dictionary = bundle.get("rooms", {})
			var chap_rooms: Array[String] = []
			for rk in rooms.keys():
				if str(rooms[rk].get("chapter_id", "")) == chapter_id:
					chap_rooms.append(str(rk))
			for rid in chap_rooms:
				if rooms.size() > 1:
					rooms.erase(rid)
				else:
					rooms[rid]["chapter_id"] = fallback_cid
			return true
	return false


static func move_chapter(bundle: Dictionary, index: int, delta: int) -> int:
	var arr := get_chapters(bundle)
	var target := index + delta
	if index < 0 or index >= arr.size() or target < 0 or target >= arr.size():
		return index
	var item = arr[index]
	arr.remove_at(index)
	arr.insert(target, item)
	return target


static func assign_room_to_chapter(bundle: Dictionary, chapter_id: String, room_id: String) -> bool:
	var chap := find_chapter(bundle, chapter_id)
	if chap.is_empty() or room_id.strip_edges().is_empty():
		return false
	var rids: Array = chap.get("room_ids", [])
	if not rids.has(room_id):
		rids.append(room_id)
	chap["room_ids"] = rids
	if str(chap.get("start_room_id", "")).is_empty():
		chap["start_room_id"] = room_id
	var rooms: Dictionary = bundle.get("rooms", {})
	if rooms.has(room_id):
		rooms[room_id]["chapter_id"] = chapter_id
	return true


static func remove_room_from_chapter(bundle: Dictionary, chapter_id: String, room_id: String) -> bool:
	var chap := find_chapter(bundle, chapter_id)
	if chap.is_empty():
		return false
	var rids: Array = chap.get("room_ids", [])
	if not rids.has(room_id):
		return false
	rids.erase(room_id)
	chap["room_ids"] = rids
	if str(chap.get("start_room_id", "")) == room_id:
		chap["start_room_id"] = str(rids[0]) if not rids.is_empty() else ""
	return true


static func get_next_chapter(bundle: Dictionary, current_chapter_id: String) -> Dictionary:
	## Ermittelt das nächste Kapitel nach dem Epilog des aktuellen Kapitels.
	## Gibt ein leeres Dictionary zurück, wenn das Spiel danach endet.
	var current := find_chapter(bundle, current_chapter_id)
	if current.is_empty():
		return {}
	if bool(current.get("ends_game_after_epilog", false)):
		return {}
	var explicit_next := str(current.get("next_chapter_id", "")).strip_edges()
	if not explicit_next.is_empty():
		return find_chapter(bundle, explicit_next)
	var arr := get_chapters(bundle)
	var idx := find_chapter_index(bundle, current_chapter_id)
	if idx >= 0 and idx + 1 < arr.size():
		return arr[idx + 1]
	return {}


static func get_start_chapter(bundle: Dictionary) -> Dictionary:
	var cfg: Dictionary = bundle.get("config", {})
	var start_id := str(cfg.get("start_chapter_id", "")).strip_edges()
	if not start_id.is_empty():
		var found := find_chapter(bundle, start_id)
		if not found.is_empty():
			return found
	var arr := get_chapters(bundle)
	if not arr.is_empty():
		return arr[0]
	return {}


static func resolve_chapter_start_room(bundle: Dictionary, chapter: Dictionary) -> String:
	var rooms: Dictionary = bundle.get("rooms", {})
	var sr := str(chapter.get("start_room_id", "")).strip_edges()
	if not sr.is_empty() and rooms.has(sr):
		return sr
	var rids: Array = chapter.get("room_ids", [])
	for rid in rids:
		if rooms.has(str(rid)):
			return str(rid)
	var cfg_room := str(bundle.get("config", {}).get("start_room_id", "")).strip_edges()
	if not cfg_room.is_empty() and rooms.has(cfg_room):
		return cfg_room
	if not rooms.is_empty():
		return str(rooms.keys()[0])
	return ""


static func apply_two_chapter_template(bundle: Dictionary) -> Dictionary:
	## Erstellt eine verständliche 2-Kapitel-Vorlage (Kapitel 1 + Kapitel 2,
	## jeweils mit eigenem Prolog & Epilog), ohne bestehende Kapitel zu löschen.
	var rooms: Dictionary = bundle.get("rooms", {})
	var room_keys := rooms.keys()
	var r1 := str(room_keys[0]) if room_keys.size() >= 1 else ""
	var r2 := str(room_keys[1]) if room_keys.size() >= 2 else r1

	var p1 := CutsceneDocument.create_cutscene_in_bundle(bundle, "Prolog Kapitel 1", "manual")
	p1["play_once"] = false
	p1["steps"].append(CutsceneDocument.make_step("show_text_label", "", "Kapitel 1 beginnt – das Abenteuer startet!", Vector2(512, 120), 1.5))

	var e1 := CutsceneDocument.create_cutscene_in_bundle(bundle, "Epilog Kapitel 1", "manual")
	e1["play_once"] = false
	e1["steps"].append(CutsceneDocument.make_step("show_text_label", "", "Kapitel 1 abgeschlossen – weiter zu Kapitel 2!", Vector2(512, 120), 1.5))

	var p2 := CutsceneDocument.create_cutscene_in_bundle(bundle, "Prolog Kapitel 2", "manual")
	p2["play_once"] = false
	p2["steps"].append(CutsceneDocument.make_step("show_text_label", "", "Kapitel 2 beginnt – auf in die tiefen Gänge!", Vector2(512, 120), 1.5))

	var e2 := CutsceneDocument.create_cutscene_in_bundle(bundle, "Epilog Kapitel 2", "manual")
	e2["play_once"] = false
	e2["steps"].append(CutsceneDocument.make_step("show_text_label", "", "Ende von Kapitel 2!", Vector2(512, 120), 1.5))

	var arr := get_chapters(bundle)
	var chap1: Dictionary
	if not arr.is_empty():
		chap1 = arr[0]
		chap1["prolog_cutscene_id"] = str(p1["id"])
		chap1["epilog_cutscene_id"] = str(e1["id"])
		chap1["ends_game_after_epilog"] = false
		if str(chap1.get("start_room_id", "")).is_empty() and not r1.is_empty():
			assign_room_to_chapter(bundle, str(chap1["id"]), r1)
	else:
		chap1 = create_chapter(bundle, "Kapitel 1 – Der Anfang", "Erstes Kapitel mit eigenem Prolog & Epilog.", r1)
		chap1["prolog_cutscene_id"] = str(p1["id"])
		chap1["epilog_cutscene_id"] = str(e1["id"])

	var chap2 := create_chapter(bundle, "Kapitel 2 – Die tiefen Gänge", "Zweites Kapitel mit eigenem Prolog & Epilog.", r2)
	chap2["prolog_cutscene_id"] = str(p2["id"])
	chap2["epilog_cutscene_id"] = str(e2["id"])
	chap2["ends_game_after_epilog"] = true
	chap1["next_chapter_id"] = str(chap2["id"])

	return {"chapter1": chap1, "chapter2": chap2, "prolog1": p1, "epilog1": e1, "prolog2": p2, "epilog2": e2}
