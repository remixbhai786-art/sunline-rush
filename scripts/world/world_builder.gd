class_name WorldBuilder
extends RefCounted
## Modular 3D world builder for Sunline Rush's golden-hour urban subway diorama.
## Targets Godot 4.8 gl_compatibility: split steel/rust metals, zero bare primitive slabs,
## MultiMeshInstance3D sleepers/fasteners, R160-style metro trains, 3-layer skyline, and live props.

const LANES: Array[float] = [-2.80, 0.0, 2.80]
const RAIL_GAUGE := 1.435
const HALF_GAUGE := 0.7175
const TRACK_Z_START := 35.0
const TRACK_Z_END := -165.0
const TRACK_LENGTH := 200.0
const TRACK_Z_CENTER := -65.0
const SLEEPER_PITCH := 0.62

# Exact metric Y stack to prevent any 24-bit depth Z-fighting in gl_compatibility.
const GROUND_SUB_Y := -0.32
const BALLAST_TOP_Y := 0.02
const SLEEPER_TOP_Y := 0.095
const RAIL_FOOT_TOP_Y := 0.118
const RAIL_WEB_TOP_Y := 0.172
const RAILHEAD_TOP_Y := 0.218
const TRAIN_SHADOW_Y := 0.123  # >= 0.028 m above sleeper top, safely under railhead.
const PLATFORM_Y := 1.05
const CATENARY_UNDERSIDE_Y := 7.05


static func build_world() -> Dictionary:
	var root := Node3D.new()
	root.name = "WorldDiorama"

	var mats := _create_material_library()
	var coins: Array[Node3D] = []
	var moving_trains: Array[Dictionary] = []
	var beacons: Array[MeshInstance3D] = []
	var birds: Array[Dictionary] = []

	_build_corridor_and_ballast(root, mats)
	_build_sleepers_and_clips(root, mats)
	_build_split_rails_and_third_rail(root, mats)
	_build_platforms_walls_and_billboards(root, mats)
	_build_catenary_gantries(root, mats)
	_build_street_lamps(root, mats)
	_build_trains(root, mats, moving_trains)
	_build_cross_viaduct(root, mats, moving_trains)
	_build_skyline(root, mats, beacons)
	_build_trees(root, mats)
	_build_foreground_barriers(root, mats, beacons)
	var coins_root := _build_coin_arc(root, mats, coins)
	var podium_data := _build_showroom_podium(root, mats)
	_build_birds(root, mats, birds)
	var dust := _build_golden_dust(root)

	return {
		"root": root,
		"coins": coins,
		"coins_root": coins_root,
		"showroom_podium": podium_data["root"],
		"podium_spinner": podium_data["spinner"],
		"moving_trains": moving_trains,
		"beacons": beacons,
		"birds": birds,
		"dust_particles": dust,
	}


# ---------------------------------------------------------------------------
# Procedural Textures & Material Library (Compatibility single-scatter safe)
# ---------------------------------------------------------------------------

