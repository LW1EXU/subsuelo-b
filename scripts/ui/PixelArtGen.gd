class_name PixelArtGen
extends RefCounted
## Procedural medium-resolution shaded pixel-art generator (MIT).
## Generates crisp, dithered, warm-lamp-lit ImageTextures for Proyecto Archivo:
## - Title screen basement banner
## - Subsuelo B delivery counter & shaded visitor portraits (chute, supervisor, elite, resistance)
## - Torn sepia photograph for w1_c03_foto_cuenca
## - Tileable walnut wooden desk surface
## - Bureaucratic ink seals

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()

# Ordered 4x4 Bayer dithering matrix normalized to [0..1)
const BAYER_4X4: Array[int] = [
	0, 8, 2, 10,
	12, 4, 14, 6,
	3, 11, 1, 9,
	15, 7, 13, 5
]


static func create_title_banner() -> ImageTexture:
	if _cache.has("title_banner"):
		return _cache["title_banner"] as ImageTexture

	var w: int = 240
	var h: int = 104
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)

	var lamp_pos: Vector2 = Vector2(120.0, 14.0)

	# 1. Damp underground brick wall with overhead tungsten cone & Bayer dithering
	for y in range(h):
		for x in range(w):
			var brick_row: int = y / 6
			var brick_offset: int = (brick_row % 2) * 7
			var bx: int = (x + brick_offset) % 14
			var by: int = y % 6
			var is_mortar: bool = (bx == 0 or by == 0)

			var h_val: float = _hash(x / 14 + brick_row * 31, brick_row * 17)
			var base: Color = Color(0.11, 0.12, 0.115)
			if is_mortar:
				base = Color(0.06, 0.065, 0.062)
			else:
				var tone_var: float = (h_val - 0.5) * 0.045
				base = Color(0.14 + tone_var, 0.145 + tone_var, 0.135 + tone_var)
				# Subtle top bevel & bottom shadow on each brick
				if by == 1:
					base = base.lightened(0.08)
				elif by == 5:
					base = base.darkened(0.14)

			# Damp vertical water stain streaks on left/right walls
			var damp: float = sin(float(x) * 0.11) * cos(float(y) * 0.05)
			if damp > 0.55 and y > 18:
				base = base.darkened(0.18)

			var lit: Color = _apply_lamp_light(base, Vector2(float(x), float(y)), lamp_pos, 118.0, x, y)
			img.set_pixel(x, y, lit)

	# 2. High barred basement rain vent (top-left & top-right)
	_draw_rain_vent(img, 14, 10, 44, 22)
	_draw_rain_vent(img, 182, 10, 44, 22)

	# 3. Concrete wall emblem: Cinco Anillos (○○○○○) etched behind desk
	var ring_col: Color = Color(0.32, 0.29, 0.23, 0.85)
	var ring_shadow: Color = Color(0.08, 0.08, 0.07, 0.9)
	for r_idx in range(5):
		var cx: int = 88 + r_idx * 16
		var cy: int = 34 + (r_idx % 2) * 5
		_draw_circle_outline(img, cx + 1, cy + 1, 7, ring_shadow)
		_draw_circle_outline(img, cx, cy, 7, ring_col)

	# 4. Left & right riveted metal filing cabinets with beveled drawers
	_draw_filing_cabinet(img, 8, 36, 46, 68, lamp_pos)
	_draw_filing_cabinet(img, 186, 36, 46, 68, lamp_pos)

	# 5. Hanging industrial lamp cage & warm glowing filament
	_fill_rect(img, 119, 0, 2, 10, Color(0.18, 0.18, 0.17))
	_fill_rect(img, 112, 10, 16, 4, Color(0.24, 0.22, 0.19))
	_fill_rect(img, 114, 9, 12, 1, Color(0.42, 0.38, 0.30))
	_fill_rect(img, 116, 14, 8, 4, Color(1.0, 0.92, 0.68))
	_fill_rect(img, 118, 15, 4, 2, Color(1.0, 0.98, 0.90))

	# 6. Archivist silhouette & shoulders seated behind wooden desk
	_draw_ellipse(img, 120, 56, 10, 12, Color(0.07, 0.07, 0.065), lamp_pos, true)
	# Warm rim light along top of head & shoulders
	_draw_ellipse(img, 120, 74, 24, 14, Color(0.09, 0.095, 0.09), lamp_pos, true)
	# Rim highlight on top of head
	for rx in range(113, 128):
		_blend_pixel(img, rx, 45, Color(0.86, 0.68, 0.36, 0.65))
	for rx in range(100, 140):
		var dy: int = int(abs(float(rx - 120)) * 0.25)
		_blend_pixel(img, rx, 62 + dy, Color(0.76, 0.58, 0.30, 0.50))

	# 7. Foreground oak archive desk with stacks of folders & glowing lamp pool
	for y in range(74, h):
		for x in range(44, 196):
			var grain: float = _hash(x / 3, y) * 0.06
			var wood: Color = Color(0.22 + grain, 0.15 + grain * 0.6, 0.10 + grain * 0.4)
			if y == 74:
				wood = wood.lightened(0.32)
			elif y == 75:
				wood = wood.lightened(0.15)
			elif y > 82:
				wood = wood.darkened(0.24)
			var lit_w: Color = _apply_lamp_light(wood, Vector2(float(x), float(y)), lamp_pos, 110.0, x, y)
			img.set_pixel(x, y, lit_w)

	# Archival paper stack & rubber stamps on desk
	_draw_shaded_box(img, 62, 66, 24, 10, Color(0.76, 0.71, 0.59), lamp_pos)
	_draw_shaded_box(img, 152, 64, 26, 12, Color(0.68, 0.63, 0.52), lamp_pos)
	# Open parchment sheet under lamp light
	_draw_shaded_box(img, 106, 77, 28, 13, Color(0.92, 0.87, 0.74), lamp_pos)
	# Tiny red & green stamp handles
	_fill_rect(img, 94, 76, 5, 6, Color(0.18, 0.48, 0.26))
	_fill_rect(img, 141, 76, 5, 6, Color(0.62, 0.18, 0.17))

	# Subtle dark border frame
	_draw_rect_outline(img, 0, 0, w, h, Color(0.03, 0.032, 0.03))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["title_banner"] = tex
	return tex


