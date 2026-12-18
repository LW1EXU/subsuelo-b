extends Control
## Root scene controller for Subsuelo B (v0.2.0-alpha, 480x270, Endesga 32, MIT).
## Full 2-week campaign flow with smooth #181425 fades:
## Title -> Prologue -> WeekTransition(1) -> OpeningGazette(1) -> DeskScene(1) -> Semanario(1)
## -> Ledger(1) -> WeekTransition(2) -> OpeningGazette(2) -> DeskScene(2) -> Semanario(2)
## -> Ledger(2) -> Epilogue.

const DESK_SCENE_RES: PackedScene = preload("res://scenes/desk/DeskScene.tscn")
const PROLOGUE_SCENE_RES: PackedScene = preload("res://scenes/ui/PrologueScene.tscn")
const WEEK_TRANS_RES: PackedScene = preload("res://scenes/ui/WeekTransition.tscn")
const ThemeUI = preload("res://scripts/ui/UITheme.gd")
const ArtGen = preload("res://scripts/ui/PixelArtGen.gd")

var _title_screen: Control
var _continue_btn: Button
var _title_choices: Array[Button] = []
var _title_scraps: Array[Sprite2D] = []
var _title_confirm: TextureRect
var _title_clock: float = 0.0
var _using_pixel_menu: bool = false

var _prologue_scene: Control
var _week_transition: Control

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
var _ledger_hdr_lbl: Label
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

var _fade_curtain: ColorRect
var _fading: bool = false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_all_screens()
	_show_title_screen_immediate()


func _exit_tree() -> void:
	for btn in _title_choices:
		if is_instance_valid(btn) and btn.get_child_count() > 0:
			var face: TextureRect = btn.get_child(0) as TextureRect
			if face != null and face.texture is AtlasTexture:
				(face.texture as AtlasTexture).atlas = null
				face.texture = null
	_title_choices.clear()
	_title_scraps.clear()
	ArtGen.clear_cache()
	ThemeUI.clear_cache()


func _process(delta: float) -> void:
	if _title_screen != null and _title_screen.visible and not _title_scraps.is_empty():
		_title_clock += delta
		for i in range(_title_scraps.size()):
			var x: float = float(270 + (i * 73) % 171)
			var y: float = fmod(_title_clock * float(6 + i) + float(41 * i), 277.0)
			_title_scraps[i].position = Vector2(x + roundf(8.0 * sin(_title_clock + float(i))), floorf(y) - 4.0)
			_title_scraps[i].visible = absf(x - 357.0) > 30.0 or y < 115.0


func _input(event: InputEvent) -> void:
	if _fading:
		if event.is_action_pressed("ui_accept") or event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	if _title_confirm != null and _title_confirm.is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_title_cancel_overwrite()


func _build_all_screens() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = ThemeUI.ABYSSAL_INK
	add_child(bg)

	_build_title_screen()
	_build_prologue_screen()
	_build_week_transition_screen()
	_build_opening_screen()
	_build_desk_screen()
	_build_semanario_screen()
	_build_ledger_screen()
	_build_epilogue_screen()

	# Smooth #181425 transition curtain (never #000000!)
	_fade_curtain = ColorRect.new()
	_fade_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_curtain.color = ThemeUI.ABYSSAL_INK
	_fade_curtain.modulate.a = 0.0
	_fade_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_curtain)


# ==============================================================================
# 1. TITLE SCREEN (480x270 Pixel-Art Menu integrated from tools/Portada.gd)
# ==============================================================================

