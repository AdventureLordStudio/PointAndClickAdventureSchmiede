class_name ObjectNpcDocument
extends RefCounted

## Erweiterter Typ „ObjektNPC“ (v2.0.6–v2.0.8) für Tiere, Wetter & bewegliche Objekte
## (z. B. Vögel, Krähen, Hasen, Spinnen, Meteor mit/ohne Schweif, Wolken, Blitz-Animationen,
## fallende Schneeflocken).
## - Eigene Projekt-Bibliothek unter „Werkzeuge → ObjektNPCs & Animationen“
## - Kurven- & Wegpunkt-Profile (Gerade, Bogen, Steile Senkung, Viertelkreis, Schlangenlinie,
##   Zickzack, eigener ziehbarer Wegpunkt-Pfad & speicherbare Weg-Profile)
## - Zielverhalten: Am Ziel ausblenden, Danach ausblenden, Am Ziel sanft ausblenden,
##   Am Ziel stehen bleiben, Endlosschleife (von Start neu starten).

const CUSTOM_PATH_PROFILES_FILE := "user://global_path_profiles.json"

const CATEGORIES := [
	{"id": "tiere", "label": "Tiere (Vogel, Krähe, Hase, Spinne …)"},
	{"id": "wetter", "label": "Himmel & Wetter (Wolken, Blitz, Schnee, Regen)"},
	{"id": "effekte", "label": "Weltraum & Effekte (Meteor, Schweif, Funken)"},
	{"id": "sonstiges", "label": "Sonstiges bewegliches Objekt"},
]

const BEHAVIORS := [
	{"id": "animate_in_place", "label": "Auf der Stelle animieren (z. B. flatternder Vogel, Blitzwolke)"},
	{"id": "move_to_target", "label": "Von Startpunkt zu Zielpunkt bewegen / fliegen / fallen"},
]

const AFTER_REACH_MODES := [
	{"id": "hide_at_target", "label": "Am Ziel ausblenden"},
	{"id": "hide", "label": "Danach ausblenden"},
	{"id": "fade_out_at_target", "label": "Am Ziel sanft ausblenden"},
	{"id": "stay", "label": "Am Ziel stehen bleiben"},
	{"id": "loop_restart", "label": "Endlosschleife (am Start neu beginnen)"},
]

const ACTOR_AFTER_REACH_MODES := [
	{"id": "stay", "label": "Am Ziel stehen bleiben"},
	{"id": "hide_at_target", "label": "Am Ziel ausblenden"},
	{"id": "fade_out_at_target", "label": "Danach sanft ausblenden"},
]

const PATH_PROFILES := [
	{"id": "straight", "label": "Gerade Linie"},
	{"id": "arc_up", "label": "Bogen nach oben (Flugbogen)"},
	{"id": "arc_down", "label": "Bogen nach unten (Sturzflug)"},
	{"id": "steep_drop", "label": "Steile Senkung (erst flach, dann steil ab)"},
	{"id": "quarter_circle", "label": "Viertelkreis (sanfte Kurve)"},
	{"id": "wave", "label": "Schlangenlinie (Wellenflug / Schweben)"},
	{"id": "zigzag", "label": "Zickzack-Bahn (Blitz / Spinne)"},
	{"id": "custom", "label": "Freier Wegpunkt-Pfad (Punkte mit Maus ziehen)"},
]

const ROOM_TRIGGERS := [
	{"id": "on_enter", "label": "Sofort beim Betreten der Kulisse"},
	{"id": "on_player_near", "label": "Wenn Spieler zu nahe kommt"},
	{"id": "on_click", "label": "Bei Klick / Aktion"},
	{"id": "on_use_item", "label": "Wenn bestimmter Gegenstand benutzt wird"},
]


# ==============================================================================
# 1. PROJEKTWEITE OBJEKT-NPC-BIBLIOTHEK (Werkzeuge -> ObjektNPCs & Animationen)
# ==============================================================================
static func ensure_library_container(bundle: Dictionary) -> Dictionary:
	if not bundle.has("object_npcs") or typeof(bundle["object_npcs"]) != TYPE_DICTIONARY:
		bundle["object_npcs"] = {"schema_version": AppConstants.SCHEMA_VERSION, "object_npcs": []}
	if not bundle["object_npcs"].has("object_npcs") or typeof(bundle["object_npcs"]["object_npcs"]) != TYPE_ARRAY:
		bundle["object_npcs"]["object_npcs"] = []
	return bundle["object_npcs"]


