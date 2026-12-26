class_name PaintDocument
extends RefCounted

## Datenmodell & Zeichenlogik für den integrierten Ebenen-Zeicheneditor.
## Unterstützt Ebenen mit individueller Transparenz, alle geforderten Werkzeuge
## (Stift, Pinsel, Radierer, Füllen, Linie, Rechteck, Ellipse, Auswahl, Pipette, Text),
## Rückgängig/Wiederholen sowie PNG-Export und mehrschichtiges Speichern (.pncpaint.json).

const MAX_UNDO_STEPS := 60
const SHAPE_OUTLINE := 0
const SHAPE_FILLED := 1
const SHAPE_OUTLINE_AND_FILL := 2

var width: int = 1024
var height: int = 768
var layers: Array[Dictionary] = []
var active_layer_index: int = 0
var selection_rect: Rect2i = Rect2i()
var clipboard_image: Image = null

var _undo_stack: Array[Dictionary] = []
var _redo_stack: Array[Dictionary] = []


func _init(w: int = 1024, h: int = 768, with_default_adventure_layers: bool = false) -> void:
	reset(w, h, with_default_adventure_layers)


func reset(w: int, h: int, with_default_adventure_layers: bool = false) -> void:
	width = clampi(w, 16, 4096)
	height = clampi(h, 16, 4096)
	layers.clear()
	selection_rect = Rect2i()
	_undo_stack.clear()
	_redo_stack.clear()

	if with_default_adventure_layers:
		add_layer("Hintergrund", Color(0, 0, 0, 0), false)
		add_layer("Möbel", Color(0, 0, 0, 0), false)
		add_layer("Gegenstände", Color(0, 0, 0, 0), false)
		add_layer("Figur", Color(0, 0, 0, 0), false)
		add_layer("Vordergrund", Color(0, 0, 0, 0), false)
		active_layer_index = 0
	else:
		add_layer("Hintergrund", Color(0, 0, 0, 0), false)
		active_layer_index = 0


func add_layer(layer_name: String, fill_color: Color = Color(0, 0, 0, 0), record_undo: bool = true) -> int:
	if record_undo:
		push_undo_snapshot()
	var img := Image.create(width, height, false, Image.FORMAT_RGBA8)
	img.fill(fill_color)
	var layer := {
		"id": IdGenerator.generate("layer", layer_name),
		"name": layer_name.strip_edges() if not layer_name.strip_edges().is_empty() else "Ebene %d" % (layers.size() + 1),
		"visible": true,
		"opacity": 1.0,
		"image": img,
	}
	layers.append(layer)
	active_layer_index = layers.size() - 1
	return active_layer_index


func remove_layer(index: int) -> bool:
	if layers.size() <= 1 or index < 0 or index >= layers.size():
		return false
	push_undo_snapshot()
	layers.remove_at(index)
	active_layer_index = clampi(active_layer_index, 0, layers.size() - 1)
	return true


func rename_layer(index: int, new_name: String) -> void:
	if index < 0 or index >= layers.size():
		return
	var clean := new_name.strip_edges()
	if clean.is_empty():
		return
	push_undo_snapshot()
	layers[index]["name"] = clean


func set_layer_visible(index: int, visible: bool) -> void:
	if index < 0 or index >= layers.size():
		return
	layers[index]["visible"] = visible


func set_layer_opacity(index: int, opacity: float) -> void:
	if index < 0 or index >= layers.size():
		return
	layers[index]["opacity"] = clampf(opacity, 0.0, 1.0)


func move_layer(index: int, delta: int) -> bool:
	var target := index + delta
	if index < 0 or index >= layers.size() or target < 0 or target >= layers.size():
		return false
	push_undo_snapshot()
	var item := layers[index]
	layers.remove_at(index)
	layers.insert(target, item)
	active_layer_index = target
	return true


func get_active_layer() -> Dictionary:
	if layers.is_empty():
		return {}
	active_layer_index = clampi(active_layer_index, 0, layers.size() - 1)
	return layers[active_layer_index]


func get_active_image() -> Image:
	var layer := get_active_layer()
	return layer.get("image", null)


