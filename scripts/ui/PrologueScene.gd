class_name PrologueScene
extends Control
## Opening prologue player for Subsuelo B (v0.2.0-alpha, 480x270, Endesga 32, MIT).
## Mode A (Primary): Full 2-minute animated pixel-art film «La última gota»:
##   - 20 sheets: res://assets/sprites/prologue/film/shot_01.png .. shot_20.png
##     (2880x2700 each, 6 cols x 10 rows of 480x270, 60 frames/sheet, 10 FPS = 1200 frames / 120s).
##   - Master clock: res://assets/sprites/prologue/film/prologue.wav (mono PCM16, 24 kHz) played once,
##     with delta clock fallback when running headless/Dummy audio driver.
##   - Memory-safe 2-sheet window: keeps ONLY current sheet (sheet_idx) and next sheet (sheet_idx + 1)
##     in RAM, immediately releasing any sheet < sheet_idx and freeing all resources on finish/exit.
##   - Narration is baked into the film frames; shows ONLY an unobtrusive SALTAR [ESC] button.
## Mode B (Fallback): 5-slide data/prologue.json presentation if film files are absent.

const ThemeUI = preload("res://scripts/ui/UITheme.gd")
const ArtGen = preload("res://scripts/ui/PixelArtGen.gd")

signal prologue_finished(standalone_replay: bool)

const FILM_DIR: String = "res://assets/sprites/prologue/film/"
const FILM_AUDIO_PATH: String = "res://assets/sprites/prologue/film/prologue.wav"
const SKIP_SPRITE_PATH: String = "res://assets/sprites/title/skip.png"
const FILM_FPS: float = 10.0
const FILM_TOTAL_FRAMES: int = 1200
const FILM_DURATION: float = 120.0
const FILM_SHEET_COUNT: int = 20
const FILM_FRAMES_PER_SHEET: int = 60
const FILM_COLS: int = 6
const FRAME_W: int = 480
const FRAME_H: int = 270

# Shared playback state
var _film_mode: bool = false
var _playing_film: bool = false
var _standalone_replay: bool = false
var _transitioning: bool = false

# Film mode state (2-sheet sliding window)
var _audio_player: AudioStreamPlayer
var _film_atlas: AtlasTexture
var _loaded_sheets: Dictionary = {} # int (1..20) -> Texture2D
var _elapsed_clock: float = 0.0
var _current_global_frame: int = -1
var _audio_started: bool = false

# Slide fallback state
var _scenes: Array[Dictionary] = []
var _slide_index: int = 0
var _anim_atlas: AtlasTexture
var _anim_sheet: Texture2D
var _is_two_frame: bool = false
var _anim_timer: float = 0.0
var _anim_frame: int = 0

# UI nodes
var _bg_tex: TextureRect
var _film_skip_sprite: TextureRect
var _film_skip_btn: Button
var _slide_chrome_root: Control
var _era_badge_panel: PanelContainer
var _era_lbl: Label
var _slide_count_lbl: Label
var _dialog_panel: PanelContainer
var _title_lbl: Label
var _body_lbl: Label
var _skip_btn: Button
var _next_btn: Button
var _fade_rect: ColorRect


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build_ui()


func _exit_tree() -> void:
	_release_film_resources()


func is_film_mode() -> bool:
	return _film_mode


func get_current_frame_index() -> int:
	return _current_global_frame


func get_loaded_sheet_indices() -> Array[int]:
	var keys: Array[int] = []
	for k in _loaded_sheets.keys():
		keys.append(int(k))
	keys.sort()
	return keys


func has_audio_loaded() -> bool:
	return _audio_player != null and _audio_player.stream != null


func start_prologue(standalone_replay: bool = false) -> void:
	_release_film_resources()
	_transitioning = false
	_standalone_replay = standalone_replay
	_film_mode = _has_film_assets()

	if _film_mode:
		_start_film_mode()
	else:
		_start_slide_mode()


func seek_to_frame(global_frame: int) -> void:
	if not _film_mode:
		return
	var clamped: int = clampi(global_frame, 0, FILM_TOTAL_FRAMES - 1)
	_elapsed_clock = float(clamped) / FILM_FPS
	_display_film_frame(clamped)
	if _audio_player != null and _audio_player.playing and AudioServer.get_driver_name() != "Dummy":
		_audio_player.seek(_elapsed_clock)


