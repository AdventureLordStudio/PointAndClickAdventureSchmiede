class_name StoryAudioMixer
extends Node

## 3 unabhängige Hintergrund-Audiospuren + Sprachausgabe (v2.0.5) für Prolog, Epilog & Zwischensequenzen:
## - Spur 1: Musik (Standard 65 %)
## - Spur 2: Umgebung (Standard 45 %)
## - Spur 3: Tier / Natur (Standard 45 %)
## - Sprachausgabe: 100 % klar im Vordergrund (MP3, OGG, WAV)

var track_players: Dictionary = {} # "music" | "ambient" | "nature" -> AudioStreamPlayer
var track_state: Dictionary = {}   # "music" | "ambient" | "nature" -> {playing, file, loop, volume_pct}
var voice_player: AudioStreamPlayer = null


func _ready() -> void:
	_ensure_players()


func _ensure_players() -> void:
	if voice_player != null:
		return
	for tid in StorySequenceDocument.AUDIO_TRACK_IDS:
		var p := AudioStreamPlayer.new()
		p.name = "Track_%s" % tid
		var def_vol: int = int(StorySequenceDocument.AUDIO_TRACK_META[tid]["default_volume_pct"])
		p.volume_db = StorySequenceDocument.percent_to_db(float(def_vol))
		add_child(p)
		p.finished.connect(_on_track_finished.bind(tid))
		track_players[tid] = p
		track_state[tid] = {"playing": false, "file": "", "loop": true, "volume_pct": def_vol}

	voice_player = AudioStreamPlayer.new()
	voice_player.name = "VoicePlayer"
	voice_player.volume_db = StorySequenceDocument.percent_to_db(100.0)
	add_child(voice_player)


func stop_all() -> void:
	_ensure_players()
	for tid in StorySequenceDocument.AUDIO_TRACK_IDS:
		var p: AudioStreamPlayer = track_players[tid]
		p.stop()
		p.stream = null
		var def_vol: int = int(StorySequenceDocument.AUDIO_TRACK_META[tid]["default_volume_pct"])
		track_state[tid] = {"playing": false, "file": "", "loop": true, "volume_pct": def_vol}
	voice_player.stop()
	voice_player.stream = null


func stop_voice() -> void:
	_ensure_players()
	voice_player.stop()


func apply_initial_track_state(bundle: Dictionary, initial_tracks: Dictionary) -> void:
	## Stellt alle 3 Spuren exakt wieder her (z. B. beim „Ab gewähltem Schritt testen“!).
	_ensure_players()
	stop_all()
	for tid in StorySequenceDocument.AUDIO_TRACK_IDS:
		if not initial_tracks.has(tid) or typeof(initial_tracks[tid]) != TYPE_DICTIONARY:
			continue
		var st: Dictionary = initial_tracks[tid]
		var fpath := str(st.get("file", "")).strip_edges()
		var vol := int(st.get("volume_pct", StorySequenceDocument.AUDIO_TRACK_META[tid]["default_volume_pct"]))
		var lp := bool(st.get("loop", true))
		if bool(st.get("playing", false)) and not fpath.is_empty():
			_start_track(bundle, tid, fpath, lp, vol)


func apply_step_audio(bundle: Dictionary, step_data: Dictionary) -> void:
	## Wendet erst die Hauptschritt-Spuren (wenn erster Unterschritt), dann die Unterschritt-Spuren
	## und schließlich die Sprachausgabe im Vordergrund an.
	_ensure_players()
	if bool(step_data.get("is_first_in_main", false)):
		_apply_track_commands(bundle, step_data.get("main_audio_tracks", {}))
	_apply_track_commands(bundle, step_data.get("sub_audio_tracks", {}))

	# Sprachausgabe (100 % Vordergrund)
	voice_player.stop()
	var vf := str(step_data.get("voice_file", step_data.get("audio_file", ""))).strip_edges()
	var vvol := clampi(int(step_data.get("voice_volume_pct", 100)), 0, 150)
	play_voice_clip(bundle, vf, vvol)


