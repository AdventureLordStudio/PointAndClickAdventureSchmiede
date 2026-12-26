class_name PuzzleProfileDocument
extends RefCounted

## Speicherbare Rätsel-Profile (<projekt>/profiles/<name>.json), die per Dropdown
## auf jedes Grauschleier-Feld gelegt werden können:
## 1. Typ "sequence" (Reihenfolge, z. B. 2 Säulen mit 15 Schritten: L,L,L,R,R,L,R,R,R,R,L,L,L,R,R)
##    inkl. Notiz-Schalter-Liste, Fehlversuch-Limit, Sperrtext & Entsperrtext!
## 2. Typ "slot_insert" (Slot-Einsetzen, z. B. 7 Kristalle: 2x Groß, 5x Klein)
##    inkl. Reihenfolge-Prüfung, Text & optionalem Ton pro Einsatz sowie Ausgangs-Freischaltung!

const TYPE_SEQUENCE := "sequence"
const TYPE_SLOT_INSERT := "slot_insert"

const DEFAULT_15_STEP_PILLARS := ["L", "L", "L", "R", "R", "L", "R", "R", "R", "R", "L", "L", "L", "R", "R"]


static func ensure_profiles(bundle: Dictionary) -> Dictionary:
	if not bundle.has("puzzle_profiles") or typeof(bundle["puzzle_profiles"]) != TYPE_DICTIONARY:
		bundle["puzzle_profiles"] = {}
	return bundle["puzzle_profiles"]


static func create_sequence_profile(profile_name: String = "Zwei-Säulen-Rätsel") -> Dictionary:
	var clean := profile_name.strip_edges() if not profile_name.strip_edges().is_empty() else "Reihenfolge-Rätsel"
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"id": IdGenerator.slugify(clean),
		"name": clean,
		"type": TYPE_SEQUENCE,
		"steps": DEFAULT_15_STEP_PILLARS.duplicate(),
		"required_note_flags": ["notiz_1", "notiz_2"],
		"max_wrong_attempts": 2,
		"locked_text": "Das führt zu nichts. Ich sollte mich erst umsehen und alle Hinweise lesen.",
		"unlocked_text": "Jetzt kenne ich die genaue Reihenfolge aus den Notizen!",
		"wrong_step_text": "Irgendwas stimmt nicht – da gab es ein seltsames Geräusch.",
		"solved_text": "KLICK! Ein geheimer Mechanismus entriegelt den Durchgang!",
		"solved_sound": "",
		"solved_flag": "raetsel_saeulen_geloest",
		"unlock_exit_id": "",
	}


static func create_slot_insert_profile(profile_name: String = "Sieben-Kristalle-Rätsel") -> Dictionary:
	var clean := profile_name.strip_edges() if not profile_name.strip_edges().is_empty() else "Kristall-Rätsel"
	var slots: Array = [
		{"slot_id": "slot_gross_1", "label": "Großer Sockel 1", "size": "large", "expected_item_id": "kristall_gross_1", "correct_text": "Klick! Der erste große Kristall rastet ein.", "correct_sound": ""},
		{"slot_id": "slot_gross_2", "label": "Großer Sockel 2", "size": "large", "expected_item_id": "kristall_gross_2", "correct_text": "Klick! Der zweite große Kristall sitzt fest.", "correct_sound": ""},
		{"slot_id": "slot_klein_1", "label": "Kleiner Sockel 1", "size": "small", "expected_item_id": "kristall_klein_1", "correct_text": "Klick! Kleiner Kristall 1 leuchtet auf.", "correct_sound": ""},
		{"slot_id": "slot_klein_2", "label": "Kleiner Sockel 2", "size": "small", "expected_item_id": "kristall_klein_2", "correct_text": "Klick! Kleiner Kristall 2 leuchtet auf.", "correct_sound": ""},
		{"slot_id": "slot_klein_3", "label": "Kleiner Sockel 3", "size": "small", "expected_item_id": "kristall_klein_3", "correct_text": "Klick! Kleiner Kristall 3 sitzt fest.", "correct_sound": ""},
		{"slot_id": "slot_klein_4", "label": "Kleiner Sockel 4", "size": "small", "expected_item_id": "kristall_klein_4", "correct_text": "Klick! Kleiner Kristall 4 rastet ein.", "correct_sound": ""},
		{"slot_id": "slot_klein_5", "label": "Kleiner Sockel 5", "size": "small", "expected_item_id": "kristall_klein_5", "correct_text": "Klick! Der letzte Kristall sitzt!", "correct_sound": ""},
	]
	return {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"id": IdGenerator.slugify(clean),
		"name": clean,
		"type": TYPE_SLOT_INSERT,
		"check_order": false,
		"slots": slots,
		"wrong_size_text": "Dieser Kristall hat die falsche Größe für diesen Sockel.",
		"wrong_slot_text": "Dummp – er passt zwar von der Größe, aber hier passiert nichts.",
		"wrong_order_text": "Noch nicht – zuerst muss ein anderer Sockel bestückt werden.",
		"solved_text": "RUMMMMS! Alle sieben Kristalle leuchten – das Tor öffnet sich!",
		"solved_sound": "",
		"solved_flag": "raetsel_kristalle_geloest",
		"unlock_exit_id": "",
	}


