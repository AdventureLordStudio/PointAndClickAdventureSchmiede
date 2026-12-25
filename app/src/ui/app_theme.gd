class_name AppTheme
extends RefCounted

const COLOR_BG := Color("#151922")
const COLOR_SURFACE := Color("#1E2430")
const COLOR_CARD := Color("#252D3D")
const COLOR_CARD_BORDER := Color("#37435A")
const COLOR_ACCENT := Color("#F59E0B")
const COLOR_ACCENT_HOVER := Color("#FBBF24")
const COLOR_ACCENT_TEXT := Color("#111827")
const COLOR_TEXT := Color("#F3F4F6")
const COLOR_MUTED := Color("#A5B4C7")
const COLOR_SUCCESS := Color("#34D399")
const COLOR_ERROR := Color("#F87171")


static func build_theme(font_size: int = 15, custom_font: Font = null) -> Theme:
	var theme := Theme.new()
	theme.default_font_size = clampi(font_size, 12, 24)
	if custom_font != null:
		theme.default_font = custom_font

	var panel_box := _make_box(COLOR_SURFACE, COLOR_CARD_BORDER, 1, 8, 12, 12)
	theme.set_stylebox("panel", "PanelContainer", panel_box)

	var btn_normal := _make_box(COLOR_CARD, COLOR_CARD_BORDER, 1, 8, 14, 9)
	var btn_hover := _make_box(Color("#303B50"), COLOR_ACCENT, 1, 8, 14, 9)
	var btn_pressed := _make_box(Color("#202838"), COLOR_ACCENT, 2, 8, 14, 9)
	var btn_disabled := _make_box(Color("#1A1F2B"), Color("#273043"), 1, 8, 14, 9)

	for ctrl in ["Button", "OptionButton", "MenuButton"]:
		theme.set_stylebox("normal", ctrl, btn_normal)
		theme.set_stylebox("hover", ctrl, btn_hover)
		theme.set_stylebox("pressed", ctrl, btn_pressed)
		theme.set_stylebox("focus", ctrl, btn_hover)
		theme.set_stylebox("disabled", ctrl, btn_disabled)
		theme.set_color("font_color", ctrl, COLOR_TEXT)
		theme.set_color("font_hover_color", ctrl, COLOR_TEXT)
		theme.set_color("font_pressed_color", ctrl, COLOR_ACCENT_HOVER)
		theme.set_color("font_disabled_color", ctrl, Color("#6B7280"))

	var input_normal := _make_box(Color("#121620"), COLOR_CARD_BORDER, 1, 6, 10, 8)
	var input_focus := _make_box(Color("#121620"), COLOR_ACCENT, 2, 6, 10, 8)
	for input_ctrl in ["LineEdit", "TextEdit"]:
		theme.set_stylebox("normal", input_ctrl, input_normal)
		theme.set_stylebox("focus", input_ctrl, input_focus)
		theme.set_color("font_color", input_ctrl, COLOR_TEXT)
		theme.set_color("font_placeholder_color", input_ctrl, Color("#7D8A9E"))

	theme.set_color("font_color", "Label", COLOR_TEXT)
	theme.set_color("font_color", "CheckBox", COLOR_TEXT)
	theme.set_color("font_color", "CheckButton", COLOR_TEXT)

	var popup_box := _make_box(Color("#1B212E"), COLOR_CARD_BORDER, 1, 8, 8, 8)
	theme.set_stylebox("panel", "PopupMenu", popup_box)
	theme.set_color("font_color", "PopupMenu", COLOR_TEXT)
	return theme


static func style_primary_button(button: Button) -> void:
	button.add_theme_stylebox_override("normal", _make_box(COLOR_ACCENT, COLOR_ACCENT_HOVER, 1, 8, 18, 10))
	button.add_theme_stylebox_override("hover", _make_box(COLOR_ACCENT_HOVER, COLOR_ACCENT_HOVER, 1, 8, 18, 10))
	button.add_theme_stylebox_override("pressed", _make_box(Color("#D97706"), COLOR_ACCENT, 1, 8, 18, 10))
	button.add_theme_color_override("font_color", COLOR_ACCENT_TEXT)
	button.add_theme_color_override("font_hover_color", COLOR_ACCENT_TEXT)
	button.add_theme_color_override("font_pressed_color", COLOR_ACCENT_TEXT)


static func style_card_panel(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", _make_box(COLOR_CARD, COLOR_CARD_BORDER, 1, 10, 18, 16))


static func _make_box(
	bg: Color,
	border: Color,
	border_width: int,
	radius: int,
	pad_x: int,
	pad_y: int
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_width)
	box.set_corner_radius_all(radius)
	box.content_margin_left = pad_x
	box.content_margin_right = pad_x
	box.content_margin_top = pad_y
	box.content_margin_bottom = pad_y
	return box
