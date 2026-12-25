class_name FontManager
extends RefCounted

## Zentrale Schriften-Verwaltung (Update 1.4):
## - 42 fest eingebundene, 100 % lizenzfreie Schriften (SIL OFL 1.1 / Apache 2.0)
##   für Editor, Player-Oberfläche und alle Adventure-Genres
## - Nachladbare eigene .ttf/.otf-Schriften im portablen Ordner `./fonts/`
##   sowie projektspezifische Schriften in `<Projektordner>/assets/fonts/`
## - Unterstützt direktes Laden aus gepackten `game_data.pncpack`-Archiven!

const CATALOG_RES_PATH := "res://data/fonts_catalog.json"
const DEFAULT_EDITOR_FONT_ID := "noto_sans"
const DEFAULT_TITLE_FONT_ID := "cinzel"
const DEFAULT_DIALOG_FONT_ID := "patrick_hand"
const DEFAULT_PLAYER_UI_FONT_ID := "noto_sans"

static var _catalog_cache: Dictionary = {}
static var _font_cache: Dictionary = {}


static func load_catalog() -> Dictionary:
	if not _catalog_cache.is_empty():
		return _catalog_cache
	if not FileAccess.file_exists(CATALOG_RES_PATH):
		return {"schema_version": 1, "categories": [], "fonts": []}
	var f := FileAccess.open(CATALOG_RES_PATH, FileAccess.READ)
	if f == null:
		return {"schema_version": 1, "categories": [], "fonts": []}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY:
		_catalog_cache = parsed
		return _catalog_cache
	return {"schema_version": 1, "categories": [], "fonts": []}


static func get_categories() -> Array:
	return load_catalog().get("categories", [])


static func get_all_fonts(bundle: Dictionary = {}, role_filter: String = "") -> Array[Dictionary]:
	## Liefert alle verfügbaren Schriften:
	## 1. Alle 42 eingebundenen lizenzfreien Schriften
	## 2. Zusätzliche .ttf/.otf aus dem portablen Ordner `./fonts/`
	## 3. Projekt-eigene Schriften aus `<Projektordner>/assets/fonts/` (oder `.pncpack`)
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}

	for entry in load_catalog().get("fonts", []):
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		if not role_filter.is_empty():
			var roles: Array = entry.get("roles", [])
			if not roles.is_empty() and not roles.has(role_filter):
				continue
		var fid := str(entry.get("id", ""))
		if not fid.is_empty() and not seen.has(fid):
			seen[fid] = true
			out.append(entry)

	# Portable eigene Schriften im Ordner ./fonts/ neben der .exe
	var portable_fonts_dir := AppConstants.get_portable_fonts_dir()
	if not portable_fonts_dir.is_empty() and DirAccess.dir_exists_absolute(portable_fonts_dir):
		_scan_external_font_dir(portable_fonts_dir, "custom_portable", "Eigene Schrift (fonts/)", out, seen)

	# Projekt-eigene Schriften (assets/fonts/)
	if not bundle.is_empty():
		var proj_dir := str(bundle.get("project_dir", "")).strip_edges()
		if not proj_dir.is_empty():
			var pfonts := proj_dir.path_join("assets/fonts")
			if DirAccess.dir_exists_absolute(pfonts):
				_scan_external_font_dir(pfonts, "custom_project", "Projekt-Schrift", out, seen, "assets/fonts")

	return out


static func find_font_entry(font_id: String, bundle: Dictionary = {}) -> Dictionary:
	var clean := font_id.strip_edges()
	if clean.is_empty():
		return {}
	for e in get_all_fonts(bundle):
		if str(e.get("id", "")) == clean:
			return e
	return {}


static func load_font(font_id: String, bundle: Dictionary = {}) -> Font:
	## Lädt eine Schriftart zuverlässig aus:
	## - eingebundener res://assets/fonts/<id>.ttf
	## - gepackter game_data.pncpack (assets/fonts/...)
	## - lokalem Pfad (./fonts/ oder <Projekt>/assets/fonts/)
	var clean := font_id.strip_edges()
	if clean.is_empty() or clean == "system_default":
		return null

	var cache_key := clean
	if clean.begins_with("project_font:") and not bundle.is_empty():
		cache_key = str(bundle.get("project_dir", "")) + "::" + clean
	if _font_cache.has(cache_key):
		return _font_cache[cache_key]

	var font: Font = null

	# 1. Aus Projekt-relativem Pfad (z. B. "assets/fonts/meine.ttf") oder .pncpack
	if clean.begins_with("assets/fonts/") or clean.begins_with("project_font:"):
		var rel := clean.trim_prefix("project_font:")
		if not rel.begins_with("assets/fonts/"):
			rel = "assets/fonts/" + rel
		font = _load_font_from_bundle_or_disk(bundle, rel)
	else:
		# 2. Aus Katalog oder ./fonts/
		var entry := find_font_entry(clean, bundle)
		if not entry.is_empty():
			var rpath := str(entry.get("res_path", ""))
			if not rpath.is_empty() and ResourceLoader.exists(rpath):
				var res := ResourceLoader.load(rpath)
				if res is Font:
					font = res
			if font == null and not rpath.is_empty() and FileAccess.file_exists(rpath):
				font = _load_font_file_from_disk(rpath)
			if font == null and entry.has("abs_path"):
				font = _load_font_file_from_disk(str(entry["abs_path"]))
			if font == null and entry.has("rel_path"):
				font = _load_font_from_bundle_or_disk(bundle, str(entry["rel_path"]))

	if font != null:
		_font_cache[cache_key] = font
	return font


