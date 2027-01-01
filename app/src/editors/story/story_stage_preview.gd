class_name StoryStagePreview
extends Control

## Interaktive 1024×768-Kulissenvorschau (v2.0.5–v2.0.9) für Prolog, Epilog & Zwischensequenzen:
## - Zeigt das 1024×768-Szenenbild (BMP/PNG) im korrekten 4:3-Seitenverhältnis ohne Abschneiden
## - Zeigt alle platzierten Figuren (ohne Walkmap) & ObjektNPCs inkl. Sprites, eigenen Pfadlinien & Wegpunkten
## - Sauberer, gegenseitig exklusiver Fokus:
##     • Klick auf Figur/NPC -> Fokus wechselt auf Figur/NPC (goldener Rahmen)
##     • Klick auf ObjektNPC -> Fokus wechselt auf ObjektNPC (goldener Rahmen)
##     • Klick auf leere Fläche -> Fokus wird komplett aufgehoben!
## - JEDE Spielfigur & JEDER NPC besitzt seine EIGENE gestrichelte Strich-Linie, Zielpunkt & Wegpunkte!
## - Pfeiltasten (←/→/↑/↓, mit Shift = 10 px) zum exakten Nachjustieren des ausgewählten Punkts!

signal edit_started()
signal empty_stage_clicked()
signal text_pos_changed(new_pos: Vector2)
signal character_selected(char_id: String)
signal scene_char_pos_changed(char_id: String, new_pos: Vector2)
signal place_char_clicked(stage_pos: Vector2)
signal walk_target_clicked(stage_pos: Vector2)
signal actor_target_moved(char_id: String, new_pos: Vector2)
signal actor_waypoint_moved_for(char_id: String, wp_idx: int, new_pos: Vector2)
signal actor_waypoint_added_for(char_id: String, stage_pos: Vector2)
signal actor_waypoint_removed_for(char_id: String, wp_idx: int)
signal object_npc_selected(onpc_id: String)
signal object_npc_start_moved(onpc_id: String, new_pos: Vector2)
signal object_npc_target_moved(onpc_id: String, new_pos: Vector2)
signal object_npc_waypoint_moved(onpc_id: String, wp_idx: int, new_pos: Vector2)
signal object_npc_waypoint_added(onpc_id: String, stage_pos: Vector2)
signal object_npc_waypoint_removed(onpc_id: String, wp_idx: int)
signal character_point_selected(char_id: String, point_key: String)
signal object_npc_point_selected(onpc_id: String, point_key: String)
signal point_dialog_pos_changed(new_pos: Vector2)
signal free_text_selected(ft_idx: int)
signal free_text_pos_changed(ft_idx: int, new_pos: Vector2)

enum PreviewTool {
	DRAG_ELEMENTS = 0,
	CLICK_CHAR_START = 1,
	CLICK_WALK_TARGET = 2,
}

const LOGICAL_SIZE := Vector2(1024.0, 768.0)

var preview_tool: int = PreviewTool.DRAG_ELEMENTS
var background_image_path: String = ""
var scene_characters: Array = [] # [{character_id, name, start_pos:[x,y], start_facing}]
var scene_object_npcs: Array = [] # ObjektNPCs des aktiven Haupt-/Unterschritts
var active_actor_motions: Dictionary = {} # char_id -> {action, facing, target_pos, walk_speed, after_reach, path_profile, waypoints, point_dialogs}
var selected_object_npc_id: String = ""
var selected_character_id: String = ""
var selected_point_key: String = "start" # "start" | "wp_0" .. | "target"
var selected_free_text_idx: int = -1
var simulated_positions: Dictionary = {} # char_id -> {pos: Vector2, facing: String}
var active_substep: Dictionary = {}
var show_black_fade_badge: bool = false
var preview_font_override_id: String = ""
var preview_point_dialog: Dictionary = {}
var point_dialog_font_override_id: String = ""
var free_text_font_override_idx: int = -1
var free_text_font_override_id: String = ""

var _tex_cache: Dictionary = {}
var _drag_kind: String = "" # "", "text", "free_text", "point_dialog", "char", "walk_target", "actor_wp", "onpc_start", "onpc_target", "onpc_wp"
var _drag_char_id: String = ""
var _drag_onpc_id: String = ""
var _drag_wp_idx: int = -1
var _drag_ft_idx: int = -1
var _drag_offset: Vector2 = Vector2.ZERO
var _last_text_rect_screen: Rect2 = Rect2()
var _last_pdlg_rect_screen: Rect2 = Rect2()
var _last_pdlg_center_logical: Vector2 = Vector2(512.0, 320.0)
var _last_free_text_rects: Array[Rect2] = []

# Zuletzt ausgewähltes Element für Pfeiltasten-Feinjustierung!
var _nudge_kind: String = "" # "onpc_start", "onpc_target", "onpc_wp", "char", "walk_target", "actor_wp", "text", "free_text", "point_dialog"
var _nudge_id: String = ""
var _nudge_wp_idx: int = -1


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_CLICK


func invalidate_textures() -> void:
	_tex_cache.clear()
	queue_redraw()


func set_preview_font_override(font_id: String) -> void:
	preview_font_override_id = font_id.strip_edges()
	queue_redraw()


func set_preview_point_dialog(data: Dictionary) -> void:
	preview_point_dialog = data.duplicate(true)
	queue_redraw()


func set_point_dialog_font_override(font_id: String) -> void:
	point_dialog_font_override_id = font_id.strip_edges()
	queue_redraw()


func set_free_text_font_override(ft_idx: int, font_id: String) -> void:
	free_text_font_override_idx = ft_idx
	free_text_font_override_id = font_id.strip_edges()
	queue_redraw()


func set_selected_free_text_idx(ft_idx: int) -> void:
	selected_free_text_idx = ft_idx
	if ft_idx >= 0:
		_nudge_kind = "free_text"
		_nudge_wp_idx = ft_idx
	elif _nudge_kind == "free_text":
		_nudge_kind = ""
		_nudge_wp_idx = -1
	queue_redraw()


func set_character_live_facing(char_id: String, facing: String) -> void:
	## Aktualisiert die Blickrichtung einer Figur sofort live in der 1024×768-Vorschau (v2.1.3 Bugfix!).
	if char_id.is_empty() or not (facing in ["front", "back", "left", "right"]):
		return
	if simulated_positions.has(char_id) and typeof(simulated_positions[char_id]) == TYPE_DICTIONARY:
		simulated_positions[char_id]["facing"] = facing
	else:
		simulated_positions[char_id] = {
			"character_id": char_id,
			"name": _get_char_name(char_id),
			"pos": _get_char_display_pos(char_id),
			"facing": facing,
		}
	queue_redraw()


func set_preview_state(
	bg_path: String,
	p_scene_chars: Array,
	p_sim_positions: Dictionary,
	p_substep: Dictionary,
	p_black_fade: bool = false,
	p_object_npcs: Array = [],
	p_selected_onpc_id: String = "",
	p_selected_char_id: String = "",
	p_actor_motions: Dictionary = {}
) -> void:
	background_image_path = bg_path
	scene_characters = p_scene_chars
	scene_object_npcs = p_object_npcs
	selected_object_npc_id = p_selected_onpc_id
	selected_character_id = p_selected_char_id
	if not selected_character_id.is_empty():
		selected_object_npc_id = ""
	simulated_positions = p_sim_positions
	active_substep = p_substep
	active_actor_motions = p_actor_motions if not p_actor_motions.is_empty() else StorySequenceDocument.get_substep_actor_motions(p_substep)
	show_black_fade_badge = p_black_fade
	queue_redraw()


func set_selected_point_key(pkey: String) -> void:
	selected_point_key = pkey if not pkey.is_empty() else "start"
	queue_redraw()


func set_selected_object_npc_id(onpc_id: String) -> void:
	selected_object_npc_id = onpc_id
	if not onpc_id.is_empty():
		selected_character_id = ""
		_nudge_kind = "onpc_start"
		_nudge_id = onpc_id
		_nudge_wp_idx = -1
	elif _nudge_kind.begins_with("onpc_"):
		_nudge_kind = ""
		_nudge_id = ""
		_nudge_wp_idx = -1
	queue_redraw()


func set_selected_character_id(char_id: String) -> void:
	selected_character_id = char_id
	if not char_id.is_empty():
		selected_object_npc_id = ""
		_nudge_kind = "char"
		_nudge_id = char_id
		_nudge_wp_idx = -1
	elif _nudge_kind in ["char", "walk_target", "actor_wp"]:
		_nudge_kind = ""
		_nudge_id = ""
		_nudge_wp_idx = -1
	queue_redraw()


