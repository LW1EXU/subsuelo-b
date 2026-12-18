extends Control
## First-person POV Archivist Desk for Subsuelo B (480x270, Endesga 32, v0.2.0-alpha, MIT).
## ZERO Lupa / ZERO flat verdict buttons: all verification is manual reading & comparison,
## using independent draggable physical objects (Document, Leather Notebook, Bribe Envelope,
## and 3 physical rubber stamps dragged from the tray onto the paper).

const ThemeUI = preload("res://scripts/ui/UITheme.gd")
const ArtGen = preload("res://scripts/ui/PixelArtGen.gd")
const DocCardClass = preload("res://scripts/ui/DocumentCard.gd")
const NotebookClass = preload("res://scripts/ui/DeskNotebook.gd")
const StampClass = preload("res://scripts/ui/PhysicalStamp.gd")
const BribeClass = preload("res://scripts/ui/BribeEnvelope.gd")

signal week_completed()

const LAMP_FLICKER_SEQ: Array[int] = [0, 0, 1, 2, 0, 0, 0, 3, 2, 0]

var _queue: Array[Dictionary] = []
var _case_index: int = 0
var _current_case: Dictionary = {}
var _current_stamped: bool = false

# Background & animated lamp
var _desk_bg: TextureRect
var _using_pov_bg: bool = false
var _lamp_tex: TextureRect
var _lamp_atlas: AtlasTexture
var _lamp_frame_w: int = 96
var _lamp_frame_h: int = 80
var _lamp_timer: float = 0.0
var _lamp_seq_idx: int = 0

# Layers
var _objects_layer: Control
var _stamps_layer: Control
var _ui_layer: Control

# Physical desk objects
var _intake_folder_btn: Button
var _intake_code_lbl: Label
var _doc_card: DocCardClass
var _notebook: NotebookClass
var _bribe_env: BribeClass
var _stamps: Dictionary = {} # action -> PhysicalStamp
var _stamp_tray_bg: PanelContainer

# Top HUD (480x16)
var _week_lbl: Label
var _piece_lbl: Label
var _credits_lbl: Label
var _visitor_btn: Button
var _save_btn: Button
var _mute_btn: Button

# Bottom Live Ticker (480x14)
var _ticker_panel: PanelContainer
var _ticker_lbl: Label

# Reception Hatch at (51, 15) + Foldable Speech Bubble
var _hatch_frame: PanelContainer
var _visitor_portrait: TextureRect
var _visitor_panel: PanelContainer
var _visitor_name_lbl: Label
var _visitor_dlg_lbl: Label

# Audit Slip Popup & Toast
var _slip_panel: PanelContainer
var _slip_hdr_lbl: Label
var _slip_body_lbl: Label
var _slip_stats_lbl: Label
var _next_case_btn: Button

var _toast_panel: PanelContainer
var _toast_lbl: Label
var _toast_tween: Tween


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_desk()
	_connect_signals()
	_refresh_credits(GameState.credits)
	if not GameState.ticker_history.is_empty():
		_on_ticker_updated(GameState.ticker_history[GameState.ticker_history.size() - 1])


func _process(delta: float) -> void:
	if not visible or _lamp_atlas == null:
		return
	_lamp_timer += delta
	if _lamp_timer >= 0.20:
		_lamp_timer -= 0.20
		_lamp_seq_idx = (_lamp_seq_idx + 1) % LAMP_FLICKER_SEQ.size()
		var fidx: int = LAMP_FLICKER_SEQ[_lamp_seq_idx]
		_lamp_atlas.region = Rect2(float(fidx * _lamp_frame_w), 0.0, float(_lamp_frame_w), float(_lamp_frame_h))


func start_week_shift(cases_queue: Array[Dictionary]) -> void:
	_queue = cases_queue.duplicate(true)
	_case_index = 0
	_week_lbl.text = "SEM %d/%d" % [GameState.week, GameState.max_weeks]
	_refresh_credits(GameState.credits)
	_notebook.sync_notes_from_state()
	_notebook.refresh_dynamic_tabs()

	if _queue.is_empty():
		week_completed.emit()
		return

	_load_case_at_index(0)


