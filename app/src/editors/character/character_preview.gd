class_name CharacterPreview
extends Control

## Flüssige Live-Animationsvorschau für den Figuren- & Animationseditor.

signal frame_changed(current_idx: int, total_frames: int)

var project_dir: String = ""
var frame_paths: Array[String] = []
var frame_duration_sec: float = 0.125
var loop_enabled: bool = true
var is_playing: bool = true
var current_frame_index: int = 0

var _elapsed: float = 0.0
var _textures: Array[Texture2D] = []


func _ready() -> void:
	clip_contents = true


func set_animation(proj_dir: String, raw_frames: Array, duration_ms: int, p_loop: bool) -> void:
	project_dir = proj_dir
	frame_duration_sec = maxf(0.02, float(duration_ms) / 1000.0)
	loop_enabled = p_loop
	frame_paths.clear()
	_textures.clear()
	for p in raw_frames:
		var rel := str(p)
		frame_paths.append(rel)
		var loaded := ImageAssetLoader.load_texture_any(project_dir.path_join(rel))
		_textures.append(loaded["texture"] if loaded["ok"] else null)
	current_frame_index = 0
	_elapsed = 0.0
	frame_changed.emit(current_frame_index, frame_paths.size())
	queue_redraw()


func step_frame(delta_idx: int) -> void:
	if frame_paths.is_empty():
		return
	is_playing = false
	current_frame_index = posmod(current_frame_index + delta_idx, frame_paths.size())
	frame_changed.emit(current_frame_index, frame_paths.size())
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or not is_playing or frame_paths.size() <= 1:
		return
	_elapsed += delta
	if _elapsed >= frame_duration_sec:
		var steps := int(floor(_elapsed / frame_duration_sec))
		_elapsed -= float(steps) * frame_duration_sec
		if loop_enabled:
			current_frame_index = (current_frame_index + steps) % frame_paths.size()
		else:
			current_frame_index = mini(current_frame_index + steps, frame_paths.size() - 1)
			if current_frame_index >= frame_paths.size() - 1:
				is_playing = false
		frame_changed.emit(current_frame_index, frame_paths.size())
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#111620"))
	# Dezentes Schachbrett im Zentrum
	var cell := 16.0
	var cols := int(ceil(size.x / cell))
	var rows := int(ceil(size.y / cell))
	for ry in range(rows):
		for rx in range(cols):
			var c := Color("#1E2432") if ((rx + ry) % 2 == 0) else Color("#171C28")
			draw_rect(Rect2(rx * cell, ry * cell, cell, cell), c)

	if frame_paths.is_empty():
		return

	var tex: Texture2D = _textures[clampi(current_frame_index, 0, _textures.size() - 1)]
	if tex == null:
		return
	var tex_size := tex.get_size()
	if tex_size.x <= 0 or tex_size.y <= 0:
		return
	var scale_fit := minf((size.x - 32.0) / tex_size.x, (size.y - 32.0) / tex_size.y)
	var draw_size := tex_size * clampf(scale_fit, 0.1, 4.0)
	var pos := (size - draw_size) * 0.5
	draw_texture_rect(tex, Rect2(pos, draw_size), false)
	# Boden-Fußlinie anzeigen
	var foot_y := pos.y + draw_size.y
	draw_line(Vector2(pos.x - 16, foot_y), Vector2(pos.x + draw_size.x + 16, foot_y), Color("#F59E0B"), 1.5)
