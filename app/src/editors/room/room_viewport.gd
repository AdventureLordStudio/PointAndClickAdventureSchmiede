class_name RoomViewport
extends Control

## Interaktive 2D-Raumbühne für den Ein-Fenster-Baukasten (v2.0 Relaise 001).
## Unterstützt:
## - 1024×768-Kulisse sauber eingepasst mit Seitenverhältnis & ohne Abschneiden
## - Zustand A / Zustand B (jeweils eigenes Bild, eigene Walkmap & eigene Aktionen)
## - Grauschleier-Objektfelder mit zentriertem Klartext-Namen (im Player unsichtbar!)
## - Kleinen Startpunkt-Marker (X/Y + Blickrichtung) statt fest gesetzter Spielfigur
## - NPCs direkt im Raum inkl. ziehbarem NPC-Bewegungsbereich
## - 11 Ausgangs-Schablonen inkl. verschiebbarem Zielpunkt
## - PaC-DK Walkmap: Laufbereich (Grün) & Hindernis/Sperr-Insel (Rot, Rechteck oder Polygon)
## - Strikter Lösch-Schutz: löscht NUR das gewählte Feld/NPC/Punkt – niemals den Raum!

signal object_selected(obj_id: String)
signal selection_changed(kind: String, item_id: String)
signal about_to_modify()
signal room_modified()
signal cursor_moved(stage_pos: Vector2)
signal zoom_changed(zoom_factor: float)
signal navigation_feedback(message: String)
signal npc_place_requested(stage_pos: Vector2)
signal item_place_requested(stage_pos: Vector2)
signal object_npc_place_requested(stage_pos: Vector2)
signal object_created(obj_id: String)

enum EditMode {
	SELECT_MOVE,
	DRAW_HOTSPOT,
	DRAW_WALKABLE,
	DRAW_OBSTACLE,
	TEST_WALK,
	DRAW_GRAY_FIELD,
	PLACE_START_POINT,
	PLACE_NPC,
	DRAW_EXIT,
	DRAW_OBSTACLE_RECT,
	DRAW_NPC_BOUNDS,
	DRAW_OBSTACLE_CIRCLE,
	PLACE_ITEM,
	PLACE_OBJECT_NPC,
}

var room_data: Dictionary = {}
var project_dir: String = ""
var stage_size: Vector2 = Vector2(1024, 768)
var aspect_mode: String = "keep_with_bars"
var active_state_key: String = "A"
var edit_mode: int = EditMode.SELECT_MOVE
var active_exit_template_id: String = "tuer"
var selected_object_id: String = ""
var selected_kind: String = "" # "", "object", "exit", "npc", "object_npc", "start_point"
var selected_id: String = ""
var show_hotspots: bool = true
var show_navigation: bool = true
var zoom: float = 0.7
var pan_offset: Vector2 = Vector2(20, 20)

var navigation: RoomNavigation = RoomNavigation.new()
var test_mover: CharacterMover = CharacterMover.new()
var test_character_data: Dictionary = {}

var _texture_cache: Dictionary = {}
var _is_dragging_obj: bool = false
var _is_dragging_exit: bool = false
var _is_dragging_exit_walk: bool = false
var _is_dragging_npc: bool = false
var _is_dragging_onpc: bool = false
var _is_dragging_onpc_target: bool = false
var _is_dragging_start: bool = false
var _is_scaling_obj: bool = false
var _resize_corner: String = "br" # "tl", "tr", "bl", "br"
var _resize_orig_rect: Rect2 = Rect2()
var _is_drawing_rect: bool = false
var _is_panning: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _scale_origin_size: Vector2 = Vector2.ONE
var _rect_start: Vector2 = Vector2.ZERO
var _rect_current: Vector2 = Vector2.ZERO
var _active_polygon: PackedVector2Array = PackedVector2Array()
var _dragging_vertex: Dictionary = {}
var _dragging_polygon: Dictionary = {} # {key, poly_idx, last_stage_pos}
var _dragging_npc_bound_vertex: Dictionary = {} # {npc_id, vert_idx}
var _dragging_npc_bound_body: Dictionary = {} # {npc_id, last_stage_pos}
var _mouse_stage_pos: Vector2 = Vector2.ZERO
var _pan_start_mouse: Vector2 = Vector2.ZERO
var _pan_start_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(func() -> void:
		if not room_data.is_empty():
			fit_to_view()
	)


func _process(delta: float) -> void:
	if not visible or room_data.is_empty():
		return
	if test_mover.is_moving:
		test_mover.advance(delta)
		queue_redraw()


func load_room(room: Dictionary, proj_dir: String, fallback_res: Vector2, p_aspect_mode: String = "keep_with_bars") -> void:
	room_data = room
	if not room_data.is_empty():
		RoomDocument.ensure_v2_room_fields(room_data)
	project_dir = proj_dir
	var ls := RoomDocument.get_logical_size(room)
	stage_size = ls if ls.x >= 320.0 else fallback_res
	aspect_mode = p_aspect_mode
	selected_object_id = ""
	selected_kind = ""
	selected_id = ""
	_active_polygon = PackedVector2Array()
	_dragging_vertex.clear()
	_dragging_polygon.clear()
	_texture_cache.clear()
	rebuild_navigation()
	_reset_test_character()
	fit_to_view()
	queue_redraw()


func set_active_state_key(state_key: String) -> void:
	active_state_key = RoomDocument.normalize_state_key(state_key)
	_active_polygon = PackedVector2Array()
	_dragging_vertex.clear()
	_dragging_polygon.clear()
	rebuild_navigation()
	queue_redraw()


func set_selection(kind: String, item_id: String) -> void:
	selected_kind = kind
	selected_id = item_id
	selected_object_id = item_id if kind == "object" else ""
	object_selected.emit(selected_object_id)
	selection_changed.emit(selected_kind, selected_id)
	queue_redraw()


func delete_selected_element() -> bool:
	## Strikter Lösch-Schutz: löscht AUSSCHLIESSLICH das markierte Feld / den markierten Ausgang /
	## NPC / ObjektNPC oder den letzten aktiven Wegpunkt – NIEMALS den Raum!
	if not _active_polygon.is_empty():
		return undo_last_polygon_point()
	if room_data.is_empty() or selected_kind.is_empty():
		return false
	match selected_kind:
		"object":
			about_to_modify.emit()
			if RoomDocument.remove_object(room_data, selected_id):
				set_selection("", "")
				room_modified.emit()
				navigation_feedback.emit("Markiertes Objektfeld entfernt (Raum bleibt erhalten).")
				return true
		"exit":
			about_to_modify.emit()
			if RoomDocument.remove_exit(room_data, selected_id):
				set_selection("", "")
				room_modified.emit()
				navigation_feedback.emit("Markierten Ausgang entfernt (Raum bleibt erhalten).")
				return true
		"npc":
			about_to_modify.emit()
			if RoomDocument.remove_npc(room_data, selected_id):
				set_selection("", "")
				room_modified.emit()
				navigation_feedback.emit("Markierten NPC entfernt (Raum bleibt erhalten).")
				return true
		"object_npc":
			about_to_modify.emit()
			if RoomDocument.remove_object_npc(room_data, selected_id):
				set_selection("", "")
				room_modified.emit()
				navigation_feedback.emit("Markierten ObjektNPC entfernt (Raum bleibt erhalten).")
				return true
	return false


func set_test_character(character: Dictionary) -> void:
	test_character_data = character
	if not character.is_empty():
		test_mover.walk_speed = float(character.get("walk_speed", 220.0))
	queue_redraw()


func rebuild_navigation() -> void:
	if room_data.is_empty():
		return
	navigation.build_from_room(room_data, 16, active_state_key)


func cancel_active_polygon() -> void:
	_active_polygon = PackedVector2Array()
	queue_redraw()


