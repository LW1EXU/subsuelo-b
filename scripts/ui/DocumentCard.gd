class_name DocumentCard
extends Control
## Independent draggable physical archival document (480x270 POV desk, Endesga 32, MIT).
## ZERO Lupa / ZERO auto-clue spoilers: players read, paginate, flip photos, and compare manually!
## Supports Compact Desk View (123x154 using document_open.png) and Zoomed Reading View (228x196).

const ThemeUI = preload("res://scripts/ui/UITheme.gd")
const ArtGen = preload("res://scripts/ui/PixelArtGen.gd")

signal document_flipped(is_back: bool)
signal page_changed(page_idx: int)
signal zoom_toggled(is_zoomed: bool)
signal brought_to_front(node: Control)

const COMPACT_SIZE: Vector2 = Vector2(123.0, 154.0)
const ZOOM_SIZE: Vector2 = Vector2(228.0, 196.0)

var case_data: Dictionary = {}
var current_page: int = 0
var is_back_side: bool = false
var is_zoomed: bool = false
var is_stamped: bool = false

var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _drag_start_pos: Vector2 = Vector2.ZERO
var _last_click_ms: int = 0
var _hover_stamp_action: String = ""

# Solid pixel drop shadow behind paper
var _shadow_rect: ColorRect

# Compact Desk View (123x154 matching props/document_open.png)
var _compact_root: Control
var _compact_bg_tex: TextureRect
var _compact_seal_tex: TextureRect
var _compact_org_lbl: Label
var _compact_code_lbl: Label
var _compact_title_lbl: Label
var _compact_snippet_lbl: Label
var _compact_zoom_btn: Button
var _compact_flip_btn: Button

# Zoomed Reading View (228x196 crisp parchment)
var _zoom_panel: PanelContainer
var _zoom_drag_lbl: Label
var _zoom_prev_btn: Button
var _zoom_page_lbl: Label
var _zoom_next_btn: Button
var _zoom_flip_btn: Button
var _zoom_close_btn: Button

var _front_box: VBoxContainer
var _org_lbl: Label
var _motto_lbl: Label
var _meta_lbl: Label
var _seal_tex: TextureRect
var _seal_lbl: Label
var _title_lbl: Label
var _photo_frame: PanelContainer
var _photo_tex: TextureRect
var _body_rtl: RichTextLabel
var _sig_lbl: Label

var _back_box: VBoxContainer
var _back_photo_tex: TextureRect
var _back_stamp_panel: PanelContainer
var _back_stamp_lbl: Label
var _back_note_rtl: RichTextLabel

# Stamp hover highlight & physical ink mark overlay
var _hover_border: Panel
var _hover_tip: PanelContainer
var _hover_tip_lbl: Label
var _ink_mark_tex: TextureRect
var _ink_rel_pos: Vector2 = Vector2(0.5, 0.78)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_MOVE
	_build_ui()
	_apply_view_mode(false)


