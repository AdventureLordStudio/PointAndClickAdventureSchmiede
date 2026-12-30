class_name GamePackage
extends RefCounted

## Ein-Datei-Spielarchiv (.pncpack) + RAM-Vorladen für den eigenständigen Player (Update 1.2).
## - Im Maker bleibt das Projekt als offener Ordner mit einzelnen Dateien editierbar.
## - Beim Export wird das fertige Adventure in eine einzige Datei `game_data.pncpack`
##   (ZIP-Archiv via Godot ZIPPacker/ZIPReader) direkt neben `<Spielname>.exe` gepackt.
## - Der Player lädt Figuren-Gehanimationen, Gegenstände & Cursor beim Start einmalig in den RAM,
##   damit beim Laufen und bei Raumwechseln nichts ständig von der Festplatte nachgeladen wird.

const PACK_FILENAME := "game_data.pncpack"

var pack_path: String = ""
var _reader: ZIPReader = null
var _file_index: PackedStringArray = PackedStringArray()


static func pack_directory_to_file(
	source_dir: String,
	output_pack_path: String,
	exclude_test_snapshots: bool = true,
	exclude_player_saves: bool = true
) -> Dictionary:
	var clean_src := source_dir.strip_edges()
	var clean_out := output_pack_path.strip_edges()
	if clean_src.is_empty() or clean_out.is_empty():
		return {"ok": false, "error": "Ungültiger Quell- oder Zielpfad für .pncpack."}

	DirAccess.make_dir_recursive_absolute(clean_out.get_base_dir())
	var packer := ZIPPacker.new()
	var open_err := packer.open(clean_out, ZIPPacker.APPEND_CREATE)
	if open_err != OK:
		return {"ok": false, "error": "Archiv konnte nicht erstellt werden: %s" % clean_out}

	var stats := {"files_packed": 0, "skipped": 0}
	var err_msg := _pack_dir_recursive(packer, clean_src, "", exclude_test_snapshots, exclude_player_saves, stats)
	packer.close()
	if not err_msg.is_empty():
		return {"ok": false, "error": err_msg}

	var f := FileAccess.open(clean_out, FileAccess.READ)
	var size_bytes := f.get_length() if f != null else 0
	if f != null:
		f.close()

	return {
		"ok": true,
		"pack_path": clean_out,
		"files_packed": int(stats["files_packed"]),
		"skipped": int(stats["skipped"]),
		"size_bytes": size_bytes,
		"error": "",
	}


static func _pack_dir_recursive(
	packer: ZIPPacker,
	cur_dir: String,
	rel_prefix: String,
	exclude_test_snapshots: bool,
	exclude_player_saves: bool,
	stats: Dictionary
) -> String:
	var dir := DirAccess.open(cur_dir)
	if dir == null:
		return "Ordner konnte nicht geöffnet werden: %s" % cur_dir
	dir.list_dir_begin()
	var item := dir.get_next()
	while not item.is_empty():
		if item == "." or item == "..":
			item = dir.get_next()
			continue
		var rel := item if rel_prefix.is_empty() else (rel_prefix + "/" + item)
		var abs_item := cur_dir.path_join(item)
		if dir.current_is_dir():
			if rel == "_backups" or item == "_backups" or rel == "backups" or item == "backups":
				stats["skipped"] = int(stats["skipped"]) + 1
				item = dir.get_next()
				continue
			if exclude_test_snapshots and rel == "saves/test_snapshots":
				stats["skipped"] = int(stats["skipped"]) + 1
				item = dir.get_next()
				continue
			if exclude_player_saves and rel == "saves/slots":
				stats["skipped"] = int(stats["skipped"]) + 1
				item = dir.get_next()
				continue
			var sub_err := _pack_dir_recursive(packer, abs_item, rel, exclude_test_snapshots, exclude_player_saves, stats)
			if not sub_err.is_empty():
				dir.list_dir_end()
				return sub_err
		else:
			if item.ends_with(".bak") or item.ends_with(".tmp"):
				stats["skipped"] = int(stats["skipped"]) + 1
				item = dir.get_next()
				continue
			var bytes := FileAccess.get_file_as_bytes(abs_item)
			var start_err := packer.start_file(rel)
			if start_err != OK:
				dir.list_dir_end()
				return "Datei konnte nicht ins Archiv geschrieben werden: %s" % rel
			packer.write_file(bytes)
			packer.close_file()
			stats["files_packed"] = int(stats["files_packed"]) + 1
		item = dir.get_next()
	dir.list_dir_end()
	return ""


func open_pack(path: String) -> bool:
	close_pack()
	if not FileAccess.file_exists(path):
		return false
	var r := ZIPReader.new()
	if r.open(path) != OK:
		return false
	_reader = r
	pack_path = path
	_file_index = _reader.get_files()
	return true