static func get_library(bundle: Dictionary) -> Array:
	var cont := ensure_library_container(bundle)
	var list: Array = cont["object_npcs"]
	for e in list:
		if typeof(e) == TYPE_DICTIONARY:
			ensure_defaults(e)
	return list


static func find_library_entry(bundle: Dictionary, entry_id: String) -> Dictionary:
	for e in get_library(bundle):
		if typeof(e) == TYPE_DICTIONARY and str(e.get("id", "")) == entry_id:
			return e
	return {}


static func create_library_entry(
	bundle: Dictionary,
	npc_name: String = "Neuer ObjektNPC",
	category: String = "tiere"
) -> Dictionary:
	var list := get_library(bundle)
	var clean := npc_name.strip_edges()
	if clean.is_empty():
		clean = "ObjektNPC %d" % (list.size() + 1)
	var entry := create_object_npc(clean, Vector2(220.0, 220.0), "A")
	entry["category"] = category if not category.is_empty() else "tiere"
	entry["description"] = ""
	list.append(entry)
	return entry


static func duplicate_library_entry(bundle: Dictionary, entry_id: String) -> Dictionary:
	var src := find_library_entry(bundle, entry_id)
	if src.is_empty():
		return {}
	var copy: Dictionary = src.duplicate(true)
	copy["id"] = IdGenerator.generate("objnpc", str(src.get("name", "kopie")))
	copy["name"] = str(src.get("name", "ObjektNPC")) + " (Kopie)"
	get_library(bundle).append(copy)
	return copy


static func delete_library_entry(bundle: Dictionary, entry_id: String) -> bool:
	var list := get_library(bundle)
	for i in range(list.size()):
		if typeof(list[i]) == TYPE_DICTIONARY and str(list[i].get("id", "")) == entry_id:
			list.remove_at(i)
			return true
	return false


static func instantiate_from_library(
	tpl: Dictionary,
	start_pos: Vector2 = Vector2(360.0, 220.0),
	active_state: String = "A"
) -> Dictionary:
	ensure_defaults(tpl)
	var inst := create_object_npc(str(tpl.get("name", "ObjektNPC")), start_pos, active_state)
	inst["template_id"] = str(tpl.get("id", ""))
	inst["category"] = str(tpl.get("category", "tiere"))
	inst["frames"] = (tpl.get("frames", []) as Array).duplicate()
	inst["frame_interval_sec"] = float(tpl.get("frame_interval_sec", 0.25))
	inst["behavior"] = str(tpl.get("behavior", "animate_in_place"))
	inst["move_speed"] = float(tpl.get("move_speed", 180.0))
	inst["after_reach"] = str(tpl.get("after_reach", "hide_at_target"))
	inst["path_profile"] = str(tpl.get("path_profile", "straight"))
	inst["scale"] = float(tpl.get("scale", 1.0))
	inst["layer_level"] = int(tpl.get("layer_level", 4))
	var sp := Vector2(float(inst["start_pos"][0]), float(inst["start_pos"][1]))
	var tp := Vector2(float(inst["target_pos"][0]), float(inst["target_pos"][1]))
	inst["waypoints"] = generate_profile_waypoints(sp, tp, str(inst["path_profile"]))
	sync_start_target_to_state_a(inst)
	return inst


static func sync_start_target_to_state_a(entry: Dictionary) -> void:
	## Hält state_transforms["A"] synchron zu start_pos und target_pos, damit Story- und Raum-Laufzeit immer die aktuelle Position nutzen.
	if not entry.has("state_transforms") or typeof(entry["state_transforms"]) != TYPE_DICTIONARY:
		entry["state_transforms"] = {}
	var st_map: Dictionary = entry["state_transforms"]
	if not st_map.has("A") or typeof(st_map["A"]) != TYPE_DICTIONARY:
		st_map["A"] = {}
	var sp: Array = entry.get("start_pos", [360.0, 220.0])
	var tp: Array = entry.get("target_pos", [620.0, 140.0])
	st_map["A"]["position"] = [float(sp[0]), float(sp[1])] if sp.size() >= 2 else [360.0, 220.0]
	st_map["A"]["target_pos"] = [float(tp[0]), float(tp[1])] if tp.size() >= 2 else [620.0, 140.0]


