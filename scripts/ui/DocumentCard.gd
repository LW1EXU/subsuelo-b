class_name DocumentCard
extends PanelContainer
## Draggable, multi-page, flippable archival document with interactive Lupa clue inspection
## and animated bureaucratic ink stamp overlay.

const ThemeUI = preload("res://scripts/ui/UITheme.gd")
const ArtGen = preload("res://scripts/ui/PixelArtGen.gd")

signal clue_inspected(clue_data: Dictionary, was_new: bool)
signal document_flipped(is_back: bool)
signal page_changed(page_idx: int)

var case_data: Dictionary = {}
var current_page: int = 0
var is_back_side: bool = false
var lupa_active: bool = false
var is_stamped: bool = false

var _inspected_clues: Dictionary = {}
var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO

# UI references built in _ready()
var _main_vbox: VBoxContainer
var _top_bar: HBoxContainer
var _drag_hint_lbl: Label
var _page_nav_box: HBoxContainer
var _prev_page_btn: Button
var _page_lbl: Label
var _next_page_btn: Button
var _flip_btn: Button

var _front_container: VBoxContainer
var _header_box: HBoxContainer
var _org_lbl: Label
var _motto_lbl: Label
var _meta_lbl: Label
var _seal_tex_rect: TextureRect
var _seal_lbl: Label
var _title_lbl: Label
var _photo_frame: PanelContainer
var _photo_tex_rect: TextureRect
var _body_rtl: RichTextLabel
var _signature_lbl: Label

var _back_container: VBoxContainer
var _back_header_lbl: Label
var _back_stamp_panel: PanelContainer
var _back_stamp_lbl: Label
var _back_note_rtl: RichTextLabel

var _lupa_tray: PanelContainer
var _lupa_tray_title: Label
var _lupa_chips_flow: HFlowContainer
var _lupa_readout_lbl: Label

var _stamp_overlay: PanelContainer
var _stamp_lbl: Label


func _ready() -> void:
	custom_minimum_size = Vector2(540, 445)
	size = Vector2(556, 468)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_MOVE
	_build_ui()
	_apply_paper_style()


