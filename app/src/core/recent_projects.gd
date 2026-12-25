class_name RecentProjects
extends RefCounted

const DEFAULT_STORE_PATH := "user://recent_projects.json"
const MAX_ENTRIES := 10


static func load_entries(store_path: String = DEFAULT_STORE_PATH) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(store_path):
		return result
	var file := FileAccess.open(store_path, FileAccess.READ)
	if file == null:
		return result
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_ARRAY:
		return result
	for entry in parsed:
		if typeof(entry) == TYPE_DICTIONARY and entry.has("path"):
			result.append(entry)
	return result


static func add_project(project_dir: String, title: String, store_path: String = DEFAULT_STORE_PATH) -> void:
	var clean_dir := project_dir.strip_edges()
	if clean_dir.is_empty():
		return
	var entries := load_entries(store_path)
	var filtered: Array[Dictionary] = []
	for item in entries:
		if str(item.get("path", "")) != clean_dir:
			filtered.append(item)
	filtered.push_front({
		"path": clean_dir,
		"title": title.strip_edges() if not title.strip_edges().is_empty() else clean_dir.get_file(),
		"last_opened_utc": Time.get_datetime_string_from_system(true, true),
	})
	while filtered.size() > MAX_ENTRIES:
		filtered.pop_back()
	_save_entries(filtered, store_path)


static func remove_project(project_dir: String, store_path: String = DEFAULT_STORE_PATH) -> void:
	var entries := load_entries(store_path)
	var filtered: Array[Dictionary] = []
	for item in entries:
		if str(item.get("path", "")) != project_dir:
			filtered.append(item)
	_save_entries(filtered, store_path)


static func _save_entries(entries: Array[Dictionary], store_path: String) -> void:
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(entries, "\t", false))
	file.flush()
	file.close()
