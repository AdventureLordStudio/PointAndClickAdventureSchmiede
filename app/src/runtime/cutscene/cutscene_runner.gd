class_name CutsceneRunner
extends RefCounted

## Führt Zwischensequenzen Schritt für Schritt aus (Stufe 7).
## GARANTIE (Pflicht-Test #15): Während einer laufenden Zwischensequenz sperrt
## der Runner die Spielerkontrolle über `ActionLockManager`, sodass keine
## ungewollten Spieleraktionen ausgelöst werden können – und gibt die Kontrolle
## nach Ende oder Abbruch garantiert wieder frei.

signal step_executed(step_index: int, step_data: Dictionary)
signal cutscene_finished(cutscene_id: String)

var is_running: bool = false
var active_cutscene_id: String = ""
var current_step_index: int = -1
var screen_fade_alpha: float = 0.0 # 0.0 = voll sichtbar, 1.0 = komplett ausgeblendet
var active_text_label: Dictionary = {} # {"speaker_id": ..., "text": ..., "position": ...}
var character_states: Dictionary = {} # char_id -> {"visible": bool, "position": Vector2, "facing": String, "animation": String}
var played_sounds: Array[String] = []
var executed_step_log: Array[String] = []

var _bundle: Dictionary = {}
var _save_data: Dictionary = {}
var _cutscene: Dictionary = {}
var _lock_manager: Node = null
var _dialog_runner: DialogRunner = null
var _lock_token: int = -1
var _step_remaining_sec: float = 0.0
var _walk_char_id: String = ""
var _walk_start: Vector2 = Vector2.ZERO
var _walk_target: Vector2 = Vector2.ZERO
var _walk_total_sec: float = 0.0
var _walk_elapsed_sec: float = 0.0
var _fade_from: float = 0.0
var _fade_to: float = 0.0
var _fade_total_sec: float = 0.0
var _fade_elapsed_sec: float = 0.0


static func find_matching_cutscene(
	bundle: Dictionary,
	save_data: Dictionary,
	trigger_type: String,
	target_id: String = "",
	player_pos: Vector2 = Vector2.ZERO
) -> Dictionary:
	var played: Array = save_data.get("global_state", {}).get("played_cutscenes", [])
	for c in CutsceneDocument.get_cutscenes(bundle):
		var cid := str(c["id"])
		if bool(c.get("play_once", true)) and played.has(cid):
			continue
		if str(c.get("trigger", "manual")) != trigger_type:
			continue
		var t_target := str(c.get("trigger_target", "")).strip_edges()
		if not t_target.is_empty() and t_target != target_id:
			continue
		if trigger_type == "reach_position":
			var tr: Array = c.get("trigger_rect", [])
			if tr.size() == 4:
				var zone := Rect2(float(tr[0]), float(tr[1]), float(tr[2]), float(tr[3]))
				if not zone.has_point(player_pos):
					continue
		return c
	return {}


func start_cutscene(
	bundle: Dictionary,
	save_data: Dictionary,
	cutscene_id: String,
	lock_manager: Node = null,
	dialog_runner: DialogRunner = null
) -> Dictionary:
	if is_running:
		return {"ok": false, "error": "Es läuft bereits eine Zwischensequenz."}

	var cut := CutsceneDocument.find_cutscene(bundle, cutscene_id)
	if cut.is_empty():
		return {"ok": false, "error": "Zwischensequenz nicht gefunden: %s" % cutscene_id}

	_bundle = bundle
	_save_data = save_data
	_cutscene = cut
	_lock_manager = lock_manager
	_dialog_runner = dialog_runner
	active_cutscene_id = cutscene_id
	current_step_index = -1
	is_running = true
	active_text_label = {}
	played_sounds.clear()
	executed_step_log.clear()

	if _lock_manager != null:
		_lock_token = _lock_manager.acquire_lock("cutscene:" + cutscene_id)

	var music_id := str(cut.get("music_id", "")).strip_edges()
	if not music_id.is_empty():
		played_sounds.append(music_id)

	_begin_next_step()
	return {"ok": true, "cutscene_id": cutscene_id}


