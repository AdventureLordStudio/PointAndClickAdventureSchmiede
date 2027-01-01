class_name AdventureStageView
extends Control

## Spielbare 2D-Adventure-Bühne (Stufe 8 Testmodus & Stufe 9 eigenständiger Player).
## Rendert den aktuellen Raum aus AdventureSession:
## - verzerrungsfreie 4:3/16:9-Skalierung (logische Raumgröße)
## - Hintergrundbild, sichtbare Raumobjekte & Tiefensortierung (baseline_y / z_index)
## - Spielfigur & NPCs (inkl. Blickrichtung & Animationen)
## - Verlorene/sichtbare Gegenstände + Dunkelheits-Effekt
## - Aktiver Dialog (Sprecherfarbe, Sprechblase/Textlabel) & Sequenz-Fade
## - Mausklicks zum Laufen (A*) oder Ausführen der gewählten Aktion

signal stage_clicked(logical_pos: Vector2, hit_target_id: String, hit_kind: String)

var session: AdventureSession = null
var active_verb: String = "walk"
var show_debug_hotspots: bool = false
var _texture_cache: Dictionary = {} # rel_path -> ImageTexture
var _hover_screen_pos: Vector2 = Vector2(-1000, -1000)
var _hover_tooltip: String = ""
var _drawn_head_top_y: Dictionary = {} # char_id -> screen Y Oberkante Kopf (oder Name-über-Kopf)
var _drawn_onpc_top_y: Dictionary = {} # onpc_id -> screen Y Oberkante ObjektNPC
var _anim_clock_sec: float = 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func bind_session(p_session: AdventureSession) -> void:
	session = p_session
	_texture_cache.clear()
	_idle_runtime.clear()
	_drawn_head_top_y.clear()
	_drawn_onpc_top_y.clear()
	_anim_clock_sec = 0.0
	_hover_tooltip = ""
	queue_redraw()


func _process(delta: float) -> void:
	if session != null and session.is_active:
		_anim_clock_sec += delta
		session.advance(delta)
		_tick_idle_behaviors(delta)
		queue_redraw()


func _tick_idle_behaviors(delta: float) -> void:
	if session == null or not session.is_active:
		return
	var hero := CharacterDocument.find_main_hero(session.bundle)
	if not hero.is_empty():
		var hero_busy := session.mover.is_moving or session.dialog_runner.is_active or session.is_story_sequence_active()
		_advance_idle_for_character(str(hero["id"]), hero, delta, hero_busy)
	var room := session.get_current_room()
	for npc in RoomDocument.get_npcs(room):
		if typeof(npc) == TYPE_DICTIONARY:
			var ncid := str(npc.get("character_id", ""))
			if not ncid.is_empty():
				var nch := CharacterDocument.find_character(session.bundle, ncid)
				if not nch.is_empty():
					_advance_idle_for_character(ncid, nch, delta, session.dialog_runner.is_active)


func capture_stage_thumbnail(thumb_w: int = 96, thumb_h: int = 72) -> Image:
	## Erstellt ein kleines Vorschaubild der aktuellen Kulisse für den Speicherplatz.
	if session == null or not session.is_active:
		return null
	var room := session.get_current_room()
	var active_variant := session.get_active_background_variant_id()
	var active_rstate := session.get_active_room_state_key()
	var bg_rel := RoomDocument.resolve_background_image(room, active_variant)
	if active_variant == "default" and active_rstate != "A":
		bg_rel = RoomDocument.get_state_background(room, active_rstate)
	var tex := _load_tex(bg_rel)
	var img: Image
	if tex != null and tex.get_image() != null:
		img = tex.get_image().duplicate()
		img.resize(thumb_w, thumb_h, Image.INTERPOLATE_BILINEAR)
	else:
		img = Image.create(thumb_w, thumb_h, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.14, 0.19, 0.27, 1.0))
	return img


func _gui_input(event: InputEvent) -> void:
	if session == null or not session.is_active:
		return
	if event is InputEventMouseMotion:
		_hover_screen_pos = event.position
		var lpos_m := _screen_to_logical(event.position)
		if lpos_m.x >= 0.0:
			_hover_tooltip = get_tooltip_at_logical_pos(lpos_m)
		else:
			_hover_tooltip = ""
		queue_redraw()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		if session.is_story_sequence_active():
			var st := session.get_current_story_step()
			if str(st.get("advance_mode", "click")) != "timer":
				session.advance_story_sequence()
				queue_redraw()
			return
		if session.dialog_runner.is_active:
			session.advance_dialog()
			queue_redraw()
			return
		var lpos := _screen_to_logical(event.position)
		if lpos.x < 0.0:
			return
		var hit := _hit_test(lpos)
		stage_clicked.emit(lpos, str(hit["id"]), str(hit["kind"]))
		queue_redraw()


func _get_character_name_display_mode() -> String:
	if session == null or session.bundle.is_empty():
		return "hover_tooltip"
	var st := UiStyleDocument.get_active_style(session.bundle)
	var m := str(st.get("character_name_display_mode", "hover_tooltip"))
	return m if m in ["hover_tooltip", "above_head", "hidden"] else "hover_tooltip"


func _compute_character_logical_rect(cid: String, lpos: Vector2, facing: String = "front") -> Rect2:
	var ch := CharacterDocument.find_character(session.bundle, cid) if (session != null and not cid.is_empty()) else {}
	if ch.is_empty() and session != null:
		ch = CharacterDocument.find_main_hero(session.bundle)
	var char_scale := clampf(float(ch.get("scale", 1.0)), 0.1, 5.0) if not ch.is_empty() else 1.0
	var gflags: Dictionary = session.save_data.get("global_state", {}).get("flags", {}) if session != null else {}
	var fp := CharacterDocument.get_frame_path_for_visual_state(ch, "idle_" + facing, 0.0, gflags) if not ch.is_empty() else ""
	var tex: ImageTexture = _load_tex(fp) if not fp.is_empty() else null
	var w := maxf(48.0, 34.0 * char_scale)
	var h := maxf(74.0, 74.0 * char_scale)
	if tex != null:
		w = maxf(44.0, float(tex.get_width()) * char_scale)
		h = maxf(64.0, float(tex.get_height()) * char_scale)
	return Rect2(lpos.x - w * 0.5, lpos.y - h, w, h)


func get_tooltip_at_logical_pos(lpos: Vector2) -> String:
	## Ermittelt den Schwebetext direkt oberhalb des Mauspfeils – in Kulissen UND in Prolog/Epilog/Zwischensequenzen!
	if session == null or not session.is_active:
		return ""
	var name_mode := _get_character_name_display_mode()

	# In Prolog / Epilog / Zwischensequenzen: Figuren & NPCs per Maus-Hover benennen (Standard: hover_tooltip!)
	if session.is_story_sequence_active():
		if name_mode != "hover_tooltip":
			return ""
		var story_chars: Array[Dictionary] = []
		for cid_k in session.story_characters.keys():
			var cd: Variant = session.story_characters[cid_k]
			if typeof(cd) == TYPE_DICTIONARY and bool(cd.get("visible", true)) and float(cd.get("alpha", 1.0)) > 0.05:
				story_chars.append(cd)
		# Vorne stehende Figuren (höheres Y) zuerst prüfen
		story_chars.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return (a.get("pos", Vector2.ZERO) as Vector2).y > (b.get("pos", Vector2.ZERO) as Vector2).y
		)
		for cd in story_chars:
			var cid := str(cd.get("character_id", ""))
			var cpos: Vector2 = cd.get("pos", Vector2(512.0, 580.0))
			var cfac := str(cd.get("facing", "front"))
			if _compute_character_logical_rect(cid, cpos, cfac).grow(6.0).has_point(lpos):
				var nm := str(cd.get("name", "")).strip_edges()
				if nm.is_empty():
					var ch := CharacterDocument.find_character(session.bundle, cid)
					nm = str(ch.get("name", "Figur"))
				return nm
		return ""

	var hit := _hit_test(lpos)
	var hid := str(hit.get("id", ""))
	var hkind := str(hit.get("kind", ""))
	if not hid.is_empty():
		match hkind:
			"exit":
				var ex := RoomDocument.find_exit(session.get_current_room(), hid)
				return str(ex.get("name", hid))
			"item":
				var it := ItemDocument.find_item(session.bundle, hid)
				return str(it.get("name", hid))
			"npc":
				if name_mode == "hidden":
					return ""
				var rnpc := RoomDocument.find_npc(session.get_current_room(), hid)
				if not rnpc.is_empty():
					return str(rnpc.get("name", hid))
				var ch := CharacterDocument.find_character(session.bundle, hid)
				return str(ch.get("name", hid))
			"object":
				var obj := RoomDocument.find_object(session.get_current_room(), hid)
				var tt := str(obj.get("tooltip_text", "")).strip_edges()
				return tt if not tt.is_empty() else str(obj.get("name", ""))
			"object_npc":
				for rt in session.room_object_npcs:
					if typeof(rt) == TYPE_DICTIONARY and str(rt.get("id", "")) == hid:
						return str(rt.get("name", hid))

	# In normalen Kulissen auch die Spielfigur (Hauptcharakter) per Maus-Tooltip benennen!
	if name_mode == "hover_tooltip":
		var pid := str(session.save_data.get("player", {}).get("character_id", "char_hauptfigur"))
		var ppos := session.mover.position
		if _compute_character_logical_rect(pid, ppos, session.mover.facing).grow(6.0).has_point(lpos):
			var pch := CharacterDocument.find_character(session.bundle, pid)
			if pch.is_empty():
				pch = CharacterDocument.find_main_hero(session.bundle)
			return str(pch.get("name", "Hauptfigur"))
	return ""


