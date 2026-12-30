class_name ProjectRepository
extends RefCounted

## Verantwortlich für das sichere Anlegen, Speichern und Laden von Adventure-Projekten.
## Alle Daten werden als lesbare, versionierte JSON-Dateien gespeichert.


static func create_new_project(
	target_dir: String,
	title: String,
	author: String = "",
	resolution: Vector2i = Vector2i(1920, 1080),
	aspect_mode: String = "keep_with_bars",
	art_style: String = "cartoon",
	voice_enabled: bool = false,
	create_starter_sample: bool = false
) -> Dictionary:
	var clean_dir := target_dir.strip_edges()
	if clean_dir.is_empty():
		return _fail("Bitte wähle einen gültigen Speicherordner aus.")

	var mk_err := DirAccess.make_dir_recursive_absolute(clean_dir)
	if mk_err != OK:
		return _fail("Projektordner konnte nicht angelegt werden: %s" % clean_dir)

	var project_file := clean_dir.path_join(AppConstants.PROJECT_FILENAME)
	if FileAccess.file_exists(project_file):
		return _fail("In diesem Ordner existiert bereits ein Adventure-Projekt (%s)." % AppConstants.PROJECT_FILENAME)

	for sub in AppConstants.PROJECT_SUBDIRS:
		var sub_err := DirAccess.make_dir_recursive_absolute(clean_dir.path_join(sub))
		if sub_err != OK:
			return _fail("Unterordner konnte nicht erstellt werden: %s" % sub)

	var config := ProjectSchema.create_default_project(
		title, author, resolution, aspect_mode, art_style, voice_enabled
	)
	var chapters := ProjectSchema.create_default_chapters("room_start")
	var rooms: Dictionary = {
		"room_start": ProjectSchema.create_default_room("room_start", "chap_01", "Raum 1")
	}
	var characters := ProjectSchema.create_default_characters(true)
	var items := ProjectSchema.create_empty_collection("items")
	var dialogs := ProjectSchema.create_empty_collection("dialogs")
	var events := ProjectSchema.create_empty_collection("events")
	var puzzles := ProjectSchema.create_empty_collection("puzzles")
	var cutscenes := ProjectSchema.create_empty_collection("cutscenes")
	var variables := ProjectSchema.create_default_variables()

	var bundle := {
		"project_dir": clean_dir,
		"config": config,
		"chapters": chapters,
		"rooms": rooms,
		"items": items,
		"characters": characters,
		"dialogs": dialogs,
		"events": events,
		"puzzles": puzzles,
		"cutscenes": cutscenes,
		"variables": variables,
		"audio_library": AudioCatalogSchema.create_default_project_audio_library(),
		"voice_profiles": AudioCatalogSchema.create_default_project_voice_profiles(),
		"ui_styles": UiStyleDocument.create_default_ui_styles(),
		"startmenu": StartMenuDocument.create_default(title),
		"story_sequences": {"prologs": {}, "epilogs": {}, "named_cutscenes": {}},
		"puzzle_profiles": {},
		"object_npcs": {"schema_version": AppConstants.SCHEMA_VERSION, "object_npcs": []},
	}

	if create_starter_sample:
		CaveEscapeSampleBuilder.populate_bundle(bundle)

	var save_res := save_project(bundle)
	if not save_res["ok"]:
		return save_res
	return {"ok": true, "bundle": bundle, "error": ""}