func _build_ui() -> void:
	# Hard solid pixel shadow (+3, +3) in #181425 (per HANDOFF_ART_TO_GODOT.md)
	_shadow_rect = ColorRect.new()
	_shadow_rect.color = ThemeUI.ABYSSAL_INK
	_shadow_rect.position = Vector2(3.0, 3.0)
	_shadow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shadow_rect)

	# ==========================================================================
	# A. COMPACT DESK VIEW (123x154 using real props/document_open.png)
	# ==========================================================================
	_compact_root = Control.new()
	_compact_root.size = COMPACT_SIZE
	_compact_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_compact_root)

	_compact_bg_tex = TextureRect.new()
	_compact_bg_tex.position = Vector2.ZERO
	_compact_bg_tex.size = COMPACT_SIZE
	_compact_bg_tex.stretch_mode = TextureRect.STRETCH_SCALE
	_compact_bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_compact_bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet_tex: Texture2D = ArtGen.load_sprite_from_paths([
		"res://assets/sprites/props/document_open.png",
		"res://assets/sprites/props/doc_sheet_open.png",
	])
	if sheet_tex != null:
		_compact_bg_tex.texture = sheet_tex
	else:
		var fallback_bg: ColorRect = ColorRect.new()
		fallback_bg.size = COMPACT_SIZE
		fallback_bg.color = ThemeUI.ARCHIVAL_PAPER
		fallback_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_compact_root.add_child(fallback_bg)
	_compact_root.add_child(_compact_bg_tex)

	# Official seal at local (10, 4) per HANDOFF_ART_TO_GODOT.md
	_compact_seal_tex = TextureRect.new()
	_compact_seal_tex.position = Vector2(10.0, 4.0)
	_compact_seal_tex.size = Vector2(26.0, 18.0)
	_compact_seal_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_compact_seal_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_compact_seal_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compact_root.add_child(_compact_seal_tex)

	# Letterhead at local (39, 9) per HANDOFF_ART_TO_GODOT.md
	_compact_org_lbl = Label.new()
	_compact_org_lbl.position = Vector2(39.0, 9.0)
	_compact_org_lbl.size = Vector2(76.0, 16.0)
	_compact_org_lbl.clip_text = true
	_compact_org_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_compact_org_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_compact_org_lbl, 6, ThemeUI.ABYSSAL_INK)
	_compact_root.add_child(_compact_org_lbl)

	# Code + Date at local (14, 29) inside 97x88 body box
	_compact_code_lbl = Label.new()
	_compact_code_lbl.position = Vector2(14.0, 29.0)
	_compact_code_lbl.size = Vector2(97.0, 18.0)
	_compact_code_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_compact_code_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_compact_code_lbl, 6, ThemeUI.MAHOGANY_SHADOW)
	_compact_root.add_child(_compact_code_lbl)

	# Title at local (14, 48)
	_compact_title_lbl = Label.new()
	_compact_title_lbl.position = Vector2(14.0, 48.0)
	_compact_title_lbl.size = Vector2(97.0, 28.0)
	_compact_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_compact_title_lbl.clip_text = true
	_compact_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_compact_title_lbl, 6, ThemeUI.WAX_CRIMSON)
	_compact_root.add_child(_compact_title_lbl)

	# Short body excerpt at local (14, 77) within 97x88 body area
	_compact_snippet_lbl = Label.new()
	_compact_snippet_lbl.position = Vector2(14.0, 77.0)
	_compact_snippet_lbl.size = Vector2(97.0, 40.0)
	_compact_snippet_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_compact_snippet_lbl.clip_text = true
	_compact_snippet_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_compact_snippet_lbl, 6, ThemeUI.ABYSSAL_INK)
	_compact_root.add_child(_compact_snippet_lbl)

	# Action mini-bar at local (14, 103) above ink stamp zone (28, 122)
	var cbtn_row: HBoxContainer = HBoxContainer.new()
	cbtn_row.position = Vector2(14.0, 104.0)
	cbtn_row.size = Vector2(97.0, 14.0)
	cbtn_row.add_theme_constant_override("separation", 3)
	_compact_root.add_child(cbtn_row)

	_compact_zoom_btn = Button.new()
	_compact_zoom_btn.text = "LEER"
	_compact_zoom_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_button(_compact_zoom_btn, ThemeUI.MAHOGANY_SHADOW, ThemeUI.WALNUT_MID, ThemeUI.PLUM_UMBER, ThemeUI.ARCHIVAL_PAPER, 6, 4, 1)
	_compact_zoom_btn.pressed.connect(toggle_zoom)
	cbtn_row.add_child(_compact_zoom_btn)

	_compact_flip_btn = Button.new()
	_compact_flip_btn.text = "↻ DORSO"
	ThemeUI.style_button(_compact_flip_btn, ThemeUI.PLUM_UMBER, ThemeUI.MAHOGANY_SHADOW, ThemeUI.OCHRE_SAND, ThemeUI.ARCHIVAL_PAPER, 6, 3, 1)
	_compact_flip_btn.pressed.connect(_on_flip_pressed)
	cbtn_row.add_child(_compact_flip_btn)

	# ==========================================================================
	# B. ZOOMED READING VIEW (228x196 crisp multi-page parchment)
	# ==========================================================================
	_zoom_panel = PanelContainer.new()
	_zoom_panel.position = Vector2.ZERO
	_zoom_panel.size = ZOOM_SIZE
	_zoom_panel.custom_minimum_size = ZOOM_SIZE
	_zoom_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	_zoom_panel.visible = false
	add_child(_zoom_panel)

	var zvb: VBoxContainer = VBoxContainer.new()
	zvb.add_theme_constant_override("separation", 3)
	zvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zvb.mouse_filter = Control.MOUSE_FILTER_PASS
	_zoom_panel.add_child(zvb)

	# Top control bar (drag grip + page nav + flip + compact toggle)
	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 3)
	top_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	zvb.add_child(top_bar)

	_zoom_drag_lbl = Label.new()
	_zoom_drag_lbl.text = "≡ EXPEDIENTE"
	_zoom_drag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_zoom_drag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_zoom_drag_lbl, 6, ThemeUI.MAHOGANY_SHADOW)
	top_bar.add_child(_zoom_drag_lbl)

	_zoom_prev_btn = Button.new()
	_zoom_prev_btn.text = "◀"
	ThemeUI.style_button(_zoom_prev_btn, ThemeUI.CARDBOARD_TAUPE, ThemeUI.OCHRE_SAND, ThemeUI.PLUM_UMBER, ThemeUI.ABYSSAL_INK, 6, 3, 0)
	_zoom_prev_btn.pressed.connect(_on_prev_page)
	top_bar.add_child(_zoom_prev_btn)

	_zoom_page_lbl = Label.new()
	_zoom_page_lbl.text = "1/1"
	ThemeUI.style_label(_zoom_page_lbl, 6, ThemeUI.ABYSSAL_INK)
	top_bar.add_child(_zoom_page_lbl)

	_zoom_next_btn = Button.new()
	_zoom_next_btn.text = "▶"
	ThemeUI.style_button(_zoom_next_btn, ThemeUI.CARDBOARD_TAUPE, ThemeUI.OCHRE_SAND, ThemeUI.PLUM_UMBER, ThemeUI.ABYSSAL_INK, 6, 3, 0)
	_zoom_next_btn.pressed.connect(_on_next_page)
	top_bar.add_child(_zoom_next_btn)

	_zoom_flip_btn = Button.new()
	_zoom_flip_btn.text = "↻ VOLTEAR"
	ThemeUI.style_button(_zoom_flip_btn, ThemeUI.MAHOGANY_SHADOW, ThemeUI.WALNUT_MID, ThemeUI.PLUM_UMBER, ThemeUI.ARCHIVAL_PAPER, 6, 4, 0)
	_zoom_flip_btn.pressed.connect(_on_flip_pressed)
	top_bar.add_child(_zoom_flip_btn)

	_zoom_close_btn = Button.new()
	_zoom_close_btn.text = "MESA"
	ThemeUI.style_button(_zoom_close_btn, ThemeUI.PLUM_UMBER, ThemeUI.MAHOGANY_SHADOW, ThemeUI.OCHRE_SAND, ThemeUI.ARCHIVAL_PAPER, 6, 4, 0)
	_zoom_close_btn.pressed.connect(toggle_zoom)
	top_bar.add_child(_zoom_close_btn)

	zvb.add_child(ThemeUI.make_separator(ThemeUI.CARDBOARD_TAUPE, 1))

	# --- Front Side ---
	_front_box = VBoxContainer.new()
	_front_box.add_theme_constant_override("separation", 2)
	_front_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_front_box.mouse_filter = Control.MOUSE_FILTER_PASS
	zvb.add_child(_front_box)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 4)
	hdr_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front_box.add_child(hdr_hb)

	var hdr_left: VBoxContainer = VBoxContainer.new()
	hdr_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_left.add_theme_constant_override("separation", 1)
	hdr_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr_hb.add_child(hdr_left)

	_org_lbl = Label.new()
	_org_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_org_lbl, 7, ThemeUI.ABYSSAL_INK)
	hdr_left.add_child(_org_lbl)

	_motto_lbl = Label.new()
	_motto_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_motto_lbl, 6, ThemeUI.MAHOGANY_SHADOW)
	hdr_left.add_child(_motto_lbl)

	_meta_lbl = Label.new()
	ThemeUI.style_label(_meta_lbl, 6, ThemeUI.WAX_CRIMSON)
	hdr_left.add_child(_meta_lbl)

	var seal_vb: VBoxContainer = VBoxContainer.new()
	seal_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	seal_vb.custom_minimum_size = Vector2(46.0, 0.0)
	seal_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr_hb.add_child(seal_vb)

	_seal_tex = TextureRect.new()
	_seal_tex.custom_minimum_size = Vector2(26.0, 18.0)
	_seal_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_seal_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seal_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal_vb.add_child(_seal_tex)

	_seal_lbl = Label.new()
	_seal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_seal_lbl, 5, ThemeUI.PLUM_UMBER)
	seal_vb.add_child(_seal_lbl)

	_front_box.add_child(ThemeUI.make_separator(ThemeUI.CARDBOARD_TAUPE, 1))

	_title_lbl = Label.new()
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_title_lbl, 7, ThemeUI.ABYSSAL_INK)
	_front_box.add_child(_title_lbl)

	_photo_frame = PanelContainer.new()
	ThemeUI.style_panel(_photo_frame, ThemeUI.PLUM_UMBER, ThemeUI.ABYSSAL_INK, 1, 2, 2)
	_photo_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_photo_frame.visible = false
	_photo_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front_box.add_child(_photo_frame)

	_photo_tex = TextureRect.new()
	_photo_tex.custom_minimum_size = Vector2(108.0, 69.0)
	_photo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_photo_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo_frame.add_child(_photo_tex)

	_body_rtl = RichTextLabel.new()
	_body_rtl.bbcode_enabled = false
	_body_rtl.fit_content = false
	_body_rtl.scroll_active = true
	_body_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_rtl.custom_minimum_size = Vector2(0.0, 56.0)
	_body_rtl.mouse_filter = Control.MOUSE_FILTER_PASS
	ThemeUI.style_richtext(_body_rtl, 7, ThemeUI.ABYSSAL_INK)
	_front_box.add_child(_body_rtl)

	_sig_lbl = Label.new()
	_sig_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sig_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_sig_lbl, 6, ThemeUI.MAHOGANY_SHADOW)
	_front_box.add_child(_sig_lbl)

	# --- Back Side (Photos & Reverse Notes) ---
	_back_box = VBoxContainer.new()
	_back_box.add_theme_constant_override("separation", 4)
	_back_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_back_box.visible = false
	_back_box.mouse_filter = Control.MOUSE_FILTER_PASS
	zvb.add_child(_back_box)

	var bhdr: Label = Label.new()
	bhdr.text = "REVERSO · ANOTACIONES Y CONTRAMARCAS"
	ThemeUI.style_label(bhdr, 6, ThemeUI.MAHOGANY_SHADOW)
	_back_box.add_child(bhdr)

	var bphoto_frame: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(bphoto_frame, ThemeUI.PLUM_UMBER, ThemeUI.ABYSSAL_INK, 1, 2, 2)
	bphoto_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bphoto_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_back_box.add_child(bphoto_frame)

	_back_photo_tex = TextureRect.new()
	_back_photo_tex.custom_minimum_size = Vector2(108.0, 48.0)
	_back_photo_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_back_photo_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back_photo_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bphoto_frame.add_child(_back_photo_tex)

	_back_stamp_panel = PanelContainer.new()
	ThemeUI.style_panel(_back_stamp_panel, ThemeUI.ARCHIVAL_PAPER, ThemeUI.WAX_CRIMSON, 1, 4, 2)
	_back_box.add_child(_back_stamp_panel)

	_back_stamp_lbl = Label.new()
	_back_stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_back_stamp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_back_stamp_lbl, 6, ThemeUI.WAX_CRIMSON)
	_back_stamp_panel.add_child(_back_stamp_lbl)

	_back_note_rtl = RichTextLabel.new()
	_back_note_rtl.bbcode_enabled = false
	_back_note_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_back_note_rtl.mouse_filter = Control.MOUSE_FILTER_PASS
	ThemeUI.style_richtext(_back_note_rtl, 7, ThemeUI.RESERVE_NAVY)
	_back_box.add_child(_back_note_rtl)

	# ==========================================================================
	# C. STAMP HOVER HIGHLIGHT & PHYSICAL INK MARK OVERLAY
	# ==========================================================================
	_hover_border = Panel.new()
	_hover_border.visible = false
	_hover_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hover_border)

	_hover_tip = PanelContainer.new()
	_hover_tip.visible = false
	_hover_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_tip.position = Vector2(4.0, -14.0)
	ThemeUI.style_panel(_hover_tip, ThemeUI.ABYSSAL_INK, ThemeUI.TUNGSTEN_AMBER, 1, 4, 1)
	add_child(_hover_tip)

	_hover_tip_lbl = Label.new()
	ThemeUI.style_label(_hover_tip_lbl, 6, ThemeUI.LAMP_HIGHLIGHT)
	_hover_tip.add_child(_hover_tip_lbl)

	_ink_mark_tex = TextureRect.new()
	_ink_mark_tex.visible = false
	_ink_mark_tex.size = Vector2(64.0, 22.0)
	_ink_mark_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_ink_mark_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ink_mark_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ink_mark_tex)


