class_name PixelArtGen
extends RefCounted
## 100% Endesga 32 pixel-art asset loader & procedural fallback generator (MIT).
## Enforces binary alpha (0 or 255), zero #000000 pure black, top-left lighting,
## and 4x4 ordered Bayer dithering for 480x270 integer-scaled pixel perfection.

const T = preload("res://scripts/ui/UITheme.gd")

static var _cache: Dictionary = {}

const BAYER_4X4: Array[int] = [
	0, 8, 2, 10,
	12, 4, 14, 6,
	3, 11, 1, 9,
	15, 7, 13, 5,
]


static func clear_cache() -> void:
	_cache.clear()


static func load_sprite_from_paths(paths: Array) -> Texture2D:
	for raw_p in paths:
		var p: String = str(raw_p)
		if p.is_empty():
			continue
		var cache_key: String = "disk_" + p
		if _cache.has(cache_key):
			return _cache[cache_key] as Texture2D

		if ResourceLoader.exists(p):
			var res: Resource = ResourceLoader.load(p)
			if res is Texture2D:
				_cache[cache_key] = res
				return res as Texture2D

		if FileAccess.file_exists(p):
			var abs_path: String = ProjectSettings.globalize_path(p)
			var img: Image = Image.load_from_file(abs_path)
			if img != null and not img.is_empty():
				var tex: ImageTexture = ImageTexture.create_from_image(img)
				_cache[cache_key] = tex
				return tex
	return null


# ==============================================================================
# 1. TITLE SCREEN BANNER (240x88, 100% Endesga 32)
# ==============================================================================

static func create_title_banner() -> ImageTexture:
	if _cache.has("title_banner"):
		return _cache["title_banner"] as ImageTexture

	var w: int = 240
	var h: int = 88
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var lamp_pos: Vector2 = Vector2(120.0, 12.0)

	# Damp concrete brick wall with ordered Bayer tungsten light cone
	for y in range(h):
		for x in range(w):
			var row: int = y / 6
			var off: int = (row % 2) * 7
			var bx: int = (x + off) % 14
			var by: int = y % 6
			var d: float = Vector2(float(x), float(y)).distance_to(lamp_pos) / 110.0
			var b: float = _bayer(x, y)
			var lit_score: float = (1.0 - d) + (b - 0.5) * 0.22

			var col: Color = T.ABYSSAL_INK
			if bx == 0 or by == 0:
				col = T.ABYSSAL_INK if lit_score < 0.55 else T.MIDNIGHT_SLATE
			else:
				if lit_score > 0.72:
					col = T.GUNMETAL_MID if by == 1 else T.CABINET_INDIGO
				elif lit_score > 0.42:
					col = T.CABINET_INDIGO if by == 1 else T.MIDNIGHT_SLATE
				elif lit_score > 0.22:
					col = T.SUBSUELO_TEAL if ((x / 14 + row) % 3 == 0) else T.MIDNIGHT_SLATE
				else:
					col = T.ABYSSAL_INK
			img.set_pixel(x, y, col)

	# Barred rain vents (left & right)
	_draw_rain_vent(img, 14, 8, 42, 18)
	_draw_rain_vent(img, 184, 8, 42, 18)

	# Etched Cinco Anillos emblem on back wall
	for r_idx in range(5):
		var cx: int = 92 + r_idx * 14
		var cy: int = 30 + (r_idx % 2) * 4
		_draw_circle_outline(img, cx + 1, cy + 1, 6, T.ABYSSAL_INK)
		_draw_circle_outline(img, cx, cy, 6, T.GUNMETAL_MID)

	# Metal filing cabinets on left & right
	_draw_filing_cabinet(img, 8, 30, 44, 58)
	_draw_filing_cabinet(img, 188, 30, 44, 58)

	# Overhead hanging lamp
	_fill_rect(img, 119, 0, 2, 8, T.GUNMETAL_MID)
	_fill_rect(img, 110, 8, 20, 4, T.PINE_SHADOW)
	_fill_rect(img, 112, 7, 16, 1, T.EXHIBIT_GREEN)
	_fill_rect(img, 115, 12, 10, 3, T.TUNGSTEN_AMBER)
	_fill_rect(img, 117, 12, 6, 2, T.LAMP_HIGHLIGHT)

	# Archivist silhouette seated at wooden desk
	_draw_filled_ellipse(img, 120, 49, 9, 10, T.ABYSSAL_INK)
	_draw_filled_ellipse(img, 120, 65, 22, 12, T.ABYSSAL_INK)
	for rx in range(113, 127):
		_put(img, rx, 39, T.TUNGSTEN_AMBER)
	for rx in range(101, 139):
		var dy: int = int(absf(float(rx - 120)) * 0.22)
		_put(img, rx, 54 + dy, T.OCHRE_SAND if rx < 120 else T.WALNUT_MID)

	# Wooden archive desk foreground
	for y in range(64, h):
		for x in range(44, 196):
			var d: float = absf(float(x - 120)) / 78.0
			var b: float = _bayer(x, y)
			var col: Color = T.PLUM_UMBER
			if y == 64:
				col = T.OCHRE_SAND if d < 0.55 else T.WALNUT_MID
			elif y == 65:
				col = T.WALNUT_MID if d < 0.65 else T.MAHOGANY_SHADOW
			elif y < 74:
				col = T.WALNUT_MID if (d + b * 0.35 < 0.65) else T.MAHOGANY_SHADOW
			else:
				col = T.MAHOGANY_SHADOW if (d + b * 0.3 < 0.55) else T.PLUM_UMBER
			img.set_pixel(x, y, col)

	# Stacks of folders, lit archival sheet, green & red stamps
	_draw_box_bevel(img, 60, 57, 24, 9, T.CARDBOARD_TAUPE, T.ARCHIVAL_PAPER, T.PLUM_UMBER)
	_draw_box_bevel(img, 154, 56, 26, 10, T.CARDBOARD_TAUPE, T.OCHRE_SAND, T.PLUM_UMBER)
	_draw_box_bevel(img, 105, 67, 30, 12, T.ARCHIVAL_PAPER, T.SPECULAR_WHITE, T.MAHOGANY_SHADOW)
	_fill_rect(img, 93, 66, 5, 6, T.EXHIBIT_GREEN)
	_fill_rect(img, 94, 64, 3, 2, T.WALNUT_MID)
	_fill_rect(img, 141, 66, 5, 6, T.DESTROY_VERMILION)
	_fill_rect(img, 142, 64, 3, 2, T.WALNUT_MID)

	_draw_rect_outline(img, 0, 0, w, h, T.ABYSSAL_INK)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["title_banner"] = tex
	return tex


