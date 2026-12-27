class_name SpritePreviewCanvas
extends Control

## Interaktive Schachbrett-Vorschau für „Charakter- & Item-Korrektur 1.0“:
## - Modus „Vorher + Rahmen“: Grüner Zuschnitt-Rahmen mit 8 ziehbaren Griffen (4 Ecken + 4 Kanten)
##   und gut sichtbarer oranger Bodenlinie (Wegpunkt-Linie) an der Unterkante.
## - Modus „Fertiges Ergebnis (Nachher)“: Zeigt exakt das fertige korrigierte Bild auf der Bodenlinie.
## - Zauberstab-Werkzeug: Klick auf eine geschlossene Innenfläche (z. B. Weiß zwischen Beinen) macht sie transparent.

signal crop_rect_changed(new_rect: Rect2i)
signal magic_wand_clicked(pixel_pos: Vector2i)

enum CanvasTool {
	CROP_HANDLES = 0,
	MAGIC_WAND = 1,
}

enum DragHandle {
	NONE = 0,
	LEFT = 1,
	RIGHT = 2,
	TOP = 3,
	BOTTOM = 4,
	TOP_LEFT = 5,
	TOP_RIGHT = 6,
	BOTTOM_LEFT = 7,
	BOTTOM_RIGHT = 8,
	MOVE_BOX = 9,
}

var work_image: Image = null
var preview_result_image: Image = null
var _work_tex: ImageTexture = null
var _result_tex: ImageTexture = null

var crop_rect: Rect2i = Rect2i()
var show_after_result: bool = false
var show_ground_line: bool = true
var active_tool: int = CanvasTool.CROP_HANDLES

var zoom: float = 2.0
var pan_offset: Vector2 = Vector2.ZERO
var _auto_fit_pending: bool = true

var _drag_handle: int = DragHandle.NONE
var _drag_start_px: Vector2 = Vector2.ZERO
var _drag_orig_rect: Rect2i = Rect2i()
var _is_panning: bool = false
var _pan_last_mouse: Vector2 = Vector2.ZERO


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_on_resized)


func set_images(src_img: Image, result_img: Image, rect: Rect2i, reset_fit: bool = false) -> void:
	work_image = src_img
	preview_result_image = result_img
	crop_rect = rect
	_work_tex = ImageTexture.create_from_image(work_image) if (work_image != null and not work_image.is_empty()) else null
	_result_tex = ImageTexture.create_from_image(preview_result_image) if (preview_result_image != null and not preview_result_image.is_empty()) else null
	if reset_fit:
		fit_view()
	else:
		queue_redraw()


func set_crop_rect_external(rect: Rect2i) -> void:
	crop_rect = rect
	queue_redraw()


func fit_view() -> void:
	var active_img := preview_result_image if show_after_result else work_image
	if active_img == null or active_img.is_empty() or size.x < 40.0 or size.y < 40.0:
		_auto_fit_pending = true
		queue_redraw()
		return
	var pad := 64.0
	var avail_w := maxf(40.0, size.x - pad)
	var avail_h := maxf(40.0, size.y - pad)
	var zx := avail_w / float(active_img.get_width())
	var zy := avail_h / float(active_img.get_height())
	zoom = clampf(minf(zx, zy), 0.25, 10.0)
	pan_offset = Vector2.ZERO
	_auto_fit_pending = false
	queue_redraw()


func zoom_by(factor: float) -> void:
	zoom = clampf(zoom * factor, 0.25, 14.0)
	queue_redraw()


func _on_resized() -> void:
	if _auto_fit_pending:
		fit_view()
	else:
		queue_redraw()


func _get_active_image() -> Image:
	return preview_result_image if show_after_result else work_image


func _get_image_origin() -> Vector2:
	var img := _get_active_image()
	if img == null or img.is_empty():
		return size * 0.5
	var draw_size := Vector2(img.get_width(), img.get_height()) * zoom
	return (size - draw_size) * 0.5 + pan_offset


func _screen_to_pixel(screen_pos: Vector2) -> Vector2:
	var origin := _get_image_origin()
	return (screen_pos - origin) / maxf(0.001, zoom)


