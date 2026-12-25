class_name PuzzleDocument
extends RefCounted

## Reine Datenlogik für den Rätselleditor (Stufe 6).
## Unterstützt:
## - Rätselart A ("sequence"): Reihenfolge-Rätsel (z. B. 2 Säulen, 15 Schritte)
##   inkl. automatischer Regelkonflikt-Warnung OHNE eigenmächtiges Verändern der Folge.
## - Rätselart B ("socket_match"): Objekt-Zuordnung mit Sockeln (z. B. 7 Kristalle
##   in 2 großen + 5 kleinen Sockeln mit getrennter Größen-/Positionsprüfung & Fixierung).

const PUZZLE_TYPES := [
	{"id": "sequence", "label": "Reihenfolge-Rätsel (z. B. Säulen / Schalter)"},
	{"id": "socket_match", "label": "Sockel- & Zuordnungsrätsel (z. B. Kristalle)"},
]

const SOCKET_SIZES := [
	{"id": "large", "label": "Groß"},
	{"id": "small", "label": "Klein"},
]


static func get_puzzles(bundle: Dictionary) -> Array:
	if not bundle.has("puzzles") or typeof(bundle["puzzles"]) != TYPE_DICTIONARY:
		bundle["puzzles"] = ProjectSchema.create_empty_collection("puzzles")
	var list: Array = bundle["puzzles"].get("puzzles", [])
	for p in list:
		if typeof(p) == TYPE_DICTIONARY:
			ensure_puzzle_defaults(p)
	return list


static func ensure_puzzle_defaults(puzzle: Dictionary) -> Dictionary:
	if not puzzle.has("name"):
		puzzle["name"] = "Neues Rätsel"
	if not puzzle.has("type"):
		puzzle["type"] = "sequence"
	if not puzzle.has("room_id"):
		puzzle["room_id"] = ""

	if str(puzzle["type"]) == "sequence":
		if not puzzle.has("elements") or typeof(puzzle["elements"]) != TYPE_ARRAY:
			puzzle["elements"] = [
				{"id": "left", "label": "Linke Säule"},
				{"id": "right", "label": "Rechte Säule"},
			]
		if not puzzle.has("target_sequence") or typeof(puzzle["target_sequence"]) != TYPE_ARRAY:
			puzzle["target_sequence"] = []
		if not puzzle.has("max_consecutive_per_element"):
			puzzle["max_consecutive_per_element"] = 3
		if not puzzle.has("required_clue_flags") or typeof(puzzle["required_clue_flags"]) != TYPE_ARRAY:
			puzzle["required_clue_flags"] = []
		if not puzzle.has("missing_clue_feedbacks") or typeof(puzzle["missing_clue_feedbacks"]) != TYPE_ARRAY:
			puzzle["missing_clue_feedbacks"] = [
				"Irgendwas stimmt nicht, habe ein seltsames Geräusch gehört.",
				"Das führt zu nichts. Komme da nicht weiter. Sollte mich umsehen, ob ich Hinweise finde.",
			]
		if not puzzle.has("step_ok_feedback"):
			puzzle["step_ok_feedback"] = "Klick … die Säule rastet kurz ein."
		if not puzzle.has("wrong_step_feedback"):
			puzzle["wrong_step_feedback"] = "Ein dumpfes Knirschen – die Mechanik springt zurück."
		if not puzzle.has("solved_feedback"):
			puzzle["solved_feedback"] = "Es hat funktioniert! Ein verborgener Mechanismus öffnet sich."
		if not puzzle.has("solved_flag"):
			puzzle["solved_flag"] = ""
		if not puzzle.has("solved_actions") or typeof(puzzle["solved_actions"]) != TYPE_ARRAY:
			puzzle["solved_actions"] = []
	else:
		if not puzzle.has("items") or typeof(puzzle["items"]) != TYPE_ARRAY:
			puzzle["items"] = []
		if not puzzle.has("sockets") or typeof(puzzle["sockets"]) != TYPE_ARRAY:
			puzzle["sockets"] = []
		if not puzzle.has("lock_on_correct"):
			puzzle["lock_on_correct"] = true
		if not puzzle.has("allow_remove_on_wrong"):
			puzzle["allow_remove_on_wrong"] = true
		if not puzzle.has("feedback_wrong_size"):
			puzzle["feedback_wrong_size"] = "Dieser Kristall passt von der Größe her nicht in diesen Sockel."
		if not puzzle.has("feedback_wrong_socket"):
			puzzle["feedback_wrong_socket"] = "Dummp"
		if not puzzle.has("sfx_wrong_socket"):
			puzzle["sfx_wrong_socket"] = "sfx_dummp"
		if not puzzle.has("feedback_correct_socket"):
			puzzle["feedback_correct_socket"] = "Klick"
		if not puzzle.has("sfx_correct_socket"):
			puzzle["sfx_correct_socket"] = "sfx_klick"
		if not puzzle.has("feedback_occupied"):
			puzzle["feedback_occupied"] = "In diesem Sockel liegt bereits ein Kristall."
		if not puzzle.has("feedback_locked"):
			puzzle["feedback_locked"] = "Dieser Kristall sitzt fest und lässt sich nicht mehr herausnehmen."
		if not puzzle.has("feedback_all_solved"):
			puzzle["feedback_all_solved"] = "RUMMMMS"
		if not puzzle.has("sfx_all_solved"):
			puzzle["sfx_all_solved"] = "sfx_rummms"
		if not puzzle.has("fade_screen_on_solve"):
			puzzle["fade_screen_on_solve"] = true
		if not puzzle.has("open_door_object_id"):
			puzzle["open_door_object_id"] = "obj_tor"
		if not puzzle.has("opened_scene_variant"):
			puzzle["opened_scene_variant"] = "tor_offen"
		if not puzzle.has("solved_flag"):
			puzzle["solved_flag"] = ""
	return puzzle


