class_name DialogDocument
extends RefCounted

## Reine Datenlogik für den grafischen Dialogeditor (Stufe 5).
## Unterstützt Sprecher-Farben, Blickrichtungen (eigene + weitere Figuren),
## Anzeigeart (Sprechblase / Textzeile), Wiederholungsmodi, optionale Sprachdateien
## und nachgelagerte Ereignis-Aktionen.

const REPEAT_MODES := [
	{"id": "always_same", "label": "Immer alle Zeilen gleich abspielen"},
	{"id": "sequence_clamp", "label": "Bei Wiederholung je 1 Zeile weiter (letzte wiederholen)"},
	{"id": "sequence_cycle", "label": "Bei Wiederholung je 1 Zeile weiter (danach von vorn)"},
]

const DISPLAY_MODES := [
	{"id": "speech_bubble", "label": "Sprechblase über der Figur"},
	{"id": "text_label", "label": "Textzeile / Label an fester Position (auch beim Gehen)"},
]

const FACING_MODES := [
	{"id": "keep", "label": "Blickrichtung beibehalten"},
	{"id": "front", "label": "Nach vorne schauen"},
	{"id": "back", "label": "Nach hinten schauen"},
	{"id": "left", "label": "Nach links schauen"},
	{"id": "right", "label": "Nach rechts schauen"},
	{"id": "look_at_target", "label": "Bestimmte Figur anschauen"},
]


static func get_dialogs(bundle: Dictionary) -> Array:
	if not bundle.has("dialogs") or typeof(bundle["dialogs"]) != TYPE_DICTIONARY:
		bundle["dialogs"] = ProjectSchema.create_empty_collection("dialogs")
	var list: Array = bundle["dialogs"].get("dialogs", [])
	for d in list:
		if typeof(d) == TYPE_DICTIONARY:
			ensure_dialog_defaults(d)
	return list


static func ensure_dialog_defaults(dialog: Dictionary) -> Dictionary:
	if not dialog.has("title"):
		dialog["title"] = "Neuer Dialog"
	if not dialog.has("repeat_mode"):
		dialog["repeat_mode"] = "always_same"
	if not dialog.has("nodes") or typeof(dialog["nodes"]) != TYPE_ARRAY:
		dialog["nodes"] = []
	for n in dialog["nodes"]:
		if typeof(n) == TYPE_DICTIONARY:
			ensure_node_defaults(n)
	return dialog


static func ensure_node_defaults(node: Dictionary) -> Dictionary:
	if not node.has("id"):
		node["id"] = IdGenerator.generate("node", "zeile")
	if not node.has("speaker_id"):
		node["speaker_id"] = ""
	if not node.has("text"):
		node["text"] = ""
	if not node.has("text_color_override"):
		node["text_color_override"] = ""
	if not node.has("font_id_override"):
		node["font_id_override"] = ""
	if not node.has("display_mode"):
		node["display_mode"] = "speech_bubble"
	if not node.has("label_position"):
		node["label_position"] = [512, 110]
	if not node.has("duration_sec"):
		node["duration_sec"] = 3.0
	if not node.has("auto_delay_before_sec"):
		node["auto_delay_before_sec"] = 0.0
	if not node.has("voice_audio_file"):
		node["voice_audio_file"] = ""
	if not node.has("sfx_id"):
		node["sfx_id"] = ""
	if not node.has("speaker_facing"):
		node["speaker_facing"] = "keep"
	if not node.has("facing_target_id"):
		node["facing_target_id"] = ""
	if not node.has("other_facings") or typeof(node["other_facings"]) != TYPE_ARRAY:
		node["other_facings"] = []
	if not node.has("animation"):
		node["animation"] = "talk"
	if not node.has("conditions") or typeof(node["conditions"]) != TYPE_ARRAY:
		node["conditions"] = []
	if not node.has("actions") or typeof(node["actions"]) != TYPE_ARRAY:
		node["actions"] = []
	return node


static func create_dialog_in_bundle(bundle: Dictionary, title: String, repeat_mode: String = "always_same") -> Dictionary:
	var list := get_dialogs(bundle)
	var clean := title.strip_edges()
	if clean.is_empty():
		clean = "Dialog %d" % (list.size() + 1)
	var dlg := {
		"id": IdGenerator.generate("dlg", clean),
		"title": clean,
		"repeat_mode": repeat_mode,
		"nodes": [],
	}
	list.append(dlg)
	return dlg


static func find_dialog(bundle: Dictionary, dialog_id: String) -> Dictionary:
	for d in get_dialogs(bundle):
		if str(d.get("id", "")) == dialog_id:
			return d
	return {}


static func delete_dialog_from_bundle(bundle: Dictionary, dialog_id: String) -> bool:
	var list := get_dialogs(bundle)
	for i in range(list.size()):
		if str(list[i].get("id", "")) == dialog_id:
			list.remove_at(i)
			return true
	return false


static func add_node(
	dialog: Dictionary,
	speaker_id: String,
	text: String,
	speaker_facing: String = "keep",
	facing_target_id: String = "",
	display_mode: String = "speech_bubble",
	duration_sec: float = 3.0
) -> Dictionary:
	ensure_dialog_defaults(dialog)
	var node := {
		"id": IdGenerator.generate("node", "zeile"),
		"speaker_id": speaker_id,
		"text": text,
		"text_color_override": "",
		"display_mode": display_mode,
		"label_position": [512, 110],
		"duration_sec": maxf(0.5, duration_sec),
		"auto_delay_before_sec": 0.0,
		"voice_audio_file": "",
		"sfx_id": "",
		"speaker_facing": speaker_facing,
		"facing_target_id": facing_target_id,
		"other_facings": [],
		"animation": "talk",
		"conditions": [],
		"actions": [],
	}
	dialog["nodes"].append(node)
	return node


static func remove_node(dialog: Dictionary, index: int) -> bool:
	var nodes: Array = dialog.get("nodes", [])
	if index < 0 or index >= nodes.size():
		return false
	nodes.remove_at(index)
	return true


static func move_node(dialog: Dictionary, index: int, delta: int) -> bool:
	var nodes: Array = dialog.get("nodes", [])
	var target := index + delta
	if index < 0 or index >= nodes.size() or target < 0 or target >= nodes.size():
		return false
	var item = nodes[index]
	nodes.remove_at(index)
	nodes.insert(target, item)
	return true
