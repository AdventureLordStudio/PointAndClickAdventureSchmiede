class_name PaintCanvas
extends Control

## Interaktive Zeichenfläche (v2.0) mit:
## - Allen Paint-Werkzeugen (Stift, Pinsel, Radierer, Fülleimer, Pipette, Linie, Pfeil, Rechteck,
##   Abgerundetes Rechteck, Ellipse + Shift=Kreis, Perfekter Kreis, Dreieck, Stern, Polygon,
##   Ebenen-Verschieben, Auswahl, Text, Ansicht schieben)
## - ECHTER LIVE-VORSCHAU beim Ziehen jeder Form (niemals nur ein Rahmenkästchen!)
## - Umriss / Gefüllt / Umriss + Füllung + einstellbare Strichstärke

signal document_modified()
signal color_picked(color: Color)
signal cursor_moved(pixel_pos: Vector2i)
signal zoom_changed(zoom_factor: float)
signal text_place_requested(pixel_pos: Vector2i)

enum Tool {
	PENCIL,
	BRUSH,
	ERASER,
	FILL,
	EYEDROPPER,
	LINE,
	ARROW,
	RECT,
	ROUNDED_RECT,
	ELLIPSE,
	CIRCLE,
	TRIANGLE,
	STAR,
	POLYGON,
	MOVE_LAYER,
	SELECT,
	TEXT,
	PAN,
}

var document: PaintDocument = null
var active_tool: int = Tool.BRUSH
var primary_color: Color = Color("#F59E0B")
var secondary_color: Color = Color("#1E3A8A")
var brush_size: int = 6
var shape_style: int = PaintDocument.SHAPE_OUTLINE
var shape_filled: bool = false
var zoom: float = 1.0
var pan_offset: Vector2 = Vector2(24, 24)

var _preview_texture: ImageTexture = null
var _active_layer_drag_tex: ImageTexture = null
var _is_dragging: bool = false
var _is_panning: bool = false
var _shift_held: bool = false
var _drag_start_px: Vector2i = Vector2i.ZERO
var _last_px: Vector2i = Vector2i.ZERO
var _current_px: Vector2i = Vector2i.ZERO
var _polygon_points: Array[Vector2i] = []
var _pan_start_mouse: Vector2 = Vector2.ZERO
var _pan_start_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_document(doc: PaintDocument) -> void:
	document = doc
	_polygon_points.clear()
	refresh_texture()
	fit_to_view()


func refresh_texture() -> void:
	if document == null:
		_preview_texture = null
		queue_redraw()
		return
	var comp := document.composite_image()
	if _preview_texture == null or _preview_texture.get_width() != comp.get_width() or _preview_texture.get_height() != comp.get_height():
		_preview_texture = ImageTexture.create_from_image(comp)
	else:
		_preview_texture.update(comp)
	queue_redraw()


func set_zoom_level(new_zoom: float) -> void:
	zoom = clampf(new_zoom, 0.2, 8.0)
	zoom_changed.emit(zoom)
	queue_redraw()


func fit_to_view() -> void:
	if document == null or size.x < 32 or size.y < 32:
		pan_offset = Vector2(24, 24)
		queue_redraw()
		return
	var zx := (size.x - 48.0) / float(document.width)
	var zy := (size.y - 48.0) / float(document.height)
	zoom = clampf(minf(zx, zy), 0.25, 4.0)
	var scaled := Vector2(document.width * zoom, document.height * zoom)
	pan_offset = (size - scaled) * 0.5
	zoom_changed.emit(zoom)
	queue_redraw()


func screen_to_pixel(local_pos: Vector2) -> Vector2i:
	var rel := (local_pos - pan_offset) / zoom
	return Vector2i(int(floor(rel.x)), int(floor(rel.y)))


func pixel_to_screen(px: Vector2) -> Vector2:
	return pan_offset + px * zoom


func cancel_polygon() -> void:
	_polygon_points.clear()
	queue_redraw()


func _effective_shape_style() -> int:
	if shape_style != PaintDocument.SHAPE_OUTLINE:
		return shape_style
	return PaintDocument.SHAPE_FILLED if shape_filled else PaintDocument.SHAPE_OUTLINE


