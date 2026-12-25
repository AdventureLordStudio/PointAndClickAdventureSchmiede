class_name TestStage5DialogsAndEvents
extends RefCounted

## Automatisierte Tests für Ausbaustufe 5 (Dialoge, Bedingungen, Ereignisse, Aktionssperre).
## Deckt Pflicht-Tests #1, #2, #7, #8, #9 sowie die konkreten Szenarien
## „Müllhaufen & versteckte Münze (Variante 1 & 2)“ und „Höhlenkammer / Orakel / Trollwächter 1 vs. Troll 2“ ab.


static func run(assert_cb: Callable, tmp_base: String, lock_manager: Node) -> void:
	_test_trash_pile_coin_variant1(assert_cb, tmp_base, lock_manager)
	_test_trash_pile_coin_variant2(assert_cb, tmp_base, lock_manager)
	_test_desert_tent_oracle_and_trolls(assert_cb, tmp_base, lock_manager)
	_test_dialog_colors_facings_and_action_lock(assert_cb, tmp_base, lock_manager)


static func _test_trash_pile_coin_variant1(assert_cb: Callable, tmp_base: String, lock_mgr: Node) -> void:
	print("\n[19] Testfall Müllhaufen & versteckte Münze – Variante 1 (Zweimal hinschauen, Pflicht-Tests #1 & #2)")
	lock_mgr.force_unlock_all("test_v1")
	var proj_dir := tmp_base.path_join("stage5_muell_v1")
	var bundle: Dictionary = ProjectRepository.create_new_project(proj_dir, "Müllhaufen V1")["bundle"]
	var room_id := "room_start"
	var lukas := CharacterDocument.create_character_in_bundle(bundle, "Lukas", true, "#FFE066")

	# Getrennte Objekte: Müllhaufen & versteckte Münze
	var coin := ItemDocument.create_item_in_bundle(bundle, "Glitzernde Münze", room_id)
	coin["initial_state"] = "hidden"
	coin["hidden_by_default"] = true

	# Dialoge
	var d_look1 := DialogDocument.create_dialog_in_bundle(bundle, "Müllhaufen 1. Schauen")
	DialogDocument.add_node(d_look1, lukas["id"], "Ein Müllhaufen!")
	DialogDocument.add_node(d_look1, lukas["id"], "Was die Touristen so alles wegschmeißen!")

	var d_look2 := DialogDocument.create_dialog_in_bundle(bundle, "Müllhaufen 2. Schauen")
	DialogDocument.add_node(d_look2, lukas["id"], "Da glitzert etwas!")

	var d_take_early := DialogDocument.create_dialog_in_bundle(bundle, "Nehmen zu früh")
	DialogDocument.add_node(d_take_early, lukas["id"], "Ich wühle da nicht einfach so rein, ohne genauer hinzuschauen!")

	var d_take_ok := DialogDocument.create_dialog_in_bundle(bundle, "Münze nehmen")
	DialogDocument.add_node(d_take_ok, lukas["id"], "Den Müllhaufen lass ich da, wo er ist!")
	DialogDocument.add_node(d_take_ok, lukas["id"], "Aber das glitzernde Etwas nehme ich mit!")

	var d_look_after := DialogDocument.create_dialog_in_bundle(bundle, "Schauen nach Fund")
	DialogDocument.add_node(d_look_after, lukas["id"], "Ein Müllhaufen!")
	DialogDocument.add_node(d_look_after, lukas["id"], "Da ist nichts Nützliches mehr!")

	var d_take_after := DialogDocument.create_dialog_in_bundle(bundle, "Erneut nehmen nach Fund", "sequence_clamp")
	DialogDocument.add_node(d_take_after, lukas["id"], "Was soll ich denn noch nehmen?")
	DialogDocument.add_node(d_take_after, lukas["id"], "Die Bananenschale mit Ungeziefer?")
	DialogDocument.add_node(d_take_after, lukas["id"], "Stinkender Fisch?")
	DialogDocument.add_node(d_take_after, lukas["id"], "Nein, da gibt es wirklich nichts mehr Nützliches!")

	# Regeln (von spezifisch nach allgemein)
	var r_look_after := EventDocument.create_rule_in_bundle(bundle, "Schauen nach Fund", "look", "obj_muellhaufen", room_id)
	r_look_after["conditions"].append(EventDocument.make_condition("object_state_equals", "obj_muellhaufen", 3, "=="))
	r_look_after["actions"].append(EventDocument.make_action("show_dialog", d_look_after["id"]))

	var r_look2 := EventDocument.create_rule_in_bundle(bundle, "2. Schauen", "look", "obj_muellhaufen", room_id)
	r_look2["conditions"].append(EventDocument.make_condition("object_state_equals", "obj_muellhaufen", 1, "=="))
	r_look2["actions"].append(EventDocument.make_action("set_object_state", "obj_muellhaufen", 2))
	r_look2["actions"].append(EventDocument.make_action("reveal_item", coin["id"]))
	r_look2["actions"].append(EventDocument.make_action("show_dialog", d_look2["id"]))

	var r_look1 := EventDocument.create_rule_in_bundle(bundle, "1. Schauen", "look", "obj_muellhaufen", room_id)
	r_look1["conditions"].append(EventDocument.make_condition("object_state_equals", "obj_muellhaufen", 0, "=="))
	r_look1["actions"].append(EventDocument.make_action("set_object_state", "obj_muellhaufen", 1))
	r_look1["actions"].append(EventDocument.make_action("show_dialog", d_look1["id"]))

	var r_take_after := EventDocument.create_rule_in_bundle(bundle, "Nehmen nach Fund", "take", "obj_muellhaufen", room_id)
	r_take_after["conditions"].append(EventDocument.make_condition("object_state_equals", "obj_muellhaufen", 3, "=="))
	r_take_after["actions"].append(EventDocument.make_action("show_dialog", d_take_after["id"]))

	var r_take_ok := EventDocument.create_rule_in_bundle(bundle, "Nehmen erlaubt", "take", "obj_muellhaufen", room_id)
	r_take_ok["conditions"].append(EventDocument.make_condition("object_state_equals", "obj_muellhaufen", 2, "=="))
	r_take_ok["actions"].append(EventDocument.make_action("pickup_item", coin["id"]))
	r_take_ok["actions"].append(EventDocument.make_action("set_object_state", "obj_muellhaufen", 3))
	r_take_ok["actions"].append(EventDocument.make_action("show_dialog", d_take_ok["id"]))

	var r_take_early := EventDocument.create_rule_in_bundle(bundle, "Nehmen zu früh", "take", "obj_muellhaufen", room_id)
	r_take_early["conditions"].append(EventDocument.make_condition("object_state_equals", "obj_muellhaufen", 2, "<"))
	r_take_early["actions"].append(EventDocument.make_action("show_dialog", d_take_early["id"]))

	var save := StateSchema.create_empty_save("player_slot", "chap_01", room_id, "Mülltest", 1)
	InventoryService.initialize_runtime_item_states(bundle, save)
	var engine := InteractionEngine.new()
	var runner := DialogRunner.new()

	# 1) Nehmen VOR dem Betrachten -> Münze darf NICHT aufgenommen werden! (Pflicht-Test #1)
	var early := engine.perform_action(bundle, save, room_id, "take", "obj_muellhaufen", "", lock_mgr, runner)
	assert_cb.call(early["ok"] and early["started_dialog_id"] == d_take_early["id"], "Nehmen vor dem Betrachten zeigt Ablehnungs-Dialog")
	assert_cb.call(not InventoryService.has_item_in_inventory(save, coin["id"]), "Münze wurde vor dem Betrachten NICHT aufgenommen")
	runner.advance_line() # Dialog beenden

	# 2) Erstes Betrachten -> Zustand 0 auf 1
	engine.perform_action(bundle, save, room_id, "look", "obj_muellhaufen", "", lock_mgr, runner)
	assert_cb.call(runner.current_line_info["text"] == "Ein Müllhaufen!", "1. Betrachten Zeile 1 korrekt")
	runner.advance_line()
	assert_cb.call(runner.current_line_info["text"] == "Was die Touristen so alles wegschmeißen!", "1. Betrachten Zeile 2 korrekt")
	runner.advance_line()
	assert_cb.call(int(save["room_states"][room_id]["object_states"]["obj_muellhaufen"]["state"]) == 1, "Müllhaufen-Zustand wechselte auf 1")

	# 3) Zweites Betrachten -> Zustand 1 auf 2, „Da glitzert etwas!“
	engine.perform_action(bundle, save, room_id, "look", "obj_muellhaufen", "", lock_mgr, runner)
	assert_cb.call(runner.current_line_info["text"] == "Da glitzert etwas!", "2. Betrachten entdeckt das Glitzern")
	runner.advance_line()
	assert_cb.call(int(save["room_states"][room_id]["object_states"]["obj_muellhaufen"]["state"]) == 2, "Müllhaufen-Zustand wechselte auf 2")

	# 4) Jetzt Nehmen -> Münze kommt ins Inventar und verschwindet aus der Szene! (Pflicht-Test #2)
	engine.perform_action(bundle, save, room_id, "take", "obj_muellhaufen", "", lock_mgr, runner)
	assert_cb.call(InventoryService.has_item_in_inventory(save, coin["id"]), "Münze nach 2. Betrachten erfolgreich aufgenommen")
	assert_cb.call(not InventoryService.is_item_visible_in_room(bundle, save, bundle["rooms"][room_id], coin["id"]), "Münze wird nach Aufnehmen nicht mehr in der Szene angezeigt")
	runner.advance_line()
	runner.advance_line()

	# 5) Wiederholtes Nehmen nach Fund zeigt nacheinander unterschiedliche Texte!
	engine.perform_action(bundle, save, room_id, "take", "obj_muellhaufen", "", lock_mgr, runner)
	assert_cb.call(runner.current_line_info["text"] == "Was soll ich denn noch nehmen?", "Wiederholtes Nehmen 1 zeigt Text 1")
	runner.advance_line()
	engine.perform_action(bundle, save, room_id, "take", "obj_muellhaufen", "", lock_mgr, runner)
	assert_cb.call(runner.current_line_info["text"] == "Die Bananenschale mit Ungeziefer?", "Wiederholtes Nehmen 2 zeigt Text 2")
	runner.advance_line()