func import_image_as_layer(img: Image, layer_name: String, resize_canvas_if_empty: bool = false) -> int:
	if img == null or img.is_empty():
		return -1
	var rgba := img.duplicate()
	if rgba.get_format() != Image.FORMAT_RGBA8:
		rgba.convert(Image.FORMAT_RGBA8)

	if resize_canvas_if_empty:
		reset(rgba.get_width(), rgba.get_height(), false)
		layers[0]["name"] = layer_name if not layer_name.is_empty() else "Importiert"
		layers[0]["image"] = rgba
		active_layer_index = 0
		return 0

	var idx := add_layer(layer_name, Color(0, 0, 0, 0), true)
	var dest: Image = layers[idx]["image"]
	var copy_w := mini(rgba.get_width(), width)
	var copy_h := mini(rgba.get_height(), height)
	dest.blit_rect(rgba, Rect2i(0, 0, copy_w, copy_h), Vector2i.ZERO)
	return idx


# --- Rückgängig / Wiederholen ---

func push_undo_snapshot() -> void:
	_undo_stack.append(_capture_state())
	while _undo_stack.size() > MAX_UNDO_STEPS:
		_undo_stack.pop_front()
	_redo_stack.clear()


func can_undo() -> bool:
	return not _undo_stack.is_empty()


func can_redo() -> bool:
	return not _redo_stack.is_empty()


func undo() -> bool:
	if _undo_stack.is_empty():
		return false
	_redo_stack.append(_capture_state())
	var prev: Dictionary = _undo_stack.pop_back()
	_restore_state(prev)
	return true


func redo() -> bool:
	if _redo_stack.is_empty():
		return false
	_undo_stack.append(_capture_state())
	var next_state: Dictionary = _redo_stack.pop_back()
	_restore_state(next_state)
	return true


func _capture_state() -> Dictionary:
	var cloned_layers: Array[Dictionary] = []
	for layer in layers:
		var img: Image = layer["image"]
		cloned_layers.append({
			"id": layer["id"],
			"name": layer["name"],
			"visible": layer["visible"],
			"opacity": layer["opacity"],
			"image": img.duplicate(),
		})
	return {
		"width": width,
		"height": height,
		"active_layer_index": active_layer_index,
		"selection_rect": selection_rect,
		"layers": cloned_layers,
	}


func _restore_state(state: Dictionary) -> void:
	width = int(state["width"])
	height = int(state["height"])
	active_layer_index = int(state["active_layer_index"])
	selection_rect = state["selection_rect"]
	layers.clear()
	for layer in state["layers"]:
		layers.append({
			"id": layer["id"],
			"name": layer["name"],
			"visible": layer["visible"],
			"opacity": layer["opacity"],
			"image": layer["image"].duplicate(),
		})


# --- Zeichenwerkzeuge ---

func draw_pencil_stroke(from: Vector2i, to: Vector2i, color: Color, size: int = 2) -> void:
	var img := get_active_image()
	if img == null:
		return
	_stroke_segment(img, from, to, color, maxi(1, size), false, false)


func draw_brush_stroke(from: Vector2i, to: Vector2i, color: Color, size: int = 8) -> void:
	var img := get_active_image()
	if img == null:
		return
	_stroke_segment(img, from, to, color, maxi(2, size), true, false)


func erase_stroke(from: Vector2i, to: Vector2i, size: int = 12) -> void:
	var img := get_active_image()
	if img == null:
		return
	_stroke_segment(img, from, to, Color(0, 0, 0, 0), maxi(2, size), false, true)


func draw_line(p0: Vector2i, p1: Vector2i, color: Color, size: int = 3) -> void:
	var img := get_active_image()
	if img == null:
		return
	_stroke_segment(img, p0, p1, color, maxi(1, size), false, false)


func draw_rect_shape(p0: Vector2i, p1: Vector2i, color: Color, size: int = 2, filled: bool = false) -> void:
	draw_rect_shape_styled(p0, p1, color, size, SHAPE_FILLED if filled else SHAPE_OUTLINE, color)


func draw_rect_shape_styled(p0: Vector2i, p1: Vector2i, outline_color: Color, size: int = 2, style: int = SHAPE_OUTLINE, fill_color: Color = Color.WHITE) -> void:
	var pts := build_rect_points(p0, p1)
	draw_polygon_shape(pts, outline_color, size, style, fill_color)


func draw_rounded_rect_shape(p0: Vector2i, p1: Vector2i, outline_color: Color, size: int = 2, style: int = SHAPE_OUTLINE, fill_color: Color = Color.WHITE) -> void:
	var pts := build_rounded_rect_points(p0, p1)
	draw_polygon_shape(pts, outline_color, size, style, fill_color)


