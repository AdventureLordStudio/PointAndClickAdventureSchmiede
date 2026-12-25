class_name CaveEscapeSampleBuilder
extends RefCounted

## Erzeugt ein komplett eigenständiges, 100 % rechtefreies und sofort spielbares
## 3-Raum-Escape-Beispiel-Adventure: „Flucht aus der finsteren Höhle“ (Update 1.3).
##
## Ablauf des Beispiel-Adventures:
## 1. Spielfigur Lukas sitzt in einer dunklen Höhlenkammer fest – mit nur einem
##    alten, ständig ausfallenden Feuerzeug im Inventar.
## 2. An der Höhlenwand steckt eine trockene Wandfackel, die mit dem Feuerzeug allein
##    nicht brennt und erst genommen werden darf, wenn sie brennt.
## 3. In der verborgenen Seitenkammer findet Lukas unter Steingeröll spezielles
##    brennbares Höhlenöl (Verbrauchsgut) + einen Hinweis-Zettel.
## 4. Lukas tränkt die Wandfackel mit dem Höhlenöl, entzündet sie mit dem Feuerzeug
##    (die Höhlenkammer erleuchtet warm!) und nimmt die brennende Fackel (Lichtstärke 3).
## 5. Mit der brennenden Fackel betritt Lukas den stockdunklen Nordtunnel, entdeckt
##    den verborgenen Felshebel, öffnet das schwere Steintor und entkommt ins Tageslicht!