func clear_selection() -> void:
	selected_object_npc_id = ""
	selected_character_id = ""
	selected_point_key = "start"
	selected_free_text_idx = -1
	_nudge_kind = ""
	_nudge_id = ""
	_nudge_wp_idx = -1
	queue_redraw()


func get_stage_rect() -> Rect2:
	var pad := 14.0
	var avail_w := maxf(160.0, size.x - pad * 2.0)
	var avail_h := maxf(120.0, size.y - pad * 2.0)
	var s := minf(avail_w / LOGICAL_SIZE.x, avail_h / LOGICAL_SIZE.y)
	var sw := LOGICAL_SIZE.x * s
	var sh := LOGICAL_SIZE.y * s
	return Rect2((size.x - sw) * 0.5, (size.y - sh) * 0.5, sw, sh)


func stage_to_screen(lpos: Vector2) -> Vector2:
	var r := get_stage_rect()
	var s := r.size.x / LOGICAL_SIZE.x
	return r.position + lpos * s


func screen_to_stage(spos: Vector2) -> Vector2:
	var r := get_stage_rect()
	var s := maxf(0.001, r.size.x / LOGICAL_SIZE.x)
	var p := (spos - r.position) / s
	return Vector2(
		clampf(p.x, ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X),
		clampf(p.y, ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y)
	)


func _get_bundle() -> Dictionary:
	var pm := get_node_or_null("/root/ProjectManager")
	if pm != null and pm.is_project_open:
		return pm.current_bundle
	return {}


func _load_tex(rel_or_abs: String) -> Texture2D:
	if rel_or_abs.is_empty():
		return null
	if _tex_cache.has(rel_or_abs):
		return _tex_cache[rel_or_abs]
	var tex := GamePackage.load_texture_from_bundle(_get_bundle(), rel_or_abs)
	if tex != null:
		_tex_cache[rel_or_abs] = tex
	return tex


func _find_onpc_by_id(oid: String) -> Dictionary:
	for o in scene_object_npcs:
		if typeof(o) == TYPE_DICTIONARY and str(o.get("id", "")) == oid:
			return o
	return {}


func _get_char_display_pos(cid: String) -> Vector2:
	if simulated_positions.has(cid):
		var sim: Dictionary = simulated_positions[cid]
		if sim.has("pos"):
			return sim["pos"]
	for sc in scene_characters:
		if typeof(sc) == TYPE_DICTIONARY and str(sc.get("character_id", "")) == cid:
			var spa: Array = sc.get("start_pos", [512.0, 580.0])
			if spa.size() >= 2:
				return Vector2(float(spa[0]), float(spa[1]))
	return Vector2(512.0, 580.0)


func _get_char_name(cid: String) -> String:
	for sc in scene_characters:
		if typeof(sc) == TYPE_DICTIONARY and str(sc.get("character_id", "")) == cid:
			return str(sc.get("name", "Figur"))
	var ch := CharacterDocument.find_character(_get_bundle(), cid)
	return str(ch.get("name", "Figur")) if not ch.is_empty() else "Figur"


func _get_onpc_display_waypoints(onpc: Dictionary) -> Array[Vector2]:
	var sp: Array = onpc.get("start_pos", [360.0, 220.0])
	var tp: Array = onpc.get("target_pos", [620.0, 140.0])
	var sv := Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(360.0, 220.0)
	var tv := Vector2(float(tp[0]), float(tp[1])) if tp.size() >= 2 else Vector2(620.0, 140.0)
	var prof := str(onpc.get("path_profile", "straight"))
	var wps: Array = onpc.get("waypoints", [])
	return ObjectNpcDocument.build_full_path_points(sv, tv, prof, wps)


func _get_actor_walk_full_path_for(cid: String) -> Array[Vector2]:
	if cid.is_empty() or not active_actor_motions.has(cid):
		return []
	var md: Dictionary = active_actor_motions[cid]
	if str(md.get("action", "none")) != "walk_to":
		return []
	var from_l := _get_char_display_pos(cid)
	var wpa: Array = md.get("target_pos", [640.0, 580.0])
	var tgt_l := Vector2(float(wpa[0]), float(wpa[1])) if wpa.size() >= 2 else Vector2(640.0, 580.0)
	return ObjectNpcDocument.build_full_path_points(
		from_l,
		tgt_l,
		str(md.get("path_profile", "straight")),
		md.get("waypoints", [])
	)


func _ordered_motion_char_ids() -> Array[String]:
	var out: Array[String] = []
	if not selected_character_id.is_empty() and active_actor_motions.has(selected_character_id):
		out.append(selected_character_id)
	for k in active_actor_motions.keys():
		var cid := str(k)
		if not cid.is_empty() and not (cid in out):
			out.append(cid)
	return out