# ==============================================================================
# 2. SHADED VISITOR PORTRAITS (64x56, 100% Endesga 32)
# ==============================================================================

static func create_visitor_portrait(visitor_type: String, speaker: String = "") -> Texture2D:
	var vtype: String = visitor_type.to_lower().strip_edges()
	var sp_low: String = speaker.to_lower()
	var sub_key: String = vtype
	if vtype == "supervisor" and sp_low.contains("koss"):
		sub_key = "koss"

	# Check disk sprites from SPRITE_MANIFEST.md first
	var disk_candidates: Array[String] = []
	match sub_key:
		"supervisor":
			disk_candidates = ["res://assets/sprites/portraits/visitor_lindqvist.png"]
		"koss":
			disk_candidates = [
				"res://assets/sprites/portraits/visitor_koss.png",
				"res://assets/sprites/portraits/visitor_lindqvist.png",
			]
		"elite":
			disk_candidates = ["res://assets/sprites/portraits/visitor_elite.png"]
		"resistance":
			disk_candidates = ["res://assets/sprites/portraits/visitor_navarro.png"]
		_:
			disk_candidates = ["res://assets/sprites/portraits/visitor_chute.png"]

	var disk_tex: Texture2D = load_sprite_from_paths(disk_candidates)
	if disk_tex != null:
		return disk_tex

	var cache_key: String = "portrait_" + sub_key
	if _cache.has(cache_key):
		return _cache[cache_key] as ImageTexture

	var w: int = 64
	var h: int = 56
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)

	# Damp steel hatch backdrop with top-left light gradient (Bayer 4x4)
	for y in range(h):
		for x in range(w):
			var t_val: float = (float(x) / float(w) * 0.45 + float(y) / float(h) * 0.55)
			var b: float = _bayer(x, y)
			var col: Color = T.MIDNIGHT_SLATE
			if y >= 46:
				col = T.GUNMETAL_MID if y == 46 else T.ABYSSAL_INK
			elif t_val + (b - 0.5) * 0.25 < 0.38:
				col = T.CABINET_INDIGO
			elif t_val + (b - 0.5) * 0.25 < 0.72:
				col = T.MIDNIGHT_SLATE
			else:
				col = T.ABYSSAL_INK
			img.set_pixel(x, y, col)

	match sub_key:
		"supervisor":
			_paint_portrait_lindqvist(img, 32, 28)
		"koss":
			_paint_portrait_koss(img, 32, 28)
		"elite":
			_paint_portrait_elite(img, 32, 28)
		"resistance":
			_paint_portrait_navarro(img, 32, 28)
		_:
			_paint_portrait_chute(img, 32, 30)

	# Hatch inner frame
	_draw_rect_outline(img, 0, 0, w, h, T.ABYSSAL_INK)
	_draw_rect_outline(img, 1, 1, w - 2, h - 2, T.GUNMETAL_MID)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[cache_key] = tex
	return tex


static func _paint_portrait_chute(img: Image, cx: int, cy: int) -> void:
	# Brass pneumatic tube chute dropping damp archive box
	for y in range(2, 24):
		for x in range(cx - 10, cx + 10):
			var c: Color = T.WALNUT_MID
			if x == cx - 10 or x == cx + 9:
				c = T.PLUM_UMBER
			elif x < cx - 3:
				c = T.OCHRE_SAND
			elif x > cx + 3:
				c = T.MAHOGANY_SHADOW
			_put(img, x, y, c)
	_fill_rect(img, cx - 12, 22, 24, 3, T.STEEL_LIGHT)
	_fill_rect(img, cx - 12, 25, 24, 2, T.ABYSSAL_INK)

	# Archive crate on counter with folders poking out
	_draw_box_bevel(img, cx - 18, cy + 2, 36, 15, T.CARDBOARD_TAUPE, T.OCHRE_SAND, T.PLUM_UMBER)
	_draw_box_bevel(img, cx - 19, cy - 2, 38, 5, T.WALNUT_MID, T.ARCHIVAL_PAPER, T.PLUM_UMBER)
	_fill_rect(img, cx - 12, cy - 8, 12, 6, T.ARCHIVAL_PAPER)
	_fill_rect(img, cx + 1, cy - 6, 10, 4, T.AGED_PARCHMENT_MID)
	_fill_rect(img, cx + 3, cy - 5, 5, 2, T.DESTROY_VERMILION)
	_fill_rect(img, cx - 8, cy + 6, 16, 6, T.ARCHIVAL_PAPER)
	_fill_rect(img, cx - 6, cy + 8, 12, 2, T.PLUM_UMBER)


