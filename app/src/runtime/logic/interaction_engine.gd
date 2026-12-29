class_name InteractionEngine
extends RefCounted

## Zentrale Point-and-Click-Interaktions- & Ereignis-Engine (Stufe 5).
## - Führt klassische Aktionen aus (Schauen, Nehmen, Benutzen, Reden, Item-auf-Objekt/NPC, Kombinieren)
## - Erzwingt die zentrale Aktionssperre (ActionLockManager): keine Doppelaktionen!
## - Wertet Wenn-Dann-Regeln (UND/ODER) aus und führt verzögerte Folgeaktionen aus (z. B. Müllhaufen Variante 2)

var _pending_delayed: Array[Dictionary] = [] # {"remaining_sec": float, "actions": Array, "lock_token": int, "room_id": String}


func perform_action(
	bundle: Dictionary,
	save_data: Dictionary,
	room_id: String,
	trigger: String,
	target_id: String,
	with_item_id: String = "",
	lock_manager: Node = null,
	dialog_runner: DialogRunner = null,
	character_positions: Dictionary = {}
) -> Dictionary:
	# Harte zentrale Aktionssperre (Pflicht-Test #7)
	if lock_manager != null and lock_manager.is_locked():
		return {
			"ok": false,
			"blocked_by_lock": true,
			"active_lock_reason": lock_manager.get_active_reason(),
			"message": "Aktion gesperrt – bitte warte, bis die laufende Aktion beendet ist.",
		}

	var action_token := -1
	if lock_manager != null:
		action_token = lock_manager.try_start_exclusive_action("interaction:" + trigger)
		if action_token < 0:
			return {"ok": false, "blocked_by_lock": true, "message": "Aktionsleiste ist gesperrt."}

	var matched_rules: Array[String] = []
	var results_log: Array[Dictionary] = []
	var started_dialog_id := ""
	var room_changed_to := ""
	var triggered_epilog := false

	var rules := EventDocument.get_rules(bundle)
	for rule in rules:
		if not _rule_matches_trigger(rule, room_id, trigger, target_id, with_item_id):
			continue
		var conds: Array = rule.get("conditions", [])
		var logic_mode := str(rule.get("logic_mode", "AND"))
		if not ConditionEvaluator.evaluate_all(bundle, save_data, room_id, conds, logic_mode):
			continue

		matched_rules.append(str(rule["id"]))
		var exec_res := execute_actions(
			bundle, save_data, room_id, rule.get("actions", []), lock_manager, dialog_runner, character_positions
		)
		results_log.append_array(exec_res["log"])
		if not str(exec_res["started_dialog_id"]).is_empty():
			started_dialog_id = str(exec_res["started_dialog_id"])
		if not str(exec_res["room_changed_to"]).is_empty():
			room_changed_to = str(exec_res["room_changed_to"])
		if bool(exec_res.get("triggered_epilog", false)):
			triggered_epilog = true

		if bool(rule.get("stop_after_match", true)):
			break

	# Interaktions-Sperre freigeben (falls ein Dialog oder eine verzögerte Aktion gestartet wurde,
	# hält deren eigenes Token die Sperre sicher weiter aktiv!)
	if lock_manager != null and action_token > 0:
		lock_manager.release_lock(action_token)

	return {
		"ok": not matched_rules.is_empty(),
		"blocked_by_lock": false,
		"matched_rules": matched_rules,
		"started_dialog_id": started_dialog_id,
		"room_changed_to": room_changed_to,
		"triggered_epilog": triggered_epilog,
		"log": results_log,
	}