func _build_title_screen() -> void:
	var menu_tex: Texture2D = ArtGen.load_sprite_from_paths(["res://assets/sprites/title/menu.png"])
	var options_tex: Texture2D = ArtGen.load_sprite_from_paths(["res://assets/sprites/title/options.png"])
	var confirm_tex: Texture2D = ArtGen.load_sprite_from_paths(["res://assets/sprites/title/confirm.png"])

	if menu_tex != null and options_tex != null:
		_using_pixel_menu = true
		var menu_bg: TextureRect = TextureRect.new()
		menu_bg.texture = menu_tex
		menu_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		menu_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_title_screen = menu_bg
		add_child(_title_screen)

		# 8 floating paper scraps drifting across the right side of the menu
		for i in range(8):
			var scrap: Sprite2D = Sprite2D.new()
			scrap.texture = options_tex
			scrap.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			scrap.region_enabled = true
			scrap.region_rect = Rect2(231.0, 3.0, float(4 + i % 3), 2.0)
			scrap.position = Vector2(-10.0, -10.0)
			_title_screen.add_child(scrap)
			_title_scraps.append(scrap)

		# Overwrite confirmation panel at (18, 107)
		_title_confirm = TextureRect.new()
		_title_confirm.texture = confirm_tex
		_title_confirm.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_title_confirm.position = Vector2(18.0, 107.0)
		_title_confirm.visible = false
		_title_screen.add_child(_title_confirm)

		# 6 pixel-art menu buttons (202x26 rows in options.png: normal, focus, disabled)
		var actions: Array[Callable] = [
			_on_title_new_game_requested,
			_on_continue_game,
			_on_replay_prologue,
			_on_quit_game,
			_on_title_cancel_overwrite,
			_on_start_new_game,
		]
		var names: Array[String] = [
			"Nueva partida",
			"Continuar",
			"Ver prólogo",
			"Salir",
			"Volver",
			"Reemplazar",
		]
		for i in range(actions.size()):
			var btn: Button = Button.new()
			var row_y: int = 109 + (i if i < 4 else i - 3) * 30
			btn.position = Vector2(21.0, float(row_y))
			btn.size = Vector2(202.0, 26.0)
			btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			btn.accessibility_name = names[i]
			for style_name in ["normal", "focus", "hover", "pressed", "disabled", "hover_pressed"]:
				btn.add_theme_stylebox_override(style_name, StyleBoxEmpty.new())

			var face: TextureRect = TextureRect.new()
			face.mouse_filter = Control.MOUSE_FILTER_IGNORE
			face.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var tile: AtlasTexture = AtlasTexture.new()
			tile.atlas = options_tex
			tile.region = Rect2(0.0, float(26 * i), 202.0, 26.0)
			face.texture = tile
			btn.add_child(face)

			_title_screen.add_child(btn)
			_title_choices.append(btn)
			btn.visible = (i < 4)
			btn.mouse_entered.connect(_on_title_btn_hover.bind(btn))
			btn.focus_entered.connect(_refresh_title_menu_buttons)
			btn.focus_exited.connect(_refresh_title_menu_buttons)
			btn.pressed.connect(actions[i])

		_continue_btn = _title_choices[1]
		return

	# Procedural Endesga 32 fallback ONLY if title sprites are missing
	_using_pixel_menu = false
	_title_screen = Control.new()
	_title_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_title_screen)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_screen.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(424.0, 244.0)
	ThemeUI.style_panel(card, ThemeUI.MIDNIGHT_SLATE, ThemeUI.TUNGSTEN_AMBER, 2, 10, 8, 3)
	center.add_child(card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 5)
	card.add_child(vb)

	var title_lbl: Label = Label.new()
	title_lbl.text = "SUBSUELO B"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(title_lbl, 16, ThemeUI.ARCHIVAL_PAPER)
	vb.add_child(title_lbl)

	var btn_box: HBoxContainer = HBoxContainer.new()
	btn_box.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_box.add_theme_constant_override("separation", 8)
	vb.add_child(btn_box)

	var start_btn: Button = Button.new()
	start_btn.text = "▶ NUEVA PARTIDA"
	ThemeUI.style_button(start_btn, ThemeUI.PINE_SHADOW, ThemeUI.EXHIBIT_GREEN, ThemeUI.VERDANT_HIGHLIGHT, ThemeUI.SPECULAR_WHITE, 8, 8, 3)
	start_btn.pressed.connect(_on_start_new_game)
	btn_box.add_child(start_btn)

	_continue_btn = Button.new()
	_continue_btn.text = "↻ CONTINUAR"
	ThemeUI.style_button(_continue_btn, ThemeUI.RESERVE_NAVY, ThemeUI.CLEAR_ZONE_BLUE, ThemeUI.GLASS_CYAN, ThemeUI.SPECULAR_WHITE, 8, 8, 3)
	_continue_btn.pressed.connect(_on_continue_game)
	btn_box.add_child(_continue_btn)


func _on_title_btn_hover(btn: Button) -> void:
	if not btn.disabled and not _fading:
		btn.grab_focus()


func _refresh_title_menu_buttons() -> void:
	for i in range(_title_choices.size()):
		var b: Button = _title_choices[i]
		var face: TextureRect = b.get_child(0) as TextureRect
		if face != null and face.texture is AtlasTexture:
			var state: int = 2 if b.disabled else int(b.has_focus())
			(face.texture as AtlasTexture).region = Rect2(float(202 * state), float(26 * i), 202.0, 26.0)


func _on_title_new_game_requested() -> void:
	if not GameState.has_save_file() or _title_confirm == null:
		_on_start_new_game()
		return
	AudioFoley.play_click()
	_title_confirm.visible = true
	for i in range(_title_choices.size()):
		_title_choices[i].visible = (i >= 4)
	_title_choices[4].grab_focus()
	_refresh_title_menu_buttons()


func _on_title_cancel_overwrite() -> void:
	AudioFoley.play_click()
	_show_title_screen_immediate()


func _on_replay_prologue() -> void:
	if _fading:
		return
	AudioFoley.play_click()
	_fade_to(func() -> void: _show_prologue_immediate(true))


func _on_quit_game() -> void:
	AudioFoley.play_click()
	get_tree().quit()


# ==============================================================================
# 2. PROLOGUE & WEEKLY STAIRCASE TRANSITION
# ==============================================================================

func _build_prologue_screen() -> void:
	_prologue_scene = PROLOGUE_SCENE_RES.instantiate() as Control
	add_child(_prologue_scene)
	_prologue_scene.connect("prologue_finished", _on_prologue_finished)


func _build_week_transition_screen() -> void:
	_week_transition = WEEK_TRANS_RES.instantiate() as Control
	add_child(_week_transition)
	_week_transition.connect("transition_finished", _on_week_transition_finished)


# ==============================================================================
# 3. OPENING GAZETTE SCREEN (480x270)
# ==============================================================================

