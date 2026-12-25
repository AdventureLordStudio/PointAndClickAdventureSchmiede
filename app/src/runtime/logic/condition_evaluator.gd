class_name ConditionEvaluator
extends RefCounted

## Wertet grafisch erstellte Bedingungen (UND / ODER) gegen den strikt getrennten
## Spielstand (`global_state` und `room_states[room_id]`) aus.


static func evaluate_all(
	bundle: Dictionary,
	save_data: Dictionary,
	current_room_id: String,
	conditions: Array,
	logic_mode: String = "AND"
) -> bool:
	if conditions.is_empty():
		return true

	if logic_mode == "OR":
		for cond in conditions:
			if typeof(cond) == TYPE_DICTIONARY and evaluate_single(bundle, save_data, current_room_id, cond):
				return true
		return false

	# Standard: AND – alle Bedingungen müssen erfüllt sein
	for cond in conditions:
		if typeof(cond) == TYPE_DICTIONARY and not evaluate_single(bundle, save_data, current_room_id, cond):
			return false
	return true


static func evaluate_single(
	bundle: Dictionary,
	save_data: Dictionary,
	current_room_id: String,
	cond: Dictionary
) -> bool:
	var ctype := str(cond.get("type", ""))
	var subject := str(cond.get("subject", "")).strip_edges()
	var op := str(cond.get("operator", "=="))
	var expected: Variant = cond.get("value", true)
	var target_room := str(cond.get("room_id", "")).strip_edges()
	if target_room.is_empty():
		target_room = current_room_id

	var gstate: Dictionary = save_data.get("global_state", {})
	var rstates: Dictionary = save_data.get("room_states", {})
	var rstate: Dictionary = rstates.get(target_room, {})

	match ctype:
		"flag_equals":
			var actual_flag: bool = bool(gstate.get("flags", {}).get(subject, false))
			return _compare(actual_flag, _to_bool(expected), op)

		"object_state_equals":
			var obj_states: Dictionary = rstate.get("object_states", {})
			var actual_state: int = int(obj_states.get(subject, {}).get("state", 0))
			return _compare(actual_state, int(expected), op)

		"item_in_inventory":
			var has_it := InventoryService.has_item_in_inventory(save_data, subject)
			return _compare(has_it, _to_bool(expected), op)

		"item_status_equals":
			var st := InventoryService.get_item_state(bundle, save_data, subject)
			var actual_status := str(st.get("status", ""))
			return _compare(actual_status, str(expected), op)

		"npc_visible":
			var npc_states: Dictionary = gstate.get("npc_states", {})
			var actual_vis: bool = bool(npc_states.get(subject, {}).get("visible", true))
			return _compare(actual_vis, _to_bool(expected), op)

		"dialog_seen":
			var dlg_prog: Dictionary = gstate.get("dialog_progress", {})
			var seen_count := int(dlg_prog.get(subject, {}).get("times_played", 0))
			return _compare(seen_count > 0, _to_bool(expected), op)

		"puzzle_solved":
			var p_states: Dictionary = rstate.get("puzzle_states", {})
			var solved: bool = bool(p_states.get(subject, {}).get("solved", false))
			if not solved:
				# Auch global gespeicherte Rätsel-Flags berücksichtigen
				solved = bool(gstate.get("flags", {}).get("puzzle_solved_" + subject, false))
			return _compare(solved, _to_bool(expected), op)

		"room_visited":
			var check_room := subject if not subject.is_empty() else target_room
			var visited: bool = bool(rstates.get(check_room, {}).get("visited", false))
			return _compare(visited, _to_bool(expected), op)

		"chapter_is":
			var cur_chap := str(save_data.get("current_chapter_id", ""))
			return _compare(cur_chap, str(expected), op)

		"cutscene_played":
			var played: Array = gstate.get("played_cutscenes", [])
			return _compare(played.has(subject), _to_bool(expected), op)

		"room_background_is":
			var actual_bg := str(rstate.get("active_background_variant_id", "default"))
			if actual_bg.is_empty():
				actual_bg = "default"
			return _compare(actual_bg, str(expected), op)

	return false


static func _compare(actual: Variant, expected: Variant, op: String) -> bool:
	match op:
		"==":
			return actual == expected
		"!=":
			return actual != expected
		">=":
			return float(actual) >= float(expected)
		"<=":
			return float(actual) <= float(expected)
		">":
			return float(actual) > float(expected)
		"<":
			return float(actual) < float(expected)
	return actual == expected


static func _to_bool(val: Variant) -> bool:
	if typeof(val) == TYPE_BOOL:
		return val
	var s := str(val).strip_edges().to_lower()
	return s in ["true", "1", "ja", "yes", "wahr"]
