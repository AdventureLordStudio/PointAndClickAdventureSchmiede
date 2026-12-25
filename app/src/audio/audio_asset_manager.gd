class_name AudioAssetManager
extends RefCounted

## Audio-, Sprachdatei- & Stimmenprofil-Verwaltung (Stufe 9).
## - Lädt externe WAV-, OGG- und MP3-Dateien direkt aus dem Projektordner
## - Synchronisiert Textanzeigedauer optional automatisch an die Sprachdatei-Länge
## - Verwaltet erweiterbare Geräusch-/Musik-Bibliothek & benutzerdefinierte Stimmenprofile
##   (ohne Neukompilieren, kompatibel mit v1.0 Sprachdateien & v2.0 Sprach-Generator)

const SUPPORTED_EXTENSIONS := ["wav", "ogg", "mp3"]
const VOICE_CATEGORIES := [
	{"id": "male", "label": "Männlich"},
	{"id": "female", "label": "Weiblich"},
	{"id": "alien", "label": "Außerirdisch / Sci-Fi"},
	{"id": "horror", "label": "Horror / Grusel"},
	{"id": "fantasy", "label": "Fantasy / Wesen"},
	{"id": "wizard", "label": "Zauberer"},
	{"id": "witch", "label": "Hexe"},
	{"id": "ultra_deep", "label": "Extrem tief"},
	{"id": "very_high", "label": "Sehr hoch"},
	{"id": "custom", "label": "Eigene Kategorie"},
]


static func ensure_audio_library(bundle: Dictionary) -> Dictionary:
	if not bundle.has("audio_library") or typeof(bundle["audio_library"]) != TYPE_DICTIONARY:
		bundle["audio_library"] = AudioCatalogSchema.create_default_project_audio_library()
	var lib: Dictionary = bundle["audio_library"]
	if not lib.has("entries") or typeof(lib["entries"]) != TYPE_ARRAY:
		lib["entries"] = []
	return lib


static func get_entries(bundle: Dictionary) -> Array:
	return ensure_audio_library(bundle)["entries"]


static func find_entry(bundle: Dictionary, entry_id: String) -> Dictionary:
	for e in get_entries(bundle):
		if typeof(e) == TYPE_DICTIONARY and str(e.get("id", "")) == entry_id:
			return e
	return {}


static func load_audio_stream(abs_path: String) -> Dictionary:
	## Lädt WAV, OGG oder MP3 von Festplatte und gibt AudioStream + exakte Länge in Sekunden zurück.
	if abs_path.is_empty() or not FileAccess.file_exists(abs_path):
		return {"ok": false, "stream": null, "duration_sec": 0.0, "error": "Audiodatei nicht gefunden: %s" % abs_path}

	var ext := abs_path.get_extension().to_lower()
	if not SUPPORTED_EXTENSIONS.has(ext):
		return {"ok": false, "stream": null, "duration_sec": 0.0, "error": "Nicht unterstütztes Audioformat (.%s). Erlaubt: WAV, OGG, MP3." % ext}

	var stream: AudioStream = null
	match ext:
		"wav":
			stream = AudioStreamWAV.load_from_file(abs_path)
		"ogg":
			stream = AudioStreamOggVorbis.load_from_file(abs_path)
		"mp3":
			var bytes := FileAccess.get_file_as_bytes(abs_path)
			if bytes.is_empty():
				return {"ok": false, "stream": null, "duration_sec": 0.0, "error": "MP3-Datei ist leer."}
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			stream = mp3

	if stream == null:
		return {"ok": false, "stream": null, "duration_sec": 0.0, "error": "Audiodatei konnte nicht dekodiert werden: %s" % abs_path.get_file()}

	var length_sec: float = maxf(0.0, float(stream.get_length()))
	return {"ok": true, "stream": stream, "duration_sec": length_sec, "format": ext, "error": ""}