func _build_opening_screen() -> void:
	_opening_screen = Control.new()
	_opening_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_opening_screen)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	_opening_screen.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	margin.add_child(vb)

	var mast_panel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(mast_panel, ThemeUI.MIDNIGHT_SLATE, ThemeUI.TUNGSTEN_AMBER, 1, 6, 4)
	vb.add_child(mast_panel)

	var mvb: VBoxContainer = VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 1)
	mast_panel.add_child(mvb)

	_open_date_lbl = Label.new()
	_open_date_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(_open_date_lbl, 6, ThemeUI.TUNGSTEN_AMBER)
	mvb.add_child(_open_date_lbl)

	_open_headline_lbl = Label.new()
	_open_headline_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_open_headline_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_open_headline_lbl, 9, ThemeUI.ARCHIVAL_PAPER)
	mvb.add_child(_open_headline_lbl)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 6)
	vb.add_child(cols)

	# Left: Zonas Claras
	var elite_card: PanelContainer = PanelContainer.new()
	elite_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(elite_card, ThemeUI.COLD_SILVER, ThemeUI.GUNMETAL_MID, 1, 6, 5)
	cols.add_child(elite_card)

	var evb: VBoxContainer = VBoxContainer.new()
	evb.add_theme_constant_override("separation", 3)
	elite_card.add_child(evb)

	var ehdr: Label = Label.new()
	ehdr.text = "○○○○○ LA GACETA DE LAS ZONAS CLARAS"
	ThemeUI.style_label(ehdr, 7, ThemeUI.RESERVE_NAVY)
	evb.add_child(ehdr)
	evb.add_child(ThemeUI.make_separator(ThemeUI.GUNMETAL_MID, 1))

	_open_elite_lbl = Label.new()
	_open_elite_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_open_elite_lbl, 7, ThemeUI.ABYSSAL_INK)
	evb.add_child(_open_elite_lbl)

	# Right: Módulos Periféricos
	var worker_card: PanelContainer = PanelContainer.new()
	worker_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(worker_card, ThemeUI.ARCHIVAL_PAPER, ThemeUI.MAHOGANY_SHADOW, 1, 6, 5)
	cols.add_child(worker_card)

	var wvb: VBoxContainer = VBoxContainer.new()
	wvb.add_theme_constant_override("separation", 3)
	worker_card.add_child(wvb)

	var whdr: Label = Label.new()
	whdr.text = "≡ EL PULSO DE LOS MÓDULOS"
	ThemeUI.style_label(whdr, 7, ThemeUI.WAX_CRIMSON)
	wvb.add_child(whdr)
	wvb.add_child(ThemeUI.make_separator(ThemeUI.MAHOGANY_SHADOW, 1))

	_open_worker_lbl = Label.new()
	_open_worker_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_open_worker_lbl, 7, ThemeUI.ABYSSAL_INK)
	wvb.add_child(_open_worker_lbl)

	# Directive strip
	var dir_panel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(dir_panel, ThemeUI.PLUM_UMBER, ThemeUI.TUNGSTEN_AMBER, 1, 6, 4)
	vb.add_child(dir_panel)

	var dvb: VBoxContainer = VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 1)
	dir_panel.add_child(dvb)

	var dhdr: Label = Label.new()
	dhdr.text = "DIRECTIVA DE TURNO · SUBSUELO B"
	ThemeUI.style_label(dhdr, 6, ThemeUI.TUNGSTEN_AMBER)
	dvb.add_child(dhdr)

	_open_directive_lbl = Label.new()
	_open_directive_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_open_directive_lbl, 6, ThemeUI.ARCHIVAL_PAPER)
	dvb.add_child(_open_directive_lbl)

	var cta_row: HBoxContainer = HBoxContainer.new()
	cta_row.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(cta_row)

	var enter_btn: Button = Button.new()
	enter_btn.text = "▶ SENTARSE EN LA MESA (ABRIR CAJA)"
	ThemeUI.style_button(enter_btn, ThemeUI.PINE_SHADOW, ThemeUI.EXHIBIT_GREEN, ThemeUI.VERDANT_HIGHLIGHT, ThemeUI.SPECULAR_WHITE, 7, 10, 3)
	enter_btn.pressed.connect(_on_enter_desk)
	cta_row.add_child(enter_btn)


# ==============================================================================
# 4. DESK SCREEN
# ==============================================================================

func _build_desk_screen() -> void:
	_desk_scene = DESK_SCENE_RES.instantiate() as Control
	add_child(_desk_scene)
	_desk_scene.connect("week_completed", _on_week_completed)


# ==============================================================================
# 5. SEMANARIO SCREEN (DOUBLE-VOICE CLOSING GAZETTE, 480x270)
# ==============================================================================