static func sync_library_from_bundle(bundle: Dictionary) -> int:
	## Übernimmt im Projekt platzierte ObjektNPCs (Prolog, Epilog, Zwischensequenzen, Räume) automatisch in die Bibliothek (Werkzeuge -> ObjektNPC),
	## sofern sie dort noch nicht vorhanden sind – ideal für ältere Projekte & das Test-Adventure!
	var lib := get_library(bundle)
	var existing_ids: Dictionary = {}
	var existing_sigs: Dictionary = {}
	for e in lib:
		if typeof(e) == TYPE_DICTIONARY:
			existing_ids[str(e.get("id", ""))] = true
			var sig := "%s|%s" % [str(e.get("name", "")).strip_edges().to_lower(), "|".join(PackedStringArray(e.get("frames", [])))]
			existing_sigs[sig] = true

	var candidates: Array = []
	var ss: Variant = bundle.get("story_sequences", {})
	if typeof(ss) == TYPE_DICTIONARY:
		for bucket_key in ["prologs", "epilogs", "named_cutscenes"]:
			var bucket: Variant = (ss as Dictionary).get(bucket_key, {})
			if typeof(bucket) != TYPE_DICTIONARY:
				continue
			for seq_v in (bucket as Dictionary).values():
				if typeof(seq_v) != TYPE_DICTIONARY:
					continue
				for ms in (seq_v as Dictionary).get("main_steps", []):
					if typeof(ms) != TYPE_DICTIONARY:
						continue
					for o1 in (ms as Dictionary).get("object_npcs", []):
						if typeof(o1) == TYPE_DICTIONARY:
							candidates.append(o1)
					for sub in (ms as Dictionary).get("substeps", []):
						if typeof(sub) == TYPE_DICTIONARY:
							for o2 in (sub as Dictionary).get("object_npcs", []):
								if typeof(o2) == TYPE_DICTIONARY:
									candidates.append(o2)
	var rooms: Variant = bundle.get("rooms", {})
	if typeof(rooms) == TYPE_DICTIONARY:
		for rv in (rooms as Dictionary).values():
			if typeof(rv) == TYPE_DICTIONARY:
				for o3 in (rv as Dictionary).get("object_npcs", []):
					if typeof(o3) == TYPE_DICTIONARY:
						candidates.append(o3)

	var added := 0
	for cand in candidates:
		var o: Dictionary = cand
		ensure_defaults(o)
		var src_id := str(o.get("source_library_id", ""))
		if not src_id.is_empty() and existing_ids.has(src_id):
			continue
		var frames_arr: Array = o.get("frames", [])
		var name_str := str(o.get("name", "ObjektNPC")).strip_edges()
		if name_str.is_empty():
			name_str = "ObjektNPC"
		var sig := "%s|%s" % [name_str.to_lower(), "|".join(PackedStringArray(frames_arr))]
		if existing_sigs.has(sig):
			continue
		var tpl_id := "objlib_" + IdGenerator.slugify(name_str)
		if existing_ids.has(tpl_id):
			tpl_id = IdGenerator.generate("objlib", name_str)
		var tpl := {
			"id": tpl_id,
			"name": name_str,
			"category": str(o.get("category", "tiere")),
			"frames": frames_arr.duplicate(),
			"frame_interval_sec": maxf(0.03, float(o.get("frame_interval_sec", 0.25))),
			"behavior": str(o.get("behavior", "animate_in_place")),
			"move_speed": maxf(10.0, float(o.get("move_speed", 180.0))),
			"after_reach": str(o.get("after_reach", "hide_at_target")),
			"path_profile": str(o.get("path_profile", "straight")),
			"scale": clampf(float(o.get("scale", 1.0)), 0.1, 5.0),
			"layer_level": int(o.get("layer_level", 4)),
		}
		lib.append(tpl)
		o["source_library_id"] = tpl_id
		existing_ids[tpl_id] = true
		existing_sigs[sig] = true
		added += 1
	return added


# ==============================================================================
# 2. WEGPUNKT-PROFILE (EINGEBAUT + EIGENE SPEICHERBARE PROFILE)
# ==============================================================================
static func load_custom_path_profiles() -> Array:
	if not FileAccess.file_exists(CUSTOM_PATH_PROFILES_FILE):
		return []
	var f := FileAccess.open(CUSTOM_PATH_PROFILES_FILE, FileAccess.READ)
	if f == null:
		return []
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) == TYPE_DICTIONARY and typeof((parsed as Dictionary).get("profiles", [])) == TYPE_ARRAY:
		return (parsed as Dictionary)["profiles"]
	return []


