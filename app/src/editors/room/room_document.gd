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


# --- v2.0: 11 Ausgangs-Schablonen, Startpunkt, NPCs, Ebenen, Blockieren & Raum-Zustände A/B ---

const EXIT_TEMPLATES := [
	{"id": "norden", "name": "Norden", "hover_cursor": "exit_north", "default_facing": "back", "icon": "⬆"},
	{"id": "sueden", "name": "Süden", "hover_cursor": "exit_south", "default_facing": "front", "icon": "⬇"},
	{"id": "osten", "name": "Osten", "hover_cursor": "exit_east", "default_facing": "right", "icon": "➡"},
	{"id": "westen", "name": "Westen", "hover_cursor": "exit_west", "default_facing": "left", "icon": "⬅"},
	{"id": "tuer", "name": "Tür", "hover_cursor": "exit_door", "default_facing": "back", "icon": "🚪"},
	{"id": "tor", "name": "Tor", "hover_cursor": "exit_gate", "default_facing": "back", "icon": "⛩"},
	{"id": "durchgang", "name": "Durchgang", "hover_cursor": "exit_passage", "default_facing": "right", "icon": "🏛"},
	{"id": "tunnel", "name": "Tunnel", "hover_cursor": "exit_tunnel", "default_facing": "back", "icon": "🕳"},
	{"id": "schlucht", "name": "Schlucht", "hover_cursor": "exit_chasm", "default_facing": "front", "icon": "⛰"},
	{"id": "waldweg", "name": "Waldweg", "hover_cursor": "exit_forest", "default_facing": "right", "icon": "🌲"},
	{"id": "finsternis", "name": "Finsternis", "hover_cursor": "exit_darkness", "default_facing": "back", "icon": "🌑"},
]

const LAYER_DEPTH_OPTIONS := [
	{"id": "back", "label": "Hinten (hinter der Figur)", "z_index": -10},
	{"id": "middle", "label": "Mitte (normal)", "z_index": 10},
	{"id": "front", "label": "Vorne (verdeckt Figur / Dahinter)", "z_index": 30},
]

const ROOM_STATE_KEYS := ["A", "B", "C", "D", "E", "F", "G", "H"]
const ROOM_STATE_DEFAULT_PRIORITIES := {
	"A": 10, "B": 20, "C": 30, "D": 40, "E": 50, "F": 60, "G": 70, "H": 80,
}


static func get_exit_template(template_id: String, custom_store_path: String = GlobalExitTemplates.DEFAULT_STORE_PATH) -> Dictionary:
	for t in EXIT_TEMPLATES:
		if str(t["id"]) == template_id:
			return t
	return GlobalExitTemplates.find_template(template_id, custom_store_path)


static func normalize_state_key(state_key: String) -> String:
	var k := state_key.strip_edges().to_upper()
	return k if ROOM_STATE_KEYS.has(k) else "A"


static func ensure_v2_room_fields(room: Dictionary) -> void:
	if not room.has("exits") or typeof(room["exits"]) != TYPE_ARRAY:
		room["exits"] = []
	if not room.has("npcs") or typeof(room["npcs"]) != TYPE_ARRAY:
		room["npcs"] = []
	if not room.has("object_npcs") or typeof(room["object_npcs"]) != TYPE_ARRAY:
		room["object_npcs"] = []
	if not room.has("max_object_layers"):
		room["max_object_layers"] = 5
	room["max_object_layers"] = clampi(int(room.get("max_object_layers", 5)), 3, 10)
	if not room.has("player_start") or typeof(room["player_start"]) != TYPE_DICTIONARY:
		var sp: Array = room.get("spawn_points", {}).get("default", [512.0, 580.0])
		var px := float(sp[0]) if sp.size() >= 2 else 512.0
		var py := float(sp[1]) if sp.size() >= 2 else 580.0
		room["player_start"] = {"position": [px, py], "facing": "front"}
	if not room.has("room_states") or typeof(room["room_states"]) != TYPE_DICTIONARY:
		room["room_states"] = {}
	var rs: Dictionary = room["room_states"]
	if not rs.has("A") or typeof(rs["A"]) != TYPE_DICTIONARY:
		rs["A"] = {"label": "Zustand A (Standard)", "priority": 10}
	for sk in ["B", "C", "D", "E", "F", "G", "H"]:
		var def_prio := int(ROOM_STATE_DEFAULT_PRIORITIES.get(sk, 20))
		if not rs.has(sk) or typeof(rs[sk]) != TYPE_DICTIONARY:
			rs[sk] = {
				"enabled": false,
				"label": "Zustand %s (Alternativbild)" % sk,
				"background_image": "",
				"walkable_polygons": [],
				"obstacle_polygons": [],
				"condition_flag": "",
				"condition_value": true,
				"priority": def_prio,
				"walkable_link_source": "",
				"obstacle_link_source": "",
			}
		else:
			var sd: Dictionary = rs[sk]
			if not sd.has("condition_flag"):
				sd["condition_flag"] = ""
			if not sd.has("condition_value"):
				sd["condition_value"] = true
			if not sd.has("priority"):
				sd["priority"] = def_prio
			if not sd.has("walkable_link_source"):
				sd["walkable_link_source"] = ""
			if not sd.has("obstacle_link_source"):
				sd["obstacle_link_source"] = ""