func _build_ui() -> void:
	_main_vbox = VBoxContainer.new()
	_main_vbox.add_theme_constant_override("separation", 6)
	_main_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_main_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_main_vbox)

	# --- Top Document Control Strip (Drag grip, Page Nav, Flip) ---
	_top_bar = HBoxContainer.new()
	_top_bar.add_theme_constant_override("separation", 6)
	_top_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	_main_vbox.add_child(_top_bar)

	_drag_hint_lbl = Label.new()
	_drag_hint_lbl.text = "≡ EXPEDIENTE (ARRASTRAR)"
	ThemeUI.style_label(_drag_hint_lbl, 11, ThemeUI.PARCHMENT_MUTED)
	_drag_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_drag_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar.add_child(_drag_hint_lbl)

	_page_nav_box = HBoxContainer.new()
	_page_nav_box.add_theme_constant_override("separation", 4)
	_top_bar.add_child(_page_nav_box)

	_prev_page_btn = Button.new()
	_prev_page_btn.text = "◀"
	ThemeUI.style_button(_prev_page_btn, Color(0.76, 0.71, 0.60), Color(0.68, 0.62, 0.50), ThemeUI.PARCHMENT_EDGE, ThemeUI.PARCHMENT_INK, 12, 7, 2)
	_prev_page_btn.pressed.connect(_on_prev_page)
	_page_nav_box.add_child(_prev_page_btn)

	_page_lbl = Label.new()
	_page_lbl.text = "Pág. 1 / 1"
	ThemeUI.style_label(_page_lbl, 12, ThemeUI.PARCHMENT_INK)
	_page_nav_box.add_child(_page_lbl)

	_next_page_btn = Button.new()
	_next_page_btn.text = "▶"
	ThemeUI.style_button(_next_page_btn, Color(0.76, 0.71, 0.60), Color(0.68, 0.62, 0.50), ThemeUI.PARCHMENT_EDGE, ThemeUI.PARCHMENT_INK, 12, 7, 2)
	_next_page_btn.pressed.connect(_on_next_page)
	_page_nav_box.add_child(_next_page_btn)

	_flip_btn = Button.new()
	_flip_btn.text = "↻ VOLTEAR PIEZA"
	ThemeUI.style_button(_flip_btn, Color(0.32, 0.25, 0.16), Color(0.45, 0.34, 0.20), ThemeUI.BORDER_WARM, ThemeUI.ACCENT_CREAM, 12, 9, 3)
	_flip_btn.pressed.connect(_on_flip_pressed)
	_top_bar.add_child(_flip_btn)

	_main_vbox.add_child(ThemeUI.make_separator(ThemeUI.PARCHMENT_EDGE, 2))

	# --- Front Side Container ---
	_front_container = VBoxContainer.new()
	_front_container.add_theme_constant_override("separation", 6)
	_front_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_front_container.mouse_filter = Control.MOUSE_FILTER_PASS
	_main_vbox.add_child(_front_container)

	_header_box = HBoxContainer.new()
	_header_box.add_theme_constant_override("separation", 10)
	_header_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_front_container.add_child(_header_box)

	var header_left: VBoxContainer = VBoxContainer.new()
	header_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_left.add_theme_constant_override("separation", 2)
	header_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_box.add_child(header_left)

	_org_lbl = Label.new()
	ThemeUI.style_label(_org_lbl, 13, ThemeUI.PARCHMENT_INK)
	_org_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_left.add_child(_org_lbl)

	_motto_lbl = Label.new()
	ThemeUI.style_label(_motto_lbl, 11, ThemeUI.PARCHMENT_MUTED)
	_motto_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_left.add_child(_motto_lbl)

	_meta_lbl = Label.new()
	ThemeUI.style_label(_meta_lbl, 12, Color(0.28, 0.16, 0.12))
	header_left.add_child(_meta_lbl)

	var seal_box: VBoxContainer = VBoxContainer.new()
	seal_box.alignment = BoxContainer.ALIGNMENT_CENTER
	seal_box.custom_minimum_size = Vector2(96, 0)
	seal_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header_box.add_child(seal_box)

	_seal_tex_rect = TextureRect.new()
	_seal_tex_rect.custom_minimum_size = Vector2(44, 44)
	_seal_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_seal_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_seal_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal_box.add_child(_seal_tex_rect)

	_seal_lbl = Label.new()
	_seal_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_seal_lbl, 10, ThemeUI.PARCHMENT_MUTED)
	seal_box.add_child(_seal_lbl)

	_front_container.add_child(ThemeUI.make_separator(Color(0.55, 0.49, 0.39), 1))

	_title_lbl = Label.new()
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_title_lbl, 15, ThemeUI.PARCHMENT_INK)
	_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front_container.add_child(_title_lbl)

	# Photo Frame (shown for doc_type == "photo" on page 0)
	_photo_frame = PanelContainer.new()
	ThemeUI.style_panel(_photo_frame, Color(0.14, 0.12, 0.10), Color(0.36, 0.31, 0.25), 2, 4, 4)
	_photo_frame.visible = false
	_photo_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front_container.add_child(_photo_frame)

	_photo_tex_rect = TextureRect.new()
	_photo_tex_rect.custom_minimum_size = Vector2(328, 152)
	_photo_tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_photo_tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_photo_tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo_frame.add_child(_photo_tex_rect)

	_body_rtl = RichTextLabel.new()
	_body_rtl.bbcode_enabled = true
	_body_rtl.fit_content = false
	_body_rtl.scroll_active = true
	_body_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_rtl.custom_minimum_size = Vector2(0, 120)
	_body_rtl.mouse_filter = Control.MOUSE_FILTER_PASS
	ThemeUI.style_richtext(_body_rtl, 13, ThemeUI.PARCHMENT_INK)
	_body_rtl.meta_clicked.connect(_on_rtl_meta_clicked)
	_front_container.add_child(_body_rtl)

	_signature_lbl = Label.new()
	_signature_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemeUI.style_label(_signature_lbl, 12, Color(0.24, 0.20, 0.16))
	_signature_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_front_container.add_child(_signature_lbl)

	# --- Back Side Container (for torn photos & documents with reverse notes/stamps) ---
	_back_container = VBoxContainer.new()
	_back_container.add_theme_constant_override("separation", 10)
	_back_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_back_container.visible = false
	_back_container.mouse_filter = Control.MOUSE_FILTER_PASS
	_main_vbox.add_child(_back_container)

	_back_header_lbl = Label.new()
	_back_header_lbl.text = "REVERSO DE LA PIEZA · ANOTACIONES Y CONTRAMARCAS"
	ThemeUI.style_label(_back_header_lbl, 12, ThemeUI.PARCHMENT_MUTED)
	_back_container.add_child(_back_header_lbl)

	_back_stamp_panel = PanelContainer.new()
	ThemeUI.style_panel(_back_stamp_panel, Color(0.78, 0.73, 0.62), Color(0.38, 0.24, 0.20), 2, 10, 6)
	_back_container.add_child(_back_stamp_panel)

	_back_stamp_lbl = Label.new()
	_back_stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(_back_stamp_lbl, 13, Color(0.46, 0.16, 0.15))
	_back_stamp_panel.add_child(_back_stamp_lbl)

	_back_note_rtl = RichTextLabel.new()
	_back_note_rtl.bbcode_enabled = true
	_back_note_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_back_note_rtl.custom_minimum_size = Vector2(0, 140)
	_back_note_rtl.mouse_filter = Control.MOUSE_FILTER_PASS
	ThemeUI.style_richtext(_back_note_rtl, 15, Color(0.16, 0.14, 0.22))
	_back_note_rtl.meta_clicked.connect(_on_rtl_meta_clicked)
	_back_container.add_child(_back_note_rtl)

	# --- Lupa Interactive Inspection Tray ---
	_lupa_tray = PanelContainer.new()
	ThemeUI.style_panel(_lupa_tray, Color(0.14, 0.13, 0.10, 0.96), ThemeUI.BORDER_WARM, 2, 8, 6)
	_lupa_tray.visible = false
	_main_vbox.add_child(_lupa_tray)

	var lupa_vbox: VBoxContainer = VBoxContainer.new()
	lupa_vbox.add_theme_constant_override("separation", 5)
	_lupa_tray.add_child(lupa_vbox)

	_lupa_tray_title = Label.new()
	_lupa_tray_title.text = "🔍 LUPA ACTIVA — Hacé clic en un punto del documento o etiqueta para cotejar:"
	ThemeUI.style_label(_lupa_tray_title, 11, ThemeUI.ACCENT_AMBER)
	lupa_vbox.add_child(_lupa_tray_title)

	_lupa_chips_flow = HFlowContainer.new()
	_lupa_chips_flow.add_theme_constant_override("h_separation", 6)
	_lupa_chips_flow.add_theme_constant_override("v_separation", 5)
	lupa_vbox.add_child(_lupa_chips_flow)

	_lupa_readout_lbl = Label.new()
	_lupa_readout_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_lupa_readout_lbl, 12, ThemeUI.ACCENT_CREAM)
	_lupa_readout_lbl.visible = false
	lupa_vbox.add_child(_lupa_readout_lbl)

	# --- Animated Ink Stamp Overlay (floating on top of card) ---
	_stamp_overlay = PanelContainer.new()
	_stamp_overlay.visible = false
	_stamp_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_overlay.top_level = false
	_stamp_overlay.set_anchors_preset(Control.PRESET_CENTER)
	_stamp_overlay.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_stamp_overlay.grow_vertical = Control.GROW_DIRECTION_BOTH
	_stamp_overlay.pivot_offset = Vector2(125, 32)
	add_child(_stamp_overlay)

	_stamp_lbl = Label.new()
	_stamp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp_lbl.custom_minimum_size = Vector2(250, 56)
	ThemeUI.style_label(_stamp_lbl, 20, Color.WHITE)
	_stamp_overlay.add_child(_stamp_lbl)


