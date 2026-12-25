class_name TestStage3CharactersAndNavigation
extends RefCounted

## Automatisierte Tests für Ausbaustufe 3 (Figuren, Animationen, A*-Wegfindung,
## flüssige Richtungsbewegung und Vordergrundüberdeckung).


static func run(assert_cb: Callable, tmp_base: String) -> void:
	_test_characters_and_animations(assert_cb, tmp_base)
	_test_astar_navigation_and_obstacles(assert_cb)
	_test_smooth_movement_and_directions(assert_cb)
	_test_foreground_depth_occlusion(assert_cb)


static func _test_characters_and_animations(assert_cb: Callable, tmp_base: String) -> void:
	print("\n[12] Figuren- & Animationseditor (Spielfigur, getrennte NPCs, 4 Richtungen)")
	var proj_dir := tmp_base.path_join("stage3_char_proj")
	var res := ProjectRepository.create_new_project(proj_dir, "Figuren-Test")
	assert_cb.call(res["ok"], "Projekt für Figurentest angelegt")
	var bundle: Dictionary = res["bundle"]

	var lukas := CharacterDocument.create_character_in_bundle(bundle, "Lukas", true, "#FFE066", "voice_female_neutral")
	var troll1 := CharacterDocument.create_character_in_bundle(bundle, "Trollwächter 1", false, "#86EFAC", "voice_ultra_deep_troll")
	var troll2 := CharacterDocument.create_character_in_bundle(bundle, "Troll 2", false, "#FCA5A5", "voice_ultra_deep_troll")

	assert_cb.call(troll1["id"] != troll2["id"], "Trollwächter 1 und Troll 2 haben strikt getrennte eindeutige IDs")
	assert_cb.call(lukas["text_color"] != troll1["text_color"], "Lukas und NPC besitzen unterschiedliche Textfarben")

	# Einzelbilder für Gehen nach links & rechts + Sonderaktion hinzufügen
	CharacterDocument.add_frame_to_animation(lukas, "walk_right", "assets/characters/j_r1.png")
	CharacterDocument.add_frame_to_animation(lukas, "walk_right", "assets/characters/j_r2.png")
	CharacterDocument.add_frame_to_animation(lukas, "walk_right", "assets/characters/j_r3.png")
	CharacterDocument.set_animation_duration_ms(lukas, "walk_right", 100)
	assert_cb.call(CharacterDocument.get_frame_path_at_time(lukas, "walk_right", 0.0) == "assets/characters/j_r1.png", "Frame 0 bei t=0.0s korrekt gewählt")
	assert_cb.call(CharacterDocument.get_frame_path_at_time(lukas, "walk_right", 0.15) == "assets/characters/j_r2.png", "Frame 1 bei t=0.15s korrekt gewählt")
	assert_cb.call(CharacterDocument.get_frame_path_at_time(lukas, "walk_right", 0.35) == "assets/characters/j_r1.png", "Loop springt nach letztem Frame sauber zurück")

	# Frame-Reihenfolge verschieben & eigene Aktion anlegen
	assert_cb.call(CharacterDocument.move_frame_in_animation(lukas, "walk_right", 0, 1), "Einzelbild-Reihenfolge verschieben funktioniert")
	var custom_id := CharacterDocument.add_custom_animation(lukas, "Kristall einsetzen", 6.0, false)
	CharacterDocument.add_frame_to_animation(lukas, custom_id, "assets/characters/j_use1.png")
	assert_cb.call(lukas["animations"].has(custom_id), "Eigene Aktions-Animation angelegt")

	# Speichern & Neuladen (Round-Trip)
	assert_cb.call(ProjectRepository.save_project(bundle)["ok"], "Figuren & Animationen gespeichert")
	var reloaded := ProjectRepository.load_project(proj_dir)
	assert_cb.call(reloaded["ok"], "Projekt mit Figuren neu geladen")
	var r_lukas := CharacterDocument.find_character(reloaded["bundle"], lukas["id"])
	assert_cb.call(
		not r_lukas.is_empty()
		and r_lukas["animations"]["walk_right"]["frames"].size() == 3
		and r_lukas["animations"].has(custom_id),
		"Alle Figuren-Animationen & Einzelbilder nach Neuladen erhalten"
	)