func advance_or_finish() -> void:
	if _transitioning or not visible:
		return
	if _film_mode:
		skip_prologue()
		return
	AudioFoley.play_click()
	if _slide_index >= _scenes.size() - 1:
		_finish_prologue()
	else:
		_slide_index += 1
		_show_slide(_slide_index, true)


func skip_prologue() -> void:
	if _transitioning or not visible:
		return
	AudioFoley.play_click()
	_finish_prologue()


func _process(delta: float) -> void:
	if not visible or _transitioning:
		return

	if _film_mode:
		if not _playing_film:
			return
		_elapsed_clock += delta
		if _audio_started and _audio_player != null and _audio_player.playing and AudioServer.get_driver_name() != "Dummy":
			var audio_pos: float = _audio_player.get_playback_position() + AudioServer.get_time_since_last_mix()
			if audio_pos >= 0.0 and audio_pos <= FILM_DURATION + 0.5:
				_elapsed_clock = audio_pos

		if _elapsed_clock >= FILM_DURATION:
			_display_film_frame(FILM_TOTAL_FRAMES - 1)
			_finish_prologue()
			return

		var show_skip: bool = (_elapsed_clock < 3.0) or (get_local_mouse_position().y < 24.0)
		if _film_skip_sprite != null and _film_skip_sprite.texture != null:
			_film_skip_sprite.visible = show_skip
			_film_skip_btn.visible = false
		else:
			_film_skip_btn.visible = show_skip

		var target_frame: int = clampi(int(floor(_elapsed_clock * FILM_FPS)), 0, FILM_TOTAL_FRAMES - 1)
		if target_frame != _current_global_frame:
			_display_film_frame(target_frame)
		return

	# Fallback 2-frame slide animation
	if _is_two_frame and _anim_atlas != null and _anim_sheet != null:
		_anim_timer += delta
		if _anim_timer >= 0.42:
			_anim_timer = 0.0
			_anim_frame = 1 - _anim_frame
			_anim_atlas.region = Rect2(float(_anim_frame * FRAME_W), 0.0, float(FRAME_W), float(FRAME_H))


func _input(event: InputEvent) -> void:
	if not visible or _transitioning:
		return
	if _film_mode:
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				if _film_skip_sprite != null and _film_skip_sprite.visible and _film_skip_sprite.get_global_rect().has_point(get_global_mouse_position()):
					get_viewport().set_input_as_handled()
					skip_prologue()
					return
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("ui_accept"):
			get_viewport().set_input_as_handled()
			skip_prologue()
			return
	elif event is InputEventKey:
		var kev: InputEventKey = event as InputEventKey
		if kev.pressed and not kev.echo:
			if kev.keycode == KEY_ESCAPE:
				get_viewport().set_input_as_handled()
				skip_prologue()
			elif kev.keycode == KEY_SPACE or kev.keycode == KEY_ENTER or kev.keycode == KEY_RIGHT:
				get_viewport().set_input_as_handled()
				advance_or_finish()