func _is_room_npc_visible(npc: Dictionary) -> bool:
	var vc: Dictionary = npc.get("visible_condition", {})
	var mode := str(vc.get("mode", "always"))
	var flag_name := str(vc.get("flag_name", "")).strip_edges()
	if mode == "always" or flag_name.is_empty():
		return true
	var flags: Dictionary = session.save_data.get("global_state", {}).get("flags", {})
	var flag_on := bool(flags.get(flag_name, false))
	if mode == "flag_true":
		return flag_on
	if mode == "flag_false":
		return not flag_on
	return true


func _draw() -> void:
	_drawn_head_top_y.clear()
	_drawn_onpc_top_y.clear()
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.06, 0.08, 1.0), true)
	if session == null or not session.is_active:
		var font := ThemeDB.fallback_font
		draw_string(
			font,
			Vector2(28, size.y * 0.5),
			"Klicke links auf „▶ Test starten“, um dein Adventure direkt hier zu spielen.",
			HORIZONTAL_ALIGNMENT_LEFT,
			size.x - 56,
			16,
			Color(0.65, 0.72, 0.80, 1.0)
		)
		return

	var room := session.get_current_room()
	var lsize := RoomDocument.get_logical_size(room)
	var rect := _compute_stage_rect(lsize)
	var scale_f := rect.size.x / maxf(1.0, float(lsize.x))

	# Raum-Hintergrund (Zustand A–H + aktive Hintergrund-Variante!)
	draw_rect(rect, Color(0.11, 0.14, 0.19, 1.0), true)
	var active_variant := session.get_active_background_variant_id()
	var active_rstate := session.get_active_room_state_key()
	var bg_rel := RoomDocument.resolve_background_image(room, active_variant)
	if active_variant == "default" and active_rstate != "A":
		bg_rel = RoomDocument.get_state_background(room, active_rstate)
	var bg_tex := _load_tex(bg_rel)
	if bg_tex != null:
		draw_texture_rect(bg_tex, rect, false)

	# Isolierter Raumzustand (streng nur dieser Raum & aktiver Kulissen-Zustand A–H!)
	var rstate: Dictionary = session.active_room_restore.get("room_state", {})
	var obj_states: Dictionary = rstate.get("object_states", {})
	var drawables: Array[Dictionary] = []

	# 1. Raumobjekte (gefiltert nach aktiver Variante & Zustand A–H!)
	for obj in room.get("objects", []):
		if typeof(obj) != TYPE_DICTIONARY:
			continue
		if not RoomDocument.is_object_active_for_variant(obj, active_variant):
			continue
		if not RoomDocument.is_active_in_room_state(obj, active_rstate):
			continue
		var oid := str(obj.get("id", ""))
		var vis := bool(obj.get("visible_by_default", true))
		var cur_state := int(obj.get("default_state", 0))
		if obj_states.has(oid):
			if obj_states[oid].has("visible"):
				vis = bool(obj_states[oid]["visible"])
			if obj_states[oid].has("state"):
				cur_state = int(obj_states[oid]["state"])
		if not vis:
			continue
		var st_tf := RoomDocument.get_entry_transform_for_state(obj, active_rstate)
		var pos_arr: Array = st_tf.get("position", obj.get("position", [0, 0]))
		var baseline := float(obj.get("baseline_y", float(pos_arr[1]) + 80.0))
		drawables.append({
			"kind": "object",
			"z": int(obj.get("z_index", 10)),
			"baseline": baseline,
			"state": cur_state,
			"state_key": active_rstate,
			"data": obj,
		})

	# 2. Sichtbare Gegenstände in diesem Raum (inkl. wiedergefundener verlorener Items!)
	var visible_items := InventoryService.get_visible_items_in_room(session.bundle, session.save_data, room)
	for raw_item in visible_items:
		var ist := InventoryService.get_item_state(session.bundle, session.save_data, str(raw_item["id"]))
		var pos_arr: Array = ist.get("position", [360, 500])
		var item_pos := Vector2(float(pos_arr[0]), float(pos_arr[1])) if pos_arr.size() >= 2 else Vector2(360, 500)
		drawables.append({
			"kind": "item",
			"z": 12,
			"baseline": item_pos.y,
			"data": {"item": raw_item, "position": item_pos},
		})

	# 3. NPCs in diesem Raum (v1.x placed_characters + v2.0 npcs mit Sichtbarkeits-Bedingung & Zustand A–H)
	var npc_states: Dictionary = session.save_data.get("global_state", {}).get("npc_states", {})
	for pc in room.get("placed_characters", []):
		if typeof(pc) != TYPE_DICTIONARY:
			continue
		var cid := str(pc.get("character_id", ""))
		var npc_vis := bool(pc.get("visible_by_default", true))
		if npc_states.has(cid) and npc_states[cid].has("visible"):
			npc_vis = bool(npc_states[cid]["visible"])
		if not npc_vis:
			continue
		var p_arr: Array = pc.get("position", [512, 540])
		var p_vec := Vector2(float(p_arr[0]), float(p_arr[1]))
		drawables.append({
			"kind": "npc",
			"z": 15,
			"baseline": p_vec.y,
			"data": {"character_id": cid, "position": p_vec, "facing": str(pc.get("facing", "front"))},
		})
	for npc in RoomDocument.get_npcs(room):
		if typeof(npc) != TYPE_DICTIONARY:
			continue
		if not RoomDocument.is_active_in_room_state(npc, active_rstate) or not _is_room_npc_visible(npc):
			continue
		var n_tf := RoomDocument.get_entry_transform_for_state(npc, active_rstate)
		var p_arr2: Array = n_tf.get("position", npc.get("position", [420, 540]))
		var p_vec2 := Vector2(float(p_arr2[0]), float(p_arr2[1]))
		drawables.append({
			"kind": "npc",
			"z": 15,
			"baseline": p_vec2.y,
			"data": {
				"character_id": str(npc.get("character_id", npc.get("id", ""))),
				"display_name": str(npc.get("name", "NPC")),
				"position": p_vec2,
				"facing": str(npc.get("facing", "front")),
			},
		})

	# 3b. ObjektNPCs in der Kulisse (fliegende Krähen, flatternde Vögel, weglaufende Hasen …)
	for rt_onpc in session.room_object_npcs:
		if typeof(rt_onpc) != TYPE_DICTIONARY or not bool(rt_onpc.get("visible", true)):
			continue
		var opos: Vector2 = rt_onpc.get("pos", Vector2(360.0, 220.0))
		drawables.append({
			"kind": "object_npc",
			"z": int(rt_onpc.get("layer_level", 4)) * 10,
			"baseline": opos.y,
			"data": rt_onpc,
		})

	# 4. Spielfigur
	var player_id := str(session.save_data.get("player", {}).get("character_id", "char_hauptfigur"))
	var player_pos := session.mover.position
	if session.cutscene_runner.is_running and session.cutscene_runner.character_states.has(player_id):
		player_pos = session.cutscene_runner.character_states[player_id]["position"]
	drawables.append({
		"kind": "player",
		"z": 15,
		"baseline": player_pos.y,
		"data": {"character_id": player_id, "position": player_pos, "facing": session.mover.facing},
	})

	drawables.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if absf(float(a["baseline"]) - float(b["baseline"])) > 1.0:
			return float(a["baseline"]) < float(b["baseline"])
		return int(a["z"]) < int(b["z"])
	)

	var font := ThemeDB.fallback_font
	for d in drawables:
		match str(d["kind"]):
			"object":
				_draw_room_object(d["data"], int(d.get("state", 0)), rect, scale_f, font, str(d.get("state_key", "A")))
			"item":
				_draw_room_item(d["data"], rect, scale_f, font)
			"object_npc":
				_draw_object_npc(d["data"], rect, scale_f, font)
			"npc", "player":
				_draw_character(d["data"], str(d["kind"]) == "player", rect, scale_f, font)

	# Dunkelheits-Schicht (falls Raum dunkel & nicht ausreichend beleuchtet)
	if bool(room.get("is_dark", false)):
		var req_light := int(room.get("required_light_level", 1))
		var cur_light := InventoryService.get_active_light_level(session.bundle, session.save_data)
		if cur_light < req_light:
			draw_rect(rect, Color(0.02, 0.02, 0.05, 0.78), true)
			draw_string(font, rect.position + Vector2(16, 28), "🌑 Stockdunkel – Lichtquelle benötigt!", HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 32, 14, Color(0.85, 0.88, 0.95))

	# Cutscene-Fade & kurze Schwarzblende (1024×768) bei Raumwechsel
	var fade_alpha := maxf(session.cutscene_runner.screen_fade_alpha, session.room_fade_alpha)
	if fade_alpha > 0.01:
		draw_rect(rect, Color(0.0, 0.0, 0.0, clampf(fade_alpha, 0.0, 1.0)), true)

	# Aktive v2.0–v2.1 Schritt-Sequenz (Prolog, Epilog oder einzelne Zwischensequenz)
	if session.is_story_sequence_active():
		_draw_story_sequence_overlay(rect, scale_f, font)
	# Aktive Dialogzeile oder Cutscene-Textlabel (immer strikt innerhalb der Szene!)
	elif session.dialog_runner.is_active:
		var line := session.dialog_runner.current_line_info
		var speaker_id := str(line.get("speaker_id", ""))
		var speaker_lpos := _find_speaker_logical_pos(speaker_id, player_id, player_pos, room)
		_draw_speech_overlay(
			rect,
			scale_f,
			speaker_lpos,
			str(line.get("text", "")),
			Color.html(str(line.get("text_color", "#FFE066"))),
			"Klick oder „Weiter“ für nächste Zeile",
			font,
			speaker_id,
			str(line.get("speaker_name", "")),
			str(line.get("font_id_override", ""))
		)
	elif not session.cutscene_runner.active_text_label.is_empty():
		var tinfo := session.cutscene_runner.active_text_label
		_draw_speech_overlay(rect, scale_f, player_pos, str(tinfo.get("text", "")), Color(1.0, 0.92, 0.65), "Zwischensequenz läuft …", font)
	elif session.phase == "game_completed":
		_draw_speech_overlay(rect, scale_f, player_pos, "🎉 Ende des Adventures erreicht!", Color(0.5, 0.95, 0.65), "Du kannst jederzeit einen anderen Kapitel-Test starten.", font)

	# Schwebetext / Tooltip direkt über dem Mauszeiger (Kulisse + Prolog/Epilog/Zwischensequenz!)
	var show_tt := not _hover_tooltip.is_empty() and (
		not session.is_action_bar_locked() or (session.is_story_sequence_active() and _get_character_name_display_mode() == "hover_tooltip")
	)
	if show_tt:
		_draw_hover_tooltip(rect, _hover_tooltip, font)

	# Rahmen
	draw_rect(rect, Color(0.28, 0.35, 0.45, 0.9), false, 2.0)