func _gui_input(event: InputEvent) -> void:
	if document == null:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		_shift_held = mb.shift_pressed
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			set_zoom_level(zoom * 1.15)
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			set_zoom_level(zoom / 1.15)
			accept_event()
			return

		if mb.button_index == MOUSE_BUTTON_MIDDLE or (mb.button_index == MOUSE_BUTTON_LEFT and active_tool == Tool.PAN):
			_is_panning = mb.pressed
			_pan_start_mouse = mb.position
			_pan_start_offset = pan_offset
			accept_event()
			return

		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			if active_tool == Tool.POLYGON and _polygon_points.size() >= 3:
				_commit_polygon()
				accept_event()
				return
			cancel_polygon()
			accept_event()
			return

		if mb.button_index == MOUSE_BUTTON_LEFT:
			var px := screen_to_pixel(mb.position)
			if mb.pressed:
				if active_tool == Tool.POLYGON:
					if mb.double_click and _polygon_points.size() >= 3:
						_commit_polygon()
					else:
						_polygon_points.append(px)
						queue_redraw()
				else:
					_begin_tool_at(px)
			else:
				_end_tool_at(px)
			accept_event()
			return

	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		_shift_held = mm.shift_pressed
		if _is_panning:
			pan_offset = _pan_start_offset + (mm.position - _pan_start_mouse)
			queue_redraw()
			return
		var px := screen_to_pixel(mm.position)
		_current_px = px
		cursor_moved.emit(px)
		if _is_dragging:
			_continue_tool_at(px)
		elif active_tool == Tool.POLYGON and not _polygon_points.is_empty():
			queue_redraw()


func _begin_tool_at(px: Vector2i) -> void:
	_drag_start_px = px
	_last_px = px
	_current_px = px

	match active_tool:
		Tool.EYEDROPPER:
			var picked := document.pick_color(px)
			primary_color = picked
			color_picked.emit(picked)
		Tool.FILL:
			document.push_undo_snapshot()
			document.flood_fill(px, primary_color)
			refresh_texture()
			document_modified.emit()
		Tool.TEXT:
			text_place_requested.emit(px)
		Tool.PENCIL, Tool.BRUSH, Tool.ERASER:
			document.push_undo_snapshot()
			_is_dragging = true
			_apply_freehand(px, px)
			refresh_texture()
		Tool.MOVE_LAYER:
			var active_img := document.get_active_image()
			if active_img != null:
				_active_layer_drag_tex = ImageTexture.create_from_image(active_img)
				_is_dragging = true
				queue_redraw()
		Tool.LINE, Tool.ARROW, Tool.RECT, Tool.ROUNDED_RECT, Tool.ELLIPSE, Tool.CIRCLE, Tool.TRIANGLE, Tool.STAR, Tool.SELECT:
			_is_dragging = true
			queue_redraw()


func _continue_tool_at(px: Vector2i) -> void:
	match active_tool:
		Tool.PENCIL, Tool.BRUSH, Tool.ERASER:
			_apply_freehand(_last_px, px)
			_last_px = px
			refresh_texture()
		Tool.MOVE_LAYER, Tool.LINE, Tool.ARROW, Tool.RECT, Tool.ROUNDED_RECT, Tool.ELLIPSE, Tool.CIRCLE, Tool.TRIANGLE, Tool.STAR, Tool.SELECT:
			queue_redraw()