func _pixel_to_screen(px: Vector2) -> Vector2:
	return _get_image_origin() + px * zoom


func _hit_test_handle(screen_pos: Vector2) -> int:
	if show_after_result or work_image == null or work_image.is_empty():
		return DragHandle.NONE
	var tl := _pixel_to_screen(Vector2(crop_rect.position))
	var br := _pixel_to_screen(Vector2(crop_rect.position + crop_rect.size))
	var tr := Vector2(br.x, tl.y)
	var bl := Vector2(tl.x, br.y)
	var r := 11.0

	if screen_pos.distance_to(tl) <= r:
		return DragHandle.TOP_LEFT
	if screen_pos.distance_to(tr) <= r:
		return DragHandle.TOP_RIGHT
	if screen_pos.distance_to(bl) <= r:
		return DragHandle.BOTTOM_LEFT
	if screen_pos.distance_to(br) <= r:
		return DragHandle.BOTTOM_RIGHT

	var edge_tol := 9.0
	if absf(screen_pos.x - tl.x) <= edge_tol and screen_pos.y >= tl.y - r and screen_pos.y <= br.y + r:
		return DragHandle.LEFT
	if absf(screen_pos.x - br.x) <= edge_tol and screen_pos.y >= tl.y - r and screen_pos.y <= br.y + r:
		return DragHandle.RIGHT
	if absf(screen_pos.y - tl.y) <= edge_tol and screen_pos.x >= tl.x - r and screen_pos.x <= br.x + r:
		return DragHandle.TOP
	if absf(screen_pos.y - br.y) <= edge_tol and screen_pos.x >= tl.x - r and screen_pos.x <= br.x + r:
		return DragHandle.BOTTOM

	var box := Rect2(tl, br - tl)
	if box.has_point(screen_pos):
		return DragHandle.MOVE_BOX
	return DragHandle.NONE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			zoom_by(1.18)
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			zoom_by(1.0 / 1.18)
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT:
			_is_panning = mb.pressed
			_pan_last_mouse = mb.position
			accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if not show_after_result and work_image != null and not work_image.is_empty():
					if active_tool == CanvasTool.MAGIC_WAND:
						var p := _screen_to_pixel(mb.position)
						var ip := Vector2i(int(floorf(p.x)), int(floorf(p.y)))
						if ip.x >= 0 and ip.x < work_image.get_width() and ip.y >= 0 and ip.y < work_image.get_height():
							magic_wand_clicked.emit(ip)
						accept_event()
						return
					_drag_handle = _hit_test_handle(mb.position)
					if _drag_handle != DragHandle.NONE:
						_drag_start_px = _screen_to_pixel(mb.position)
						_drag_orig_rect = crop_rect
						accept_event()
						return
			else:
				_drag_handle = DragHandle.NONE
				accept_event()
				return

	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _is_panning:
			pan_offset += mm.position - _pan_last_mouse
			_pan_last_mouse = mm.position
			queue_redraw()
			accept_event()
			return
		if _drag_handle != DragHandle.NONE and work_image != null and not work_image.is_empty():
			_apply_drag(mm.position)
			accept_event()
			return
		_update_hover_cursor(mm.position)


func _update_hover_cursor(pos: Vector2) -> void:
	if show_after_result or work_image == null:
		mouse_default_cursor_shape = Control.CURSOR_ARROW
		return
	if active_tool == CanvasTool.MAGIC_WAND:
		mouse_default_cursor_shape = Control.CURSOR_CROSS
		return
	var h := _hit_test_handle(pos)
	match h:
		DragHandle.LEFT, DragHandle.RIGHT:
			mouse_default_cursor_shape = Control.CURSOR_HSIZE
		DragHandle.TOP, DragHandle.BOTTOM:
			mouse_default_cursor_shape = Control.CURSOR_VSIZE
		DragHandle.TOP_LEFT, DragHandle.BOTTOM_RIGHT:
			mouse_default_cursor_shape = Control.CURSOR_FDIAGSIZE
		DragHandle.TOP_RIGHT, DragHandle.BOTTOM_LEFT:
			mouse_default_cursor_shape = Control.CURSOR_BDIAGSIZE
		DragHandle.MOVE_BOX:
			mouse_default_cursor_shape = Control.CURSOR_MOVE
		_:
			mouse_default_cursor_shape = Control.CURSOR_ARROW