func _draw_hover_tooltip(stage_rect: Rect2, tip_text: String, fallback_font: Font) -> void:
	var ui_style := UiStyleDocument.get_active_style(session.bundle)
	var tt_font := FontManager.load_font(str(ui_style.get("ui_font_id", "")), session.bundle)
	if tt_font == null:
		tt_font = fallback_font
	var tt_fsize := 13
	var measured_w := tt_font.get_string_size(tip_text, HORIZONTAL_ALIGNMENT_LEFT, -1, tt_fsize).x
	var tw := clampf(measured_w + 20.0, 64.0, stage_rect.size.x - 16.0)
	var th := 26.0
	var tx := clampf(_hover_screen_pos.x - tw * 0.5, stage_rect.position.x + 6.0, stage_rect.end.x - tw - 6.0)
	var ty := clampf(_hover_screen_pos.y - th - 12.0, stage_rect.position.y + 6.0, stage_rect.end.y - th - 6.0)
	var tt_box := Rect2(tx, ty, tw, th)
	draw_rect(tt_box, Color.html(str(ui_style.get("tooltip_bg_color", "#FFF7CC"))), true)
	draw_rect(tt_box, Color.html(str(ui_style.get("tooltip_border_color", "#222222"))), false, 1.4)
	draw_string(tt_font, tt_box.position + Vector2(10, 18), tip_text, HORIZONTAL_ALIGNMENT_LEFT, tw - 16.0, tt_fsize, Color.html(str(ui_style.get("tooltip_text_color", "#111111"))))


func _draw_room_object(obj: Dictionary, current_state: int, stage_rect: Rect2, scale_f: float, font: Font, state_key: String = "A") -> void:
	var st_tf := RoomDocument.get_entry_transform_for_state(obj, state_key)
	var pos_arr: Array = st_tf.get("position", obj.get("position", [0, 0]))
	var sc_arr: Array = obj.get("scale", [1.0, 1.0])
	var pos := stage_rect.position + Vector2(float(pos_arr[0]), float(pos_arr[1])) * scale_f
	var opacity := clampf(float(obj.get("opacity", 1.0)), 0.0, 1.0)
	var img_rel := RoomDocument.resolve_object_image(obj, current_state)
	var tex := _load_tex(img_rel)
	if tex != null:
		var draw_size := Vector2(tex.get_width() * float(sc_arr[0]), tex.get_height() * float(sc_arr[1])) * scale_f
		draw_texture_rect(tex, Rect2(pos, draw_size), false, Color(1, 1, 1, opacity))
	elif show_debug_hotspots:
		# Nur im explizit eingeschalteten Testmodus-Debug sichtbar – im Spiel & Player IMMER unsichtbar!
		var lrect := _get_object_hit_rect(obj, state_key)
		var box := Rect2(stage_rect.position + lrect.position * scale_f, lrect.size * scale_f)
		draw_rect(box, Color(0.24, 0.52, 0.85, 0.22), true)
		draw_rect(box, Color(0.55, 0.78, 1.0, 0.75), false, 1.5)
		draw_string(font, box.position + Vector2(6, 18), str(obj.get("name", obj.get("id", ""))), HORIZONTAL_ALIGNMENT_LEFT, maxf(20.0, box.size.x - 10), 12, Color(0.92, 0.95, 1.0, 0.9))


func _draw_object_npc(rt: Dictionary, stage_rect: Rect2, scale_f: float, font: Font) -> void:
	if not bool(rt.get("visible", true)):
		return
	var alpha := clampf(float(rt.get("alpha", 1.0)), 0.0, 1.0)
	if alpha <= 0.005:
		return
	var oid := str(rt.get("id", ""))
	var lpos: Vector2 = rt.get("pos", Vector2(360.0, 220.0))
	var spos := stage_rect.position + lpos * scale_f
	var fpath := ObjectNpcDocument.get_current_frame_path(rt)
	var tex: ImageTexture = _load_tex(fpath) if not fpath.is_empty() else null
	var sc := clampf(float(rt.get("scale", 1.0)), 0.1, 5.0)
	if tex != null:
		var sw := float(tex.get_width()) * sc * scale_f
		var sh := float(tex.get_height()) * sc * scale_f
		var orect := Rect2(spos.x - sw * 0.5, spos.y - sh * 0.5, sw, sh)
		draw_texture_rect(tex, orect, false, Color(1, 1, 1, alpha))
		if not oid.is_empty():
			_drawn_onpc_top_y[oid] = orect.position.y
	else:
		var r := maxf(12.0, 20.0 * sc * scale_f)
		draw_circle(spos, r, Color(0.24, 0.78, 0.68, 0.88 * alpha))
		draw_arc(spos, r, 0.0, TAU, 24, Color(1.0, 1.0, 1.0, 0.9 * alpha), 1.6)
		if not oid.is_empty():
			_drawn_onpc_top_y[oid] = spos.y - r
		draw_string(font, spos + Vector2(-45, -r - 6), str(rt.get("name", "ObjektNPC")), HORIZONTAL_ALIGNMENT_CENTER, 90.0, 11, Color(0.88, 1.0, 0.95, alpha))


func _draw_room_item(entry: Dictionary, stage_rect: Rect2, scale_f: float, font: Font) -> void:
	var item: Dictionary = entry["item"]
	var lpos: Vector2 = entry["position"]
	var spos := stage_rect.position + lpos * scale_f
	var tex := _load_tex(str(item.get("scene_image", item.get("icon", ""))))
	if tex != null:
		var sz := Vector2(44, 44) * scale_f
		draw_texture_rect(tex, Rect2(spos - sz * 0.5, sz), false)
	else:
		draw_circle(spos, maxf(10.0, 14.0 * scale_f), Color(0.96, 0.76, 0.22, 0.9))
		draw_string(font, spos + Vector2(-30, -16), str(item.get("name", "")), HORIZONTAL_ALIGNMENT_LEFT, 120, 11, Color(1.0, 0.92, 0.5))


var _idle_runtime: Dictionary = {} # char_id -> {timer, active_anim, active_elapsed, last_id, seq_idx}


func _advance_idle_for_character(cid: String, ch: Dictionary, delta: float, is_busy: bool) -> String:
	if cid.is_empty() or ch.is_empty() or is_busy:
		if _idle_runtime.has(cid):
			_idle_runtime[cid]["active_anim"] = ""
			_idle_runtime[cid]["active_elapsed"] = 0.0
		return ""
	var defined := CharacterDocument.get_defined_idle_actions(ch)
	var ib: Dictionary = ch.get("idle_behavior", {})
	if defined.is_empty() or str(ib.get("mode", "random_no_repeat")) == "off":
		return ""
	if not _idle_runtime.has(cid):
		var min_i := maxf(1.0, float(ib.get("min_interval_sec", 4.0)))
		var max_i := maxf(min_i, float(ib.get("max_interval_sec", 9.0)))
		_idle_runtime[cid] = {
			"wait_left": randf_range(min_i, max_i),
			"active_anim": "",
			"active_elapsed": 0.0,
			"last_id": "",
			"seq_idx": -1,
		}
	var st: Dictionary = _idle_runtime[cid]
	var active_anim := str(st.get("active_anim", ""))
	if not active_anim.is_empty():
		var anim_def: Dictionary = ch.get("animations", {}).get(active_anim, {})
		var frames: Array = anim_def.get("frames", [])
		var dur_ms := maxf(16.0, float(anim_def.get("frame_duration_ms", 160)))
		var total_sec := maxf(0.25, (dur_ms / 1000.0) * float(maxi(1, frames.size())))
		st["active_elapsed"] = float(st.get("active_elapsed", 0.0)) + delta
		if float(st["active_elapsed"]) >= total_sec:
			st["active_anim"] = ""
			st["active_elapsed"] = 0.0
			var min_i2 := maxf(1.0, float(ib.get("min_interval_sec", 4.0)))
			var max_i2 := maxf(min_i2, float(ib.get("max_interval_sec", 9.0)))
			st["wait_left"] = randf_range(min_i2, max_i2)
			return ""
		return active_anim
	st["wait_left"] = float(st.get("wait_left", 4.0)) - delta
	if float(st["wait_left"]) <= 0.0:
		var pick := CharacterDocument.pick_next_idle_action(ch, str(st.get("last_id", "")), int(st.get("seq_idx", -1)))
		var picked_id := str(pick.get("anim_id", ""))
		if not picked_id.is_empty():
			st["active_anim"] = picked_id
			st["active_elapsed"] = 0.0
			st["last_id"] = picked_id
			st["seq_idx"] = int(pick.get("next_index", -1))
			return picked_id
	return ""


