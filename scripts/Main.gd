extends Control
## Root scene controller for Proyecto Archivo (v0.1.0-alpha, MIT).
## Orchestrates TitleScreen -> OpeningGazetteScreen -> DeskScene -> SemanarioScreen -> LedgerScreen -> EpilogueScreen.

const DESK_SCENE_RES: PackedScene = preload("res://scenes/desk/DeskScene.tscn")
const ThemeUI = preload("res://scripts/ui/UITheme.gd")
const ArtGen = preload("res://scripts/ui/PixelArtGen.gd")

var _title_screen: Control
var _continue_btn: Button

var _opening_screen: Control
var _open_date_lbl: Label
var _open_headline_lbl: Label
var _open_elite_lbl: Label
var _open_worker_lbl: Label
var _open_directive_lbl: Label

var _desk_scene: Control

var _semanario_screen: Control
var _sem_header_lbl: Label
var _sem_elite_list: VBoxContainer
var _sem_worker_list: VBoxContainer
var _sem_stats_lbl: Label

var _ledger_screen: Control
var _ledger_summary_lbl: Label
var _ledger_proj_lbl: Label
var _chk_rent: CheckBox
var _chk_food: CheckBox
var _chk_heat: CheckBox
var _chk_meds: CheckBox
var _chk_luxury: CheckBox
var _ledger_family_box: VBoxContainer
var _ledger_bars_box: VBoxContainer
var _ledger_confirm_btn: Button

var _epilogue_screen: Control
var _epi_title_lbl: Label
var _epi_body_lbl: Label
var _epi_alert_lbl: Label
var _epi_family_box: VBoxContainer
var _epi_decisions_box: VBoxContainer
var _epi_stats_lbl: Label

var _global_vignette: ColorRect


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_all_screens()
	_show_title_screen()


func _exit_tree() -> void:
	ArtGen.clear_cache()


func _build_all_screens() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = ThemeUI.BG_VOID
	add_child(bg)

	_build_title_screen()
	_build_opening_screen()
	_build_desk_screen()
	_build_semanario_screen()
	_build_ledger_screen()
	_build_epilogue_screen()

	# Subtle shared basement lamp vignette for menu/newspaper/ledger screens (hidden when DeskScene runs its own)
	_global_vignette = ColorRect.new()
	_global_vignette.set_anchors_preset(Control.PRESET_FULL_RECT)
	_global_vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader_res: Shader = load("res://assets/shaders/desk_atmosphere.gdshader") as Shader
	if shader_res != null:
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = shader_res
		mat.set_shader_parameter("lamp_center", Vector2(0.5, 0.32))
		mat.set_shader_parameter("lamp_radius", 0.78)
		mat.set_shader_parameter("vignette_strength", 0.50)
		mat.set_shader_parameter("scanline_alpha", 0.045)
		mat.set_shader_parameter("flicker_amount", 0.015)
		_global_vignette.material = mat
	add_child(_global_vignette)


# ==============================================================================
# 1. TITLE SCREEN
# ==============================================================================