func load_case(data: Dictionary) -> void:
	case_data = data.duplicate(true)
	current_page = 0
	is_back_side = false
	is_stamped = false
	_inspected_clues.clear()
	_stamp_overlay.visible = false
	_lupa_readout_lbl.visible = false
	_lupa_readout_lbl.text = ""

	var pages_arr: Array = _get_pages()
	_page_nav_box.visible = pages_arr.size() > 1

	var back_note: String = str(case_data.get("back_note", "")).strip_edges()
	var back_stamp: String = str(case_data.get("back_stamp", "")).strip_edges()
	_flip_btn.visible = (not back_note.is_empty()) or (not back_stamp.is_empty())

	var org: String = str(case_data.get("org", "Archivo Único"))
	var motto: String = str(case_data.get("motto", ""))
	var code: String = str(case_data.get("code", "S/N"))
	var date_text: String = str(case_data.get("date_text", "--/--/----"))
	var seal_sym: String = str(case_data.get("seal_symbol", "○○○○○"))
	var seal_label: String = str(case_data.get("seal_label", ""))

	_org_lbl.text = org.to_upper()
	_motto_lbl.text = "«%s»" % motto if not motto.is_empty() else ""
	_meta_lbl.text = "CÓDIGO: %s   |   FECHA: %s" % [code, date_text]
	_seal_tex_rect.texture = ArtGen.create_seal_icon(seal_sym)
	_seal_lbl.text = "%s\n%s" % [seal_sym, seal_label]
	_title_lbl.text = str(case_data.get("title", "Expediente sin título"))
	_signature_lbl.text = "Firma: %s" % str(case_data.get("signature", "Sin firma"))

	var doc_type: String = str(case_data.get("doc_type", "letter")).to_lower()
	if doc_type == "photo":
		_photo_tex_rect.texture = ArtGen.create_photo_cuenca()
		_photo_frame.visible = true
	else:
		_photo_frame.visible = false

	_back_stamp_panel.visible = not back_stamp.is_empty()
	_back_stamp_lbl.text = back_stamp

	_refresh_view()


