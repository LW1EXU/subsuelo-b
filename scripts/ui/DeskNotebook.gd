class_name DeskNotebook
extends Control
## Physical movable leather Notebook & Verification Manual on the 480x270 POV desk (MIT, Endesga 32).
## 3 physical states honoring docs/HANDOFF_ART_TO_GODOT.md:
## 1) Closed: props/notebook_closed.png (40x48) at (107, 143)
## 2) Desk Open: props/notebook_open.png (146x112) at (71, 108) with local titles (11,9)/(81,9)
##    and quick-reference lines at (11,19)/(81,19) with 9px step
## 3) Expanded Manual: 214x178 draggable 6-tab binder (REGLAS, PACTOS, CRONO, SELLOS, NOTAS, ARCHIVO).

const ThemeUI = preload("res://scripts/ui/UITheme.gd")
const ArtGen = preload("res://scripts/ui/PixelArtGen.gd")

signal notebook_toggled(is_open: bool)
signal reclassified(result: Dictionary)
signal brought_to_front(node: Control)

const CLOSED_SIZE: Vector2 = Vector2(40.0, 56.0)
const DESK_OPEN_SIZE: Vector2 = Vector2(146.0, 112.0)
const EXPANDED_SIZE: Vector2 = Vector2(214.0, 178.0)

var is_open: bool = false
var is_expanded: bool = false
var _active_tab: int = 0
var _closed_pos: Vector2 = Vector2(107.0, 143.0)
var _desk_open_pos: Vector2 = Vector2(71.0, 108.0)
var _expanded_pos: Vector2 = Vector2(8.0, 52.0)

var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _drag_start_pos: Vector2 = Vector2.ZERO
var _moved_distance: float = 0.0

var _shadow_rect: ColorRect

# 1. Closed state widgets
var _closed_root: Control
var _closed_tex: TextureRect

# 2. Desk-open state widgets (real props/notebook_open.png 146x112)
var _desk_open_root: Control
var _desk_open_tex: TextureRect
var _quick_right_lbl: Label

# 3. Expanded 6-tab binder widgets
var _open_panel: PanelContainer
var _tab_buttons: Array[Button] = []
var _tab_contents: Array[ScrollContainer] = []
var _notes_edit: TextEdit
var _figures_box: VBoxContainer
var _archive_box: VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_build_ui()
	_populate_static_tabs()
	refresh_dynamic_tabs()
	set_open(false, false)