static func _rng(seed_val: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_val
	return r


static func _heights_to_normal(heights: PackedFloat32Array, w: int, h: int, strength: float) -> ImageTexture:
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


static func _make_soft_shadow_material(alpha: float = 0.46) -> StandardMaterial3D:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		var ny := (float(y) / float(size - 1)) * 2.0 - 1.0
		for x in size:
			var nx := (float(x) / float(size - 1)) * 2.0 - 1.0
			var d := sqrt(nx * nx + ny * ny)
			var a := clampf(1.0 - smoothstep(0.28, 0.98, d), 0.0, 1.0)
			a = a * a * alpha
			img.set_pixel(x, y, Color(0.06, 0.08, 0.16, a))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.render_priority = 1
	return mat


static func _make_lamp_halo_material() -> StandardMaterial3D:
	var size := 64
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		var ny := (float(y) / float(size - 1)) * 2.0 - 1.0
		for x in size:
			var nx := (float(x) / float(size - 1)) * 2.0 - 1.0
			var d := sqrt(nx * nx + ny * ny)
			var a := pow(clampf(1.0 - d, 0.0, 1.0), 2.2) * 0.55
			img.set_pixel(x, y, Color(1.0, 0.84, 0.54, a))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func _make_rust_rail_material() -> StandardMaterial3D:
	var w := 128
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(w * h)
	var r := _rng(412)
	var a := Color("#6E4332")
	var b := Color("#4E352D")
	for y in h:
		for x in w:
			var patch := sin(float(x) * 0.14) * cos(float(y) * 0.09) * 0.5 + 0.5
			var grit := r.randf_range(-0.10, 0.10)
			var col := b.lerp(a, clampf(patch + grit, 0.0, 1.0))
			heights[y * w + x] = clampf(0.5 + patch * 0.25 + grit, 0.0, 1.0)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _heights_to_normal(heights, w, h, 2.0)
	mat.metallic = 0.20
	mat.roughness = 0.82
	mat.uv1_scale = Vector3(1.0, 20.0, 1.0)
	return mat


static func _make_brushed_railhead_material() -> StandardMaterial3D:
	var w := 64
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(w * h)
	var r := _rng(419)
	var base := Color("#9AA3AD")
	for y in h:
		for x in w:
			var streak := sin(float(x) * 0.9) * 0.03 + r.randf_range(-0.025, 0.025)
			heights[y * w + x] = clampf(0.5 + streak * 3.0, 0.0, 1.0)
			img.set_pixel(x, y, Color(
				clampf(base.r + streak, 0.0, 1.0),
				clampf(base.g + streak, 0.0, 1.0),
				clampf(base.b + streak, 0.0, 1.0)
			))
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _heights_to_normal(heights, w, h, 0.8)
	mat.metallic = 0.85
	mat.roughness = 0.25
	mat.rim_enabled = true
	mat.rim = 0.16
	mat.uv1_scale = Vector3(1.0, 18.0, 1.0)
	return mat


static func _make_brick_wall_material() -> StandardMaterial3D:
	var w := 256
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var heights := PackedFloat32Array()
	heights.resize(w * h)
	var r := _rng(707)
	var mortar := Color("#9C9086")
	var brick_a := Color("#7E4C3E")
	var brick_b := Color("#6E3E33")
	for y in h:
		var row := y / 16
		var py := y % 16
		var offset := 16 if (row % 2 == 1) else 0
		for x in w:
			var px := (x + offset) % 32
			var is_mortar := (py < 2 or px < 2)
			if is_mortar:
				img.set_pixel(x, y, mortar * r.randf_range(0.92, 1.04))
				heights[y * w + x] = 0.18
			else:
				var cell_hash: int = absi(((row * 73 + ((x + offset) / 32) * 31) * 1103515245) % 100)
				var base := brick_a.lerp(brick_b, float(cell_hash) / 100.0)
				var grit := r.randf_range(-0.04, 0.04)
				img.set_pixel(x, y, base * (1.0 + grit))
				heights[y * w + x] = 0.72 + grit * 2.0
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.normal_enabled = true
	mat.normal_texture = _heights_to_normal(heights, w, h, 2.5)
	mat.roughness = 0.92
	mat.uv1_scale = Vector3(2.5, 1.5, 1.0)
	return mat


static func _make_red_cream_chevron_material() -> StandardMaterial3D:
	var w := 256
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var red := Color("#E83838")
	var cream := Color("#FFF5E4")
	var border := Color("#232834")
	for y in h:
		for x in w:
			var col := cream
			if x < 5 or x >= w - 5 or y < 5 or y >= h - 5:
				col = border
			else:
				var stripe := int(floor((float(x) + float(y) * 0.85) / 22.0)) % 2
				col = red if stripe == 0 else cream
				if y > 5 and y < 9:
					col = col.lightened(0.08)
				elif y > h - 10 and y < h - 5:
					col = col.darkened(0.14)
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.36
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 0.14
	return mat


static func _make_route_led_material(accent_hex: String) -> StandardMaterial3D:
	var w := 128
	var h := 24
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var bg := Color("#0B101A")
	var led := Color(accent_hex)
	# Crisp readable solid-segment LED banner ("S1" chevron + express bar).
	var rows: Array[String] = [
		"................................",
		"..####...#....####.##..##.#####.",
		".##.....##...##....###.##.##....",
		"..####...#...#####.######.####..",
		".....##..#...##....##.###.##....",
		"..####..###..####..##..##.#####.",
		"................................",
	]
	for y in h:
		var ry := clampi(int(float(y) / float(h) * float(rows.size())), 0, rows.size() - 1)
		for x in w:
			var rx := clampi(int(float(x) / float(w) * 32.0), 0, 31)
			if rows[ry][rx] == "#":
				img.set_pixel(x, y, led)
			else:
				img.set_pixel(x, y, bg)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 1.45
	mat.roughness = 0.25
	return mat


static func _make_poster_billboard_material(bg_a: String, bg_b: String, accent: String, circle_hex: String, seed_id: int) -> StandardMaterial3D:
	var w := 256
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	var ca := Color(bg_a)
	var cb := Color(bg_b)
	var acc := Color(accent)
	var circ := Color(circle_hex)
	for y in h:
		var yn := float(y) / float(h)
		for x in w:
			var xn := float(x) / float(w)
			var col := ca.lerp(cb, xn * 0.75 + yn * 0.25)
			var wave := sin(xn * 12.0 + float(seed_id)) * 0.08
			if absf(yn - (0.72 + wave)) < 0.09:
				col = acc
			# Crisp geometric sunburst rays on left/right
			var dx := xn - (0.28 if seed_id % 2 == 0 else 0.72)
			var dy := (yn - 0.45) * 0.52
			var dist := sqrt(dx * dx + dy * dy)
			if dist < 0.22 and dist > 0.165:
				col = Color("#FFF5E4")
			elif dist <= 0.165:
				col = circ
			# Bold abstract graphic speed bars on opposite half
			var bx := 0.52 if seed_id % 2 == 0 else 0.12
			if xn > bx and xn < bx + 0.34:
				if (yn > 0.26 and yn < 0.36) or (yn > 0.42 and yn < 0.50 and xn < bx + 0.26) or (yn > 0.56 and yn < 0.62 and xn < bx + 0.19):
					col = Color("#FFF5E4")
			if x < 6 or x >= w - 6 or y < 6 or y >= h - 6:
				col = Color("#161D2B")
			img.set_pixel(x, y, col)
	img.generate_mipmaps()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.emission_enabled = true
	mat.emission_texture = mat.albedo_texture
	mat.emission_energy_multiplier = 0.26
	mat.roughness = 0.38
	return mat


static func _make_simple_mat(hex: String, metallic: float = 0.0, roughness: float = 0.75, emit_hex: String = "", emit_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(hex)
	mat.metallic = metallic
	mat.roughness = roughness
	if emit_hex != "" and emit_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = Color(emit_hex)
		mat.emission_energy_multiplier = emit_energy
	return mat


static func _create_material_library() -> Dictionary:
	var ballast := TextureFactory.get_ballast_material().duplicate() as StandardMaterial3D
	ballast.uv1_scale = Vector3(1.0, 1.0, 1.0)  # UVs baked in world meters on trapezoid mesh.

	var sleeper := TextureFactory.get_wood_sleeper_material().duplicate() as StandardMaterial3D
	sleeper.albedo_color = Color("#8D8078")  # Darkens base grain toward creosote #3D3530.

	var wall_conc := TextureFactory.get_concrete_wall_material("#7C746D", Vector3(8.0, 1.6, 1.0))
	var platform_conc := TextureFactory.get_concrete_wall_material("#8E847A", Vector3(1.6, 36.0, 1.0))
	var coping_conc := TextureFactory.get_concrete_wall_material("#A89D91", Vector3(1.0, 18.0, 1.0))

	var coin_shader := load("res://shaders/coin_glint.gdshader") as Shader
	var coin_mat := ShaderMaterial.new()
	coin_mat.shader = coin_shader
	coin_mat.set_shader_parameter("base_color", Color("#FFD83D"))
	coin_mat.set_shader_parameter("shadow_bounce", Color("#F5A524"))
	coin_mat.set_shader_parameter("rim_color", Color("#FFF6B8"))
	coin_mat.set_shader_parameter("shine_speed", 3.2)

	var energy_shader := load("res://shaders/energy_rim.gdshader") as Shader
	var podium_glow := ShaderMaterial.new()
	podium_glow.shader = energy_shader
	podium_glow.set_shader_parameter("base_color", Color("#0EA5E9"))
	podium_glow.set_shader_parameter("glow_color", Color("#38BDF8"))
	podium_glow.set_shader_parameter("pulse_speed", 2.4)

	var train_glass := _make_simple_mat("#1A2736", 0.12, 0.08)
	train_glass.clearcoat_enabled = true
	train_glass.clearcoat = 0.80
	train_glass.clearcoat_roughness = 0.06

	var train_roof := _make_simple_mat("#F5EFE2", 0.05, 0.62)
	var train_roof_trim := _make_simple_mat("#E0D8C8", 0.08, 0.66)

	# Enamel transit liveries with clearcoat sheen.
	var teal_body := TextureFactory.get_train_paint_material("#0D8FA6", "#FFBE3B").duplicate() as StandardMaterial3D
	teal_body.clearcoat_enabled = true
	teal_body.clearcoat = 0.65
	teal_body.clearcoat_roughness = 0.14
	teal_body.roughness = 0.35

	var red_body := TextureFactory.get_train_paint_material("#D94B38", "#FFF2D1").duplicate() as StandardMaterial3D
	red_body.clearcoat_enabled = true
	red_body.clearcoat = 0.65
	red_body.clearcoat_roughness = 0.14
	red_body.roughness = 0.35

	var cobalt_body := TextureFactory.get_train_paint_material("#2A5ED4", "#FF8C24").duplicate() as StandardMaterial3D
	cobalt_body.clearcoat_enabled = true
	cobalt_body.clearcoat = 0.65
	cobalt_body.clearcoat_roughness = 0.14
	cobalt_body.roughness = 0.35

	return {
		"ballast": ballast,
		"earth": _make_simple_mat("#4C413C", 0.0, 0.96),
		"sleeper": sleeper,
		"clip": _make_simple_mat("#353C48", 0.35, 0.52),
		"rail_rust": _make_rust_rail_material(),
		"rail_head": _make_brushed_railhead_material(),
		"third_rail": _make_simple_mat("#262B34", 0.15, 0.72),
		"amber_warn": _make_simple_mat("#D49B2A", 0.0, 0.62),
		"platform": platform_conc,
		"wall_conc": wall_conc,
		"coping": coping_conc,
		"brick": _make_brick_wall_material(),
		"conduit": _make_simple_mat("#343D4D", 0.28, 0.54),
		"catenary": _make_simple_mat("#4A5568", 0.24, 0.54),
		"wire": _make_simple_mat("#788496", 0.45, 0.38),
		"ceramic": _make_simple_mat("#D6D0C4", 0.04, 0.32),
		"lamp_pole": _make_simple_mat("#364050", 0.25, 0.52),
		"lamp_glass": _make_simple_mat("#FFE4A8", 0.0, 0.15, "#FFE4A8", 2.2),
		"lamp_halo": _make_lamp_halo_material(),
		"train_teal": teal_body,
		"train_teal_skirt": _make_simple_mat("#1B3B52", 0.24, 0.46),
		"train_teal_stripe": _make_simple_mat("#FFBE3B", 0.18, 0.34),
		"train_red": red_body,
		"train_red_skirt": _make_simple_mat("#7D231C", 0.24, 0.46),
		"train_red_stripe": _make_simple_mat("#FFF2D1", 0.10, 0.42),
		"train_cobalt": cobalt_body,
		"train_cobalt_skirt": _make_simple_mat("#182B5C", 0.24, 0.46),
		"train_cobalt_stripe": _make_simple_mat("#FF8C24", 0.18, 0.34),
		"train_roof": train_roof,
		"train_roof_trim": train_roof_trim,
		"train_glass": train_glass,
		"train_window_lit": _make_simple_mat("#FFE09E", 0.0, 0.30, "#FFD48A", 0.45),
		"train_frame": _make_simple_mat("#CFD6DE", 0.72, 0.30),
		"train_dark": _make_simple_mat("#262A34", 0.25, 0.72),
		"train_fascia": _make_simple_mat("#18202D", 0.18, 0.36),
		"train_wheel": _make_simple_mat("#8C96A4", 0.80, 0.28),
		"headlight": _make_simple_mat("#FFF2C2", 0.0, 0.10, "#FFF2C2", 2.6),
		"taillight": _make_simple_mat("#FF3B30", 0.0, 0.16, "#FF3B30", 2.0),
		"led_sunline": TextureFactory.get_train_led_material("SUNLINE", "#FFC233"),
		"led_express": TextureFactory.get_train_led_material("EXPRESS", "#FFC233"),
		"led_metro": TextureFactory.get_train_led_material("METRO 01", "#45EEFF"),
		"train_shadow": _make_soft_shadow_material(0.50),
		"billboards": [
			TextureFactory.get_graffiti_billboard_material(0),
			TextureFactory.get_graffiti_billboard_material(1),
			TextureFactory.get_graffiti_billboard_material(2),
			TextureFactory.get_graffiti_billboard_material(3),
		],
		"barrier_board": _make_red_cream_chevron_material(),
		"barrier_leg": _make_simple_mat("#2B303A", 0.24, 0.56),
		"barrier_cap": _make_simple_mat("#FFD02E", 0.08, 0.38),
		"barrier_beacon": _make_simple_mat("#FFAE19", 0.0, 0.16, "#FFAE19", 2.1),
		"coin": coin_mat,
		"podium_metal": _make_simple_mat("#2B364A", 0.72, 0.28),
		"podium_deck": _make_simple_mat("#121A2B", 0.22, 0.42),
		"podium_glow": podium_glow,
		"podium_gold": _make_simple_mat("#FFD02E", 0.42, 0.28, "#FFB800", 0.65),
		"bark": _make_simple_mat("#664532", 0.0, 0.90),
		"leaf_dark": _make_simple_mat("#3F7035", 0.0, 0.80),
		"leaf_mid": _make_simple_mat("#5E943D", 0.0, 0.76),
		"leaf_sun": _make_simple_mat("#8FC44F", 0.0, 0.70),
		"bird": _make_simple_mat("#242838", 0.0, 0.85),
		"beacon_red": _make_simple_mat("#FF3B30", 0.0, 0.20, "#FF3B30", 2.2),
		"viaduct_conc": _make_simple_mat("#635E64", 0.0, 0.90),
		"viaduct_trim": _make_simple_mat("#777175", 0.0, 0.84),
		"bldg_fg": [
			TextureFactory.get_building_facade_material("#B26A4F", "#FFD48A", 11),
			TextureFactory.get_building_facade_material("#B99771", "#FFD48A", 23),
			TextureFactory.get_building_facade_material("#4E5E7A", "#FFD48A", 37),
		],
		"bldg_mid": [
			TextureFactory.get_building_facade_material("#7A7385", "#FFCA7A", 51),
			TextureFactory.get_building_facade_material("#917777", "#FFCA7A", 67),
			TextureFactory.get_building_facade_material("#5E6982", "#FFCA7A", 83),
		],
		"bldg_cornice_fg": _make_simple_mat("#C4B198", 0.0, 0.82),
		"bldg_cornice_mid": _make_simple_mat("#A6908D", 0.0, 0.86),
		"bldg_far_a": _make_simple_mat("#A88683", 0.0, 0.92),
		"bldg_far_b": _make_simple_mat("#967E8A", 0.0, 0.92),
		"water_tower": _make_simple_mat("#7C5A46", 0.0, 0.86),
		"roof_prop": _make_simple_mat("#5A6070", 0.22, 0.62),
	}


# ---------------------------------------------------------------------------
# Geometry Helpers (clockwise front-face winding guard for Godot SurfaceTool)
# ---------------------------------------------------------------------------

static func _add_quad(
	st: SurfaceTool,
	a: Vector3,
	b: Vector3,
	c: Vector3,
	d: Vector3,
	n: Vector3,
	u0: Vector2,
	u1: Vector2,
	u2: Vector2,
	u3: Vector2
) -> void:
	var tri_n := (b - a).cross(c - a)
	if tri_n.dot(n) < 0.0:
		st.set_normal(n); st.set_uv(u0); st.add_vertex(a)
		st.set_normal(n); st.set_uv(u1); st.add_vertex(b)
		st.set_normal(n); st.set_uv(u2); st.add_vertex(c)
		st.set_normal(n); st.set_uv(u0); st.add_vertex(a)
		st.set_normal(n); st.set_uv(u2); st.add_vertex(c)
		st.set_normal(n); st.set_uv(u3); st.add_vertex(d)
	else:
		st.set_normal(n); st.set_uv(u0); st.add_vertex(a)
		st.set_normal(n); st.set_uv(u2); st.add_vertex(c)
		st.set_normal(n); st.set_uv(u1); st.add_vertex(b)
		st.set_normal(n); st.set_uv(u0); st.add_vertex(a)
		st.set_normal(n); st.set_uv(u3); st.add_vertex(d)
		st.set_normal(n); st.set_uv(u2); st.add_vertex(c)


static func _make_box_node(
	size: Vector3,
	pos: Vector3,
	mat: Material,
	cast_shadows: bool = true,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _make_cyl_node(
	r_top: float,
	r_bot: float,
	height: float,
	radial_segs: int,
	pos: Vector3,
	mat: Material,
	cast_shadows: bool = true,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = height
	cm.radial_segments = radial_segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func _build_extruded_profile(profile: Array[Vector2], length: float, u_scale: float = 0.25, v_scale: float = 0.15) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half_l := length * 0.5
	var n_pts := profile.size()
	var perim := 0.0
	for i in n_pts:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[(i + 1) % n_pts]
		var edge := b - a
		var elen := edge.length()
		if elen < 0.0001:
			continue
		var n2 := Vector2(edge.y, -edge.x).normalized()
		# Ensure outward normal relative to centroid (0, avg_y).
		var mid := (a + b) * 0.5
		var center := Vector2(0.0, 0.0)
		for p: Vector2 in profile:
			center += p
		center /= float(n_pts)
		if n2.dot(mid - center) < 0.0:
			n2 = -n2
		var n3 := Vector3(n2.x, n2.y, 0.0).normalized()
		var p0 := Vector3(a.x, a.y, half_l)
		var p1 := Vector3(b.x, b.y, half_l)
		var p2 := Vector3(b.x, b.y, -half_l)
		var p3 := Vector3(a.x, a.y, -half_l)
		var u0 := perim * u_scale
		var u1 := (perim + elen) * u_scale
		_add_quad(st, p0, p1, p2, p3, n3, Vector2(u0, 0.0), Vector2(u1, 0.0), Vector2(u1, length * v_scale), Vector2(u0, length * v_scale))
		perim += elen

	# Fan caps front (+Z) and back (-Z).
	var c2 := Vector2.ZERO
	for p: Vector2 in profile:
		c2 += p
	c2 /= float(n_pts)
	var cf := Vector3(c2.x, c2.y, half_l)
	var cb := Vector3(c2.x, c2.y, -half_l)
	for i in n_pts:
		var a: Vector2 = profile[i]
		var b: Vector2 = profile[(i + 1) % n_pts]
		var pf0 := Vector3(a.x, a.y, half_l)
		var pf1 := Vector3(b.x, b.y, half_l)
		var nf := Vector3(0.0, 0.0, 1.0)
		var tri_nf := (pf1 - cf).cross(pf0 - cf)
		if tri_nf.dot(nf) < 0.0:
			st.set_normal(nf); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(cf)
			st.set_normal(nf); st.set_uv(Vector2(a.x * 0.25 + 0.5, a.y * 0.25 + 0.5)); st.add_vertex(pf1)
			st.set_normal(nf); st.set_uv(Vector2(b.x * 0.25 + 0.5, b.y * 0.25 + 0.5)); st.add_vertex(pf0)
		else:
			st.set_normal(nf); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(cf)
			st.set_normal(nf); st.set_uv(Vector2(a.x * 0.25 + 0.5, a.y * 0.25 + 0.5)); st.add_vertex(pf0)
			st.set_normal(nf); st.set_uv(Vector2(b.x * 0.25 + 0.5, b.y * 0.25 + 0.5)); st.add_vertex(pf1)

		var pb0 := Vector3(a.x, a.y, -half_l)
		var pb1 := Vector3(b.x, b.y, -half_l)
		var nb := Vector3(0.0, 0.0, -1.0)
		var tri_nb := (pb1 - cb).cross(pb0 - cb)
		if tri_nb.dot(nb) < 0.0:
			st.set_normal(nb); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(cb)
			st.set_normal(nb); st.set_uv(Vector2(a.x * 0.25 + 0.5, a.y * 0.25 + 0.5)); st.add_vertex(pb1)
			st.set_normal(nb); st.set_uv(Vector2(b.x * 0.25 + 0.5, b.y * 0.25 + 0.5)); st.add_vertex(pb0)
		else:
			st.set_normal(nb); st.set_uv(Vector2(0.5, 0.5)); st.add_vertex(cb)
			st.set_normal(nb); st.set_uv(Vector2(a.x * 0.25 + 0.5, a.y * 0.25 + 0.5)); st.add_vertex(pb0)
			st.set_normal(nb); st.set_uv(Vector2(b.x * 0.25 + 0.5, b.y * 0.25 + 0.5)); st.add_vertex(pb1)

	return st.commit()


# ---------------------------------------------------------------------------
# Corridor, Ballast, Sleepers, Fasteners & Split Steel/Rust Rails
# ---------------------------------------------------------------------------

static func _build_corridor_and_ballast(root: Node3D, mats: Dictionary) -> void:
	# Wide warm earth sub-base so zero sky void ever leaks under the horizon.
	var earth := _make_box_node(Vector3(380.0, 0.1, 380.0), Vector3(0.0, GROUND_SUB_Y - 0.05, -80.0), mats["earth"], false)
	root.add_child(earth)

	# Trapezoid gravel ballast bed with sloped shoulders.
	var profile: Array[Vector2] = [
		Vector2(-5.30, GROUND_SUB_Y),
		Vector2(-4.48, BALLAST_TOP_Y),
		Vector2(4.48, BALLAST_TOP_Y),
		Vector2(5.30, GROUND_SUB_Y),
	]
	var ballast_mesh := _build_extruded_profile(profile, TRACK_LENGTH, 0.34, 0.24)
	var ballast := MeshInstance3D.new()
	ballast.name = "BallastBed"
	ballast.mesh = ballast_mesh
	ballast.material_override = mats["ballast"]
	ballast.position = Vector3(0.0, 0.0, TRACK_Z_CENTER)
	ballast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ballast)

	# Subtle darker central ballast crowns under each lane for instant track lane separation.
	for lx: float in LANES:
		var crown_prof: Array[Vector2] = [
			Vector2(-1.38, BALLAST_TOP_Y - 0.005),
			Vector2(-1.12, BALLAST_TOP_Y + 0.022),
			Vector2(1.12, BALLAST_TOP_Y + 0.022),
			Vector2(1.38, BALLAST_TOP_Y - 0.005),
		]
		var cm := _build_extruded_profile(crown_prof, TRACK_LENGTH, 0.42, 0.26)
		var ci := MeshInstance3D.new()
		ci.mesh = cm
		ci.material_override = mats["ballast"]
		ci.position = Vector3(lx, 0.0, TRACK_Z_CENTER)
		ci.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(ci)


static func _build_sleepers_and_clips(root: Node3D, mats: Dictionary) -> void:
	# Chamfered timber sleeper profile (cross-section in XY, extruded 2.24 m along X by rotating Y=90°).
	var tie_prof: Array[Vector2] = [
		Vector2(-0.125, 0.0),
		Vector2(0.125, 0.0),
		Vector2(0.112, 0.058),
		Vector2(0.095, 0.073),
		Vector2(-0.095, 0.073),
		Vector2(-0.112, 0.058),
	]
	var tie_mesh := _build_extruded_profile(tie_prof, 2.24, 0.9, 0.65)
	var count_per_lane := int(TRACK_LENGTH / SLEEPER_PITCH)
	var total := count_per_lane * LANES.size()

	var mm_ties := MultiMesh.new()
	mm_ties.transform_format = MultiMesh.TRANSFORM_3D
	mm_ties.mesh = tie_mesh
	mm_ties.instance_count = total

	var clip_mesh := BoxMesh.new()
	clip_mesh.size = Vector3(0.20, 0.022, 0.16)
	var mm_clips := MultiMesh.new()
	mm_clips.transform_format = MultiMesh.TRANSFORM_3D
	mm_clips.mesh = clip_mesh
	mm_clips.instance_count = total * 2

	var r := _rng(909)
	var tie_idx := 0
	var clip_idx := 0
	var rot_y := Basis(Vector3.UP, PI * 0.5)
	for lx: float in LANES:
		for i in count_per_lane:
			var z := TRACK_Z_START - float(i) * SLEEPER_PITCH
			var yaw_jitter := r.randf_range(-0.008, 0.008)
			var b := Basis(Vector3.UP, PI * 0.5 + yaw_jitter)
			mm_ties.set_instance_transform(tie_idx, Transform3D(b, Vector3(lx, BALLAST_TOP_Y + 0.002, z)))
			tie_idx += 1
			for side: float in [-HALF_GAUGE, HALF_GAUGE]:
				mm_clips.set_instance_transform(
					clip_idx,
					Transform3D(Basis.IDENTITY, Vector3(lx + side, SLEEPER_TOP_Y + 0.004, z))
				)
				clip_idx += 1
	# Keep rot_y silence-free by reusing.
	var _unused := rot_y

	var ties_node := MultiMeshInstance3D.new()
	ties_node.name = "SleepersMultiMesh"
	ties_node.multimesh = mm_ties
	ties_node.material_override = mats["sleeper"]
	ties_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(ties_node)

	var clips_node := MultiMeshInstance3D.new()
	clips_node.name = "RailClipsMultiMesh"
	clips_node.multimesh = mm_clips
	clips_node.material_override = mats["clip"]
	clips_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(clips_node)


static func _build_split_rails_and_third_rail(root: Node3D, mats: Dictionary) -> void:
	var rail_foot_prof: Array[Vector2] = [
		Vector2(-0.072, SLEEPER_TOP_Y),
		Vector2(0.072, SLEEPER_TOP_Y),
		Vector2(0.056, RAIL_FOOT_TOP_Y),
		Vector2(-0.056, RAIL_FOOT_TOP_Y),
	]
	var rail_web_prof: Array[Vector2] = [
		Vector2(-0.017, RAIL_FOOT_TOP_Y),
		Vector2(0.017, RAIL_FOOT_TOP_Y),
		Vector2(0.017, RAIL_WEB_TOP_Y),
		Vector2(-0.017, RAIL_WEB_TOP_Y),
	]
	var rail_head_prof: Array[Vector2] = [
		Vector2(-0.036, RAIL_WEB_TOP_Y),
		Vector2(0.036, RAIL_WEB_TOP_Y),
		Vector2(0.038, RAILHEAD_TOP_Y - 0.014),
		Vector2(0.025, RAILHEAD_TOP_Y),
		Vector2(-0.025, RAILHEAD_TOP_Y),
		Vector2(-0.038, RAILHEAD_TOP_Y - 0.014),
	]

	var foot_mesh := _build_extruded_profile(rail_foot_prof, TRACK_LENGTH, 1.0, 0.25)
	var web_mesh := _build_extruded_profile(rail_web_prof, TRACK_LENGTH, 1.0, 0.25)
	var head_mesh := _build_extruded_profile(rail_head_prof, TRACK_LENGTH, 1.0, 0.25)

	var rails_root := Node3D.new()
	rails_root.name = "SteelRails"
	root.add_child(rails_root)

	for lx: float in LANES:
		for side: float in [-HALF_GAUGE, HALF_GAUGE]:
			var rx := lx + side
			for part: Array in [[foot_mesh, mats["rail_rust"]], [web_mesh, mats["rail_rust"]], [head_mesh, mats["rail_head"]]]:
				var mi := MeshInstance3D.new()
				mi.mesh = part[0] as Mesh
				mi.material_override = part[1] as Material
				mi.position = Vector3(rx, 0.0, TRACK_Z_CENTER)
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				rails_root.add_child(mi)

	# Low insulated third-rail shroud flanking the corridor edges for transit realism.
	for s: float in [-1.0, 1.0]:
		var tx := s * 4.18
		rails_root.add_child(_make_box_node(Vector3(0.24, 0.12, TRACK_LENGTH), Vector3(tx, 0.22, TRACK_Z_CENTER), mats["third_rail"], false))
		rails_root.add_child(_make_box_node(Vector3(0.28, 0.04, TRACK_LENGTH), Vector3(tx, 0.29, TRACK_Z_CENTER), mats["amber_warn"], false))


# ---------------------------------------------------------------------------
# Concrete Platforms, Retaining Walls, Pilasters, Conduits & Billboards
# ---------------------------------------------------------------------------

static func _build_platforms_walls_and_billboards(root: Node3D, mats: Dictionary) -> void:
	var env_root := Node3D.new()
	env_root.name = "PlatformsAndWalls"
	root.add_child(env_root)

	for side: float in [-1.0, 1.0]:
		# Platform slab (outer corridor clearance |X|=4.60 m leaves clean 0.60 m gap to train sides).
		var plat_x := side * 6.50
		env_root.add_child(_make_box_node(Vector3(3.80, 1.37, TRACK_LENGTH), Vector3(plat_x, PLATFORM_Y - 0.685, TRACK_Z_CENTER), mats["platform"], true))

		# Beveled concrete coping edge overhanging platform lip.
		env_root.add_child(_make_box_node(Vector3(0.46, 0.13, TRACK_LENGTH), Vector3(side * 4.66, PLATFORM_Y + 0.015, TRACK_Z_CENTER), mats["coping"], true))
		# Amber safety tactile warning strip along edge.
		env_root.add_child(_make_box_node(Vector3(0.26, 0.025, TRACK_LENGTH), Vector3(side * 5.04, PLATFORM_Y + 0.012, TRACK_Z_CENTER), mats["amber_warn"], false))

		# Raised concrete retaining wall behind platform with coping cap.
		var wall_x := side * 8.65
		env_root.add_child(_make_box_node(Vector3(0.90, 3.65, TRACK_LENGTH), Vector3(wall_x, PLATFORM_Y + 1.825, TRACK_Z_CENTER), mats["wall_conc"], true))
		env_root.add_child(_make_box_node(Vector3(1.22, 0.28, TRACK_LENGTH), Vector3(wall_x - side * 0.08, PLATFORM_Y + 3.74, TRACK_Z_CENTER), mats["coping"], true))
		# Upper embankment planter deck behind retaining wall.
		env_root.add_child(_make_box_node(Vector3(3.2, 0.40, TRACK_LENGTH), Vector3(side * 10.5, PLATFORM_Y + 3.45, TRACK_Z_CENTER), mats["wall_conc"], false))

		# Recessed weathered brick arcade panels + chamfered pilasters every 8 m.
		var z := TRACK_Z_START - 6.0
		var bay_idx := 0
		while z > TRACK_Z_END + 4.0:
			# Pilaster column with base plinth and top capital.
			var px := side * 8.08
			env_root.add_child(_make_box_node(Vector3(0.42, 3.48, 0.68), Vector3(px, PLATFORM_Y + 1.74, z), mats["wall_conc"], true))
			env_root.add_child(_make_box_node(Vector3(0.56, 0.28, 0.84), Vector3(px, PLATFORM_Y + 0.14, z), mats["coping"], false))
			env_root.add_child(_make_box_node(Vector3(0.56, 0.26, 0.86), Vector3(px, PLATFORM_Y + 3.48, z), mats["coping"], false))

			# Alternating red-brick inset bay panels.
			if bay_idx % 2 == 0 and z - 4.0 > TRACK_Z_END + 8.0:
				env_root.add_child(_make_box_node(Vector3(0.14, 2.72, 6.20), Vector3(side * 8.16, PLATFORM_Y + 1.52, z - 4.0), mats["brick"], false))
			bay_idx += 1
			z -= 8.0

		# Dual horizontal cable conduits + brackets running down retaining wall.
		for cy: float in [PLATFORM_Y + 0.62, PLATFORM_Y + 0.88]:
			env_root.add_child(_make_cyl_node(0.055, 0.055, TRACK_LENGTH, 8, Vector3(side * 7.88, cy, TRACK_Z_CENTER), mats["conduit"], false, Vector3(90.0, 0.0, 0.0)))

	# Vibrant framed transit billboards mounted cleanly along retaining walls.
	var bb_specs: Array[Dictionary] = [
		{"side": -1.0, "z": -13.0, "mat": 0},
		{"side": 1.0, "z": -18.5, "mat": 2},
		{"side": -1.0, "z": -38.0, "mat": 1},
		{"side": 1.0, "z": -46.0, "mat": 3},
		{"side": -1.0, "z": -70.0, "mat": 2},
		{"side": 1.0, "z": -76.0, "mat": 0},
	]
	var billboards_arr: Array = mats["billboards"]
	for spec: Dictionary in bb_specs:
		var bb := _build_billboard(billboards_arr[int(spec["mat"])] as Material, mats)
		var side := float(spec["side"])
		bb.position = Vector3(side * 7.80, PLATFORM_Y + 2.38, float(spec["z"]))
		bb.rotation_degrees = Vector3(0.0, 90.0 if side < 0.0 else -90.0, 0.0)
		env_root.add_child(bb)


static func _build_billboard(art_mat: Material, mats: Dictionary) -> Node3D:
	var n := Node3D.new()
	# Solid steel backing plate + separate beveled outer frame rails.
	n.add_child(_make_box_node(Vector3(5.68, 2.74, 0.18), Vector3(0.0, 0.0, -0.06), mats["conduit"], true))
	n.add_child(_make_box_node(Vector3(5.76, 0.16, 0.26), Vector3(0.0, 1.38, 0.04), mats["catenary"], true))
	n.add_child(_make_box_node(Vector3(5.76, 0.16, 0.26), Vector3(0.0, -1.38, 0.04), mats["catenary"], true))
	n.add_child(_make_box_node(Vector3(0.18, 2.70, 0.26), Vector3(-2.82, 0.0, 0.04), mats["catenary"], true))
	n.add_child(_make_box_node(Vector3(0.18, 2.70, 0.26), Vector3(2.82, 0.0, 0.04), mats["catenary"], true))
	# Recessed crisp poster QuadMesh facing +Z (zero box UV side stretching!).
	var poster := MeshInstance3D.new()
	var pq := QuadMesh.new()
	pq.size = Vector2(5.46, 2.58)
	poster.mesh = pq
	poster.material_override = art_mat
	poster.position = Vector3(0.0, 0.0, 0.048)
	poster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(poster)
	# Twin steel stanchions below frame + diagonal rear gusset.
	for sx: float in [-1.85, 1.85]:
		n.add_child(_make_box_node(Vector3(0.20, 2.30, 0.20), Vector3(sx, -1.42, -0.18), mats["conduit"], false))
		n.add_child(_make_box_node(Vector3(0.09, 0.09, 0.56), Vector3(sx, -1.16, 0.18), mats["conduit"], false, Vector3(22.0, 0.0, 0.0)))
	# Maintenance catwalk ledge + thin safety rail below poster.
	n.add_child(_make_box_node(Vector3(5.82, 0.09, 0.50), Vector3(0.0, -1.42, 0.24), mats["conduit"], false))
	n.add_child(_make_box_node(Vector3(5.80, 0.05, 0.05), Vector3(0.0, -1.04, 0.46), mats["catenary"], false))
	# Top twin angled floodlight bracket arms & hooded warm lamps.
	for fx: float in [-1.65, 1.65]:
		n.add_child(_make_box_node(Vector3(0.07, 0.07, 0.68), Vector3(fx, 1.48, 0.34), mats["conduit"], false, Vector3(-18.0, 0.0, 0.0)))
		n.add_child(_make_box_node(Vector3(0.34, 0.11, 0.20), Vector3(fx, 1.40, 0.66), mats["catenary"], false, Vector3(24.0, 0.0, 0.0)))
		n.add_child(_make_box_node(Vector3(0.28, 0.06, 0.15), Vector3(fx, 1.35, 0.66), mats["lamp_glass"], false, Vector3(24.0, 0.0, 0.0)))
	return n


# ---------------------------------------------------------------------------
# Overhead Steel Catenary Gantry Arches (Underside Y = 7.05 m, Pitch = 18 m)
# ---------------------------------------------------------------------------

static func _build_catenary_gantries(root: Node3D, mats: Dictionary) -> void:
	var g_root := Node3D.new()
	g_root.name = "CatenaryGantries"
	root.add_child(g_root)

	# Start overhead gantries cleanly at z = -18 m so ZERO foreground insulator photobombs SUNLINE logo!
	var z_positions: Array[float] = [-18.0, -36.0, -54.0, -72.0, -90.0, -108.0, -126.0, -144.0]
	for z: float in z_positions:
		var arch := _build_single_gantry(mats)
		arch.position = Vector3(0.0, 0.0, z)
		g_root.add_child(arch)

	# Contact wires start cleanly at z = -18 m (length 147 m, center -91.5 m) — zero wire bisecting sky/UI!
	var wire_len := 147.0
	var wire_z := -91.5
	var wire_mat := mats["wire"] as Material
	# Outer lanes: delicate thin metallic-grey single wire.
	for lx: float in [-2.80, 2.80]:
		g_root.add_child(_make_cyl_node(0.0062, 0.0062, wire_len, 6, Vector3(lx, 6.72, wire_z), wire_mat, false, Vector3(90.0, 0.0, 0.0)))
	# Center lane: twin thinner offset wires so NO thick black line bisects center TRACK PREVIEW [C] pill!
	for ox: float in [-0.34, 0.34]:
		g_root.add_child(_make_cyl_node(0.0052, 0.0052, wire_len, 6, Vector3(ox, 6.74, wire_z), wire_mat, false, Vector3(90.0, 0.0, 0.0)))


static func _build_single_gantry(mats: Dictionary) -> Node3D:
	var a := Node3D.new()
	var steel := mats["catenary"] as Material
	var mast_x := 5.28
	var beam_bot := CATENARY_UNDERSIDE_Y
	var beam_top := CATENARY_UNDERSIDE_Y + 0.72
	var mast_h := beam_top - PLATFORM_Y

	for side: float in [-1.0, 1.0]:
		var mx := side * mast_x
		# Concrete pedestal plinth & steel bolted baseplate.
		a.add_child(_make_box_node(Vector3(0.76, 0.48, 0.76), Vector3(mx, PLATFORM_Y + 0.24, 0.0), mats["coping"], true))
		a.add_child(_make_box_node(Vector3(0.58, 0.08, 0.58), Vector3(mx, PLATFORM_Y + 0.52, 0.0), mats["conduit"], false))

		# Tapered H-beam twin flanges + inner web.
		a.add_child(_make_box_node(Vector3(0.11, mast_h - 0.50, 0.34), Vector3(mx - 0.16, PLATFORM_Y + 0.52 + (mast_h - 0.50) * 0.5, 0.0), steel, true))
		a.add_child(_make_box_node(Vector3(0.11, mast_h - 0.50, 0.34), Vector3(mx + 0.16, PLATFORM_Y + 0.52 + (mast_h - 0.50) * 0.5, 0.0), steel, true))
		a.add_child(_make_box_node(Vector3(0.24, mast_h - 0.50, 0.08), Vector3(mx, PLATFORM_Y + 0.52 + (mast_h - 0.50) * 0.5, 0.0), steel, false))

		# Horizontal lacing bars up the mast.
		for step in range(1, 6):
			var ly := PLATFORM_Y + 0.85 + float(step) * 1.05
			a.add_child(_make_box_node(Vector3(0.42, 0.08, 0.16), Vector3(mx, ly, 0.0), steel, false))

		# Diagonal corner gusset knee brace into cross-beam.
		a.add_child(_make_box_node(Vector3(1.55, 0.14, 0.20), Vector3(side * (mast_x - 0.72), beam_bot - 0.52, 0.0), steel, false, Vector3(0.0, 0.0, side * -40.0)))

	# Overhead lattice truss cross-beam (bottom strictly at Y = 7.05 m).
	var span := mast_x * 2.0 + 0.50
	a.add_child(_make_box_node(Vector3(span, 0.16, 0.36), Vector3(0.0, beam_bot + 0.08, 0.0), steel, true))
	a.add_child(_make_box_node(Vector3(span, 0.16, 0.36), Vector3(0.0, beam_top - 0.08, 0.0), steel, true))
	# Diagonal truss web struts along the beam.
	var x := -mast_x + 0.65
	var flip := 1.0
	while x < mast_x - 0.40:
		a.add_child(_make_box_node(Vector3(0.92, 0.07, 0.08), Vector3(x, beam_bot + 0.36, 0.0), steel, false, Vector3(0.0, 0.0, flip * 38.0)))
		x += 0.90
		flip = -flip

	# Compact sleek ceramic insulator stacks mounted snugly beneath cross-beam.
	for lx: float in [-2.80, 2.80]:
		a.add_child(_make_cyl_node(0.032, 0.032, 0.38, 6, Vector3(lx, 6.88, 0.0), steel, false))
		for dy: float in [0.0, 0.11]:
			a.add_child(_make_cyl_node(0.09, 0.09, 0.05, 8, Vector3(lx, 6.78 + dy, 0.0), mats["ceramic"], false))
		a.add_child(_make_box_node(Vector3(0.24, 0.05, 0.09), Vector3(lx, 6.71, 0.0), mats["conduit"], false))
	# Center twin offset hangers matching twin contact wires cleanly.
	for ox: float in [-0.34, 0.34]:
		a.add_child(_make_cyl_node(0.026, 0.026, 0.34, 6, Vector3(ox, 6.90, 0.0), steel, false))
		a.add_child(_make_cyl_node(0.075, 0.075, 0.05, 8, Vector3(ox, 6.82, 0.0), mats["ceramic"], false))

	return a


# ---------------------------------------------------------------------------
# Street Lamp Posts with Curved Arms & Warm Sodium/Amber Glow
# ---------------------------------------------------------------------------

static func _build_street_lamps(root: Node3D, mats: Dictionary) -> void:
	var l_root := Node3D.new()
	l_root.name = "StreetLamps"
	root.add_child(l_root)

	var z := 2.0
	while z > -118.0:
		for side: float in [-1.0, 1.0]:
			var lamp := _build_single_lamp(mats)
			lamp.position = Vector3(side * 5.88, PLATFORM_Y, z)
			lamp.rotation_degrees = Vector3(0.0, 0.0 if side < 0.0 else 180.0, 0.0)
			l_root.add_child(lamp)
		z -= 12.0


static func _build_single_lamp(mats: Dictionary) -> Node3D:
	var n := Node3D.new()
	# Stepped octagonal base plinth.
	n.add_child(_make_cyl_node(0.18, 0.24, 0.42, 8, Vector3(0.0, 0.21, 0.0), mats["lamp_pole"], true))
	n.add_child(_make_cyl_node(0.13, 0.17, 0.14, 8, Vector3(0.0, 0.48, 0.0), mats["lamp_pole"], false))
	# Tapered fluted pole shaft + decorative mid collar.
	n.add_child(_make_cyl_node(0.062, 0.095, 3.85, 10, Vector3(0.0, 2.40, 0.0), mats["lamp_pole"], true))
	n.add_child(_make_cyl_node(0.105, 0.105, 0.12, 10, Vector3(0.0, 2.25, 0.0), mats["catenary"], false))
	# Curved gooseneck arm reaching inward (+X in local coords).
	n.add_child(_make_box_node(Vector3(0.55, 0.08, 0.08), Vector3(0.24, 4.46, 0.0), mats["lamp_pole"], false, Vector3(0.0, 0.0, 32.0)))
	n.add_child(_make_box_node(Vector3(0.58, 0.07, 0.07), Vector3(0.70, 4.66, 0.0), mats["lamp_pole"], false, Vector3(0.0, 0.0, 8.0)))
	n.add_child(_make_box_node(Vector3(0.36, 0.065, 0.065), Vector3(1.12, 4.64, 0.0), mats["lamp_pole"], false, Vector3(0.0, 0.0, -14.0)))
	# Hooded luminaire cap + glowing amber glass diffuser.
	n.add_child(_make_box_node(Vector3(0.46, 0.12, 0.28), Vector3(1.30, 4.58, 0.0), mats["catenary"], true))
	n.add_child(_make_box_node(Vector3(0.36, 0.11, 0.22), Vector3(1.30, 4.49, 0.0), mats["lamp_glass"], false))
	# Soft warm additive halo billboard.
	var halo := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.45, 1.45)
	halo.mesh = qm
	halo.material_override = mats["lamp_halo"]
	halo.position = Vector3(1.30, 4.42, 0.0)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(halo)
	return n


# ---------------------------------------------------------------------------
# R160-Inspired Stylized Metro Trains (2.40 x 3.05 x 14.50 m, multi-part!)
# ---------------------------------------------------------------------------

static func _build_trains(root: Node3D, mats: Dictionary, moving_trains: Array[Dictionary]) -> void:
	var t_root := Node3D.new()
	t_root.name = "MetroTrains"
	root.add_child(t_root)

	# Stationary framing trains (hero lane clear near z = 0!).
	var left_red := _build_metro_train("red", mats)
	left_red.position = Vector3(LANES[0], 0.0, -17.5)
	t_root.add_child(left_red)

	var right_teal := _build_metro_train("teal", mats)
	right_teal.position = Vector3(LANES[2], 0.0, -23.0)
	t_root.add_child(right_teal)

	# Deep center cobalt train far down the track for dramatic leading-line depth.
	var center_cobalt := _build_metro_train("cobalt", mats)
	center_cobalt.position = Vector3(LANES[1], 0.0, -49.0)
	t_root.add_child(center_cobalt)

	# Far left teal express gliding visibly faster along rear stretch (never hits parked train).
	var far_left_express := _build_metro_train("teal", mats)
	far_left_express.position = Vector3(LANES[0], 0.0, -58.0)
	t_root.add_child(far_left_express)
	moving_trains.append({
		"node": far_left_express,
		"axis": "z",
		"speed": 18.0,
		"min": -120.0,
		"max": -36.0,
		"dir": 1.0,
	})

	# Far right red express gliding visibly faster down track so idle frames A vs B clearly shift!
	var far_right_express := _build_metro_train("red", mats)
	far_right_express.position = Vector3(LANES[2], 0.0, -70.0)
	t_root.add_child(far_right_express)
	moving_trains.append({
		"node": far_right_express,
		"axis": "z",
		"speed": 21.0,
		"min": -128.0,
		"max": -42.0,
		"dir": 1.0,
	})


static func _build_metro_train(livery: String, mats: Dictionary) -> Node3D:
	var t := Node3D.new()
	var body_mat: Material = mats["train_teal"]
	var skirt_mat: Material = mats["train_teal_skirt"]
	var stripe_mat: Material = mats["train_teal_stripe"]
	var led_mat: Material = mats["led_sunline"]
	if livery == "red":
		body_mat = mats["train_red"]
		skirt_mat = mats["train_red_skirt"]
		stripe_mat = mats["train_red_stripe"]
		led_mat = mats["led_express"]
	elif livery == "cobalt":
		body_mat = mats["train_cobalt"]
		skirt_mat = mats["train_cobalt_skirt"]
		stripe_mat = mats["train_cobalt_stripe"]
		led_mat = mats["led_metro"]

	# 1. Grounding soft contact shadow strip (unshaded, >= 0.028 m above sleeper top!).
	var shadow := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2.86, 15.6)
	shadow.mesh = qm
	shadow.material_override = mats["train_shadow"]
	shadow.position = Vector3(0.0, TRAIN_SHADOW_Y, 0.0)
	shadow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	t.add_child(shadow)

	# 2. Dark undercarriage chassis + dual bogies + 8 flanged steel wheels on railhead.
	t.add_child(_make_box_node(Vector3(1.96, 0.34, 13.80), Vector3(0.0, 0.72, 0.0), mats["train_dark"], true))
	for bz: float in [-4.55, 4.55]:
		# Bogie side frames & center bolster.
		t.add_child(_make_box_node(Vector3(1.92, 0.24, 2.35), Vector3(0.0, 0.54, bz), mats["train_dark"], true))
		for side: float in [-1.0, 1.0]:
			# Twin coil spring pods.
			t.add_child(_make_cyl_node(0.11, 0.11, 0.22, 8, Vector3(side * 0.88, 0.62, bz), mats["conduit"], false))
		for wz: float in [-0.82, 0.82]:
			# Steel axle bar.
			t.add_child(_make_cyl_node(0.075, 0.075, 1.56, 8, Vector3(0.0, RAILHEAD_TOP_Y + 0.34, bz + wz), mats["train_dark"], false, Vector3(0.0, 0.0, 90.0)))
			for side: float in [-1.0, 1.0]:
				var wx := side * HALF_GAUGE
				var wy := RAILHEAD_TOP_Y + 0.34
				t.add_child(_make_cyl_node(0.34, 0.34, 0.11, 14, Vector3(wx, wy, bz + wz), mats["train_wheel"], true, Vector3(0.0, 0.0, 90.0)))
				# Inner flange rim.
				t.add_child(_make_cyl_node(0.38, 0.38, 0.03, 14, Vector3(wx - side * 0.06, wy, bz + wz), mats["train_wheel"], false, Vector3(0.0, 0.0, 90.0)))

	# 3. Sculpted tapered body shell (slight tumblehome profile — NOT a flat brick!).
	var body_prof: Array[Vector2] = [
		Vector2(-1.12, 0.86),
		Vector2(1.12, 0.86),
		Vector2(1.20, 1.08),
		Vector2(1.20, 2.52),
		Vector2(1.14, 2.86),
		Vector2(-1.14, 2.86),
		Vector2(-1.20, 2.52),
		Vector2(-1.20, 1.08),
	]
	var body_mesh := _build_extruded_profile(body_prof, 13.90, 0.12, 0.25)
	var body_node := MeshInstance3D.new()
	body_node.mesh = body_mesh
	body_node.material_override = body_mat
	body_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	t.add_child(body_node)

	# Contrasting lower skirt + bold painted side accent stripe.
	t.add_child(_make_box_node(Vector3(2.43, 0.28, 13.96), Vector3(0.0, 0.99, 0.0), skirt_mat, false))
	t.add_child(_make_box_node(Vector3(2.44, 0.16, 13.96), Vector3(0.0, 1.54, 0.0), stripe_mat, false))

	# 4. Rounded cream transit roof (#F5EFE2) with extruded arch cap + side drip gutters.
	var roof_prof: Array[Vector2] = [
		Vector2(-1.16, 2.84),
		Vector2(1.16, 2.84),
		Vector2(1.06, 3.04),
		Vector2(0.76, 3.20),
		Vector2(0.0, 3.27),
		Vector2(-0.76, 3.20),
		Vector2(-1.06, 3.04),
	]
	var roof_mesh := _build_extruded_profile(roof_prof, 14.30, 0.22, 0.15)
	var roof_node := MeshInstance3D.new()
	roof_node.mesh = roof_mesh
	roof_node.material_override = mats["train_roof"]
	roof_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	t.add_child(roof_node)
	for side: float in [-1.0, 1.0]:
		t.add_child(_make_box_node(Vector3(0.08, 0.07, 14.15), Vector3(side * 1.15, 2.84, 0.0), mats["train_frame"], false))

	# Raised ribbed rooftop AC chiller pods + vent grills.
	for az: float in [-3.4, 3.4]:
		t.add_child(_make_box_node(Vector3(1.52, 0.26, 2.55), Vector3(0.0, 3.30, az), mats["train_roof_trim"], true))
		t.add_child(_make_box_node(Vector3(1.24, 0.05, 1.85), Vector3(0.0, 3.44, az), mats["train_dark"], false))
		for rz: float in [-0.55, 0.0, 0.55]:
			t.add_child(_make_cyl_node(0.28, 0.28, 0.07, 10, Vector3(0.0, 3.46, az + rz), mats["catenary"], false))

	# Folded diamond pantograph frame centered on roof.
	t.add_child(_make_box_node(Vector3(1.10, 0.10, 1.35), Vector3(0.0, 3.29, 0.0), mats["train_dark"], false))
	t.add_child(_make_box_node(Vector3(0.08, 0.08, 1.25), Vector3(-0.35, 3.48, 0.0), mats["catenary"], false, Vector3(14.0, 0.0, 0.0)))
	t.add_child(_make_box_node(Vector3(0.08, 0.08, 1.25), Vector3(0.35, 3.48, 0.0), mats["catenary"], false, Vector3(14.0, 0.0, 0.0)))
	t.add_child(_make_box_node(Vector3(1.48, 0.07, 0.18), Vector3(0.0, 3.63, -0.58), mats["train_wheel"], false))

	# 5. Recessed double sliding doors (3 pairs/side) + tinted window bays w/ warm interior glow.
	var door_zs: Array[float] = [-4.25, 0.0, 4.25]
	var win_zs: Array[float] = [-5.95, -2.15, 2.15, 5.95]
	for side: float in [-1.0, 1.0]:
		var sx := side * 1.205
		for dz: float in door_zs:
			# Aluminum bezel frame.
			t.add_child(_make_box_node(Vector3(0.04, 1.98, 1.38), Vector3(sx, 1.88, dz), mats["train_frame"], false))
			# Inner recessed door panel painted slightly darker + center rubber seam.
			t.add_child(_make_box_node(Vector3(0.045, 1.88, 1.26), Vector3(sx + side * 0.005, 1.88, dz), skirt_mat, false))
			t.add_child(_make_box_node(Vector3(0.055, 1.88, 0.04), Vector3(sx + side * 0.008, 1.88, dz), mats["train_fascia"], false))
			# Twin glass door panes.
			for off_z: float in [-0.30, 0.30]:
				t.add_child(_make_box_node(Vector3(0.055, 0.72, 0.42), Vector3(sx + side * 0.009, 2.28, dz + off_z), mats["train_glass"], false))
		for wz: float in win_zs:
			t.add_child(_make_box_node(Vector3(0.04, 0.84, 1.86), Vector3(sx, 2.24, wz), mats["train_frame"], false))
			t.add_child(_make_box_node(Vector3(0.048, 0.74, 1.74), Vector3(sx + side * 0.006, 2.24, wz), mats["train_glass"], false))
			# Warm interior ceiling glow strip peeking behind glass edge.
			t.add_child(_make_box_node(Vector3(0.052, 0.14, 1.56), Vector3(sx + side * 0.008, 2.50, wz), mats["train_window_lit"], false))

	# 6. Aerodynamic front (+Z facing camera!) and rear (-Z) vibrant painted livery cabs.
	for end_dir: float in [1.0, -1.0]:
		var ez := end_dir * 7.05
		# Full body-colored painted front cowling.
		t.add_child(_make_box_node(Vector3(2.36, 2.02, 0.38), Vector3(0.0, 1.86, ez), body_mat, true, Vector3(end_dir * -4.0, 0.0, 0.0)))
		# Sculpted beveled upper brow fairing cap curving cleanly from cab top into rounded cream roof!
		var brow := _build_extruded_profile([
			Vector2(-1.14, 2.74),
			Vector2(1.14, 2.74),
			Vector2(1.06, 2.98),
			Vector2(0.72, 3.16),
			Vector2(0.0, 3.23),
			Vector2(-0.72, 3.16),
			Vector2(-1.06, 2.98),
		], 0.56, 0.3, 0.3)
		var brow_mi := MeshInstance3D.new()
		brow_mi.mesh = brow
		brow_mi.material_override = mats["train_roof"]
		brow_mi.position = Vector3(0.0, 0.0, ez - end_dir * 0.04)
		brow_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		t.add_child(brow_mi)
		# Dark recessed brow overhang visor lip.
		t.add_child(_make_box_node(Vector3(2.14, 0.08, 0.22), Vector3(0.0, 2.86, ez + end_dir * 0.16), mats["train_fascia"], false, Vector3(end_dir * -4.0, 0.0, 0.0)))

		# Sleek dark windshield visor bezel framing upper glass zone.
		t.add_child(_make_box_node(Vector3(2.08, 1.18, 0.12), Vector3(0.0, 2.28, ez + end_dir * 0.15), mats["train_fascia"], false, Vector3(end_dir * -5.0, 0.0, 0.0)))
		# Large angled recessed windshield glass.
		t.add_child(_make_box_node(Vector3(1.92, 0.72, 0.10), Vector3(0.0, 2.13, ez + end_dir * 0.18), mats["train_glass"], false, Vector3(end_dir * -5.0, 0.0, 0.0)))
		# Twin wiper blades anchored strictly to dark cylindrical pivot hubs at bottom glass edge!
		for wx: float in [-0.46, 0.44]:
			var pivot_pos := Vector3(wx, 1.80, ez + end_dir * 0.242)
			t.add_child(_make_cyl_node(0.044, 0.048, 0.06, 10, pivot_pos, mats["train_dark"], false, Vector3(90.0, 0.0, 0.0)))
			var arm := Node3D.new()
			arm.position = pivot_pos + Vector3(0.0, 0.0, end_dir * 0.02)
			arm.rotation_degrees = Vector3(end_dir * -5.0, 0.0, 24.0)
			t.add_child(arm)
			arm.add_child(_make_box_node(Vector3(0.028, 0.56, 0.028), Vector3(0.0, 0.28, 0.0), mats["train_dark"], false))
			arm.add_child(_make_box_node(Vector3(0.018, 0.44, 0.022), Vector3(0.025, 0.34, end_dir * 0.01), mats["train_frame"], false, Vector3(0.0, 0.0, -8.0)))

		# Crisp dot-matrix LED destination marquee mounted strictly PROUD of visor fascia (ZERO clipping!).
		var led_quad := MeshInstance3D.new()
		var lqm := QuadMesh.new()
		lqm.size = Vector2(1.66, 0.28)
		led_quad.mesh = lqm
		led_quad.material_override = led_mat
		led_quad.position = Vector3(0.0, 2.66, ez + end_dir * 0.245)
		led_quad.rotation_degrees = Vector3(end_dir * -5.0, 0.0 if end_dir > 0.0 else 180.0, 0.0)
		led_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		t.add_child(led_quad)

		# Bold lower front chevron stripe band.
		t.add_child(_make_box_node(Vector3(2.38, 0.16, 0.12), Vector3(0.0, 1.56, ez + end_dir * 0.18), stripe_mat, false))
		# Lower dark headlight trim pocket bar for crisp lamp contrast.
		t.add_child(_make_box_node(Vector3(2.16, 0.34, 0.09), Vector3(0.0, 1.24, ez + end_dir * 0.175), mats["train_fascia"], false))
		# Twin bright warm headlights (+Z) or red markers (-Z) in brushed chrome bezels + red lower corner tail-markers!
		var lamp_mat: Material = mats["headlight"] if end_dir > 0.0 else mats["taillight"]
		for hx: float in [-0.70, 0.70]:
			t.add_child(_make_cyl_node(0.175, 0.175, 0.12, 14, Vector3(hx, 1.24, ez + end_dir * 0.195), mats["train_frame"], false, Vector3(90.0, 0.0, 0.0)))
			t.add_child(_make_cyl_node(0.130, 0.130, 0.14, 14, Vector3(hx, 1.24, ez + end_dir * 0.205), lamp_mat, false, Vector3(90.0, 0.0, 0.0)))
		for mx: float in [-0.96, 0.96]:
			t.add_child(_make_box_node(Vector3(0.15, 0.10, 0.08), Vector3(mx, 1.20, ez + end_dir * 0.205), mats["taillight"], false))
			t.add_child(_make_box_node(Vector3(0.18, 0.13, 0.06), Vector3(mx, 1.20, ez + end_dir * 0.19), mats["train_frame"], false))

		# Ribbed angled cowcatcher bumper skirt + sculpted multi-part coupler knuckle!
		t.add_child(_make_box_node(Vector3(2.38, 0.30, 0.38), Vector3(0.0, 0.80, ez + end_dir * 0.17), skirt_mat, true))
		for rib_x: float in [-0.92, -0.62, -0.32, 0.32, 0.62, 0.92]:
			t.add_child(_make_box_node(Vector3(0.075, 0.30, 0.08), Vector3(rib_x, 0.56, ez + end_dir * 0.30), mats["train_dark"], false, Vector3(end_dir * 16.0, 0.0, 0.0)))
		t.add_child(_make_box_node(Vector3(2.14, 0.07, 0.10), Vector3(0.0, 0.44, ez + end_dir * 0.33), mats["train_dark"], false))
		# Sculpted dark front coupler mount + knuckle jaw block.
		t.add_child(_make_box_node(Vector3(0.46, 0.28, 0.22), Vector3(0.0, 0.64, ez + end_dir * 0.30), mats["conduit"], false))
		t.add_child(_make_box_node(Vector3(0.32, 0.22, 0.34), Vector3(0.0, 0.62, ez + end_dir * 0.48), mats["train_dark"], false))
		t.add_child(_make_cyl_node(0.08, 0.08, 0.24, 10, Vector3(0.11, 0.62, ez + end_dir * 0.61), mats["conduit"], false))

	return t


# ---------------------------------------------------------------------------
# Elevated Cross-Viaduct Bridge + Distant Gliding Commuter Train
# ---------------------------------------------------------------------------

static func _build_cross_viaduct(root: Node3D, mats: Dictionary, moving_trains: Array[Dictionary]) -> void:
	var v_root := Node3D.new()
	v_root.name = "CrossViaduct"
	v_root.position = Vector3(0.0, 0.0, -88.0)
	root.add_child(v_root)

	# Darker grounded concrete bridge deck spanning horizon smoothly into golden haze.
	v_root.add_child(_make_box_node(Vector3(96.0, 0.92, 4.4), Vector3(0.0, 11.15, 0.0), mats["viaduct_conc"], false))
	v_root.add_child(_make_box_node(Vector3(96.0, 0.42, 4.85), Vector3(0.0, 11.76, 0.0), mats["viaduct_trim"], false))
	# Underside shadow soffit beam & thin steel parapet top rail.
	v_root.add_child(_make_box_node(Vector3(96.0, 0.36, 3.6), Vector3(0.0, 10.52, 0.0), mats["catenary"], false))
	v_root.add_child(_make_box_node(Vector3(96.0, 0.12, 0.12), Vector3(0.0, 12.18, 2.32), mats["conduit"], false))
	# Grounded tapered concrete support piers descending all the way to GROUND_SUB_Y (-0.32 m) with hammerhead caps!
	for px: float in [-26.0, -13.5, -5.6, 5.6, 13.5, 26.0]:
		v_root.add_child(_make_box_node(Vector3(2.4, 11.2, 3.4), Vector3(px, 5.2, 0.0), mats["viaduct_conc"], false))
		v_root.add_child(_make_box_node(Vector3(3.4, 0.72, 4.0), Vector3(px, 10.35, 0.0), mats["viaduct_trim"], false))
		v_root.add_child(_make_box_node(Vector3(3.0, 0.9, 4.0), Vector3(px, 0.12, 0.0), mats["viaduct_conc"], false))

	# Faster side-gliding elevated commuter train clearly shifting across the skyline gap!
	var cross_train := Node3D.new()
	cross_train.name = "CrossTownTrain"
	cross_train.position = Vector3(-12.0, 12.08, 0.0)
	for car_i in 3:
		var cx := float(car_i) * 11.4 - 11.4
		cross_train.add_child(_make_box_node(Vector3(10.6, 2.30, 2.15), Vector3(cx, 1.30, 0.0), mats["train_cobalt"], false))
		cross_train.add_child(_make_box_node(Vector3(10.7, 0.34, 2.22), Vector3(cx, 2.55, 0.0), mats["train_roof_trim"], false))
		cross_train.add_child(_make_box_node(Vector3(9.8, 0.54, 2.20), Vector3(cx, 1.62, 0.0), mats["train_window_lit"], false))
	v_root.add_child(cross_train)
	moving_trains.append({
		"node": cross_train,
		"axis": "x",
		"speed": 14.5,
		"min": -58.0,
		"max": 58.0,
		"dir": 1.0,
	})


# ---------------------------------------------------------------------------
# 3-Layer Stylized City Skyline (Zero Empty Horizon!)
# ---------------------------------------------------------------------------

static func _build_skyline(root: Node3D, mats: Dictionary, beacons: Array[MeshInstance3D]) -> void:
	var s_root := Node3D.new()
	s_root.name = "CitySkyline"
	root.add_child(s_root)

	var fg_mats: Array = mats["bldg_fg"]
	var mid_mats: Array = mats["bldg_mid"]
	var r := _rng(2026)

	# Layer 1: Foreground architectural towers flanking left (x < -12) and right (x > 12).
	for side: float in [-1.0, 1.0]:
		var z := 14.0
		var idx := 0
		while z > -98.0:
			var w := r.randf_range(7.2, 11.2)
			var d := r.randf_range(8.5, 13.5)
			var h := r.randf_range(15.0, 29.0)
			var bx := side * (12.8 + w * 0.5 + r.randf_range(0.0, 3.8))
			var bldg := _build_stylized_building(
				w, h, d,
				fg_mats[(idx + (1 if side > 0.0 else 0)) % fg_mats.size()] as Material,
				mats["bldg_cornice_fg"] as Material,
				mats,
				r.randi() % 3,
				beacons,
				z > -60.0
			)
			bldg.position = Vector3(bx, PLATFORM_Y + 3.4, z)
			s_root.add_child(bldg)
			z -= d + r.randf_range(1.6, 3.8)
			idx += 1

	# Layer 2: Midground denser skyline flanking left/right.
	for side: float in [-1.0, 1.0]:
		var z := -8.0
		var idx := 0
		while z > -130.0:
			var w := r.randf_range(10.0, 16.0)
			var d := r.randf_range(10.0, 16.0)
			var h := r.randf_range(24.0, 44.0)
			var bx := side * (29.5 + r.randf_range(0.0, 18.0))
			var bldg := _build_stylized_building(
				w, h, d,
				mid_mats[idx % mid_mats.size()] as Material,
				mats["bldg_cornice_mid"] as Material,
				mats,
				r.randi() % 3,
				beacons,
				false
			)
			bldg.position = Vector3(bx, -0.3, z)
			s_root.add_child(bldg)
			z -= d + r.randf_range(2.0, 5.0)
			idx += 1

	# Layer 3: Far haze horizon towers spanning across the vanishing point (-55..+55, z = -112..-152).
	var hx := -56.0
	var hi := 0
	while hx <= 56.0:
		var hw := r.randf_range(7.5, 13.5)
		var hd := r.randf_range(7.0, 12.0)
		var hh := r.randf_range(20.0, 48.0)
		# Gentle saddle valley right over center track so the glowing sunset sky peeks through!
		if absf(hx) < 12.0:
			hh *= 0.56
		var fmat: Material = mats["bldg_far_a"] if (hi % 2 == 0) else mats["bldg_far_b"]
		var hz := -116.0 - r.randf_range(0.0, 34.0)
		s_root.add_child(_make_box_node(Vector3(hw, hh, hd), Vector3(hx, hh * 0.5 - 0.3, hz), fmat, false))
		# Multi-tier crown + occasional pitched/tapered penthouse & spire so zero flat silhouettes!
		s_root.add_child(_make_box_node(Vector3(hw * 0.66, hh * 0.20, hd * 0.66), Vector3(hx, hh + hh * 0.10 - 0.3, hz), fmat, false))
		s_root.add_child(_make_box_node(Vector3(hw * 0.36, hh * 0.14, hd * 0.36), Vector3(hx + (0.8 if hi % 2 == 0 else -0.8), hh + hh * 0.27 - 0.3, hz), fmat, false))
		if hi % 2 == 0:
			s_root.add_child(_make_cyl_node(0.08, 0.26, 9.5, 6, Vector3(hx, hh * 1.34 + 4.4, hz), fmat, false))
		hx += hw * 0.85 + r.randf_range(0.8, 2.5)
		hi += 1


static func _build_stylized_building(
	w: float,
	h: float,
	d: float,
	facade_mat: Material,
	cornice_mat: Material,
	mats: Dictionary,
	prop_style: int,
	beacons: Array[MeshInstance3D],
	cast_shadows: bool
) -> Node3D:
	var b := Node3D.new()
	# Ground podium ledge.
	b.add_child(_make_box_node(Vector3(w + 0.6, 2.6, d + 0.6), Vector3(0.0, 1.3, 0.0), cornice_mat, cast_shadows))
	# Main tower volume.
	b.add_child(_make_box_node(Vector3(w, h, d), Vector3(0.0, h * 0.5, 0.0), facade_mat, cast_shadows))
	# Cornice / parapet crown band.
	b.add_child(_make_box_node(Vector3(w + 0.55, 0.65, d + 0.55), Vector3(0.0, h + 0.30, 0.0), cornice_mat, cast_shadows))
	# Stepped upper setback tier.
	var top_w := w * 0.66
	var top_d := d * 0.66
	var top_h := h * 0.18
	b.add_child(_make_box_node(Vector3(top_w, top_h, top_d), Vector3(0.0, h + 0.60 + top_h * 0.5, 0.0), facade_mat, false))
	b.add_child(_make_box_node(Vector3(top_w + 0.38, 0.42, top_d + 0.38), Vector3(0.0, h + 0.60 + top_h, 0.0), cornice_mat, false))

	var roof_y := h + 0.80 + top_h
	if prop_style == 0:
		# Classic wooden rooftop water tower on 4 stilts with conical roof cap.
		var tx := top_w * 0.22
		for sx: float in [-0.55, 0.55]:
			for sz: float in [-0.55, 0.55]:
				b.add_child(_make_box_node(Vector3(0.16, 1.65, 0.16), Vector3(tx + sx, roof_y + 0.82, sz), mats["roof_prop"], false))
		b.add_child(_make_cyl_node(0.95, 0.95, 1.85, 12, Vector3(tx, roof_y + 2.55, 0.0), mats["water_tower"], false))
		b.add_child(_make_cyl_node(0.06, 1.12, 0.95, 12, Vector3(tx, roof_y + 3.92, 0.0), mats["roof_prop"], false))
	elif prop_style == 1:
		# Rooftop HVAC boxes + tall radio antenna spire with pulsing red beacon.
		b.add_child(_make_box_node(Vector3(1.6, 0.95, 1.25), Vector3(-top_w * 0.2, roof_y + 0.48, 0.0), mats["roof_prop"], false))
		b.add_child(_make_cyl_node(0.05, 0.22, 6.2, 6, Vector3(top_w * 0.22, roof_y + 3.1, 0.0), mats["roof_prop"], false))
		var orb := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.44
		sm.radial_segments = 8
		sm.rings = 6
		orb.mesh = sm
		orb.material_override = mats["beacon_red"]
		orb.position = Vector3(top_w * 0.22, roof_y + 6.3, 0.0)
		orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(orb)
		beacons.append(orb)
	else:
		# Two staggered penthouse HVAC chillers.
		b.add_child(_make_box_node(Vector3(1.8, 1.15, 1.4), Vector3(-0.6, roof_y + 0.57, 0.4), mats["roof_prop"], false))
		b.add_child(_make_box_node(Vector3(1.2, 0.85, 1.1), Vector3(1.1, roof_y + 0.42, -0.5), mats["roof_prop"], false))
	return b


# ---------------------------------------------------------------------------
# Multi-Lobe Stylized Trees (Warm Golden-Olive Foliage, NEVER lollipop spheres!)
# ---------------------------------------------------------------------------

static func _build_trees(root: Node3D, mats: Dictionary) -> void:
	var tr_root := Node3D.new()
	tr_root.name = "UrbanTrees"
	root.add_child(tr_root)

	var r := _rng(308)
	for side: float in [-1.0, 1.0]:
		# Upper embankment planter trees overhanging retaining walls into golden sky.
		var z := 4.0
		while z > -86.0:
			var tree := _build_single_tree(mats, r.randf_range(0.88, 1.28), r)
			tree.position = Vector3(side * r.randf_range(9.35, 10.6), PLATFORM_Y + 3.60, z)
			tr_root.add_child(tree)
			z -= r.randf_range(8.5, 13.5)

		# Smaller lush accent planter trees on the platform flanks (well clear of camera!).
		for pz: float in [-15.5, -34.0, -56.0]:
			tr_root.add_child(_make_box_node(Vector3(1.35, 0.52, 1.35), Vector3(side * 7.25, PLATFORM_Y + 0.26, pz), mats["coping"], true))
			var ptree := _build_single_tree(mats, 0.68, r)
			ptree.position = Vector3(side * 7.25, PLATFORM_Y + 0.48, pz)
			tr_root.add_child(ptree)


static func _make_faceted_puff_mesh(rad: float, seed_id: int) -> ArrayMesh:
	# Crisp flat-shaded low-poly faceted foliage cluster (stylized sunlit planes — zero lollipop spheres!).
	var r := _rng(seed_id)
	var lat_segs := 5
	var lon_segs := 8
	var rings: Array = []
	for li in lat_segs + 1:
		var v := float(li) / float(lat_segs)
		var phi := v * PI
		var ring: Array[Vector3] = []
		for lj in lon_segs:
			var theta := (float(lj) / float(lon_segs)) * TAU
			var jitter := 1.0 if (li == 0 or li == lat_segs) else r.randf_range(0.84, 1.16)
			var squash := 0.80
			ring.append(Vector3(
				sin(phi) * cos(theta) * rad * jitter,
				cos(phi) * rad * squash * jitter,
				sin(phi) * sin(theta) * rad * jitter
			))
		rings.append(ring)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for li in lat_segs:
		var a_ring: Array = rings[li]
		var b_ring: Array = rings[li + 1]
		for lj in lon_segs:
			var k := (lj + 1) % lon_segs
			var p0: Vector3 = a_ring[lj]
			var p1: Vector3 = a_ring[k]
			var p2: Vector3 = b_ring[k]
			var p3: Vector3 = b_ring[lj]
			var mid := (p0 + p1 + p2 + p3) * 0.25
			var n := mid.normalized()
			if li > 0:
				var fn1 := (p2 - p0).cross(p1 - p0).normalized()
				if fn1.dot(n) < 0.0: fn1 = -fn1
				st.set_normal(fn1); st.add_vertex(p0)
				st.set_normal(fn1); st.add_vertex(p2)
				st.set_normal(fn1); st.add_vertex(p1)
			if li < lat_segs - 1:
				var fn2 := (p3 - p0).cross(p2 - p0).normalized()
				if fn2.dot(n) < 0.0: fn2 = -fn2
				st.set_normal(fn2); st.add_vertex(p0)
				st.set_normal(fn2); st.add_vertex(p3)
				st.set_normal(fn2); st.add_vertex(p2)
	return st.commit()


static func _build_single_tree(mats: Dictionary, sc: float, r: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	# Flared root buttress + warm tapered bark trunk.
	n.add_child(_make_cyl_node(0.19, 0.38, 0.72, 7, Vector3(0.0, 0.34, 0.0), mats["bark"], true))
	var tilt_x := r.randf_range(-5.0, 5.0)
	var tilt_z := r.randf_range(-5.0, 5.0)
	n.add_child(_make_cyl_node(0.10, 0.21, 2.38, 7, Vector3(0.0, 1.66, 0.0), mats["bark"], true, Vector3(tilt_x, 0.0, tilt_z)))
	# Branch limbs diverging upward into canopy.
	n.add_child(_make_cyl_node(0.055, 0.105, 1.32, 6, Vector3(0.46, 2.45, 0.22), mats["bark"], false, Vector3(12.0, 0.0, -34.0)))
	n.add_child(_make_cyl_node(0.055, 0.095, 1.22, 6, Vector3(-0.44, 2.55, -0.26), mats["bark"], false, Vector3(-16.0, 0.0, 32.0)))

	# 6 crisp multi-tone lush green faceted foliage lobes!
	var lobes: Array[Array] = [
		[Vector3(0.0, 3.22, 0.0), 1.18, mats["leaf_mid"]],
		[Vector3(-0.88, 2.90, 0.38), 0.90, mats["leaf_dark"]],
		[Vector3(0.88, 2.95, -0.34), 0.94, mats["leaf_dark"]],
		[Vector3(0.36, 3.82, 0.44), 0.86, mats["leaf_sun"]],
		[Vector3(-0.36, 3.70, -0.50), 0.82, mats["leaf_sun"]],
		[Vector3(0.0, 3.55, 0.82), 0.68, mats["leaf_mid"]],
	]
	for spec: Array in lobes:
		var lm := MeshInstance3D.new()
		lm.mesh = _make_faceted_puff_mesh(float(spec[1]), r.randi())
		lm.material_override = spec[2] as Material
		lm.position = spec[0] as Vector3
		lm.rotation_degrees = Vector3(r.randf_range(-16.0, 16.0), r.randf_range(0.0, 180.0), r.randf_range(-16.0, 16.0))
		lm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		n.add_child(lm)

	n.scale = Vector3(sc, sc, sc)
	return n


# ---------------------------------------------------------------------------
# Foreground Subway Surfers Props: Striped Barriers & Spinning Gold Coin Arc
# ---------------------------------------------------------------------------

static func _build_foreground_barriers(root: Node3D, mats: Dictionary, beacons: Array[MeshInstance3D]) -> void:
	var b_root := Node3D.new()
	b_root.name = "HazardBarriers"
	root.add_child(b_root)

	var spots: Array[Vector3] = [
		Vector3(LANES[2], 0.0, -7.5),   # Right lane foreground framing.
		Vector3(LANES[0], 0.0, -11.2),  # Left lane midground framing.
	]
	for pos: Vector3 in spots:
		var barrier := _build_single_barrier(mats, beacons)
		barrier.position = pos
		b_root.add_child(barrier)


static func _build_single_barrier(mats: Dictionary, beacons: Array[MeshInstance3D]) -> Node3D:
	var b := Node3D.new()
	var y_base := SLEEPER_TOP_Y - 0.01

	# Angled A-frame steel sawhorse legs with crossbars & yellow safety caps.
	for lx: float in [-0.90, 0.90]:
		b.add_child(_make_box_node(Vector3(0.09, 1.04, 0.09), Vector3(lx, y_base + 0.50, 0.19), mats["barrier_leg"], true, Vector3(-16.0, 0.0, 0.0)))
		b.add_child(_make_box_node(Vector3(0.09, 1.04, 0.09), Vector3(lx, y_base + 0.50, -0.19), mats["barrier_leg"], true, Vector3(16.0, 0.0, 0.0)))
		# Lower tie crossbar + rubber feet.
		b.add_child(_make_box_node(Vector3(0.11, 0.07, 0.56), Vector3(lx, y_base + 0.24, 0.0), mats["barrier_leg"], false))
		b.add_child(_make_box_node(Vector3(0.13, 0.06, 0.13), Vector3(lx, y_base + 0.03, 0.31), mats["barrier_leg"], false))
		b.add_child(_make_box_node(Vector3(0.13, 0.06, 0.13), Vector3(lx, y_base + 0.03, -0.31), mats["barrier_leg"], false))
		# Yellow top hinge cap.
		b.add_child(_make_box_node(Vector3(0.13, 0.11, 0.18), Vector3(lx, y_base + 1.02, 0.0), mats["barrier_cap"], false))

	# Thick red/cream diagonal chevron hazard board + dark rim frame.
	b.add_child(_make_box_node(Vector3(2.22, 0.44, 0.11), Vector3(0.0, y_base + 0.78, 0.0), mats["barrier_leg"], true))
	b.add_child(_make_box_node(Vector3(2.12, 0.36, 0.135), Vector3(0.0, y_base + 0.78, 0.0), mats["barrier_board"], false))

	# Twin rounded amber warning beacons perched atop the barrier rail.
	for bx: float in [-0.72, 0.72]:
		b.add_child(_make_cyl_node(0.075, 0.085, 0.07, 10, Vector3(bx, y_base + 1.03, 0.0), mats["barrier_leg"], false))
		var globe := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.075
		sm.height = 0.14
		sm.radial_segments = 10
		sm.rings = 6
		globe.mesh = sm
		globe.material_override = mats["barrier_beacon"]
		globe.position = Vector3(bx, y_base + 1.11, 0.0)
		globe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(globe)
		beacons.append(globe)

	return b


static func _build_coin_arc(root: Node3D, mats: Dictionary, coins: Array[Node3D]) -> Node3D:
	var c_root := Node3D.new()
	c_root.name = "GoldenCoins"
	root.add_child(c_root)

	var coin_mat := mats["coin"] as Material
	var count := 12
	var z_start := -7.4
	var z_end := -25.5
	for i in count:
		var t := float(i) / float(count - 1)
		var z := lerpf(z_start, z_end, t)
		var arc_y := 1.06 + sin(t * PI) * 1.48
		var coin := _build_embossed_coin(coin_mat)
		coin.position = Vector3(LANES[1], arc_y, z)
		coin.set_meta("base_y", arc_y)
		coin.set_meta("phase", float(i) * 0.58)
		c_root.add_child(coin)
		coins.append(coin)
	return c_root


static func _build_embossed_coin(mat: Material) -> Node3D:
	var c := Node3D.new()
	# Sleek refined arcade coin (~Ø 0.39 m, zero giant plate look!).
	var core := _make_cyl_node(0.165, 0.165, 0.056, 22, Vector3.ZERO, mat, true, Vector3(90.0, 0.0, 0.0))
	c.add_child(core)
	# Crisp raised beveled outer rim torus ring.
	var rim := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.142
	tm.outer_radius = 0.195
	tm.rings = 22
	tm.ring_segments = 8
	rim.mesh = tm
	rim.material_override = mat
	rim.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	rim.scale = Vector3(1.0, 0.90, 1.0)
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	c.add_child(rim)
	# Crisp embossed center diamond/4-point star crest on both front & back faces!
	for sz: float in [-0.030, 0.030]:
		c.add_child(_make_box_node(Vector3(0.115, 0.115, 0.024), Vector3(0.0, 0.0, sz), mat, false, Vector3(0.0, 0.0, 45.0)))
		c.add_child(_make_box_node(Vector3(0.155, 0.044, 0.020), Vector3(0.0, 0.0, sz), mat, false, Vector3(0.0, 0.0, 0.0)))
		c.add_child(_make_box_node(Vector3(0.044, 0.155, 0.020), Vector3(0.0, 0.0, sz), mat, false, Vector3(0.0, 0.0, 0.0)))
	return c


static func _build_showroom_podium(root: Node3D, mats: Dictionary) -> Dictionary:
	# Sleek lit circular turntable podium ring anchored right under hero (ONLY visible in SHOWROOM!).
	var p := Node3D.new()
	p.name = "ShowroomPodium"
	p.position = Vector3(0.0, 0.0, 0.0)
	p.visible = false
	root.add_child(p)

	var top_y := RAILHEAD_TOP_Y + 0.012  # 0.230 m world — cleanly flush over rails!
	# Chamfered support legs grounded firmly down to sleepers.
	for i in 4:
		var ang := float(i) * (PI * 0.5) + PI * 0.25
		var lx := cos(ang) * 0.72
		var lz := sin(ang) * 0.72
		p.add_child(_make_cyl_node(0.12, 0.16, top_y - SLEEPER_TOP_Y, 10, Vector3(lx, (top_y + SLEEPER_TOP_Y) * 0.5, lz), mats["podium_metal"], true))

	# Wide matte dark slate stage deck.
	p.add_child(_make_cyl_node(1.00, 1.08, 0.068, 32, Vector3(0.0, top_y - 0.034, 0.0), mats["podium_deck"], true))
	# Metallic outer rim bezel ring.
	var outer_ring := MeshInstance3D.new()
	var otm := TorusMesh.new()
	otm.inner_radius = 0.96
	otm.outer_radius = 1.09
	otm.rings = 36
	otm.ring_segments = 10
	outer_ring.mesh = otm
	outer_ring.material_override = mats["podium_metal"]
	outer_ring.position = Vector3(0.0, top_y - 0.008, 0.0)
	outer_ring.scale = Vector3(1.0, 0.55, 1.0)
	outer_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	p.add_child(outer_ring)

	# Glowing cyan energy ring inlaid around perimeter.
	var glow_ring := MeshInstance3D.new()
	var gtm := TorusMesh.new()
	gtm.inner_radius = 0.87
	gtm.outer_radius = 0.95
	gtm.rings = 36
	gtm.ring_segments = 8
	glow_ring.mesh = gtm
	glow_ring.material_override = mats["podium_glow"]
	glow_ring.position = Vector3(0.0, top_y + 0.006, 0.0)
	glow_ring.scale = Vector3(1.0, 0.42, 1.0)
	glow_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(glow_ring)

	# Rotating inner gold/cyan chevron ring ticks!
	var spinner := Node3D.new()
	spinner.position = Vector3(0.0, top_y + 0.006, 0.0)
	p.add_child(spinner)
	for i in 8:
		var ang := (float(i) / 8.0) * TAU
		var r := 0.72
		var mat_tick: Material = mats["podium_gold"] if (i % 2 == 0) else mats["podium_glow"]
		var tick := _make_box_node(Vector3(0.18, 0.014, 0.06), Vector3(cos(ang) * r, 0.0, sin(ang) * r), mat_tick, false, Vector3(0.0, -rad_to_deg(ang), 0.0))
		spinner.add_child(tick)

	# Inner gold accent circle.
	var inner_ring := MeshInstance3D.new()
	var itm := TorusMesh.new()
	itm.inner_radius = 0.52
	itm.outer_radius = 0.56
	itm.rings = 28
	itm.ring_segments = 8
	inner_ring.mesh = itm
	inner_ring.material_override = mats["podium_gold"]
	inner_ring.position = Vector3(0.0, top_y + 0.004, 0.0)
	inner_ring.scale = Vector3(1.0, 0.45, 1.0)
	inner_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(inner_ring)

	return {"root": p, "spinner": spinner}


# ---------------------------------------------------------------------------
# Soaring Silhouette V-Wing Birds & Golden-Hour Dust Motes (strictly Y < 4.2 m)
# ---------------------------------------------------------------------------

static func _build_birds(root: Node3D, mats: Dictionary, birds: Array[Dictionary]) -> void:
	var b_root := Node3D.new()
	b_root.name = "SkyBirds"
	root.add_child(b_root)

	var specs: Array[Dictionary] = [
		{"origin": Vector3(-5.5, 14.5, -28.0), "amp": 8.5, "speed": 0.92, "phase": 0.2, "scale": 1.42},
		{"origin": Vector3(-2.4, 15.8, -33.0), "amp": 9.2, "speed": 0.85, "phase": 1.1, "scale": 1.28},
		{"origin": Vector3(3.8, 16.5, -40.0), "amp": 9.8, "speed": 0.96, "phase": 2.4, "scale": 1.38},
		{"origin": Vector3(1.2, 18.8, -48.0), "amp": 10.6, "speed": 0.82, "phase": 3.5, "scale": 1.55},
		{"origin": Vector3(-6.2, 20.4, -58.0), "amp": 11.5, "speed": 0.88, "phase": 4.7, "scale": 1.36},
		{"origin": Vector3(5.2, 13.6, -35.0), "amp": 7.5, "speed": 1.12, "phase": 5.3, "scale": 1.22},
	]
	for s: Dictionary in specs:
		var bird := Node3D.new()
		# Sleek swept V-wing silhouette with tapered wingtips!
		var wl := _make_box_node(Vector3(0.58, 0.032, 0.14), Vector3(-0.27, 0.0, 0.04), mats["bird"], false, Vector3(0.0, 18.0, 20.0))
		var wr := _make_box_node(Vector3(0.58, 0.032, 0.14), Vector3(0.27, 0.0, 0.04), mats["bird"], false, Vector3(0.0, -18.0, -20.0))
		bird.add_child(wl)
		bird.add_child(wr)
		bird.add_child(_make_box_node(Vector3(0.11, 0.08, 0.30), Vector3.ZERO, mats["bird"], false))
		var sc := float(s["scale"])
		bird.scale = Vector3(sc, sc, sc)
		bird.position = s["origin"] as Vector3
		b_root.add_child(bird)
		birds.append({
			"node": bird,
			"wing_l": wl,
			"wing_r": wr,
			"origin": s["origin"],
			"amp": float(s["amp"]),
			"speed": float(s["speed"]),
			"phase": float(s["phase"]),
		})


static func _build_golden_dust(root: Node3D) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "GoldenDustMotes"
	# Strictly keep all dust motes BELOW Y = 4.2 m (never stray white pixels high in sky!).
	p.position = Vector3(0.0, 1.80, -5.5)
	p.amount = 56
	p.lifetime = 4.0
	p.preprocess = 2.5
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(5.6, 1.05, 11.0)
	p.direction = Vector3(0.85, 0.08, 0.30)
	p.spread = 26.0
	p.gravity = Vector3(0.0, -0.02, 0.0)
	p.initial_velocity_min = 0.14
	p.initial_velocity_max = 0.32
	p.scale_amount_min = 0.45
	p.scale_amount_max = 0.95

	var sm := SphereMesh.new()
	sm.radius = 0.015
	sm.height = 0.030
	sm.radial_segments = 6
	sm.rings = 4
	p.mesh = sm

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.80, 0.38, 0.34)
	mat.emission_enabled = true
	mat.emission = Color("#FFBE4A")
	mat.emission_energy_multiplier = 0.52
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	p.material_override = mat
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(p)
	return p
