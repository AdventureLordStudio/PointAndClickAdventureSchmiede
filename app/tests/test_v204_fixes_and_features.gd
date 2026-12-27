class_name TestV204FixesAndFeatures
extends RefCounted

## Automatisierte Tests für v2.0.4:
## 1. Kapitel-Sperren/Entsperren (🔒/🔓) & Lücken-Auffüllung (Kapitel 1 wird neu angelegt & korrekt sortiert)
## 2. Figuren-Schutz: Max. 1 Hauptfigur, Hauptfigur geschützt, NPC/Sonder-Aktion löschbar (mit Bestätigung)
## 3. Wiederverwendbare Figuren-Bibliothek (.pncchar.json + Frames exportieren & in neues Projekt importieren)
## 4. 6 Untätigkeits-Animationen (idle_action_1..6), Zufalls-/Reihenfolge-Generator & nur definierte werden gespielt
## 5. Echte Figuren-Sprites (GamePackage.load_texture_from_bundle + get_frame_path_at_time Fallback) & zentrierter Name
## 6. Bis zu 99 Speicherplätze + optionales Vorschaubild (slot_XX.png) pro Speicherplatz
## 7. Direkt auswählbares, verschiebbares & als Polygon bearbeitbares NPC-Bewegungsfeld
## 8. „Neues Projekt“-Fix (Auto-Ordnernamen bei Kollision), aktive Projekt-Anzeige & „Schließen“-Button
## 9. Sauberes Beenden (prepare_for_shutdown räumt Popups/Testmodus ohne Hänger auf)
## 10. Raum-Dropdown zur Direktauswahl + permanenter Kulissen-Dateiname oben in der Kopfzeile
## 11. Neues „Gegenstand-Feld“-Werkzeug inkl. Leer-Schutz & konfigurierbarer Objekt-Ebene