func _build_ui() -> void:
	_shadow_rect = ColorRect.new()
	_shadow_rect.color = ThemeUI.ABYSSAL_INK
	_shadow_rect.position = Vector2(3.0, 3.0)
	_shadow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shadow_rect)

	# --- 1. Closed Physical Leather Notebook (40x48 + tag) ---
	_closed_root = Control.new()
	_closed_root.size = CLOSED_SIZE
	_closed_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_closed_root)

	_closed_tex = TextureRect.new()
	_closed_tex.position = Vector2.ZERO
	_closed_tex.size = Vector2(40.0, 48.0)
	_closed_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_closed_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_closed_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nb_tex: Texture2D = ArtGen.load_sprite_from_paths([
		"res://assets/sprites/props/notebook_closed.png",
	])
	if nb_tex != null:
		_closed_tex.texture = nb_tex
	else:
		var fb: ColorRect = ColorRect.new()
		fb.size = Vector2(40.0, 48.0)
		fb.color = ThemeUI.MAHOGANY_SHADOW
		fb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_closed_root.add_child(fb)
	_closed_root.add_child(_closed_tex)

	var tag_bg: PanelContainer = PanelContainer.new()
	tag_bg.position = Vector2(0.0, 46.0)
	tag_bg.size = Vector2(40.0, 10.0)
	tag_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_panel(tag_bg, ThemeUI.ABYSSAL_INK, ThemeUI.TUNGSTEN_AMBER, 1, 1, 0)
	_closed_root.add_child(tag_bg)

	var tag_lbl: Label = Label.new()
	tag_lbl.text = "MANUAL"
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(tag_lbl, 5, ThemeUI.ARCHIVAL_PAPER)
	tag_bg.add_child(tag_lbl)

	# --- 2. Desk Open Double-Page Spread (props/notebook_open.png 146x112) ---
	_desk_open_root = Control.new()
	_desk_open_root.size = DESK_OPEN_SIZE
	_desk_open_root.visible = false
	_desk_open_root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_desk_open_root)

	_desk_open_tex = TextureRect.new()
	_desk_open_tex.position = Vector2.ZERO
	_desk_open_tex.size = DESK_OPEN_SIZE
	_desk_open_tex.stretch_mode = TextureRect.STRETCH_KEEP
	_desk_open_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_desk_open_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nb_open_tex: Texture2D = ArtGen.load_sprite_from_paths([
		"res://assets/sprites/props/notebook_open.png",
	])
	if nb_open_tex != null:
		_desk_open_tex.texture = nb_open_tex
	else:
		var fb2: ColorRect = ColorRect.new()
		fb2.size = DESK_OPEN_SIZE
		fb2.color = ThemeUI.ARCHIVAL_PAPER
		fb2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_desk_open_root.add_child(fb2)
	_desk_open_root.add_child(_desk_open_tex)

	# Left Page Title (11, 9) & Quick Key Dates from (11, 19) with 9px line step
	var lt: Label = Label.new()
	lt.text = "MANUAL"
	lt.position = Vector2(11.0, 8.0)
	lt.size = Vector2(56.0, 10.0)
	lt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(lt, 6, ThemeUI.WAX_CRIMSON)
	_desk_open_root.add_child(lt)

	var left_lines: Array[String] = [
		"2051 JHA/REG",
		"2062 FIN IA",
		"2068 MH ○○○○○",
		"2074 †OKAFOR",
		"2079 AU- UNI",
		"2086 †CASTRO",
	]
	for li in range(left_lines.size()):
		var ll: Label = Label.new()
		ll.text = left_lines[li]
		ll.position = Vector2(11.0, 19.0 + float(li * 9))
		ll.size = Vector2(58.0, 9.0)
		ll.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ThemeUI.style_label(ll, 5, ThemeUI.ABYSSAL_INK)
		_desk_open_root.add_child(ll)

	# Right Page Title (81, 9) & Live Status from (81, 19)
	var rt: Label = Label.new()
	rt.text = "REGISTRO"
	rt.position = Vector2(81.0, 8.0)
	rt.size = Vector2(56.0, 10.0)
	rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(rt, 6, ThemeUI.RESERVE_NAVY)
	_desk_open_root.add_child(rt)

	_quick_right_lbl = Label.new()
	_quick_right_lbl.position = Vector2(81.0, 19.0)
	_quick_right_lbl.size = Vector2(56.0, 56.0)
	_quick_right_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quick_right_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_quick_right_lbl, 5, ThemeUI.ABYSSAL_INK)
	_desk_open_root.add_child(_quick_right_lbl)

	var expand_btn: Button = Button.new()
	expand_btn.text = "VER TODO"
	expand_btn.position = Vector2(10.0, 86.0)
	expand_btn.size = Vector2(58.0, 14.0)
	ThemeUI.style_button(expand_btn, ThemeUI.MAHOGANY_SHADOW, ThemeUI.WALNUT_MID, ThemeUI.PLUM_UMBER, ThemeUI.ARCHIVAL_PAPER, 5, 2, 0)
	expand_btn.pressed.connect(func() -> void: set_expanded(true, true))
	_desk_open_root.add_child(expand_btn)

	var fold_btn: Button = Button.new()
	fold_btn.text = "CERRAR"
	fold_btn.position = Vector2(81.0, 86.0)
	fold_btn.size = Vector2(54.0, 14.0)
	ThemeUI.style_button(fold_btn, ThemeUI.PLUM_UMBER, ThemeUI.WAX_CRIMSON, ThemeUI.OCHRE_SAND, ThemeUI.ARCHIVAL_PAPER, 5, 2, 0)
	fold_btn.pressed.connect(func() -> void: set_open(false, true))
	_desk_open_root.add_child(fold_btn)

	# --- 3. Expanded 6-Tab Manual/Libreta Binder (214x178) ---
	_open_panel = PanelContainer.new()
	_open_panel.position = Vector2.ZERO
	_open_panel.size = EXPANDED_SIZE
	_open_panel.custom_minimum_size = EXPANDED_SIZE
	_open_panel.visible = false
	_open_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	ThemeUI.style_panel(_open_panel, ThemeUI.MAHOGANY_SHADOW, ThemeUI.PLUM_UMBER, 2, 4, 3, 0)
	add_child(_open_panel)

	var root_vb: VBoxContainer = VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 3)
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.mouse_filter = Control.MOUSE_FILTER_PASS
	_open_panel.add_child(root_vb)

	var hdr_hb: HBoxContainer = HBoxContainer.new()
	hdr_hb.add_theme_constant_override("separation", 3)
	hdr_hb.mouse_filter = Control.MOUSE_FILTER_PASS
	root_vb.add_child(hdr_hb)

	var grip_lbl: Label = Label.new()
	grip_lbl.text = "≡ MANUAL Y LIBRETA"
	grip_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(grip_lbl, 6, ThemeUI.LAMP_HIGHLIGHT)
	hdr_hb.add_child(grip_lbl)

	var desk_btn: Button = Button.new()
	desk_btn.text = "MESA"
	ThemeUI.style_button(desk_btn, ThemeUI.WALNUT_MID, ThemeUI.OCHRE_SAND, ThemeUI.PLUM_UMBER, ThemeUI.ABYSSAL_INK, 6, 4, 0)
	desk_btn.pressed.connect(func() -> void: set_expanded(false, true))
	hdr_hb.add_child(desk_btn)

	var close_btn: Button = Button.new()
	close_btn.text = "×"
	ThemeUI.style_button(close_btn, ThemeUI.PLUM_UMBER, ThemeUI.WAX_CRIMSON, ThemeUI.OCHRE_SAND, ThemeUI.ARCHIVAL_PAPER, 6, 4, 0)
	close_btn.pressed.connect(func() -> void: set_open(false, true))
	hdr_hb.add_child(close_btn)

	# 6 Compact Tabs
	var tab_hb: HBoxContainer = HBoxContainer.new()
	tab_hb.add_theme_constant_override("separation", 2)
	root_vb.add_child(tab_hb)

	var tab_names: Array[String] = ["REGLAS", "PACTOS", "CRONO", "SELLOS", "NOTAS", "ARCHIVO"]
	for i in range(tab_names.size()):
		var tb: Button = Button.new()
		tb.text = tab_names[i]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.pressed.connect(_select_tab.bind(i))
		tab_hb.add_child(tb)
		_tab_buttons.append(tb)

	# Parchment Interior Page Area
	var page_holder: PanelContainer = PanelContainer.new()
	page_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeUI.style_panel(page_holder, ThemeUI.ARCHIVAL_PAPER, ThemeUI.PLUM_UMBER, 1, 4, 3)
	root_vb.add_child(page_holder)

	for i in range(tab_names.size()):
		var sc: ScrollContainer = ScrollContainer.new()
		sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		sc.visible = (i == 0)
		page_holder.add_child(sc)

		var inner: VBoxContainer = VBoxContainer.new()
		inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inner.add_theme_constant_override("separation", 4)
		sc.add_child(inner)
		_tab_contents.append(sc)

	# Dynamic Tab 4 (NOTAS + Figuras Históricas)
	var notes_inner: VBoxContainer = _tab_contents[4].get_child(0) as VBoxContainer
	var nhdr: Label = Label.new()
	nhdr.text = "APUNTES PROPIOS (FECHAS, FIRMAS, SOSPECHAS)"
	ThemeUI.style_label(nhdr, 6, ThemeUI.WAX_CRIMSON)
	notes_inner.add_child(nhdr)

	_notes_edit = TextEdit.new()
	_notes_edit.custom_minimum_size = Vector2(0.0, 48.0)
	_notes_edit.placeholder_text = "Anotá tus cruces aquí (ej. Okafor † 12/09/2074, AU- desde 2079)..."
	_notes_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_notes_edit.add_theme_font_size_override("font_size", 6)
	_notes_edit.add_theme_color_override("font_color", ThemeUI.ABYSSAL_INK)
	_notes_edit.add_theme_color_override("font_placeholder_color", ThemeUI.MAHOGANY_SHADOW)
	_notes_edit.add_theme_stylebox_override("normal", ThemeUI.make_box(ThemeUI.AGED_PARCHMENT_MID, ThemeUI.PLUM_UMBER, 1, 3, 2))
	_notes_edit.text = GameState.player_notes
	_notes_edit.text_changed.connect(_on_notes_changed)
	notes_inner.add_child(_notes_edit)

	notes_inner.add_child(ThemeUI.make_separator(ThemeUI.CARDBOARD_TAUPE, 1))

	var fhdr: Label = Label.new()
	fhdr.text = "FIGURAS HISTÓRICAS Y EXPEDIENTES CRUZADOS"
	ThemeUI.style_label(fhdr, 6, ThemeUI.WAX_CRIMSON)
	notes_inner.add_child(fhdr)

	_figures_box = VBoxContainer.new()
	_figures_box.add_theme_constant_override("separation", 3)
	notes_inner.add_child(_figures_box)

	# Dynamic Tab 5 (ARCHIVO)
	var arch_inner: VBoxContainer = _tab_contents[5].get_child(0) as VBoxContainer
	var ahdr: Label = Label.new()
	ahdr.text = "REGISTRO SELLADO · RESERVAS Y DESCLASIFICACIÓN"
	ahdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(ahdr, 6, ThemeUI.WAX_CRIMSON)
	arch_inner.add_child(ahdr)

	_archive_box = VBoxContainer.new()
	_archive_box.add_theme_constant_override("separation", 4)
	arch_inner.add_child(_archive_box)

	_select_tab(0, true)


