class_name GlobalExitTemplates
extends RefCounted

## Globale, projektübergreifende Ausgangs-Vorlagen (v2.0.6).
## Eigene Vorlagen werden in user://global_exit_templates.json gespeichert
## und stehen in allen bestehenden und neuen Projekten automatisch zur Verfügung.

const DEFAULT_STORE_PATH := "user://global_exit_templates.json"


static func load_custom_templates(store_path: String = DEFAULT_STORE_PATH) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not FileAccess.file_exists(store_path):
		return out
	var txt := FileAccess.get_file_as_string(store_path)
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return out
	var raw: Variant = (parsed as Dictionary).get("templates", [])
	if typeof(raw) != TYPE_ARRAY:
		return out
	for item in raw:
		if typeof(item) == TYPE_DICTIONARY:
			var d: Dictionary = item
			var tid := str(d.get("id", "")).strip_edges()
			var tname := str(d.get("name", "")).strip_edges()
			if not tid.is_empty() and not tname.is_empty():
				out.append({
					"id": tid,
					"name": tname,
					"hover_cursor": str(d.get("hover_cursor", "exit_door")),
					"default_text": str(d.get("default_text", tname)),
					"default_facing": str(d.get("default_facing", "front")),
					"icon": str(d.get("icon", "✦")),
					"is_custom": true,
				})
	return out


static func save_custom_templates(templates: Array[Dictionary], store_path: String = DEFAULT_STORE_PATH) -> bool:
	var dir := store_path.get_base_dir()
	if not dir.is_empty() and not dir.begins_with("user://"):
		DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(store_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"schema_version": 1, "templates": templates}, "\t"))
	f.flush()
	f.close()
	return true


static func get_all_templates(store_path: String = DEFAULT_STORE_PATH) -> Array[Dictionary]:
	var all: Array[Dictionary] = []
	for t in RoomDocument.EXIT_TEMPLATES:
		var c: Dictionary = t.duplicate(true)
		c["default_text"] = str(c.get("default_text", c.get("name", "")))
		c["is_custom"] = false
		all.append(c)
	for ct in load_custom_templates(store_path):
		all.append(ct)
	return all


static func add_custom_template(
	tpl_name: String,
	hover_cursor: String = "exit_door",
	default_text: String = "",
	default_facing: String = "front",
	store_path: String = DEFAULT_STORE_PATH
) -> Dictionary:
	var clean_name := tpl_name.strip_edges()
	if clean_name.is_empty():
		return {"ok": false, "error": "Bitte einen Namen für die Ausgangs-Vorlage eingeben."}
	var existing := load_custom_templates(store_path)
	var base_id := "custom_" + IdGenerator.slugify(clean_name)
	var uid := base_id
	var n := 2
	var used: Dictionary = {}
	for t in get_all_templates(store_path):
		used[str(t["id"])] = true
	while used.has(uid):
		uid = "%s_%d" % [base_id, n]
		n += 1
	var entry := {
		"id": uid,
		"name": clean_name,
		"hover_cursor": hover_cursor.strip_edges() if not hover_cursor.strip_edges().is_empty() else "exit_door",
		"default_text": default_text.strip_edges() if not default_text.strip_edges().is_empty() else clean_name,
		"default_facing": default_facing if default_facing in ["front", "back", "left", "right"] else "front",
		"icon": "✦",
		"is_custom": true,
	}
	existing.append(entry)
	var ok := save_custom_templates(existing, store_path)
	return {"ok": ok, "template": entry, "error": "" if ok else "Globale Ausgangs-Vorlage konnte nicht gespeichert werden."}


static func remove_custom_template(template_id: String, store_path: String = DEFAULT_STORE_PATH) -> bool:
	var existing := load_custom_templates(store_path)
	for i in range(existing.size()):
		if str(existing[i].get("id", "")) == template_id:
			existing.remove_at(i)
			return save_custom_templates(existing, store_path)
	return false


static func find_template(template_id: String, store_path: String = DEFAULT_STORE_PATH) -> Dictionary:
	for t in get_all_templates(store_path):
		if str(t.get("id", "")) == template_id:
			return t
	return RoomDocument.EXIT_TEMPLATES[0]
