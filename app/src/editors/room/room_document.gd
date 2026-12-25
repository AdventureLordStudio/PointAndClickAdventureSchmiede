class_name RoomDocument
extends RefCounted

## Reine Datenlogik für den Szenen- & Raumeditor (Stufe 2).
## Verwaltet Räume, Hintergründe, Ebenen, platzierte Objekte, Z-Sortierung,
## Transparenz, Skalierung und Interaktionsflächen (Hotspots).

const OBJECT_CATEGORIES := [
	{"id": "furniture", "label": "Möbel / Dekoration"},
	{"id": "item", "label": "Gegenstand"},
	{"id": "foreground", "label": "Vordergrund (verdeckt Figur)"},
	{"id": "hotspot", "label": "Reine Interaktionsfläche"},
]


static func create_room_in_bundle(bundle: Dictionary, room_name: String, chapter_id: String = "") -> Dictionary:
	var rooms: Dictionary = bundle.get("rooms", {})
	var clean_name := room_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Neuer Raum %d" % (rooms.size() + 1)

	var target_chapter := chapter_id
	var chapters: Array = bundle.get("chapters", {}).get("chapters", [])
	if target_chapter.is_empty() and not chapters.is_empty():
		target_chapter = str(chapters[0].get("id", "chap_01"))
	if target_chapter.is_empty():
		target_chapter = "chap_01"

	var room_id := IdGenerator.generate("room", clean_name)
	var room := ProjectSchema.create_default_room(room_id, target_chapter, clean_name)
	rooms[room_id] = room
	bundle["rooms"] = rooms

	for chap in chapters:
		if str(chap.get("id", "")) == target_chapter:
			var rids: Array = chap.get("room_ids", [])
			if not rids.has(room_id):
				rids.append(room_id)
			chap["room_ids"] = rids
			break
	return room


static func delete_room_from_bundle(bundle: Dictionary, room_id: String) -> bool:
	var rooms: Dictionary = bundle.get("rooms", {})
	if rooms.size() <= 1 or not rooms.has(room_id):
		return false
	rooms.erase(room_id)

	var chapters: Array = bundle.get("chapters", {}).get("chapters", [])
	for chap in chapters:
		var rids: Array = chap.get("room_ids", [])
		rids.erase(room_id)
		if str(chap.get("start_room_id", "")) == room_id and not rids.is_empty():
			chap["start_room_id"] = str(rids[0])

	var project_dir := str(bundle.get("project_dir", ""))
	if not project_dir.is_empty():
		var file_path := project_dir.path_join("rooms/%s.json" % room_id)
		if FileAccess.file_exists(file_path):
			DirAccess.remove_absolute(file_path)
	return true


static func set_background(room: Dictionary, relative_image_path: String) -> void:
	room["background_image"] = relative_image_path


static func add_layer(room: Dictionary, layer_name: String, z_index: int = 15, opacity: float = 1.0) -> Dictionary:
	var layers: Array = room.get("layers", [])
	var layer := {
		"id": IdGenerator.generate("layer", layer_name),
		"name": layer_name.strip_edges() if not layer_name.strip_edges().is_empty() else "Ebene",
		"z_index": z_index,
		"opacity": clampf(opacity, 0.0, 1.0),
		"visible": true,
	}
	layers.append(layer)
	room["layers"] = layers
	return layer


static func add_object(
	room: Dictionary,
	obj_name: String,
	relative_image_path: String,
	position: Vector2 = Vector2(320, 260),
	category: String = "furniture",
	z_index: int = 10,
	opacity: float = 1.0,
	hotspot_size: Vector2 = Vector2(140, 100)
) -> Dictionary:
	var objects: Array = room.get("objects", [])
	var clean_name := obj_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Objekt %d" % (objects.size() + 1)

	var effective_z := z_index
	if category == "foreground" and effective_z < 20:
		effective_z = 25

	var obj := {
		"id": IdGenerator.generate("obj", clean_name),
		"name": clean_name,
		"category": category,
		"image": relative_image_path,
		"tooltip_text": clean_name,
		"only_in_variants": [],
		"state_images": [],
		"persist_state": true,
		"position": [position.x, position.y],
		"scale": [1.0, 1.0],
		"z_index": effective_z,
		"opacity": clampf(opacity, 0.0, 1.0),
		"visible_by_default": true,
		"hotspot_rect": [position.x, position.y, hotspot_size.x, hotspot_size.y] if category == "hotspot" else [],
		"interaction_polygon": [],
		"examine_mode": "normal",
		"auto_reveal_delay_sec": 1.5,
		"default_state": 0,
	}
	objects.append(obj)
	room["objects"] = objects
	return obj


