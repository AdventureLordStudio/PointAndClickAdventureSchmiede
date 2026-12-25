class_name CharacterMover
extends RefCounted

## Flüssige, bildratenunabhängige Figurenbewegung (delta-basiert, ohne Ruckeln),
## automatische Wahl der Laufrichtung (front/back/left/right) & Animationsnamen
## sowie verständliche Tiefen-/Z-Sortierung für Vordergrundüberdeckung (hinter Tischen).

var position: Vector2 = Vector2.ZERO
var facing: String = "front" # "front", "back", "left", "right"
var walk_speed: float = 220.0
var is_moving: bool = false
var current_animation: String = "idle_front"
var anim_elapsed_sec: float = 0.0

var _path: PackedVector2Array = PackedVector2Array()
var _waypoint_index: int = 0


func set_start_position(pos: Vector2, start_facing: String = "front") -> void:
	position = pos
	facing = start_facing if start_facing in ["front", "back", "left", "right"] else "front"
	is_moving = false
	_path = PackedVector2Array()
	_waypoint_index = 0
	current_animation = "idle_" + facing


func start_path(waypoints: PackedVector2Array) -> bool:
	if waypoints.is_empty():
		stop()
		return false
	_path = waypoints
	_waypoint_index = 0
	# Überspringe Startpunkt, falls die Figur dort bereits steht
	while _waypoint_index < _path.size() and position.distance_to(_path[_waypoint_index]) < 1.5:
		_waypoint_index += 1
	if _waypoint_index >= _path.size():
		stop()
		return false
	is_moving = true
	_update_facing_for_vector(_path[_waypoint_index] - position)
	current_animation = "walk_" + facing
	return true


func stop() -> void:
	is_moving = false
	_path = PackedVector2Array()
	_waypoint_index = 0
	current_animation = "idle_" + facing


func advance(delta: float) -> bool:
	## Bewegt die Figur flüssig um `walk_speed * delta` entlang der Wegpunkte.
	## Gibt true zurück, sobald das Ziel erreicht wurde.
	if delta <= 0.0:
		return false
	anim_elapsed_sec += delta
	if not is_moving or _waypoint_index >= _path.size():
		return false

	var remaining_dist := walk_speed * delta
	while remaining_dist > 0.0 and _waypoint_index < _path.size():
		var target := _path[_waypoint_index]
		var to_target := target - position
		var dist := to_target.length()
		if dist <= remaining_dist:
			position = target
			remaining_dist -= dist
			_waypoint_index += 1
			if _waypoint_index < _path.size():
				_update_facing_for_vector(_path[_waypoint_index] - position)
		else:
			_update_facing_for_vector(to_target)
			position += to_target.normalized() * remaining_dist
			remaining_dist = 0.0

	if _waypoint_index >= _path.size():
		stop()
		return true

	current_animation = "walk_" + facing
	return false


func get_remaining_path() -> PackedVector2Array:
	if not is_moving or _waypoint_index >= _path.size():
		return PackedVector2Array()
	var out := PackedVector2Array([position])
	for i in range(_waypoint_index, _path.size()):
		out.append(_path[i])
	return out


func _update_facing_for_vector(vec: Vector2) -> void:
	if vec.length_squared() < 0.001:
		return
	if absf(vec.x) >= absf(vec.y):
		facing = "right" if vec.x >= 0.0 else "left"
	else:
		facing = "front" if vec.y >= 0.0 else "back"


static func direction_from_vector(vec: Vector2) -> String:
	if vec.length_squared() < 0.001:
		return "front"
	if absf(vec.x) >= absf(vec.y):
		return "right" if vec.x >= 0.0 else "left"
	return "front" if vec.y >= 0.0 else "back"


static func compute_render_order_key(entity_type: String, z_index: int, baseline_y: float, category: String = "") -> float:
	## Einheitliche Tiefen-/Z-Sortierung für Figuren und Raumobjekte:
	## - Objekte mit fester Kategorie "foreground" liegen immer vor Figuren, es sei denn sie nutzen baseline_y.
	## - Wenn ein Objekt eine Tiefenlinie (baseline_y > 0) besitzt (z. B. Tisch-Unterkante bei Y=500),
	##   wird dynamisch verglichen: Figur mit Fußpunkt Y < 500 -> HINTER dem Tisch; Y >= 500 -> VOR dem Tisch!
	if entity_type == "character":
		return 10000.0 + baseline_y
	if baseline_y > 0.0 and category in ["furniture", "foreground", "item"]:
		return 10000.0 + baseline_y
	if category == "foreground":
		return 30000.0 + float(z_index)
	return float(z_index)