func draw_ellipse_shape(p0: Vector2i, p1: Vector2i, color: Color, size: int = 2, filled: bool = false) -> void:
	draw_ellipse_shape_styled(p0, p1, color, size, SHAPE_FILLED if filled else SHAPE_OUTLINE, color)


func draw_ellipse_shape_styled(p0: Vector2i, p1: Vector2i, outline_color: Color, size: int = 2, style: int = SHAPE_OUTLINE, fill_color: Color = Color.WHITE, force_circle: bool = false) -> void:
	var pts := build_ellipse_points(p0, p1, force_circle)
	draw_polygon_shape(pts, outline_color, size, style, fill_color)


func draw_circle_shape(p0: Vector2i, p1: Vector2i, outline_color: Color, size: int = 2, style: int = SHAPE_OUTLINE, fill_color: Color = Color.WHITE) -> void:
	draw_ellipse_shape_styled(p0, p1, outline_color, size, style, fill_color, true)


func draw_triangle_shape(p0: Vector2i, p1: Vector2i, outline_color: Color, size: int = 2, style: int = SHAPE_OUTLINE, fill_color: Color = Color.WHITE) -> void:
	var pts := build_triangle_points(p0, p1)
	draw_polygon_shape(pts, outline_color, size, style, fill_color)


func draw_star_shape(p0: Vector2i, p1: Vector2i, outline_color: Color, size: int = 2, style: int = SHAPE_OUTLINE, fill_color: Color = Color.WHITE) -> void:
	var pts := build_star_points(p0, p1, 5)
	draw_polygon_shape(pts, outline_color, size, style, fill_color)


func draw_arrow_shape(p0: Vector2i, p1: Vector2i, outline_color: Color, size: int = 3, style: int = SHAPE_FILLED, fill_color: Color = Color.WHITE) -> void:
	var pts := build_arrow_points(p0, p1, maxf(6.0, float(size) * 2.2))
	if pts.size() >= 3:
		draw_polygon_shape(pts, outline_color, maxi(1, size / 2), style, fill_color if style == SHAPE_OUTLINE_AND_FILL else outline_color)
	else:
		draw_line(p0, p1, outline_color, size)


func draw_polygon_shape(pts: PackedVector2Array, outline_color: Color, size: int = 2, style: int = SHAPE_OUTLINE, fill_color: Color = Color.WHITE) -> void:
	var img := get_active_image()
	if img == null or pts.size() < 2:
		return
	if (style == SHAPE_FILLED or style == SHAPE_OUTLINE_AND_FILL) and pts.size() >= 3:
		var fc := outline_color if style == SHAPE_FILLED else fill_color
		_fill_polygon_scanline(img, pts, fc)
	if style == SHAPE_OUTLINE or style == SHAPE_OUTLINE_AND_FILL:
		var thickness := maxi(1, size)
		for i in range(pts.size()):
			var a := Vector2i(int(round(pts[i].x)), int(round(pts[i].y)))
			var b := Vector2i(int(round(pts[(i + 1) % pts.size()].x)), int(round(pts[(i + 1) % pts.size()].y)))
			_stroke_segment(img, a, b, outline_color, thickness, false, false)


func move_active_layer(delta: Vector2i) -> bool:
	## Verschiebt die gesamte aktive Ebene frei um delta Pixel, ohne andere Ebenen zu verändern.
	var img := get_active_image()
	if img == null or delta == Vector2i.ZERO:
		return false
	var moved := Image.create(width, height, false, Image.FORMAT_RGBA8)
	moved.fill(Color(0, 0, 0, 0))
	moved.blend_rect(img, Rect2i(0, 0, width, height), delta)
	layers[active_layer_index]["image"] = moved
	return true


static func constrain_square_end(p0: Vector2i, p1: Vector2i) -> Vector2i:
	var dx := p1.x - p0.x
	var dy := p1.y - p0.y
	var side := maxi(absi(dx), absi(dy))
	return Vector2i(p0.x + (side if dx >= 0 else -side), p0.y + (side if dy >= 0 else -side))


static func build_rect_points(p0: Vector2i, p1: Vector2i) -> PackedVector2Array:
	var x0 := float(mini(p0.x, p1.x))
	var y0 := float(mini(p0.y, p1.y))
	var x1 := float(maxi(p0.x, p1.x))
	var y1 := float(maxi(p0.y, p1.y))
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])


