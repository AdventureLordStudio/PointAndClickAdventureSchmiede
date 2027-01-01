class_name StorySequenceDocument
extends RefCounted

## Einheitliches, kinderleichtes Baukasten-Datenmodell (v2.0.5) für:
## - Prolog (<projekt>/chapters/kapitel_XX/prolog.json)
## - Epilog (<projekt>/chapters/kapitel_XX/epilog.json)
## - Einzeln gespeicherte Zwischensequenzen (<projekt>/cutscenes/<name>.json)
##
## Aufbau:
## - Hauptschritte (main_steps): Ein 1024x768-Szenenbild (BMP/PNG) inkl. optionaler
##   Black.bmp-Ausblendung, Figuren-Startpunkten (ohne Walkmap!) und 3 Hintergrund-Audiospuren.
## - Unterschritte (substeps): Beliebig viele Ereignisse auf demselben Szenenbild –
##   frei platzierbare Texte, Figuren-Blickwechsel („Stehen & blicken“) oder Laufbewegungen
##   („Gehen bis Zielpunkt“), Sprachausgabe (100 % Vordergrund) & 3 Hintergrund-Audiospuren.
## - 100 % abwärtskompatibel zu bestehenden Sequenzen mit flachem „steps“-Array!

const AUDIO_TRACK_IDS := ["music", "ambient", "nature"]

const AUDIO_TRACK_META := {
	"music": {"label": "Spur 1 – Musik", "default_volume_pct": 65},
	"ambient": {"label": "Spur 2 – Umgebung (z. B. Wind/Meer)", "default_volume_pct": 45},
	"nature": {"label": "Spur 3 – Tier / Natur (z. B. Vögel)", "default_volume_pct": 45},
}

const AUDIO_ACTIONS := [
	{"id": "keep", "label": "Unverändert weiterlaufen lassen"},
	{"id": "start_loop", "label": "Neue Datei starten (Endlosschleife)"},
	{"id": "start_once", "label": "Neue Datei starten (1x abspielen)"},
	{"id": "stop", "label": "Spur stoppen"},
]

const ACTOR_ACTIONS := [
	{"id": "none", "label": "(Keine Figuren-Aktion)"},
	{"id": "stand_look", "label": "Stehen & blicken"},
	{"id": "walk_to", "label": "Gehen bis Zielpunkt"},
]

const MAX_FREE_SCENE_TEXTS := 5


static func create_free_scene_text(text: String = "Text …", pos: Vector2 = Vector2(512.0, 220.0)) -> Dictionary:
	return {
		"id": IdGenerator.generate("ftxt", "szenentext"),
		"text": text,
		"pos": [clampf(roundf(pos.x), 36.0, 988.0), clampf(roundf(pos.y), 28.0, 740.0)],
		"width": 380.0,
		"font_id": FontManager.DEFAULT_DIALOG_FONT_ID,
		"font_size": 24,
		"text_color": "#FFF1A8",
		"outline_color": "#000000",
		"outline_size": 3,
		"show_bg": true,
		"bg_color": "#0A0F1A",
		"bg_alpha": 0.84,
		"start_delay_sec": 0.0,
		"duration_sec": 0.0, # 0.0 = bleibt den gesamten Unterschritt sichtbar
	}


static func normalize_free_scene_texts(raw: Variant) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for item in (raw as Array):
		if out.size() >= MAX_FREE_SCENE_TEXTS:
			break
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		var raw_p: Variant = d.get("pos", [512.0, 220.0])
		var px := 512.0
		var py := 220.0
		if typeof(raw_p) == TYPE_ARRAY and (raw_p as Array).size() >= 2:
			px = clampf(float((raw_p as Array)[0]), 36.0, 988.0)
			py = clampf(float((raw_p as Array)[1]), 28.0, 740.0)
		var fid := str(d.get("font_id", FontManager.DEFAULT_DIALOG_FONT_ID)).strip_edges()
		if fid.is_empty():
			fid = FontManager.DEFAULT_DIALOG_FONT_ID
		var entry := {
			"id": str(d.get("id", "")).strip_edges() if not str(d.get("id", "")).strip_edges().is_empty() else IdGenerator.generate("ftxt", "szenentext"),
			"text": str(d.get("text", "")),
			"pos": [roundf(px), roundf(py)],
			"width": clampf(float(d.get("width", 380.0)), 120.0, 960.0),
			"font_id": fid,
			"font_size": clampi(int(d.get("font_size", 24)), 10, 64),
			"text_color": str(d.get("text_color", "#FFF1A8")) if not str(d.get("text_color", "")).strip_edges().is_empty() else "#FFF1A8",
			"outline_color": str(d.get("outline_color", "#000000")) if not str(d.get("outline_color", "")).strip_edges().is_empty() else "#000000",
			"outline_size": clampi(int(d.get("outline_size", 3)), 0, 12),
			"show_bg": bool(d.get("show_bg", true)),
			"bg_color": str(d.get("bg_color", "#0A0F1A")) if not str(d.get("bg_color", "")).strip_edges().is_empty() else "#0A0F1A",
			"bg_alpha": clampf(float(d.get("bg_alpha", 0.84)), 0.0, 1.0),
			"start_delay_sec": maxf(0.0, float(d.get("start_delay_sec", 0.0))),
			"duration_sec": maxf(0.0, float(d.get("duration_sec", 0.0))),
		}
		out.append(entry)
	return out


static func add_free_scene_text(sub: Dictionary, text: String = "* * EFFEKT * *", pos: Vector2 = Vector2(-1.0, -1.0)) -> Dictionary:
	ensure_substep_defaults(sub)
	var arr: Array = sub["free_texts"]
	if arr.size() >= MAX_FREE_SCENE_TEXTS:
		return {}
	var p := pos
	if p.x < 0.0 or p.y < 0.0:
		var presets := [
			Vector2(512.0, 180.0),
			Vector2(280.0, 260.0),
			Vector2(744.0, 260.0),
			Vector2(310.0, 420.0),
			Vector2(714.0, 420.0),
		]
		p = presets[mini(arr.size(), presets.size() - 1)]
	var created := create_free_scene_text(text, p)
	arr.append(created)
	return created


static func remove_free_scene_text(sub: Dictionary, idx: int) -> bool:
	ensure_substep_defaults(sub)
	var arr: Array = sub["free_texts"]
	if idx < 0 or idx >= arr.size():
		return false
	arr.remove_at(idx)
	return true


static func create_object_npc_control(
	target_mode: String = "group",
	target_value: String = "",
	action: String = "hide",
	delay_sec: float = 0.0
) -> Dictionary:
	var cmode := target_mode if target_mode in ["group", "id"] else "group"
	var cact := action if action in ["keep", "hide", "restart"] else "keep"
	return {
		"id": IdGenerator.generate("onpc_ctrl", "regel"),
		"target_mode": cmode,
		"target_value": target_value.strip_edges(),
		"action": cact,
		"delay_sec": maxf(0.0, delay_sec),
	}


