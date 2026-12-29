class_name ObjectNpcDocument
extends RefCounted

## Neuer, kinderleichter Typ „ObjektNPC“ (v2.0.6) für Tiere & bewegliche Objekte
## (z. B. fliegende Krähen, flatternde Vögel am Geländer, weglaufende Hasen).
## Funktioniert sowohl in normalen Kulissen (inkl. Zustände A–H) als auch in
## Prolog, Epilog und Zwischensequenzen – komplett frei im Raum und in der Luft (ohne Walkmap!).

const BEHAVIORS := [
	{"id": "animate_in_place", "label": "Auf der Stelle animieren (z. B. flatternder Vogel)"},
	{"id": "move_to_target", "label": "Von Startpunkt zu Zielpunkt bewegen / fliegen / weglaufen"},
]

const AFTER_REACH_MODES := [
	{"id": "hide", "label": "Danach ausblenden"},
	{"id": "stay", "label": "Am Ziel stehen bleiben"},
]

const ROOM_TRIGGERS := [
	{"id": "on_enter", "label": "Sofort beim Betreten der Kulisse"},
	{"id": "on_player_near", "label": "Wenn Spieler zu nahe kommt"},
	{"id": "on_click", "label": "Bei Klick / Aktion"},
	{"id": "on_use_item", "label": "Wenn bestimmter Gegenstand benutzt wird"},
]


static func create_object_npc(
	npc_name: String = "Fliegender Vogel",
	start_pos: Vector2 = Vector2(360.0, 220.0),
	active_state: String = "A"
) -> Dictionary:
	var clean_name := npc_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "ObjektNPC"
	var sk := RoomDocument.normalize_state_key(active_state)
	var sx := clampf(roundf(start_pos.x), 0.0, 1024.0)
	var sy := clampf(roundf(start_pos.y), 0.0, 768.0)
	var tx := clampf(roundf(sx + 240.0), 16.0, 1008.0)
	var ty := clampf(roundf(sy - 80.0), 16.0, 752.0)
	return {
		"id": IdGenerator.generate("objnpc", clean_name),
		"name": clean_name,
		"frames": [], # 1 oder mehrere BMP/PNG-Bilder (GIF beim Import automatisch als PNG-Frames!)
		"frame_interval_sec": 0.25, # Bilder wechseln alle X Sekunden
		"behavior": "animate_in_place", # "animate_in_place" | "move_to_target"
		"start_pos": [sx, sy],
		"target_pos": [tx, ty],
		"move_speed": 180.0, # Pixel pro Sekunde (frei im Raum & in der Luft!)
		"after_reach": "hide", # "hide" | "stay"
		"trigger": "on_enter", # "on_enter" | "on_player_near" | "on_click" | "on_use_item"
		"trigger_radius": 130.0,
		"required_item_id": "",
		"set_flag_name": "",
		"set_flag_value": true,
		"scale": 1.0,
		"layer_level": 4,
		"active_in_states": [sk],
		"state_transforms": {
			sk: {"position": [sx, sy], "target_pos": [tx, ty]},
		},
	}


static func ensure_defaults(entry: Dictionary) -> Dictionary:
	if not entry.has("id") or str(entry["id"]).is_empty():
		entry["id"] = IdGenerator.generate("objnpc", "objektnpc")
	if not entry.has("name") or str(entry["name"]).strip_edges().is_empty():
		entry["name"] = "ObjektNPC"
	if not entry.has("frames") or typeof(entry["frames"]) != TYPE_ARRAY:
		entry["frames"] = []
	if not entry.has("frame_interval_sec"):
		entry["frame_interval_sec"] = 0.25
	entry["frame_interval_sec"] = maxf(0.03, float(entry.get("frame_interval_sec", 0.25)))
	if not entry.has("behavior") or not (str(entry["behavior"]) in ["animate_in_place", "move_to_target"]):
		entry["behavior"] = "animate_in_place"
	if not entry.has("start_pos") or typeof(entry["start_pos"]) != TYPE_ARRAY or (entry["start_pos"] as Array).size() < 2:
		entry["start_pos"] = [360.0, 220.0]
	if not entry.has("target_pos") or typeof(entry["target_pos"]) != TYPE_ARRAY or (entry["target_pos"] as Array).size() < 2:
		entry["target_pos"] = [620.0, 140.0]
	if not entry.has("move_speed"):
		entry["move_speed"] = 180.0
	if not entry.has("after_reach") or not (str(entry["after_reach"]) in ["hide", "stay"]):
		entry["after_reach"] = "hide"
	if not entry.has("trigger") or not (str(entry["trigger"]) in ["on_enter", "on_player_near", "on_click", "on_use_item"]):
		entry["trigger"] = "on_enter"
	if not entry.has("trigger_radius"):
		entry["trigger_radius"] = 130.0
	if not entry.has("required_item_id"):
		entry["required_item_id"] = ""
	if not entry.has("set_flag_name"):
		entry["set_flag_name"] = ""
	if not entry.has("set_flag_value"):
		entry["set_flag_value"] = true
	if not entry.has("scale"):
		entry["scale"] = 1.0
	if not entry.has("layer_level"):
		entry["layer_level"] = 4
	if not entry.has("active_in_states") or typeof(entry["active_in_states"]) != TYPE_ARRAY:
		entry["active_in_states"] = ["A"]
	if not entry.has("state_transforms") or typeof(entry["state_transforms"]) != TYPE_DICTIONARY:
		entry["state_transforms"] = {}
	return entry