func undo_last_polygon_point() -> bool:
	if _active_polygon.is_empty():
		return false
	_active_polygon.remove_at(_active_polygon.size() - 1)
	navigation_feedback.emit("Letzten Wegpunkt entfernt (%d Punkte verbleiben)." % _active_polygon.size())
	queue_redraw()
	return true


func invalidate_textures() -> void:
	_texture_cache.clear()
	queue_redraw()


func set_zoom_level(new_zoom: float) -> void:
	zoom = clampf(new_zoom, 0.15, 3.0)
	zoom_changed.emit(zoom)
	queue_redraw()


func fit_to_view() -> void:
	if size.x < 40 or size.y < 40:
		zoom = 0.65
		pan_offset = Vector2(20, 20)
		queue_redraw()
		return
	var zx := (size.x - 32.0) / stage_size.x
	var zy := (size.y - 32.0) / stage_size.y
	zoom = clampf(minf(zx, zy), 0.15, 2.0)
	pan_offset = (size - stage_size * zoom) * 0.5
	zoom_changed.emit(zoom)
	queue_redraw()


func screen_to_stage(local_pos: Vector2) -> Vector2:
	return (local_pos - pan_offset) / zoom


func stage_to_screen(stage_pos: Vector2) -> Vector2:
	return pan_offset + stage_pos * zoom


func _reset_test_character() -> void:
	var ps := RoomDocument.get_player_start(room_data)
	var sp: Array = ps.get("position", [stage_size.x * 0.5, stage_size.y * 0.72])
	var start_pos := Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(stage_size.x * 0.5, stage_size.y * 0.72)
	test_mover.set_start_position(start_pos, str(ps.get("facing", "front")))


func _state_poly_container() -> Dictionary:
	return RoomDocument.get_state_polygon_container(room_data, active_state_key)


func _find_vertex_at_screen_pos(screen_pos: Vector2) -> Dictionary:
	if not show_navigation:
		return {}
	var container := _state_poly_container()
	for key in ["obstacle_polygons", "walkable_polygons"]:
		var list: Variant = container.get(key, [])
		if typeof(list) != TYPE_ARRAY:
			continue
		for pi in range((list as Array).size()):
			var entry: Variant = list[pi]
			var raw_pts: Variant = entry.get("points", []) if typeof(entry) == TYPE_DICTIONARY else entry
			if typeof(raw_pts) != TYPE_ARRAY:
				continue
			for vi in range((raw_pts as Array).size()):
				var p: Variant = raw_pts[vi]
				if typeof(p) == TYPE_ARRAY and (p as Array).size() >= 2:
					var sp := stage_to_screen(Vector2(float(p[0]), float(p[1])))
					if screen_pos.distance_to(sp) <= 10.0:
						return {"key": key, "poly_idx": pi, "vert_idx": vi}
	return {}


func _find_edge_at_screen_pos(screen_pos: Vector2) -> Dictionary:
	if not show_navigation:
		return {}
	var container := _state_poly_container()
	for key in ["obstacle_polygons", "walkable_polygons"]:
		var list: Variant = container.get(key, [])
		if typeof(list) != TYPE_ARRAY:
			continue
		for pi in range((list as Array).size()):
			var entry: Variant = list[pi]
			var raw_pts: Variant = entry.get("points", []) if typeof(entry) == TYPE_DICTIONARY else entry
			if typeof(raw_pts) != TYPE_ARRAY or (raw_pts as Array).size() < 3:
				continue
			var n := (raw_pts as Array).size()
			for vi in range(n):
				var p0: Array = raw_pts[vi]
				var p1: Array = raw_pts[(vi + 1) % n]
				var a := stage_to_screen(Vector2(float(p0[0]), float(p0[1])))
				var b := stage_to_screen(Vector2(float(p1[0]), float(p1[1])))
				var closest := Geometry2D.get_closest_point_to_segment(screen_pos, a, b)
				if screen_pos.distance_to(closest) <= 7.0:
					return {"key": key, "poly_idx": pi, "after_idx": vi}
	return {}


func _find_polygon_body_at_stage_pos(stage_pos: Vector2) -> Dictionary:
	if not show_navigation:
		return {}
	var container := _state_poly_container()
	for key in ["obstacle_polygons", "walkable_polygons"]:
		var list: Variant = container.get(key, [])
		if typeof(list) != TYPE_ARRAY:
			continue
		for pi in range((list as Array).size() - 1, -1, -1):
			var entry: Variant = list[pi]
			var raw_pts: Variant = entry.get("points", []) if typeof(entry) == TYPE_DICTIONARY else entry
			if typeof(raw_pts) != TYPE_ARRAY or (raw_pts as Array).size() < 3:
				continue
			var poly := PackedVector2Array()
			for p in (raw_pts as Array):
				if typeof(p) == TYPE_ARRAY and (p as Array).size() >= 2:
					poly.append(Vector2(float(p[0]), float(p[1])))
			if poly.size() >= 3 and Geometry2D.is_point_in_polygon(stage_pos, poly):
				return {"key": key, "poly_idx": pi}
	return {}


func _find_object_resize_corner(screen_pos: Vector2, bounds: Rect2) -> String:
	var corners := {
		"tl": stage_to_screen(bounds.position),
		"tr": stage_to_screen(Vector2(bounds.end.x, bounds.position.y)),
		"bl": stage_to_screen(Vector2(bounds.position.x, bounds.end.y)),
		"br": stage_to_screen(bounds.end),
	}
	for corner_key in ["br", "tl", "tr", "bl"]:
		if screen_pos.distance_to(corners[corner_key]) <= 12.0:
			return corner_key
	return ""


func _find_npc_bound_vertex_at_screen_pos(screen_pos: Vector2) -> Dictionary:
	var npcs := RoomDocument.get_npcs(room_data)
	for i in range(npcs.size() - 1, -1, -1):
		var npc: Dictionary = npcs[i]
		if not RoomDocument.is_active_in_room_state(npc, active_state_key):
			continue
		var poly := RoomDocument.get_npc_movement_polygon(npc)
		for vi in range(poly.size()):
			var p: Array = poly[vi]
			if p.size() >= 2 and screen_pos.distance_to(stage_to_screen(Vector2(float(p[0]), float(p[1])))) <= 11.0:
				return {"npc_id": str(npc["id"]), "vert_idx": vi}
	return {}


func _find_npc_bound_edge_at_screen_pos(screen_pos: Vector2) -> Dictionary:
	var npcs := RoomDocument.get_npcs(room_data)
	for i in range(npcs.size() - 1, -1, -1):
		var npc: Dictionary = npcs[i]
		if not RoomDocument.is_active_in_room_state(npc, active_state_key):
			continue
		var poly := RoomDocument.get_npc_movement_polygon(npc)
		if poly.size() < 3:
			continue
		for vi in range(poly.size()):
			var p0: Array = poly[vi]
			var p1: Array = poly[(vi + 1) % poly.size()]
			var a := stage_to_screen(Vector2(float(p0[0]), float(p0[1])))
			var b := stage_to_screen(Vector2(float(p1[0]), float(p1[1])))
			var closest := Geometry2D.get_closest_point_to_segment(screen_pos, a, b)
			if screen_pos.distance_to(closest) <= 8.0:
				return {"npc_id": str(npc["id"]), "after_idx": vi}
	return {}


func _find_npc_bound_body_at_stage_pos(stage_pos: Vector2) -> String:
	var npcs := RoomDocument.get_npcs(room_data)
	for i in range(npcs.size() - 1, -1, -1):
		var npc: Dictionary = npcs[i]
		if not RoomDocument.is_active_in_room_state(npc, active_state_key):
			continue
		var raw := RoomDocument.get_npc_movement_polygon(npc)
		if raw.size() < 3:
			continue
		var poly := PackedVector2Array()
		for p in raw:
			if typeof(p) == TYPE_ARRAY and (p as Array).size() >= 2:
				poly.append(Vector2(float(p[0]), float(p[1])))
		if poly.size() >= 3 and Geometry2D.is_point_in_polygon(stage_pos, poly):
			return str(npc["id"])
	return ""