func set_open(open_state: bool, play_sfx: bool = true) -> void:
	if is_open != open_state and play_sfx:
		AudioFoley.play_flip()

	_save_current_mode_pos()
	is_open = open_state
	if not is_open:
		is_expanded = false
	_apply_visual_state()
	if is_open:
		move_to_front()
		brought_to_front.emit(self)
		refresh_dynamic_tabs()
	notebook_toggled.emit(is_open)


func set_expanded(exp_state: bool, play_sfx: bool = true) -> void:
	if is_expanded != exp_state and play_sfx:
		AudioFoley.play_paper()
	_save_current_mode_pos()
	if exp_state:
		is_open = true
	is_expanded = exp_state
	_apply_visual_state()
	if is_open:
		move_to_front()
		brought_to_front.emit(self)
		refresh_dynamic_tabs()


func open_to_tab(tab_idx: int) -> void:
	set_expanded(true, not is_expanded)
	_select_tab(clampi(tab_idx, 0, _tab_buttons.size() - 1), false)


func _save_current_mode_pos() -> void:
	if not is_open:
		_closed_pos = position
	elif not is_expanded:
		_desk_open_pos = position
	else:
		_expanded_pos = position


func _apply_visual_state() -> void:
	_closed_root.visible = not is_open
	_desk_open_root.visible = is_open and not is_expanded
	_open_panel.visible = is_open and is_expanded

	var target_size: Vector2 = CLOSED_SIZE
	var target_pos: Vector2 = _closed_pos
	var shadow_sz: Vector2 = Vector2(40.0, 48.0)

	if is_open and not is_expanded:
		target_size = DESK_OPEN_SIZE
		target_pos = _desk_open_pos
		shadow_sz = DESK_OPEN_SIZE
	elif is_open and is_expanded:
		target_size = EXPANDED_SIZE
		target_pos = _expanded_pos
		shadow_sz = EXPANDED_SIZE

	custom_minimum_size = target_size
	size = target_size
	_shadow_rect.size = shadow_sz
	position = target_pos
	_clamp_to_desk()