func _gui_input(event: InputEvent) -> void:
	# Pfeiltasten für exaktes pixelgenaues Nachjustieren (mit Shift: 10 px!)
	if event is InputEventKey:
		var ke := event as InputEventKey
		if ke.pressed and ke.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
			var step_px := 10.0 if ke.shift_pressed else 1.0
			var delta := Vector2.ZERO
			if ke.keycode == KEY_LEFT:
				delta.x = -step_px
			elif ke.keycode == KEY_RIGHT:
				delta.x = step_px
			elif ke.keycode == KEY_UP:
				delta.y = -step_px
			elif ke.keycode == KEY_DOWN:
				delta.y = step_px
			if _apply_keyboard_nudge(delta):
				accept_event()
				return

	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			# Rechtsklick auf einen Wegpunkt -> Punkt entfernen!
			if _try_remove_waypoint_at(mb.position):
				accept_event()
				return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				grab_focus()
				var lpos := screen_to_stage(mb.position)
				if preview_tool == PreviewTool.CLICK_CHAR_START:
					place_char_clicked.emit(lpos)
					accept_event()
					return
				if preview_tool == PreviewTool.CLICK_WALK_TARGET:
					walk_target_clicked.emit(lpos)
					accept_event()
					return

				# Doppelklick oder Shift+Klick auf eine Pfadlinie -> neuen Wegpunkt zum Verbiegen einfügen!
				if mb.double_click or mb.shift_pressed:
					if _try_insert_waypoint_on_line(mb.position, lpos):
						accept_event()
						return

				# 0. Live-Dialogfeld (Start-/Wegpunkt-Dialog) treffen? Direkt frei verschiebbar!
				if _last_pdlg_rect_screen.size.x > 4.0 and _last_pdlg_rect_screen.has_point(mb.position):
					edit_started.emit()
					_drag_kind = "point_dialog"
					_drag_offset = _last_pdlg_center_logical - lpos
					_nudge_kind = "point_dialog"
					_nudge_id = ""
					queue_redraw()
					accept_event()
					return

				# 0b. Freie Szenen-Textfelder (bis zu 5, v2.1.3) treffen? Direkt auswählbar & frei verschiebbar!
				var ftxts: Array = active_substep.get("free_texts", []) if typeof(active_substep.get("free_texts", [])) == TYPE_ARRAY else []
				for fi in range(mini(_last_free_text_rects.size(), ftxts.size()) - 1, -1, -1):
					var fr := _last_free_text_rects[fi]
					if fr.size.x > 4.0 and fr.has_point(mb.position):
						edit_started.emit()
						selected_free_text_idx = fi
						free_text_selected.emit(fi)
						var ft_d: Dictionary = ftxts[fi]
						var fp_arr: Array = ft_d.get("pos", [512.0, 220.0])
						var cur_fp := Vector2(float(fp_arr[0]), float(fp_arr[1])) if fp_arr.size() >= 2 else Vector2(512.0, 220.0)
						_drag_kind = "free_text"
						_drag_ft_idx = fi
						_drag_offset = cur_fp - lpos
						_nudge_kind = "free_text"
						_nudge_wp_idx = fi
						queue_redraw()
						accept_event()
						return

				# 1. Figuren-Geh-Zwischenwegpunkt treffen? (für JEDE Figur unabhängig!)
				for cid in _ordered_motion_char_ids():
					var a_pts := _get_actor_walk_full_path_for(cid)
					for wi in range(1, a_pts.size() - 1):
						if mb.position.distance_to(stage_to_screen(a_pts[wi])) <= 13.0:
							edit_started.emit()
							selected_character_id = cid
							selected_object_npc_id = ""
							selected_point_key = "wp_%d" % (wi - 1)
							character_selected.emit(cid)
							character_point_selected.emit(cid, selected_point_key)
							_drag_kind = "actor_wp"
							_drag_char_id = cid
							_drag_wp_idx = wi - 1
							_nudge_kind = "actor_wp"
							_nudge_id = cid
							_nudge_wp_idx = wi - 1
							queue_redraw()
							accept_event()
							return

				# 2. ObjektNPC-Zwischenwegpunkte treffen?
				for onpc in scene_object_npcs:
					if typeof(onpc) != TYPE_DICTIONARY or str(onpc.get("behavior", "animate_in_place")) != "move_to_target":
						continue
					var oid := str(onpc.get("id", ""))
					var pts := _get_onpc_display_waypoints(onpc)
					for wi in range(1, pts.size() - 1):
						if mb.position.distance_to(stage_to_screen(pts[wi])) <= 13.0:
							edit_started.emit()
							selected_object_npc_id = oid
							selected_character_id = ""
							selected_point_key = "wp_%d" % (wi - 1)
							object_npc_selected.emit(oid)
							object_npc_point_selected.emit(oid, selected_point_key)
							_drag_kind = "onpc_wp"
							_drag_onpc_id = oid
							_drag_wp_idx = wi - 1
							_nudge_kind = "onpc_wp"
							_nudge_id = oid
							_nudge_wp_idx = wi - 1
							queue_redraw()
							accept_event()
							return

				# 3. Figuren-Geh-Zielpunkt treffen? (für JEDE Figur unabhängig!)
				for cid in _ordered_motion_char_ids():
					var md: Dictionary = active_actor_motions[cid]
					if str(md.get("action", "none")) != "walk_to":
						continue
					var wpa: Array = md.get("target_pos", [640.0, 580.0])
					if wpa.size() >= 2:
						var tgt_v := Vector2(float(wpa[0]), float(wpa[1]))
						if mb.position.distance_to(stage_to_screen(tgt_v)) <= 16.0:
							edit_started.emit()
							selected_character_id = cid
							selected_object_npc_id = ""
							selected_point_key = "target"
							character_selected.emit(cid)
							character_point_selected.emit(cid, "target")
							_drag_kind = "walk_target"
							_drag_char_id = cid
							_drag_offset = tgt_v - lpos
							_nudge_kind = "walk_target"
							_nudge_id = cid
							_nudge_wp_idx = -1
							queue_redraw()
							accept_event()
							return

				# 4. ObjektNPC-Zielpunkt-Kreis treffen?
				for onpc in scene_object_npcs:
					if typeof(onpc) != TYPE_DICTIONARY or str(onpc.get("behavior", "animate_in_place")) != "move_to_target":
						continue
					var oid := str(onpc.get("id", ""))
					var otp: Array = onpc.get("target_pos", [620.0, 140.0])
					if otp.size() >= 2:
						var tgt_v := Vector2(float(otp[0]), float(otp[1]))
						if mb.position.distance_to(stage_to_screen(tgt_v)) <= 16.0:
							edit_started.emit()
							selected_object_npc_id = oid
							selected_character_id = ""
							selected_point_key = "target"
							object_npc_selected.emit(oid)
							object_npc_point_selected.emit(oid, "target")
							_drag_kind = "onpc_target"
							_drag_onpc_id = oid
							_drag_offset = tgt_v - lpos
							_nudge_kind = "onpc_target"
							_nudge_id = oid
							_nudge_wp_idx = -1
							queue_redraw()
							accept_event()
							return

				# 5. Figur / NPC treffen? (Fokus wechselt sauber auf Figur/NPC + Startpunkt!)
				for sc in scene_characters:
					if typeof(sc) != TYPE_DICTIONARY:
						continue
					var cid := str(sc.get("character_id", ""))
					var cpos := _get_char_display_pos(cid)
					var cs := stage_to_screen(cpos)
					var hit_r := Rect2(cs.x - 36.0, cs.y - 112.0, 72.0, 122.0)
					if hit_r.has_point(mb.position):
						edit_started.emit()
						selected_character_id = cid
						selected_object_npc_id = ""
						selected_point_key = "start"
						character_selected.emit(cid)
						character_point_selected.emit(cid, "start")
						_drag_kind = "char"
						_drag_char_id = cid
						_drag_offset = cpos - lpos
						_nudge_kind = "char"
						_nudge_id = cid
						_nudge_wp_idx = -1
						queue_redraw()
						accept_event()
						return

				# 6. ObjektNPC-Startpunkt (Sprite / Marker) treffen?
				for onpc in scene_object_npcs:
					if typeof(onpc) != TYPE_DICTIONARY:
						continue
					var oid := str(onpc.get("id", ""))
					var osp: Array = onpc.get("start_pos", [360.0, 220.0])
					if osp.size() >= 2:
						var sv := Vector2(float(osp[0]), float(osp[1]))
						var ss := stage_to_screen(sv)
						if mb.position.distance_to(ss) <= 28.0:
							edit_started.emit()
							selected_object_npc_id = oid
							selected_character_id = ""
							selected_point_key = "start"
							object_npc_selected.emit(oid)
							object_npc_point_selected.emit(oid, "start")
							_drag_kind = "onpc_start"
							_drag_onpc_id = oid
							_drag_offset = sv - lpos
							_nudge_kind = "onpc_start"
							_nudge_id = oid
							_nudge_wp_idx = -1
							queue_redraw()
							accept_event()
							return

				# 7. Textbox treffen?
				if _last_text_rect_screen.size.x > 4.0 and _last_text_rect_screen.has_point(mb.position):
					edit_started.emit()
					var tpa: Array = active_substep.get("text_pos", [512.0, 645.0])
					var cur_t := Vector2(float(tpa[0]), float(tpa[1])) if tpa.size() >= 2 else Vector2(512.0, 645.0)
					_drag_kind = "text"
					_drag_offset = cur_t - lpos
					_nudge_kind = "text"
					_nudge_id = ""
					accept_event()
					return

				# 8. Klick in eine leere Fläche der Szene -> Fokus komplett aufheben!
				clear_selection()
				empty_stage_clicked.emit()
				accept_event()
				return
			else:
				_drag_kind = ""
				_drag_char_id = ""
				_drag_onpc_id = ""
				_drag_wp_idx = -1
				_drag_ft_idx = -1
				accept_event()
				return

	elif event is InputEventMouseMotion and not _drag_kind.is_empty():
		var mm := event as InputEventMouseMotion
		var lpos := screen_to_stage(mm.position)
		if _drag_kind == "text":
			var np := Vector2(clampf(roundf(lpos.x + _drag_offset.x), 24.0, 1000.0), clampf(roundf(lpos.y + _drag_offset.y), 24.0, 744.0))
			text_pos_changed.emit(np)
		elif _drag_kind == "free_text" and _drag_ft_idx >= 0:
			var np_ft := Vector2(clampf(roundf(lpos.x + _drag_offset.x), 36.0, 988.0), clampf(roundf(lpos.y + _drag_offset.y), 28.0, 740.0))
			free_text_pos_changed.emit(_drag_ft_idx, np_ft)
		elif _drag_kind == "point_dialog":
			var np_pd := Vector2(clampf(roundf(lpos.x + _drag_offset.x), 24.0, 1000.0), clampf(roundf(lpos.y + _drag_offset.y), 24.0, 744.0))
			_last_pdlg_center_logical = np_pd
			point_dialog_pos_changed.emit(np_pd)
		elif _drag_kind == "char" and not _drag_char_id.is_empty():
			var np2 := Vector2(
				clampf(roundf(lpos.x + _drag_offset.x), ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X),
				clampf(roundf(lpos.y + _drag_offset.y), ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y)
			)
			scene_char_pos_changed.emit(_drag_char_id, np2)
		elif _drag_kind == "walk_target" and not _drag_char_id.is_empty():
			var np3 := Vector2(
				clampf(roundf(lpos.x + _drag_offset.x), ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X),
				clampf(roundf(lpos.y + _drag_offset.y), ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y)
			)
			actor_target_moved.emit(_drag_char_id, np3)
		elif _drag_kind == "actor_wp" and not _drag_char_id.is_empty() and _drag_wp_idx >= 0:
			var np_aw := Vector2(
				clampf(roundf(lpos.x), ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X),
				clampf(roundf(lpos.y), ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y)
			)
			actor_waypoint_moved_for.emit(_drag_char_id, _drag_wp_idx, np_aw)
		elif _drag_kind == "onpc_start" and not _drag_onpc_id.is_empty():
			var np_os := Vector2(
				clampf(roundf(lpos.x + _drag_offset.x), ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X),
				clampf(roundf(lpos.y + _drag_offset.y), ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y)
			)
			object_npc_start_moved.emit(_drag_onpc_id, np_os)
		elif _drag_kind == "onpc_target" and not _drag_onpc_id.is_empty():
			var np_ot := Vector2(
				clampf(roundf(lpos.x + _drag_offset.x), ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X),
				clampf(roundf(lpos.y + _drag_offset.y), ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y)
			)
			object_npc_target_moved.emit(_drag_onpc_id, np_ot)
		elif _drag_kind == "onpc_wp" and not _drag_onpc_id.is_empty() and _drag_wp_idx >= 0:
			var np_ow := Vector2(
				clampf(roundf(lpos.x), ObjectNpcDocument.OFFSCREEN_MIN_X, ObjectNpcDocument.OFFSCREEN_MAX_X),
				clampf(roundf(lpos.y), ObjectNpcDocument.OFFSCREEN_MIN_Y, ObjectNpcDocument.OFFSCREEN_MAX_Y)
			)
			object_npc_waypoint_moved.emit(_drag_onpc_id, _drag_wp_idx, np_ow)
		accept_event()