func _gui_input(event: InputEvent) -> void:
	if room_data.is_empty():
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			set_zoom_level(zoom * 1.12)
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			set_zoom_level(zoom / 1.12)
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_MIDDLE:
			_is_panning = mb.pressed
			_pan_start_mouse = mb.position
			_pan_start_offset = pan_offset
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			# Direkt auf einen NPC-Bewegungsbereich-Eckpunkt rechtsklicken -> Punkt entfernen!
			var hit_nbv := _find_npc_bound_vertex_at_screen_pos(mb.position)
			if not hit_nbv.is_empty():
				about_to_modify.emit()
				if RoomDocument.remove_npc_movement_vertex(room_data, str(hit_nbv["npc_id"]), int(hit_nbv["vert_idx"])):
					room_modified.emit()
					navigation_feedback.emit("Eckpunkt des NPC-Bewegungsbereichs entfernt (Strg+Z macht es rückgängig).")
					queue_redraw()
				accept_event()
				return
			# Direkt auf einen bestehenden Wegpunkt rechtsklicken -> genau DIESEN Punkt löschen!
			var hit_v := _find_vertex_at_screen_pos(mb.position)
			if not hit_v.is_empty():
				about_to_modify.emit()
				if RoomDocument.remove_polygon_vertex(_state_poly_container(), str(hit_v["key"]), int(hit_v["poly_idx"]), int(hit_v["vert_idx"])):
					rebuild_navigation()
					room_modified.emit()
					navigation_feedback.emit("Einzelnen Wegpunkt entfernt (Strg+Z macht es rückgängig).")
					queue_redraw()
				accept_event()
				return
			if edit_mode in [EditMode.DRAW_WALKABLE, EditMode.DRAW_OBSTACLE] and not _active_polygon.is_empty():
				_finish_polygon()
				accept_event()
				return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var sp := screen_to_stage(mb.position)
			if mb.pressed:
				_on_left_down(sp, mb.position, mb.double_click, mb.alt_pressed)
			else:
				_on_left_up(sp)
			accept_event()
			return

	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _is_panning:
			pan_offset = _pan_start_offset + (mm.position - _pan_start_mouse)
			queue_redraw()
			return
		var sp := screen_to_stage(mm.position)
		_mouse_stage_pos = sp
		cursor_moved.emit(sp)
		var clamped := Vector2(clampf(sp.x, 0.0, stage_size.x), clampf(sp.y, 0.0, stage_size.y))
		if not _dragging_npc_bound_vertex.is_empty():
			RoomDocument.move_npc_movement_vertex(room_data, str(_dragging_npc_bound_vertex["npc_id"]), int(_dragging_npc_bound_vertex["vert_idx"]), clamped)
			room_modified.emit()
			queue_redraw()
		elif not _dragging_npc_bound_body.is_empty():
			var last_nb: Vector2 = _dragging_npc_bound_body.get("last_stage_pos", clamped)
			var delta_nb := clamped - last_nb
			if delta_nb.length_squared() > 0.01:
				RoomDocument.translate_npc_movement_polygon(room_data, str(_dragging_npc_bound_body["npc_id"]), delta_nb, stage_size)
				_dragging_npc_bound_body["last_stage_pos"] = clamped
				room_modified.emit()
				queue_redraw()
		elif not _dragging_vertex.is_empty():
			RoomDocument.move_polygon_vertex(
				_state_poly_container(),
				str(_dragging_vertex["key"]),
				int(_dragging_vertex["poly_idx"]),
				int(_dragging_vertex["vert_idx"]),
				clamped
			)
			rebuild_navigation()
			room_modified.emit()
			queue_redraw()
		elif not _dragging_polygon.is_empty():
			var last_pos: Vector2 = _dragging_polygon.get("last_stage_pos", clamped)
			var delta := clamped - last_pos
			if delta.length_squared() > 0.01:
				RoomDocument.translate_polygon(
					_state_poly_container(),
					str(_dragging_polygon["key"]),
					int(_dragging_polygon["poly_idx"]),
					delta,
					stage_size
				)
				_dragging_polygon["last_stage_pos"] = clamped
				rebuild_navigation()
				room_modified.emit()
				queue_redraw()
		elif _is_dragging_start:
			RoomDocument.set_player_start(room_data, clamped)
			_reset_test_character()
			room_modified.emit()
			queue_redraw()
		elif _is_dragging_exit_walk and selected_kind == "exit":
			RoomDocument.set_exit_walk_target(room_data, selected_id, clamped)
			room_modified.emit()
			queue_redraw()
		elif _is_dragging_exit and selected_kind == "exit":
			var ex_d := RoomDocument.find_exit(room_data, selected_id)
			var new_ep := sp - _drag_offset
			RoomDocument.move_exit(room_data, selected_id, new_ep)
			if not ex_d.is_empty():
				var er_d: Array = ex_d.get("rect", [new_ep.x, new_ep.y, 80, 80])
				RoomDocument.set_entry_transform_for_state(ex_d, active_state_key, Vector2(float(er_d[0]), float(er_d[1])), Vector2(float(er_d[2]), float(er_d[3])))
			room_modified.emit()
			queue_redraw()
		elif _is_dragging_npc and selected_kind == "npc":
			RoomDocument.move_npc(room_data, selected_id, clamped)
			var npc_d := RoomDocument.find_npc(room_data, selected_id)
			if not npc_d.is_empty():
				RoomDocument.set_entry_transform_for_state(npc_d, active_state_key, clamped)
			room_modified.emit()
			queue_redraw()
		elif _is_dragging_onpc_target and selected_kind == "object_npc":
			var onpc_t := RoomDocument.find_object_npc(room_data, selected_id)
			if not onpc_t.is_empty():
				onpc_t["target_pos"] = [roundf(clamped.x), roundf(clamped.y)]
				if not onpc_t.has("state_transforms") or typeof(onpc_t["state_transforms"]) != TYPE_DICTIONARY:
					onpc_t["state_transforms"] = {}
				var sk := RoomDocument.normalize_state_key(active_state_key)
				if not (onpc_t["state_transforms"] as Dictionary).has(sk):
					onpc_t["state_transforms"][sk] = {"position": onpc_t.get("start_pos", [360.0, 220.0])}
				onpc_t["state_transforms"][sk]["target_pos"] = [roundf(clamped.x), roundf(clamped.y)]
				room_modified.emit()
				queue_redraw()
		elif _is_dragging_onpc and selected_kind == "object_npc":
			var onpc_d := RoomDocument.find_object_npc(room_data, selected_id)
			if not onpc_d.is_empty():
				onpc_d["start_pos"] = [roundf(clamped.x), roundf(clamped.y)]
				RoomDocument.set_entry_transform_for_state(onpc_d, active_state_key, clamped)
				room_modified.emit()
				queue_redraw()
		elif _is_dragging_obj and selected_kind == "object":
			RoomDocument.move_object(room_data, selected_id, sp - _drag_offset)
			var o := RoomDocument.find_object(room_data, selected_id)
			var hr: Array = o.get("hotspot_rect", [])
			var p := RoomDocument.get_object_position(o)
			if hr.size() == 4:
				o["hotspot_rect"] = [p.x, p.y, float(hr[2]), float(hr[3])]
				RoomDocument.set_entry_transform_for_state(o, active_state_key, p, Vector2(float(hr[2]), float(hr[3])))
			else:
				RoomDocument.set_entry_transform_for_state(o, active_state_key, p)
			room_modified.emit()
			queue_redraw()
		elif _is_scaling_obj and selected_kind == "object":
			var obj := RoomDocument.find_object(room_data, selected_id)
			var left := _resize_orig_rect.position.x
			var top := _resize_orig_rect.position.y
			var right := _resize_orig_rect.end.x
			var bottom := _resize_orig_rect.end.y
			if _resize_corner in ["tl", "bl"]:
				left = clampf(clamped.x, 0.0, right - 24.0)
			if _resize_corner in ["tr", "br"]:
				right = clampf(clamped.x, left + 24.0, stage_size.x)
			if _resize_corner in ["tl", "tr"]:
				top = clampf(clamped.y, 0.0, bottom - 24.0)
			if _resize_corner in ["bl", "br"]:
				bottom = clampf(clamped.y, top + 24.0, stage_size.y)
			var new_rect := Rect2(Vector2(left, top), Vector2(maxf(24.0, right - left), maxf(24.0, bottom - top)))
			RoomDocument.move_object(room_data, selected_id, new_rect.position)
			if str(obj.get("image", "")).is_empty():
				RoomDocument.set_object_hotspot_rect(room_data, selected_id, new_rect)
			elif _scale_origin_size.x > 1.0 and _scale_origin_size.y > 1.0:
				RoomDocument.scale_object(
					room_data,
					selected_id,
					Vector2(maxf(0.1, new_rect.size.x / _scale_origin_size.x), maxf(0.1, new_rect.size.y / _scale_origin_size.y))
				)
			RoomDocument.set_entry_transform_for_state(obj, active_state_key, new_rect.position, new_rect.size)
			room_modified.emit()
			queue_redraw()
		elif _is_drawing_rect:
			_rect_current = clamped
			queue_redraw()
		elif not _active_polygon.is_empty():
			queue_redraw()