static func save_project(bundle: Dictionary) -> Dictionary:
	var project_dir := str(bundle.get("project_dir", "")).strip_edges()
	if project_dir.is_empty():
		return _fail("Kein Projektordner zum Speichern angegeben.")

	var config: Dictionary = bundle.get("config", {})
	var validation_errors := ProjectSchema.validate_project_config(config)
	if not validation_errors.is_empty():
		return _fail("Projekt konnte nicht gespeichert werden: %s" % "; ".join(validation_errors))

	for sub in AppConstants.PROJECT_SUBDIRS:
		DirAccess.make_dir_recursive_absolute(project_dir.path_join(sub))

	config["updated_utc"] = Time.get_datetime_string_from_system(true, true)

	var writes := [
		[project_dir.path_join(AppConstants.PROJECT_FILENAME), config],
		[project_dir.path_join(StartMenuDocument.FILENAME), StartMenuDocument.ensure_startmenu(bundle)],
		[project_dir.path_join("chapters/chapters.json"), bundle.get("chapters", ProjectSchema.create_default_chapters())],
		[project_dir.path_join("items/items.json"), bundle.get("items", ProjectSchema.create_empty_collection("items"))],
		[project_dir.path_join("characters/characters.json"), bundle.get("characters", ProjectSchema.create_default_characters(false))],
		[project_dir.path_join("characters/object_npcs.json"), ObjectNpcDocument.ensure_library_container(bundle)],
		[project_dir.path_join("dialogs/dialogs.json"), bundle.get("dialogs", ProjectSchema.create_empty_collection("dialogs"))],
		[project_dir.path_join("events/events.json"), bundle.get("events", ProjectSchema.create_empty_collection("events"))],
		[project_dir.path_join("puzzles/puzzles.json"), bundle.get("puzzles", ProjectSchema.create_empty_collection("puzzles"))],
		[project_dir.path_join("cutscenes/cutscenes.json"), bundle.get("cutscenes", ProjectSchema.create_empty_collection("cutscenes"))],
		[project_dir.path_join("variables/variables.json"), bundle.get("variables", ProjectSchema.create_default_variables())],
		[project_dir.path_join("audio/audio_library.json"), bundle.get("audio_library", AudioCatalogSchema.create_default_project_audio_library())],
		[project_dir.path_join("audio/voice_profiles.json"), bundle.get("voice_profiles", AudioCatalogSchema.create_default_project_voice_profiles())],
		[project_dir.path_join("ui_styles/ui_styles.json"), bundle.get("ui_styles", UiStyleDocument.create_default_ui_styles())],
	]

	for pair in writes:
		var err_msg := _write_json_safe(pair[0], pair[1])
		if not err_msg.is_empty():
			return _fail(err_msg)

	var story := StorySequenceDocument.ensure_story_data(bundle)
	var chapters_list: Array = bundle.get("chapters", {}).get("chapters", [])
	var chap_folder_by_id: Dictionary = {}
	for ci in range(chapters_list.size()):
		var ch: Dictionary = chapters_list[ci]
		var cid := str(ch.get("id", "chap_%02d" % (ci + 1)))
		var folder_name := get_chapter_folder_name(ci + 1)
		ch["folder_name"] = folder_name
		chap_folder_by_id[cid] = folder_name
		var chap_dir := project_dir.path_join("chapters").path_join(folder_name)
		DirAccess.make_dir_recursive_absolute(chap_dir.path_join("rooms"))
		var ch_err := _write_json_safe(chap_dir.path_join("chapter.json"), ch)
		if not ch_err.is_empty():
			return _fail(ch_err)
		if story["prologs"].has(cid):
			_write_json_safe(chap_dir.path_join("prolog.json"), story["prologs"][cid])
		if story["epilogs"].has(cid):
			_write_json_safe(chap_dir.path_join("epilog.json"), story["epilogs"][cid])

	# Einzeln gespeicherte Zwischensequenzen unter <projekt>/cutscenes/<name>.json
	var cut_dir := project_dir.path_join("cutscenes")
	DirAccess.make_dir_recursive_absolute(cut_dir)
	var named_cuts: Dictionary = story.get("named_cutscenes", {})
	for sid in named_cuts.keys():
		var slug := IdGenerator.slugify(str(sid))
		if slug == "cutscenes":
			slug = "seq_cutscenes"
		_write_json_safe(cut_dir.path_join("%s.json" % slug), named_cuts[sid])

	# Einzeln gespeicherte Rätsel-Profile unter <projekt>/profiles/<name>.json
	var prof_dir := project_dir.path_join("profiles")
	DirAccess.make_dir_recursive_absolute(prof_dir)
	var profiles: Dictionary = PuzzleProfileDocument.ensure_profiles(bundle)
	var valid_prof_files: Dictionary = {}
	for pid in profiles.keys():
		var pslug := IdGenerator.slugify(str(pid))
		_write_json_safe(prof_dir.path_join("%s.json" % pslug), profiles[pid])
		valid_prof_files[pslug + ".json"] = ""
	_prune_deleted_room_files(prof_dir, valid_prof_files, "")

	var rooms: Dictionary = bundle.get("rooms", {})
	var valid_room_files: Dictionary = {}
	for room_id in rooms.keys():
		var rid := str(room_id)
		var room_data: Dictionary = rooms[room_id]
		var r_chap_id := str(room_data.get("chapter_id", "chap_01"))
		var chap_folder := str(chap_folder_by_id.get(r_chap_id, "kapitel_01"))
		var chap_rooms_dir := project_dir.path_join("chapters").path_join(chap_folder).path_join("rooms")
		DirAccess.make_dir_recursive_absolute(chap_rooms_dir)
		var chap_room_file := chap_rooms_dir.path_join("%s.json" % rid)
		var chap_room_err := _write_json_safe(chap_room_file, room_data)
		if not chap_room_err.is_empty():
			return _fail(chap_room_err)
		valid_room_files[rid + ".json"] = chap_folder

		# Kompatibilitäts-Kopie im flachen rooms/-Ordner beibehalten
		var room_file := project_dir.path_join("rooms/%s.json" % rid)
		var room_err := _write_json_safe(room_file, room_data)
		if not room_err.is_empty():
			return _fail(room_err)

	# Gelöschte Raumdateien aufräumen
	_prune_deleted_room_files(project_dir.path_join("rooms"), valid_room_files, "")
	for cid in chap_folder_by_id.keys():
		var cfolder := str(chap_folder_by_id[cid])
		_prune_deleted_room_files(project_dir.path_join("chapters").path_join(cfolder).path_join("rooms"), valid_room_files, cfolder)

	return {"ok": true, "error": ""}