func _draw_character(info: Dictionary, is_player: bool, stage_rect: Rect2, scale_f: float, font: Font) -> void:
	if not bool(info.get("visible", true)):
		return
	var char_alpha := clampf(float(info.get("alpha", 1.0)), 0.0, 1.0)
	if char_alpha <= 0.005:
		return
	var cid := str(info.get("character_id", ""))
	var lpos: Vector2 = info.get("position", Vector2(512, 540))
	var spos := stage_rect.position + lpos * scale_f
	var ch := CharacterDocument.find_character(session.bundle, cid)
	if ch.is_empty() and is_player:
		ch = CharacterDocument.find_main_hero(session.bundle)
	var col := Color.html(str(ch.get("text_color", "#FFE066" if is_player else "#A7D8FF")))
	col.a *= char_alpha
	var label := str(info.get("display_name", "")).strip_edges()
	if label.is_empty():
		label = str(ch.get("name", cid))

	# Passende Animation inkl. Richtungs-Sprechen, Untätigkeit (1–6), Gestaltswechsel & sicherem Fallback auflösen
	var facing := str(info.get("facing", ch.get("default_facing", "front")))
	var anim_name := session.mover.current_animation if is_player else ("walk_" + facing if bool(info.get("is_moving", false)) else "idle_" + facing)
	var is_busy := (is_player and session.mover.is_moving) or session.dialog_runner.is_active or bool(info.get("is_moving", false))
	if bool(info.get("is_talking", false)) or (session.dialog_runner.is_active and str(session.dialog_runner.current_line_info.get("speaker_id", "")) == str(ch.get("id", cid))):
		anim_name = CharacterDocument.get_talk_animation_id(ch, facing)
	else:
		var idle_state: Dictionary = _idle_runtime.get(str(ch.get("id", cid)), {})
		var active_idle := str(idle_state.get("active_anim", ""))
		if not active_idle.is_empty() and not is_busy:
			anim_name = active_idle

	var anim_elapsed := _anim_clock_sec
	if info.has("anim_elapsed_sec"):
		anim_elapsed = float(info.get("anim_elapsed_sec", _anim_clock_sec))
	elif is_player and session.mover.is_moving:
		anim_elapsed = session.mover.anim_elapsed_sec
	if _idle_runtime.has(str(ch.get("id", cid))) and anim_name.begins_with("idle_action_"):
		anim_elapsed = float(_idle_runtime[str(ch.get("id", cid))].get("active_elapsed", 0.0))

	var gflags: Dictionary = session.save_data.get("global_state", {}).get("flags", {})
	var frame_path := CharacterDocument.get_frame_path_for_visual_state(ch, anim_name, anim_elapsed, gflags) if not ch.is_empty() else ""
	var sprite_tex: ImageTexture = _load_tex(frame_path) if not frame_path.is_empty() else null

	var char_scale := clampf(float(ch.get("scale", 1.0)), 0.1, 5.0)
	var name_off_x := float(ch.get("name_offset_x", 0.0)) * scale_f
	var name_off_y := float(ch.get("name_offset_y", -8.0)) * scale_f
	var label_box_w := 220.0
	var top_y := spos.y - maxf(36.0, 74.0 * scale_f)

	if sprite_tex != null:
		var sw := float(sprite_tex.get_width()) * char_scale * scale_f
		var sh := float(sprite_tex.get_height()) * char_scale * scale_f
		var draw_rect := Rect2(spos.x - sw * 0.5, spos.y - sh, sw, sh)
		draw_texture_rect(sprite_tex, draw_rect, false, Color(1, 1, 1, char_alpha))
		top_y = draw_rect.position.y
	else:
		var body_h := maxf(36.0, 74.0 * char_scale * scale_f)
		var body_w := maxf(20.0, 34.0 * char_scale * scale_f)
		var body_rect := Rect2(spos.x - body_w * 0.5, spos.y - body_h, body_w, body_h)
		draw_rect(body_rect, col.darkened(0.2), true)
		draw_rect(body_rect, Color(1, 1, 1, 0.85 * char_alpha), false, 1.8)
		top_y = body_rect.position.y

	var effective_top_y := top_y
	var name_mode := _get_character_name_display_mode()
	if name_mode == "above_head":
		# Name exakt zentriert über dem Kopf + per-Figur Feinjustierung (X/Y)
		var name_pos := Vector2(spos.x - label_box_w * 0.5 + name_off_x, top_y + name_off_y)
		draw_string_outline(font, name_pos, label, HORIZONTAL_ALIGNMENT_CENTER, label_box_w, 12, 3, Color(0, 0, 0, 0.9 * char_alpha))
		draw_string(font, name_pos, label, HORIZONTAL_ALIGNMENT_CENTER, label_box_w, 12, col)
		effective_top_y = minf(top_y, name_pos.y - 16.0)

	var canonical_cid := str(ch.get("id", cid))
	if not cid.is_empty():
		_drawn_head_top_y[cid] = effective_top_y
	if not canonical_cid.is_empty():
		_drawn_head_top_y[canonical_cid] = effective_top_y


func compute_character_head_top_y(
	speaker_id: String,
	speaker_lpos: Vector2,
	stage_rect: Rect2,
	scale_f: float,
	is_object_npc: bool = false
) -> float:
	if is_object_npc:
		if not speaker_id.is_empty() and _drawn_onpc_top_y.has(speaker_id):
			return float(_drawn_onpc_top_y[speaker_id])
		return stage_rect.position.y + (speaker_lpos.y - 48.0) * scale_f
	if not speaker_id.is_empty() and _drawn_head_top_y.has(speaker_id):
		return float(_drawn_head_top_y[speaker_id])
	var lrect := _compute_character_logical_rect(speaker_id, speaker_lpos, "front")
	var top_sy := stage_rect.position.y + lrect.position.y * scale_f
	if _get_character_name_display_mode() == "above_head":
		top_sy -= 24.0 * scale_f
	return top_sy


func compute_floating_dialog_rect(
	stage_rect: Rect2,
	anchor_screen_x: float,
	head_top_screen_y: float,
	box_w: float,
	box_h: float,
	scale_f: float = 1.0,
	bottom_safe_pad: float = 14.0
) -> Rect2:
	var margin := 12.0 * clampf(scale_f, 0.75, 1.5)
	var max_w := maxf(80.0, stage_rect.size.x - margin * 2.0)
	var max_h := maxf(32.0, stage_rect.size.y - margin - bottom_safe_pad)
	var w := minf(box_w, max_w)
	var h := minf(box_h, max_h)

	var gap := maxf(14.0, 18.0 * scale_f)
	var min_x := stage_rect.position.x + margin
	var max_x := maxf(min_x, stage_rect.end.x - w - margin)
	var min_y := stage_rect.position.y + margin
	var max_y := maxf(min_y, stage_rect.end.y - h - bottom_safe_pad)

	var bx := clampf(anchor_screen_x - w * 0.5, min_x, max_x)
	var desired_by := head_top_screen_y - gap - h
	var by := clampf(desired_by, min_y, max_y)

	# Falls die Figur sehr weit oben am Bildrand steht und über dem Kopf kein Platz mehr ist,
	# seitlich neben dem Kopf platzieren, statt den Kopf zu verdecken – immer strikt im Bild!
	if desired_by < min_y and (by + h) > (head_top_screen_y - 4.0):
		var side_offset := maxf(46.0, 56.0 * scale_f)
		var space_right := (stage_rect.end.x - margin) - (anchor_screen_x + side_offset)
		var space_left := (anchor_screen_x - side_offset) - min_x
		if space_right >= w or space_right >= space_left:
			bx = clampf(anchor_screen_x + side_offset, min_x, max_x)
		else:
			bx = clampf(anchor_screen_x - side_offset - w, min_x, max_x)
	return Rect2(bx, by, w, h)


