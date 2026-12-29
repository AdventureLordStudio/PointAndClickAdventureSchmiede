class_name EventDocument
extends RefCounted

## Reine Datenlogik für den grafischen Ereignis- & Bedingungseditor (Stufe 5).
## Ermöglicht einfache „WENN … DANN …“-Regeln mit UND/ODER-Verknüpfung komplett
## ohne Programmierkenntnisse.

const TRIGGER_ACTIONS := [
	{"id": "walk", "label": "Gehen (Durchgang / Ort betreten)"},
	{"id": "look", "label": "Schauen"},
	{"id": "take", "label": "Nehmen"},
	{"id": "use", "label": "Benutzen"},
	{"id": "open", "label": "Öffnen"},
	{"id": "close", "label": "Schließen"},
	{"id": "talk", "label": "Reden"},
	{"id": "use_item_on_object", "label": "Inventargegenstand auf Objekt benutzen"},
	{"id": "use_item_on_npc", "label": "Inventargegenstand auf NPC anwenden"},
	{"id": "enter_room", "label": "Raum betreten"},
	{"id": "dialog_finished", "label": "Nach Abschluss eines Dialogs"},
]

const LOGIC_MODES := [
	{"id": "AND", "label": "UND – alle Bedingungen müssen erfüllt sein"},
	{"id": "OR", "label": "ODER – mindestens eine Bedingung reicht"},
]

const CONDITION_TYPES := [
	{"id": "flag_equals", "label": "Zustand / Flag hat Wert"},
	{"id": "object_state_equals", "label": "Objekt-Zustand im Raum vergleichen"},
	{"id": "item_in_inventory", "label": "Gegenstand ist im Inventar"},
	{"id": "item_status_equals", "label": "Gegenstands-Status ist gleich"},
	{"id": "npc_visible", "label": "NPC ist sichtbar / anwesend"},
	{"id": "dialog_seen", "label": "Gespräch wurde bereits geführt"},
	{"id": "puzzle_solved", "label": "Rätsel wurde gelöst"},
	{"id": "room_visited", "label": "Raum wurde bereits betreten"},
	{"id": "chapter_is", "label": "Aktuelles Kapitel ist"},
	{"id": "cutscene_played", "label": "Zwischensequenz wurde abgespielt"},
	{"id": "room_background_is", "label": "Raum-Hintergrund-Variante ist gleich"},
]

const OPERATORS := [
	{"id": "==", "label": "ist gleich (==)"},
	{"id": "!=", "label": "ist ungleich (!=)"},
	{"id": ">=", "label": "mindestens (>=)"},
	{"id": "<=", "label": "höchstens (<=)"},
	{"id": ">", "label": "größer als (>)"},
	{"id": "<", "label": "kleiner als (<)"},
]

const ACTION_TYPES := [
	{"id": "show_dialog", "label": "Dialog anzeigen"},
	{"id": "set_flag", "label": "Zustand / Flag setzen"},
	{"id": "set_object_state", "label": "Objekt-Zustand im Raum setzen"},
	{"id": "animate_object_states", "label": "Objekt animiert über Zustände wechseln (mit Verzögerung)"},
	{"id": "set_room_background", "label": "Raum-Hintergrund-Variante wechseln (z. B. 4b / 5b)"},
	{"id": "play_background_sequence", "label": "Raum-Hintergründe mit Verzögerung nacheinander wechseln (z. B. 4b → 4c)"},
	{"id": "reveal_item", "label": "Versteckten Gegenstand aufdecken"},
	{"id": "pickup_item", "label": "Gegenstand ins Inventar nehmen"},
	{"id": "use_inventory_item", "label": "Inventargegenstand verbrauchen / benutzen"},
	{"id": "give_item_to_npc", "label": "Gegenstand an NPC übergeben"},
	{"id": "lose_item_in_room", "label": "Gegenstand im Raum verlieren"},
	{"id": "set_npc_visible", "label": "NPC erscheinen lassen / ausblenden"},
	{"id": "set_object_visible", "label": "Objekt ein- / ausblenden"},
	{"id": "change_room", "label": "Raum wechseln"},
	{"id": "trigger_epilog", "label": "Kapitel-Epilog starten"},
	{"id": "play_sfx", "label": "Geräusch abspielen"},
	{"id": "delayed_followup", "label": "Nach kurzer Pause (1–2 Sek.) weitere Aktionen ausführen"},
]