static func _paint_portrait_lindqvist(img: Image, cx: int, cy: int) -> void:
	# Comisaria Clara Lindqvist: platinum bun, dark slate high collar, stern glasses
	_draw_filled_ellipse(img, cx, cy - 17, 6, 4, T.COLD_SILVER)
	_draw_shaded_ellipse(img, cx, cy + 14, 18, 13, T.CABINET_INDIGO, T.GUNMETAL_MID, T.ABYSSAL_INK)
	_fill_rect(img, cx - 6, cy + 1, 12, 6, T.MIDNIGHT_SLATE)
	_fill_rect(img, cx - 7, cy + 2, 2, 12, T.STEEL_LIGHT)
	_fill_rect(img, cx + 5, cy + 2, 2, 12, T.GUNMETAL_MID)
	_fill_rect(img, cx + 7, cy + 9, 5, 2, T.COLD_SILVER) # 5-ring pin
	# Neck & face
	_fill_rect(img, cx - 3, cy - 2, 6, 4, T.OCHRE_SAND)
	_draw_shaded_ellipse(img, cx, cy - 9, 7, 9, T.AGED_PARCHMENT_MID, T.ARCHIVAL_PAPER, T.CARDBOARD_TAUPE)
	# Platinum hair
	_draw_shaded_ellipse(img, cx, cy - 15, 8, 4, T.COLD_SILVER, T.SPECULAR_WHITE, T.STEEL_LIGHT)
	_fill_rect(img, cx - 7, cy - 14, 2, 7, T.STEEL_LIGHT)
	_fill_rect(img, cx + 5, cy - 14, 2, 7, T.GUNMETAL_MID)
	# Fine rectangular glasses & stern expression
	_draw_rect_outline(img, cx - 6, cy - 11, 5, 3, T.ABYSSAL_INK)
	_draw_rect_outline(img, cx + 1, cy - 11, 5, 3, T.ABYSSAL_INK)
	_put(img, cx - 5, cy - 10, T.GLASS_CYAN)
	_put(img, cx + 2, cy - 10, T.GLASS_CYAN)
	_put(img, cx - 3, cy - 10, T.RESERVE_NAVY)
	_put(img, cx + 4, cy - 10, T.RESERVE_NAVY)
	_fill_rect(img, cx - 2, cy - 4, 5, 1, T.MAHOGANY_SHADOW)


static func _paint_portrait_koss(img: Image, cx: int, cy: int) -> void:
	# Valeria Koss: propaganda rose scarf, dark bob, calculating gaze
	_draw_filled_ellipse(img, cx, cy - 9, 10, 10, T.PLUM_UMBER)
	_draw_shaded_ellipse(img, cx, cy + 14, 18, 13, T.BRUISED_VIOLET, T.PROPAGANDA_ROSE, T.ABYSSAL_INK)
	_fill_rect(img, cx - 7, cy + 1, 14, 5, T.PROPAGANDA_ROSE)
	_fill_rect(img, cx - 5, cy + 2, 10, 2, T.CORAL_FLUSH)
	_draw_shaded_ellipse(img, cx, cy - 9, 7, 8, T.AGED_PARCHMENT_MID, T.ARCHIVAL_PAPER, T.WALNUT_MID)
	_fill_rect(img, cx - 8, cy - 16, 16, 4, T.ABYSSAL_INK)
	_fill_rect(img, cx - 8, cy - 12, 2, 9, T.ABYSSAL_INK)
	_fill_rect(img, cx + 6, cy - 12, 2, 9, T.ABYSSAL_INK)
	_fill_rect(img, cx - 5, cy - 10, 2, 2, T.ABYSSAL_INK)
	_fill_rect(img, cx + 3, cy - 10, 2, 2, T.ABYSSAL_INK)
	_fill_rect(img, cx - 2, cy - 4, 5, 1, T.WAX_CRIMSON)


static func _paint_portrait_elite(img: Image, cx: int, cy: int) -> void:
	# Emisario Vance-Keller: tailored coat, golden pin, dark glasses, crimson cravat
	_draw_shaded_ellipse(img, cx, cy + 14, 19, 13, T.GUNMETAL_MID, T.COLD_SILVER, T.MIDNIGHT_SLATE)
	_fill_rect(img, cx - 5, cy + 1, 10, 10, T.WAX_CRIMSON)
	_fill_rect(img, cx - 6, cy + 1, 2, 4, T.SPECULAR_WHITE)
	_fill_rect(img, cx + 4, cy + 1, 2, 4, T.COLD_SILVER)
	_fill_rect(img, cx + 7, cy + 8, 4, 3, T.TUNGSTEN_AMBER) # gold 5-ring pin
	_draw_shaded_ellipse(img, cx, cy - 9, 7, 9, T.OCHRE_SAND, T.AGED_PARCHMENT_MID, T.WALNUT_MID)
	_draw_shaded_ellipse(img, cx, cy - 15, 8, 4, T.ABYSSAL_INK, T.MIDNIGHT_SLATE, T.ABYSSAL_INK)
	_put(img, cx - 7, cy - 13, T.STEEL_LIGHT)
	_put(img, cx + 6, cy - 13, T.STEEL_LIGHT)
	_draw_rect_outline(img, cx - 6, cy - 11, 5, 3, T.ABYSSAL_INK)
	_draw_rect_outline(img, cx + 1, cy - 11, 5, 3, T.ABYSSAL_INK)
	_fill_rect(img, cx - 5, cy - 10, 3, 1, T.LAMP_HIGHLIGHT)
	_fill_rect(img, cx + 2, cy - 10, 3, 1, T.COLD_SILVER)
	_fill_rect(img, cx - 2, cy - 4, 5, 1, T.MAHOGANY_SHADOW)