func _draw_styled_dialog_box(
	box: Rect2,
	style_id: String,
	accent_col: Color,
	anchor_x: float,
	show_pointer: bool = false
) -> void:
	match style_id:
		"floating_outline":
			# Nur schwebender Text mit starker dunkler Umrandung – kein Kasten!
			return
		"modern_accent":
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.03, 0.04, 0.08, 0.78)
			sb.corner_radius_top_left = 8
			sb.corner_radius_top_right = 8
			sb.corner_radius_bottom_left = 8
			sb.corner_radius_bottom_right = 8
			sb.border_width_left = 1
			sb.border_width_top = 1
			sb.border_width_right = 1
			sb.border_width_bottom = 1
			sb.border_color = Color(1.0, 1.0, 1.0, 0.10)
			sb.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
			sb.shadow_size = 5
			draw_style_box(sb, box)
			var bar_x := box.position.x + 9.0
			var bar_top := box.position.y + 8.0
			var bar_h := maxf(10.0, box.size.y - 16.0)
			draw_rect(Rect2(bar_x, bar_top, 3.5, bar_h), accent_col, true)
			var mid_y := bar_top + bar_h * 0.5
			var dm := PackedVector2Array([
				Vector2(bar_x + 1.75, mid_y - 4.5),
				Vector2(bar_x + 6.25, mid_y),
				Vector2(bar_x + 1.75, mid_y + 4.5),
				Vector2(bar_x - 2.75, mid_y),
			])
			draw_colored_polygon(dm, accent_col)
		"framed_bubble":
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.04, 0.06, 0.11, 0.90)
			sb.corner_radius_top_left = 10
			sb.corner_radius_top_right = 10
			sb.corner_radius_bottom_left = 10
			sb.corner_radius_bottom_right = 10
			sb.border_width_left = 2
			sb.border_width_top = 2
			sb.border_width_right = 2
			sb.border_width_bottom = 2
			sb.border_color = accent_col.darkened(0.12)
			draw_style_box(sb, box)
			if show_pointer and box.size.x >= 44.0:
				var tip_x := clampf(anchor_x, box.position.x + 20.0, box.end.x - 20.0)
				var base_y := box.end.y - 1.0
				var tri := PackedVector2Array([
					Vector2(tip_x - 8.0, base_y),
					Vector2(tip_x + 8.0, base_y),
					Vector2(tip_x, base_y + 9.0),
				])
				draw_colored_polygon(tri, Color(0.04, 0.06, 0.11, 0.90))
				draw_line(Vector2(tip_x - 8.0, base_y), Vector2(tip_x, base_y + 9.0), accent_col.darkened(0.12), 2.0, true)
				draw_line(Vector2(tip_x + 8.0, base_y), Vector2(tip_x, base_y + 9.0), accent_col.darkened(0.12), 2.0, true)
		_:
			# "shadow_box" (Standard): weicher, leicht transparenter dunkler Schatten-Hintergrund ohne harten Rahmen
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.02, 0.03, 0.06, 0.66)
			sb.corner_radius_top_left = 10
			sb.corner_radius_top_right = 10
			sb.corner_radius_bottom_left = 10
			sb.corner_radius_bottom_right = 10
			sb.shadow_color = Color(0.0, 0.0, 0.0, 0.36)
			sb.shadow_size = 6
			draw_style_box(sb, box)


func _find_speaker_logical_pos(speaker_id: String, player_id: String, player_pos: Vector2, room: Dictionary) -> Vector2:
	if speaker_id.is_empty() or speaker_id == player_id:
		return player_pos
	var active_sk := session.get_active_room_state_key() if session != null else "A"
	for npc in RoomDocument.get_npcs(room):
		if typeof(npc) != TYPE_DICTIONARY or not RoomDocument.is_active_in_room_state(npc, active_sk):
			continue
		if str(npc.get("character_id", "")) == speaker_id or str(npc.get("id", "")) == speaker_id:
			var tf := RoomDocument.get_entry_transform_for_state(npc, active_sk)
			var pa: Array = tf.get("position", [player_pos.x, player_pos.y])
			if pa.size() >= 2:
				return Vector2(float(pa[0]), float(pa[1]))
	for pc in room.get("placed_characters", []):
		if typeof(pc) == TYPE_DICTIONARY and str(pc.get("character_id", "")) == speaker_id:
			var pa: Array = pc.get("position", [player_pos.x, player_pos.y])
			if pa.size() >= 2:
				return Vector2(float(pa[0]), float(pa[1]))
	return player_pos


func _wrap_text_lines(p_font: Font, text: String, font_size: int, max_width: float) -> Array[String]:
	var lines: Array[String] = []
	var safe_w := maxf(80.0, max_width)
	for para in text.split("\n"):
		var words := para.split(" ")
		var cur := ""
		for w in words:
			var cand := w if cur.is_empty() else (cur + " " + w)
			if p_font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= safe_w or cur.is_empty():
				cur = cand
			else:
				lines.append(cur)
				cur = w
		if not cur.is_empty():
			lines.append(cur)
	if lines.is_empty():
		lines.append("")
	return lines