func load_case(data: Dictionary) -> void:
	case_data = data.duplicate(true)
	current_page = 0
	is_back_side = false
	is_stamped = false
	_hover_stamp_action = ""
	_hover_border.visible = false
	_hover_tip.visible = false
	_ink_mark_tex.visible = false

	var cid: String = str(case_data.get("id", ""))
	var org: String = str(case_data.get("org", "Archivo Único"))
	var motto: String = str(case_data.get("motto", ""))
	var code: String = str(case_data.get("code", "S/N"))
	var date_text: String = str(case_data.get("date_text", "--/--/----"))
	var seal_sym: String = str(case_data.get("seal_symbol", "○○○○○"))
	var seal_label: String = str(case_data.get("seal_label", ""))
	var title: String = str(case_data.get("title", "Expediente"))
	var sig: String = str(case_data.get("signature", "Sin firma"))
	var pages_arr: Array = _get_pages()
	var back_note: String = str(case_data.get("back_note", "")).strip_edges()
	var back_stamp: String = str(case_data.get("back_stamp", "")).strip_edges()
	var has_back: bool = (not back_note.is_empty()) or (not back_stamp.is_empty())

	var seal_tex: Texture2D = ArtGen.load_seal_texture(seal_sym)

	# Populate Compact Desk View
	_compact_seal_tex.texture = seal_tex
	_compact_org_lbl.text = org.to_upper()
	_compact_code_lbl.text = "%s\n%s" % [code, date_text]
	_compact_title_lbl.text = title
	var p0: String = str(pages_arr[0]).replace("\n", " ") if not pages_arr.is_empty() else ""
	_compact_snippet_lbl.text = p0.substr(0, 84) + ("..." if p0.length() > 84 else "")
	_compact_flip_btn.visible = has_back

	# Populate Zoomed Reading View
	_org_lbl.text = org.to_upper()
	_motto_lbl.text = "«%s»" % motto if not motto.is_empty() else ""
	_meta_lbl.text = "%s  ·  %s" % [code, date_text]
	_seal_tex.texture = seal_tex
	_seal_lbl.text = seal_sym if seal_label.is_empty() else "%s" % seal_sym
	_title_lbl.text = title
	_sig_lbl.text = "Firma: %s" % sig

	var doc_type: String = str(case_data.get("doc_type", "letter")).to_lower()
	if doc_type == "photo":
		_photo_tex.texture = ArtGen.load_case_photo(cid, false)
		_back_photo_tex.texture = ArtGen.load_case_photo(cid, true)
	else:
		_photo_tex.texture = null
		_back_photo_tex.texture = ArtGen.load_case_photo(cid, true)

	_zoom_flip_btn.visible = has_back
	_back_stamp_panel.visible = not back_stamp.is_empty()
	_back_stamp_lbl.text = back_stamp

	var multi_page: bool = pages_arr.size() > 1
	_zoom_prev_btn.visible = multi_page
	_zoom_page_lbl.visible = multi_page
	_zoom_next_btn.visible = multi_page

	_apply_view_mode(false)
	_refresh_page_and_side()