func sync_notes_from_state() -> void:
	if _notes_edit != null and _notes_edit.text != GameState.player_notes:
		_notes_edit.text = GameState.player_notes


func refresh_dynamic_tabs() -> void:
	sync_notes_from_state()
	_refresh_quick_spread()
	_refresh_figures_list()
	_refresh_archive_list()


func _refresh_quick_spread() -> void:
	if _quick_right_lbl == null:
		return
	var res_count: int = 0
	for vc in GameState.validated_cases:
		if str(vc.get("action", "")) == GameState.ACTION_RESERVE:
			res_count += 1
	_quick_right_lbl.text = "Sellados: %d\nEn Reserva: %d\nFiguras: %d\nTocá VER TODO para pactos y archivo." % [
		GameState.validated_cases.size(),
		res_count,
		GameState.seen_figures.size(),
	]


func _populate_static_tabs() -> void:
	var manual: Dictionary = CaseDeck.get_manual()

	# Tab 0: REGLAS + VERIFICACIÓN
	var rules_box: VBoxContainer = _tab_contents[0].get_child(0) as VBoxContainer
	var rules_raw: Variant = manual.get("rules", [])
	if typeof(rules_raw) == TYPE_ARRAY:
		for item in (rules_raw as Array):
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var rd: Dictionary = item as Dictionary
			var tag_str: String = str(rd.get("tag", ""))
			var tcol: Color = ThemeUI.ABYSSAL_INK
			if tag_str == "EXHIBIR":
				tcol = ThemeUI.PINE_SHADOW
			elif tag_str == "DESTRUIR":
				tcol = ThemeUI.WAX_CRIMSON
			elif tag_str == "RESERVA SECRETA":
				tcol = ThemeUI.RESERVE_NAVY
			_add_parchment_card(rules_box, str(rd.get("title", "")), str(rd.get("text", "")), tcol)

	rules_box.add_child(ThemeUI.make_separator(ThemeUI.CARDBOARD_TAUPE, 1))
	var vhdr: Label = Label.new()
	vhdr.text = "PROTOCOLOS DE COTEJO MANUAL"
	ThemeUI.style_label(vhdr, 6, ThemeUI.WAX_CRIMSON)
	rules_box.add_child(vhdr)

	var verif_raw: Variant = manual.get("verification", [])
	if typeof(verif_raw) == TYPE_ARRAY:
		for item in (verif_raw as Array):
			if typeof(item) == TYPE_DICTIONARY:
				var vd: Dictionary = item as Dictionary
				_add_parchment_card(rules_box, str(vd.get("title", "")), str(vd.get("text", "")), ThemeUI.MAHOGANY_SHADOW)

	# Tab 1: PACTOS (manual.treaties_and_codes)
	var pactos_box: VBoxContainer = _tab_contents[1].get_child(0) as VBoxContainer
	var treaties_raw: Variant = manual.get("treaties_and_codes", [])
	if typeof(treaties_raw) == TYPE_ARRAY:
		for item in (treaties_raw as Array):
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var td: Dictionary = item as Dictionary
			var head: String = "[%s] %s" % [str(td.get("year", "")), str(td.get("name", ""))]
			var body: String = "Prefijo: %s\nFirmantes: %s\n%s" % [
				str(td.get("code_prefix", "")),
				str(td.get("signatories", "")),
				str(td.get("summary", ""))
			]
			_add_parchment_card(pactos_box, head, body, ThemeUI.RESERVE_NAVY)

	# Tab 2: CRONO (manual.timeline)
	var crono_box: VBoxContainer = _tab_contents[2].get_child(0) as VBoxContainer
	var timeline_raw: Variant = manual.get("timeline", [])
	if typeof(timeline_raw) == TYPE_ARRAY:
		for item in (timeline_raw as Array):
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var tl: Dictionary = item as Dictionary
			var head: String = "[%s] %s" % [str(tl.get("year", "")), str(tl.get("title", ""))]
			_add_parchment_card(crono_box, head, str(tl.get("text", "")), ThemeUI.PLUM_UMBER)

	# Tab 3: SELLOS (manual.official_seals)
	var seals_box: VBoxContainer = _tab_contents[3].get_child(0) as VBoxContainer
	var seals_raw: Variant = manual.get("official_seals", [])
	if typeof(seals_raw) == TYPE_ARRAY:
		for item in (seals_raw as Array):
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var sd: Dictionary = item as Dictionary
			var sym: String = str(sd.get("symbol", "○○○○○"))
			var card: PanelContainer = PanelContainer.new()
			ThemeUI.style_panel(card, ThemeUI.AGED_PARCHMENT_MID, ThemeUI.PLUM_UMBER, 1, 4, 3)
			seals_box.add_child(card)

			var hb: HBoxContainer = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 5)
			card.add_child(hb)

			var icon: TextureRect = TextureRect.new()
			icon.custom_minimum_size = Vector2(26.0, 18.0)
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.texture = ArtGen.load_seal_texture(sym)
			hb.add_child(icon)

			var vb: VBoxContainer = VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_theme_constant_override("separation", 1)
			hb.add_child(vb)

			var l1: Label = Label.new()
			l1.text = "%s (%s)" % [str(sd.get("name", "")), sym]
			l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_label(l1, 6, ThemeUI.ABYSSAL_INK)
			vb.add_child(l1)

			var l2: Label = Label.new()
			l2.text = "%s · Vigencia: %s" % [str(sd.get("era", "")), str(sd.get("valid_years", ""))]
			l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ThemeUI.style_label(l2, 6, ThemeUI.MAHOGANY_SHADOW)
			vb.add_child(l2)