static func build_rounded_rect_points(p0: Vector2i, p1: Vector2i, radius_ratio: float = 0.22) -> PackedVector2Array:
	var x0 := float(mini(p0.x, p1.x))
	var y0 := float(mini(p0.y, p1.y))
	var x1 := float(maxi(p0.x, p1.x))
	var y1 := float(maxi(p0.y, p1.y))
	var w := maxf(2.0, x1 - x0)
	var h := maxf(2.0, y1 - y0)
	var r := clampf(minf(w, h) * radius_ratio, 2.0, minf(w, h) * 0.45)
	var pts := PackedVector2Array()
	var corners := [
		[Vector2(x1 - r, y0 + r), -PI * 0.5, 0.0],
		[Vector2(x1 - r, y1 - r), 0.0, PI * 0.5],
		[Vector2(x0 + r, y1 - r), PI * 0.5, PI],
		[Vector2(x0 + r, y0 + r), PI, PI * 1.5],
	]
	for c in corners:
		var center: Vector2 = c[0]
		var a0: float = float(c[1])
		var a1: float = float(c[2])
		for s in range(7):
			var ang := lerpf(a0, a1, float(s) / 6.0)
			pts.append(center + Vector2(cos(ang), sin(ang)) * r)
	return pts


static func build_ellipse_points(p0: Vector2i, p1: Vector2i, force_circle: bool = false) -> PackedVector2Array:
	var ep1 := constrain_square_end(p0, p1) if force_circle else p1
	var x0 := float(mini(p0.x, ep1.x))
	var y0 := float(mini(p0.y, ep1.y))
	var x1 := float(maxi(p0.x, ep1.x))
	var y1 := float(maxi(p0.y, ep1.y))
	var rx := maxf(1.0, (x1 - x0) * 0.5)
	var ry := maxf(1.0, (y1 - y0) * 0.5)
	var cx := x0 + rx
	var cy := y0 + ry
	var steps := clampi(int(maxf(rx, ry) * 0.9), 28, 96)
	var pts := PackedVector2Array()
	for i in range(steps):
		var ang := (float(i) / float(steps)) * TAU
		pts.append(Vector2(cx + cos(ang) * rx, cy + sin(ang) * ry))
	return pts


static func build_triangle_points(p0: Vector2i, p1: Vector2i) -> PackedVector2Array:
	var x0 := float(mini(p0.x, p1.x))
	var y0 := float(mini(p0.y, p1.y))
	var x1 := float(maxi(p0.x, p1.x))
	var y1 := float(maxi(p0.y, p1.y))
	var mid_x := (x0 + x1) * 0.5
	if p1.y >= p0.y:
		return PackedVector2Array([Vector2(mid_x, y0), Vector2(x1, y1), Vector2(x0, y1)])
	return PackedVector2Array([Vector2(mid_x, y1), Vector2(x1, y0), Vector2(x0, y0)])


static func build_star_points(p0: Vector2i, p1: Vector2i, spikes: int = 5) -> PackedVector2Array:
	var x0 := float(mini(p0.x, p1.x))
	var y0 := float(mini(p0.y, p1.y))
	var x1 := float(maxi(p0.x, p1.x))
	var y1 := float(maxi(p0.y, p1.y))
	var rx := maxf(2.0, (x1 - x0) * 0.5)
	var ry := maxf(2.0, (y1 - y0) * 0.5)
	var cx := x0 + rx
	var cy := y0 + ry
	var pts := PackedVector2Array()
	var total := spikes * 2
	for i in range(total):
		var ang := -PI * 0.5 + (float(i) / float(total)) * TAU
		var mult := 1.0 if (i % 2 == 0) else 0.42
		pts.append(Vector2(cx + cos(ang) * rx * mult, cy + sin(ang) * ry * mult))
	return pts


static func build_arrow_points(p0: Vector2i, p1: Vector2i, shaft_width: float = 10.0) -> PackedVector2Array:
	var v0 := Vector2(p0)
	var v1 := Vector2(p1)
	var diff := v1 - v0
	var length := diff.length()
	if length < 4.0:
		return PackedVector2Array()
	var dir := diff / length
	var perp := Vector2(-dir.y, dir.x)
	var half_shaft := maxf(2.0, minf(shaft_width * 0.5, length * 0.18))
	var head_len := clampf(length * 0.34, half_shaft * 2.2, maxf(24.0, shaft_width * 3.2))
	var head_half := maxf(half_shaft * 2.3, 10.0)
	var neck := v1 - dir * head_len
	return PackedVector2Array([
		v0 + perp * half_shaft,
		neck + perp * half_shaft,
		neck + perp * head_half,
		v1,
		neck - perp * head_half,
		neck - perp * half_shaft,
		v0 - perp * half_shaft,
	])