func _try_insert_waypoint_on_line(screen_pos: Vector2, stage_pos: Vector2) -> bool:
	# 1. Prüfen, ob auf einer Figuren-Geh-Linie geklickt wurde (zuerst markierte Figur, dann alle!)
	for cid in _ordered_motion_char_ids():
		var apts := _get_actor_walk_full_path_for(cid)
		for i in range(apts.size() - 1):
			var a := stage_to_screen(apts[i])
			var b := stage_to_screen(apts[i + 1])
			if screen_pos.distance_to(Geometry2D.get_closest_point_to_segment(screen_pos, a, b)) <= 14.0:
				edit_started.emit()
				selected_character_id = cid
				selected_object_npc_id = ""
				character_selected.emit(cid)
				actor_waypoint_added_for.emit(cid, stage_pos)
				return true

	# 2. Prüfen, ob auf einer ObjektNPC-Pfadlinie geklickt wurde
	var ordered: Array = []
	for o in scene_object_npcs:
		if typeof(o) == TYPE_DICTIONARY and str(o.get("id", "")) == selected_object_npc_id:
			ordered.append(o)
	for o in scene_object_npcs:
		if typeof(o) == TYPE_DICTIONARY and str(o.get("id", "")) != selected_object_npc_id:
			ordered.append(o)
	for onpc in ordered:
		if str(onpc.get("behavior", "animate_in_place")) != "move_to_target":
			continue
		var pts := _get_onpc_display_waypoints(onpc)
		for i in range(pts.size() - 1):
			var a := stage_to_screen(pts[i])
			var b := stage_to_screen(pts[i + 1])
			if screen_pos.distance_to(Geometry2D.get_closest_point_to_segment(screen_pos, a, b)) <= 14.0:
				edit_started.emit()
				var oid := str(onpc.get("id", ""))
				selected_object_npc_id = oid
				selected_character_id = ""
				object_npc_selected.emit(oid)
				object_npc_waypoint_added.emit(oid, stage_pos)
				return true
	return false


func _try_remove_waypoint_at(screen_pos: Vector2) -> bool:
	for cid in _ordered_motion_char_ids():
		var apts := _get_actor_walk_full_path_for(cid)
		for wi in range(1, apts.size() - 1):
			if screen_pos.distance_to(stage_to_screen(apts[wi])) <= 14.0:
				edit_started.emit()
				actor_waypoint_removed_for.emit(cid, wi - 1)
				return true
	for onpc in scene_object_npcs:
		if typeof(onpc) != TYPE_DICTIONARY or str(onpc.get("behavior", "animate_in_place")) != "move_to_target":
			continue
		var pts := _get_onpc_display_waypoints(onpc)
		for wi in range(1, pts.size() - 1):
			if screen_pos.distance_to(stage_to_screen(pts[wi])) <= 14.0:
				edit_started.emit()
				object_npc_waypoint_removed.emit(str(onpc.get("id", "")), wi - 1)
				return true
	return false


