class_name FontLivePreviewHelper
extends RefCounted

## Verbindet ein Schrift-Auswahlfeld (OptionButton) mit einer echten Live-Vorschau:
## - Maus über einen Eintrag im geöffneten Menü -> sofortige Live-Vorschau (id_focused)
## - Pfeiltasten Hoch/Runter im geöffneten Menü -> sofortige Live-Vorschau (id_focused)
## - Pfeiltasten Hoch/Runter auf dem fokussierten Feld -> sofortige Auswahl + Vorschau
## - Menü ohne Klick schließen (z. B. Esc) -> sauberes Zurücksetzen auf die gewählte Schrift


static func bind(opt: OptionButton, on_preview_font_id: Callable, on_restore_committed: Callable) -> void:
	if opt == null or not is_instance_valid(opt):
		return
	if opt.has_meta("_font_live_preview_bound"):
		return
	opt.set_meta("_font_live_preview_bound", true)

	var popup: PopupMenu = opt.get_popup()
	if popup != null:
		popup.id_focused.connect(func(item_id: int) -> void:
			if not is_instance_valid(opt):
				return
			var idx := opt.get_item_index(item_id)
			if idx < 0 or idx >= opt.item_count:
				return
			var fid := str(opt.get_item_metadata(idx))
			if on_preview_font_id.is_valid():
				on_preview_font_id.call(fid, idx)
		)
		popup.popup_hide.connect(func() -> void:
			if not is_instance_valid(opt):
				return
			if on_restore_committed.is_valid():
				on_restore_committed.call_deferred()
		)

	opt.gui_input.connect(func(ev: InputEvent) -> void:
		if not (ev is InputEventKey):
			return
		var kev := ev as InputEventKey
		if not kev.pressed or kev.echo:
			return
		if opt.item_count <= 1:
			return
		var delta := 0
		if kev.keycode == KEY_DOWN:
			delta = 1
		elif kev.keycode == KEY_UP:
			delta = -1
		if delta == 0:
			return
		var cur := opt.selected if opt.selected >= 0 else 0
		var next_idx := clampi(cur + delta, 0, opt.item_count - 1)
		if next_idx != cur:
			opt.select(next_idx)
			opt.item_selected.emit(next_idx)
			var fid := str(opt.get_item_metadata(next_idx))
			if on_preview_font_id.is_valid():
				on_preview_font_id.call(fid, next_idx)
		opt.accept_event()
	)


static func apply_font_to_control(ctrl: Control, font_id: String, bundle: Dictionary, fallback_font_id: String = "") -> Font:
	if ctrl == null or not is_instance_valid(ctrl):
		return null
	var eff_id := font_id.strip_edges()
	if eff_id.is_empty():
		eff_id = fallback_font_id.strip_edges()
	var loaded: Font = FontManager.load_font(eff_id, bundle) if not eff_id.is_empty() else null
	if loaded != null:
		ctrl.add_theme_font_override("font", loaded)
		if ctrl is RichTextLabel:
			ctrl.add_theme_font_override("normal_font", loaded)
	else:
		ctrl.remove_theme_font_override("font")
		if ctrl is RichTextLabel:
			ctrl.remove_theme_font_override("normal_font")
	return loaded


static func simulate_hover_or_arrow_focus(opt: OptionButton, item_index: int) -> String:
	if opt == null or item_index < 0 or item_index >= opt.item_count:
		return ""
	var popup := opt.get_popup()
	if popup != null:
		var iid := opt.get_item_id(item_index)
		popup.id_focused.emit(iid)
	return str(opt.get_item_metadata(item_index))