func _build_title_screen() -> void:
	_title_screen = Control.new()
	_title_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_title_screen)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_screen.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(820, 620)
	ThemeUI.style_panel(card, ThemeUI.BG_PANEL, ThemeUI.BORDER_WARM, 3, 28, 22, 8)
	center.add_child(card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var top_tag: Label = Label.new()
	top_tag.text = "MANCOMUNIDAD HUMANA · AÑO 2094 · ARCHIVO ÚNICO · SUBSUELO B"
	top_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(top_tag, 12, ThemeUI.ACCENT_AMBER)
	vb.add_child(top_tag)

	var title_lbl: Label = Label.new()
	title_lbl.text = "PROYECTO ARCHIVO"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(title_lbl, 38, ThemeUI.ACCENT_CREAM)
	vb.add_child(title_lbl)

	var banner_frame: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(banner_frame, ThemeUI.BG_VOID, ThemeUI.BORDER_DARK, 3, 4, 4)
	banner_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(banner_frame)

	var banner_tex: TextureRect = TextureRect.new()
	banner_tex.custom_minimum_size = Vector2(720, 312)
	banner_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	banner_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	banner_tex.texture = ArtGen.create_title_banner()
	banner_frame.add_child(banner_tex)

	var quote_lbl: Label = Label.new()
	quote_lbl.text = "«Sin inteligencias artificiales tras la Crisis Hídrica, el papel húmedo y tu sello deciden qué historia sobrevive.»"
	quote_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(quote_lbl, 14, ThemeUI.TEXT_LIGHT)
	vb.add_child(quote_lbl)

	var btn_box: HBoxContainer = HBoxContainer.new()
	btn_box.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_box.add_theme_constant_override("separation", 16)
	vb.add_child(btn_box)

	var start_btn: Button = Button.new()
	start_btn.text = "▶ INICIAR SEMANA 1"
	start_btn.custom_minimum_size = Vector2(280, 52)
	ThemeUI.style_button(start_btn, ThemeUI.STAMP_GREEN, ThemeUI.STAMP_GREEN_HOVER, ThemeUI.STAMP_GREEN_LIGHT, Color.WHITE, 18, 18, 10)
	start_btn.pressed.connect(_on_start_new_game)
	btn_box.add_child(start_btn)

	_continue_btn = Button.new()
	_continue_btn.text = "↻ CONTINUAR PARTIDA"
	_continue_btn.custom_minimum_size = Vector2(250, 52)
	ThemeUI.style_button(_continue_btn, ThemeUI.STAMP_BLUE, ThemeUI.STAMP_BLUE_HOVER, ThemeUI.STAMP_BLUE_LIGHT, Color.WHITE, 16, 16, 10)
	_continue_btn.pressed.connect(_on_continue_game)
	btn_box.add_child(_continue_btn)

	var footer: Label = Label.new()
	footer.text = "v0.1.0-alpha («Ultra Mega Archi Beta») · Código Abierto MIT · 100% Procedural (Sin assets propietarios)"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(footer, 11, ThemeUI.TEXT_MUTED)
	vb.add_child(footer)


# ==============================================================================
# 2. OPENING GAZETTE SCREEN
# ==============================================================================

func _build_opening_screen() -> void:
	_opening_screen = Control.new()
	_opening_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_opening_screen)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 52)
	margin.add_theme_constant_override("margin_right", 52)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	_opening_screen.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	# Masthead
	var mast_panel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(mast_panel, ThemeUI.BG_PANEL, ThemeUI.BORDER_WARM, 2, 16, 12)
	vb.add_child(mast_panel)

	var mast_vb: VBoxContainer = VBoxContainer.new()
	mast_vb.add_theme_constant_override("separation", 4)
	mast_panel.add_child(mast_vb)

	_open_date_lbl = Label.new()
	_open_date_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(_open_date_lbl, 13, ThemeUI.ACCENT_AMBER)
	mast_vb.add_child(_open_date_lbl)

	_open_headline_lbl = Label.new()
	_open_headline_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_open_headline_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_open_headline_lbl, 24, ThemeUI.ACCENT_CREAM)
	mast_vb.add_child(_open_headline_lbl)

	# Dual-Voice Columns
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	vb.add_child(cols)

	# Left: Prensa de Zonas Claras
	var elite_card: PanelContainer = PanelContainer.new()
	elite_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(elite_card, ThemeUI.NEWS_ELITE_BG, ThemeUI.NEWS_ELITE_BORDER, 3, 18, 16, 5)
	cols.add_child(elite_card)

	var evb: VBoxContainer = VBoxContainer.new()
	evb.add_theme_constant_override("separation", 8)
	elite_card.add_child(evb)

	var ehdr: Label = Label.new()
	ehdr.text = "○○○○○  LA GACETA DE LAS ZONAS CLARAS"
	ThemeUI.style_label(ehdr, 15, Color(0.16, 0.22, 0.30))
	evb.add_child(ehdr)

	var esub: Label = Label.new()
	esub.text = "Órgano Oficial de Armonía y Continuidad · Edición bajo Cúpula"
	ThemeUI.style_label(esub, 11, Color(0.38, 0.42, 0.48))
	evb.add_child(esub)

	evb.add_child(ThemeUI.make_separator(ThemeUI.NEWS_ELITE_BORDER, 2))

	_open_elite_lbl = Label.new()
	_open_elite_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_open_elite_lbl, 15, ThemeUI.PARCHMENT_INK)
	evb.add_child(_open_elite_lbl)

	# Right: El Pulso de los Módulos
	var worker_card: PanelContainer = PanelContainer.new()
	worker_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(worker_card, ThemeUI.NEWS_WORKER_BG, ThemeUI.NEWS_WORKER_BORDER, 3, 18, 16, 5)
	cols.add_child(worker_card)

	var wvb: VBoxContainer = VBoxContainer.new()
	wvb.add_theme_constant_override("separation", 8)
	worker_card.add_child(wvb)

	var whdr: Label = Label.new()
	whdr.text = "≡  EL PULSO DE LOS MÓDULOS PERIFÉRICOS"
	ThemeUI.style_label(whdr, 15, Color(0.42, 0.16, 0.12))
	wvb.add_child(whdr)

	var wsub: Label = Label.new()
	wsub.text = "Hoja suelta mimeografiada · Circulación clandestina en Sector Sur"
	ThemeUI.style_label(wsub, 11, ThemeUI.PARCHMENT_MUTED)
	wvb.add_child(wsub)

	wvb.add_child(ThemeUI.make_separator(ThemeUI.NEWS_WORKER_BORDER, 2))

	_open_worker_lbl = Label.new()
	_open_worker_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_open_worker_lbl, 15, ThemeUI.PARCHMENT_INK)
	wvb.add_child(_open_worker_lbl)

	# Supervisor Directive
	var dir_panel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(dir_panel, Color(0.14, 0.12, 0.09), ThemeUI.BORDER_WARM, 2, 16, 12)
	vb.add_child(dir_panel)

	var dvb: VBoxContainer = VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 4)
	dir_panel.add_child(dvb)

	var dhdr: Label = Label.new()
	dhdr.text = "MEMORÁNDUM DE TURNO · COMISARIA CLARA LINDQVIST (MINISTERIO DE ARMONÍA)"
	ThemeUI.style_label(dhdr, 12, ThemeUI.ACCENT_AMBER)
	dvb.add_child(dhdr)

	_open_directive_lbl = Label.new()
	_open_directive_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_open_directive_lbl, 14, ThemeUI.ACCENT_CREAM)
	dvb.add_child(_open_directive_lbl)

	# Action Footer
	var cta_row: HBoxContainer = HBoxContainer.new()
	cta_row.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(cta_row)

	var enter_btn: Button = Button.new()
	enter_btn.text = "▶ BAJAR AL SUBSUELO B (ABRIR CAJA SEMANAL)"
	enter_btn.custom_minimum_size = Vector2(410, 48)
	ThemeUI.style_button(enter_btn, ThemeUI.STAMP_GREEN, ThemeUI.STAMP_GREEN_HOVER, ThemeUI.STAMP_GREEN_LIGHT, Color.WHITE, 16, 20, 10)
	enter_btn.pressed.connect(_on_enter_desk)
	cta_row.add_child(enter_btn)