static func _test_astar_navigation_and_obstacles(assert_cb: Callable) -> void:
	print("\n[13] A*-Wegfindung, Laufbereiche & Hindernisse (logische 1024×768-Koordinaten)")
	var room := ProjectSchema.create_default_room("room_nav_test", "chap_01", "Höhlenkammer", Vector2i(1024, 768))
	assert_cb.call(RoomDocument.get_logical_size(room) == Vector2(1024, 768), "Logische Raumgröße 1024×768 korrekt gespeichert")

	# Begehbarer Bodenbereich
	var walk_poly := PackedVector2Array([
		Vector2(80, 380),
		Vector2(940, 380),
		Vector2(940, 720),
		Vector2(80, 720),
	])
	RoomDocument.add_walkable_polygon(room, walk_poly, "Zeltboden")

	# Großer Tisch als Hindernis in der Mitte
	var table_obs := PackedVector2Array([
		Vector2(420, 440),
		Vector2(600, 440),
		Vector2(600, 620),
		Vector2(420, 620),
	])
	RoomDocument.add_obstacle_polygon(room, table_obs, "Tisch")

	var nav := RoomNavigation.new()
	nav.build_from_room(room, 16)

	assert_cb.call(nav.is_point_walkable(Vector2(200, 520)), "Startpunkt im Laufbereich ist begehbar")
	assert_cb.call(not nav.is_point_walkable(Vector2(500, 520)), "Punkt mitten im Tisch-Hindernis ist gesperrt")
	assert_cb.call(not nav.is_point_walkable(Vector2(50, 100)), "Punkt außerhalb des Laufbereichs ist gesperrt")

	var path := nav.find_path(Vector2(200, 520), Vector2(820, 520), true)
	assert_cb.call(path.size() >= 3, "A* findet Umweg um das Hindernis (%d Wegpunkte)" % path.size())
	assert_cb.call(path[path.size() - 1].distance_to(Vector2(820, 520)) < 20.0, "Pfad erreicht das Ziel hinter dem Tisch")

	# Prüfen, dass kein Segment des Pfades quer durch den Tisch läuft
	var hit_obstacle := false
	for i in range(path.size() - 1):
		for step in range(11):
			var sample := path[i].lerp(path[i + 1], float(step) / 10.0)
			if Geometry2D.is_point_in_polygon(sample, table_obs):
				hit_obstacle = true
				break
	assert_cb.call(not hit_obstacle, "Kein einziger Punkt des berechneten A*-Wegs schneidet das Hindernis")

	# Klick außerhalb des Laufbereichs schnappt sauber zum nächsten begehbaren Punkt
	var clamped_path := nav.find_path(Vector2(200, 520), Vector2(20, 50), true)
	assert_cb.call(not clamped_path.is_empty() and nav.is_point_walkable(clamped_path[clamped_path.size() - 1]), "Klick außerhalb des Bodens führt sauber an den nächsten begehbaren Randpunkt")


static func _test_smooth_movement_and_directions(assert_cb: Callable) -> void:
	print("\n[14] Flüssige Bewegung & automatischer Richtungswechsel (vorne/hinten/links/rechts)")
	var mover := CharacterMover.new()
	mover.walk_speed = 200.0
	mover.set_start_position(Vector2(100, 500), "front")

	var waypoints := PackedVector2Array([
		Vector2(100, 500),
		Vector2(200, 500), # rechts (100px = 0.5s)
		Vector2(200, 400), # hinten/hoch (100px = 0.5s)
		Vector2(100, 400), # links (100px = 0.5s)
		Vector2(100, 500), # vorne/runter (100px = 0.5s)
	])
	assert_cb.call(mover.start_path(waypoints), "Bewegung entlang mehrerer Wegpunkte gestartet")

	mover.advance(0.25)
	assert_cb.call(mover.facing == "right" and mover.current_animation == "walk_right", "Nach rechts laufen nutzt 'walk_right'")
	mover.advance(0.5)
	assert_cb.call(mover.facing == "back" and mover.current_animation == "walk_back", "Nach oben laufen nutzt 'walk_back'")
	mover.advance(0.5)
	assert_cb.call(mover.facing == "left" and mover.current_animation == "walk_left", "Nach links laufen nutzt 'walk_left'")
	mover.advance(0.5)
	assert_cb.call(mover.facing == "front" and mover.current_animation == "walk_front", "Nach unten laufen nutzt 'walk_front'")

	var arrived := mover.advance(0.5)
	assert_cb.call(arrived and not mover.is_moving and mover.current_animation == "idle_front", "Am Ziel wechselt die Figur sauber auf 'idle_front'")


static func _test_foreground_depth_occlusion(assert_cb: Callable) -> void:
	print("\n[15] Tiefen-/Z-Sortierung & Vordergrundüberdeckung (hinter Tisch vorbeigehen)")
	var room := ProjectSchema.create_default_room("room_depth", "chap_01", "Tiefentest", Vector2i(1024, 768))
	var table := RoomDocument.add_object(room, "Wüstentisch", "assets/objects/tisch.png", Vector2(400, 420), "furniture", 10, 1.0)
	RoomDocument.set_object_baseline_y(room, table["id"], 520.0)

	# Fall A: Figur läuft HINTER dem Tisch (Fußpunkt Y=460 < Tiefenlinie 520)
	var behind_list := RoomDocument.build_depth_sorted_draw_list(room, [
		{"character_id": "char_lukas", "foot_pos": Vector2(460, 460), "foot_y": 460.0}
	])
	assert_cb.call(
		behind_list.size() == 2 and behind_list[0]["kind"] == "character" and behind_list[1]["id"] == table["id"],
		"Figur bei Y=460 (hinter Tiefenlinie 520) wird HINTER dem Tisch gezeichnet (verdeckt)"
	)

	# Fall B: Figur läuft VOR dem Tisch (Fußpunkt Y=580 > Tiefenlinie 520)
	var front_list := RoomDocument.build_depth_sorted_draw_list(room, [
		{"character_id": "char_lukas", "foot_pos": Vector2(460, 580), "foot_y": 580.0}
	])
	assert_cb.call(
		front_list.size() == 2 and front_list[0]["id"] == table["id"] and front_list[1]["kind"] == "character",
		"Figur bei Y=580 (vor Tiefenlinie 520) wird VOR dem Tisch gezeichnet"
	)