static func _write_custom_path_profiles(profiles: Array) -> bool:
	var f := FileAccess.open(CUSTOM_PATH_PROFILES_FILE, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify({"version": 1, "profiles": profiles}, "\t"))
	f.close()
	return true


static func save_custom_path_profile(
	profile_name: String,
	start_v: Vector2,
	target_v: Vector2,
	waypoints: Array
) -> Dictionary:
	## Speichert einen eigenen gebogenen Wegpunkt-Pfad als wiederverwendbares Profil (relativ zu Start -> Ziel).
	var clean := profile_name.strip_edges()
	if clean.is_empty():
		clean = "Mein Weg-Profil"
	var delta := target_v - start_v
	var length := maxf(1.0, delta.length())
	var fwd := delta / length
	var perp := Vector2(-fwd.y, fwd.x)

	var rel_points: Array = []
	for wp in waypoints:
		if typeof(wp) == TYPE_ARRAY and (wp as Array).size() >= 2:
			var p := Vector2(float(wp[0]), float(wp[1]))
			var v := p - start_v
			var t := clampf(v.dot(fwd) / length, 0.02, 0.98)
			var perp_ratio := v.dot(perp) / length
			rel_points.append([snappedf(t, 0.001), snappedf(perp_ratio, 0.001)])

	if rel_points.is_empty():
		return {"ok": false, "error": "Bitte zuerst mindestens einen Wegpunkt auf der Linie anlegen."}

	var profiles := load_custom_path_profiles()
	var pid := "custom_" + IdGenerator.slugify(clean) + "_" + str(profiles.size() + 1)
	var rec := {
		"id": pid,
		"label": "★ " + clean,
		"name": clean,
		"rel_points": rel_points,
	}
	profiles.append(rec)
	if not _write_custom_path_profiles(profiles):
		return {"ok": false, "error": "Weg-Profil konnte nicht gespeichert werden."}
	return {"ok": true, "profile": rec}


static func delete_custom_path_profile(profile_id: String) -> bool:
	var profiles := load_custom_path_profiles()
	for i in range(profiles.size()):
		if typeof(profiles[i]) == TYPE_DICTIONARY and str(profiles[i].get("id", "")) == profile_id:
			profiles.remove_at(i)
			return _write_custom_path_profiles(profiles)
	return false


static func get_all_path_profiles() -> Array:
	var out: Array = []
	for p in PATH_PROFILES:
		out.append(p)
	for cp in load_custom_path_profiles():
		if typeof(cp) == TYPE_DICTIONARY:
			out.append(cp)
	return out


static func generate_profile_waypoints(start_v: Vector2, target_v: Vector2, profile_id: String) -> Array:
	## Erzeugt passende Zwischenpunkte ([x, y]) zwischen Start- und Zielpunkt für das gewählte Profil.
	var pid := profile_id.strip_edges()
	if pid.is_empty() or pid == "straight" or pid == "custom":
		return []
	var delta := target_v - start_v
	var dist := delta.length()
	if dist < 8.0:
		return []
	var fwd := delta / dist
	# Einheitliche "oben/unten"-Normalenrichtung, damit Bogen nach oben immer optisch nach oben (kleineres Y) wölbt!
	var perp := Vector2(-fwd.y, fwd.x)
	var up_perp := perp if perp.y < 0.0 else -perp
	var amp := clampf(dist * 0.24, 34.0, 170.0)
	var pts: Array = []

	match pid:
		"arc_up":
			for t: float in [0.25, 0.50, 0.75]:
				var h: float = sin(t * PI) * amp
				var p := start_v.lerp(target_v, t) + up_perp * h
				pts.append(_clamp_stage_pt(p))
		"arc_down":
			for t: float in [0.25, 0.50, 0.75]:
				var h: float = sin(t * PI) * amp
				var p := start_v.lerp(target_v, t) - up_perp * h
				pts.append(_clamp_stage_pt(p))
		"steep_drop":
			# Erst flach fliegen/gleiten, ab ~55 % steil absinken!
			var p1 := Vector2(lerpf(start_v.x, target_v.x, 0.35), lerpf(start_v.y, target_v.y, 0.08))
			var p2 := Vector2(lerpf(start_v.x, target_v.x, 0.62), lerpf(start_v.y, target_v.y, 0.22))
			var p3 := Vector2(lerpf(start_v.x, target_v.x, 0.80), lerpf(start_v.y, target_v.y, 0.78))
			pts = [_clamp_stage_pt(p1), _clamp_stage_pt(p2), _clamp_stage_pt(p3)]
		"quarter_circle":
			# Sanfter Viertelkreis (erst horizontal/steil, dann geschwungene Kurve zum Ziel)
			for t: float in [0.25, 0.50, 0.75]:
				var ang: float = t * (PI * 0.5)
				var px: float = lerpf(start_v.x, target_v.x, sin(ang))
				var py: float = lerpf(start_v.y, target_v.y, 1.0 - cos(ang))
				pts.append(_clamp_stage_pt(Vector2(px, py)))
		"wave":
			# Schlangenlinie mit 2 weichen Wellen
			var wave_amp := clampf(dist * 0.14, 24.0, 96.0)
			for i in range(1, 6):
				var t := float(i) / 6.0
				var offset := sin(t * TAU * 1.5) * wave_amp
				var p := start_v.lerp(target_v, t) + up_perp * offset
				pts.append(_clamp_stage_pt(p))
		"zigzag":
			var zz_amp := clampf(dist * 0.15, 26.0, 100.0)
			for i in range(1, 5):
				var t := float(i) / 5.0
				var sgn := 1.0 if (i % 2 == 1) else -1.0
				var p := start_v.lerp(target_v, t) + up_perp * (zz_amp * sgn)
				pts.append(_clamp_stage_pt(p))
		_:
			# Benutzerdefiniertes gespeichertes Weg-Profil nachschlagen
			for cp in load_custom_path_profiles():
				if typeof(cp) == TYPE_DICTIONARY and str(cp.get("id", "")) == pid:
					for rp in cp.get("rel_points", []):
						if typeof(rp) == TYPE_ARRAY and (rp as Array).size() >= 2:
							var rt := float(rp[0])
							var rperp := float(rp[1])
							var p := start_v + fwd * (rt * dist) + perp * (rperp * dist)
							pts.append(_clamp_stage_pt(p))
					break
	return pts