static func find_puzzle(bundle: Dictionary, puzzle_id: String) -> Dictionary:
	for p in get_puzzles(bundle):
		if str(p.get("id", "")) == puzzle_id:
			return p
	return {}


static func create_sequence_puzzle_in_bundle(bundle: Dictionary, name: String, room_id: String = "", with_two_pillars_preset: bool = false) -> Dictionary:
	var list := get_puzzles(bundle)
	var clean := name.strip_edges()
	if clean.is_empty():
		clean = "Reihenfolge-Rätsel %d" % (list.size() + 1)
	var puzzle := {
		"id": IdGenerator.generate("puz", clean),
		"name": clean,
		"type": "sequence",
		"room_id": room_id,
		"elements": [
			{"id": "left", "label": "Linke Säule"},
			{"id": "right", "label": "Rechte Säule"},
		],
		"target_sequence": [],
		"max_consecutive_per_element": 3,
		"required_clue_flags": [],
		"missing_clue_feedbacks": [
			"Irgendwas stimmt nicht, habe ein seltsames Geräusch gehört.",
			"Das führt zu nichts. Komme da nicht weiter. Sollte mich umsehen, ob ich Hinweise finde.",
		],
		"step_ok_feedback": "Die Säule bewegt sich.",
		"wrong_step_feedback": "Ein falsches Geräusch – die Säulen setzen sich zurück.",
		"solved_feedback": "Geschafft! Der Mechanismus öffnet den Weg.",
		"solved_flag": "saeulen_raetsel_geloest",
		"solved_actions": [],
	}
	if with_two_pillars_preset:
		# Exakt vorgegebene 15er-Folge (Links 3, Rechts 2, Links 1, Rechts 4, Links 3, Rechts 2).
		# Wird unverändert übernommen; der Editor zeigt eine klare Warnung beim Konflikt "Rechts 4x vs. max. 3x"!
		puzzle["target_sequence"] = [
			"left", "left", "left",
			"right", "right",
			"left",
			"right", "right", "right", "right",
			"left", "left", "left",
			"right", "right",
		]
		puzzle["required_clue_flags"] = ["hinweis_saeulen_gefunden"]
	list.append(puzzle)
	return puzzle