static func normalize_object_npc_controls(raw: Variant) -> Array:
	var out: Array = []
	if typeof(raw) != TYPE_ARRAY:
		return out
	for item in (raw as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = item
		var cmode := str(d.get("target_mode", "group"))
		if not (cmode in ["group", "id"]):
			cmode = "group"
		var cact := str(d.get("action", "keep"))
		if not (cact in ["keep", "hide", "restart"]):
			cact = "keep"
		out.append({
			"id": str(d.get("id", "")).strip_edges() if not str(d.get("id", "")).strip_edges().is_empty() else IdGenerator.generate("onpc_ctrl", "regel"),
			"target_mode": cmode,
			"target_value": str(d.get("target_value", "")).strip_edges(),
			"action": cact,
			"delay_sec": maxf(0.0, float(d.get("delay_sec", 0.0))),
		})
	return out


static func percent_to_db(pct: float) -> float:
	var clamped := clampf(pct, 0.0, 150.0)
	if clamped <= 0.05:
		return -80.0
	return linear_to_db(clamped / 100.0)


static func create_default_audio_tracks() -> Dictionary:
	return {
		"music": {"action": "keep", "file": "", "loop": true, "volume_pct": 65},
		"ambient": {"action": "keep", "file": "", "loop": true, "volume_pct": 45},
		"nature": {"action": "keep", "file": "", "loop": true, "volume_pct": 45},
	}


static func ensure_audio_tracks(dict_owner: Dictionary) -> Dictionary:
	if not dict_owner.has("audio_tracks") or typeof(dict_owner["audio_tracks"]) != TYPE_DICTIONARY:
		dict_owner["audio_tracks"] = create_default_audio_tracks()
	var tracks: Dictionary = dict_owner["audio_tracks"]
	for tid in AUDIO_TRACK_IDS:
		var def_vol: int = int(AUDIO_TRACK_META[tid]["default_volume_pct"])
		if not tracks.has(tid) or typeof(tracks[tid]) != TYPE_DICTIONARY:
			tracks[tid] = {"action": "keep", "file": "", "loop": true, "volume_pct": def_vol}
		var td: Dictionary = tracks[tid]
		var act := str(td.get("action", "keep"))
		if not (act in ["keep", "start_loop", "start_once", "stop"]):
			act = "keep"
		td["action"] = act
		td["file"] = str(td.get("file", ""))
		td["loop"] = (act == "start_loop") if act in ["start_loop", "start_once"] else bool(td.get("loop", true))
		td["volume_pct"] = clampi(int(td.get("volume_pct", def_vol)), 0, 150)
	return tracks


static func create_empty_sequence(seq_kind: String, title: String = "Neue Sequenz") -> Dictionary:
	var clean := title.strip_edges()
	if clean.is_empty():
		clean = "Neue Sequenz"
	var slug := IdGenerator.slugify(clean)
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"id": slug,
		"kind": seq_kind, # "prolog", "epilog", "cutscene"
		"name": clean,
		"music_file": "",
		"main_steps": [],
		"steps": [],
	}


static func create_default_main_step(title: String = "Szene 1", image_path: String = "") -> Dictionary:
	return {
		"id": IdGenerator.generate("mstep", "szene"),
		"title": title,
		"image": image_path,
		"fade_with_black_bmp": false,
		"change_room_id": "",
		"audio_tracks": create_default_audio_tracks(),
		"scene_characters": [], # [{character_id, name, start_pos: [x,y], start_facing}]
		"object_npcs": [], # Bewegliche ObjektNPCs (Tiere, fliegende Vögel, Hasen …)
		"substeps": [create_default_substep("Hier steht dein Text …")],
	}


static func create_default_substep(text: String = "Hier steht dein Text …") -> Dictionary:
	return {
		"id": IdGenerator.generate("sstep", "ereignis"),
		"speaker_character_id": "",
		"text": text,
		"text_pos": [512.0, 645.0],
		"text_width": 680.0,
		"show_text_bar": true,
		"font_id": FontManager.DEFAULT_DIALOG_FONT_ID,
		"font_size": 22,
		"text_color": "#FFFFFF",
		"outline_color": "#000000",
		"outline_size": 3,
		"free_texts": [], # v2.1.3: Bis zu 5 freie Szenen-/Ereignis-/Off-Stimmen-Textfelder!
		"actor_character_id": "",
		"actor_action": "none", # "none", "stand_look", "walk_to"
		"actor_facing": "front",
		"actor_target_pos": [640.0, 580.0],
		"actor_walk_speed": 180.0,
		"actor_after_reach": "stay", # siehe ObjectNpcDocument.VALID_ACTOR_AFTER_REACH_IDS
		"actor_path_profile": "straight",
		"actor_waypoints": [],
		"actor_motions": {}, # char_id -> {action, facing, target_pos, walk_speed, after_reach, path_profile, waypoints, point_dialogs, start_delay_sec}
		"added_characters": [], # Nur ab diesem Unterschritt neu hinzugefügte Figuren/NPCs
		"removed_characters": [], # Ab diesem Unterschritt entfernte Figuren/NPCs (ändert vorherige Unterschritte NICHT!)
		"char_start_overrides": {}, # char_id -> [x, y] (Start-Überschreibung nur für DIESEN Unterschritt!)
		"char_facing_overrides": {}, # char_id -> facing (nur für DIESEN Unterschritt!)
		"object_npcs": [], # ObjektNPCs, die exakt bei diesem Unterschritt starten
		"object_npc_controls": [], # v2.1.3: Steuerung bestehender/dauerhafter ObjektNPCs (keep/hide/restart + Verzögerung)
		"voice_file": "",
		"voice_volume_pct": 100,
		"audio_tracks": create_default_audio_tracks(),
		"advance_mode": "click", # "click", "timer", "both"
		"duration_sec": 4.0,
	}


static func create_default_step(text: String = "Hier steht dein Text …") -> Dictionary:
	## Legacy-kompatibler flacher Schritt-Konstruktor (für ältere Aufrufer & Tests).
	return {
		"id": IdGenerator.generate("step", "zeile"),
		"image": "",
		"text": text,
		"text_pos": [512.0, 645.0],
		"text_width": 680.0,
		"show_text_bar": true,
		"font_id": FontManager.DEFAULT_DIALOG_FONT_ID,
		"font_size": 22,
		"text_color": "#FFFFFF",
		"outline_color": "#000000",
		"outline_size": 3,
		"audio_file": "",
		"music_file": "",
		"change_room_id": "",
		"advance_mode": "click",
		"duration_sec": 4.0,
		"participants": [],
	}