static func find_object(room: Dictionary, obj_id: String) -> Dictionary:
	for obj in room.get("objects", []):
		if str(obj.get("id", "")) == obj_id:
			return obj
	return {}


static func remove_object(room: Dictionary, obj_id: String) -> bool:
	var objects: Array = room.get("objects", [])
	for i in range(objects.size()):
		if str(objects[i].get("id", "")) == obj_id:
			objects.remove_at(i)
			return true
	return false


static func move_object(room: Dictionary, obj_id: String, new_pos: Vector2) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	var old_pos := get_object_position(obj)
	var delta := new_pos - old_pos
	obj["position"] = [roundf(new_pos.x), roundf(new_pos.y)]
	# Falls eine Interaktionsfläche existiert, synchron mitverschieben
	var hr: Array = obj.get("hotspot_rect", [])
	if hr.size() == 4:
		obj["hotspot_rect"] = [roundf(float(hr[0]) + delta.x), roundf(float(hr[1]) + delta.y), float(hr[2]), float(hr[3])]
	return true


static func scale_object(room: Dictionary, obj_id: String, new_scale: Vector2) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	obj["scale"] = [clampf(new_scale.x, 0.05, 10.0), clampf(new_scale.y, 0.05, 10.0)]
	return true


static func set_object_z_index(room: Dictionary, obj_id: String, new_z: int) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	obj["z_index"] = clampi(new_z, -100, 1000)
	return true


static func set_object_opacity(room: Dictionary, obj_id: String, opacity: float) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	obj["opacity"] = clampf(opacity, 0.0, 1.0)
	return true


static func set_object_hotspot_rect(room: Dictionary, obj_id: String, rect: Rect2) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	var norm := rect.abs()
	obj["hotspot_rect"] = [roundf(norm.position.x), roundf(norm.position.y), roundf(norm.size.x), roundf(norm.size.y)]
	return true


static func get_object_position(obj: Dictionary) -> Vector2:
	var p: Array = obj.get("position", [0, 0])
	if p.size() >= 2:
		return Vector2(float(p[0]), float(p[1]))
	return Vector2.ZERO


static func get_object_scale(obj: Dictionary) -> Vector2:
	var s: Array = obj.get("scale", [1.0, 1.0])
	if s.size() >= 2:
		return Vector2(float(s[0]), float(s[1]))
	return Vector2.ONE


static func get_objects_sorted(room: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for obj in room.get("objects", []):
		if typeof(obj) == TYPE_DICTIONARY:
			result.append(obj)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("z_index", 0)) < int(b.get("z_index", 0))
	)
	return result


static func compute_fitted_background_rect(stage_size: Vector2, image_size: Vector2, aspect_mode: String = "keep_with_bars") -> Rect2:
	## Berechnet die verzerrungsfreie Darstellung eines Hintergrundbildes (z. B. 1024x768 in 1920x1080).
	if image_size.x <= 0 or image_size.y <= 0:
		return Rect2(Vector2.ZERO, stage_size)
	if aspect_mode == "expand_canvas":
		var scale_fill := maxf(stage_size.x / image_size.x, stage_size.y / image_size.y)
		var size_fill := image_size * scale_fill
		return Rect2((stage_size - size_fill) * 0.5, size_fill)
	# keep_with_bars / fit_proportional: Seitenverhältnis exakt beibehalten, zentriert ohne Verzerrung
	var scale_fit := minf(stage_size.x / image_size.x, stage_size.y / image_size.y)
	var size_fit := image_size * scale_fit
	return Rect2((stage_size - size_fit) * 0.5, size_fit)


# --- Stufe 3: Logische Raumgröße, Laufbereiche, Hindernisse, Tiefenlinie & Figuren ---

static func get_logical_size(room: Dictionary) -> Vector2:
	var ls: Array = room.get("logical_size", [1024, 768])
	if ls.size() == 2 and float(ls[0]) >= 320.0 and float(ls[1]) >= 240.0:
		return Vector2(float(ls[0]), float(ls[1]))
	return Vector2(1024, 768)


static func set_logical_size(room: Dictionary, new_size: Vector2i) -> void:
	room["logical_size"] = [maxi(320, new_size.x), maxi(240, new_size.y)]


static func set_object_baseline_y(room: Dictionary, obj_id: String, baseline_y: float) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	obj["baseline_y"] = maxf(0.0, roundf(baseline_y))
	return true