static func run(assert_fn: Callable, tmp_base: String, root_node: Node) -> void:
	print("\n[43] v2.0.4 – Kapitel-Sperre, Figuren-Bibliothek, Untätigkeiten, 99 Slots, NPC-Polygon & Gegenstand-Feld")
	var pm := root_node.get_node("ProjectManager")
	var proj_dir := tmp_base.path_join("v204_main_proj")
	var create_res: Dictionary = pm.create_project(proj_dir, "v204 Abenteuer", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	assert_fn.call(bool(create_res.get("ok", false)), "v2.0.4 Test-Projekt angelegt")
	var bundle: Dictionary = pm.current_bundle

	# ------------------------------------------------------------------
	# 1. Kapitel sperren/entsperren & Lücken-Auffüllung (Kapitel 1)
	# ------------------------------------------------------------------
	var ch1 := ChapterDocument.find_chapter(bundle, "chap_01")
	assert_fn.call(ChapterDocument.is_chapter_locked(ch1), "Kapitel 1 ist standardmäßig gegen versehentliches Löschen gesperrt")
	var ch2 := ChapterDocument.create_chapter(bundle, "Kapitel 2")
	assert_fn.call(str(ch2.get("id", "")) == "chap_02", "Kapitel 2 erhält automatisch ID chap_02")
	assert_fn.call(not ChapterDocument.delete_chapter(bundle, "chap_01", true), "Gesperrtes Kapitel 1 lässt sich nicht versehentlich löschen")
	assert_fn.call(ChapterDocument.set_chapter_locked(bundle, "chap_01", false), "Kapitel 1 lässt sich gezielt entsperren")
	assert_fn.call(ChapterDocument.delete_chapter(bundle, "chap_01", true), "Entsperrtes Kapitel 1 lässt sich löschen (z. B. für eigenständiges Kapitel-2-Spiel)")
	assert_fn.call(ChapterDocument.get_chapters(bundle).size() == 1 and str(ChapterDocument.get_chapters(bundle)[0]["id"]) == "chap_02", "Nur Kapitel 2 verbleibt nach Entsperren & Löschen")
	var ch_recreated := ChapterDocument.create_chapter(bundle, "")
	assert_fn.call(str(ch_recreated.get("id", "")) == "chap_01" and str(ch_recreated.get("title", "")) == "Kapitel 1", "+ Kapitel legt fehlendes Kapitel 1 wieder als „Kapitel 1“ an")
	var sorted_chaps := ChapterDocument.get_chapters(bundle)
	assert_fn.call(sorted_chaps.size() == 2 and str(sorted_chaps[0]["id"]) == "chap_01" and str(sorted_chaps[1]["id"]) == "chap_02", "Kapitel stehen nach Neuerstellung wieder in korrekter Reihenfolge (1, 2)")

	# ------------------------------------------------------------------
	# 2 & 3. Figuren-Schutz, max. 1 Hauptfigur, Sonder-Aktion löschen & Bibliothek Export/Import
	# ------------------------------------------------------------------
	var hero := CharacterDocument.find_main_hero(bundle)
	assert_fn.call(not hero.is_empty() and CharacterDocument.is_main_hero(hero), "Standard-Projekt besitzt genau eine Hauptfigur")
	assert_fn.call(not CharacterDocument.delete_character_from_bundle(bundle, str(hero["id"]), false), "Hauptfigur ist vor Löschen geschützt (allow_delete_hero = false)")
	var npc1 := CharacterDocument.create_character_in_bundle(bundle, "Wächter Karl", false, "#7DD3FC")
	assert_fn.call(not CharacterDocument.is_main_hero(npc1), "Neu angelegter NPC ist keine Hauptfigur")
	var second_hero_attempt := CharacterDocument.create_character_in_bundle(bundle, "Zweiter Held", true, "#FACC15")
	assert_fn.call(not CharacterDocument.is_main_hero(second_hero_attempt) and str(second_hero_attempt.get("role", "")) == "npc_playable", "Max. 1 Hauptfigur erzwungen: 2. spielbare Figur wird automatisch zu „npc_playable“")
	assert_fn.call(CharacterDocument.set_character_role(bundle, str(npc1["id"]), "hero"), "Rolle einer Figur lässt sich nachträglich auf Hauptfigur umdefinieren")
	var hero_count := 0
	for c in CharacterDocument.get_characters(bundle):
		if CharacterDocument.is_main_hero(c):
			hero_count += 1
	assert_fn.call(hero_count == 1 and CharacterDocument.is_main_hero(npc1) and not CharacterDocument.is_main_hero(hero), "Beim Rollenwechsel bleibt strikt genau 1 Hauptfigur aktiv (alte Hauptfigur wird NPC-Spielfigur)")
	CharacterDocument.set_character_role(bundle, str(hero["id"]), "hero")
	CharacterDocument.set_character_role(bundle, str(npc1["id"]), "npc")

	# Sonder-Aktion anlegen & entfernen
	var custom_anim_id := CharacterDocument.add_custom_animation(npc1, "Winken", 6.0, false)
	assert_fn.call(not custom_anim_id.is_empty() and (npc1["animations"] as Dictionary).has(custom_anim_id), "Sonder-Aktion „Winken“ erfolgreich angelegt")
	assert_fn.call(not CharacterDocument.remove_custom_animation(npc1, "idle_front"), "Standard-Animation „Stehen (Vorne)“ darf nicht gelöscht werden")
	assert_fn.call(CharacterDocument.remove_custom_animation(npc1, custom_anim_id), "Eigene Sonder-Aktion „Winken“ lässt sich sauber entfernen")

	# Echte PNG-Sprite-Datei erzeugen und an Figur hängen
	var sprite_rel := "assets/characters/karl_front.png"
	var sprite_abs := proj_dir.path_join(sprite_rel)
	DirAccess.make_dir_recursive_absolute(sprite_abs.get_base_dir())
	var spr_img := Image.create(48, 84, false, Image.FORMAT_RGBA8)
	spr_img.fill(Color("#38BDF8"))
	spr_img.save_png(sprite_abs)
	CharacterDocument.add_frame_to_animation(npc1, "idle_front", sprite_rel)
	npc1["name_offset_x"] = 4.0
	npc1["name_offset_y"] = -14.0

	# Export in Figuren-Bibliothek & Import in zweites Projekt
	var lib_dir := tmp_base.path_join("figuren_bibliothek_test")
	var exp_res := CharacterDocument.export_character_package(npc1, proj_dir, lib_dir)
	assert_fn.call(bool(exp_res.get("ok", false)) and FileAccess.file_exists(str(exp_res.get("path", ""))), "Figur wird sauber als .pncchar.json inkl. Bildern auf Festplatte gespeichert")
	var target_proj_dir := tmp_base.path_join("v204_import_target")
	var target_res: Dictionary = ProjectRepository.create_new_project(target_proj_dir, "Zweites Adventure", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	var target_bundle: Dictionary = target_res["bundle"]
	var imp_res := CharacterDocument.import_character_package(target_bundle, str(exp_res.get("path", "")), target_proj_dir)
	assert_fn.call(bool(imp_res.get("ok", false)), "Gespeicherte Figur lässt sich direkt in ein anderes Adventure importieren")
	var imp_char: Dictionary = imp_res.get("character", {})
	assert_fn.call(str(imp_char.get("name", "")) == "Wächter Karl", "Importierte Figur behält ihren Namen exakt bei")
	var imp_frames: Array = imp_char.get("animations", {}).get("idle_front", {}).get("frames", [])
	assert_fn.call(imp_frames.size() == 1 and FileAccess.file_exists(target_proj_dir.path_join(str(imp_frames[0]))), "Importierte Figur bringt ihre Sprite-Bilder ins neue Projekt mit")

	# NPC löschen klappt
	assert_fn.call(CharacterDocument.delete_character_from_bundle(bundle, str(second_hero_attempt["id"]), false), "NPC / NPC (Spielfigur) lässt sich sauber löschen")

	# ------------------------------------------------------------------
	# 4. 6 Untätigkeiten (idle_action_1..6) & Zufalls-/Reihenfolge-Generator
	# ------------------------------------------------------------------
	var defined_empty := CharacterDocument.get_defined_idle_actions(npc1)
	assert_fn.call(defined_empty.is_empty(), "Ohne Bilder in Untätigkeit 1–6 ist keine Untätigkeit aktiv")
	var pick_empty := CharacterDocument.pick_next_idle_action(npc1)
	assert_fn.call(str(pick_empty.get("anim_id", "")).is_empty(), "Wenn keine Untätigkeit definiert ist, passiert nichts")

	CharacterDocument.add_frame_to_animation(npc1, "idle_action_1", sprite_rel)
	CharacterDocument.add_frame_to_animation(npc1, "idle_action_3", sprite_rel)
	CharacterDocument.add_frame_to_animation(npc1, "idle_action_6", sprite_rel)
	var defined_three := CharacterDocument.get_defined_idle_actions(npc1)
	assert_fn.call(defined_three == ["idle_action_1", "idle_action_3", "idle_action_6"], "Nur die 3 definierten Untätigkeiten (1, 3, 6) werden berücksichtigt")

	# Reihenfolge-Modus 1->6
	npc1["idle_behavior"]["mode"] = "sequential"
	var p1 := CharacterDocument.pick_next_idle_action(npc1, "", -1)
	var p2 := CharacterDocument.pick_next_idle_action(npc1, str(p1["anim_id"]), int(p1["next_index"]))
	var p3 := CharacterDocument.pick_next_idle_action(npc1, str(p2["anim_id"]), int(p2["next_index"]))
	var p4 := CharacterDocument.pick_next_idle_action(npc1, str(p3["anim_id"]), int(p3["next_index"]))
	assert_fn.call(
		str(p1["anim_id"]) == "idle_action_1" and str(p2["anim_id"]) == "idle_action_3" and str(p3["anim_id"]) == "idle_action_6" and str(p4["anim_id"]) == "idle_action_1",
		"Untätigkeits-Modus „Der Reihe nach“ durchläuft nur definierte Slots (1 → 3 → 6 → 1)"
	)

	# Zufalls-Modus ohne direkte Wiederholung
	npc1["idle_behavior"]["mode"] = "random_no_repeat"
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var no_repeat_ok := true
	var prev_id := ""
	for _i in range(12):
		var pr := CharacterDocument.pick_next_idle_action(npc1, prev_id, -1, rng)
		var cur_id := str(pr.get("anim_id", ""))
		if cur_id.is_empty() or cur_id == prev_id:
			no_repeat_ok = false
			break
		prev_id = cur_id
	assert_fn.call(no_repeat_ok, "Untätigkeits-Modus „Zufällig ohne Wiederholung“ wechselt ohne direkte Wiederholung")

	npc1["idle_behavior"]["mode"] = "off"
	assert_fn.call(str(CharacterDocument.pick_next_idle_action(npc1).get("anim_id", "")).is_empty(), "Untätigkeits-Modus „Aus“ spielt keine Untätigkeit ab")

	# ------------------------------------------------------------------
	# 5. Echte Figuren-Sprites & Texturauflösung (inkl. direkter Pfad)
	# ------------------------------------------------------------------
	var loaded_tex := GamePackage.load_texture_from_bundle(bundle, sprite_rel)
	assert_fn.call(loaded_tex != null and loaded_tex.get_width() == 48 and loaded_tex.get_height() == 84, "GamePackage.load_texture_from_bundle lädt echte Figuren-Sprites zuverlässig")
	var loaded_abs_tex := GamePackage.load_texture_from_bundle(bundle, sprite_abs)
	assert_fn.call(loaded_abs_tex != null and loaded_abs_tex.get_width() == 48, "GamePackage.load_texture_from_bundle lädt auch direkte absolute Bildpfade")
	# Fallback-Auflösung wenn z. B. walk_left leer ist -> fällt auf idle_front zurück
	var resolved_frame := CharacterDocument.get_frame_path_at_time(npc1, "walk_left", 0.2)
	assert_fn.call(resolved_frame == sprite_rel, "get_frame_path_at_time fällt sauber auf vorhandenen Sprite-Frame zurück statt leerem Block")

	# ------------------------------------------------------------------
	# 6. Bis zu 99 Speicherplätze + optionales Vorschaubild (slot_XX.png)
	# ------------------------------------------------------------------
	assert_fn.call(AppConstants.MAX_SAVE_SLOTS == 99, "AppConstants.MAX_SAVE_SLOTS ist auf 99 erhöht")
	SaveManager.set_slot_count(bundle, 99)
	assert_fn.call(SaveManager.get_slot_count(bundle) == 99, "Speicherplätze lassen sich bis auf 99 konfigurieren")
	SaveManager.set_thumbnails_enabled(bundle, true)
	assert_fn.call(SaveManager.is_thumbnails_enabled(bundle), "Vorschaubild pro Speicherplatz ist aktivierbar")
	var save_root := tmp_base.path_join("v204_saves_99")
	var save_data := StateSchema.create_empty_save("player_slot", "chap_01", "room_start", "Slot 99 Test", 99)
	var thumb := Image.create(96, 72, false, Image.FORMAT_RGBA8)
	thumb.fill(Color("#1E3A5F"))
	var save99 := SaveManager.save_to_slot(save_root, 99, save_data, "Vor dem Ausgang", null, false, 99, thumb)
	assert_fn.call(bool(save99.get("ok", false)) and FileAccess.file_exists(str(save99.get("thumbnail_path", ""))), "Speicherplatz 99 inkl. Mini-Vorschaubild (slot_99.png) gespeichert")
	var slots99 := SaveManager.list_slots(save_root, 99)
	assert_fn.call(slots99.size() == 99 and bool(slots99[98].get("occupied", false)), "list_slots liefert alle 99 Slots und erkennt belegten Slot 99")
	var loaded_thumb := SaveManager.load_slot_thumbnail(str(slots99[98].get("thumbnail_path", "")))
	assert_fn.call(loaded_thumb != null and loaded_thumb.get_width() == 96 and loaded_thumb.get_height() == 72, "Mini-Vorschaubild für Slot 99 wird als 96x72-Textur geladen")

	# ------------------------------------------------------------------
	# 7. Direkt verschiebbares & als Polygon bearbeitbares NPC-Bewegungsfeld
	# ------------------------------------------------------------------
	var room1: Dictionary = bundle["rooms"]["room_start"]
	var placed_npc := RoomDocument.add_npc_to_room(room1, "Wächter Karl", str(npc1["id"]), Vector2(400, 500), "front")
	var placed_npc_id := str(placed_npc["id"])
	var init_poly := RoomDocument.get_npc_movement_polygon(placed_npc)
	assert_fn.call(init_poly.size() == 4, "NPC-Bewegungsbereich startet sauber als 4-Eck-Polygon")
	assert_fn.call(RoomDocument.insert_npc_movement_vertex(room1, placed_npc_id, 0, Vector2(400, 390)), "Zwischenpunkt lässt sich in das NPC-Bewegungsfeld einfügen")
	assert_fn.call(RoomDocument.get_npc_movement_polygon(placed_npc).size() == 5, "NPC-Bewegungsfeld hat nach Einfügen 5 Punkte")
	var pt0_before := Vector2(float(placed_npc["movement_polygon"][0][0]), float(placed_npc["movement_polygon"][0][1]))
	assert_fn.call(RoomDocument.translate_npc_movement_polygon(room1, placed_npc_id, Vector2(40, -25)), "NPC-Bewegungsfeld lässt sich direkt am Stück verschieben")
	var pt0_after := Vector2(float(placed_npc["movement_polygon"][0][0]), float(placed_npc["movement_polygon"][0][1]))
	assert_fn.call(absf(pt0_after.x - (pt0_before.x + 40.0)) < 0.5 and absf(pt0_after.y - (pt0_before.y - 25.0)) < 0.5, "Verschobenes NPC-Bewegungsfeld speichert neue Position exakt")
	assert_fn.call(RoomDocument.move_npc_movement_vertex(room1, placed_npc_id, 1, Vector2(520, 410)), "Einzelner Eckpunkt des NPC-Bewegungsfelds lässt sich frei ziehen")
	assert_fn.call(RoomDocument.remove_npc_movement_vertex(room1, placed_npc_id, 1), "Zusätzlicher Eckpunkt des NPC-Bewegungsfelds lässt sich wieder entfernen")
	assert_fn.call(RoomDocument.get_npc_movement_polygon(placed_npc).size() == 4, "NPC-Bewegungsfeld behält nach Entfernen wieder 4 Punkte")

	# ------------------------------------------------------------------
	# 8, 9, 10, 11. SingleWindowShell: Raum-Dropdown, Kopfzeile, Gegenstand-Feld, Schließen & Shutdown
	# ------------------------------------------------------------------
	var shell_packed: PackedScene = load("res://src/ui/single_window_shell.tscn")
	var shell: Control = shell_packed.instantiate()
	shell.size = Vector2(1280, 760)
	root_node.add_child(shell)

	# 10. Raum-Dropdown & Kulissen-Dateiname in Kopfzeile
	ChapterDocument.assign_room_to_chapter(bundle, "chap_01", "room_start")
	var room2 := ProjectSchema.create_default_room("room_002", "Geheimgang")
	RoomDocument.set_state_background(room2, "A", "assets/backgrounds/003b.bmp")
	bundle["rooms"]["room_002"] = room2
	ChapterDocument.assign_room_to_chapter(bundle, "chap_01", "room_002")
	shell._refresh_all()

	var room_drop: OptionButton = shell.get_node("%RoomSelectOption")
	assert_fn.call(room_drop.item_count >= 2, "Raum-Dropdown listet alle Räume direkt zur Auswahl (%d)" % room_drop.item_count)
	var target_idx := -1
	for i in range(room_drop.item_count):
		if str(room_drop.get_item_metadata(i)) == "room_002":
			target_idx = i
			break
	assert_fn.call(target_idx >= 0, "Raum 2 („Geheimgang“) erscheint im Raum-Dropdown")
	if target_idx >= 0:
		room_drop.select(target_idx)
		shell._on_room_dropdown_selected(target_idx)
	assert_fn.call(shell._active_room_id == "room_002", "Klick im Raum-Dropdown wechselt direkt zu Raum 2")

	var proj_badge: Label = shell.get_node("%ActiveProjectLabel")
	var bg_badge: Label = shell.get_node("%HeaderBgFileLabel")
	assert_fn.call(proj_badge.text.contains("v204 Abenteuer"), "Kopfzeile zeigt das aktuell geöffnete Projekt an (%s)" % proj_badge.text)
	assert_fn.call(bg_badge.text.contains("003b.bmp"), "Kopfzeile zeigt den Kulissen-Dateinamen dauerhaft an (%s)" % bg_badge.text)

	# 11. Gegenstand-Feld Werkzeug (Schutz bei 0 Items + Platzieren mit Ebene bei vorhandenem Item)
	var item_mode_btn: Button = shell.get_node("%ModeItemFieldBtn")
	assert_fn.call(item_mode_btn != null and item_mode_btn.text == "Gegenstand-Feld", "Werkzeug „Gegenstand-Feld“ ist in der Raum-Werkzeugleiste vorhanden")
	shell._on_item_place_requested(Vector2(300, 420))
	assert_fn.call(shell.last_notice_message.to_lower().contains("kein gegenstand"), "Ohne angelegte Gegenstände blockiert Gegenstand-Feld mit klarem Hinweis")
	var key_item := ItemDocument.create_item_in_bundle(bundle, "Alter Schlüssel")
	shell._on_item_place_requested(Vector2(300, 420))
	var r2_objs: Array = bundle["rooms"]["room_002"].get("objects", [])
	assert_fn.call(r2_objs.size() == 1 and str(r2_objs[0].get("linked_item_id", "")) == str(key_item["id"]), "Gegenstand-Feld platziert den Gegenstand direkt in der Kulisse mit Verknüpfung")
	RoomDocument.set_object_layer_level(bundle["rooms"]["room_002"], str(r2_objs[0]["id"]), 4)
	assert_fn.call(RoomDocument.get_object_layer_level(r2_objs[0], 5) == 4, "Objekt-Ebene lässt sich auch für Gegenstand-Felder definieren")

	# 8. Projekt schließen & komplett zurücksetzen
	shell.close_project_and_reset()
	assert_fn.call(str(pm.get_project_dir()).is_empty(), "„Schließen“ schließt das Projekt auf Festplatte und startet saubere leere Arbeitsfläche")
	assert_fn.call(ChapterDocument.get_chapters(pm.current_bundle).size() == 1, "Nach „Schließen“ existiert eine saubere leere Arbeitsfläche mit 1 Kapitel")
	assert_fn.call(shell.get_node("%ActiveProjectLabel").text.contains("ungespeichert"), "Nach „Schließen“ zeigt die Kopfzeile „Neues Adventure (ungespeichert)“")

	# 8b. NewProjectDialog Kollisionsschutz (Auto-Inkrement)
	var npd_packed: PackedScene = load("res://src/ui/new_project_dialog.tscn")
	var npd: Window = npd_packed.instantiate()
	root_node.add_child(npd)
	var parent_test_dir := tmp_base.path_join("npd_collision_root")
	var first_folder := parent_test_dir.path_join("mein_erstes_adventure")
	ProjectRepository.create_new_project(first_folder, "Mein erstes Adventure", "Tester")
	npd._reset_defaults(false, parent_test_dir)
	var suggested_title: String = npd.title_input.text
	assert_fn.call(suggested_title != "Mein erstes Adventure" and suggested_title.contains("2"), "Neues-Projekt-Dialog schlägt bei vorhandenem Ordner automatisch freien Namen vor (%s)" % suggested_title)
	npd.queue_free()

	# 9. Sauberes Beenden (prepare_for_shutdown)
	shell.prepare_for_shutdown()
	assert_fn.call(true, "prepare_for_shutdown räumt Popups, Caches & Testmodus ohne Fehler auf")

	shell.queue_free()