func _build_semanario_screen() -> void:
	_semanario_screen = Control.new()
	_semanario_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_semanario_screen)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	_semanario_screen.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	margin.add_child(vb)

	var hdr_panel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(hdr_panel, ThemeUI.MIDNIGHT_SLATE, ThemeUI.TUNGSTEN_AMBER, 1, 6, 3)
	vb.add_child(hdr_panel)

	_sem_header_lbl = Label.new()
	_sem_header_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(_sem_header_lbl, 8, ThemeUI.ARCHIVAL_PAPER)
	hdr_panel.add_child(_sem_header_lbl)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 6)
	vb.add_child(cols)

	# Left: Prensa de Zonas Claras
	var left_panel: PanelContainer = PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(left_panel, ThemeUI.COLD_SILVER, ThemeUI.GUNMETAL_MID, 1, 5, 4)
	cols.add_child(left_panel)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 3)
	left_panel.add_child(lvb)

	var ltitle: Label = Label.new()
	ltitle.text = "○○○○○ PRENSA DE ZONAS CLARAS"
	ThemeUI.style_label(ltitle, 7, ThemeUI.RESERVE_NAVY)
	lvb.add_child(ltitle)
	lvb.add_child(ThemeUI.make_separator(ThemeUI.GUNMETAL_MID, 1))

	var lscroll: ScrollContainer = ScrollContainer.new()
	lscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	lvb.add_child(lscroll)

	_sem_elite_list = VBoxContainer.new()
	_sem_elite_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sem_elite_list.add_theme_constant_override("separation", 4)
	lscroll.add_child(_sem_elite_list)

	# Right: Pulso de Módulos Periféricos
	var right_panel: PanelContainer = PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(right_panel, ThemeUI.ARCHIVAL_PAPER, ThemeUI.MAHOGANY_SHADOW, 1, 5, 4)
	cols.add_child(right_panel)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 3)
	right_panel.add_child(rvb)

	var rtitle: Label = Label.new()
	rtitle.text = "≡ PULSO DE MÓDULOS PERIFÉRICOS"
	ThemeUI.style_label(rtitle, 7, ThemeUI.WAX_CRIMSON)
	rvb.add_child(rtitle)
	rvb.add_child(ThemeUI.make_separator(ThemeUI.MAHOGANY_SHADOW, 1))

	var rscroll: ScrollContainer = ScrollContainer.new()
	rscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rvb.add_child(rscroll)

	_sem_worker_list = VBoxContainer.new()
	_sem_worker_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sem_worker_list.add_theme_constant_override("separation", 4)
	rscroll.add_child(_sem_worker_list)

	# Footer
	var fpanel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(fpanel, ThemeUI.MIDNIGHT_SLATE, ThemeUI.GUNMETAL_MID, 1, 6, 3)
	vb.add_child(fpanel)

	var fhb: HBoxContainer = HBoxContainer.new()
	fhb.add_theme_constant_override("separation", 6)
	fpanel.add_child(fhb)

	_sem_stats_lbl = Label.new()
	_sem_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_label(_sem_stats_lbl, 6, ThemeUI.ARCHIVAL_PAPER)
	fhb.add_child(_sem_stats_lbl)

	var to_ledger_btn: Button = Button.new()
	to_ledger_btn.text = "▶ LIQUIDACIÓN Y HOGAR"
	ThemeUI.style_button(to_ledger_btn, ThemeUI.RESERVE_NAVY, ThemeUI.CLEAR_ZONE_BLUE, ThemeUI.GLASS_CYAN, ThemeUI.SPECULAR_WHITE, 7, 8, 2)
	to_ledger_btn.pressed.connect(_on_to_ledger_pressed)
	fhb.add_child(to_ledger_btn)


# ==============================================================================
# 6. LEDGER SCREEN (SALARY, EXPENSES, FAMILY SURVIVAL, 480x270)
# ==============================================================================

func _build_ledger_screen() -> void:
	_ledger_screen = Control.new()
	_ledger_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_ledger_screen)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	_ledger_screen.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	margin.add_child(vb)

	_ledger_hdr_lbl = Label.new()
	_ledger_hdr_lbl.text = "LIQUIDACIÓN Y GASTOS · MÓDULO PERIFÉRICO 9B"
	_ledger_hdr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(_ledger_hdr_lbl, 8, ThemeUI.TUNGSTEN_AMBER)
	vb.add_child(_ledger_hdr_lbl)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 6)
	vb.add_child(cols)

	# Left: Balance + Checkboxes
	var left_card: PanelContainer = PanelContainer.new()
	left_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(left_card, ThemeUI.MIDNIGHT_SLATE, ThemeUI.TUNGSTEN_AMBER, 1, 6, 4)
	cols.add_child(left_card)

	var lvb: VBoxContainer = VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 3)
	left_card.add_child(lvb)

	_ledger_summary_lbl = Label.new()
	_ledger_summary_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_ledger_summary_lbl, 6, ThemeUI.ARCHIVAL_PAPER)
	lvb.add_child(_ledger_summary_lbl)

	lvb.add_child(ThemeUI.make_separator(ThemeUI.GUNMETAL_MID, 1))

	_chk_rent = _make_expense_checkbox("Alquiler Módulo 9B ($%d) — Mora = desalojo" % GameState.COST_RENT, true)
	_chk_food = _make_expense_checkbox("Raciones Básicas ($%d) — Comida familiar" % GameState.COST_FOOD, true)
	_chk_heat = _make_expense_checkbox("Calefacción ($%d) — Frío húmedo" % GameState.COST_HEAT, true)
	_chk_meds = _make_expense_checkbox("Inhalador Tomás ($%d) — Bronquitis" % GameState.COST_MEDS, true)
	_chk_luxury = _make_expense_checkbox("Cena fresca y libros ($%d) — Ánimo" % GameState.COST_LUXURY, false)

	for chk in [_chk_rent, _chk_food, _chk_heat, _chk_meds, _chk_luxury]:
		chk.toggled.connect(_on_expense_toggled)
		lvb.add_child(chk)

	lvb.add_child(ThemeUI.make_separator(ThemeUI.GUNMETAL_MID, 1))

	_ledger_proj_lbl = Label.new()
	_ledger_proj_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_ledger_proj_lbl, 7, ThemeUI.VERDANT_HIGHLIGHT)
	lvb.add_child(_ledger_proj_lbl)

	# Right: Family + Ideology Bars
	var right_vb: VBoxContainer = VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 4)
	cols.add_child(right_vb)

	var fam_panel: PanelContainer = PanelContainer.new()
	fam_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(fam_panel, ThemeUI.MIDNIGHT_SLATE, ThemeUI.GUNMETAL_MID, 1, 5, 4)
	right_vb.add_child(fam_panel)

	var fvb: VBoxContainer = VBoxContainer.new()
	fvb.add_theme_constant_override("separation", 3)
	fam_panel.add_child(fvb)

	var fhdr: Label = Label.new()
	fhdr.text = "FAMILIA · MÓDULO 9B"
	ThemeUI.style_label(fhdr, 6, ThemeUI.TUNGSTEN_AMBER)
	fvb.add_child(fhdr)

	_ledger_family_box = VBoxContainer.new()
	_ledger_family_box.add_theme_constant_override("separation", 3)
	fvb.add_child(_ledger_family_box)

	var bars_panel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(bars_panel, ThemeUI.MIDNIGHT_SLATE, ThemeUI.GUNMETAL_MID, 1, 5, 4)
	right_vb.add_child(bars_panel)

	var bvb: VBoxContainer = VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 3)
	bars_panel.add_child(bvb)

	var bhdr: Label = Label.new()
	bhdr.text = "TERMÓMETRO CULTURAL (2094)"
	ThemeUI.style_label(bhdr, 6, ThemeUI.TUNGSTEN_AMBER)
	bvb.add_child(bhdr)

	_ledger_bars_box = VBoxContainer.new()
	_ledger_bars_box.add_theme_constant_override("separation", 3)
	bvb.add_child(_ledger_bars_box)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(btn_row)

	_ledger_confirm_btn = Button.new()
	_ledger_confirm_btn.text = "✓ CONFIRMAR Y PASAR A SEMANA 2 ▶"
	ThemeUI.style_button(_ledger_confirm_btn, ThemeUI.PINE_SHADOW, ThemeUI.EXHIBIT_GREEN, ThemeUI.VERDANT_HIGHLIGHT, ThemeUI.SPECULAR_WHITE, 7, 10, 3)
	_ledger_confirm_btn.pressed.connect(_on_confirm_ledger)
	btn_row.add_child(_ledger_confirm_btn)


