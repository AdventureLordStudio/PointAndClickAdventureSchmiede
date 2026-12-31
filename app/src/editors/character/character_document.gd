class_name CharacterDocument
extends RefCounted

## Reine Datenlogik für den Figuren- & Animationseditor (Stufe 3).
## Verwaltet Spielfiguren & eigenständige NPCs (z. B. Wächter 1 getrennt von Wächter 2),
## Textfarben, Stimmenprofile, Laufrichtungs-Animationen (vorne/hinten/links/rechts)
## sowie beliebige Aktions-, Dialog- und Zwischensequenz-Animationen.

const FACING_OPTIONS := [
	{"id": "front", "label": "Vorne (zum Spieler)"},
	{"id": "back", "label": "Hinten (weg vom Spieler)"},
	{"id": "left", "label": "Links"},
	{"id": "right", "label": "Rechts"},
]

const STANDARD_ANIMATIONS := [
	{"id": "idle_front", "label": "Stehen – Vorne", "default_fps": 4.0, "loop": true},
	{"id": "idle_back", "label": "Stehen – Hinten", "default_fps": 4.0, "loop": true},
	{"id": "idle_left", "label": "Stehen – Links", "default_fps": 4.0, "loop": true},
	{"id": "idle_right", "label": "Stehen – Rechts", "default_fps": 4.0, "loop": true},
	{"id": "walk_front", "label": "Gehen – Vorne", "default_fps": 8.0, "loop": true},
	{"id": "walk_back", "label": "Gehen – Hinten", "default_fps": 8.0, "loop": true},
	{"id": "walk_left", "label": "Gehen – Links", "default_fps": 8.0, "loop": true},
	{"id": "walk_right", "label": "Gehen – Rechts", "default_fps": 8.0, "loop": true},
	{"id": "talk_front", "label": "Sprechen – Vorne", "default_fps": 8.0, "loop": true},
	{"id": "talk_back", "label": "Sprechen – Hinten", "default_fps": 8.0, "loop": true},
	{"id": "talk_left", "label": "Sprechen – Links", "default_fps": 8.0, "loop": true},
	{"id": "talk_right", "label": "Sprechen – Rechts", "default_fps": 8.0, "loop": true},
	{"id": "talk", "label": "Sprechen (Allgemein)", "default_fps": 8.0, "loop": true},
	{"id": "use", "label": "Benutzen / Nehmen", "default_fps": 8.0, "loop": false},
	{"id": "idle_action_1", "label": "Untätigkeit 1", "default_fps": 6.0, "loop": false},
	{"id": "idle_action_2", "label": "Untätigkeit 2", "default_fps": 6.0, "loop": false},
	{"id": "idle_action_3", "label": "Untätigkeit 3", "default_fps": 6.0, "loop": false},
	{"id": "idle_action_4", "label": "Untätigkeit 4", "default_fps": 6.0, "loop": false},
	{"id": "idle_action_5", "label": "Untätigkeit 5", "default_fps": 6.0, "loop": false},
	{"id": "idle_action_6", "label": "Untätigkeit 6", "default_fps": 6.0, "loop": false},
]

const CHARACTER_ROLES := [
	{"id": "hero", "label": "Hauptfigur (max. 1)"},
	{"id": "npc", "label": "NPC"},
	{"id": "npc_playable", "label": "NPC (Spielfigur)"},
]

const IDLE_BEHAVIOR_MODES := [
	{"id": "random_no_repeat", "label": "Zufällig (ohne direkte Wiederholung)"},
	{"id": "random", "label": "Zufällig (gleichmäßig)"},
	{"id": "sequential", "label": "Der Reihe nach (1 → 6 durchlaufend)"},
	{"id": "off", "label": "Aus (keine Untätigkeit)"},
]

const IDLE_ACTION_IDS := [
	"idle_action_1", "idle_action_2", "idle_action_3",
	"idle_action_4", "idle_action_5", "idle_action_6",
]