static func populate_bundle(bundle: Dictionary) -> void:
	var project_dir := str(bundle.get("project_dir", "")).strip_edges()
	var cfg: Dictionary = bundle["config"]
	cfg["description"] = "Spielbares Escape-Raum-Beispiel (3 Räume): Finde brennbares Höhlenöl für die Wandfackel, zünde sie an und entkomme aus der finsteren Höhle!"
	cfg["start_chapter_id"] = "chap_01"
	cfg["start_room_id"] = "room_hoehlenkammer"

	# 1. Echte atmosphärische Grafiken (PNG) direkt im Projektordner erzeugen
	if not project_dir.is_empty():
		_generate_sample_artwork(project_dir)

	# 2. Kapitel mit 3 verbundenen Escape-Räumen
	bundle["chapters"] = {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"chapters": [
			{
				"id": "chap_01",
				"title": "Kapitel 1 – Flucht aus der finsteren Höhle",
				"description": "Ein kleines 3-Raum-Escape-Adventure zum direkten Ausprobieren & Lernen.",
				"prolog_cutscene_id": "",
				"epilog_cutscene_id": "",
				"start_room_id": "room_hoehlenkammer",
				"room_ids": ["room_hoehlenkammer", "room_seitenkammer", "room_hoehlenausgang"],
				"next_chapter_id": "",
				"ends_game_after_epilog": true,
				"music_id": "",
			}
		],
	}

	# 3. Spielfigur Lukas mit echten Laufrichtungs-Bildern
	bundle["characters"] = {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"characters": [
			{
				"id": "char_lukas",
				"name": "Lukas",
				"is_playable": true,
				"text_color": "#FFE066",
				"voice_profile_id": "voice_male_neutral",
				"default_facing": "front",
				"move_speed": 260.0,
				"animations": {
					"idle_front": {"fps": 4.0, "frames": ["assets/characters/lukas_front.png"]},
					"idle_back": {"fps": 4.0, "frames": ["assets/characters/lukas_back.png"]},
					"idle_left": {"fps": 4.0, "frames": ["assets/characters/lukas_left_1.png"]},
					"idle_right": {"fps": 4.0, "frames": ["assets/characters/lukas_right_1.png"]},
					"walk_front": {"fps": 6.0, "frames": ["assets/characters/lukas_front.png", "assets/characters/lukas_right_1.png"]},
					"walk_back": {"fps": 6.0, "frames": ["assets/characters/lukas_back.png", "assets/characters/lukas_left_1.png"]},
					"walk_left": {"fps": 8.0, "frames": ["assets/characters/lukas_left_1.png", "assets/characters/lukas_left_2.png"]},
					"walk_right": {"fps": 8.0, "frames": ["assets/characters/lukas_right_1.png", "assets/characters/lukas_right_2.png"]},
				},
			}
		],
	}

	# 4. Gegenstände (Feuerzeug im Start-Inventar, Höhlenöl versteckt in Seitenkammer, Brennende Fackel)
	bundle["items"] = {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"items": [
			{
				"id": "item_feuerzeug",
				"name": "Altes Feuerzeug",
				"description": "Ein wackeliges Benzinfeuerzeug. Es flackert nur kurz und fällt ständig aus – für den dunklen Tunnel reicht es nicht.",
				"icon": "assets/ui/item_feuerzeug.png",
				"scene_image": "assets/ui/item_feuerzeug.png",
				"initial_state": "in_inventory",
				"initial_location": {"type": "inventory", "room_id": "", "position": [0, 0], "npc_id": ""},
				"hidden_by_default": false,
				"reusable": true,
				"consume_on_use": false,
				"consume_rules": [],
				"keep_in_inventory": true,
				"can_combine": false,
				"can_give_to_npc": false,
				"can_be_lost": false,
				"recoverable_after_loss": true,
				"reveal_requirements": {"min_light_level": 0, "required_flag": ""},
				"properties": {
					"emits_light": true,
					"light_strength": 1,
					"has_limited_charge": true,
					"charge": 2,
					"max_charge": 2,
					"is_rechargeable": true,
					"recharge_condition": "kurz_schuetteln",
					"active_by_default": true,
				},
			},
			{
				"id": "item_hoehlenoel",
				"name": "Spezielles Höhlenöl",
				"description": "Zähflüssiges, leicht brennbares Harz-Fett in einer Glasflasche. Damit brennt selbst eine trockene Wandfackel!",
				"icon": "assets/ui/item_hoehlenoel.png",
				"scene_image": "assets/ui/item_hoehlenoel.png",
				"initial_state": "hidden",
				"initial_location": {"type": "room", "room_id": "room_seitenkammer", "position": [700, 565], "npc_id": ""},
				"hidden_by_default": true,
				"reusable": false,
				"consume_on_use": true,
				"consume_rules": [],
				"keep_in_inventory": false,
				"can_combine": false,
				"can_give_to_npc": false,
				"can_be_lost": false,
				"recoverable_after_loss": true,
				"reveal_requirements": {"min_light_level": 0, "required_flag": ""},
				"properties": {
					"emits_light": false,
					"light_strength": 0,
					"has_limited_charge": false,
					"charge": 0,
					"max_charge": 0,
					"is_rechargeable": false,
					"recharge_condition": "",
					"active_by_default": false,
				},
			},
			{
				"id": "item_brennende_fackel",
				"name": "Brennende Fackel",
				"description": "Die mit Höhlenöl getränkte Fackel brennt hell und zuverlässig – stark genug für den stockdunklen Ausgangstunnel!",
				"icon": "assets/ui/item_fackel_brennend.png",
				"scene_image": "assets/ui/item_fackel_brennend.png",
				"initial_state": "hidden",
				"initial_location": {"type": "room", "room_id": "room_hoehlenkammer", "position": [512, 345], "npc_id": ""},
				"hidden_by_default": true,
				"reusable": true,
				"consume_on_use": false,
				"consume_rules": [],
				"keep_in_inventory": true,
				"can_combine": false,
				"can_give_to_npc": false,
				"can_be_lost": false,
				"recoverable_after_loss": true,
				"reveal_requirements": {"min_light_level": 0, "required_flag": ""},
				"properties": {
					"emits_light": true,
					"light_strength": 3,
					"has_limited_charge": false,
					"charge": 0,
					"max_charge": 0,
					"is_rechargeable": false,
					"recharge_condition": "",
					"active_by_default": true,
				},
			},
		],
		"combinations": [],
	}

	# 5. Drei liebevoll eingerichtete Räume
	var room1 := ProjectSchema.create_default_room("room_hoehlenkammer", "chap_01", "Finstere Höhlenkammer")
	room1["background_image"] = "assets/backgrounds/hoehlenkammer_dunkel.png"
	room1["persist_background_state"] = true
	room1["background_variants"] = [
		{"id": "fackel_brennt", "name": "Höhlenkammer (Wandfackel brennt)", "image": "assets/backgrounds/hoehlenkammer_hell.png"},
		{"id": "fackel_genommen", "name": "Höhlenkammer (Fackelhalter leer)", "image": "assets/backgrounds/hoehlenkammer_ohne_fackel.png"},
	]
	room1["spawn_points"] = {"default": [470, 610]}
	room1["walkable_polygons"] = [
		[[120, 480], [900, 480], [950, 710], [80, 710]]
	]
	room1["objects"] = [
		_make_hotspot("obj_wandfackel", "Wandfackel", "Wandfackel an der Höhlenwand", Rect2(482, 240, 62, 165)),
		_make_hotspot("obj_vorratskiste", "Alte Kiste", "Alte Forscherkiste", Rect2(125, 495, 145, 115)),
		_make_hotspot("obj_durchgang_seitenkammer", "Seitenkammer-Durchgang", "Durchgang zur Seitenkammer", Rect2(832, 185, 151, 285)),
		_make_hotspot("obj_durchgang_tunnel", "Stockdunkler Tunnel", "Stockdunkler Nordtunnel", Rect2(242, 185, 151, 285)),
	]

	var room2 := ProjectSchema.create_default_room("room_seitenkammer", "chap_01", "Verborgene Seitenkammer")
	room2["background_image"] = "assets/backgrounds/seitenkammer.png"
	room2["spawn_points"] = {"default": [230, 560]}
	room2["walkable_polygons"] = [
		[[110, 485], [880, 485], [920, 710], [80, 710]]
	]
	room2["objects"] = [
		_make_hotspot("obj_geroell", "Steingeröll", "Lockeres Steingeröll", Rect2(607, 496, 180, 138)),
		_make_hotspot("obj_hinweiszettel", "Alter Zettel", "Verwitterter Zettel an der Wand", Rect2(388, 306, 92, 104)),
		_make_hotspot("obj_zurueck_kammer", "Zurück zur Höhlenkammer", "Zurück in die Höhlenkammer", Rect2(42, 195, 140, 285)),
	]

	var room3 := ProjectSchema.create_default_room("room_hoehlenausgang", "chap_01", "Stockdunkler Tunnel & Ausgang")
	room3["background_image"] = "assets/backgrounds/hoehlenausgang_dunkel.png"
	room3["is_dark"] = true
	room3["required_light_level"] = 3
	room3["persist_background_state"] = true
	room3["background_variants"] = [
		{"id": "tor_offen", "name": "Höhlenausgang geöffnet (Tageslicht)", "image": "assets/backgrounds/hoehlenausgang_offen.png"},
	]
	room3["spawn_points"] = {"default": [250, 585]}
	room3["walkable_polygons"] = [
		[[110, 510], [880, 510], [930, 715], [90, 715]]
	]
	room3["objects"] = [
		_make_hotspot("obj_felshebel", "Felshebel", "Schwerer Felshebel neben dem Tor", Rect2(715, 354, 58, 152)),
		_make_hotspot("obj_ausgangstor", "Höhlen-Ausgangstor", "Massives Steintor zum Ausgang", Rect2(374, 220, 222, 286)),
		_make_hotspot("obj_zurueck_tunnel", "Zurück zur Höhlenkammer", "Zurück in die Höhlenkammer", Rect2(42, 220, 140, 285)),
	]

	bundle["rooms"] = {
		"room_hoehlenkammer": room1,
		"room_seitenkammer": room2,
		"room_hoehlenausgang": room3,
	}

	# 6. Globale Zustände (Flags)
	bundle["variables"] = {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"global_flags": {
			"flag_fackel_getraenkt": false,
			"flag_fackel_brennt": false,
			"flag_fackel_genommen": false,
			"flag_oel_gefunden": false,
			"flag_ausgang_offen": false,
			"flag_entkommen": false,
		},
		"global_counters": {},
	}

	# 7. Deutsche Dialoge für alle Aktionen
	bundle["dialogs"] = {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"dialogs": [
			_make_dialog("dlg_fackel_schauen_trocken", "Wandfackel (trocken)", [
				"Eine alte Fackel steckt in der Wandhalterung. Das Holz ist völlig trocken.",
				"Ohne etwas Brennbares wie Öl oder Fett kriege ich die niemals angezündet!"
			]),
			_make_dialog("dlg_fackel_schauen_getraenkt", "Wandfackel (getränkt)", [
				"Die Wandfackel ist gut mit dem brennbaren Höhlenöl getränkt – jetzt nur noch das Feuerzeug benutzen!"
			]),
			_make_dialog("dlg_fackel_schauen_brennt", "Wandfackel (brennt)", [
				"Die Fackel brennt wunderbar hell! Jetzt kann ich sie von der Wand nehmen."
			]),
			_make_dialog("dlg_fackel_nehmen_zu_frueh", "Fackel noch nicht entzündet", [
				"Solange die Fackel nicht brennt, nützt sie mir im dunklen Tunnel gar nichts.",
				"Ich muss erst etwas Brennbares (Öl oder Fett) finden und sie hier an der Wand anzünden!"
			]),
			_make_dialog("dlg_feuerzeug_faellt_aus", "Feuerzeug fällt aus", [
				"*Klick … klick …* Mist! Das alte Feuerzeug flackert kurz und geht schon wieder aus.",
				"Die staubtrockene Wandfackel fängt so kein Feuer – ich brauche erst spezielles Öl oder Fett!"
			]),
			_make_dialog("dlg_fackel_mit_oel_traenken", "Fackel mit Höhlenöl tränken", [
				"Perfekt! Ich habe die Wandfackel gründlich mit dem brennbaren Höhlenöl eingerieben.",
				"Jetzt sollte sogar ein kurzer Funke von meinem alten Feuerzeug reichen!"
			]),
			_make_dialog("dlg_fackel_entzuendet", "Wandfackel brennt!", [
				"*Klick … WUSCH!* Das Feuerzeug hat gerade noch gezündet – die Wandfackel brennt lichterloh!",
				"Jetzt kann ich die brennende Fackel endlich nehmen und den Ausgang suchen!"
			]),
			_make_dialog("dlg_fackel_genommen", "Brennende Fackel genommen", [
				"Hab sie! Mit dieser hell brennenden Fackel traue ich mich jetzt in den stockdunklen Tunnel nach Norden!"
			]),
			_make_dialog("dlg_kiste_schauen", "Alte Forscherkiste", [
				"Eine alte Kiste von früheren Höhlenforschern. Leider komplett leer – vielleicht finde ich in der rechten Seitenkammer etwas!"
			]),
			_make_dialog("dlg_tunnel_zu_dunkel", "Tunnel zu dunkel", [
				"Stockfinster! Mein wackeliges Feuerzeug geht hier ständig aus.",
				"Ohne eine richtig brennende Fackel finde ich da drinnen niemals den Ausgang!"
			]),
			_make_dialog("dlg_zettel_lesen", "Hinweis-Zettel", [
				"Auf dem vergilbten Zettel steht: „Trockenes Holz brennt nicht vom kleinen Funken – erst mit Höhlenöl tränken, dann an der Wand entzünden!“"
			]),
			_make_dialog("dlg_geroell_schauen_1", "Steingeröll (1. Blick)", [
				"Ein Haufen lockeres Steingeröll. Moment … da schimmert doch eine Glasflasche darunter!"
			]),
			_make_dialog("dlg_geroell_nehmen_oel", "Höhlenöl gefunden", [
				"Aha! Eine Flasche mit zähflüssigem, speziellem Höhlenöl! Genau das brauche ich für die Wandfackel!"
			]),
			_make_dialog("dlg_geroell_leer", "Steingeröll leer", [
				"Nur noch gewöhnliche Steine – das wertvolle Höhlenöl habe ich schon eingesteckt."
			]),
			_make_dialog("dlg_hebel_oeffnet_tor", "Felshebel öffnet Steintor", [
				"Im hellen Schein der Fackel sehe ich den Felshebel! *RUMMMMS!* Das schwere Steintor fährt hoch – Tageslicht!"
			]),
			_make_dialog("dlg_tor_verschlossen", "Steintor verschlossen", [
				"Ein massives Steintor versperrt den Höhlenausgang. Daneben an der rechten Wand ragt ein schwerer Felshebel heraus!"
			]),
			_make_dialog("dlg_flucht_geglueckt", "Flucht geglückt!", [
				"Endlich wieder frische Luft und Sonnenlicht!",
				"Flucht aus der finsteren Höhle geglückt – du kannst dieses Beispiel-Adventure jetzt im Maker nach Belieben erweitern!"
			]),
		],
	}

	# 8. Zentrale Wenn-Dann-Regeln (alle komplett im Ereignis-Editor sichtbar & editierbar!)
	bundle["events"] = {
		"schema_version": AppConstants.SCHEMA_VERSION,
		"events": [
			# --- Raum 1: Wandfackel ---
			_make_rule("rule_fackel_look_brennt", "Wandfackel ansehen (brennt)", "room_hoehlenkammer", "look", "obj_wandfackel", "",
				[{"type": "flag_equals", "subject": "flag_fackel_brennt", "operator": "==", "value": true}],
				[{"type": "show_dialog", "target": "dlg_fackel_schauen_brennt"}]),
			_make_rule("rule_fackel_look_getraenkt", "Wandfackel ansehen (getränkt)", "room_hoehlenkammer", "look", "obj_wandfackel", "",
				[{"type": "flag_equals", "subject": "flag_fackel_getraenkt", "operator": "==", "value": true}],
				[{"type": "show_dialog", "target": "dlg_fackel_schauen_getraenkt"}]),
			_make_rule("rule_fackel_look_trocken", "Wandfackel ansehen (trocken)", "room_hoehlenkammer", "look", "obj_wandfackel", "",
				[],
				[{"type": "show_dialog", "target": "dlg_fackel_schauen_trocken"}]),

			_make_rule("rule_fackel_oel", "Höhlenöl auf Wandfackel anwenden", "room_hoehlenkammer", "use_item_on_object", "obj_wandfackel", "item_hoehlenoel",
				[{"type": "flag_equals", "subject": "flag_fackel_getraenkt", "operator": "==", "value": false}],
				[
					{"type": "use_inventory_item", "target": "item_hoehlenoel", "value": "use_on_torch"},
					{"type": "set_flag", "target": "flag_fackel_getraenkt", "value": true},
					{"type": "show_dialog", "target": "dlg_fackel_mit_oel_traenken"},
				]),
			_make_rule("rule_fackel_anzuenden_ok", "Feuerzeug auf getränkte Wandfackel -> entzünden!", "room_hoehlenkammer", "use_item_on_object", "obj_wandfackel", "item_feuerzeug",
				[
					{"type": "flag_equals", "subject": "flag_fackel_getraenkt", "operator": "==", "value": true},
					{"type": "flag_equals", "subject": "flag_fackel_brennt", "operator": "==", "value": false},
				],
				[
					{"type": "set_flag", "target": "flag_fackel_brennt", "value": true},
					{"type": "set_room_background", "target": "fackel_brennt", "room_id": "room_hoehlenkammer"},
					{"type": "reveal_item", "target": "item_brennende_fackel"},
					{"type": "show_dialog", "target": "dlg_fackel_entzuendet"},
				]),
			_make_rule("rule_fackel_anzuenden_fail", "Feuerzeug auf trockene Wandfackel -> fällt aus", "room_hoehlenkammer", "use_item_on_object", "obj_wandfackel", "item_feuerzeug",
				[{"type": "flag_equals", "subject": "flag_fackel_getraenkt", "operator": "==", "value": false}],
				[{"type": "show_dialog", "target": "dlg_feuerzeug_faellt_aus"}]),

			_make_rule("rule_fackel_nehmen_ok", "Brennende Wandfackel nehmen -> ins Inventar", "room_hoehlenkammer", "take", "obj_wandfackel", "",
				[
					{"type": "flag_equals", "subject": "flag_fackel_brennt", "operator": "==", "value": true},
					{"type": "flag_equals", "subject": "flag_fackel_genommen", "operator": "==", "value": false},
				],
				[
					{"type": "pickup_item", "target": "item_brennende_fackel"},
					{"type": "set_flag", "target": "flag_fackel_genommen", "value": true},
					{"type": "set_object_visible", "target": "obj_wandfackel", "value": false},
					{"type": "set_room_background", "target": "fackel_genommen", "room_id": "room_hoehlenkammer"},
					{"type": "show_dialog", "target": "dlg_fackel_genommen"},
				]),
			_make_rule("rule_fackel_nehmen_block", "Unbeleuchtete Wandfackel noch nicht nehmen", "room_hoehlenkammer", "take", "obj_wandfackel", "",
				[{"type": "flag_equals", "subject": "flag_fackel_brennt", "operator": "==", "value": false}],
				[{"type": "show_dialog", "target": "dlg_fackel_nehmen_zu_frueh"}]),

			# --- Raum 1: Kiste & Ausgänge (klassisch per Gehen + auch Öffnen/Benützen unterstützt) ---
			_make_rule("rule_kiste_look", "Alte Kiste ansehen", "room_hoehlenkammer", "look", "obj_vorratskiste", "",
				[], [{"type": "show_dialog", "target": "dlg_kiste_schauen"}]),
			_make_rule("rule_kiste_open", "Alte Kiste öffnen", "room_hoehlenkammer", "open", "obj_vorratskiste", "",
				[], [{"type": "show_dialog", "target": "dlg_kiste_schauen"}]),
			_make_rule("rule_gehe_seitenkammer_walk", "In die Seitenkammer gehen (Gehen)", "room_hoehlenkammer", "walk", "obj_durchgang_seitenkammer", "",
				[], [{"type": "change_room", "target": "room_seitenkammer"}]),
			_make_rule("rule_gehe_seitenkammer", "In die Seitenkammer gehen (Benützen)", "room_hoehlenkammer", "use", "obj_durchgang_seitenkammer", "",
				[], [{"type": "change_room", "target": "room_seitenkammer"}]),
			_make_rule("rule_gehe_tunnel_hell_walk", "Mit brennender Fackel in den Nordtunnel (Gehen)", "room_hoehlenkammer", "walk", "obj_durchgang_tunnel", "",
				[{"type": "item_in_inventory", "subject": "item_brennende_fackel", "operator": "==", "value": true}],
				[{"type": "change_room", "target": "room_hoehlenausgang"}]),
			_make_rule("rule_gehe_tunnel_dunkel_walk", "Nordtunnel ohne Fackel zu dunkel (Gehen)", "room_hoehlenkammer", "walk", "obj_durchgang_tunnel", "",
				[{"type": "item_in_inventory", "subject": "item_brennende_fackel", "operator": "==", "value": false}],
				[{"type": "show_dialog", "target": "dlg_tunnel_zu_dunkel"}]),
			_make_rule("rule_gehe_tunnel_hell", "Mit brennender Fackel in den Nordtunnel (Benützen)", "room_hoehlenkammer", "use", "obj_durchgang_tunnel", "",
				[{"type": "item_in_inventory", "subject": "item_brennende_fackel", "operator": "==", "value": true}],
				[{"type": "change_room", "target": "room_hoehlenausgang"}]),
			_make_rule("rule_gehe_tunnel_dunkel", "Nordtunnel ohne Fackel zu dunkel (Benützen)", "room_hoehlenkammer", "use", "obj_durchgang_tunnel", "",
				[{"type": "item_in_inventory", "subject": "item_brennende_fackel", "operator": "==", "value": false}],
				[{"type": "show_dialog", "target": "dlg_tunnel_zu_dunkel"}]),

			# --- Raum 2: Seitenkammer ---
			_make_rule("rule_zettel_look", "Hinweis-Zettel lesen", "room_seitenkammer", "look", "obj_hinweiszettel", "",
				[], [{"type": "show_dialog", "target": "dlg_zettel_lesen"}]),
			_make_rule("rule_geroell_look_leer", "Steingeröll ansehen (schon leer)", "room_seitenkammer", "look", "obj_geroell", "",
				[{"type": "flag_equals", "subject": "flag_oel_gefunden", "operator": "==", "value": true}],
				[{"type": "show_dialog", "target": "dlg_geroell_leer"}]),
			_make_rule("rule_geroell_look_entdecken", "Steingeröll durchsuchen -> Höhlenöl entdecken", "room_seitenkammer", "look", "obj_geroell", "",
				[{"type": "flag_equals", "subject": "flag_oel_gefunden", "operator": "==", "value": false}],
				[
					{"type": "set_object_state", "target": "obj_geroell", "value": 1},
					{"type": "reveal_item", "target": "item_hoehlenoel"},
					{"type": "show_dialog", "target": "dlg_geroell_schauen_1"},
				]),
			_make_rule("rule_geroell_nehmen_oel", "Höhlenöl aus dem Geröll nehmen", "room_seitenkammer", "take", "obj_geroell", "",
				[
					{"type": "object_state_equals", "subject": "obj_geroell", "operator": ">=", "value": 1},
					{"type": "flag_equals", "subject": "flag_oel_gefunden", "operator": "==", "value": false},
				],
				[
					{"type": "pickup_item", "target": "item_hoehlenoel"},
					{"type": "set_flag", "target": "flag_oel_gefunden", "value": true},
					{"type": "show_dialog", "target": "dlg_geroell_nehmen_oel"},
				]),
			_make_rule("rule_geroell_nehmen_vorher", "Geröll direkt nehmen -> erst nachschauen", "room_seitenkammer", "take", "obj_geroell", "",
				[{"type": "flag_equals", "subject": "flag_oel_gefunden", "operator": "==", "value": false}],
				[
					{"type": "set_object_state", "target": "obj_geroell", "value": 1},
					{"type": "reveal_item", "target": "item_hoehlenoel"},
					{"type": "show_dialog", "target": "dlg_geroell_schauen_1"},
				]),
			_make_rule("rule_zurueck_kammer_walk", "Zurück in die Höhlenkammer (Gehen)", "room_seitenkammer", "walk", "obj_zurueck_kammer", "",
				[], [{"type": "change_room", "target": "room_hoehlenkammer"}]),
			_make_rule("rule_zurueck_kammer", "Zurück in die Höhlenkammer (Benützen)", "room_seitenkammer", "use", "obj_zurueck_kammer", "",
				[], [{"type": "change_room", "target": "room_hoehlenkammer"}]),

			# --- Raum 3: Tunnel & Ausgang ---
			_make_rule("rule_hebel_benutzen", "Felshebel umlegen -> Ausgangstor öffnen", "room_hoehlenausgang", "use", "obj_felshebel", "",
				[
					{"type": "item_in_inventory", "subject": "item_brennende_fackel", "operator": "==", "value": true},
					{"type": "flag_equals", "subject": "flag_ausgang_offen", "operator": "==", "value": false},
				],
				[
					{"type": "set_flag", "target": "flag_ausgang_offen", "value": true},
					{"type": "set_room_background", "target": "tor_offen", "room_id": "room_hoehlenausgang"},
					{"type": "show_dialog", "target": "dlg_hebel_oeffnet_tor"},
				]),
			_make_rule("rule_tor_fliehen_walk", "Durch geöffnetes Ausgangstor entkommen (Gehen)", "room_hoehlenausgang", "walk", "obj_ausgangstor", "",
				[{"type": "flag_equals", "subject": "flag_ausgang_offen", "operator": "==", "value": true}],
				[
					{"type": "set_flag", "target": "flag_entkommen", "value": true},
					{"type": "show_dialog", "target": "dlg_flucht_geglueckt"},
				]),
			_make_rule("rule_tor_verschlossen_walk", "Verschlossenes Ausgangstor (Gehen)", "room_hoehlenausgang", "walk", "obj_ausgangstor", "",
				[{"type": "flag_equals", "subject": "flag_ausgang_offen", "operator": "==", "value": false}],
				[{"type": "show_dialog", "target": "dlg_tor_verschlossen"}]),
			_make_rule("rule_tor_oeffnen_block", "Verschlossenes Ausgangstor öffnen", "room_hoehlenausgang", "open", "obj_ausgangstor", "",
				[{"type": "flag_equals", "subject": "flag_ausgang_offen", "operator": "==", "value": false}],
				[{"type": "show_dialog", "target": "dlg_tor_verschlossen"}]),
			_make_rule("rule_tor_fliehen", "Durch geöffnetes Ausgangstor entkommen (Benützen)", "room_hoehlenausgang", "use", "obj_ausgangstor", "",
				[{"type": "flag_equals", "subject": "flag_ausgang_offen", "operator": "==", "value": true}],
				[
					{"type": "set_flag", "target": "flag_entkommen", "value": true},
					{"type": "show_dialog", "target": "dlg_flucht_geglueckt"},
				]),
			_make_rule("rule_tor_verschlossen", "Verschlossenes Ausgangstor untersuchen", "room_hoehlenausgang", "use", "obj_ausgangstor", "",
				[{"type": "flag_equals", "subject": "flag_ausgang_offen", "operator": "==", "value": false}],
				[{"type": "show_dialog", "target": "dlg_tor_verschlossen"}]),
			_make_rule("rule_tor_look", "Ausgangstor ansehen", "room_hoehlenausgang", "look", "obj_ausgangstor", "",
				[{"type": "flag_equals", "subject": "flag_ausgang_offen", "operator": "==", "value": false}],
				[{"type": "show_dialog", "target": "dlg_tor_verschlossen"}]),
			_make_rule("rule_zurueck_tunnel_walk", "Vom Tunnel zurück in die Höhlenkammer (Gehen)", "room_hoehlenausgang", "walk", "obj_zurueck_tunnel", "",
				[], [{"type": "change_room", "target": "room_hoehlenkammer"}]),
			_make_rule("rule_zurueck_tunnel", "Vom Tunnel zurück in die Höhlenkammer (Benützen)", "room_hoehlenausgang", "use", "obj_zurueck_tunnel", "",
				[], [{"type": "change_room", "target": "room_hoehlenkammer"}]),
		],
	}

	# 9. Basis-Geräusche direkt mit erzeugen (WAV)
	AudioAssetManager.generate_starter_sfx_pack(bundle)