static func get_chapter_folder_name(one_based_index: int) -> String:
	return "kapitel_%02d" % maxi(1, one_based_index)


static func _prune_deleted_room_files(rooms_dir: String, valid_map: Dictionary, expected_chapter_folder: String) -> void:
	var d := DirAccess.open(rooms_dir)
	if d == null:
		return
	d.list_dir_begin()
	var fn := d.get_next()
	while not fn.is_empty():
		if not d.current_is_dir() and fn.ends_with(".json"):
			var keep := valid_map.has(fn) and (expected_chapter_folder.is_empty() or str(valid_map[fn]) == expected_chapter_folder)
			if not keep:
				DirAccess.remove_absolute(rooms_dir.path_join(fn))
		fn = d.get_next()
	d.list_dir_end()


static func load_project(path_or_dir: String) -> Dictionary:
	var project_dir := path_or_dir.strip_edges()
	if project_dir.ends_with(AppConstants.PROJECT_FILENAME):
		project_dir = project_dir.get_base_dir()

	var project_file := project_dir.path_join(AppConstants.PROJECT_FILENAME)
	if not FileAccess.file_exists(project_file):
		return _fail("Keine gültige Adventure-Projektdatei gefunden in: %s" % project_dir)

	var config_res := _read_json(project_file)
	if not config_res["ok"]:
		return _fail("Projektdatei ist beschädigt: %s" % config_res["error"])

	var config: Dictionary = config_res["data"]
	var errors := ProjectSchema.validate_project_config(config)
	if not errors.is_empty():
		return _fail("Ungültiges Projektformat: %s" % "; ".join(errors))

	var chapters_data := _read_json_or_default(project_dir.path_join("chapters/chapters.json"), ProjectSchema.create_default_chapters())
	var prologs: Dictionary = {}
	var epilogs: Dictionary = {}

	# Zuerst Legacy rooms/, dann vorrangig kapitelgetrennte rooms + prolog/epilog unter chapters/kapitel_XX/ laden
	var rooms := _load_rooms_from_dir(project_dir.path_join("rooms"))
	var chap_root := project_dir.path_join("chapters")
	var cdir := DirAccess.open(chap_root)
	if cdir != null:
		var chap_subdirs: Array[String] = []
		cdir.list_dir_begin()
		var sub := cdir.get_next()
		while not sub.is_empty():
			if cdir.current_is_dir() and sub.begins_with("kapitel_"):
				chap_subdirs.append(sub)
			sub = cdir.get_next()
		cdir.list_dir_end()
		chap_subdirs.sort()
		for si in range(chap_subdirs.size()):
			var sd := chap_subdirs[si]
			var chap_path := chap_root.path_join(sd)
			var crooms := _load_rooms_from_dir(chap_path.path_join("rooms"))
			for rid in crooms.keys():
				rooms[rid] = crooms[rid]
			var cid := "chap_%02d" % (si + 1)
			var ch_meta := _read_json(chap_path.path_join("chapter.json"))
			if ch_meta["ok"] and typeof(ch_meta["data"]) == TYPE_DICTIONARY:
				cid = str(ch_meta["data"].get("id", cid))
			var p_res := _read_json(chap_path.path_join("prolog.json"))
			if p_res["ok"] and typeof(p_res["data"]) == TYPE_DICTIONARY:
				prologs[cid] = p_res["data"]
			var e_res := _read_json(chap_path.path_join("epilog.json"))
			if e_res["ok"] and typeof(e_res["data"]) == TYPE_DICTIONARY:
				epilogs[cid] = e_res["data"]

	# Einzeln gespeicherte Zwischensequenzen (<projekt>/cutscenes/<name>.json) laden
	var named_cutscenes: Dictionary = {}
	var raw_cuts := _load_rooms_from_dir(project_dir.path_join("cutscenes"))
	for ck in raw_cuts.keys():
		if str(ck) == "cutscenes":
			continue
		var cdata: Dictionary = raw_cuts[ck]
		if cdata.has("steps"):
			named_cutscenes[str(cdata.get("id", ck))] = cdata

	# Einzeln gespeicherte Rätsel-Profile (<projekt>/profiles/<name>.json) laden
	var puzzle_profiles := _load_rooms_from_dir(project_dir.path_join("profiles"))

	var bundle := {
		"project_dir": project_dir,
		"config": config,
		"chapters": chapters_data,
		"rooms": rooms,
		"items": _read_json_or_default(project_dir.path_join("items/items.json"), ProjectSchema.create_empty_collection("items")),
		"characters": _read_json_or_default(project_dir.path_join("characters/characters.json"), ProjectSchema.create_default_characters(false)),
		"object_npcs": _read_json_or_default(project_dir.path_join("characters/object_npcs.json"), {"schema_version": AppConstants.SCHEMA_VERSION, "object_npcs": []}),
		"dialogs": _read_json_or_default(project_dir.path_join("dialogs/dialogs.json"), ProjectSchema.create_empty_collection("dialogs")),
		"events": _read_json_or_default(project_dir.path_join("events/events.json"), ProjectSchema.create_empty_collection("events")),
		"puzzles": _read_json_or_default(project_dir.path_join("puzzles/puzzles.json"), ProjectSchema.create_empty_collection("puzzles")),
		"cutscenes": _read_json_or_default(project_dir.path_join("cutscenes/cutscenes.json"), ProjectSchema.create_empty_collection("cutscenes")),
		"variables": _read_json_or_default(project_dir.path_join("variables/variables.json"), ProjectSchema.create_default_variables()),
		"audio_library": _read_json_or_default(project_dir.path_join("audio/audio_library.json"), AudioCatalogSchema.create_default_project_audio_library()),
		"voice_profiles": _read_json_or_default(project_dir.path_join("audio/voice_profiles.json"), AudioCatalogSchema.create_default_project_voice_profiles()),
		"ui_styles": _read_json_or_default(project_dir.path_join("ui_styles/ui_styles.json"), UiStyleDocument.create_default_ui_styles()),
		"startmenu": _read_json_or_default(project_dir.path_join(StartMenuDocument.FILENAME), StartMenuDocument.create_default(str(config.get("title", "Adventure")))),
		"story_sequences": {"prologs": prologs, "epilogs": epilogs, "named_cutscenes": named_cutscenes},
		"puzzle_profiles": puzzle_profiles,
	}

	ObjectNpcDocument.sync_library_from_bundle(bundle)
	return {"ok": true, "bundle": bundle, "error": ""}