func _on_left_down(stage_pos: Vector2, screen_pos: Vector2, is_double_click: bool, is_alt: bool = false) -> void:
	var clamped := Vector2(clampf(stage_pos.x, 0.0, stage_size.x), clampf(stage_pos.y, 0.0, stage_size.y))

	if edit_mode == EditMode.TEST_WALK:
		rebuild_navigation()
		var path := navigation.find_path(test_mover.position, clamped, true)
		if path.is_empty():
			navigation_feedback.emit("Kein begehbarer Weg zu dieser Stelle gefunden.")
		else:
			test_mover.start_path(path)
			navigation_feedback.emit("Weg berechnet (%d Wegpunkte, Richtung: %s)." % [path.size(), test_mover.facing])
		queue_redraw()
		return

	if edit_mode == EditMode.PLACE_START_POINT:
		about_to_modify.emit()
		RoomDocument.set_player_start(room_data, clamped)
		_reset_test_character()
		set_selection("start_point", "player_start")
		room_modified.emit()
		navigation_feedback.emit("Startpunkt der Spielfigur auf (%d, %d) gesetzt." % [int(clamped.x), int(clamped.y)])
		return

	if edit_mode == EditMode.PLACE_NPC:
		npc_place_requested.emit(clamped)
		return

	if edit_mode == EditMode.PLACE_ITEM:
		item_place_requested.emit(clamped)
		return

	if edit_mode == EditMode.PLACE_OBJECT_NPC:
		object_npc_place_requested.emit(clamped)
		return

	if edit_mode in [EditMode.DRAW_HOTSPOT, EditMode.DRAW_GRAY_FIELD, EditMode.DRAW_EXIT, EditMode.DRAW_OBSTACLE_RECT, EditMode.DRAW_OBSTACLE_CIRCLE, EditMode.DRAW_NPC_BOUNDS]:
		_is_drawing_rect = true
		_rect_start = clamped
		_rect_current = clamped
		queue_redraw()
		return

	if edit_mode in [EditMode.DRAW_WALKABLE, EditMode.DRAW_OBSTACLE]:
		if _active_polygon.is_empty():
			var hit_v := _find_vertex_at_screen_pos(screen_pos)
			if not hit_v.is_empty():
				about_to_modify.emit()
				_dragging_vertex = hit_v
				navigation_feedback.emit("Wegpunkt wird verschoben (Rechtsklick löscht diesen Punkt).")
				return
			if is_double_click or is_alt:
				var hit_e := _find_edge_at_screen_pos(screen_pos)
				if not hit_e.is_empty():
					about_to_modify.emit()
					RoomDocument.insert_polygon_vertex(_state_poly_container(), str(hit_e["key"]), int(hit_e["poly_idx"]), int(hit_e["after_idx"]), clamped)
					_dragging_vertex = {
						"key": str(hit_e["key"]),
						"poly_idx": int(hit_e["poly_idx"]),
						"vert_idx": int(hit_e["after_idx"]) + 1,
					}
					rebuild_navigation()
					room_modified.emit()
					navigation_feedback.emit("Neuen Zwischenpunkt auf der Linie eingefügt – du kannst ihn direkt ziehen.")
					queue_redraw()
					return
		if is_double_click and _active_polygon.size() >= 3:
			_finish_polygon()
			return
		_active_polygon.append(clamped)
		navigation_feedback.emit("Punkt %d gesetzt – Rechtsklick schließt die Fläche." % _active_polygon.size())
		queue_redraw()
		return

	# --- SELECT_MOVE Modus ---
	# 1. Zuerst Zielpunkt-Pin eines gewählten Ausgangs oder ObjektNPCs prüfen
	if selected_kind == "exit":
		var sel_ex := RoomDocument.find_exit(room_data, selected_id)
		if not sel_ex.is_empty():
			var wt: Array = sel_ex.get("walk_target", [0, 0])
			if screen_pos.distance_to(stage_to_screen(Vector2(float(wt[0]), float(wt[1])))) <= 13.0:
				about_to_modify.emit()
				_is_dragging_exit_walk = true
				navigation_feedback.emit("Zielpunkt (wo die Figur zuerst hinläuft) wird verschoben.")
				return
	elif selected_kind == "object_npc":
		var sel_onpc := RoomDocument.find_object_npc(room_data, selected_id)
		if not sel_onpc.is_empty() and str(sel_onpc.get("behavior", "animate_in_place")) == "move_to_target":
			var otp: Array = sel_onpc.get("target_pos", [620.0, 140.0])
			if otp.size() >= 2 and screen_pos.distance_to(stage_to_screen(Vector2(float(otp[0]), float(otp[1])))) <= 14.0:
				about_to_modify.emit()
				_is_dragging_onpc_target = true
				navigation_feedback.emit("Zielpunkt des ObjektNPCs (auch in der Luft!) wird verschoben.")
				return

	# 2. Alle 4 Größen-Anfasser eines gewählten Objekts/Objekt-Felds prüfen
	if selected_kind == "object":
		var sel := RoomDocument.find_object(room_data, selected_id)
		if not sel.is_empty():
			var bounds := _get_object_stage_rect(sel)
			var corner := _find_object_resize_corner(screen_pos, bounds)
			if not corner.is_empty():
				about_to_modify.emit()
				_is_scaling_obj = true
				_resize_corner = corner
				_resize_orig_rect = bounds
				_scale_origin_size = _get_object_base_size(sel)
				navigation_feedback.emit("Objekt-Feld wird an Ecke vergrößert/verkleinert.")
				return

	# 2b. Eckpunkte & Kanten von NPC-Bewegungsbereichen direkt anklickbar & anpassbar!
	var hit_nbv_sel := _find_npc_bound_vertex_at_screen_pos(screen_pos)
	if not hit_nbv_sel.is_empty():
		about_to_modify.emit()
		set_selection("npc", str(hit_nbv_sel["npc_id"]))
		_dragging_npc_bound_vertex = hit_nbv_sel
		navigation_feedback.emit("Eckpunkt des NPC-Bewegungsbereichs wird angepasst (Rechtsklick löscht Punkt, Doppelklick auf Kante fügt Punkt ein).")
		return
	if is_double_click or is_alt:
		var hit_nbe := _find_npc_bound_edge_at_screen_pos(screen_pos)
		if not hit_nbe.is_empty():
			about_to_modify.emit()
			var nid := str(hit_nbe["npc_id"])
			set_selection("npc", nid)
			RoomDocument.insert_npc_movement_vertex(room_data, nid, int(hit_nbe["after_idx"]), clamped)
			_dragging_npc_bound_vertex = {"npc_id": nid, "vert_idx": int(hit_nbe["after_idx"]) + 1}
			room_modified.emit()
			navigation_feedback.emit("Neuen Zwischenpunkt im NPC-Bewegungsbereich eingefügt – ziehe ihn direkt an die passende Stelle.")
			queue_redraw()
			return

	# 3. Bestehenden Walkmap-Wegpunkt greifen ODER Zwischenpunkt auf Kante einfügen (Doppelklick / Alt+Klick)
	var hit_v_sel := _find_vertex_at_screen_pos(screen_pos)
	if not hit_v_sel.is_empty():
		about_to_modify.emit()
		_dragging_vertex = hit_v_sel
		navigation_feedback.emit("Wegpunkt wird verschoben (Rechtsklick löscht diesen Punkt).")
		return
	if is_double_click or is_alt:
		var hit_e_sel := _find_edge_at_screen_pos(screen_pos)
		if not hit_e_sel.is_empty():
			about_to_modify.emit()
			RoomDocument.insert_polygon_vertex(_state_poly_container(), str(hit_e_sel["key"]), int(hit_e_sel["poly_idx"]), int(hit_e_sel["after_idx"]), clamped)
			_dragging_vertex = {
				"key": str(hit_e_sel["key"]),
				"poly_idx": int(hit_e_sel["poly_idx"]),
				"vert_idx": int(hit_e_sel["after_idx"]) + 1,
			}
			rebuild_navigation()
			room_modified.emit()
			navigation_feedback.emit("Neuen Zwischenpunkt auf der Walkmap-Linie eingefügt – ziehe ihn direkt an die passende Stelle.")
			queue_redraw()
			return

	# 4. Startpunkt-Marker prüfen
	var ps := RoomDocument.get_player_start(room_data)
	var psp: Array = ps.get("position", [512, 580])
	if screen_pos.distance_to(stage_to_screen(Vector2(float(psp[0]), float(psp[1])))) <= 16.0:
		about_to_modify.emit()
		_is_dragging_start = true
		set_selection("start_point", "player_start")
		return

	# 4b. ObjektNPCs prüfen (frei im Raum & in der Luft!)
	var onpcs := RoomDocument.get_object_npcs(room_data)
	for i in range(onpcs.size() - 1, -1, -1):
		var onpc: Dictionary = onpcs[i]
		if not RoomDocument.is_active_in_room_state(onpc, active_state_key):
			continue
		var otf := RoomDocument.get_entry_transform_for_state(onpc, active_state_key)
		var osp: Array = otf.get("position", onpc.get("start_pos", [360.0, 220.0]))
		var op := Vector2(float(osp[0]), float(osp[1]))
		if stage_pos.distance_to(op) <= 32.0:
			about_to_modify.emit()
			_is_dragging_onpc = true
			set_selection("object_npc", str(onpc["id"]))
			return

	# 5. NPC-Figur prüfen
	var npcs := RoomDocument.get_npcs(room_data)
	for i in range(npcs.size() - 1, -1, -1):
		var npc: Dictionary = npcs[i]
		if not RoomDocument.is_active_in_room_state(npc, active_state_key):
			continue
		var ntf := RoomDocument.get_entry_transform_for_state(npc, active_state_key)
		var np: Array = ntf.get("position", npc.get("position", [300, 560]))
		var nrect := Rect2(float(np[0]) - 28.0, float(np[1]) - 90.0, 56.0, 96.0)
		if nrect.has_point(stage_pos):
			about_to_modify.emit()
			_is_dragging_npc = true
			set_selection("npc", str(npc["id"]))
			return

	# 6. Ausgänge prüfen
	var exits := RoomDocument.get_exits(room_data)
	for i in range(exits.size() - 1, -1, -1):
		var ex: Dictionary = exits[i]
		if not RoomDocument.is_active_in_room_state(ex, active_state_key):
			continue
		var etf := RoomDocument.get_entry_transform_for_state(ex, active_state_key)
		var ep: Array = etf.get("position", [0, 0])
		var es: Array = etf.get("size", [80, 80])
		var rect := Rect2(float(ep[0]), float(ep[1]), float(es[0]), float(es[1]))
		if rect.has_point(stage_pos):
			about_to_modify.emit()
			_is_dragging_exit = true
			_drag_offset = stage_pos - rect.position
			set_selection("exit", str(ex["id"]))
			return

	# 7. Objekte, Objekt-Felder & Gegenstand-Felder prüfen
	var sorted := RoomDocument.get_objects_sorted(room_data)
	for i in range(sorted.size() - 1, -1, -1):
		var obj: Dictionary = sorted[i]
		if not bool(obj.get("visible_by_default", true)):
			continue
		if not RoomDocument.is_active_in_room_state(obj, active_state_key):
			continue
		var rect := _get_object_stage_rect(obj)
		if rect.has_point(stage_pos):
			about_to_modify.emit()
			_is_dragging_obj = true
			_drag_offset = stage_pos - rect.position
			set_selection("object", str(obj["id"]))
			return

	# 7b. Klick direkt in den NPC-Bewegungsbereich -> NPC auswählen & gesamten Rahmen verschieben!
	var hit_nb_id := _find_npc_bound_body_at_stage_pos(stage_pos)
	if not hit_nb_id.is_empty():
		about_to_modify.emit()
		set_selection("npc", hit_nb_id)
		_dragging_npc_bound_body = {"npc_id": hit_nb_id, "last_stage_pos": clamped}
		navigation_feedback.emit("NPC-Bewegungsbereich wird verschoben – ziehe an den Ecken oder Doppelklick auf eine Kante für Zwischenpunkte.")
		return

	# 8. Ganze Laufbereich- oder Sperr-Insel-Fläche verschieben!
	var hit_poly := _find_polygon_body_at_stage_pos(stage_pos)
	if not hit_poly.is_empty():
		about_to_modify.emit()
		_dragging_polygon = {
			"key": str(hit_poly["key"]),
			"poly_idx": int(hit_poly["poly_idx"]),
			"last_stage_pos": clamped,
		}
		var label_poly := "Sperr-Insel" if str(hit_poly["key"]) == "obstacle_polygons" else "Laufbereich"
		navigation_feedback.emit("%s wird verschoben (Doppelklick auf eine Linie fügt Zwischenpunkte ein)." % label_poly)
		return

	set_selection("", "")