func get_doc_card() -> DocCardClass:
	return _doc_card


func get_notebook() -> NotebookClass:
	return _notebook


func get_stamp(action: String) -> StampClass:
	var norm: String = GameState.normalize_action(action)
	if _stamps.has(norm):
		return _stamps[norm] as StampClass
	return null


func is_using_pov_bg() -> bool:
	return _using_pov_bg


func get_hatch_position() -> Vector2:
	return _hatch_frame.position if _hatch_frame != null else Vector2.ZERO


func advance_to_next_case() -> void:
	_on_next_case_pressed()


func apply_physical_stamp(action: String, global_contact_pos: Vector2) -> bool:
	var norm: String = GameState.normalize_action(action)
	var stamp_node: StampClass = get_stamp(norm)

	if _current_stamped or _current_case.is_empty():
		if stamp_node != null:
			stamp_node.return_to_tray()
		return false

	_doc_card.set_stamp_hover("")
	var doc_rect: Rect2 = _doc_card.get_global_rect()
	if not doc_rect.has_point(global_contact_pos):
		# Released outside paper -> cancel cleanly without verdict!
		AudioFoley.play_click()
		if stamp_node != null:
			stamp_node.return_to_tray()
		return false

	# Hit the document -> lock verdict, press rubber stamp, print ink mark!
	_current_stamped = true
	_set_stamps_enabled(false)
	_bribe_env.visible = false
	_visitor_panel.visible = false

	if stamp_node != null:
		stamp_node.play_press_and_return()

	AudioFoley.play_stamp(norm)
	_doc_card.apply_ink_mark(norm, global_contact_pos)

	var result: Dictionary = GameState.apply_verdict(_current_case, norm)
	var is_good: bool = bool(result.get("is_good", true))
	AudioFoley.play_slip(is_good)

	_show_audit_slip(result, norm)
	_notebook.refresh_dynamic_tabs()
	return true


func _connect_signals() -> void:
	if not GameState.money_changed.is_connected(_refresh_credits):
		GameState.money_changed.connect(_refresh_credits)
	if not GameState.ticker_updated.is_connected(_on_ticker_updated):
		GameState.ticker_updated.connect(_on_ticker_updated)
	if not GameState.archive_updated.is_connected(_on_archive_or_notes_updated):
		GameState.archive_updated.connect(_on_archive_or_notes_updated)
	if not GameState.notebook_updated.is_connected(_on_archive_or_notes_updated):
		GameState.notebook_updated.connect(_on_archive_or_notes_updated)