static func get_max_object_layers(room: Dictionary) -> int:
	ensure_v2_room_fields(room)
	return clampi(int(room.get("max_object_layers", 5)), 3, 10)


static func set_max_object_layers(room: Dictionary, count: int) -> void:
	ensure_v2_room_fields(room)
	room["max_object_layers"] = clampi(count, 3, 10)


static func get_object_layer_level(obj: Dictionary, max_layers: int = 5) -> int:
	var ml := clampi(max_layers, 3, 10)
	if obj.has("layer_level"):
		return clampi(int(obj.get("layer_level", 2)), 1, ml)
	var depth := str(obj.get("layer_depth", "middle"))
	if depth == "back":
		return 1
	if depth == "front":
		return ml
	return clampi(int(ceil(float(ml) * 0.5)), 1, ml)


static func set_object_layer_level(room: Dictionary, obj_id: String, level: int) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	var ml := get_max_object_layers(room)
	var lvl := clampi(level, 1, ml)
	obj["layer_level"] = lvl
	obj["z_index"] = lvl * 10
	if lvl <= 1:
		obj["layer_depth"] = "back"
	elif lvl >= ml:
		obj["layer_depth"] = "front"
	else:
		obj["layer_depth"] = "middle"
	return true


static func get_player_start(room: Dictionary) -> Dictionary:
	ensure_v2_room_fields(room)
	return room["player_start"]


static func set_player_start(room: Dictionary, pos: Vector2, facing: String = "") -> void:
	ensure_v2_room_fields(room)
	var ps: Dictionary = room["player_start"]
	ps["position"] = [roundf(pos.x), roundf(pos.y)]
	if not facing.is_empty():
		ps["facing"] = facing
	if not room.has("spawn_points") or typeof(room["spawn_points"]) != TYPE_DICTIONARY:
		room["spawn_points"] = {}
	room["spawn_points"]["default"] = [roundf(pos.x), roundf(pos.y)]


static func add_gray_field(room: Dictionary, field_name: String, rect: Rect2, only_in_state: String = "") -> Dictionary:
	var norm := rect.abs()
	var ml := get_max_object_layers(room)
	var mid_lvl := clampi(int(ceil(float(ml) * 0.5)), 1, ml)
	var obj := add_object(room, field_name if not field_name.strip_edges().is_empty() else "Objekt-Feld", "", norm.position, "gray_field", mid_lvl * 10, 1.0, norm.size)
	obj["hotspot_rect"] = [roundf(norm.position.x), roundf(norm.position.y), roundf(norm.size.x), roundf(norm.size.y)]
	obj["layer_depth"] = "middle"
	obj["layer_level"] = mid_lvl
	obj["blocks_objects_below"] = false
	obj["only_in_state"] = only_in_state
	if not only_in_state.strip_edges().is_empty():
		set_entry_active_states(obj, [only_in_state])
		set_entry_transform_for_state(obj, only_in_state, norm.position, norm.size)
	return obj


static func add_item_field(room: Dictionary, item_data: Dictionary, rect: Rect2, only_in_state: String = "") -> Dictionary:
	## Platziert einen definierten Gegenstand als Gegenstand-Feld in der Kulisse (mit frei wählbarer Ebene!).
	var norm := rect.abs()
	var ml := get_max_object_layers(room)
	var mid_lvl := clampi(int(ceil(float(ml) * 0.5)), 1, ml)
	var item_name := str(item_data.get("name", "Gegenstand"))
	var item_img := str(item_data.get("scene_image", item_data.get("icon", "")))
	var obj := add_object(room, item_name, item_img, norm.position, "item_field", mid_lvl * 10, 1.0, norm.size)
	obj["hotspot_rect"] = [roundf(norm.position.x), roundf(norm.position.y), roundf(norm.size.x), roundf(norm.size.y)]
	obj["linked_item_id"] = str(item_data.get("id", ""))
	obj["layer_depth"] = "middle"
	obj["layer_level"] = mid_lvl
	obj["blocks_objects_below"] = false
	obj["only_in_state"] = only_in_state
	if not only_in_state.strip_edges().is_empty():
		set_entry_active_states(obj, [only_in_state])
		set_entry_transform_for_state(obj, only_in_state, norm.position, norm.size)
	return obj


static func set_object_layer_depth(room: Dictionary, obj_id: String, depth_id: String) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	obj["layer_depth"] = depth_id
	var ml := get_max_object_layers(room)
	if depth_id == "back":
		obj["layer_level"] = 1
	elif depth_id == "front":
		obj["layer_level"] = ml
	else:
		obj["layer_level"] = clampi(int(ceil(float(ml) * 0.5)), 1, ml)
	for opt in LAYER_DEPTH_OPTIONS:
		if str(opt["id"]) == depth_id:
			obj["z_index"] = int(opt["z_index"])
			break
	return true


