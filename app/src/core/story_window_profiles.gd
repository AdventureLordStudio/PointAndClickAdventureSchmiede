class_name StoryWindowProfiles
extends RefCounted

## Gemeinsame manuelle Fenster-Profile (*X3, v2.1.3) für Prolog-, Epilog- & Zwischensequenzen-Editor:
## - "standard": Festes Standard-Fenster wie in v2.1.1 (zentriert, 1240×780 sicher eingepasst)
## - "profile_1", "profile_2", "profile_3": Bis zu 3 manuell fixierbare Benutzer-Profile
##   (Position X/Y + Größe B×H), dauerhaft gespeichert & gemeinsam für Prolog, Epilog und Zwischensequenzen!

const PROFILE_IDS := ["standard", "profile_1", "profile_2", "profile_3"]
const USER_PROFILE_IDS := ["profile_1", "profile_2", "profile_3"]
const FILE_NAME := "story_window_profiles.json"
const MIN_WIN_SIZE := Vector2i(760, 520)


static func get_default_store_path() -> String:
	return AppConstants.get_portable_config_dir().path_join(FILE_NAME)


static func create_default_store() -> Dictionary:
	return {
		"version": 1,
		"active_profile_id": "standard",
		"profiles": {
			"profile_1": {"saved": false, "x": 0, "y": 0, "w": 1240, "h": 780},
			"profile_2": {"saved": false, "x": 0, "y": 0, "w": 1240, "h": 780},
			"profile_3": {"saved": false, "x": 0, "y": 0, "w": 1240, "h": 780},
		},
	}


static func load_store(store_path: String = "") -> Dictionary:
	var path := store_path if not store_path.is_empty() else get_default_store_path()
	var data := create_default_store()
	if not FileAccess.file_exists(path):
		return data
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return data
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return data
	var d: Dictionary = parsed
	var act := str(d.get("active_profile_id", "standard"))
	if act in PROFILE_IDS:
		data["active_profile_id"] = act
	var raw_profs: Variant = d.get("profiles", {})
	if typeof(raw_profs) == TYPE_DICTIONARY:
		for pid in USER_PROFILE_IDS:
			var entry: Variant = (raw_profs as Dictionary).get(pid, {})
			if typeof(entry) == TYPE_DICTIONARY:
				var ed: Dictionary = entry
				data["profiles"][pid] = {
					"saved": bool(ed.get("saved", false)),
					"x": int(ed.get("x", 0)),
					"y": int(ed.get("y", 0)),
					"w": maxi(MIN_WIN_SIZE.x, int(ed.get("w", 1240))),
					"h": maxi(MIN_WIN_SIZE.y, int(ed.get("h", 780))),
				}
	return data


static func write_store(data: Dictionary, store_path: String = "") -> bool:
	var path := store_path if not store_path.is_empty() else get_default_store_path()
	var dir := path.get_base_dir()
	if not dir.is_empty():
		DirAccess.make_dir_recursive_absolute(dir)
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true


static func get_active_profile_id(store_path: String = "") -> String:
	var data := load_store(store_path)
	return str(data.get("active_profile_id", "standard"))


static func set_active_profile_id(profile_id: String, store_path: String = "") -> bool:
	var clean := profile_id if profile_id in PROFILE_IDS else "standard"
	var data := load_store(store_path)
	data["active_profile_id"] = clean
	return write_store(data, store_path)


static func save_profile_rect(profile_id: String, rect: Rect2i, store_path: String = "") -> Dictionary:
	var pid := profile_id if profile_id in USER_PROFILE_IDS else "profile_1"
	var data := load_store(store_path)
	var clean_w := maxi(MIN_WIN_SIZE.x, rect.size.x)
	var clean_h := maxi(MIN_WIN_SIZE.y, rect.size.y)
	data["profiles"][pid] = {
		"saved": true,
		"x": rect.position.x,
		"y": rect.position.y,
		"w": clean_w,
		"h": clean_h,
	}
	data["active_profile_id"] = pid
	var ok := write_store(data, store_path)
	return {
		"ok": ok,
		"profile_id": pid,
		"rect": Rect2i(rect.position.x, rect.position.y, clean_w, clean_h),
	}


static func get_profile_rect(profile_id: String, store_path: String = "") -> Dictionary:
	if not (profile_id in USER_PROFILE_IDS):
		return {"saved": false, "rect": Rect2i()}
	var data := load_store(store_path)
	var p: Dictionary = data["profiles"].get(profile_id, {})
	if not bool(p.get("saved", false)):
		return {"saved": false, "rect": Rect2i()}
	return {
		"saved": true,
		"rect": Rect2i(int(p.get("x", 0)), int(p.get("y", 0)), maxi(MIN_WIN_SIZE.x, int(p.get("w", 1240))), maxi(MIN_WIN_SIZE.y, int(p.get("h", 780)))),
	}


static func get_profile_display_label(profile_id: String, store_path: String = "") -> String:
	if profile_id == "standard":
		return "Standard (v2.1.1)"
	var num := profile_id.replace("profile_", "")
	var info := get_profile_rect(profile_id, store_path)
	if bool(info.get("saved", false)):
		var r: Rect2i = info["rect"]
		return "Profil %s (%d×%d)" % [num, r.size.x, r.size.y]
	return "Profil %s (leer)" % num


static func clamp_rect_to_usable_screen(rect: Rect2i, screen_rect: Rect2i) -> Rect2i:
	## Stellt sicher, dass ein gespeichertes Fenster-Profil auch bei anderer Bildschirmauflösung
	## niemals abgeschnitten oder außerhalb des sichtbaren Bildschirms landet!
	if screen_rect.size.x <= 0 or screen_rect.size.y <= 0:
		return Rect2i(rect.position, Vector2i(maxi(MIN_WIN_SIZE.x, rect.size.x), maxi(MIN_WIN_SIZE.y, rect.size.y)))
	var max_w := maxi(MIN_WIN_SIZE.x, screen_rect.size.x - 16)
	var max_h := maxi(MIN_WIN_SIZE.y, screen_rect.size.y - 36)
	var w := clampi(rect.size.x, MIN_WIN_SIZE.x, max_w)
	var h := clampi(rect.size.y, MIN_WIN_SIZE.y, max_h)
	var min_x := screen_rect.position.x
	var min_y := screen_rect.position.y + 24
	var max_x := maxi(min_x, screen_rect.end.x - w)
	var max_y := maxi(min_y, screen_rect.end.y - h)
	var x := clampi(rect.position.x, min_x, max_x)
	var y := clampi(rect.position.y, min_y, max_y)
	return Rect2i(x, y, w, h)