func _build_desk() -> void:
	# 1. POV Desk Background (480x270, pure Endesga 32, priority: desk_pov_bg.png -> desk_bg.png)
	_desk_bg = TextureRect.new()
	_desk_bg.position = Vector2.ZERO
	_desk_bg.size = Vector2(480.0, 270.0)
	_desk_bg.stretch_mode = TextureRect.STRETCH_KEEP
	_desk_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_desk_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var pov_tex: Texture2D = ArtGen.load_sprite_from_paths(["res://assets/sprites/desk/desk_pov_bg.png"])
	if pov_tex != null:
		_using_pov_bg = true
		_desk_bg.texture = pov_tex
	else:
		_using_pov_bg = false
		var legacy_tex: Texture2D = ArtGen.load_sprite_from_paths(["res://assets/sprites/desk/desk_bg.png"])
		_desk_bg.texture = legacy_tex if legacy_tex != null else ArtGen.create_desk_pov_fallback()
	add_child(_desk_bg)

	# 1b. Diegetic Reception Hatch Portrait aligned directly to (51, 15) in desk_pov_bg.png
	_hatch_frame = PanelContainer.new()
	_hatch_frame.position = Vector2(51.0, 15.0)
	_hatch_frame.size = Vector2(66.0, 56.0)
	_hatch_frame.mouse_filter = Control.MOUSE_FILTER_STOP
	_hatch_frame.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ThemeUI.style_panel(_hatch_frame, ThemeUI.ABYSSAL_INK, ThemeUI.GUNMETAL_MID, 1, 1, 0)
	_hatch_frame.gui_input.connect(_on_hatch_clicked)
	add_child(_hatch_frame)

	_visitor_portrait = TextureRect.new()
	_visitor_portrait.custom_minimum_size = Vector2(64.0, 54.0)
	_visitor_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_visitor_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_visitor_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hatch_frame.add_child(_visitor_portrait)

	# 2. Animated Desk Lamp (4 frames horizontal at 5 FPS)
	_lamp_tex = TextureRect.new()
	_lamp_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_lamp_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lamp_sheet: Texture2D = ArtGen.load_sprite_from_paths([
		"res://assets/sprites/desk/lamp.png",
		"res://assets/sprites/desk/lamp_sheet.png",
	])
	if lamp_sheet != null:
		_lamp_frame_w = maxi(1, lamp_sheet.get_width() / 4)
		_lamp_frame_h = lamp_sheet.get_height()
		_lamp_atlas = AtlasTexture.new()
		_lamp_atlas.atlas = lamp_sheet
		_lamp_atlas.region = Rect2(0.0, 0.0, float(_lamp_frame_w), float(_lamp_frame_h))
		_lamp_tex.texture = _lamp_atlas
		_lamp_tex.size = Vector2(float(_lamp_frame_w), float(_lamp_frame_h))
		if _using_pov_bg:
			# Top-center open area above desk blotter in desk_pov_bg.png
			_lamp_tex.position = Vector2(192.0, 14.0) if _lamp_frame_w >= 80 else Vector2(216.0, 16.0)
		else:
			_lamp_tex.position = Vector2(69.0, 0.0) if _lamp_frame_w >= 80 else Vector2(216.0, 16.0)
	add_child(_lamp_tex)

	# 2b. Physical Stamp Tray Backing on right desk edge (for desk_pov_bg.png where tray is separate)
	if _using_pov_bg:
		_build_stamp_tray_backing()

	# 3. Physical Desk Objects Layer (480x270 integer coordinate space)
	_objects_layer = Control.new()
	_objects_layer.position = Vector2.ZERO
	_objects_layer.size = Vector2(480.0, 270.0)
	_objects_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_objects_layer)

	# Intake Closed Folder resting at (4, 87) per HANDOFF_ART_TO_GODOT.md
	_build_intake_folder()

	# Physical Movable Leather Notebook (resting closed at (107, 143))
	_notebook = NotebookClass.new()
	_notebook.reclassified.connect(_on_notebook_reclassified)
	_objects_layer.add_child(_notebook)

	# Physical Movable Document (resting compact at (229, 85))
	_doc_card = DocCardClass.new()
	_doc_card.position = Vector2(229.0, 85.0)
	_objects_layer.add_child(_doc_card)

	# Physical Movable Bribe Envelope (resting at (8, 185) when case has a bribe)
	_bribe_env = BribeClass.new()
	_bribe_env.position = Vector2(8.0, 185.0)
	_bribe_env.visible = false
	_objects_layer.add_child(_bribe_env)

	# 4. Physical Rubber Stamps Layer (above desk objects so grabbed stamps always hover on top!)
	_stamps_layer = Control.new()
	_stamps_layer.position = Vector2.ZERO
	_stamps_layer.size = Vector2(480.0, 270.0)
	_stamps_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stamps_layer)

	var stamp_x: float = 424.0 if _using_pov_bg else 407.0
	var stamp_specs: Array = [
		[GameState.ACTION_EXHIBIT, Vector2(stamp_x, 90.0)],
		[GameState.ACTION_RESERVE, Vector2(stamp_x, 141.0)],
		[GameState.ACTION_DESTROY, Vector2(stamp_x, 192.0)],
	]
	for spec in stamp_specs:
		var act: String = str(spec[0])
		var pos: Vector2 = spec[1] as Vector2
		var st: StampClass = StampClass.new()
		st.setup(act, pos)
		st.stamp_dragged.connect(_on_stamp_dragged)
		st.stamp_released.connect(_on_stamp_released)
		_stamps_layer.add_child(st)
		_stamps[act] = st

	# 5. Chrome & Overlay Layer (Top HUD, Visitor Reception Window, Audit Slip, Toast, Bottom Ticker)
	_ui_layer = Control.new()
	_ui_layer.position = Vector2.ZERO
	_ui_layer.size = Vector2(480.0, 270.0)
	_ui_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ui_layer)

	_build_top_hud()
	_build_bottom_ticker()
	_build_visitor_window()
	_build_audit_slip()
	_build_toast()