func _build_ui() -> void:
	var backdrop: ColorRect = ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = ThemeUI.ABYSSAL_INK
	add_child(backdrop)

	# Fullscreen 480x270 pixel-perfect canvas at (0,0)
	_bg_tex = TextureRect.new()
	_bg_tex.position = Vector2.ZERO
	_bg_tex.size = Vector2(float(FRAME_W), float(FRAME_H))
	_bg_tex.stretch_mode = TextureRect.STRETCH_KEEP
	_bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_bg_tex)

	# Audio player for «La última gota» (prologue.wav)
	_audio_player = AudioStreamPlayer.new()
	_audio_player.name = "PrologueFilmAudio"
	_audio_player.finished.connect(_on_audio_finished)
	add_child(_audio_player)

	# Pixel-art skip badge (assets/sprites/title/skip.png 88x16 at (392, 0)) for Film Mode
	_film_skip_sprite = TextureRect.new()
	_film_skip_sprite.position = Vector2(392.0, 0.0)
	_film_skip_sprite.size = Vector2(88.0, 16.0)
	_film_skip_sprite.stretch_mode = TextureRect.STRETCH_KEEP
	_film_skip_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_film_skip_sprite.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_film_skip_sprite.texture = ArtGen.load_sprite_from_paths([SKIP_SPRITE_PATH])
	_film_skip_sprite.visible = false
	add_child(_film_skip_sprite)

	# Fallback text button ONLY if skip.png is missing
	_film_skip_btn = Button.new()
	_film_skip_btn.text = "SALTAR [ESC]"
	_film_skip_btn.position = Vector2(404.0, 2.0)
	_film_skip_btn.size = Vector2(72.0, 14.0)
	_film_skip_btn.visible = false
	ThemeUI.style_button(_film_skip_btn, ThemeUI.ABYSSAL_INK, ThemeUI.MIDNIGHT_SLATE, ThemeUI.GUNMETAL_MID, ThemeUI.STEEL_LIGHT, 6, 4, 1)
	_film_skip_btn.pressed.connect(skip_prologue)
	add_child(_film_skip_btn)

	# Slide fallback chrome (hidden completely during Film Mode!)
	_slide_chrome_root = Control.new()
	_slide_chrome_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_slide_chrome_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slide_chrome_root.visible = false
	add_child(_slide_chrome_root)

	var top_bar: HBoxContainer = HBoxContainer.new()
	top_bar.position = Vector2(8.0, 6.0)
	top_bar.size = Vector2(464.0, 18.0)
	_slide_chrome_root.add_child(top_bar)

	_era_badge_panel = PanelContainer.new()
	ThemeUI.style_panel(_era_badge_panel, ThemeUI.ABYSSAL_INK, ThemeUI.TUNGSTEN_AMBER, 1, 5, 2)
	top_bar.add_child(_era_badge_panel)

	_era_lbl = Label.new()
	ThemeUI.style_label(_era_lbl, 7, ThemeUI.TUNGSTEN_AMBER)
	_era_badge_panel.add_child(_era_lbl)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(spacer)

	var count_panel: PanelContainer = PanelContainer.new()
	ThemeUI.style_panel(count_panel, ThemeUI.ABYSSAL_INK, ThemeUI.GUNMETAL_MID, 1, 5, 2)
	top_bar.add_child(count_panel)

	_slide_count_lbl = Label.new()
	ThemeUI.style_label(_slide_count_lbl, 7, ThemeUI.STEEL_LIGHT)
	count_panel.add_child(_slide_count_lbl)

	_dialog_panel = PanelContainer.new()
	_dialog_panel.position = Vector2(8.0, 170.0)
	_dialog_panel.size = Vector2(464.0, 94.0)
	ThemeUI.style_dialog_panel(_dialog_panel, 8, 6)
	_slide_chrome_root.add_child(_dialog_panel)

	var dvb: VBoxContainer = VBoxContainer.new()
	dvb.add_theme_constant_override("separation", 3)
	_dialog_panel.add_child(dvb)

	_title_lbl = Label.new()
	_title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_title_lbl, 8, ThemeUI.LAMP_HIGHLIGHT)
	dvb.add_child(_title_lbl)

	_body_lbl = Label.new()
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ThemeUI.style_label(_body_lbl, 7, ThemeUI.ARCHIVAL_PAPER)
	dvb.add_child(_body_lbl)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)
	dvb.add_child(btn_row)

	_skip_btn = Button.new()
	_skip_btn.text = "SALTAR PRÓLOGO"
	ThemeUI.style_button(_skip_btn, ThemeUI.MIDNIGHT_SLATE, ThemeUI.CABINET_INDIGO, ThemeUI.GUNMETAL_MID, ThemeUI.STEEL_LIGHT, 7, 6, 2)
	_skip_btn.pressed.connect(skip_prologue)
	btn_row.add_child(_skip_btn)

	var bspacer: Control = Control.new()
	bspacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(bspacer)

	_next_btn = Button.new()
	_next_btn.text = "SIGUIENTE ▶"
	ThemeUI.style_button(_next_btn, ThemeUI.PINE_SHADOW, ThemeUI.EXHIBIT_GREEN, ThemeUI.VERDANT_HIGHLIGHT, ThemeUI.SPECULAR_WHITE, 7, 8, 2)
	_next_btn.pressed.connect(advance_or_finish)
	btn_row.add_child(_next_btn)

	# Smooth #181425 fade curtain
	_fade_rect = ColorRect.new()
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = ThemeUI.ABYSSAL_INK
	_fade_rect.modulate.a = 0.0
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)


# ==============================================================================
# MODE A: FULL 2-MINUTE FILM PLAYER («LA ÚLTIMA GOTA»)
# ==============================================================================

func _has_film_assets() -> bool:
	var first_shot: String = FILM_DIR + "shot_01.png"
	return ResourceLoader.exists(first_shot) or FileAccess.file_exists(first_shot)