static func add_walkable_polygon(room: Dictionary, points: PackedVector2Array, label: String = "Laufbereich") -> Dictionary:
	return _add_polygon_to_key(room, "walkable_polygons", points, label)


static func clear_walkable_polygons(room: Dictionary) -> void:
	room["walkable_polygons"] = []


static func add_obstacle_polygon(room: Dictionary, points: PackedVector2Array, label: String = "Hindernis") -> Dictionary:
	return _add_polygon_to_key(room, "obstacle_polygons", points, label)


static func clear_obstacle_polygons(room: Dictionary) -> void:
	room["obstacle_polygons"] = []


static func _get_polygon_points_array(entry: Variant) -> Array:
	if typeof(entry) == TYPE_DICTIONARY and typeof(entry.get("points", null)) == TYPE_ARRAY:
		return entry["points"]
	if typeof(entry) == TYPE_ARRAY:
		return entry
	return []


static func move_polygon_vertex(room: Dictionary, key: String, poly_idx: int, vert_idx: int, new_pos: Vector2) -> bool:
	var list: Variant = room.get(key, [])
	if typeof(list) != TYPE_ARRAY or poly_idx < 0 or poly_idx >= (list as Array).size():
		return false
	var pts := _get_polygon_points_array(list[poly_idx])
	if vert_idx < 0 or vert_idx >= pts.size():
		return false
	pts[vert_idx] = [roundf(new_pos.x), roundf(new_pos.y)]
	return true


static func remove_polygon_vertex(room: Dictionary, key: String, poly_idx: int, vert_idx: int) -> bool:
	var list: Variant = room.get(key, [])
	if typeof(list) != TYPE_ARRAY or poly_idx < 0 or poly_idx >= (list as Array).size():
		return false
	var pts := _get_polygon_points_array(list[poly_idx])
	if vert_idx < 0 or vert_idx >= pts.size():
		return false
	pts.remove_at(vert_idx)
	if pts.size() < 3:
		(list as Array).remove_at(poly_idx)
	return true


static func insert_polygon_vertex(room: Dictionary, key: String, poly_idx: int, after_idx: int, new_pos: Vector2) -> bool:
	var list: Variant = room.get(key, [])
	if typeof(list) != TYPE_ARRAY or poly_idx < 0 or poly_idx >= (list as Array).size():
		return false
	var pts := _get_polygon_points_array(list[poly_idx])
	if pts.size() < 3:
		return false
	var insert_at := clampi(after_idx + 1, 0, pts.size())
	pts.insert(insert_at, [roundf(new_pos.x), roundf(new_pos.y)])
	return true


static func place_character_in_room(room: Dictionary, character_id: String, foot_pos: Vector2, facing: String = "front") -> Dictionary:
	if not room.has("placed_characters") or typeof(room["placed_characters"]) != TYPE_ARRAY:
		room["placed_characters"] = []
	var placed: Array = room["placed_characters"]
	for entry in placed:
		if str(entry.get("character_id", "")) == character_id:
			entry["position"] = [roundf(foot_pos.x), roundf(foot_pos.y)]
			entry["facing"] = facing
			return entry
	var new_entry := {
		"character_id": character_id,
		"position": [roundf(foot_pos.x), roundf(foot_pos.y)],
		"facing": facing,
		"visible_by_default": true,
	}
	placed.append(new_entry)
	return new_entry


static func remove_character_from_room(room: Dictionary, character_id: String) -> bool:
	var placed: Array = room.get("placed_characters", [])
	for i in range(placed.size()):
		if str(placed[i].get("character_id", "")) == character_id:
			placed.remove_at(i)
			return true
	return false


static func build_depth_sorted_draw_list(room: Dictionary, runtime_characters: Array[Dictionary]) -> Array[Dictionary]:
	## Kombiniert Raumobjekte und Figuren in eine einzige nach Tiefe sortierte Zeichenliste.
	## Dadurch verschwindet eine Figur automatisch hinter Tischen/Vordergründen, wenn ihr
	## Fußpunkt oberhalb der Tiefenlinie (baseline_y) liegt.
	var items: Array[Dictionary] = []
	for obj in room.get("objects", []):
		if typeof(obj) != TYPE_DICTIONARY or not bool(obj.get("visible_by_default", true)):
			continue
		var z_val := int(obj.get("z_index", 10))
		var base_y := float(obj.get("baseline_y", 0.0))
		var cat := str(obj.get("category", "furniture"))
		items.append({
			"kind": "object",
			"id": str(obj.get("id", "")),
			"data": obj,
			"order": CharacterMover.compute_render_order_key("object", z_val, base_y, cat),
		})
	for ch in runtime_characters:
		var foot_y := float(ch.get("foot_y", 0.0))
		items.append({
			"kind": "character",
			"id": str(ch.get("character_id", "")),
			"data": ch,
			"order": CharacterMover.compute_render_order_key("character", 0, foot_y, ""),
		})
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["order"]) < float(b["order"])
	)
	return items


