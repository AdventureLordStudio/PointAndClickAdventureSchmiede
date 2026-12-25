class_name PaintDocument
extends RefCounted

## Datenmodell & Zeichenlogik für den integrierten Ebenen-Zeicheneditor.
## Unterstützt Ebenen mit individueller Transparenz, alle geforderten Werkzeuge
## (Stift, Pinsel, Radierer, Füllen, Linie, Rechteck, Ellipse, Auswahl, Pipette, Text),
## Rückgängig/Wiederholen sowie PNG-Export und mehrschichtiges Speichern (.pncpaint.json).

const MAX_UNDO_STEPS := 25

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
	var img := get_active_image()
	if img == null:
		return
	var x0 := clampi(mini(p0.x, p1.x), 0, width - 1)
	var y0 := clampi(mini(p0.y, p1.y), 0, height - 1)
	var x1 := clampi(maxi(p0.x, p1.x), 0, width - 1)
	var y1 := clampi(maxi(p0.y, p1.y), 0, height - 1)
	if filled:
		for y in range(y0, y1 + 1):
			for x in range(x0, x1 + 1):
				_blend_pixel(img, x, y, color)
	else:
		var thickness := maxi(1, size)
		_stroke_segment(img, Vector2i(x0, y0), Vector2i(x1, y0), color, thickness, false, false)
		_stroke_segment(img, Vector2i(x1, y0), Vector2i(x1, y1), color, thickness, false, false)
		_stroke_segment(img, Vector2i(x1, y1), Vector2i(x0, y1), color, thickness, false, false)
		_stroke_segment(img, Vector2i(x0, y1), Vector2i(x0, y0), color, thickness, false, false)


func draw_ellipse_shape(p0: Vector2i, p1: Vector2i, color: Color, size: int = 2, filled: bool = false) -> void:
	var img := get_active_image()
	if img == null:
		return
	var x0 := mini(p0.x, p1.x)
	var y0 := mini(p0.y, p1.y)
	var x1 := maxi(p0.x, p1.x)
	var y1 := maxi(p0.y, p1.y)
	var rx := maxf(1.0, float(x1 - x0) * 0.5)
	var ry := maxf(1.0, float(y1 - y0) * 0.5)
	var cx := float(x0) + rx
	var cy := float(y0) + ry
	var min_x := clampi(x0, 0, width - 1)
	var max_x := clampi(x1, 0, width - 1)
	var min_y := clampi(y0, 0, height - 1)
	var max_y := clampi(y1, 0, height - 1)

	if filled:
		for y in range(min_y, max_y + 1):
			var dy := (float(y) - cy) / ry
			for x in range(min_x, max_x + 1):
				var dx := (float(x) - cx) / rx
				if dx * dx + dy * dy <= 1.0:
					_blend_pixel(img, x, y, color)
	else:
		var steps := maxi(32, int(2.0 * PI * maxf(rx, ry)))
		var prev := Vector2i(int(round(cx + rx)), int(round(cy)))
		for i in range(1, steps + 1):
			var angle := (float(i) / float(steps)) * TAU
			var cur := Vector2i(int(round(cx + cos(angle) * rx)), int(round(cy + sin(angle) * ry)))
			_stroke_segment(img, prev, cur, color, maxi(1, size), false, false)
			prev = cur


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