static func import_audio_file(
	bundle: Dictionary,
	source_path: String,
	category_id: String = "rascheln_suchen",
	custom_name: String = ""
) -> Dictionary:
	var project_dir := str(bundle.get("project_dir", "")).strip_edges()
	if project_dir.is_empty():
		return {"ok": false, "error": "Kein Projektordner geöffnet."}

	var check := load_audio_stream(source_path)
	if not check["ok"]:
		return check

	var ext := source_path.get_extension().to_lower()
	var subfolder := _folder_for_category(category_id)
	var dest_dir := project_dir.path_join(subfolder)
	DirAccess.make_dir_recursive_absolute(dest_dir)

	var base_name := custom_name.strip_edges()
	if base_name.is_empty():
		base_name = source_path.get_file().get_basename()
	var entry_id := IdGenerator.generate("aud", base_name)
	var dest_filename := "%s.%s" % [entry_id, ext]
	var dest_abs := dest_dir.path_join(dest_filename)
	var copy_err := DirAccess.copy_absolute(source_path, dest_abs)
	if copy_err != OK:
		return {"ok": false, "error": "Audiodatei konnte nicht ins Projekt kopiert werden."}

	var rel_path := subfolder.path_join(dest_filename)
	var entry := {
		"id": entry_id,
		"name": base_name,
		"category_id": category_id,
		"file": rel_path,
		"format": ext,
		"duration_sec": snappedf(float(check["duration_sec"]), 0.01),
	}
	get_entries(bundle).append(entry)
	return {"ok": true, "entry": entry, "stream": check["stream"], "error": ""}


static func delete_entry(bundle: Dictionary, entry_id: String) -> bool:
	var entries := get_entries(bundle)
	for i in range(entries.size()):
		if str(entries[i].get("id", "")) == entry_id:
			entries.remove_at(i)
			return true
	return false


static func compute_dialog_display_duration(
	line_info: Dictionary,
	project_dir: String,
	audio_settings: Dictionary,
	bundle: Dictionary = {}
) -> Dictionary:
	## Berechnet die sichtbare Anzeigedauer einer Dialogzeile:
	## - Wenn Sprachausgabe aktiv + Audiodatei vorhanden + Audio-Sync aktiv:
	##   Anzeigedauer folgt exakt der Audiodauer (+ 0,35 Sek. Lesepuffer).
	## - Ansonsten (reiner Textmodus oder manuelle Einstellung): feste Anzeigedauer.
	var default_dur := maxf(0.5, float(audio_settings.get("default_text_duration_sec", 3.5)))
	var manual_dur := float(line_info.get("duration_sec", default_dur))
	if manual_dur <= 0.0:
		manual_dur = default_dur

	var voice_enabled := bool(audio_settings.get("voice_enabled", false))
	var sync_to_voice := bool(audio_settings.get("sync_text_to_voice", true))
	var voice_rel := str(line_info.get("voice_audio_file", "")).strip_edges()

	if voice_enabled and not voice_rel.is_empty():
		var loaded: Dictionary
		if not bundle.is_empty() and bundle.get("package_reader", null) != null:
			loaded = GamePackage.load_audio_from_bundle(bundle, voice_rel)
		else:
			var abs_path := voice_rel if FileAccess.file_exists(voice_rel) else project_dir.path_join(voice_rel)
			loaded = load_audio_stream(abs_path)
		if loaded["ok"]:
			var audio_len := float(loaded["duration_sec"])
			if sync_to_voice and audio_len > 0.0:
				return {
					"duration_sec": maxf(0.8, snappedf(audio_len + 0.35, 0.01)),
					"synced_to_audio": true,
					"audio_duration_sec": snappedf(audio_len, 0.01),
					"stream": loaded["stream"],
				}
			return {
				"duration_sec": manual_dur,
				"synced_to_audio": false,
				"audio_duration_sec": snappedf(audio_len, 0.01),
				"stream": loaded["stream"],
			}

	return {
		"duration_sec": manual_dur,
		"synced_to_audio": false,
		"audio_duration_sec": 0.0,
		"stream": null,
	}