func toggle_zoom() -> void:
	AudioFoley.play_paper()
	set_zoomed(not is_zoomed)


func set_zoomed(zoomed: bool) -> void:
	if is_zoomed == zoomed:
		return
	_apply_view_mode(zoomed)
	_clamp_to_desk()
	move_to_front()
	brought_to_front.emit(self)
	zoom_toggled.emit(is_zoomed)


func set_stamp_hover(action: String) -> void:
	if is_stamped:
		action = ""
	if _hover_stamp_action == action:
		return
	_hover_stamp_action = action
	if action.is_empty():
		_hover_border.visible = false
		_hover_tip.visible = false
		return

	var col: Color = ThemeUI.get_action_color(action)
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	sb.border_color = col
	sb.border_width_left = 2
	sb.border_width_top = 2
	sb.border_width_right = 2
	sb.border_width_bottom = 2
	sb.anti_aliasing = false
	_hover_border.add_theme_stylebox_override("panel", sb)
	_hover_border.size = size
	_hover_border.visible = true

	var act_lbl: String = GameState._action_label_es(GameState.normalize_action(action))
	_hover_tip_lbl.text = "SOLTAR: %s" % act_lbl
	_hover_tip_lbl.add_theme_color_override("font_color", col)
	ThemeUI.style_panel(_hover_tip, ThemeUI.ABYSSAL_INK, col, 1, 4, 1)
	_hover_tip.visible = true