# ==============================================================================
# 3. DESK SCREEN
# ==============================================================================

func _build_desk_screen() -> void:
	_desk_scene = DESK_SCENE_RES.instantiate() as Control
	add_child(_desk_scene)
	_desk_scene.connect("week_completed", _on_week_completed)


# ==============================================================================
# 4. SEMANARIO SCREEN (EXTENSIVE DOUBLE-VOICE WEEKLY GAZETTE)
# ==============================================================================

func _build_semanario_screen() -> void:
	_semanario_screen = Control.new()
	_semanario_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_semanario_screen)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	_semanario_screen.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var hdr_panel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(hdr_panel, ThemeUI.BG_PANEL, ThemeUI.BORDER_WARM, 2, 14, 8)
	vb.add_child(hdr_panel)

	var hvb: VBoxContainer = VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 2)
	hdr_panel.add_child(hvb)

	_sem_header_lbl = Label.new()
	_sem_header_lbl.text = "SEMANARIO DE CIERRE · SEMANA 1 · AÑO 2094"
	_sem_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(_sem_header_lbl, 22, ThemeUI.ACCENT_CREAM)
	hvb.add_child(_sem_header_lbl)

	var sub: Label = Label.new()
	sub.text = "Dos miradas irreconciliables sobre las decisiones que sellaste en el Subsuelo B"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(sub, 12, ThemeUI.ACCENT_AMBER)
	hvb.add_child(sub)

	# Two scrollable newspaper columns
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	vb.add_child(cols)

	# Left Column: Zonas Claras
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(left_panel, ThemeUI.NEWS_ELITE_BG, ThemeUI.NEWS_ELITE_BORDER, 3, 12, 10, 4)
	cols.add_child(left_panel)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 6)
	left_panel.add_child(lvb)

	var ltitle: Label = Label.new()
	ltitle.text = "○○○○○  PRENSA DE ZONAS CLARAS (OFICIAL)"
	ThemeUI.style_label(ltitle, 15, Color(0.14, 0.22, 0.30))
	lvb.add_child(ltitle)
	lvb.add_child(ThemeUI.make_separator(ThemeUI.NEWS_ELITE_BORDER, 2))

	var lscroll: ScrollContainer = ScrollContainer.new()
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lvb.add_child(lscroll)

	_sem_elite_list = VBoxContainer.new()
	_sem_elite_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sem_elite_list.add_theme_constant_override("separation", 10)
	lscroll.add_child(_sem_elite_list)

	# Right Column: Módulos Periféricos
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(right_panel, ThemeUI.NEWS_WORKER_BG, ThemeUI.NEWS_WORKER_BORDER, 3, 12, 10, 4)
	cols.add_child(right_panel)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 6)
	right_panel.add_child(rvb)

	var rtitle: Label = Label.new()
	rtitle.text = "≡  PULSO DE MÓDULOS PERIFÉRICOS (CLANDESTINO)"
	ThemeUI.style_label(rtitle, 15, Color(0.45, 0.16, 0.12))
	rvb.add_child(rtitle)
	rvb.add_child(ThemeUI.make_separator(ThemeUI.NEWS_WORKER_BORDER, 2))

	var rscroll: ScrollContainer = ScrollContainer.new()
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rvb.add_child(rscroll)

	_sem_worker_list = VBoxContainer.new()
	_sem_worker_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sem_worker_list.add_theme_constant_override("separation", 10)
	rscroll.add_child(_sem_worker_list)

	# Footer bar with stats + Next to Ledger button
	var footer_panel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(footer_panel, ThemeUI.BG_PANEL, ThemeUI.BORDER_MID, 2, 14, 8)
	vb.add_child(footer_panel)

	var fhb: HBoxContainer = HBoxContainer.new()
	fhb.add_theme_constant_override("separation", 12)
	footer_panel.add_child(fhb)

	_sem_stats_lbl = Label.new()
	_sem_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_label(_sem_stats_lbl, 13, ThemeUI.ACCENT_CREAM)
	fhb.add_child(_sem_stats_lbl)

	var to_ledger_btn: Button = Button.new()
	to_ledger_btn.text = "▶ LIQUIDACIÓN SEMANAL Y HOGAR (MÓDULO 9B)"
	ThemeUI.style_button(to_ledger_btn, ThemeUI.STAMP_BLUE, ThemeUI.STAMP_BLUE_HOVER, ThemeUI.STAMP_BLUE_LIGHT, Color.WHITE, 15, 16, 8)
	to_ledger_btn.pressed.connect(_show_ledger_screen)
	fhb.add_child(to_ledger_btn)