static func _paint_portrait_navarro(img: Image, cx: int, cy: int) -> void:
	# Lía Navarro (Memoria Viva): weathered jacket, teal anti-smog scarf, beret/windswept hair
	_draw_filled_ellipse(img, cx, cy - 10, 10, 9, T.PLUM_UMBER)
	_draw_shaded_ellipse(img, cx, cy + 14, 18, 13, T.MAHOGANY_SHADOW, T.WALNUT_MID, T.PLUM_UMBER)
	# Anti-smog teal scarf
	_draw_box_bevel(img, cx - 9, cy - 2, 18, 7, T.SUBSUELO_TEAL, T.PINE_SHADOW, T.ABYSSAL_INK)
	_draw_shaded_ellipse(img, cx, cy - 10, 7, 8, T.OCHRE_SAND, T.AGED_PARCHMENT_MID, T.WALNUT_MID)
	# Beret / dark windswept hair
	_draw_shaded_ellipse(img, cx - 1, cy - 16, 9, 4, T.SUBSUELO_TEAL, T.PINE_SHADOW, T.ABYSSAL_INK)
	_fill_rect(img, cx - 7, cy - 13, 3, 3, T.PLUM_UMBER)
	_fill_rect(img, cx + 4, cy - 13, 3, 3, T.PLUM_UMBER)
	_fill_rect(img, cx - 5, cy - 10, 2, 2, T.ABYSSAL_INK)
	_fill_rect(img, cx + 3, cy - 10, 2, 2, T.ABYSSAL_INK)
	_put(img, cx - 5, cy - 10, T.ARCHIVAL_PAPER)
	_put(img, cx + 3, cy - 10, T.ARCHIVAL_PAPER)
	_fill_rect(img, cx - 2, cy - 5, 5, 1, T.RUST_SIENNA)


# ==============================================================================
# 3. SEALS & PHOTOGRAPHS (Disk first, Endesga 32 fallback)
# ==============================================================================

static func load_seal_texture(seal_symbol: String) -> Texture2D:
	var is_three_bars: bool = seal_symbol.contains("≡") and not seal_symbol.contains("○")
	var disk_paths: Array[String] = ["res://assets/sprites/props/seal_mh.png"]
	if is_three_bars:
		disk_paths = ["res://assets/sprites/props/seal_reg.png"]
	var disk_tex: Texture2D = load_sprite_from_paths(disk_paths)
	if disk_tex != null:
		return disk_tex
	return create_seal_icon(seal_symbol)


static func create_seal_icon(seal_symbol: String) -> ImageTexture:
	var key: String = "seal_" + seal_symbol
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var w: int = 26
	var h: int = 18
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	var is_three_bars: bool = seal_symbol.contains("≡") and not seal_symbol.contains("○")
	var is_five_rings: bool = seal_symbol.contains("○") and not seal_symbol.contains("≡")

	var ink: Color = T.RESERVE_NAVY
	if is_three_bars:
		ink = T.MAHOGANY_SHADOW
	elif not is_five_rings:
		ink = T.PINE_SHADOW

	if is_five_rings:
		_draw_circle_outline(img, 7, 7, 3, ink)
		_draw_circle_outline(img, 13, 7, 3, ink)
		_draw_circle_outline(img, 19, 7, 3, ink)
		_draw_circle_outline(img, 10, 11, 3, ink)
		_draw_circle_outline(img, 16, 11, 3, ink)
	elif is_three_bars:
		_fill_rect(img, 4, 4, 18, 2, ink)
		_fill_rect(img, 4, 8, 18, 2, ink)
		_fill_rect(img, 4, 12, 18, 2, ink)
	else:
		_fill_rect(img, 3, 5, 8, 2, ink)
		_fill_rect(img, 3, 9, 8, 2, ink)
		_fill_rect(img, 3, 13, 8, 2, ink)
		_draw_circle_outline(img, 18, 9, 4, ink)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func load_case_photo(case_id: String, is_back: bool) -> Texture2D:
	if is_back:
		var back_tex: Texture2D = load_sprite_from_paths([
			"res://assets/sprites/photos/photo_cuenca_back.png",
			"res://assets/sprites/props/photo_back.png",
		])
		if back_tex != null:
			return back_tex
		return create_photo_back_fallback()

	if case_id.contains("rebelion") or case_id.contains("w2"):
		var w2_tex: Texture2D = load_sprite_from_paths([
			"res://assets/sprites/photos/photo_w2_front.png",
		])
		if w2_tex != null:
			return w2_tex
		return create_photo_rebelion_86()

	var front_tex: Texture2D = load_sprite_from_paths([
		"res://assets/sprites/photos/photo_cuenca_front.png",
		"res://assets/sprites/props/photo_front.png",
	])
	if front_tex != null:
		return front_tex
	return create_photo_cuenca()


static func create_photo_cuenca() -> ImageTexture:
	if _cache.has("photo_cuenca"):
		return _cache["photo_cuenca"] as ImageTexture

	var w: int = 108
	var h: int = 69
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	for y in range(h):
		var left_x: int = 4 + ((y / 5) % 2) * 3 + (y / 18)
		for x in range(left_x, w):
			var col: Color = T.AGED_PARCHMENT_MID
			if x == left_x or y < 3 or y >= h - 3 or x >= w - 3:
				col = T.ARCHIVAL_PAPER
			elif y < 26:
				col = T.CARDBOARD_TAUPE
			elif y < 48:
				col = T.MAHOGANY_SHADOW if ((x % 14) < 8) else T.PLUM_UMBER
			else:
				col = T.WALNUT_MID
			img.set_pixel(x, y, col)

	# 5-ring banner
	_fill_rect(img, 48, 8, 48, 12, T.ARCHIVAL_PAPER)
	for r in range(5):
		_draw_circle_outline(img, 58 + r * 7, 14, 2, T.PLUM_UMBER)
	# Masked workers behind fence on left
	for i in range(3):
		var wx: int = 18 + i * 9
		_fill_rect(img, wx - 2, 34, 5, 5, T.OCHRE_SAND)
		_fill_rect(img, wx - 2, 37, 5, 2, T.ARCHIVAL_PAPER)
		_fill_rect(img, wx - 3, 40, 7, 22, T.PLUM_UMBER)
	# Two white-suited elites toasting on right
	for ox in [66, 88]:
		_fill_rect(img, ox - 4, 30, 8, 8, T.OCHRE_SAND)
		_fill_rect(img, ox - 5, 27, 10, 3, T.PLUM_UMBER)
		_fill_rect(img, ox - 8, 39, 16, 25, T.ARCHIVAL_PAPER)
		_fill_rect(img, ox - 2, 39, 4, 14, T.MAHOGANY_SHADOW)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["photo_cuenca"] = tex
	return tex