func _apply_keyboard_nudge(delta: Vector2) -> bool:
	if _nudge_kind.is_empty():
		if not selected_character_id.is_empty():
			_nudge_kind = "char"
			_nudge_id = selected_character_id
		elif not selected_object_npc_id.is_empty():
			_nudge_kind = "onpc_start"
			_nudge_id = selected_object_npc_id
	if _nudge_kind == "point_dialog" and not preview_point_dialog.is_empty():
		var np_pd := Vector2(clampf(_last_pdlg_center_logical.x + delta.x, 24.0, 1000.0), clampf(_last_pdlg_center_logical.y + delta.y, 24.0, 744.0))
		_last_pdlg_center_logical = np_pd
		point_dialog_pos_changed.emit(np_pd)
		return true
	if _nudge_kind == "onpc_start" and not _nudge_id.is_empty():
		var o := _find_onpc_by_id(_nudge_id)
		if o.is_empty():
			return false
		var sp: Array = o.get("start_pos", [360.0, 220.0])
		var np := Vector2(clampf(float(sp[0]) + delta.x, 0.0, 1024.0), clampf(float(sp[1]) + delta.y, 0.0, 768.0))
		object_npc_start_moved.emit(_nudge_id, np)
		return true
	if _nudge_kind == "onpc_target" and not _nudge_id.is_empty():
		var o := _find_onpc_by_id(_nudge_id)
		if o.is_empty():
			return false
		var tp: Array = o.get("target_pos", [620.0, 140.0])
		var np := Vector2(clampf(float(tp[0]) + delta.x, 0.0, 1024.0), clampf(float(tp[1]) + delta.y, 0.0, 768.0))
		object_npc_target_moved.emit(_nudge_id, np)
		return true
	if _nudge_kind == "onpc_wp" and not _nudge_id.is_empty() and _nudge_wp_idx >= 0:
		var o := _find_onpc_by_id(_nudge_id)
		if o.is_empty():
			return false
		var pts := _get_onpc_display_waypoints(o)
		if _nudge_wp_idx + 1 < pts.size() - 1:
			var wp := pts[_nudge_wp_idx + 1] + delta
			object_npc_waypoint_moved.emit(_nudge_id, _nudge_wp_idx, Vector2(clampf(wp.x, 8.0, 1016.0), clampf(wp.y, 8.0, 760.0)))
			return true
	if _nudge_kind == "char" and not _nudge_id.is_empty():
		for sc in scene_characters:
			if typeof(sc) == TYPE_DICTIONARY and str(sc.get("character_id", "")) == _nudge_id:
				var sp: Array = sc.get("start_pos", [512.0, 580.0])
				var np := Vector2(clampf(float(sp[0]) + delta.x, 16.0, 1008.0), clampf(float(sp[1]) + delta.y, 32.0, 760.0))
				scene_char_pos_changed.emit(_nudge_id, np)
				return true
	if _nudge_kind == "walk_target" and not _nudge_id.is_empty() and active_actor_motions.has(_nudge_id):
		var md: Dictionary = active_actor_motions[_nudge_id]
		var wpa: Array = md.get("target_pos", [640.0, 580.0])
		if wpa.size() >= 2:
			var np := Vector2(clampf(float(wpa[0]) + delta.x, 16.0, 1008.0), clampf(float(wpa[1]) + delta.y, 32.0, 760.0))
			actor_target_moved.emit(_nudge_id, np)
			return true
	if _nudge_kind == "actor_wp" and not _nudge_id.is_empty() and _nudge_wp_idx >= 0:
		var apts := _get_actor_walk_full_path_for(_nudge_id)
		if _nudge_wp_idx + 1 < apts.size() - 1:
			var wp := apts[_nudge_wp_idx + 1] + delta
			actor_waypoint_moved_for.emit(_nudge_id, _nudge_wp_idx, Vector2(clampf(wp.x, 8.0, 1016.0), clampf(wp.y, 8.0, 760.0)))
			return true
	if _nudge_kind == "free_text" and not active_substep.is_empty():
		var ftxts: Array = active_substep.get("free_texts", []) if typeof(active_substep.get("free_texts", [])) == TYPE_ARRAY else []
		if _nudge_wp_idx >= 0 and _nudge_wp_idx < ftxts.size() and typeof(ftxts[_nudge_wp_idx]) == TYPE_DICTIONARY:
			var fpa: Array = (ftxts[_nudge_wp_idx] as Dictionary).get("pos", [512.0, 220.0])
			if fpa.size() >= 2:
				var np_f := Vector2(clampf(float(fpa[0]) + delta.x, 36.0, 988.0), clampf(float(fpa[1]) + delta.y, 28.0, 740.0))
				free_text_pos_changed.emit(_nudge_wp_idx, np_f)
				return true
	if _nudge_kind == "text" and not active_substep.is_empty():
		var tpa: Array = active_substep.get("text_pos", [512.0, 645.0])
		if tpa.size() >= 2:
			var np := Vector2(clampf(float(tpa[0]) + delta.x, 24.0, 1000.0), clampf(float(tpa[1]) + delta.y, 24.0, 744.0))
			text_pos_changed.emit(np)
			return true
	return false


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0B111C"), true)
	var stage_rect := get_stage_rect()
	var scale_f := stage_rect.size.x / LOGICAL_SIZE.x
	var font := ThemeDB.fallback_font
	var bundle := _get_bundle()

	# 1. 1024×768 Kulissenbild
	var bg_tex := _load_tex(background_image_path)
	if bg_tex != null:
		draw_texture_rect(bg_tex, stage_rect, false)
	else:
		draw_rect(stage_rect, Color("#182233"), true)
		draw_string(
			font,
			Vector2(stage_rect.position.x + 16.0, stage_rect.position.y + stage_rect.size.y * 0.5 - 6.0),
			"Leeres 1024×768-Szenenbild\n(Rechts ein BMP/PNG-Bild auswählen)",
			HORIZONTAL_ALIGNMENT_CENTER,
			stage_rect.size.x - 32.0,
			14,
			Color("#94A3B8")
		)
	draw_rect(stage_rect, Color("#3B82F6"), false, 1.8)

	# 2. Eigene Geh-Pfade, Zwischenpunkte, Dialog-Marker & Zielpunkte für JEDE Spielfigur & JEDEN NPC!
	for cid in _ordered_motion_char_ids():
		var apts := _get_actor_walk_full_path_for(cid)
		if apts.size() < 2:
			continue
		var md: Dictionary = active_actor_motions.get(cid, {})
		var pmap: Dictionary = md.get("point_dialogs", {})
		var is_sel_char := (cid == selected_character_id and not cid.is_empty())
		var line_col := Color("#FACC15") if is_sel_char else Color("#22D3EE")
		var line_w := 2.8 if is_sel_char else 2.0
		for pi in range(apts.size() - 1):
			draw_dashed_line(stage_to_screen(apts[pi]), stage_to_screen(apts[pi + 1]), line_col, line_w, 7.0)
		for wi in range(1, apts.size() - 1):
			var ws := stage_to_screen(apts[wi])
			var wp_key := "wp_%d" % (wi - 1)
			var dlg_cnt := (pmap.get(wp_key, []) as Array).size() if pmap.has(wp_key) else 0
			var is_active_pt := is_sel_char and selected_point_key == wp_key
			if is_active_pt:
				draw_arc(ws, 10.5, 0.0, TAU, 20, Color("#38BDF8"), 2.4)
			draw_circle(ws, 6.5 if is_sel_char else 4.8, Color("#F97316") if is_sel_char else Color("#FB923C"))
			draw_arc(ws, 6.5 if is_sel_char else 4.8, 0.0, TAU, 16, Color("#FFFFFF"), 1.4)
			if is_sel_char or dlg_cnt > 0:
				var plbl := ("P%d 💬%d" % [wi, dlg_cnt]) if dlg_cnt > 0 else ("P%d" % wi)
				draw_string(font, Vector2(ws.x - 28.0, ws.y - 10.0), plbl, HORIZONTAL_ALIGNMENT_CENTER, 56.0, 10, Color("#FEF08A") if dlg_cnt > 0 else Color("#FDBA74"))
		var target_l := apts[apts.size() - 1]
		var target_s := stage_to_screen(target_l)
		var tr := 8.5 if is_sel_char else 6.8
		var tgt_dlg_cnt := (pmap.get("target", []) as Array).size() if pmap.has("target") else 0
		if is_sel_char and selected_point_key == "target":
			draw_arc(target_s, tr + 4.0, 0.0, TAU, 20, Color("#38BDF8"), 2.4)
		draw_circle(target_s, tr, line_col)
		draw_arc(target_s, tr, 0.0, TAU, 18, Color("#0F172A"), 1.8)
		draw_circle(target_s, 3.0, Color("#0F172A"))
		var ar := str(md.get("after_reach", "stay"))
		if ObjectNpcDocument.is_offscreen_exit_mode(ar):
			var exit_l := ObjectNpcDocument.compute_offscreen_exit_point(target_l, ar)
			draw_dashed_line(target_s, stage_to_screen(exit_l), Color("#F87171"), 2.4, 5.0)
		var cname := _get_char_name(cid)
		var tgt_suffix := (" 💬%d" % tgt_dlg_cnt) if tgt_dlg_cnt > 0 else ""
		var exit_suffix := " ⇢ Rand" if ObjectNpcDocument.is_offscreen_exit_mode(ar) else ""
		draw_string(
			font,
			Vector2(target_s.x - 95.0, target_s.y - 13.0),
			"%s → Ziel (%d,%d)%s%s" % [cname, int(target_l.x), int(target_l.y), tgt_suffix, exit_suffix],
			HORIZONTAL_ALIGNMENT_CENTER,
			190.0,
			10,
			Color("#FEF08A") if is_sel_char else Color("#67E8F9")
		)

	# 2b. Boden-/Hintergrund-ObjektNPCs (layer_level <= 3, z. B. Schneeflocken am Boden – Figuren laufen drüber!)
	for onpc_bg in scene_object_npcs:
		if typeof(onpc_bg) == TYPE_DICTIONARY and int((onpc_bg as Dictionary).get("layer_level", 4)) <= 3:
			_draw_preview_object_npc(onpc_bg, scale_f, font)

	# 3. Platzierte Figuren (ohne Walkmap!) – mit goldenem Fokus-Rahmen & Start-Dialog-Badge!
	for sc in scene_characters:
		if typeof(sc) != TYPE_DICTIONARY:
			continue
		var cid := str(sc.get("character_id", ""))
		var sp: Array = sc.get("start_pos", [512.0, 580.0])
		var lpos := Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(512.0, 580.0)
		var facing := str(sc.get("start_facing", "front"))
		if simulated_positions.has(cid):
			var sim: Dictionary = simulated_positions[cid]
			lpos = sim.get("pos", lpos)
			facing = str(sim.get("facing", facing))
		var is_sel_c := (cid == selected_character_id and not cid.is_empty())
		_draw_preview_character(bundle, cid, str(sc.get("name", "Figur")), lpos, facing, stage_rect, scale_f, font, is_sel_c)
		var c_md: Dictionary = active_actor_motions.get(cid, {})
		var c_pmap: Dictionary = c_md.get("point_dialogs", {})
		var start_dlg_cnt := (c_pmap.get("start", []) as Array).size() if c_pmap.has("start") else 0
		var c_foot := stage_to_screen(lpos)
		if is_sel_c and selected_point_key == "start":
			draw_arc(c_foot, 10.0, 0.0, TAU, 20, Color("#38BDF8"), 2.2)
		if start_dlg_cnt > 0:
			draw_string(font, Vector2(c_foot.x - 36.0, c_foot.y + 14.0), "💬%d Start" % start_dlg_cnt, HORIZONTAL_ALIGNMENT_CENTER, 72.0, 10, Color("#FEF08A"))
		if lpos.x < 0.0 or lpos.x > 1024.0 or lpos.y < 0.0 or lpos.y > 768.0:
			var edge_s := Vector2(
				clampf(c_foot.x, stage_rect.position.x + 48.0, stage_rect.end.x - 48.0),
				clampf(c_foot.y, stage_rect.position.y + 22.0, stage_rect.end.y - 22.0)
			)
			draw_rect(Rect2(edge_s.x - 52.0, edge_s.y - 12.0, 104.0, 20.0), Color(0.10, 0.14, 0.24, 0.90), true)
			draw_rect(Rect2(edge_s.x - 52.0, edge_s.y - 12.0, 104.0, 20.0), Color("#FACC15") if is_sel_c else Color("#38BDF8"), false, 1.4)
			draw_string(font, Vector2(edge_s.x - 50.0, edge_s.y + 2.0), "⇢ Außen: %s" % str(sc.get("name", "Figur")), HORIZONTAL_ALIGNMENT_CENTER, 100.0, 10, Color("#FEF08A"))

	# 4. Vordergrund-/Luft-ObjektNPCs (layer_level >= 4, z. B. Gewitterwolken, fliegende Krähen)
	for onpc in scene_object_npcs:
		if typeof(onpc) == TYPE_DICTIONARY and int((onpc as Dictionary).get("layer_level", 4)) >= 4:
			_draw_preview_object_npc(onpc, scale_f, font)

	# 5. Frei ziehbare Textbox des aktuellen Unterschritts
	_last_text_rect_screen = Rect2()
	var text := str(active_substep.get("text", "")).strip_edges()
	if not text.is_empty():
		var eff_font_id := preview_font_override_id if not preview_font_override_id.is_empty() else str(active_substep.get("font_id", ""))
		var step_font := FontManager.load_font(eff_font_id, bundle)
		if step_font == null:
			step_font = font
		var fsize := clampi(int(roundf(float(active_substep.get("font_size", 22)) * scale_f)), 10, 48)
		var text_col := Color.html(str(active_substep.get("text_color", "#FFFFFF")))
		var out_col := Color.html(str(active_substep.get("outline_color", "#000000")))
		var out_sz := clampi(int(roundf(float(active_substep.get("outline_size", 3)) * scale_f)), 0, 12)
		var show_bar := bool(active_substep.get("show_text_bar", true))

		var tpa: Array = active_substep.get("text_pos", [512.0, 645.0])
		var ltx := float(tpa[0]) if tpa.size() >= 2 else 512.0
		var lty := float(tpa[1]) if tpa.size() >= 2 else 645.0
		var desired_w := clampf(float(active_substep.get("text_width", 680.0)), 180.0, 992.0) * scale_f
		var pad_x := 12.0 * scale_f
		var wrapped := _wrap_lines(step_font, text, fsize, maxf(80.0, desired_w - pad_x * 2.0))
		var line_h := float(fsize) + 5.0 * scale_f
		var box_h := clampf(14.0 * scale_f + float(wrapped.size()) * line_h + 8.0 * scale_f, 32.0 * scale_f, stage_rect.size.y - 12.0)
		var box_w := minf(desired_w, stage_rect.size.x - 12.0)

		var cs := stage_to_screen(Vector2(ltx, lty))
		var bx := clampf(cs.x - box_w * 0.5, stage_rect.position.x + 6.0, stage_rect.end.x - box_w - 6.0)
		var by := clampf(cs.y - box_h * 0.5, stage_rect.position.y + 6.0, stage_rect.end.y - box_h - 6.0)
		var box := Rect2(bx, by, box_w, box_h)
		_last_text_rect_screen = box

		if show_bar:
			draw_rect(box, Color(0.04, 0.06, 0.10, 0.84), true)
		draw_rect(box, Color("#FACC15"), false, 1.6)

		var ty := box.position.y + float(fsize) + 6.0 * scale_f
		for ln in wrapped:
			if ty > box.end.y - 2.0:
				break
			var pos := Vector2(box.position.x + pad_x, ty)
			if out_sz > 0:
				draw_string_outline(step_font, pos, ln, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - pad_x * 2.0, fsize, out_sz, out_col)
			draw_string(step_font, pos, ln, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - pad_x * 2.0, fsize, text_col)
			ty += line_h

	# 5a. Bis zu 5 freie Szenen-/Ereignis-/Off-Stimmen-Textfelder (v2.1.3)
	_draw_preview_free_texts(bundle, stage_rect, scale_f, font)

	# 5b. Live-Vorschau des gerade ausgewählten Start-/Wegpunkt-Dialogs (Figuren, NPCs & ObjektNPCs)
	_draw_preview_point_dialog(bundle, stage_rect, scale_f, font)

	# 6. Kleines Black.bmp-Badge oben rechts, wenn aktiviert
	if show_black_fade_badge:
		var br := Rect2(stage_rect.end.x - 172.0, stage_rect.position.y + 6.0, 166.0, 22.0)
		draw_rect(br, Color(0.05, 0.05, 0.08, 0.85), true)
		draw_rect(br, Color("#94A3B8"), false, 1.0)
		draw_string(font, Vector2(br.position.x + 6.0, br.end.y - 6.0), "◐ Blende: Black.bmp", HORIZONTAL_ALIGNMENT_LEFT, 156.0, 11, Color("#E2E8F0"))


