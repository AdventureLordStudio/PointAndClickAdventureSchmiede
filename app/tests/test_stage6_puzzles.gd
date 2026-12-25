class_name TestStage6Puzzles
extends RefCounted

## Automatisierte Tests für Ausbaustufe 6 (Rätselsystem).
## Deckt Pflicht-Tests #10, #11, #12, #13, #14 sowie das 2-Säulen-Rätsel
## (inkl. automatischer Regelkonflikt-Warnung) vollständig ab.


static func run(assert_cb: Callable, tmp_base: String) -> void:
	_test_two_pillars_sequence_and_conflict_warning(assert_cb, tmp_base)
	_test_seven_crystals_socket_puzzle_and_room_isolation(assert_cb, tmp_base)


static func _test_two_pillars_sequence_and_conflict_warning(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[23] Rätselart A: Zwei-Säulen-Reihenfolge-Rätsel (15 Schritte + Regelkonflikt-Warnung)")
	var proj_dir := tmp_base.path_join("stage6_pillars_proj")
	var bundle: Dictionary = ProjectRepository.create_new_project(proj_dir, "Säulen-Test")["bundle"]
	var room_id := "room_start"

	var puz := PuzzleDocument.create_sequence_puzzle_in_bundle(bundle, "Zwei Säulen Kapitel 1", room_id, true)
	assert_cb.call(puz["target_sequence"].size() == 15, "Vorgegebene 15er-Folge wurde exakt unverändert übernommen")

	# Regelkonflikt-Prüfung: "Rechts 4-mal" widerspricht max. 3-mal -> Warnung OHNE Ändern der Folge!
	var warnings := PuzzleDocument.detect_sequence_conflicts(puz)
	assert_cb.call(warnings.size() == 1 and warnings[0].contains("4-mal") and warnings[0].contains("3-mal"), "Editor erkennt Regelkonflikt (Rechts 4-mal vs. max. 3-mal) und warnt verständlich")
	assert_cb.call(puz["target_sequence"].size() == 15, "Konfliktprüfung verändert die eingegebene Folge NICHT eigenmächtig")

	var save := StateSchema.create_empty_save("player_slot", "chap_01", room_id, "Säulen", 1)

	# Ohne gefundene Hinweise -> gestaffelte Rückmeldungen für Lukas!
	var miss1 := PuzzleEngine.press_sequence_element(bundle, save, puz["id"], "left")
	assert_cb.call(not miss1["ok"] and miss1["status"] == "missing_clues" and str(miss1["feedback"]).contains("seltsames Geräusch"), "1. Versuch ohne Hinweise zeigt 1. Rückmeldung")
	var miss2 := PuzzleEngine.press_sequence_element(bundle, save, puz["id"], "left")
	assert_cb.call(not miss2["ok"] and str(miss2["feedback"]).contains("Hinweise finde"), "2. Versuch ohne Hinweise zeigt erweiterte Rückmeldung")

	# Jetzt sind die Hinweise gefunden!
	save["global_state"]["flags"]["hinweis_saeulen_gefunden"] = true

	# Falscher Schritt setzt sauber zurück
	var ok1 := PuzzleEngine.press_sequence_element(bundle, save, puz["id"], "left")
	assert_cb.call(ok1["ok"] and int(ok1["progress"]) == 1, "Erster richtiger Schritt (Links) wird akzeptiert")
	var wrong := PuzzleEngine.press_sequence_element(bundle, save, puz["id"], "right")
	assert_cb.call(not wrong["ok"] and wrong["status"] == "wrong_step" and int(wrong["progress"]) == 0, "Falscher Schritt setzt Eingabefolge sauber auf 0 zurück")

	# Exakte 15er-Folge durchspielen (L3, R2, L1, R4, L3, R2)
	var final_res: Dictionary = {}
	for step_el in puz["target_sequence"]:
		final_res = PuzzleEngine.press_sequence_element(bundle, save, puz["id"], str(step_el))
	assert_cb.call(
		final_res["ok"]
		and bool(final_res["solved"])
		and bool(save["global_state"]["flags"]["saeulen_raetsel_geloest"]),
		"Exakte 15er-Folge (inkl. Rechts 4-mal) löst das Säulen-Rätsel vollständig"
	)


static func _test_seven_crystals_socket_puzzle_and_room_isolation(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[24] Rätselart B: 7-Kristalle-/Sockel-Rätsel & Raum-Isolation (Pflicht-Tests #10–#14)")
	var proj_dir := tmp_base.path_join("stage6_crystals_proj")
	var bundle: Dictionary = ProjectRepository.create_new_project(proj_dir, "Kristall-Test")["bundle"]
	var crystal_room := RoomDocument.create_room_in_bundle(bundle, "Kristallhalle")
	var other_room := RoomDocument.create_room_in_bundle(bundle, "Höhlenkammer")

	var puz := PuzzleDocument.create_socket_puzzle_in_bundle(bundle, "Sieben Kristalle", crystal_room["id"], true)
	assert_cb.call(puz["items"].size() == 7 and puz["sockets"].size() == 7, "7 Kristalle (2 groß + 5 klein) & 7 Sockel angelegt")

	# Alle 7 Kristalle ins Inventar legen
	var save := StateSchema.create_empty_save("player_slot", "chap_02", crystal_room["id"], "Kristallhalle", 2)
	for it in puz["items"]:
		var created := ItemDocument.create_item_in_bundle(bundle, str(it["name"]), crystal_room["id"])
		created["id"] = str(it["item_id"])
		created["initial_state"] = "in_inventory"
	InventoryService.initialize_runtime_item_states(bundle, save)

	# Regel 1 & 2 (Größenprüfung getrennt): Großer Kristall in kleinem Sockel & kleiner in großem Sockel
	var big_in_small := PuzzleEngine.place_item_in_socket(bundle, save, puz["id"], "sock_k1", "item_kristall_g1")
	assert_cb.call(not big_in_small["ok"] and big_in_small["result"] == "wrong_size" and InventoryService.has_item_in_inventory(save, "item_kristall_g1"), "Großer Kristall passt NICHT in kleinen Sockel (bleibt im Inventar)")

	var small_in_big := PuzzleEngine.place_item_in_socket(bundle, save, puz["id"], "sock_g1", "item_kristall_k1")
	assert_cb.call(not small_in_big["ok"] and small_in_big["result"] == "wrong_size" and InventoryService.has_item_in_inventory(save, "item_kristall_k1"), "Kleiner Kristall passt NICHT in großen Sockel (bleibt im Inventar)")

	# Regel 6 & 4: Richtige Größe, FALSCHER Sockel -> „Dummp“, NICHT fixiert, darf wieder herausgenommen werden!
	var wrong_sock := PuzzleEngine.place_item_in_socket(bundle, save, puz["id"], "sock_g1", "item_kristall_g2")
	assert_cb.call(wrong_sock["ok"] and wrong_sock["result"] == "wrong_socket" and wrong_sock["feedback"] == "Dummp" and not bool(wrong_sock["locked"]), "Richtige Größe im falschen Sockel meldet 'Dummp' und wird nicht fixiert")

	# Regel 3: Zweiter Kristall in belegtem Sockel wird abgelehnt
	var occ := PuzzleEngine.place_item_in_socket(bundle, save, puz["id"], "sock_g1", "item_kristall_g1")
	assert_cb.call(not occ["ok"] and occ["result"] == "occupied", "In jedem Sockel kann nur ein Kristall liegen")

	# Herausnehmen aus falschem Sockel klappt -> zurück im Inventar
	var rem_wrong := PuzzleEngine.remove_item_from_socket(bundle, save, puz["id"], "sock_g1")
	assert_cb.call(rem_wrong["ok"] and InventoryService.has_item_in_inventory(save, "item_kristall_g2"), "Falsch eingesetzter Kristall darf wieder herausgenommen werden")

	# Regel 5 (Pflicht-Test #11): Richtige Größe & richtige Position -> „Klick“, dauerhaft fixiert!
	var right1 := PuzzleEngine.place_item_in_socket(bundle, save, puz["id"], "sock_g1", "item_kristall_g1")
	assert_cb.call(right1["ok"] and right1["result"] == "correct_socket" and right1["feedback"] == "Klick" and bool(right1["locked"]), "Richtiger Kristall im richtigen Sockel meldet 'Klick' und wird fixiert")

	var rem_locked := PuzzleEngine.remove_item_from_socket(bundle, save, puz["id"], "sock_g1")
	assert_cb.call(not rem_locked["ok"] and rem_locked["result"] == "locked", "Fixierter Kristall kann NICHT mehr herausgenommen werden – Pflicht-Test #11")

	# Übrige 6 Kristalle korrekt einsetzen -> beim 7. Kristall: „RUMMMMS“, Bildschirm abdunkeln & Tor dauerhaft offen!
	var remaining_pairs := [
		["sock_g2", "item_kristall_g2"],
		["sock_k1", "item_kristall_k1"],
		["sock_k2", "item_kristall_k2"],
		["sock_k3", "item_kristall_k3"],
		["sock_k4", "item_kristall_k4"],
		["sock_k5", "item_kristall_k5"],
	]
	var last_res: Dictionary = {}
	for pair in remaining_pairs:
		last_res = PuzzleEngine.place_item_in_socket(bundle, save, puz["id"], pair[0], pair[1])
	assert_cb.call(
		last_res["ok"]
		and last_res["result"] == "all_solved"
		and last_res["feedback"] == "RUMMMMS"
		and bool(last_res["fade_screen"])
		and bool(last_res["door_opened"]),
		"Alle 7 Kristalle richtig -> 'RUMMMMS', Bildschirm abdunkeln & Tor öffnet sich – Pflicht-Test #10"
	)

	# Projekt + Spielstand speichern & komplett neu laden (JSON-Round-Trip)
	assert_cb.call(ProjectRepository.save_project(bundle)["ok"], "Projekt mit Rätseln gespeichert")
	var reloaded_bundle: Dictionary = ProjectRepository.load_project(proj_dir)["bundle"]
	var save_path := proj_dir.path_join("saves/slots/slot_02.json")
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	f.store_string(JSON.stringify(save, "\t"))
	f.close()
	var rf := FileAccess.open(save_path, FileAccess.READ)
	var reloaded_save: Dictionary = JSON.parse_string(rf.get_as_text())
	rf.close()

	# Pflicht-Test #13: Beim Laden eines anderen Raums (Höhlenkammer) tauchen KEINE Kristalle/Sockel auf!
	var other_visuals := PuzzleEngine.build_room_puzzle_visuals(reloaded_bundle, reloaded_save, other_room["id"])
	assert_cb.call(
		other_visuals["sockets"].is_empty() and other_visuals["object_states"].is_empty(),
		"Im Höhlenkammer tauchen nach dem Laden KEINE Kristalle oder Sockel aus der Kristallhalle auf – Pflicht-Test #13"
	)

	# Pflicht-Tests #12 & #14: Beim erneuten Betreten der Kristallhalle sind alle 7 Kristalle + geöffnetes Tor erhalten!
	var crystal_visuals := PuzzleEngine.build_room_puzzle_visuals(reloaded_bundle, reloaded_save, crystal_room["id"])
	var filled_and_locked := 0
	for sv in crystal_visuals["sockets"]:
		if not str(sv["item_id"]).is_empty() and bool(sv["locked"]):
			filled_and_locked += 1
	assert_cb.call(
		filled_and_locked == 7
		and crystal_visuals["scene_variant"] == "tor_offen"
		and crystal_visuals["object_states"]["obj_kristalltor"]["state"] == "open",
		"Nach Speichern, Laden & erneutem Betreten der Kristallhalle sitzen alle 7 Kristalle fest und das Tor bleibt dauerhaft geöffnet – Pflicht-Tests #12 & #14"
	)