func advance(delta: float) -> bool:
	## Schreitet zeitbasiert voran (flüssiges Laufen, Fades, Textanzeige, Pausen).
	## Gibt true zurück, sobald die gesamte Zwischensequenz beendet ist.
	if not is_running:
		return true
	if delta <= 0.0:
		return false

	# Falls ein Schritt einen Dialog geöffnet hat, warten wir bis der Dialog beendet ist
	if _dialog_runner != null and _dialog_runner.is_active:
		return false

	if not _walk_char_id.is_empty() and _walk_total_sec > 0.0:
		_walk_elapsed_sec = minf(_walk_total_sec, _walk_elapsed_sec + delta)
		var t := _walk_elapsed_sec / _walk_total_sec
		var st := _ensure_char_state(_walk_char_id)
		st["position"] = _walk_start.lerp(_walk_target, t)
		st["facing"] = CharacterMover.direction_from_vector(_walk_target - _walk_start)
		st["animation"] = "walk_" + str(st["facing"])

	if _fade_total_sec > 0.0:
		_fade_elapsed_sec = minf(_fade_total_sec, _fade_elapsed_sec + delta)
		screen_fade_alpha = lerpf(_fade_from, _fade_to, _fade_elapsed_sec / _fade_total_sec)

	_step_remaining_sec -= delta
	if _step_remaining_sec <= 0.0:
		_finish_current_step_visuals()
		_begin_next_step()

	return not is_running


func abort_cutscene() -> void:
	if not is_running:
		return
	_finish_current_step_visuals()
	_release_lock()
	is_running = false
	active_cutscene_id = ""
	current_step_index = -1
	active_text_label = {}


func _begin_next_step() -> void:
	var steps: Array = _cutscene.get("steps", [])
	while true:
		current_step_index += 1
		if current_step_index >= steps.size():
			_complete_cutscene()
			return

		var step: Dictionary = steps[current_step_index]
		var wait_sec := _execute_step(step)
		step_executed.emit(current_step_index, step)
		if wait_sec > 0.0 or (_dialog_runner != null and _dialog_runner.is_active):
			_step_remaining_sec = wait_sec
			return


func _execute_step(step: Dictionary) -> float:
	var stype := str(step.get("type", ""))
	var target := str(step.get("target", ""))
	var value := str(step.get("value", ""))
	var pos_arr: Array = step.get("position", [0, 0])
	var pos := Vector2(float(pos_arr[0]), float(pos_arr[1])) if pos_arr.size() >= 2 else Vector2.ZERO
	var dur := maxf(0.0, float(step.get("duration_sec", 0.0)))
	executed_step_log.append(stype)

	_walk_char_id = ""
	_fade_total_sec = 0.0

	match stype:
		"lock_control":
			# Grund-Sperre ist bereits während der Sequenz aktiv
			return 0.0
		"unlock_control":
			# Wird am sicheren Sequenzende freigegeben; verhindert vorzeitige Race-Conditions
			return 0.0
		"show_character":
			var cs := _ensure_char_state(target)
			cs["visible"] = true
			_set_npc_save_visible(target, true)
			return 0.0
		"hide_character":
			var cs := _ensure_char_state(target)
			cs["visible"] = false
			_set_npc_save_visible(target, false)
			return 0.0
		"set_character_position":
			var cs := _ensure_char_state(target)
			cs["position"] = pos
			if target == str(_save_data.get("player", {}).get("character_id", "")):
				_save_data["player"]["position"] = [roundf(pos.x), roundf(pos.y)]
			return 0.0
		"walk_character":
			var cs := _ensure_char_state(target)
			_walk_char_id = target
			_walk_start = cs["position"]
			_walk_target = pos
			_walk_total_sec = maxf(0.05, dur)
			_walk_elapsed_sec = 0.0
			return _walk_total_sec
		"set_facing":
			var cs := _ensure_char_state(target)
			cs["facing"] = value if value in ["front", "back", "left", "right"] else "front"
			if target == str(_save_data.get("player", {}).get("character_id", "")):
				_save_data["player"]["facing"] = cs["facing"]
			return 0.0
		"play_animation":
			var cs := _ensure_char_state(target)
			cs["animation"] = value if not value.is_empty() else "talk"
			return dur
		"show_dialog":
			if _dialog_runner != null:
				_dialog_runner.start_dialog(_bundle, _save_data, target, _collect_positions(), _lock_manager, str(_save_data.get("current_room_id", "")))
			return dur
		"npc_speak", "show_text_label":
			active_text_label = {
				"speaker_id": target,
				"text": value,
				"position": [pos.x, pos.y],
				"mode": "speech_bubble" if stype == "npc_speak" else "text_label",
			}
			return maxf(0.1, dur)
		"play_sound":
			if not target.is_empty():
				played_sounds.append(target)
			return dur
		"add_item":
			var inv: Array = _save_data["player"]["inventory_item_ids"]
			if not target.is_empty() and not inv.has(target):
				inv.append(target)
			var ist := InventoryService.get_item_state(_bundle, _save_data, target)
			if not ist.is_empty():
				ist["status"] = "in_inventory"
				ist["room_id"] = ""
			return 0.0
		"remove_item":
			_save_data["player"]["inventory_item_ids"].erase(target)
			var ist := InventoryService.get_item_state(_bundle, _save_data, target)
			if not ist.is_empty():
				ist["status"] = "consumed"
			return 0.0
		"lose_item":
			var drop_room := value if not value.is_empty() else str(_save_data.get("current_room_id", ""))
			InventoryService.lose_item_in_room(
				_bundle, _save_data, target, drop_room, pos,
				bool(step.get("hide_until_lit", false)),
				int(step.get("min_light_level", 0))
			)
			return 0.0
		"set_flag":
			_save_data["global_state"]["flags"][target] = ConditionEvaluator._to_bool(value)
			return 0.0
		"change_room":
			_save_data["current_room_id"] = target
			StateSchema.ensure_room_state(_save_data, target)["visited"] = true
			return 0.0
		"fade_out":
			_fade_from = screen_fade_alpha
			_fade_to = 1.0
			_fade_total_sec = maxf(0.05, dur)
			_fade_elapsed_sec = 0.0
			return _fade_total_sec
		"fade_in":
			_fade_from = screen_fade_alpha
			_fade_to = 0.0
			_fade_total_sec = maxf(0.05, dur)
			_fade_elapsed_sec = 0.0
			return _fade_total_sec
		"wait":
			return maxf(0.05, dur)
	return 0.0


