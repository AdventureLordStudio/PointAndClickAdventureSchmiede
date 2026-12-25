class_name PuzzleEngine
extends RefCounted

## Laufzeit-Engine für alle Rätselarten (Stufe 6).
## Speichert sämtliche Rätsel- und Sockelzustände STRENG raumbezogen unter
## `save_data["room_states"][puzzle_room_id]["puzzle_states"][puzzle_id]`,
## sodass Kristalle/Sockel niemals in anderen Räumen auftauchen können (Pflicht-Test #13).


static func get_puzzle_runtime_state(bundle: Dictionary, save_data: Dictionary, puzzle_id: String) -> Dictionary:
	var puzzle := PuzzleDocument.find_puzzle(bundle, puzzle_id)
	if puzzle.is_empty():
		return {}
	var room_id := str(puzzle.get("room_id", ""))
	var rstate := StateSchema.ensure_room_state(save_data, room_id)
	var pstates: Dictionary = rstate["puzzle_states"]
	if not pstates.has(puzzle_id):
		if str(puzzle.get("type", "")) == "sequence":
			pstates[puzzle_id] = {
				"solved": false,
				"entered_sequence": [],
				"missing_clue_attempts": 0,
			}
		else:
			pstates[puzzle_id] = {
				"solved": false,
				"sockets": {}, # socket_id -> {"item_id": String, "locked": bool}
			}
	return pstates[puzzle_id]


# --- Rätselart A: Reihenfolge-Rätsel (z. B. zwei Säulen, 15 Schritte) ---

static func press_sequence_element(
	bundle: Dictionary,
	save_data: Dictionary,
	puzzle_id: String,
	element_id: String
) -> Dictionary:
	var puzzle := PuzzleDocument.find_puzzle(bundle, puzzle_id)
	if puzzle.is_empty() or str(puzzle.get("type", "")) != "sequence":
		return {"ok": false, "status": "not_found", "feedback": "Rätsel nicht gefunden."}

	var st := get_puzzle_runtime_state(bundle, save_data, puzzle_id)
	if bool(st.get("solved", false)):
		return {"ok": true, "status": "already_solved", "solved": true, "feedback": str(puzzle.get("solved_feedback", ""))}

	# 1. Prüfe, ob alle erforderlichen Hinweise bereits gefunden wurden
	var req_clues: Array = puzzle.get("required_clue_flags", [])
	var flags: Dictionary = save_data.get("global_state", {}).get("flags", {})
	var missing_clues := false
	for flag_name in req_clues:
		var fn := str(flag_name).strip_edges()
		if not fn.is_empty() and not bool(flags.get(fn, false)):
			missing_clues = true
			break

	if missing_clues:
		var attempts := int(st.get("missing_clue_attempts", 0))
		st["missing_clue_attempts"] = attempts + 1
		var feedbacks: Array = puzzle.get("missing_clue_feedbacks", [])
		var fb := "Irgendwas stimmt nicht."
		if not feedbacks.is_empty():
			fb = str(feedbacks[mini(attempts, feedbacks.size() - 1)])
		return {
			"ok": false,
			"status": "missing_clues",
			"solved": false,
			"attempt": attempts + 1,
			"feedback": fb,
		}

	# 2. Exakte Prüfung gegen die konfigurierte target_sequence
	var target: Array = puzzle.get("target_sequence", [])
	if target.is_empty():
		return {"ok": false, "status": "empty_target", "solved": false, "feedback": "Keine Ziel-Reihenfolge definiert."}

	var entered: Array = st.get("entered_sequence", [])
	var expected_el := str(target[entered.size()])
	if element_id != expected_el:
		st["entered_sequence"] = []
		return {
			"ok": false,
			"status": "wrong_step",
			"solved": false,
			"progress": 0,
			"total": target.size(),
			"feedback": str(puzzle.get("wrong_step_feedback", "Falscher Schritt – zurückgesetzt.")),
		}

	entered.append(element_id)
	st["entered_sequence"] = entered

	if entered.size() >= target.size():
		st["solved"] = true
		var sflag := str(puzzle.get("solved_flag", "")).strip_edges()
		if not sflag.is_empty():
			save_data["global_state"]["flags"][sflag] = true
		save_data["global_state"]["flags"]["puzzle_solved_" + puzzle_id] = true
		return {
			"ok": true,
			"status": "solved",
			"solved": true,
			"progress": entered.size(),
			"total": target.size(),
			"feedback": str(puzzle.get("solved_feedback", "Rätsel gelöst!")),
		}

	return {
		"ok": true,
		"status": "step_ok",
		"solved": false,
		"progress": entered.size(),
		"total": target.size(),
		"feedback": str(puzzle.get("step_ok_feedback", "")),
	}


