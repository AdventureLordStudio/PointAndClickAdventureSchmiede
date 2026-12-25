class_name ItemDocument
extends RefCounted

## Reine Datenlogik für den Gegenstands- & Inventareditor (Stufe 4).
## Verwaltet Gegenstände, Verbrauchsregeln, Verlieren/Wiederfinden,
## besondere Eigenschaften (Licht, Wärme, begrenzte & aufladbare Ladung)
## sowie Gegenstands-Kombinationen komplett ohne Programmierung.

const INITIAL_STATES := [
	{"id": "in_room", "label": "Liegt im Raum"},
	{"id": "in_inventory", "label": "Zu Beginn im Inventar"},
	{"id": "hidden", "label": "Im Raum versteckt (erst aufdecken)"},
	{"id": "lost_in_room", "label": "Verloren und im Raum abgelegt"},
	{"id": "given_to_npc", "label": "Befindet sich bei einem NPC"},
]


static func ensure_items_container(bundle: Dictionary) -> Dictionary:
	if not bundle.has("items") or typeof(bundle["items"]) != TYPE_DICTIONARY:
		bundle["items"] = ProjectSchema.create_empty_collection("items")
	var container: Dictionary = bundle["items"]
	if not container.has("items") or typeof(container["items"]) != TYPE_ARRAY:
		container["items"] = []
	if not container.has("combinations") or typeof(container["combinations"]) != TYPE_ARRAY:
		container["combinations"] = []
	for item in container["items"]:
		if typeof(item) == TYPE_DICTIONARY:
			ensure_item_defaults(item)
	return container


static func get_items(bundle: Dictionary) -> Array:
	return ensure_items_container(bundle)["items"]


static func get_combinations(bundle: Dictionary) -> Array:
	return ensure_items_container(bundle)["combinations"]


static func ensure_item_defaults(item: Dictionary) -> Dictionary:
	if not item.has("name"):
		item["name"] = "Neuer Gegenstand"
	if not item.has("icon"):
		item["icon"] = ""
	if not item.has("scene_image"):
		item["scene_image"] = ""
	if not item.has("description"):
		item["description"] = ""
	if not item.has("initial_location") or typeof(item["initial_location"]) != TYPE_DICTIONARY:
		item["initial_location"] = {"type": "room", "room_id": "", "position": [320, 480], "npc_id": ""}
	if not item.has("initial_state"):
		item["initial_state"] = "in_room"
	if not item.has("hidden_by_default"):
		item["hidden_by_default"] = false
	if not item.has("reveal_requirements") or typeof(item["reveal_requirements"]) != TYPE_DICTIONARY:
		item["reveal_requirements"] = {"min_light_level": 0, "required_flag": "", "covered_by_object_id": ""}
	if not item.has("reusable"):
		item["reusable"] = true
	if not item.has("consume_on_use"):
		item["consume_on_use"] = false
	if not item.has("keep_in_inventory"):
		item["keep_in_inventory"] = false
	if not item.has("can_combine"):
		item["can_combine"] = true
	if not item.has("can_give_to_npc"):
		item["can_give_to_npc"] = true
	if not item.has("can_be_lost"):
		item["can_be_lost"] = true
	if not item.has("recoverable_after_loss"):
		item["recoverable_after_loss"] = true
	if not item.has("properties") or typeof(item["properties"]) != TYPE_DICTIONARY:
		item["properties"] = {}
	var props: Dictionary = item["properties"]
	if not props.has("emits_light"):
		props["emits_light"] = false
	if not props.has("light_strength"):
		props["light_strength"] = 0
	if not props.has("emits_heat"):
		props["emits_heat"] = false
	if not props.has("has_limited_charge"):
		props["has_limited_charge"] = false
	if not props.has("charge"):
		props["charge"] = 0
	if not props.has("max_charge"):
		props["max_charge"] = 100
	if not props.has("charge_cost_per_use"):
		props["charge_cost_per_use"] = 10
	if not props.has("rechargeable"):
		props["rechargeable"] = false
	if not props.has("recharge_condition"):
		props["recharge_condition"] = ""
	if not props.has("active_by_default"):
		props["active_by_default"] = false
	return item


static func create_item_in_bundle(bundle: Dictionary, item_name: String, room_id: String = "") -> Dictionary:
	var items := get_items(bundle)
	var clean := item_name.strip_edges()
	if clean.is_empty():
		clean = "Gegenstand %d" % (items.size() + 1)

	var target_room := room_id
	if target_room.is_empty():
		var rooms: Dictionary = bundle.get("rooms", {})
		if not rooms.is_empty():
			target_room = str(rooms.keys()[0])

	var item := {
		"id": IdGenerator.generate("item", clean),
		"name": clean,
		"icon": "",
		"scene_image": "",
		"description": "",
		"initial_location": {
			"type": "room",
			"room_id": target_room,
			"position": [360, 500],
			"npc_id": "",
		},
		"initial_state": "in_room",
		"hidden_by_default": false,
		"reveal_requirements": {
			"min_light_level": 0,
			"required_flag": "",
			"covered_by_object_id": "",
		},
		"reusable": true,
		"consume_on_use": false,
		"keep_in_inventory": false,
		"can_combine": true,
		"can_give_to_npc": true,
		"can_be_lost": true,
		"recoverable_after_loss": true,
		"properties": {
			"emits_light": false,
			"light_strength": 0,
			"emits_heat": false,
			"has_limited_charge": false,
			"charge": 0,
			"max_charge": 100,
			"charge_cost_per_use": 10,
			"rechargeable": false,
			"recharge_condition": "",
			"active_by_default": false,
		},
	}
	items.append(item)
	return item


static func find_item(bundle: Dictionary, item_id: String) -> Dictionary:
	for item in get_items(bundle):
		if str(item.get("id", "")) == item_id:
			return item
	return {}


static func delete_item_from_bundle(bundle: Dictionary, item_id: String) -> bool:
	var items := get_items(bundle)
	for i in range(items.size()):
		if str(items[i].get("id", "")) == item_id:
			items.remove_at(i)
			return true
	return false


static func add_combination(
	bundle: Dictionary,
	item_a_id: String,
	item_b_id: String,
	result_item_id: String,
	consume_a: bool = true,
	consume_b: bool = true,
	success_text: String = "Die Gegenstände wurden erfolgreich kombiniert!"
) -> Dictionary:
	var combos := get_combinations(bundle)
	var combo := {
		"id": IdGenerator.generate("combo", "kombination"),
		"item_a_id": item_a_id,
		"item_b_id": item_b_id,
		"result_item_id": result_item_id,
		"consume_a": consume_a,
		"consume_b": consume_b,
		"success_text": success_text,
	}
	combos.append(combo)
	return combo


static func remove_combination(bundle: Dictionary, combo_id: String) -> bool:
	var combos := get_combinations(bundle)
	for i in range(combos.size()):
		if str(combos[i].get("id", "")) == combo_id:
			combos.remove_at(i)
			return true
	return false
