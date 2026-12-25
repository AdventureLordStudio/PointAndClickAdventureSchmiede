class_name TestStage7Cutscenes
extends RefCounted

## Automatisierte Tests für Ausbaustufe 7 (Zwischensequenzen & Zeitleiste).
## Deckt insbesondere Pflicht-Test #15 (keine ungewollten Spieleraktionen während
## einer laufenden Zwischensequenz) sowie das Beispiel „Lukas verliert Schlüssel“ ab.


static func run(assert_cb: Callable, tmp_base: String, lock_manager: Node) -> void:
	_test_lost_key_cutscene_and_player_lock(assert_cb, tmp_base, lock_manager)
	_test_position_trigger_and_abort_unlock(assert_cb, tmp_base, lock_manager)


static func _test_lost_key_cutscene_and_player_lock(assert_cb: Callable, tmp_base: String, lock_mgr: Node) -> void:
	print("\n[25] Zwischensequenz: Zeitleiste, Schlüsselverlust & Spielerkontroll-Sperre (Pflicht-Test #15)")
	lock_mgr.force_unlock_all("test_cut1")
	var proj_dir := tmp_base.path_join("stage7_cut_proj")
	var bundle: Dictionary = ProjectRepository.create_new_project(proj_dir, "Sequenz-Test")["bundle"]

	var dark_room := RoomDocument.create_room_in_bundle(bundle, "Finsterer Raum")
	dark_room["is_dark"] = true
	dark_room["required_light_level"] = 4

	var key := ItemDocument.create_item_in_bundle(bundle, "Alter Schlüssel", "room_start")
	key["id"] = "item_schluessel"
	key["initial_state"] = "in_inventory"

	var cut := CutsceneDocument.create_cutscene_in_bundle(
		bundle, "Schlüssel im finsteren Raum verlieren", "enter_room", dark_room["id"], true
	)
	assert_cb.call(cut["steps"].size() >= 10, "Vorlage erstellt vollständige Schritt-Zeitleiste (%d Schritte)" % cut["steps"].size())

	# Speichern & Neuladen (Round-Trip)
	assert_cb.call(ProjectRepository.save_project(bundle)["ok"], "Projekt mit Zwischensequenzen gespeichert")
	var reloaded: Dictionary = ProjectRepository.load_project(proj_dir)["bundle"]
	assert_cb.call(not CutsceneDocument.find_cutscene(reloaded, cut["id"]).is_empty(), "Zwischensequenz nach Neuladen erhalten")

	var save := StateSchema.create_empty_save("player_slot", "chap_02", "room_start", "Sequenz", 1)
	save["player"]["character_id"] = "char_lukas"
	InventoryService.initialize_runtime_item_states(reloaded, save)
	assert_cb.call(InventoryService.has_item_in_inventory(save, "item_schluessel"), "Lukas besitzt den Schlüssel vor der Sequenz")

	# Auslöser beim Betreten des finsteren Raums erkennen
	var matched := CutsceneRunner.find_matching_cutscene(reloaded, save, "enter_room", dark_room["id"])
	assert_cb.call(str(matched.get("id", "")) == cut["id"], "Auslöser 'enter_room' findet exakt die passende Zwischensequenz")

	var runner := CutsceneRunner.new()
	var engine := InteractionEngine.new()

	var start_res := runner.start_cutscene(reloaded, save, cut["id"], lock_mgr)
	assert_cb.call(start_res["ok"] and runner.is_running and lock_mgr.is_locked(), "Zwischensequenz gestartet und Spielerkontrolle sofort gesperrt")

	# Pflicht-Test #15: Mitten während der Zwischensequenz darf KEINE Spieleraktion durchkommen!
	var blocked_act := engine.perform_action(reloaded, save, dark_room["id"], "take", "obj_irgendwas", "", lock_mgr)
	assert_cb.call(not blocked_act["ok"] and bool(blocked_act["blocked_by_lock"]), "Spieleraktion wird während laufender Zwischensequenz hart blockiert – Pflicht-Test #15")

	# Zeit schrittweise bis zum Ende der Sequenz vorlaufen lassen
	var guard := 0
	while runner.is_running and guard < 100:
		runner.advance(0.25)
		guard += 1

	assert_cb.call(not runner.is_running and not lock_mgr.is_locked(), "Nach Ende der Zwischensequenz ist die Spielerkontrolle sauber freigegeben")
	assert_cb.call(save["current_room_id"] == dark_room["id"], "Raumwechsel in der Zwischensequenz wurde ausgeführt")
	assert_cb.call(runner.played_sounds.has("musik_spannung") and runner.played_sounds.has("sfx_schluessel_faellt"), "Begleitmusik und Geräusch wurden während der Sequenz abgespielt")
	assert_cb.call(bool(save["global_state"]["flags"].get("schluessel_verloren_sequenz", false)), "Flag am Ende der Sequenz gesetzt")

	var key_st := InventoryService.get_item_state(reloaded, save, "item_schluessel")
	assert_cb.call(
		not InventoryService.has_item_in_inventory(save, "item_schluessel")
		and key_st["status"] == "lost_in_room"
		and key_st["room_id"] == dark_room["id"],
		"Schlüssel wurde während der Sequenz exakt im finsteren Raum abgelegt"
	)

	# play_once: Beim zweiten Betreten darf die Sequenz nicht erneut auslösen!
	var second_match := CutsceneRunner.find_matching_cutscene(reloaded, save, "enter_room", dark_room["id"])
	assert_cb.call(second_match.is_empty(), "Als 'play_once' markierte Sequenz löst kein zweites Mal aus")


static func _test_position_trigger_and_abort_unlock(assert_cb: Callable, tmp_base: String, lock_mgr: Node) -> void:
	print("\n[26] Positions-Auslöser & sicherer Notfall-Abbruch von Zwischensequenzen")
	lock_mgr.force_unlock_all("test_cut2")
	var proj_dir := tmp_base.path_join("stage7_pos_proj")
	var bundle: Dictionary = ProjectRepository.create_new_project(proj_dir, "Pos-Sequenz")["bundle"]

	var cut := CutsceneDocument.create_cutscene_in_bundle(bundle, "Falle auslösen", "reach_position", "room_start", false)
	cut["trigger_rect"] = [400, 400, 120, 120]
	cut["steps"] = [
		CutsceneDocument.make_step("wait", "", "", Vector2.ZERO, 5.0),
	]

	var save := StateSchema.create_empty_save("player_slot", "chap_01", "room_start", "Pos", 2)
	assert_cb.call(CutsceneRunner.find_matching_cutscene(bundle, save, "reach_position", "room_start", Vector2(100, 100)).is_empty(), "Außerhalb der Positionszone wird Sequenz nicht ausgelöst")
	assert_cb.call(str(CutsceneRunner.find_matching_cutscene(bundle, save, "reach_position", "room_start", Vector2(450, 450)).get("id", "")) == cut["id"], "Innerhalb der Positionszone wird Sequenz korrekt ausgelöst")

	var runner := CutsceneRunner.new()
	runner.start_cutscene(bundle, save, cut["id"], lock_mgr)
	assert_cb.call(lock_mgr.is_locked(), "Laufende Sequenz hält Sperre")
	runner.abort_cutscene()
	assert_cb.call(not runner.is_running and not lock_mgr.is_locked(), "Abbruch einer Sequenz gibt die Spielerkontrolle garantiert wieder frei")