func apply_ink_mark(action: String, global_contact_pos: Vector2) -> void:
	if is_stamped:
		return
	is_stamped = true
	set_stamp_hover("")

	var norm: String = GameState.normalize_action(action)
	var tex_paths: Array[String] = []
	if norm == GameState.ACTION_EXHIBIT:
		tex_paths = [
			"res://assets/sprites/props/ink_mark_exhibit.png",
			"res://assets/sprites/props/ink_exhibit.png",
		]
	elif norm == GameState.ACTION_DESTROY:
		tex_paths = [
			"res://assets/sprites/props/ink_mark_destroy.png",
			"res://assets/sprites/props/ink_destroy.png",
		]
	else:
		tex_paths = [
			"res://assets/sprites/props/ink_mark_reserve.png",
			"res://assets/sprites/props/ink_reserve.png",
		]

	var mark: Texture2D = ArtGen.load_sprite_from_paths(tex_paths)
	if mark != null:
		_ink_mark_tex.texture = mark
		_ink_mark_tex.size = Vector2(float(mark.get_width()), float(mark.get_height()))
	else:
		_ink_mark_tex.texture = _create_fallback_ink_tex(norm)
		_ink_mark_tex.size = Vector2(64.0, 22.0)

	# Apply ink mark: in compact desk view snap to canonical (28, 122) per HANDOFF_ART_TO_GODOT.md;
	# in zoomed view place at contact point clamped inside sheet.
	var ix: float = 28.0
	var iy: float = 122.0
	if is_zoomed:
		var local_hit: Vector2 = global_contact_pos - global_position
		ix = clampf(local_hit.x - _ink_mark_tex.size.x * 0.5, 6.0, maxf(6.0, size.x - _ink_mark_tex.size.x - 6.0))
		iy = clampf(local_hit.y - _ink_mark_tex.size.y * 0.5, 18.0, maxf(18.0, size.y - _ink_mark_tex.size.y - 6.0))
	_ink_rel_pos = Vector2(
		(ix + _ink_mark_tex.size.x * 0.5) / maxf(1.0, size.x),
		(iy + _ink_mark_tex.size.y * 0.5) / maxf(1.0, size.y)
	)
	_ink_mark_tex.position = Vector2(roundf(ix), roundf(iy))
	_ink_mark_tex.visible = true

	# Crisp tactile paper jolt (integer pixel offsets)
	var orig: Vector2 = position
	var tw: Tween = create_tween()
	tw.tween_property(self, "position", orig + Vector2(2.0, 1.0), 0.03)
	tw.tween_property(self, "position", orig + Vector2(-1.0, 0.0), 0.03)
	tw.tween_property(self, "position", orig, 0.03)