func _build_intake_folder() -> void:
	var folder_tex: Texture2D = ArtGen.load_sprite_from_paths([
		"res://assets/sprites/props/document_closed.png",
		"res://assets/sprites/props/doc_folder_small.png",
	])

	_intake_folder_btn = Button.new()
	_intake_folder_btn.position = Vector2(4.0, 87.0)
	_intake_folder_btn.size = Vector2(64.0, 64.0)
	_intake_folder_btn.flat = true
	_intake_folder_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_intake_folder_btn.pressed.connect(_on_intake_folder_clicked)
	_objects_layer.add_child(_intake_folder_btn)

	if folder_tex != null:
		var tr: TextureRect = TextureRect.new()
		tr.position = Vector2.ZERO
		tr.size = Vector2(64.0, 64.0)
		tr.texture = folder_tex
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_intake_folder_btn.add_child(tr)

	_intake_code_lbl = Label.new()
	_intake_code_lbl.position = Vector2(8.0, 27.0)
	_intake_code_lbl.size = Vector2(30.0, 12.0)
	_intake_code_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_intake_code_lbl, 6, ThemeUI.PLUM_UMBER)
	_intake_folder_btn.add_child(_intake_code_lbl)


func _build_top_hud() -> void:
	var hud: PanelContainer = PanelContainer.new()
	hud.position = Vector2(0.0, 0.0)
	hud.size = Vector2(480.0, 16.0)
	ThemeUI.style_panel(hud, ThemeUI.ABYSSAL_INK, ThemeUI.CABINET_INDIGO, 1, 4, 1)
	_ui_layer.add_child(hud)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hud.add_child(hb)

	_week_lbl = Label.new()
	_week_lbl.text = "SEM 1/2"
	ThemeUI.style_label(_week_lbl, 7, ThemeUI.TUNGSTEN_AMBER)
	hb.add_child(_week_lbl)

	hb.add_child(_make_vsep())

	_piece_lbl = Label.new()
	_piece_lbl.text = "PIEZA 1/5"
	ThemeUI.style_label(_piece_lbl, 7, ThemeUI.ARCHIVAL_PAPER)
	hb.add_child(_piece_lbl)

	hb.add_child(_make_vsep())

	_credits_lbl = Label.new()
	_credits_lbl.text = "$30"
	ThemeUI.style_label(_credits_lbl, 7, ThemeUI.VERDANT_HIGHLIGHT)
	hb.add_child(_credits_lbl)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(spacer)

	_visitor_btn = Button.new()
	_visitor_btn.text = "VISITA"
	ThemeUI.style_button(_visitor_btn, ThemeUI.MIDNIGHT_SLATE, ThemeUI.CABINET_INDIGO, ThemeUI.GUNMETAL_MID, ThemeUI.COLD_SILVER, 6, 4, 0)
	_visitor_btn.pressed.connect(_on_toggle_visitor_panel)
	hb.add_child(_visitor_btn)

	var nb_btn: Button = Button.new()
	nb_btn.text = "MANUAL"
	ThemeUI.style_button(nb_btn, ThemeUI.MAHOGANY_SHADOW, ThemeUI.WALNUT_MID, ThemeUI.OCHRE_SAND, ThemeUI.ARCHIVAL_PAPER, 6, 4, 0)
	nb_btn.pressed.connect(func() -> void:
		if not _notebook.is_open:
			_notebook.set_open(true, true)
		elif not _notebook.is_expanded:
			_notebook.set_expanded(true, true)
		else:
			_notebook.set_open(false, true)
	)
	hb.add_child(nb_btn)

	var arch_btn: Button = Button.new()
	arch_btn.text = "ARCHIVO"
	ThemeUI.style_button(arch_btn, ThemeUI.RESERVE_NAVY, ThemeUI.CLEAR_ZONE_BLUE, ThemeUI.GLASS_CYAN, ThemeUI.SPECULAR_WHITE, 6, 4, 0)
	arch_btn.pressed.connect(func() -> void: _notebook.open_to_tab(5))
	hb.add_child(arch_btn)

	_save_btn = Button.new()
	_save_btn.text = "💾"
	ThemeUI.style_button(_save_btn, ThemeUI.MIDNIGHT_SLATE, ThemeUI.CABINET_INDIGO, ThemeUI.GUNMETAL_MID, ThemeUI.ARCHIVAL_PAPER, 6, 3, 0)
	_save_btn.pressed.connect(_on_save_pressed)
	hb.add_child(_save_btn)

	_mute_btn = Button.new()
	_mute_btn.text = "🔊"
	ThemeUI.style_button(_mute_btn, ThemeUI.MIDNIGHT_SLATE, ThemeUI.CABINET_INDIGO, ThemeUI.GUNMETAL_MID, ThemeUI.ARCHIVAL_PAPER, 6, 3, 0)
	_mute_btn.pressed.connect(_on_mute_pressed)
	hb.add_child(_mute_btn)