static func _make_hotspot(obj_id: String, obj_name: String, tooltip: String, rect: Rect2) -> Dictionary:
	return {
		"id": obj_id,
		"name": obj_name,
		"category": "hotspot",
		"tooltip_text": tooltip,
		"image": "",
		"state_images": [],
		"persist_state": true,
		"is_backdrop_hotspot": true,
		"only_in_variants": [],
		"layer_id": "layer_mid",
		"position": [rect.position.x, rect.position.y],
		"scale": [1.0, 1.0],
		"z_index": 10,
		"baseline_y": rect.position.y + rect.size.y,
		"depth_y": rect.position.y + rect.size.y,
		"opacity": 1.0,
		"visible_by_default": true,
		"hotspot_rect": [rect.position.x, rect.position.y, rect.size.x, rect.size.y],
		"interaction_polygon": [
			[rect.position.x, rect.position.y],
			[rect.position.x + rect.size.x, rect.position.y],
			[rect.position.x + rect.size.x, rect.position.y + rect.size.y],
			[rect.position.x, rect.position.y + rect.size.y],
		],
		"examine_mode": "two_step",
		"auto_reveal_delay_sec": 1.5,
		"default_state": 0,
	}


static func _make_dialog(dlg_id: String, title: String, lines_text: Array) -> Dictionary:
	var nodes: Array = []
	for i in range(lines_text.size()):
		nodes.append({
			"id": "%s_n%d" % [dlg_id, i + 1],
			"speaker_id": "char_lukas",
			"text": str(lines_text[i]),
			"display_mode": "bubble",
			"text_position": [512, 110],
			"duration_sec": 3.5,
			"speaker_facing": "front",
			"other_character_id": "",
			"other_facing": "keep",
			"animation": "",
			"voice_audio_file": "",
			"sfx_audio_file": "",
			"conditions": [],
			"actions": [],
		})
	return {
		"id": dlg_id,
		"name": title,
		"repeat_mode": "always_same",
		"nodes": nodes,
	}