func _draw_preview_object_npc(onpc: Dictionary, scale_f: float, font: Font) -> void:
	var oid := str(onpc.get("id", ""))
	var is_sel := (oid == selected_object_npc_id and not oid.is_empty())
	var osp: Array = onpc.get("start_pos", [360.0, 220.0])
	var start_l := Vector2(float(osp[0]), float(osp[1])) if osp.size() >= 2 else Vector2(360.0, 220.0)
	var start_s := stage_to_screen(start_l)
	var frames: Array = onpc.get("frames", [])
	var tex: Texture2D = _load_tex(str(frames[0])) if not frames.is_empty() else null
	var sc_f := clampf(float(onpc.get("scale", 1.0)), 0.1, 4.0)
	var opmap: Dictionary = onpc.get("point_dialogs", {})

	if str(onpc.get("behavior", "animate_in_place")) == "move_to_target":
		var pts := _get_onpc_display_waypoints(onpc)
		var line_col := Color("#FACC15") if is_sel else Color("#2DD4BF")
		var line_w := 2.8 if is_sel else 2.0
		for pi in range(pts.size() - 1):
			draw_dashed_line(stage_to_screen(pts[pi]), stage_to_screen(pts[pi + 1]), line_col, line_w, 6.0)
		for wi in range(1, pts.size() - 1):
			var ws := stage_to_screen(pts[wi])
			var wp_key := "wp_%d" % (wi - 1)
			var odlg_cnt := (opmap.get(wp_key, []) as Array).size() if opmap.has(wp_key) else 0
			if is_sel and selected_point_key == wp_key:
				draw_arc(ws, 10.5, 0.0, TAU, 20, Color("#38BDF8"), 2.4)
			draw_circle(ws, 6.5 if is_sel else 4.8, Color("#F97316") if is_sel else Color("#FB923C"))
			draw_arc(ws, 6.5 if is_sel else 4.8, 0.0, TAU, 16, Color("#FFF7ED"), 1.4)
			if is_sel or odlg_cnt > 0:
				var olbl := ("P%d 💬%d" % [wi, odlg_cnt]) if odlg_cnt > 0 else ("P%d" % wi)
				draw_string(font, Vector2(ws.x - 28.0, ws.y - 10.0), olbl, HORIZONTAL_ALIGNMENT_CENTER, 56.0, 10, Color("#FEF08A") if odlg_cnt > 0 else Color("#FDBA74"))
		var tgt_l := pts[pts.size() - 1]
		var tgt_s := stage_to_screen(tgt_l)
		var tgt_r := 8.5 if is_sel else 6.8
		var otgt_cnt := (opmap.get("target", []) as Array).size() if opmap.has("target") else 0
		if is_sel and selected_point_key == "target":
			draw_arc(tgt_s, tgt_r + 4.0, 0.0, TAU, 20, Color("#38BDF8"), 2.4)
		draw_circle(tgt_s, tgt_r, line_col)
		draw_arc(tgt_s, tgt_r, 0.0, TAU, 18, Color("#0F172A"), 1.8)
		draw_circle(tgt_s, 2.8, Color("#0F172A"))
		var oar := str(onpc.get("after_reach", "hide_at_target"))
		if ObjectNpcDocument.is_offscreen_exit_mode(oar):
			var oexit_l := ObjectNpcDocument.compute_offscreen_exit_point(tgt_l, oar)
			draw_dashed_line(tgt_s, stage_to_screen(oexit_l), Color("#F87171"), 2.2, 5.0)
		if is_sel or otgt_cnt > 0:
			var osuf := (" 💬%d" % otgt_cnt) if otgt_cnt > 0 else ""
			draw_string(font, Vector2(tgt_s.x - 62.0, tgt_s.y - 12.0), "Ziel (%d,%d)%s" % [int(tgt_l.x), int(tgt_l.y), osuf], HORIZONTAL_ALIGNMENT_CENTER, 124.0, 10, Color("#FEF08A"))

	if tex != null:
		var sw := float(tex.get_width()) * sc_f * scale_f
		var sh := float(tex.get_height()) * sc_f * scale_f
		var trect := Rect2(start_s.x - sw * 0.5, start_s.y - sh * 0.5, sw, sh)
		draw_texture_rect(tex, trect, false)
		if is_sel:
			draw_rect(trect.grow(3.0), Color("#FACC15"), false, 2.2)
	else:
		draw_circle(start_s, 14.0, Color("#14B8A6"))
		draw_arc(start_s, 14.0, 0.0, TAU, 20, Color("#FACC15") if is_sel else Color("#CCFBF1"), 2.2 if is_sel else 1.6)
	var ostart_cnt := (opmap.get("start", []) as Array).size() if opmap.has("start") else 0
	if is_sel and selected_point_key == "start":
		draw_arc(start_s, 18.0, 0.0, TAU, 20, Color("#38BDF8"), 2.0)
	var lbl_col := Color("#FEF08A") if is_sel else Color("#5EEAD4")
	var o_name_lbl := "🐦 %s" % str(onpc.get("name", "ObjektNPC"))
	if int(onpc.get("layer_level", 4)) <= 3:
		o_name_lbl += " ⬇"
	if ostart_cnt > 0:
		o_name_lbl += " 💬%d" % ostart_cnt
	if bool(onpc.get("persist_across_substeps", false)):
		o_name_lbl += " ↻"
	draw_string(font, Vector2(start_s.x - 85.0, start_s.y - 18.0), o_name_lbl, HORIZONTAL_ALIGNMENT_CENTER, 170.0, 11, lbl_col)