func _draw_story_sequence_overlay(stage_rect: Rect2, scale_f: float, fallback_font: Font) -> void:
	var step := session.get_current_story_step()
	if step.is_empty():
		return
	var img_rel := str(step.get("image", "")).strip_edges()
	if not img_rel.is_empty():
		var tex := _load_tex(img_rel)
		if tex != null:
			draw_texture_rect(tex, stage_rect, false)
	elif str(session.active_story_sequence.get("kind", "")) in ["prolog", "epilog"]:
		draw_rect(stage_rect, Color(0.05, 0.07, 0.11, 0.94), true)

	# 1. Boden-/Hintergrund-ObjektNPCs (layer_level <= 3, z. B. am Boden liegende Schneeflocken – Figuren laufen drüber!)
	for srt_bg in session.story_object_npcs:
		if typeof(srt_bg) == TYPE_DICTIONARY and bool(srt_bg.get("visible", true)) and int(srt_bg.get("layer_level", 4)) <= 3:
			_draw_object_npc(srt_bg, stage_rect, scale_f, fallback_font)

	# 2. Walkmap-freie Figuren / NPCs dieses Hauptschritts (nach Y sortiert, inkl. Lauf-/Sprechanimation & Ausblenden!)
	var speaker_cid := str(step.get("speaker_character_id", "")).strip_edges()
	var chars_to_draw: Array[Dictionary] = []
	for cid_k in session.story_characters.keys():
		var cd: Variant = session.story_characters[cid_k]
		if typeof(cd) == TYPE_DICTIONARY and bool(cd.get("visible", true)):
			chars_to_draw.append(cd)
	chars_to_draw.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var pa: Vector2 = a.get("pos", Vector2.ZERO)
		var pb: Vector2 = b.get("pos", Vector2.ZERO)
		return pa.y < pb.y
	)
	for cd in chars_to_draw:
		var cid := str(cd.get("character_id", ""))
		var lpos: Vector2 = cd.get("pos", Vector2(512.0, 580.0))
		var is_walk := (bool(cd.get("is_walking", false)) and not bool(cd.get("paused_for_dialog", false))) or bool(cd.get("exiting_offscreen", false))
		var has_pt_dlg := not (cd.get("active_dialog_line", {}) as Dictionary).is_empty()
		var is_talk := has_pt_dlg or (not speaker_cid.is_empty() and speaker_cid == cid and not str(step.get("text", "")).strip_edges().is_empty())
		_draw_character({
			"character_id": cid,
			"position": lpos,
			"facing": str(cd.get("facing", "front")),
			"is_moving": is_walk,
			"is_talking": is_talk,
			"visible": bool(cd.get("visible", true)),
			"alpha": float(cd.get("alpha", 1.0)),
			"anim_elapsed_sec": float(cd.get("anim_elapsed_sec", _anim_clock_sec)),
		}, false, stage_rect, scale_f, fallback_font)

	# 3. Vordergrund-/Luft-ObjektNPCs (layer_level >= 4, z. B. Gewitterwolken, fliegende Krähen, Zauberstab)
	for srt in session.story_object_npcs:
		if typeof(srt) == TYPE_DICTIONARY and bool(srt.get("visible", true)) and int(srt.get("layer_level", 4)) >= 4:
			_draw_object_npc(srt, stage_rect, scale_f, fallback_font)

	# Saubere Bühnen-Maskierung an allen 4 Rändern der 1024×768-Kulisse,
	# damit Figuren & ObjektNPCs realistisch aus dem Bildschirmrand hinein- und herauslaufen!
	var mask_col := Color(0.03, 0.04, 0.06, 1.0)
	if stage_rect.position.x > 0.5:
		draw_rect(Rect2(0.0, 0.0, stage_rect.position.x, size.y), mask_col, true)
	if stage_rect.end.x < size.x - 0.5:
		draw_rect(Rect2(stage_rect.end.x, 0.0, size.x - stage_rect.end.x, size.y), mask_col, true)
	if stage_rect.position.y > 0.5:
		draw_rect(Rect2(0.0, 0.0, size.x, stage_rect.position.y), mask_col, true)
	if stage_rect.end.y < size.y - 0.5:
		draw_rect(Rect2(0.0, stage_rect.end.y, size.x, size.y - stage_rect.end.y), mask_col, true)

	# Aktiver Dialog-Stil aus dem Spiel-Design (Standard: weicher Schatten-Hintergrund)
	var ui_style := UiStyleDocument.get_active_style(session.bundle) if (session != null and not session.bundle.is_empty()) else {}
	var dlg_box_style := str(ui_style.get("dialog_box_style", "shadow_box"))
	var show_prefix := bool(ui_style.get("show_speaker_prefix_above_head", false))

	# Aktive Wegpunkt-, Startpunkt- & Flug-Dialoge (Figuren, NPCs und sprechende ObjektNPCs!)
	var active_pt_dialogs := session.get_active_story_point_dialogs()
	for pd in active_pt_dialogs:
		var pd_text := str(pd.get("text", "")).strip_edges()
		if pd_text.is_empty():
			continue
		var pd_name := str(pd.get("name", "")).strip_edges()
		var pd_id := str(pd.get("id", "")).strip_edges()
		var is_onpc := str(pd.get("kind", "char")) == "onpc"
		var pd_lpos: Vector2 = pd.get("pos", Vector2(512.0, 480.0))
		var pd_col := Color.html(str(pd.get("color", "#FFF1A8")))
		var pd_out_col := Color.html(str(pd.get("outline_color", "#000000")))
		var pd_out_sz := clampi(int(roundf(float(pd.get("outline_size", 3)) * scale_f)), 0, 12)
		if dlg_box_style == "floating_outline":
			pd_out_sz = maxi(pd_out_sz, maxi(3, int(roundf(4.0 * scale_f))))
		var pd_font := FontManager.load_font(str(pd.get("font_id", "")), session.bundle)
		if pd_font == null:
			pd_font = FontManager.load_font(str(step.get("font_id", "")), session.bundle)
		if pd_font == null:
			pd_font = fallback_font
		var pd_fsize := clampi(int(roundf(float(pd.get("font_size", 20)) * scale_f)), 10, 64)
		var pd_pad_x := 14.0 * scale_f
		var extra_left := 12.0 * scale_f if dlg_box_style == "modern_accent" else 0.0
		var max_bubble_w := minf(520.0 * scale_f, stage_rect.size.x - 24.0)
		var full_line := ("%s: %s" % [pd_name, pd_text]) if (show_prefix and not pd_name.is_empty()) else pd_text
		var pd_wrapped := _wrap_text_lines(pd_font, full_line, pd_fsize, maxf(100.0, max_bubble_w - pd_pad_x * 2.0 - extra_left))
		var longest_w := 120.0 * scale_f
		for wln in pd_wrapped:
			longest_w = maxf(longest_w, pd_font.get_string_size(wln, HORIZONTAL_ALIGNMENT_LEFT, -1, pd_fsize).x)
		var b_w := clampf(longest_w + pd_pad_x * 2.0 + extra_left, 140.0 * scale_f, max_bubble_w)
		var b_line_h := float(pd_fsize) + 6.0 * scale_f
		var b_h := clampf(12.0 * scale_f + float(pd_wrapped.size()) * b_line_h + 10.0 * scale_f, 34.0 * scale_f, stage_rect.size.y * 0.55)
		var sp_s := stage_rect.position + pd_lpos * scale_f
		var b_rect: Rect2
		var cpos: Variant = pd.get("custom_pos", [])
		if typeof(cpos) == TYPE_ARRAY and (cpos as Array).size() >= 2:
			var cp_arr: Array = cpos
			var margin_c := 10.0 * clampf(scale_f, 0.75, 1.5)
			var cs := stage_rect.position + Vector2(float(cp_arr[0]), float(cp_arr[1])) * scale_f
			var bx := clampf(cs.x - b_w * 0.5, stage_rect.position.x + margin_c, maxf(stage_rect.position.x + margin_c, stage_rect.end.x - b_w - margin_c))
			var by := clampf(cs.y - b_h * 0.5, stage_rect.position.y + margin_c, maxf(stage_rect.position.y + margin_c, stage_rect.end.y - b_h - 28.0))
			b_rect = Rect2(bx, by, b_w, b_h)
		else:
			var head_top_y := compute_character_head_top_y(pd_id, pd_lpos, stage_rect, scale_f, is_onpc)
			b_rect = compute_floating_dialog_rect(stage_rect, sp_s.x, head_top_y, b_w, b_h, scale_f, 30.0)
		_draw_styled_dialog_box(b_rect, dlg_box_style, pd_col, sp_s.x, typeof(cpos) != TYPE_ARRAY or (cpos as Array).size() < 2)
		var align_mode := HORIZONTAL_ALIGNMENT_LEFT if dlg_box_style == "modern_accent" else HORIZONTAL_ALIGNMENT_CENTER
		var py := b_rect.position.y + float(pd_fsize) + 8.0 * scale_f
		for wln in pd_wrapped:
			if py > b_rect.end.y - 3.0:
				break
			var tpos := Vector2(b_rect.position.x + pd_pad_x + extra_left, py)
			var text_w := maxf(40.0, b_rect.size.x - pd_pad_x * 2.0 - extra_left)
			if pd_out_sz > 0:
				draw_string_outline(pd_font, tpos, wln, align_mode, text_w, pd_fsize, pd_out_sz, pd_out_col)
			draw_string(pd_font, tpos, wln, align_mode, text_w, pd_fsize, pd_col)
			py += b_line_h

	# Bis zu 5 freie Szenen-/Ereignis-/Off-Stimmen-Textfelder (v2.1.3)
	for ft in session.get_active_story_free_texts():
		var ft_text := str(ft.get("text", "")).strip_edges()
		if ft_text.is_empty():
			continue
		var ft_font := FontManager.load_font(str(ft.get("font_id", "")), session.bundle)
		if ft_font == null:
			ft_font = fallback_font
		var ft_size := clampi(int(roundf(float(ft.get("font_size", 24)) * scale_f)), 10, 64)
		var ft_col := Color.html(str(ft.get("text_color", "#FFF1A8")))
		var ft_out_col := Color.html(str(ft.get("outline_color", "#000000")))
		var ft_out_sz := clampi(int(roundf(float(ft.get("outline_size", 3)) * scale_f)), 0, 14)
		var ft_show_bg := bool(ft.get("show_bg", true))
		var ft_bg_col := Color.html(str(ft.get("bg_color", "#0A0F1A")))
		ft_bg_col.a = clampf(float(ft.get("bg_alpha", 0.84)), 0.0, 1.0)
		var ft_pos_arr: Array = ft.get("pos", [512.0, 220.0])
		var ft_lx := float(ft_pos_arr[0]) if ft_pos_arr.size() >= 2 else 512.0
		var ft_ly := float(ft_pos_arr[1]) if ft_pos_arr.size() >= 2 else 220.0
		var ft_desired_w := clampf(float(ft.get("width", 380.0)), 120.0, 960.0) * scale_f
		var ft_pad_x := 14.0 * scale_f
		var ft_wrapped := _wrap_text_lines(ft_font, ft_text, ft_size, maxf(80.0, ft_desired_w - ft_pad_x * 2.0))
		var ft_longest := 80.0 * scale_f
		for fln in ft_wrapped:
			ft_longest = maxf(ft_longest, ft_font.get_string_size(fln, HORIZONTAL_ALIGNMENT_LEFT, -1, ft_size).x)
		var ft_box_w := clampf(ft_longest + ft_pad_x * 2.0, 110.0 * scale_f, minf(ft_desired_w, stage_rect.size.x - 16.0))
		var ft_line_h := float(ft_size) + 6.0 * scale_f
		var ft_box_h := clampf(14.0 * scale_f + float(ft_wrapped.size()) * ft_line_h + 10.0 * scale_f, 34.0 * scale_f, stage_rect.size.y - 16.0)
		var ft_sx := stage_rect.position.x + ft_lx * scale_f
		var ft_sy := stage_rect.position.y + ft_ly * scale_f
		var ft_bx := clampf(ft_sx - ft_box_w * 0.5, stage_rect.position.x + 8.0, maxf(stage_rect.position.x + 8.0, stage_rect.end.x - ft_box_w - 8.0))
		var ft_by := clampf(ft_sy - ft_box_h * 0.5, stage_rect.position.y + 8.0, maxf(stage_rect.position.y + 8.0, stage_rect.end.y - ft_box_h - 8.0))
		var ft_box := Rect2(ft_bx, ft_by, ft_box_w, ft_box_h)
		if ft_show_bg and ft_bg_col.a > 0.01:
			var fsb := StyleBoxFlat.new()
			fsb.bg_color = ft_bg_col
			fsb.corner_radius_top_left = 8
			fsb.corner_radius_top_right = 8
			fsb.corner_radius_bottom_left = 8
			fsb.corner_radius_bottom_right = 8
			fsb.border_width_left = 1
			fsb.border_width_top = 1
			fsb.border_width_right = 1
			fsb.border_width_bottom = 1
			fsb.border_color = ft_col.darkened(0.25)
			draw_style_box(fsb, ft_box)
		var ft_ty := ft_box.position.y + float(ft_size) + 8.0 * scale_f
		for fln in ft_wrapped:
			if ft_ty > ft_box.end.y - 3.0:
				break
			var fpos := Vector2(ft_box.position.x + ft_pad_x, ft_ty)
			if ft_out_sz > 0:
				draw_string_outline(ft_font, fpos, fln, HORIZONTAL_ALIGNMENT_CENTER, ft_box.size.x - ft_pad_x * 2.0, ft_size, ft_out_sz, ft_out_col)
			draw_string(ft_font, fpos, fln, HORIZONTAL_ALIGNMENT_CENTER, ft_box.size.x - ft_pad_x * 2.0, ft_size, ft_col)
			ft_ty += ft_line_h

	# Frei auf 1024×768 positionierter Text dieses Unterschritts
	var text := str(step.get("text", "")).strip_edges()
	if not text.is_empty():
		var step_font := FontManager.load_font(str(step.get("font_id", "")), session.bundle)
		if step_font == null:
			step_font = fallback_font
		var fsize := clampi(int(roundf(float(step.get("font_size", 22)) * scale_f)), 11, 56)
		var text_col := Color.html(str(step.get("text_color", "#FFFFFF")))
		var out_col := Color.html(str(step.get("outline_color", "#000000")))
		var out_sz := clampi(int(roundf(float(step.get("outline_size", 3)) * scale_f)), 0, 14)
		var show_bar := bool(step.get("show_text_bar", true))

		var tpos_arr: Array = step.get("text_pos", [512.0, 645.0])
		var ltx := float(tpos_arr[0]) if tpos_arr.size() >= 2 else 512.0
		var lty := float(tpos_arr[1]) if tpos_arr.size() >= 2 else 645.0
		var desired_w := clampf(float(step.get("text_width", 680.0)), 180.0, 992.0) * scale_f
		var pad_x := 14.0 * scale_f
		var wrapped := _wrap_text_lines(step_font, text, fsize, maxf(80.0, desired_w - pad_x * 2.0))
		var line_h := float(fsize) + 6.0 * scale_f
		var box_h := clampf(16.0 * scale_f + float(wrapped.size()) * line_h + 10.0 * scale_f, 36.0 * scale_f, stage_rect.size.y - 16.0)
		var box_w := minf(desired_w, stage_rect.size.x - 16.0)

		var center_sx := stage_rect.position.x + ltx * scale_f
		var center_sy := stage_rect.position.y + lty * scale_f
		var bx := clampf(center_sx - box_w * 0.5, stage_rect.position.x + 8.0, stage_rect.end.x - box_w - 8.0)
		var by := clampf(center_sy - box_h * 0.5, stage_rect.position.y + 8.0, stage_rect.end.y - box_h - 8.0)
		var box := Rect2(bx, by, box_w, box_h)

		if show_bar:
			draw_rect(box, Color(0.04, 0.06, 0.10, 0.86), true)
			draw_rect(box, text_col.darkened(0.25), false, 1.8)

		var ty := box.position.y + float(fsize) + 8.0 * scale_f
		for ln in wrapped:
			if ty > box.end.y - 4.0:
				break
			var pos := Vector2(box.position.x + pad_x, ty)
			if out_sz > 0:
				draw_string_outline(step_font, pos, ln, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - pad_x * 2.0, fsize, out_sz, out_col)
			draw_string(step_font, pos, ln, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - pad_x * 2.0, fsize, text_col)
			ty += line_h

	# Dezenter Fortschritts-Hinweis ganz unten links
	var total_n := maxi(1, session.story_flat_steps.size())
	var hint := "Schritt %d/%d – Klick oder „Weiter“" % [session.story_step_index + 1, total_n]
	var hint_bg := Rect2(stage_rect.position.x + 8.0, stage_rect.end.y - 24.0, 230.0, 20.0)
	draw_rect(hint_bg, Color(0.03, 0.05, 0.09, 0.65), true)
	draw_string(fallback_font, Vector2(hint_bg.position.x + 8.0, hint_bg.end.y - 5.0), hint, HORIZONTAL_ALIGNMENT_LEFT, 220.0, 12, Color(0.82, 0.86, 0.94))

	# Black.bmp-Aus-/Einblendung zwischen Hauptschritten (oder 1024×768 Schwarz-Fallback)
	if session.story_black_fade_alpha > 0.005:
		var a := clampf(session.story_black_fade_alpha, 0.0, 1.0)
		var black_rel := StorySequenceDocument.resolve_black_bmp_path(session.bundle)
		var black_tex: Texture2D = _load_tex(black_rel) if not black_rel.is_empty() else null
		if black_tex != null:
			draw_texture_rect(black_tex, stage_rect, false, Color(1.0, 1.0, 1.0, a))
		else:
			draw_rect(stage_rect, Color(0.0, 0.0, 0.0, a), true)