func _apply_drag(screen_pos: Vector2) -> void:
	var cur_px := _screen_to_pixel(screen_pos)
	var delta := Vector2i(int(roundf(cur_px.x - _drag_start_px.x)), int(roundf(cur_px.y - _drag_start_px.y)))
	var w := work_image.get_width()
	var h := work_image.get_height()

	var l := _drag_orig_rect.position.x
	var t := _drag_orig_rect.position.y
	var r := _drag_orig_rect.position.x + _drag_orig_rect.size.x
	var b := _drag_orig_rect.position.y + _drag_orig_rect.size.y

	match _drag_handle:
		DragHandle.LEFT:
			l = clampi(l + delta.x, 0, r - 1)
		DragHandle.RIGHT:
			r = clampi(r + delta.x, l + 1, w)
		DragHandle.TOP:
			t = clampi(t + delta.y, 0, b - 1)
		DragHandle.BOTTOM:
			b = clampi(b + delta.y, t + 1, h)
		DragHandle.TOP_LEFT:
			l = clampi(l + delta.x, 0, r - 1)
			t = clampi(t + delta.y, 0, b - 1)
		DragHandle.TOP_RIGHT:
			r = clampi(r + delta.x, l + 1, w)
			t = clampi(t + delta.y, 0, b - 1)
		DragHandle.BOTTOM_LEFT:
			l = clampi(l + delta.x, 0, r - 1)
			b = clampi(b + delta.y, t + 1, h)
		DragHandle.BOTTOM_RIGHT:
			r = clampi(r + delta.x, l + 1, w)
			b = clampi(b + delta.y, t + 1, h)
		DragHandle.MOVE_BOX:
			var bw := r - l
			var bh := b - t
			l = clampi(l + delta.x, 0, w - bw)
			t = clampi(t + delta.y, 0, h - bh)
			r = l + bw
			b = t + bh

	var next_rect := Rect2i(l, t, maxi(1, r - l), maxi(1, b - t))
	if next_rect != crop_rect:
		crop_rect = next_rect
		crop_rect_changed.emit(crop_rect)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#111827"), true)
	var font := ThemeDB.fallback_font
	var active_img := _get_active_image()
	var active_tex := _result_tex if show_after_result else _work_tex

	if active_img == null or active_img.is_empty() or active_tex == null:
		draw_string(
			font,
			Vector2(20, size.y * 0.5 - 10),
			"Noch kein Bild geladen.",
			HORIZONTAL_ALIGNMENT_CENTER,
			size.x - 40,
			16,
			Color("#CBD5E1")
		)
		draw_string(
			font,
			Vector2(20, size.y * 0.5 + 16),
			"Klicke oben auf „Bilder öffnen (GIF/PNG) …“ oder „Ganzen Ordner laden …“.",
			HORIZONTAL_ALIGNMENT_CENTER,
			size.x - 40,
			13,
			Color("#94A3B8")
		)
		return

	var origin := _get_image_origin()
	var draw_size := Vector2(active_img.get_width(), active_img.get_height()) * zoom
	var img_rect := Rect2(origin, draw_size)

	# Schachbrett-Hintergrund exakt unter dem Bild
	var tile := 12.0
	var cols := int(ceilf(draw_size.x / tile))
	var rows := int(ceilf(draw_size.y / tile))
	for ry in range(rows):
		for rx in range(cols):
			var c := Color("#2B3544") if ((rx + ry) % 2 == 0) else Color("#1F2733")
			var tx := origin.x + rx * tile
			var ty := origin.y + ry * tile
			var tw := minf(tile, origin.x + draw_size.x - tx)
			var th := minf(tile, origin.y + draw_size.y - ty)
			if tw > 0.0 and th > 0.0:
				draw_rect(Rect2(tx, ty, tw, th), c, true)

	# Bild scharf ohne Weichzeichner zeichnen (ideal für Pixel- & Comic-Sprites)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_texture_rect(active_tex, img_rect, false)
	draw_rect(img_rect, Color("#475569"), false, 1.5)

	if show_after_result:
		# Nachher-Ansicht: Zeigt die orange Bodenlinie direkt an der Unterkante des Ergebnisses!
		if show_ground_line:
			var gy := img_rect.position.y + img_rect.size.y
			draw_line(Vector2(img_rect.position.x - 28.0, gy), Vector2(img_rect.position.x + img_rect.size.x + 28.0, gy), Color("#F59E0B"), 3.0)
			var cx := img_rect.position.x + img_rect.size.x * 0.5
			draw_colored_polygon(PackedVector2Array([Vector2(cx, gy), Vector2(cx - 7.0, gy + 11.0), Vector2(cx + 7.0, gy + 11.0)]), Color("#F59E0B"))
			draw_string(font, Vector2(img_rect.position.x - 30.0, gy + 26.0), "Bodenlinie / Wegpunkt (0 px Abstand)", HORIZONTAL_ALIGNMENT_CENTER, img_rect.size.x + 60.0, 12, Color("#FCD34D"))
		return

	# Vorher-Ansicht: Bereich außerhalb des Zuschnitt-Rahmens abdunkeln
	var ctl := _pixel_to_screen(Vector2(crop_rect.position))
	var cbr := _pixel_to_screen(Vector2(crop_rect.position + crop_rect.size))
	var crect := Rect2(ctl, cbr - ctl)
	var shade := Color(0.03, 0.05, 0.09, 0.62)

	# Oben, Unten, Links, Rechts abdecken
	if ctl.y > img_rect.position.y:
		draw_rect(Rect2(img_rect.position.x, img_rect.position.y, img_rect.size.x, ctl.y - img_rect.position.y), shade, true)
	if cbr.y < img_rect.position.y + img_rect.size.y:
		draw_rect(Rect2(img_rect.position.x, cbr.y, img_rect.size.x, img_rect.position.y + img_rect.size.y - cbr.y), shade, true)
	if ctl.x > img_rect.position.x:
		draw_rect(Rect2(img_rect.position.x, ctl.y, ctl.x - img_rect.position.x, crect.size.y), shade, true)
	if cbr.x < img_rect.position.x + img_rect.size.x:
		draw_rect(Rect2(cbr.x, ctl.y, img_rect.position.x + img_rect.size.x - cbr.x, crect.size.y), shade, true)

	# Grüner Zuschnitt-Rahmen
	draw_rect(crect, Color("#22C55E"), false, 2.2)

	# Orange Bodenlinie / Wegpunkt-Marker an der unteren Zuschnitt-Kante
	if show_ground_line:
		draw_line(Vector2(ctl.x - 24.0, cbr.y), Vector2(cbr.x + 24.0, cbr.y), Color("#F59E0B"), 3.0)
		var foot_x := (ctl.x + cbr.x) * 0.5
		draw_colored_polygon(PackedVector2Array([Vector2(foot_x, cbr.y), Vector2(foot_x - 6.0, cbr.y + 10.0), Vector2(foot_x + 6.0, cbr.y + 10.0)]), Color("#F59E0B"))

	# 8 Griffe (4 Ecken + 4 Seitenmitten)
	if active_tool == CanvasTool.CROP_HANDLES:
		var handles: Array[Vector2] = [
			ctl, Vector2(cbr.x, ctl.y), Vector2(ctl.x, cbr.y), cbr,
			Vector2((ctl.x + cbr.x) * 0.5, ctl.y),
			Vector2((ctl.x + cbr.x) * 0.5, cbr.y),
			Vector2(ctl.x, (ctl.y + cbr.y) * 0.5),
			Vector2(cbr.x, (ctl.y + cbr.y) * 0.5),
		]
		for hp in handles:
			draw_rect(Rect2(hp - Vector2(5, 5), Vector2(10, 10)), Color("#22C55E"), true)
			draw_rect(Rect2(hp - Vector2(5, 5), Vector2(10, 10)), Color("#0F172A"), false, 1.5)