func _start_film_mode() -> void:
	_slide_chrome_root.visible = false
	if _film_skip_sprite != null and _film_skip_sprite.texture != null:
		_film_skip_sprite.visible = true
		_film_skip_btn.visible = false
	else:
		_film_skip_btn.visible = true
	_elapsed_clock = 0.0
	_current_global_frame = -1
	_playing_film = true
	_audio_started = false

	_film_atlas = AtlasTexture.new()
	_bg_tex.texture = _film_atlas

	# Display frame 0 and preload sheet 1 + sheet 2
	_display_film_frame(0)

	# Load and play prologue.wav once as master clock
	var wav_stream: AudioStream = _load_prologue_wav()
	if wav_stream != null:
		_audio_player.stream = wav_stream
		if not AudioFoley.is_muted():
			_audio_player.play()
			_audio_started = true

	_fade_rect.modulate.a = 1.0
	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 0.0, 0.25)


func _display_film_frame(global_frame: int) -> void:
	var n: int = clampi(global_frame, 0, FILM_TOTAL_FRAMES - 1)
	var sheet_idx: int = 1 + int(n / FILM_FRAMES_PER_SHEET)
	var local_frame: int = n % FILM_FRAMES_PER_SHEET
	var col: int = local_frame % FILM_COLS
	var row: int = int(local_frame / FILM_COLS)

	_ensure_sheet_window(sheet_idx)
	_current_global_frame = n

	if _film_atlas != null and _loaded_sheets.has(sheet_idx):
		var sheet_tex: Texture2D = _loaded_sheets[sheet_idx] as Texture2D
		if _film_atlas.atlas != sheet_tex:
			_film_atlas.atlas = sheet_tex
		_film_atlas.region = Rect2(
			float(col * FRAME_W),
			float(row * FRAME_H),
			float(FRAME_W),
			float(FRAME_H)
		)


func _ensure_sheet_window(sheet_idx: int) -> void:
	# Evict any sheet outside [sheet_idx, sheet_idx + 1] immediately
	var to_evict: Array[int] = []
	for k in _loaded_sheets.keys():
		var idx: int = int(k)
		if idx < sheet_idx or idx > sheet_idx + 1:
			to_evict.append(idx)
	for ev in to_evict:
		_loaded_sheets.erase(ev)

	# Ensure current sheet and next sheet are loaded
	for want in [sheet_idx, sheet_idx + 1]:
		if want >= 1 and want <= FILM_SHEET_COUNT and not _loaded_sheets.has(want):
			var tex: Texture2D = _load_sheet_direct(want)
			if tex != null:
				_loaded_sheets[want] = tex


func _load_sheet_direct(sheet_idx: int) -> Texture2D:
	# Do NOT store 2880x2700 film sheets in global cache so eviction frees RAM cleanly!
	var path: String = "%sshot_%02d.png" % [FILM_DIR, sheet_idx]
	if ResourceLoader.exists(path):
		var res: Resource = ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE)
		if res is Texture2D:
			return res as Texture2D
	if FileAccess.file_exists(path):
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _load_prologue_wav() -> AudioStream:
	if ResourceLoader.exists(FILM_AUDIO_PATH):
		var res: Resource = ResourceLoader.load(FILM_AUDIO_PATH)
		if res is AudioStreamWAV:
			var wav_res: AudioStreamWAV = res as AudioStreamWAV
			wav_res.loop_mode = AudioStreamWAV.LOOP_DISABLED
			return wav_res
		elif res is AudioStream:
			return res as AudioStream

	if FileAccess.file_exists(FILM_AUDIO_PATH):
		var abs_path: String = ProjectSettings.globalize_path(FILM_AUDIO_PATH)
		var loaded_wav: AudioStreamWAV = AudioStreamWAV.load_from_file(abs_path)
		if loaded_wav != null:
			loaded_wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
			return loaded_wav
		# Manual RIFF/PCM16 fallback (mono, 16-bit, 24 kHz)
		var f: FileAccess = FileAccess.open(FILM_AUDIO_PATH, FileAccess.READ)
		if f != null:
			var raw: PackedByteArray = f.get_buffer(f.get_length())
			f.close()
			if raw.size() > 44:
				var wav_fb: AudioStreamWAV = AudioStreamWAV.new()
				wav_fb.format = AudioStreamWAV.FORMAT_16_BITS
				wav_fb.mix_rate = 24000
				wav_fb.stereo = false
				wav_fb.loop_mode = AudioStreamWAV.LOOP_DISABLED
				wav_fb.data = raw.slice(44)
				return wav_fb
	return null