func _fill_polygon_scanline(img: Image, pts: PackedVector2Array, color: Color) -> void:
	var min_y := height - 1
	var max_y := 0
	for p in pts:
		min_y = mini(min_y, int(floor(p.y)))
		max_y = maxi(max_y, int(ceil(p.y)))
	min_y = clampi(min_y, 0, height - 1)
	max_y = clampi(max_y, 0, height - 1)
	var n := pts.size()
	for y in range(min_y, max_y + 1):
		var sy := float(y) + 0.5
		var nodes: Array[float] = []
		for i in range(n):
			var a := pts[i]
			var b := pts[(i + 1) % n]
			if (a.y <= sy and b.y > sy) or (b.y <= sy and a.y > sy):
				var ix := a.x + (sy - a.y) / (b.y - a.y) * (b.x - a.x)
				nodes.append(ix)
		nodes.sort()
		var k := 0
		while k + 1 < nodes.size():
			var x_start := clampi(int(ceil(nodes[k])), 0, width - 1)
			var x_end := clampi(int(floor(nodes[k + 1])), 0, width - 1)
			for x in range(x_start, x_end + 1):
				_blend_pixel(img, x, y, color)
			k += 2


func flood_fill(start: Vector2i, fill_color: Color, tolerance: float = 0.04) -> int:
	var img := get_active_image()
	if img == null:
		return 0
	if start.x < 0 or start.x >= width or start.y < 0 or start.y >= height:
		return 0
	var target := img.get_pixel(start.x, start.y)
	if _colors_similar(target, fill_color, 0.005):
		return 0

	var visited := PackedByteArray()
	visited.resize(width * height)
	var stack: Array[Vector2i] = [start]
	var filled_count := 0

	while not stack.is_empty():
		var pt: Vector2i = stack.pop_back()
		var idx := pt.y * width + pt.x
		if visited[idx] != 0:
			continue
		visited[idx] = 1
		if not _colors_similar(img.get_pixel(pt.x, pt.y), target, tolerance):
			continue
		img.set_pixel(pt.x, pt.y, fill_color)
		filled_count += 1
		if pt.x > 0 and visited[idx - 1] == 0:
			stack.append(Vector2i(pt.x - 1, pt.y))
		if pt.x + 1 < width and visited[idx + 1] == 0:
			stack.append(Vector2i(pt.x + 1, pt.y))
		if pt.y > 0 and visited[idx - width] == 0:
			stack.append(Vector2i(pt.x, pt.y - 1))
		if pt.y + 1 < height and visited[idx + width] == 0:
			stack.append(Vector2i(pt.x, pt.y + 1))
	return filled_count


func pick_color(pos: Vector2i) -> Color:
	if pos.x < 0 or pos.x >= width or pos.y < 0 or pos.y >= height:
		return Color.WHITE
	var comp := composite_image()
	return comp.get_pixel(pos.x, pos.y)


func stamp_text(pos: Vector2i, text: String, color: Color, pixel_scale: int = 3) -> void:
	var img := get_active_image()
	if img == null or text.is_empty():
		return
	PaintBitmapFont.draw_text_on_image(img, pos, text, color, pixel_scale)


# --- Auswahlwerkzeug ---

func set_selection(p0: Vector2i, p1: Vector2i) -> void:
	var x0 := clampi(mini(p0.x, p1.x), 0, width)
	var y0 := clampi(mini(p0.y, p1.y), 0, height)
	var x1 := clampi(maxi(p0.x, p1.x), 0, width)
	var y1 := clampi(maxi(p0.y, p1.y), 0, height)
	selection_rect = Rect2i(x0, y0, x1 - x0, y1 - y0)


func clear_selection() -> void:
	selection_rect = Rect2i()


func delete_selection() -> bool:
	var img := get_active_image()
	if img == null or selection_rect.size.x <= 0 or selection_rect.size.y <= 0:
		return false
	push_undo_snapshot()
	var clip := selection_rect.intersection(Rect2i(0, 0, width, height))
	for y in range(clip.position.y, clip.end.y):
		for x in range(clip.position.x, clip.end.x):
			img.set_pixel(x, y, Color(0, 0, 0, 0))
	return true