func _draw_speech_overlay(
	stage_rect: Rect2,
	scale_f: float,
	speaker_lpos: Vector2,
	text: String,
	color: Color,
	hint: String,
	font: Font,
	speaker_id: String = "",
	speaker_name: String = "",
	font_id_override: String = ""
) -> void:
	var dlg_font := font
	var dlg_size := 18
	var pos_mode := "bottom"
	var dlg_box_style := "shadow_box"
	var show_prefix_above := false
	var out_col := Color(0.0, 0.0, 0.0, 1.0)
	var out_sz := 2
	if session != null and not session.bundle.is_empty():
		var st := UiStyleDocument.get_active_style(session.bundle)
		var chosen_font_id := str(st.get("dialog_font_id", ""))
		dlg_size = clampi(int(st.get("dialog_font_size", 18)), 12, 36)
		pos_mode = str(st.get("dialog_position_mode", "bottom"))
		dlg_box_style = str(st.get("dialog_box_style", "shadow_box"))
		show_prefix_above = bool(st.get("show_speaker_prefix_above_head", false))
		out_col = Color.html(str(st.get("dialog_outline_color", "#000000")))
		out_sz = clampi(int(st.get("dialog_outline_size", 2)), 0, 12)

		# Pro-Charakter- & Pro-NPC-Schriftart, Größe, Farbe und Umrandung berücksichtigen!
		if not speaker_id.is_empty():
			var ch := CharacterDocument.find_character(session.bundle, speaker_id)
			var rnpc := RoomDocument.find_npc(session.get_current_room(), speaker_id)
			var style_src: Dictionary = rnpc if (not rnpc.is_empty() and not str(rnpc.get("dialog_font_id", "")).is_empty()) else ch
			if not style_src.is_empty():
				var cfid := str(style_src.get("dialog_font_id", "")).strip_edges()
				if not cfid.is_empty():
					chosen_font_id = cfid
				if style_src.has("dialog_font_size") and int(style_src.get("dialog_font_size", 0)) >= 12:
					dlg_size = clampi(int(style_src.get("dialog_font_size", dlg_size)), 12, 36)
				if style_src.has("outline_color"):
					out_col = Color.html(str(style_src.get("outline_color", "#000000")))
				if style_src.has("outline_size"):
					out_sz = clampi(int(style_src.get("outline_size", out_sz)), 0, 12)

		# Zeilen-spezifische Schriftart aus dem Dialogeditor hat höchste Priorität!
		if not font_id_override.strip_edges().is_empty():
			chosen_font_id = font_id_override.strip_edges()

		var loaded_f := FontManager.load_font(chosen_font_id, session.bundle)
		if loaded_f != null:
			dlg_font = loaded_f

	var display_text := text
	if pos_mode == "above_speaker" and not show_prefix_above and not speaker_name.strip_edges().is_empty():
		var pref := "%s: " % speaker_name.strip_edges()
		if display_text.begins_with(pref):
			display_text = display_text.substr(pref.length())

	var eff_out_sz := maxi(out_sz, 4) if dlg_box_style == "floating_outline" else out_sz
	var pad_x := 16.0
	var extra_left := 12.0 if dlg_box_style == "modern_accent" else 0.0
	var margin := 14.0
	var max_box_w := maxf(180.0, stage_rect.size.x - margin * 2.0)
	if pos_mode == "above_speaker":
		max_box_w = minf(max_box_w, maxf(260.0, stage_rect.size.x * 0.62))

	var wrapped := _wrap_text_lines(dlg_font, display_text, dlg_size, maxf(80.0, max_box_w - pad_x * 2.0 - extra_left))
	var line_h := float(dlg_size) + 6.0
	var box_w := max_box_w
	if pos_mode == "above_speaker":
		var longest := 140.0
		for ln in wrapped:
			longest = maxf(longest, dlg_font.get_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, -1, dlg_size).x)
		box_w = clampf(longest + pad_x * 2.0 + extra_left, 160.0, max_box_w)

	var show_hint := pos_mode != "above_speaker" and not hint.is_empty()
	var bottom_extra := 24.0 if show_hint else 10.0
	var box_h := minf(stage_rect.size.y - margin * 2.0, 14.0 + float(wrapped.size()) * line_h + bottom_extra)

	var sp_screen := stage_rect.position + speaker_lpos * scale_f
	var box: Rect2
	if pos_mode == "above_speaker":
		var head_top_y := compute_character_head_top_y(speaker_id, speaker_lpos, stage_rect, scale_f, false)
		box = compute_floating_dialog_rect(stage_rect, sp_screen.x, head_top_y, box_w, box_h, scale_f, margin)
	else:
		var bx := stage_rect.position.x + (stage_rect.size.x - box_w) * 0.5
		var by := stage_rect.end.y - box_h - margin # Standard "bottom": feste Leiste direkt oberhalb des Inventars!
		if pos_mode == "top":
			by = stage_rect.position.y + margin
		bx = clampf(bx, stage_rect.position.x + margin, stage_rect.end.x - box_w - margin)
		by = clampf(by, stage_rect.position.y + margin, stage_rect.end.y - box_h - margin)
		box = Rect2(bx, by, box_w, box_h)

	_draw_styled_dialog_box(box, dlg_box_style, color, sp_screen.x, pos_mode == "above_speaker")

	var align_mode := HORIZONTAL_ALIGNMENT_LEFT
	if pos_mode == "above_speaker" and dlg_box_style != "modern_accent":
		align_mode = HORIZONTAL_ALIGNMENT_CENTER
	var text_w := maxf(40.0, box.size.x - pad_x * 2.0 - extra_left)
	var ty := box.position.y + float(dlg_size) + 8.0
	var max_ty := box.end.y - (20.0 if show_hint else 4.0)
	for ln in wrapped:
		if ty > max_ty:
			break
		var pos := Vector2(box.position.x + pad_x + extra_left, ty)
		if eff_out_sz > 0:
			draw_string_outline(dlg_font, pos, ln, align_mode, text_w, dlg_size, eff_out_sz, out_col)
		draw_string(dlg_font, pos, ln, align_mode, text_w, dlg_size, color)
		ty += line_h
	if show_hint:
		draw_string(font, Vector2(box.position.x + pad_x + extra_left, box.end.y - 8.0), hint, HORIZONTAL_ALIGNMENT_LEFT, text_w, 12, Color(0.68, 0.74, 0.82))


func _compute_stage_rect(lsize: Vector2i) -> Rect2:
	var pad := 10.0
	var avail := Vector2(maxf(40.0, size.x - pad * 2.0), maxf(40.0, size.y - pad * 2.0))
	var aspect := float(lsize.x) / maxf(1.0, float(lsize.y))
	var w := avail.x
	var h := w / aspect
	if h > avail.y:
		h = avail.y
		w = h * aspect
	var origin := Vector2((size.x - w) * 0.5, (size.y - h) * 0.5)
	return Rect2(origin, Vector2(w, h))