static func _add_polygon_to_key(room: Dictionary, key: String, points: PackedVector2Array, label: String) -> Dictionary:
	if points.size() < 3:
		return {}
	var serialized: Array = []
	for p in points:
		serialized.append([roundf(p.x), roundf(p.y)])
	var entry := {
		"id": IdGenerator.generate("poly", label),
		"name": label,
		"points": serialized,
	}
	var list: Array = room.get(key, [])
	list.append(entry)
	room[key] = list
	return entry


# --- Update 1.1: Hintergrund-Varianten (z. B. 4.bmp / 4b.bmp / 4c.bmp), Tooltips & Zustandsbilder ---

static func get_background_variants(room: Dictionary) -> Array:
	if not room.has("background_variants") or typeof(room["background_variants"]) != TYPE_ARRAY:
		room["background_variants"] = []
	return room["background_variants"]


static func add_background_variant(
	room: Dictionary,
	variant_id: String,
	variant_name: String,
	relative_image_path: String
) -> Dictionary:
	var list := get_background_variants(room)
	var clean_id := variant_id.strip_edges()
	if clean_id.is_empty():
		clean_id = IdGenerator.generate("var", variant_name if not variant_name.strip_edges().is_empty() else "variante")
	var clean_name := variant_name.strip_edges() if not variant_name.strip_edges().is_empty() else clean_id
	for v in list:
		if typeof(v) == TYPE_DICTIONARY and str(v.get("id", "")) == clean_id:
			v["name"] = clean_name
			v["image"] = relative_image_path
			return v
	var entry := {
		"id": clean_id,
		"name": clean_name,
		"image": relative_image_path,
	}
	list.append(entry)
	room["background_variants"] = list
	return entry


static func remove_background_variant(room: Dictionary, variant_id: String) -> bool:
	var list := get_background_variants(room)
	for i in range(list.size()):
		if typeof(list[i]) == TYPE_DICTIONARY and str(list[i].get("id", "")) == variant_id:
			list.remove_at(i)
			return true
	return false


static func resolve_background_image(room: Dictionary, active_variant_id: String = "") -> String:
	var vid := active_variant_id.strip_edges()
	if not vid.is_empty() and vid != "default":
		for v in get_background_variants(room):
			if typeof(v) == TYPE_DICTIONARY and str(v.get("id", "")) == vid:
				var img := str(v.get("image", "")).strip_edges()
				if not img.is_empty():
					return img
	return str(room.get("background_image", ""))


static func get_persist_background_state(room: Dictionary) -> bool:
	return bool(room.get("persist_background_state", true))


static func set_persist_background_state(room: Dictionary, persist: bool) -> void:
	room["persist_background_state"] = persist


static func set_object_tooltip(room: Dictionary, obj_id: String, tooltip_text: String) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	obj["tooltip_text"] = tooltip_text.strip_edges()
	return true


static func set_object_only_in_variants(room: Dictionary, obj_id: String, variant_ids: Array) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	var clean: Array[String] = []
	for v in variant_ids:
		var s := str(v).strip_edges()
		if not s.is_empty() and not clean.has(s):
			clean.append(s)
	obj["only_in_variants"] = clean
	return true


static func set_object_state_images(room: Dictionary, obj_id: String, state_images: Array) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	var clean: Array[String] = []
	for img in state_images:
		clean.append(str(img).strip_edges())
	obj["state_images"] = clean
	return true


static func set_object_persist_state(room: Dictionary, obj_id: String, persist: bool) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	obj["persist_state"] = persist
	return true


static func is_object_active_for_variant(obj: Dictionary, active_variant_id: String) -> bool:
	var only_vars: Array = obj.get("only_in_variants", [])
	if only_vars.is_empty():
		return true
	var vid := active_variant_id.strip_edges()
	if vid.is_empty():
		vid = "default"
	return only_vars.has(vid)


static func resolve_object_image(obj: Dictionary, current_state: int = 0) -> String:
	var state_imgs: Array = obj.get("state_images", [])
	if current_state >= 0 and current_state < state_imgs.size():
		var candidate := str(state_imgs[current_state]).strip_edges()
		if not candidate.is_empty():
			return candidate
	return str(obj.get("image", ""))


