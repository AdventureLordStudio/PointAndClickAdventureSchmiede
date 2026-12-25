class_name RecentProjects
extends RefCounted

const MAX_ENTRIES := 10


static func get_default_store_path() -> String:
	return AppConstants.get_portable_config_dir().path_join("recent_projects.json")


static func load_entries(store_path: String = "") -> Array[Dictionary]:
	var target := store_path if not store_path.is_empty() else get_default_store_path()
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(target):
		return result
	var file := FileAccess.open(target, FileAccess.READ)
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


static func add_project(project_dir: String, title: String, store_path: String = "") -> void:
	var target := store_path if not store_path.is_empty() else get_default_store_path()
	var clean_dir := project_dir.strip_edges()
	if clean_dir.is_empty():
		return
	var entries := load_entries(target)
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
	_save_entries(filtered, target)


static func remove_project(project_dir: String, store_path: String = "") -> void:
	var target := store_path if not store_path.is_empty() else get_default_store_path()
	var entries := load_entries(target)
	var filtered: Array[Dictionary] = []
	for item in entries:
		if str(item.get("path", "")) != project_dir:
			filtered.append(item)
	_save_entries(filtered, target)


static func _save_entries(entries: Array[Dictionary], store_path: String) -> void:
	DirAccess.make_dir_recursive_absolute(store_path.get_base_dir())
	var file := FileAccess.open(store_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(entries, "\t", false))
	file.flush()
	file.close()
