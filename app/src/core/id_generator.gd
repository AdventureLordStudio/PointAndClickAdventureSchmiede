class_name IdGenerator
extends RefCounted

static var _counter: int = 0


static func slugify(text: String) -> String:
	var lowered := text.strip_edges().to_lower()
	lowered = lowered.replace("ä", "ae").replace("ö", "oe").replace("ü", "ue").replace("ß", "ss")
	var result := ""
	var last_underscore := false
	for i in range(lowered.length()):
		var ch := lowered[i]
		var code := ch.unicode_at(0)
		var is_alnum := (code >= 97 and code <= 122) or (code >= 48 and code <= 57)
		if is_alnum:
			result += ch
			last_underscore = false
		elif not last_underscore and not result.is_empty():
			result += "_"
			last_underscore = true
	result = result.trim_suffix("_")
	if result.is_empty():
		return "eintrag"
	return result.substr(0, 28)


static func generate(prefix: String, label: String = "") -> String:
	_counter += 1
	var slug := slugify(label) if not label.strip_edges().is_empty() else "neu"
	var unix_ms := int(Time.get_unix_time_from_system() * 1000.0)
	return "%s_%s_%d_%d" % [slugify(prefix), slug, unix_ms % 1000000, _counter]
