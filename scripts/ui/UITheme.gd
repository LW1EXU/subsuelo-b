class_name UITheme
extends RefCounted
## Reusable somber pixel-art bureaucratic UI palette and StyleBoxFlat factory
## for Proyecto Archivo (v0.1.0-alpha, MIT).

# Damp basement & gunmetal palette
const BG_VOID: Color = Color(0.055, 0.058, 0.055, 1.0)
const BG_PANEL: Color = Color(0.118, 0.124, 0.118, 1.0)
const BG_PANEL_DARK: Color = Color(0.082, 0.086, 0.082, 1.0)
const BG_PANEL_ALT: Color = Color(0.152, 0.156, 0.146, 1.0)
const BG_TICKER: Color = Color(0.072, 0.068, 0.058, 1.0)

# Hard pixel borders & warm brass accents
const BORDER_DARK: Color = Color(0.032, 0.034, 0.032, 1.0)
const BORDER_MID: Color = Color(0.28, 0.29, 0.26, 1.0)
const BORDER_LIGHT: Color = Color(0.45, 0.43, 0.36, 1.0)
const BORDER_WARM: Color = Color(0.68, 0.52, 0.27, 1.0)

# Archival paper & newsprint tones
const PARCHMENT: Color = Color(0.90, 0.86, 0.76, 1.0)
const PARCHMENT_BACK: Color = Color(0.82, 0.77, 0.67, 1.0)
const PARCHMENT_EDGE: Color = Color(0.62, 0.56, 0.45, 1.0)
const PARCHMENT_INK: Color = Color(0.12, 0.11, 0.09, 1.0)
const PARCHMENT_MUTED: Color = Color(0.36, 0.33, 0.27, 1.0)

const NEWS_ELITE_BG: Color = Color(0.91, 0.90, 0.87, 1.0)
const NEWS_ELITE_BORDER: Color = Color(0.55, 0.58, 0.62, 1.0)
const NEWS_WORKER_BG: Color = Color(0.84, 0.79, 0.69, 1.0)
const NEWS_WORKER_BORDER: Color = Color(0.49, 0.38, 0.26, 1.0)

# Typography colors
const TEXT_LIGHT: Color = Color(0.90, 0.88, 0.82, 1.0)
const TEXT_MUTED: Color = Color(0.62, 0.61, 0.55, 1.0)
const ACCENT_AMBER: Color = Color(0.90, 0.70, 0.30, 1.0)
const ACCENT_CREAM: Color = Color(0.95, 0.90, 0.78, 1.0)

# Bureaucratic stamp & status colors
const STAMP_GREEN: Color = Color(0.14, 0.43, 0.24, 1.0)
const STAMP_GREEN_HOVER: Color = Color(0.19, 0.54, 0.30, 1.0)
const STAMP_GREEN_LIGHT: Color = Color(0.38, 0.82, 0.50, 1.0)

const STAMP_BLUE: Color = Color(0.18, 0.33, 0.47, 1.0)
const STAMP_BLUE_HOVER: Color = Color(0.24, 0.43, 0.60, 1.0)
const STAMP_BLUE_LIGHT: Color = Color(0.48, 0.74, 0.94, 1.0)

const STAMP_RED: Color = Color(0.54, 0.15, 0.15, 1.0)
const STAMP_RED_HOVER: Color = Color(0.68, 0.20, 0.19, 1.0)
const STAMP_RED_LIGHT: Color = Color(0.94, 0.45, 0.42, 1.0)

const BRIBE_BG: Color = Color(0.92, 0.87, 0.74, 1.0)
const BRIBE_BORDER: Color = Color(0.58, 0.16, 0.14, 1.0)


static func make_box(
	bg: Color,
	border: Color = BORDER_MID,
	border_w: int = 2,
	pad_x: int = 8,
	pad_y: int = 6,
	shadow_px: int = 0
) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w
	sb.content_margin_left = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_right = pad_x
	sb.content_margin_bottom = pad_y
	sb.anti_aliasing = false
	if shadow_px > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sb.shadow_size = shadow_px
		sb.shadow_offset = Vector2(float(shadow_px), float(shadow_px))
	return sb


static func style_panel(
	panel: PanelContainer,
	bg: Color = BG_PANEL,
	border: Color = BORDER_MID,
	border_w: int = 2,
	pad_x: int = 8,
	pad_y: int = 6,
	shadow_px: int = 0
) -> void:
	panel.add_theme_stylebox_override("panel", make_box(bg, border, border_w, pad_x, pad_y, shadow_px))


static func style_button(
	btn: Button,
	bg: Color = BG_PANEL_ALT,
	hover_bg: Color = Color(0.22, 0.23, 0.21, 1.0),
	border: Color = BORDER_LIGHT,
	font_color: Color = TEXT_LIGHT,
	font_size: int = 14,
	pad_x: int = 12,
	pad_y: int = 7
) -> void:
	var normal: StyleBoxFlat = make_box(bg, border, 2, pad_x, pad_y, 0)
	var hover: StyleBoxFlat = make_box(hover_bg, ACCENT_AMBER, 2, pad_x, pad_y, 0)
	var pressed: StyleBoxFlat = make_box(bg.darkened(0.22), BORDER_DARK, 2, pad_x, pad_y, 0)
	var disabled: StyleBoxFlat = make_box(BG_PANEL_DARK, BORDER_MID.darkened(0.35), 2, pad_x, pad_y, 0)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)

	btn.add_theme_color_override("font_color", font_color)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", ACCENT_CREAM)
	btn.add_theme_color_override("font_disabled_color", TEXT_MUTED.darkened(0.35))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_label(lbl: Label, size: int = 14, color: Color = TEXT_LIGHT) -> void:
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)


static func style_richtext(rtl: RichTextLabel, size: int = 14, color: Color = TEXT_LIGHT) -> void:
	rtl.add_theme_font_size_override("normal_font_size", size)
	rtl.add_theme_font_size_override("bold_font_size", size)
	rtl.add_theme_font_size_override("italics_font_size", size)
	rtl.add_theme_color_override("default_color", color)


static func make_separator(color: Color = BORDER_MID, thickness: int = 2) -> ColorRect:
	var sep: ColorRect = ColorRect.new()
	sep.color = color
	sep.custom_minimum_size = Vector2(0, thickness)
	sep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return sep


static func get_action_color(action: String) -> Color:
	match action.to_lower():
		"exhibit", "exhibir":
			return STAMP_GREEN_LIGHT
		"destroy", "destruir":
			return STAMP_RED_LIGHT
		_:
			return STAMP_BLUE_LIGHT


static func get_health_color(health: int) -> Color:
	match clampi(health, 0, 3):
		0:
			return STAMP_RED_LIGHT
		1:
			return ACCENT_AMBER
		2:
			return STAMP_BLUE_LIGHT
		_:
			return STAMP_GREEN_LIGHT