# --- Rätselart B: Sockel- / Kristallrätsel (Größe & Position getrennt, Fixierung, Tor) ---

static func place_item_in_socket(
	bundle: Dictionary,
	save_data: Dictionary,
	puzzle_id: String,
	socket_id: String,
	item_id: String
) -> Dictionary:
	var puzzle := PuzzleDocument.find_puzzle(bundle, puzzle_id)
	if puzzle.is_empty() or str(puzzle.get("type", "")) != "socket_match":
		return {"ok": false, "result": "not_found", "feedback": "Sockel-Rätsel nicht gefunden."}

	if not InventoryService.has_item_in_inventory(save_data, item_id):
		return {"ok": false, "result": "not_in_inventory", "feedback": "Dieser Gegenstand ist nicht im Inventar."}

	var socket_def := _find_socket_def(puzzle, socket_id)
	var item_def := _find_puzzle_item_def(puzzle, item_id)
	if socket_def.is_empty() or item_def.is_empty():
		return {"ok": false, "result": "invalid_target", "feedback": "Ungültiger Sockel oder Gegenstand."}

	var st := get_puzzle_runtime_state(bundle, save_data, puzzle_id)
	var sockets_state: Dictionary = st["sockets"]

	# Regel 3: In jedem Sockel kann nur EIN Kristall liegen
	if sockets_state.has(socket_id) and not str(sockets_state[socket_id].get("item_id", "")).is_empty():
		return {
			"ok": false,
			"result": "occupied",
			"feedback": str(puzzle.get("feedback_occupied", "Sockel ist bereits belegt.")),
		}

	# Regel 1, 2 & 6: Größenprüfung STRIKT getrennt von Positionsprüfung!
	var item_size := str(item_def.get("size", "small"))
	var accepted_size := str(socket_def.get("accepted_size", "small"))
	if item_size != accepted_size:
		return {
			"ok": false,
			"result": "wrong_size",
			"feedback": str(puzzle.get("feedback_wrong_size", "Passt von der Größe nicht hinein.")),
			"sfx": "",
		}

	# Größe passt -> Kristall aus dem Inventar nehmen und in den Sockel einsetzen
	save_data["player"]["inventory_item_ids"].erase(item_id)
	var ist := InventoryService.get_item_state(bundle, save_data, item_id)
	if not ist.is_empty():
		ist["status"] = "in_socket"
		ist["room_id"] = str(puzzle.get("room_id", ""))

	var is_correct_socket := (str(socket_def.get("expected_item_id", "")) == item_id)
	var should_lock := is_correct_socket and bool(puzzle.get("lock_on_correct", true))
	sockets_state[socket_id] = {
		"item_id": item_id,
		"locked": should_lock,
	}

	if not is_correct_socket:
		# Richtige Größe, falscher Sockel -> "Dummp", NICHT fixiert (kann herausgenommen werden)
		return {
			"ok": true,
			"result": "wrong_socket",
			"locked": false,
			"all_solved": false,
			"feedback": str(puzzle.get("feedback_wrong_socket", "Dummp")),
			"sfx": str(puzzle.get("sfx_wrong_socket", "sfx_dummp")),
		}

	# Richtige Größe & richtige Position -> "Klick", dauerhaft fixiert!
	var all_correct := _are_all_sockets_correctly_filled(puzzle, sockets_state)
	if all_correct:
		st["solved"] = true
		var room_id := str(puzzle.get("room_id", ""))
		var rstate := StateSchema.ensure_room_state(save_data, room_id)
		var door_id := str(puzzle.get("open_door_object_id", "")).strip_edges()
		if not door_id.is_empty():
			if not rstate["object_states"].has(door_id):
				rstate["object_states"][door_id] = {}
			rstate["object_states"][door_id]["state"] = "open"
			rstate["object_states"][door_id]["visible"] = true
		var variant := str(puzzle.get("opened_scene_variant", "tor_offen")).strip_edges()
		if not variant.is_empty():
			rstate["scene_variant"] = variant
		var sflag := str(puzzle.get("solved_flag", "")).strip_edges()
		if not sflag.is_empty():
			save_data["global_state"]["flags"][sflag] = true
		save_data["global_state"]["flags"]["puzzle_solved_" + puzzle_id] = true

		return {
			"ok": true,
			"result": "all_solved",
			"locked": true,
			"all_solved": true,
			"door_opened": not door_id.is_empty(),
			"fade_screen": bool(puzzle.get("fade_screen_on_solve", true)),
			"feedback": str(puzzle.get("feedback_all_solved", "RUMMMMS")),
			"sfx": str(puzzle.get("sfx_all_solved", "sfx_rummms")),
			"step_feedback": str(puzzle.get("feedback_correct_socket", "Klick")),
		}

	return {
		"ok": true,
		"result": "correct_socket",
		"locked": should_lock,
		"all_solved": false,
		"feedback": str(puzzle.get("feedback_correct_socket", "Klick")),
		"sfx": str(puzzle.get("sfx_correct_socket", "sfx_klick")),
	}


