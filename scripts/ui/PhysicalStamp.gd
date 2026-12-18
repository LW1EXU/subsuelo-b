class_name PhysicalStamp
extends Control
## Draggable physical wooden/rubber archival stamp (32x32, Endesga 32, MIT).
## Rests in the right-side tray of desk_bg.png. Grabbed at handle (16, 9),
## detects contact at rubber base (16, 28), presses for 0.3s when dropped on paper,
## and returns cleanly to its tray slot if dropped outside without emitting a verdict.

const ThemeUI = preload("res://scripts/ui/UITheme.gd")
const ArtGen = preload("res://scripts/ui/PixelArtGen.gd")

signal stamp_picked(action: String)
signal stamp_dragged(action: String, global_contact_pos: Vector2)
signal stamp_released(action: String, global_contact_pos: Vector2)

const HANDLE_OFFSET: Vector2 = Vector2(16.0, 9.0)
const CONTACT_OFFSET: Vector2 = Vector2(16.0, 28.0)

var action: String = GameState.ACTION_EXHIBIT
var home_position: Vector2 = Vector2(407.0, 90.0)
var enabled: bool = true

var _dragging: bool = false
var _pressing: bool = false
var _anim_tween: Tween = null
var _idle_tex: Texture2D
var _pressed_tex: Texture2D

var _shadow_rect: TextureRect
var _sprite_rect: TextureRect


func setup(stamp_action: String, tray_pos: Vector2) -> void:
	action = GameState.normalize_action(stamp_action)
	home_position = Vector2(roundf(tray_pos.x), roundf(tray_pos.y))
	position = home_position
	size = Vector2(32.0, 32.0)
	custom_minimum_size = Vector2(32.0, 32.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG

	var suffix: String = "exhibit"
	if action == GameState.ACTION_RESERVE:
		suffix = "reserve"
	elif action == GameState.ACTION_DESTROY:
		suffix = "destroy"

	_idle_tex = ArtGen.load_sprite_from_paths([
		"res://assets/sprites/props/stamp_%s.png" % suffix,
	])
	_pressed_tex = ArtGen.load_sprite_from_paths([
		"res://assets/sprites/props/stamp_%s_pressed.png" % suffix,
	])
	if _pressed_tex == null:
		_pressed_tex = _idle_tex

	if _sprite_rect != null:
		_sprite_rect.texture = _idle_tex
	if _shadow_rect != null:
		_shadow_rect.texture = _idle_tex


func _ready() -> void:
	size = Vector2(32.0, 32.0)
	custom_minimum_size = Vector2(32.0, 32.0)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG

	# Solid #181425 shadow offset (+3, +3) visible while lifted/dragging
	_shadow_rect = TextureRect.new()
	_shadow_rect.position = Vector2(3.0, 3.0)
	_shadow_rect.size = Vector2(32.0, 32.0)
	_shadow_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_shadow_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_shadow_rect.modulate = ThemeUI.ABYSSAL_INK
	_shadow_rect.visible = false
	_shadow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_shadow_rect)

	_sprite_rect = TextureRect.new()
	_sprite_rect.position = Vector2.ZERO
	_sprite_rect.size = Vector2(32.0, 32.0)
	_sprite_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_sprite_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_sprite_rect)

	if _idle_tex != null:
		_sprite_rect.texture = _idle_tex
		_shadow_rect.texture = _idle_tex


func get_global_contact_point() -> Vector2:
	return global_position + CONTACT_OFFSET


func set_enabled(is_en: bool) -> void:
	enabled = is_en
	mouse_default_cursor_shape = Control.CURSOR_DRAG if enabled else Control.CURSOR_ARROW
	if not enabled and _dragging:
		_dragging = false
		return_to_tray()


func _exit_tree() -> void:
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = null


func play_press_and_return() -> void:
	_dragging = false
	_pressing = true
	_shadow_rect.visible = false
	if _pressed_tex != null:
		_sprite_rect.texture = _pressed_tex

	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()

	# Hold pressed rubber sprite for 0.3s (per HANDOFF_ART_TO_GODOT.md), then return smoothly to tray
	_anim_tween = create_tween()
	_anim_tween.tween_interval(0.30)
	_anim_tween.tween_callback(func() -> void:
		if _idle_tex != null:
			_sprite_rect.texture = _idle_tex
	)
	_anim_tween.tween_property(self, "position", home_position, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_callback(func() -> void:
		position = home_position
		_pressing = false
		_anim_tween = null
	)


func return_to_tray() -> void:
	_dragging = false
	_shadow_rect.visible = false
	if _idle_tex != null:
		_sprite_rect.texture = _idle_tex
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = create_tween()
	_anim_tween.tween_property(self, "position", home_position, 0.14).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_anim_tween.tween_callback(func() -> void:
		position = home_position
		_anim_tween = null
	)


func reset_immediate() -> void:
	if _anim_tween != null and _anim_tween.is_valid():
		_anim_tween.kill()
	_anim_tween = null
	_dragging = false
	_pressing = false
	_shadow_rect.visible = false
	if _idle_tex != null:
		_sprite_rect.texture = _idle_tex
	position = home_position


func _gui_input(event: InputEvent) -> void:
	if not enabled or _pressing:
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_shadow_rect.visible = true
				move_to_front()
				AudioFoley.play_click()
				_move_to_mouse_local(mb.position)
				stamp_picked.emit(action)
				stamp_dragged.emit(action, get_global_contact_point())
			else:
				if _dragging:
					_dragging = false
					stamp_released.emit(action, get_global_contact_point())
	elif event is InputEventMouseMotion and _dragging:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_move_to_mouse_local(mm.position)
		stamp_dragged.emit(action, get_global_contact_point())


func _move_to_mouse_local(local_mouse: Vector2) -> void:
	var target: Vector2 = position + (local_mouse - HANDLE_OFFSET)
	var parent_ctrl: Control = get_parent() as Control
	if parent_ctrl != null:
		target.x = clampf(target.x, 0.0, maxf(0.0, parent_ctrl.size.x - size.x))
		target.y = clampf(target.y, 0.0, maxf(0.0, parent_ctrl.size.y - size.y))
	position = Vector2(roundf(target.x), roundf(target.y))