func _on_left_up(stage_pos: Vector2) -> void:
	var clamped := Vector2(clampf(stage_pos.x, 0.0, stage_size.x), clampf(stage_pos.y, 0.0, stage_size.y))
	if not _dragging_npc_bound_vertex.is_empty():
		_dragging_npc_bound_vertex.clear()
		navigation_feedback.emit("NPC-Bewegungsbereich angepasst.")
	if not _dragging_npc_bound_body.is_empty():
		_dragging_npc_bound_body.clear()
		navigation_feedback.emit("NPC-Bewegungsbereich verschoben.")
	if not _dragging_vertex.is_empty():
		_dragging_vertex.clear()
		rebuild_navigation()
		navigation_feedback.emit("Wegpunkt angepasst.")
	if not _dragging_polygon.is_empty():
		_dragging_polygon.clear()
		rebuild_navigation()
		navigation_feedback.emit("Walkmap-Fläche verschoben.")
	if _is_drawing_rect:
		_is_drawing_rect = false
		if edit_mode == EditMode.DRAW_OBSTACLE_CIRCLE:
			var radius := _rect_start.distance_to(clamped)
			if radius >= 10.0:
				about_to_modify.emit()
				RoomDocument.add_state_obstacle_circle(room_data, active_state_key, _rect_start, radius, 16, "Sperr-Insel (Kreis)")
				rebuild_navigation()
				room_modified.emit()
				navigation_feedback.emit("Runde Sperr-Insel (Kreis) angelegt – im Modus „Auswählen“ verschiebbar.")
		else:
			var r := Rect2(_rect_start, clamped - _rect_start).abs()
			if r.size.x >= 10.0 and r.size.y >= 10.0:
				about_to_modify.emit()
				match edit_mode:
					EditMode.DRAW_GRAY_FIELD, EditMode.DRAW_HOTSPOT:
						var created := RoomDocument.add_gray_field(room_data, "Objekt-Feld", r, active_state_key)
						set_selection("object", str(created["id"]))
						room_modified.emit()
						object_created.emit(str(created["id"]))
						navigation_feedback.emit("Objekt-Feld für Zustand %s angelegt – rechts Zustände A–H & Ebene wählbar." % active_state_key)
					EditMode.DRAW_EXIT:
						var created_ex := RoomDocument.add_exit_from_template(room_data, active_exit_template_id, r, "", active_state_key)
						set_selection("exit", str(created_ex["id"]))
						room_modified.emit()
						navigation_feedback.emit("Ausgang „%s“ für Zustand %s angelegt – rechts Zielraum wählen." % [str(created_ex["name"]), active_state_key])
					EditMode.DRAW_OBSTACLE_RECT:
						RoomDocument.add_state_obstacle_rect(room_data, active_state_key, r, "Sperr-Insel")
						rebuild_navigation()
						room_modified.emit()
						navigation_feedback.emit("Rote Sperr-Insel angelegt – im Modus „Auswählen“ verschiebbar.")
					EditMode.DRAW_NPC_BOUNDS:
						if selected_kind == "npc" and not selected_id.is_empty():
							RoomDocument.set_npc_movement_bounds(room_data, selected_id, r)
							room_modified.emit()
							navigation_feedback.emit("Bewegungsbereich für diesen NPC festgelegt.")
						else:
							navigation_feedback.emit("Bitte zuerst einen NPC anklicken, dann seinen Bewegungsbereich ziehen.")
		queue_redraw()
	_is_dragging_obj = false
	_is_dragging_exit = false
	_is_dragging_exit_walk = false
	_is_dragging_npc = false
	_is_dragging_onpc = false
	_is_dragging_onpc_target = false
	_is_dragging_start = false
	_is_scaling_obj = false