static func create_default_animations() -> Dictionary:
	var anims: Dictionary = {}
	for spec in STANDARD_ANIMATIONS:
		var fps := float(spec["default_fps"])
		anims[str(spec["id"])] = {
			"label": str(spec["label"]),
			"frames": [],
			"fps": fps,
			"frame_duration_ms": int(round(1000.0 / maxf(0.5, fps))),
			"loop": bool(spec["loop"]),
		}
	return anims


static func ensure_character_defaults(character: Dictionary) -> Dictionary:
	if not character.has("walk_speed"):
		character["walk_speed"] = 220.0
	if not character.has("scale"):
		character["scale"] = 1.0
	if not character.has("default_facing"):
		character["default_facing"] = "front"
	if not character.has("role"):
		character["role"] = "hero" if bool(character.get("is_playable", false)) else "npc"
	if not character.has("name_offset_x"):
		character["name_offset_x"] = 0.0
	if not character.has("name_offset_y"):
		character["name_offset_y"] = -8.0
	if not character.has("idle_behavior") or typeof(character["idle_behavior"]) != TYPE_DICTIONARY:
		character["idle_behavior"] = {
			"mode": "random_no_repeat",
			"min_interval_sec": 4.0,
			"max_interval_sec": 9.0,
		}
	if not character.has("text_color"):
		character["text_color"] = "#FFE066" if bool(character.get("is_playable", false)) else "#7DD3FC"
	if not character.has("dialog_font_id"):
		character["dialog_font_id"] = "" # leer = globale Dialog-Standardschrift
	if not character.has("dialog_font_size"):
		character["dialog_font_size"] = 0 # 0 = globale Standardgröße
	if not character.has("outline_color"):
		character["outline_color"] = "#000000"
	if not character.has("outline_size"):
		character["outline_size"] = 3
	if not character.has("voice_profile_id"):
		character["voice_profile_id"] = "voice_female_neutral"
	if not character.has("start_room_id"):
		character["start_room_id"] = ""
	if not character.has("visual_states") or typeof(character["visual_states"]) != TYPE_DICTIONARY:
		character["visual_states"] = {
			"normal": {"label": "Normal (Standard)", "image": ""},
		}
	if not character.has("visual_state_rules") or typeof(character["visual_state_rules"]) != TYPE_ARRAY:
		character["visual_state_rules"] = []
	if not character.has("active_visual_state"):
		character["active_visual_state"] = "normal"
	if not character.has("animations") or typeof(character["animations"]) != TYPE_DICTIONARY:
		character["animations"] = {}
	var anims: Dictionary = character["animations"]
	for spec in STANDARD_ANIMATIONS:
		var aid := str(spec["id"])
		if not anims.has(aid) or typeof(anims[aid]) != TYPE_DICTIONARY:
			var fps := float(spec["default_fps"])
			anims[aid] = {
				"label": str(spec["label"]),
				"frames": [],
				"fps": fps,
				"frame_duration_ms": int(round(1000.0 / maxf(0.5, fps))),
				"loop": bool(spec["loop"]),
			}
		else:
			if not anims[aid].has("label"):
				anims[aid]["label"] = str(spec["label"])
			if not anims[aid].has("frame_duration_ms"):
				var f := maxf(0.5, float(anims[aid].get("fps", 8.0)))
				anims[aid]["frame_duration_ms"] = int(round(1000.0 / f))
	return character


static func get_hero_start_room_id(bundle: Dictionary) -> String:
	## Liefert den bei der Hauptfigur definierten Startraum (falls vorhanden & gültig im Projekt).
	var hero := find_main_hero(bundle)
	var rooms: Dictionary = bundle.get("rooms", {})
	if not hero.is_empty():
		var rid := str(hero.get("start_room_id", "")).strip_edges()
		if not rid.is_empty() and rooms.has(rid):
			return rid
	var ch := ChapterDocument.get_start_chapter(bundle)
	return ChapterDocument.resolve_chapter_start_room(bundle, ch)