static func remove_item_from_socket(
	bundle: Dictionary,
	save_data: Dictionary,
	puzzle_id: String,
	socket_id: String
) -> Dictionary:
	var puzzle := PuzzleDocument.find_puzzle(bundle, puzzle_id)
	if puzzle.is_empty() or str(puzzle.get("type", "")) != "socket_match":
		return {"ok": false, "result": "not_found", "feedback": "Rätsel nicht gefunden."}

	var st := get_puzzle_runtime_state(bundle, save_data, puzzle_id)
	var sockets_state: Dictionary = st["sockets"]
	if not sockets_state.has(socket_id):
		return {"ok": false, "result": "empty", "feedback": "In diesem Sockel liegt kein Kristall."}

	var entry: Dictionary = sockets_state[socket_id]
	# Regel 5: Fixierter Kristall kann NIEMALS wieder herausgenommen werden!
	if bool(entry.get("locked", false)):
		return {
			"ok": false,
			"result": "locked",
			"feedback": str(puzzle.get("feedback_locked", "Dieser Kristall ist fest fixiert.")),
		}

	if not bool(puzzle.get("allow_remove_on_wrong", true)):
		return {"ok": false, "result": "not_allowed", "feedback": "Kann nicht herausgenommen werden."}

	var item_id := str(entry.get("item_id", ""))
	sockets_state.erase(socket_id)
	if not item_id.is_empty():
		var inv: Array = save_data["player"]["inventory_item_ids"]
		if not inv.has(item_id):
			inv.append(item_id)
		var ist := InventoryService.get_item_state(bundle, save_data, item_id)
		if not ist.is_empty():
			ist["status"] = "in_inventory"
			ist["room_id"] = ""

	return {"ok": true, "result": "removed", "item_id": item_id, "feedback": "Kristall wieder herausgenommen."}


static func build_room_puzzle_visuals(bundle: Dictionary, save_data: Dictionary, room_id: String) -> Dictionary:
	## Baut beim Laden/Betreten eines Raums ausschließlich die Rätseldarstellung
	## für DIESEN konkreten Raum aus dem gespeicherten logischen Zustand neu auf.
	var payload := StateSchema.get_isolated_room_restore_payload(save_data, room_id)
	var rstate: Dictionary = payload["room_state"]
	var pstates: Dictionary = rstate.get("puzzle_states", {})

	var visible_sockets: Array[Dictionary] = []
	for p in PuzzleDocument.get_puzzles(bundle):
		if str(p.get("room_id", "")) != room_id:
			continue
		if str(p.get("type", "")) == "socket_match":
			var pid := str(p["id"])
			var pst: Dictionary = pstates.get(pid, {})
			var s_map: Dictionary = pst.get("sockets", {})
			for sdef in p.get("sockets", []):
				var sid := str(sdef.get("socket_id", ""))
				var occ: Dictionary = s_map.get(sid, {})
				visible_sockets.append({
					"puzzle_id": pid,
					"socket_id": sid,
					"label": str(sdef.get("label", sid)),
					"accepted_size": str(sdef.get("accepted_size", "small")),
					"position": sdef.get("position", [0, 0]),
					"item_id": str(occ.get("item_id", "")),
					"locked": bool(occ.get("locked", false)),
				})

	return {
		"room_id": room_id,
		"scene_variant": str(rstate.get("scene_variant", "default")),
		"object_states": rstate.get("object_states", {}).duplicate(true),
		"sockets": visible_sockets,
	}


static func _find_socket_def(puzzle: Dictionary, socket_id: String) -> Dictionary:
	for s in puzzle.get("sockets", []):
		if str(s.get("socket_id", "")) == socket_id:
			return s
	return {}


static func _find_puzzle_item_def(puzzle: Dictionary, item_id: String) -> Dictionary:
	for it in puzzle.get("items", []):
		if str(it.get("item_id", "")) == item_id:
			return it
	return {}


static func _are_all_sockets_correctly_filled(puzzle: Dictionary, sockets_state: Dictionary) -> bool:
	var sockets: Array = puzzle.get("sockets", [])
	if sockets.is_empty():
		return false
	for s in sockets:
		var sid := str(s.get("socket_id", ""))
		var expected := str(s.get("expected_item_id", ""))
		if not sockets_state.has(sid):
			return false
		var entry: Dictionary = sockets_state[sid]
		if str(entry.get("item_id", "")) != expected:
			return false
	return true