static func get_rules(bundle: Dictionary) -> Array:
	if not bundle.has("events") or typeof(bundle["events"]) != TYPE_DICTIONARY:
		bundle["events"] = ProjectSchema.create_empty_collection("events")
	if not bundle["events"].has("events") or typeof(bundle["events"]["events"]) != TYPE_ARRAY:
		bundle["events"]["events"] = []
	var list: Array = bundle["events"]["events"]
	for r in list:
		if typeof(r) == TYPE_DICTIONARY:
			ensure_rule_defaults(r)
	return list


static func ensure_rule_defaults(rule: Dictionary) -> Dictionary:
	if not rule.has("name"):
		rule["name"] = "Neue Regel"
	if not rule.has("trigger"):
		rule["trigger"] = "look"
	if not rule.has("room_id"):
		rule["room_id"] = ""
	if not rule.has("target_id"):
		rule["target_id"] = ""
	if not rule.has("with_item_id"):
		rule["with_item_id"] = ""
	if not rule.has("logic_mode"):
		rule["logic_mode"] = "AND"
	if not rule.has("stop_after_match"):
		rule["stop_after_match"] = true
	if not rule.has("conditions") or typeof(rule["conditions"]) != TYPE_ARRAY:
		rule["conditions"] = []
	if not rule.has("actions") or typeof(rule["actions"]) != TYPE_ARRAY:
		rule["actions"] = []
	return rule


static func create_rule_in_bundle(
	bundle: Dictionary,
	rule_name: String,
	trigger: String = "look",
	target_id: String = "",
	room_id: String = "",
	logic_mode: String = "AND"
) -> Dictionary:
	var list := get_rules(bundle)
	var clean := rule_name.strip_edges()
	if clean.is_empty():
		clean = "Regel %d" % (list.size() + 1)
	var rule := {
		"id": IdGenerator.generate("rule", clean),
		"name": clean,
		"trigger": trigger,
		"room_id": room_id,
		"target_id": target_id,
		"with_item_id": "",
		"logic_mode": logic_mode,
		"stop_after_match": true,
		"conditions": [],
		"actions": [],
	}
	list.append(rule)
	return rule


static func find_rule(bundle: Dictionary, rule_id: String) -> Dictionary:
	for r in get_rules(bundle):
		if str(r.get("id", "")) == rule_id:
			return r
	return {}


static func delete_rule_from_bundle(bundle: Dictionary, rule_id: String) -> bool:
	var list := get_rules(bundle)
	for i in range(list.size()):
		if str(list[i].get("id", "")) == rule_id:
			list.remove_at(i)
			return true
	return false


static func move_rule(bundle: Dictionary, index: int, delta: int) -> bool:
	var list := get_rules(bundle)
	var target := index + delta
	if index < 0 or index >= list.size() or target < 0 or target >= list.size():
		return false
	var item = list[index]
	list.remove_at(index)
	list.insert(target, item)
	return true


static func make_condition(cond_type: String, subject: String, value: Variant = true, operator: String = "==", room_id: String = "") -> Dictionary:
	return {
		"type": cond_type,
		"subject": subject,
		"operator": operator,
		"value": value,
		"room_id": room_id,
	}


static func make_action(action_type: String, target: String, value: Variant = "", extra: Dictionary = {}) -> Dictionary:
	var act := {
		"type": action_type,
		"target": target,
		"value": value,
	}
	for k in extra.keys():
		act[k] = extra[k]
	return act