# ==============================================================================
# 5. LEDGER SCREEN (WEEKLY SALARY, EXPENSES, FAMILY SURVIVAL, METERS)
# ==============================================================================

func _build_ledger_screen() -> void:
	_ledger_screen = Control.new()
	_ledger_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_ledger_screen)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 40)
	margin.add_theme_constant_override("margin_right", 40)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 22)
	_ledger_screen.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	var hdr: Label = Label.new()
	hdr.text = "LIQUIDACIÓN DE HABERES Y GASTOS FAMILIARES · MÓDULO PERIFÉRICO 9B"
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(hdr, 20, ThemeUI.ACCENT_AMBER)
	vb.add_child(hdr)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 16)
	vb.add_child(cols)

	# Left: Financial Balance & Expense Checkboxes
	var left_card: PanelContainer = PanelContainer.new()
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(left_card, ThemeUI.BG_PANEL, ThemeUI.BORDER_WARM, 2, 16, 14)
	cols.add_child(left_card)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 8)
	left_card.add_child(lvb)

	var bal_hdr: Label = Label.new()
	bal_hdr.text = "RESUMEN DE INGRESOS DE LA SEMANA"
	ThemeUI.style_label(bal_hdr, 14, ThemeUI.ACCENT_AMBER)
	lvb.add_child(bal_hdr)

	_ledger_summary_lbl = Label.new()
	_ledger_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_ledger_summary_lbl, 14, ThemeUI.TEXT_LIGHT)
	lvb.add_child(_ledger_summary_lbl)

	lvb.add_child(ThemeUI.make_separator(ThemeUI.BORDER_MID, 2))

	var exp_hdr: Label = Label.new()
	exp_hdr.text = "GASTOS DEL HOGAR (MARCÁ QUÉ PAGÁS ESTA SEMANA)"
	ThemeUI.style_label(exp_hdr, 14, ThemeUI.ACCENT_AMBER)
	lvb.add_child(exp_hdr)

	_chk_rent = _make_expense_checkbox("Alquiler Módulo 9B ($%d) — Obligatorio (mora = orden de desalojo)" % GameState.COST_RENT, true)
	_chk_food = _make_expense_checkbox("Raciones Básicas ($%d) — Alimentación para Elena, Tomás y Doña Marta" % GameState.COST_FOOD, true)
	_chk_heat = _make_expense_checkbox("Calefacción de Ducto ($%d) — Protege a Doña Marta y Tomás del frío húmedo" % GameState.COST_HEAT, true)
	_chk_meds = _make_expense_checkbox("Inhalador Broncodilatador para Tomás ($%d) — Vital para su bronquitis" % GameState.COST_MEDS, true)
	_chk_luxury = _make_expense_checkbox("Cena fresca y libros usados ($%d) — Mejora el ánimo y la salud familiar" % GameState.COST_LUXURY, false)

	for chk in [_chk_rent, _chk_food, _chk_heat, _chk_meds, _chk_luxury]:
		chk.toggled.connect(_on_expense_toggled)
		lvb.add_child(chk)

	lvb.add_child(ThemeUI.make_separator(ThemeUI.BORDER_MID, 2))

	_ledger_proj_lbl = Label.new()
	_ledger_proj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_ledger_proj_lbl, 15, ThemeUI.STAMP_GREEN_LIGHT)
	lvb.add_child(_ledger_proj_lbl)

	# Right: Family Cards + Ideological Meters
	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 12)
	cols.add_child(right_vb)

	var fam_panel: PanelContainer = PanelContainer.new()
	fam_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(fam_panel, ThemeUI.BG_PANEL, ThemeUI.BORDER_MID, 2, 14, 12)
	right_vb.add_child(fam_panel)

	var fvb: VBoxContainer = VBoxContainer.new()
	fvb.add_theme_constant_override("separation", 8)
	fam_panel.add_child(fvb)

	var fhdr: Label = Label.new()
	fhdr.text = "ESTADO DE TU FAMILIA · MÓDULO 9B"
	ThemeUI.style_label(fhdr, 14, ThemeUI.ACCENT_AMBER)
	fvb.add_child(fhdr)

	_ledger_family_box = VBoxContainer.new()
	_ledger_family_box.add_theme_constant_override("separation", 8)
	fvb.add_child(_ledger_family_box)

	var bars_panel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(bars_panel, ThemeUI.BG_PANEL, ThemeUI.BORDER_MID, 2, 14, 12)
	right_vb.add_child(bars_panel)

	var bvb: VBoxContainer = VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 8)
	bars_panel.add_child(bvb)

	var bhdr: Label = Label.new()
	bhdr.text = "TERMÓMETRO CULTURAL E IDEOLÓGICO (2094)"
	ThemeUI.style_label(bhdr, 14, ThemeUI.ACCENT_AMBER)
	bvb.add_child(bhdr)

	_ledger_bars_box = VBoxContainer.new()
	_ledger_bars_box.add_theme_constant_override("separation", 7)
	bvb.add_child(_ledger_bars_box)

	# Confirm Row
	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(btn_row)

	_ledger_confirm_btn = Button.new()
	_ledger_confirm_btn.text = "✓ CONFIRMAR PAGOS Y VER CIERRE DE SEMANA 1"
	_ledger_confirm_btn.custom_minimum_size = Vector2(430, 48)
	ThemeUI.style_button(_ledger_confirm_btn, ThemeUI.STAMP_GREEN, ThemeUI.STAMP_GREEN_HOVER, ThemeUI.STAMP_GREEN_LIGHT, Color.WHITE, 16, 18, 10)
	_ledger_confirm_btn.pressed.connect(_on_confirm_ledger)
	btn_row.add_child(_ledger_confirm_btn)


