extends Control
## Main Papers-Please-inspired Archivist Desk workspace (1280x720, Subsuelo B).
## Connects GameState, CaseDeck, AudioFoley, DocumentCard, PixelArtGen, and desk_atmosphere.gdshader.

const ThemeUI = preload("res://scripts/ui/UITheme.gd")
const ArtGen = preload("res://scripts/ui/PixelArtGen.gd")
const DocCardClass = preload("res://scripts/ui/DocumentCard.gd")

signal week_completed()

var _queue: Array[Dictionary] = []
var _case_index: int = 0
var _current_case: Dictionary = {}
var _current_stamped: bool = false
var _lupa_active: bool = false
var _active_tab: int = 0

# HUD & Ticker
var _week_badge: Label
var _piece_lbl: Label
var _credits_lbl: Label
var _status_lbl: Label
var _lupa_btn: Button
var _save_btn: Button
var _mute_btn: Button
var _ticker_panel: PanelContainer
var _ticker_lbl: Label

# Left column: Booth & Binder
var _booth_tex: TextureRect
var _speaker_lbl: Label
var _dialogue_lbl: Label
var _tab_buttons: Array[Button] = []
var _tab_contents: Array[Control] = []
var _clues_box: VBoxContainer
var _notes_edit: TextEdit
var _figures_box: VBoxContainer
var _archive_box: VBoxContainer

# Right column: Wooden Desk, Document, Bribe, Audit Slip, Stamps
var _desk_stage: Control
var _doc_card: DocCardClass
var _bribe_panel: PanelContainer
var _bribe_sender_lbl: Label
var _bribe_text_lbl: Label
var _bribe_amount_lbl: Label

var _slip_panel: PanelContainer
var _slip_header_lbl: Label
var _slip_body_lbl: Label
var _slip_stats_lbl: Label
var _next_case_btn: Button

var _toast_panel: PanelContainer
var _toast_lbl: Label

var _btn_exhibit: Button
var _btn_reserve: Button
var _btn_destroy: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()
	_connect_signals()
	_populate_static_manual_tabs()
	_refresh_credits(GameState.credits)
	_refresh_notebook()
	_refresh_archive_tab()
	if not GameState.ticker_history.is_empty():
		_on_ticker_updated(GameState.ticker_history[GameState.ticker_history.size() - 1])


func start_week_shift(cases_queue: Array[Dictionary]) -> void:
	_queue = cases_queue.duplicate(true)
	_case_index = 0
	_lupa_active = false
	_update_lupa_button()
	_week_badge.text = "SEMANA %d · AÑO 2094" % GameState.week
	if _notes_edit != null and _notes_edit.text != GameState.player_notes:
		_notes_edit.text = GameState.player_notes
	_refresh_credits(GameState.credits)
	_refresh_notebook()
	_refresh_archive_tab()

	if _queue.is_empty():
		week_completed.emit()
		return

	_load_case_at_index(0)


func _connect_signals() -> void:
	if not GameState.money_changed.is_connected(_refresh_credits):
		GameState.money_changed.connect(_refresh_credits)
	if not GameState.ticker_updated.is_connected(_on_ticker_updated):
		GameState.ticker_updated.connect(_on_ticker_updated)
	if not GameState.notebook_updated.is_connected(_refresh_notebook):
		GameState.notebook_updated.connect(_refresh_notebook)
	if not GameState.archive_updated.is_connected(_refresh_archive_tab):
		GameState.archive_updated.connect(_refresh_archive_tab)