static func create_photo_rebelion_86() -> ImageTexture:
	if _cache.has("photo_rebelion_86"):
		return _cache["photo_rebelion_86"] as ImageTexture

	var w: int = 108
	var h: int = 69
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))

	# Singed/burned right corner diagonal
	for y in range(h):
		var right_x: int = w - 1
		if y < 18:
			right_x = w - 1 - (18 - y)
		for x in range(0, right_x):
			var col: Color = T.MIDNIGHT_SLATE
			if x < 3 or y < 3 or y >= h - 3 or x >= right_x - 2:
				col = T.PLUM_UMBER if (x >= right_x - 3 and y < 20) else T.ARCHIVAL_PAPER
			elif y < 30:
				col = T.CARDBOARD_TAUPE if _bayer(x, y) > 0.4 else T.WALNUT_MID
			elif y < 48:
				col = T.MAHOGANY_SHADOW
			else:
				col = T.PLUM_UMBER
			img.set_pixel(x, y, col)

	# Factory gate & propaganda banner
	_fill_rect(img, 18, 12, 64, 10, T.ARCHIVAL_PAPER)
	_fill_rect(img, 22, 16, 56, 2, T.PLUM_UMBER)
	# Patrol silhouettes
	for px in [30, 52, 74]:
		_fill_rect(img, px - 4, 26, 8, 3, T.ABYSSAL_INK)
		_fill_rect(img, px - 3, 29, 6, 6, T.AGED_PARCHMENT_MID)
		_fill_rect(img, px - 6, 36, 12, 22, T.MIDNIGHT_SLATE)
	# Blue foreman helmet on ground beside dark puddle
	_draw_filled_ellipse(img, 28, 60, 10, 3, T.ABYSSAL_INK)
	_draw_filled_ellipse(img, 24, 56, 5, 3, T.CLEAR_ZONE_BLUE)
	_fill_rect(img, 19, 57, 10, 2, T.RESERVE_NAVY)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["photo_rebelion_86"] = tex
	return tex


static func create_photo_back_fallback() -> ImageTexture:
	if _cache.has("photo_back_fb"):
		return _cache["photo_back_fb"] as ImageTexture
	var img: Image = Image.create(108, 69, false, Image.FORMAT_RGBA8)
	img.fill(T.AGED_PARCHMENT_MID)
	_draw_rect_outline(img, 0, 0, 108, 69, T.PLUM_UMBER)
	_draw_filled_ellipse(img, 86, 52, 14, 10, T.CARDBOARD_TAUPE)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["photo_back_fb"] = tex
	return tex


# ==============================================================================
# 4. PROLOGUE CINEMATIC FALLBACK FRAMES (480x270, 100% Endesga 32)
# ==============================================================================

static func create_prologue_frame(scene_id: String) -> ImageTexture:
	var key: String = "prologue_" + scene_id
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var w: int = 480
	var h: int = 270
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)

	match scene_id:
		"p1_water_crisis":
			_paint_prologue_water_crisis(img, w, h)
		"p2_unification_rosy":
			_paint_prologue_rosy(img, w, h)
		"p3_proletarian_offer":
			_paint_prologue_modulo(img, w, h)
		"p4_nobody_power":
			_paint_prologue_towers(img, w, h)
		_:
			_paint_prologue_basement_cut(img, w, h)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _paint_prologue_water_crisis(img: Image, w: int, h: int) -> void:
	# 2042-2062: Parched dam sky, dying server racks on left, water queue on right
	for y in range(h):
		for x in range(w):
			var b: float = _bayer(x, y)
			var col: Color = T.ABYSSAL_INK
			if y < 115:
				var sky_t: float = float(y) / 115.0 + (b - 0.5) * 0.16
				if sky_t < 0.35:
					col = T.RUST_SIENNA
				elif sky_t < 0.72:
					col = T.TERRACOTTA_LIGHT
				else:
					col = T.OCHRE_SAND
			elif y < 168:
				col = T.MAHOGANY_SHADOW if (x % 24 > 3) else T.PLUM_UMBER
			else:
				col = T.PLUM_UMBER if ((x + y) % 19 > 2) else T.ABYSSAL_INK
			img.set_pixel(x, y, col)

	# Parched sun
	_draw_filled_ellipse(img, 360, 48, 22, 22, T.LAMP_HIGHLIGHT)
	_draw_filled_ellipse(img, 360, 48, 16, 16, T.SPECULAR_WHITE)

	# Dead AI server monoliths on left (unplugged, dark indigo with last dead red LEDs)
	for i in range(4):
		var sx: int = 34 + i * 38
		_draw_box_bevel(img, sx, 44 + (i % 2) * 14, 30, 126, T.MIDNIGHT_SLATE, T.GUNMETAL_MID, T.ABYSSAL_INK)
		for row in range(8):
			_fill_rect(img, sx + 5, 56 + (i % 2) * 14 + row * 12, 20, 4, T.ABYSSAL_INK)
			if i == 3 and row == 2:
				_fill_rect(img, sx + 22, 57 + (i % 2) * 14 + row * 12, 3, 2, T.DESTROY_VERMILION)

	# Empty dam sluice & water queue silhouettes on right
	_fill_rect(img, 200, 95, 250, 74, T.CABINET_INDIGO)
	for g in range(6):
		_fill_rect(img, 218 + g * 38, 112, 22, 54, T.ABYSSAL_INK)
	for p in range(9):
		var px: int = 230 + p * 22
		_draw_filled_ellipse(img, px, 150, 4, 4, T.ABYSSAL_INK)
		_fill_rect(img, px - 4, 155, 8, 22, T.ABYSSAL_INK)
		_fill_rect(img, px + 4, 162, 5, 9, T.CLEAR_ZONE_BLUE) # jerrycan


