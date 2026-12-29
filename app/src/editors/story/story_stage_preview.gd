class_name StoryStagePreview
extends Control

## Interaktive 1024×768-Kulissenvorschau (v2.0.5) für Prolog, Epilog & Zwischensequenzen:
## - Zeigt das 1024×768-Szenenbild (BMP/PNG) im korrekten 4:3-Seitenverhältnis ohne Abschneiden
## - Zeigt alle platzierten Figuren (ohne Walkmap) inkl. echter Sprites, Blickrichtung & Geh-Pfeil
## - Lässt den Text des aktuellen Unterschritts frei per Maus überall auf 1024×768 ziehen
## - Lässt Figuren-Startpunkte und Geh-Zielpunkte per 1 Klick oder Ziehen direkt auf der Kulisse setzen

signal text_pos_changed(new_pos: Vector2)
signal scene_char_pos_changed(char_id: String, new_pos: Vector2)
signal place_char_clicked(stage_pos: Vector2)
signal walk_target_clicked(stage_pos: Vector2)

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
var simulated_positions: Dictionary = {} # char_id -> {pos: Vector2, facing: String}
var active_substep: Dictionary = {}
var show_black_fade_badge: bool = false

var _tex_cache: Dictionary = {}
var _drag_kind: String = "" # "", "text", "char", "walk_target"
var _drag_char_id: String = ""
var _drag_offset: Vector2 = Vector2.ZERO
var _last_text_rect_screen: Rect2 = Rect2()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func invalidate_textures() -> void:
	_tex_cache.clear()
	queue_redraw()


func set_preview_state(
	bg_path: String,
	p_scene_chars: Array,
	p_sim_positions: Dictionary,
	p_substep: Dictionary,
	p_black_fade: bool = false,
	p_object_npcs: Array = []
) -> void:
	background_image_path = bg_path
	scene_characters = p_scene_chars
	scene_object_npcs = p_object_npcs
	simulated_positions = p_sim_positions
	active_substep = p_substep
	show_black_fade_badge = p_black_fade
	queue_redraw()