func _build_ui() -> void:
	# Base dark backdrop
	var bg_rect: ColorRect = ColorRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.color = ThemeUI.BG_VOID
	add_child(bg_rect)

	var root_vbox: VBoxContainer = VBoxContainer.new()
	root_vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_vbox.add_theme_constant_override("separation", 0)
	add_child(root_vbox)

	# === 1. TOP HUD BAR (42px) ===
	var hud_panel: PanelContainer = PanelContainer.new()
	hud_panel.custom_minimum_size = Vector2(0, 42)
	ThemeUI.style_panel(hud_panel, ThemeUI.BG_PANEL_DARK, ThemeUI.BORDER_DARK, 2, 10, 4)
	root_vbox.add_child(hud_panel)

	var hud_hbox: HBoxContainer = HBoxContainer.new()
	hud_hbox.add_theme_constant_override("separation", 12)
	hud_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hud_panel.add_child(hud_hbox)

	_week_badge = Label.new()
	_week_badge.text = "SEMANA 1 · AÑO 2094"
	ThemeUI.style_label(_week_badge, 14, ThemeUI.ACCENT_AMBER)
	hud_hbox.add_child(_week_badge)

	hud_hbox.add_child(_make_vsep())

	_piece_lbl = Label.new()
	_piece_lbl.text = "CAJA 1 · PIEZA 1 / 5"
	ThemeUI.style_label(_piece_lbl, 13, ThemeUI.TEXT_LIGHT)
	hud_hbox.add_child(_piece_lbl)

	hud_hbox.add_child(_make_vsep())

	_credits_lbl = Label.new()
	_credits_lbl.text = "CRÉDITOS: $30"
	ThemeUI.style_label(_credits_lbl, 14, ThemeUI.STAMP_GREEN_LIGHT)
	hud_hbox.add_child(_credits_lbl)

	hud_hbox.add_child(_make_vsep())

	_status_lbl = Label.new()
	_status_lbl.text = "Subsuelo B · Inspeccioná con Lupa y cotejá con el Manual."
	_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_status_lbl.clip_text = true
	ThemeUI.style_label(_status_lbl, 12, ThemeUI.TEXT_MUTED)
	hud_hbox.add_child(_status_lbl)

	_lupa_btn = Button.new()
	_lupa_btn.text = "🔍 LUPA [ESPACIO]: OFF"
	_lupa_btn.pressed.connect(_toggle_lupa)
	hud_hbox.add_child(_lupa_btn)
	_update_lupa_button()

	_save_btn = Button.new()
	_save_btn.text = "💾 GUARDAR"
	ThemeUI.style_button(_save_btn, ThemeUI.BG_PANEL_ALT, Color(0.24, 0.25, 0.22), ThemeUI.BORDER_MID, ThemeUI.TEXT_LIGHT, 12, 9, 4)
	_save_btn.pressed.connect(_on_save_pressed)
	hud_hbox.add_child(_save_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "🔊"
	ThemeUI.style_button(_mute_btn, ThemeUI.BG_PANEL_ALT, Color(0.24, 0.25, 0.22), ThemeUI.BORDER_MID, ThemeUI.TEXT_LIGHT, 13, 8, 4)
	_mute_btn.pressed.connect(_on_mute_pressed)
	hud_hbox.add_child(_mute_btn)

	# === 2. LIVE WORLD NEWS TICKER (28px) ===
	_ticker_panel = PanelContainer.new()
	_ticker_panel.custom_minimum_size = Vector2(0, 28)
	ThemeUI.style_panel(_ticker_panel, ThemeUI.BG_TICKER, ThemeUI.BORDER_DARK, 1, 10, 3)
	root_vbox.add_child(_ticker_panel)

	var ticker_hbox: HBoxContainer = HBoxContainer.new()
	ticker_hbox.add_theme_constant_override("separation", 10)
	_ticker_panel.add_child(ticker_hbox)

	var live_tag: Label = Label.new()
	live_tag.text = "📡 EN VIVO"
	ThemeUI.style_label(live_tag, 12, ThemeUI.ACCENT_AMBER)
	ticker_hbox.add_child(live_tag)

	_ticker_lbl = Label.new()
	_ticker_lbl.text = "BOLETÍN PLANETARIO · Subsuelo B del Archivo Único en turno activo."
	_ticker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticker_lbl.clip_text = true
	ThemeUI.style_label(_ticker_lbl, 12, ThemeUI.ACCENT_CREAM)
	ticker_hbox.add_child(_ticker_lbl)

	# === 3. MAIN WORKSPACE (Left Column + Right Wooden Desk) ===
	var work_hbox: HBoxContainer = HBoxContainer.new()
	work_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	work_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	work_hbox.add_theme_constant_override("separation", 4)
	root_vbox.add_child(work_hbox)

	_build_left_column(work_hbox)
	_build_right_desk(work_hbox)

	# === 4. FULLSCREEN ATMOSPHERIC LAMP & CRT SHADER OVERLAY ===
	var shader_overlay: ColorRect = ColorRect.new()
	shader_overlay.name = "DeskAtmosphereOverlay"
	shader_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	shader_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader_res: Shader = load("res://assets/shaders/desk_atmosphere.gdshader") as Shader
	if shader_res != null:
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = shader_res
		mat.set_shader_parameter("lamp_center", Vector2(0.64, 0.36))
		mat.set_shader_parameter("lamp_radius", 0.68)
		mat.set_shader_parameter("vignette_strength", 0.56)
		mat.set_shader_parameter("scanline_alpha", 0.055)
		mat.set_shader_parameter("flicker_amount", 0.02)
		shader_overlay.material = mat
	else:
		shader_overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	add_child(shader_overlay)


func _build_left_column(parent: HBoxContainer) -> void:
	var left_vbox: VBoxContainer = VBoxContainer.new()
	left_vbox.custom_minimum_size = Vector2(414, 0)
	left_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vbox.add_theme_constant_override("separation", 4)
	parent.add_child(left_vbox)

	# --- Basement Booth & Visitor Dialogue ---
	var booth_panel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(booth_panel, ThemeUI.BG_PANEL, ThemeUI.BORDER_MID, 2, 6, 6)
	left_vbox.add_child(booth_panel)

	var booth_vbox: VBoxContainer = VBoxContainer.new()
	booth_vbox.add_theme_constant_override("separation", 5)
	booth_panel.add_child(booth_vbox)

	var booth_frame: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(booth_frame, ThemeUI.BG_VOID, ThemeUI.BORDER_DARK, 2, 2, 2)
	booth_vbox.add_child(booth_frame)

	_booth_tex = TextureRect.new()
	_booth_tex.custom_minimum_size = Vector2(388, 168)
	_booth_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_booth_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_booth_tex.texture = ArtGen.create_booth_scene("chute")
	booth_frame.add_child(_booth_tex)

	_speaker_lbl = Label.new()
	_speaker_lbl.text = "Tubo Neumático · Subsuelo B"
	ThemeUI.style_label(_speaker_lbl, 13, ThemeUI.ACCENT_AMBER)
	booth_vbox.add_child(_speaker_lbl)

	var dlg_box: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(dlg_box, ThemeUI.BG_PANEL_DARK, ThemeUI.BORDER_MID, 1, 8, 6)
	dlg_box.custom_minimum_size = Vector2(0, 66)
	booth_vbox.add_child(dlg_box)

	_dialogue_lbl = Label.new()
	_dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_dialogue_lbl, 12, ThemeUI.TEXT_LIGHT)
	dlg_box.add_child(_dialogue_lbl)

	# --- Archivist Desk Binder (5 Tabs) ---
	var binder_panel: PanelContainer = PanelContainer.new()
	binder_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(binder_panel, ThemeUI.BG_PANEL, ThemeUI.BORDER_MID, 2, 6, 6)
	left_vbox.add_child(binder_panel)

	var binder_vbox: VBoxContainer = VBoxContainer.new()
	binder_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	binder_vbox.add_theme_constant_override("separation", 6)
	binder_panel.add_child(binder_vbox)

	var tab_strip: HBoxContainer = HBoxContainer.new()
	tab_strip.add_theme_constant_override("separation", 3)
	binder_vbox.add_child(tab_strip)

	var tab_names: Array[String] = ["REGLAS", "CRONO", "VERIF.", "LIBRETA", "ARCHIVO"]
	for i in range(tab_names.size()):
		var tb: Button = Button.new()
		tb.text = tab_names[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(_select_tab.bind(i))
		tab_strip.add_child(tb)
		_tab_buttons.append(tb)

	var content_holder: PanelContainer = PanelContainer.new()
	content_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(content_holder, ThemeUI.BG_PANEL_DARK, ThemeUI.BORDER_DARK, 2, 6, 6)
	binder_vbox.add_child(content_holder)

	for i in range(5):
		var sc: ScrollContainer = ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.visible = (i == 0)
		content_holder.add_child(sc)

		var inner: VBoxContainer = VBoxContainer.new()
		inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inner.add_theme_constant_override("separation", 7)
		sc.add_child(inner)
		_tab_contents.append(sc)

	# Build dynamic structure inside Tab 3 (LIBRETA) and Tab 4 (ARCHIVO)
	var libreta_inner: VBoxContainer = _tab_contents[3].get_child(0) as VBoxContainer

	var clues_hdr: Label = Label.new()
	clues_hdr.text = "INDICIOS DETECTADOS CON LUPA"
	ThemeUI.style_label(clues_hdr, 12, ThemeUI.ACCENT_AMBER)
	libreta_inner.add_child(clues_hdr)

	_clues_box = VBoxContainer.new()
	_clues_box.add_theme_constant_override("separation", 4)
	libreta_inner.add_child(_clues_box)

	libreta_inner.add_child(ThemeUI.make_separator(ThemeUI.BORDER_MID, 1))

	var notes_hdr: Label = Label.new()
	notes_hdr.text = "APUNTES PERSONALES (FIRMAS, FECHAS, SOSPECHAS)"
	ThemeUI.style_label(notes_hdr, 12, ThemeUI.ACCENT_AMBER)
	libreta_inner.add_child(notes_hdr)

	_notes_edit = TextEdit.new()
	_notes_edit.custom_minimum_size = Vector2(0, 74)
	_notes_edit.placeholder_text = "Escribí aquí tus notas de cruce (ej. Okafor murió en 2074, Herrera denunció a Solís)..."
	_notes_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_notes_edit.add_theme_font_size_override("font_size", 12)
	_notes_edit.add_theme_color_override("font_color", ThemeUI.ACCENT_CREAM)
	_notes_edit.add_theme_stylebox_override("normal", ThemeUI.make_box(Color(0.065, 0.07, 0.065), ThemeUI.BORDER_MID, 1, 6, 4))
	_notes_edit.text = GameState.player_notes
	_notes_edit.text_changed.connect(_on_notes_changed)
	libreta_inner.add_child(_notes_edit)

	libreta_inner.add_child(ThemeUI.make_separator(ThemeUI.BORDER_MID, 1))

	var figs_hdr: Label = Label.new()
	figs_hdr.text = "FIGURAS HISTÓRICAS Y CRUCES DE EXPEDIENTES"
	ThemeUI.style_label(figs_hdr, 12, ThemeUI.ACCENT_AMBER)
	libreta_inner.add_child(figs_hdr)

	_figures_box = VBoxContainer.new()
	_figures_box.add_theme_constant_override("separation", 5)
	libreta_inner.add_child(_figures_box)

	var arch_inner: VBoxContainer = _tab_contents[4].get_child(0) as VBoxContainer
	var arch_intro: Label = Label.new()
	arch_intro.text = "Expedientes sellados. Podés resolver piezas EN DUDA (Reserva) o desclasificar retroactivamente casos abiertos:"
	arch_intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(arch_intro, 11, ThemeUI.TEXT_MUTED)
	arch_inner.add_child(arch_intro)

	_archive_box = VBoxContainer.new()
	_archive_box.add_theme_constant_override("separation", 6)
	arch_inner.add_child(_archive_box)

	_select_tab(0, true)


func _build_right_desk(parent: HBoxContainer) -> void:
	var right_vbox: VBoxContainer = VBoxContainer.new()
	right_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vbox.add_theme_constant_override("separation", 0)
	parent.add_child(right_vbox)

	# --- Desk Stage (Tiled Walnut Wood + DocumentCard + Bribe + Audit Slip) ---
	_desk_stage = Control.new()
	_desk_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_desk_stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_desk_stage.clip_contents = true
	right_vbox.add_child(_desk_stage)

	var wood_bg: TextureRect = TextureRect.new()
	wood_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	wood_bg.texture = ArtGen.create_wood_desk_texture()
	wood_bg.stretch_mode = TextureRect.STRETCH_TILE
	wood_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wood_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desk_stage.add_child(wood_bg)

	# Subtle desk top strip legend
	var desk_hint: Label = Label.new()
	desk_hint.text = "MESA DE PERITAJE · SUBSUELO B   |   [ESPACIO] Lupa   ·   [1] Exhibir   ·   [2] Reserva   ·   [3] Destruir"
	desk_hint.position = Vector2(14, 8)
	ThemeUI.style_label(desk_hint, 11, Color(0.76, 0.67, 0.52, 0.72))
	desk_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_desk_stage.add_child(desk_hint)

	# Draggable DocumentCard
	_doc_card = DocCardClass.new()
	_doc_card.position = Vector2(56, 36)
	_doc_card.clue_inspected.connect(_on_clue_inspected)
	_desk_stage.add_child(_doc_card)

	# Physical Bribe Envelope Panel (appears on desk when case has a bribe)
	_bribe_panel = PanelContainer.new()
	_bribe_panel.visible = false
	_bribe_panel.custom_minimum_size = Vector2(240, 178)
	_bribe_panel.size = Vector2(246, 188)
	_bribe_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_bribe_panel.offset_left = -260
	_bribe_panel.offset_top = -204
	_bribe_panel.offset_right = -14
	_bribe_panel.offset_bottom = -14
	ThemeUI.style_panel(_bribe_panel, ThemeUI.BRIBE_BG, ThemeUI.BRIBE_BORDER, 3, 10, 8, 5)
	_desk_stage.add_child(_bribe_panel)

	var bribe_vbox: VBoxContainer = VBoxContainer.new()
	bribe_vbox.add_theme_constant_override("separation", 5)
	_bribe_panel.add_child(bribe_vbox)

	var bribe_seal: Label = Label.new()
	bribe_seal.text = "✉ SOBRE LACRADO · OFERTA PRIVADA"
	ThemeUI.style_label(bribe_seal, 11, ThemeUI.BRIBE_BORDER)
	bribe_vbox.add_child(bribe_seal)

	_bribe_sender_lbl = Label.new()
	ThemeUI.style_label(_bribe_sender_lbl, 13, ThemeUI.PARCHMENT_INK)
	bribe_vbox.add_child(_bribe_sender_lbl)

	bribe_vbox.add_child(ThemeUI.make_separator(ThemeUI.BRIBE_BORDER, 1))

	_bribe_text_lbl = Label.new()
	_bribe_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_bribe_text_lbl, 11, Color(0.22, 0.16, 0.12))
	bribe_vbox.add_child(_bribe_text_lbl)

	_bribe_amount_lbl = Label.new()
	_bribe_amount_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_bribe_amount_lbl, 12, ThemeUI.BRIBE_BORDER)
	bribe_vbox.add_child(_bribe_amount_lbl)

	# Floating Toast Notification (for saves & retroactive declassification)
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_toast_panel.offset_left = 120
	_toast_panel.offset_right = -120
	_toast_panel.offset_top = 34
	_toast_panel.offset_bottom = 70
	ThemeUI.style_panel(_toast_panel, Color(0.11, 0.10, 0.08, 0.96), ThemeUI.ACCENT_AMBER, 2, 12, 6, 4)
	_desk_stage.add_child(_toast_panel)

	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_toast_lbl, 12, ThemeUI.ACCENT_AMBER)
	_toast_panel.add_child(_toast_lbl)

	# Supervisor Audit Slip Popup (after stamping)
	_slip_panel = PanelContainer.new()
	_slip_panel.visible = false
	_slip_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_slip_panel.offset_left = 36
	_slip_panel.offset_right = -36
	_slip_panel.offset_top = -182
	_slip_panel.offset_bottom = -12
	ThemeUI.style_panel(_slip_panel, Color(0.10, 0.11, 0.10, 0.97), ThemeUI.BORDER_WARM, 3, 14, 10, 6)
	_desk_stage.add_child(_slip_panel)

	var slip_vbox: VBoxContainer = VBoxContainer.new()
	slip_vbox.add_theme_constant_override("separation", 6)
	_slip_panel.add_child(slip_vbox)

	_slip_header_lbl = Label.new()
	ThemeUI.style_label(_slip_header_lbl, 14, ThemeUI.ACCENT_AMBER)
	slip_vbox.add_child(_slip_header_lbl)

	_slip_body_lbl = Label.new()
	_slip_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_slip_body_lbl, 13, ThemeUI.TEXT_LIGHT)
	slip_vbox.add_child(_slip_body_lbl)

	var slip_footer: HBoxContainer = HBoxContainer.new()
	slip_footer.add_theme_constant_override("separation", 12)
	slip_vbox.add_child(slip_footer)

	_slip_stats_lbl = Label.new()
	_slip_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slip_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_slip_stats_lbl, 12, ThemeUI.ACCENT_CREAM)
	slip_footer.add_child(_slip_stats_lbl)

	_next_case_btn = Button.new()
	_next_case_btn.text = "SIGUIENTE PIEZA ▶"
	ThemeUI.style_button(_next_case_btn, ThemeUI.STAMP_GREEN, ThemeUI.STAMP_GREEN_HOVER, ThemeUI.STAMP_GREEN_LIGHT, Color.WHITE, 14, 16, 8)
	_next_case_btn.pressed.connect(_on_next_case_pressed)
	slip_footer.add_child(_next_case_btn)

	# --- Bottom Stamp Action Bar (64px) ---
	var stamp_bar: PanelContainer = PanelContainer.new()
	stamp_bar.custom_minimum_size = Vector2(0, 64)
	ThemeUI.style_panel(stamp_bar, ThemeUI.BG_PANEL_DARK, ThemeUI.BORDER_DARK, 2, 12, 8)
	right_vbox.add_child(stamp_bar)

	var stamp_hbox: HBoxContainer = HBoxContainer.new()
	stamp_hbox.add_theme_constant_override("separation", 12)
	stamp_bar.add_child(stamp_hbox)

	_btn_exhibit = Button.new()
	_btn_exhibit.text = "★ EXHIBIR (Verdadero)"
	_btn_exhibit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_button(_btn_exhibit, ThemeUI.STAMP_GREEN, ThemeUI.STAMP_GREEN_HOVER, ThemeUI.STAMP_GREEN_LIGHT, Color.WHITE, 15, 10, 10)
	_btn_exhibit.pressed.connect(_on_stamp_pressed.bind(GameState.ACTION_EXHIBIT))
	stamp_hbox.add_child(_btn_exhibit)

	_btn_reserve = Button.new()
	_btn_reserve.text = "■ RESERVA SECRETA (En Duda)"
	_btn_reserve.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_button(_btn_reserve, ThemeUI.STAMP_BLUE, ThemeUI.STAMP_BLUE_HOVER, ThemeUI.STAMP_BLUE_LIGHT, Color.WHITE, 15, 10, 10)
	_btn_reserve.pressed.connect(_on_stamp_pressed.bind(GameState.ACTION_RESERVE))
	stamp_hbox.add_child(_btn_reserve)

	_btn_destroy = Button.new()
	_btn_destroy.text = "✖ DESTRUIR (Falso / Purgar)"
	_btn_destroy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_button(_btn_destroy, ThemeUI.STAMP_RED, ThemeUI.STAMP_RED_HOVER, ThemeUI.STAMP_RED_LIGHT, Color.WHITE, 15, 10, 10)
	_btn_destroy.pressed.connect(_on_stamp_pressed.bind(GameState.ACTION_DESTROY))
	stamp_hbox.add_child(_btn_destroy)