func _finish_polygon() -> void:
	if _active_polygon.size() < 3:
		_active_polygon = PackedVector2Array()
		queue_redraw()
		return
	about_to_modify.emit()
	if edit_mode == EditMode.DRAW_WALKABLE:
		RoomDocument.add_state_walkable_polygon(room_data, active_state_key, _active_polygon, "Laufbereich")
		navigation_feedback.emit("Laufbereich (Grün) für Zustand %s gespeichert (%d Punkte)." % [active_state_key, _active_polygon.size()])
	elif edit_mode == EditMode.DRAW_OBSTACLE:
		RoomDocument.add_state_obstacle_polygon(room_data, active_state_key, _active_polygon, "Sperr-Insel")
		navigation_feedback.emit("Sperr-Insel (Rot) für Zustand %s gespeichert (%d Punkte)." % [active_state_key, _active_polygon.size()])
	_active_polygon = PackedVector2Array()
	rebuild_navigation()
	room_modified.emit()
	queue_redraw()


func _get_texture(rel_path: String) -> Texture2D:
	var raw := rel_path.strip_edges()
	if raw.is_empty():
		return null
	if _texture_cache.has(raw):
		return _texture_cache[raw]
	var abs_path := raw if FileAccess.file_exists(raw) else (project_dir.path_join(raw) if not project_dir.is_empty() else "")
	if not abs_path.is_empty() and FileAccess.file_exists(abs_path):
		var loaded := ImageAssetLoader.load_texture_any(abs_path)
		if loaded["ok"]:
			_texture_cache[raw] = loaded["texture"]
			return loaded["texture"]
	_texture_cache[raw] = null
	return null


func _get_object_base_size(obj: Dictionary) -> Vector2:
	var tex := _get_texture(str(obj.get("image", "")))
	if tex != null:
		return tex.get_size()
	var hr: Array = obj.get("hotspot_rect", [])
	if hr.size() == 4:
		return Vector2(maxf(24.0, float(hr[2])), maxf(24.0, float(hr[3])))
	return Vector2(120, 90)


func _get_object_stage_rect(obj: Dictionary) -> Rect2:
	var st_map: Variant = obj.get("state_transforms", {})
	var sk := RoomDocument.normalize_state_key(active_state_key)
	if typeof(st_map) == TYPE_DICTIONARY and (st_map as Dictionary).has(sk):
		var td: Dictionary = (st_map as Dictionary)[sk]
		var sp: Array = td.get("position", [0, 0])
		var ss: Array = td.get("size", [120, 90])
		if sp.size() >= 2 and ss.size() >= 2:
			return Rect2(Vector2(float(sp[0]), float(sp[1])), Vector2(maxf(24.0, float(ss[0])), maxf(24.0, float(ss[1]))))
	var pos := RoomDocument.get_object_position(obj)
	var sc := RoomDocument.get_object_scale(obj)
	var base := _get_object_base_size(obj)
	return Rect2(pos, Vector2(base.x * sc.x, base.y * sc.y))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0F131C"))
	if room_data.is_empty():
		return

	var font := ThemeDB.fallback_font
	var stage_screen := Rect2(pan_offset, stage_size * zoom)
	draw_rect(stage_screen, Color("#05070B"))

	var bg_rel := RoomDocument.get_state_background(room_data, active_state_key)
	var bg_tex := _get_texture(bg_rel)
	if bg_tex != null:
		var fitted := RoomDocument.compute_fitted_background_rect(stage_size, bg_tex.get_size(), aspect_mode)
		var bg_screen := Rect2(stage_to_screen(fitted.position), fitted.size * zoom)
		draw_texture_rect(bg_tex, bg_screen, false)
	else:
		draw_rect(stage_screen, Color("#1A202E"))
		var step := 128.0 * zoom
		var gx := stage_screen.position.x
		while gx < stage_screen.end.x:
			draw_line(Vector2(gx, stage_screen.position.y), Vector2(gx, stage_screen.end.y), Color(1, 1, 1, 0.05), 1.0)
			gx += step
		var gy := stage_screen.position.y
		while gy < stage_screen.end.y:
			draw_line(Vector2(stage_screen.position.x, gy), Vector2(stage_screen.end.x, gy), Color(1, 1, 1, 0.05), 1.0)
			gy += step
		var pad_x := 16.0
		var box_w := maxf(80.0, stage_screen.size.x - pad_x * 2.0)
		var placeholder_txt := "Leere 1024×768-Kulisse (Zustand %s)\nLinks „Kulisse laden“ oder oben unter „Werkzeuge → Grafik-Editor“ zeichnen." % active_state_key
		draw_multiline_string(
			font,
			stage_screen.position + Vector2(pad_x, 30.0),
			placeholder_txt,
			HORIZONTAL_ALIGNMENT_CENTER,
			box_w,
			13,
			4,
			Color(0.68, 0.75, 0.86)
		)

	# Laufbereiche (Grün) & Sperr-Inseln (Rot) für aktiven Raum-Zustand A–H
	if show_navigation:
		var poly_c := _state_poly_container()
		_draw_polygon_list(poly_c.get("walkable_polygons", []), Color(0.13, 0.77, 0.37, 0.22), Color("#22C55E"))
		_draw_polygon_list(poly_c.get("obstacle_polygons", []), Color(0.94, 0.27, 0.27, 0.30), Color("#EF4444"))

	# Objekte & Grauschleier-Felder zeichnen
	for obj in RoomDocument.get_objects_sorted(room_data):
		if not bool(obj.get("visible_by_default", true)):
			continue
		if not RoomDocument.is_active_in_room_state(obj, active_state_key):
			continue
		_draw_room_object(obj, font)

	# Ausgangs-Felder + Zielpunkt-Pin zeichnen
	for ex in RoomDocument.get_exits(room_data):
		if typeof(ex) == TYPE_DICTIONARY and RoomDocument.is_active_in_room_state(ex, active_state_key):
			_draw_exit(ex, font)

	# NPCs + Bewegungsbereich zeichnen
	for npc in RoomDocument.get_npcs(room_data):
		if typeof(npc) == TYPE_DICTIONARY and RoomDocument.is_active_in_room_state(npc, active_state_key):
			_draw_npc(npc, font)

	# ObjektNPCs (Tiere & bewegliche Objekte) zeichnen
	for onpc in RoomDocument.get_object_npcs(room_data):
		if typeof(onpc) == TYPE_DICTIONARY and RoomDocument.is_active_in_room_state(onpc, active_state_key):
			_draw_object_npc_editor(onpc, font)

	# Kleiner Startpunkt-Marker der Spielfigur (KEIN festes Heldenbild in der Kulisse!)
	_draw_player_start_marker(font)

	# A*-Testlauf-Figur & Pfad
	if edit_mode == EditMode.TEST_WALK or test_mover.is_moving:
		var rem_path := test_mover.get_remaining_path()
		if rem_path.size() >= 2:
			var screen_pts := PackedVector2Array()
			for pt in rem_path:
				screen_pts.append(stage_to_screen(pt))
			draw_polyline(screen_pts, Color("#FBBF24"), 2.5)
		var sf := stage_to_screen(test_mover.position)
		draw_circle(sf, 9.0, Color("#FBBF24"))
		draw_circle(sf, 4.0, Color("#111827"))

	# Aktives Polygon beim Zeichnen
	if not _active_polygon.is_empty():
		var col := Color("#22C55E") if edit_mode == EditMode.DRAW_WALKABLE else Color("#EF4444")
		var pts := PackedVector2Array()
		for p in _active_polygon:
			pts.append(stage_to_screen(p))
		pts.append(stage_to_screen(_mouse_stage_pos))
		draw_polyline(pts, col, 2.2)
		for p in pts:
			draw_circle(p, 4.5, col)

	# Live-Vorschau beim Ziehen (Rechteck oder Kreis)
	if _is_drawing_rect:
		if edit_mode == EditMode.DRAW_OBSTACLE_CIRCLE:
			var c_screen := stage_to_screen(_rect_start)
			var r_screen := _rect_start.distance_to(_rect_current) * zoom
			if r_screen >= 2.0:
				draw_circle(c_screen, r_screen, Color(0.94, 0.27, 0.27, 0.32))
				draw_arc(c_screen, r_screen, 0.0, TAU, 36, Color("#EF4444"), 2.0)
		else:
			var preview := Rect2(_rect_start, _rect_current - _rect_start).abs()
			var p_screen := Rect2(stage_to_screen(preview.position), preview.size * zoom)
			var p_fill := Color(0.56, 0.60, 0.66, 0.38)
			var p_border := Color("#E2E8F0")
			if edit_mode == EditMode.DRAW_EXIT:
				p_fill = Color(0.96, 0.62, 0.04, 0.28)
				p_border = Color("#F59E0B")
			elif edit_mode == EditMode.DRAW_OBSTACLE_RECT:
				p_fill = Color(0.94, 0.27, 0.27, 0.32)
				p_border = Color("#EF4444")
			elif edit_mode == EditMode.DRAW_NPC_BOUNDS:
				p_fill = Color(0.18, 0.83, 0.75, 0.20)
				p_border = Color("#2DD4BF")
			draw_rect(p_screen, p_fill, true)
			draw_rect(p_screen, p_border, false, 2.0)

	draw_rect(stage_screen, Color("#64748B"), false, 2.0)


