class_name AudioCatalogSchema
extends RefCounted

const DEFAULT_VOICE_PROFILES_PATH := "res://data/voice_profiles/default_profiles.json"
const DEFAULT_AUDIO_CATEGORIES_PATH := "res://data/audio_categories.json"


static func create_default_project_audio_library() -> Dictionary:
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"entries": [],
	}


static func create_default_project_voice_profiles() -> Dictionary:
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"custom_profiles": [],
	}


static func load_default_voice_profiles() -> Array[Dictionary]:
	return _load_array_from_json(DEFAULT_VOICE_PROFILES_PATH, "profiles")


static func load_default_audio_categories() -> Array[Dictionary]:
	return _load_array_from_json(DEFAULT_AUDIO_CATEGORIES_PATH, "categories")


static func load_merged_voice_profiles(project_dir: String = "") -> Array[Dictionary]:
	## Lädt alle Standard-Stimmenprofile + zusätzliche benutzerdefinierte Profile
	## aus dem Projektordner, ohne dass das Programm neu kompiliert werden muss.
	var by_id: Dictionary = {}
	var ordered: Array[Dictionary] = []

	for profile in load_default_voice_profiles():
		var pid := str(profile.get("id", ""))
		if not pid.is_empty():
			by_id[pid] = profile
			ordered.append(profile)

	if not project_dir.is_empty():
		var custom_path := project_dir.path_join("audio/voice_profiles.json")
		if FileAccess.file_exists(custom_path):
			for custom in _load_array_from_json(custom_path, "custom_profiles"):
				var cid := str(custom.get("id", ""))
				if cid.is_empty():
					continue
				if by_id.has(cid):
					for i in range(ordered.size()):
						if str(ordered[i].get("id", "")) == cid:
							ordered[i] = custom
							break
				else:
					by_id[cid] = custom
					ordered.append(custom)
	return ordered


static func _load_array_from_json(path: String, key: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		return result
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return result
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return result
	var raw_list = parsed.get(key, [])
	if typeof(raw_list) != TYPE_ARRAY:
		return result
	for item in raw_list:
		if typeof(item) == TYPE_DICTIONARY:
			result.append(item)
	return result