static func create_booth_scene(visitor_type: String) -> ImageTexture:
	var key: String = "booth_" + visitor_type.to_lower().strip_edges()
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var w: int = 176
	var h: int = 92
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var lamp_pos: Vector2 = Vector2(92.0, 10.0)

	# 1. Basement delivery room brick & concrete background
	for y in range(h):
		for x in range(w):
			var row: int = y / 6
			var off: int = (row % 2) * 6
			var bx: int = (x + off) % 12
			var by: int = y % 6
			var col: Color
			if y < 66:
				if bx == 0 or by == 0:
					col = Color(0.07, 0.075, 0.072)
				else:
					var n: float = (_hash(x / 12 + row * 19, row * 7) - 0.5) * 0.04
					col = Color(0.145 + n, 0.152 + n, 0.142 + n)
					if by == 1:
						col = col.lightened(0.07)
					elif by == 5:
						col = col.darkened(0.12)
			else:
				# Metal counter apron & shadow below counter
				col = Color(0.10, 0.105, 0.10)
			img.set_pixel(x, y, _apply_lamp_light(col, Vector2(float(x), float(y)), lamp_pos, 96.0, x, y))

	# 2. Barred basement vent with rain streaks on upper right
	_draw_rain_vent(img, 126, 8, 40, 20)

	# 3. Brass pneumatic dispatch tube on left wall
	for y in range(0, 64):
		for x in range(10, 26):
			var cyl: float = 1.0 - abs(float(x - 17)) / 9.0
			var brass: Color = Color(0.24 + cyl * 0.22, 0.21 + cyl * 0.18, 0.14 + cyl * 0.10)
			if x == 10 or x == 25:
				brass = Color(0.06, 0.06, 0.05)
			elif y % 16 == 0:
				brass = brass.darkened(0.30)
			elif y % 16 == 1:
				brass = brass.lightened(0.18)
			img.set_pixel(x, y, _apply_lamp_light(brass, Vector2(float(x), float(y)), lamp_pos, 96.0, x, y))

	# 4. Hanging lamp fixture at top center
	_fill_rect(img, 91, 0, 2, 7, Color(0.16, 0.16, 0.15))
	_fill_rect(img, 84, 7, 16, 3, Color(0.26, 0.24, 0.20))
	_fill_rect(img, 88, 10, 8, 3, Color(1.0, 0.90, 0.62))

	# 5. Distinct shaded character or archive crate subject!
	match visitor_type.to_lower().strip_edges():
		"supervisor":
			_draw_portrait_supervisor(img, 88, 44, lamp_pos)
		"elite":
			_draw_portrait_elite(img, 88, 44, lamp_pos)
		"resistance":
			_draw_portrait_resistance(img, 88, 44, lamp_pos)
		_:
			_draw_subject_chute_crate(img, 88, 52, lamp_pos)

	# 6. Heavy concrete/steel delivery counter across bottom (y = 68..91)
	for y in range(68, h):
		for x in range(w):
			var c_col: Color = Color(0.19, 0.20, 0.19)
			if y == 68:
				c_col = Color(0.46, 0.43, 0.35) # lit metal lip
			elif y == 69:
				c_col = Color(0.30, 0.29, 0.25)
			elif y >= 76:
				c_col = Color(0.11, 0.115, 0.11)
				if y == 76:
					c_col = Color(0.05, 0.055, 0.05) # hard drop shadow under lip
			var grain: float = (_hash(x, y) - 0.5) * 0.025
			c_col = Color(c_col.r + grain, c_col.g + grain, c_col.b + grain)
			img.set_pixel(x, y, _apply_lamp_light(c_col, Vector2(float(x), float(y)), lamp_pos, 105.0, x, y))

	# Small service window frame border
	_draw_rect_outline(img, 0, 0, w, h, Color(0.03, 0.032, 0.03))
	_draw_rect_outline(img, 1, 1, w - 2, h - 2, Color(0.24, 0.24, 0.21))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func create_photo_cuenca() -> ImageTexture:
	if _cache.has("photo_cuenca"):
		return _cache["photo_cuenca"] as ImageTexture

	var w: int = 164
	var h: int = 86
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Torn edge profile along left side (jagged paper tear)
	var tear_x: PackedInt32Array = PackedInt32Array()
	tear_x.resize(h)
	for y in range(h):
		var jag: int = 6 + int(sin(float(y) * 0.34) * 4.0) + int(_hash(y, 13) * 6.0)
		if y > 54:
			jag += int(float(y - 54) * 0.45) # larger torn lower-left corner
		tear_x[y] = clampi(jag, 3, 28)

	# 1. Vintage sepia photo surface with silver-halide sky & water dam
	for y in range(h):
		var left_edge: int = tear_x[y]
		for x in range(left_edge, w):
			var is_border: bool = (y < 4 or y >= h - 4 or x >= w - 4 or x < left_edge + 2)
			var col: Color
			if is_border:
				# Cream vintage bromide edge (rougher along torn edge)
				var paper_v: float = (_hash(x, y) - 0.5) * 0.05
				col = Color(0.84 + paper_v, 0.78 + paper_v, 0.66 + paper_v)
				if x == left_edge:
					col = Color(0.92, 0.88, 0.78) # fibrous white paper tear
			else:
				var grain: float = (_hash(x, y) - 0.5) * 0.07
				var bayer: float = _bayer(x, y) * 0.04
				if y < 32:
					# Overcast sepia sky
					var sky_t: float = float(y) / 32.0
					col = Color(0.68 - sky_t * 0.14 + grain, 0.60 - sky_t * 0.13 + grain, 0.47 - sky_t * 0.10 + grain)
				elif y < 56:
					# Concrete hydroelectric dam & sluice gates
					var sluice: bool = ((x % 18) >= 6 and (x % 18) <= 13 and y > 38)
					if sluice:
						col = Color(0.24 + grain, 0.20 + grain, 0.16 + grain)
						# White foam falling water
						if ((x + y) % 3 == 0) and y > 44:
							col = Color(0.72, 0.66, 0.54)
					else:
						col = Color(0.46 + bayer + grain, 0.40 + bayer + grain, 0.31 + grain)
						if y == 32 or y == 33:
							col = col.lightened(0.12)
				else:
					# Wet concrete plaza / foreground terrace
					var floor_t: float = float(y - 56) / 30.0
					col = Color(0.36 - floor_t * 0.10 + grain, 0.30 - floor_t * 0.09 + grain, 0.23 - floor_t * 0.07 + grain)
			img.set_pixel(x, y, col)

	# 2. Five-ring celebratory banner strung across top-right of dam
	_fill_rect(img, 76, 14, 72, 12, Color(0.78, 0.72, 0.60))
	_draw_rect_outline(img, 76, 14, 72, 12, Color(0.32, 0.27, 0.20))
	for r in range(5):
		_draw_circle_outline(img, 88 + r * 12, 20, 3, Color(0.24, 0.19, 0.14))

	# 3. Left margin behind wire fence (masked peripheral workers & officer visor!)
	# Chain-link wire fence posts on left-mid
	for fy in range(34, 78):
		if fy % 2 == 0:
			for fx in range(18, 62, 4):
				if fx > tear_x[fy] + 2:
					_blend_pixel(img, fx + (fy % 4) / 2, fy, Color(0.18, 0.14, 0.10, 0.75))
	# Three silhouetted masked workers behind fence
	for w_idx in range(3):
		var wx: int = 28 + w_idx * 12
		var wy: int = 56 + (w_idx % 2) * 2
		if wx > tear_x[wy] + 4:
			_draw_ellipse(img, wx, wy - 7, 3, 4, Color(0.26, 0.21, 0.16), Vector2(110.0, 20.0), false)
			# Respirator mask across lower face
			_fill_rect(img, wx - 2, wy - 6, 5, 2, Color(0.68, 0.62, 0.50))
			_draw_ellipse(img, wx, wy + 5, 5, 9, Color(0.20, 0.16, 0.12), Vector2(110.0, 20.0), false)

	# Officer in peaked Guardia cap (Cnel. Solís) standing near fence
	_fill_rect(img, 61, 40, 10, 3, Color(0.16, 0.13, 0.10)) # visor cap
	_draw_ellipse(img, 66, 46, 4, 4, Color(0.56, 0.48, 0.37), Vector2(110.0, 20.0), false)
	_fill_rect(img, 60, 51, 13, 24, Color(0.22, 0.18, 0.14))
	_fill_rect(img, 62, 54, 9, 2, Color(0.66, 0.58, 0.44)) # medal ribbon

	# 4. Foreground right: two white-suited Zonas Claras officials toasting with crystal water glasses
	var officials_x: Array[int] = [102, 132]
	for ox in officials_x:
		# Head & dark combed hair
		_draw_ellipse(img, ox, 44, 5, 6, Color(0.66, 0.58, 0.46), Vector2(120.0, 16.0), false)
		_fill_rect(img, ox - 5, 38, 10, 3, Color(0.24, 0.19, 0.14))
		# Crisp white patrician suit with lapel shading
		_draw_ellipse(img, ox, 66, 12, 16, Color(0.84, 0.79, 0.68), Vector2(120.0, 16.0), false)
		_fill_rect(img, ox - 2, 52, 4, 14, Color(0.30, 0.25, 0.19)) # dark tie
		_fill_rect(img, ox - 10, 58, 4, 18, Color(0.70, 0.64, 0.53)) # coat shadow

	# Raised crystal water glasses clinking between them
	_fill_rect(img, 114, 51, 3, 6, Color(0.94, 0.90, 0.80))
	_fill_rect(img, 118, 50, 3, 6, Color(0.94, 0.90, 0.80))
	img.set_pixel(116, 49, Color(1.0, 0.96, 0.86)) # sparkle glint

	# 5. Subtle sepia corner vignette & crease line
	for y in range(h):
		for x in range(tear_x[y], w):
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.1:
				continue
			# Diagonal vintage crease
			if abs((x - 90) + (y - 30)) <= 1:
				c = c.lightened(0.08)
			var dx: float = (float(x) / float(w) - 0.5) * 2.0
			var dy: float = (float(y) / float(h) - 0.5) * 2.0
			var vig: float = clampf((dx * dx + dy * dy) * 0.22, 0.0, 0.35)
			img.set_pixel(x, y, c.darkened(vig))

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["photo_cuenca"] = tex
	return tex