static func _paint_prologue_rosy(img: Image, w: int, h: int) -> void:
	# 2068 Propaganda "Color de Rosas": radiant dome, rosy sky, golden Cinco Anillos
	for y in range(h):
		for x in range(w):
			var dist: float = Vector2(float(x - 240), float(y - 84)).length() / 220.0
			var b: float = _bayer(x, y)
			var t: float = dist + (b - 0.5) * 0.14
			var col: Color
			if y > 165:
				col = T.CLEAR_ZONE_BLUE if ((x + y * 2) % 16 > 4) else T.RESERVE_NAVY
			elif t < 0.25:
				col = T.LAMP_HIGHLIGHT
			elif t < 0.50:
				col = T.CORAL_FLUSH
			elif t < 0.78:
				col = T.PROPAGANDA_ROSE
			else:
				col = T.BRUISED_VIOLET
			img.set_pixel(x, y, col)

	# Glass Clear Zone dome silhouette on horizon
	_draw_filled_ellipse(img, 240, 168, 128, 72, T.CLEAR_ZONE_BLUE)
	_draw_filled_ellipse(img, 240, 168, 122, 66, T.GLASS_CYAN)
	# White spire towers inside dome
	for tx in [190, 214, 240, 266, 290]:
		var th: int = 54 if tx == 240 else 36
		_fill_rect(img, tx - 8, 168 - th, 16, th, T.SPECULAR_WHITE)
		_fill_rect(img, tx + 2, 168 - th, 6, th, T.COLD_SILVER)

	# Giant golden Cinco Anillos hovering over propaganda sky
	for r_idx in range(5):
		var rx: int = 168 + r_idx * 36
		var ry: int = 58 + (r_idx % 2) * 16
		_draw_circle_outline(img, rx + 2, ry + 2, 20, T.PLUM_UMBER)
		_draw_circle_outline(img, rx, ry, 20, T.LAMP_HIGHLIGHT)
		_draw_circle_outline(img, rx, ry, 19, T.TUNGSTEN_AMBER)


static func _paint_prologue_modulo(img: Image, w: int, h: int) -> void:
	# 2094 Módulo 9B: foggy ochre smog foreground, glowing blue Clear Zone far away
	for y in range(h):
		for x in range(w):
			var b: float = _bayer(x, y)
			var col: Color = T.MIDNIGHT_SLATE
			if y < 130:
				var fog: float = float(y) / 130.0 + (b - 0.5) * 0.16
				if fog < 0.35:
					col = T.MIDNIGHT_SLATE
				elif fog < 0.70:
					col = T.CABINET_INDIGO
				else:
					col = T.GUNMETAL_MID
			else:
				col = T.ABYSSAL_INK
			img.set_pixel(x, y, col)

	# Distant Clear Zone glowing dome on far right horizon
	_draw_filled_ellipse(img, 392, 134, 58, 30, T.CLEAR_ZONE_BLUE)
	_draw_filled_ellipse(img, 392, 134, 46, 22, T.GLASS_CYAN)

	# Grimy concrete housing blocks of Módulo 9B on left & center
	var blocks: Array = [[12, 36, 78, 144], [96, 52, 72, 128], [176, 68, 66, 112], [250, 86, 54, 94]]
	for blk in blocks:
		var bx: int = int(blk[0])
		var by: int = int(blk[1])
		var bw: int = int(blk[2])
		var bh: int = int(blk[3])
		_draw_box_bevel(img, bx, by, bw, bh, T.MIDNIGHT_SLATE, T.GUNMETAL_MID, T.ABYSSAL_INK)
		for wy in range(by + 10, by + bh - 12, 14):
			for wx in range(bx + 8, bx + bw - 10, 14):
				var lit: bool = ((wx * 7 + wy * 13) % 5 == 0)
				_fill_rect(img, wx, wy, 7, 7, T.TUNGSTEN_AMBER if lit else T.ABYSSAL_INK)

	# Rinaldi handing over the archival pass letter in foreground
	_draw_filled_ellipse(img, 188, 126, 10, 12, T.ABYSSAL_INK)
	_fill_rect(img, 172, 139, 32, 46, T.ABYSSAL_INK)
	_draw_filled_ellipse(img, 272, 128, 10, 12, T.ABYSSAL_INK)
	_fill_rect(img, 256, 141, 32, 44, T.ABYSSAL_INK)
	# Glowing archival pass letter between them
	_draw_box_bevel(img, 214, 136, 30, 18, T.ARCHIVAL_PAPER, T.SPECULAR_WHITE, T.PLUM_UMBER)
	_fill_rect(img, 226, 142, 6, 6, T.DESTROY_VERMILION)


