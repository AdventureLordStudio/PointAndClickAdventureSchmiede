class_name RoomViewport
extends Control

## Interaktive 2D-Raumbühne für den Szenen- & Raumeditor (Stufe 2 + Stufe 3).
## Unterstützt: Hintergrund (4:3-Schutz), Z-/Tiefen-Sortierung, Transparenz,
## Objekt-Auswahl, Verschieben & Skalieren, Hotspots, Laufbereiche (Grün),
## Hindernisse (Rot) sowie Live-A*-Testlauf mit Vordergrundüberdeckung.

signal object_selected(obj_id: String)
signal about_to_modify()
signal room_modified()
signal cursor_moved(stage_pos: Vector2)
signal zoom_changed(zoom_factor: float)
signal navigation_feedback(message: String)

enum EditMode {
	SELECT_MOVE,
	DRAW_HOTSPOT,
	DRAW_WALKABLE,
	DRAW_OBSTACLE,
	TEST_WALK,
}

var room_data: Dictionary = {}
var project_dir: String = ""
var stage_size: Vector2 = Vector2(1024, 768)
var aspect_mode: String = "keep_with_bars"
var edit_mode: int = EditMode.SELECT_MOVE
var selected_object_id: String = ""
var show_hotspots: bool = true
var show_navigation: bool = true
var zoom: float = 0.7
var pan_offset: Vector2 = Vector2(20, 20)

var navigation: RoomNavigation = RoomNavigation.new()
var test_mover: CharacterMover = CharacterMover.new()
var test_character_data: Dictionary = {}

var _texture_cache: Dictionary = {} # rel_path -> Texture2D
var _is_dragging_obj: bool = false
var _is_scaling_obj: bool = false
var _is_drawing_hotspot: bool = false
var _is_panning: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _scale_origin_size: Vector2 = Vector2.ONE
var _hotspot_start: Vector2 = Vector2.ZERO
var _hotspot_current: Vector2 = Vector2.ZERO
var _active_polygon: PackedVector2Array = PackedVector2Array()
var _dragging_vertex: Dictionary = {} # {key, poly_idx, vert_idx}
var _mouse_stage_pos: Vector2 = Vector2.ZERO
var _pan_start_mouse: Vector2 = Vector2.ZERO
var _pan_start_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func _process(delta: float) -> void:
	if not visible or room_data.is_empty():
		return
	if test_mover.is_moving:
		test_mover.advance(delta)
		queue_redraw()


func load_room(room: Dictionary, proj_dir: String, fallback_res: Vector2, p_aspect_mode: String = "keep_with_bars") -> void:
	room_data = room
	project_dir = proj_dir
	var ls := RoomDocument.get_logical_size(room)
	stage_size = ls if ls.x >= 320.0 else fallback_res
	aspect_mode = p_aspect_mode
	selected_object_id = ""
	_active_polygon = PackedVector2Array()
	_dragging_vertex.clear()
	_texture_cache.clear()
	rebuild_navigation()
	_reset_test_character()
	fit_to_view()
	queue_redraw()


func set_test_character(character: Dictionary) -> void:
	test_character_data = character
	if not character.is_empty():
		test_mover.walk_speed = float(character.get("walk_speed", 220.0))
	queue_redraw()


func rebuild_navigation() -> void:
	if room_data.is_empty():
		return
	navigation.build_from_room(room_data, 16)


func cancel_active_polygon() -> void:
	_active_polygon = PackedVector2Array()
	queue_redraw()


func undo_last_polygon_point() -> bool:
	## Entfernt beim Zeichnen einer Laufbereichs-/Hindernis-Fläche gezielt nur den letzten gesetzten Punkt!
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
		zoom = 0.6
		pan_offset = Vector2(20, 20)
		queue_redraw()
		return
	var zx := (size.x - 40.0) / stage_size.x
	var zy := (size.y - 40.0) / stage_size.y
	zoom = clampf(minf(zx, zy), 0.15, 2.0)
	pan_offset = (size - stage_size * zoom) * 0.5
	zoom_changed.emit(zoom)
	queue_redraw()


func screen_to_stage(local_pos: Vector2) -> Vector2:
	return (local_pos - pan_offset) / zoom


func stage_to_screen(stage_pos: Vector2) -> Vector2:
	return pan_offset + stage_pos * zoom