func copy_selection() -> bool:
	var img := get_active_image()
	if img == null or selection_rect.size.x <= 0 or selection_rect.size.y <= 0:
		return false
	var clip := selection_rect.intersection(Rect2i(0, 0, width, height))
	if clip.size.x <= 0 or clip.size.y <= 0:
		return false
	clipboard_image = img.get_region(clip)
	return true


func move_selection(delta: Vector2i) -> bool:
	var img := get_active_image()
	if img == null or selection_rect.size.x <= 0 or selection_rect.size.y <= 0:
		return false
	var clip := selection_rect.intersection(Rect2i(0, 0, width, height))
	if clip.size.x <= 0 or clip.size.y <= 0:
		return false
	push_undo_snapshot()
	var region := img.get_region(clip)
	for y in range(clip.position.y, clip.end.y):
		for x in range(clip.position.x, clip.end.x):
			img.set_pixel(x, y, Color(0, 0, 0, 0))
	var dest_pos := clip.position + delta
	img.blend_rect(region, Rect2i(Vector2i.ZERO, region.get_size()), dest_pos)
	selection_rect = Rect2i(dest_pos, clip.size).intersection(Rect2i(0, 0, width, height))
	return true


func paste_clipboard(pos: Vector2i) -> bool:
	var img := get_active_image()
	if img == null or clipboard_image == null or clipboard_image.is_empty():
		return false
	push_undo_snapshot()
	img.blend_rect(clipboard_image, Rect2i(Vector2i.ZERO, clipboard_image.get_size()), pos)
	selection_rect = Rect2i(pos, clipboard_image.get_size()).intersection(Rect2i(0, 0, width, height))
	return true


# --- Ebenen-Komposition & Export ---

func composite_image() -> Image:
	var result := Image.create(width, height, false, Image.FORMAT_RGBA8)
	result.fill(Color(0, 0, 0, 0))
	for layer in layers:
		if not bool(layer.get("visible", true)):
			continue
		var opacity := clampf(float(layer.get("opacity", 1.0)), 0.0, 1.0)
		if opacity <= 0.001:
			continue
		var src: Image = layer["image"]
		if opacity >= 0.999:
			result.blend_rect(src, Rect2i(0, 0, width, height), Vector2i.ZERO)
		else:
			_blend_image_with_opacity(result, src, opacity)
	return result


func export_png(abs_path: String) -> int:
	var comp := composite_image()
	return comp.save_png(abs_path)


func export_bmp_24(abs_path: String, force_1024x768: bool = false, bg_color: Color = Color(0.0, 0.0, 0.0, 1.0)) -> int:
	var comp := composite_image()
	if force_1024x768 and (comp.get_width() != 1024 or comp.get_height() != 768):
		comp.resize(1024, 768, Image.INTERPOLATE_LANCZOS)
	return GifAndBmpCodec.save_bmp_24(comp, abs_path, bg_color)


func save_layered_file(abs_path: String) -> Dictionary:
	var encoded_layers: Array = []
	for layer in layers:
		var img: Image = layer["image"]
		encoded_layers.append({
			"id": layer["id"],
			"name": layer["name"],
			"visible": layer["visible"],
			"opacity": layer["opacity"],
			"png_base64": Marshalls.raw_to_base64(img.save_png_to_buffer()),
		})
	var payload := {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"width": width,
		"height": height,
		"active_layer_index": active_layer_index,
		"layers": encoded_layers,
	}
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "Ebenen-Datei konnte nicht gespeichert werden: %s" % abs_path}
	f.store_string(JSON.stringify(payload, "\t"))
	f.flush()
	f.close()
	return {"ok": true, "error": ""}


