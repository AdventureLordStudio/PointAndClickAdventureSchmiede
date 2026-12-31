extends SceneTree

## Automatisierte End-to-End-Prüfung für Point&Click Adventure Schmiede v2.1.0:
## 1. Version & Fenstertitel ("Point&Click Adventure Schmiede v2.1.0")
## 2. Herbert in Prolog 1.1: Startpunkt-Dialog (2 Zeilen, Blickwechsel Vorne -> Links, Sprachausgabe),
##    automatische Blickrichtung beim Weitergehen, Stopp an Wegpunkt P3 (2 Zeilen, Links -> Vorne),
##    Weitergehen bis Ziel und Warten bis alle Aktionen fertig sind vor Schrittwechsel
## 3. Unterschritt-Isolation in der echten Editor-UI: Ziehen / Entfernen / Hinzufügen in 1.2
##    verändert 1.1 NICHT; 1.2 erbt automatisch die Endposition aus 1.1
## 4. Mehrteilige Szene 2.1 -> 2.2 -> 2.3 -> 2.4: Offscreen-Eintritt (X > 1024) mit Verzögerung,
##    Endpositions-Vererbung, durchlaufende Schneeflocken (persist_across_substeps) auch bei
##    Direkt-Test ab 2.4, sowie realistisches Herauslaufen aus dem Bildschirmrand (exit_right)
## 5. Sprechende ObjektNPCs: Fliegender Zauberstab (spricht während des Fliegens, pause_movement = false)
##    + Sandwirbelwind (schwebt/animiert am Wegpunkt während Dialog, pause_movement = true)
## 6. „Weiter“-Taste schaltet aktive Wegpunkt-Dialogzeile weiter ohne den Schritt zu überspringen
## 7. Einheitliche Unterstützung + verlustfreier JSON-Roundtrip in Prolog, Epilog & Zwischensequenzen

var _passed := 0
var _failed := 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
		print("  [OK] %s" % msg)
	else:
		_failed += 1
		push_error("  [FEHLER] %s" % msg)