static func ensure_substep_defaults(sub: Dictionary) -> Dictionary:
	if not sub.has("id") or str(sub["id"]).is_empty():
		sub["id"] = IdGenerator.generate("sstep", "ereignis")
	if not sub.has("speaker_character_id"):
		sub["speaker_character_id"] = ""
	if not sub.has("text"):
		sub["text"] = ""
	if not sub.has("text_pos") or typeof(sub["text_pos"]) != TYPE_ARRAY or (sub["text_pos"] as Array).size() < 2:
		sub["text_pos"] = [512.0, 645.0]
	if not sub.has("text_width"):
		sub["text_width"] = 680.0
	if not sub.has("show_text_bar"):
		sub["show_text_bar"] = true
	if not sub.has("font_id") or str(sub["font_id"]).is_empty():
		sub["font_id"] = FontManager.DEFAULT_DIALOG_FONT_ID
	if not sub.has("font_size"):
		sub["font_size"] = 22
	if not sub.has("text_color"):
		sub["text_color"] = "#FFFFFF"
	if not sub.has("outline_color"):
		sub["outline_color"] = "#000000"
	if not sub.has("outline_size"):
		sub["outline_size"] = 3
	sub["free_texts"] = normalize_free_scene_texts(sub.get("free_texts", []))
	if not sub.has("actor_character_id"):
		sub["actor_character_id"] = ""
	if not sub.has("actor_action") or not (str(sub["actor_action"]) in ["none", "stand_look", "walk_to"]):
		sub["actor_action"] = "none"
	if not sub.has("actor_facing") or not (str(sub["actor_facing"]) in ["front", "back", "left", "right"]):
		sub["actor_facing"] = "front"
	if not sub.has("actor_target_pos") or typeof(sub["actor_target_pos"]) != TYPE_ARRAY or (sub["actor_target_pos"] as Array).size() < 2:
		sub["actor_target_pos"] = [640.0, 580.0]
	if not sub.has("actor_walk_speed"):
		sub["actor_walk_speed"] = 180.0
	if not sub.has("actor_after_reach") or not (str(sub["actor_after_reach"]) in ObjectNpcDocument.VALID_ACTOR_AFTER_REACH_IDS):
		sub["actor_after_reach"] = "stay"
	if not sub.has("actor_path_profile") or str(sub["actor_path_profile"]).is_empty():
		sub["actor_path_profile"] = "straight"
	if not sub.has("actor_waypoints") or typeof(sub["actor_waypoints"]) != TYPE_ARRAY:
		sub["actor_waypoints"] = []
	if not sub.has("actor_motions") or typeof(sub["actor_motions"]) != TYPE_DICTIONARY:
		sub["actor_motions"] = {}
	if not sub.has("added_characters") or typeof(sub["added_characters"]) != TYPE_ARRAY:
		sub["added_characters"] = []
	if not sub.has("removed_characters") or typeof(sub["removed_characters"]) != TYPE_ARRAY:
		sub["removed_characters"] = []
	if not sub.has("char_start_overrides") or typeof(sub["char_start_overrides"]) != TYPE_DICTIONARY:
		sub["char_start_overrides"] = {}
	if not sub.has("char_facing_overrides") or typeof(sub["char_facing_overrides"]) != TYPE_DICTIONARY:
		sub["char_facing_overrides"] = {}
	# Abwärtskompatibel: falls eine alte Sequenz nur actor_character_id + actor_action gesetzt hat, automatisch in actor_motions spiegeln
	var legacy_aid := str(sub.get("actor_character_id", "")).strip_edges()
	var legacy_act := str(sub.get("actor_action", "none"))
	var amap: Dictionary = sub["actor_motions"]
	if not legacy_aid.is_empty() and legacy_act != "none" and not amap.has(legacy_aid):
		amap[legacy_aid] = {
			"character_id": legacy_aid,
			"action": legacy_act,
			"facing": str(sub.get("actor_facing", "front")),
			"target_pos": (sub.get("actor_target_pos", [640.0, 580.0]) as Array).duplicate(),
			"walk_speed": maxf(20.0, float(sub.get("actor_walk_speed", 180.0))),
			"after_reach": str(sub.get("actor_after_reach", "stay")),
			"path_profile": str(sub.get("actor_path_profile", "straight")),
			"waypoints": (sub.get("actor_waypoints", []) as Array).duplicate(true),
			"point_dialogs": {},
			"start_delay_sec": 0.0,
		}
	if not sub.has("object_npcs") or typeof(sub["object_npcs"]) != TYPE_ARRAY:
		sub["object_npcs"] = []
	sub["object_npc_controls"] = normalize_object_npc_controls(sub.get("object_npc_controls", []))
	if not sub.has("voice_file"):
		sub["voice_file"] = str(sub.get("audio_file", ""))
	if not sub.has("voice_volume_pct"):
		sub["voice_volume_pct"] = 100
	if not sub.has("advance_mode"):
		sub["advance_mode"] = "click"
	if not sub.has("duration_sec"):
		sub["duration_sec"] = 4.0
	ensure_audio_tracks(sub)
	return sub


static func ensure_main_step_defaults(ms: Dictionary, index_fallback: int = 0) -> Dictionary:
	if not ms.has("id") or str(ms["id"]).is_empty():
		ms["id"] = IdGenerator.generate("mstep", "szene")
	if not ms.has("title") or str(ms["title"]).strip_edges().is_empty():
		ms["title"] = "Szene %d" % (index_fallback + 1)
	if not ms.has("image"):
		ms["image"] = ""
	if not ms.has("fade_with_black_bmp"):
		ms["fade_with_black_bmp"] = false
	if not ms.has("change_room_id"):
		ms["change_room_id"] = ""
	ensure_audio_tracks(ms)
	if not ms.has("scene_characters") or typeof(ms["scene_characters"]) != TYPE_ARRAY:
		ms["scene_characters"] = []
	if not ms.has("object_npcs") or typeof(ms["object_npcs"]) != TYPE_ARRAY:
		ms["object_npcs"] = []
	if not ms.has("substeps") or typeof(ms["substeps"]) != TYPE_ARRAY:
		ms["substeps"] = []
	for s in ms["substeps"]:
		if typeof(s) == TYPE_DICTIONARY:
			ensure_substep_defaults(s)
	return ms


static func ensure_v205_structure(seq: Dictionary) -> Array:
	## Garantiert die v2.0.5-Struktur (main_steps -> substeps) und migriert ältere flache „steps“ automatisch!
	if seq.is_empty():
		return []
	if not seq.has("main_steps") or typeof(seq["main_steps"]) != TYPE_ARRAY:
		seq["main_steps"] = []
	var main_steps: Array = seq["main_steps"]
	var legacy_steps: Array = seq.get("steps", []) if typeof(seq.get("steps", [])) == TYPE_ARRAY else []

	if main_steps.is_empty() and not legacy_steps.is_empty():
		# Einmalige verlustfreie Übernahme alter flacher Schritte in Hauptschritte
		var seq_music := str(seq.get("music_file", "")).strip_edges()
		for i in range(legacy_steps.size()):
			var ls: Variant = legacy_steps[i]
			if typeof(ls) != TYPE_DICTIONARY:
				continue
			var d: Dictionary = ls
			var ms := create_default_main_step("Szene %d" % (i + 1), str(d.get("image", "")))
			ms["change_room_id"] = str(d.get("change_room_id", ""))
			var step_music := str(d.get("music_file", "")).strip_edges()
			if i == 0 and not seq_music.is_empty() and step_music.is_empty():
				step_music = seq_music
			if not step_music.is_empty():
				ms["audio_tracks"]["music"] = {
					"action": "start_loop",
					"file": step_music,
					"loop": true,
					"volume_pct": 65,
				}
			var parts: Array = d.get("participants", [])
			for p in parts:
				if typeof(p) == TYPE_DICTIONARY:
					var pa: Array = p.get("position", [512.0, 580.0])
					ms["scene_characters"].append({
						"character_id": str(p.get("character_id", "")),
						"name": str(p.get("name", "Figur")),
						"start_pos": [float(pa[0]), float(pa[1])] if pa.size() >= 2 else [512.0, 580.0],
						"start_facing": str(p.get("facing", "front")),
					})
			var sub := create_default_substep(str(d.get("text", "")))
			sub["show_text_bar"] = bool(d.get("show_text_bar", true))
			sub["font_id"] = str(d.get("font_id", FontManager.DEFAULT_DIALOG_FONT_ID))
			sub["font_size"] = int(d.get("font_size", 22))
			sub["text_color"] = str(d.get("text_color", "#FFFFFF"))
			sub["outline_color"] = str(d.get("outline_color", "#000000"))
			sub["outline_size"] = int(d.get("outline_size", 3))
			if d.has("text_pos") and typeof(d["text_pos"]) == TYPE_ARRAY and (d["text_pos"] as Array).size() >= 2:
				sub["text_pos"] = d["text_pos"].duplicate()
			sub["voice_file"] = str(d.get("audio_file", ""))
			sub["advance_mode"] = str(d.get("advance_mode", "click"))
			sub["duration_sec"] = float(d.get("duration_sec", 4.0))
			ms["substeps"] = [sub]
			main_steps.append(ms)

	for i in range(main_steps.size()):
		if typeof(main_steps[i]) == TYPE_DICTIONARY:
			ensure_main_step_defaults(main_steps[i], i)
	return main_steps


static func sync_legacy_steps_mirror(seq: Dictionary) -> void:
	## Hält das alte „steps“-Feld als Spiegel synchron, damit ältere Prüfungen (z. B. steps.size()) weiter klappen.
	var main_steps := ensure_v205_structure(seq)
	var mirror: Array = []
	for ms in main_steps:
		if typeof(ms) != TYPE_DICTIONARY:
			continue
		var subs: Array = ms.get("substeps", [])
		if subs.is_empty():
			var st := create_default_step("")
			st["image"] = str(ms.get("image", ""))
			st["change_room_id"] = str(ms.get("change_room_id", ""))
			mirror.append(st)
		else:
			for sub in subs:
				if typeof(sub) != TYPE_DICTIONARY:
					continue
				var st := create_default_step(str(sub.get("text", "")))
				st["image"] = str(ms.get("image", ""))
				st["show_text_bar"] = bool(sub.get("show_text_bar", true))
				st["font_id"] = str(sub.get("font_id", FontManager.DEFAULT_DIALOG_FONT_ID))
				st["font_size"] = int(sub.get("font_size", 22))
				st["text_color"] = str(sub.get("text_color", "#FFFFFF"))
				st["outline_color"] = str(sub.get("outline_color", "#000000"))
				st["outline_size"] = int(sub.get("outline_size", 3))
				st["text_pos"] = (sub.get("text_pos", [512.0, 645.0]) as Array).duplicate()
				st["audio_file"] = str(sub.get("voice_file", ""))
				st["change_room_id"] = str(ms.get("change_room_id", ""))
				st["advance_mode"] = str(sub.get("advance_mode", "click"))
				st["duration_sec"] = float(sub.get("duration_sec", 4.0))
				mirror.append(st)
	seq["steps"] = mirror