static func set_object_blocks_below(room: Dictionary, obj_id: String, blocks: bool) -> bool:
	var obj := find_object(room, obj_id)
	if obj.is_empty():
		return false
	obj["blocks_objects_below"] = blocks
	return true


static func get_exits(room: Dictionary) -> Array:
	ensure_v2_room_fields(room)
	return room["exits"]


static func find_exit(room: Dictionary, exit_id: String) -> Dictionary:
	for ex in get_exits(room):
		if typeof(ex) == TYPE_DICTIONARY and str(ex.get("id", "")) == exit_id:
			return ex
	return {}


static func add_exit_from_template(room: Dictionary, template_id: String, rect: Rect2, target_room_id: String = "", only_in_state: String = "") -> Dictionary:
	ensure_v2_room_fields(room)
	var tmpl := get_exit_template(template_id)
	var norm := rect.abs()
	var walk_pt := Vector2(norm.position.x + norm.size.x * 0.5, minf(750.0, norm.end.y + 18.0))
	var ex := {
		"id": IdGenerator.generate("exit", str(tmpl["id"])),
		"template_id": str(tmpl["id"]),
		"name": str(tmpl.get("default_text", tmpl["name"])),
		"hover_cursor": str(tmpl["hover_cursor"]),
		"rect": [roundf(norm.position.x), roundf(norm.position.y), roundf(norm.size.x), roundf(norm.size.y)],
		"walk_target": [roundf(walk_pt.x), roundf(walk_pt.y)],
		"target_room_id": target_room_id,
		"target_facing": str(tmpl.get("default_facing", "front")),
		"only_in_state": only_in_state,
	}
	if not only_in_state.strip_edges().is_empty():
		set_entry_active_states(ex, [only_in_state])
		set_entry_transform_for_state(ex, only_in_state, norm.position, norm.size)
	room["exits"].append(ex)
	return ex


static func remove_exit(room: Dictionary, exit_id: String) -> bool:
	var list := get_exits(room)
	for i in range(list.size()):
		if typeof(list[i]) == TYPE_DICTIONARY and str(list[i].get("id", "")) == exit_id:
			list.remove_at(i)
			return true
	return false


static func move_exit(room: Dictionary, exit_id: String, new_pos: Vector2) -> bool:
	var ex := find_exit(room, exit_id)
	if ex.is_empty():
		return false
	var r: Array = ex.get("rect", [0, 0, 100, 100])
	var old_pos := Vector2(float(r[0]), float(r[1]))
	var delta := new_pos - old_pos
	ex["rect"] = [roundf(new_pos.x), roundf(new_pos.y), float(r[2]), float(r[3])]
	var wt: Array = ex.get("walk_target", [new_pos.x + float(r[2]) * 0.5, new_pos.y + float(r[3])])
	ex["walk_target"] = [roundf(float(wt[0]) + delta.x), roundf(float(wt[1]) + delta.y)]
	return true


static func set_exit_walk_target(room: Dictionary, exit_id: String, target_pos: Vector2) -> bool:
	var ex := find_exit(room, exit_id)
	if ex.is_empty():
		return false
	ex["walk_target"] = [roundf(target_pos.x), roundf(target_pos.y)]
	return true


static func get_npcs(room: Dictionary) -> Array:
	ensure_v2_room_fields(room)
	return room["npcs"]


static func find_npc(room: Dictionary, npc_id: String) -> Dictionary:
	for n in get_npcs(room):
		if typeof(n) == TYPE_DICTIONARY and str(n.get("id", "")) == npc_id:
			return n
	return {}


static func add_npc_to_room(room: Dictionary, npc_name: String, character_id: String, pos: Vector2, facing: String = "front", only_in_state: String = "") -> Dictionary:
	ensure_v2_room_fields(room)
	var clean := npc_name.strip_edges() if not npc_name.strip_edges().is_empty() else "NPC %d" % (room["npcs"].size() + 1)
	var npc := {
		"id": IdGenerator.generate("npc", clean),
		"character_id": character_id,
		"name": clean,
		"position": [roundf(pos.x), roundf(pos.y)],
		"facing": facing,
		"scale": 1.0,
		"movement_bounds": [roundf(maxf(20.0, pos.x - 90.0)), roundf(maxf(20.0, pos.y - 45.0)), 180.0, 90.0],
		"visible_condition": {"mode": "always", "flag_name": ""},
		"only_in_state": only_in_state,
	}
	if not only_in_state.strip_edges().is_empty():
		set_entry_active_states(npc, [only_in_state])
		set_entry_transform_for_state(npc, only_in_state, pos)
	room["npcs"].append(npc)
	return npc