func _draw_room_object(obj: Dictionary, font: Font) -> void:
	var rect := _get_object_stage_rect(obj)
	var screen_rect := Rect2(stage_to_screen(rect.position), rect.size * zoom)
	var opacity := clampf(float(obj.get("opacity", 1.0)), 0.0, 1.0)
	var tex := _get_texture(str(obj.get("image", "")))
	if tex != null:
		draw_texture_rect(tex, screen_rect, false, Color(1, 1, 1, opacity))
	else:
		# Objekt-Feld mit zentriertem Klartext-Namen und Ebenen-Anzeige (im Player unsichtbar!)
		draw_rect(screen_rect, Color(0.58, 0.62, 0.68, 0.36 * opacity), true)
		draw_rect(screen_rect, Color(0.85, 0.88, 0.92, 0.85), false, 1.6)
		var lvl := RoomDocument.get_object_layer_level(obj, RoomDocument.get_max_object_layers(room_data))
		var label_txt := "%s [E%d]" % [str(obj.get("name", "Objekt-Feld")), lvl]
		if bool(obj.get("blocks_objects_below", false)):
			label_txt += " [Block]"
		if bool(obj.get("block_enabled", false)):
			label_txt += " [⛔]"
		var ty := screen_rect.position.y + screen_rect.size.y * 0.5 + 5.0
		draw_string(font, Vector2(screen_rect.position.x + 4.0, ty), label_txt, HORIZONTAL_ALIGNMENT_CENTER, maxf(24.0, screen_rect.size.x - 8.0), 13, Color("#FFFFFF"))

	if selected_kind == "object" and str(obj.get("id", "")) == selected_id:
		draw_rect(screen_rect, Color("#FBBF24"), false, 2.5)
		var corner_pts := [
			screen_rect.position,
			Vector2(screen_rect.end.x, screen_rect.position.y),
			Vector2(screen_rect.position.x, screen_rect.end.y),
			screen_rect.end,
		]
		for cp in corner_pts:
			var handle_rect := Rect2(cp - Vector2(5, 5), Vector2(10, 10))
			draw_rect(handle_rect, Color("#FBBF24"), true)
			draw_rect(handle_rect, Color("#111827"), false, 1.5)


func _draw_exit(ex: Dictionary, font: Font) -> void:
	var etf := RoomDocument.get_entry_transform_for_state(ex, active_state_key)
	var ep: Array = etf.get("position", [0, 0])
	var es: Array = etf.get("size", [80, 80])
	var screen_rect := Rect2(stage_to_screen(Vector2(float(ep[0]), float(ep[1]))), Vector2(float(es[0]), float(es[1])) * zoom)
	var is_sel := (selected_kind == "exit" and str(ex.get("id", "")) == selected_id)
	draw_rect(screen_rect, Color(0.96, 0.62, 0.04, 0.30 if is_sel else 0.22), true)
	draw_rect(screen_rect, Color("#FBBF24") if is_sel else Color("#F59E0B"), false, 2.5 if is_sel else 1.8)
	var tmpl := RoomDocument.get_exit_template(str(ex.get("template_id", "tuer")))
	var title := "%s %s" % [str(tmpl.get("icon", "🚪")), str(ex.get("name", "Ausgang"))]
	if bool(ex.get("block_enabled", false)):
		title += " [⛔]"
	var ty := screen_rect.position.y + screen_rect.size.y * 0.5 + 5.0
	draw_string(font, Vector2(screen_rect.position.x + 4.0, ty), title, HORIZONTAL_ALIGNMENT_CENTER, maxf(30.0, screen_rect.size.x - 8.0), 13, Color("#FEF3C7"))

	# Zielpunkt-Pin (wo die Figur zuerst hinläuft)
	var wt: Array = ex.get("walk_target", [float(ep[0]) + float(es[0]) * 0.5, float(ep[1]) + float(es[1])])
	var wt_screen := stage_to_screen(Vector2(float(wt[0]), float(wt[1])))
	draw_line(screen_rect.get_center(), wt_screen, Color(0.98, 0.75, 0.14, 0.7), 1.5)
	draw_circle(wt_screen, 7.0 if is_sel else 5.5, Color("#F59E0B"))
	draw_circle(wt_screen, 3.0, Color("#111827"))