static func ensure_story_data(bundle: Dictionary) -> Dictionary:
	if not bundle.has("story_sequences") or typeof(bundle["story_sequences"]) != TYPE_DICTIONARY:
		bundle["story_sequences"] = {}
	var ss: Dictionary = bundle["story_sequences"]
	if not ss.has("prologs") or typeof(ss["prologs"]) != TYPE_DICTIONARY:
		ss["prologs"] = {}
	if not ss.has("epilogs") or typeof(ss["epilogs"]) != TYPE_DICTIONARY:
		ss["epilogs"] = {}
	if not ss.has("named_cutscenes") or typeof(ss["named_cutscenes"]) != TYPE_DICTIONARY:
		ss["named_cutscenes"] = {}
	return ss


static func get_chapter_prolog(bundle: Dictionary, chapter_id: String = "chap_01") -> Dictionary:
	var ss := ensure_story_data(bundle)
	var cid := chapter_id if not chapter_id.is_empty() else "chap_01"
	if not ss["prologs"].has(cid):
		ss["prologs"][cid] = create_empty_sequence("prolog", "Prolog")
	return ss["prologs"][cid]


static func get_chapter_epilog(bundle: Dictionary, chapter_id: String = "chap_01") -> Dictionary:
	var ss := ensure_story_data(bundle)
	var cid := chapter_id if not chapter_id.is_empty() else "chap_01"
	if not ss["epilogs"].has(cid):
		ss["epilogs"][cid] = create_empty_sequence("epilog", "Epilog")
	return ss["epilogs"][cid]


static func get_named_cutscenes(bundle: Dictionary) -> Dictionary:
	return ensure_story_data(bundle)["named_cutscenes"]


static func create_named_cutscene(bundle: Dictionary, seq_name: String) -> Dictionary:
	var map := get_named_cutscenes(bundle)
	var clean := seq_name.strip_edges() if not seq_name.strip_edges().is_empty() else "Sequenz %d" % (map.size() + 1)
	var slug := IdGenerator.slugify(clean)
	var unique := slug
	var n := 2
	while map.has(unique):
		unique = "%s_%d" % [slug, n]
		n += 1
	var seq := create_empty_sequence("cutscene", clean)
	seq["id"] = unique
	var ms := create_default_main_step("Szene 1", "")
	ms["substeps"] = [create_default_substep("Die Figur betritt den Raum …")]
	seq["main_steps"].append(ms)
	sync_legacy_steps_mirror(seq)
	map[unique] = seq
	return seq


static func find_named_cutscene(bundle: Dictionary, seq_id: String) -> Dictionary:
	var map := get_named_cutscenes(bundle)
	return map.get(seq_id, {})


static func delete_named_cutscene(bundle: Dictionary, seq_id: String) -> bool:
	var map := get_named_cutscenes(bundle)
	if not map.has(seq_id):
		return false
	map.erase(seq_id)
	return true


# ------------------------------------------------------------------------------
# Hauptschritte & Unterschritte (v2.0.5 API)
# ------------------------------------------------------------------------------
static func add_main_step(seq: Dictionary, title: String = "", image_path: String = "") -> Dictionary:
	var main_steps := ensure_v205_structure(seq)
	var lbl := title.strip_edges() if not title.strip_edges().is_empty() else "Szene %d" % (main_steps.size() + 1)
	var ms := create_default_main_step(lbl, image_path)
	main_steps.append(ms)
	sync_legacy_steps_mirror(seq)
	return ms


static func move_main_step(seq: Dictionary, idx: int, delta: int) -> bool:
	var main_steps := ensure_v205_structure(seq)
	var target := idx + delta
	if idx < 0 or idx >= main_steps.size() or target < 0 or target >= main_steps.size():
		return false
	var item: Variant = main_steps[idx]
	main_steps.remove_at(idx)
	main_steps.insert(target, item)
	sync_legacy_steps_mirror(seq)
	return true


static func remove_main_step(seq: Dictionary, idx: int) -> bool:
	var main_steps := ensure_v205_structure(seq)
	if idx < 0 or idx >= main_steps.size():
		return false
	main_steps.remove_at(idx)
	sync_legacy_steps_mirror(seq)
	return true


static func add_substep(seq: Dictionary, main_idx: int, text: String = "Neuer Text …") -> Dictionary:
	var main_steps := ensure_v205_structure(seq)
	if main_idx < 0 or main_idx >= main_steps.size():
		return {}
	var ms: Dictionary = main_steps[main_idx]
	var sub := create_default_substep(text)
	(ms["substeps"] as Array).append(sub)
	sync_legacy_steps_mirror(seq)
	return sub


static func move_substep(seq: Dictionary, main_idx: int, sub_idx: int, delta: int) -> bool:
	var main_steps := ensure_v205_structure(seq)
	if main_idx < 0 or main_idx >= main_steps.size():
		return false
	var subs: Array = main_steps[main_idx].get("substeps", [])
	var target := sub_idx + delta
	if sub_idx < 0 or sub_idx >= subs.size() or target < 0 or target >= subs.size():
		return false
	var item: Variant = subs[sub_idx]
	subs.remove_at(sub_idx)
	subs.insert(target, item)
	sync_legacy_steps_mirror(seq)
	return true


static func remove_substep(seq: Dictionary, main_idx: int, sub_idx: int) -> bool:
	var main_steps := ensure_v205_structure(seq)
	if main_idx < 0 or main_idx >= main_steps.size():
		return false
	var subs: Array = main_steps[main_idx].get("substeps", [])
	if sub_idx < 0 or sub_idx >= subs.size():
		return false
	subs.remove_at(sub_idx)
	sync_legacy_steps_mirror(seq)
	return true


static func set_scene_character(main_step: Dictionary, char_id: String, char_name: String, start_pos: Vector2, start_facing: String = "front") -> Dictionary:
	if char_id.is_empty():
		return {}
	if not main_step.has("scene_characters") or typeof(main_step["scene_characters"]) != TYPE_ARRAY:
		main_step["scene_characters"] = []
	var chars: Array = main_step["scene_characters"]
	var clean_pos := [
		clampf(roundf(start_pos.x), ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X),
		clampf(roundf(start_pos.y), ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y),
	]
	var clean_fac := start_facing if start_facing in ["front", "back", "left", "right"] else "front"
	for c in chars:
		if typeof(c) == TYPE_DICTIONARY and str(c.get("character_id", "")) == char_id:
			c["name"] = char_name
			c["start_pos"] = clean_pos
			c["start_facing"] = clean_fac
			return c
	var entry := {
		"character_id": char_id,
		"name": char_name,
		"start_pos": clean_pos,
		"start_facing": clean_fac,
	}
	chars.append(entry)
	return entry


static func remove_scene_character(main_step: Dictionary, char_id: String) -> bool:
	var chars: Array = main_step.get("scene_characters", [])
	var removed := false
	for i in range(chars.size()):
		if typeof(chars[i]) == TYPE_DICTIONARY and str(chars[i].get("character_id", "")) == char_id:
			chars.remove_at(i)
			removed = true
			break
	if removed:
		for sub in main_step.get("substeps", []):
			if typeof(sub) == TYPE_DICTIONARY:
				if sub.has("actor_motions") and typeof(sub["actor_motions"]) == TYPE_DICTIONARY:
					(sub["actor_motions"] as Dictionary).erase(char_id)
				if str(sub.get("actor_character_id", "")) == char_id:
					sub["actor_character_id"] = ""
					sub["actor_action"] = "none"
	return removed