static func _load_rooms_from_dir(rooms_dir: String) -> Dictionary:
	var rooms: Dictionary = {}
	var dir := DirAccess.open(rooms_dir)
	if dir == null:
		return rooms
	dir.list_dir_begin()
	var filename := dir.get_next()
	while not filename.is_empty():
		if not dir.current_is_dir() and filename.ends_with(".json"):
			var res := _read_json(rooms_dir.path_join(filename))
			if res["ok"] and typeof(res["data"]) == TYPE_DICTIONARY:
				var room_data: Dictionary = res["data"]
				var rid := str(room_data.get("id", filename.get_basename()))
				rooms[rid] = room_data
		filename = dir.get_next()
	dir.list_dir_end()
	return rooms


static func _write_json_safe(file_path: String, data: Variant) -> String:
	var json_text := JSON.stringify(data, "\t", false)
	var tmp_path := file_path + ".tmp"
	var bak_path := file_path + ".bak"

	var tmp_file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if tmp_file == null:
		return "Datei konnte nicht geschrieben werden: %s" % file_path
	tmp_file.store_string(json_text)
	tmp_file.flush()
	tmp_file.close()

	if FileAccess.file_exists(file_path):
		var copy_err := DirAccess.copy_absolute(file_path, bak_path)
		if copy_err != OK:
			push_warning("Backup konnte nicht erstellt werden für: %s" % file_path)

	var rename_err := DirAccess.rename_absolute(tmp_path, file_path)
	if rename_err != OK:
		# Fallback: direktes Schreiben, falls Dateisystem Rename über bestehende Datei ablehnt
		var direct := FileAccess.open(file_path, FileAccess.WRITE)
		if direct == null:
			return "Datei konnte nicht aktualisiert werden: %s" % file_path
		direct.store_string(json_text)
		direct.flush()
		direct.close()
		DirAccess.remove_absolute(tmp_path)
	return ""


