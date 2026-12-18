extends "res://scripts/Main.gd"
## Alternate entry point for the art handoff. Retains Main's campaign and saves.

const MENU = preload("res://assets/sprites/title/menu.png")
const OPTIONS = preload("res://assets/sprites/title/options.png")
const FILM = "res://assets/sprites/prologue/film/"
const SHOT = FILM + "shot_%02d.png"
const FPS := 10
const SHOTS := 20
const PER_SHOT := 60

var choices: Array[Button] = []
var screen: TextureRect
var frame := AtlasTexture.new()
var music: AudioStreamPlayer
var replay := false
var current := -1
var pending := ""
var scraps: Array[Sprite2D] = []
var confirm: TextureRect
var skip: TextureRect
var clock := 0.0

func _build_title_screen() -> void:
	_title_screen = TextureRect.new()
	(_title_screen as TextureRect).texture = MENU
	_title_screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_title_screen)
	_title_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for i in range(8):
		var scrap := Sprite2D.new()
		scrap.texture = OPTIONS
		scrap.region_enabled = true
		scrap.region_rect = Rect2(231, 3, 4 + i % 3, 2)
		scrap.position = Vector2(-10, -10)
		_title_screen.add_child(scrap)
		scraps.append(scrap)
	confirm = TextureRect.new()
	confirm.texture = preload("res://assets/sprites/title/confirm.png")
	confirm.position = Vector2(18, 107)
	_title_screen.add_child(confirm)
	confirm.hide()
	var actions := [_new_game, _on_continue_game, _replay, _quit_game, _cancel, _on_start_new_game]
	for i in range(actions.size()):
		var button := Button.new()
		button.position = Vector2(21, 109 + (i if i < 4 else i - 3) * 30)
		button.size = Vector2(202, 26)
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.accessibility_name = ["Nueva partida", "Continuar", "Ver prólogo", "Salir", "Volver", "Reemplazar"][i]
		for style in ["normal", "focus", "hover", "pressed", "disabled", "hover_pressed"]:
			button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
		var face := TextureRect.new()
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tile := AtlasTexture.new()
		tile.atlas = OPTIONS
		tile.region = Rect2(0, 26 * i, 202, 26)
		face.texture = tile
		button.add_child(face)
		_title_screen.add_child(button)
		choices.append(button)
		button.visible = i < 4
		button.mouse_entered.connect(_hover.bind(button))
		button.focus_entered.connect(_refresh)
		button.focus_exited.connect(_refresh)
		button.pressed.connect(actions[i])
	_continue_btn = choices[1]
	screen = TextureRect.new()
	screen.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	screen.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	screen.texture = frame
	screen.hide()
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	skip = TextureRect.new()
	skip.texture = preload("res://assets/sprites/title/skip.png")
	skip.position = Vector2(392, 0)
	skip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	screen.add_child(skip)
	music = AudioStreamPlayer.new()
	add_child(music)
	music.finished.connect(_finish_film)

func _hover(button: Button) -> void:
	if not button.disabled and not _fading:
		button.grab_focus()

func _refresh() -> void:
	for i in range(choices.size()):
		var b := choices[i]
		var face := b.get_child(0) as TextureRect
		var state := 2 if b.disabled else int(b.has_focus())
		(face.texture as AtlasTexture).region = Rect2(202 * state, 26 * i, 202, 26)

func _show_title_screen_immediate() -> void:
	_hide_all_screens()
	_title_screen.show()
	confirm.hide()
	for i in range(choices.size()):
		choices[i].visible = i < 4
	_continue_btn.disabled = not GameState.has_save_file()
	choices[0 if _continue_btn.disabled else 1].grab_focus()
	_refresh()

func _new_game() -> void:
	if not GameState.has_save_file():
		_on_start_new_game()
		return
	confirm.show()
	for i in range(choices.size()):
		choices[i].visible = i >= 4
	choices[4].grab_focus()

func _cancel() -> void:
	_show_title_screen_immediate()

func _quit_game() -> void:
	get_tree().quit()

func _replay() -> void:
	if not _fading:
		AudioFoley.play_click()
		_fade_to(_start_film.bind(true))

func _show_prologue_immediate() -> void:
	_start_film(false)

func _start_film(standalone: bool) -> void:
	_hide_all_screens()
	replay = standalone
	current = -1
	screen.show()
	_display(0)
	music.stream = load(FILM + "prologue.wav")
	music.play()

func _display(n: int) -> void:
	@warning_ignore("integer_division")
	var shot := n / PER_SHOT
	if current != shot:
		var file := SHOT % (shot + 1)
		if pending == file:
			frame.atlas = ResourceLoader.load_threaded_get(file)
			pending = ""
		else:
			frame.atlas = load(file)
		current = shot
		if shot + 1 < SHOTS:
			pending = SHOT % (shot + 2)
			ResourceLoader.load_threaded_request(pending)
	var local := n % PER_SHOT
	@warning_ignore("integer_division")
	frame.region = Rect2(480 * (local % 6), 270 * (local / 6), 480, 270)

func _process(delta: float) -> void:
	if screen.visible and music.playing:
		var time := music.get_playback_position() + AudioServer.get_time_since_last_mix()
		skip.visible = time < 3.0 or screen.get_local_mouse_position().y < 24
		_display(clampi(int(time * FPS), 0, SHOTS * PER_SHOT - 1))
	elif _title_screen.visible:
		clock += delta
		for i in range(scraps.size()):
			var x := 270 + (i * 73) % 171
			var y := fmod(clock * (6 + i) + 41 * i, 277.0)
			scraps[i].position = Vector2(x + roundf(8 * sin(clock + i)), floorf(y) - 4)
			scraps[i].visible = absf(x - 357) > 30 or y < 115

func _input(event: InputEvent) -> void:
	if _fading:
		if event.is_action_pressed("ui_accept") or event is InputEventMouseButton:
			get_viewport().set_input_as_handled()
		return
	if confirm.is_visible_in_tree() and event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
		return
	if screen.visible and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if skip.get_global_rect().has_point(screen.get_global_mouse_position()):
			get_viewport().set_input_as_handled()
			_finish_film()
			return
	if screen.visible and (event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept")):
		get_viewport().set_input_as_handled()
		_finish_film()

func _finish_film() -> void:
	if not screen.visible:
		return
	music.stop()
	music.stream = null
	screen.hide()
	frame.atlas = null
	if pending != "":
		ResourceLoader.load_threaded_get(pending)
		pending = ""
	if replay:
		_show_title_screen_immediate()
		choices[2].grab_focus()
	else:
		_on_prologue_finished()