static func remove_npc(room: Dictionary, npc_id: String) -> bool:
	var list := get_npcs(room)
	for i in range(list.size()):
		if typeof(list[i]) == TYPE_DICTIONARY and str(list[i].get("id", "")) == npc_id:
			list.remove_at(i)
			return true
	return false


static func move_npc(room: Dictionary, npc_id: String, new_pos: Vector2) -> bool:
	var npc := find_npc(room, npc_id)
	if npc.is_empty():
		return false
	npc["position"] = [roundf(new_pos.x), roundf(new_pos.y)]
	return true


static func get_npc_movement_polygon(npc: Dictionary) -> Array:
	var raw: Variant = npc.get("movement_polygon", [])
	if typeof(raw) == TYPE_ARRAY and (raw as Array).size() >= 3:
		return raw
	var mb: Array = npc.get("movement_bounds", [])
	if mb.size() == 4:
		var x := float(mb[0])
		var y := float(mb[1])
		var w := maxf(20.0, float(mb[2]))
		var h := maxf(20.0, float(mb[3]))
		var poly := [
			[roundf(x), roundf(y)],
			[roundf(x + w), roundf(y)],
			[roundf(x + w), roundf(y + h)],
			[roundf(x), roundf(y + h)],
		]
		npc["movement_polygon"] = poly
		return poly
	return []


static func _sync_npc_bounds_from_polygon(npc: Dictionary) -> void:
	var poly := get_npc_movement_polygon(npc)
	if poly.size() < 3:
		return
	var min_x := 1e9
	var min_y := 1e9
	var max_x := -1e9
	var max_y := -1e9
	for p in poly:
		if typeof(p) == TYPE_ARRAY and (p as Array).size() >= 2:
			min_x = minf(min_x, float(p[0]))
			min_y = minf(min_y, float(p[1]))
			max_x = maxf(max_x, float(p[0]))
			max_y = maxf(max_y, float(p[1]))
	if max_x > min_x and max_y > min_y:
		npc["movement_bounds"] = [roundf(min_x), roundf(min_y), roundf(max_x - min_x), roundf(max_y - min_y)]


static func set_npc_movement_bounds(room: Dictionary, npc_id: String, rect: Rect2) -> bool:
	var npc := find_npc(room, npc_id)
	if npc.is_empty():
		return false
	var norm := rect.abs()
	npc["movement_bounds"] = [roundf(norm.position.x), roundf(norm.position.y), roundf(norm.size.x), roundf(norm.size.y)]
	npc["movement_polygon"] = [
		[roundf(norm.position.x), roundf(norm.position.y)],
		[roundf(norm.end.x), roundf(norm.position.y)],
		[roundf(norm.end.x), roundf(norm.end.y)],
		[roundf(norm.position.x), roundf(norm.end.y)],
	]
	return true


static func move_npc_movement_vertex(room: Dictionary, npc_id: String, vert_idx: int, new_pos: Vector2) -> bool:
	var npc := find_npc(room, npc_id)
	if npc.is_empty():
		return false
	var poly := get_npc_movement_polygon(npc)
	if vert_idx < 0 or vert_idx >= poly.size():
		return false
	poly[vert_idx] = [roundf(new_pos.x), roundf(new_pos.y)]
	npc["movement_polygon"] = poly
	_sync_npc_bounds_from_polygon(npc)
	return true


static func insert_npc_movement_vertex(room: Dictionary, npc_id: String, after_idx: int, new_pos: Vector2) -> bool:
	var npc := find_npc(room, npc_id)
	if npc.is_empty():
		return false
	var poly := get_npc_movement_polygon(npc)
	if poly.size() < 3 or after_idx < 0 or after_idx >= poly.size():
		return false
	poly.insert(after_idx + 1, [roundf(new_pos.x), roundf(new_pos.y)])
	npc["movement_polygon"] = poly
	_sync_npc_bounds_from_polygon(npc)
	return true


static func remove_npc_movement_vertex(room: Dictionary, npc_id: String, vert_idx: int) -> bool:
	var npc := find_npc(room, npc_id)
	if npc.is_empty():
		return false
	var poly := get_npc_movement_polygon(npc)
	if poly.size() <= 3 or vert_idx < 0 or vert_idx >= poly.size():
		return false
	poly.remove_at(vert_idx)
	npc["movement_polygon"] = poly
	_sync_npc_bounds_from_polygon(npc)
	return true


static func translate_npc_movement_polygon(room: Dictionary, npc_id: String, delta: Vector2, stage_bounds: Vector2 = Vector2(1024, 768)) -> bool:
	var npc := find_npc(room, npc_id)
	if npc.is_empty():
		return false
	var poly := get_npc_movement_polygon(npc)
	if poly.size() < 3:
		return false
	for i in range(poly.size()):
		var p: Array = poly[i]
		if p.size() >= 2:
			poly[i] = [
				roundf(clampf(float(p[0]) + delta.x, 0.0, stage_bounds.x)),
				roundf(clampf(float(p[1]) + delta.y, 0.0, stage_bounds.y)),
			]
	npc["movement_polygon"] = poly
	_sync_npc_bounds_from_polygon(npc)
	return true