static func import_media_as_frames(file_path: String, project_dir: String) -> Dictionary:
	## Lädt BMP/PNG oder zerlegt GIF automatisch in transparente PNG-Einzelbilder unter <projekt>/assets/objects/!
	if not FileAccess.file_exists(file_path):
		return {"ok": false, "paths": [], "error": "Datei nicht gefunden: %s" % file_path}
	var ext := file_path.get_extension().to_lower()
	var out_paths: Array[String] = []
	if ext == "gif":
		var decoded := GifAndBmpCodec.load_gif_all_frames(file_path)
		if not bool(decoded.get("ok", false)):
			return {"ok": false, "paths": [], "error": str(decoded.get("error", "GIF konnte nicht geladen werden."))}
		var frames: Array = decoded.get("frames", [])
		var stem := IdGenerator.slugify(file_path.get_file().get_basename())
		var dst_dir := project_dir.path_join("assets/objects") if not project_dir.is_empty() else file_path.get_base_dir()
		DirAccess.make_dir_recursive_absolute(dst_dir)
		for i in range(frames.size()):
			var img: Image = frames[i]
			var fname := "%s_f%02d.png" % [stem, i + 1] if frames.size() > 1 else "%s.png" % stem
			var abs_out := dst_dir.path_join(fname)
			if img.save_png(abs_out) == OK:
				out_paths.append("assets/objects".path_join(fname) if not project_dir.is_empty() else abs_out)
		return {"ok": not out_paths.is_empty(), "paths": out_paths, "error": ""}

	if not project_dir.is_empty():
		var imp := ImageAssetLoader.import_into_project(file_path, project_dir, "assets/objects")
		if bool(imp.get("ok", false)):
			out_paths.append(str(imp["relative_path"]))
			return {"ok": true, "paths": out_paths, "error": ""}
		return {"ok": false, "paths": [], "error": str(imp.get("error", "Bild-Import fehlgeschlagen."))}
	out_paths.append(file_path)
	return {"ok": true, "paths": out_paths, "error": ""}


