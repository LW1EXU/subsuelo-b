class_name WeekTransition
extends Control
## Animated weekly staircase descent into Subsuelo B (480x270, Endesga 32, MIT).
## Supports:
## 1) Real Endesga 32 spritesheets from docs/HANDOFF_ART_TO_GODOT.md:
##    transitions/descent.png (6x8 = 48 frames of 480x270) + transitions/sign_1.png / sign_2.png (3x2 = 6 frames)
## 2) Manifest spritesheet transitions/stairs_sheet.png (8x1 of 240x135)
## 3) Procedural 8-frame Endesga 32 stairwell fallback from PixelArtGen.

const ThemeUI = preload("res://scripts/ui/UITheme.gd")
const ArtGen = preload("res://scripts/ui/PixelArtGen.gd")

signal transition_finished()

enum Mode { HANDOFF_DESCENT, STAIRS_SHEET, PROCEDURAL }

var _mode: int = Mode.PROCEDURAL
var _week_num: int = 1
var _playing: bool = false
var _finishing: bool = false

var _phase: int = 0 # 0 = descent/stairs, 1 = sign anim, 2 = sign hold
var _frame_idx: int = 0
var _frame_timer: float = 0.0
var _hold_timer: float = 0.0
var _step_counter: int = 0

var _descent_tex: Texture2D
var _sign_tex: Texture2D
var _stairs_tex: Texture2D
var _atlas: AtlasTexture

var _canvas_tex: TextureRect
var _overlay_box: VBoxContainer
var _week_title_lbl: Label
var _sub_lbl: Label
var _skip_lbl: Label
var _fade_rect: ColorRect


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _build_ui() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = ThemeUI.ABYSSAL_INK
	add_child(bg)

	_canvas_tex = TextureRect.new()
	_canvas_tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_canvas_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_canvas_tex)

	# Overlay title (used for stairs_sheet / procedural fallback when sign PNG is absent)
	_overlay_box = VBoxContainer.new()
	_overlay_box.position = Vector2(80.0, 178.0)
	_overlay_box.size = Vector2(320.0, 62.0)
	_overlay_box.alignment = BoxContainer.ALIGNMENT_CENTER
	_overlay_box.add_theme_constant_override("separation", 3)
	_overlay_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay_box)

	var plaque: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(plaque, ThemeUI.MIDNIGHT_SLATE, ThemeUI.TUNGSTEN_AMBER, 2, 10, 5)
	plaque.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_overlay_box.add_child(plaque)

	var pvb: VBoxContainer = VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 2)
	plaque.add_child(pvb)

	_week_title_lbl = Label.new()
	_week_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(_week_title_lbl, 12, ThemeUI.ARCHIVAL_PAPER)
	pvb.add_child(_week_title_lbl)

	_sub_lbl = Label.new()
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.style_label(_sub_lbl, 7, ThemeUI.TUNGSTEN_AMBER)
	pvb.add_child(_sub_lbl)

	_skip_lbl = Label.new()
	_skip_lbl.text = "[CLIC O ESPACIO PARA CONTINUAR]"
	_skip_lbl.position = Vector2(0.0, 254.0)
	_skip_lbl.size = Vector2(480.0, 12.0)
	_skip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_skip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ThemeUI.style_label(_skip_lbl, 6, ThemeUI.GUNMETAL_MID)
	add_child(_skip_lbl)

	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = ThemeUI.ABYSSAL_INK
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)


func play_week_transition(week_num: int) -> void:
	_week_num = maxi(1, week_num)
	_playing = true
	_finishing = false
	_phase = 0
	_frame_idx = 0
	_frame_timer = 0.0
	_hold_timer = 0.0
	_step_counter = 0

	_week_title_lbl.text = "SEMANA %d" % _week_num
	_sub_lbl.text = "ARCHIVO ÚNICO · SUBSUELO B · AÑO 2094"

	_descent_tex = ArtGen.load_sprite_from_paths(["res://assets/sprites/transitions/descent.png"])
	_sign_tex = ArtGen.load_sprite_from_paths([
		"res://assets/sprites/transitions/sign_%d.png" % _week_num,
		"res://assets/sprites/transitions/sign_1.png",
	])
	_stairs_tex = ArtGen.load_sprite_from_paths(["res://assets/sprites/transitions/stairs_sheet.png"])

	if _descent_tex != null and _descent_tex.get_width() >= 2880 and _descent_tex.get_height() >= 2160 and _sign_tex != null:
		_mode = Mode.HANDOFF_DESCENT
		_overlay_box.visible = false
		_atlas = AtlasTexture.new()
		_atlas.atlas = _descent_tex
		_atlas.region = Rect2(0.0, 0.0, 480.0, 270.0)
		_canvas_tex.texture = _atlas
	elif _stairs_tex != null and _stairs_tex.get_width() >= 1920:
		_mode = Mode.STAIRS_SHEET
		_overlay_box.visible = true
		_atlas = AtlasTexture.new()
		_atlas.atlas = _stairs_tex
		_atlas.region = Rect2(0.0, 0.0, 240.0, 135.0)
		_canvas_tex.texture = _atlas
	else:
		_mode = Mode.PROCEDURAL
		_overlay_box.visible = true
		_atlas = null
		_canvas_tex.texture = ArtGen.create_stairs_frame(0)

	_fade_rect.modulate.a = 1.0
	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 0.0, 0.22)
	AudioFoley.play_footstep(0)


