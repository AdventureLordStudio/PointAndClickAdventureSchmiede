class_name InventoryService
extends RefCounted

## Zentrale Laufzeit-Logik für Gegenstände & Inventar (Stufe 4).
## Arbeitet streng auf dem Spielstand (`save_data`) und den Gegenstands-Definitionen
## (`bundle["items"]`). Garantiert konsistente Zustände für Aufnehmen, Verbrauch,
## Wiederverwendung, Übergabe an NPCs, Verlieren & Wiederfinden, Dunkelheit/Licht
## sowie Gegenstands-Kombinationen.


static func initialize_runtime_item_states(bundle: Dictionary, save_data: Dictionary) -> void:
	if not save_data.has("global_state") or typeof(save_data["global_state"]) != TYPE_DICTIONARY:
		save_data["global_state"] = {}
	if not save_data["global_state"].has("item_states"):
		save_data["global_state"]["item_states"] = {}
	if not save_data.has("player") or typeof(save_data["player"]) != TYPE_DICTIONARY:
		save_data["player"] = {"inventory_item_ids": []}

	var item_states: Dictionary = save_data["global_state"]["item_states"]
	var inv: Array = save_data["player"].get("inventory_item_ids", [])

	for raw_item in ItemDocument.get_items(bundle):
		var item := ItemDocument.ensure_item_defaults(raw_item)
		var iid := str(item["id"])
		if item_states.has(iid):
			continue
		var loc: Dictionary = item.get("initial_location", {})
		var props: Dictionary = item.get("properties", {})
		var init_state := str(item.get("initial_state", "in_room"))
		item_states[iid] = {
			"status": init_state,
			"room_id": str(loc.get("room_id", "")),
			"position": loc.get("position", [360, 500]).duplicate(),
			"npc_id": str(loc.get("npc_id", "")),
			"hidden": bool(item.get("hidden_by_default", false)) or init_state == "hidden",
			"min_light_level": int(item.get("reveal_requirements", {}).get("min_light_level", 0)),
			"charge": int(props.get("charge", 0)),
			"active": bool(props.get("active_by_default", false)),
			"use_count": 0,
		}
		if init_state == "in_inventory" and not inv.has(iid):
			inv.append(iid)
	save_data["player"]["inventory_item_ids"] = inv


static func get_item_state(bundle: Dictionary, save_data: Dictionary, item_id: String) -> Dictionary:
	initialize_runtime_item_states(bundle, save_data)
	return save_data["global_state"]["item_states"].get(item_id, {})


static func has_item_in_inventory(save_data: Dictionary, item_id: String) -> bool:
	var inv: Array = save_data.get("player", {}).get("inventory_item_ids", [])
	return inv.has(item_id)


static func get_active_light_level(bundle: Dictionary, save_data: Dictionary) -> int:
	## Berechnet die aktuelle Lichtstärke aus allen aktiven Licht-Gegenständen im Inventar.
	initialize_runtime_item_states(bundle, save_data)
	var inv: Array = save_data.get("player", {}).get("inventory_item_ids", [])
	var max_light := 0
	for iid in inv:
		var item := ItemDocument.find_item(bundle, str(iid))
		if item.is_empty():
			continue
		var props: Dictionary = item.get("properties", {})
		if not bool(props.get("emits_light", false)):
			continue
		var st := get_item_state(bundle, save_data, str(iid))
		if not bool(st.get("active", false)):
			continue
		if bool(props.get("has_limited_charge", false)) and int(st.get("charge", 0)) <= 0:
			continue
		max_light = maxi(max_light, int(props.get("light_strength", 0)))
	return max_light