# ==============================================================================
# 7. EPILOGUE SCREEN (480x270)
# ==============================================================================

func _build_epilogue_screen() -> void:
	_epilogue_screen = Control.new()
	_epilogue_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_epilogue_screen)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_bottom", 6)
	_epilogue_screen.add_child(margin)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	margin.add_child(vb)

	var top_card: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(top_card, ThemeUI.MIDNIGHT_SLATE, ThemeUI.TUNGSTEN_AMBER, 1, 6, 4)
	vb.add_child(top_card)

	var tvb: VBoxContainer = VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 2)
	top_card.add_child(tvb)

	var badge: Label = Label.new()
	badge.text = "CIERRE DE CAMPAÑA (SEMANAS 1–2) · SUBSUELO B v0.2.0-alpha"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(badge, 6, ThemeUI.TUNGSTEN_AMBER)
	tvb.add_child(badge)

	_epi_title_lbl = Label.new()
	_epi_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(_epi_title_lbl, 11, ThemeUI.ARCHIVAL_PAPER)
	tvb.add_child(_epi_title_lbl)

	_epi_body_lbl = Label.new()
	_epi_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_epi_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_epi_body_lbl, 7, ThemeUI.COLD_SILVER)
	tvb.add_child(_epi_body_lbl)

	_epi_alert_lbl = Label.new()
	_epi_alert_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_epi_alert_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_epi_alert_lbl, 6, ThemeUI.CORAL_FLUSH)
	tvb.add_child(_epi_alert_lbl)

	var cols: HBoxContainer = HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 6)
	vb.add_child(cols)

	var fpanel: PanelContainer = PanelContainer.new()
	fpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(fpanel, ThemeUI.MIDNIGHT_SLATE, ThemeUI.GUNMETAL_MID, 1, 5, 4)
	cols.add_child(fpanel)

	var fvb: VBoxContainer = VBoxContainer.new()
	fvb.add_theme_constant_override("separation", 3)
	fpanel.add_child(fvb)

	var fl: Label = Label.new()
	fl.text = "MÓDULO 9B TRAS LA LIQUIDACIÓN"
	ThemeUI.style_label(fl, 6, ThemeUI.TUNGSTEN_AMBER)
	fvb.add_child(fl)

	_epi_family_box = VBoxContainer.new()
	_epi_family_box.add_theme_constant_override("separation", 3)
	fvb.add_child(_epi_family_box)

	var dpanel: PanelContainer = PanelContainer.new()
	dpanel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(dpanel, ThemeUI.MIDNIGHT_SLATE, ThemeUI.GUNMETAL_MID, 1, 5, 4)
	cols.add_child(dpanel)

	var dvb: VBoxContainer = VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 3)
	dpanel.add_child(dvb)

	var dl: Label = Label.new()
	dl.text = "DECISIONES EN EL ARCHIVO (S1–S2)"
	ThemeUI.style_label(dl, 6, ThemeUI.TUNGSTEN_AMBER)
	dvb.add_child(dl)

	var dscroll: ScrollContainer = ScrollContainer.new()
	dscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dvb.add_child(dscroll)

	_epi_decisions_box = VBoxContainer.new()
	_epi_decisions_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_epi_decisions_box.add_theme_constant_override("separation", 3)
	dscroll.add_child(_epi_decisions_box)

	var bpanel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(bpanel, ThemeUI.ABYSSAL_INK, ThemeUI.GUNMETAL_MID, 1, 6, 3)
	vb.add_child(bpanel)

	var bhb: HBoxContainer = HBoxContainer.new()
	bhb.add_theme_constant_override("separation", 6)
	bpanel.add_child(bhb)

	_epi_stats_lbl = Label.new()
	_epi_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_label(_epi_stats_lbl, 6, ThemeUI.ARCHIVAL_PAPER)
	bhb.add_child(_epi_stats_lbl)

	var replay_btn: Button = Button.new()
	replay_btn.text = "↺ REJUGAR"
	ThemeUI.style_button(replay_btn, ThemeUI.PINE_SHADOW, ThemeUI.EXHIBIT_GREEN, ThemeUI.VERDANT_HIGHLIGHT, ThemeUI.SPECULAR_WHITE, 7, 7, 2)
	replay_btn.pressed.connect(_on_start_new_game)
	bhb.add_child(replay_btn)

	var title_btn: Button = Button.new()
	title_btn.text = "⌂ TÍTULO"
	ThemeUI.style_button(title_btn, ThemeUI.CABINET_INDIGO, ThemeUI.GUNMETAL_MID, ThemeUI.STEEL_LIGHT, ThemeUI.SPECULAR_WHITE, 7, 7, 2)
	title_btn.pressed.connect(func() -> void: _fade_to(_show_title_screen_immediate))
	bhb.add_child(title_btn)