func _add_parchment_card(parent: VBoxContainer, title_txt: String, body_txt: String, title_col: Color) -> void:
	var card: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(card, ThemeUI.AGED_PARCHMENT_MID, ThemeUI.CARDBOARD_TAUPE, 1, 4, 3)
	parent.add_child(card)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	card.add_child(vb)

	var tl: Label = Label.new()
	tl.text = title_txt
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(tl, 6, title_col)
	vb.add_child(tl)

	var bl: Label = Label.new()
	bl.text = body_txt
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(bl, 6, ThemeUI.ABYSSAL_INK)
	vb.add_child(bl)


func _refresh_figures_list() -> void:
	if _figures_box == null:
		return
	for c in _figures_box.get_children():
		c.queue_free()

	var all_figs: Array = CaseDeck.get_figures()
	var shown: int = 0
	for item in all_figs:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var fig: Dictionary = item as Dictionary
		var fid: String = str(fig.get("id", ""))
		if not GameState.seen_figures.is_empty() and not bool(GameState.seen_figures.get(fid, false)):
			continue
		shown += 1
		var fname: String = str(fig.get("name", fid))
		var role: String = str(fig.get("role", ""))
		var era: String = str(fig.get("era", ""))
		var bio: String = str(fig.get("bio", ""))
		var status_def: String = str(fig.get("status_default", ""))

		var refs: Array[Dictionary] = CaseDeck.get_cross_references(fid)
		var ref_lines: Array[String] = []
		for r in refs:
			ref_lines.append("%s (%s)" % [str(r.get("code", "")), str(r.get("status_label", ""))])

		var body_str: String = "%s · %s\nEstado: %s\n%s" % [role, era, status_def, bio]
		if not ref_lines.is_empty():
			body_str += "\nExpedientes: " + ", ".join(ref_lines)
		_add_parchment_card(_figures_box, fname, body_str, ThemeUI.RESERVE_NAVY)

	if shown == 0:
		var empty_l: Label = Label.new()
		empty_l.text = "Las fichas históricas se registran a medida que sellás expedientes."
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(empty_l, 6, ThemeUI.MAHOGANY_SHADOW)
		_figures_box.add_child(empty_l)


