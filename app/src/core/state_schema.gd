class_name StateSchema
extends RefCounted

## Streng getrennte Spielstands- und Testmodus-Snapshot-Struktur.
## Globale Zustände (Inventar, Flags, NPC-Status, verlorene Gegenstände) und
## raumbezogene Zustände (Objekte, offene Türen, Rätsel-Sockel) werden strikt
## getrennt gespeichert, damit ein Raum niemals Objekte eines anderen Raumes übernimmt.


static func create_empty_save(
	save_type: String,
	chapter_id: String,
	room_id: String,
	label: String = "",
	slot_number: int = 0
) -> Dictionary:
	var now_iso := Time.get_datetime_string_from_system(true, true)
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"save_id": IdGenerator.generate("save" if save_type == "player_slot" else "snap", label),
		"save_type": save_type, # "player_slot", "test_manual", "test_auto"
		"slot_number": slot_number,
		"label": label if not label.strip_edges().is_empty() else "Speicherpunkt",
		"timestamp_utc": now_iso,
		"current_chapter_id": chapter_id,
		"current_room_id": room_id,
		"player": {
			"character_id": "char_hauptfigur",
			"position": [640, 540],
			"facing": "front",
			"inventory_item_ids": [],
		},
		"global_state": {
			"flags": {},
			"counters": {},
			"item_states": {},
			"npc_states": {},
			"dialog_progress": {},
			"played_cutscenes": [],
		},
		"room_states": {},
	}


static func ensure_room_state(save_data: Dictionary, room_id: String) -> Dictionary:
	if not save_data.has("room_states") or typeof(save_data["room_states"]) != TYPE_DICTIONARY:
		save_data["room_states"] = {}
	var room_states: Dictionary = save_data["room_states"]
	if not room_states.has(room_id):
		room_states[room_id] = {
			"visited": false,
			"object_states": {},
			"puzzle_states": {},
			"local_flags": {},
		}
	return room_states[room_id]


static func get_isolated_room_restore_payload(save_data: Dictionary, room_id: String) -> Dictionary:
	## Gibt beim Laden einer Szene ausschließlich den Zustand dieses einen Raums
	## plus den globalen Zustand (ohne Zustände fremder Räume) zurück.
	var room_states: Dictionary = save_data.get("room_states", {})
	var target_room_state: Dictionary = {}
	if room_states.has(room_id) and typeof(room_states[room_id]) == TYPE_DICTIONARY:
		target_room_state = room_states[room_id].duplicate(true)
	else:
		target_room_state = {
			"visited": false,
			"object_states": {},
			"puzzle_states": {},
			"local_flags": {},
		}
	return {
		"room_id": room_id,
		"room_state": target_room_state,
		"global_state": save_data.get("global_state", {}).duplicate(true),
		"player": save_data.get("player", {}).duplicate(true),
	}


static func validate_save(save_data: Variant) -> Array[String]:
	var errors: Array[String] = []
	if typeof(save_data) != TYPE_DICTIONARY:
		errors.append("Spielstand ist kein gültiges JSON-Objekt.")
		return errors
	var d: Dictionary = save_data
	for req in ["schema_version", "save_type", "current_chapter_id", "current_room_id", "player", "global_state", "room_states"]:
		if not d.has(req):
			errors.append("Pflichtfeld im Spielstand fehlt: %s" % req)
	var valid_types := ["player_slot", "test_manual", "test_auto"]
	if d.has("save_type") and not valid_types.has(str(d["save_type"])):
		errors.append("Unbekannter Speicher-Typ: %s" % str(d["save_type"]))
	if d.get("save_type", "") == "player_slot":
		var slot := int(d.get("slot_number", 0))
		if slot < 1:
			errors.append("Ungültige Speicherplatz-Nummer: %d" % slot)
	return errors