# ==============================================================================
# NAVIGATION & SMOOTH TRANSITION HANDLERS
# ==============================================================================

func _hide_all_screens() -> void:
	_title_screen.visible = false
	_prologue_scene.visible = false
	_week_transition.visible = false
	_opening_screen.visible = false
	_desk_scene.visible = false
	_semanario_screen.visible = false
	_ledger_screen.visible = false
	_epilogue_screen.visible = false


func _fade_to(callback: Callable) -> void:
	if _fading:
		callback.call()
		return
	_fading = true
	var tw: Tween = create_tween()
	tw.tween_property(_fade_curtain, "modulate:a", 1.0, 0.16)
	tw.tween_callback(callback)
	tw.tween_property(_fade_curtain, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void: _fading = false)


func _show_title_screen_immediate() -> void:
	_hide_all_screens()
	_title_screen.visible = true
	if _using_pixel_menu:
		if _title_confirm != null:
			_title_confirm.visible = false
		for i in range(_title_choices.size()):
			_title_choices[i].visible = (i < 4)
		var has_save: bool = GameState.has_save_file()
		_continue_btn.disabled = not has_save
		_title_choices[1 if has_save else 0].grab_focus()
		_refresh_title_menu_buttons()
	else:
		_continue_btn.visible = GameState.has_save_file()


func _on_start_new_game() -> void:
	AudioFoley.play_click()
	GameState.reset_new_game()
	_fade_to(func() -> void: _show_prologue_immediate(false))


func _show_prologue_immediate(standalone_replay: bool = false) -> void:
	_hide_all_screens()
	_prologue_scene.visible = true
	_prologue_scene.call("start_prologue", standalone_replay)


func _on_prologue_finished(standalone_replay: bool = false) -> void:
	if standalone_replay:
		_show_title_screen_immediate()
		if _using_pixel_menu and _title_choices.size() > 2:
			_title_choices[2].grab_focus()
			_refresh_title_menu_buttons()
	else:
		_show_week_transition_immediate(GameState.week)


func _show_week_transition_immediate(week_num: int) -> void:
	_hide_all_screens()
	_week_transition.visible = true
	_week_transition.call("play_week_transition", week_num)


func _on_week_transition_finished() -> void:
	_show_opening_gazette_immediate()


func _on_continue_game() -> void:
	AudioFoley.play_click()
	if not GameState.load_game():
		GameState.reset_new_game()
		_fade_to(_show_prologue_immediate)
		return

	var already_done: int = 0
	for entry in GameState.validated_cases:
		if int(entry.get("week", 1)) == GameState.week:
			already_done += 1

	var remaining_slots: int = maxi(0, 5 - already_done)
	if remaining_slots <= 0:
		if GameState.salary_paid_this_week:
			if GameState.week < GameState.max_weeks:
				GameState.advance_week()
				GameState.save_game()
				_fade_to(func() -> void: _show_week_transition_immediate(GameState.week))
			else:
				_fade_to(func() -> void: _show_epilogue_immediate({"in_debt": GameState.credits < 0, "eviction_risk": false}))
		else:
			_fade_to(_show_semanario_immediate)
	else:
		var queue: Array[Dictionary] = CaseDeck.build_week_queue(GameState.week, remaining_slots)
		if queue.is_empty():
			_fade_to(_show_semanario_immediate)
		else:
			_fade_to(func() -> void:
				_hide_all_screens()
				_desk_scene.visible = true
				_desk_scene.call("start_week_shift", queue)
			)


func _show_opening_gazette_immediate() -> void:
	_hide_all_screens()
	_opening_screen.visible = true

	var opening: Dictionary = CaseDeck.get_week_opening(GameState.week)
	_open_date_lbl.text = str(opening.get("date", "Semana %d · Año 2094" % GameState.week))
	_open_headline_lbl.text = str(opening.get("headline", opening.get("title", "APERTURA DEL ARCHIVO")))
	_open_elite_lbl.text = str(opening.get("body_elite", opening.get("body", "")))
	_open_worker_lbl.text = str(opening.get("body_workers", "Los Módulos Periféricos observan el Subsuelo B."))
	_open_directive_lbl.text = str(opening.get("directive", "Coteje fechas, códigos y tratados contra el Manual físico."))


func _on_enter_desk() -> void:
	AudioFoley.play_click()
	var queue: Array[Dictionary] = CaseDeck.build_week_queue(GameState.week, 5)
	_fade_to(func() -> void:
		_hide_all_screens()
		_desk_scene.visible = true
		_desk_scene.call("start_week_shift", queue)
	)