static func create_runtime_state(entry: Dictionary, state_key: String = "A", auto_trigger: bool = false) -> Dictionary:
	ensure_defaults(entry)
	var sp: Array = entry.get("start_pos", [360.0, 220.0])
	var tp: Array = entry.get("target_pos", [620.0, 140.0])
	var st_map: Dictionary = entry.get("state_transforms", {})
	var sk := RoomDocument.normalize_state_key(state_key)
	if st_map.has(sk) and typeof(st_map[sk]) == TYPE_DICTIONARY:
		var td: Dictionary = st_map[sk]
		if td.has("position") and typeof(td["position"]) == TYPE_ARRAY and (td["position"] as Array).size() >= 2:
			sp = td["position"]
		if td.has("target_pos") and typeof(td["target_pos"]) == TYPE_ARRAY and (td["target_pos"] as Array).size() >= 2:
			tp = td["target_pos"]

	var start_v := Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(360.0, 220.0)
	var target_v := Vector2(float(tp[0]), float(tp[1])) if tp.size() >= 2 else Vector2(620.0, 140.0)
	var trig := str(entry.get("trigger", "on_enter"))
	var starts_now := auto_trigger or (trig == "on_enter")
	return {
		"id": str(entry["id"]),
		"name": str(entry["name"]),
		"frames": (entry["frames"] as Array).duplicate(),
		"frame_interval_sec": maxf(0.03, float(entry.get("frame_interval_sec", 0.25))),
		"frame_index": 0,
		"frame_elapsed": 0.0,
		"behavior": str(entry.get("behavior", "animate_in_place")),
		"pos": start_v,
		"start_pos": start_v,
		"target_pos": target_v,
		"move_speed": maxf(10.0, float(entry.get("move_speed", 180.0))),
		"after_reach": str(entry.get("after_reach", "hide")),
		"trigger": trig,
		"trigger_radius": maxf(20.0, float(entry.get("trigger_radius", 130.0))),
		"required_item_id": str(entry.get("required_item_id", "")),
		"set_flag_name": str(entry.get("set_flag_name", "")).strip_edges(),
		"set_flag_value": entry.get("set_flag_value", true),
		"scale": clampf(float(entry.get("scale", 1.0)), 0.1, 5.0),
		"layer_level": int(entry.get("layer_level", 4)),
		"triggered": starts_now,
		"moving": starts_now and str(entry.get("behavior", "animate_in_place")) == "move_to_target",
		"finished": false,
		"visible": true,
		"flag_fired": false,
	}


static func trigger_runtime_state(rt: Dictionary) -> bool:
	if bool(rt.get("finished", false)):
		return false
	rt["triggered"] = true
	if str(rt.get("behavior", "animate_in_place")) == "move_to_target":
		rt["moving"] = true
	return true


static func tick_runtime_state(rt: Dictionary, delta: float, player_pos: Vector2 = Vector2(-9999.0, -9999.0), flags_dict: Dictionary = {}) -> void:
	if not bool(rt.get("visible", true)) or delta <= 0.0:
		return

	# Auslöser „Wenn Spieler zu nahe kommt“
	if not bool(rt.get("triggered", false)) and str(rt.get("trigger", "")) == "on_player_near":
		var pos_v: Vector2 = rt.get("pos", Vector2.ZERO)
		if player_pos.x > -9000.0 and pos_v.distance_to(player_pos) <= float(rt.get("trigger_radius", 130.0)):
			trigger_runtime_state(rt)

	# Einzelbild-Animation (Flügelschlag, Hoppeln …)
	var frames: Array = rt.get("frames", [])
	if frames.size() >= 2:
		var interval := maxf(0.03, float(rt.get("frame_interval_sec", 0.25)))
		var el := float(rt.get("frame_elapsed", 0.0)) + delta
		while el >= interval:
			el -= interval
			rt["frame_index"] = (int(rt.get("frame_index", 0)) + 1) % frames.size()
		rt["frame_elapsed"] = el

	# Flag bei „auf der Stelle animieren“ sofort nach Auslösen setzen
	if bool(rt.get("triggered", false)) and str(rt.get("behavior", "")) == "animate_in_place":
		_maybe_fire_flag(rt, flags_dict)

	# Freie Bewegung von Start- zu Zielpunkt (auch in der Luft, ganz ohne Walkmap!)
	if bool(rt.get("moving", false)):
		var cur: Vector2 = rt.get("pos", Vector2.ZERO)
		var dst: Vector2 = rt.get("target_pos", cur)
		var spd := maxf(10.0, float(rt.get("move_speed", 180.0)))
		var diff := dst - cur
		var dist := diff.length()
		if dist <= spd * delta or dist <= 1.5:
			rt["pos"] = dst
			rt["moving"] = false
			rt["finished"] = true
			if str(rt.get("after_reach", "hide")) == "hide":
				rt["visible"] = false
			_maybe_fire_flag(rt, flags_dict)
		else:
			rt["pos"] = cur + diff.normalized() * spd * delta


static func _maybe_fire_flag(rt: Dictionary, flags_dict: Dictionary) -> void:
	if bool(rt.get("flag_fired", false)):
		return
	var fname := str(rt.get("set_flag_name", "")).strip_edges()
	if not fname.is_empty():
		flags_dict[fname] = rt.get("set_flag_value", true)
		rt["flag_fired"] = true


static func get_current_frame_path(rt: Dictionary) -> String:
	var frames: Array = rt.get("frames", [])
	if frames.is_empty():
		return ""
	var idx := clampi(int(rt.get("frame_index", 0)), 0, frames.size() - 1)
	return str(frames[idx])