static func _test_trash_pile_coin_variant2(assert_cb: Callable, tmp_base: String, lock_mgr: Node) -> void:
	print("\n[20] Testfall Müllhaufen – Variante 2 (Automatisches Erkennen nach 1,5 Sek. Pause)")
	lock_mgr.force_unlock_all("test_v2")
	var proj_dir := tmp_base.path_join("stage5_muell_v2")
	var bundle: Dictionary = ProjectRepository.create_new_project(proj_dir, "Müllhaufen V2")["bundle"]
	var room_id := "room_start"
	var lukas := CharacterDocument.create_character_in_bundle(bundle, "Lukas", true, "#FFE066")

	var coin := ItemDocument.create_item_in_bundle(bundle, "Glitzernde Münze", room_id)
	coin["initial_state"] = "hidden"
	coin["hidden_by_default"] = true

	var d_first := DialogDocument.create_dialog_in_bundle(bundle, "Müll V2 Erstes Schauen")
	DialogDocument.add_node(d_first, lukas["id"], "Ein Müllhaufen!")
	var d_auto := DialogDocument.create_dialog_in_bundle(bundle, "Müll V2 Auto-Erkennen")
	DialogDocument.add_node(d_auto, lukas["id"], "Moment mal, da glitzert doch etwas darunter!")

	var r_v2 := EventDocument.create_rule_in_bundle(bundle, "Auto-Erkennen nach Pause", "look", "obj_muellhaufen", room_id)
	r_v2["conditions"].append(EventDocument.make_condition("object_state_equals", "obj_muellhaufen", 0, "=="))
	r_v2["actions"].append(EventDocument.make_action("show_dialog", d_first["id"]))
	r_v2["actions"].append(EventDocument.make_action("delayed_followup", "", "", {
		"delay_sec": 1.5,
		"followup_actions": [
			EventDocument.make_action("set_object_state", "obj_muellhaufen", 2),
			EventDocument.make_action("reveal_item", coin["id"]),
			EventDocument.make_action("show_dialog", d_auto["id"]),
		],
	}))

	var save := StateSchema.create_empty_save("player_slot", "chap_01", room_id, "V2", 2)
	InventoryService.initialize_runtime_item_states(bundle, save)
	var engine := InteractionEngine.new()
	var runner := DialogRunner.new()

	engine.perform_action(bundle, save, room_id, "look", "obj_muellhaufen", "", lock_mgr, runner)
	runner.advance_line() # Erster Dialog fertig, Pause von 1.5s läuft noch -> Aktionsleiste bleibt gesperrt!
	assert_cb.call(engine.has_pending_followups() and lock_mgr.is_locked(), "Während der 1,5-Sekunden-Pause bleibt die Aktionsleiste sicher gesperrt")

	engine.advance_delayed_followups(1.6, bundle, save, lock_mgr, runner)
	assert_cb.call(
		runner.is_active
		and runner.current_line_info["text"] == "Moment mal, da glitzert doch etwas darunter!"
		and InventoryService.is_item_visible_in_room(bundle, save, bundle["rooms"][room_id], coin["id"]),
		"Nach 1,5 Sek. erscheint der automatische Hinweis und die Münze ist auffindbar"
	)
	runner.advance_line()
	assert_cb.call(not lock_mgr.is_locked(), "Nach automatischem Hinweis wird die Aktionsleiste sauber freigegeben")