# ==============================================================================
# 6. EPILOGUE / END-OF-DEMO SUMMARY SCREEN
# ==============================================================================

func _build_epilogue_screen() -> void:
	_epilogue_screen = Control.new()
	_epilogue_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_epilogue_screen)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 46)
	margin.add_theme_constant_override("margin_right", 46)
	margin.add_theme_constant_override("margin_top", 24)
	margin.add_theme_constant_override("margin_bottom", 24)
	_epilogue_screen.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	var top_card: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(top_card, ThemeUI.BG_PANEL, ThemeUI.BORDER_WARM, 3, 20, 14)
	vb.add_child(top_card)

	var tvb: VBoxContainer = VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 5)
	top_card.add_child(tvb)

	var badge: Label = Label.new()
	badge.text = "FIN DE LA SEMANA 1 · EPÍLOGO DEMO v0.1.0-alpha («ULTRA MEGA ARCHI BETA»)"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(badge, 12, ThemeUI.ACCENT_AMBER)
	tvb.add_child(badge)

	_epi_title_lbl = Label.new()
	_epi_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(_epi_title_lbl, 28, ThemeUI.ACCENT_CREAM)
	tvb.add_child(_epi_title_lbl)

	_epi_body_lbl = Label.new()
	_epi_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_epi_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_epi_body_lbl, 15, ThemeUI.TEXT_LIGHT)
	tvb.add_child(_epi_body_lbl)

	_epi_alert_lbl = Label.new()
	_epi_alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_epi_alert_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_epi_alert_lbl, 13, ThemeUI.STAMP_RED_LIGHT)
	tvb.add_child(_epi_alert_lbl)

	# Mid split: Updated Family vs Concrete Week 1 Decisions
	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 14)
	vb.add_child(cols)

	var fpanel: PanelContainer = PanelContainer.new()
	fpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(fpanel, ThemeUI.BG_PANEL, ThemeUI.BORDER_MID, 2, 14, 10)
	cols.add_child(fpanel)

	var fvb: VBoxContainer = VBoxContainer.new()
	fvb.add_theme_constant_override("separation", 6)
	fpanel.add_child(fvb)

	var fl: Label = Label.new()
	fl.text = "MÓDULO 9B TRAS LA LIQUIDACIÓN"
	ThemeUI.style_label(fl, 14, ThemeUI.ACCENT_AMBER)
	fvb.add_child(fl)

	_epi_family_box = VBoxContainer.new()
	_epi_family_box.add_theme_constant_override("separation", 6)
	fvb.add_child(_epi_family_box)

	var dpanel: PanelContainer = PanelContainer.new()
	dpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(dpanel, ThemeUI.BG_PANEL, ThemeUI.BORDER_MID, 2, 14, 10)
	cols.add_child(dpanel)

	var dvb: VBoxContainer = VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 6)
	dpanel.add_child(dvb)

	var dl: Label = Label.new()
	dl.text = "REGISTRO DE TUS DECISIONES EN SUBSUELO B"
	ThemeUI.style_label(dl, 14, ThemeUI.ACCENT_AMBER)
	dvb.add_child(dl)

	var dscroll: ScrollContainer = ScrollContainer.new()
	dscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dvb.add_child(dscroll)

	_epi_decisions_box = VBoxContainer.new()
	_epi_decisions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_epi_decisions_box.add_theme_constant_override("separation", 6)
	dscroll.add_child(_epi_decisions_box)

	# Bottom stats + Replay / Title buttons
	var bpanel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(bpanel, ThemeUI.BG_PANEL_DARK, ThemeUI.BORDER_MID, 2, 14, 10)
	vb.add_child(bpanel)

	var bhb: HBoxContainer = HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 12)
	bpanel.add_child(bhb)

	_epi_stats_lbl = Label.new()
	_epi_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_label(_epi_stats_lbl, 13, ThemeUI.ACCENT_CREAM)
	bhb.add_child(_epi_stats_lbl)

	var replay_btn: Button = Button.new()
	replay_btn.text = "↺ JUGAR NUEVA PARTIDA (SEMANA 1)"
	ThemeUI.style_button(replay_btn, ThemeUI.STAMP_GREEN, ThemeUI.STAMP_GREEN_HOVER, ThemeUI.STAMP_GREEN_LIGHT, Color.WHITE, 14, 14, 8)
	replay_btn.pressed.connect(_on_start_new_game)
	bhb.add_child(replay_btn)

	var title_btn: Button = Button.new()
	title_btn.text = "⌂ VOLVER AL TÍTULO"
	ThemeUI.style_button(title_btn, ThemeUI.BG_PANEL_ALT, Color(0.24, 0.25, 0.22), ThemeUI.BORDER_LIGHT, ThemeUI.TEXT_LIGHT, 14, 14, 8)
	title_btn.pressed.connect(_show_title_screen)
	bhb.add_child(title_btn)


