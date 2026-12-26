extends Node

## Zentraler Autoload-Dienst (ProjectManager) für das aktuell geöffnete Adventure-Projekt.

signal project_loaded(bundle: Dictionary)
signal project_saved(project_dir: String)
signal project_closed()
signal project_dirty_changed(is_dirty: bool)
signal status_message(text: String, is_error: bool)

var current_bundle: Dictionary = {}
var is_project_open: bool = false
var is_dirty: bool = false
var recent_store_path: String = ""


func create_project(
	target_dir: String,
	title: String,
	author: String = "",
	resolution: Vector2i = Vector2i(1920, 1080),
	aspect_mode: String = "keep_with_bars",
	art_style: String = "cartoon",
	voice_enabled: bool = false,
	create_starter_sample: bool = false
) -> Dictionary:
	var res := ProjectRepository.create_new_project(
		target_dir, title, author, resolution, aspect_mode, art_style, voice_enabled, create_starter_sample
	)
	if not res["ok"]:
		status_message.emit(res["error"], true)
		return res
	current_bundle = res["bundle"]
	is_project_open = true
	_set_dirty(false)
	RecentProjects.add_project(current_bundle["project_dir"], current_bundle["config"]["title"], recent_store_path)
	project_loaded.emit(current_bundle)
	status_message.emit("Neues Projekt „%s“ erfolgreich erstellt." % current_bundle["config"]["title"], false)
	return res


func open_project(path_or_dir: String) -> Dictionary:
	var res := ProjectRepository.load_project(path_or_dir)
	if not res["ok"]:
		status_message.emit(res["error"], true)
		return res
	current_bundle = res["bundle"]
	is_project_open = true
	_set_dirty(false)
	RecentProjects.add_project(current_bundle["project_dir"], current_bundle["config"]["title"], recent_store_path)
	project_loaded.emit(current_bundle)
	status_message.emit("Projekt „%s“ geladen." % current_bundle["config"]["title"], false)
	return res


func save_current_project() -> Dictionary:
	if not is_project_open:
		var msg := "Es ist aktuell kein Projekt geöffnet."
		status_message.emit(msg, true)
		return {"ok": false, "error": msg}
	var res := ProjectRepository.save_project(current_bundle)
	if not res["ok"]:
		status_message.emit(res["error"], true)
		return res
	var bres := ProjectRepository.create_rotating_numbered_backup(current_bundle, 10)
	_set_dirty(false)
	RecentProjects.add_project(current_bundle["project_dir"], current_bundle["config"]["title"], recent_store_path)
	project_saved.emit(current_bundle["project_dir"])
	var bnote := " (Sicherung %s erstellt)" % str(bres.get("slot_name", "")) if bool(bres.get("ok", false)) else ""
	status_message.emit("Projekt erfolgreich gespeichert%s." % bnote, false)
	return res


func close_current_project() -> void:
	current_bundle = {}
	is_project_open = false
	_set_dirty(false)
	project_closed.emit()
	status_message.emit("Projekt geschlossen.", false)


func mark_dirty() -> void:
	if is_project_open and not is_dirty:
		_set_dirty(true)


func get_config() -> Dictionary:
	return current_bundle.get("config", {})


func get_project_dir() -> String:
	return str(current_bundle.get("project_dir", ""))


func get_project_stats() -> Dictionary:
	if not is_project_open:
		return {"chapters": 0, "rooms": 0, "characters": 0, "items": 0, "dialogs": 0, "puzzles": 0, "voice_profiles": 0}
	var chapters_arr: Array = current_bundle.get("chapters", {}).get("chapters", [])
	var rooms_dict: Dictionary = current_bundle.get("rooms", {})
	var chars_arr: Array = current_bundle.get("characters", {}).get("characters", [])
	var items_arr: Array = current_bundle.get("items", {}).get("items", [])
	var dialogs_arr: Array = current_bundle.get("dialogs", {}).get("dialogs", [])
	var puzzles_arr: Array = current_bundle.get("puzzles", {}).get("puzzles", [])
	var voices := AudioCatalogSchema.load_merged_voice_profiles(get_project_dir())
	return {
		"chapters": chapters_arr.size(),
		"rooms": rooms_dict.size(),
		"characters": chars_arr.size(),
		"items": items_arr.size(),
		"dialogs": dialogs_arr.size(),
		"puzzles": puzzles_arr.size(),
		"voice_profiles": voices.size(),
	}


func get_recent_projects() -> Array[Dictionary]:
	return RecentProjects.load_entries(recent_store_path)


func remove_recent_project(project_dir: String) -> void:
	RecentProjects.remove_project(project_dir, recent_store_path)


func _set_dirty(value: bool) -> void:
	is_dirty = value
	project_dirty_changed.emit(is_dirty)