static func _read_json(file_path: String) -> Dictionary:
	if not FileAccess.file_exists(file_path):
		return {"ok": false, "data": null, "error": "Datei nicht gefunden: %s" % file_path}
	var file := FileAccess.open(file_path, FileAccess.READ)
	if file == null:
		return {"ok": false, "data": null, "error": "Datei konnte nicht geöffnet werden: %s" % file_path}
	var text := file.get_as_text()
	file.close()
	var json := JSON.new()
	var parse_err := json.parse(text)
	if parse_err != OK:
		return {"ok": false, "data": null, "error": "JSON-Syntaxfehler in Zeile %d: %s" % [json.get_error_line(), json.get_error_message()]}
	return {"ok": true, "data": json.data, "error": ""}


static func _read_json_or_default(file_path: String, fallback: Dictionary) -> Dictionary:
	var res := _read_json(file_path)
	if res["ok"] and typeof(res["data"]) == TYPE_DICTIONARY:
		return res["data"]
	return fallback


static func create_project_backup(bundle: Dictionary, max_backups: int = 5) -> Dictionary:
	## Erstellt eine schnelle, vollständige Sicherung aller Projekt-JSON-Dateien unter
	## `<Projektordner>/_backups/backup_YYYY-MM-DD_HH-MM-SS/` (Schutz gegen Stromausfall/Absturz).
	var project_dir := str(bundle.get("project_dir", "")).strip_edges()
	if project_dir.is_empty() or not DirAccess.dir_exists_absolute(project_dir):
		return {"ok": false, "backup_dir": "", "error": "Kein gültiger Projektordner für Backup."}

	var backups_root := project_dir.path_join("_backups")
	if DirAccess.make_dir_recursive_absolute(backups_root) != OK:
		return {"ok": false, "backup_dir": "", "error": "Backup-Ordner konnte nicht erstellt werden."}

	var stamp := Time.get_datetime_string_from_system(false, false).replace(":", "-").replace("T", "_")
	var backup_dir := backups_root.path_join("backup_%s_%d" % [stamp, Time.get_ticks_msec() % 1000])
	DirAccess.make_dir_recursive_absolute(backup_dir)

	var json_files := [
		AppConstants.PROJECT_FILENAME,
		"chapters/chapters.json",
		"items/items.json",
		"characters/characters.json",
		"dialogs/dialogs.json",
		"events/events.json",
		"puzzles/puzzles.json",
		"cutscenes/cutscenes.json",
		"variables/variables.json",
		"audio/audio_library.json",
		"audio/voice_profiles.json",
		"ui_styles/ui_styles.json",
	]
	var copied := 0
	for rel in json_files:
		var src := project_dir.path_join(rel)
		if FileAccess.file_exists(src):
			var dst := backup_dir.path_join(rel)
			DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
			if DirAccess.copy_absolute(src, dst) == OK:
				copied += 1

	var rooms_src := project_dir.path_join("rooms")
	var rdir := DirAccess.open(rooms_src)
	if rdir != null:
		DirAccess.make_dir_recursive_absolute(backup_dir.path_join("rooms"))
		rdir.list_dir_begin()
		var rf := rdir.get_next()
		while not rf.is_empty():
			if not rdir.current_is_dir() and rf.ends_with(".json"):
				if DirAccess.copy_absolute(rooms_src.path_join(rf), backup_dir.path_join("rooms").path_join(rf)) == OK:
					copied += 1
			rf = rdir.get_next()
		rdir.list_dir_end()

	_prune_old_backups(backups_root, clampi(max_backups, 1, 20))
	return {"ok": true, "backup_dir": backup_dir, "files_copied": copied, "error": ""}