func set_lupa_active(active: bool) -> void:
	lupa_active = active
	_refresh_view()


func play_stamp_effect(action: String) -> void:
	is_stamped = true
	var norm: String = GameState.normalize_action(action)
	var text_str: String = "■ RESERVA SECRETA"
	var stamp_col: Color = ThemeUI.STAMP_BLUE
	var border_col: Color = ThemeUI.STAMP_BLUE_LIGHT

	if norm == GameState.ACTION_EXHIBIT:
		text_str = "★ EXHIBIR · VERDADERO"
		stamp_col = ThemeUI.STAMP_GREEN
		border_col = ThemeUI.STAMP_GREEN_LIGHT
	elif norm == GameState.ACTION_DESTROY:
		text_str = "✖ DESTRUIR · PURGAR"
		stamp_col = ThemeUI.STAMP_RED
		border_col = ThemeUI.STAMP_RED_LIGHT

	_stamp_lbl.text = text_str
	_stamp_lbl.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90))
	ThemeUI.style_panel(
		_stamp_overlay,
		Color(stamp_col.r, stamp_col.g, stamp_col.b, 0.92),
		border_col,
		4,
		16,
		10,
		4
	)

	_stamp_overlay.visible = true
	_stamp_overlay.position = Vector2(
		(size.x - 280.0) * 0.5,
		(size.y - 76.0) * 0.48
	)
	_stamp_overlay.rotation_degrees = -8.0 if norm != GameState.ACTION_DESTROY else 7.0
	_stamp_overlay.scale = Vector2(1.55, 1.55)
	_stamp_overlay.modulate = Color(1.0, 1.0, 1.0, 0.25)

	var orig_pos: Vector2 = position
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(_stamp_overlay, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_stamp_overlay, "modulate", Color.WHITE, 0.10)
	tw.chain().tween_property(self, "position", orig_pos + Vector2(5, 3), 0.035)
	tw.tween_property(self, "position", orig_pos + Vector2(-4, -2), 0.035)
	tw.tween_property(self, "position", orig_pos, 0.04)