static func _test_desert_tent_oracle_and_trolls(assert_cb: Callable, tmp_base: String, lock_mgr: Node) -> void:
	print("\n[21] Testfall Kapitel 2: Höhlenkammer, Orakel & Trollwächter 1 vs. Troll 2 (UND-Regel)")
	lock_mgr.force_unlock_all("test_tent")
	var proj_dir := tmp_base.path_join("stage5_hoehlenkammer")
	var bundle: Dictionary = ProjectRepository.create_new_project(proj_dir, "Höhlenkammer")["bundle"]
	var tent := RoomDocument.create_room_in_bundle(bundle, "Höhlenkammer")

	var r_ball := EventDocument.create_rule_in_bundle(bundle, "Kristallkugel ruft Orakel", "use", "obj_kristallkugel", tent["id"])
	r_ball["actions"].append(EventDocument.make_action("set_npc_visible", "char_orakel", true))

	var r_troll_clear := EventDocument.create_rule_in_bundle(bundle, "Orakel beseitigt Trollwächter 1", "talk", "char_orakel", tent["id"], "AND")
	r_troll_clear["conditions"].append(EventDocument.make_condition("flag_equals", "met_trollwaechter_1", true, "=="))
	r_troll_clear["conditions"].append(EventDocument.make_condition("flag_equals", "talked_oracle_about_troll", true, "=="))
	r_troll_clear["actions"].append(EventDocument.make_action("set_npc_visible", "char_trollwaechter_1", false))
	r_troll_clear["actions"].append(EventDocument.make_action("set_flag", "vault_access_open", true))

	var save := StateSchema.create_empty_save("player_slot", "chap_02", tent["id"], "Höhlenkammer", 3)
	save["global_state"]["npc_states"] = {
		"char_orakel": {"visible": false},
		"char_trollwaechter_1": {"visible": true},
		"char_troll_2": {"visible": true},
	}

	var engine := InteractionEngine.new()
	assert_cb.call(not bool(save["global_state"]["npc_states"]["char_orakel"]["visible"]), "Orakel ist anfangs nicht im Zelt")

	# Kristallkugel benutzen -> Orakel erscheint
	engine.perform_action(bundle, save, tent["id"], "use", "obj_kristallkugel", "", lock_mgr)
	assert_cb.call(bool(save["global_state"]["npc_states"]["char_orakel"]["visible"]), "Nach Benutzen der Kristallkugel erscheint die Orakel")

	# Nur 1 von 2 UND-Bedingungen erfüllt -> Trollwächter 1 bleibt!
	save["global_state"]["flags"]["met_trollwaechter_1"] = true
	var partial := engine.perform_action(bundle, save, tent["id"], "talk", "char_orakel", "", lock_mgr)
	assert_cb.call(not partial["ok"] and bool(save["global_state"]["npc_states"]["char_trollwaechter_1"]["visible"]), "UND-Regel greift noch nicht, wenn nur 1 Bedingung erfüllt ist")

	# Beide Bedingungen erfüllt -> Trollwächter 1 verschwindet, Troll 2 bleibt unberührt!
	save["global_state"]["flags"]["talked_oracle_about_troll"] = true
	var done := engine.perform_action(bundle, save, tent["id"], "talk", "char_orakel", "", lock_mgr)
	assert_cb.call(done["ok"] and not bool(save["global_state"]["npc_states"]["char_trollwaechter_1"]["visible"]), "Trollwächter 1 verschwindet nach erfüllter UND-Regel")
	assert_cb.call(bool(save["global_state"]["flags"]["vault_access_open"]), "Zugang zum Gewölbe wurde freigegeben")
	assert_cb.call(bool(save["global_state"]["npc_states"]["char_troll_2"]["visible"]), "Troll 2 (Orakelraum) bleibt komplett getrennt und weiterhin sichtbar")