static func _clamp_stage_pt(v: Vector2) -> Array:
	return [roundf(clampf(v.x, 8.0, 1016.0)), roundf(clampf(v.y, 8.0, 760.0))]


static func build_full_path_points(
	start_v: Vector2,
	target_v: Vector2,
	path_profile: String = "straight",
	waypoints: Array = []
) -> Array[Vector2]:
	## Liefert alle Wegpunkte in exakter Laufreihenfolge: [Start, Zwischenpunkt 1, ..., Ziel].
	var out: Array[Vector2] = [start_v]
	var used_wps := waypoints
	if used_wps.is_empty() and path_profile != "straight" and path_profile != "custom":
		used_wps = generate_profile_waypoints(start_v, target_v, path_profile)
	for wp in used_wps:
		if typeof(wp) == TYPE_ARRAY and (wp as Array).size() >= 2:
			out.append(Vector2(float(wp[0]), float(wp[1])))
		elif wp is Vector2:
			out.append(wp)
	out.append(target_v)
	return out


static func insert_waypoint_on_path(entry: Dictionary, click_pos: Vector2) -> int:
	## Fügt einen neuen Zwischenpunkt an der nächstgelegenen Stelle der Linie ein und schaltet auf „custom“.
	ensure_defaults(entry)
	var sp: Array = entry["start_pos"]
	var tp: Array = entry["target_pos"]
	var start_v := Vector2(float(sp[0]), float(sp[1]))
	var target_v := Vector2(float(tp[0]), float(tp[1]))
	var wps: Array = entry["waypoints"]
	if wps.is_empty() and str(entry.get("path_profile", "straight")) != "straight":
		wps = generate_profile_waypoints(start_v, target_v, str(entry.get("path_profile", "straight")))
		entry["waypoints"] = wps
	var full := build_full_path_points(start_v, target_v, "custom", wps)
	var best_seg := 0
	var best_d := 1e9
	for i in range(full.size() - 1):
		var closest := Geometry2D.get_closest_point_to_segment(click_pos, full[i], full[i + 1])
		var d := click_pos.distance_to(closest)
		if d < best_d:
			best_d = d
			best_seg = i
	var clamped := _clamp_stage_pt(click_pos)
	wps.insert(best_seg, clamped)
	entry["waypoints"] = wps
	entry["path_profile"] = "custom"
	return best_seg