# ==============================================================================
# NAVIGATION & STATE HANDLERS
# ==============================================================================

func _hide_all_screens() -> void:
	_title_screen.visible = false
	_opening_screen.visible = false
	_desk_scene.visible = false
	_semanario_screen.visible = false
	_ledger_screen.visible = false
	_epilogue_screen.visible = false


func _show_title_screen() -> void:
	_hide_all_screens()
	_title_screen.visible = true
	_global_vignette.visible = true
	_continue_btn.visible = GameState.has_save_file()


func _on_start_new_game() -> void:
	AudioFoley.play_click()
	GameState.reset_new_game()
	_show_opening_gazette()


func _on_continue_game() -> void:
	AudioFoley.play_click()
	if not GameState.load_game():
		GameState.reset_new_game()
		_show_opening_gazette()
		return

	# Check how many cases remain for current week
	var already_done: int = 0
	for entry in GameState.validated_cases:
		if int(entry.get("week", 1)) == GameState.week:
			already_done += 1

	var remaining_slots: int = maxi(0, 5 - already_done)
	if remaining_slots <= 0:
		if GameState.salary_paid_this_week:
			_show_epilogue_screen({"in_debt": GameState.credits < 0, "eviction_risk": false})
		else:
			_show_semanario_screen()
	else:
		var queue: Array[Dictionary] = CaseDeck.build_week_queue(GameState.week, remaining_slots)
		if queue.is_empty():
			_show_semanario_screen()
		else:
			_hide_all_screens()
			_desk_scene.visible = true
			_global_vignette.visible = false
			_desk_scene.call("start_week_shift", queue)


func _show_opening_gazette() -> void:
	_hide_all_screens()
	_opening_screen.visible = true
	_global_vignette.visible = true

	var opening: Dictionary = CaseDeck.get_week_opening(GameState.week)
	_open_date_lbl.text = str(opening.get("date", "Semana %d · Año 2094" % GameState.week))
	_open_headline_lbl.text = str(opening.get("headline", opening.get("title", "APERTURA DEL ARCHIVO ÚNICO")))
	_open_elite_lbl.text = str(opening.get("body_elite", opening.get("body", "")))
	_open_worker_lbl.text = str(opening.get("body_workers", "Los Módulos Periféricos observan en silencio el movimiento del Subsuelo B."))
	_open_directive_lbl.text = str(opening.get("directive", "Coteje sellos, fechas y firmas con el Manual."))


func _on_enter_desk() -> void:
	AudioFoley.play_click()
	var queue: Array[Dictionary] = CaseDeck.build_week_queue(GameState.week, 5)
	_hide_all_screens()
	_desk_scene.visible = true
	_global_vignette.visible = false
	_desk_scene.call("start_week_shift", queue)


func _on_week_completed() -> void:
	_show_semanario_screen()


func _show_semanario_screen() -> void:
	_hide_all_screens()
	_semanario_screen.visible = true
	_global_vignette.visible = true
	AudioFoley.play_paper()

	_sem_header_lbl.text = "SEMANARIO DE CIERRE · SEMANA %d · AÑO 2094" % GameState.week
	_sem_stats_lbl.text = "Hegemonía Zonas Claras: %+d   |   Conciencia Periférica: %+d   |   Integridad: %+d   |   Créditos antes del sueldo: $%d" % [
		GameState.hegemony, GameState.consciousness, GameState.integrity, GameState.credits
	]

	_populate_news_column(_sem_elite_list, GameState.week_elite_news, true)
	_populate_news_column(_sem_worker_list, GameState.week_worker_news, false)


func _populate_news_column(container: VBoxContainer, articles: Array[Dictionary], is_elite: bool) -> void:
	for c in container.get_children():
		c.queue_free()

	if articles.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Sin artículos registrados esta semana."
		ThemeUI.style_label(empty_lbl, 13, ThemeUI.PARCHMENT_MUTED)
		container.add_child(empty_lbl)
		return

	for art in articles:
		var is_retro: bool = bool(art.get("is_retro", false))
		var tag: String = str(art.get("tag", "ZONAS CLARAS" if is_elite else "MÓDULOS PERIFÉRICOS"))
		var title: String = str(art.get("title", art.get("headline", "Nota")))
		var body: String = str(art.get("body", ""))

		var card: PanelContainer = PanelContainer.new()
		var bg: Color = Color(0.96, 0.95, 0.92) if is_elite else Color(0.88, 0.83, 0.73)
		var bd: Color = ThemeUI.STAMP_RED if is_retro else (ThemeUI.NEWS_ELITE_BORDER if is_elite else ThemeUI.NEWS_WORKER_BORDER)
		ThemeUI.style_panel(card, bg, bd, 2 if is_retro else 1, 10, 8)
		container.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		card.add_child(vb)

		var tag_lbl: Label = Label.new()
		tag_lbl.text = ("⚡ %s" % tag) if is_retro else tag
		var tag_col: Color = ThemeUI.STAMP_RED if is_retro else (Color(0.24, 0.34, 0.45) if is_elite else Color(0.50, 0.22, 0.14))
		ThemeUI.style_label(tag_lbl, 10, tag_col)
		vb.add_child(tag_lbl)

		var title_lbl: Label = Label.new()
		title_lbl.text = title
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(title_lbl, 14, ThemeUI.PARCHMENT_INK)
		vb.add_child(title_lbl)

		var body_lbl: Label = Label.new()
		body_lbl.text = body
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(body_lbl, 12, Color(0.20, 0.18, 0.16))
		vb.add_child(body_lbl)