func _apply_view_mode(zoomed: bool) -> void:
	is_zoomed = zoomed
	var target_size: Vector2 = ZOOM_SIZE if zoomed else COMPACT_SIZE
	custom_minimum_size = target_size
	size = target_size
	_shadow_rect.size = target_size
	_hover_border.size = target_size

	_compact_root.visible = not zoomed
	_zoom_panel.visible = zoomed

	if _ink_mark_tex.visible:
		if not zoomed:
			_ink_mark_tex.position = Vector2(28.0, 122.0)
		else:
			var ix: float = clampf(_ink_rel_pos.x * size.x - _ink_mark_tex.size.x * 0.5, 6.0, maxf(6.0, size.x - _ink_mark_tex.size.x - 6.0))
			var iy: float = clampf(_ink_rel_pos.y * size.y - _ink_mark_tex.size.y * 0.5, 18.0, maxf(18.0, size.y - _ink_mark_tex.size.y - 6.0))
			_ink_mark_tex.position = Vector2(roundf(ix), roundf(iy))


func _refresh_page_and_side() -> void:
	var bg: Color = ThemeUI.PARCHMENT_BACK if is_back_side else ThemeUI.PARCHMENT
	ThemeUI.style_panel(_zoom_panel, bg, ThemeUI.PLUM_UMBER, 2, 5, 4, 0)

	var pages_arr: Array = _get_pages()
	var total: int = maxi(1, pages_arr.size())
	current_page = clampi(current_page, 0, total - 1)

	_front_box.visible = not is_back_side
	_back_box.visible = is_back_side

	_zoom_page_lbl.text = "%d/%d" % [current_page + 1, total]
	_zoom_prev_btn.disabled = (current_page <= 0) or is_back_side
	_zoom_next_btn.disabled = (current_page >= total - 1) or is_back_side
	_zoom_flip_btn.text = "↻ ANVERSO" if is_back_side else "↻ VOLTEAR"
	_compact_flip_btn.text = "↻ FRENTE" if is_back_side else "↻ DORSO"

	var doc_type: String = str(case_data.get("doc_type", "letter")).to_lower()
	_photo_frame.visible = (doc_type == "photo") and (not is_back_side) and (current_page == 0)

	var raw_body: String = str(pages_arr[current_page]) if current_page < pages_arr.size() else ""
	_body_rtl.text = raw_body

	var raw_back: String = str(case_data.get("back_note", ""))
	_back_note_rtl.text = "«%s»" % raw_back if not raw_back.is_empty() else "Reverso sin anotaciones manuscritas."

	if is_back_side:
		_compact_title_lbl.text = "[REVERSO]"
		_compact_snippet_lbl.text = raw_back.substr(0, 84) if not raw_back.is_empty() else "(Reverso)"
	else:
		_compact_title_lbl.text = str(case_data.get("title", "Expediente"))
		var p0: String = raw_body.replace("\n", " ")
		_compact_snippet_lbl.text = p0.substr(0, 84) + ("..." if p0.length() > 84 else "")