static func create_socket_puzzle_in_bundle(bundle: Dictionary, name: String, room_id: String = "", with_seven_crystals_preset: bool = false) -> Dictionary:
	var list := get_puzzles(bundle)
	var clean := name.strip_edges()
	if clean.is_empty():
		clean = "Kristall-Rätsel %d" % (list.size() + 1)
	var puzzle := {
		"id": IdGenerator.generate("puz", clean),
		"name": clean,
		"type": "socket_match",
		"room_id": room_id,
		"items": [],
		"sockets": [],
		"lock_on_correct": true,
		"allow_remove_on_wrong": true,
		"feedback_wrong_size": "Dieser Kristall passt von der Größe her nicht in diesen Sockel.",
		"feedback_wrong_socket": "Dummp",
		"sfx_wrong_socket": "sfx_dummp",
		"feedback_correct_socket": "Klick",
		"sfx_correct_socket": "sfx_klick",
		"feedback_occupied": "In diesem Sockel liegt bereits ein Kristall.",
		"feedback_locked": "Dieser Kristall ist fixiert und kann nicht mehr herausgenommen werden.",
		"feedback_all_solved": "RUMMMMS",
		"sfx_all_solved": "sfx_rummms",
		"fade_screen_on_solve": true,
		"open_door_object_id": "obj_kristalltor",
		"opened_scene_variant": "tor_offen",
		"solved_flag": "kristalltor_offen",
	}
	if with_seven_crystals_preset:
		# 2 große Kristalle + 5 kleine Kristalle und 7 passende Sockel
		var specs := [
			["item_kristall_g1", "Großer Kristall 1", "large", "sock_g1", "Großer Sockel 1", [260, 420]],
			["item_kristall_g2", "Großer Kristall 2", "large", "sock_g2", "Großer Sockel 2", [760, 420]],
			["item_kristall_k1", "Kleiner Kristall 1", "small", "sock_k1", "Kleiner Sockel 1", [360, 480]],
			["item_kristall_k2", "Kleiner Kristall 2", "small", "sock_k2", "Kleiner Sockel 2", [440, 480]],
			["item_kristall_k3", "Kleiner Kristall 3", "small", "sock_k3", "Kleiner Sockel 3", [520, 480]],
			["item_kristall_k4", "Kleiner Kristall 4", "small", "sock_k4", "Kleiner Sockel 4", [600, 480]],
			["item_kristall_k5", "Kleiner Kristall 5", "small", "sock_k5", "Kleiner Sockel 5", [680, 480]],
		]
		for s in specs:
			puzzle["items"].append({"item_id": s[0], "name": s[1], "size": s[2]})
			puzzle["sockets"].append({
				"socket_id": s[3],
				"label": s[4],
				"accepted_size": s[2],
				"expected_item_id": s[0],
				"position": s[5],
			})
	list.append(puzzle)
	return puzzle


static func delete_puzzle_from_bundle(bundle: Dictionary, puzzle_id: String) -> bool:
	var list := get_puzzles(bundle)
	for i in range(list.size()):
		if str(list[i].get("id", "")) == puzzle_id:
			list.remove_at(i)
			return true
	return false


static func detect_sequence_conflicts(puzzle: Dictionary) -> Array[String]:
	## Prüft eine eingestellte Reihenfolge auf Regelkonflikte (z. B. "Rechts 4-mal"
	## bei Maximalregel 3-mal pro Säule nach einem Wechsel).
	## WICHTIG: Ändert die Folge NIEMALS eigenmächtig – liefert nur klare Warnungen!
	var warnings: Array[String] = []
	if str(puzzle.get("type", "")) != "sequence":
		return warnings
	var max_run := int(puzzle.get("max_consecutive_per_element", 0))
	var seq: Array = puzzle.get("target_sequence", [])
	if max_run <= 0 or seq.is_empty():
		return warnings

	var labels := {}
	for el in puzzle.get("elements", []):
		if typeof(el) == TYPE_DICTIONARY:
			labels[str(el.get("id", ""))] = str(el.get("label", el.get("id", "")))

	var run_el := str(seq[0])
	var run_start := 1
	var run_len := 1
	for i in range(1, seq.size()):
		var cur := str(seq[i])
		if cur == run_el:
			run_len += 1
		else:
			if run_len > max_run:
				warnings.append(
					"Regelkonflikt: „%s“ kommt ab Schritt %d genau %d-mal hintereinander vor (Regel erlaubt höchstens %d-mal). Die Folge wurde unverändert gelassen."
					% [str(labels.get(run_el, run_el)), run_start, run_len, max_run]
				)
			run_el = cur
			run_start = i + 1
			run_len = 1
	if run_len > max_run:
		warnings.append(
			"Regelkonflikt: „%s“ kommt ab Schritt %d genau %d-mal hintereinander vor (Regel erlaubt höchstens %d-mal). Die Folge wurde unverändert gelassen."
			% [str(labels.get(run_el, run_el)), run_start, run_len, max_run]
		)
	return warnings