static func _paint_prologue_towers(img: Image, w: int, h: int) -> void:
	# Un Don Nadie: tiny silhouette surrounded by skyscraper stacks of archive boxes
	for y in range(h):
		for x in range(w):
			var dist: float = absf(float(x - 240)) / 180.0
			var b: float = _bayer(x, y)
			var col: Color = T.ABYSSAL_INK
			if dist + (b - 0.5) * 0.18 < 0.25:
				col = T.SUBSUELO_TEAL
			elif dist + (b - 0.5) * 0.18 < 0.55:
				col = T.MIDNIGHT_SLATE
			img.set_pixel(x, y, col)

	# Towering stacks of numbered archive crates left & right
	for side in [-1, 1]:
		for col_idx in range(3):
			var cx: int = 240 + side * (58 + col_idx * 58) - 24
			for row in range(8):
				var cy: int = 12 + row * 22
				_draw_box_bevel(img, cx, cy, 48, 20, T.MAHOGANY_SHADOW, T.WALNUT_MID, T.PLUM_UMBER)
				_fill_rect(img, cx + 14, cy + 7, 20, 6, T.ARCHIVAL_PAPER)
				_fill_rect(img, cx + 17, cy + 9, 14, 2, T.PLUM_UMBER)

	# Single shaft of amber tungsten light down center onto small silhouette
	for y in range(0, 175):
		var half_w: int = 8 + y / 4
		for x in range(240 - half_w, 240 + half_w):
			if x >= 0 and x < w and _bayer(x, y) > 0.45:
				img.set_pixel(x, y, T.TUNGSTEN_AMBER if y < 60 else T.OCHRE_SAND)

	# Tiny protagonist figure at bottom center holding a stamp
	_draw_filled_ellipse(img, 240, 126, 7, 8, T.ABYSSAL_INK)
	_fill_rect(img, 232, 135, 16, 36, T.ABYSSAL_INK)


static func _paint_prologue_basement_cut(img: Image, w: int, h: int) -> void:
	# Hard cut to Subsuelo B: dark concrete chamber, single tungsten bulb over empty desk
	var lamp_pos: Vector2 = Vector2(240.0, 44.0)
	for y in range(h):
		for x in range(w):
			var d: float = Vector2(float(x), float(y)).distance_to(lamp_pos) / 145.0
			var b: float = _bayer(x, y)
			var s: float = (1.0 - d) + (b - 0.5) * 0.22
			var col: Color = T.ABYSSAL_INK
			if s > 0.72:
				col = T.CABINET_INDIGO
			elif s > 0.42:
				col = T.MIDNIGHT_SLATE
			img.set_pixel(x, y, col)

	# Hanging wire & glowing single bulb
	_fill_rect(img, 239, 0, 2, 34, T.GUNMETAL_MID)
	_fill_rect(img, 230, 34, 20, 6, T.PINE_SHADOW)
	_draw_filled_ellipse(img, 240, 44, 6, 5, T.LAMP_HIGHLIGHT)
	_draw_filled_ellipse(img, 240, 44, 3, 2, T.SPECULAR_WHITE)

	# Empty wooden desk lit in center with 3 tiny colored stamps & leather notebook
	_draw_box_bevel(img, 118, 124, 244, 48, T.MAHOGANY_SHADOW, T.WALNUT_MID, T.PLUM_UMBER)
	_draw_box_bevel(img, 146, 134, 28, 30, T.PLUM_UMBER, T.WALNUT_MID, T.ABYSSAL_INK)
	_fill_rect(img, 308, 134, 12, 12, T.EXHIBIT_GREEN)
	_fill_rect(img, 324, 134, 12, 12, T.RESERVE_NAVY)
	_fill_rect(img, 340, 134, 12, 12, T.DESTROY_VERMILION)


# ==============================================================================
# 5. PROCEDURAL STAIRS TRANSITION FALLBACK (240x135, 8 frames, Endesga 32)
# ==============================================================================

static func create_stairs_frame(frame_idx: int) -> ImageTexture:
	var f: int = clampi(frame_idx, 0, 7)
	var key: String = "stairs_fb_%d" % f
	if _cache.has(key):
		return _cache[key] as ImageTexture

	var w: int = 240
	var h: int = 135
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	var flick_on: bool = (f != 3 and f != 6)
	var lamp_pos: Vector2 = Vector2(120.0, 16.0)

	# Concrete stairwell walls with flickering overhead tungsten bulb
	for y in range(h):
		for x in range(w):
			var d: float = Vector2(float(x), float(y)).distance_to(lamp_pos) / (112.0 if flick_on else 56.0)
			var b: float = _bayer(x, y)
			var s: float = (1.0 - d) + (b - 0.5) * 0.20
			var col: Color = T.ABYSSAL_INK
			if s > 0.65:
				col = T.CABINET_INDIGO
			elif s > 0.35:
				col = T.MIDNIGHT_SLATE
			img.set_pixel(x, y, col)

	# Concrete descending steps (diagonal left-top to right-bottom)
	for step in range(9):
		var sx: int = 16 + step * 24
		var sy: int = 24 + step * 12
		_draw_box_bevel(img, sx, sy, 26, h - sy, T.GUNMETAL_MID, T.STEEL_LIGHT, T.ABYSSAL_INK)

	# Hanging bulb
	_fill_rect(img, 119, 0, 2, 12, T.GUNMETAL_MID)
	_fill_rect(img, 115, 12, 10, 4, T.LAMP_HIGHLIGHT if flick_on else T.MAHOGANY_SHADOW)

	# Silhouette walking down the stairs
	var px: int = 44 + f * 22
	var py: int = 20 + f * 11
	_draw_filled_ellipse(img, px, py - 10, 5, 6, T.ABYSSAL_INK)
	_fill_rect(img, px - 6, py - 3, 12, 18, T.ABYSSAL_INK)
	var leg_a: int = -3 if (f % 2 == 0) else 3
	_fill_rect(img, px - 4 + leg_a, py + 15, 4, 12, T.ABYSSAL_INK)
	_fill_rect(img, px + 1 - leg_a, py + 15, 4, 12, T.ABYSSAL_INK)

	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


# ==============================================================================
# 6. DESK POV FALLBACK (480x270, 100% Endesga 32)
# ==============================================================================