func _build_bottom_ticker() -> void:
	_ticker_panel = PanelContainer.new()
	_ticker_panel.position = Vector2(0.0, 256.0)
	_ticker_panel.size = Vector2(480.0, 14.0)
	ThemeUI.style_panel(_ticker_panel, ThemeUI.ABYSSAL_INK, ThemeUI.CABINET_INDIGO, 1, 4, 1)
	_ui_layer.add_child(_ticker_panel)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	_ticker_panel.add_child(hb)

	var tag: Label = Label.new()
	tag.text = "📡 EN VIVO"
	ThemeUI.style_label(tag, 6, ThemeUI.TUNGSTEN_AMBER)
	hb.add_child(tag)

	_ticker_lbl = Label.new()
	_ticker_lbl.text = "SUBSUELO B · Arrastrá un sello físico sobre el expediente para dictaminar."
	_ticker_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ticker_lbl.clip_text = true
	ThemeUI.style_label(_ticker_lbl, 6, ThemeUI.ARCHIVAL_PAPER)
	hb.add_child(_ticker_lbl)


func _build_stamp_tray_backing() -> void:
	_stamp_tray_bg = PanelContainer.new()
	_stamp_tray_bg.position = Vector2(406.0, 84.0)
	_stamp_tray_bg.size = Vector2(68.0, 158.0)
	_stamp_tray_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_panel(_stamp_tray_bg, ThemeUI.MIDNIGHT_SLATE, ThemeUI.GUNMETAL_MID, 1, 3, 3, 2)
	add_child(_stamp_tray_bg)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp_tray_bg.add_child(vb)

	var slots: Array = [
		["EXHIBIR", ThemeUI.PINE_SHADOW, ThemeUI.VERDANT_HIGHLIGHT],
		["RESERVA", ThemeUI.RESERVE_NAVY, ThemeUI.CLEAR_ZONE_BLUE],
		["DESTRUIR", ThemeUI.WAX_CRIMSON, ThemeUI.DESTROY_VERMILION],
	]
	for sl in slots:
		var slot_p: PanelContainer = PanelContainer.new()
		slot_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ThemeUI.style_panel(slot_p, ThemeUI.ABYSSAL_INK, ThemeUI.CABINET_INDIGO, 1, 2, 2)
		vb.add_child(slot_p)

		var svb: VBoxContainer = VBoxContainer.new()
		svb.alignment = BoxContainer.ALIGNMENT_END
		svb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_p.add_child(svb)

		var plate: PanelContainer = PanelContainer.new()
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ThemeUI.style_panel(plate, ThemeUI.ARCHIVAL_PAPER, sl[2] as Color, 1, 2, 0)
		svb.add_child(plate)

		var lbl: Label = Label.new()
		lbl.text = str(sl[0])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ThemeUI.style_label(lbl, 5, sl[1] as Color)
		plate.add_child(lbl)