static func list_project_backups(project_dir: String) -> Array[String]:
	var out: Array[String] = []
	var backups_root := project_dir.path_join("_backups")
	var d := DirAccess.open(backups_root)
	if d == null:
		return out
	d.list_dir_begin()
	var item := d.get_next()
	while not item.is_empty():
		if d.current_is_dir() and item.begins_with("backup_"):
			out.append(backups_root.path_join(item))
		item = d.get_next()
	d.list_dir_end()
	out.sort()
	out.reverse() # Neuestes zuerst
	return out


static func _prune_old_backups(backups_root: String, max_keep: int) -> void:
	var list := list_project_backups(backups_root.get_base_dir())
	for i in range(max_keep, list.size()):
		_remove_dir_recursive(list[i])


static func _remove_dir_recursive(dir_path: String) -> void:
	var d := DirAccess.open(dir_path)
	if d == null:
		return
	d.list_dir_begin()
	var item := d.get_next()
	while not item.is_empty():
		if item == "." or item == "..":
			item = d.get_next()
			continue
		var full := dir_path.path_join(item)
		if d.current_is_dir():
			_remove_dir_recursive(full)
		else:
			DirAccess.remove_absolute(full)
		item = d.get_next()
	d.list_dir_end()
	DirAccess.remove_absolute(dir_path)


static func create_rotating_numbered_backup(bundle: Dictionary, max_slots: int = 10) -> Dictionary:
	## Erstellt automatisch rotierende Sicherungen backup_01 bis backup_10 unter <projekt>/backups/.
	var project_dir := str(bundle.get("project_dir", "")).strip_edges()
	if project_dir.is_empty() or not DirAccess.dir_exists_absolute(project_dir):
		return {"ok": false, "backup_dir": "", "slot": 0, "error": "Kein gültiger Projektordner für Backup."}

	var slots := clampi(max_slots, 1, 50)
	var backups_root := project_dir.path_join("backups")
	if DirAccess.make_dir_recursive_absolute(backups_root) != OK:
		return {"ok": false, "backup_dir": "", "slot": 0, "error": "Backup-Ordner konnte nicht erstellt werden."}

	var state_path := backups_root.path_join("rotation_state.json")
	var last_slot := 0
	var st_res := _read_json(state_path)
	if st_res["ok"] and typeof(st_res["data"]) == TYPE_DICTIONARY:
		last_slot = int(st_res["data"].get("last_slot", 0))
	var next_slot := (last_slot % slots) + 1
	var slot_name := "backup_%02d" % next_slot
	var backup_dir := backups_root.path_join(slot_name)

	if DirAccess.dir_exists_absolute(backup_dir):
		_remove_dir_recursive(backup_dir)
	DirAccess.make_dir_recursive_absolute(backup_dir)

	var copied := _copy_project_jsons_into_backup(project_dir, backup_dir)
	_write_json_safe(state_path, {
		"last_slot": next_slot,
		"last_backup_name": slot_name,
		"updated_utc": Time.get_datetime_string_from_system(true, true),
		"max_slots": slots,
	})
	return {"ok": true, "backup_dir": backup_dir, "slot": next_slot, "slot_name": slot_name, "files_copied": copied, "error": ""}