func _finish_current_step_visuals() -> void:
	if not _walk_char_id.is_empty():
		var cs := _ensure_char_state(_walk_char_id)
		cs["position"] = _walk_target
		cs["animation"] = "idle_" + str(cs["facing"])
		if _walk_char_id == str(_save_data.get("player", {}).get("character_id", "")):
			_save_data["player"]["position"] = [roundf(_walk_target.x), roundf(_walk_target.y)]
		_walk_char_id = ""
	if _fade_total_sec > 0.0:
		screen_fade_alpha = _fade_to
		_fade_total_sec = 0.0
	active_text_label = {}


func _complete_cutscene() -> void:
	var finished_id := active_cutscene_id
	var played: Array = _save_data["global_state"].get("played_cutscenes", [])
	if not played.has(finished_id):
		played.append(finished_id)
	_save_data["global_state"]["played_cutscenes"] = played

	_release_lock()
	is_running = false
	active_cutscene_id = ""
	current_step_index = -1
	active_text_label = {}
	cutscene_finished.emit(finished_id)


func _release_lock() -> void:
	if _lock_manager != null and _lock_token > 0:
		_lock_manager.release_lock(_lock_token)
	_lock_token = -1


func _ensure_char_state(char_id: String) -> Dictionary:
	if not character_states.has(char_id):
		character_states[char_id] = {
			"visible": true,
			"position": Vector2(512, 540),
			"facing": "front",
			"animation": "idle_front",
		}
	return character_states[char_id]


func _set_npc_save_visible(char_id: String, vis: bool) -> void:
	if not _save_data["global_state"].has("npc_states"):
		_save_data["global_state"]["npc_states"] = {}
	if not _save_data["global_state"]["npc_states"].has(char_id):
		_save_data["global_state"]["npc_states"][char_id] = {}
	_save_data["global_state"]["npc_states"][char_id]["visible"] = vis


func _collect_positions() -> Dictionary:
	var out: Dictionary = {}
	for cid in character_states.keys():
		out[cid] = character_states[cid]["position"]
	return out