static func add_substep_character(sub: Dictionary, char_id: String, char_name: String, start_pos: Vector2, start_facing: String = "front") -> Dictionary:
	## Fügt eine Figur/einen NPC exklusiv ab DIESEM Unterschritt hinzu (ändert frühere Unterschritte NICHT!).
	ensure_substep_defaults(sub)
	if char_id.is_empty():
		return {}
	var clean_pos := [
		clampf(roundf(start_pos.x), ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X),
		clampf(roundf(start_pos.y), ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y),
	]
	var clean_fac := start_facing if start_facing in ["front", "back", "left", "right"] else "front"
	var rem: Array = sub["removed_characters"]
	rem.erase(char_id)
	var added: Array = sub["added_characters"]
	for c in added:
		if typeof(c) == TYPE_DICTIONARY and str(c.get("character_id", "")) == char_id:
			c["name"] = char_name
			c["start_pos"] = clean_pos
			c["start_facing"] = clean_fac
			sub["char_start_overrides"][char_id] = clean_pos.duplicate()
			sub["char_facing_overrides"][char_id] = clean_fac
			return c
	var entry := {
		"character_id": char_id,
		"name": char_name,
		"start_pos": clean_pos,
		"start_facing": clean_fac,
	}
	added.append(entry)
	sub["char_start_overrides"][char_id] = clean_pos.duplicate()
	sub["char_facing_overrides"][char_id] = clean_fac
	return entry


static func remove_substep_character(sub: Dictionary, char_id: String) -> void:
	## Entfernt eine Figur/einen NPC ab DIESEM Unterschritt – frühere Unterschritte (z. B. 1.1) bleiben 100 % unverändert!
	ensure_substep_defaults(sub)
	if char_id.is_empty():
		return
	var added: Array = sub["added_characters"]
	for i in range(added.size() - 1, -1, -1):
		if typeof(added[i]) == TYPE_DICTIONARY and str(added[i].get("character_id", "")) == char_id:
			added.remove_at(i)
	(sub["char_start_overrides"] as Dictionary).erase(char_id)
	(sub["char_facing_overrides"] as Dictionary).erase(char_id)
	if sub.has("actor_motions") and typeof(sub["actor_motions"]) == TYPE_DICTIONARY:
		(sub["actor_motions"] as Dictionary).erase(char_id)
	if str(sub.get("actor_character_id", "")) == char_id:
		sub["actor_character_id"] = ""
		sub["actor_action"] = "none"
	var rem: Array = sub["removed_characters"]
	if not (char_id in rem):
		rem.append(char_id)


static func set_substep_char_start_override(sub: Dictionary, char_id: String, new_pos: Vector2) -> void:
	## Speichert eine geänderte Startposition exklusiv in DIESEM Unterschritt (ändert frühere Unterschritte NICHT!).
	ensure_substep_defaults(sub)
	if char_id.is_empty():
		return
	var clean_pos := [
		clampf(roundf(new_pos.x), ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X),
		clampf(roundf(new_pos.y), ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y),
	]
	sub["char_start_overrides"][char_id] = clean_pos
	for c in sub["added_characters"]:
		if typeof(c) == TYPE_DICTIONARY and str(c.get("character_id", "")) == char_id:
			c["start_pos"] = clean_pos.duplicate()
			break


static func set_substep_char_facing_override(sub: Dictionary, char_id: String, facing: String) -> void:
	ensure_substep_defaults(sub)
	if char_id.is_empty():
		return
	var clean_fac := facing if facing in ["front", "back", "left", "right"] else "front"
	sub["char_facing_overrides"][char_id] = clean_fac
	for c in sub["added_characters"]:
		if typeof(c) == TYPE_DICTIONARY and str(c.get("character_id", "")) == char_id:
			c["start_facing"] = clean_fac
			break


static func resolve_characters_for_substep(seq: Dictionary, main_idx: int, sub_idx: int) -> Array[Dictionary]:
	## Liefert die exakt sichtbaren Figuren + ihre Startposition & Blickrichtung zu Beginn von (main_idx, sub_idx).
	## Erbt automatisch Endpositionen aus vorherigen Unterschritten, respektiert aber added/removed/overrides dieses Unterschritts!
	var main_steps := ensure_v205_structure(seq)
	if main_idx < 0 or main_idx >= main_steps.size():
		return []
	var ms: Dictionary = main_steps[main_idx]
	if sub_idx < 0:
		var raw_out: Array[Dictionary] = []
		for sc in ms.get("scene_characters", []):
			if typeof(sc) == TYPE_DICTIONARY:
				raw_out.append((sc as Dictionary).duplicate(true))
		return raw_out

	var flat := flatten_playback_steps(seq)
	var flat_idx := find_flat_index(flat, main_idx, sub_idx)
	var pre := compute_state_before_flat_index(seq, flat, flat_idx)
	var cmap: Dictionary = pre.get("characters", {})
	var subs: Array = ms.get("substeps", [])
	var cur_sub: Dictionary = subs[sub_idx] if sub_idx < subs.size() else {}
	if not cur_sub.is_empty():
		_apply_substep_char_entry_changes(cmap, cur_sub)

	var out: Array[Dictionary] = []
	for cid_k in cmap.keys():
		var cd: Dictionary = cmap[cid_k]
		if not bool(cd.get("visible", true)):
			continue
		var p: Vector2 = cd.get("pos", Vector2(512.0, 580.0))
		out.append({
			"character_id": str(cd.get("character_id", cid_k)),
			"name": str(cd.get("name", "Figur")),
			"start_pos": [p.x, p.y],
			"start_facing": str(cd.get("facing", "front")),
		})
	return out


static func _apply_substep_char_entry_changes(char_map: Dictionary, sub_or_flat: Dictionary) -> void:
	## Wendet added_characters, removed_characters, char_start_overrides & char_facing_overrides beim Eintritt eines Unterschritts an.
	for rc in sub_or_flat.get("removed_characters", []):
		var rcid := str(rc).strip_edges()
		if not rcid.is_empty():
			char_map.erase(rcid)

	for ac in sub_or_flat.get("added_characters", []):
		if typeof(ac) != TYPE_DICTIONARY:
			continue
		var acid := str((ac as Dictionary).get("character_id", "")).strip_edges()
		if acid.is_empty():
			continue
		var sp: Array = (ac as Dictionary).get("start_pos", [512.0, 580.0])
		char_map[acid] = {
			"character_id": acid,
			"name": str((ac as Dictionary).get("name", "Figur")),
			"pos": Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(512.0, 580.0),
			"facing": str((ac as Dictionary).get("start_facing", "front")),
			"is_walking": false,
			"visible": true,
			"alpha": 1.0,
			"fading_out": false,
		}

	var start_ov: Variant = sub_or_flat.get("char_start_overrides", {})
	if typeof(start_ov) == TYPE_DICTIONARY:
		for k in (start_ov as Dictionary).keys():
			var cid := str(k)
			var arr: Variant = (start_ov as Dictionary)[k]
			if char_map.has(cid) and typeof(arr) == TYPE_ARRAY and (arr as Array).size() >= 2:
				char_map[cid]["pos"] = Vector2(float((arr as Array)[0]), float((arr as Array)[1]))
				char_map[cid]["visible"] = true
				char_map[cid]["alpha"] = 1.0

	var fac_ov: Variant = sub_or_flat.get("char_facing_overrides", {})
	if typeof(fac_ov) == TYPE_DICTIONARY:
		for k in (fac_ov as Dictionary).keys():
			var cid := str(k)
			var f := str((fac_ov as Dictionary)[k])
			if char_map.has(cid) and f in ["front", "back", "left", "right"]:
				char_map[cid]["facing"] = f