static func upsert_profile(bundle: Dictionary, profile: Dictionary) -> String:
	var map := ensure_profiles(bundle)
	var pid := IdGenerator.slugify(str(profile.get("id", profile.get("name", "profil"))))
	profile["id"] = pid
	map[pid] = profile
	return pid


static func delete_profile(bundle: Dictionary, profile_id: String) -> bool:
	var map := ensure_profiles(bundle)
	if not map.has(profile_id):
		return false
	map.erase(profile_id)
	return true


# --- Laufzeit-Ausführung für beide Rätsel-Profil-Typen ---

static func evaluate_sequence_input(profile: Dictionary, save_data: Dictionary, symbol: String) -> Dictionary:
	var pid := str(profile.get("id", "seq"))
	var pstates: Dictionary = save_data.get("global_state", {}).get("puzzle_profile_states", {})
	if not save_data.get("global_state", {}).has("puzzle_profile_states"):
		save_data["global_state"]["puzzle_profile_states"] = pstates
	if not pstates.has(pid):
		pstates[pid] = {"progress": 0, "wrong_attempts": 0, "locked": false, "unlocked_announced": false, "solved": false}
	var st: Dictionary = pstates[pid]

	if bool(st.get("solved", false)):
		return {"ok": true, "solved": true, "text": str(profile.get("solved_text", "Bereits gelöst."))}

	# Prüfen, ob alle benötigten Notizen gelesen wurden
	var flags: Dictionary = save_data.get("global_state", {}).get("flags", {})
	var req_notes: Array = profile.get("required_note_flags", [])
	var all_notes_read := true
	for nf in req_notes:
		var fn := str(nf).strip_edges()
		if not fn.is_empty() and not bool(flags.get(fn, false)):
			all_notes_read = false
			break

	if bool(st.get("locked", false)):
		if all_notes_read:
			st["locked"] = false
			st["wrong_attempts"] = 0
			st["progress"] = 0
			st["unlocked_announced"] = true
			return {"ok": true, "unlocked": true, "solved": false, "text": str(profile.get("unlocked_text", "Entsperrt!"))}
		return {"ok": false, "locked": true, "solved": false, "text": str(profile.get("locked_text", "Gesperrt."))}

	if not all_notes_read:
		st["wrong_attempts"] = int(st.get("wrong_attempts", 0)) + 1
		st["progress"] = 0
		var limit := maxi(1, int(profile.get("max_wrong_attempts", 2)))
		if int(st["wrong_attempts"]) >= limit:
			st["locked"] = true
			return {"ok": false, "locked": true, "solved": false, "text": str(profile.get("locked_text", "Gesperrt."))}
		return {"ok": false, "locked": false, "solved": false, "text": str(profile.get("wrong_step_text", "Falsch."))}

	# Alle Notizen gelesen -> Reihenfolge prüfen!
	var steps: Array = profile.get("steps", [])
	var idx := int(st.get("progress", 0))
	if idx < steps.size() and str(steps[idx]).to_upper() == symbol.strip_edges().to_upper():
		idx += 1
		st["progress"] = idx
		if idx >= steps.size():
			st["solved"] = true
			var sflag := str(profile.get("solved_flag", "")).strip_edges()
			if not sflag.is_empty():
				flags[sflag] = true
			return {
				"ok": true,
				"solved": true,
				"unlock_exit_id": str(profile.get("unlock_exit_id", "")),
				"sound": str(profile.get("solved_sound", "")),
				"text": str(profile.get("solved_text", "Gelöst!")),
			}
		return {"ok": true, "solved": false, "progress": idx, "total": steps.size(), "text": "Schritt %d von %d stimmt!" % [idx, steps.size()]}

	st["progress"] = 0
	return {"ok": false, "solved": false, "progress": 0, "text": str(profile.get("wrong_step_text", "Falsche Reihenfolge."))}