func close_pack() -> void:
	if _reader != null:
		_reader.close()
		_reader = null
	pack_path = ""
	_file_index = PackedStringArray()


func is_open() -> bool:
	return _reader != null


func has_file(rel_path: String) -> bool:
	if _reader == null:
		return false
	var norm := _normalize_rel(rel_path)
	return _file_index.has(norm)


func read_bytes(rel_path: String) -> PackedByteArray:
	if _reader == null:
		return PackedByteArray()
	var norm := _normalize_rel(rel_path)
	if not _file_index.has(norm):
		return PackedByteArray()
	return _reader.read_file(norm)


func read_text(rel_path: String) -> String:
	var bytes := read_bytes(rel_path)
	if bytes.is_empty():
		return ""
	return bytes.get_string_from_utf8()


func read_json(rel_path: String) -> Dictionary:
	var txt := read_text(rel_path)
	if txt.is_empty():
		return {"ok": false, "data": null, "error": "Datei nicht im Archiv: %s" % rel_path}
	var json := JSON.new()
	if json.parse(txt) != OK:
		return {"ok": false, "data": null, "error": "JSON-Fehler in %s: %s" % [rel_path, json.get_error_message()]}
	return {"ok": true, "data": json.data, "error": ""}


func list_files_in_dir(rel_dir: String, extension: String = "") -> Array[String]:
	var out: Array[String] = []
	var prefix := _normalize_rel(rel_dir)
	if not prefix.is_empty() and not prefix.ends_with("/"):
		prefix += "/"
	for f in _file_index:
		if not prefix.is_empty() and not f.begins_with(prefix):
			continue
		if not extension.is_empty() and not f.to_lower().ends_with("." + extension.to_lower()):
			continue
		out.append(f)
	return out


func load_image_texture(rel_path: String) -> ImageTexture:
	var bytes := read_bytes(rel_path)
	if bytes.is_empty():
		return null
	var img := Image.new()
	var ext := rel_path.get_extension().to_lower()
	var err := ERR_FILE_UNRECOGNIZED
	match ext:
		"png": err = img.load_png_from_buffer(bytes)
		"bmp": err = img.load_bmp_from_buffer(bytes)
		"jpg", "jpeg": err = img.load_jpg_from_buffer(bytes)
		"webp": err = img.load_webp_from_buffer(bytes)
		_: err = img.load_png_from_buffer(bytes)
	if err != OK:
		return null
	return ImageTexture.create_from_image(img)


func load_audio_stream(rel_path: String) -> Dictionary:
	var bytes := read_bytes(rel_path)
	if bytes.is_empty():
		return {"ok": false, "stream": null, "duration_sec": 0.0, "error": "Audiodatei nicht im Archiv: %s" % rel_path}
	var ext := rel_path.get_extension().to_lower()
	var stream: AudioStream = null
	match ext:
		"wav":
			stream = AudioStreamWAV.load_from_buffer(bytes)
		"ogg":
			stream = AudioStreamOggVorbis.load_from_buffer(bytes)
		"mp3":
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			stream = mp3
	if stream == null:
		return {"ok": false, "stream": null, "duration_sec": 0.0, "error": "Audio aus Archiv nicht dekodierbar: %s" % rel_path}
	return {"ok": true, "stream": stream, "duration_sec": maxf(0.0, float(stream.get_length())), "format": ext, "error": ""}