static func _test_dialog_colors_facings_and_action_lock(assert_cb: Callable, tmp_base: String, lock_mgr: Node) -> void:
	print("\n[22] Dialog-Farben, Blickrichtungen & harte Aktionssperre (Pflicht-Tests #7, #8 & #9)")
	lock_mgr.force_unlock_all("test_dlg")
	var proj_dir := tmp_base.path_join("stage5_dialog_test")
	var bundle: Dictionary = ProjectRepository.create_new_project(proj_dir, "Dialog-Test")["bundle"]
	var lukas := CharacterDocument.create_character_in_bundle(bundle, "Lukas", true, "#FFE066")
	var oracle := CharacterDocument.create_character_in_bundle(bundle, "Orakel", false, "#D8A7FF")

	var dlg := DialogDocument.create_dialog_in_bundle(bundle, "Zelt-Gespräch")
	var n1 := DialogDocument.add_node(dlg, lukas["id"], "Hallo Orakel!", "look_at_target", oracle["id"], "speech_bubble", 3.0)
	n1["other_facings"] = [{"character_id": oracle["id"], "facing": "look_at_target", "target_id": lukas["id"]}]
	DialogDocument.add_node(dlg, oracle["id"], "Willkommen, Lukas!", "back", "", "text_label", 3.5)

	# Speichern & Neuladen (Round-Trip)
	assert_cb.call(ProjectRepository.save_project(bundle)["ok"], "Dialoge & Regeln gespeichert")
	var reloaded: Dictionary = ProjectRepository.load_project(proj_dir)["bundle"]
	assert_cb.call(DialogDocument.find_dialog(reloaded, dlg["id"])["nodes"].size() == 2, "Dialogzeilen nach Neuladen erhalten")

	var save := StateSchema.create_empty_save("player_slot", "chap_01", "room_start", "Dialog", 4)
	var positions := {
		lukas["id"]: Vector2(300, 520),
		oracle["id"]: Vector2(680, 520),
	}
	var runner := DialogRunner.new()
	var engine := InteractionEngine.new()

	var start_res := runner.start_dialog(reloaded, save, dlg["id"], positions, lock_mgr, "room_start")
	assert_cb.call(start_res["ok"], "Dialog gestartet")
	var line1: Dictionary = start_res["line"]
	assert_cb.call(line1["text_color"] == "#FFE066", "Lukas spricht in Gelb (#FFE066) – Pflicht-Test #9")
	assert_cb.call(line1["facing_updates"][lukas["id"]] == "right", "Lukas schaut automatisch nach rechts zur Orakel – Pflicht-Test #8")
	assert_cb.call(line1["facing_updates"][oracle["id"]] == "left", "Orakel schaut automatisch nach links zu Lukas – Pflicht-Test #8")

	# Pflicht-Test #7: Während des Dialogs darf KEINE zweite Aktion gestartet werden!
	var blocked := engine.perform_action(reloaded, save, "room_start", "take", "obj_irgendwas", "", lock_mgr, runner)
	assert_cb.call(not blocked["ok"] and bool(blocked["blocked_by_lock"]), "Zweite Spieleraktion wird während laufendem Dialog hart blockiert – Pflicht-Test #7")

	var line2 := runner.advance_line()
	assert_cb.call(line2["text_color"] == "#D8A7FF" and line2["text_color"] != line1["text_color"], "NPC spricht in eigener Farbe (#D8A7FF) – Pflicht-Test #9")
	assert_cb.call(line2["facing_updates"][oracle["id"]] == "back" and line2["display_mode"] == "text_label", "Explizite Blickrichtung ('back') & Textzeile-Modus funktionieren")

	var finished := runner.advance_line()
	assert_cb.call(bool(finished.get("finished", false)) and not lock_mgr.is_locked(), "Nach Dialogende ist die Aktionsleiste sauber entsperrt")