static func _make_rule(
	rule_id: String,
	title: String,
	room_id: String,
	trigger: String,
	target_id: String,
	with_item_id: String,
	conditions: Array,
	actions: Array
) -> Dictionary:
	return {
		"id": rule_id,
		"name": title,
		"room_id": room_id,
		"trigger": trigger,
		"target_id": target_id,
		"with_item_id": with_item_id,
		"logic_mode": "AND",
		"conditions": conditions,
		"actions": actions,
		"stop_after_match": true,
	}


static func _generate_sample_artwork(project_dir: String) -> void:
	# 1. Raum 1: Höhlenkammer (3 Varianten: dunkel, Wandfackel brennt, Halter leer)
	_draw_cave_chamber(project_dir.path_join("assets/backgrounds/hoehlenkammer_dunkel.png"), "dark")
	_draw_cave_chamber(project_dir.path_join("assets/backgrounds/hoehlenkammer_hell.png"), "lit")
	_draw_cave_chamber(project_dir.path_join("assets/backgrounds/hoehlenkammer_ohne_fackel.png"), "taken")

	# 2. Raum 2: Verborgene Seitenkammer (Geröll + Ölflasche + Zettel)
	_draw_side_chamber(project_dir.path_join("assets/backgrounds/seitenkammer.png"))

	# 3. Raum 3: Tunnel & Ausgang (geschlossen vs. geöffnet mit Tageslicht)
	_draw_exit_tunnel(project_dir.path_join("assets/backgrounds/hoehlenausgang_dunkel.png"), false)
	_draw_exit_tunnel(project_dir.path_join("assets/backgrounds/hoehlenausgang_offen.png"), true)

	# 4. Spielfigur Lukas (Sprites)
	_draw_lukas_sprite(project_dir.path_join("assets/characters/lukas_front.png"), 0, 0)
	_draw_lukas_sprite(project_dir.path_join("assets/characters/lukas_back.png"), 1, 0)
	_draw_lukas_sprite(project_dir.path_join("assets/characters/lukas_left_1.png"), 2, 0)
	_draw_lukas_sprite(project_dir.path_join("assets/characters/lukas_left_2.png"), 2, 1)
	_draw_lukas_sprite(project_dir.path_join("assets/characters/lukas_right_1.png"), 3, 0)
	_draw_lukas_sprite(project_dir.path_join("assets/characters/lukas_right_2.png"), 3, 1)

	# 5. Inventar-Symbole (48x48)
	_draw_item_lighter(project_dir.path_join("assets/ui/item_feuerzeug.png"))
	_draw_item_oil(project_dir.path_join("assets/ui/item_hoehlenoel.png"))
	_draw_item_torch(project_dir.path_join("assets/ui/item_fackel_brennend.png"))