func _refresh_archive_list() -> void:
	if _archive_box == null:
		return
	for c in _archive_box.get_children():
		c.queue_free()

	if GameState.validated_cases.is_empty():
		var empty_l: Label = Label.new()
		empty_l.text = "Aún no sellaste expedientes. Las piezas en RESERVA o abiertas aparecerán aquí para revisión o desclasificación retroactiva."
		empty_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(empty_l, 6, ThemeUI.MAHOGANY_SHADOW)
		_archive_box.add_child(empty_l)
		return

	for i in range(GameState.validated_cases.size() - 1, -1, -1):
		var entry: Dictionary = GameState.validated_cases[i]
		var cid: String = str(entry.get("case_id", ""))
		var code: String = str(entry.get("code", cid))
		var title: String = str(entry.get("title", "Expediente"))
		var wk: int = int(entry.get("week", 1))
		var action: String = str(entry.get("action", GameState.ACTION_RESERVE))
		var status_lbl: String = str(entry.get("status_label", action.to_upper()))
		var can_retro: bool = bool(entry.get("can_retro_declassify", true))
		var retro_changed: bool = bool(entry.get("retro_changed", false))

		var card: PanelContainer = PanelContainer.new()
		ThemeUI.style_panel(card, ThemeUI.AGED_PARCHMENT_MID, ThemeUI.get_action_solid_color(action), 1, 4, 3)
		_archive_box.add_child(card)

		var vb: VBoxContainer = VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)

		var l1: Label = Label.new()
		l1.text = "[S%d] %s · %s" % [wk, code, title]
		l1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(l1, 6, ThemeUI.ABYSSAL_INK)
		vb.add_child(l1)

		var l2: Label = Label.new()
		l2.text = "Estado: %s%s" % [status_lbl, (" ⚡" if retro_changed else "")]
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_label(l2, 6, ThemeUI.get_action_solid_color(action))
		vb.add_child(l2)

		if action == GameState.ACTION_RESERVE:
			var hb: HBoxContainer = HBoxContainer.new()
			hb.add_theme_constant_override("separation", 4)
			vb.add_child(hb)

			var b_ex: Button = Button.new()
			b_ex.text = "EXHIBIR"
			ThemeUI.style_button(b_ex, ThemeUI.PINE_SHADOW, ThemeUI.EXHIBIT_GREEN, ThemeUI.VERDANT_HIGHLIGHT, ThemeUI.SPECULAR_WHITE, 6, 4, 1)
			b_ex.pressed.connect(_on_reclassify_pressed.bind(cid, GameState.ACTION_EXHIBIT))
			hb.add_child(b_ex)

			var b_des: Button = Button.new()
			b_des.text = "DESTRUIR"
			ThemeUI.style_button(b_des, ThemeUI.WAX_CRIMSON, ThemeUI.DESTROY_VERMILION, ThemeUI.CORAL_FLUSH, ThemeUI.SPECULAR_WHITE, 6, 4, 1)
			b_des.pressed.connect(_on_reclassify_pressed.bind(cid, GameState.ACTION_DESTROY))
			hb.add_child(b_des)
		elif can_retro and not retro_changed:
			var target_act: String = GameState.ACTION_EXHIBIT if action == GameState.ACTION_DESTROY else GameState.ACTION_DESTROY
			var btn_txt: String = "⚡ DESCLASIFICAR (EXHIBIR)" if target_act == GameState.ACTION_EXHIBIT else "⚡ RECTIFICAR (RETIRAR)"
			var b_ret: Button = Button.new()
			b_ret.text = btn_txt
			ThemeUI.style_button(b_ret, ThemeUI.LAMP_EMBER, ThemeUI.TUNGSTEN_AMBER, ThemeUI.PLUM_UMBER, ThemeUI.ABYSSAL_INK, 6, 4, 1)
			b_ret.pressed.connect(_on_reclassify_pressed.bind(cid, target_act))
			vb.add_child(b_ret)