static func get_substep_actor_motions(sub: Dictionary) -> Dictionary:
	## Liefert eine Map char_id -> eigenes Bewegungs-/Blick-/Wegpunkt-Dialog-Profil für ALLE Figuren dieses Unterschritts.
	var out: Dictionary = {}
	var raw_map: Variant = sub.get("actor_motions", {})
	if typeof(raw_map) == TYPE_DICTIONARY:
		for k in (raw_map as Dictionary).keys():
			var cid := str(k).strip_edges()
			var mv: Variant = (raw_map as Dictionary)[k]
			if cid.is_empty() or typeof(mv) != TYPE_DICTIONARY:
				continue
			var md: Dictionary = mv
			var act := str(md.get("action", "none"))
			if not (act in ["none", "stand_look", "walk_to"]):
				act = "none"
			var tp: Array = md.get("target_pos", [640.0, 580.0]) if typeof(md.get("target_pos", [])) == TYPE_ARRAY else [640.0, 580.0]
			var ar := str(md.get("after_reach", "stay"))
			if not (ar in ObjectNpcDocument.VALID_ACTOR_AFTER_REACH_IDS):
				ar = "stay"
			out[cid] = {
				"character_id": cid,
				"action": act,
				"facing": str(md.get("facing", "front")),
				"target_pos": [float(tp[0]), float(tp[1])] if tp.size() >= 2 else [640.0, 580.0],
				"walk_speed": maxf(20.0, float(md.get("walk_speed", 180.0))),
				"after_reach": ar,
				"path_profile": str(md.get("path_profile", "straight")),
				"waypoints": (md.get("waypoints", []) as Array).duplicate(true) if typeof(md.get("waypoints", [])) == TYPE_ARRAY else [],
				"point_dialogs": ObjectNpcDocument.normalize_point_dialogs(md.get("point_dialogs", {})),
				"start_delay_sec": maxf(0.0, float(md.get("start_delay_sec", 0.0))),
			}
	# Legacy-Fallback (falls ein Test oder eine alte JSON-Datei direkt actor_character_id / actor_action gesetzt hat)
	var legacy_aid := str(sub.get("actor_character_id", "")).strip_edges()
	var legacy_act := str(sub.get("actor_action", "none"))
	if not legacy_aid.is_empty() and legacy_act != "none" and not out.has(legacy_aid):
		var ltp: Array = sub.get("actor_target_pos", [640.0, 580.0]) if typeof(sub.get("actor_target_pos", [])) == TYPE_ARRAY else [640.0, 580.0]
		out[legacy_aid] = {
			"character_id": legacy_aid,
			"action": legacy_act,
			"facing": str(sub.get("actor_facing", "front")),
			"target_pos": [float(ltp[0]), float(ltp[1])] if ltp.size() >= 2 else [640.0, 580.0],
			"walk_speed": maxf(20.0, float(sub.get("actor_walk_speed", 180.0))),
			"after_reach": str(sub.get("actor_after_reach", "stay")),
			"path_profile": str(sub.get("actor_path_profile", "straight")),
			"waypoints": (sub.get("actor_waypoints", []) as Array).duplicate(true) if typeof(sub.get("actor_waypoints", [])) == TYPE_ARRAY else [],
			"point_dialogs": {},
			"start_delay_sec": 0.0,
		}
	return out


static func get_actor_motion(sub: Dictionary, char_id: String, default_start_pos: Vector2 = Vector2(512.0, 580.0)) -> Dictionary:
	## Liefert das eigene Bewegungs-Objekt genau einer Figur (oder einen frischen Standard-Vorschlag neben ihrem Startpunkt).
	var motions := get_substep_actor_motions(sub)
	if motions.has(char_id):
		return motions[char_id]
	var default_tx := clampf(roundf(default_start_pos.x + (150.0 if default_start_pos.x < 780.0 else -150.0)), 40.0, 984.0)
	var default_ty := clampf(roundf(default_start_pos.y), 40.0, 740.0)
	return {
		"character_id": char_id,
		"action": "none",
		"facing": "front",
		"target_pos": [default_tx, default_ty],
		"walk_speed": 180.0,
		"after_reach": "stay",
		"path_profile": "straight",
		"waypoints": [],
		"point_dialogs": {},
		"start_delay_sec": 0.0,
	}


static func set_actor_motion(sub: Dictionary, char_id: String, motion: Dictionary) -> Dictionary:
	## Speichert Aktion, eigenen Zielpunkt, eigenes Weg-Profil, Wegpunkt-Dialoge & Zielverhalten exklusiv für diese Figur.
	if char_id.is_empty():
		return {}
	if not sub.has("actor_motions") or typeof(sub["actor_motions"]) != TYPE_DICTIONARY:
		sub["actor_motions"] = {}
	var tp: Array = motion.get("target_pos", [640.0, 580.0]) if typeof(motion.get("target_pos", [])) == TYPE_ARRAY else [640.0, 580.0]
	var ar := str(motion.get("after_reach", "stay"))
	if not (ar in ObjectNpcDocument.VALID_ACTOR_AFTER_REACH_IDS):
		ar = "stay"
	var p_dialogs := ObjectNpcDocument.normalize_point_dialogs(motion.get("point_dialogs", {}))
	var clean := {
		"character_id": char_id,
		"action": str(motion.get("action", "none")) if str(motion.get("action", "none")) in ["none", "stand_look", "walk_to"] else "none",
		"facing": str(motion.get("facing", "front")) if str(motion.get("facing", "front")) in ["front", "back", "left", "right"] else "front",
		"target_pos": [
			clampf(roundf(float(tp[0])), ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X),
			clampf(roundf(float(tp[1])), ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y),
		] if tp.size() >= 2 else [640.0, 580.0],
		"walk_speed": maxf(20.0, float(motion.get("walk_speed", 180.0))),
		"after_reach": ar,
		"path_profile": str(motion.get("path_profile", "straight")),
		"waypoints": (motion.get("waypoints", []) as Array).duplicate(true) if typeof(motion.get("waypoints", [])) == TYPE_ARRAY else [],
		"point_dialogs": p_dialogs,
		"start_delay_sec": maxf(0.0, float(motion.get("start_delay_sec", 0.0))),
	}
	var amap: Dictionary = sub["actor_motions"]
	var has_content := (str(clean["action"]) != "none") or (not p_dialogs.is_empty())
	if not has_content:
		amap.erase(char_id)
	else:
		amap[char_id] = clean

	# Legacy-Felder für die primäre Figur sauber synchron halten (100 % abwärtskompatibel!)
	var cur_legacy := str(sub.get("actor_character_id", "")).strip_edges()
	if cur_legacy == char_id or (cur_legacy.is_empty() and str(clean["action"]) != "none"):
		if str(clean["action"]) == "none":
			if not amap.is_empty():
				var first_k := str(amap.keys()[0])
				var fm: Dictionary = amap[first_k]
				sub["actor_character_id"] = first_k
				sub["actor_action"] = str(fm["action"])
				sub["actor_facing"] = str(fm["facing"])
				sub["actor_target_pos"] = (fm["target_pos"] as Array).duplicate()
				sub["actor_walk_speed"] = float(fm["walk_speed"])
				sub["actor_after_reach"] = str(fm["after_reach"])
				sub["actor_path_profile"] = str(fm["path_profile"])
				sub["actor_waypoints"] = (fm["waypoints"] as Array).duplicate(true)
			else:
				sub["actor_character_id"] = ""
				sub["actor_action"] = "none"
		else:
			sub["actor_character_id"] = char_id
			sub["actor_action"] = str(clean["action"])
			sub["actor_facing"] = str(clean["facing"])
			sub["actor_target_pos"] = (clean["target_pos"] as Array).duplicate()
			sub["actor_walk_speed"] = float(clean["walk_speed"])
			sub["actor_after_reach"] = str(clean["after_reach"])
			sub["actor_path_profile"] = str(clean["path_profile"])
			sub["actor_waypoints"] = (clean["waypoints"] as Array).duplicate(true)
	return clean