static func is_item_visible_in_room(bundle: Dictionary, save_data: Dictionary, room: Dictionary, item_id: String) -> bool:
	var item := ItemDocument.find_item(bundle, item_id)
	if item.is_empty():
		return false
	var st := get_item_state(bundle, save_data, item_id)
	var status := str(st.get("status", ""))
	if status != "in_room" and status != "lost_in_room" and status != "hidden":
		return false
	if str(st.get("room_id", "")) != str(room.get("id", "")):
		return false

	# Flag-Prüfung falls der Gegenstand erst aufgedeckt werden muss
	var req: Dictionary = item.get("reveal_requirements", {})
	var req_flag := str(req.get("required_flag", "")).strip_edges()
	var flags: Dictionary = save_data.get("global_state", {}).get("flags", {})
	if bool(st.get("hidden", false)):
		if not req_flag.is_empty() and not bool(flags.get(req_flag, false)):
			return false
		# Wenn kein Flag nötig ist, aber das Objekt explizit versteckt ist und KEIN Lichtproblem hat, bleibt es versteckt bis aufgedeckt
		var item_light_need := maxi(int(req.get("min_light_level", 0)), int(st.get("min_light_level", 0)))
		if req_flag.is_empty() and item_light_need <= 0 and not bool(room.get("is_dark", false)):
			return false

	# Dunkelheits- & Lichtstärken-Prüfung
	var room_light_need := int(room.get("required_light_level", 0)) if bool(room.get("is_dark", false)) else 0
	var needed_light := maxi(room_light_need, maxi(int(req.get("min_light_level", 0)), int(st.get("min_light_level", 0))))
	if needed_light > 0:
		var current_light := get_active_light_level(bundle, save_data)
		if current_light < needed_light:
			return false
	return true


static func get_visible_items_in_room(bundle: Dictionary, save_data: Dictionary, room: Dictionary) -> Array[Dictionary]:
	initialize_runtime_item_states(bundle, save_data)
	var visible: Array[Dictionary] = []
	for raw_item in ItemDocument.get_items(bundle):
		var iid := str(raw_item.get("id", ""))
		if is_item_visible_in_room(bundle, save_data, room, iid):
			visible.append(raw_item)
	return visible


static func reveal_item(bundle: Dictionary, save_data: Dictionary, item_id: String) -> bool:
	var st := get_item_state(bundle, save_data, item_id)
	if st.is_empty():
		return false
	st["hidden"] = false
	if str(st.get("status", "")) == "hidden":
		st["status"] = "in_room"
	return true


static func pickup_item(bundle: Dictionary, save_data: Dictionary, room: Dictionary, item_id: String) -> Dictionary:
	if not is_item_visible_in_room(bundle, save_data, room, item_id):
		return {"ok": false, "reason": "not_visible", "message": "Dieser Gegenstand ist hier noch nicht erkennbar."}
	var st := get_item_state(bundle, save_data, item_id)
	var inv: Array = save_data["player"]["inventory_item_ids"]
	if not inv.has(item_id):
		inv.append(item_id)
	st["status"] = "in_inventory"
	st["room_id"] = ""
	st["hidden"] = false
	return {"ok": true, "reason": "picked_up", "message": "Gegenstand ins Inventar aufgenommen."}


static func use_item(
	bundle: Dictionary,
	save_data: Dictionary,
	item_id: String,
	action_succeeded: bool,
	consume_override: String = "use_item_default"
) -> Dictionary:
	## Verwendet einen Gegenstand aus dem Inventar.
	## WICHTIG: Ein verbrauchbarer Gegenstand verschwindet NUR bei `action_succeeded == true`!
	if not has_item_in_inventory(save_data, item_id):
		return {"ok": false, "consumed": false, "message": "Gegenstand befindet sich nicht im Inventar."}

	var item := ItemDocument.find_item(bundle, item_id)
	if item.is_empty():
		return {"ok": false, "consumed": false, "message": "Unbekannter Gegenstand."}

	if not action_succeeded:
		return {"ok": false, "consumed": false, "message": "Aktion nicht erfolgreich – Gegenstand bleibt im Inventar."}

	var st := get_item_state(bundle, save_data, item_id)
	st["use_count"] = int(st.get("use_count", 0)) + 1

	var should_consume := false
	match consume_override:
		"consume":
			should_consume = not bool(item.get("keep_in_inventory", false))
		"keep":
			should_consume = false
		_:
			should_consume = bool(item.get("consume_on_use", false)) and not bool(item.get("keep_in_inventory", false))

	if should_consume:
		save_data["player"]["inventory_item_ids"].erase(item_id)
		st["status"] = "consumed"
		return {"ok": true, "consumed": true, "message": "Gegenstand wurde verwendet und verbraucht."}

	return {"ok": true, "consumed": false, "message": "Gegenstand wurde verwendet und bleibt im Inventar."}


