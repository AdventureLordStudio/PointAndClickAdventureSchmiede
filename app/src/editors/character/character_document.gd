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
	voice_profile_id: String = "voice_male_neutral"
) -> Dictionary:
	var chars := get_characters(bundle)
	var clean := char_name.strip_edges()
	if clean.is_empty():
		clean = "Figur %d" % (chars.size() + 1)
	var character := {
		"id": IdGenerator.generate("char", clean),
		"name": clean,
		"is_playable": is_playable,
		"text_color": text_color,
		"voice_profile_id": voice_profile_id,
		"default_facing": "front",
		"walk_speed": 220.0,
		"scale": 1.0,
		"animations": create_default_animations(),
	}
	chars.append(character)
	bundle["characters"]["characters"] = chars
	return character


static func delete_character_from_bundle(bundle: Dictionary, char_id: String) -> bool:
	var chars := get_characters(bundle)
	for i in range(chars.size()):
		if str(chars[i].get("id", "")) == char_id:
			chars.remove_at(i)
			return true
	return false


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
	var idx := (raw_index % frames.size()) if bool(anim.get("loop", true)) else mini(raw_index, frames.size() - 1)
	return str(frames[idx])