func _end_tool_at(px: Vector2i) -> void:
	if not _is_dragging:
		return
	_is_dragging = false
	var st := _effective_shape_style()
	var end_px := PaintDocument.constrain_square_end(_drag_start_px, px) if (_shift_held and active_tool in [Tool.RECT, Tool.ROUNDED_RECT, Tool.ELLIPSE]) else px

	match active_tool:
		Tool.PENCIL, Tool.BRUSH, Tool.ERASER:
			document_modified.emit()
		Tool.MOVE_LAYER:
			_active_layer_drag_tex = null
			var delta := px - _drag_start_px
			if delta != Vector2i.ZERO:
				document.push_undo_snapshot()
				document.move_active_layer(delta)
				refresh_texture()
				document_modified.emit()
			else:
				queue_redraw()
		Tool.LINE:
			document.push_undo_snapshot()
			document.draw_line(_drag_start_px, px, primary_color, brush_size)
			refresh_texture()
			document_modified.emit()
		Tool.ARROW:
			document.push_undo_snapshot()
			document.draw_arrow_shape(_drag_start_px, px, primary_color, brush_size, st, secondary_color)
			refresh_texture()
			document_modified.emit()
		Tool.RECT:
			document.push_undo_snapshot()
			document.draw_rect_shape_styled(_drag_start_px, end_px, primary_color, brush_size, st, secondary_color)
			refresh_texture()
			document_modified.emit()
		Tool.ROUNDED_RECT:
			document.push_undo_snapshot()
			document.draw_rounded_rect_shape(_drag_start_px, end_px, primary_color, brush_size, st, secondary_color)
			refresh_texture()
			document_modified.emit()
		Tool.ELLIPSE:
			document.push_undo_snapshot()
			document.draw_ellipse_shape_styled(_drag_start_px, px, primary_color, brush_size, st, secondary_color, _shift_held)
			refresh_texture()
			document_modified.emit()
		Tool.CIRCLE:
			document.push_undo_snapshot()
			document.draw_circle_shape(_drag_start_px, px, primary_color, brush_size, st, secondary_color)
			refresh_texture()
			document_modified.emit()
		Tool.TRIANGLE:
			document.push_undo_snapshot()
			document.draw_triangle_shape(_drag_start_px, px, primary_color, brush_size, st, secondary_color)
			refresh_texture()
			document_modified.emit()
		Tool.STAR:
			document.push_undo_snapshot()
			document.draw_star_shape(_drag_start_px, px, primary_color, brush_size, st, secondary_color)
			refresh_texture()
			document_modified.emit()
		Tool.SELECT:
			document.set_selection(_drag_start_px, px)
			queue_redraw()


func _commit_polygon() -> void:
	if _polygon_points.size() < 3 or document == null:
		_polygon_points.clear()
		queue_redraw()
		return
	var packed := PackedVector2Array()
	for p in _polygon_points:
		packed.append(Vector2(p))
	document.push_undo_snapshot()
	document.draw_polygon_shape(packed, primary_color, brush_size, _effective_shape_style(), secondary_color)
	_polygon_points.clear()
	refresh_texture()
	document_modified.emit()


func _apply_freehand(from: Vector2i, to: Vector2i) -> void:
	match active_tool:
		Tool.PENCIL:
			document.draw_pencil_stroke(from, to, primary_color, brush_size)
		Tool.BRUSH:
			document.draw_brush_stroke(from, to, primary_color, brush_size)
		Tool.ERASER:
			document.erase_stroke(from, to, brush_size)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#10141D"))
	if document == null:
		return

	var canvas_rect := Rect2(pan_offset, Vector2(document.width * zoom, document.height * zoom))

	# Schachbrettmuster für Transparenz
	var cell := maxf(10.0, 14.0 * zoom)
	var cols := int(ceil(canvas_rect.size.x / cell))
	var rows := int(ceil(canvas_rect.size.y / cell))
	for ry in range(rows):
		for rx in range(cols):
			var c := Color("#2B3242") if ((rx + ry) % 2 == 0) else Color("#202633")
			var px := canvas_rect.position.x + rx * cell
			var py := canvas_rect.position.y + ry * cell
			var cw := minf(cell, canvas_rect.end.x - px)
			var ch := minf(cell, canvas_rect.end.y - py)
			if cw > 0 and ch > 0:
				draw_rect(Rect2(px, py, cw, ch), c)

	if _preview_texture != null:
		draw_texture_rect(_preview_texture, canvas_rect, false)

	# Live-Vorschau beim Verschieben einer Ebene
	if _is_dragging and active_tool == Tool.MOVE_LAYER and _active_layer_drag_tex != null:
		var delta_screen := Vector2(_current_px - _drag_start_px) * zoom
		var shifted_rect := Rect2(canvas_rect.position + delta_screen, canvas_rect.size)
		draw_texture_rect(_active_layer_drag_tex, shifted_rect, false, Color(1, 1, 1, 0.85))
		draw_rect(shifted_rect, Color("#38BDF8"), false, 2.0)

	draw_rect(canvas_rect, Color("#64748B"), false, 1.5)

	# Aktive Auswahl anzeigen
	if document.selection_rect.size.x > 0 and document.selection_rect.size.y > 0:
		var sel_screen := Rect2(
			pan_offset + Vector2(document.selection_rect.position) * zoom,
			Vector2(document.selection_rect.size) * zoom
		)
		draw_rect(sel_screen, Color(0.22, 0.74, 0.97, 0.16), true)
		draw_rect(sel_screen, Color("#38BDF8"), false, 2.0)

	# ECHTE LIVE-VORSCHAU beim Ziehen jeder einzelnen Form (kein Rahmenkästchen!)
	if _is_dragging:
		_draw_live_shape_preview()

	# Live-Vorschau beim Zeichnen eines freien Polygons
	if active_tool == Tool.POLYGON and not _polygon_points.is_empty():
		var poly_screen := PackedVector2Array()
		for pt in _polygon_points:
			poly_screen.append(pixel_to_screen(Vector2(pt)))
		poly_screen.append(pixel_to_screen(Vector2(_current_px)))
		_draw_screen_polygon_preview(poly_screen, false)
		for pt in _polygon_points:
			draw_circle(pixel_to_screen(Vector2(pt)), 4.5, Color("#FBBF24"))


