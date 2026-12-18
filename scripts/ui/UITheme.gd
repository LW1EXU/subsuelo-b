class_name UITheme
extends RefCounted
## Strict Endesga 32 pixel-art UI palette and StyleBox factory for Subsuelo B (v0.2.0-alpha, MIT).
## Logical resolution: 480x270 (integer scaled). Zero #000000 pure black; all colors from docs/palette.json.

# ==============================================================================
# CANONICAL ENDESGA 32 PALETTE (32 exact colors from docs/palette.json)
# ==============================================================================

# 1. Shadows & Sel-Out
const ABYSSAL_INK: Color = Color("#181425")
const MIDNIGHT_SLATE: Color = Color("#262b44")
const PLUM_UMBER: Color = Color("#3e2731")

# 2. Woods, Skins & Archival Paper
const MAHOGANY_SHADOW: Color = Color("#733e39")
const WALNUT_MID: Color = Color("#b86f50")
const CARDBOARD_TAUPE: Color = Color("#c28569")
const OCHRE_SAND: Color = Color("#e4a672")
const AGED_PARCHMENT_MID: Color = Color("#e8b796")
const ARCHIVAL_PAPER: Color = Color("#ead4aa")
const RUST_SIENNA: Color = Color("#be4a2f")
const TERRACOTTA_LIGHT: Color = Color("#d77643")

# 3. Metals, Concrete & Cool Slates
const CABINET_INDIGO: Color = Color("#3a4466")
const GUNMETAL_MID: Color = Color("#5a6988")
const STEEL_LIGHT: Color = Color("#8b9bb4")
const COLD_SILVER: Color = Color("#c0cbdc")
const SPECULAR_WHITE: Color = Color("#ffffff")

# 4. Archival Greens
const SUBSUELO_TEAL: Color = Color("#193c3e")
const PINE_SHADOW: Color = Color("#265c42")
const EXHIBIT_GREEN: Color = Color("#3e8948")
const VERDANT_HIGHLIGHT: Color = Color("#63c74d")

# 5. Crimson, Wax Seal & Subversive
const WAX_CRIMSON: Color = Color("#a22633")
const DESTROY_VERMILION: Color = Color("#e43b44")
const ALERT_MAGENTA: Color = Color("#ff0044")
const BRUISED_VIOLET: Color = Color("#68386c")
const PROPAGANDA_ROSE: Color = Color("#b55088")
const CORAL_FLUSH: Color = Color("#f6757a")

# 6. Amber & Tungsten Lamp
const LAMP_EMBER: Color = Color("#f77622")
const TUNGSTEN_AMBER: Color = Color("#feae34")
const LAMP_HIGHLIGHT: Color = Color("#fee761")

# 7. Reserve & Clear Zone Blues
const RESERVE_NAVY: Color = Color("#124e89")
const CLEAR_ZONE_BLUE: Color = Color("#0099db")
const GLASS_CYAN: Color = Color("#2ce8f5")

# ==============================================================================
# SEMANTIC ALIASES (100% mapped to Endesga 32 constants above)
# ==============================================================================

const BG_VOID: Color = ABYSSAL_INK
const BG_PANEL: Color = MIDNIGHT_SLATE
const BG_PANEL_DARK: Color = ABYSSAL_INK
const BG_PANEL_ALT: Color = CABINET_INDIGO
const BG_TICKER: Color = ABYSSAL_INK

const BORDER_DARK: Color = ABYSSAL_INK
const BORDER_MID: Color = GUNMETAL_MID
const BORDER_LIGHT: Color = STEEL_LIGHT
const BORDER_WARM: Color = TUNGSTEN_AMBER

const PARCHMENT: Color = ARCHIVAL_PAPER
const PARCHMENT_BACK: Color = AGED_PARCHMENT_MID
const PARCHMENT_EDGE: Color = PLUM_UMBER
const PARCHMENT_INK: Color = ABYSSAL_INK
const PARCHMENT_MUTED: Color = MAHOGANY_SHADOW

const NEWS_ELITE_BG: Color = COLD_SILVER
const NEWS_ELITE_CARD: Color = SPECULAR_WHITE
const NEWS_ELITE_BORDER: Color = GUNMETAL_MID
const NEWS_WORKER_BG: Color = ARCHIVAL_PAPER
const NEWS_WORKER_CARD: Color = AGED_PARCHMENT_MID
const NEWS_WORKER_BORDER: Color = MAHOGANY_SHADOW

const TEXT_LIGHT: Color = COLD_SILVER
const TEXT_MUTED: Color = STEEL_LIGHT
const ACCENT_AMBER: Color = TUNGSTEN_AMBER
const ACCENT_CREAM: Color = ARCHIVAL_PAPER

const STAMP_GREEN: Color = PINE_SHADOW
const STAMP_GREEN_HOVER: Color = EXHIBIT_GREEN
const STAMP_GREEN_LIGHT: Color = VERDANT_HIGHLIGHT

const STAMP_BLUE: Color = RESERVE_NAVY
const STAMP_BLUE_HOVER: Color = CLEAR_ZONE_BLUE
const STAMP_BLUE_LIGHT: Color = GLASS_CYAN

const STAMP_RED: Color = WAX_CRIMSON
const STAMP_RED_HOVER: Color = DESTROY_VERMILION
const STAMP_RED_LIGHT: Color = CORAL_FLUSH

const BRIBE_BG: Color = ARCHIVAL_PAPER
const BRIBE_BORDER: Color = WAX_CRIMSON