func skip_transition() -> void:
	if not _playing or _finishing:
		return
	# Jump cleanly to final week sign frame if available, then finish
	var static_week: Texture2D = ArtGen.load_sprite_from_paths([
		"res://assets/sprites/transitions/week_%d.png" % _week_num
	])
	if static_week != null:
		_canvas_tex.texture = static_week
		_overlay_box.visible = false
	_complete_transition()


func _process(delta: float) -> void:
	if not visible or not _playing or _finishing:
		return

	if _mode == Mode.HANDOFF_DESCENT:
		_process_handoff_descent(delta)
	else:
		_process_8frame_stairs(delta)


func _process_handoff_descent(delta: float) -> void:
	if _phase == 0:
		# 48 frames (6x8 grid of 480x270) at 10 FPS (4.8s exact per HANDOFF_ART_TO_GODOT.md, NO loop)
		_frame_timer += delta
		if _frame_timer >= 0.10:
			_frame_timer -= 0.10
			_frame_idx += 1
			if _frame_idx % 8 == 0 and _frame_idx < 44:
				_step_counter += 1
				AudioFoley.play_footstep(_step_counter)
			if _frame_idx >= 48:
				_phase = 1
				_frame_idx = 0
				_frame_timer = 0.0
				_atlas.atlas = _sign_tex
				_atlas.region = Rect2(0.0, 0.0, 480.0, 270.0)
				AudioFoley.play_door_thud()
			else:
				var col: int = _frame_idx % 6
				var row: int = _frame_idx / 6
				_atlas.region = Rect2(float(col * 480), float(row * 270), 480.0, 270.0)
	elif _phase == 1:
		# 6 frames (3x2 grid of 480x270) at 10 FPS (0.6s, NO loop)
		_frame_timer += delta
		if _frame_timer >= 0.10:
			_frame_timer -= 0.10
			_frame_idx += 1
			if _frame_idx >= 6:
				_phase = 2
				_hold_timer = 0.0
			else:
				var col: int = _frame_idx % 3
				var row: int = _frame_idx / 3
				_atlas.region = Rect2(float(col * 480), float(row * 270), 480.0, 270.0)
	else:
		# Hold 6th sign frame for 1.4s total per HANDOFF_ART_TO_GODOT.md, then stop cleanly (NO loop)
		_hold_timer += delta
		if _hold_timer >= 1.40:
			_complete_transition()


func _process_8frame_stairs(delta: float) -> void:
	if _phase == 0:
		# 8 frames at ~4.5 FPS (~1.75s) + 0.7s hold = ~2.45s
		_frame_timer += delta
		if _frame_timer >= 0.22:
			_frame_timer -= 0.22
			_frame_idx += 1
			if _frame_idx < 8:
				if _frame_idx % 2 == 0:
					_step_counter += 1
					AudioFoley.play_footstep(_step_counter)
				if _mode == Mode.STAIRS_SHEET and _atlas != null:
					_atlas.region = Rect2(float(_frame_idx * 240), 0.0, 240.0, 135.0)
				else:
					_canvas_tex.texture = ArtGen.create_stairs_frame(_frame_idx)
			else:
				_phase = 2
				_hold_timer = 0.0
				AudioFoley.play_door_thud()
	else:
		_hold_timer += delta
		if _hold_timer >= 0.70:
			_complete_transition()


func _complete_transition() -> void:
	if _finishing:
		return
	_finishing = true
	_playing = false
	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.22)
	tw.tween_callback(func() -> void:
		_finishing = false
		transition_finished.emit()
	)


func _gui_input(event: InputEvent) -> void:
	if not visible or not _playing or _finishing:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			skip_transition()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not _playing or _finishing:
		return
	if event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo and (kev.keycode == KEY_SPACE or kev.keycode == KEY_ENTER or kev.keycode == KEY_ESCAPE):
			skip_transition()
			get_viewport().set_input_as_handled()