func _build_visitor_window() -> void:
	# Foldable speech bubble placed beside the (51, 15) hatch so the visitor portrait stays visible in the hatch!
	_visitor_panel = PanelContainer.new()
	_visitor_panel.position = Vector2(121.0, 18.0)
	_visitor_panel.size = Vector2(198.0, 54.0)
	ThemeUI.style_panel(_visitor_panel, ThemeUI.MIDNIGHT_SLATE, ThemeUI.STEEL_LIGHT, 1, 4, 3, 2)
	_ui_layer.add_child(_visitor_panel)

	var rvb: VBoxContainer = VBoxContainer.new()
	rvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rvb.add_theme_constant_override("separation", 2)
	_visitor_panel.add_child(rvb)

	var top_r: HBoxContainer = HBoxContainer.new()
	rvb.add_child(top_r)

	_visitor_name_lbl = Label.new()
	_visitor_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_visitor_name_lbl.clip_text = true
	ThemeUI.style_label(_visitor_name_lbl, 6, ThemeUI.TUNGSTEN_AMBER)
	top_r.add_child(_visitor_name_lbl)

	var hide_btn: Button = Button.new()
	hide_btn.text = "−"
	ThemeUI.style_button(hide_btn, ThemeUI.CABINET_INDIGO, ThemeUI.GUNMETAL_MID, ThemeUI.STEEL_LIGHT, ThemeUI.SPECULAR_WHITE, 6, 3, 0)
	hide_btn.pressed.connect(func() -> void:
		AudioFoley.play_click()
		_visitor_panel.visible = false
	)
	top_r.add_child(hide_btn)

	var dlg_scroll: ScrollContainer = ScrollContainer.new()
	dlg_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dlg_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rvb.add_child(dlg_scroll)

	_visitor_dlg_lbl = Label.new()
	_visitor_dlg_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_visitor_dlg_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_visitor_dlg_lbl, 6, ThemeUI.ARCHIVAL_PAPER)
	dlg_scroll.add_child(_visitor_dlg_lbl)


func _on_hatch_clicked(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			_on_toggle_visitor_panel()


func _build_audit_slip() -> void:
	_slip_panel = PanelContainer.new()
	_slip_panel.visible = false
	_slip_panel.position = Vector2(74.0, 152.0)
	_slip_panel.size = Vector2(332.0, 98.0)
	ThemeUI.style_panel(_slip_panel, ThemeUI.MIDNIGHT_SLATE, ThemeUI.TUNGSTEN_AMBER, 2, 6, 5, 3)
	_ui_layer.add_child(_slip_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	_slip_panel.add_child(vb)

	_slip_hdr_lbl = Label.new()
	ThemeUI.style_label(_slip_hdr_lbl, 7, ThemeUI.TUNGSTEN_AMBER)
	vb.add_child(_slip_hdr_lbl)

	_slip_body_lbl = Label.new()
	_slip_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slip_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_slip_body_lbl, 6, ThemeUI.ARCHIVAL_PAPER)
	vb.add_child(_slip_body_lbl)

	var fhb: HBoxContainer = HBoxContainer.new()
	fhb.add_theme_constant_override("separation", 6)
	vb.add_child(fhb)

	_slip_stats_lbl = Label.new()
	_slip_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slip_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_slip_stats_lbl, 6, ThemeUI.COLD_SILVER)
	fhb.add_child(_slip_stats_lbl)

	_next_case_btn = Button.new()
	_next_case_btn.text = "SIGUIENTE ▶"
	ThemeUI.style_button(_next_case_btn, ThemeUI.PINE_SHADOW, ThemeUI.EXHIBIT_GREEN, ThemeUI.VERDANT_HIGHLIGHT, ThemeUI.SPECULAR_WHITE, 7, 7, 2)
	_next_case_btn.pressed.connect(_on_next_case_pressed)
	fhb.add_child(_next_case_btn)