static func _draw_cave_chamber(abs_path: String, mode: String) -> void:
	var img := Image.create(1024, 768, false, Image.FORMAT_RGBA8)
	var is_lit := (mode == "lit")
	var wall_col := Color(0.24, 0.19, 0.14) if is_lit else Color(0.11, 0.12, 0.15)
	var floor_col := Color(0.20, 0.16, 0.12) if is_lit else Color(0.08, 0.09, 0.11)
	var rock_hi := Color(0.35, 0.27, 0.19) if is_lit else Color(0.16, 0.18, 0.22)
	img.fill(wall_col)

	# Boden
	_fill_rect(img, Rect2i(0, 470, 1024, 298), floor_col)
	# Fels-Struktur oben (Decke / Stalaktiten)
	for i in range(14):
		var sx := i * 78 + 10
		var sh := 45 + (i % 3) * 28
		_fill_rect(img, Rect2i(sx, 0, 56, sh), rock_hi.darkened(0.25))

	# Warmer Fackel-Lichtschein wenn entzündet
	if is_lit:
		_fill_circle(img, 512, 285, 220, Color(0.95, 0.62, 0.18, 0.22))
		_fill_circle(img, 512, 285, 115, Color(1.0, 0.78, 0.30, 0.32))

	# Stockdunkler Nordtunnel (links-mitte)
	_fill_rect(img, Rect2i(245, 240, 145, 230), Color(0.02, 0.02, 0.03))
	_fill_circle(img, 317, 255, 72, Color(0.02, 0.02, 0.03))
	_stroke_rect(img, Rect2i(242, 235, 151, 235), rock_hi, 5)

	# Durchgang zur Seitenkammer (rechts, sauber auf Wand-Boden-Linie y=470!)
	_fill_rect(img, Rect2i(835, 240, 145, 230), Color(0.04, 0.05, 0.07))
	_fill_circle(img, 907, 255, 72, Color(0.04, 0.05, 0.07))
	_stroke_rect(img, Rect2i(832, 235, 151, 235), rock_hi, 5)

	# Alte Forscherkiste links unten
	_fill_rect(img, Rect2i(125, 495, 145, 115), Color(0.38, 0.24, 0.12) if is_lit else Color(0.22, 0.15, 0.09))
	_stroke_rect(img, Rect2i(125, 495, 145, 115), Color(0.14, 0.09, 0.05), 4)
	_fill_rect(img, Rect2i(125, 535, 145, 8), Color(0.18, 0.12, 0.07))

	# Eiserne Wandhalterung in der Mitte
	_fill_rect(img, Rect2i(494, 345, 36, 16), Color(0.32, 0.34, 0.38))
	_fill_rect(img, Rect2i(506, 360, 12, 38), Color(0.25, 0.27, 0.30))

	# Wandfackel (wenn noch an der Wand)
	if mode != "taken":
		_fill_rect(img, Rect2i(504, 290, 16, 85), Color(0.42, 0.26, 0.12))
		_fill_rect(img, Rect2i(496, 276, 32, 22), Color(0.28, 0.18, 0.10))
		if is_lit:
			_fill_circle(img, 512, 260, 26, Color(1.0, 0.48, 0.06))
			_fill_circle(img, 512, 255, 15, Color(1.0, 0.88, 0.28))

	_save_png_safe(img, abs_path)