func _reset_test_character() -> void:
	var sp: Array = room_data.get("spawn_points", {}).get("default", [stage_size.x * 0.5, stage_size.y * 0.72])
	var start_pos := Vector2(float(sp[0]), float(sp[1])) if sp.size() >= 2 else Vector2(stage_size.x * 0.5, stage_size.y * 0.72)
	test_mover.set_start_position(start_pos, "front")


func _find_vertex_at_screen_pos(screen_pos: Vector2) -> Dictionary:
	if not show_navigation:
		return {}
	var keys := ["obstacle_polygons", "walkable_polygons"]
	for key in keys:
		var list: Variant = room_data.get(key, [])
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
	var keys := ["obstacle_polygons", "walkable_polygons"]
	for key in keys:
		var list: Variant = room_data.get(key, [])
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
			if edit_mode in [EditMode.DRAW_WALKABLE, EditMode.DRAW_OBSTACLE] and not _active_polygon.is_empty():
				_finish_polygon()
				accept_event()
				return
			# Rechtsklick auf einen bestehenden Wegpunkt entfernt gezielt nur diesen EINEN Punkt!
			var hit_v := _find_vertex_at_screen_pos(mb.position)
			if not hit_v.is_empty():
				about_to_modify.emit()
				if RoomDocument.remove_polygon_vertex(room_data, str(hit_v["key"]), int(hit_v["poly_idx"]), int(hit_v["vert_idx"])):
					rebuild_navigation()
					room_modified.emit()
					navigation_feedback.emit("Einzelnen Wegpunkt entfernt (Strg+Z macht es rückgängig).")
					queue_redraw()
				accept_event()
				return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			var sp := screen_to_stage(mb.position)
			if mb.pressed:
				_on_left_down(sp, mb.position, mb.double_click)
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
		if not _dragging_vertex.is_empty():
			var clamped_v := Vector2(clampf(sp.x, 0.0, stage_size.x), clampf(sp.y, 0.0, stage_size.y))
			RoomDocument.move_polygon_vertex(
				room_data,
				str(_dragging_vertex["key"]),
				int(_dragging_vertex["poly_idx"]),
				int(_dragging_vertex["vert_idx"]),
				clamped_v
			)
			rebuild_navigation()
			room_modified.emit()
			queue_redraw()
		elif _is_dragging_obj and not selected_object_id.is_empty():
			RoomDocument.move_object(room_data, selected_object_id, sp - _drag_offset)
			room_modified.emit()
			queue_redraw()
		elif _is_scaling_obj and not selected_object_id.is_empty():
			var obj := RoomDocument.find_object(room_data, selected_object_id)
			var pos := RoomDocument.get_object_position(obj)
			var desired := sp - pos
			if _scale_origin_size.x > 1.0 and _scale_origin_size.y > 1.0:
				var sx := maxf(0.1, desired.x / _scale_origin_size.x)
				var sy := maxf(0.1, desired.y / _scale_origin_size.y)
				RoomDocument.scale_object(room_data, selected_object_id, Vector2(sx, sy))
				room_modified.emit()
				queue_redraw()
		elif _is_drawing_hotspot:
			_hotspot_current = sp
			queue_redraw()
		elif not _active_polygon.is_empty():
			queue_redraw()