func _draw_live_shape_preview() -> void:
	var end_px := PaintDocument.constrain_square_end(_drag_start_px, _current_px) if (_shift_held and active_tool in [Tool.RECT, Tool.ROUNDED_RECT, Tool.ELLIPSE]) else _current_px
	match active_tool:
		Tool.SELECT:
			var s0 := pixel_to_screen(Vector2(_drag_start_px))
			var s1 := pixel_to_screen(Vector2(_current_px))
			var r := Rect2(s0, s1 - s0).abs()
			draw_rect(r, Color(0.22, 0.74, 0.97, 0.16), true)
			draw_rect(r, Color("#38BDF8"), false, 2.0)
		Tool.LINE:
			var s0 := pixel_to_screen(Vector2(_drag_start_px))
			var s1 := pixel_to_screen(Vector2(_current_px))
			draw_line(s0, s1, primary_color, maxf(1.5, float(brush_size) * zoom))
		Tool.ARROW:
			_draw_pixel_poly_live(PaintDocument.build_arrow_points(_drag_start_px, _current_px, maxf(6.0, float(brush_size) * 2.2)))
		Tool.RECT:
			_draw_pixel_poly_live(PaintDocument.build_rect_points(_drag_start_px, end_px))
		Tool.ROUNDED_RECT:
			_draw_pixel_poly_live(PaintDocument.build_rounded_rect_points(_drag_start_px, end_px))
		Tool.ELLIPSE:
			_draw_pixel_poly_live(PaintDocument.build_ellipse_points(_drag_start_px, _current_px, _shift_held))
		Tool.CIRCLE:
			_draw_pixel_poly_live(PaintDocument.build_ellipse_points(_drag_start_px, _current_px, true))
		Tool.TRIANGLE:
			_draw_pixel_poly_live(PaintDocument.build_triangle_points(_drag_start_px, _current_px))
		Tool.STAR:
			_draw_pixel_poly_live(PaintDocument.build_star_points(_drag_start_px, _current_px, 5))


func _draw_pixel_poly_live(pixel_pts: PackedVector2Array) -> void:
	if pixel_pts.size() < 2:
		return
	var screen_pts := PackedVector2Array()
	for p in pixel_pts:
		screen_pts.append(pixel_to_screen(p))
	_draw_screen_polygon_preview(screen_pts, true)


func _draw_screen_polygon_preview(screen_pts: PackedVector2Array, closed: bool) -> void:
	if screen_pts.size() < 2:
		return
	var st := _effective_shape_style()
	if (st == PaintDocument.SHAPE_FILLED or st == PaintDocument.SHAPE_OUTLINE_AND_FILL) and screen_pts.size() >= 3:
		var fc := primary_color if st == PaintDocument.SHAPE_FILLED else secondary_color
		draw_colored_polygon(screen_pts, Color(fc.r, fc.g, fc.b, fc.a * 0.82))
	if st == PaintDocument.SHAPE_OUTLINE or st == PaintDocument.SHAPE_OUTLINE_AND_FILL or not closed:
		var line_pts := screen_pts.duplicate()
		if closed:
			line_pts.append(screen_pts[0])
		draw_polyline(line_pts, primary_color, maxf(1.5, float(brush_size) * zoom), true)
