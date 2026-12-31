class_name DialogRunner
extends RefCounted

## Führt grafische Dialoge Schritt für Schritt aus.
## - Berechnet Sprecher-Textfarben (z. B. Hauptfigur Gelb vs. NPC-Farbe)
## - Setzt Blickrichtungen des Sprechers & beteiligter Figuren (inkl. "Figur anschauen")
## - Unterstützt Wiederholungsmodi (immer gleich / nacheinander)
## - Sperrt über ActionLockManager die Aktionsleiste für die gesamte Dialogdauer

signal line_started(line_info: Dictionary)
signal dialog_finished(dialog_id: String, pending_actions: Array)

var is_active: bool = false
var active_dialog_id: String = ""
var current_line_info: Dictionary = {}

var _queue: Array[Dictionary] = []
var _queue_index: int = -1
var _lock_token: int = -1
var _lock_manager: Node = null
var _bundle: Dictionary = {}
var _save_data: Dictionary = {}
var _character_positions: Dictionary = {}
var _collected_actions: Array = []


func start_dialog(
	bundle: Dictionary,
	save_data: Dictionary,
	dialog_id: String,
	character_positions: Dictionary = {},
	lock_manager: Node = null,
	current_room_id: String = ""
) -> Dictionary:
	if is_active:
		return {"ok": false, "error": "Es läuft bereits ein Dialog."}

	var dialog := DialogDocument.find_dialog(bundle, dialog_id)
	if dialog.is_empty():
		return {"ok": false, "error": "Dialog nicht gefunden: %s" % dialog_id}

	var all_nodes: Array = dialog.get("nodes", [])
	var eligible: Array[Dictionary] = []
	for n in all_nodes:
		if typeof(n) != TYPE_DICTIONARY:
			continue
		var conds: Array = n.get("conditions", [])
		if conds.is_empty() or ConditionEvaluator.evaluate_all(bundle, save_data, current_room_id, conds, "AND"):
			eligible.append(n)

	if eligible.is_empty():
		return {"ok": false, "error": "Keine passenden Dialogzeilen vorhanden."}

	if not save_data["global_state"].has("dialog_progress"):
		save_data["global_state"]["dialog_progress"] = {}
	var prog_map: Dictionary = save_data["global_state"]["dialog_progress"]
	var prog: Dictionary = prog_map.get(dialog_id, {"times_played": 0, "seq_index": 0})

	var repeat_mode := str(dialog.get("repeat_mode", "always_same"))
	_queue.clear()
	if repeat_mode == "sequence_clamp":
		var idx := mini(int(prog.get("seq_index", 0)), eligible.size() - 1)
		_queue.append(eligible[idx])
		prog["seq_index"] = mini(idx + 1, eligible.size() - 1)
	elif repeat_mode == "sequence_cycle":
		var idx := int(prog.get("seq_index", 0)) % eligible.size()
		_queue.append(eligible[idx])
		prog["seq_index"] = (idx + 1) % eligible.size()
	else:
		for n in eligible:
			_queue.append(n)

	prog["times_played"] = int(prog.get("times_played", 0)) + 1
	prog_map[dialog_id] = prog

	_bundle = bundle
	_save_data = save_data
	_character_positions = character_positions
	_lock_manager = lock_manager
	_collected_actions.clear()
	active_dialog_id = dialog_id
	_queue_index = -1
	is_active = true

	if _lock_manager != null:
		_lock_token = _lock_manager.acquire_lock("dialog:" + dialog_id)

	var first_line := advance_line()
	return {"ok": true, "line": first_line}


func start_inline_lines(
	bundle: Dictionary,
	save_data: Dictionary,
	speaker_id: String,
	lines: Array[String],
	character_positions: Dictionary = {},
	lock_manager: Node = null,
	dialog_id_tag: String = "inline_blockade"
) -> Dictionary:
	## Startet eine mehrzeilige Direkt-Ansage (z. B. Weg-Blockade) ohne separaten Dialog-Eintrag.
	if is_active:
		abort_dialog()
	var clean_lines: Array[Dictionary] = []
	for i in range(lines.size()):
		var txt := str(lines[i]).strip_edges()
		if txt.is_empty():
			continue
		clean_lines.append({
			"id": "%s_%d" % [dialog_id_tag, i],
			"speaker_id": speaker_id,
			"text": txt,
			"display_mode": "speech_bubble",
			"duration_sec": 3.0,
			"animation": "talk",
			"actions": [],
		})
	if clean_lines.is_empty():
		return {"ok": false, "error": "Keine Textzeilen vorhanden."}
	_bundle = bundle
	_save_data = save_data
	_character_positions = character_positions
	_lock_manager = lock_manager
	_collected_actions.clear()
	_queue = clean_lines
	active_dialog_id = dialog_id_tag
	_queue_index = -1
	is_active = true
	if _lock_manager != null:
		_lock_token = _lock_manager.acquire_lock("dialog:" + dialog_id_tag)
	var first_line := advance_line()
	return {"ok": true, "line": first_line}