func play_voice_clip(bundle: Dictionary, rel_or_abs: String, volume_pct: int = 100) -> void:
	_ensure_players()
	voice_player.stop()
	var vf := rel_or_abs.strip_edges()
	voice_player.volume_db = StorySequenceDocument.percent_to_db(float(clampi(volume_pct, 0, 150)))
	if vf.is_empty():
		return
	var loaded := _load_audio_stream(bundle, vf)
	if loaded != null:
		voice_player.stream = loaded
		voice_player.play()


func _apply_track_commands(bundle: Dictionary, tracks_cmd: Dictionary) -> void:
	for tid in StorySequenceDocument.AUDIO_TRACK_IDS:
		if not tracks_cmd.has(tid) or typeof(tracks_cmd[tid]) != TYPE_DICTIONARY:
			continue
		var cmd: Dictionary = tracks_cmd[tid]
		var act := str(cmd.get("action", "keep"))
		var def_vol: int = int(StorySequenceDocument.AUDIO_TRACK_META[tid]["default_volume_pct"])
		var vol := clampi(int(cmd.get("volume_pct", def_vol)), 0, 150)
		if act == "stop":
			var p: AudioStreamPlayer = track_players[tid]
			p.stop()
			p.stream = null
			track_state[tid] = {"playing": false, "file": "", "loop": false, "volume_pct": vol}
		elif act == "start_loop" or act == "start_once":
			var fpath := str(cmd.get("file", "")).strip_edges()
			if not fpath.is_empty():
				_start_track(bundle, tid, fpath, act == "start_loop", vol)
		elif act == "keep":
			# Nur Lautstärke live nachführen, falls Spur läuft
			if bool(track_state[tid].get("playing", false)):
				var p2: AudioStreamPlayer = track_players[tid]
				p2.volume_db = StorySequenceDocument.percent_to_db(float(vol))
				track_state[tid]["volume_pct"] = vol


func _start_track(bundle: Dictionary, tid: String, rel_or_abs_path: String, loop_flag: bool, volume_pct: int) -> void:
	var p: AudioStreamPlayer = track_players[tid]
	var cur: Dictionary = track_state[tid]
	p.volume_db = StorySequenceDocument.percent_to_db(float(volume_pct))
	# Wenn dieselbe Datei bereits läuft, nicht unnötig neu von 0:00 starten!
	if bool(cur.get("playing", false)) and str(cur.get("file", "")) == rel_or_abs_path and p.playing:
		cur["loop"] = loop_flag
		cur["volume_pct"] = volume_pct
		_apply_stream_loop_flag(p.stream, loop_flag)
		return
	var stream := _load_audio_stream(bundle, rel_or_abs_path)
	if stream == null:
		track_state[tid] = {"playing": true, "file": rel_or_abs_path, "loop": loop_flag, "volume_pct": volume_pct}
		return
	_apply_stream_loop_flag(stream, loop_flag)
	p.stream = stream
	p.play()
	track_state[tid] = {"playing": true, "file": rel_or_abs_path, "loop": loop_flag, "volume_pct": volume_pct}


func _load_audio_stream(bundle: Dictionary, rel_or_abs: String) -> AudioStream:
	var loaded := GamePackage.load_audio_from_bundle(bundle, rel_or_abs)
	if bool(loaded.get("ok", false)) and loaded.get("stream", null) != null:
		return loaded["stream"]
	if FileAccess.file_exists(rel_or_abs):
		var direct := AudioAssetManager.load_audio_stream(rel_or_abs)
		if bool(direct.get("ok", false)):
			return direct.get("stream", null)
	return null


func _apply_stream_loop_flag(stream: AudioStream, loop_flag: bool) -> void:
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = loop_flag
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = loop_flag
	elif stream is AudioStreamWAV:
		(stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD if loop_flag else AudioStreamWAV.LOOP_DISABLED


func _on_track_finished(tid: String) -> void:
	if not track_state.has(tid):
		return
	var st: Dictionary = track_state[tid]
	if bool(st.get("playing", false)) and bool(st.get("loop", false)):
		var p: AudioStreamPlayer = track_players[tid]
		if p.stream != null:
			p.play()
	else:
		st["playing"] = false