static func create_wood_desk_texture() -> ImageTexture:
	if _cache.has("wood_desk"):
		return _cache["wood_desk"] as ImageTexture

	var w: int = 64
	var h: int = 64
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)

	for y in range(h):
		var plank_y: int = y % 16
		var plank_id: int = y / 16
		var plank_shift: float = (_hash(plank_id, 91) - 0.5) * 0.03
		for x in range(w):
			var wave: float = sin(float(x) * 0.14 + float(plank_id) * 2.1 + sin(float(y) * 0.35) * 0.8)
			var grain: float = wave * 0.022 + (_hash(x / 2, y) - 0.5) * 0.018
			var r: float = 0.175 + plank_shift + grain
			var g: float = 0.125 + plank_shift * 0.7 + grain * 0.75
			var b: float = 0.088 + plank_shift * 0.5 + grain * 0.55

			var col: Color = Color(r, g, b)
			# Plank groove & warm beveled top edge
			if plank_y == 0:
				col = col.darkened(0.45)
			elif plank_y == 1:
				col = col.lightened(0.10)
			elif plank_y == 15:
				col = col.darkened(0.20)

			# Subtle vertical board join staggered per plank
			var join_x: int = (plank_id * 23 + 11) % w
			if x == join_x:
				col = col.darkened(0.32)

			img.set_pixel(x, y, col)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["wood_desk"] = tex
	return tex