static func add_object_npc_to_main_step(main_step: Dictionary, obj_npc: Dictionary) -> Dictionary:
	if not main_step.has("object_npcs") or typeof(main_step["object_npcs"]) != TYPE_ARRAY:
		main_step["object_npcs"] = []
	ObjectNpcDocument.ensure_defaults(obj_npc)
	(main_step["object_npcs"] as Array).append(obj_npc)
	return obj_npc


static func add_object_npc_to_substep(substep: Dictionary, obj_npc: Dictionary) -> Dictionary:
	if not substep.has("object_npcs") or typeof(substep["object_npcs"]) != TYPE_ARRAY:
		substep["object_npcs"] = []
	ObjectNpcDocument.ensure_defaults(obj_npc)
	(substep["object_npcs"] as Array).append(obj_npc)
	return obj_npc


static func remove_object_npc_from_step(step_dict: Dictionary, obj_npc_id: String) -> bool:
	var arr: Variant = step_dict.get("object_npcs", [])
	if typeof(arr) != TYPE_ARRAY:
		return false
	for i in range((arr as Array).size()):
		if typeof(arr[i]) == TYPE_DICTIONARY and str(arr[i].get("id", "")) == obj_npc_id:
			(arr as Array).remove_at(i)
			return true
	return false


# ------------------------------------------------------------------------------
# Legacy API (erhält Kompatibilität mit allen bestehenden Tests [40]–[43]!)
# ------------------------------------------------------------------------------
static func add_step(seq: Dictionary, text: String = "Neue Textzeile") -> Dictionary:
	if not seq.has("steps") or typeof(seq["steps"]) != TYPE_ARRAY:
		seq["steps"] = []
	var st := create_default_step(text)
	seq["steps"].append(st)
	# Falls bereits main_steps aktiv sind, ebenfalls als neuen Hauptschritt anhängen
	if seq.has("main_steps") and typeof(seq["main_steps"]) == TYPE_ARRAY and not (seq["main_steps"] as Array).is_empty():
		var ms := create_default_main_step("Szene %d" % ((seq["main_steps"] as Array).size() + 1), "")
		ms["substeps"] = [create_default_substep(text)]
		(seq["main_steps"] as Array).append(ms)
	return st


static func move_step(seq: Dictionary, idx: int, delta: int) -> bool:
	var steps: Array = seq.get("steps", [])
	var target := idx + delta
	if idx < 0 or idx >= steps.size() or target < 0 or target >= steps.size():
		return false
	var item: Variant = steps[idx]
	steps.remove_at(idx)
	steps.insert(target, item)
	return true


static func remove_step(seq: Dictionary, idx: int) -> bool:
	var steps: Array = seq.get("steps", [])
	if idx < 0 or idx >= steps.size():
		return false
	steps.remove_at(idx)
	return true


# ------------------------------------------------------------------------------
# Abspiel-Aufbereitung & Zustands-Berechnung für „Nur gewählten Abschnitt testen“
# ------------------------------------------------------------------------------
static func flatten_playback_steps(seq: Dictionary) -> Array[Dictionary]:
	## Wandelt alle Haupt- und Unterschritte in eine flache Abspielliste um.
	var copy: Dictionary = seq.duplicate(true)
	var main_steps := ensure_v205_structure(copy)
	var out: Array[Dictionary] = []

	for mi in range(main_steps.size()):
		var ms: Dictionary = main_steps[mi]
		var subs: Array = ms.get("substeps", [])
		var fade_black := bool(ms.get("fade_with_black_bmp", false)) and (mi + 1 < main_steps.size())
		if subs.is_empty():
			var empty_sub := create_default_substep("")
			empty_sub["show_text_bar"] = false
			out.append(_make_flat_entry(ms, empty_sub, mi, 0, true, fade_black))
		else:
			for si in range(subs.size()):
				var sub: Dictionary = subs[si]
				var is_first := (si == 0)
				var is_last := (si == subs.size() - 1)
				out.append(_make_flat_entry(ms, sub, mi, si, is_first, is_last and fade_black))
	return out


static func _make_flat_entry(
	ms: Dictionary,
	sub: Dictionary,
	main_idx: int,
	sub_idx: int,
	is_first_in_main: bool,
	fade_after: bool
) -> Dictionary:
	return {
		"main_idx": main_idx,
		"sub_idx": sub_idx,
		"main_title": str(ms.get("title", "Szene %d" % (main_idx + 1))),
		"image": str(ms.get("image", "")),
		"change_room_id": str(ms.get("change_room_id", "")) if is_first_in_main else "",
		"scene_characters": (ms.get("scene_characters", []) as Array).duplicate(true),
		"main_object_npcs": (ms.get("object_npcs", []) as Array).duplicate(true),
		"sub_object_npcs": (sub.get("object_npcs", []) as Array).duplicate(true),
		"object_npc_controls": normalize_object_npc_controls(sub.get("object_npc_controls", [])),
		"is_first_in_main": is_first_in_main,
		"fade_after_this_step": fade_after,
		"main_audio_tracks": (ms.get("audio_tracks", create_default_audio_tracks()) as Dictionary).duplicate(true),
		"sub_audio_tracks": (sub.get("audio_tracks", create_default_audio_tracks()) as Dictionary).duplicate(true),
		"speaker_character_id": str(sub.get("speaker_character_id", "")),
		"text": str(sub.get("text", "")),
		"text_pos": (sub.get("text_pos", [512.0, 645.0]) as Array).duplicate(),
		"text_width": float(sub.get("text_width", 680.0)),
		"show_text_bar": bool(sub.get("show_text_bar", true)),
		"font_id": str(sub.get("font_id", FontManager.DEFAULT_DIALOG_FONT_ID)),
		"font_size": int(sub.get("font_size", 22)),
		"text_color": str(sub.get("text_color", "#FFFFFF")),
		"outline_color": str(sub.get("outline_color", "#000000")),
		"outline_size": int(sub.get("outline_size", 3)),
		"free_texts": normalize_free_scene_texts(sub.get("free_texts", [])),
		"actor_character_id": str(sub.get("actor_character_id", "")),
		"actor_action": str(sub.get("actor_action", "none")),
		"actor_facing": str(sub.get("actor_facing", "front")),
		"actor_target_pos": (sub.get("actor_target_pos", [640.0, 580.0]) as Array).duplicate(),
		"actor_walk_speed": maxf(20.0, float(sub.get("actor_walk_speed", 180.0))),
		"actor_after_reach": str(sub.get("actor_after_reach", "stay")),
		"actor_path_profile": str(sub.get("actor_path_profile", "straight")),
		"actor_waypoints": (sub.get("actor_waypoints", []) as Array).duplicate(true),
		"actor_motions": get_substep_actor_motions(sub).duplicate(true),
		"added_characters": (sub.get("added_characters", []) as Array).duplicate(true),
		"removed_characters": (sub.get("removed_characters", []) as Array).duplicate(true),
		"char_start_overrides": (sub.get("char_start_overrides", {}) as Dictionary).duplicate(true),
		"char_facing_overrides": (sub.get("char_facing_overrides", {}) as Dictionary).duplicate(true),
		"voice_file": str(sub.get("voice_file", "")),
		"voice_volume_pct": clampi(int(sub.get("voice_volume_pct", 100)), 0, 150),
		"advance_mode": str(sub.get("advance_mode", "click")),
		"duration_sec": maxf(0.2, float(sub.get("duration_sec", 4.0))),
	}


static func find_flat_index(flat_steps: Array[Dictionary], main_idx: int, sub_idx: int = 0) -> int:
	if flat_steps.is_empty():
		return -1
	var target_sub := maxi(0, sub_idx)
	for i in range(flat_steps.size()):
		var f := flat_steps[i]
		if int(f["main_idx"]) == main_idx and int(f["sub_idx"]) == target_sub:
			return i
	# Fallback: erster Eintrag des Hauptschritts
	for i in range(flat_steps.size()):
		if int(flat_steps[i]["main_idx"]) == main_idx:
			return i
	return 0