func _init() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	print("=== Starte v2.1.0 Prüfung (Wegpunkt-Dialoge, Unterschritt-Isolation, Rand-Verlassen & sprechende ObjektNPCs) ===")
	var pm := root.get_node_or_null("/root/ProjectManager")
	var lm := root.get_node_or_null("/root/LockManager")
	if pm == null:
		_assert(false, "ProjectManager Autoload fehlt")
		quit(1)
		return

	var tmp_root := "/tmp/pnc_test_v2_1_0_%d" % Time.get_ticks_msec()
	DirAccess.make_dir_recursive_absolute(tmp_root)

	# ------------------------------------------------------------------
	# 1. Version & Fenstertitel
	# ------------------------------------------------------------------
	print("[1] Version & Fenstertitel")
	var vinfo: Dictionary = AppConstants.load_version_info()
	_assert(int(vinfo.get("major", 0)) == 2 and int(vinfo.get("minor", 0)) >= 1 and int(vinfo.get("patch", -1)) >= 0,
		"version.json liefert gültige v2.1.x+-Version (ist %d.%d.%d)" % [int(vinfo.get("major", 0)), int(vinfo.get("minor", 0)), int(vinfo.get("patch", 0))])
	var exp_v21_title := "Point&Click Adventure Schmiede v%d.%d.%d" % [int(vinfo.get("major", 0)), int(vinfo.get("minor", 0)), int(vinfo.get("patch", 0))]
	_assert(AppConstants.get_app_title() == exp_v21_title,
		"Fenstertitel lautet exakt '%s' (ist '%s')" % [exp_v21_title, AppConstants.get_app_title()])

	# Testprojekt anlegen mit Hauptfigur "Herbert" & einem NPC "Fremder"
	var proj_dir := tmp_root.path_join("test_v210_proj")
	var cr: Dictionary = pm.create_project(proj_dir, "V210 Testspiel", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	_assert(bool(cr.get("ok", false)), "Testprojekt erfolgreich angelegt")
	var bundle: Dictionary = pm.current_bundle
	var herbert := CharacterDocument.find_main_hero(bundle)
	herbert["name"] = "Herbert"
	var herbert_id := str(herbert.get("id", ""))
	var npc_fremder: Dictionary = CharacterDocument.create_character_in_bundle(bundle, "Fremder", false)
	var fremder_id := str(npc_fremder.get("id", ""))
	var chap_id := str(ChapterDocument.get_start_chapter(bundle).get("id", "chap_01"))

	# ------------------------------------------------------------------
	# 2. Herbert in Prolog 1.1: Start-Dialog (2 Zeilen) + P3-Dialog (2 Zeilen) + Auto-Blick + Warten vor Schrittwechsel
	# ------------------------------------------------------------------
	print("[2] Herbert in Prolog 1.1: Startpunkt- & Wegpunkt-P3-Dialoge, Blickwechsel, Sprachausgabe & Warten vor Schrittwechsel")
	var prolog := StorySequenceDocument.get_chapter_prolog(bundle, chap_id)
	var ms1: Dictionary = StorySequenceDocument.add_main_step(prolog, "Düsterer Wald", "")
	var sub11: Dictionary = ms1["substeps"][0]
	sub11["text"] = ""
	sub11["advance_mode"] = "timer"
	sub11["duration_sec"] = 0.5
	StorySequenceDocument.set_scene_character(ms1, herbert_id, "Herbert", Vector2(180.0, 580.0), "front")
	StorySequenceDocument.set_actor_motion(sub11, herbert_id, {
		"action": "walk_to",
		"facing": "front",
		"target_pos": [740.0, 580.0],
		"walk_speed": 200.0,
		"after_reach": "stay",
		"path_profile": "custom",
		"waypoints": [[320.0, 580.0], [440.0, 580.0], [560.0, 580.0]], # P1, P2, P3
		"point_dialogs": {
			"start": [
				ObjectNpcDocument.create_point_dialog_line("ohh Mann was für ein düsterer Wald", "front", 2.0, "audio/voice/herbert_s1.wav", true),
				ObjectNpcDocument.create_point_dialog_line("uff diese Krähen mit rot leuchtenden Augen sind furchterregend...", "left", 2.0, "audio/voice/herbert_s2.wav", true),
			],
			"wp_2": [
				ObjectNpcDocument.create_point_dialog_line("bin ich da nicht schon mal gelaufen?", "left", 2.0, "audio/voice/herbert_p3_1.wav", true),
				ObjectNpcDocument.create_point_dialog_line("Moment mal, da ist doch ein Weg, wo der nur hinführen mag?", "front", 2.0, "", true),
			],
		},
	})
	# Zweiten Unterschritt 1.2 anhängen, damit wir prüfen können, dass 1.1 ERST danach weiterschaltet
	var sub12 := StorySequenceDocument.add_substep(prolog, 0, "Nächster Abschnitt")
	sub12["advance_mode"] = "click"

	var sess := AdventureSession.new()
	var emitted_voices: Array[String] = []
	sess.story_voice_requested.connect(func(vp: String, _vol: int) -> void: emitted_voices.append(vp))
	var st_res := sess.start_test_session(bundle, {"skip_prolog": false}, lm, tmp_root)
	_assert(bool(st_res.get("ok", false)) and sess.is_story_sequence_active(), "Prolog-Test gestartet")
	_assert(sess.story_step_index == 0, "Startet exakt bei Schritt 1.1 (flat_index = 0)")

	var hc: Dictionary = sess.story_characters.get(herbert_id, {})
	_assert(str(hc.get("facing", "")) == "front", "Herbert blickt bei Start-Dialogzeile 1 nach vorne")
	_assert(bool(hc.get("paused_for_dialog", false)), "Herbert bleibt während Start-Dialog stehen")
	_assert(emitted_voices.size() == 1 and emitted_voices[0] == "audio/voice/herbert_s1.wav", "Sprachdatei für Start-Zeile 1 wurde ausgelöst")
	var dlg0 := sess.get_active_story_point_dialogs()
	_assert(dlg0.size() == 1 and str(dlg0[0].get("text", "")) == "ohh Mann was für ein düsterer Wald", "Aktive Sprechblase zeigt Start-Zeile 1")

	# Nach 1.0s spricht er noch Zeile 1 und steht noch am Start (und ist NICHT zu 1.2 gesprungen!)
	for _i in range(10):
		sess.advance(0.1)
	_assert(sess.story_step_index == 0, "Auto-Timer überspringt 1.1 NICHT während Start-Dialog läuft")
	_assert((sess.story_characters[herbert_id]["pos"] as Vector2).distance_to(Vector2(180.0, 580.0)) < 1.0, "Herbert steht während Start-Zeile 1 noch exakt am Startpunkt")

	# Nach weiteren 1.2s -> Start-Zeile 2 aktiv, Blickrichtung wechselt auf "left", Sprachdatei 2 ausgelöst!
	for _i in range(12):
		sess.advance(0.1)
	_assert(str(sess.story_characters[herbert_id].get("facing", "")) == "left", "Herbert blickt bei Start-Dialogzeile 2 automatisch nach links")
	_assert(emitted_voices.size() == 2 and emitted_voices[1] == "audio/voice/herbert_s2.wav", "Sprachdatei für Start-Zeile 2 wurde ausgelöst")
	var dlg1 := sess.get_active_story_point_dialogs()
	_assert(dlg1.size() == 1 and str(dlg1[0].get("text", "")).begins_with("uff diese Krähen"), "Aktive Sprechblase zeigt Start-Zeile 2")

	# Nach weiteren 2.1s -> Start-Dialog fertig, Herbert dreht sich automatisch nach rechts (Laufrichtung!) und läuft los!
	for _i in range(21):
		sess.advance(0.1)
	_assert(str(sess.story_characters[herbert_id].get("facing", "")) == "right", "Nach Start-Dialog schlägt Herbert automatisch Laufrichtung 'rechts' ein")
	_assert((sess.story_characters[herbert_id]["pos"] as Vector2).x > 185.0, "Herbert ist nach Start-Dialog losgelaufen (X=%.1f)" % (sess.story_characters[herbert_id]["pos"] as Vector2).x)

	# Weiterlaufen bis P3 (Distanz 180 -> 560 = 380 px bei 200 px/s ≈ 1.9 s)
	for _i in range(22):
		sess.advance(0.1)
	var pos_p3: Vector2 = sess.story_characters[herbert_id]["pos"]
	_assert(pos_p3.distance_to(Vector2(560.0, 580.0)) < 2.5, "Herbert hält exakt an Wegpunkt P3 (560, 580) an (ist %.1f, %.1f)" % [pos_p3.x, pos_p3.y])
	_assert(bool(sess.story_characters[herbert_id].get("paused_for_dialog", false)), "Herbert pausiert am Wegpunkt P3 für seinen Dialog")
	_assert(str(sess.story_characters[herbert_id].get("facing", "")) == "left", "Bei P3-Zeile 1 blickt Herbert nach links")
	_assert(emitted_voices.has("audio/voice/herbert_p3_1.wav"), "Sprachdatei für P3-Zeile 1 wurde ausgelöst")
	_assert(sess.story_step_index == 0, "Schritt 1.1 bleibt während P3-Dialog aktiv")

	# Test [6] mittendrin: „Weiter“-Klick schaltet P3-Zeile 1 -> P3-Zeile 2 weiter, OHNE 1.1 zu überspringen!
	var kept_going := sess.advance_story_sequence()
	_assert(kept_going and sess.story_step_index == 0, "„Weiter“-Klick während P3-Zeile 1 überspringt Schritt 1.1 NICHT")
	_assert(str(sess.story_characters[herbert_id].get("facing", "")) == "front", "Nach „Weiter“-Klick blickt Herbert für P3-Zeile 2 nach vorne")
	var dlg_p3_2 := sess.get_active_story_point_dialogs()
	_assert(dlg_p3_2.size() == 1 and str(dlg_p3_2[0].get("text", "")).begins_with("Moment mal"), "P3-Zeile 2 wird nach „Weiter“-Klick angezeigt")

	# P3-Zeile 2 per Timer auslaufen lassen (2.1s) -> Herbert geht weiter nach rechts zum Ziel (740, 580)
	for _i in range(21):
		sess.advance(0.1)
	_assert(str(sess.story_characters[herbert_id].get("facing", "")) == "right", "Nach P3-Dialog dreht sich Herbert wieder automatisch in Laufrichtung rechts")
	# Restweg 560 -> 740 = 180 px bei 200 px/s ≈ 0.9s + 0.5s Auto-Weiter-Timer = 1.4s
	for _i in range(18):
		sess.advance(0.1)
	_assert(sess.story_step_index == 1, "Erst NACH Abschluss aller Wegpunkte & Dialoge schaltet 1.1 automatisch auf 1.2 weiter (idx=%d)" % sess.story_step_index)
	sess.stop_session()

	# ------------------------------------------------------------------
	# 3. Unterschritt-Isolation in der echten Editor-UI (StorySequenceEditorPanel)
	# ------------------------------------------------------------------
	print("[3] Unterschritt-Isolation in StorySequenceEditorPanel (1.2 verändert 1.1 NICHT)")
	var panel_scene: PackedScene = load("res://src/editors/story/story_sequence_editor_panel.tscn")
	var story_panel: Control = panel_scene.instantiate()
	root.add_child(story_panel)
	story_panel.setup_mode("prolog", chap_id)

	# In 1.2 wechseln (row_meta: main 0, sub 0 = 1.1, sub 1 = 1.2)
	story_panel._selected_main_idx = 0
	story_panel._selected_sub_idx = 1
	story_panel._refresh_detail_and_preview()

	var resolved_12: Array = StorySequenceDocument.resolve_characters_for_substep(prolog, 0, 1)
	_assert(resolved_12.size() == 1 and absf(float(resolved_12[0]["start_pos"][0]) - 740.0) < 1.5,
		"In Unterschritt 1.2 erbt Herbert automatisch seine Endposition (740, 580) aus 1.1")

	# Herbert in 1.2 verschieben -> 1.1 MUSS unverändert bei 180 bleiben!
	story_panel._on_preview_scene_char_dragged(herbert_id, Vector2(650.0, 560.0))
	var resolved_11_after_drag: Array = StorySequenceDocument.resolve_characters_for_substep(prolog, 0, 0)
	var resolved_12_after_drag: Array = StorySequenceDocument.resolve_characters_for_substep(prolog, 0, 1)
	_assert(absf(float(resolved_11_after_drag[0]["start_pos"][0]) - 180.0) < 1.0,
		"Verschieben von Herbert in 1.2 lässt seine Startposition in 1.1 (180) 100 % unverändert!")
	_assert(absf(float(resolved_12_after_drag[0]["start_pos"][0]) - 650.0) < 1.0,
		"In 1.2 steht Herbert an seiner eigenen neuen Position (650)")

	# Herbert in 1.2 entfernen -> 1.1 MUSS Herbert weiterhin enthalten!
	story_panel._pending_remove_char_id = herbert_id
	story_panel._confirm_remove_scene_character()
	var resolved_11_after_del: Array = StorySequenceDocument.resolve_characters_for_substep(prolog, 0, 0)
	var resolved_12_after_del: Array = StorySequenceDocument.resolve_characters_for_substep(prolog, 0, 1)
	_assert(resolved_11_after_del.size() == 1, "Entfernen von Herbert in 1.2 lässt Herbert in 1.1 erhalten!")
	_assert(resolved_12_after_del.is_empty(), "In 1.2 ist Herbert sauber entfernt")

	# ------------------------------------------------------------------
	# 4. Mehrteilige Szene 2.1 -> 2.2 -> 2.3 -> 2.4: Offscreen-Eintritt, Schneeflocken (persist) & Rand-Verlassen (exit_right)
	# ------------------------------------------------------------------
	print("[4] Mehrteilige Szene 2.1 -> 2.2 -> 2.3 -> 2.4 (Offscreen-Eintritt, Schnee weiterlaufen, Rand-Verlassen)")
	var ms2 := StorySequenceDocument.add_main_step(prolog, "Schneepfad", "")
	var sub21: Dictionary = ms2["substeps"][0]
	sub21["text"] = ""
	sub21["advance_mode"] = "click"
	StorySequenceDocument.set_scene_character(ms2, herbert_id, "Herbert", Vector2(200.0, 580.0), "right")
	# NPC Fremder startet AUSSERHALB rechts (X=1114) mit 0.4s Verzögerung und läuft auf Herbert zu!
	StorySequenceDocument.set_scene_character(ms2, fremder_id, "Fremder", Vector2(1114.0, 580.0), "left")
	StorySequenceDocument.set_actor_motion(sub21, herbert_id, {
		"action": "walk_to", "target_pos": [420.0, 580.0], "walk_speed": 220.0, "after_reach": "stay",
	})
	StorySequenceDocument.set_actor_motion(sub21, fremder_id, {
		"action": "walk_to", "target_pos": [560.0, 580.0], "walk_speed": 260.0, "after_reach": "stay", "start_delay_sec": 0.4,
	})

	var sub22 := StorySequenceDocument.add_substep(prolog, 1, "")
	StorySequenceDocument.set_actor_motion(sub22, herbert_id, {
		"action": "walk_to", "target_pos": [460.0, 580.0], "walk_speed": 180.0, "after_reach": "stay",
	})
	StorySequenceDocument.set_actor_motion(sub22, fremder_id, {
		"action": "walk_to", "target_pos": [540.0, 580.0], "walk_speed": 180.0, "after_reach": "stay",
	})

	var sub23 := StorySequenceDocument.add_substep(prolog, 1, "")
	var snow := ObjectNpcDocument.create_object_npc("Schneeflocken", Vector2(512.0, -40.0))
	snow["behavior"] = "move_to_target"
	snow["target_pos"] = [512.0, 820.0]
	snow["move_speed"] = 120.0
	snow["after_reach"] = "loop_restart"
	snow["persist_across_substeps"] = true
	StorySequenceDocument.add_object_npc_to_substep(sub23, snow)

	var sub24 := StorySequenceDocument.add_substep(prolog, 1, "")
	StorySequenceDocument.set_actor_motion(sub24, fremder_id, {
		"action": "walk_to",
		"target_pos": [940.0, 580.0],
		"walk_speed": 300.0,
		"after_reach": "exit_right", # Realistisch aus dem rechten Bildschirmrand laufen!
		"point_dialogs": {
			"start": [ObjectNpcDocument.create_point_dialog_line("Leb wohl, Herbert!", "left", 0.6, "", true)],
		},
	})

	# Positionen für 2.3 & 2.4 prüfen
	var res23 := StorySequenceDocument.resolve_characters_for_substep(prolog, 1, 2)
	var res24 := StorySequenceDocument.resolve_characters_for_substep(prolog, 1, 3)
	var map24 := {}
	for r in res24:
		map24[str(r["character_id"])] = r["start_pos"]
	_assert(res23.size() == 2 and res24.size() == 2, "In 2.3 und 2.4 stehen beide Figuren (Herbert & Fremder)")
	_assert(absf(float(map24[herbert_id][0]) - 460.0) < 1.0 and absf(float(map24[fremder_id][0]) - 540.0) < 1.0,
		"2.4 übernimmt exakt die Endpositionen aus 2.2 (Herbert=460, Fremder=540)")

	# Laufzeit-Test ab 2.1 -> 2.4 (Offscreen-Eintritt + Schneeflocken-Fortlauf + Offscreen-Austritt!)
	var sess2 := AdventureSession.new()
	sess2.start_test_session(bundle, {"skip_prolog": true}, lm, tmp_root)
	sess2.start_story_sequence(prolog, "single_section", 1, 0, true, true)
	# Fremder startet außerhalb (X=1114) und wartet 0.4s
	_assert((sess2.story_characters[fremder_id]["pos"] as Vector2).x > 1024.0, "Fremder startet außerhalb des rechten Bildschirmrands (X=1114)")
	sess2.advance(0.2)
	_assert(absf((sess2.story_characters[fremder_id]["pos"] as Vector2).x - 1114.0) < 1.0, "Fremder wartet während seiner Start-Verzögerung (0.4s)")
	for _i in range(30):
		sess2.advance(0.1)
	_assert((sess2.story_characters[fremder_id]["pos"] as Vector2).x <= 565.0, "Fremder ist realistisch von außen bis (560, 580) hineingelaufen")

	# Weiter zu 2.2 -> 2.3 -> 2.4
	sess2.advance_story_sequence(true) # -> 2.2
	sess2.advance_story_sequence(true) # -> 2.3 (Schnee startet!)
	_assert(sess2.story_object_npcs.size() == 1 and str(sess2.story_object_npcs[0]["name"]) == "Schneeflocken", "Schneeflocken in 2.3 gestartet")
	sess2.advance_story_sequence(true) # -> 2.4 (Schnee MUSS weiterlaufen!)
	_assert(sess2.story_object_npcs.size() == 1 and str(sess2.story_object_npcs[0]["name"]) == "Schneeflocken",
		"Schneeflocken mit persist_across_substeps laufen nahtlos in 2.4 weiter!")

	# In 2.4: Fremder spricht erst 0.6s, läuft dann zu 940 und danach realistisch über den Rand X > 1024 hinaus!
	for _i in range(22):
		sess2.advance(0.1)
	var f_mid: Dictionary = sess2.story_characters[fremder_id]
	var f_exiting_or_gone := bool(f_mid.get("exiting_offscreen", false)) or (not bool(f_mid.get("visible", true)) and (f_mid["pos"] as Vector2).x > 1024.0)
	_assert(f_exiting_or_gone, "Fremder läuft ab Zielpunkt realistisch über den rechten Rand hinaus (exit_right)")
	for _i in range(20):
		sess2.advance(0.1)
	_assert(not bool(sess2.story_characters[fremder_id].get("visible", true)) and (sess2.story_characters[fremder_id]["pos"] as Vector2).x > 1080.0,
		"Fremder wird erst ausgeblendet, nachdem er vollständig aus dem Bildschirmrand gelaufen ist (X=%.1f)" % (sess2.story_characters[fremder_id]["pos"] as Vector2).x)
	sess2.stop_session()

	# Direkt-Test „Nur gewählten Abschnitt testen“ direkt auf 2.4 -> muss Schneeflocken aus 2.3 automatisch mitladen!
	var sess24 := AdventureSession.new()
	sess24.start_test_session(bundle, {"skip_prolog": true}, lm, tmp_root)
	sess24.start_story_sequence(prolog, "single_section", 1, 3, true, false)
	_assert(sess24.story_object_npcs.size() == 1 and str(sess24.story_object_npcs[0]["name"]) == "Schneeflocken",
		"Auch bei direktem Einzel-Abschnitt-Test ab 2.4 werden die durchlaufenden Schneeflocken aus 2.3 automatisch geladen")
	sess24.stop_session()

	# ------------------------------------------------------------------
	# 5. Sprechende ObjektNPCs: Fliegender Zauberstab (im Flug!) & Sandwirbelwind (schwebend am Wegpunkt!)
	# ------------------------------------------------------------------
	print("[5] Sprechende ObjektNPCs (Zauberstab während des Flugs + Sandwirbelwind schwebend am Wegpunkt)")
	var cut := StorySequenceDocument.create_named_cutscene(bundle, "Magie-Sequenz")
	var cms: Dictionary = StorySequenceDocument.add_main_step(cut, "Magie-Szene", "") if StorySequenceDocument.ensure_v205_structure(cut).is_empty() else StorySequenceDocument.ensure_v205_structure(cut)[0]
	var csub: Dictionary = cms["substeps"][0]
	csub["text"] = ""

	# 5a: Fliegender Zauberstab (pause_movement = false -> spricht WÄHREND er fliegt!)
	var wand := ObjectNpcDocument.create_object_npc("Zauberstab", Vector2(140.0, 240.0))
	wand["behavior"] = "move_to_target"
	wand["target_pos"] = [820.0, 240.0]
	wand["move_speed"] = 200.0
	wand["after_reach"] = "stay"
	wand["text_color"] = "#FDE047"
	wand["point_dialogs"] = {
		"start": [ObjectNpcDocument.create_point_dialog_line("Folge meinem Licht, Herbert!", "front", 2.0, "audio/voice/wand_1.wav", false)],
	}
	StorySequenceDocument.add_object_npc_to_substep(csub, wand)

	# 5b: Sandwirbelwind (pause_movement = true am Wegpunkt P1 -> schwebt & animiert weiter während Dialog!)
	var sand := ObjectNpcDocument.create_object_npc("Sandwirbelwind", Vector2(200.0, 320.0))
	sand["frames"] = ["a.png", "b.png"]
	sand["frame_interval_sec"] = 0.1
	sand["behavior"] = "move_to_target"
	sand["target_pos"] = [780.0, 320.0]
	sand["path_profile"] = "custom"
	sand["waypoints"] = [[480.0, 280.0]] # P1 = wp_0
	sand["move_speed"] = 280.0
	sand["after_reach"] = "exit_left"
	sand["point_dialogs"] = {
		"wp_0": [ObjectNpcDocument.create_point_dialog_line("Halt ein, Wanderer!", "front", 1.5, "", true)],
	}
	StorySequenceDocument.add_object_npc_to_substep(csub, sand)

	var sess3 := AdventureSession.new()
	var cut_voices: Array[String] = []
	sess3.story_voice_requested.connect(func(vp: String, _vol: int) -> void: cut_voices.append(vp))
	sess3.start_test_session(bundle, {"skip_prolog": true}, lm, tmp_root)
	sess3.start_story_sequence(cut, "cutscene")

	_assert(cut_voices.has("audio/voice/wand_1.wav"), "Zauberstab löst seine Start-Sprachdatei beim Losfliegen aus")
	# 0.5s ticken: Zauberstab muss GLEICHZEITIG fliegen (X > 220) UND sprechen!
	for _i in range(5):
		sess3.advance(0.1)
	var wand_rt: Dictionary = sess3.story_object_npcs[0]
	_assert((wand_rt["pos"] as Vector2).x > 220.0 and not (wand_rt.get("active_dialog_line", {}) as Dictionary).is_empty(),
		"Zauberstab spricht WÄHREND des Fliegens (X=%.1f, Text='%s')" % [(wand_rt["pos"] as Vector2).x, str(wand_rt["active_dialog_line"].get("text", ""))])
	var pt_dlgs_wand := sess3.get_active_story_point_dialogs()
	_assert(pt_dlgs_wand.size() >= 1 and str(pt_dlgs_wand[0].get("kind", "")) == "onpc", "ObjektNPC-Sprechblase wird an die Bühne geliefert")

	# Weitere 0.7s ticken -> Sandwirbelwind erreicht P1 (480, 280) und schwebt dort im Dialog (während Frames weiterwechseln!)
	for _i in range(7):
		sess3.advance(0.1)
	var sand_rt: Dictionary = sess3.story_object_npcs[1]
	var sand_p_at_p1: Vector2 = sand_rt["pos"]
	var frame_before := int(sand_rt.get("frame_index", 0))
	_assert(sand_p_at_p1.distance_to(Vector2(480.0, 280.0)) < 3.0 and bool(sand_rt.get("paused_for_dialog", false)),
		"Sandwirbelwind stoppt & schwebt exakt an Wegpunkt P1 (480, 280) für seinen Dialog")
	sess3.advance(0.15)
	_assert((sand_rt["pos"] as Vector2).distance_to(sand_p_at_p1) < 0.5, "Sandwirbelwind bleibt während seines Dialogs schwebend an P1")
	_assert(int(sand_rt.get("frame_index", 0)) != frame_before, "Sandwirbelwind-Animation (Wirbeln) läuft während des Schwebens weiter")

	# Dialog zu Ende ticken (1.6s) -> Sandwirbelwind fliegt weiter zum Ziel & danach aus dem linken Rand heraus!
	for _i in range(16):
		sess3.advance(0.1)
	_assert(not bool(sand_rt.get("paused_for_dialog", false)) and (sand_rt["pos"] as Vector2).x > 490.0,
		"Nach Dialogende fliegt der Sandwirbelwind weiter zum Ziel (X=%.1f)" % (sand_rt["pos"] as Vector2).x)
	sess3.stop_session()

	# ------------------------------------------------------------------
	# 6. Epilog + Speichern & Neuladen (verlustfreier JSON-Roundtrip!)
	# ------------------------------------------------------------------
	print("[6] Epilog-Unterstützung & verlustfreier JSON-Roundtrip (Prolog, Epilog & Zwischensequenzen)")
	var epilog := StorySequenceDocument.get_chapter_epilog(bundle, chap_id)
	var ems: Dictionary = StorySequenceDocument.add_main_step(epilog, "Epilog-Szene", "") if StorySequenceDocument.ensure_v205_structure(epilog).is_empty() else StorySequenceDocument.ensure_v205_structure(epilog)[0]
	var esub: Dictionary = ems["substeps"][0]
	StorySequenceDocument.set_scene_character(ems, herbert_id, "Herbert", Vector2(512.0, 580.0), "front")
	StorySequenceDocument.set_actor_motion(esub, herbert_id, {
		"action": "walk_to",
		"target_pos": [950.0, 580.0],
		"walk_speed": 200.0,
		"after_reach": "exit_right",
		"point_dialogs": {
			"start": [ObjectNpcDocument.create_point_dialog_line("Endlich geschafft!", "front", 2.0, "", true)],
		},
	})
	var sv_res: Dictionary = pm.save_current_project()
	_assert(bool(sv_res.get("ok", false)), "Projekt mit allen v2.1.0-Daten erfolgreich gespeichert")
	var pdir := str(pm.get_project_dir())
	var open_res: Dictionary = pm.open_project(pdir)
	_assert(bool(open_res.get("ok", false)), "Projekt nach dem Speichern sauber neu geladen")

	var reloaded_bundle: Dictionary = pm.current_bundle
	var r_prolog := StorySequenceDocument.get_chapter_prolog(reloaded_bundle, chap_id)
	var r_m1: Dictionary = StorySequenceDocument.ensure_v205_structure(r_prolog)[0]
	var r_s11: Dictionary = r_m1["substeps"][0]
	var r_m_herbert := StorySequenceDocument.get_actor_motion(r_s11, herbert_id)
	_assert((r_m_herbert["point_dialogs"].get("start", []) as Array).size() == 2 and (r_m_herbert["point_dialogs"].get("wp_2", []) as Array).size() == 2,
		"Prolog Wegpunkt-Dialoge (Start + P3) überleben Speichern & Neuladen verlustfrei")
	var r_m2: Dictionary = StorySequenceDocument.ensure_v205_structure(r_prolog)[1]
	var r_snow: Dictionary = r_m2["substeps"][2]["object_npcs"][0]
	_assert(bool(r_snow.get("persist_across_substeps", false)), "persist_across_substeps überlebt Speichern & Neuladen")
	var r_epilog := StorySequenceDocument.get_chapter_epilog(reloaded_bundle, chap_id)
	var r_em := StorySequenceDocument.get_actor_motion(StorySequenceDocument.ensure_v205_structure(r_epilog)[0]["substeps"][0], herbert_id)
	_assert(str(r_em.get("after_reach", "")) == "exit_right" and (r_em["point_dialogs"].get("start", []) as Array).size() == 1,
		"Epilog exit_right + Start-Dialog überleben Speichern & Neuladen")
	var r_cut := StorySequenceDocument.find_named_cutscene(reloaded_bundle, str(cut["id"]))
	var r_wand: Dictionary = StorySequenceDocument.ensure_v205_structure(r_cut)[0]["substeps"][0]["object_npcs"][0]
	_assert(not (r_wand.get("point_dialogs", {}) as Dictionary).is_empty(), "Zwischensequenz ObjektNPC-Flugdialog überlebt Speichern & Neuladen")

	story_panel.queue_free()

	print("\n=== v2.1.0 ERGEBNIS: %d bestanden, %d fehlgeschlagen ===" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)
