class_name BribeEnvelope
extends Control
## Physical draggable wax-sealed Bribe Envelope on the 480x270 POV desk (MIT, Endesga 32).
## Uses props/bribe.png (64x40) resting at (8, 185); clicking toggles the private offer note.

const ThemeUI = preload("res://scripts/ui/UITheme.gd")
const ArtGen = preload("res://scripts/ui/PixelArtGen.gd")

signal brought_to_front(node: Control)

const CLOSED_SIZE: Vector2 = Vector2(64.0, 40.0)
const OPEN_SIZE: Vector2 = Vector2(174.0, 88.0)

var is_open: bool = false
var _closed_pos: Vector2 = Vector2(8.0, 185.0)
var _open_pos: Vector2 = Vector2(10.0, 146.0)

var _dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO
var _drag_start_pos: Vector2 = Vector2.ZERO
var _moved_distance: float = 0.0

var _shadow_rect: ColorRect
var _closed_tex: TextureRect
var _open_panel: PanelContainer
var _sender_lbl: Label
var _body_lbl: Label
var _offer_lbl: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_build_ui()
	set_open(false, false)


func _build_ui() -> void:
	_shadow_rect = ColorRect.new()
	_shadow_rect.color = ThemeUI.ABYSSAL_INK
	_shadow_rect.position = Vector2(3.0, 3.0)
	_shadow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shadow_rect)

	_closed_tex = TextureRect.new()
	_closed_tex.position = Vector2.ZERO
	_closed_tex.size = CLOSED_SIZE
	_closed_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_closed_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_closed_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex: Texture2D = ArtGen.load_sprite_from_paths([
		"res://assets/sprites/props/bribe_envelope.png",
		"res://assets/sprites/props/bribe.png",
	])
	if tex != null:
		_closed_tex.texture = tex
	add_child(_closed_tex)

	_open_panel = PanelContainer.new()
	_open_panel.position = Vector2.ZERO
	_open_panel.size = OPEN_SIZE
	_open_panel.custom_minimum_size = OPEN_SIZE
	_open_panel.visible = false
	_open_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	ThemeUI.style_panel(_open_panel, ThemeUI.BRIBE_BG, ThemeUI.BRIBE_BORDER, 2, 5, 4)
	add_child(_open_panel)

	var vb: VBoxContainer = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_PASS
	_open_panel.add_child(vb)

	var hdr: HBoxContainer = HBoxContainer.new()
	vb.add_child(hdr)

	var tag: Label = Label.new()
	tag.text = "✉ SOBRE LACRADO"
	tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(tag, 6, ThemeUI.WAX_CRIMSON)
	hdr.add_child(tag)

	var close_btn: Button = Button.new()
	close_btn.text = "×"
	ThemeUI.style_button(close_btn, ThemeUI.WAX_CRIMSON, ThemeUI.DESTROY_VERMILION, ThemeUI.PLUM_UMBER, ThemeUI.SPECULAR_WHITE, 6, 3, 0)
	close_btn.pressed.connect(func() -> void: set_open(false, true))
	hdr.add_child(close_btn)

	_sender_lbl = Label.new()
	_sender_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_sender_lbl, 6, ThemeUI.ABYSSAL_INK)
	vb.add_child(_sender_lbl)

	vb.add_child(ThemeUI.make_separator(ThemeUI.WAX_CRIMSON, 1))

	_body_lbl = Label.new()
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_body_lbl, 6, ThemeUI.PLUM_UMBER)
	vb.add_child(_body_lbl)

	_offer_lbl = Label.new()
	_offer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_offer_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_offer_lbl, 6, ThemeUI.WAX_CRIMSON)
	vb.add_child(_offer_lbl)


func setup_bribe(bribe_data: Dictionary) -> void:
	_sender_lbl.text = str(bribe_data.get("sender", "Emisario Privado"))
	_body_lbl.text = str(bribe_data.get("text", ""))
	var amt: int = int(bribe_data.get("amount", 0))
	var act_es: String = GameState._action_label_es(GameState.normalize_action(str(bribe_data.get("target_action", "destroy"))))
	_offer_lbl.text = "+$%d CRÉDITOS SI ESTAMPÁS «%s»" % [amt, act_es]
	_closed_pos = Vector2(8.0, 185.0)
	_open_pos = Vector2(10.0, 146.0)
	set_open(false, false)
	position = _closed_pos
	visible = true


func set_open(open_state: bool, play_sfx: bool = true) -> void:
	if is_open != open_state and play_sfx:
		AudioFoley.play_paper()
	if is_open and not open_state:
		_open_pos = position
	elif not is_open and open_state:
		_closed_pos = position

	is_open = open_state
	_closed_tex.visible = not is_open
	_open_panel.visible = is_open
	var sz: Vector2 = OPEN_SIZE if is_open else CLOSED_SIZE
	custom_minimum_size = sz
	size = sz
	_shadow_rect.size = sz
	position = _open_pos if is_open else _closed_pos
	_clamp_to_desk()
	if is_open:
		move_to_front()
		brought_to_front.emit(self)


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
					if _moved_distance < 4.0:
						set_open(not is_open, true)
					elif is_open:
						_open_pos = position
					else:
						_closed_pos = position
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var next_pos: Vector2 = position + (mm.position - _drag_offset)
		_moved_distance = maxf(_moved_distance, next_pos.distance_to(_drag_start_pos))
		position = next_pos
		_clamp_to_desk()