func _on_week_completed() -> void:
	_fade_to(_show_semanario_immediate)


func _show_semanario_immediate() -> void:
	_hide_all_screens()
	_semanario_screen.visible = true
	AudioFoley.play_paper()

	_sem_header_lbl.text = "SEMANARIO DE CIERRE · SEMANA %d / %d · AÑO 2094" % [GameState.week, GameState.max_weeks]
	_sem_stats_lbl.text = "Heg: %+d | Conc: %+d | Int: %+d | Caja: $%d" % [
		GameState.hegemony, GameState.consciousness, GameState.integrity, GameState.credits
	]

	_populate_news_column(_sem_elite_list, GameState.week_elite_news, true)
	_populate_news_column(_sem_worker_list, GameState.week_worker_news, false)


func _populate_news_column(container: VBoxContainer, articles: Array[Dictionary], is_elite: bool) -> void:
	for c in container.get_children():
		c.queue_free()

	if articles.is_empty():
		var empty_lbl: Label = Label.new()
		empty_lbl.text = "Sin artículos esta semana."
		ThemeUI.style_label(empty_lbl, 6, ThemeUI.MAHOGANY_SHADOW)
		container.add_child(empty_lbl)
		return

	for art in articles:
		var is_retro: bool = bool(art.get("is_retro", false))
		var tag: String = str(art.get("tag", "ZONAS CLARAS" if is_elite else "MÓDULOS"))
		var title: String = str(art.get("title", art.get("headline", "Nota")))
		var body: String = str(art.get("body", ""))

		var card: PanelContainer = PanelContainer.new()
		var bg: Color = ThemeUI.SPECULAR_WHITE if is_elite else ThemeUI.AGED_PARCHMENT_MID
		var bd: Color = ThemeUI.DESTROY_VERMILION if is_retro else (ThemeUI.GUNMETAL_MID if is_elite else ThemeUI.MAHOGANY_SHADOW)
		ThemeUI.style_panel(card, bg, bd, 1, 4, 3)
		container.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 1)
		card.add_child(vb)

		var tag_lbl: Label = Label.new()
		tag_lbl.text = ("⚡ %s" % tag) if is_retro else tag
		var tag_col: Color = ThemeUI.WAX_CRIMSON if is_retro else (ThemeUI.RESERVE_NAVY if is_elite else ThemeUI.WAX_CRIMSON)
		ThemeUI.style_label(tag_lbl, 5, tag_col)
		vb.add_child(tag_lbl)

		var title_lbl: Label = Label.new()
		title_lbl.text = title
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(title_lbl, 7, ThemeUI.ABYSSAL_INK)
		vb.add_child(title_lbl)

		var body_lbl: Label = Label.new()
		body_lbl.text = body
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(body_lbl, 6, ThemeUI.PLUM_UMBER)
		vb.add_child(body_lbl)


func _on_to_ledger_pressed() -> void:
	AudioFoley.play_click()
	_fade_to(_show_ledger_immediate)


func _show_ledger_immediate() -> void:
	GameState.pay_weekly_salary()
	_hide_all_screens()
	_ledger_screen.visible = true

	_ledger_hdr_lbl.text = "LIQUIDACIÓN SEMANA %d/%d · MÓDULO PERIFÉRICO 9B" % [GameState.week, GameState.max_weeks]
	_chk_rent.set_pressed_no_signal(true)
	_chk_food.set_pressed_no_signal(true)
	_chk_heat.set_pressed_no_signal(true)
	_chk_meds.set_pressed_no_signal(true)
	_chk_luxury.set_pressed_no_signal(false)

	_ledger_summary_lbl.text = (
		"Sueldo: +$%d | Bonos: +$%d | Sobres: +$%d | Multas: -$%d\nDISPONIBLE: $%d"
	) % [
		GameState.base_weekly_salary,
		GameState.week_bonuses,
		GameState.week_bribes,
		GameState.week_fines,
		GameState.credits
	]

	var has_next_week: bool = (GameState.week < GameState.max_weeks)
	_ledger_confirm_btn.text = (
		"✓ PAGAR Y PASAR A SEMANA %d ▶" % (GameState.week + 1)
		if has_next_week
		else "✓ CONFIRMAR Y VER EPÍLOGO FINAL ▶"
	)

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
		warn = " ⚠ DESALOJO"
	elif after < 0:
		warn = " ⚠ DEUDA"

	_ledger_proj_lbl.text = "GASTOS: -$%d → RESTA: $%d%s" % [total, after, warn]
	_ledger_proj_lbl.add_theme_color_override(
		"font_color",
		ThemeUI.CORAL_FLUSH if (after < 0 or not _chk_rent.button_pressed) else ThemeUI.VERDANT_HIGHLIGHT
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

	if GameState.week < GameState.max_weeks:
		GameState.advance_week()
		GameState.save_game()
		_fade_to(func() -> void: _show_week_transition_immediate(GameState.week))
	else:
		GameState.save_game()
		_fade_to(func() -> void: _show_epilogue_immediate(report))


func _show_epilogue_immediate(expense_report: Dictionary) -> void:
	_hide_all_screens()
	_epilogue_screen.visible = true

	var ending: Dictionary = GameState.get_ending_summary()
	_epi_title_lbl.text = str(ending.get("title", "Cierre de Campaña"))
	_epi_body_lbl.text = str(ending.get("body", ""))

	var alerts: Array[String] = []
	if bool(expense_report.get("eviction_risk", false)):
		alerts.append("⚠ ORDEN DE DESALOJO EN MÓDULO 9B")
	if bool(expense_report.get("in_debt", false)):
		alerts.append("⚠ EN DEUDA ($%d)" % GameState.credits)
	var crit: Variant = expense_report.get("critical_members", [])
	if typeof(crit) == TYPE_ARRAY and not (crit as Array).is_empty():
		alerts.append("⚠ CRÍTICO: " + ", ".join(crit as Array))

	_epi_alert_lbl.text = " · ".join(alerts)
	_epi_alert_lbl.visible = not alerts.is_empty()

	_populate_family_cards(_epi_family_box)

	for c in _epi_decisions_box.get_children():
		c.queue_free()

	for entry in GameState.validated_cases:
		var wk: int = int(entry.get("week", 1))
		var code: String = str(entry.get("code", ""))
		var title: String = str(entry.get("title", ""))
		var action: String = str(entry.get("action", "reserve"))
		var status_lbl: String = str(entry.get("status_label", action.to_upper()))
		var bribe_taken: bool = bool(entry.get("bribe_taken", false))
		var retro_changed: bool = bool(entry.get("retro_changed", false))

		var card: PanelContainer = PanelContainer.new()
		ThemeUI.style_panel(card, ThemeUI.ABYSSAL_INK, ThemeUI.get_action_color(action), 1, 4, 2)
		_epi_decisions_box.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 1)
		card.add_child(vb)

		var l1: Label = Label.new()
		l1.text = "[S%d] %s · %s" % [wk, code, title]
		l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(l1, 6, ThemeUI.ARCHIVAL_PAPER)
		vb.add_child(l1)

		var extras: Array[String] = [status_lbl]
		if retro_changed:
			extras.append("⚡ RETRO")
		if bribe_taken:
			extras.append("✉ SOBRE")

		var l2: Label = Label.new()
		l2.text = " · ".join(extras)
		ThemeUI.style_label(l2, 6, ThemeUI.get_action_color(action))
		vb.add_child(l2)

	_epi_stats_lbl.text = "$%d | Heg %+d | Conc %+d | Int %+d | Sobres $%d" % [
		GameState.credits, GameState.hegemony, GameState.consciousness, GameState.integrity, GameState.total_bribes
	]