func _on_left_down(stage_pos: Vector2, screen_pos: Vector2, is_double_click: bool) -> void:
	if edit_mode == EditMode.TEST_WALK:
		rebuild_navigation()
		var path := navigation.find_path(test_mover.position, stage_pos, true)
		if path.is_empty():
			navigation_feedback.emit("Kein begehbarer Weg zu dieser Stelle gefunden.")
		else:
			test_mover.start_path(path)
			navigation_feedback.emit("A*-Weg berechnet (%d Wegpunkte, Richtung: %s)." % [path.size(), test_mover.facing])
		queue_redraw()
		return

	if edit_mode in [EditMode.DRAW_WALKABLE, EditMode.DRAW_OBSTACLE]:
		if _active_polygon.is_empty():
			# Bestehenden Wegpunkt greifen & verschieben!
			var hit_v := _find_vertex_at_screen_pos(screen_pos)
			if not hit_v.is_empty():
				about_to_modify.emit()
				_dragging_vertex = hit_v
				navigation_feedback.emit("Wegpunkt wird verschoben (Rechtsklick auf Punkt löscht ihn).")
				return
			# Doppelklick auf eine Kante fügt einen neuen Wegpunkt dazwischen ein!
			if is_double_click:
				var hit_e := _find_edge_at_screen_pos(screen_pos)
				if not hit_e.is_empty():
					about_to_modify.emit()
					var clamped_e := Vector2(clampf(stage_pos.x, 0.0, stage_size.x), clampf(stage_pos.y, 0.0, stage_size.y))
					RoomDocument.insert_polygon_vertex(room_data, str(hit_e["key"]), int(hit_e["poly_idx"]), int(hit_e["after_idx"]), clamped_e)
					rebuild_navigation()
					room_modified.emit()
					navigation_feedback.emit("Neuen Wegpunkt auf der Kante eingefügt.")
					queue_redraw()
					return
		if is_double_click and _active_polygon.size() >= 3:
			_finish_polygon()
			return
		var clamped := Vector2(clampf(stage_pos.x, 0.0, stage_size.x), clampf(stage_pos.y, 0.0, stage_size.y))
		_active_polygon.append(clamped)
		navigation_feedback.emit("Punkt %d gesetzt – Backspace entfernt letzten Punkt, Rechtsklick schließt die Fläche." % _active_polygon.size())
		queue_redraw()
		return

	if edit_mode == EditMode.DRAW_HOTSPOT:
		_is_drawing_hotspot = true
		_hotspot_start = stage_pos
		_hotspot_current = stage_pos
		queue_redraw()
		return

	if not selected_object_id.is_empty():
		var sel := RoomDocument.find_object(room_data, selected_object_id)
		if not sel.is_empty():
			var bounds := _get_object_stage_rect(sel)
			var handle_screen := stage_to_screen(bounds.end)
			if screen_pos.distance_to(handle_screen) <= 12.0:
				about_to_modify.emit()
				_is_scaling_obj = true
				_scale_origin_size = _get_object_base_size(sel)
				return

	# Auch im Auswählen-Modus: bestehenden Wegpunkt greifen & verschieben!
	var hit_v_sel := _find_vertex_at_screen_pos(screen_pos)
	if not hit_v_sel.is_empty():
		about_to_modify.emit()
		_dragging_vertex = hit_v_sel
		navigation_feedback.emit("Wegpunkt wird verschoben (Rechtsklick auf Punkt löscht ihn).")
		return

	var sorted := RoomDocument.get_objects_sorted(room_data)
	var hit_id := ""
	for i in range(sorted.size() - 1, -1, -1):
		var obj: Dictionary = sorted[i]
		if not bool(obj.get("visible_by_default", true)):
			continue
		var rect := _get_object_stage_rect(obj)
		if rect.has_point(stage_pos):
			hit_id = str(obj["id"])
			break

	selected_object_id = hit_id
	object_selected.emit(selected_object_id)
	if not selected_object_id.is_empty():
		var hit_obj := RoomDocument.find_object(room_data, selected_object_id)
		about_to_modify.emit()
		_is_dragging_obj = true
		_drag_offset = stage_pos - RoomDocument.get_object_position(hit_obj)
	queue_redraw()


func _on_left_up(stage_pos: Vector2) -> void:
	if not _dragging_vertex.is_empty():
		_dragging_vertex.clear()
		rebuild_navigation()
		navigation_feedback.emit("Wegpunkt angepasst.")
	if _is_drawing_hotspot:
		_is_drawing_hotspot = false
		var r := Rect2(_hotspot_start, stage_pos - _hotspot_start).abs()
		if r.size.x >= 8.0 and r.size.y >= 8.0:
			about_to_modify.emit()
			if selected_object_id.is_empty():
				var created := RoomDocument.add_object(
					room_data,
					"Interaktionsfläche",
					"",
					r.position,
					"hotspot",
					30,
					1.0,
					r.size
				)
				selected_object_id = str(created["id"])
				object_selected.emit(selected_object_id)
			else:
				RoomDocument.set_object_hotspot_rect(room_data, selected_object_id, r)
			room_modified.emit()
		queue_redraw()
	_is_dragging_obj = false
	_is_scaling_obj = false