static func create_seal_icon(seal_symbol: String) -> ImageTexture:
	var key: String = "seal_" + seal_symbol
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var s: int = 38
	var img: Image = Image.create(s, s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var is_five_rings: bool = seal_symbol.contains("○") and not seal_symbol.contains("≡")
	var is_three_bars: bool = seal_symbol.contains("≡") and not seal_symbol.contains("○")

	var ink: Color = Color(0.22, 0.28, 0.36, 0.92) # Mancomunidad slate blue ink
	if is_three_bars:
		ink = Color(0.44, 0.24, 0.16, 0.92) # Pre-2068 ochre-brown regional ink
	elif not is_five_rings:
		ink = Color(0.42, 0.32, 0.14, 0.92) # Reserve amber-olive ink

	# Outer stamped double ring with vintage ink roughness
	_draw_circle_outline(img, 19, 19, 17, ink)
	_draw_circle_outline(img, 19, 19, 14, ink)

	if is_five_rings:
		# Cinco Anillos (○○○○○) in Olympic-like 3-over-2 archival formation
		_draw_circle_outline(img, 12, 16, 4, ink)
		_draw_circle_outline(img, 19, 16, 4, ink)
		_draw_circle_outline(img, 26, 16, 4, ink)
		_draw_circle_outline(img, 15, 22, 4, ink)
		_draw_circle_outline(img, 23, 22, 4, ink)
	elif is_three_bars:
		# Tres Barras territoriales (≡ ≡ ≡)
		_fill_rect(img, 9, 12, 20, 3, ink)
		_fill_rect(img, 9, 18, 20, 3, ink)
		_fill_rect(img, 9, 24, 20, 3, ink)
	else:
		# Contramarca de Custodia y Reserva (≡/○)
		_fill_rect(img, 9, 14, 8, 2, ink)
		_fill_rect(img, 9, 18, 8, 2, ink)
		_fill_rect(img, 9, 22, 8, 2, ink)
		_draw_circle_outline(img, 24, 19, 5, ink)

	# Stamp wear: slight ink speckle dropout so it feels hand-stamped
	for y in range(s):
		for x in range(s):
			var c: Color = img.get_pixel(x, y)
			if c.a > 0.1 and _hash(x * 3, y * 5) > 0.88:
				c.a *= 0.45
				img.set_pixel(x, y, c)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


# --- Shaded Character & Prop Painters ---

static func _draw_subject_chute_crate(img: Image, cx: int, cy: int, lamp_pos: Vector2) -> void:
	# Drop shadow on counter
	_fill_rect(img, cx - 28, cy + 12, 58, 6, Color(0.04, 0.045, 0.042))
	# Heavy riveted cardboard/metal archive crate with 3D top face
	_draw_shaded_box(img, cx - 26, cy - 10, 52, 24, Color(0.36, 0.30, 0.22), lamp_pos)
	# Top lid with brighter warm highlight
	_draw_shaded_box(img, cx - 28, cy - 15, 56, 6, Color(0.45, 0.38, 0.28), lamp_pos)
	# Corner steel reinforcements
	_fill_rect(img, cx - 26, cy - 10, 4, 24, Color(0.24, 0.25, 0.24))
	_fill_rect(img, cx + 22, cy - 10, 4, 24, Color(0.18, 0.19, 0.18))
	# Manila dossiers & red tag sticking out of crate
	_draw_shaded_box(img, cx - 16, cy - 23, 18, 9, Color(0.84, 0.78, 0.64), lamp_pos)
	_draw_shaded_box(img, cx + 1, cy - 21, 15, 7, Color(0.76, 0.70, 0.56), lamp_pos)
	_fill_rect(img, cx + 4, cy - 19, 6, 2, Color(0.66, 0.20, 0.18))
	# Label plate on front of crate ("SUBSUELO B")
	_fill_rect(img, cx - 12, cy - 3, 24, 9, Color(0.82, 0.78, 0.68))
	_fill_rect(img, cx - 10, cy - 1, 20, 2, Color(0.22, 0.20, 0.18))
	_fill_rect(img, cx - 8, cy + 3, 14, 1, Color(0.36, 0.32, 0.28))


static func _draw_portrait_supervisor(img: Image, cx: int, cy: int, lamp_pos: Vector2) -> void:
	# Comisaria Clara Lindqvist: dark-navy high-collar Ministry uniform, platinum hair bun, stern gaze, white gloves
	# Hair bun behind head
	_draw_ellipse(img, cx, cy - 21, 7, 5, Color(0.70, 0.68, 0.62), lamp_pos, true)
	# Shoulders & structured dark navy uniform coat
	_draw_ellipse(img, cx, cy + 20, 25, 19, Color(0.12, 0.15, 0.20), lamp_pos, true)
	# Crisp high military collar & silver lapels
	_fill_rect(img, cx - 7, cy + 1, 14, 7, Color(0.16, 0.20, 0.27))
	_fill_rect(img, cx - 8, cy + 2, 2, 16, Color(0.24, 0.29, 0.36))
	_fill_rect(img, cx + 6, cy + 2, 2, 16, Color(0.19, 0.23, 0.30))
	# Silver 5-ring lapel pin on right chest
	_fill_rect(img, cx + 9, cy + 11, 6, 3, Color(0.80, 0.82, 0.85))
	# Pale shaded neck
	_fill_rect(img, cx - 4, cy - 3, 8, 6, Color(0.72, 0.62, 0.54))
	# Sculpted face with side lighting
	_draw_ellipse(img, cx, cy - 11, 9, 11, Color(0.84, 0.75, 0.66), lamp_pos, true)
	# Sleek platinum parted hair framing forehead
	_draw_ellipse(img, cx, cy - 18, 10, 5, Color(0.78, 0.76, 0.70), lamp_pos, true)
	_fill_rect(img, cx - 9, cy - 17, 3, 9, Color(0.68, 0.66, 0.60))
	_fill_rect(img, cx + 6, cy - 17, 3, 9, Color(0.60, 0.58, 0.52))
	# Stern eyebrows, cold grey-blue eyes, sharp nose shadow & thin mouth
	_fill_rect(img, cx - 6, cy - 13, 4, 1, Color(0.32, 0.30, 0.28))
	_fill_rect(img, cx + 2, cy - 13, 4, 1, Color(0.32, 0.30, 0.28))
	_fill_rect(img, cx - 5, cy - 11, 2, 2, Color(0.20, 0.28, 0.35))
	_fill_rect(img, cx + 3, cy - 11, 2, 2, Color(0.20, 0.28, 0.35))
	_fill_rect(img, cx, cy - 10, 1, 4, Color(0.64, 0.54, 0.46))
	_fill_rect(img, cx - 3, cy - 4, 6, 1, Color(0.48, 0.32, 0.30))
	# Crisp white gloved hand resting on counter with folder
	_draw_shaded_box(img, cx + 10, cy + 17, 14, 7, Color(0.90, 0.90, 0.88), lamp_pos)


static func _draw_portrait_elite(img: Image, cx: int, cy: int, lamp_pos: Vector2) -> void:
	# Emisario de la Casa Vance-Keller: tailored pearl-grey overcoat, silk scarf, spectacles, wax-sealed bribe envelope
	# Broad tailored pearl-grey coat
	_draw_ellipse(img, cx, cy + 20, 27, 20, Color(0.48, 0.49, 0.50), lamp_pos, true)
	# Dark burgundy silk cravat/scarf & crisp white shirt collar
	_fill_rect(img, cx - 6, cy + 2, 12, 14, Color(0.36, 0.14, 0.16))
	_fill_rect(img, cx - 7, cy + 1, 3, 5, Color(0.86, 0.86, 0.84))
	_fill_rect(img, cx + 4, cy + 1, 3, 5, Color(0.82, 0.82, 0.80))
	# Neck & face
	_fill_rect(img, cx - 4, cy - 3, 8, 5, Color(0.68, 0.56, 0.47))
	_draw_ellipse(img, cx, cy - 11, 9, 11, Color(0.80, 0.69, 0.59), lamp_pos, true)
	# Sleek dark combed hair with silver temples
	_draw_ellipse(img, cx, cy - 18, 10, 5, Color(0.18, 0.18, 0.19), lamp_pos, true)
	_fill_rect(img, cx - 9, cy - 16, 2, 5, Color(0.55, 0.56, 0.58))
	_fill_rect(img, cx + 7, cy - 16, 2, 5, Color(0.50, 0.51, 0.53))
	# Rectangular spectacles with tungsten glint
	_draw_rect_outline(img, cx - 7, cy - 13, 6, 4, Color(0.16, 0.16, 0.18))
	_draw_rect_outline(img, cx + 1, cy - 13, 6, 4, Color(0.16, 0.16, 0.18))
	_fill_rect(img, cx - 1, cy - 12, 2, 1, Color(0.16, 0.16, 0.18))
	_fill_rect(img, cx - 6, cy - 12, 4, 2, Color(0.86, 0.84, 0.74))
	_fill_rect(img, cx + 2, cy - 12, 4, 2, Color(0.82, 0.80, 0.70))
	img.set_pixel(cx - 5, cy - 12, Color(1.0, 0.96, 0.86))
	# Subtle knowing smirk
	_fill_rect(img, cx - 3, cy - 5, 6, 1, Color(0.45, 0.32, 0.28))
	img.set_pixel(cx + 3, cy - 6, Color(0.45, 0.32, 0.28))
	# Cream wax-sealed bribe envelope resting on counter!
	_draw_shaded_box(img, cx - 28, cy + 16, 22, 9, Color(0.92, 0.87, 0.74), lamp_pos)
	_fill_rect(img, cx - 19, cy + 19, 4, 4, Color(0.68, 0.15, 0.14))


static func _draw_portrait_resistance(img: Image, cx: int, cy: int, lamp_pos: Vector2) -> void:
	# Lía Navarro (Memoria Viva): weathered olive-rust jacket, damp smog scarf, windswept dark hair, determined warm gaze
	# Windswept dark hair back volume
	_draw_ellipse(img, cx, cy - 11, 13, 13, Color(0.14, 0.11, 0.10), lamp_pos, true)
	# Weathered olive-rust peripheral worker jacket
	_draw_ellipse(img, cx, cy + 20, 24, 19, Color(0.32, 0.26, 0.19), lamp_pos, true)
	# Turned-up jacket collar & patched shoulder strap
	_fill_rect(img, cx - 13, cy + 2, 4, 10, Color(0.40, 0.31, 0.22))
	_fill_rect(img, cx + 9, cy + 2, 4, 10, Color(0.35, 0.27, 0.19))
	# Damp teal-grey smog respirator scarf wrapped around neck
	_draw_shaded_box(img, cx - 10, cy - 1, 20, 8, Color(0.22, 0.34, 0.34), lamp_pos)
	_fill_rect(img, cx - 8, cy + 2, 16, 2, Color(0.16, 0.25, 0.26))
	# Warm olive-tan face lit by desk lamp
	_draw_ellipse(img, cx, cy - 11, 8, 10, Color(0.76, 0.61, 0.49), lamp_pos, true)
	# Dark windswept bangs across forehead
	_fill_rect(img, cx - 9, cy - 20, 18, 4, Color(0.15, 0.12, 0.10))
	_fill_rect(img, cx - 8, cy - 16, 5, 3, Color(0.15, 0.12, 0.10))
	_fill_rect(img, cx + 4, cy - 16, 4, 2, Color(0.15, 0.12, 0.10))
	# Expressive determined eyes & brows
	_fill_rect(img, cx - 6, cy - 13, 4, 1, Color(0.14, 0.10, 0.08))
	_fill_rect(img, cx + 2, cy - 13, 4, 1, Color(0.14, 0.10, 0.08))
	_fill_rect(img, cx - 5, cy - 11, 2, 2, Color(0.12, 0.09, 0.07))
	_fill_rect(img, cx + 3, cy - 11, 2, 2, Color(0.12, 0.09, 0.07))
	img.set_pixel(cx - 5, cy - 11, Color(0.90, 0.85, 0.74))
	img.set_pixel(cx + 3, cy - 11, Color(0.90, 0.85, 0.74))
	_fill_rect(img, cx - 3, cy - 5, 6, 1, Color(0.46, 0.28, 0.24))
	# Damp rescued photo folder gripped on counter
	_draw_shaded_box(img, cx + 11, cy + 15, 18, 9, Color(0.76, 0.68, 0.52), lamp_pos)
	_fill_rect(img, cx + 14, cy + 17, 10, 4, Color(0.48, 0.40, 0.30))


# --- Low-Level Shaded Pixel Helpers ---

static func _draw_rain_vent(img: Image, rx: int, ry: int, rw: int, rh: int) -> void:
	for y in range(ry, ry + rh):
		for x in range(rx, rx + rw):
			var grad: float = float(y - ry) / float(maxi(rh, 1))
			var col: Color = Color(0.14 + grad * 0.06, 0.19 + grad * 0.08, 0.24 + grad * 0.10)
			# Diagonal rain streaks outside the basement grating
			if (x + y * 2) % 9 == 0 and _hash(x, y) > 0.35:
				col = col.lightened(0.28)
			img.set_pixel(x, y, col)
	# Heavy iron bars
	for bx in range(rx + 6, rx + rw, 7):
		_fill_rect(img, bx, ry, 2, rh, Color(0.06, 0.065, 0.068))
		_fill_rect(img, bx + 1, ry, 1, rh, Color(0.15, 0.16, 0.17))
	_draw_rect_outline(img, rx, ry, rw, rh, Color(0.05, 0.055, 0.055))
	_fill_rect(img, rx + 1, ry + rh - 2, rw - 2, 2, Color(0.22, 0.25, 0.27))


static func _draw_filing_cabinet(img: Image, rx: int, ry: int, rw: int, rh: int, lamp_pos: Vector2) -> void:
	_draw_shaded_box(img, rx, ry, rw, rh, Color(0.16, 0.18, 0.17), lamp_pos)
	var drawer_h: int = 15
	for d in range(4):
		var dy: int = ry + 3 + d * (drawer_h + 1)
		if dy + drawer_h >= ry + rh:
			break
		_draw_shaded_box(img, rx + 3, dy, rw - 6, drawer_h - 1, Color(0.20, 0.22, 0.21), lamp_pos)
		# Brass index card holder & drawer pull
		_fill_rect(img, rx + rw / 2 - 6, dy + 3, 12, 4, Color(0.60, 0.50, 0.28))
		_fill_rect(img, rx + rw / 2 - 4, dy + 4, 8, 2, Color(0.84, 0.80, 0.68))
		_fill_rect(img, rx + rw / 2 - 5, dy + 9, 10, 2, Color(0.42, 0.38, 0.30))


static func _draw_shaded_box(img: Image, rx: int, ry: int, rw: int, rh: int, base: Color, lamp_pos: Vector2) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(ry, ry + rh):
		if y < 0 or y >= h:
			continue
		for x in range(rx, rx + rw):
			if x < 0 or x >= w:
				continue
			var c: Color = base
			if y == ry:
				c = base.lightened(0.22)
			elif x == rx:
				c = base.lightened(0.08)
			elif y == ry + rh - 1 or x == rx + rw - 1:
				c = base.darkened(0.32)
			else:
				var shade: float = float(y - ry) / float(maxi(rh, 1)) * 0.14
				c = base.darkened(shade)
			img.set_pixel(x, y, _apply_lamp_light(c, Vector2(float(x), float(y)), lamp_pos, 108.0, x, y))


static func _draw_ellipse(
	img: Image,
	cx: int,
	cy: int,
	rx: int,
	ry: int,
	base: Color,
	lamp_pos: Vector2,
	use_lamp: bool
) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(cy - ry, cy + ry + 1):
		if y < 0 or y >= h:
			continue
		for x in range(cx - rx, cx + rx + 1):
			if x < 0 or x >= w:
				continue
			var nx: float = float(x - cx) / float(maxi(rx, 1))
			var ny: float = float(y - cy) / float(maxi(ry, 1))
			var dist_sq: float = nx * nx + ny * ny
			if dist_sq <= 1.0:
				# Spherical directional shading from top-center tungsten lamp
				var nz: float = sqrt(maxf(0.0, 1.0 - dist_sq))
				var light_dir: Vector3 = Vector3(0.12, -0.68, 0.72).normalized()
				var ndotl: float = clampf(nx * light_dir.x + ny * light_dir.y + nz * light_dir.z, 0.0, 1.0)
				var dither: float = (_bayer(x, y) - 0.5) * 0.08
				var factor: float = clampf(0.55 + ndotl * 0.55 + dither, 0.42, 1.18)
				var shaded: Color = Color(
					clampf(base.r * factor, 0.0, 1.0),
					clampf(base.g * factor, 0.0, 1.0),
					clampf(base.b * factor, 0.0, 1.0),
					1.0
				)
				if use_lamp:
					shaded = _apply_lamp_light(shaded, Vector2(float(x), float(y)), lamp_pos, 108.0, x, y)
				img.set_pixel(x, y, shaded)


static func _apply_lamp_light(base: Color, pos: Vector2, lamp_pos: Vector2, radius: float, x: int, y: int) -> Color:
	var d: float = pos.distance_to(lamp_pos) / maxf(radius, 1.0)
	var falloff: float = clampf(1.0 - d * d * 0.72, 0.28, 1.0)
	var bayer: float = (_bayer(x, y) - 0.5) * 0.045
	var intensity: float = clampf(falloff + bayer, 0.24, 1.12)
	var warm_boost: float = clampf((1.0 - d) * 0.16, 0.0, 0.16)
	return Color(
		clampf(base.r * intensity + warm_boost * 0.95, 0.0, 1.0),
		clampf(base.g * intensity + warm_boost * 0.72, 0.0, 1.0),
		clampf(base.b * intensity + warm_boost * 0.34, 0.0, 1.0),
		base.a
	)


static func _fill_rect(img: Image, rx: int, ry: int, rw: int, rh: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(ry, ry + rh):
		if y < 0 or y >= h:
			continue
		for x in range(rx, rx + rw):
			if x < 0 or x >= w:
				continue
			img.set_pixel(x, y, col)


static func _draw_rect_outline(img: Image, rx: int, ry: int, rw: int, rh: int, col: Color) -> void:
	_fill_rect(img, rx, ry, rw, 1, col)
	_fill_rect(img, rx, ry + rh - 1, rw, 1, col)
	_fill_rect(img, rx, ry, 1, rh, col)
	_fill_rect(img, rx + rw - 1, ry, 1, rh, col)


static func _draw_circle_outline(img: Image, cx: int, cy: int, radius: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var steps: int = maxi(24, radius * 8)
	for i in range(steps):
		var a: float = TAU * float(i) / float(steps)
		var px: int = cx + int(round(cos(a) * float(radius)))
		var py: int = cy + int(round(sin(a) * float(radius)))
		if px >= 0 and px < w and py >= 0 and py < h:
			_blend_pixel(img, px, py, col)


static func _blend_pixel(img: Image, x: int, y: int, src: Color) -> void:
	if x < 0 or x >= img.get_width() or y < 0 or y >= img.get_height():
		return
	var dst: Color = img.get_pixel(x, y)
	var a: float = src.a
	var out: Color = Color(
		dst.r * (1.0 - a) + src.r * a,
		dst.g * (1.0 - a) + src.g * a,
		dst.b * (1.0 - a) + src.b * a,
		maxf(dst.a, a)
	)
	img.set_pixel(x, y, out)


static func _bayer(x: int, y: int) -> float:
	var idx: int = (y & 3) * 4 + (x & 3)
	return float(BAYER_4X4[idx]) / 16.0


static func _hash(x: int, y: int) -> float:
	var n: int = (x * 374761393 + y * 668265263) ^ 0x5bf03635
	n = (n ^ (n >> 13)) * 1274126177
	n = n ^ (n >> 16)
	return float(n & 0xFFFF) / 65535.0