static func set_hero_start_room_id(bundle: Dictionary, room_id: String) -> bool:
	var rooms: Dictionary = bundle.get("rooms", {})
	if room_id.is_empty() or not rooms.has(room_id):
		return false
	var hero := find_main_hero(bundle)
	if not hero.is_empty():
		hero["start_room_id"] = room_id
	var ch := ChapterDocument.get_start_chapter(bundle)
	if not ch.is_empty():
		ch["start_room_id"] = room_id
	return true


static func set_visual_state(character: Dictionary, state_id: String, label: String, image_path: String) -> void:
	ensure_character_defaults(character)
	var clean_id := IdGenerator.slugify(state_id)
	if clean_id.is_empty():
		return
	var vs: Dictionary = character["visual_states"]
	vs[clean_id] = {
		"label": label.strip_edges() if not label.strip_edges().is_empty() else clean_id,
		"image": image_path.strip_edges(),
	}


static func add_visual_state_rule(character: Dictionary, flag_name: String, expected_value: Variant, target_state_id: String) -> void:
	ensure_character_defaults(character)
	var clean_flag := flag_name.strip_edges()
	var clean_state := IdGenerator.slugify(target_state_id)
	if clean_flag.is_empty() or clean_state.is_empty():
		return
	var rules: Array = character["visual_state_rules"]
	for r in rules:
		if typeof(r) == TYPE_DICTIONARY and str(r.get("flag", "")) == clean_flag and str(r.get("state_id", "")) == clean_state:
			r["value"] = expected_value
			return
	rules.append({"flag": clean_flag, "value": expected_value, "state_id": clean_state})


static func resolve_visual_state_id(character: Dictionary, flags: Dictionary = {}, runtime_override: String = "") -> String:
	ensure_character_defaults(character)
	if not runtime_override.strip_edges().is_empty():
		return runtime_override.strip_edges()
	var rules: Array = character.get("visual_state_rules", [])
	for r in rules:
		if typeof(r) != TYPE_DICTIONARY:
			continue
		var fn := str(r.get("flag", "")).strip_edges()
		if fn.is_empty() or not flags.has(fn):
			continue
		var actual: Variant = flags.get(fn)
		var expected: Variant = r.get("value", true)
		if actual == expected or str(actual).to_lower() == str(expected).to_lower():
			var sid := str(r.get("state_id", "")).strip_edges()
			if not sid.is_empty():
				return sid
	return str(character.get("active_visual_state", "normal"))


static func get_frame_path_for_visual_state(
	character: Dictionary,
	anim_id: String,
	elapsed_sec: float,
	flags: Dictionary = {},
	runtime_override: String = ""
) -> String:
	var vs_id := resolve_visual_state_id(character, flags, runtime_override)
	if vs_id != "normal" and not vs_id.is_empty():
		var vs_map: Dictionary = character.get("visual_states", {})
		if vs_map.has(vs_id) and typeof(vs_map[vs_id]) == TYPE_DICTIONARY:
			var alt_img := str(vs_map[vs_id].get("image", "")).strip_edges()
			if not alt_img.is_empty():
				return alt_img
	return get_frame_path_at_time(character, anim_id, elapsed_sec)


static func is_main_hero(character: Dictionary) -> bool:
	var role := str(character.get("role", ""))
	if not role.is_empty():
		return role == "hero"
	return bool(character.get("is_playable", false))


static func has_main_hero(bundle: Dictionary) -> bool:
	for c in get_characters(bundle):
		if is_main_hero(c):
			return true
	return false


static func find_main_hero(bundle: Dictionary) -> Dictionary:
	for c in get_characters(bundle):
		if is_main_hero(c):
			return c
	return {}