# ==============================================================================
# 3. OBJEKT-NPC INSTANZ-DATEN & LAUFZEIT-SIMULATION
# ==============================================================================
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
		"category": "tiere",
		"template_id": "",
		"frames": [], # 1 oder mehrere BMP/PNG-Bilder (GIF beim Import automatisch als PNG-Frames!)
		"frame_interval_sec": 0.25, # Bilder wechseln alle X Sekunden
		"behavior": "animate_in_place", # "animate_in_place" | "move_to_target"
		"start_pos": [sx, sy],
		"target_pos": [tx, ty],
		"path_profile": "straight",
		"waypoints": [], # Optionale Zwischenpunkte [[x,y], ...] zwischen Start & Ziel
		"move_speed": 180.0, # Pixel pro Sekunde (frei im Raum & in der Luft!)
		"after_reach": "hide_at_target", # "hide_at_target" | "hide" | "fade_out_at_target" | "stay" | "loop_restart"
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
	if not entry.has("category") or str(entry["category"]).is_empty():
		entry["category"] = "tiere"
	if not entry.has("template_id"):
		entry["template_id"] = ""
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
	if not entry.has("path_profile") or str(entry["path_profile"]).is_empty():
		entry["path_profile"] = "straight"
	if not entry.has("waypoints") or typeof(entry["waypoints"]) != TYPE_ARRAY:
		entry["waypoints"] = []
	if not entry.has("move_speed"):
		entry["move_speed"] = 180.0
	if not entry.has("after_reach") or not (str(entry["after_reach"]) in ["hide", "hide_at_target", "fade_out_at_target", "stay", "loop_restart"]):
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


static func create_runtime_state(entry: Dictionary, state_key: String = "A", auto_trigger: bool = false, use_state_transforms: bool = true) -> Dictionary:
	ensure_defaults(entry)
	var sp: Array = entry.get("start_pos", [360.0, 220.0])
	var tp: Array = entry.get("target_pos", [620.0, 140.0])
	if use_state_transforms:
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
	var profile := str(entry.get("path_profile", "straight"))
	var wps: Array = entry.get("waypoints", [])
	var path_pts := build_full_path_points(start_v, target_v, profile, wps)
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
		"path_profile": profile,
		"path_points": path_pts,
		"path_index": 1,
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
		"alpha": 1.0,
		"fading_out": false,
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

	# Einzelbild-Animation (Flügelschlag, Hoppeln, Blitz, Schneeflocke …)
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

	# Sanftes Ausblenden am Ziel (fade_out_at_target)
	if bool(rt.get("fading_out", false)):
		var a := maxf(0.0, float(rt.get("alpha", 1.0)) - delta / 0.40)
		rt["alpha"] = a
		if a <= 0.0:
			rt["fading_out"] = false
			rt["visible"] = false
			rt["finished"] = true
		return

	# Freie Bewegung über alle Wegpunkte (Gerade, Kurve, Schlangenlinie, Zickzack, eigener Pfad)
	if bool(rt.get("moving", false)):
		var pts: Array = rt.get("path_points", [])
		if pts.size() < 2:
			pts = [rt.get("start_pos", Vector2.ZERO), rt.get("target_pos", Vector2.ZERO)]
			rt["path_points"] = pts
		var pidx := clampi(int(rt.get("path_index", 1)), 1, pts.size() - 1)
		var rem_step := maxf(10.0, float(rt.get("move_speed", 180.0))) * delta
		var cur: Vector2 = rt.get("pos", Vector2.ZERO)
		while rem_step > 0.0 and pidx < pts.size():
			var dst: Vector2 = pts[pidx]
			var diff := dst - cur
			var dist := diff.length()
			if dist <= rem_step or dist <= 1.5:
				cur = dst
				rem_step -= dist
				pidx += 1
			else:
				cur = cur + diff.normalized() * rem_step
				rem_step = 0.0
		rt["pos"] = cur
		rt["path_index"] = pidx

		if pidx >= pts.size():
			var mode := str(rt.get("after_reach", "hide"))
			_maybe_fire_flag(rt, flags_dict)
			if mode == "loop_restart":
				rt["pos"] = rt.get("start_pos", pts[0])
				rt["path_index"] = 1
				rt["moving"] = true
				rt["visible"] = true
				rt["alpha"] = 1.0
			elif mode == "fade_out_at_target":
				rt["moving"] = false
				rt["fading_out"] = true
			elif mode == "hide" or mode == "hide_at_target":
				rt["moving"] = false
				rt["finished"] = true
				rt["visible"] = false
				rt["alpha"] = 0.0
			else:
				rt["moving"] = false
				rt["finished"] = true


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