# ==============================================================================
# SHARED COMPACT WIDGETS (480x270)
# ==============================================================================

func _make_expense_checkbox(label_text: String, default_on: bool) -> CheckBox:
	var chk: CheckBox = CheckBox.new()
	chk.text = label_text
	chk.button_pressed = default_on
	chk.add_theme_font_size_override("font_size", 6)
	chk.add_theme_color_override("font_color", ThemeUI.COLD_SILVER)
	chk.add_theme_color_override("font_hover_color", ThemeUI.LAMP_HIGHLIGHT)
	chk.add_theme_color_override("font_pressed_color", ThemeUI.TUNGSTEN_AMBER)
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
		ThemeUI.style_panel(card, ThemeUI.ABYSSAL_INK, hcol, 1, 4, 2)
		container.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 1)
		card.add_child(vb)

		var top: HBoxContainer = HBoxContainer.new()
		vb.add_child(top)

		var nl: Label = Label.new()
		nl.text = "%s (%s)" % [mname, mrole]
		nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ThemeUI.style_label(nl, 6, ThemeUI.ARCHIVAL_PAPER)
		top.add_child(nl)

		var hl: Label = Label.new()
		hl.text = "[%s]" % hlabel.to_upper()
		ThemeUI.style_label(hl, 6, hcol)
		top.add_child(hl)

		var sl: Label = Label.new()
		sl.text = mstatus
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(sl, 5, ThemeUI.COLD_SILVER)
		vb.add_child(sl)


func _populate_ideology_bars(container: VBoxContainer) -> void:
	for c in container.get_children():
		c.queue_free()

	_add_metric_bar(container, "Hegemonía Zonas Claras", GameState.hegemony, ThemeUI.CLEAR_ZONE_BLUE)
	_add_metric_bar(container, "Conciencia Periférica", GameState.consciousness, ThemeUI.VERDANT_HIGHLIGHT)
	_add_metric_bar(container, "Integridad del Oficio", GameState.integrity, ThemeUI.TUNGSTEN_AMBER)


func _add_metric_bar(parent: VBoxContainer, label_text: String, val: int, bar_color: Color) -> void:
	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	parent.add_child(vb)

	var top: HBoxContainer = HBoxContainer.new()
	vb.add_child(top)

	var l: Label = Label.new()
	l.text = label_text
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_label(l, 6, ThemeUI.COLD_SILVER)
	top.add_child(l)

	var vl: Label = Label.new()
	vl.text = "%+d" % val
	ThemeUI.style_label(vl, 6, bar_color)
	top.add_child(vl)

	var pb: ProgressBar = ProgressBar.new()
	pb.min_value = -12.0
	pb.max_value = 12.0
	pb.value = clampf(float(val), -12.0, 12.0)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0.0, 6.0)
	pb.add_theme_stylebox_override("background", ThemeUI.make_box(ThemeUI.ABYSSAL_INK, ThemeUI.GUNMETAL_MID, 1, 0, 0))
	pb.add_theme_stylebox_override("fill", ThemeUI.make_box(bar_color, ThemeUI.ABYSSAL_INK, 1, 0, 0))
	vb.add_child(pb)