static func create_desk_pov_fallback() -> ImageTexture:
	if _cache.has("desk_pov_fb"):
		return _cache["desk_pov_fb"] as ImageTexture
	var w: int = 480
	var h: int = 270
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	# Wall top (y=0..64)
	_fill_rect(img, 0, 0, w, 64, T.MIDNIGHT_SLATE)
	_fill_rect(img, 0, 62, w, 3, T.ABYSSAL_INK)
	# Wooden desk (y=65..270)
	for y in range(65, h):
		var col: Color = T.MAHOGANY_SHADOW if ((y / 14) % 2 == 0) else T.PLUM_UMBER
		if y % 14 == 0:
			col = T.ABYSSAL_INK
		elif y % 14 == 1:
			col = T.WALNUT_MID
		_fill_rect(img, 0, y, w, 1, col)
	# Green desk blotter mat
	_draw_box_bevel(img, 60, 75, 304, 175, T.SUBSUELO_TEAL, T.WALNUT_MID, T.ABYSSAL_INK)
	# Right stamp rack
	_draw_box_bevel(img, 380, 86, 86, 158, T.MIDNIGHT_SLATE, T.GUNMETAL_MID, T.ABYSSAL_INK)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	_cache["desk_pov_fb"] = tex
	return tex


# ==============================================================================
# LOW-LEVEL BINARY-ALPHA ENDESGA 32 PIXEL PRIMITIVES
# ==============================================================================

static func _put(img: Image, x: int, y: int, col: Color) -> void:
	if x >= 0 and x < img.get_width() and y >= 0 and y < img.get_height():
		img.set_pixel(x, y, col)


static func _fill_rect(img: Image, rx: int, ry: int, rw: int, rh: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(maxi(0, ry), mini(h, ry + rh)):
		for x in range(maxi(0, rx), mini(w, rx + rw)):
			img.set_pixel(x, y, col)


static func _draw_rect_outline(img: Image, rx: int, ry: int, rw: int, rh: int, col: Color) -> void:
	_fill_rect(img, rx, ry, rw, 1, col)
	_fill_rect(img, rx, ry + rh - 1, rw, 1, col)
	_fill_rect(img, rx, ry, 1, rh, col)
	_fill_rect(img, rx + rw - 1, ry, 1, rh, col)


static func _draw_box_bevel(
	img: Image, rx: int, ry: int, rw: int, rh: int,
	fill_c: Color, light_c: Color, dark_c: Color
) -> void:
	_fill_rect(img, rx, ry, rw, rh, fill_c)
	_fill_rect(img, rx, ry, rw, 1, light_c)
	_fill_rect(img, rx, ry, 1, rh, light_c)
	_fill_rect(img, rx, ry + rh - 1, rw, 1, dark_c)
	_fill_rect(img, rx + rw - 1, ry, 1, rh, dark_c)


static func _draw_filled_ellipse(img: Image, cx: int, cy: int, rx: int, ry: int, col: Color) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(maxi(0, cy - ry), mini(h, cy + ry + 1)):
		var ny: float = float(y - cy) / float(maxi(ry, 1))
		for x in range(maxi(0, cx - rx), mini(w, cx + rx + 1)):
			var nx: float = float(x - cx) / float(maxi(rx, 1))
			if nx * nx + ny * ny <= 1.0:
				img.set_pixel(x, y, col)


static func _draw_shaded_ellipse(
	img: Image, cx: int, cy: int, rx: int, ry: int,
	mid_c: Color, light_c: Color, shadow_c: Color
) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(maxi(0, cy - ry), mini(h, cy + ry + 1)):
		var ny: float = float(y - cy) / float(maxi(ry, 1))
		for x in range(maxi(0, cx - rx), mini(w, cx + rx + 1)):
			var nx: float = float(x - cx) / float(maxi(rx, 1))
			var d2: float = nx * nx + ny * ny
			if d2 <= 1.0:
				# Top-left lighting directional ramp
				var light_dot: float = (-nx * 0.58 - ny * 0.58) + (_bayer(x, y) - 0.5) * 0.25
				var col: Color = mid_c
				if light_dot > 0.32:
					col = light_c
				elif light_dot < -0.25:
					col = shadow_c
				img.set_pixel(x, y, col)


static func _draw_circle_outline(img: Image, cx: int, cy: int, radius: int, col: Color) -> void:
	var steps: int = maxi(24, radius * 8)
	for i in range(steps):
		var a: float = TAU * float(i) / float(steps)
		_put(img, cx + int(round(cos(a) * float(radius))), cy + int(round(sin(a) * float(radius))), col)


static func _draw_rain_vent(img: Image, rx: int, ry: int, rw: int, rh: int) -> void:
	_fill_rect(img, rx, ry, rw, rh, T.CABINET_INDIGO)
	for y in range(ry + 1, ry + rh - 1):
		for x in range(rx + 1, rx + rw - 1):
			if (x + y * 2) % 9 == 0:
				_put(img, x, y, T.STEEL_LIGHT)
	for bx in range(rx + 6, rx + rw, 7):
		_fill_rect(img, bx, ry, 2, rh, T.ABYSSAL_INK)
	_draw_rect_outline(img, rx, ry, rw, rh, T.ABYSSAL_INK)


static func _draw_filing_cabinet(img: Image, rx: int, ry: int, rw: int, rh: int) -> void:
	_draw_box_bevel(img, rx, ry, rw, rh, T.MIDNIGHT_SLATE, T.GUNMETAL_MID, T.ABYSSAL_INK)
	for d in range(3):
		var dy: int = ry + 3 + d * 17
		if dy + 15 >= ry + rh:
			break
		_draw_box_bevel(img, rx + 3, dy, rw - 6, 15, T.CABINET_INDIGO, T.STEEL_LIGHT, T.ABYSSAL_INK)
		_fill_rect(img, rx + rw / 2 - 6, dy + 3, 12, 4, T.ARCHIVAL_PAPER)
		_fill_rect(img, rx + rw / 2 - 4, dy + 9, 8, 2, T.WALNUT_MID)


static func _bayer(x: int, y: int) -> float:
	var idx: int = (y & 3) * 4 + (x & 3)
	return float(BAYER_4X4[idx]) / 16.0