static var _nine_slice_cache: Dictionary = {}


static func clear_cache() -> void:
	_nine_slice_cache.clear()


static func make_box(
	bg: Color,
	border: Color = BORDER_MID,
	border_w: int = 1,
	pad_x: int = 4,
	pad_y: int = 3,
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
		sb.shadow_color = ABYSSAL_INK
		sb.shadow_size = 0
		sb.shadow_offset = Vector2(float(shadow_px), float(shadow_px))
	return sb


static func make_dialog_9slice(pad_x: int = 6, pad_y: int = 5) -> StyleBox:
	var key: String = "dialog_%d_%d" % [pad_x, pad_y]
	if _nine_slice_cache.has(key):
		return _nine_slice_cache[key] as StyleBox

	var path: String = "res://assets/sprites/ui/dialog_9slice.png"
	if ResourceLoader.exists(path):
		var tex: Texture2D = ResourceLoader.load(path) as Texture2D
		if tex != null:
			var sbt: StyleBoxTexture = StyleBoxTexture.new()
			sbt.texture = tex
			sbt.texture_margin_left = 10.0
			sbt.texture_margin_top = 10.0
			sbt.texture_margin_right = 10.0
			sbt.texture_margin_bottom = 10.0
			sbt.content_margin_left = float(pad_x)
			sbt.content_margin_top = float(pad_y)
			sbt.content_margin_right = float(pad_x)
			sbt.content_margin_bottom = float(pad_y)
			_nine_slice_cache[key] = sbt
			return sbt

	var fallback: StyleBoxFlat = make_box(MIDNIGHT_SLATE, STEEL_LIGHT, 2, pad_x, pad_y, 2)
	_nine_slice_cache[key] = fallback
	return fallback


static func style_panel(
	panel: PanelContainer,
	bg: Color = BG_PANEL,
	border: Color = BORDER_MID,
	border_w: int = 1,
	pad_x: int = 4,
	pad_y: int = 3,
	shadow_px: int = 0
) -> void:
	panel.add_theme_stylebox_override("panel", make_box(bg, border, border_w, pad_x, pad_y, shadow_px))


static func style_dialog_panel(panel: PanelContainer, pad_x: int = 6, pad_y: int = 5) -> void:
	panel.add_theme_stylebox_override("panel", make_dialog_9slice(pad_x, pad_y))


static func style_button(
	btn: Button,
	bg: Color = CABINET_INDIGO,
	hover_bg: Color = GUNMETAL_MID,
	border: Color = STEEL_LIGHT,
	font_color: Color = SPECULAR_WHITE,
	font_size: int = 8,
	pad_x: int = 5,
	pad_y: int = 2
) -> void:
	var pressed_bg: Color = MIDNIGHT_SLATE
	if bg == PINE_SHADOW or bg == EXHIBIT_GREEN:
		pressed_bg = SUBSUELO_TEAL
	elif bg == WAX_CRIMSON or bg == DESTROY_VERMILION:
		pressed_bg = PLUM_UMBER
	elif bg == MAHOGANY_SHADOW or bg == WALNUT_MID:
		pressed_bg = PLUM_UMBER

	var normal: StyleBoxFlat = make_box(bg, border, 1, pad_x, pad_y, 0)
	var hover: StyleBoxFlat = make_box(hover_bg, TUNGSTEN_AMBER, 1, pad_x, pad_y, 0)
	var pressed: StyleBoxFlat = make_box(pressed_bg, ABYSSAL_INK, 1, pad_x, pad_y, 0)
	var disabled: StyleBoxFlat = make_box(ABYSSAL_INK, MIDNIGHT_SLATE, 1, pad_x, pad_y, 0)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)

	btn.add_theme_color_override("font_color", font_color)
	btn.add_theme_color_override("font_hover_color", LAMP_HIGHLIGHT)
	btn.add_theme_color_override("font_pressed_color", ARCHIVAL_PAPER)
	btn.add_theme_color_override("font_disabled_color", GUNMETAL_MID)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


static func style_label(lbl: Label, size: int = 8, color: Color = TEXT_LIGHT) -> void:
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)


static func style_richtext(rtl: RichTextLabel, size: int = 8, color: Color = PARCHMENT_INK) -> void:
	rtl.add_theme_font_size_override("normal_font_size", size)
	rtl.add_theme_font_size_override("bold_font_size", size)
	rtl.add_theme_font_size_override("italics_font_size", size)
	rtl.add_theme_color_override("default_color", color)


static func make_separator(color: Color = BORDER_MID, thickness: int = 1) -> ColorRect:
	var sep: ColorRect = ColorRect.new()
	sep.color = color
	sep.custom_minimum_size = Vector2(0, thickness)
	sep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return sep


static func get_action_color(action: String) -> Color:
	match action.to_lower():
		"exhibit", "exhibir":
			return VERDANT_HIGHLIGHT
		"destroy", "destruir":
			return CORAL_FLUSH
		_:
			return CLEAR_ZONE_BLUE


static func get_action_solid_color(action: String) -> Color:
	match action.to_lower():
		"exhibit", "exhibir":
			return EXHIBIT_GREEN
		"destroy", "destruir":
			return DESTROY_VERMILION
		_:
			return RESERVE_NAVY


static func get_health_color(health: int) -> Color:
	match clampi(health, 0, 3):
		0:
			return DESTROY_VERMILION
		1:
			return TUNGSTEN_AMBER
		2:
			return CLEAR_ZONE_BLUE
		_:
			return VERDANT_HIGHLIGHT