func _finish_polygon() -> void:
	if _active_polygon.size() < 3:
		_active_polygon = PackedVector2Array()
		queue_redraw()
		return
	about_to_modify.emit()
	if edit_mode == EditMode.DRAW_WALKABLE:
		RoomDocument.add_walkable_polygon(room_data, _active_polygon, "Laufbereich")
		navigation_feedback.emit("Begehbarer Laufbereich gespeichert (%d Punkte). Ziehe Punkte zum Ändern oder Rechtsklick zum Entfernen." % _active_polygon.size())
	elif edit_mode == EditMode.DRAW_OBSTACLE:
		RoomDocument.add_obstacle_polygon(room_data, _active_polygon, "Hindernis")
		navigation_feedback.emit("Hindernis-Sperrfläche gespeichert (%d Punkte). Ziehe Punkte zum Ändern oder Rechtsklick zum Entfernen." % _active_polygon.size())
	_active_polygon = PackedVector2Array()
	rebuild_navigation()
	room_modified.emit()
	queue_redraw()


func _get_texture(rel_path: String) -> Texture2D:
	if rel_path.strip_edges().is_empty() or project_dir.is_empty():
		return null
	if _texture_cache.has(rel_path):
		return _texture_cache[rel_path]
	var abs_path := project_dir.path_join(rel_path)
	var loaded := ImageAssetLoader.load_texture_any(abs_path)
	if loaded["ok"]:
		_texture_cache[rel_path] = loaded["texture"]
		return loaded["texture"]
	_texture_cache[rel_path] = null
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
	var pos := RoomDocument.get_object_position(obj)
	var sc := RoomDocument.get_object_scale(obj)
	var base := _get_object_base_size(obj)
	return Rect2(pos, Vector2(base.x * sc.x, base.y * sc.y))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0F131C"))
	if room_data.is_empty():
		return

	var stage_screen := Rect2(pan_offset, stage_size * zoom)
	draw_rect(stage_screen, Color("#05070B"))

	var bg_rel := str(room_data.get("background_image", ""))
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

	# Laufbereiche (Grün) & Hindernisse (Rot) einzeichnen
	if show_navigation:
		_draw_polygon_list(room_data.get("walkable_polygons", []), Color(0.13, 0.77, 0.37, 0.22), Color("#22C55E"))
		_draw_polygon_list(room_data.get("obstacle_polygons", []), Color(0.94, 0.27, 0.27, 0.28), Color("#EF4444"))

	# Gemeinsam tiefensortierte Liste aus Objekten + Figuren (echte Vordergrundüberdeckung!)
	var runtime_chars: Array[Dictionary] = []
	for pc in room_data.get("placed_characters", []):
		if typeof(pc) == TYPE_DICTIONARY and bool(pc.get("visible_by_default", true)):
			var p: Array = pc.get("position", [stage_size.x * 0.5, stage_size.y * 0.7])
			runtime_chars.append({
				"character_id": str(pc.get("character_id", "")),
				"foot_pos": Vector2(float(p[0]), float(p[1])),
				"foot_y": float(p[1]),
				"facing": str(pc.get("facing", "front")),
				"anim_id": "idle_" + str(pc.get("facing", "front")),
				"is_test": false,
			})
	if edit_mode == EditMode.TEST_WALK or test_mover.is_moving:
		runtime_chars.append({
			"character_id": str(test_character_data.get("id", "test_hero")),
			"foot_pos": test_mover.position,
			"foot_y": test_mover.position.y,
			"facing": test_mover.facing,
			"anim_id": test_mover.current_animation,
			"is_test": true,
		})

	var draw_list := RoomDocument.build_depth_sorted_draw_list(room_data, runtime_chars)
	for entry in draw_list:
		if entry["kind"] == "object":
			_draw_room_object(entry["data"])
		else:
			_draw_room_character(entry["data"])

	# Berechneten A*-Pfad anzeigen
	var rem_path := test_mover.get_remaining_path()
	if rem_path.size() >= 2:
		var screen_pts := PackedVector2Array()
		for pt in rem_path:
			screen_pts.append(stage_to_screen(pt))
		draw_polyline(screen_pts, Color("#FBBF24"), 2.5)
		for pt in screen_pts:
			draw_circle(pt, 4.0, Color("#F59E0B"))

	# Aktives Polygon beim Zeichnen
	if not _active_polygon.is_empty():
		var col := Color("#22C55E") if edit_mode == EditMode.DRAW_WALKABLE else Color("#EF4444")
		var pts := PackedVector2Array()
		for p in _active_polygon:
			pts.append(stage_to_screen(p))
		pts.append(stage_to_screen(_mouse_stage_pos))
		draw_polyline(pts, col, 2.0)
		for p in pts:
			draw_circle(p, 4.0, col)

	if _is_drawing_hotspot:
		var preview := Rect2(_hotspot_start, _hotspot_current - _hotspot_start).abs()
		var p_screen := Rect2(stage_to_screen(preview.position), preview.size * zoom)
		draw_rect(p_screen, Color(0.22, 0.74, 0.97, 0.22), true)
		draw_rect(p_screen, Color("#38BDF8"), false, 2.0)

	draw_rect(stage_screen, Color("#64748B"), false, 2.0)