static func give_item_to_npc(bundle: Dictionary, save_data: Dictionary, item_id: String, npc_id: String) -> Dictionary:
	if not has_item_in_inventory(save_data, item_id):
		return {"ok": false, "message": "Gegenstand ist nicht im Inventar."}
	var item := ItemDocument.find_item(bundle, item_id)
	if item.is_empty() or not bool(item.get("can_give_to_npc", true)):
		return {"ok": false, "message": "Dieser Gegenstand kann nicht übergeben werden."}
	var st := get_item_state(bundle, save_data, item_id)
	save_data["player"]["inventory_item_ids"].erase(item_id)
	st["status"] = "given_to_npc"
	st["npc_id"] = npc_id
	st["room_id"] = ""
	return {"ok": true, "message": "Gegenstand wurde an NPC übergeben."}


static func lose_item_in_room(
	bundle: Dictionary,
	save_data: Dictionary,
	item_id: String,
	room_id: String,
	position: Vector2,
	hide_until_lit: bool = false,
	min_light_level: int = 0
) -> Dictionary:
	## Lässt die Spielfigur einen Gegenstand (z. B. während einer Zwischensequenz)
	## in einem konkreten Raum verlieren – ohne ihn zu löschen!
	var item := ItemDocument.find_item(bundle, item_id)
	if item.is_empty():
		return {"ok": false, "message": "Gegenstand existiert nicht."}
	if not bool(item.get("can_be_lost", true)):
		return {"ok": false, "message": "Dieser Gegenstand kann nicht verloren werden."}

	var st := get_item_state(bundle, save_data, item_id)
	save_data["player"]["inventory_item_ids"].erase(item_id)
	if bool(item.get("recoverable_after_loss", true)):
		st["status"] = "lost_in_room"
		st["room_id"] = room_id
		st["position"] = [roundf(position.x), roundf(position.y)]
		st["hidden"] = hide_until_lit
		if min_light_level > 0:
			st["min_light_level"] = min_light_level
	else:
		st["status"] = "lost_forever"
		st["room_id"] = ""
	return {"ok": true, "message": "Gegenstand im Raum abgelegt (%s)." % room_id}


static func set_light_active(bundle: Dictionary, save_data: Dictionary, item_id: String, active: bool) -> Dictionary:
	if not has_item_in_inventory(save_data, item_id):
		return {"ok": false, "message": "Lichtquelle ist nicht im Inventar."}
	var item := ItemDocument.find_item(bundle, item_id)
	var props: Dictionary = item.get("properties", {})
	if not bool(props.get("emits_light", false)):
		return {"ok": false, "message": "Dieser Gegenstand spendet kein Licht."}
	var st := get_item_state(bundle, save_data, item_id)
	if active and bool(props.get("has_limited_charge", false)) and int(st.get("charge", 0)) <= 0:
		st["active"] = false
		return {"ok": false, "message": "Die Lichtquelle hat keine Ladung mehr und muss erst aufgeladen werden."}
	st["active"] = active
	return {"ok": true, "message": "Lichtquelle eingeschaltet." if active else "Lichtquelle ausgeschaltet."}