func get_stage_rect() -> Rect2:
	var pad := 10.0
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
	return Vector2(clampf(p.x, 0.0, LOGICAL_SIZE.x), clampf(p.y, 0.0, LOGICAL_SIZE.y))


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


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var lpos := screen_to_stage(mb.position)
				if preview_tool == PreviewTool.CLICK_CHAR_START:
					place_char_clicked.emit(lpos)
					accept_event()
					return
				if preview_tool == PreviewTool.CLICK_WALK_TARGET:
					walk_target_clicked.emit(lpos)
					accept_event()
					return
				# Standard-Modus: Textbox, Zielpunkt oder Figur direkt ziehen
				if _last_text_rect_screen.size.x > 4.0 and _last_text_rect_screen.has_point(mb.position):
					var tpa: Array = active_substep.get("text_pos", [512.0, 645.0])
					var cur_t := Vector2(float(tpa[0]), float(tpa[1])) if tpa.size() >= 2 else Vector2(512.0, 645.0)
					_drag_kind = "text"
					_drag_offset = cur_t - lpos
					accept_event()
					return
				# Geh-Zielpunkt treffen?
				if str(active_substep.get("actor_action", "none")) == "walk_to":
					var wpa: Array = active_substep.get("actor_target_pos", [640.0, 580.0])
					if wpa.size() >= 2:
						var ws := stage_to_screen(Vector2(float(wpa[0]), float(wpa[1])))
						if mb.position.distance_to(ws) <= 18.0:
							_drag_kind = "walk_target"
							accept_event()
							return
				# Figur treffen?
				for sc in scene_characters:
					if typeof(sc) != TYPE_DICTIONARY:
						continue
					var cid := str(sc.get("character_id", ""))
					var sp: Array = sc.get("start_pos", [512.0, 580.0])
					var cpos := Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(512.0, 580.0)
					var cs := stage_to_screen(cpos)
					var hit_r := Rect2(cs.x - 28.0, cs.y - 96.0, 56.0, 104.0)
					if hit_r.has_point(mb.position):
						_drag_kind = "char"
						_drag_char_id = cid
						_drag_offset = cpos - lpos
						accept_event()
						return
			else:
				_drag_kind = ""
				_drag_char_id = ""
				accept_event()
				return
	elif event is InputEventMouseMotion and not _drag_kind.is_empty():
		var mm := event as InputEventMouseMotion
		var lpos := screen_to_stage(mm.position)
		if _drag_kind == "text":
			var np := Vector2(clampf(roundf(lpos.x + _drag_offset.x), 24.0, 1000.0), clampf(roundf(lpos.y + _drag_offset.y), 24.0, 744.0))
			text_pos_changed.emit(np)
		elif _drag_kind == "char" and not _drag_char_id.is_empty():
			var np2 := Vector2(clampf(roundf(lpos.x + _drag_offset.x), 16.0, 1008.0), clampf(roundf(lpos.y + _drag_offset.y), 32.0, 760.0))
			scene_char_pos_changed.emit(_drag_char_id, np2)
		elif _drag_kind == "walk_target":
			var np3 := Vector2(clampf(roundf(lpos.x), 16.0, 1008.0), clampf(roundf(lpos.y), 32.0, 760.0))
			walk_target_clicked.emit(np3)
		accept_event()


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

	# 2. Platzierte Figuren (ohne Walkmap!)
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
		_draw_preview_character(bundle, cid, str(sc.get("name", "Figur")), lpos, facing, stage_rect, scale_f, font)

	# 2b. Platzierte ObjektNPCs (Tiere / bewegliche Objekte – frei im Raum & in der Luft!)
	for onpc in scene_object_npcs:
		if typeof(onpc) != TYPE_DICTIONARY:
			continue
		var osp: Array = onpc.get("start_pos", [360.0, 220.0])
		var start_l := Vector2(float(osp[0]), float(osp[1])) if osp.size() >= 2 else Vector2(360.0, 220.0)
		var start_s := stage_to_screen(start_l)
		var frames: Array = onpc.get("frames", [])
		var tex: Texture2D = _load_tex(str(frames[0])) if not frames.is_empty() else null
		var sc_f := clampf(float(onpc.get("scale", 1.0)), 0.1, 4.0)
		if tex != null:
			var sw := float(tex.get_width()) * sc_f * scale_f
			var sh := float(tex.get_height()) * sc_f * scale_f
			draw_texture_rect(tex, Rect2(start_s.x - sw * 0.5, start_s.y - sh * 0.5, sw, sh), false)
		else:
			draw_circle(start_s, 14.0, Color("#14B8A6"))
			draw_arc(start_s, 14.0, 0.0, TAU, 20, Color("#CCFBF1"), 1.6)
		draw_string(font, Vector2(start_s.x - 65.0, start_s.y - 18.0), "🐦 %s" % str(onpc.get("name", "ObjektNPC")), HORIZONTAL_ALIGNMENT_CENTER, 130.0, 11, Color("#5EEAD4"))
		if str(onpc.get("behavior", "animate_in_place")) == "move_to_target":
			var otp: Array = onpc.get("target_pos", [620.0, 140.0])
			var tgt_l := Vector2(float(otp[0]), float(otp[1])) if otp.size() >= 2 else Vector2(620.0, 140.0)
			var tgt_s := stage_to_screen(tgt_l)
			draw_dashed_line(start_s, tgt_s, Color("#2DD4BF"), 2.2, 6.0)
			draw_circle(tgt_s, 6.5, Color("#2DD4BF"))

	# 3. Geh-Pfeil & Zielpunkt, wenn im aktuellen Unterschritt „Gehen bis Zielpunkt“ aktiv ist
	if str(active_substep.get("actor_action", "none")) == "walk_to":
		var aid := str(active_substep.get("actor_character_id", ""))
		var wpa: Array = active_substep.get("actor_target_pos", [640.0, 580.0])
		var target_l := Vector2(float(wpa[0]), float(wpa[1])) if wpa.size() >= 2 else Vector2(640.0, 580.0)
		var target_s := stage_to_screen(target_l)
		if not aid.is_empty():
			var from_l := Vector2(512.0, 580.0)
			if simulated_positions.has(aid):
				from_l = simulated_positions[aid].get("pos", from_l)
			else:
				for sc2 in scene_characters:
					if typeof(sc2) == TYPE_DICTIONARY and str(sc2.get("character_id", "")) == aid:
						var spa: Array = sc2.get("start_pos", [512.0, 580.0])
						if spa.size() >= 2:
							from_l = Vector2(float(spa[0]), float(spa[1]))
						break
			var from_s := stage_to_screen(from_l)
			draw_dashed_line(from_s, target_s, Color("#22D3EE"), 2.4, 7.0)
		draw_circle(target_s, 8.0, Color("#22D3EE"))
		draw_circle(target_s, 3.5, Color("#0F172A"))
		draw_string(font, Vector2(target_s.x - 55.0, target_s.y - 12.0), "Ziel (%d,%d)" % [int(target_l.x), int(target_l.y)], HORIZONTAL_ALIGNMENT_CENTER, 110.0, 11, Color("#67E8F9"))

	# 4. Frei ziehbare Textbox des aktuellen Unterschritts
	_last_text_rect_screen = Rect2()
	var text := str(active_substep.get("text", "")).strip_edges()
	if not text.is_empty():
		var step_font := FontManager.load_font(str(active_substep.get("font_id", "")), bundle)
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

	# 5. Kleines Black.bmp-Badge oben rechts, wenn aktiviert
	if show_black_fade_badge:
		var br := Rect2(stage_rect.end.x - 172.0, stage_rect.position.y + 6.0, 166.0, 22.0)
		draw_rect(br, Color(0.05, 0.05, 0.08, 0.85), true)
		draw_rect(br, Color("#94A3B8"), false, 1.0)
		draw_string(font, Vector2(br.position.x + 6.0, br.end.y - 6.0), "◐ Blende: Black.bmp", HORIZONTAL_ALIGNMENT_LEFT, 156.0, 11, Color("#E2E8F0"))