func _show_ledger_screen() -> void:
	AudioFoley.play_click()
	# Pay weekly base salary idempotently so player sees exact funds available
	GameState.pay_weekly_salary()

	_hide_all_screens()
	_ledger_screen.visible = true
	_global_vignette.visible = true

	_chk_rent.set_pressed_no_signal(true)
	_chk_food.set_pressed_no_signal(true)
	_chk_heat.set_pressed_no_signal(true)
	_chk_meds.set_pressed_no_signal(true)
	_chk_luxury.set_pressed_no_signal(false)

	_ledger_summary_lbl.text = (
		"Sueldo Fijo Semanal acreditado: +$%d\n"
		+ "Bonificaciones de Auditoría: +$%d   |   Sobornos cobrados: +$%d   |   Sanciones: -$%d\n"
		+ "SALDO DISPONIBLE ACTUAL: $%d"
	) % [
		GameState.base_weekly_salary,
		GameState.week_bonuses,
		GameState.week_bribes,
		GameState.week_fines,
		GameState.credits
	]

	_populate_family_cards(_ledger_family_box)
	_populate_ideology_bars(_ledger_bars_box)
	_update_ledger_projection()


func _on_expense_toggled(_pressed: bool) -> void:
	AudioFoley.play_click()
	_update_ledger_projection()


func _update_ledger_projection() -> void:
	var total: int = 0
	if _chk_rent.button_pressed:
		total += GameState.COST_RENT
	if _chk_food.button_pressed:
		total += GameState.COST_FOOD
	if _chk_heat.button_pressed:
		total += GameState.COST_HEAT
	if _chk_meds.button_pressed:
		total += GameState.COST_MEDS
	if _chk_luxury.button_pressed:
		total += GameState.COST_LUXURY

	var after: int = GameState.credits - total
	var warn: String = ""
	if not _chk_rent.button_pressed:
		warn = "  ⚠ ¡RIESGO DE DESALOJO EN MÓDULO 9B!"
	elif after < 0:
		warn = "  ⚠ QUEDÁS EN DEUDA CON EL CONSORCIO"

	_ledger_proj_lbl.text = "TOTAL GASTOS: -$%d   →   SALDO RESTANTE: $%d%s" % [total, after, warn]
	_ledger_proj_lbl.add_theme_color_override(
		"font_color",
		ThemeUI.STAMP_RED_LIGHT if (after < 0 or not _chk_rent.button_pressed) else ThemeUI.STAMP_GREEN_LIGHT
	)


func _on_confirm_ledger() -> void:
	AudioFoley.play_stamp(GameState.ACTION_EXHIBIT)
	var report: Dictionary = GameState.apply_weekly_expenses(
		_chk_rent.button_pressed,
		_chk_food.button_pressed,
		_chk_heat.button_pressed,
		_chk_meds.button_pressed,
		_chk_luxury.button_pressed
	)
	GameState.save_game()
	_show_epilogue_screen(report)