func _populate_static_manual_tabs() -> void:
	var manual: Dictionary = CaseDeck.get_manual()

	# Tab 0: REGLAS
	var rules_box: VBoxContainer = _tab_contents[0].get_child(0) as VBoxContainer
	var rules_raw: Variant = manual.get("rules", [])
	if typeof(rules_raw) == TYPE_ARRAY:
		for item in (rules_raw as Array):
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var rd: Dictionary = item as Dictionary
			var card: PanelContainer = PanelContainer.new()
			ThemeUI.style_panel(card, ThemeUI.BG_PANEL, ThemeUI.BORDER_MID, 1, 8, 6)
			rules_box.add_child(card)

			var vb: VBoxContainer = VBoxContainer.new()
			vb.add_theme_constant_override("separation", 3)
			card.add_child(vb)

			var tag_str: String = str(rd.get("tag", ""))
			var title_col: Color = ThemeUI.ACCENT_AMBER
			if tag_str == "EXHIBIR":
				title_col = ThemeUI.STAMP_GREEN_LIGHT
			elif tag_str == "DESTRUIR":
				title_col = ThemeUI.STAMP_RED_LIGHT
			elif tag_str == "RESERVA SECRETA":
				title_col = ThemeUI.STAMP_BLUE_LIGHT

			var tl: Label = Label.new()
			tl.text = str(rd.get("title", "Regla"))
			ThemeUI.style_label(tl, 12, title_col)
			vb.add_child(tl)

			var bl: Label = Label.new()
			bl.text = str(rd.get("text", ""))
			bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_label(bl, 11, ThemeUI.TEXT_LIGHT)
			vb.add_child(bl)

	# Tab 1: CRONOLOGÍA
	var crono_box: VBoxContainer = _tab_contents[1].get_child(0) as VBoxContainer
	var timeline_raw: Variant = manual.get("timeline", [])
	if typeof(timeline_raw) == TYPE_ARRAY:
		for item in (timeline_raw as Array):
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var td: Dictionary = item as Dictionary
			var card: PanelContainer = PanelContainer.new()
			ThemeUI.style_panel(card, ThemeUI.BG_PANEL, ThemeUI.BORDER_MID, 1, 8, 5)
			crono_box.add_child(card)

			var vb: VBoxContainer = VBoxContainer.new()
			vb.add_theme_constant_override("separation", 2)
			card.add_child(vb)

			var yr: String = str(td.get("year", ""))
			var ttl: String = str(td.get("title", ""))
			var head: Label = Label.new()
			head.text = "[%s] %s" % [yr, ttl]
			head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_label(head, 12, ThemeUI.ACCENT_AMBER)
			vb.add_child(head)

			var body: Label = Label.new()
			body.text = str(td.get("text", ""))
			body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_label(body, 11, ThemeUI.TEXT_LIGHT)
			vb.add_child(body)

	# Tab 2: VERIFICACIÓN (Sellos Oficiales + Normas)
	var verif_box: VBoxContainer = _tab_contents[2].get_child(0) as VBoxContainer

	var seals_hdr: Label = Label.new()
	seals_hdr.text = "SELLOS OFICIALES DE ÉPOCA"
	ThemeUI.style_label(seals_hdr, 12, ThemeUI.ACCENT_AMBER)
	verif_box.add_child(seals_hdr)

	var seals_raw: Variant = manual.get("official_seals", [])
	if typeof(seals_raw) == TYPE_ARRAY:
		for item in (seals_raw as Array):
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var sd: Dictionary = item as Dictionary
			var scard: PanelContainer = PanelContainer.new()
			ThemeUI.style_panel(scard, ThemeUI.PARCHMENT, ThemeUI.PARCHMENT_EDGE, 2, 8, 5)
			verif_box.add_child(scard)

			var shb: HBoxContainer = HBoxContainer.new()
			shb.add_theme_constant_override("separation", 8)
			scard.add_child(shb)

			var sym: String = str(sd.get("symbol", "○○○○○"))
			var icon: TextureRect = TextureRect.new()
			icon.custom_minimum_size = Vector2(38, 38)
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.texture = ArtGen.create_seal_icon(sym)
			shb.add_child(icon)

			var svb: VBoxContainer = VBoxContainer.new()
			svb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			svb.add_theme_constant_override("separation", 1)
			shb.add_child(svb)

			var sname: Label = Label.new()
			sname.text = "%s (%s)" % [str(sd.get("name", "")), sym]
			sname.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_label(sname, 12, ThemeUI.PARCHMENT_INK)
			svb.add_child(sname)

			var sera: Label = Label.new()
			sera.text = "%s · Vigencia: %s" % [str(sd.get("era", "")), str(sd.get("valid_years", ""))]
			sera.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_label(sera, 11, ThemeUI.PARCHMENT_MUTED)
			svb.add_child(sera)

	verif_box.add_child(ThemeUI.make_separator(ThemeUI.BORDER_MID, 1))

	var norms_hdr: Label = Label.new()
	norms_hdr.text = "PROTOCOLOS DE VERIFICACIÓN"
	ThemeUI.style_label(norms_hdr, 12, ThemeUI.ACCENT_AMBER)
	verif_box.add_child(norms_hdr)

	var verif_raw: Variant = manual.get("verification", [])
	if typeof(verif_raw) == TYPE_ARRAY:
		for item in (verif_raw as Array):
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var vd: Dictionary = item as Dictionary
			var vcard: PanelContainer = PanelContainer.new()
			ThemeUI.style_panel(vcard, ThemeUI.BG_PANEL, ThemeUI.BORDER_MID, 1, 8, 5)
			verif_box.add_child(vcard)

			var vvb: VBoxContainer = VBoxContainer.new()
			vvb.add_theme_constant_override("separation", 2)
			vcard.add_child(vvb)

			var vt: Label = Label.new()
			vt.text = str(vd.get("title", ""))
			vt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_label(vt, 12, ThemeUI.ACCENT_CREAM)
			vvb.add_child(vt)

			var vb_lbl: Label = Label.new()
			vb_lbl.text = str(vd.get("text", ""))
			vb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_label(vb_lbl, 11, ThemeUI.TEXT_LIGHT)
			vvb.add_child(vb_lbl)