func _get_pages() -> Array:
	var raw: Variant = case_data.get("pages", [])
	if typeof(raw) == TYPE_ARRAY and not (raw as Array).is_empty():
		return raw as Array
	return ["(Sin contenido)"]


func _on_prev_page() -> void:
	if current_page > 0:
		current_page -= 1
		AudioFoley.play_flip()
		_refresh_page_and_side()
		page_changed.emit(current_page)


func _on_next_page() -> void:
	var pages_arr: Array = _get_pages()
	if current_page < pages_arr.size() - 1:
		current_page += 1
		AudioFoley.play_flip()
		_refresh_page_and_side()
		page_changed.emit(current_page)


func _on_flip_pressed() -> void:
	is_back_side = not is_back_side
	AudioFoley.play_flip()
	if is_back_side and not is_zoomed:
		set_zoomed(true)
	_refresh_page_and_side()
	document_flipped.emit(is_back_side)


func _clamp_to_desk() -> void:
	var parent_ctrl: Control = get_parent() as Control
	if parent_ctrl == null:
		return
	var max_x: float = maxf(4.0, parent_ctrl.size.x - size.x - 4.0)
	var max_y: float = maxf(16.0, parent_ctrl.size.y - size.y - 16.0)
	position = Vector2(
		roundf(clampf(position.x, 4.0, max_x)),
		roundf(clampf(position.y, 16.0, max_y))
	)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_drag_offset = mb.position
				_drag_start_pos = position
				move_to_front()
				brought_to_front.emit(self)
				AudioFoley.play_paper()
				var now_ms: int = Time.get_ticks_msec()
				if mb.double_click or (now_ms - _last_click_ms) < 280:
					_dragging = false
					_last_click_ms = 0
					toggle_zoom()
				else:
					_last_click_ms = now_ms
			else:
				_dragging = false
				position = Vector2(roundf(position.x), roundf(position.y))
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		position = position + (mm.position - _drag_offset)
		_clamp_to_desk()


func _create_fallback_ink_tex(norm_action: String) -> ImageTexture:
	var img: Image = Image.create(64, 22, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	var col: Color = ThemeUI.get_action_solid_color(norm_action)
	for x in range(64):
		img.set_pixel(x, 1, col)
		img.set_pixel(x, 20, col)
	for y in range(22):
		img.set_pixel(1, y, col)
		img.set_pixel(62, y, col)
	return ImageTexture.create_from_image(img)