func _screen_to_logical(screen_pos: Vector2) -> Vector2:
	if session == null:
		return Vector2(-1, -1)
	var lsize := RoomDocument.get_logical_size(session.get_current_room())
	var rect := _compute_stage_rect(lsize)
	if not rect.has_point(screen_pos):
		return Vector2(-1, -1)
	var rel := (screen_pos - rect.position) / rect.size
	return Vector2(rel.x * float(lsize.x), rel.y * float(lsize.y))


func _get_object_hit_rect(obj: Dictionary, state_key: String = "A") -> Rect2:
	var st_map: Variant = obj.get("state_transforms", {})
	var sk := RoomDocument.normalize_state_key(state_key)
	if typeof(st_map) == TYPE_DICTIONARY and (st_map as Dictionary).has(sk):
		var td: Dictionary = (st_map as Dictionary)[sk]
		var sp: Array = td.get("position", [0, 0])
		var ss: Array = td.get("size", [110, 80])
		if sp.size() >= 2 and ss.size() >= 2:
			return Rect2(float(sp[0]), float(sp[1]), float(ss[0]), float(ss[1]))
	var hr: Array = obj.get("hotspot_rect", [])
	if hr.size() == 4:
		return Rect2(float(hr[0]), float(hr[1]), float(hr[2]), float(hr[3]))
	var poly: Array = obj.get("interaction_polygon", [])
	if poly.size() >= 3:
		var min_x := 1e9
		var min_y := 1e9
		var max_x := -1e9
		var max_y := -1e9
		for pt in poly:
			if typeof(pt) == TYPE_ARRAY and pt.size() >= 2:
				min_x = minf(min_x, float(pt[0]))
				min_y = minf(min_y, float(pt[1]))
				max_x = maxf(max_x, float(pt[0]))
				max_y = maxf(max_y, float(pt[1]))
		if max_x > min_x and max_y > min_y:
			return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)
	var pos_arr: Array = obj.get("position", [0, 0])
	var sc_arr: Array = obj.get("scale", [1.0, 1.0])
	var tex := _load_tex(str(obj.get("image", "")))
	if tex != null:
		return Rect2(float(pos_arr[0]), float(pos_arr[1]), float(tex.get_width()) * float(sc_arr[0]), float(tex.get_height()) * float(sc_arr[1]))
	return Rect2(float(pos_arr[0]), float(pos_arr[1]), 110.0, 80.0)


func _point_hits_object(obj: Dictionary, lpos: Vector2, state_key: String = "A") -> bool:
	var poly: Array = obj.get("interaction_polygon", [])
	if poly.size() >= 3:
		var pvec := PackedVector2Array()
		for pt in poly:
			if typeof(pt) == TYPE_ARRAY and pt.size() >= 2:
				pvec.append(Vector2(float(pt[0]), float(pt[1])))
		if pvec.size() >= 3 and Geometry2D.is_point_in_polygon(lpos, pvec):
			return true
	return _get_object_hit_rect(obj, state_key).has_point(lpos)


func _hit_test(lpos: Vector2) -> Dictionary:
	var room := session.get_current_room()
	var active_variant := session.get_active_background_variant_id()
	var active_rstate := session.get_active_room_state_key()
	var obj_states: Dictionary = session.active_room_restore.get("room_state", {}).get("object_states", {})

	# 0. Blockierende Vordergrund-/Abdeck-Objekte prüfen ("Blockiert darunterliegende Objekte bis entfernt/benutzt"!)
	var objs: Array = room.get("objects", []).duplicate()
	objs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("z_index", 10)) > int(b.get("z_index", 10)))
	for obj in objs:
		if not RoomDocument.is_object_active_for_variant(obj, active_variant):
			continue
		if not RoomDocument.is_active_in_room_state(obj, active_rstate):
			continue
		if not bool(obj.get("blocks_objects_below", false)):
			continue
		var oid := str(obj.get("id", ""))
		var vis := bool(obj.get("visible_by_default", true))
		var cur_st := int(obj.get("default_state", 0))
		if obj_states.has(oid):
			if obj_states[oid].has("visible"):
				vis = bool(obj_states[oid]["visible"])
			if obj_states[oid].has("state"):
				cur_st = int(obj_states[oid]["state"])
		if vis and cur_st == 0 and _point_hits_object(obj, lpos, active_rstate):
			return {"id": oid, "kind": "object"}

	# 0b. Sichtbare ObjektNPCs im aktuellen Raum (z. B. flatternde Vögel, Krähen, Hasen)
	for rt_onpc in session.room_object_npcs:
		if typeof(rt_onpc) != TYPE_DICTIONARY or not bool(rt_onpc.get("visible", true)):
			continue
		var opos: Vector2 = rt_onpc.get("pos", Vector2(360.0, 220.0))
		if lpos.distance_to(opos) <= 38.0:
			return {"id": str(rt_onpc.get("id", "")), "kind": "object_npc"}

	# 1. Sichtbare Gegenstände im Raum
	for raw_item in InventoryService.get_visible_items_in_room(session.bundle, session.save_data, room):
		var iid := str(raw_item["id"])
		var ist := InventoryService.get_item_state(session.bundle, session.save_data, iid)
		var pos_arr: Array = ist.get("position", [360, 500])
		var ipos := Vector2(float(pos_arr[0]), float(pos_arr[1])) if pos_arr.size() >= 2 else Vector2(360, 500)
		if lpos.distance_to(ipos) <= 32.0:
			return {"id": iid, "kind": "item"}

	# 2. NPCs im Raum (v1.x placed_characters + v2.0 npcs mit Bedingung & Zustand A–H)
	var npc_states: Dictionary = session.save_data.get("global_state", {}).get("npc_states", {})
	for pc in room.get("placed_characters", []):
		if typeof(pc) != TYPE_DICTIONARY:
			continue
		var cid := str(pc.get("character_id", ""))
		var vis := bool(pc.get("visible_by_default", true))
		if npc_states.has(cid) and npc_states[cid].has("visible"):
			vis = bool(npc_states[cid]["visible"])
		if not vis:
			continue
		var pa: Array = pc.get("position", [512, 540])
		var p := Vector2(float(pa[0]), float(pa[1]))
		if Rect2(p.x - 28, p.y - 80, 56, 84).has_point(lpos):
			return {"id": cid, "kind": "npc"}
	for npc in RoomDocument.get_npcs(room):
		if typeof(npc) != TYPE_DICTIONARY:
			continue
		if not RoomDocument.is_active_in_room_state(npc, active_rstate) or not _is_room_npc_visible(npc):
			continue
		var n_tf := RoomDocument.get_entry_transform_for_state(npc, active_rstate)
		var pa2: Array = n_tf.get("position", npc.get("position", [420, 540]))
		var p2 := Vector2(float(pa2[0]), float(pa2[1]))
		var hit_w := 88.0
		var hit_h := 168.0
		var nch := CharacterDocument.find_character(session.bundle, str(npc.get("character_id", "")))
		if not nch.is_empty():
			var nscale := clampf(float(nch.get("scale", 1.0)), 0.1, 5.0)
			var gflags_ht: Dictionary = session.save_data.get("global_state", {}).get("flags", {})
			var nfp := CharacterDocument.get_frame_path_for_visual_state(nch, "idle_" + str(npc.get("facing", "front")), 0.0, gflags_ht)
			var ntex := _load_tex(nfp) if not nfp.is_empty() else null
			if ntex != null:
				hit_w = maxf(56.0, float(ntex.get_width()) * nscale * 0.82)
				hit_h = maxf(88.0, float(ntex.get_height()) * nscale)
		if Rect2(p2.x - hit_w * 0.5, p2.y - hit_h, hit_w, hit_h + 6.0).has_point(lpos):
			return {"id": str(npc.get("id", "")), "kind": "npc"}

	# 3. Ausgangs-Felder (Exits, per Zustand A–H gefiltert & positioniert)
	for ex in RoomDocument.get_exits(room):
		if typeof(ex) != TYPE_DICTIONARY or not RoomDocument.is_active_in_room_state(ex, active_rstate):
			continue
		var etf := RoomDocument.get_entry_transform_for_state(ex, active_rstate)
		var ep: Array = etf.get("position", [])
		var es: Array = etf.get("size", [])
		if ep.size() >= 2 and es.size() >= 2 and Rect2(float(ep[0]), float(ep[1]), float(es[0]), float(es[1])).has_point(lpos):
			return {"id": str(ex.get("id", "")), "kind": "exit"}

	# 4. Raumobjekte (höchstes Z zuerst, gefiltert nach Variante & Raum-Zustand A–H!)
	for obj in objs:
		if not RoomDocument.is_object_active_for_variant(obj, active_variant):
			continue
		if not RoomDocument.is_active_in_room_state(obj, active_rstate):
			continue
		var oid := str(obj.get("id", ""))
		var vis := bool(obj.get("visible_by_default", true))
		if obj_states.has(oid) and obj_states[oid].has("visible"):
			vis = bool(obj_states[oid]["visible"])
		if not vis:
			continue
		if _point_hits_object(obj, lpos, active_rstate):
			return {"id": oid, "kind": "object"}
	return {"id": "", "kind": "floor"}


func _load_tex(rel_path: String) -> ImageTexture:
	if rel_path.is_empty() or session == null:
		return null
	return GamePackage.load_texture_from_bundle(session.bundle, rel_path)