func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.position = Vector2(90.0, 20.0)
	_toast_panel.size = Vector2(300.0, 18.0)
	ThemeUI.style_panel(_toast_panel, ThemeUI.ABYSSAL_INK, ThemeUI.TUNGSTEN_AMBER, 1, 6, 2)
	_ui_layer.add_child(_toast_panel)

	_toast_lbl = Label.new()
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.clip_text = true
	ThemeUI.style_label(_toast_lbl, 6, ThemeUI.LAMP_HIGHLIGHT)
	_toast_panel.add_child(_toast_lbl)


func _load_case_at_index(idx: int) -> void:
	if idx < 0 or idx >= _queue.size():
		week_completed.emit()
		return

	_case_index = idx
	_current_case = _queue[idx]
	_current_stamped = false

	_piece_lbl.text = "PIEZA %d/%d" % [_case_index + 1, _queue.size()]
	var full_code: String = str(_current_case.get("code", "MH-00"))
	var short_code: String = full_code.substr(0, 5)
	_intake_code_lbl.text = short_code

	# Visitor reception portrait & dialogue
	var visitor_type: String = str(_current_case.get("visitor_type", "chute"))
	var speaker: String = str(_current_case.get("speaker", "Tubo Neumático"))
	_visitor_portrait.texture = ArtGen.create_visitor_portrait(visitor_type, speaker)
	_visitor_name_lbl.text = speaker
	_visitor_dlg_lbl.text = str(_current_case.get("dialogue", ""))
	_visitor_panel.visible = true

	# Load physical document & animate slide-in to (229, 85)
	_doc_card.load_case(_current_case)
	_doc_card.position = Vector2(229.0, 16.0)
	_doc_card.move_to_front()
	var tw: Tween = create_tween()
	tw.tween_property(_doc_card, "position", Vector2(229.0, 85.0), 0.20).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Physical Bribe Envelope if applicable
	var raw_bribe: Variant = _current_case.get("bribe", null)
	if typeof(raw_bribe) == TYPE_DICTIONARY:
		_bribe_env.setup_bribe(raw_bribe as Dictionary)
	else:
		_bribe_env.visible = false

	# Reset physical stamps to tray slots
	for st_val in _stamps.values():
		var st: StampClass = st_val as StampClass
		st.reset_immediate()
	_set_stamps_enabled(true)

	_slip_panel.visible = false
	AudioFoley.play_box_drop()


func _on_stamp_dragged(action: String, global_contact_pos: Vector2) -> void:
	if _current_stamped:
		_doc_card.set_stamp_hover("")
		return
	if _doc_card.get_global_rect().has_point(global_contact_pos):
		_doc_card.set_stamp_hover(action)
	else:
		_doc_card.set_stamp_hover("")


func _on_stamp_released(action: String, global_contact_pos: Vector2) -> void:
	apply_physical_stamp(action, global_contact_pos)