static func generate_wav_tone_file(
	abs_path: String,
	frequency_hz: float = 440.0,
	duration_sec: float = 0.5,
	sample_rate: int = 22050,
	amplitude: float = 0.45,
	noise_mix: float = 0.0
) -> bool:
	## Erzeugt eine echte unkomprimierte 16-Bit-Mono-PCM-WAV-Datei (für Basis-Geräusche & Tests).
	var sample_count := maxi(1, int(roundf(float(sample_rate) * maxf(0.05, duration_sec))))
	var data_bytes := sample_count * 2
	var buf := PackedByteArray()
	buf.resize(44 + data_bytes)

	# RIFF-Header
	_write_ascii(buf, 0, "RIFF")
	buf.encode_u32(4, 36 + data_bytes)
	_write_ascii(buf, 8, "WAVE")
	_write_ascii(buf, 12, "fmt ")
	buf.encode_u32(16, 16) # PCM chunk size
	buf.encode_u16(20, 1)  # PCM format
	buf.encode_u16(22, 1)  # Mono
	buf.encode_u32(24, sample_rate)
	buf.encode_u32(28, sample_rate * 2) # Byte rate
	buf.encode_u16(32, 2)  # Block align
	buf.encode_u16(34, 16) # Bits per sample
	_write_ascii(buf, 36, "data")
	buf.encode_u32(40, data_bytes)

	var rng := RandomNumberGenerator.new()
	rng.seed = int(frequency_hz * 100.0) + sample_count
	for i in range(sample_count):
		var t := float(i) / float(sample_rate)
		var env := minf(1.0, minf(t * 25.0, (duration_sec - t) * 12.0))
		var tone := sin(TAU * frequency_hz * t)
		var noise := rng.randf_range(-1.0, 1.0)
		var val := clampf((tone * (1.0 - noise_mix) + noise * noise_mix) * amplitude * maxf(0.0, env), -1.0, 1.0)
		buf.encode_s16(44 + i * 2, int(roundf(val * 32767.0)))

	DirAccess.make_dir_recursive_absolute(abs_path.get_base_dir())
	var f := FileAccess.open(abs_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(buf)
	f.close()
	return true


static func generate_starter_sfx_pack(bundle: Dictionary) -> Array[Dictionary]:
	## Erzeugt ein kleines, sofort abspielbares Basis-Geräuschpaket (WAV) direkt im Projektordner.
	var project_dir := str(bundle.get("project_dir", "")).strip_edges()
	var created: Array[Dictionary] = []
	if project_dir.is_empty():
		return created

	var specs := [
		{"id": "sfx_klick", "name": "Rätsel: Klick (Kristall richtig)", "cat": "raetsel_feedback", "freq": 880.0, "dur": 0.18, "noise": 0.1},
		{"id": "sfx_dummp", "name": "Rätsel: Dummp (falscher Sockel)", "cat": "raetsel_feedback", "freq": 135.0, "dur": 0.30, "noise": 0.25},
		{"id": "sfx_rummmms", "name": "Rätsel: RUMMMMS (Tor öffnet sich)", "cat": "raetsel_feedback", "freq": 68.0, "dur": 0.95, "noise": 0.55},
		{"id": "sfx_rascheln", "name": "Rascheln (Müllhaufen durchsuchen)", "cat": "rascheln_suchen", "freq": 320.0, "dur": 0.45, "noise": 0.85},
		{"id": "sfx_tuer_oeffnen", "name": "Tür / Mülltonne öffnen", "cat": "tueren_behaelter", "freq": 210.0, "dur": 0.40, "noise": 0.35},
		{"id": "sfx_schritte", "name": "Schritte auf Stein", "cat": "schritte", "freq": 180.0, "dur": 0.15, "noise": 0.6},
	]
	var sfx_dir := project_dir.path_join("audio/sfx")
	DirAccess.make_dir_recursive_absolute(sfx_dir)
	var entries := get_entries(bundle)
	for sp in specs:
		var rel := "audio/sfx/%s.wav" % str(sp["id"])
		var abs_path := project_dir.path_join(rel)
		if generate_wav_tone_file(abs_path, float(sp["freq"]), float(sp["dur"]), 22050, 0.45, float(sp["noise"])):
			var existing := find_entry(bundle, str(sp["id"]))
			if existing.is_empty():
				var entry := {
					"id": str(sp["id"]),
					"name": str(sp["name"]),
					"category_id": str(sp["cat"]),
					"file": rel,
					"format": "wav",
					"duration_sec": float(sp["dur"]),
				}
				entries.append(entry)
				created.append(entry)
			else:
				created.append(existing)
	return created


static func add_custom_voice_profile(
	bundle: Dictionary,
	profile_name: String,
	category: String = "fantasy",
	pitch_semitones: float = 0.0,
	speed: float = 1.0,
	description: String = "",
	effects: Array = []
) -> Dictionary:
	if not bundle.has("voice_profiles") or typeof(bundle["voice_profiles"]) != TYPE_DICTIONARY:
		bundle["voice_profiles"] = AudioCatalogSchema.create_default_project_voice_profiles()
	var container: Dictionary = bundle["voice_profiles"]
	if not container.has("custom_profiles") or typeof(container["custom_profiles"]) != TYPE_ARRAY:
		container["custom_profiles"] = []

	var clean_name := profile_name.strip_edges()
	if clean_name.is_empty():
		clean_name = "Eigenes Stimmenprofil"
	var profile := {
		"id": IdGenerator.generate("voice", clean_name),
		"name": clean_name,
		"category": category,
		"description": description.strip_edges(),
		"pitch_semitones": clampf(pitch_semitones, -18.0, 18.0),
		"speed": clampf(speed, 0.5, 2.0),
		"effects": effects.duplicate(),
		"generator_backend": "external_or_v2_tts",
	}
	container["custom_profiles"].append(profile)
	return profile


static func delete_custom_voice_profile(bundle: Dictionary, profile_id: String) -> bool:
	var list: Array = bundle.get("voice_profiles", {}).get("custom_profiles", [])
	for i in range(list.size()):
		if str(list[i].get("id", "")) == profile_id:
			list.remove_at(i)
			return true
	return false


static func _folder_for_category(category_id: String) -> String:
	if category_id == "voice":
		return "audio/voice"
	for cat in AudioCatalogSchema.load_default_audio_categories():
		if str(cat.get("id", "")) == category_id:
			return str(cat.get("folder", "audio/sfx"))
	return "audio/sfx"


static func _write_ascii(buf: PackedByteArray, offset: int, text: String) -> void:
	var ascii := text.to_ascii_buffer()
	for i in range(ascii.size()):
		buf[offset + i] = ascii[i]


static func get_audio_volumes(bundle: Dictionary) -> Dictionary:
	var asets: Dictionary = bundle.get("config", {}).get("audio_settings", {})
	return {
		"music_volume": clampf(float(asets.get("music_volume", 0.8)), 0.0, 1.0),
		"voice_volume": clampf(float(asets.get("voice_volume", 1.0)), 0.0, 1.0),
		"sfx_volume": clampf(float(asets.get("sfx_volume", 0.9)), 0.0, 1.0),
	}


static func set_audio_volumes(bundle: Dictionary, music_vol: float, voice_vol: float, sfx_vol: float) -> void:
	var asets: Dictionary = bundle["config"]["audio_settings"]
	asets["music_volume"] = clampf(music_vol, 0.0, 1.0)
	asets["voice_volume"] = clampf(voice_vol, 0.0, 1.0)
	asets["sfx_volume"] = clampf(sfx_vol, 0.0, 1.0)


static func linear_volume_to_db(vol: float) -> float:
	var clamped := clampf(vol, 0.0, 1.0)
	if clamped <= 0.001:
		return -80.0
	return linear_to_db(clamped)


static func resolve_music_id_for_phase(
	bundle: Dictionary,
	phase: String,
	chapter_id: String = "",
	room_id: String = ""
) -> String:
	## Ermittelt die passende Musik für Titelbildschirm (vor dem Prolog!), Prolog,
	## Epilog und laufendes Spiel (Raum-Musik vor Kapitel-Musik).
	var asets: Dictionary = bundle.get("config", {}).get("audio_settings", {})
	if phase == "title":
		return str(asets.get("title_music_id", "")).strip_edges()
	var chapter := ChapterDocument.find_chapter(bundle, chapter_id) if not chapter_id.is_empty() else {}
	if phase == "prolog":
		var prolog_cut_id := str(chapter.get("prolog_cutscene_id", "")).strip_edges()
		if not prolog_cut_id.is_empty():
			var cut := CutsceneDocument.find_cutscene(bundle, prolog_cut_id)
			var cut_music := str(cut.get("music_id", "")).strip_edges()
			if not cut_music.is_empty():
				return cut_music
		var proj_prolog := str(asets.get("prolog_music_id", "")).strip_edges()
		if not proj_prolog.is_empty():
			return proj_prolog
		return str(chapter.get("music_id", "")).strip_edges()
	if phase == "epilog":
		var ep_cut_id := str(chapter.get("epilog_cutscene_id", "")).strip_edges()
		if not ep_cut_id.is_empty():
			var ecut := CutsceneDocument.find_cutscene(bundle, ep_cut_id)
			var em := str(ecut.get("music_id", "")).strip_edges()
			if not em.is_empty():
				return em
		return str(chapter.get("music_id", "")).strip_edges()
	var room: Dictionary = bundle.get("rooms", {}).get(room_id, {})
	var room_music := str(room.get("default_music_id", "")).strip_edges()
	if not room_music.is_empty():
		return room_music
	return str(chapter.get("music_id", "")).strip_edges()

