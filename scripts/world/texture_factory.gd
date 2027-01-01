class_name TextureFactory
extends RefCounted
## Generates crisp, tileable procedural PBR textures (albedo + roughness + normal) at runtime.
## Eliminates untextured "plastic box" artifacts while keeping the APK lightweight.

static var _cache: Dictionary = {}


static func clear_cache() -> void:
	_cache.clear()


static func _rng(seed_val: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	return r


static func _height_to_normal(heights: PackedFloat32Array, w: int, h: int, strength: float = 2.0) -> ImageTexture:
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var xl := (x - 1 + w) % w
			var xr := (x + 1) % w
			var yu := (y - 1 + h) % h
			var yd := (y + 1) % h
			var dx := (heights[y * w + xr] - heights[y * w + xl]) * strength
			var dy := (heights[yd * w + x] - heights[yu * w + x]) * strength
			var n := Vector3(-dx, -dy, 1.0).normalized()
			img.set_pixel(x, y, Color(n.x * 0.5 + 0.5, n.y * 0.5 + 0.5, n.z * 0.5 + 0.5))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func get_ballast_material() -> StandardMaterial3D:
	if _cache.has("ballast"):
		return _cache["ballast"] as StandardMaterial3D
	var w := 256
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(w * h)
	var r := _rng(101)
	var base := Color("#5A4E48")
	for y in h:
		for x in w:
			var coarse := sin(float(x) * 0.14 + float(y) * 0.09) * 0.05
			var grit := r.randf_range(-0.18, 0.18)
			var pebble := 0.0
			if r.randf() < 0.12:
				pebble = r.randf_range(0.08, 0.22)
			var v := clampf(0.5 + coarse + grit + pebble, 0.05, 0.98)
			heights[y * w + x] = v
			var tint := Color(
				clampf(base.r + (v - 0.5) * 0.44 + r.randf_range(-0.04, 0.04), 0.0, 1.0),
				clampf(base.g + (v - 0.5) * 0.38 + r.randf_range(-0.03, 0.03), 0.0, 1.0),
				clampf(base.b + (v - 0.5) * 0.35 + r.randf_range(-0.03, 0.03), 0.0, 1.0)
			)
			# Subtle warm trackside oil/dust banding down lane centers
			var lane_u := fmod(float(x) / float(w), 1.0)
			if absf(lane_u - 0.5) < 0.16:
				tint = tint.darkened(0.14)
			img.set_pixel(x, y, tint)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _height_to_normal(heights, w, h, 3.2)
	mat.normal_scale = 0.95
	mat.roughness = 0.92
	mat.uv1_scale = Vector3(1.0, 14.0, 1.0)
	_cache["ballast"] = mat
	return mat


static func get_concrete_wall_material(base_hex: String = "#9C8F82", scale_uv: Vector3 = Vector3(6.0, 2.0, 1.0)) -> StandardMaterial3D:
	var key := "wall_%s_%s" % [base_hex, str(scale_uv)]
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var w := 256
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(w * h)
	var r := _rng(hash(base_hex))
	var base := Color(base_hex)
	for y in h:
		for x in w:
			var panel_y := y % 64
			var panel_x := x % 128
			var seam := 1.0 if (panel_y < 3 or panel_x < 3) else 0.0
			var grain := r.randf_range(-0.045, 0.045)
			var grad := lerpf(0.84, 1.06, float(h - y) / float(h))  # subtle grime near base
			var col := base * (grad + grain)
			var hval := 0.65 + grain * 1.6
			if seam > 0.5:
				col = col.darkened(0.32)
				hval = 0.2
			# Faint tie-bolt dots near corners
			if ((panel_x == 14 or panel_x == 114) and (panel_y == 14 or panel_y == 50)):
				col = col.darkened(0.38)
				hval = 0.1
			heights[y * w + x] = hval
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _height_to_normal(heights, w, h, 2.2)
	mat.normal_scale = 0.65
	mat.roughness = 0.84
	mat.uv1_scale = scale_uv
	_cache[key] = mat
	return mat


static func get_hazard_stripe_material() -> StandardMaterial3D:
	if _cache.has("hazard"):
		return _cache["hazard"] as StandardMaterial3D
	var w := 128
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var yellow := Color("#FFBE0B")
	var dark := Color("#1E202B")
	for y in h:
		for x in w:
			var band := int((x + y) / 16.0) % 2
			var col := yellow if band == 0 else dark
			if y < 4 or y > h - 5:
				col = col.darkened(0.18)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.45
	mat.uv1_scale = Vector3(3.0, 1.0, 1.0)
	_cache["hazard"] = mat
	return mat


static func get_wood_sleeper_material() -> StandardMaterial3D:
	if _cache.has("wood"):
		return _cache["wood"] as StandardMaterial3D
	var w := 128
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(w * h)
	var r := _rng(209)
	var base := Color("#4B3527")
	for y in h:
		var streak := sin(float(y) * 0.55) * 0.06
		for x in w:
			var grain := streak + sin(float(x) * 0.08 + float(y) * 0.25) * 0.04 + r.randf_range(-0.04, 0.04)
			var col := Color(
				clampf(base.r + grain, 0.0, 1.0),
				clampf(base.g + grain * 0.85, 0.0, 1.0),
				clampf(base.b + grain * 0.7, 0.0, 1.0)
			)
			heights[y * w + x] = clampf(0.5 + grain * 2.0, 0.0, 1.0)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _height_to_normal(heights, w, h, 2.0)
	mat.roughness = 0.90
	_cache["wood"] = mat
	return mat


static func get_train_paint_material(body_hex: String, stripe_hex: String) -> StandardMaterial3D:
	var key := "train_%s_%s" % [body_hex, stripe_hex]
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(w * h)
	var body := Color(body_hex)
	var stripe := Color(stripe_hex)
	var r := _rng(hash(key))
	for y in h:
		var yn := float(y) / float(h)
		for x in w:
			var col := body
			var hval := 0.6
			# Crisp racing stripe bands across lower/mid flank
			if yn > 0.62 and yn < 0.74:
				col = stripe
			elif yn >= 0.74 and yn < 0.79:
				col = Color("#F8FAFC")
			elif yn > 0.86:
				col = body.darkened(0.28)
			# Subtle vertical corrugated ribs + rivet seams
			if x % 64 < 2:
				col = col.darkened(0.18)
				hval = 0.35
			elif yn > 0.80 and (y % 6 < 2):
				col = col.lightened(0.05)
				hval = 0.78
			var brush := r.randf_range(-0.015, 0.015)
			heights[y * w + x] = hval
			img.set_pixel(x, y, Color(
				clampf(col.r + brush, 0.0, 1.0),
				clampf(col.g + brush, 0.0, 1.0),
				clampf(col.b + brush, 0.0, 1.0)
			))
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _height_to_normal(heights, w, h, 1.2)
	mat.metallic = 0.28
	mat.roughness = 0.32
	_cache[key] = mat
	return mat


static func get_building_facade_material(wall_hex: String, win_lit_hex: String, seed_id: int) -> StandardMaterial3D:
	var key := "bldg_%s_%d" % [wall_hex, seed_id]
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var w := 256
	var h := 512
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var emit := Image.create(w, h, false, Image.FORMAT_RGB8)
	var r := _rng(seed_id)
	var wall := Color(wall_hex)
	var glass_dark := Color("#2B3D5B")
	var glass_warm := Color(win_lit_hex)
	for y in h:
		for x in w:
			var floor_y := y % 32
			var col_x := x % 32
			var is_win := (floor_y >= 8 and floor_y <= 24 and col_x >= 6 and col_x <= 25)
			var col := wall
			var ec := Color(0, 0, 0)
			if is_win:
				var cell_seed := (y / 32) * 31 + (x / 32) * 17 + seed_id
				var lit: bool = (absi(cell_seed * 1103515245) % 100) < 34
				if lit:
					col = glass_warm
					ec = glass_warm * 0.65
				else:
					var sky_grad := lerpf(1.22, 0.72, float(floor_y - 8) / 16.0)
					col = glass_dark * sky_grad
			else:
				if floor_y < 2:
					col = wall.darkened(0.22)
				else:
					col = wall * r.randf_range(0.96, 1.04)
			img.set_pixel(x, y, col)
			emit.set_pixel(x, y, ec)
	img.generate_mipmaps()
	emit.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.emission_enabled = true
	mat.emission_texture = ImageTexture.create_from_image(emit)
	mat.emission_energy_multiplier = 0.85
	mat.roughness = 0.68
	_cache[key] = mat
	return mat


static func get_steel_rail_material() -> StandardMaterial3D:
	if _cache.has("rail"):
		return _cache["rail"] as StandardMaterial3D
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#B8C4D4")
	mat.metallic = 0.86
	mat.roughness = 0.24
	_cache["rail"] = mat
	return mat


const _FONT_5X7 := {
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
	"C": ["01111", "10000", "10000", "10000", "10000", "10000", "01111"],
	"D": ["11110", "10001", "10001", "10001", "10001", "10001", "11110"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
	"G": ["01111", "10000", "10000", "10111", "10001", "10001", "01110"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"I": ["11111", "00100", "00100", "00100", "00100", "00100", "11111"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
	"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
	"P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
	"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
	"T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
	"U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
	"X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
	"0": ["01110", "10011", "10101", "10101", "11001", "10001", "01110"],
	"1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
	"2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
	" ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
}


static func _stamp_text_block(
	img: Image,
	text: String,
	start_x: int,
	start_y: int,
	cell_w: int,
	cell_h: int,
	gap: int,
	col: Color,
	shadow_col: Color = Color(0, 0, 0, 0),
	dot_matrix: bool = false
) -> void:
	var iw := img.get_width()
	var ih := img.get_height()
	var upper := text.to_upper()
	var cursor_x := start_x
	for ci in upper.length():
		var ch := upper[ci]
		var rows: Array = _FONT_5X7.get(ch, _FONT_5X7[" "])
		for ry in 7:
			var line := str(rows[ry])
			for rx in 5:
				if line[rx] != "1":
					continue
				var px0 := cursor_x + rx * cell_w
				var py0 := start_y + ry * cell_h
				if shadow_col.a > 0.01:
					for sy in range(py0 + 2, py0 + cell_h + 2):
						for sx in range(px0 + 2, px0 + cell_w + 2):
							if sx >= 0 and sx < iw and sy >= 0 and sy < ih:
								img.set_pixel(sx, sy, shadow_col)
				for py in range(py0, py0 + cell_h):
					for px in range(px0, px0 + cell_w):
						if px < 0 or px >= iw or py < 0 or py >= ih:
							continue
						if dot_matrix:
							var u := (float(px - px0) + 0.5) / float(cell_w) - 0.5
							var v := (float(py - py0) + 0.5) / float(cell_h) - 0.5
							var d := sqrt(u * u + v * v)
							if d <= 0.44:
								var bright := 1.0 - smoothstep(0.20, 0.44, d) * 0.25
								img.set_pixel(px, py, col * bright)
						else:
							img.set_pixel(px, py, col)
		cursor_x += 5 * cell_w + gap


static func get_train_led_material(route_text: String = "SUNLINE", accent_hex: String = "#FFC233") -> StandardMaterial3D:
	var key := "train_led_%s_%s" % [route_text.to_upper(), accent_hex]
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var w := 256
	var h := 48
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var bg := Color("#070B13")
	var unlit_dot := Color("#131C2B")
	var led_col := Color(accent_hex)
	img.fill(bg)

	# Faint dark glass matrix grid so LED panel looks genuinely hardware-real.
	for gy in range(6, h - 6, 5):
		for gx in range(8, w - 8, 5):
			for oy in 3:
				for ox in 3:
					img.set_pixel(gx + ox, gy + oy, unlit_dot)

	# Compute exact centered pixel width for route text (5 cols * cell_w + gap).
	var upper := route_text.to_upper()
	var cell_w := 5
	var cell_h := 5
	var gap := 4
	if upper.length() >= 8:
		cell_w = 4
		gap = 3
	var total_w := upper.length() * (5 * cell_w + gap) - gap
	var start_x := maxi(6, (w - total_w) / 2)
	var start_y := (h - 7 * cell_h) / 2
	_stamp_text_block(img, upper, start_x, start_y, cell_w, cell_h, gap, led_col, Color(0, 0, 0, 0), true)

	# Clean dark outer glass bezel rim.
	for x in w:
		for t in 3:
			img.set_pixel(x, t, Color("#04060B"))
			img.set_pixel(x, h - 1 - t, Color("#04060B"))
	for y in h:
		for t in 4:
			img.set_pixel(t, y, Color("#04060B"))
			img.set_pixel(w - 1 - t, y, Color("#04060B"))

	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 1.65
	mat.roughness = 0.22
	mat.metallic = 0.05
	_cache[key] = mat
	return mat


static func get_graffiti_billboard_material(variant: int) -> StandardMaterial3D:
	var key := "billboard_v2_%d" % variant
	if _cache.has(key):
		return _cache[key] as StandardMaterial3D
	var w := 512
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)

	var bg_top := Color("#0B2A5E")
	var bg_bot := Color("#0EA5E9")
	var sun_col := Color("#FFC93C")
	var stripe_a := Color("#FF6B2B")
	var stripe_b := Color("#FFF4D6")
	var title := "SUNLINE"
	var sub := "EXPRESS"
	if variant == 1:
		bg_top = Color("#581C87")
		bg_bot = Color("#E11D48")
		sun_col = Color("#FDE047")
		stripe_a = Color("#22D3EE")
		stripe_b = Color("#FFF4D6")
		title = "SOLAR"
		sub = "RUSH"
	elif variant == 2:
		bg_top = Color("#0F3D5E")
		bg_bot = Color("#0D9488")
		sun_col = Color("#FFBE3B")
		stripe_a = Color("#FF5E3A")
		stripe_b = Color("#FFF5E4")
		title = "METRO"
		sub = "LINE 01"
	elif variant == 3:
		bg_top = Color("#1E293B")
		bg_bot = Color("#C2410C")
		sun_col = Color("#FFD83D")
		stripe_a = Color("#38BDF8")
		stripe_b = Color("#FFF5E4")
		title = "APEX"
		sub = "BOARDS"

	var sun_cx := 0.24 if (variant % 2 == 0) else 0.76
	var sun_cy := 0.50
	for y in h:
		var yn := float(y) / float(h)
		for x in w:
			var xn := float(x) / float(w)
			var col := bg_top.lerp(bg_bot, yn * 0.85 + xn * 0.15)

			# Crisp radiating sunburst wedges centered on graphic sun emblem.
			var dx := (xn - sun_cx) * 2.0
			var dy := yn - sun_cy
			var dist := sqrt(dx * dx + dy * dy)
			var ang := atan2(dy, dx)
			var wedge := int(floor((ang + PI) / (TAU / 14.0))) % 2
			if wedge == 0 and dist > 0.18:
				col = col.lightened(0.11)

			# Bold angled transit speed ribbons cutting across lower corner.
			var s_coord := xn * 0.82 + yn * 0.42
			if s_coord > 0.92 and s_coord < 1.00:
				col = stripe_a
			elif s_coord >= 1.00 and s_coord < 1.03:
				col = stripe_b
			elif s_coord >= 1.07 and s_coord < 1.12:
				col = sun_col

			# Crisp layered graphic sun disc + retro horizontal slice bars.
			if dist < 0.245:
				col = stripe_b
			if dist < 0.215:
				var in_slice := (yn > 0.54 and int(float(y) / 9.0) % 2 == 0)
				if not in_slice:
					col = sun_col.lerp(stripe_a, clampf((yn - 0.34) * 2.4, 0.0, 1.0))

			# Crisp dark inner border bevel around poster artwork.
			if x < 10 or x >= w - 10 or y < 10 or y >= h - 10:
				col = Color("#161E2E")
			elif x < 14 or x >= w - 14 or y < 14 or y >= h - 14:
				col = Color("#2B3B55")
			img.set_pixel(x, y, col)

	# Stamp razor-sharp block poster typography on opposite side of sun disc.
	var tx := 204 if (variant % 2 == 0) else 34
	var title_cell := 6 if title.length() >= 7 else 8
	_stamp_text_block(img, title, tx, 66, title_cell, 9, 5, Color("#FFF7E6"), Color(0.05, 0.08, 0.14, 0.92), false)
	# Contrasting bold subtitle pill strip.
	var sub_y := 148
	for py in range(sub_y - 6, sub_y + 34):
		for px in range(tx - 6, tx + sub.length() * 24 + 8):
			if px >= 14 and px < w - 14 and py >= 14 and py < h - 14:
				img.set_pixel(px, py, stripe_a)
	_stamp_text_block(img, sub, tx + 2, sub_y, 4, 4, 4, Color("#0E1729"), Color(0, 0, 0, 0), false)

	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 0.24
	mat.roughness = 0.36
	_cache[key] = mat
	return mat