func _show_audit_slip(result: Dictionary, action: String) -> void:
	var act_lbl: String = GameState._action_label_es(str(result.get("action", action)))
	_slip_hdr_lbl.text = "BOLETA DE AUDITORÍA · SELLO: %s" % act_lbl
	_slip_hdr_lbl.add_theme_color_override("font_color", ThemeUI.get_action_color(action))
	_slip_body_lbl.text = str(result.get("slip", ""))

	var parts: Array[String] = []
	var bonus: int = int(result.get("bonus", 0))
	var bribe: int = int(result.get("bribe", 0))
	var fine: int = int(result.get("fine", 0))
	if bonus > 0:
		parts.append("+$%d bono" % bonus)
	if bribe > 0:
		parts.append("+$%d sobre" % bribe)
	if fine > 0:
		parts.append("-$%d multa" % fine)
	if bonus == 0 and bribe == 0 and fine == 0:
		parts.append("$0")
	parts.append("Heg %+d" % int(result.get("hegemony_delta", 0)))
	parts.append("Conc %+d" % int(result.get("consciousness_delta", 0)))
	_slip_stats_lbl.text = " · ".join(parts)

	var is_last: bool = (_case_index >= _queue.size() - 1)
	_next_case_btn.text = "VER SEMANARIO ▶" if is_last else "SIGUIENTE ▶"
	_slip_panel.visible = true


func _on_next_case_pressed() -> void:
	AudioFoley.play_click()
	if _case_index >= _queue.size() - 1:
		GameState.save_game()
		week_completed.emit()
	else:
		_load_case_at_index(_case_index + 1)


func _on_intake_folder_clicked() -> void:
	AudioFoley.play_paper()
	_doc_card.move_to_front()
	_doc_card.toggle_zoom()


func _on_toggle_visitor_panel() -> void:
	AudioFoley.play_click()
	_visitor_panel.visible = not _visitor_panel.visible


func _on_notebook_reclassified(result: Dictionary) -> void:
	var code: String = str(result.get("code", ""))
	var st_lbl: String = str(result.get("status_label", ""))
	_show_toast("⚡ %s → %s" % [code, st_lbl])


func _on_archive_or_notes_updated() -> void:
	if _notebook != null:
		_notebook.refresh_dynamic_tabs()


func _on_save_pressed() -> void:
	AudioFoley.play_click()
	var ok: bool = GameState.save_game()
	_show_toast("💾 Partida guardada en el Archivo." if ok else "⚠ Error al guardar.")


func _on_mute_pressed() -> void:
	var muted: bool = AudioFoley.toggle_mute()
	_mute_btn.text = "🔇" if muted else "🔊"
	if not muted:
		AudioFoley.play_click()


func _refresh_credits(amount: int) -> void:
	if _credits_lbl == null:
		return
	_credits_lbl.text = "$%d" % amount
	_credits_lbl.add_theme_color_override(
		"font_color",
		ThemeUI.DESTROY_VERMILION if amount < 0 else ThemeUI.VERDANT_HIGHLIGHT
	)


func _on_ticker_updated(text: String) -> void:
	if _ticker_lbl == null:
		return
	_ticker_lbl.text = text
	ThemeUI.style_panel(_ticker_panel, ThemeUI.MIDNIGHT_SLATE, ThemeUI.TUNGSTEN_AMBER, 1, 4, 1)
	var tw: Tween = create_tween()
	tw.tween_interval(0.75)
	tw.tween_callback(func() -> void:
		ThemeUI.style_panel(_ticker_panel, ThemeUI.ABYSSAL_INK, ThemeUI.CABINET_INDIGO, 1, 4, 1)
	)


func _set_stamps_enabled(en: bool) -> void:
	for st_val in _stamps.values():
		var st: StampClass = st_val as StampClass
		st.set_enabled(en)


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	_toast_panel.visible = true
	_toast_panel.modulate.a = 1.0
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.0)
	_toast_tween.tween_property(_toast_panel, "modulate:a", 0.0, 0.35)
	_toast_tween.tween_callback(func() -> void: _toast_panel.visible = false)


func _make_vsep() -> ColorRect:
	var sep: ColorRect = ColorRect.new()
	sep.color = ThemeUI.GUNMETAL_MID
	sep.custom_minimum_size = Vector2(1.0, 10.0)
	return sep