static func set_character_role(bundle: Dictionary, char_id: String, new_role: String) -> bool:
	## Garantiert maximal EINE Hauptfigur im Projekt!
	## Erlaubte Rollen: "hero" (Hauptfigur), "npc", "npc_playable" (NPC als Spielfigur).
	var target := find_character(bundle, char_id)
	if target.is_empty():
		return false
	var clean_role := new_role if new_role in ["hero", "npc", "npc_playable"] else "npc"
	if clean_role == "hero":
		for c in get_characters(bundle):
			if str(c.get("id", "")) != char_id and is_main_hero(c):
				c["role"] = "npc_playable"
				c["is_playable"] = false
	target["role"] = clean_role
	target["is_playable"] = (clean_role == "hero")
	return true


static func get_defined_idle_actions(character: Dictionary) -> Array[String]:
	## Liefert ausschließlich diejenigen Untätigkeiten (1–6), die mindestens 1 Bild enthalten!
	ensure_character_defaults(character)
	var out: Array[String] = []
	var anims: Dictionary = character.get("animations", {})
	for aid in IDLE_ACTION_IDS:
		if anims.has(aid) and not (anims[aid].get("frames", []) as Array).is_empty():
			out.append(aid)
	return out


static func pick_next_idle_action(character: Dictionary, last_idle_id: String = "", seq_index: int = -1, rng: RandomNumberGenerator = null) -> Dictionary:
	## Wählt die nächste definierte Untätigkeit (1–6) gemäß eingestelltem Modus.
	## Wenn keine Untätigkeit definiert ist oder Modus == "off", wird {"anim_id": "", "next_index": -1} geliefert.
	var defined := get_defined_idle_actions(character)
	var cfg: Dictionary = character.get("idle_behavior", {})
	var mode := str(cfg.get("mode", "random_no_repeat"))
	if defined.is_empty() or mode == "off":
		return {"anim_id": "", "next_index": -1}
	if mode == "sequential":
		var idx := (seq_index + 1) % defined.size()
		return {"anim_id": defined[idx], "next_index": idx}
	var pool: Array[String] = defined.duplicate()
	if mode == "random_no_repeat" and pool.size() > 1 and not last_idle_id.is_empty():
		pool.erase(last_idle_id)
	var pick_idx := 0
	if rng != null:
		pick_idx = rng.randi_range(0, pool.size() - 1)
	else:
		pick_idx = randi() % pool.size()
	return {"anim_id": pool[pick_idx], "next_index": defined.find(pool[pick_idx])}


static func is_standard_animation_id(anim_id: String) -> bool:
	for spec in STANDARD_ANIMATIONS:
		if str(spec["id"]) == anim_id:
			return true
	return false


static func remove_custom_animation(character: Dictionary, anim_id: String) -> bool:
	if is_standard_animation_id(anim_id):
		return false
	var anims: Dictionary = character.get("animations", {})
	if not anims.has(anim_id):
		return false
	anims.erase(anim_id)
	return true


static func get_characters(bundle: Dictionary) -> Array:
	if not bundle.has("characters") or typeof(bundle["characters"]) != TYPE_DICTIONARY:
		bundle["characters"] = ProjectSchema.create_default_characters(false)
	var chars: Array = bundle["characters"].get("characters", [])
	for c in chars:
		if typeof(c) == TYPE_DICTIONARY:
			ensure_character_defaults(c)
	return chars


static func find_character(bundle: Dictionary, char_id: String) -> Dictionary:
	for c in get_characters(bundle):
		if str(c.get("id", "")) == char_id:
			return c
	return {}