static func _draw_side_chamber(abs_path: String) -> void:
	var img := Image.create(1024, 768, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.13, 0.14, 0.18))
	_fill_rect(img, Rect2i(0, 480, 1024, 288), Color(0.09, 0.10, 0.13))

	# Rückweg links (sauber auf Wand-Boden-Linie y=480)
	_fill_rect(img, Rect2i(42, 250, 140, 230), Color(0.03, 0.04, 0.05))
	_fill_circle(img, 112, 265, 70, Color(0.03, 0.04, 0.05))
	_stroke_rect(img, Rect2i(40, 245, 144, 235), Color(0.22, 0.24, 0.29), 4)

	# Verwitterter Zettel an der Wand
	_fill_rect(img, Rect2i(392, 310, 84, 96), Color(0.84, 0.77, 0.58))
	_stroke_rect(img, Rect2i(392, 310, 84, 96), Color(0.45, 0.36, 0.22), 3)
	for ly in [332, 348, 364, 380]:
		_fill_rect(img, Rect2i(405, ly, 58, 4), Color(0.32, 0.25, 0.18))

	# Steingeröll rechts + leicht schimmernde Ölflasche darunter
	_fill_circle(img, 665, 575, 58, Color(0.24, 0.25, 0.29))
	_fill_circle(img, 735, 582, 52, Color(0.20, 0.21, 0.25))
	_fill_circle(img, 700, 540, 44, Color(0.28, 0.29, 0.33))
	# Bernstein-Glitzern der Ölflasche
	_fill_rect(img, Rect2i(692, 558, 22, 28), Color(0.86, 0.58, 0.14))
	_fill_rect(img, Rect2i(698, 548, 10, 12), Color(0.95, 0.80, 0.35))

	_save_png_safe(img, abs_path)