func advance_line() -> Dictionary:
	if not is_active:
		return {}
	_queue_index += 1
	if _queue_index >= _queue.size():
		return _finish_dialog()

	var node: Dictionary = _queue[_queue_index]
	var speaker_id := str(node.get("speaker_id", ""))
	var speaker_char := CharacterDocument.find_character(_bundle, speaker_id)
	var speaker_name := str(speaker_char.get("name", speaker_id if not speaker_id.is_empty() else "Erzähler"))

	var color_hex := str(node.get("text_color_override", "")).strip_edges()
	if color_hex.is_empty():
		color_hex = str(speaker_char.get("text_color", "#FFFFFF"))

	var facing_updates := _compute_facings_for_node(node, speaker_id)

	for act in node.get("actions", []):
		_collected_actions.append(act)

	var raw_anim := str(node.get("animation", "talk"))
	var resolved_anim := raw_anim
	if raw_anim == "talk" and not speaker_char.is_empty():
		var speaker_facing := str(facing_updates.get(speaker_id, speaker_char.get("default_facing", "front")))
		resolved_anim = CharacterDocument.get_talk_animation_id(speaker_char, speaker_facing)

	current_line_info = {
		"dialog_id": active_dialog_id,
		"node_id": str(node.get("id", "")),
		"speaker_id": speaker_id,
		"speaker_name": speaker_name,
		"text": str(node.get("text", "")),
		"text_color": color_hex,
		"font_id_override": str(node.get("font_id_override", "")).strip_edges(),
		"display_mode": str(node.get("display_mode", "speech_bubble")),
		"label_position": node.get("label_position", [512, 110]),
		"duration_sec": float(node.get("duration_sec", 3.0)),
		"auto_delay_before_sec": float(node.get("auto_delay_before_sec", 0.0)),
		"voice_audio_file": str(node.get("voice_audio_file", "")),
		"sfx_id": str(node.get("sfx_id", "")),
		"animation": resolved_anim,
		"facing_updates": facing_updates,
		"line_index": _queue_index,
		"total_lines": _queue.size(),
	}
	line_started.emit(current_line_info)
	return current_line_info


func abort_dialog() -> void:
	if not is_active:
		return
	_release_lock()
	is_active = false
	active_dialog_id = ""
	current_line_info = {}
	_queue.clear()
	_queue_index = -1


func _finish_dialog() -> Dictionary:
	var finished_id := active_dialog_id
	var actions_copy := _collected_actions.duplicate(true)
	_release_lock()
	is_active = false
	active_dialog_id = ""
	current_line_info = {}
	_queue.clear()
	_queue_index = -1
	dialog_finished.emit(finished_id, actions_copy)
	return {"finished": true, "dialog_id": finished_id, "pending_actions": actions_copy}


func _release_lock() -> void:
	if _lock_manager != null and _lock_token > 0:
		_lock_manager.release_lock(_lock_token)
	_lock_token = -1


func _compute_facings_for_node(node: Dictionary, speaker_id: String) -> Dictionary:
	var result: Dictionary = {}
	var sp_facing := str(node.get("speaker_facing", "keep"))
	if not speaker_id.is_empty() and sp_facing != "keep":
		result[speaker_id] = _resolve_facing(speaker_id, sp_facing, str(node.get("facing_target_id", "")))

	for other in node.get("other_facings", []):
		if typeof(other) != TYPE_DICTIONARY:
			continue
		var cid := str(other.get("character_id", ""))
		var fmode := str(other.get("facing", "keep"))
		var tid := str(other.get("target_id", ""))
		if not cid.is_empty() and fmode != "keep":
			result[cid] = _resolve_facing(cid, fmode, tid)
	return result


func _resolve_facing(char_id: String, facing_mode: String, target_id: String) -> String:
	if facing_mode in ["front", "back", "left", "right"]:
		return facing_mode
	if facing_mode == "look_at_target" and _character_positions.has(char_id) and _character_positions.has(target_id):
		var p_from: Vector2 = _character_positions[char_id]
		var p_to: Vector2 = _character_positions[target_id]
		return CharacterMover.direction_from_vector(p_to - p_from)
	return "front"