static func evaluate_slot_insert(
	profile: Dictionary,
	save_data: Dictionary,
	slot_id: String,
	item_id: String,
	item_size: String
) -> Dictionary:
	var pid := str(profile.get("id", "slots"))
	if not save_data.get("global_state", {}).has("puzzle_profile_states"):
		save_data["global_state"]["puzzle_profile_states"] = {}
	var pstates: Dictionary = save_data["global_state"]["puzzle_profile_states"]
	if not pstates.has(pid):
		pstates[pid] = {"placed": {}, "solved": false}
	var st: Dictionary = pstates[pid]
	var placed: Dictionary = st["placed"]

	var slots: Array = profile.get("slots", [])
	var target_idx := -1
	var target_slot: Dictionary = {}
	for i in range(slots.size()):
		if str(slots[i].get("slot_id", "")) == slot_id:
			target_idx = i
			target_slot = slots[i]
			break
	if target_slot.is_empty():
		return {"ok": false, "solved": false, "text": "Unbekannter Sockel."}

	# Optionale Reihenfolge-Prüfung
	if bool(profile.get("check_order", false)):
		for prev_i in range(target_idx):
			var prev_sid := str(slots[prev_i].get("slot_id", ""))
			if not bool(placed.get(prev_sid, {}).get("locked", false)):
				return {"ok": false, "solved": false, "text": str(profile.get("wrong_order_text", "Falsche Reihenfolge."))}

	# 1. Größenprüfung
	var req_size := str(target_slot.get("size", "small"))
	if item_size != req_size:
		return {"ok": false, "wrong_size": true, "solved": false, "text": str(profile.get("wrong_size_text", "Falsche Größe."))}

	# 2. Richtiger Kristall / Gegenstand für diesen Sockel?
	var expected_item := str(target_slot.get("expected_item_id", "")).strip_edges()
	if not expected_item.is_empty() and expected_item != item_id:
		placed[slot_id] = {"item_id": item_id, "locked": false}
		return {"ok": false, "wrong_slot": true, "locked": false, "solved": false, "text": str(profile.get("wrong_slot_text", "Dummp."))}

	# Passt perfekt -> fixieren!
	placed[slot_id] = {"item_id": item_id, "locked": true}
	var all_locked := true
	for sl in slots:
		if not bool(placed.get(str(sl.get("slot_id", "")), {}).get("locked", false)):
			all_locked = false
			break

	if all_locked:
		st["solved"] = true
		var sflag := str(profile.get("solved_flag", "")).strip_edges()
		if not sflag.is_empty():
			save_data["global_state"]["flags"][sflag] = true
		return {
			"ok": true,
			"locked": true,
			"solved": true,
			"unlock_exit_id": str(profile.get("unlock_exit_id", "")),
			"sound": str(profile.get("solved_sound", "")),
			"text": str(profile.get("solved_text", "RUMMMMS! Alle Kristalle sitzen!")),
		}

	return {
		"ok": true,
		"locked": true,
		"solved": false,
		"sound": str(target_slot.get("correct_sound", "")),
		"text": str(target_slot.get("correct_text", "Klick!")),
	}
