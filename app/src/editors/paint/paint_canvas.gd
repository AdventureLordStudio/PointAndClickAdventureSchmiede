class_name PaintCanvas
extends Control

## Interaktive Zeichenfläche mit Zoom, Panning, Schachbrett-Transparenz und Live-Formvorschau.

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
	LINE,
	RECT,
	ELLIPSE,
	SELECT,
	EYEDROPPER,
	TEXT,
	PAN,
}

var document: PaintDocument = null
var active_tool: int = Tool.BRUSH
var primary_color: Color = Color("#F59E0B")
var brush_size: int = 6
var shape_filled: bool = false
var zoom: float = 1.0
var pan_offset: Vector2 = Vector2(24, 24)

var _preview_texture: ImageTexture = null
var _is_dragging: bool = false
var _is_panning: bool = false
var _drag_start_px: Vector2i = Vector2i.ZERO
var _last_px: Vector2i = Vector2i.ZERO
var _current_px: Vector2i = Vector2i.ZERO
var _pan_start_mouse: Vector2 = Vector2.ZERO
var _pan_start_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_document(doc: PaintDocument) -> void:
	document = doc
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


func _gui_input(event: InputEvent) -> void:
	if document == null:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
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

		if mb.button_index == MOUSE_BUTTON_LEFT:
			var px := screen_to_pixel(mb.position)
			if mb.pressed:
				_begin_tool_at(px)
			else:
				_end_tool_at(px)
			accept_event()
			return

	elif event is InputEventMouseMotion:
		var mm: InputEventMouseMotion = event
		if _is_panning:
			pan_offset = _pan_start_offset + (mm.position - _pan_start_mouse)
			queue_redraw()
			return
		var px := screen_to_pixel(mm.position)
		_current_px = px
		cursor_moved.emit(px)
		if _is_dragging:
			_continue_tool_at(px)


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
		Tool.LINE, Tool.RECT, Tool.ELLIPSE, Tool.SELECT:
			_is_dragging = true
			queue_redraw()


func _continue_tool_at(px: Vector2i) -> void:
	match active_tool:
		Tool.PENCIL, Tool.BRUSH, Tool.ERASER:
			_apply_freehand(_last_px, px)
			_last_px = px
			refresh_texture()
		Tool.LINE, Tool.RECT, Tool.ELLIPSE, Tool.SELECT:
			queue_redraw()


func _end_tool_at(px: Vector2i) -> void:
	if not _is_dragging:
		return
	_is_dragging = false

	match active_tool:
		Tool.PENCIL, Tool.BRUSH, Tool.ERASER:
			document_modified.emit()
		Tool.LINE:
			document.push_undo_snapshot()
			document.draw_line(_drag_start_px, px, primary_color, brush_size)
			refresh_texture()
			document_modified.emit()
		Tool.RECT:
			document.push_undo_snapshot()
			document.draw_rect_shape(_drag_start_px, px, primary_color, brush_size, shape_filled)
			refresh_texture()
			document_modified.emit()
		Tool.ELLIPSE:
			document.push_undo_snapshot()
			document.draw_ellipse_shape(_drag_start_px, px, primary_color, brush_size, shape_filled)
			refresh_texture()
			document_modified.emit()
		Tool.SELECT:
			document.set_selection(_drag_start_px, px)
			queue_redraw()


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
	var cell := maxf(8.0, 12.0 * zoom)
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

	draw_rect(canvas_rect, Color("#64748B"), false, 1.5)

	# Aktive Auswahl anzeigen
	if document.selection_rect.size.x > 0 and document.selection_rect.size.y > 0:
		var sel_screen := Rect2(
			pan_offset + Vector2(document.selection_rect.position) * zoom,
			Vector2(document.selection_rect.size) * zoom
		)
		draw_rect(sel_screen, Color(0.22, 0.74, 0.97, 0.16), true)
		draw_rect(sel_screen, Color("#38BDF8"), false, 2.0)

	# Live-Vorschau beim Ziehen von Linie / Rechteck / Ellipse / Auswahl
	if _is_dragging and active_tool in [Tool.LINE, Tool.RECT, Tool.ELLIPSE, Tool.SELECT]:
		var s0 := pan_offset + Vector2(_drag_start_px) * zoom
		var s1 := pan_offset + Vector2(_current_px) * zoom
		var preview_color := Color("#38BDF8") if active_tool == Tool.SELECT else primary_color
		if active_tool == Tool.LINE:
			draw_line(s0, s1, preview_color, maxf(1.5, brush_size * zoom * 0.5))
		else:
			var r := Rect2(Vector2(minf(s0.x, s1.x), minf(s0.y, s1.y)), Vector2(absf(s1.x - s0.x), absf(s1.y - s0.y)))
			draw_rect(r, preview_color, false, 2.0)