static func recharge_item(bundle: Dictionary, save_data: Dictionary, item_id: String, condition_tag: String, amount: int = -1) -> Dictionary:
	## Lädt einen aufladbaren Gegenstand (z. B. magischer Leuchtkäfer im Sonnenlicht) auf.
	var item := ItemDocument.find_item(bundle, item_id)
	if item.is_empty():
		return {"ok": false, "message": "Gegenstand nicht gefunden."}
	var props: Dictionary = item.get("properties", {})
	if not bool(props.get("rechargeable", false)):
		return {"ok": false, "message": "Dieser Gegenstand ist nicht aufladbar."}
	var required_cond := str(props.get("recharge_condition", "")).strip_edges().to_lower()
	if not required_cond.is_empty() and condition_tag.strip_edges().to_lower() != required_cond:
		return {"ok": false, "message": "Aufladebedingung nicht erfüllt (benötigt: %s)." % required_cond}

	var st := get_item_state(bundle, save_data, item_id)
	var max_c := maxi(1, int(props.get("max_charge", 100)))
	if amount < 0:
		st["charge"] = max_c
	else:
		st["charge"] = mini(max_c, int(st.get("charge", 0)) + amount)
	return {"ok": true, "charge": int(st["charge"]), "message": "Gegenstand wurde aufgeladen (%d/%d)." % [int(st["charge"]), max_c]}


static func consume_item_charge(bundle: Dictionary, save_data: Dictionary, item_id: String, amount: int = -1) -> int:
	var item := ItemDocument.find_item(bundle, item_id)
	if item.is_empty():
		return 0
	var props: Dictionary = item.get("properties", {})
	if not bool(props.get("has_limited_charge", false)):
		return int(props.get("max_charge", 100))
	var st := get_item_state(bundle, save_data, item_id)
	var cost := amount if amount >= 0 else int(props.get("charge_cost_per_use", 10))
	st["charge"] = maxi(0, int(st.get("charge", 0)) - cost)
	if int(st["charge"]) <= 0:
		st["active"] = false
	return int(st["charge"])


static func combine_items(bundle: Dictionary, save_data: Dictionary, item_a_id: String, item_b_id: String) -> Dictionary:
	if item_a_id == item_b_id:
		return {"ok": false, "result_item_id": "", "message": "Ein Gegenstand kann nicht mit sich selbst kombiniert werden."}
	if not has_item_in_inventory(save_data, item_a_id) or not has_item_in_inventory(save_data, item_b_id):
		return {"ok": false, "result_item_id": "", "message": "Beide Gegenstände müssen im Inventar sein."}

	var item_a := ItemDocument.find_item(bundle, item_a_id)
	var item_b := ItemDocument.find_item(bundle, item_b_id)
	if not bool(item_a.get("can_combine", true)) or not bool(item_b.get("can_combine", true)):
		return {"ok": false, "result_item_id": "", "message": "Diese Gegenstände lassen sich nicht kombinieren."}

	for combo in ItemDocument.get_combinations(bundle):
		var ca := str(combo.get("item_a_id", ""))
		var cb := str(combo.get("item_b_id", ""))
		var match_direct := (ca == item_a_id and cb == item_b_id)
		var match_reverse := (ca == item_b_id and cb == item_a_id)
		if not match_direct and not match_reverse:
			continue

		var res_id := str(combo.get("result_item_id", ""))
		if res_id.is_empty():
			continue

		if bool(combo.get("consume_a", true)):
			save_data["player"]["inventory_item_ids"].erase(ca)
			get_item_state(bundle, save_data, ca)["status"] = "consumed"
		if bool(combo.get("consume_b", true)):
			save_data["player"]["inventory_item_ids"].erase(cb)
			get_item_state(bundle, save_data, cb)["status"] = "consumed"

		var res_state := get_item_state(bundle, save_data, res_id)
		res_state["status"] = "in_inventory"
		res_state["room_id"] = ""
		res_state["hidden"] = false
		if not save_data["player"]["inventory_item_ids"].has(res_id):
			save_data["player"]["inventory_item_ids"].append(res_id)

		return {
			"ok": true,
			"result_item_id": res_id,
			"message": str(combo.get("success_text", "Erfolgreich kombiniert!")),
		}

	return {"ok": false, "result_item_id": "", "message": "Das lässt sich nicht sinnvoll kombinieren."}