func _refresh_view() -> void:
	_apply_paper_style()

	var pages_arr: Array = _get_pages()
	var total_pages: int = maxi(1, pages_arr.size())
	current_page = clampi(current_page, 0, total_pages - 1)

	_front_container.visible = not is_back_side
	_back_container.visible = is_back_side

	_page_lbl.text = "Pág. %d / %d" % [current_page + 1, total_pages]
	_prev_page_btn.disabled = (current_page <= 0) or is_back_side
	_next_page_btn.disabled = (current_page >= total_pages - 1) or is_back_side
	_flip_btn.text = "↻ VOLVER AL ANVERSO" if is_back_side else "↻ VOLTEAR PIEZA"

	var doc_type: String = str(case_data.get("doc_type", "letter")).to_lower()
	_photo_frame.visible = (doc_type == "photo") and (not is_back_side) and (current_page == 0)

	# Render current page text with inline Lupa highlights if active
	var raw_body: String = ""
	if current_page < pages_arr.size():
		raw_body = str(pages_arr[current_page])
	_body_rtl.text = _format_text_with_clues(raw_body, false, current_page)

	var raw_back: String = str(case_data.get("back_note", ""))
	if not raw_back.is_empty():
		_back_note_rtl.text = "[i]«%s»[/i]" % _format_text_with_clues(raw_back, true, 0)
	else:
		_back_note_rtl.text = "[i]Reverso sin anotaciones manuscritas.[/i]"

	_rebuild_lupa_tray()


func _apply_paper_style() -> void:
	var bg: Color = ThemeUI.PARCHMENT_BACK if is_back_side else ThemeUI.PARCHMENT
	var border: Color = ThemeUI.ACCENT_AMBER if lupa_active else ThemeUI.PARCHMENT_EDGE
	var bw: int = 3 if lupa_active else 2
	ThemeUI.style_panel(self, bg, border, bw, 14, 10, 6)