static func load_bundle_from_pack(p_pack_path: String) -> Dictionary:
	var pkg := GamePackage.new()
	if not pkg.open_pack(p_pack_path):
		return {"ok": false, "bundle": {}, "error": "Spielarchiv konnte nicht geöffnet werden: %s" % p_pack_path}

	var cfg_res := pkg.read_json(AppConstants.PROJECT_FILENAME)
	if not cfg_res["ok"] or typeof(cfg_res["data"]) != TYPE_DICTIONARY:
		pkg.close_pack()
		return {"ok": false, "bundle": {}, "error": "Ungültiges Spielarchiv (project.pnc.json fehlt oder beschädigt)."}

	var cfg: Dictionary = cfg_res["data"]
	var errors := ProjectSchema.validate_project_config(cfg)
	if not errors.is_empty():
		pkg.close_pack()
		return {"ok": false, "bundle": {}, "error": "Ungültiges Projektformat im Archiv: %s" % "; ".join(errors)}

	var rooms: Dictionary = {}
	for rfile in pkg.list_files_in_dir("rooms", "json"):
		var rres := pkg.read_json(rfile)
		if rres["ok"] and typeof(rres["data"]) == TYPE_DICTIONARY:
			var rdata: Dictionary = rres["data"]
			var rid := str(rdata.get("id", rfile.get_file().get_basename()))
			rooms[rid] = rdata
	var prologs: Dictionary = {}
	var epilogs: Dictionary = {}
	for cfile in pkg.list_files_in_dir("chapters", "json"):
		if cfile.contains("/rooms/"):
			var crres := pkg.read_json(cfile)
			if crres["ok"] and typeof(crres["data"]) == TYPE_DICTIONARY:
				var crdata: Dictionary = crres["data"]
				var crid := str(crdata.get("id", cfile.get_file().get_basename()))
				rooms[crid] = crdata
		elif cfile.ends_with("/prolog.json"):
			var pr := pkg.read_json(cfile)
			if pr["ok"] and typeof(pr["data"]) == TYPE_DICTIONARY:
				var ch_folder := cfile.get_base_dir().get_file()
				var num := ch_folder.replace("kapitel_", "").to_int()
				prologs["chap_%02d" % maxi(1, num)] = pr["data"]
		elif cfile.ends_with("/epilog.json"):
			var er := pkg.read_json(cfile)
			if er["ok"] and typeof(er["data"]) == TYPE_DICTIONARY:
				var ch_folder := cfile.get_base_dir().get_file()
				var num := ch_folder.replace("kapitel_", "").to_int()
				epilogs["chap_%02d" % maxi(1, num)] = er["data"]

	var named_cutscenes: Dictionary = {}
	for cutf in pkg.list_files_in_dir("cutscenes", "json"):
		if cutf.get_file() == "cutscenes.json":
			continue
		var cres := pkg.read_json(cutf)
		if cres["ok"] and typeof(cres["data"]) == TYPE_DICTIONARY and cres["data"].has("steps"):
			named_cutscenes[str(cres["data"].get("id", cutf.get_file().get_basename()))] = cres["data"]

	var puzzle_profiles: Dictionary = {}
	for pf in pkg.list_files_in_dir("profiles", "json"):
		var pfres := pkg.read_json(pf)
		if pfres["ok"] and typeof(pfres["data"]) == TYPE_DICTIONARY:
			puzzle_profiles[str(pfres["data"].get("id", pf.get_file().get_basename()))] = pfres["data"]

	var bundle := {
		"project_dir": p_pack_path.get_base_dir(),
		"package_path": p_pack_path,
		"package_reader": pkg,
		"config": cfg,
		"chapters": _read_pack_json_or_default(pkg, "chapters/chapters.json", ProjectSchema.create_default_chapters()),
		"rooms": rooms,
		"items": _read_pack_json_or_default(pkg, "items/items.json", ProjectSchema.create_empty_collection("items")),
		"characters": _read_pack_json_or_default(pkg, "characters/characters.json", ProjectSchema.create_default_characters(false)),
		"object_npcs": _read_pack_json_or_default(pkg, "characters/object_npcs.json", {"schema_version": AppConstants.SCHEMA_VERSION, "object_npcs": []}),
		"dialogs": _read_pack_json_or_default(pkg, "dialogs/dialogs.json", ProjectSchema.create_empty_collection("dialogs")),
		"events": _read_pack_json_or_default(pkg, "events/events.json", ProjectSchema.create_empty_collection("events")),
		"puzzles": _read_pack_json_or_default(pkg, "puzzles/puzzles.json", ProjectSchema.create_empty_collection("puzzles")),
		"cutscenes": _read_pack_json_or_default(pkg, "cutscenes/cutscenes.json", ProjectSchema.create_empty_collection("cutscenes")),
		"variables": _read_pack_json_or_default(pkg, "variables/variables.json", ProjectSchema.create_default_variables()),
		"audio_library": _read_pack_json_or_default(pkg, "audio/audio_library.json", AudioCatalogSchema.create_default_project_audio_library()),
		"voice_profiles": _read_pack_json_or_default(pkg, "audio/voice_profiles.json", AudioCatalogSchema.create_default_project_voice_profiles()),
		"ui_styles": _read_pack_json_or_default(pkg, "ui_styles/ui_styles.json", UiStyleDocument.create_default_ui_styles()),
		"startmenu": _read_pack_json_or_default(pkg, StartMenuDocument.FILENAME, StartMenuDocument.create_default(str(cfg.get("title", "Adventure")))),
		"story_sequences": {"prologs": prologs, "epilogs": epilogs, "named_cutscenes": named_cutscenes},
		"puzzle_profiles": puzzle_profiles,
	}
	return {"ok": true, "bundle": bundle, "error": ""}