static func _draw_exit_tunnel(abs_path: String, is_open: bool) -> void:
	var img := Image.create(1024, 768, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.16, 0.15, 0.13) if is_open else Color(0.06, 0.07, 0.09))
	_fill_rect(img, Rect2i(0, 505, 1024, 263), Color(0.18, 0.17, 0.14) if is_open else Color(0.04, 0.05, 0.06))

	# Rückweg links zur Höhlenkammer
	_fill_rect(img, Rect2i(42, 275, 140, 230), Color(0.02, 0.02, 0.03))
	_fill_circle(img, 112, 290, 70, Color(0.02, 0.02, 0.03))
	_stroke_rect(img, Rect2i(40, 270, 144, 235), Color(0.24, 0.24, 0.28), 4)

	# Großes Steintor in der Mitte
	if is_open:
		# Tageslicht, blauer Himmel & grüne Hügel draußen!
		_fill_rect(img, Rect2i(378, 225, 214, 280), Color(0.42, 0.76, 0.98))
		_fill_circle(img, 445, 285, 32, Color(1.0, 0.94, 0.48))
		_fill_rect(img, Rect2i(378, 420, 214, 85), Color(0.26, 0.58, 0.25))
		# Lichtkegel am Boden
		_fill_rect(img, Rect2i(355, 505, 260, 200), Color(0.95, 0.92, 0.62, 0.25))
	else:
		# Massives geschlossenes Steintor
		_fill_rect(img, Rect2i(378, 225, 214, 280), Color(0.22, 0.23, 0.26))
		for gy in range(255, 500, 38):
			_fill_rect(img, Rect2i(378, gy, 214, 4), Color(0.12, 0.13, 0.15))
	_stroke_rect(img, Rect2i(374, 220, 222, 286), Color(0.32, 0.30, 0.28), 8)

	# Schwerer Felshebel rechts neben dem Tor
	_fill_rect(img, Rect2i(725, 420, 36, 42), Color(0.28, 0.28, 0.32))
	if is_open:
		_fill_rect(img, Rect2i(740, 435, 10, 58), Color(0.55, 0.36, 0.18))
		_fill_circle(img, 745, 494, 10, Color(0.90, 0.32, 0.22))
	else:
		_fill_rect(img, Rect2i(740, 368, 10, 58), Color(0.55, 0.36, 0.18))
		_fill_circle(img, 745, 366, 10, Color(0.90, 0.32, 0.22))

	_save_png_safe(img, abs_path)