func _rebuild_lupa_tray() -> void:
	for child in _lupa_chips_flow.get_children():
		child.queue_free()

	_lupa_tray.visible = lupa_active
	if not lupa_active:
		return

	var visible_clues: Array[Dictionary] = _get_clues_for_view(is_back_side, current_page)
	var other_side_count: int = _count_clues_elsewhere(is_back_side, current_page)

	if visible_clues.is_empty():
		var empty_lbl: Label = Label.new()
		if other_side_count > 0:
			empty_lbl.text = "Sin puntos nuevos en esta vista. Revisá la otra página o volteá la pieza (%d punto(s))." % other_side_count
		else:
			empty_lbl.text = "No se detectan elementos adicionales en esta cara."
		ThemeUI.style_label(empty_lbl, 11, ThemeUI.TEXT_MUTED)
		_lupa_chips_flow.add_child(empty_lbl)
		return

	for clue in visible_clues:
		var cid: String = str(clue.get("id", ""))
		var lbl_txt: String = str(clue.get("label", "Elemento"))
		var is_anom: bool = bool(clue.get("is_anomaly", false))
		var inspected: bool = _inspected_clues.has(cid)

		var chip: Button = Button.new()
		if inspected:
			chip.text = ("⚠ %s" % lbl_txt) if is_anom else ("✓ %s" % lbl_txt)
			var bg: Color = ThemeUI.STAMP_RED if is_anom else ThemeUI.STAMP_GREEN
			var bd: Color = ThemeUI.STAMP_RED_LIGHT if is_anom else ThemeUI.STAMP_GREEN_LIGHT
			ThemeUI.style_button(chip, bg, bg.lightened(0.1), bd, Color.WHITE, 11, 8, 4)
		else:
			chip.text = "🔍 %s" % lbl_txt
			ThemeUI.style_button(chip, Color(0.24, 0.21, 0.15), Color(0.36, 0.30, 0.19), ThemeUI.ACCENT_AMBER, ThemeUI.ACCENT_CREAM, 11, 8, 4)

		chip.pressed.connect(_inspect_clue.bind(clue))
		_lupa_chips_flow.add_child(chip)

	if other_side_count > 0:
		var hint_lbl: Label = Label.new()
		var pages_arr: Array = _get_pages()
		if _flip_btn.visible and not is_back_side and _has_back_clues():
			hint_lbl.text = "  [💡 Hay indicios en el REVERSO]"
		elif pages_arr.size() > 1:
			hint_lbl.text = "  [💡 Revisá también la otra página]"
		else:
			hint_lbl.text = "  [💡 Hay indicios en la otra cara]"
		ThemeUI.style_label(hint_lbl, 11, ThemeUI.ACCENT_AMBER)
		_lupa_chips_flow.add_child(hint_lbl)


func _format_text_with_clues(raw_text: String, for_back: bool, page_idx: int) -> String:
	var escaped: String = raw_text.replace("[", "[lb]")
	if not lupa_active:
		return escaped

	var clues: Array[Dictionary] = _get_clues_for_view(for_back, page_idx)
	var out: String = escaped
	for clue in clues:
		var match_str: String = str(clue.get("match_text", "")).strip_edges()
		if match_str.is_empty():
			continue
		var cid: String = str(clue.get("id", ""))
		var is_anom: bool = bool(clue.get("is_anomaly", false))
		var inspected: bool = _inspected_clues.has(cid)

		var bg_hex: String = "#e7c96d"
		var fg_hex: String = "#1e1a14"
		if inspected:
			bg_hex = "#b83834" if is_anom else "#2e7a48"
			fg_hex = "#ffffff"

		var pos: int = out.find(match_str)
		if pos != -1:
			var replacement: String = "[url=%s][bgcolor=%s][color=%s][b]%s[/b][/color][/bgcolor][/url]" % [
				cid, bg_hex, fg_hex, match_str
			]
			out = out.substr(0, pos) + replacement + out.substr(pos + match_str.length())
	return out


func _on_rtl_meta_clicked(meta: Variant) -> void:
	if not lupa_active:
		return
	var target_id: String = str(meta)
	var clues_raw: Variant = case_data.get("clues", [])
	if typeof(clues_raw) != TYPE_ARRAY:
		return
	for item in (clues_raw as Array):
		if typeof(item) == TYPE_DICTIONARY and str((item as Dictionary).get("id", "")) == target_id:
			_inspect_clue(item as Dictionary)
			return


func _inspect_clue(clue: Dictionary) -> void:
	var cid: String = str(clue.get("id", ""))
	var label_txt: String = str(clue.get("label", "Indicio"))
	var note_txt: String = str(clue.get("note", ""))
	var is_anom: bool = bool(clue.get("is_anomaly", false))
	var case_code: String = str(case_data.get("code", "EXP"))

	var was_new: bool = not _inspected_clues.has(cid)
	_inspected_clues[cid] = true

	var recorded: bool = GameState.record_clue(case_code, "%s — %s" % [label_txt, note_txt], is_anom)
	AudioFoley.play_clue(is_anom)

	var prefix: String = "⚠ ANOMALÍA DETECTADA: " if is_anom else "✓ VERIFICADO: "
	_lupa_readout_lbl.text = "%s%s" % [prefix, note_txt]
	_lupa_readout_lbl.add_theme_color_override(
		"font_color",
		ThemeUI.STAMP_RED_LIGHT if is_anom else ThemeUI.STAMP_GREEN_LIGHT
	)
	_lupa_readout_lbl.visible = true

	_refresh_view()
	clue_inspected.emit(clue, was_new or recorded)