func _draw_preview_character(
	bundle: Dictionary,
	cid: String,
	fallback_name: String,
	lpos: Vector2,
	facing: String,
	stage_rect: Rect2,
	scale_f: float,
	font: Font
) -> void:
	var foot := stage_rect.position + lpos * scale_f
	var ch := CharacterDocument.find_character(bundle, cid) if not cid.is_empty() else {}
	var frame_path := CharacterDocument.get_frame_path_at_time(ch, "idle_" + facing, 0.0) if not ch.is_empty() else ""
	var tex := _load_tex(frame_path) if not frame_path.is_empty() else null
	var cscale := clampf(float(ch.get("scale", 1.0)), 0.1, 5.0) if not ch.is_empty() else 1.0
	var top_y := foot.y - 84.0 * scale_f
	if tex != null:
		var sw := float(tex.get_width()) * cscale * scale_f
		var sh := float(tex.get_height()) * cscale * scale_f
		var srect := Rect2(foot.x - sw * 0.5, foot.y - sh, sw, sh)
		draw_texture_rect(tex, srect, false)
		top_y = srect.position.y
	else:
		var w := 34.0 * scale_f
		var h := 82.0 * scale_f
		draw_rect(Rect2(foot.x - w * 0.5, foot.y - h * 0.72, w, h * 0.72), Color("#38BDF8"), true)
		draw_circle(Vector2(foot.x, foot.y - h * 0.86), w * 0.36, Color("#FDE68A"))
		top_y = foot.y - h
	draw_circle(foot, 4.5, Color("#F59E0B"))
	var dir_lbl: String = str({"front": "↓", "back": "↑", "left": "←", "right": "→"}.get(facing, "↓"))
	var cname := str(ch.get("name", fallback_name)) if not ch.is_empty() else fallback_name
	draw_string(font, Vector2(foot.x - 75.0, top_y - 6.0), "%s %s" % [cname, dir_lbl], HORIZONTAL_ALIGNMENT_CENTER, 150.0, 11, Color("#FEF08A"))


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