func _draw_room_object(obj: Dictionary) -> void:
	var rect := _get_object_stage_rect(obj)
	var screen_rect := Rect2(stage_to_screen(rect.position), rect.size * zoom)
	var opacity := clampf(float(obj.get("opacity", 1.0)), 0.0, 1.0)
	var tex := _get_texture(str(obj.get("image", "")))
	if tex != null:
		draw_texture_rect(tex, screen_rect, false, Color(1, 1, 1, opacity))
	else:
		draw_rect(screen_rect, Color(0.96, 0.62, 0.04, 0.22 * opacity), true)
		draw_rect(screen_rect, Color("#F59E0B"), false, 1.5)

	var hr: Array = obj.get("hotspot_rect", [])
	if show_hotspots and hr.size() == 4:
		var h_rect := Rect2(stage_to_screen(Vector2(float(hr[0]), float(hr[1]))), Vector2(float(hr[2]), float(hr[3])) * zoom)
		draw_rect(h_rect, Color(0.22, 0.74, 0.97, 0.14), true)
		draw_rect(h_rect, Color("#38BDF8"), false, 1.5)

	if str(obj.get("id", "")) == selected_object_id:
		draw_rect(screen_rect, Color("#FBBF24"), false, 2.5)
		var handle_rect := Rect2(screen_rect.end - Vector2(6, 6), Vector2(12, 12))
		draw_rect(handle_rect, Color("#FBBF24"), true)
		draw_rect(handle_rect, Color("#111827"), false, 1.5)
		var base_y := float(obj.get("baseline_y", 0.0))
		if base_y > 0.0:
			var sy := stage_to_screen(Vector2(0, base_y)).y
			draw_line(Vector2(screen_rect.position.x - 18, sy), Vector2(screen_rect.end.x + 18, sy), Color("#F472B6"), 2.0)


func _draw_room_character(ch_entry: Dictionary) -> void:
	var foot: Vector2 = ch_entry["foot_pos"]
	var screen_foot := stage_to_screen(foot)
	var char_data: Dictionary = test_character_data if bool(ch_entry.get("is_test", false)) else CharacterDocument.find_character(ProjectManager.current_bundle, str(ch_entry["character_id"]))
	var tex: Texture2D = null
	var sc := 1.0
	if not char_data.is_empty():
		sc = float(char_data.get("scale", 1.0))
		var frame_rel := CharacterDocument.get_frame_path_at_time(char_data, str(ch_entry["anim_id"]), test_mover.anim_elapsed_sec)
		if not frame_rel.is_empty():
			tex = _get_texture(frame_rel)
	if tex != null:
		var draw_size := tex.get_size() * sc * zoom
		var top_left := Vector2(screen_foot.x - draw_size.x * 0.5, screen_foot.y - draw_size.y)
		draw_texture_rect(tex, Rect2(top_left, draw_size), false)
	else:
		# Gut sichtbare Platzhalter-Silhouette (Kopf + Körper + Blickrichtung)
		var h := 96.0 * zoom
		var w := 42.0 * zoom
		var body_col := Color("#FBBF24") if bool(ch_entry.get("is_test", false)) else Color("#38BDF8")
		draw_rect(Rect2(screen_foot.x - w * 0.5, screen_foot.y - h * 0.72, w, h * 0.72), body_col, true)
		draw_circle(Vector2(screen_foot.x, screen_foot.y - h * 0.86), w * 0.36, body_col)
	draw_circle(screen_foot, 4.0, Color("#111827"))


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
