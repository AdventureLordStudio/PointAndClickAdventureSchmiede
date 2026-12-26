class_name RoomNavigation
extends RefCounted

## A*-Wegfindung (Godot AStarGrid2D) für Point-and-Click-Räume.
## Arbeitet exakt in der logischen Raumgröße (logical_size), sodass Wegpunkte
## bei Hochskalierung auf HD, Full HD, 2K oder 4K zu 100 % unverändert passen.

var logical_size: Vector2 = Vector2(1024, 768)
var cell_size: int = 16
var walkable_polygons: Array[PackedVector2Array] = []
var obstacle_polygons: Array[PackedVector2Array] = []

var _astar: AStarGrid2D = AStarGrid2D.new()
var _cols: int = 1
var _rows: int = 1
var _walkable_cells: Array[Vector2i] = []


func build_from_room(room: Dictionary, p_cell_size: int = 16, state_key: String = "A") -> void:
	cell_size = clampi(p_cell_size, 8, 64)
	var ls: Array = room.get("logical_size", [1024, 768])
	logical_size = Vector2(float(ls[0]), float(ls[1])) if ls.size() == 2 else Vector2(1024, 768)
	walkable_polygons = _parse_polygons(RoomDocument.get_state_walkable_polygons(room, state_key))
	obstacle_polygons = _parse_polygons(RoomDocument.get_state_obstacle_polygons(room, state_key))
	rebuild_grid()


func rebuild_grid() -> void:
	_cols = maxi(2, int(ceil(logical_size.x / float(cell_size))))
	_rows = maxi(2, int(ceil(logical_size.y / float(cell_size))))

	_astar = AStarGrid2D.new()
	_astar.region = Rect2i(0, 0, _cols, _rows)
	_astar.cell_size = Vector2(cell_size, cell_size)
	_astar.offset = Vector2(cell_size * 0.5, cell_size * 0.5)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_EUCLIDEAN
	_astar.update()

	_walkable_cells.clear()
	var has_walk_polys := not walkable_polygons.is_empty()

	for y in range(_rows):
		for x in range(_cols):
			var center := cell_to_world(Vector2i(x, y))
			var inside_walk := true if not has_walk_polys else _point_in_any(center, walkable_polygons)
			var inside_obstacle := _point_in_any(center, obstacle_polygons)
			var solid := (not inside_walk) or inside_obstacle
			_astar.set_point_solid(Vector2i(x, y), solid)
			if not solid:
				_walkable_cells.append(Vector2i(x, y))


func is_point_walkable(world_pos: Vector2) -> bool:
	var cell := world_to_cell(world_pos)
	if not _is_cell_valid(cell):
		return false
	return not _astar.is_point_solid(cell)


func find_path(from_world: Vector2, to_world: Vector2, smooth: bool = true) -> PackedVector2Array:
	if _walkable_cells.is_empty():
		return PackedVector2Array()

	var start_cell := _nearest_walkable_cell(from_world)
	var end_cell := _nearest_walkable_cell(to_world)
	if start_cell.x < 0 or end_cell.x < 0:
		return PackedVector2Array()

	if start_cell == end_cell:
		return PackedVector2Array([cell_to_world(end_cell)])

	var grid_points := _astar.get_id_path(start_cell, end_cell)
	if grid_points.is_empty():
		return PackedVector2Array()

	var raw_path := PackedVector2Array()
	for i in range(grid_points.size()):
		if i == 0:
			raw_path.append(from_world if is_point_walkable(from_world) else cell_to_world(grid_points[i]))
		elif i == grid_points.size() - 1:
			raw_path.append(to_world if is_point_walkable(to_world) else cell_to_world(grid_points[i]))
		else:
			raw_path.append(cell_to_world(grid_points[i]))

	if smooth and raw_path.size() > 2:
		return _smooth_path(raw_path)
	return raw_path


func has_line_of_sight(a: Vector2, b: Vector2) -> bool:
	var dist := a.distance_to(b)
	var step := maxf(4.0, float(cell_size) * 0.4)
	var steps := maxi(1, int(ceil(dist / step)))
	for i in range(steps + 1):
		var t := float(i) / float(steps)
		var pt := a.lerp(b, t)
		if not is_point_walkable(pt):
			return false
	return true


func world_to_cell(world_pos: Vector2) -> Vector2i:
	var cx := clampi(int(floor(world_pos.x / float(cell_size))), 0, _cols - 1)
	var cy := clampi(int(floor(world_pos.y / float(cell_size))), 0, _rows - 1)
	return Vector2i(cx, cy)


func cell_to_world(cell: Vector2i) -> Vector2:
	return Vector2((float(cell.x) + 0.5) * float(cell_size), (float(cell.y) + 0.5) * float(cell_size))


func _smooth_path(raw: PackedVector2Array) -> PackedVector2Array:
	var smoothed := PackedVector2Array([raw[0]])
	var anchor := 0
	while anchor < raw.size() - 1:
		var furthest := anchor + 1
		for candidate in range(raw.size() - 1, anchor, -1):
			if has_line_of_sight(raw[anchor], raw[candidate]):
				furthest = candidate
				break
		smoothed.append(raw[furthest])
		anchor = furthest
	return smoothed


func _nearest_walkable_cell(world_pos: Vector2) -> Vector2i:
	var direct := world_to_cell(world_pos)
	if _is_cell_valid(direct) and not _astar.is_point_solid(direct):
		return direct
	var best_cell := Vector2i(-1, -1)
	var best_dist_sq := INF
	for cell in _walkable_cells:
		var d_sq := world_pos.distance_squared_to(cell_to_world(cell))
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best_cell = cell
	return best_cell


func _is_cell_valid(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < _cols and cell.y >= 0 and cell.y < _rows


static func _point_in_any(pt: Vector2, polys: Array[PackedVector2Array]) -> bool:
	for poly in polys:
		if poly.size() >= 3 and Geometry2D.is_point_in_polygon(pt, poly):
			return true
	return false


static func _parse_polygons(raw_list: Variant) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	if typeof(raw_list) != TYPE_ARRAY:
		return out
	for entry in raw_list:
		var pts_raw: Variant = entry
		if typeof(entry) == TYPE_DICTIONARY:
			pts_raw = entry.get("points", [])
		if typeof(pts_raw) != TYPE_ARRAY:
			continue
		var poly := PackedVector2Array()
		for p in pts_raw:
			if typeof(p) == TYPE_ARRAY and p.size() >= 2:
				poly.append(Vector2(float(p[0]), float(p[1])))
		if poly.size() >= 3:
			out.append(poly)
	return out