func load_layered_file(abs_path: String) -> Dictionary:
	if not FileAccess.file_exists(abs_path):
		return {"ok": false, "error": "Datei nicht gefunden: %s" % abs_path}
	var f := FileAccess.open(abs_path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "Datei konnte nicht geöffnet werden."}
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY or not parsed.has("layers"):
		return {"ok": false, "error": "Ungültige Ebenen-Projektdatei."}

	width = clampi(int(parsed.get("width", 1024)), 16, 4096)
	height = clampi(int(parsed.get("height", 768)), 16, 4096)
	layers.clear()
	_undo_stack.clear()
	_redo_stack.clear()
	selection_rect = Rect2i()

	for entry in parsed["layers"]:
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var raw := Marshalls.base64_to_raw(str(entry.get("png_base64", "")))
		var img := Image.new()
		if img.load_png_from_buffer(raw) != OK:
			img = Image.create(width, height, false, Image.FORMAT_RGBA8)
			img.fill(Color(0, 0, 0, 0))
		elif img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
		layers.append({
			"id": str(entry.get("id", IdGenerator.generate("layer", "ebene"))),
			"name": str(entry.get("name", "Ebene")),
			"visible": bool(entry.get("visible", true)),
			"opacity": clampf(float(entry.get("opacity", 1.0)), 0.0, 1.0),
			"image": img,
		})

	if layers.is_empty():
		add_layer("Hintergrund", Color(0, 0, 0, 0), false)
	active_layer_index = clampi(int(parsed.get("active_layer_index", 0)), 0, layers.size() - 1)
	return {"ok": true, "error": ""}


# --- Interne Hilfsfunktionen ---

func _stroke_segment(img: Image, p0: Vector2i, p1: Vector2i, color: Color, diameter: int, soft: bool, erase: bool) -> void:
	var dist := Vector2(p0).distance_to(Vector2(p1))
	var step_px := maxf(1.0, float(diameter) * 0.25)
	var steps := maxi(1, int(ceil(dist / step_px)))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var cx := int(round(lerpf(float(p0.x), float(p1.x), t)))
		var cy := int(round(lerpf(float(p0.y), float(p1.y), t)))
		_stamp_disc(img, cx, cy, diameter, color, soft, erase)


func _stamp_disc(img: Image, cx: int, cy: int, diameter: int, color: Color, soft: bool, erase: bool) -> void:
	var r := float(diameter) * 0.5
	var ri := int(ceil(r))
	var min_x := clampi(cx - ri, 0, width - 1)
	var max_x := clampi(cx + ri, 0, width - 1)
	var min_y := clampi(cy - ri, 0, height - 1)
	var max_y := clampi(cy + ri, 0, height - 1)
	var r_sq := maxf(0.25, r * r)

	for y in range(min_y, max_y + 1):
		var dy := float(y - cy)
		for x in range(min_x, max_x + 1):
			var dx := float(x - cx)
			var d_sq := dx * dx + dy * dy
			if d_sq <= r_sq:
				if erase:
					img.set_pixel(x, y, Color(0, 0, 0, 0))
				elif soft and r > 1.2:
					var falloff := clampf(1.0 - sqrt(d_sq) / r, 0.0, 1.0)
					var soft_c := Color(color.r, color.g, color.b, color.a * (0.25 + 0.75 * falloff))
					_blend_pixel(img, x, y, soft_c)
				else:
					_blend_pixel(img, x, y, color)


func _blend_pixel(img: Image, x: int, y: int, src: Color) -> void:
	if src.a >= 0.999:
		img.set_pixel(x, y, src)
		return
	if src.a <= 0.001:
		return
	var dst := img.get_pixel(x, y)
	var out_a := src.a + dst.a * (1.0 - src.a)
	if out_a <= 0.0001:
		img.set_pixel(x, y, Color(0, 0, 0, 0))
		return
	var out_r := (src.r * src.a + dst.r * dst.a * (1.0 - src.a)) / out_a
	var out_g := (src.g * src.a + dst.g * dst.a * (1.0 - src.a)) / out_a
	var out_b := (src.b * src.a + dst.b * dst.a * (1.0 - src.a)) / out_a
	img.set_pixel(x, y, Color(out_r, out_g, out_b, out_a))


func _blend_image_with_opacity(dst: Image, src: Image, opacity: float) -> void:
	var w := mini(dst.get_width(), src.get_width())
	var h := mini(dst.get_height(), src.get_height())
	for y in range(h):
		for x in range(w):
			var sc := src.get_pixel(x, y)
			if sc.a <= 0.001:
				continue
			sc.a *= opacity
			_blend_pixel(dst, x, y, sc)


func _colors_similar(a: Color, b: Color, tolerance: float) -> bool:
	return (
		absf(a.r - b.r) <= tolerance
		and absf(a.g - b.g) <= tolerance
		and absf(a.b - b.b) <= tolerance
		and absf(a.a - b.a) <= tolerance
	)