func execute_actions(
	bundle: Dictionary,
	save_data: Dictionary,
	room_id: String,
	actions: Array,
	lock_manager: Node = null,
	dialog_runner: DialogRunner = null,
	character_positions: Dictionary = {}
) -> Dictionary:
	var log: Array[Dictionary] = []
	var started_dialog_id := ""
	var room_changed_to := ""

	var room_data: Dictionary = bundle.get("rooms", {}).get(room_id, {})
	var room_state := StateSchema.ensure_room_state(save_data, room_id)

	for raw_act in actions:
		if typeof(raw_act) != TYPE_DICTIONARY:
			continue
		var atype := str(raw_act.get("type", ""))
		var target := str(raw_act.get("target", ""))
		var val: Variant = raw_act.get("value", "")

		match atype:
			"set_flag":
				save_data["global_state"]["flags"][target] = ConditionEvaluator._to_bool(val)
				log.append({"type": atype, "target": target, "value": save_data["global_state"]["flags"][target]})

			"set_object_state":
				if not room_state["object_states"].has(target):
					room_state["object_states"][target] = {}
				room_state["object_states"][target]["state"] = int(val)
				log.append({"type": atype, "target": target, "value": int(val)})

			"set_object_visible":
				if not room_state["object_states"].has(target):
					room_state["object_states"][target] = {}
				room_state["object_states"][target]["visible"] = ConditionEvaluator._to_bool(val)
				log.append({"type": atype, "target": target, "visible": ConditionEvaluator._to_bool(val)})

			"set_npc_visible":
				if not save_data["global_state"].has("npc_states"):
					save_data["global_state"]["npc_states"] = {}
				if not save_data["global_state"]["npc_states"].has(target):
					save_data["global_state"]["npc_states"][target] = {}
				save_data["global_state"]["npc_states"][target]["visible"] = ConditionEvaluator._to_bool(val)
				if raw_act.has("room_id") and not str(raw_act["room_id"]).is_empty():
					save_data["global_state"]["npc_states"][target]["room_id"] = str(raw_act["room_id"])
				log.append({"type": atype, "target": target, "visible": ConditionEvaluator._to_bool(val)})

			"reveal_item":
				var rev_ok := InventoryService.reveal_item(bundle, save_data, target)
				log.append({"type": atype, "target": target, "ok": rev_ok})

			"pickup_item":
				var pick_res := InventoryService.pickup_item(bundle, save_data, room_data, target)
				log.append({"type": atype, "target": target, "result": pick_res})

			"use_inventory_item":
				var use_res := InventoryService.use_item(bundle, save_data, target, true, str(val) if not str(val).is_empty() else "use_item_default")
				log.append({"type": atype, "target": target, "result": use_res})

			"give_item_to_npc":
				var give_res := InventoryService.give_item_to_npc(bundle, save_data, target, str(val))
				log.append({"type": atype, "target": target, "npc": str(val), "result": give_res})

			"lose_item_in_room":
				var drop_room := str(raw_act.get("room_id", room_id))
				var pos_arr: Array = raw_act.get("position", [400, 560])
				var drop_pos := Vector2(float(pos_arr[0]), float(pos_arr[1])) if pos_arr.size() >= 2 else Vector2(400, 560)
				var lose_res := InventoryService.lose_item_in_room(
					bundle, save_data, target, drop_room, drop_pos,
					bool(raw_act.get("hide_until_lit", false)),
					int(raw_act.get("min_light_level", 0))
				)
				log.append({"type": atype, "target": target, "result": lose_res})

			"show_dialog":
				if dialog_runner != null:
					var dlg_res := dialog_runner.start_dialog(bundle, save_data, target, character_positions, lock_manager, room_id)
					if dlg_res["ok"]:
						started_dialog_id = target
					log.append({"type": atype, "target": target, "result": dlg_res})
				else:
					started_dialog_id = target
					log.append({"type": atype, "target": target})

			"change_room":
				save_data["current_room_id"] = target
				StateSchema.ensure_room_state(save_data, target)["visited"] = true
				room_changed_to = target
				log.append({"type": atype, "target": target})

			"set_room_background":
				var target_bg_room := str(raw_act.get("room_id", room_id)).strip_edges()
				if target_bg_room.is_empty():
					target_bg_room = room_id
				var bg_rstate := StateSchema.ensure_room_state(save_data, target_bg_room)
				bg_rstate["active_background_variant_id"] = target if not target.is_empty() else "default"
				log.append({"type": atype, "room_id": target_bg_room, "variant_id": bg_rstate["active_background_variant_id"]})

			"play_background_sequence":
				## Spielt mehrere Hintergrundbilder mit definierter Verzögerung nacheinander ab
				## (für JEDEN beliebigen Raum, z. B. "4b, 4c" oder mit eigener Zeit "4b:0.5, 4c:0.8").
				var seq_room := str(raw_act.get("room_id", room_id)).strip_edges()
				if seq_room.is_empty():
					seq_room = room_id
				var seq_steps: Array = raw_act.get("steps", [])
				if seq_steps.is_empty() and not str(val).strip_edges().is_empty():
					var def_delay := maxf(0.05, float(raw_act.get("delay_sec", 0.45)))
					if target.is_valid_float() and float(target) > 0.0:
						def_delay = float(target)
					elif not target.is_empty() and bundle.get("rooms", {}).has(target):
						seq_room = target
					for part in str(val).split(","):
						var raw_p := part.strip_edges()
						if raw_p.is_empty():
							continue
						if raw_p.contains(":"):
							var kv := raw_p.split(":", false, 1)
							var vid_s := kv[0].strip_edges()
							var d_s := float(kv[1].strip_edges()) if kv.size() > 1 and kv[1].strip_edges().is_valid_float() else def_delay
							seq_steps.append({"variant_id": vid_s, "delay_sec": maxf(0.05, d_s)})
						else:
							seq_steps.append({"variant_id": raw_p, "delay_sec": def_delay})
				var cumulative_delay := 0.0
				for s_idx in range(seq_steps.size()):
					var step_dict: Dictionary = seq_steps[s_idx]
					var vid := str(step_dict.get("variant_id", "default"))
					var step_delay := maxf(0.0, float(step_dict.get("delay_sec", 0.4)))
					if s_idx == 0 and step_delay <= 0.001:
						var rs0 := StateSchema.ensure_room_state(save_data, seq_room)
						rs0["active_background_variant_id"] = vid
					else:
						cumulative_delay += maxf(0.05, step_delay)
						var tok_bg := -1
						if lock_manager != null:
							tok_bg = lock_manager.acquire_lock("bg_sequence:" + vid)
						_pending_delayed.append({
							"remaining_sec": cumulative_delay,
							"actions": [{"type": "set_room_background", "target": vid, "room_id": seq_room}],
							"lock_token": tok_bg,
							"room_id": seq_room,
						})
				log.append({"type": atype, "room_id": seq_room, "step_count": seq_steps.size()})

			"animate_object_states":
				## Animiert JEDES beliebige frei platzierte Objekt (z. B. Schrank, Truhe, Tür) mit Verzögerung
				## über mehrere Zustandsbilder (z. B. "1, 2" oder "1:0.4, 2:0.5") und speichert den Endzustand.
				var anim_steps: Array = []
				var step_d := maxf(0.05, float(raw_act.get("delay_sec", 0.35)))
				var raw_states: Array = raw_act.get("states", [])
				if not raw_states.is_empty():
					for sv in raw_states:
						anim_steps.append({"state": int(sv), "delay_sec": step_d})
				elif not str(val).strip_edges().is_empty():
					for part in str(val).split(","):
						var raw_p := part.strip_edges()
						if raw_p.is_empty():
							continue
						if raw_p.contains(":"):
							var kv := raw_p.split(":", false, 1)
							var st_v := int(kv[0].strip_edges())
							var d_s := float(kv[1].strip_edges()) if kv.size() > 1 and kv[1].strip_edges().is_valid_float() else step_d
							anim_steps.append({"state": st_v, "delay_sec": maxf(0.05, d_s)})
						else:
							anim_steps.append({"state": int(raw_p), "delay_sec": step_d})
				var cum := 0.0
				for a_idx in range(anim_steps.size()):
					var st_val := int(anim_steps[a_idx]["state"])
					var st_delay := float(anim_steps[a_idx]["delay_sec"])
					if a_idx == 0 and bool(raw_act.get("immediate_first", true)):
						if not room_state["object_states"].has(target):
							room_state["object_states"][target] = {}
						room_state["object_states"][target]["state"] = st_val
					else:
						cum += maxf(0.05, st_delay)
						var tok_obj := -1
						if lock_manager != null:
							tok_obj = lock_manager.acquire_lock("obj_anim:" + target)
						_pending_delayed.append({
							"remaining_sec": cum,
							"actions": [{"type": "set_object_state", "target": target, "value": st_val}],
							"lock_token": tok_obj,
							"room_id": room_id,
						})
				log.append({"type": atype, "target": target, "step_count": anim_steps.size()})

			"play_sfx":
				log.append({"type": atype, "sfx_id": target})

			"trigger_epilog":
				log.append({"type": atype})
				return {
					"log": log,
					"started_dialog_id": started_dialog_id,
					"room_changed_to": room_changed_to,
					"triggered_epilog": true,
				}

			"delayed_followup":
				var delay_sec := maxf(0.1, float(raw_act.get("delay_sec", 1.5)))
				var sub_actions: Array = raw_act.get("followup_actions", [])
				var delay_tok := -1
				if lock_manager != null:
					delay_tok = lock_manager.acquire_lock("delayed_followup")
				_pending_delayed.append({
					"remaining_sec": delay_sec,
					"actions": sub_actions,
					"lock_token": delay_tok,
					"room_id": room_id,
				})
				log.append({"type": atype, "delay_sec": delay_sec})

	return {
		"log": log,
		"started_dialog_id": started_dialog_id,
		"room_changed_to": room_changed_to,
		"triggered_epilog": false,
	}