func _load_case_at_index(idx: int) -> void:
	if idx < 0 or idx >= _queue.size():
		week_completed.emit()
		return

	_case_index = idx
	_current_case = _queue[idx]
	_current_stamped = false

	_piece_lbl.text = "CAJA %d · PIEZA %d / %d" % [GameState.week, _case_index + 1, _queue.size()]
	_status_lbl.text = "Expediente %s en mesa. Activá LUPA [Espacio] o revisá el Manual." % str(_current_case.get("code", ""))

	# Update booth scene & visitor dialogue
	var visitor: String = str(_current_case.get("visitor_type", "chute"))
	_booth_tex.texture = ArtGen.create_booth_scene(visitor)
	_speaker_lbl.text = str(_current_case.get("speaker", "Tubo Neumático"))
	_dialogue_lbl.text = str(_current_case.get("dialogue", ""))

	# Load into DocumentCard & animate drop onto wooden desk
	_doc_card.load_case(_current_case)
	_doc_card.set_lupa_active(_lupa_active)

	var target_x: float = maxf(24.0, (_desk_stage.size.x - _doc_card.size.x) * 0.44)
	var target_y: float = 34.0
	if target_x < 24.0:
		target_x = 42.0
	_doc_card.position = Vector2(target_x, -120.0)
	var tw: Tween = create_tween()
	tw.tween_property(_doc_card, "position", Vector2(target_x, target_y), 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Show or hide physical bribe envelope
	var raw_bribe: Variant = _current_case.get("bribe", null)
	if typeof(raw_bribe) == TYPE_DICTIONARY:
		var bd: Dictionary = raw_bribe as Dictionary
		_bribe_sender_lbl.text = str(bd.get("sender", "Emisario Privado"))
		_bribe_text_lbl.text = str(bd.get("text", ""))
		var amt: int = int(bd.get("amount", 0))
		var act_es: String = GameState._action_label_es(GameState.normalize_action(str(bd.get("target_action", "destroy"))))
		_bribe_amount_lbl.text = "OFERTA: +$%d CRÉDITOS SI APLICÁS «%s»" % [amt, act_es]
		_bribe_panel.visible = true
		_bribe_panel.move_to_front()
	else:
		_bribe_panel.visible = false

	_slip_panel.visible = false
	_set_stamps_enabled(true)
	AudioFoley.play_box_drop()


func _on_stamp_pressed(action: String) -> void:
	if _current_stamped or _current_case.is_empty():
		return

	_current_stamped = true
	_set_stamps_enabled(false)
	_bribe_panel.visible = false

	AudioFoley.play_stamp(action)
	_doc_card.play_stamp_effect(action)

	var result: Dictionary = GameState.apply_verdict(_current_case, action)
	var is_good: bool = bool(result.get("is_good", true))
	AudioFoley.play_slip(is_good)

	# Show Supervisor Audit Slip
	var act_label: String = GameState._action_label_es(str(result.get("action", action)))
	_slip_header_lbl.text = "BOLETA DE AUDITORÍA · SELLO APLICADO: %s" % act_label
	_slip_header_lbl.add_theme_color_override("font_color", ThemeUI.get_action_color(action))
	_slip_body_lbl.text = str(result.get("slip", ""))

	var parts: Array[String] = []
	var bonus: int = int(result.get("bonus", 0))
	var bribe: int = int(result.get("bribe", 0))
	var fine: int = int(result.get("fine", 0))
	if bonus > 0:
		parts.append("Bonificación: +$%d" % bonus)
	if bribe > 0:
		parts.append("Soborno cobrado: +$%d" % bribe)
	if fine > 0:
		parts.append("Multa: -$%d" % fine)
	if bonus == 0 and bribe == 0 and fine == 0:
		parts.append("Sin movimiento monetario")
	parts.append("Hegemonía: %+d" % int(result.get("hegemony_delta", 0)))
	parts.append("Conciencia: %+d" % int(result.get("consciousness_delta", 0)))
	_slip_stats_lbl.text = "  |  ".join(parts)

	var is_last: bool = (_case_index >= _queue.size() - 1)
	_next_case_btn.text = "CERRAR SEMANA Y VER SEMANARIO ▶" if is_last else "SIGUIENTE PIEZA ▶"

	_slip_panel.visible = true
	_slip_panel.move_to_front()
	_status_lbl.text = "Expediente sellado (%s). Revisá la boleta y continuá." % act_label
	_refresh_notebook()
	_refresh_archive_tab()


func _on_next_case_pressed() -> void:
	AudioFoley.play_click()
	if _case_index >= _queue.size() - 1:
		GameState.save_game()
		week_completed.emit()
	else:
		_load_case_at_index(_case_index + 1)


func _on_clue_inspected(clue: Dictionary, _was_new: bool) -> void:
	var is_anom: bool = bool(clue.get("is_anomaly", false))
	var lbl_txt: String = str(clue.get("label", "Indicio"))
	_status_lbl.text = ("⚠ ANOMALÍA ANOTADA EN LIBRETA: %s" % lbl_txt) if is_anom else ("✓ INDICIO VERIFICADO: %s" % lbl_txt)
	_refresh_notebook()


func _refresh_notebook() -> void:
	# 1. Auto clues
	for c in _clues_box.get_children():
		c.queue_free()

	if GameState.auto_clues.is_empty():
		var empty_c: Label = Label.new()
		empty_c.text = "Todavía no registraste indicios con la Lupa [Espacio]."
		empty_c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(empty_c, 11, ThemeUI.TEXT_MUTED)
		_clues_box.add_child(empty_c)
	else:
		for i in range(GameState.auto_clues.size() - 1, -1, -1):
			var cl: Dictionary = GameState.auto_clues[i]
			var is_anom: bool = bool(cl.get("is_anomaly", false))
			var code: String = str(cl.get("case_code", ""))
			var txt: String = str(cl.get("text", ""))

			var p: PanelContainer = PanelContainer.new()
			var bd: Color = ThemeUI.STAMP_RED_LIGHT if is_anom else ThemeUI.STAMP_GREEN_LIGHT
			ThemeUI.style_panel(p, ThemeUI.BG_PANEL, bd, 1, 6, 4)
			_clues_box.add_child(p)

			var l: Label = Label.new()
			l.text = "[%s] %s %s" % [code, "⚠" if is_anom else "✓", txt]
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_label(l, 11, ThemeUI.STAMP_RED_LIGHT if is_anom else ThemeUI.TEXT_LIGHT)
			p.add_child(l)

	# 2. Figures & Cross-References
	for c in _figures_box.get_children():
		c.queue_free()

	var all_figs: Array = CaseDeck.get_figures()
	for fig_raw in all_figs:
		if typeof(fig_raw) != TYPE_DICTIONARY:
			continue
		var fig: Dictionary = fig_raw as Dictionary
		var fid: String = str(fig.get("id", ""))
		var seen: bool = bool(GameState.seen_figures.get(fid, false))
		var refs: Array[Dictionary] = CaseDeck.get_cross_references(fid)

		var fcard: PanelContainer = PanelContainer.new()
		var fborder: Color = ThemeUI.BORDER_WARM if seen else ThemeUI.BORDER_MID
		ThemeUI.style_panel(fcard, ThemeUI.BG_PANEL, fborder, 1, 7, 5)
		_figures_box.add_child(fcard)

		var fvb: VBoxContainer = VBoxContainer.new()
		fvb.add_theme_constant_override("separation", 2)
		fcard.add_child(fvb)

		var badge: String = " [VISTA EN TURNO]" if seen else " [REGISTRO BASE]"
		var fname: Label = Label.new()
		fname.text = "%s (%s)%s" % [str(fig.get("name", "")), str(fig.get("era", "")), badge]
		fname.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(fname, 12, ThemeUI.ACCENT_AMBER if seen else ThemeUI.ACCENT_CREAM)
		fvb.add_child(fname)

		var frole: Label = Label.new()
		frole.text = "%s · %s" % [str(fig.get("role", "")), str(fig.get("status_default", ""))]
		frole.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(frole, 11, ThemeUI.STAMP_BLUE_LIGHT)
		fvb.add_child(frole)

		var fbio: Label = Label.new()
		fbio.text = str(fig.get("bio", ""))
		fbio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(fbio, 11, ThemeUI.TEXT_LIGHT)
		fvb.add_child(fbio)

		if not refs.is_empty():
			var ref_codes: Array[String] = []
			for r in refs:
				ref_codes.append("%s (%s)" % [str(r.get("code", "")), str(r.get("status_label", ""))])
			var fref: Label = Label.new()
			fref.text = "↳ Cruces sellados: " + ", ".join(ref_codes)
			fref.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_label(fref, 11, ThemeUI.STAMP_GREEN_LIGHT)
			fvb.add_child(fref)

	# Update tab badge count
	if _tab_buttons.size() >= 4:
		var ccount: int = GameState.auto_clues.size()
		_tab_buttons[3].text = "LIBRETA(%d)" % ccount if ccount > 0 else "LIBRETA"


func _refresh_archive_tab() -> void:
	for c in _archive_box.get_children():
		c.queue_free()

	if _tab_buttons.size() >= 5:
		var acount: int = GameState.validated_cases.size()
		_tab_buttons[4].text = "ARCHIVO(%d)" % acount if acount > 0 else "ARCHIVO"

	if GameState.validated_cases.is_empty():
		var empty_a: Label = Label.new()
		empty_a.text = "Aún no sellaste ningún expediente en esta semana."
		empty_a.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(empty_a, 11, ThemeUI.TEXT_MUTED)
		_archive_box.add_child(empty_a)
		return

	for i in range(GameState.validated_cases.size() - 1, -1, -1):
		var entry: Dictionary = GameState.validated_cases[i]
		var cid: String = str(entry.get("case_id", ""))
		var code: String = str(entry.get("code", ""))
		var title: String = str(entry.get("title", ""))
		var action: String = str(entry.get("action", GameState.ACTION_RESERVE))
		var status_lbl: String = str(entry.get("status_label", action.to_upper()))
		var can_retro: bool = bool(entry.get("can_retro_declassify", false))
		var retro_changed: bool = bool(entry.get("retro_changed", false))

		var acard: PanelContainer = PanelContainer.new()
		ThemeUI.style_panel(acard, ThemeUI.BG_PANEL, ThemeUI.get_action_color(action), 2, 8, 6)
		_archive_box.add_child(acard)

		var avb: VBoxContainer = VBoxContainer.new()
		avb.add_theme_constant_override("separation", 4)
		acard.add_child(avb)

		var top_lbl: Label = Label.new()
		top_lbl.text = "%s · %s" % [code, title]
		top_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(top_lbl, 12, ThemeUI.ACCENT_CREAM)
		avb.add_child(top_lbl)

		var st_lbl: Label = Label.new()
		var retro_tag: String = "  [RECTIFICADO]" if retro_changed else ""
		st_lbl.text = "Estado actual: %s%s" % [status_lbl, retro_tag]
		st_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(st_lbl, 11, ThemeUI.get_action_color(action))
		avb.add_child(st_lbl)

		# Action buttons for Reserve resolution OR Retroactive Declassification
		if action == GameState.ACTION_RESERVE:
			var btn_row: HBoxContainer = HBoxContainer.new()
			btn_row.add_theme_constant_override("separation", 6)
			avb.add_child(btn_row)

			var b_ex: Button = Button.new()
			b_ex.text = "★ RESOLVER: EXHIBIR"
			b_ex.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ThemeUI.style_button(b_ex, ThemeUI.STAMP_GREEN, ThemeUI.STAMP_GREEN_HOVER, ThemeUI.STAMP_GREEN_LIGHT, Color.WHITE, 11, 6, 4)
			b_ex.pressed.connect(_on_reclassify_clicked.bind(cid, GameState.ACTION_EXHIBIT))
			btn_row.add_child(b_ex)

			var b_de: Button = Button.new()
			b_de.text = "✖ RESOLVER: DESTRUIR"
			b_de.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ThemeUI.style_button(b_de, ThemeUI.STAMP_RED, ThemeUI.STAMP_RED_HOVER, ThemeUI.STAMP_RED_LIGHT, Color.WHITE, 11, 6, 4)
			b_de.pressed.connect(_on_reclassify_clicked.bind(cid, GameState.ACTION_DESTROY))
			btn_row.add_child(b_de)
		elif can_retro and not retro_changed:
			var retro_btn: Button = Button.new()
			if action == GameState.ACTION_DESTROY:
				retro_btn.text = "⚡ DESCLASIFICAR RETROACTIVAMENTE (EXHIBIR)"
				ThemeUI.style_button(retro_btn, Color(0.38, 0.24, 0.08), Color(0.52, 0.34, 0.10), ThemeUI.ACCENT_AMBER, ThemeUI.ACCENT_CREAM, 11, 8, 5)
				retro_btn.pressed.connect(_on_reclassify_clicked.bind(cid, GameState.ACTION_EXHIBIT))
			else:
				retro_btn.text = "⚡ RETRACTAR / RETIRAR DE VITRINA"
				ThemeUI.style_button(retro_btn, Color(0.36, 0.16, 0.16), Color(0.48, 0.22, 0.20), ThemeUI.STAMP_RED_LIGHT, ThemeUI.ACCENT_CREAM, 11, 8, 5)
				retro_btn.pressed.connect(_on_reclassify_clicked.bind(cid, GameState.ACTION_DESTROY))
			avb.add_child(retro_btn)


func _on_reclassify_clicked(case_id: String, new_action: String) -> void:
	var res: Dictionary = GameState.reclassify_case(case_id, new_action)
	if not bool(res.get("ok", false)):
		_show_toast(str(res.get("error", "No se pudo reclasificar el expediente.")))
		AudioFoley.play_slip(false)
		return

	AudioFoley.play_stamp(new_action)
	AudioFoley.play_slip(true)
	var code: String = str(res.get("code", case_id))
	var st: String = str(res.get("status_label", new_action.to_upper()))
	var net: int = int(res.get("net_money", 0))
	var msg: String = "⚡ %s actualizado a %s (%+d cr · Semanario actualizado)" % [code, st, net]
	_show_toast(msg)
	_status_lbl.text = msg
	_refresh_archive_tab()
	_refresh_notebook()


func _select_tab(idx: int, silent: bool = false) -> void:
	_active_tab = idx
	if not silent:
		AudioFoley.play_click()
	for i in range(_tab_buttons.size()):
		var active: bool = (i == idx)
		var bg: Color = Color(0.28, 0.24, 0.16) if active else ThemeUI.BG_PANEL_ALT
		var bd: Color = ThemeUI.ACCENT_AMBER if active else ThemeUI.BORDER_MID
		var fg: Color = ThemeUI.ACCENT_AMBER if active else ThemeUI.TEXT_LIGHT
		ThemeUI.style_button(_tab_buttons[i], bg, bg.lightened(0.08), bd, fg, 11, 4, 5)
		_tab_contents[i].visible = active


func _toggle_lupa() -> void:
	_lupa_active = not _lupa_active
	AudioFoley.play_click()
	_update_lupa_button()
	_doc_card.set_lupa_active(_lupa_active)
	if _lupa_active:
		_status_lbl.text = "🔍 LUPA ACTIVA — Hacé clic en textos resaltados o etiquetas de cotejo en la pieza."
	else:
		_status_lbl.text = "Lupa desactivada. Arrastrá la pieza o sellá el expediente."


func _update_lupa_button() -> void:
	if _lupa_active:
		_lupa_btn.text = "🔍 LUPA [ESPACIO]: ON"
		ThemeUI.style_button(_lupa_btn, Color(0.45, 0.33, 0.12), Color(0.56, 0.42, 0.16), ThemeUI.ACCENT_AMBER, Color.WHITE, 12, 10, 4)
	else:
		_lupa_btn.text = "🔍 LUPA [ESPACIO]: OFF"
		ThemeUI.style_button(_lupa_btn, ThemeUI.BG_PANEL_ALT, Color(0.24, 0.25, 0.22), ThemeUI.BORDER_MID, ThemeUI.TEXT_LIGHT, 12, 10, 4)


func _on_save_pressed() -> void:
	AudioFoley.play_click()
	var ok: bool = GameState.save_game()
	_show_toast("💾 Partida guardada en disco." if ok else "Error al guardar partida.")


func _on_mute_pressed() -> void:
	var muted: bool = AudioFoley.toggle_mute()
	_mute_btn.text = "🔇" if muted else "🔊"
	if not muted:
		AudioFoley.play_click()


func _on_notes_changed() -> void:
	GameState.set_player_notes(_notes_edit.text)


func _refresh_credits(amount: int) -> void:
	_credits_lbl.text = "CRÉDITOS: $%d" % amount
	_credits_lbl.add_theme_color_override(
		"font_color",
		ThemeUI.STAMP_RED_LIGHT if amount < 0 else ThemeUI.STAMP_GREEN_LIGHT
	)


func _on_ticker_updated(text: String) -> void:
	_ticker_lbl.text = text
	# Brief warm flash on the live news ticker
	_ticker_panel.modulate = Color(1.35, 1.25, 1.0, 1.0)
	var tw: Tween = create_tween()
	tw.tween_property(_ticker_panel, "modulate", Color.WHITE, 0.45)


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_panel.modulate = Color.WHITE
	_toast_panel.move_to_front()
	var tw: Tween = create_tween()
	tw.tween_interval(3.0)
	tw.tween_property(_toast_panel, "modulate", Color(1, 1, 1, 0), 0.35)
	tw.tween_callback(func() -> void: _toast_panel.visible = false)


func _set_stamps_enabled(enabled: bool) -> void:
	_btn_exhibit.disabled = not enabled
	_btn_reserve.disabled = not enabled
	_btn_destroy.disabled = not enabled


func _make_vsep() -> ColorRect:
	var sep: ColorRect = ColorRect.new()
	sep.color = ThemeUI.BORDER_MID
	sep.custom_minimum_size = Vector2(2, 22)
	return sep


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	# Never hijack keyboard shortcuts while typing inside the Notebook TextEdit
	if _notes_edit != null and _notes_edit.has_focus():
		return

	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo:
			if ke.keycode == KEY_SPACE:
				_toggle_lupa()
				get_viewport().set_input_as_handled()
			elif not _current_stamped:
				if ke.keycode == KEY_1:
					_on_stamp_pressed(GameState.ACTION_EXHIBIT)
					get_viewport().set_input_as_handled()
				elif ke.keycode == KEY_2:
					_on_stamp_pressed(GameState.ACTION_RESERVE)
					get_viewport().set_input_as_handled()
				elif ke.keycode == KEY_3:
					_on_stamp_pressed(GameState.ACTION_DESTROY)
					get_viewport().set_input_as_handled()