static func create_character_in_bundle(
	bundle: Dictionary,
	char_name: String,
	is_playable: bool = false,
	text_color: String = "#7DD3FC",
	voice_profile_id: String = "voice_male_neutral",
	role_override: String = ""
) -> Dictionary:
	var chars := get_characters(bundle)
	var clean := char_name.strip_edges()
	if clean.is_empty():
		clean = "Figur %d" % (chars.size() + 1)
	var final_role := role_override if role_override in ["hero", "npc", "npc_playable"] else ("hero" if is_playable else "npc")
	# Maximal eine Hauptfigur im Projekt garantieren!
	if final_role == "hero" and has_main_hero(bundle):
		final_role = "npc_playable"
	var character := {
		"id": IdGenerator.generate("char", clean),
		"name": clean,
		"role": final_role,
		"is_playable": (final_role == "hero"),
		"text_color": text_color,
		"voice_profile_id": voice_profile_id,
		"default_facing": "front",
		"walk_speed": 220.0,
		"scale": 1.0,
		"name_offset_x": 0.0,
		"name_offset_y": -8.0,
		"idle_behavior": {
			"mode": "random_no_repeat",
			"min_interval_sec": 4.0,
			"max_interval_sec": 9.0,
		},
		"animations": create_default_animations(),
	}
	chars.append(character)
	bundle["characters"]["characters"] = chars
	return character


static func delete_character_from_bundle(bundle: Dictionary, char_id: String, allow_delete_hero: bool = false) -> bool:
	var chars := get_characters(bundle)
	for i in range(chars.size()):
		if str(chars[i].get("id", "")) == char_id:
			if is_main_hero(chars[i]) and not allow_delete_hero:
				return false
			chars.remove_at(i)
			return true
	return false


static func export_character_package(character: Dictionary, project_dir: String, target_dir: String = "") -> Dictionary:
	## Speichert eine fertig definierte Figur samt allen Einzelbildern als eigenständiges,
	## projektübergreifend wiederverwendbares Paket (<ordner>/<name>.pncchar.json + frames/).
	if character.is_empty():
		return {"ok": false, "error": "Keine Figur ausgewählt."}
	ensure_character_defaults(character)
	var lib_base := target_dir.strip_edges()
	if lib_base.is_empty():
		lib_base = AppConstants.get_character_library_root().path_join(IdGenerator.slugify(str(character.get("name", "figur"))))
	var frames_dir := lib_base.path_join("frames")
	DirAccess.make_dir_recursive_absolute(frames_dir)

	var pkg_char: Dictionary = character.duplicate(true)
	var anims: Dictionary = pkg_char.get("animations", {})
	var copied_count := 0
	for aid in anims.keys():
		var frames: Array = anims[aid].get("frames", [])
		var new_frames: Array = []
		for fi in range(frames.size()):
			var raw_path := str(frames[fi])
			var src_abs := raw_path if FileAccess.file_exists(raw_path) else project_dir.path_join(raw_path)
			if not FileAccess.file_exists(src_abs):
				continue
			var dst_name := "%s_%02d_%s" % [str(aid), fi + 1, src_abs.get_file()]
			var dst_abs := frames_dir.path_join(dst_name)
			var bytes := FileAccess.get_file_as_bytes(src_abs)
			if not bytes.is_empty():
				var f := FileAccess.open(dst_abs, FileAccess.WRITE)
				if f != null:
					f.store_buffer(bytes)
					f.close()
					new_frames.append("frames/" + dst_name)
					copied_count += 1
		anims[aid]["frames"] = new_frames
	pkg_char["animations"] = anims

	var manifest := {
		"format": "pnc_character_v1",
		"exported_at_utc": Time.get_datetime_string_from_system(true, true),
		"character": pkg_char,
	}
	var json_path := lib_base.path_join("character.pncchar.json")
	var err := ProjectRepository._write_json_safe(json_path, manifest)
	if not err.is_empty():
		return {"ok": false, "error": err}
	return {"ok": true, "path": json_path, "dir": lib_base, "frames_copied": copied_count, "error": ""}