# --- Raum-Zustände A, B, C & D (eigenes Alternativbild, eigene Walkmap, eigene Aktionen) ---

static func get_state_background(room: Dictionary, state_key: String = "A") -> String:
	ensure_v2_room_fields(room)
	var sk := normalize_state_key(state_key)
	if sk != "A":
		var st_dict: Dictionary = room["room_states"][sk]
		var alt_img := str(st_dict.get("background_image", "")).strip_edges()
		if not alt_img.is_empty():
			return alt_img
	return str(room.get("background_image", ""))


static func set_state_background(room: Dictionary, state_key: String, rel_path: String) -> void:
	ensure_v2_room_fields(room)
	var sk := normalize_state_key(state_key)
	if sk != "A":
		room["room_states"][sk]["background_image"] = rel_path
		room["room_states"][sk]["enabled"] = true
	else:
		room["background_image"] = rel_path


static func get_state_polygon_container(room: Dictionary, state_key: String = "A") -> Dictionary:
	ensure_v2_room_fields(room)
	var sk := normalize_state_key(state_key)
	if sk != "A":
		return room["room_states"][sk]
	return room


static func get_state_walkable_polygons(room: Dictionary, state_key: String = "A", _depth: int = 0) -> Array:
	if _depth > 8:
		return room.get("walkable_polygons", [])
	var sk := normalize_state_key(state_key)
	var c := get_state_polygon_container(room, sk)
	if sk != "A":
		var link_src := str(c.get("walkable_link_source", "")).strip_edges().to_upper()
		if not link_src.is_empty() and link_src != sk and ROOM_STATE_KEYS.has(link_src):
			return get_state_walkable_polygons(room, link_src, _depth + 1)
	var list: Variant = c.get("walkable_polygons", [])
	if sk != "A" and (typeof(list) != TYPE_ARRAY or (list as Array).is_empty()):
		return room.get("walkable_polygons", [])
	return list if typeof(list) == TYPE_ARRAY else []


static func get_state_obstacle_polygons(room: Dictionary, state_key: String = "A", _depth: int = 0) -> Array:
	if _depth > 8:
		return []
	var sk := normalize_state_key(state_key)
	var c := get_state_polygon_container(room, sk)
	if sk != "A":
		var link_src := str(c.get("obstacle_link_source", "")).strip_edges().to_upper()
		if not link_src.is_empty() and link_src != sk and ROOM_STATE_KEYS.has(link_src):
			return get_state_obstacle_polygons(room, link_src, _depth + 1)
	var list: Variant = c.get("obstacle_polygons", [])
	return list if typeof(list) == TYPE_ARRAY else []


static func add_state_walkable_polygon(room: Dictionary, state_key: String, points: PackedVector2Array, label: String = "Laufbereich") -> Dictionary:
	var sk := normalize_state_key(state_key)
	var c := get_state_polygon_container(room, sk)
	if sk != "A":
		c["enabled"] = true
		c["walkable_link_source"] = ""
	return _add_polygon_to_key(c, "walkable_polygons", points, label)


static func add_state_obstacle_polygon(room: Dictionary, state_key: String, points: PackedVector2Array, label: String = "Sperr-Insel") -> Dictionary:
	var sk := normalize_state_key(state_key)
	var c := get_state_polygon_container(room, sk)
	if sk != "A":
		c["enabled"] = true
		c["obstacle_link_source"] = ""
	return _add_polygon_to_key(c, "obstacle_polygons", points, label)


static func add_state_obstacle_rect(room: Dictionary, state_key: String, rect: Rect2, label: String = "Sperr-Insel") -> Dictionary:
	var r := rect.abs()
	var pts := PackedVector2Array([
		r.position,
		Vector2(r.end.x, r.position.y),
		r.end,
		Vector2(r.position.x, r.end.y),
	])
	return add_state_obstacle_polygon(room, state_key, pts, label)


static func add_state_obstacle_circle(
	room: Dictionary,
	state_key: String,
	center: Vector2,
	radius: float,
	segments: int = 16,
	label: String = "Sperr-Insel (Kreis)"
) -> Dictionary:
	var r := maxf(8.0, radius)
	var segs := clampi(segments, 8, 32)
	var pts := PackedVector2Array()
	for i in range(segs):
		var a := (TAU * float(i)) / float(segs)
		pts.append(Vector2(roundf(center.x + cos(a) * r), roundf(center.y + sin(a) * r)))
	return add_state_obstacle_polygon(room, state_key, pts, label)