func _draw_preview_free_texts(bundle: Dictionary, stage_rect: Rect2, scale_f: float, fallback_font: Font) -> void:
	_last_free_text_rects.clear()
	if active_substep.is_empty():
		return
	var ftxts: Variant = active_substep.get("free_texts", [])
	if typeof(ftxts) != TYPE_ARRAY:
		return
	var arr: Array = ftxts
	for i in range(arr.size()):
		if typeof(arr[i]) != TYPE_DICTIONARY:
			_last_free_text_rects.append(Rect2())
			continue
		var ft: Dictionary = arr[i]
		var txt := str(ft.get("text", "")).strip_edges()
		if txt.is_empty():
			txt = "(Szenen-Text %d)" % (i + 1)
		var eff_fid := free_text_font_override_id if (free_text_font_override_idx == i and not free_text_font_override_id.is_empty()) else str(ft.get("font_id", ""))
		var ft_font := FontManager.load_font(eff_fid, bundle)
		if ft_font == null:
			ft_font = fallback_font
		var fsize := clampi(int(roundf(float(ft.get("font_size", 24)) * scale_f)), 10, 64)
		var text_col := Color.html(str(ft.get("text_color", "#FFF1A8")))
		var out_col := Color.html(str(ft.get("outline_color", "#000000")))
		var out_sz := clampi(int(roundf(float(ft.get("outline_size", 3)) * scale_f)), 0, 14)
		var show_bg := bool(ft.get("show_bg", true))
		var bg_col := Color.html(str(ft.get("bg_color", "#0A0F1A")))
		bg_col.a = clampf(float(ft.get("bg_alpha", 0.84)), 0.0, 1.0)

		var pa: Array = ft.get("pos", [512.0, 220.0])
		var lx := float(pa[0]) if pa.size() >= 2 else 512.0
		var ly := float(pa[1]) if pa.size() >= 2 else 220.0
		var desired_w := clampf(float(ft.get("width", 380.0)), 120.0, 960.0) * scale_f
		var pad_x := 14.0 * scale_f
		var wrapped := _wrap_lines(ft_font, txt, fsize, maxf(80.0, desired_w - pad_x * 2.0))
		var longest := 80.0 * scale_f
		for fln in wrapped:
			longest = maxf(longest, ft_font.get_string_size(fln, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x)
		var box_w := clampf(longest + pad_x * 2.0, 110.0 * scale_f, minf(desired_w, stage_rect.size.x - 16.0))
		var line_h := float(fsize) + 6.0 * scale_f
		var box_h := clampf(14.0 * scale_f + float(wrapped.size()) * line_h + 10.0 * scale_f, 34.0 * scale_f, stage_rect.size.y - 16.0)
		var cs := stage_to_screen(Vector2(lx, ly))
		var bx := clampf(cs.x - box_w * 0.5, stage_rect.position.x + 8.0, maxf(stage_rect.position.x + 8.0, stage_rect.end.x - box_w - 8.0))
		var by := clampf(cs.y - box_h * 0.5, stage_rect.position.y + 8.0, maxf(stage_rect.position.y + 8.0, stage_rect.end.y - box_h - 8.0))
		var box := Rect2(bx, by, box_w, box_h)
		_last_free_text_rects.append(box)

		if show_bg and bg_col.a > 0.01:
			var sb := StyleBoxFlat.new()
			sb.bg_color = bg_col
			sb.corner_radius_top_left = 8
			sb.corner_radius_top_right = 8
			sb.corner_radius_bottom_left = 8
			sb.corner_radius_bottom_right = 8
			draw_style_box(sb, box)
		var is_sel_ft := (i == selected_free_text_idx)
		draw_rect(box.grow(2.0), Color("#FACC15") if is_sel_ft else Color("#C084FC"), false, 2.0 if is_sel_ft else 1.4)
		draw_string(fallback_font, Vector2(box.position.x + 4.0, box.position.y - 4.0), "✦ Szenen-Text #%d (ziehbar)" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, 210.0, 10, Color("#FEF08A") if is_sel_ft else Color("#E9D5FF"))

		var ty := box.position.y + float(fsize) + 8.0 * scale_f
		for fln in wrapped:
			if ty > box.end.y - 3.0:
				break
			var tpos := Vector2(box.position.x + pad_x, ty)
			if out_sz > 0:
				draw_string_outline(ft_font, tpos, fln, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - pad_x * 2.0, fsize, out_sz, out_col)
			draw_string(ft_font, tpos, fln, HORIZONTAL_ALIGNMENT_CENTER, box.size.x - pad_x * 2.0, fsize, text_col)
			ty += line_h


func _draw_preview_point_dialog(bundle: Dictionary, stage_rect: Rect2, scale_f: float, fallback_font: Font) -> void:
	_last_pdlg_rect_screen = Rect2()
	if preview_point_dialog.is_empty():
		return
	var pd_text := str(preview_point_dialog.get("text", "")).strip_edges()
	if pd_text.is_empty():
		return

	var ui_style := UiStyleDocument.get_active_style(bundle) if not bundle.is_empty() else {}
	var dlg_box_style := str(ui_style.get("dialog_box_style", "shadow_box"))
	var show_prefix := bool(ui_style.get("show_speaker_prefix_above_head", false))
	var pd_name := str(preview_point_dialog.get("name", "")).strip_edges()
	var is_onpc := str(preview_point_dialog.get("kind", "char")) == "onpc"
	var owner_id := str(preview_point_dialog.get("owner_id", "")).strip_edges()
	var anchor_lpos: Vector2 = preview_point_dialog.get("anchor_pos", Vector2(512.0, 560.0))

	var eff_fid := point_dialog_font_override_id
	if eff_fid.is_empty():
		eff_fid = str(preview_point_dialog.get("font_id", "")).strip_edges()
	if eff_fid.is_empty():
		eff_fid = str(preview_point_dialog.get("fallback_font_id", "")).strip_edges()
	var pd_font := FontManager.load_font(eff_fid, bundle) if not eff_fid.is_empty() else null
	if pd_font == null:
		pd_font = fallback_font

	var base_fsize := int(preview_point_dialog.get("font_size", 20))
	if base_fsize <= 0:
		base_fsize = 20
	var pd_fsize := clampi(int(roundf(float(base_fsize) * scale_f)), 10, 64)
	var pd_col := Color.html(str(preview_point_dialog.get("color", "#FFF1A8")))
	var pd_out_col := Color.html(str(preview_point_dialog.get("outline_color", "#000000")))
	var pd_out_sz := clampi(int(roundf(float(preview_point_dialog.get("outline_size", 3)) * scale_f)), 0, 12)
	if dlg_box_style == "floating_outline":
		pd_out_sz = maxi(pd_out_sz, maxi(3, int(roundf(4.0 * scale_f))))

	var pd_pad_x := 14.0 * scale_f
	var extra_left := 12.0 * scale_f if dlg_box_style == "modern_accent" else 0.0
	var max_w := minf(520.0 * scale_f, stage_rect.size.x - 24.0)
	var full_line := ("%s: %s" % [pd_name, pd_text]) if (show_prefix and not pd_name.is_empty()) else pd_text
	var wrapped := _wrap_lines(pd_font, full_line, pd_fsize, maxf(100.0, max_w - pd_pad_x * 2.0 - extra_left))
	var longest_w := 120.0 * scale_f
	for wln in wrapped:
		longest_w = maxf(longest_w, pd_font.get_string_size(wln, HORIZONTAL_ALIGNMENT_LEFT, -1, pd_fsize).x)
	var b_w := clampf(longest_w + pd_pad_x * 2.0 + extra_left, 140.0 * scale_f, max_w)
	var b_line_h := float(pd_fsize) + 6.0 * scale_f
	var b_h := clampf(12.0 * scale_f + float(wrapped.size()) * b_line_h + 10.0 * scale_f, 34.0 * scale_f, stage_rect.size.y * 0.55)

	var anchor_s := stage_to_screen(anchor_lpos)
	var margin := 10.0 * clampf(scale_f, 0.75, 1.5)
	var b_rect: Rect2
	var raw_cpos: Variant = preview_point_dialog.get("custom_pos", [])
	var has_custom := typeof(raw_cpos) == TYPE_ARRAY and (raw_cpos as Array).size() >= 2
	if has_custom:
		var cpa: Array = raw_cpos
		var cs := stage_to_screen(Vector2(float(cpa[0]), float(cpa[1])))
		var bx := clampf(cs.x - b_w * 0.5, stage_rect.position.x + margin, maxf(stage_rect.position.x + margin, stage_rect.end.x - b_w - margin))
		var by := clampf(cs.y - b_h * 0.5, stage_rect.position.y + margin, maxf(stage_rect.position.y + margin, stage_rect.end.y - b_h - margin))
		b_rect = Rect2(bx, by, b_w, b_h)
	else:
		# Echte Sprite-Oberkante der Figur am Ankerpunkt bestimmen (niemals über dem Kopf!)
		var sprite_h := 84.0 * scale_f
		if not is_onpc and not owner_id.is_empty():
			var ch := CharacterDocument.find_character(bundle, owner_id)
			var cscale := clampf(float(ch.get("scale", 1.0)), 0.1, 5.0) if not ch.is_empty() else 1.0
			var fpath := CharacterDocument.get_frame_path_at_time(ch, "idle_front", 0.0) if not ch.is_empty() else ""
			var tex := _load_tex(fpath) if not fpath.is_empty() else null
			if tex != null:
				sprite_h = float(tex.get_height()) * cscale * scale_f
		elif is_onpc:
			sprite_h = 46.0 * scale_f
		var head_top_y := anchor_s.y - sprite_h
		var gap := maxf(14.0, 18.0 * scale_f)
		var bx := clampf(anchor_s.x - b_w * 0.5, stage_rect.position.x + margin, maxf(stage_rect.position.x + margin, stage_rect.end.x - b_w - margin))
		var desired_by := head_top_y - gap - b_h
		var by := clampf(desired_by, stage_rect.position.y + margin, maxf(stage_rect.position.y + margin, stage_rect.end.y - b_h - margin))
		b_rect = Rect2(bx, by, b_w, b_h)

	_last_pdlg_rect_screen = b_rect
	_last_pdlg_center_logical = screen_to_stage(b_rect.get_center())

	# Dialogbox exakt im gewählten Stil zeichnen
	if dlg_box_style != "floating_outline":
		var sb := StyleBoxFlat.new()
		sb.corner_radius_top_left = 10
		sb.corner_radius_top_right = 10
		sb.corner_radius_bottom_left = 10
		sb.corner_radius_bottom_right = 10
		if dlg_box_style == "modern_accent":
			sb.bg_color = Color(0.03, 0.04, 0.08, 0.78)
			sb.border_width_left = 1
			sb.border_width_top = 1
			sb.border_width_right = 1
			sb.border_width_bottom = 1
			sb.border_color = Color(1.0, 1.0, 1.0, 0.12)
			draw_style_box(sb, b_rect)
			draw_rect(Rect2(b_rect.position.x + 8.0, b_rect.position.y + 7.0, 3.5, maxf(10.0, b_rect.size.y - 14.0)), pd_col, true)
		elif dlg_box_style == "framed_bubble":
			sb.bg_color = Color(0.04, 0.06, 0.11, 0.90)
			sb.border_width_left = 2
			sb.border_width_top = 2
			sb.border_width_right = 2
			sb.border_width_bottom = 2
			sb.border_color = pd_col.darkened(0.12)
			draw_style_box(sb, b_rect)
		else:
			sb.bg_color = Color(0.02, 0.03, 0.06, 0.68)
			draw_style_box(sb, b_rect)

	# Dezenter Ziehbar-Rahmen & Hinweis-Badge nur im Editor!
	draw_rect(b_rect.grow(2.0), Color("#38BDF8") if _nudge_kind == "point_dialog" else Color(0.22, 0.74, 0.97, 0.72), false, 1.6)
	var badge_txt := "💬 Dialog (ziehbar · frei)" if has_custom else "💬 Dialog (ziehbar)"
	draw_string(fallback_font, Vector2(b_rect.position.x + 4.0, b_rect.position.y - 4.0), badge_txt, HORIZONTAL_ALIGNMENT_LEFT, 220.0, 10, Color("#7DD3FC"))

	var align_mode := HORIZONTAL_ALIGNMENT_LEFT if dlg_box_style == "modern_accent" else HORIZONTAL_ALIGNMENT_CENTER
	var py := b_rect.position.y + float(pd_fsize) + 8.0 * scale_f
	var text_w := maxf(40.0, b_rect.size.x - pd_pad_x * 2.0 - extra_left)
	for wln in wrapped:
		if py > b_rect.end.y - 3.0:
			break
		var tpos := Vector2(b_rect.position.x + pd_pad_x + extra_left, py)
		if pd_out_sz > 0:
			draw_string_outline(pd_font, tpos, wln, align_mode, text_w, pd_fsize, pd_out_sz, pd_out_col)
		draw_string(pd_font, tpos, wln, align_mode, text_w, pd_fsize, pd_col)
		py += b_line_h


func _draw_preview_character(
	bundle: Dictionary,
	cid: String,
	fallback_name: String,
	lpos: Vector2,
	facing: String,
	stage_rect: Rect2,
	scale_f: float,
	font: Font,
	is_selected: bool = false
) -> void:
	var foot := stage_rect.position + lpos * scale_f
	var ch := CharacterDocument.find_character(bundle, cid) if not cid.is_empty() else {}
	var frame_path := CharacterDocument.get_frame_path_at_time(ch, "idle_" + facing, 0.0) if not ch.is_empty() else ""
	var tex := _load_tex(frame_path) if not frame_path.is_empty() else null
	var cscale := clampf(float(ch.get("scale", 1.0)), 0.1, 5.0) if not ch.is_empty() else 1.0
	var top_y := foot.y - 84.0 * scale_f
	var box_rect := Rect2(foot.x - 20.0 * scale_f, foot.y - 86.0 * scale_f, 40.0 * scale_f, 88.0 * scale_f)
	if tex != null:
		var sw := float(tex.get_width()) * cscale * scale_f
		var sh := float(tex.get_height()) * cscale * scale_f
		var srect := Rect2(foot.x - sw * 0.5, foot.y - sh, sw, sh)
		draw_texture_rect(tex, srect, false)
		top_y = srect.position.y
		box_rect = srect
	else:
		var w := 34.0 * scale_f
		var h := 82.0 * scale_f
		draw_rect(Rect2(foot.x - w * 0.5, foot.y - h * 0.72, w, h * 0.72), Color("#38BDF8"), true)
		draw_circle(Vector2(foot.x, foot.y - h * 0.86), w * 0.36, Color("#FDE68A"))
		top_y = foot.y - h
		box_rect = Rect2(foot.x - w * 0.5, foot.y - h, w, h)
	if is_selected:
		draw_rect(box_rect.grow(4.0), Color("#FACC15"), false, 2.4)
	draw_circle(foot, 5.5 if is_selected else 4.5, Color("#FACC15") if is_selected else Color("#F59E0B"))
	var dir_lbl: String = str({"front": "↓", "back": "↑", "left": "←", "right": "→"}.get(facing, "↓"))
	var cname := str(ch.get("name", fallback_name)) if not ch.is_empty() else fallback_name
	draw_string(font, Vector2(foot.x - 75.0, top_y - 7.0), "%s %s" % [cname, dir_lbl], HORIZONTAL_ALIGNMENT_CENTER, 150.0, 11, Color("#FEF08A") if is_selected else Color("#E2E8F0"))


func _wrap_lines(font: Font, text: String, fsize: int, max_w: float) -> Array[String]:
	var lines: Array[String] = []
	for para in text.split("\n"):
		var words := para.split(" ")
		var cur := ""
		for w in words:
			var cand := w if cur.is_empty() else (cur + " " + w)
			if font.get_string_size(cand, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x <= max_w or cur.is_empty():
				cur = cand
			else:
				lines.append(cur)
				cur = w
		if not cur.is_empty():
			lines.append(cur)
	return lines
