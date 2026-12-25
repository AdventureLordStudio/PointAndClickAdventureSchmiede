class_name CutsceneDocument
extends RefCounted

## Reine Datenlogik für den einfachen Zwischensequenz-Zeitleisteneditor (Stufe 7).
## Keine komplizierte Videoschnittsoftware, sondern eine verständliche Liste
## aus Handlungsschritten (Figuren, Laufen, Dialog, Ein-/Ausblenden, Gegenstand verlieren, Ton).

const TRIGGER_TYPES := [
	{"id": "manual", "label": "Manuell (über Prolog, Epilog oder Wenn-Dann-Regel)"},
	{"id": "enter_room", "label": "Beim Betreten eines Raumes"},
	{"id": "use_item", "label": "Beim Benutzen eines Gegenstands"},
	{"id": "dialog_finished", "label": "Nach Abschluss eines Dialogs"},
	{"id": "puzzle_solved", "label": "Nach Lösen eines Rätsels"},
	{"id": "reach_position", "label": "Beim Erreichen einer bestimmten Position"},
	{"id": "custom_event", "label": "Frei definierbares Ereignis"},
]

const STEP_TYPES := [
	{"id": "lock_control", "label": "Spielerkontrolle sperren"},
	{"id": "unlock_control", "label": "Spielerkontrolle freigeben"},
	{"id": "show_character", "label": "Figur anzeigen"},
	{"id": "hide_character", "label": "Figur ausblenden"},
	{"id": "set_character_position", "label": "Figur an Position setzen"},
	{"id": "walk_character", "label": "Figur laufen lassen"},
	{"id": "set_facing", "label": "Blickrichtung ändern"},
	{"id": "play_animation", "label": "Animation starten"},
	{"id": "show_dialog", "label": "Dialog anzeigen"},
	{"id": "npc_speak", "label": "Figur / NPC direkt sprechen lassen"},
	{"id": "show_text_label", "label": "Textlabel anzeigen"},
	{"id": "play_sound", "label": "Ton / Geräusch / Musik abspielen"},
	{"id": "add_item", "label": "Gegenstand hinzufügen"},
	{"id": "remove_item", "label": "Gegenstand entfernen"},
	{"id": "lose_item", "label": "Gegenstand im Raum verlieren lassen"},
	{"id": "set_flag", "label": "Zustand / Flag ändern"},
	{"id": "change_room", "label": "Szene / Raum wechseln"},
	{"id": "fade_out", "label": "Bildschirm ausblenden"},
	{"id": "fade_in", "label": "Bildschirm einblenden"},
	{"id": "wait", "label": "Kurze Pause warten"},
]


static func get_cutscenes(bundle: Dictionary) -> Array:
	if not bundle.has("cutscenes") or typeof(bundle["cutscenes"]) != TYPE_DICTIONARY:
		bundle["cutscenes"] = ProjectSchema.create_empty_collection("cutscenes")
	var list: Array = bundle["cutscenes"].get("cutscenes", [])
	for c in list:
		if typeof(c) == TYPE_DICTIONARY:
			ensure_cutscene_defaults(c)
	return list


static func ensure_cutscene_defaults(cutscene: Dictionary) -> Dictionary:
	if not cutscene.has("name"):
		cutscene["name"] = "Neue Zwischensequenz"
	if not cutscene.has("play_once"):
		cutscene["play_once"] = true
	if not cutscene.has("trigger"):
		cutscene["trigger"] = "manual"
	if not cutscene.has("trigger_target"):
		cutscene["trigger_target"] = ""
	if not cutscene.has("trigger_rect"):
		cutscene["trigger_rect"] = []
	if not cutscene.has("music_id"):
		cutscene["music_id"] = ""
	if not cutscene.has("steps") or typeof(cutscene["steps"]) != TYPE_ARRAY:
		cutscene["steps"] = []
	return cutscene


static func find_cutscene(bundle: Dictionary, cutscene_id: String) -> Dictionary:
	for c in get_cutscenes(bundle):
		if str(c.get("id", "")) == cutscene_id:
			return c
	return {}


static func create_cutscene_in_bundle(
	bundle: Dictionary,
	name: String,
	trigger: String = "manual",
	trigger_target: String = "",
	with_lost_key_preset: bool = false
) -> Dictionary:
	var list := get_cutscenes(bundle)
	var clean := name.strip_edges()
	if clean.is_empty():
		clean = "Zwischensequenz %d" % (list.size() + 1)
	var cut := {
		"id": IdGenerator.generate("cut", clean),
		"name": clean,
		"play_once": true,
		"trigger": trigger,
		"trigger_target": trigger_target,
		"trigger_rect": [],
		"music_id": "",
		"steps": [],
	}
	if with_lost_key_preset:
		cut["trigger"] = "enter_room"
		cut["music_id"] = "musik_spannung"
		var target_room := trigger_target if not trigger_target.is_empty() else "room_finsterer_raum"
		cut["trigger_target"] = target_room
		var hero_id := "char_hero"
		var chars := CharacterDocument.get_characters(bundle)
		if not chars.is_empty():
			hero_id = str(chars[0].get("id", "char_hero"))
		cut["steps"] = [
			make_step("lock_control", "", "", Vector2.ZERO, 0.0),
			make_step("fade_out", "", "", Vector2.ZERO, 0.5),
			make_step("change_room", target_room, "", Vector2.ZERO, 0.0),
			make_step("set_character_position", hero_id, "", Vector2(180, 560), 0.0),
			make_step("fade_in", "", "", Vector2.ZERO, 0.5),
			make_step("walk_character", hero_id, "", Vector2(410, 580), 1.0),
			make_step("play_sound", "sfx_schluessel_faellt", "", Vector2.ZERO, 0.2),
			make_step("lose_item", "item_schluessel", target_room, Vector2(415, 590), 0.0, {"hide_until_lit": true, "min_light_level": 4}),
			make_step("show_text_label", hero_id, "Oh nein! Es ist stockfinster – ich habe meinen Schlüssel verloren!", Vector2(512, 110), 2.5),
			make_step("set_flag", "schluessel_verloren_sequenz", "true", Vector2.ZERO, 0.0),
			make_step("unlock_control", "", "", Vector2.ZERO, 0.0),
		]
	list.append(cut)
	return cut


static func delete_cutscene_from_bundle(bundle: Dictionary, cutscene_id: String) -> bool:
	var list := get_cutscenes(bundle)
	for i in range(list.size()):
		if str(list[i].get("id", "")) == cutscene_id:
			list.remove_at(i)
			return true
	return false


static func make_step(
	step_type: String,
	target: String = "",
	value: String = "",
	position: Vector2 = Vector2.ZERO,
	duration_sec: float = 0.5,
	extra: Dictionary = {}
) -> Dictionary:
	var s := {
		"id": IdGenerator.generate("step", step_type),
		"type": step_type,
		"target": target,
		"value": value,
		"position": [roundf(position.x), roundf(position.y)],
		"duration_sec": maxf(0.0, duration_sec),
	}
	for k in extra.keys():
		s[k] = extra[k]
	return s


static func move_step(cutscene: Dictionary, index: int, delta: int) -> bool:
	var steps: Array = cutscene.get("steps", [])
	var target := index + delta
	if index < 0 or index >= steps.size() or target < 0 or target >= steps.size():
		return false
	var item = steps[index]
	steps.remove_at(index)
	steps.insert(target, item)
	return true


static func get_step_label(step_type: String) -> String:
	for st in STEP_TYPES:
		if str(st["id"]) == step_type:
			return str(st["label"])
	return step_type