static func load_texture_from_bundle(bundle: Dictionary, rel_path: String) -> ImageTexture:
	## Lädt eine Grafik blitzschnell aus dem RAM-Cache; falls noch nicht im RAM, einmalig aus
	## dem .pncpack-Archiv (im exportierten Spiel), dem Projektordner oder einem direkten Pfad.
	var raw := rel_path.strip_edges()
	if raw.is_empty():
		return null
	var clean := _normalize_rel(raw)
	var cache_key := raw if raw.is_absolute_path() else clean
	if cache_key.is_empty():
		return null
	if not bundle.has("_ram_texture_cache") or typeof(bundle["_ram_texture_cache"]) != TYPE_DICTIONARY:
		bundle["_ram_texture_cache"] = {}
	var cache: Dictionary = bundle["_ram_texture_cache"]
	if cache.has(cache_key):
		return cache[cache_key]

	var tex: ImageTexture = null
	var pkg: Variant = bundle.get("package_reader", null)
	if pkg != null and pkg is GamePackage and (pkg as GamePackage).is_open():
		tex = (pkg as GamePackage).load_image_texture(clean)
	else:
		var candidates: Array[String] = []
		var pdir := str(bundle.get("project_dir", "")).strip_edges()
		if not pdir.is_empty() and not clean.is_empty():
			candidates.append(pdir.path_join(clean))
		if FileAccess.file_exists(raw):
			candidates.append(raw)
		for cand in candidates:
			if FileAccess.file_exists(cand):
				var loaded := ImageAssetLoader.load_texture_any(cand)
				if bool(loaded.get("ok", false)) and loaded.get("texture", null) != null:
					tex = loaded["texture"]
					break

	if tex != null:
		cache[cache_key] = tex
	return tex


static func load_audio_from_bundle(bundle: Dictionary, rel_path: String) -> Dictionary:
	var clean := _normalize_rel(rel_path)
	if clean.is_empty():
		return {"ok": false, "stream": null, "duration_sec": 0.0, "error": "Leerer Audiopfad."}
	var pkg: Variant = bundle.get("package_reader", null)
	if pkg != null and pkg is GamePackage and (pkg as GamePackage).is_open():
		return (pkg as GamePackage).load_audio_stream(clean)
	var abs_path := str(bundle.get("project_dir", "")).path_join(clean)
	return AudioAssetManager.load_audio_stream(abs_path)


static func preload_runtime_assets(bundle: Dictionary) -> Dictionary:
	## Lädt beim Spielstart alle Figuren-Gehanimationen, Gegenstände & UI-Mauszeiger einmalig
	## fest in den RAM-Cache – kein Nachladen von Festplatte beim Laufen oder Raumwechsel!
	var stats := {
		"character_frames_preloaded": 0,
		"item_textures_preloaded": 0,
		"cursor_textures_preloaded": 0,
		"total_textures_in_ram": 0,
	}

	# 1. Alle Figuren- & Gehanimationen (Spielfigur + NPCs)
	for ch in CharacterDocument.get_characters(bundle):
		var anims: Dictionary = ch.get("animations", {})
		for anim_name in anims.keys():
			var frames: Array = anims[anim_name].get("frames", [])
			for fpath in frames:
				if load_texture_from_bundle(bundle, str(fpath)) != null:
					stats["character_frames_preloaded"] = int(stats["character_frames_preloaded"]) + 1

	# 2. Alle Gegenstands-Symbole & Szenen-Bilder
	for item in ItemDocument.get_items(bundle):
		for key in ["icon", "scene_image"]:
			var p := str(item.get(key, "")).strip_edges()
			if not p.is_empty() and load_texture_from_bundle(bundle, p) != null:
				stats["item_textures_preloaded"] = int(stats["item_textures_preloaded"]) + 1

	# 3. Mauszeiger der aktiven UI-Schablone
	var active_st := UiStyleDocument.get_active_style(bundle)
	var cursors: Dictionary = active_st.get("cursors", {})
	for ckey in cursors.keys():
		var cp := str(cursors[ckey]).strip_edges()
		if not cp.is_empty() and load_texture_from_bundle(bundle, cp) != null:
			stats["cursor_textures_preloaded"] = int(stats["cursor_textures_preloaded"]) + 1

	var cache: Dictionary = bundle.get("_ram_texture_cache", {})
	stats["total_textures_in_ram"] = cache.size()
	return stats


static func _read_pack_json_or_default(pkg: GamePackage, rel_path: String, fallback: Dictionary) -> Dictionary:
	var res := pkg.read_json(rel_path)
	if res["ok"] and typeof(res["data"]) == TYPE_DICTIONARY:
		return res["data"]
	return fallback


static func _normalize_rel(p: String) -> String:
	return p.strip_edges().replace("\\", "/").trim_prefix("/")