static func copy_or_link_walkable(room: Dictionary, target_state: String, source_state: String = "A", as_link: bool = false) -> bool:
	## Übernimmt den Laufbereich aus source_state in target_state – als unabhängige Kopie (Standard) oder verknüpft!
	ensure_v2_room_fields(room)
	var tgt := normalize_state_key(target_state)
	var src := normalize_state_key(source_state)
	if tgt == "A" or tgt == src:
		return false
	var tc: Dictionary = room["room_states"][tgt]
	tc["enabled"] = true
	if as_link:
		tc["walkable_link_source"] = src
		tc["walkable_polygons"] = []
	else:
		tc["walkable_link_source"] = ""
		tc["walkable_polygons"] = get_state_walkable_polygons(room, src).duplicate(true)
	return true


static func copy_or_link_obstacles(room: Dictionary, target_state: String, source_state: String = "A", as_link: bool = false) -> bool:
	## Übernimmt alle Sperr-Inseln aus source_state in target_state – als unabhängige Kopie oder verknüpft!
	ensure_v2_room_fields(room)
	var tgt := normalize_state_key(target_state)
	var src := normalize_state_key(source_state)
	if tgt == "A" or tgt == src:
		return false
	var tc: Dictionary = room["room_states"][tgt]
	tc["enabled"] = true
	if as_link:
		tc["obstacle_link_source"] = src
		tc["obstacle_polygons"] = []
	else:
		tc["obstacle_link_source"] = ""
		tc["obstacle_polygons"] = get_state_obstacle_polygons(room, src).duplicate(true)
	return true


static func set_state_condition(
	room: Dictionary,
	state_key: String,
	flag_name: String,
	expected_value: Variant = true,
	priority: int = -1
) -> bool:
	ensure_v2_room_fields(room)
	var sk := normalize_state_key(state_key)
	if sk == "A":
		return false
	var sd: Dictionary = room["room_states"][sk]
	sd["condition_flag"] = flag_name.strip_edges()
	sd["condition_value"] = expected_value
	if priority >= 0:
		sd["priority"] = priority
	if not str(sd["condition_flag"]).is_empty():
		sd["enabled"] = true
	return true


static func _flag_matches_value(actual: Variant, expected: Variant) -> bool:
	if actual == expected:
		return true
	var sa := str(actual).strip_edges().to_lower()
	var se := str(expected).strip_edges().to_lower()
	if (sa == "true" or sa == "1" or sa == "ja") and (se == "true" or se == "1" or se == "ja"):
		return true
	if (sa == "false" or sa == "0" or sa == "nein" or sa.is_empty()) and (se == "false" or se == "0" or se == "nein"):
		return true
	return sa == se


static func evaluate_active_room_state(room: Dictionary, flags: Dictionary, fallback_state: String = "A") -> String:
	## Prüft Nebenzustände B bis H in Reihenfolge H -> B (bzw. nach Priorität absteigend).
	## Der erste passende Zustand gewinnt; sonst fallback_state bzw. Zustand A.
	ensure_v2_room_fields(room)
	var rs: Dictionary = room["room_states"]
	var candidates: Array[Dictionary] = []
	var order_desc := ["H", "G", "F", "E", "D", "C", "B"]
	for i in range(order_desc.size()):
		var sk: String = order_desc[i]
		var sd: Dictionary = rs.get(sk, {})
		var cflag := str(sd.get("condition_flag", "")).strip_edges()
		if cflag.is_empty():
			continue
		candidates.append({
			"key": sk,
			"priority": int(sd.get("priority", ROOM_STATE_DEFAULT_PRIORITIES.get(sk, 20))),
			"order": i,
			"flag": cflag,
			"expected": sd.get("condition_value", true),
		})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["priority"]) != int(b["priority"]):
			return int(a["priority"]) > int(b["priority"])
		return int(a["order"]) < int(b["order"])
	)
	for cand in candidates:
		var fn := str(cand["flag"])
		if flags.has(fn) and _flag_matches_value(flags.get(fn), cand["expected"]):
			return str(cand["key"])
	return normalize_state_key(fallback_state)


static func translate_polygon(
	container: Dictionary,
	key: String,
	poly_idx: int,
	delta: Vector2,
	bounds: Vector2 = Vector2(1024, 768)
) -> bool:
	var list: Variant = container.get(key, [])
	if typeof(list) != TYPE_ARRAY or poly_idx < 0 or poly_idx >= (list as Array).size():
		return false
	var entry: Variant = list[poly_idx]
	var raw_pts: Variant = entry.get("points", []) if typeof(entry) == TYPE_DICTIONARY else entry
	if typeof(raw_pts) != TYPE_ARRAY or (raw_pts as Array).is_empty():
		return false
	for i in range((raw_pts as Array).size()):
		var p: Variant = raw_pts[i]
		if typeof(p) == TYPE_ARRAY and (p as Array).size() >= 2:
			var nx := clampf(float(p[0]) + delta.x, 0.0, bounds.x)
			var ny := clampf(float(p[1]) + delta.y, 0.0, bounds.y)
			raw_pts[i] = [roundf(nx), roundf(ny)]
	return true