static func import_character_package(bundle: Dictionary, pncchar_json_path: String, project_dir: String) -> Dictionary:
	## Importiert eine fertig gespeicherte Figur (.pncchar.json) in ein beliebiges Adventure-Projekt:
	## kopiert alle Animationen/Bilder automatisch nach <projekt>/assets/characters/ und behält den Namen bei!
	if not FileAccess.file_exists(pncchar_json_path):
		return {"ok": false, "error": "Figuren-Datei nicht gefunden: %s" % pncchar_json_path}
	var text := FileAccess.get_file_as_string(pncchar_json_path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY or not (parsed as Dictionary).has("character"):
		return {"ok": false, "error": "Ungültiges Figuren-Paket (.pncchar.json)."}

	var pkg_dir := pncchar_json_path.get_base_dir()
	var imported: Dictionary = (parsed["character"] as Dictionary).duplicate(true)
	ensure_character_defaults(imported)
	imported["id"] = IdGenerator.generate("char", str(imported.get("name", "figur")))
	# Falls schon eine Hauptfigur existiert, importierte Figur sauber als NPC (Spielfigur) einordnen!
	if is_main_hero(imported) and has_main_hero(bundle):
		imported["role"] = "npc_playable"
		imported["is_playable"] = false

	var anims: Dictionary = imported.get("animations", {})
	var imported_frames := 0
	for aid in anims.keys():
		var frames: Array = anims[aid].get("frames", [])
		var mapped: Array = []
		for frel in frames:
			var src_abs := pkg_dir.path_join(str(frel))
			if not FileAccess.file_exists(src_abs):
				continue
			if not project_dir.is_empty():
				var imp := ImageAssetLoader.import_into_project(src_abs, project_dir, "assets/characters")
				if imp["ok"]:
					mapped.append(str(imp["relative_path"]))
					imported_frames += 1
			else:
				mapped.append(src_abs)
				imported_frames += 1
		anims[aid]["frames"] = mapped
	imported["animations"] = anims

	var chars := get_characters(bundle)
	chars.append(imported)
	bundle["characters"]["characters"] = chars
	return {"ok": true, "character": imported, "frames_imported": imported_frames, "error": ""}


static func add_custom_animation(character: Dictionary, anim_label: String, fps: float = 8.0, loop: bool = false) -> String:
	ensure_character_defaults(character)
	var clean := anim_label.strip_edges()
	if clean.is_empty():
		clean = "Aktion"
	var anim_id := "action_" + IdGenerator.slugify(clean)
	var anims: Dictionary = character["animations"]
	var suffix := 2
	var base_id := anim_id
	while anims.has(anim_id):
		anim_id = "%s_%d" % [base_id, suffix]
		suffix += 1
	var safe_fps := clampf(fps, 0.5, 60.0)
	anims[anim_id] = {
		"label": clean,
		"frames": [],
		"fps": safe_fps,
		"frame_duration_ms": int(round(1000.0 / safe_fps)),
		"loop": loop,
	}
	return anim_id


static func add_frame_to_animation(character: Dictionary, anim_id: String, rel_image_path: String) -> bool:
	ensure_character_defaults(character)
	var anims: Dictionary = character["animations"]
	if not anims.has(anim_id):
		return false
	var frames: Array = anims[anim_id].get("frames", [])
	frames.append(rel_image_path)
	anims[anim_id]["frames"] = frames
	return true


static func remove_frame_from_animation(character: Dictionary, anim_id: String, frame_index: int) -> bool:
	ensure_character_defaults(character)
	var anims: Dictionary = character["animations"]
	if not anims.has(anim_id):
		return false
	var frames: Array = anims[anim_id].get("frames", [])
	if frame_index < 0 or frame_index >= frames.size():
		return false
	frames.remove_at(frame_index)
	return true


static func move_frame_in_animation(character: Dictionary, anim_id: String, frame_index: int, delta: int) -> bool:
	ensure_character_defaults(character)
	var anims: Dictionary = character["animations"]
	if not anims.has(anim_id):
		return false
	var frames: Array = anims[anim_id].get("frames", [])
	var target := frame_index + delta
	if frame_index < 0 or frame_index >= frames.size() or target < 0 or target >= frames.size():
		return false
	var item = frames[frame_index]
	frames.remove_at(frame_index)
	frames.insert(target, item)
	return true


static func set_animation_timing(character: Dictionary, anim_id: String, fps: float, loop: bool) -> void:
	ensure_character_defaults(character)
	var anims: Dictionary = character["animations"]
	if not anims.has(anim_id):
		return
	var safe_fps := clampf(fps, 0.5, 60.0)
	anims[anim_id]["fps"] = safe_fps
	anims[anim_id]["frame_duration_ms"] = int(round(1000.0 / safe_fps))
	anims[anim_id]["loop"] = loop


static func set_animation_duration_ms(character: Dictionary, anim_id: String, duration_ms: int) -> void:
	ensure_character_defaults(character)
	var anims: Dictionary = character["animations"]
	if not anims.has(anim_id):
		return
	var clamped_ms := clampi(duration_ms, 16, 5000)
	anims[anim_id]["frame_duration_ms"] = clamped_ms
	anims[anim_id]["fps"] = roundf((1000.0 / float(clamped_ms)) * 10.0) / 10.0


static func get_talk_animation_id(character: Dictionary, facing: String) -> String:
	ensure_character_defaults(character)
	var clean_facing := facing if facing in ["front", "back", "left", "right"] else "front"
	var directional_id := "talk_" + clean_facing
	var anims: Dictionary = character.get("animations", {})
	if anims.has(directional_id) and not (anims[directional_id].get("frames", []) as Array).is_empty():
		return directional_id
	if anims.has("talk") and not (anims["talk"].get("frames", []) as Array).is_empty():
		return "talk"
	return directional_id


static func get_frame_path_at_time(character: Dictionary, anim_id: String, elapsed_sec: float) -> String:
	## Ermittelt das passende Einzelbild einer Animation für die verstrichene Zeit
	## (mit automatischem Fallback: talk_<dir> -> talk -> idle_<dir> -> idle_front).
	ensure_character_defaults(character)
	var anims: Dictionary = character["animations"]
	var anim: Dictionary = anims.get(anim_id, {})
	var frames: Array = anim.get("frames", [])
	if frames.is_empty() and anim_id.begins_with("talk_"):
		if anims.has("talk") and not (anims["talk"].get("frames", []) as Array).is_empty():
			anim = anims["talk"]
			frames = anim["frames"]
		else:
			var dir_suffix := anim_id.substr(5)
			var idle_dir := "idle_" + dir_suffix
			if anims.has(idle_dir) and not (anims[idle_dir].get("frames", []) as Array).is_empty():
				anim = anims[idle_dir]
				frames = anim["frames"]
	if frames.is_empty():
		# Fallback auf idle_front oder erste nicht-leere Animation
		if anims.has("idle_front") and not anims["idle_front"].get("frames", []).is_empty():
			anim = anims["idle_front"]
			frames = anim["frames"]
		else:
			for k in anims.keys():
				var cand: Array = anims[k].get("frames", [])
				if not cand.is_empty():
					anim = anims[k]
					frames = cand
					break
	if frames.is_empty():
		return ""
	var dur_sec := maxf(0.016, float(anim.get("frame_duration_ms", 125)) / 1000.0)
	var raw_index := int(floor(maxf(0.0, elapsed_sec) / dur_sec))
	# Falls eine Sprech-Animation nur 1 Bild (Mund offen) enthält, automatisch im Wechsel mit
	# dem passenden Stehen-Bild (Mund zu) animieren, damit der Mund beim Sprechen nicht offen stecken bleibt!
	if frames.size() == 1 and (anim_id.begins_with("talk_") or anim_id == "talk") and (raw_index % 2) == 1:
		var idle_key := ("idle_" + anim_id.substr(5)) if anim_id.begins_with("talk_") else "idle_front"
		var idle_frames: Array = anims.get(idle_key, {}).get("frames", [])
		if idle_frames.is_empty():
			idle_frames = anims.get("idle_front", {}).get("frames", [])
		if not idle_frames.is_empty() and str(idle_frames[0]) != str(frames[0]):
			return str(idle_frames[0])
	var idx := (raw_index % frames.size()) if bool(anim.get("loop", true)) else mini(raw_index, frames.size() - 1)
	return str(frames[idx])