func _get_pages() -> Array:
	var raw: Variant = case_data.get("pages", [])
	if typeof(raw) == TYPE_ARRAY and not (raw as Array).is_empty():
		return raw as Array
	return ["(Documento sin texto)"]


func _classify_clue_location(clue: Dictionary) -> Dictionary:
	var match_txt: String = str(clue.get("match_text", "")).strip_edges()
	var label_txt: String = str(clue.get("label", "")).to_lower()
	var back_note: String = str(case_data.get("back_note", ""))
	var back_stamp: String = str(case_data.get("back_stamp", ""))

	if (not match_txt.is_empty() and (back_note.contains(match_txt) or back_stamp.contains(match_txt))) or label_txt.contains("reverso"):
		return {"is_back": true, "page": 0}

	var pages_arr: Array = _get_pages()
	if not match_txt.is_empty():
		for i in range(pages_arr.size()):
			if str(pages_arr[i]).contains(match_txt):
				return {"is_back": false, "page": i}

	# Header / date / seal clue -> show on front page 0
	return {"is_back": false, "page": 0}


func _get_clues_for_view(for_back: bool, page_idx: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var raw: Variant = case_data.get("clues", [])
	if typeof(raw) != TYPE_ARRAY:
		return result
	for item in (raw as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var cd: Dictionary = item as Dictionary
		var loc: Dictionary = _classify_clue_location(cd)
		if bool(loc["is_back"]) == for_back and int(loc["page"]) == page_idx:
			result.append(cd)
	return result


func _count_clues_elsewhere(for_back: bool, page_idx: int) -> int:
	var count: int = 0
	var raw: Variant = case_data.get("clues", [])
	if typeof(raw) != TYPE_ARRAY:
		return 0
	for item in (raw as Array):
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var loc: Dictionary = _classify_clue_location(item as Dictionary)
		if bool(loc["is_back"]) != for_back or int(loc["page"]) != page_idx:
			count += 1
	return count


func _has_back_clues() -> bool:
	var raw: Variant = case_data.get("clues", [])
	if typeof(raw) != TYPE_ARRAY:
		return false
	for item in (raw as Array):
		if typeof(item) == TYPE_DICTIONARY:
			var loc: Dictionary = _classify_clue_location(item as Dictionary)
			if bool(loc["is_back"]):
				return true
	return false


func _on_prev_page() -> void:
	if current_page > 0:
		current_page -= 1
		AudioFoley.play_flip()
		_refresh_view()
		page_changed.emit(current_page)


func _on_next_page() -> void:
	var pages_arr: Array = _get_pages()
	if current_page < pages_arr.size() - 1:
		current_page += 1
		AudioFoley.play_flip()
		_refresh_view()
		page_changed.emit(current_page)


func _on_flip_pressed() -> void:
	is_back_side = not is_back_side
	AudioFoley.play_flip()
	_refresh_view()
	document_flipped.emit(is_back_side)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_drag_offset = mb.position
				move_to_front()
				AudioFoley.play_paper()
			else:
				_dragging = false
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var parent_ctrl: Control = get_parent() as Control
		var target_pos: Vector2 = position + (mm.position - _drag_offset)
		if parent_ctrl != null:
			var max_x: float = maxf(8.0, parent_ctrl.size.x - size.x - 8.0)
			var max_y: float = maxf(8.0, parent_ctrl.size.y - size.y - 8.0)
			target_pos.x = clampf(target_pos.x, 8.0, max_x)
			target_pos.y = clampf(target_pos.y, 8.0, max_y)
		position = target_pos
