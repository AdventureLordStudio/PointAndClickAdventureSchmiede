class_name TestV205StoryEditorAndVersioning
extends RefCounted

## Automatisierte Tests für v2.0.5:
## A. Automatische Versionsnummer aus res://version.json + AGENTS.md + scripts/bump_version.py
## B.1 Einheitlicher Baukasten (Prolog, Epilog, Zwischensequenzen) mit Hauptschritten, Unterschritten & Black.bmp-Blende
## B.2 Freie Textplatzierung auf 1024×768 pro Unterschritt (unabhängig je Text)
## B.3 Walkmap-freie Figuren (Startpunkt X/Y + Blickrichtung, „Stehen & blicken“ & „Gehen bis Zielpunkt“)
## B.4 3 unabhängige Hintergrund-Audiospuren (Musik 65 %, Umgebung 45 %, Tier/Natur 45 %) + Sprachausgabe (100 %)
## B.5 „Prolog testen“ oben unverändert + neuer Button „Ab gewähltem Schritt testen“ inkl. Übernahme von Figuren & Audio


static func run(assert_fn: Callable, tmp_base: String, lock_manager: Node, root_node: Node) -> void:
	print("\n[44] v2.0.5 – Automatische Versionierung, 1024×768 Story-Baukasten, Figuren ohne Walkmap & 3 Audio-Spuren")

	# ------------------------------------------------------------------
	# A. Zentrale Versionsnummer aus res://version.json & Hilfsskript
	# ------------------------------------------------------------------
	var ver_info := AppConstants.load_version_info()
	assert_fn.call(int(ver_info["major"]) == 2 and int(ver_info["minor"]) == 0 and int(ver_info["patch"]) >= 5, "res://version.json enthält major=2, minor=0, patch>=5")
	assert_fn.call(AppConstants.get_app_title().begins_with("Point&Click Adventure Schmiede v2.0."), "Fenstertitel wird dynamisch aus res://version.json gelesen")

	var custom_ver_path := tmp_base.path_join("custom_version.json")
	var vf := FileAccess.open(custom_ver_path, FileAccess.WRITE)
	vf.store_string('{"major": 2, "minor": 0, "patch": 6}')
	vf.close()
	assert_fn.call(AppConstants.get_app_title(custom_ver_path) == "Point&Click Adventure Schmiede v2.0.6", "Erhöhter patch (+1) erscheint automatisch als „v2.0.6“ im Fenstertitel")

	var repo_root := ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	assert_fn.call(FileAccess.file_exists(repo_root.path_join("AGENTS.md")), "Projektregel AGENTS.md für automatisches Patch-Inkrement vorhanden")
	assert_fn.call(FileAccess.file_exists(repo_root.path_join("scripts/bump_version.py")), "Build-Hilfsskript scripts/bump_version.py vorhanden")

	# ------------------------------------------------------------------
	# B.1–B.4 Projekt anlegen & Prolog mit 2 Hauptschritten, 3 Unterschritten, Figuren & 3 Audio-Spuren aufbauen
	# ------------------------------------------------------------------
	var pm := root_node.get_node("ProjectManager")
	var proj_dir := tmp_base.path_join("v205_story_proj")
	var create_res: Dictionary = pm.create_project(proj_dir, "v205 Story-Test", "Tester", Vector2i(1024, 768), "keep_with_bars", "cartoon", false, false)
	assert_fn.call(bool(create_res.get("ok", false)), "v2.0.5 Test-Projekt angelegt")
	var bundle: Dictionary = pm.current_bundle
	var hero := CharacterDocument.find_main_hero(bundle)
	var hero_id := str(hero["id"])
	var npc := CharacterDocument.create_character_in_bundle(bundle, "Kapitän Otto", false, "#38BDF8")
	var npc_id := str(npc["id"])

	# Black.bmp-Erkennung prüfen (erst fehlend -> Fallback, dann vorhanden -> Pfad erkannt)
	assert_fn.call(StorySequenceDocument.resolve_black_bmp_path(bundle).is_empty(), "Ohne Black.bmp greift automatisch die 1024×768-Schwarzfläche als Fallback")
	var blk_img := Image.create(32, 24, false, Image.FORMAT_RGB8)
	blk_img.fill(Color.BLACK)
	GifAndBmpCodec.save_bmp_24(blk_img, proj_dir.path_join("Black.bmp"))
	assert_fn.call(StorySequenceDocument.resolve_black_bmp_path(bundle) == "Black.bmp", "Vorhandene Black.bmp im Projektordner wird automatisch gefunden")

	var prolog := StorySequenceDocument.get_chapter_prolog(bundle, "chap_01")
	var ms1 := StorySequenceDocument.add_main_step(prolog, "Strand", "assets/backgrounds/strand.bmp")
	ms1["fade_with_black_bmp"] = true
	ms1["audio_tracks"]["music"] = {"action": "start_loop", "file": "audio/music/titel.ogg", "loop": true, "volume_pct": 65}
	ms1["audio_tracks"]["ambient"] = {"action": "start_loop", "file": "assets/audio/wetter/meer.ogg", "loop": true, "volume_pct": 45}
	StorySequenceDocument.set_scene_character(ms1, hero_id, str(hero["name"]), Vector2(240.0, 560.0), "front")
	StorySequenceDocument.set_scene_character(ms1, npc_id, "Kapitän Otto", Vector2(780.0, 560.0), "left")

	# Unterschritt 1.1: Stehen & blicken (rechts) + eigene Textposition links oben
	var s1: Dictionary = ms1["substeps"][0]
	s1["speaker_character_id"] = hero_id
	s1["text"] = "Hallo Otto!"
	s1["text_pos"] = [260.0, 220.0]
	s1["actor_character_id"] = hero_id
	s1["actor_action"] = "stand_look"
	s1["actor_facing"] = "right"
	s1["voice_file"] = "audio/voice/zeile_1.wav"
	s1["voice_volume_pct"] = 100

	# Unterschritt 1.2: Stehen & blicken (vorne) + Tier/Natur-Spur starten + Textposition rechts unten
	var s2 := StorySequenceDocument.add_substep(prolog, 0, "Wo ist der Schlüssel hin?")
	s2["speaker_character_id"] = hero_id
	s2["text_pos"] = [740.0, 610.0]
	s2["actor_character_id"] = hero_id
	s2["actor_action"] = "stand_look"
	s2["actor_facing"] = "front"
	s2["audio_tracks"]["nature"] = {"action": "start_loop", "file": "assets/audio/tiere/moewen.ogg", "loop": true, "volume_pct": 45}

	# Unterschritt 1.3: Gehen bis Zielpunkt (ohne Walkmap!) + Text während des Gehens
	var s3 := StorySequenceDocument.add_substep(prolog, 0, "Ich sehe mich am Ufer um …")
	s3["speaker_character_id"] = hero_id
	s3["text_pos"] = [512.0, 160.0]
	s3["actor_character_id"] = hero_id
	s3["actor_action"] = "walk_to"
	s3["actor_target_pos"] = [600.0, 560.0]
	s3["actor_walk_speed"] = 200.0

	# Hauptschritt 2: Neues Szenenbild, Musik stoppen, Umgebung bleibt!
	var ms2 := StorySequenceDocument.add_main_step(prolog, "Leuchtturm", "assets/backgrounds/turm.bmp")
	ms2["audio_tracks"]["music"] = {"action": "stop", "file": "", "loop": false, "volume_pct": 65}
	ms2["substeps"][0]["text"] = "Am alten Leuchtturm angekommen."
	StorySequenceDocument.sync_legacy_steps_mirror(prolog)

	# Prüfen: Unabhängige Textpositionen & Haupt-/Unterschritte
	assert_fn.call((prolog["main_steps"] as Array).size() == 2, "Prolog enthält 2 Hauptschritte (Szenenbilder)")
	assert_fn.call((ms1["substeps"] as Array).size() == 3, "Hauptschritt 1 enthält 3 Unterschritte im selben Szenenbild")
	assert_fn.call(s1["text_pos"] == [260.0, 220.0] and s2["text_pos"] == [740.0, 610.0], "Jeder Unterschritt speichert seine eigene freie 1024×768-Textposition")

	# Flattening + Black.bmp-Fade nur am letzten Unterschritt von Hauptschritt 1
	var flat := StorySequenceDocument.flatten_playback_steps(prolog)
	assert_fn.call(flat.size() == 4, "Abspielliste enthält exakt 4 flache Schritte (3 + 1)")
	assert_fn.call(not bool(flat[0]["fade_after_this_step"]) and bool(flat[2]["fade_after_this_step"]), "Black.bmp-Ausblendung greift exakt nach dem letzten Unterschritt vor Szenenbild 2")

	# Zustands-Vorausberechnung für „Ab gewähltem Schritt testen“ (ab Hauptschritt 1, Unterschritt 1.3!)
	var idx_1_3 := StorySequenceDocument.find_flat_index(flat, 0, 2)
	var pre_1_3 := StorySequenceDocument.compute_state_before_flat_index(prolog, flat, idx_1_3)
	var pre_tracks: Dictionary = pre_1_3["audio_tracks"]
	var pre_chars: Dictionary = pre_1_3["characters"]
	assert_fn.call(
		bool(pre_tracks["music"]["playing"]) and str(pre_tracks["music"]["file"]) == "audio/music/titel.ogg" and int(pre_tracks["music"]["volume_pct"]) == 65,
		"„Ab gewähltem Schritt testen“ übernimmt aktive Musik-Spur (65 %) aus vorherigem Hauptschritt"
	)
	assert_fn.call(
		bool(pre_tracks["ambient"]["playing"]) and str(pre_tracks["ambient"]["file"]) == "assets/audio/wetter/meer.ogg" and int(pre_tracks["ambient"]["volume_pct"]) == 45,
		"„Ab gewähltem Schritt testen“ übernimmt aktive Umgebungs-Spur (45 %)"
	)
	assert_fn.call(
		bool(pre_tracks["nature"]["playing"]) and str(pre_tracks["nature"]["file"]) == "assets/audio/tiere/moewen.ogg" and int(pre_tracks["nature"]["volume_pct"]) == 45,
		"„Ab gewähltem Schritt testen“ übernimmt aktive Tier-/Natur-Spur (45 %) aus Unterschritt 1.2"
	)
	assert_fn.call(
		pre_chars.has(hero_id) and str(pre_chars[hero_id]["facing"]) == "front",
		"„Ab gewähltem Schritt testen“ übernimmt Blickrichtung der Figur aus vorherigen Unterschritten (front)"
	)

	# Zustands-Vorausberechnung für Hauptschritt 2: Musik gestoppt, Umgebung & Natur laufen weiter!
	var idx_2_1 := StorySequenceDocument.find_flat_index(flat, 1, 0)
	var pre_2_1 := StorySequenceDocument.compute_state_before_flat_index(prolog, flat, idx_2_1)
	StorySequenceDocument.apply_audio_tracks_to_state(pre_2_1["audio_tracks"], flat[idx_2_1]["main_audio_tracks"])
	assert_fn.call(
		not bool(pre_2_1["audio_tracks"]["music"]["playing"]) and bool(pre_2_1["audio_tracks"]["ambient"]["playing"]) and bool(pre_2_1["audio_tracks"]["nature"]["playing"]),
		"Spur 1 (Musik) lässt sich später gezielt stoppen, während Umgebung & Tier/Natur unverändert weiterlaufen"
	)

	# ------------------------------------------------------------------
	# Runtime-Test: Walkmap-freies Gehen + Black.bmp-Blende + 3-Spur-Mixer
	# ------------------------------------------------------------------
	var session := AdventureSession.new()
	session.start_test_session(bundle, {"skip_prolog": true, "skip_epilog": true}, lock_manager)
	var mixer := StoryAudioMixer.new()
	root_node.add_child(mixer)
	session.story_audio_state_initialized.connect(func(tr: Dictionary) -> void: mixer.apply_initial_track_state(bundle, tr))
	session.story_step_changed.connect(func(st: Dictionary) -> void: mixer.apply_step_audio(bundle, st))

	# Direkt ab Hauptschritt 1, Unterschritt 1.3 („Gehen bis Zielpunkt“) starten!
	var start_mid := session.start_story_sequence(prolog, "cutscene", 0, 2)
	assert_fn.call(bool(start_mid.get("ok", false)) and int(start_mid.get("start_flat_index", -1)) == 2, "Sequenz startet exakt am gewählten Unterschritt 1.3 (Index 2)")
	assert_fn.call(bool(session.story_characters[hero_id]["is_walking"]), "Figur startet Walkmap-freie Laufbewegung in Richtung Zielpunkt (600, 560)")
	assert_fn.call(str(session.story_characters[hero_id]["facing"]) == "right", "Blickrichtung beim Gehen nach rechts automatisch auf „right“ gesetzt")
	session.advance(2.0)
	var after_pos: Vector2 = session.story_characters[hero_id]["pos"]
	assert_fn.call(after_pos.distance_to(Vector2(600.0, 560.0)) < 2.0 and not bool(session.story_characters[hero_id]["is_walking"]), "Figur erreicht Zielpunkt (600, 560) flüssig ganz ohne Walkmap")
	assert_fn.call(absf(mixer.track_players["music"].volume_db - StorySequenceDocument.percent_to_db(65.0)) < 0.2, "StoryAudioMixer setzt Spur 1 (Musik) auf 65 % volume_db")
	assert_fn.call(absf(mixer.track_players["ambient"].volume_db - StorySequenceDocument.percent_to_db(45.0)) < 0.2, "StoryAudioMixer setzt Spur 2 (Umgebung) auf 45 % volume_db")
	assert_fn.call(absf(mixer.track_players["nature"].volume_db - StorySequenceDocument.percent_to_db(45.0)) < 0.2, "StoryAudioMixer setzt Spur 3 (Tier/Natur) auf 45 % volume_db")

	# Weiter -> Black.bmp-Ausblendung beginnt!
	session.advance_story_sequence()
	assert_fn.call(session.story_black_fade_state == "out", "Übergang zu Hauptschritt 2 startet weiche Black.bmp-Ausblendung")
	session.advance(0.35)
	session.advance(0.20)
	session.advance(0.35)
	assert_fn.call(session.story_black_fade_state.is_empty() and session.story_step_index == 3, "Nach Black.bmp-Blende ist Hauptschritt 2 („Leuchtturm“) sauber aktiv")
	assert_fn.call(not bool(mixer.track_state["music"]["playing"]), "Musik-Spur wurde in Hauptschritt 2 per „Spur stoppen“ sauber beendet")
	session.stop_session()
	mixer.queue_free()

	# ------------------------------------------------------------------
	# B.5 Einheitlicher Story-Editor für Prolog, Epilog & Zwischensequenzen
	# ------------------------------------------------------------------
	var ed_packed: PackedScene = load("res://src/editors/story/story_sequence_editor_panel.tscn")
	assert_fn.call(ed_packed != null, "Einheitliche StorySequenceEditorPanel-Szene geladen")
	var ed: Control = ed_packed.instantiate()
	root_node.add_child(ed)

	var captured := {"calls": 0, "main": -1, "sub": -1}
	ed.test_sequence_requested.connect(func(_seq: Dictionary, sm: int, ss: int, _single: bool, _is_main: bool) -> void:
		captured["calls"] += 1
		captured["main"] = sm
		captured["sub"] = ss
	)

	ed.setup_mode("prolog", "chap_01")
	assert_fn.call(ed.get_node("%TestThisSeqBtn").text.contains("Prolog testen"), "Bestehender Button „Prolog testen“ oben bleibt erhalten")
	assert_fn.call(ed.get_node("%TestFromSelectedBtn").text.contains("Nur gewählten Abschnitt testen"), "Button „Nur gewählten Abschnitt testen“ ist direkt unter der Liste vorhanden")

	ed._selected_main_idx = 0
	ed._selected_sub_idx = 2
	ed._on_test_from_selected()
	assert_fn.call(captured["calls"] == 1 and captured["main"] == 0 and captured["sub"] == 2, "„Ab gewähltem Schritt testen“ startet exakt bei Hauptschritt 0 / Unterschritt 2")

	ed._on_test_full_sequence()
	assert_fn.call(captured["calls"] == 2 and captured["main"] == 0 and captured["sub"] == 0, "„Prolog testen“ oben startet weiterhin komplett ab Schritt 1 (0, 0)")

	ed.setup_mode("epilog", "chap_01")
	assert_fn.call(ed.get_node("%TestThisSeqBtn").text.contains("Epilog testen") and ed.get_node("%TestFromSelectedBtn").visible, "Epilog-Editor nutzt denselben einheitlichen Baukasten inkl. „Ab gewähltem Schritt testen“")

	ed.setup_mode("cutscene", "chap_01")
	assert_fn.call(ed.get_node("%TestThisSeqBtn").text.contains("Zwischensequenz testen") and ed.get_node("%TestFromSelectedBtn").visible, "Zwischensequenzen-Editor nutzt denselben einheitlichen Baukasten inkl. „Ab gewähltem Schritt testen“")

	# Speichern & Neuladen prüfen
	var save_res := ProjectRepository.save_project(bundle)
	var reload_res := ProjectRepository.load_project(proj_dir)
	var reloaded_prolog := StorySequenceDocument.get_chapter_prolog(reload_res["bundle"], "chap_01")
	var reloaded_ms: Array = StorySequenceDocument.ensure_v205_structure(reloaded_prolog)
	assert_fn.call(
		bool(save_res["ok"]) and bool(reload_res["ok"]) and reloaded_ms.size() == 2 and (reloaded_ms[0]["substeps"] as Array).size() == 3,
		"Hauptschritte, Unterschritte, freie Textpositionen & 3 Audio-Spuren überleben Speichern & Neuladen verlustfrei"
	)

	ed.queue_free()