static func import_project_font(bundle: Dictionary, source_path: String) -> Dictionary:
	var project_dir := str(bundle.get("project_dir", "")).strip_edges()
	if project_dir.is_empty():
		return {"ok": false, "error": "Kein Projekt geöffnet."}
	var ext := source_path.get_extension().to_lower()
	if ext != "ttf" and ext != "otf":
		return {"ok": false, "error": "Bitte wähle eine TrueType- (.ttf) oder OpenType-Schrift (.otf) aus."}
	if not FileAccess.file_exists(source_path):
		return {"ok": false, "error": "Schriftdatei nicht gefunden: %s" % source_path}

	var dest_dir := project_dir.path_join("assets/fonts")
	DirAccess.make_dir_recursive_absolute(dest_dir)
	var clean_name := IdGenerator.slugify(source_path.get_file().get_basename())
	var dest_filename := "%s.%s" % [clean_name, ext]
	var dest_abs := dest_dir.path_join(dest_filename)
	if DirAccess.copy_absolute(source_path, dest_abs) != OK:
		return {"ok": false, "error": "Schriftdatei konnte nicht ins Projekt kopiert werden."}

	var rel_path := "assets/fonts/" + dest_filename
	var test_font := _load_font_file_from_disk(dest_abs)
	if test_font == null:
		return {"ok": false, "error": "Schriftdatei konnte von Godot 4.8 nicht geladen werden."}

	var font_id := "project_font:" + dest_filename
	_font_cache[project_dir + "::" + font_id] = test_font
	return {
		"ok": true,
		"font_id": font_id,
		"rel_path": rel_path,
		"name": source_path.get_file().get_basename(),
		"error": "",
	}


static func get_category_label(cat_id: String) -> String:
	for c in get_categories():
		if str(c.get("id", "")) == cat_id:
			return str(c.get("label", cat_id))
	if cat_id == "custom_portable":
		return "Eigene Schriften (./fonts/)"
	if cat_id == "custom_project":
		return "Projekt-Schriften (assets/fonts/)"
	return cat_id


static func _load_font_from_bundle_or_disk(bundle: Dictionary, rel_path: String) -> Font:
	var pkg: Variant = bundle.get("package_reader", null)
	if pkg != null and pkg is GamePackage and (pkg as GamePackage).is_open():
		var bytes := (pkg as GamePackage).read_bytes(rel_path)
		if not bytes.is_empty():
			var ff := FontFile.new()
			ff.data = bytes
			return ff
	var proj_dir := str(bundle.get("project_dir", "")).strip_edges()
	if not proj_dir.is_empty():
		var abs_path := proj_dir.path_join(rel_path)
		if FileAccess.file_exists(abs_path):
			return _load_font_file_from_disk(abs_path)
	return null


static func _load_font_file_from_disk(abs_path: String) -> Font:
	if not FileAccess.file_exists(abs_path):
		return null
	var bytes := FileAccess.get_file_as_bytes(abs_path)
	if bytes.is_empty():
		return null
	var ff := FontFile.new()
	ff.data = bytes
	return ff


static func _scan_external_font_dir(
	abs_dir: String,
	cat_id: String,
	prefix_label: String,
	out: Array[Dictionary],
	seen: Dictionary,
	rel_dir: String = ""
) -> void:
	var dir := DirAccess.open(abs_dir)
	if dir == null:
		return
	dir.list_dir_begin()
	var fn := dir.get_next()
	while not fn.is_empty():
		if not dir.current_is_dir():
			var ext := fn.get_extension().to_lower()
			if ext == "ttf" or ext == "otf":
				var fid := ("project_font:" + fn) if not rel_dir.is_empty() else ("portable_font:" + fn)
				if not seen.has(fid):
					seen[fid] = true
					var entry := {
						"id": fid,
						"name": "%s (%s)" % [fn.get_basename(), prefix_label],
						"category": cat_id,
						"roles": ["editor", "player_ui", "title", "dialog"],
						"license": "Eigene Schrift",
						"abs_path": abs_dir.path_join(fn),
					}
					if not rel_dir.is_empty():
						entry["rel_path"] = rel_dir.path_join(fn)
					out.append(entry)
		fn = dir.get_next()
	dir.list_dir_end()