func _on_reclassify_pressed(case_id: String, new_action: String) -> void:
	var res: Dictionary = GameState.reclassify_case(case_id, new_action)
	if bool(res.get("ok", false)):
		AudioFoley.play_stamp(new_action)
		refresh_dynamic_tabs()
		reclassified.emit(res)
	else:
		AudioFoley.play_slip(false)


func _select_tab(idx: int, silent: bool = false) -> void:
	_active_tab = clampi(idx, 0, _tab_buttons.size() - 1)
	if not silent:
		AudioFoley.play_click()
	for i in range(_tab_buttons.size()):
		var is_sel: bool = (i == _active_tab)
		_tab_contents[i].visible = is_sel
		if is_sel:
			ThemeUI.style_button(_tab_buttons[i], ThemeUI.ARCHIVAL_PAPER, ThemeUI.ARCHIVAL_PAPER, ThemeUI.PLUM_UMBER, ThemeUI.ABYSSAL_INK, 5, 2, 1)
		else:
			ThemeUI.style_button(_tab_buttons[i], ThemeUI.PLUM_UMBER, ThemeUI.WALNUT_MID, ThemeUI.MAHOGANY_SHADOW, ThemeUI.ARCHIVAL_PAPER, 5, 2, 1)


func _on_notes_changed() -> void:
	GameState.set_player_notes(_notes_edit.text)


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
				_moved_distance = 0.0
				move_to_front()
				brought_to_front.emit(self)
			else:
				if _dragging:
					_dragging = false
					position = Vector2(roundf(position.x), roundf(position.y))
					if not is_open and _moved_distance < 4.0:
						set_open(true, true)
					elif is_open and not is_expanded and _moved_distance < 4.0 and mb.double_click:
						set_expanded(true, true)
					else:
						_save_current_mode_pos()
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var next_pos: Vector2 = position + (mm.position - _drag_offset)
		_moved_distance = maxf(_moved_distance, next_pos.distance_to(_drag_start_pos))
		position = next_pos
		_clamp_to_desk()