func advance_delayed_followups(
	delta: float,
	bundle: Dictionary,
	save_data: Dictionary,
	lock_manager: Node = null,
	dialog_runner: DialogRunner = null,
	character_positions: Dictionary = {}
) -> Array[Dictionary]:
	## Verarbeitet laufende Verzögerungen (z. B. 1,5 Sek. Pause bei Müllhaufen Variante 2).
	## Startet die Folgeaktionen erst, sobald ein eventuell laufender erster Dialog beendet ist.
	var executed: Array[Dictionary] = []
	if _pending_delayed.is_empty():
		return executed
	if dialog_runner != null and dialog_runner.is_active:
		return executed

	var i := 0
	while i < _pending_delayed.size():
		var item: Dictionary = _pending_delayed[i]
		item["remaining_sec"] = float(item["remaining_sec"]) - delta
		if float(item["remaining_sec"]) <= 0.0:
			_pending_delayed.remove_at(i)
			var res := execute_actions(
				bundle, save_data, str(item["room_id"]), item["actions"], lock_manager, dialog_runner, character_positions
			)
			if lock_manager != null and int(item["lock_token"]) > 0:
				lock_manager.release_lock(int(item["lock_token"]))
			executed.append(res)
		else:
			i += 1
	return executed


func has_pending_followups() -> bool:
	return not _pending_delayed.is_empty()


func _rule_matches_trigger(rule: Dictionary, room_id: String, trigger: String, target_id: String, with_item_id: String) -> bool:
	if str(rule.get("trigger", "")) != trigger:
		return false
	var rule_room := str(rule.get("room_id", "")).strip_edges()
	if not rule_room.is_empty() and rule_room != room_id:
		return false
	var rule_target := str(rule.get("target_id", "")).strip_edges()
	if not rule_target.is_empty() and rule_target != target_id:
		return false
	var rule_item := str(rule.get("with_item_id", "")).strip_edges()
	if not rule_item.is_empty() and rule_item != with_item_id:
		return false
	return true