static func _draw_lukas_sprite(abs_path: String, dir_idx: int, step: int) -> void:
	var img := Image.create(56, 108, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Kopf
	_fill_circle(img, 28, 20, 12, Color(0.95, 0.80, 0.65))
	# Haare
	_fill_rect(img, Rect2i(16, 8, 24, 9), Color(0.28, 0.18, 0.10))
	# Augen (außer von hinten)
	if dir_idx != 1:
		var ex := 23 if dir_idx == 2 else (30 if dir_idx == 3 else 24)
		_fill_rect(img, Rect2i(ex, 19, 3, 3), Color(0.1, 0.1, 0.1))
		if dir_idx == 0:
			_fill_rect(img, Rect2i(30, 19, 3, 3), Color(0.1, 0.1, 0.1))
	# Forscher-Jacke (warmes Blau-Grün)
	_fill_rect(img, Rect2i(15, 33, 26, 36), Color(0.18, 0.45, 0.52))
	# Rucksack bei Seiten-/Rückansicht
	if dir_idx == 1:
		_fill_rect(img, Rect2i(17, 36, 22, 26), Color(0.52, 0.34, 0.16))
	elif dir_idx == 2:
		_fill_rect(img, Rect2i(38, 36, 10, 24), Color(0.52, 0.34, 0.16))
	elif dir_idx == 3:
		_fill_rect(img, Rect2i(8, 36, 10, 24), Color(0.52, 0.34, 0.16))
	# Beine mit Geh-Versatz
	var off := 4 if step == 1 else 0
	_fill_rect(img, Rect2i(18 - off, 69, 9, 30), Color(0.22, 0.24, 0.30))
	_fill_rect(img, Rect2i(29 + off, 69, 9, 30), Color(0.22, 0.24, 0.30))
	# Stiefel
	_fill_rect(img, Rect2i(16 - off, 96, 12, 8), Color(0.32, 0.20, 0.10))
	_fill_rect(img, Rect2i(28 + off, 96, 12, 8), Color(0.32, 0.20, 0.10))
	_save_png_safe(img, abs_path)


static func _draw_item_lighter(abs_path: String) -> void:
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(14, 18, 20, 24), Color(0.68, 0.72, 0.78))
	_stroke_rect(img, Rect2i(14, 18, 20, 24), Color(0.28, 0.30, 0.34), 2)
	_fill_rect(img, Rect2i(14, 12, 10, 8), Color(0.52, 0.56, 0.62))
	_fill_circle(img, 27, 11, 5, Color(1.0, 0.68, 0.14))
	_save_png_safe(img, abs_path)


static func _draw_item_oil(abs_path: String) -> void:
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(19, 8, 10, 10), Color(0.75, 0.82, 0.88))
	_fill_circle(img, 24, 29, 13, Color(0.88, 0.56, 0.12))
	_fill_circle(img, 20, 25, 4, Color(1.0, 0.86, 0.45))
	_save_png_safe(img, abs_path)


static func _draw_item_torch(abs_path: String) -> void:
	var img := Image.create(48, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	_fill_rect(img, Rect2i(21, 20, 6, 24), Color(0.48, 0.29, 0.12))
	_fill_rect(img, Rect2i(17, 16, 14, 8), Color(0.32, 0.20, 0.10))
	_fill_circle(img, 24, 12, 9, Color(1.0, 0.46, 0.05))
	_fill_circle(img, 24, 11, 5, Color(1.0, 0.90, 0.30))
	_save_png_safe(img, abs_path)


static func _fill_rect(img: Image, rect: Rect2i, col: Color) -> void:
	var x0 := clampi(rect.position.x, 0, img.get_width())
	var y0 := clampi(rect.position.y, 0, img.get_height())
	var x1 := clampi(rect.position.x + rect.size.x, 0, img.get_width())
	var y1 := clampi(rect.position.y + rect.size.y, 0, img.get_height())
	for y in range(y0, y1):
		for x in range(x0, x1):
			if col.a < 0.99:
				img.set_pixel(x, y, img.get_pixel(x, y).blend(col))
			else:
				img.set_pixel(x, y, col)


static func _stroke_rect(img: Image, rect: Rect2i, col: Color, thickness: int) -> void:
	_fill_rect(img, Rect2i(rect.position.x, rect.position.y, rect.size.x, thickness), col)
	_fill_rect(img, Rect2i(rect.position.x, rect.position.y + rect.size.y - thickness, rect.size.x, thickness), col)
	_fill_rect(img, Rect2i(rect.position.x, rect.position.y, thickness, rect.size.y), col)
	_fill_rect(img, Rect2i(rect.position.x + rect.size.x - thickness, rect.position.y, thickness, rect.size.y), col)


static func _fill_circle(img: Image, cx: int, cy: int, radius: int, col: Color) -> void:
	var r2 := radius * radius
	var x0 := clampi(cx - radius, 0, img.get_width() - 1)
	var x1 := clampi(cx + radius, 0, img.get_width() - 1)
	var y0 := clampi(cy - radius, 0, img.get_height() - 1)
	var y1 := clampi(cy + radius, 0, img.get_height() - 1)
	for y in range(y0, y1 + 1):
		var dy := y - cy
		for x in range(x0, x1 + 1):
			var dx := x - cx
			if dx * dx + dy * dy <= r2:
				if col.a < 0.99:
					img.set_pixel(x, y, img.get_pixel(x, y).blend(col))
				else:
					img.set_pixel(x, y, col)


static func _save_png_safe(img: Image, abs_path: String) -> void:
	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	img.save_png(abs_path)