static func list_numbered_backups(project_dir: String) -> Array[String]:
	var out: Array[String] = []
	var backups_root := project_dir.path_join("backups")
	var d := DirAccess.open(backups_root)
	if d == null:
		return out
	d.list_dir_begin()
	var item := d.get_next()
	while not item.is_empty():
		if d.current_is_dir() and item.begins_with("backup_"):
			out.append(backups_root.path_join(item))
		item = d.get_next()
	d.list_dir_end()
	out.sort()
	return out


static func _copy_project_jsons_into_backup(project_dir: String, backup_dir: String) -> int:
	var json_files := [
		AppConstants.PROJECT_FILENAME,
		StartMenuDocument.FILENAME,
		"chapters/chapters.json",
		"items/items.json",
		"characters/characters.json",
		"dialogs/dialogs.json",
		"events/events.json",
		"puzzles/puzzles.json",
		"cutscenes/cutscenes.json",
		"variables/variables.json",
		"audio/audio_library.json",
		"audio/voice_profiles.json",
		"ui_styles/ui_styles.json",
	]
	var copied := 0
	for rel in json_files:
		var src := project_dir.path_join(rel)
		if FileAccess.file_exists(src):
			var dst := backup_dir.path_join(rel)
			DirAccess.make_dir_recursive_absolute(dst.get_base_dir())
			if DirAccess.copy_absolute(src, dst) == OK:
				copied += 1

	# Kapitel-Ordner (chapters/kapitel_XX/...) mitsichern
	var chap_root := project_dir.path_join("chapters")
	var cdir := DirAccess.open(chap_root)
	if cdir != null:
		cdir.list_dir_begin()
		var sub := cdir.get_next()
		while not sub.is_empty():
			if cdir.current_is_dir() and sub.begins_with("kapitel_"):
				copied += _copy_json_tree(chap_root.path_join(sub), backup_dir.path_join("chapters").path_join(sub))
			sub = cdir.get_next()
		cdir.list_dir_end()

	# Flachen rooms/-, cutscenes/- und profiles/-Ordner ebenfalls mitsichern
	copied += _copy_json_tree(project_dir.path_join("rooms"), backup_dir.path_join("rooms"))
	copied += _copy_json_tree(project_dir.path_join("cutscenes"), backup_dir.path_join("cutscenes"))
	copied += _copy_json_tree(project_dir.path_join("profiles"), backup_dir.path_join("profiles"))
	return copied


static func _copy_json_tree(src_dir: String, dst_dir: String) -> int:
	var d := DirAccess.open(src_dir)
	if d == null:
		return 0
	DirAccess.make_dir_recursive_absolute(dst_dir)
	var copied := 0
	d.list_dir_begin()
	var item := d.get_next()
	while not item.is_empty():
		if item == "." or item == "..":
			item = d.get_next()
			continue
		var s := src_dir.path_join(item)
		var t := dst_dir.path_join(item)
		if d.current_is_dir():
			copied += _copy_json_tree(s, t)
		elif item.ends_with(".json"):
			if DirAccess.copy_absolute(s, t) == OK:
				copied += 1
		item = d.get_next()
	d.list_dir_end()
	return copied


static func _fail(message: String) -> Dictionary:
	return {"ok": false, "bundle": {}, "error": message}