func _show_epilogue_screen(expense_report: Dictionary) -> void:
	_hide_all_screens()
	_epilogue_screen.visible = true
	_global_vignette.visible = true

	var ending: Dictionary = GameState.get_ending_summary()
	_epi_title_lbl.text = str(ending.get("title", "Cierre de Semana"))
	_epi_body_lbl.text = str(ending.get("body", ""))

	var alerts: Array[String] = []
	if bool(expense_report.get("eviction_risk", false)):
		alerts.append("⚠ ORDEN DE DESALOJO EN TRÁMITE POR MORA DE ALQUILER EN MÓDULO 9B")
	if bool(expense_report.get("in_debt", false)):
		alerts.append("⚠ SALDO EN DEUDA ($%d): El Consorcio aplicará intereses la próxima semana." % GameState.credits)
	var crit: Variant = expense_report.get("critical_members", [])
	if typeof(crit) == TYPE_ARRAY and not (crit as Array).is_empty():
		alerts.append("⚠ SALUD CRÍTICA EN EL HOGAR: " + ", ".join(crit as Array))

	_epi_alert_lbl.text = "   |   ".join(alerts)
	_epi_alert_lbl.visible = not alerts.is_empty()

	_populate_family_cards(_epi_family_box)

	# Concrete decision log
	for c in _epi_decisions_box.get_children():
		c.queue_free()

	for entry in GameState.validated_cases:
		var code: String = str(entry.get("code", ""))
		var title: String = str(entry.get("title", ""))
		var action: String = str(entry.get("action", "reserve"))
		var status_lbl: String = str(entry.get("status_label", action.to_upper()))
		var bribe_taken: bool = bool(entry.get("bribe_taken", false))
		var retro_changed: bool = bool(entry.get("retro_changed", false))

		var card: PanelContainer = PanelContainer.new()
		ThemeUI.style_panel(card, ThemeUI.BG_PANEL_DARK, ThemeUI.get_action_color(action), 1, 8, 5)
		_epi_decisions_box.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)

		var l1: Label = Label.new()
		l1.text = "%s · %s" % [code, title]
		l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(l1, 12, ThemeUI.ACCENT_CREAM)
		vb.add_child(l1)

		var extras: Array[String] = ["Veredicto: %s" % status_lbl]
		if retro_changed:
			extras.append("⚡ DESCLASIFICADO/RECTIFICADO RETROACTIVAMENTE")
		if bribe_taken:
			extras.append("✉ SOBORNO COBRADO")

		var l2: Label = Label.new()
		l2.text = "  ·  ".join(extras)
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(l2, 11, ThemeUI.get_action_color(action))
		vb.add_child(l2)

	_epi_stats_lbl.text = "Créditos: $%d  |  Hegemonía: %+d  |  Conciencia: %+d  |  Integridad: %+d  |  Sobornos: $%d" % [
		GameState.credits, GameState.hegemony, GameState.consciousness, GameState.integrity, GameState.total_bribes
	]


# ==============================================================================
# SHARED WIDGET BUILDERS
# ==============================================================================

func _make_expense_checkbox(label_text: String, default_on: bool) -> CheckBox:
	var chk: CheckBox = CheckBox.new()
	chk.text = label_text
	chk.button_pressed = default_on
	chk.add_theme_font_size_override("font_size", 13)
	chk.add_theme_color_override("font_color", ThemeUI.TEXT_LIGHT)
	chk.add_theme_color_override("font_hover_color", ThemeUI.ACCENT_CREAM)
	chk.add_theme_color_override("font_pressed_color", ThemeUI.ACCENT_AMBER)
	chk.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return chk


func _populate_family_cards(container: VBoxContainer) -> void:
	for c in container.get_children():
		c.queue_free()

	for member in GameState.family:
		var mname: String = str(member.get("name", "Familiar"))
		var mrole: String = str(member.get("role", ""))
		var mstatus: String = str(member.get("status", ""))
		var mhealth: int = int(member.get("health", 2))
		var hlabel: String = GameState.get_health_label(mhealth)
		var hcol: Color = ThemeUI.get_health_color(mhealth)

		var card: PanelContainer = PanelContainer.new()
		ThemeUI.style_panel(card, ThemeUI.BG_PANEL_DARK, hcol, 2, 10, 7)
		container.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)

		var top: HBoxContainer = HBoxContainer.new()
		vb.add_child(top)

		var nl: Label = Label.new()
		nl.text = "%s (%s)" % [mname, mrole]
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ThemeUI.style_label(nl, 13, ThemeUI.ACCENT_CREAM)
		top.add_child(nl)

		var hl: Label = Label.new()
		hl.text = "[ %s ]" % hlabel.to_upper()
		ThemeUI.style_label(hl, 12, hcol)
		top.add_child(hl)

		var sl: Label = Label.new()
		sl.text = mstatus
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(sl, 12, ThemeUI.TEXT_LIGHT)
		vb.add_child(sl)


func _populate_ideology_bars(container: VBoxContainer) -> void:
	for c in container.get_children():
		c.queue_free()

	_add_metric_bar(container, "Hegemonía Cultural (Zonas Claras)", GameState.hegemony, ThemeUI.STAMP_BLUE_LIGHT)
	_add_metric_bar(container, "Conciencia Histórica (Módulos Periféricos)", GameState.consciousness, ThemeUI.STAMP_GREEN_LIGHT)
	_add_metric_bar(container, "Integridad del Oficio", GameState.integrity, ThemeUI.ACCENT_AMBER)


func _add_metric_bar(parent: VBoxContainer, label_text: String, val: int, bar_color: Color) -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	parent.add_child(vb)

	var top: HBoxContainer = HBoxContainer.new()
	vb.add_child(top)

	var l: Label = Label.new()
	l.text = label_text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_label(l, 12, ThemeUI.TEXT_LIGHT)
	top.add_child(l)

	var vl: Label = Label.new()
	vl.text = "%+d" % val
	ThemeUI.style_label(vl, 12, bar_color)
	top.add_child(vl)

	var pb: ProgressBar = ProgressBar.new()
	pb.min_value = -10.0
	pb.max_value = 10.0
	pb.value = clampf(float(val), -10.0, 10.0)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, 14)
	pb.add_theme_stylebox_override("background", ThemeUI.make_box(ThemeUI.BG_VOID, ThemeUI.BORDER_MID, 1, 0, 0))
	pb.add_theme_stylebox_override("fill", ThemeUI.make_box(bar_color, ThemeUI.BORDER_DARK, 1, 0, 0))
	vb.add_child(pb)