func _draw_object_npc_editor(onpc: Dictionary, font: Font) -> void:
	var is_sel := (selected_kind == "object_npc" and str(onpc.get("id", "")) == selected_id)
	var otf := RoomDocument.get_entry_transform_for_state(onpc, active_state_key)
	var sp: Array = otf.get("position", onpc.get("start_pos", [360.0, 220.0]))
	var spos := stage_to_screen(Vector2(float(sp[0]), float(sp[1])))
	var frames: Array = onpc.get("frames", [])
	var tex := _get_texture(str(frames[0])) if not frames.is_empty() else null
	var sc := clampf(float(onpc.get("scale", 1.0)), 0.1, 4.0)
	if tex != null:
		var sw := float(tex.get_width()) * sc * zoom
		var sh := float(tex.get_height()) * sc * zoom
		var r := Rect2(spos.x - sw * 0.5, spos.y - sh * 0.5, sw, sh)
		draw_texture_rect(tex, r, false)
		draw_rect(r, Color("#FBBF24") if is_sel else Color("#2DD4BF"), false, 2.2 if is_sel else 1.4)
	else:
		draw_circle(spos, 16.0, Color("#14B8A6"))
		draw_arc(spos, 16.0, 0.0, TAU, 24, Color("#FBBF24") if is_sel else Color("#CCFBF1"), 2.2 if is_sel else 1.5)
	draw_string(font, spos + Vector2(-75.0, -22.0), "🐦 %s" % str(onpc.get("name", "ObjektNPC")), HORIZONTAL_ALIGNMENT_CENTER, 150.0, 12, Color("#5EEAD4"))
	if str(onpc.get("behavior", "animate_in_place")) == "move_to_target":
		var tp: Array = onpc.get("target_pos", [620.0, 140.0])
		var tpos := stage_to_screen(Vector2(float(tp[0]), float(tp[1])))
		draw_dashed_line(spos, tpos, Color("#FBBF24") if is_sel else Color("#2DD4BF"), 2.2, 6.0)
		draw_circle(tpos, 8.0 if is_sel else 6.0, Color("#2DD4BF"))
		draw_circle(tpos, 3.0, Color("#0F172A"))


func _draw_npc(npc: Dictionary, font: Font) -> void:
	var is_sel := (selected_kind == "npc" and str(npc.get("id", "")) == selected_id)
	# Direkt anklickbarer & als Polygon anpassbarer NPC-Bewegungsbereich
	var raw_poly := RoomDocument.get_npc_movement_polygon(npc)
	if raw_poly.size() >= 3:
		var screen_pts := PackedVector2Array()
		for p in raw_poly:
			if typeof(p) == TYPE_ARRAY and (p as Array).size() >= 2:
				screen_pts.append(stage_to_screen(Vector2(float(p[0]), float(p[1]))))
		if screen_pts.size() >= 3:
			draw_colored_polygon(screen_pts, Color(0.18, 0.83, 0.75, 0.20 if is_sel else 0.09))
			var closed := screen_pts.duplicate()
			closed.append(screen_pts[0])
			draw_polyline(closed, Color("#FBBF24") if is_sel else Color("#2DD4BF"), 2.2 if is_sel else 1.4)
			for sp in screen_pts:
				draw_circle(sp, 5.5 if is_sel else 4.0, Color("#FBBF24") if is_sel else Color("#2DD4BF"))
				draw_circle(sp, 2.5, Color("#111827"))

	var ntf := RoomDocument.get_entry_transform_for_state(npc, active_state_key)
	var np: Array = ntf.get("position", npc.get("position", [300, 560]))
	var foot := stage_to_screen(Vector2(float(np[0]), float(np[1])))
	var cid := str(npc.get("character_id", ""))
	var pm := get_node_or_null("/root/ProjectManager")
	var ch: Dictionary = CharacterDocument.find_character(pm.current_bundle, cid) if (pm != null and pm.is_project_open and not cid.is_empty()) else {}
	var frame_path := CharacterDocument.get_frame_path_at_time(ch, "idle_" + str(npc.get("facing", "front")), 0.0) if not ch.is_empty() else ""
	var tex := _get_texture(frame_path) if not frame_path.is_empty() else null
	var char_scale := clampf(float(ch.get("scale", 1.0)), 0.1, 5.0) if not ch.is_empty() else 1.0
	var top_y := foot.y - 84.0 * zoom
	if tex != null:
		var sw := float(tex.get_width()) * char_scale * zoom
		var sh := float(tex.get_height()) * char_scale * zoom
		var srect := Rect2(foot.x - sw * 0.5, foot.y - sh, sw, sh)
		draw_texture_rect(tex, srect, false)
		if is_sel:
			draw_rect(srect, Color("#FBBF24"), false, 2.0)
		top_y = srect.position.y
	else:
		var h := 84.0 * zoom
		var w := 36.0 * zoom
		var col := Color("#2DD4BF") if is_sel else Color("#38BDF8")
		draw_rect(Rect2(foot.x - w * 0.5, foot.y - h * 0.72, w, h * 0.72), col, true)
		draw_circle(Vector2(foot.x, foot.y - h * 0.86), w * 0.36, col)
		top_y = foot.y - h
	draw_circle(foot, 4.5, Color("#111827"))
	var off_x := float(ch.get("name_offset_x", 0.0)) * zoom if not ch.is_empty() else 0.0
	var off_y := float(ch.get("name_offset_y", -8.0)) * zoom if not ch.is_empty() else -8.0
	var nlabel := "NPC: %s%s" % [str(npc.get("name", "NPC")), " [⛔]" if bool(npc.get("block_enabled", false)) else ""]
	draw_string(font, Vector2(foot.x - 90.0 + off_x, top_y + off_y), nlabel, HORIZONTAL_ALIGNMENT_CENTER, 180.0, 12, Color("#E0F2FE"))


func _draw_player_start_marker(font: Font) -> void:
	var ps := RoomDocument.get_player_start(room_data)
	var sp: Array = ps.get("position", [512, 580])
	var pos := stage_to_screen(Vector2(float(sp[0]), float(sp[1])))
	var is_sel := (selected_kind == "start_point")
	var ring_col := Color("#FBBF24") if is_sel else Color("#38BDF8")
	draw_circle(pos, 13.0, Color(0.06, 0.09, 0.16, 0.85))
	draw_arc(pos, 13.0, 0.0, TAU, 28, ring_col, 2.5)
	draw_line(pos + Vector2(-8, 0), pos + Vector2(8, 0), ring_col, 1.8)
	draw_line(pos + Vector2(0, -8), pos + Vector2(0, 8), ring_col, 1.8)
	# Blickrichtungs-Pfeil
	var facing := str(ps.get("facing", "front"))
	var dir := Vector2(0, 1)
	match facing:
		"back": dir = Vector2(0, -1)
		"left": dir = Vector2(-1, 0)
		"right": dir = Vector2(1, 0)
	draw_line(pos, pos + dir * 22.0, Color("#FBBF24"), 2.5)
	draw_string(font, pos + Vector2(-46.0, -18.0), "Startpunkt", HORIZONTAL_ALIGNMENT_CENTER, 92.0, 12, Color("#E0F2FE"))


func _draw_polygon_list(raw_list: Variant, fill_col: Color, border_col: Color) -> void:
	if typeof(raw_list) != TYPE_ARRAY:
		return
	for entry in raw_list:
		var raw_pts: Variant = entry.get("points", []) if typeof(entry) == TYPE_DICTIONARY else entry
		if typeof(raw_pts) != TYPE_ARRAY or raw_pts.size() < 3:
			continue
		var screen_pts := PackedVector2Array()
		for p in raw_pts:
			if typeof(p) == TYPE_ARRAY and p.size() >= 2:
				screen_pts.append(stage_to_screen(Vector2(float(p[0]), float(p[1]))))
		if screen_pts.size() >= 3:
			draw_colored_polygon(screen_pts, fill_col)
			var closed := screen_pts.duplicate()
			closed.append(screen_pts[0])
			draw_polyline(closed, border_col, 2.0)
			for sp in screen_pts:
				draw_circle(sp, 5.5, border_col)
				draw_circle(sp, 3.0, Color("#FFFFFF"))
