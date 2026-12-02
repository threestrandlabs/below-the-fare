class_name NoirTheme
extends RefCounted
## Builds a cohesive ink comic-noir Theme for HUD panels, buttons, and labels.

const BG_PANEL := Color("#16141ae6")
const BG_BUTTON := Color("#23202ae6")
const BG_BUTTON_HOVER := Color("#2f2b38f2")
const BG_BUTTON_PRESS := Color("#1a1820ff")
const BORDER_INK := Color("#4e4a59")
const ACCENT_ORANGE := Color("#e8792b")
const TEXT_LIGHT := Color("#efebe2")
const TEXT_MUTED := Color("#b4afa6")


static func create_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 20

	var panel_box := _make_box(BG_PANEL, BORDER_INK, 2, 0)
	theme.set_stylebox("panel", "PanelContainer", panel_box)

	var btn_normal := _make_box(BG_BUTTON, BORDER_INK, 2, 4)
	var btn_hover := _make_box(BG_BUTTON_HOVER, ACCENT_ORANGE, 2, 4)
	var btn_focus := _make_box(BG_BUTTON_HOVER, ACCENT_ORANGE, 3, 4)
	var btn_pressed := _make_box(BG_BUTTON_PRESS, ACCENT_ORANGE, 2, 4)
	var btn_disabled := _make_box(Color("#19171ecc"), Color("#33303a"), 1, 4)

	theme.set_stylebox("normal", "Button", btn_normal)
	theme.set_stylebox("hover", "Button", btn_hover)
	theme.set_stylebox("focus", "Button", btn_focus)
	theme.set_stylebox("pressed", "Button", btn_pressed)
	theme.set_stylebox("disabled", "Button", btn_disabled)

	theme.set_color("font_color", "Button", TEXT_LIGHT)
	theme.set_color("font_hover_color", "Button", Color("#ffffff"))
	theme.set_color("font_focus_color", "Button", Color("#ffffff"))
	theme.set_color("font_pressed_color", "Button", ACCENT_ORANGE)
	theme.set_color("font_disabled_color", "Button", TEXT_MUTED)
	theme.set_font_size("font_size", "Button", 22)

	theme.set_color("font_color", "Label", TEXT_LIGHT)
	theme.set_font_size("font_size", "Label", 20)
	return theme


static func _make_box(bg: Color, border: Color, border_w: int, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = border
	box.set_border_width_all(border_w)
	box.set_corner_radius_all(radius)
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	return box