static func apply_audio_tracks_to_state(state_tracks: Dictionary, delta_tracks: Dictionary) -> void:
	for tid in AUDIO_TRACK_IDS:
		if not delta_tracks.has(tid) or typeof(delta_tracks[tid]) != TYPE_DICTIONARY:
			continue
		var cmd: Dictionary = delta_tracks[tid]
		var act := str(cmd.get("action", "keep"))
		var def_vol: int = int(AUDIO_TRACK_META[tid]["default_volume_pct"])
		if not state_tracks.has(tid):
			state_tracks[tid] = {"playing": false, "file": "", "loop": true, "volume_pct": def_vol}
		if act == "stop":
			state_tracks[tid]["playing"] = false
			state_tracks[tid]["file"] = ""
		elif act == "start_loop" or act == "start_once":
			var fpath := str(cmd.get("file", "")).strip_edges()
			if not fpath.is_empty():
				state_tracks[tid]["playing"] = true
				state_tracks[tid]["file"] = fpath
				state_tracks[tid]["loop"] = (act == "start_loop")
				state_tracks[tid]["volume_pct"] = clampi(int(cmd.get("volume_pct", def_vol)), 0, 150)


static func compute_facing_from_delta(delta: Vector2, fallback: String = "front") -> String:
	if delta.length_squared() < 1.0:
		return fallback
	if absf(delta.x) >= absf(delta.y):
		return "right" if delta.x >= 0.0 else "left"
	return "front" if delta.y >= 0.0 else "back"


static func compute_state_before_flat_index(seq: Dictionary, flat_steps: Array[Dictionary], target_flat_idx: int) -> Dictionary:
	## Berechnet deterministisch:
	## 1. Alle 3 aktiven Hintergrund-Audiospuren (Musik, Umgebung, Tier/Natur) bis vor target_flat_idx
	## 2. Exakte Figuren-Positionen & Blickrichtungen im Ziel-Hauptschritt aus allen vorherigen Unterschritten
	##    (inkl. added_characters, removed_characters, char_start_overrides & Aus-dem-Bildschirmrand-Laufen!)
	## 3. Durchlaufende ObjektNPCs (persist_across_substeps = true, z. B. Schneeflocken aus 2.3 -> 2.4)!
	var audio_state := {
		"music": {"playing": false, "file": "", "loop": true, "volume_pct": 65},
		"ambient": {"playing": false, "file": "", "loop": true, "volume_pct": 45},
		"nature": {"playing": false, "file": "", "loop": true, "volume_pct": 45},
	}
	var legacy_music := str(seq.get("music_file", "")).strip_edges()
	if not legacy_music.is_empty():
		audio_state["music"] = {"playing": true, "file": legacy_music, "loop": true, "volume_pct": 65}

	if flat_steps.is_empty() or target_flat_idx < 0:
		return {"audio_tracks": audio_state, "characters": {}, "persistent_object_npcs": []}

	var clamped_idx := clampi(target_flat_idx, 0, flat_steps.size() - 1)
	var target_main_idx := int(flat_steps[clamped_idx]["main_idx"])

	# 1. Audio-Spuren über alle Schritte VOR target_flat_idx nachvollziehen
	for i in range(clamped_idx):
		var fs := flat_steps[i]
		if bool(fs.get("is_first_in_main", false)):
			apply_audio_tracks_to_state(audio_state, fs.get("main_audio_tracks", {}))
		apply_audio_tracks_to_state(audio_state, fs.get("sub_audio_tracks", {}))

	# 2. Figuren-Startpunkte des Ziel-Hauptschritts laden & alle vorherigen Unterschritte DIESES Hauptschritts simulieren
	var char_map: Dictionary = {}
	var persistent_onpcs: Array = []
	var target_entry := flat_steps[clamped_idx]
	for sc in target_entry.get("scene_characters", []):
		if typeof(sc) != TYPE_DICTIONARY:
			continue
		var cid := str(sc.get("character_id", ""))
		if cid.is_empty():
			continue
		var sp: Array = sc.get("start_pos", [512.0, 580.0])
		char_map[cid] = {
			"character_id": cid,
			"name": str(sc.get("name", "Figur")),
			"pos": Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(512.0, 580.0),
			"facing": str(sc.get("start_facing", "front")),
			"is_walking": false,
			"visible": true,
			"alpha": 1.0,
			"fading_out": false,
		}

	for i in range(clamped_idx):
		var fs := flat_steps[i]
		if int(fs["main_idx"]) != target_main_idx:
			continue
		_apply_substep_char_entry_changes(char_map, fs)
		# Durchlaufende ObjektNPCs (z. B. Schneeflocken in 2.3 -> 2.4) vormerken
		for so in fs.get("sub_object_npcs", []):
			if typeof(so) == TYPE_DICTIONARY and bool((so as Dictionary).get("persist_across_substeps", false)):
				persistent_onpcs.append((so as Dictionary).duplicate(true))
		var motions := get_substep_actor_motions(fs)
		for aid_k in motions.keys():
			var aid := str(aid_k)
			if aid.is_empty() or not char_map.has(aid):
				continue
			var md: Dictionary = motions[aid_k]
			var act := str(md.get("action", "none"))
			var pmap: Dictionary = md.get("point_dialogs", {})
			if act == "stand_look":
				char_map[aid]["facing"] = str(md.get("facing", "front"))
				char_map[aid]["visible"] = true
				char_map[aid]["alpha"] = 1.0
				if pmap.has("start") and not (pmap["start"] as Array).is_empty():
					var last_s: Dictionary = (pmap["start"] as Array)[-1]
					char_map[aid]["facing"] = str(last_s.get("facing", char_map[aid]["facing"]))
			elif act == "walk_to":
				var tp: Array = md.get("target_pos", [640.0, 580.0])
				var target_v := Vector2(float(tp[0]), float(tp[1])) if tp.size() >= 2 else Vector2(640.0, 580.0)
				var old_v: Vector2 = char_map[aid]["pos"]
				char_map[aid]["facing"] = compute_facing_from_delta(target_v - old_v, str(char_map[aid]["facing"]))
				char_map[aid]["pos"] = target_v
				if pmap.has("target") and not (pmap["target"] as Array).is_empty():
					var last_t: Dictionary = (pmap["target"] as Array)[-1]
					char_map[aid]["facing"] = str(last_t.get("facing", char_map[aid]["facing"]))
				var ar := str(md.get("after_reach", "stay"))
				if ar == "hide_at_target" or ar == "fade_out_at_target" or ObjectNpcDocument.is_offscreen_exit_mode(ar):
					char_map[aid]["visible"] = false
					char_map[aid]["alpha"] = 0.0
				else:
					char_map[aid]["visible"] = true
					char_map[aid]["alpha"] = 1.0

	return {
		"audio_tracks": audio_state,
		"characters": char_map,
		"persistent_object_npcs": persistent_onpcs,
	}


static func resolve_black_bmp_path(bundle: Dictionary) -> String:
	## Sucht Black.bmp (groß/klein) im Projektordner oder assets/backgrounds; leer = schwarze 1024x768-Fallback-Fläche.
	var candidates := [
		"Black.bmp",
		"black.bmp",
		"assets/backgrounds/Black.bmp",
		"assets/backgrounds/black.bmp",
		"assets/Black.bmp",
		"assets/black.bmp",
		"assets/ui/Black.bmp",
		"assets/ui/black.bmp",
	]
	var pdir := str(bundle.get("project_dir", "")).strip_edges()
	var pak_reader: Variant = bundle.get("_pak_reader", null)
	for rel in candidates:
		if not pdir.is_empty() and FileAccess.file_exists(pdir.path_join(rel)):
			return rel
		if pak_reader != null and pak_reader.has_file(rel):
			return rel
	return ""