static func get_entry_active_states(entry: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if entry.has("active_in_states") and typeof(entry["active_in_states"]) == TYPE_ARRAY:
		for s in entry["active_in_states"]:
			var k := normalize_state_key(str(s))
			if not out.has(k):
				out.append(k)
		return out
	var only := str(entry.get("only_in_state", "")).strip_edges().to_upper()
	if not only.is_empty() and ROOM_STATE_KEYS.has(only):
		out.append(only)
		return out
	for k in ROOM_STATE_KEYS:
		out.append(k)
	return out


static func set_entry_active_states(entry: Dictionary, state_keys: Array) -> void:
	var cleaned: Array[String] = []
	for s in state_keys:
		var k := normalize_state_key(str(s))
		if not cleaned.has(k):
			cleaned.append(k)
	entry["active_in_states"] = cleaned
	entry["only_in_state"] = cleaned[0] if cleaned.size() == 1 else ""


static func set_entry_active_in_state(entry: Dictionary, state_key: String, active: bool) -> void:
	var sk := normalize_state_key(state_key)
	var cur := get_entry_active_states(entry)
	if active and not cur.has(sk):
		cur.append(sk)
	elif not active and cur.has(sk):
		cur.erase(sk)
	set_entry_active_states(entry, cur)


static func is_active_in_room_state(entry: Dictionary, state_key: String) -> bool:
	var sk := normalize_state_key(state_key)
	if entry.has("active_in_states") and typeof(entry["active_in_states"]) == TYPE_ARRAY:
		for s in entry["active_in_states"]:
			if normalize_state_key(str(s)) == sk:
				return true
		return false
	var only := str(entry.get("only_in_state", "")).strip_edges().to_upper()
	if only.is_empty():
		return true
	return only == sk


static func get_entry_transform_for_state(entry: Dictionary, state_key: String) -> Dictionary:
	## Liest Position & Größe eines Felds/NPCs spezifisch für Zustand A–H (mit Fallback auf Basis-Position).
	var sk := normalize_state_key(state_key)
	var st_map: Variant = entry.get("state_transforms", {})
	if typeof(st_map) == TYPE_DICTIONARY and (st_map as Dictionary).has(sk):
		var td: Variant = (st_map as Dictionary)[sk]
		if typeof(td) == TYPE_DICTIONARY:
			return td
	if entry.has("rect") and typeof(entry["rect"]) == TYPE_ARRAY and (entry["rect"] as Array).size() == 4:
		var r: Array = entry["rect"]
		return {"position": [float(r[0]), float(r[1])], "size": [float(r[2]), float(r[3])]}
	var pos: Array = entry.get("position", entry.get("start_pos", [300.0, 400.0]))
	var sz: Array = entry.get("size", [100.0, 80.0])
	return {
		"position": [float(pos[0]), float(pos[1])] if pos.size() >= 2 else [300.0, 400.0],
		"size": [float(sz[0]), float(sz[1])] if sz.size() >= 2 else [100.0, 80.0],
	}


static func set_entry_transform_for_state(entry: Dictionary, state_key: String, pos: Vector2, sz: Vector2 = Vector2(-1, -1)) -> void:
	var sk := normalize_state_key(state_key)
	if not entry.has("state_transforms") or typeof(entry["state_transforms"]) != TYPE_DICTIONARY:
		entry["state_transforms"] = {}
	var existing := get_entry_transform_for_state(entry, sk)
	var cur_sz: Array = existing.get("size", [100.0, 80.0])
	var final_sz := [roundf(sz.x), roundf(sz.y)] if (sz.x > 0.0 and sz.y > 0.0) else cur_sz
	entry["state_transforms"][sk] = {
		"position": [roundf(pos.x), roundf(pos.y)],
		"size": final_sz,
	}
	if entry.has("rect"):
		entry["rect"] = [roundf(pos.x), roundf(pos.y), float(final_sz[0]), float(final_sz[1])]
	elif entry.has("position"):
		entry["position"] = [roundf(pos.x), roundf(pos.y)]
		if entry.has("size") and sz.x > 0.0 and sz.y > 0.0:
			entry["size"] = final_sz
			entry["hotspot_rect"] = [roundf(pos.x), roundf(pos.y), float(final_sz[0]), float(final_sz[1])]
	elif entry.has("start_pos"):
		entry["start_pos"] = [roundf(pos.x), roundf(pos.y)]


# --- ObjektNPCs in der Kulisse (v2.0.6) ---
static func get_object_npcs(room: Dictionary) -> Array:
	ensure_v2_room_fields(room)
	return room["object_npcs"]


static func find_object_npc(room: Dictionary, obj_npc_id: String) -> Dictionary:
	for onpc in get_object_npcs(room):
		if typeof(onpc) == TYPE_DICTIONARY and str(onpc.get("id", "")) == obj_npc_id:
			return onpc
	return {}


static func add_object_npc(room: Dictionary, obj_npc: Dictionary) -> Dictionary:
	ensure_v2_room_fields(room)
	ObjectNpcDocument.ensure_defaults(obj_npc)
	room["object_npcs"].append(obj_npc)
	return obj_npc


static func remove_object_npc(room: Dictionary, obj_npc_id: String) -> bool:
	var list := get_object_npcs(room)
	for i in range(list.size()):
		if typeof(list[i]) == TYPE_DICTIONARY and str(list[i].get("id", "")) == obj_npc_id:
			list.remove_at(i)
			return true
	return false


# --- Allgemeine Weg- & Ausgangs-Blockade für beliebige NPCs, Objekt-Felder & Ausgänge (v2.0.6) ---
static func set_entry_blockade(
	entry: Dictionary,
	enabled: bool,
	exit_id_to_block: String = "",
	refusal_text: String = "",
	set_flag_name: String = "",
	set_flag_value: Variant = true,
	return_to_start: bool = true,
	disable_flag: String = "",
	disable_value: Variant = true
) -> void:
	entry["block_enabled"] = enabled
	entry["block_exit_id"] = exit_id_to_block.strip_edges()
	entry["block_refusal_text"] = refusal_text
	entry["block_set_flag"] = set_flag_name.strip_edges()
	entry["block_set_flag_value"] = set_flag_value
	entry["block_return_to_start"] = return_to_start
	entry["block_disable_flag"] = disable_flag.strip_edges()
	entry["block_disable_value"] = disable_value


static func add_entry_blockade_rule(
	entry: Dictionary,
	flag_name: String,
	expected_value: Variant,
	refusal_text: String,
	set_flag_name: String = "",
	set_flag_value: Variant = true
) -> void:
	if not entry.has("block_rules") or typeof(entry["block_rules"]) != TYPE_ARRAY:
		entry["block_rules"] = []
	entry["block_rules"].append({
		"flag": flag_name.strip_edges(),
		"value": expected_value,
		"refusal_text": refusal_text,
		"set_flag": set_flag_name.strip_edges(),
		"set_flag_value": set_flag_value,
	})


static func _check_single_blocker(entry: Dictionary, exit_id: String, flags: Dictionary, is_exit_itself: bool) -> Dictionary:
	if not bool(entry.get("block_enabled", false)):
		return {}
	var dis_flag := str(entry.get("block_disable_flag", "")).strip_edges()
	if not dis_flag.is_empty() and flags.has(dis_flag) and _flag_matches_value(flags.get(dis_flag), entry.get("block_disable_value", true)):
		return {}
	if not is_exit_itself:
		var target_ex := str(entry.get("block_exit_id", "")).strip_edges()
		if not target_ex.is_empty() and target_ex != exit_id:
			return {}
	var text := str(entry.get("block_refusal_text", "Hier komme ich nicht vorbei.")).strip_edges()
	var sflag := str(entry.get("block_set_flag", "")).strip_edges()
	var sval: Variant = entry.get("block_set_flag_value", true)
	var rules: Array = entry.get("block_rules", [])
	for r in rules:
		if typeof(r) != TYPE_DICTIONARY:
			continue
		var rf := str(r.get("flag", "")).strip_edges()
		if not rf.is_empty() and flags.has(rf) and _flag_matches_value(flags.get(rf), r.get("value", true)):
			var rt := str(r.get("refusal_text", "")).strip_edges()
			if not rt.is_empty():
				text = rt
			var rsf := str(r.get("set_flag", "")).strip_edges()
			if not rsf.is_empty():
				sflag = rsf
				sval = r.get("set_flag_value", true)
	return {
		"blocked": true,
		"blocker_id": str(entry.get("id", "")),
		"blocker_name": str(entry.get("name", "")),
		"refusal_text": text,
		"set_flag": sflag,
		"set_flag_value": sval,
		"return_to_start": bool(entry.get("block_return_to_start", true)),
	}


static func evaluate_exit_blockade(room: Dictionary, exit_id: String, state_key: String, flags: Dictionary) -> Dictionary:
	## Prüft Ausgang selbst, aktive NPCs und aktive Objekt-Felder im aktuellen Zustand auf eine Weg-Blockade!
	ensure_v2_room_fields(room)
	var ex := find_exit(room, exit_id)
	if not ex.is_empty() and is_active_in_room_state(ex, state_key):
		var ex_res := _check_single_blocker(ex, exit_id, flags, true)
		if bool(ex_res.get("blocked", false)):
			return ex_res
	for npc in get_npcs(room):
		if typeof(npc) == TYPE_DICTIONARY and is_active_in_room_state(npc, state_key):
			var n_res := _check_single_blocker(npc, exit_id, flags, false)
			if bool(n_res.get("blocked", false)):
				return n_res
	for obj in room.get("objects", []):
		if typeof(obj) == TYPE_DICTIONARY and is_active_in_room_state(obj, state_key):
			var o_res := _check_single_blocker(obj, exit_id, flags, false)
			if bool(o_res.get("blocked", false)):
				return o_res
	return {"blocked": false}