func _on_audio_finished() -> void:
	if _film_mode and _playing_film and not _transitioning:
		_finish_prologue()


func _release_film_resources() -> void:
	_playing_film = false
	_audio_started = false
	if _audio_player != null:
		if _audio_player.playing:
			_audio_player.stop()
		_audio_player.stream = null
	if _film_atlas != null:
		_film_atlas.atlas = null
		_film_atlas = null
	if _anim_atlas != null:
		_anim_atlas.atlas = null
		_anim_atlas = null
	_anim_sheet = null
	if _bg_tex != null:
		_bg_tex.texture = null
	_loaded_sheets.clear()


# ==============================================================================
# MODE B: 5-SLIDE FALLBACK (IF FILM ASSETS ARE ABSENT)
# ==============================================================================

func _start_slide_mode() -> void:
	if _film_skip_sprite != null:
		_film_skip_sprite.visible = false
	_film_skip_btn.visible = false
	_slide_chrome_root.visible = true
	_scenes = CaseDeck.get_prologue()
	_slide_index = 0
	if _scenes.is_empty():
		prologue_finished.emit(_standalone_replay)
		return
	_show_slide(0, false)


func _show_slide(idx: int, animated: bool) -> void:
	if idx < 0 or idx >= _scenes.size():
		_finish_prologue()
		return

	if not animated:
		_apply_slide_content(_scenes[idx], idx)
		_fade_rect.modulate.a = 1.0
		var tw_in: Tween = create_tween()
		tw_in.tween_property(_fade_rect, "modulate:a", 0.0, 0.28)
		return

	_transitioning = true
	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.18)
	tw.tween_callback(_apply_slide_content.bind(_scenes[idx], idx))
	tw.tween_property(_fade_rect, "modulate:a", 0.0, 0.22)
	tw.tween_callback(func() -> void: _transitioning = false)


func _apply_slide_content(scene_data: Dictionary, idx: int) -> void:
	var sid: String = str(scene_data.get("id", "p1_water_crisis"))
	var spath: String = str(scene_data.get("sprite_path", ""))
	var era: String = str(scene_data.get("era_label", "AÑO 2094"))
	var title: String = str(scene_data.get("title", "SUBSUELO B"))
	var body: String = str(scene_data.get("text", ""))
	var mood: String = str(scene_data.get("mood", "cold_basement"))

	_era_lbl.text = era
	_slide_count_lbl.text = "%d / %d" % [idx + 1, _scenes.size()]
	_title_lbl.text = title
	_body_lbl.text = body
	_next_btn.text = "BAJAR AL SUBSUELO B ▶" if (idx >= _scenes.size() - 1) else "SIGUIENTE ▶"

	var badge_col: Color = ThemeUI.TUNGSTEN_AMBER
	if mood == "warm_propaganda":
		badge_col = ThemeUI.PROPAGANDA_ROSE if sid == "p2_unification_rosy" else ThemeUI.TUNGSTEN_AMBER
	elif mood == "cold_basement":
		badge_col = ThemeUI.CLEAR_ZONE_BLUE
	ThemeUI.style_panel(_era_badge_panel, ThemeUI.ABYSSAL_INK, badge_col, 1, 5, 2)
	_era_lbl.add_theme_color_override("font_color", badge_col)

	_is_two_frame = false
	_anim_sheet = null
	_anim_atlas = null
	_anim_timer = 0.0
	_anim_frame = 0

	var loaded: Texture2D = ArtGen.load_sprite_from_paths([spath])
	if loaded != null:
		if loaded.get_width() >= 960 and loaded.get_height() >= 270:
			_anim_sheet = loaded
			_anim_atlas = AtlasTexture.new()
			_anim_atlas.atlas = _anim_sheet
			_anim_atlas.region = Rect2(0.0, 0.0, float(FRAME_W), float(FRAME_H))
			_bg_tex.texture = _anim_atlas
			_is_two_frame = true
		else:
			_bg_tex.texture = loaded
	else:
		_bg_tex.texture = ArtGen.create_prologue_frame(sid)

	AudioFoley.play_paper()


func _finish_prologue() -> void:
	if _transitioning:
		return
	_transitioning = true
	_playing_film = false
	var replay_flag: bool = _standalone_replay
	var tw: Tween = create_tween()
	tw.tween_property(_fade_rect, "modulate:a", 1.0, 0.22)
	tw.tween_callback(func() -> void:
		_release_film_resources()
		_transitioning = false
		prologue_finished.emit(replay_flag)
	)
