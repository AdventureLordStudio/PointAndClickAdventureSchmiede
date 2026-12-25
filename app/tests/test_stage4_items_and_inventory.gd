class_name TestStage4ItemsAndInventory
extends RefCounted

## Automatisierte Tests für Ausbaustufe 4 (Gegenstände & Inventar).
## Deckt insbesondere Pflicht-Tests #3, #4, #5 und #6 aus dem Master-Prompt ab.


static func run(assert_cb: Callable, tmp_base: String) -> void:
	_test_consume_vs_reuse_and_npc_give(assert_cb, tmp_base)
	_test_lost_key_in_dark_room_with_rechargeable_firefly(assert_cb, tmp_base)
	_test_item_combinations_and_roundtrip(assert_cb, tmp_base)


static func _test_consume_vs_reuse_and_npc_give(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[16] Gegenstände: Verbrauch (Münze) vs. Wiederverwendung (Schlüssel) & NPC-Übergabe")
	var proj_dir := tmp_base.path_join("stage4_inv_proj")
	var res := ProjectRepository.create_new_project(proj_dir, "Inventar-Test")
	assert_cb.call(res["ok"], "Projekt für Inventar-Test angelegt")
	var bundle: Dictionary = res["bundle"]
	var start_room: Dictionary = bundle["rooms"]["room_start"]

	# Münze: verbrauchbar nach erfolgreicher Benutzung
	var coin := ItemDocument.create_item_in_bundle(bundle, "Goldmünze", "room_start")
	coin["consume_on_use"] = true
	coin["reusable"] = false

	# Schlüssel: mehrfach verwendbar, dauerhaft im Inventar (außer bei NPC-Übergabe)
	var key := ItemDocument.create_item_in_bundle(bundle, "Messingschlüssel", "room_start")
	key["reusable"] = true
	key["consume_on_use"] = false
	key["keep_in_inventory"] = true
	key["can_give_to_npc"] = true

	var save := StateSchema.create_empty_save("player_slot", "chap_01", "room_start", "Test", 1)
	InventoryService.initialize_runtime_item_states(bundle, save)

	# Aufnehmen & prüfen, dass Münze nicht wieder in der Szene erscheint
	var pick_coin := InventoryService.pickup_item(bundle, save, start_room, coin["id"])
	assert_cb.call(pick_coin["ok"] and InventoryService.has_item_in_inventory(save, coin["id"]), "Münze ins Inventar aufgenommen")
	assert_cb.call(not InventoryService.is_item_visible_in_room(bundle, save, start_room, coin["id"]), "Aufgenommene Münze wird nicht mehr im Raum angezeigt")

	# Pflicht-Test 3: Fehlgeschlagene Benutzung darf Münze NICHT verbrauchen!
	var failed_use := InventoryService.use_item(bundle, save, coin["id"], false)
	assert_cb.call(not failed_use["consumed"] and InventoryService.has_item_in_inventory(save, coin["id"]), "Verbrauchbare Münze bleibt bei fehlgeschlagener Benutzung im Inventar")

	# Erfolgreiche Benutzung am Kaugummiautomaten -> Münze wird verbraucht!
	var ok_use := InventoryService.use_item(bundle, save, coin["id"], true)
	assert_cb.call(ok_use["ok"] and ok_use["consumed"] and not InventoryService.has_item_in_inventory(save, coin["id"]), "Verbrauchbare Münze verschwindet nach erfolgreicher Benutzung")

	# Pflicht-Test 4: Wiederverwendbarer Schlüssel bleibt im Inventar!
	InventoryService.pickup_item(bundle, save, start_room, key["id"])
	var use_key_1 := InventoryService.use_item(bundle, save, key["id"], true)
	var use_key_2 := InventoryService.use_item(bundle, save, key["id"], true)
	assert_cb.call(use_key_1["ok"] and use_key_2["ok"] and InventoryService.has_item_in_inventory(save, key["id"]), "Wiederverwendbarer Schlüssel bleibt auch nach mehrfacher Benutzung im Inventar")

	# Übergabe an NPC
	var give_res := InventoryService.give_item_to_npc(bundle, save, key["id"], "char_orakel")
	var key_st := InventoryService.get_item_state(bundle, save, key["id"])
	assert_cb.call(
		give_res["ok"]
		and not InventoryService.has_item_in_inventory(save, key["id"])
		and key_st["status"] == "given_to_npc"
		and key_st["npc_id"] == "char_orakel",
		"An NPC übergebener Schlüssel verschwindet aus dem Inventar und speichert NPC-Zuordnung"
	)


static func _test_lost_key_in_dark_room_with_rechargeable_firefly(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[17] Gegenstand verlieren, dunkler Raum & aufladbarer magischer Leuchtkäfer")
	var proj_dir := tmp_base.path_join("stage4_dark_proj")
	var res := ProjectRepository.create_new_project(proj_dir, "Licht-Test")
	var bundle: Dictionary = res["bundle"]

	var dark_room := RoomDocument.create_room_in_bundle(bundle, "Finsterer Raum")
	dark_room["is_dark"] = true
	dark_room["required_light_level"] = 4
	var start_room: Dictionary = bundle["rooms"]["room_start"]

	var key := ItemDocument.create_item_in_bundle(bundle, "Verlorener Schlüssel", "room_start")
	key["initial_state"] = "in_inventory"
	key["can_be_lost"] = true
	key["recoverable_after_loss"] = true

	var firefly := ItemDocument.create_item_in_bundle(bundle, "Magischer Leuchtkäfer", "room_start")
	firefly["initial_state"] = "in_inventory"
	firefly["properties"]["emits_light"] = true
	firefly["properties"]["light_strength"] = 6
	firefly["properties"]["has_limited_charge"] = true
	firefly["properties"]["charge"] = 0
	firefly["properties"]["max_charge"] = 100
	firefly["properties"]["rechargeable"] = true
	firefly["properties"]["recharge_condition"] = "sonnenlicht"

	var save := StateSchema.create_empty_save("player_slot", "chap_01", dark_room["id"], "Finsterer Raum", 2)
	InventoryService.initialize_runtime_item_states(bundle, save)

	# Pflicht-Test 5: Lukas verliert den Schlüssel während einer Sequenz im finsteren Raum
	var lose_res := InventoryService.lose_item_in_room(bundle, save, key["id"], dark_room["id"], Vector2(415, 590), true, 4)
	var key_st := InventoryService.get_item_state(bundle, save, key["id"])
	assert_cb.call(
		lose_res["ok"]
		and not InventoryService.has_item_in_inventory(save, key["id"])
		and key_st["status"] == "lost_in_room"
		and key_st["room_id"] == dark_room["id"]
		and int(key_st["position"][0]) == 415
		and int(key_st["position"][1]) == 590,
		"Verlorener Schlüssel wird nicht gelöscht, sondern exakt im finsteren Raum bei (415, 590) abgelegt"
	)
	assert_cb.call(not InventoryService.is_item_visible_in_room(bundle, save, start_room, key["id"]), "Verlorener Schlüssel taucht nicht im falschen Raum auf")

	# Pflicht-Test 6: Ohne Licht ist der Schlüssel im finsteren Raum NICHT sichtbar / aufnehmbar
	assert_cb.call(not InventoryService.is_item_visible_in_room(bundle, save, dark_room, key["id"]), "Schlüssel ist im Dunkeln ohne Licht unsichtbar")
	assert_cb.call(not InventoryService.pickup_item(bundle, save, dark_room, key["id"])["ok"], "Schlüssel kann im Dunkeln ohne Licht nicht aufgenommen werden")

	# Ungeladener Leuchtkäfer lässt sich noch nicht einschalten
	var empty_light := InventoryService.set_light_active(bundle, save, firefly["id"], true)
	assert_cb.call(not empty_light["ok"], "Entladener Leuchtkäfer spendet ohne Aufladung kein Licht")

	# Falsche Aufladebedingung wird abgelehnt
	var wrong_charge := InventoryService.recharge_item(bundle, save, firefly["id"], "regenwasser")
	assert_cb.call(not wrong_charge["ok"], "Falsche Aufladebedingung lädt den Leuchtkäfer nicht auf")

	# Aufladen durch Sonnenlicht + Einschalten -> Lichtstärke 6 >= 4!
	var sun_charge := InventoryService.recharge_item(bundle, save, firefly["id"], "sonnenlicht")
	assert_cb.call(sun_charge["ok"] and int(sun_charge["charge"]) == 100, "Magischer Leuchtkäfer erfolgreich im Sonnenlicht aufgeladen")
	var lit_res := InventoryService.set_light_active(bundle, save, firefly["id"], true)
	assert_cb.call(lit_res["ok"] and InventoryService.get_active_light_level(bundle, save) == 6, "Aktiver Leuchtkäfer spendet Lichtstärke 6")

	# Jetzt ist der verlorene Schlüssel im finsteren Raum sichtbar und kann wieder aufgenommen werden!
	assert_cb.call(InventoryService.is_item_visible_in_room(bundle, save, dark_room, key["id"]), "Schlüssel wird bei ausreichendem Licht (6 >= 4) im finsteren Raum sichtbar")
	var recover_res := InventoryService.pickup_item(bundle, save, dark_room, key["id"])
	assert_cb.call(recover_res["ok"] and InventoryService.has_item_in_inventory(save, key["id"]), "Verlorener Schlüssel erfolgreich wiedergefunden und aufgenommen")


static func _test_item_combinations_and_roundtrip(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[18] Gegenstände kombinieren & Speichern/Laden (Round-Trip)")
	var proj_dir := tmp_base.path_join("stage4_combo_proj")
	var res := ProjectRepository.create_new_project(proj_dir, "Kombi-Test")
	var bundle: Dictionary = res["bundle"]

	var stick := ItemDocument.create_item_in_bundle(bundle, "Holzstock", "room_start")
	stick["initial_state"] = "in_inventory"
	var cloth := ItemDocument.create_item_in_bundle(bundle, "Ölgetränktes Tuch", "room_start")
	cloth["initial_state"] = "in_inventory"
	var torch := ItemDocument.create_item_in_bundle(bundle, "Fackel", "room_start")
	torch["initial_state"] = "hidden"
	torch["properties"]["emits_light"] = true
	torch["properties"]["light_strength"] = 5

	ItemDocument.add_combination(bundle, stick["id"], cloth["id"], torch["id"], true, true, "Eine helle Fackel!")

	# Speichern & Neuladen
	assert_cb.call(ProjectRepository.save_project(bundle)["ok"], "Gegenstände & Kombinationen gespeichert")
	var reloaded := ProjectRepository.load_project(proj_dir)
	assert_cb.call(reloaded["ok"], "Projekt mit Gegenständen & Kombinationen neu geladen")
	var r_bundle: Dictionary = reloaded["bundle"]
	assert_cb.call(ItemDocument.get_items(r_bundle).size() == 3 and ItemDocument.get_combinations(r_bundle).size() == 1, "Alle 3 Gegenstände & 1 Kombination nach Neuladen erhalten")

	var save := StateSchema.create_empty_save("player_slot", "chap_01", "room_start", "Kombi", 3)
	InventoryService.initialize_runtime_item_states(r_bundle, save)

	# In umgekehrter Reihenfolge kombinieren (Tuch + Stock -> Fackel)
	var combo_res := InventoryService.combine_items(r_bundle, save, cloth["id"], stick["id"])
	assert_cb.call(
		combo_res["ok"]
		and combo_res["result_item_id"] == torch["id"]
		and InventoryService.has_item_in_inventory(save, torch["id"])
		and not InventoryService.has_item_in_inventory(save, stick["id"])
		and not InventoryService.has_item_in_inventory(save, cloth["id"]),
		"Kombinieren (auch in umgekehrter Reihenfolge) erzeugt Fackel und verbraucht Zutaten"
	)
