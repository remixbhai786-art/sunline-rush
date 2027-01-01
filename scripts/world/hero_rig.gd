class_name HeroRig
extends Node3D
## Sculpted 1.72 m stylized urban runner + integrated hoverboard rig for Sunline Rush.
## Local -Z is forward (matches Godot standard). Dynamically skins runner and board from SaveStore.

const LANE_WIDTH := 2.80
const HERO_FACING_CAMERA_YAW := 2.827433  # 162°: heroic 3/4 turn facing Title/Showroom camera (+X, +Z).
const HERO_FACING_TRACK_YAW := 0.0       # 0°: facing straight down -Z golden rails.
const BOARD_BASE_Y := 0.335              # Clears both 0.218 railhead & 0.230 podium even at full -0.068 m bob.
const DECK_SURFACE_OFFSET := 0.036

var _time: float = 0.0
var _target_lane: int = 0
var _target_x: float = 0.0
var _cur_bank: float = 0.0
var _facing_camera: bool = true
var _turntable_yaw: float = HERO_FACING_CAMERA_YAW
var _target_yaw: float = HERO_FACING_CAMERA_YAW
var _manual_yaw_mode: bool = false
var _in_showroom: bool = false
var _preview_blend: float = 0.0
var _run_mode: bool = false
var _motion_state: String = "run"  # run | jump | fall | roll | jetpack | stumble | caught
var _run_phase: float = 0.0
var _state_time: float = 0.0
var _hoverboard_active: bool = false
var _hoverboard_flicker: bool = false
var _jetpack_active: bool = false
var _sneakers_active: bool = false
var _magnet_active: bool = false
var _squash_impulse: float = 0.0
var _squash_vel: float = 0.0
var _stumble_timer: float = 0.0
var _bank_impulse: float = 0.0
var _invuln_blink: float = 0.0
var _ground_rel_y: float = 0.0

# Animated pivots
var _contact_shadow: MeshInstance3D
var _board_root: Node3D
var _hover_ring: MeshInstance3D
var _body_root: Node3D
var _torso_pivot: Node3D
var _head_pivot: Node3D
var _arm_l_pivot: Node3D
var _arm_r_pivot: Node3D
var _forearm_l_pivot: Node3D
var _forearm_r_pivot: Node3D
var _leg_l_pivot: Node3D
var _leg_r_pivot: Node3D
var _knee_l_pivot: Node3D
var _knee_r_pivot: Node3D
var _foot_l_pivot: Node3D
var _foot_r_pivot: Node3D

# Gameplay-only dynamic props (hidden in Title/Showroom!)
var _shield_bubble: Node3D
var _shield_mat: StandardMaterial3D
var _shield_ring: MeshInstance3D
var _jetpack_root: Node3D
var _jet_flame_l: MeshInstance3D
var _jet_flame_r: MeshInstance3D
var _magnet_halo: Node3D
var _sneaker_glow_l: MeshInstance3D
var _sneaker_glow_r: MeshInstance3D

# Board variant silhouette groups
var _board_sunbeam_extras: Node3D
var _board_flare_extras: Node3D
var _board_prism_extras: Node3D

# Dynamic materials
var _mat_jacket: StandardMaterial3D
var _mat_jacket_yoke: StandardMaterial3D
var _mat_accent: StandardMaterial3D
var _mat_pants: StandardMaterial3D
var _mat_cap: StandardMaterial3D
var _mat_skin: StandardMaterial3D
var _mat_shoes: StandardMaterial3D
var _mat_shoe_sole: StandardMaterial3D
var _mat_hair: StandardMaterial3D
var _mat_white: StandardMaterial3D
var _mat_dark: StandardMaterial3D
var _mat_metal: StandardMaterial3D
var _mat_bag: StandardMaterial3D
var _mat_visor_lens: StandardMaterial3D
var _mat_smirk: StandardMaterial3D

var _mat_board_body: StandardMaterial3D
var _mat_board_stripe: StandardMaterial3D
var _mat_board_grip: StandardMaterial3D
var _mat_thruster: ShaderMaterial
var _mat_hover_ring: StandardMaterial3D
var _mat_shadow: StandardMaterial3D


func _init() -> void:
	name = "HeroRig"
	_init_materials()
	_build_contact_shadow()
	_build_hoverboard()
	_build_runner()
	_build_gameplay_props()


func _init_materials() -> void:
	_mat_jacket = _fabric_mat(Color("#FF5A26"), 0.72, 0.34)
	_mat_jacket_yoke = _fabric_mat(Color("#D44216"), 0.76, 0.28)
	_mat_accent = _fabric_mat(Color("#FFD644"), 0.44, 0.26)
	_mat_accent.emission_enabled = true
	_mat_accent.emission = Color("#FFD644")
	_mat_accent.emission_energy_multiplier = 0.20
	_mat_pants = _fabric_mat(Color("#1D2E5E"), 0.84, 0.26)
	_mat_cap = _fabric_mat(Color("#FF3B2F"), 0.68, 0.30)
	_mat_skin = _fabric_mat(Color("#F2B892"), 0.60, 0.22)
	_mat_hair = _fabric_mat(Color("#1F2430"), 0.74, 0.22)
	_mat_white = _fabric_mat(Color("#FFF5E4"), 0.48, 0.18)
	_mat_dark = _fabric_mat(Color("#19202E"), 0.54, 0.18)
	_mat_metal = _make_gloss_mat(Color("#9AA6B8"), 0.26, 0.78)
	_mat_bag = _fabric_mat(Color("#243048"), 0.64, 0.24)
	_mat_smirk = _fabric_mat(Color("#6E3A30"), 0.62, 0.08)

	# Sleek sky-tinted reflective curved sport sunglasses lens catching golden sky!
	_mat_visor_lens = _make_gloss_mat(Color("#1A3864"), 0.07, 0.38)
	_mat_visor_lens.clearcoat_enabled = true
	_mat_visor_lens.clearcoat = 1.0
	_mat_visor_lens.clearcoat_roughness = 0.04
	_mat_visor_lens.rim_enabled = true
	_mat_visor_lens.rim = 0.62
	_mat_visor_lens.rim_tint = 0.30
	_mat_visor_lens.emission_enabled = true
	_mat_visor_lens.emission = Color("#2C64AD")
	_mat_visor_lens.emission_energy_multiplier = 0.30

	_mat_shoes = _make_gloss_mat(Color("#FFFFFF"), 0.36, 0.0)
	_mat_shoes.clearcoat_enabled = true
	_mat_shoes.clearcoat = 0.35
	_mat_shoe_sole = _make_gloss_mat(Color("#22C55E"), 0.42, 0.0)

	_mat_board_body = _make_gloss_mat(Color("#00D4E6"), 0.24, 0.26)
	_mat_board_body.clearcoat_enabled = true
	_mat_board_body.clearcoat = 0.75
	_mat_board_stripe = _make_gloss_mat(Color("#FFD644"), 0.28, 0.10)
	_mat_board_grip = _fabric_mat(Color("#151C2C"), 0.90, 0.06)

	var energy_shader := load("res://shaders/energy_rim.gdshader") as Shader
	_mat_thruster = ShaderMaterial.new()
	_mat_thruster.shader = energy_shader
	_mat_thruster.set_shader_parameter("base_color", Color("#00D4E6"))
	_mat_thruster.set_shader_parameter("glow_color", Color("#38BDF8"))
	_mat_thruster.set_shader_parameter("pulse_speed", 3.8)

	_mat_hover_ring = _make_hover_cushion_material(Color("#38BDF8"))
	_mat_shadow = _make_shadow_material()


func _fabric_mat(col: Color, rough: float, rim_amt: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = 0.0
	m.rim_enabled = true
	m.rim = rim_amt
	m.rim_tint = 0.55
	return m


func _make_gloss_mat(col: Color, rough: float, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = rough
	m.metallic = metal
	return m


func _make_shadow_material() -> StandardMaterial3D:
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		var ny := (float(y) / float(size - 1)) * 2.0 - 1.0
		for x in size:
			var nx := (float(x) / float(size - 1)) * 2.0 - 1.0
			var d := sqrt(nx * nx + ny * ny)
			var a := clampf(1.0 - smoothstep(0.20, 0.96, d), 0.0, 1.0)
			img.set_pixel(x, y, Color(0.05, 0.07, 0.15, a * a * 0.44))
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.render_priority = 2
	return m


func _make_hover_cushion_material(col: Color) -> StandardMaterial3D:
	var size := 96
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		var ny := (float(y) / float(size - 1)) * 2.0 - 1.0
		for x in size:
			var nx := (float(x) / float(size - 1)) * 2.0 - 1.0
			var d := sqrt(nx * nx + ny * ny)
			var ring := exp(-pow((d - 0.68) * 5.2, 2.0)) * 0.78
			var core := clampf(1.0 - smoothstep(0.0, 0.75, d), 0.0, 1.0) * 0.24
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(ring + core, 0.0, 0.88)))
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.render_priority = 3
	return m


# ---------------------------------------------------------------------------
# Procedural Sculpted Mesh Helpers
# ---------------------------------------------------------------------------

func _box(size: Vector3, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _cyl(r_top: float, r_bot: float, h: float, segs: int, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, cast_shadow: bool = true, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r_top
	cm.bottom_radius = r_bot
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _cap(r: float, h: float, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CapsuleMesh.new()
	cm.radius = r
	cm.height = h
	cm.radial_segments = 16
	cm.rings = 6
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


func _sph(r: float, pos: Vector3, mat: Material, sc: Vector3 = Vector3.ONE, cast_shadow: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 16
	sm.rings = 10
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _torus(inner_r: float, outer_r: float, rings: int, ring_segs: int, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO, sc: Vector3 = Vector3.ONE, cast_shadow: bool = false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = inner_r
	tm.outer_radius = outer_r
	tm.rings = rings
	tm.ring_segments = ring_segs
	mi.mesh = tm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func _tri_out(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward_n: Vector3) -> void:
	if (b - a).cross(c - a).dot(outward_n) < 0.0:
		st.set_normal(outward_n); st.set_uv(Vector2(a.x + 0.5, a.z + 0.5)); st.add_vertex(a)
		st.set_normal(outward_n); st.set_uv(Vector2(b.x + 0.5, b.z + 0.5)); st.add_vertex(b)
		st.set_normal(outward_n); st.set_uv(Vector2(c.x + 0.5, c.z + 0.5)); st.add_vertex(c)
	else:
		st.set_normal(outward_n); st.set_uv(Vector2(a.x + 0.5, a.z + 0.5)); st.add_vertex(a)
		st.set_normal(outward_n); st.set_uv(Vector2(c.x + 0.5, c.z + 0.5)); st.add_vertex(c)
		st.set_normal(outward_n); st.set_uv(Vector2(b.x + 0.5, b.z + 0.5)); st.add_vertex(b)


func _build_lofted_oval_mesh(rings: Array[Vector4], segs: int = 20) -> ArrayMesh:
	# Each Vector4 = (y, rx, rz, z_offset)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring_pts: Array = []
	for rspec: Vector4 in rings:
		var pts: Array[Vector3] = []
		for i in segs:
			var ang := (float(i) / float(segs)) * TAU
			pts.append(Vector3(cos(ang) * rspec.y, rspec.x, sin(ang) * rspec.z + rspec.w))
		ring_pts.append(pts)

	for ri in rings.size() - 1:
		var a_ring: Array = ring_pts[ri]
		var b_ring: Array = ring_pts[ri + 1]
		var cy := (rings[ri].x + rings[ri + 1].x) * 0.5
		var cz := (rings[ri].w + rings[ri + 1].w) * 0.5
		for i in segs:
			var j := (i + 1) % segs
			var p0: Vector3 = a_ring[i]
			var p1: Vector3 = a_ring[j]
			var p2: Vector3 = b_ring[j]
			var p3: Vector3 = b_ring[i]
			var mid := (p0 + p1 + p2 + p3) * 0.25
			var out := Vector3(mid.x, mid.y - cy, mid.z - cz).normalized()
			_tri_out(st, p0, p1, p2, out)
			_tri_out(st, p0, p2, p3, out)

	# Bottom cap
	var bot_r: Vector4 = rings[0]
	var bot_pts: Array = ring_pts[0]
	var bot_c := Vector3(0.0, bot_r.x, bot_r.w)
	for i in segs:
		var j := (i + 1) % segs
		_tri_out(st, bot_c, bot_pts[j] as Vector3, bot_pts[i] as Vector3, Vector3.DOWN)

	# Top cap
	var top_r: Vector4 = rings[rings.size() - 1]
	var top_pts: Array = ring_pts[rings.size() - 1]
	var top_c := Vector3(0.0, top_r.x, top_r.w)
	for i in segs:
		var j := (i + 1) % segs
		_tri_out(st, top_c, top_pts[i] as Vector3, top_pts[j] as Vector3, Vector3.UP)

	st.generate_normals()
	return st.commit()


func _build_chamfer_box_mesh(w: float, h: float, d: float, corner_r: float) -> ArrayMesh:
	# Rounded-corner rectangle extruded in Z with beveled front/back caps.
	var hw := w * 0.5 - corner_r
	var hh := h * 0.5 - corner_r
	var profile: Array[Vector2] = []
	var corners: Array[Vector3] = [
		Vector3(hw, hh, 0.0),
		Vector3(-hw, hh, PI * 0.5),
		Vector3(-hw, -hh, PI),
		Vector3(hw, -hh, PI * 1.5),
	]
	for c: Vector3 in corners:
		for s in 5:
			var ang := c.z + (float(s) / 4.0) * (PI * 0.5)
			profile.append(Vector2(c.x + cos(ang) * corner_r, c.y + sin(ang) * corner_r))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hz := d * 0.5
	var bev := minf(0.022, d * 0.25)
	var n := profile.size()
	for i in n:
		var a := profile[i]
		var b := profile[(i + 1) % n]
		var af := Vector3(a.x * 0.92, a.y * 0.92, hz)
		var bf := Vector3(b.x * 0.92, b.y * 0.92, hz)
		var am_f := Vector3(a.x, a.y, hz - bev)
		var bm_f := Vector3(b.x, b.y, hz - bev)
		var am_b := Vector3(a.x, a.y, -hz + bev)
		var bm_b := Vector3(b.x, b.y, -hz + bev)
		var ab := Vector3(a.x * 0.92, a.y * 0.92, -hz)
		var bb := Vector3(b.x * 0.92, b.y * 0.92, -hz)
		var out_side := Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, 0.0).normalized()
		_tri_out(st, am_f, bm_f, bm_b, out_side)
		_tri_out(st, am_f, bm_b, am_b, out_side)
		_tri_out(st, af, bf, bm_f, (out_side + Vector3(0, 0, 1)).normalized())
		_tri_out(st, af, bm_f, am_f, (out_side + Vector3(0, 0, 1)).normalized())
		_tri_out(st, am_b, bm_b, bb, (out_side + Vector3(0, 0, -1)).normalized())
		_tri_out(st, am_b, bb, ab, (out_side + Vector3(0, 0, -1)).normalized())
		_tri_out(st, Vector3(0.0, 0.0, hz), af, bf, Vector3(0, 0, 1))
		_tri_out(st, Vector3(0.0, 0.0, -hz), bb, ab, Vector3(0, 0, -1))
	st.generate_normals()
	return st.commit()


func _build_curved_visor_ribbon(
	radius: float,
	height: float,
	thickness: float,
	half_arc_rad: float,
	segs: int = 16,
	droop: float = 0.0
) -> ArrayMesh:
	# Curved wrap-around ribbon centered on -Z face (0 rad = -Z).
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r_out := radius + thickness * 0.5
	var r_in := radius - thickness * 0.5
	var hy := height * 0.5
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(-half_arc_rad, half_arc_rad, t0)
		var a1 := lerpf(-half_arc_rad, half_arc_rad, t1)
		var y_drop0 := droop * absf(sin(a0))
		var y_drop1 := droop * absf(sin(a1))
		# Taper height slightly toward temples.
		var h0 := hy * lerpf(1.0, 0.72, pow(absf(t0 * 2.0 - 1.0), 1.8))
		var h1 := hy * lerpf(1.0, 0.72, pow(absf(t1 * 2.0 - 1.0), 1.8))

		var d0 := Vector3(sin(a0), 0.0, -cos(a0))
		var d1 := Vector3(sin(a1), 0.0, -cos(a1))
		var o0t := d0 * r_out + Vector3(0.0, h0 - y_drop0, 0.0)
		var o0b := d0 * r_out + Vector3(0.0, -h0 - y_drop0, 0.0)
		var o1t := d1 * r_out + Vector3(0.0, h1 - y_drop1, 0.0)
		var o1b := d1 * r_out + Vector3(0.0, -h1 - y_drop1, 0.0)
		var i0t := d0 * r_in + Vector3(0.0, h0 - y_drop0, 0.0)
		var i0b := d0 * r_in + Vector3(0.0, -h0 - y_drop0, 0.0)
		var i1t := d1 * r_in + Vector3(0.0, h1 - y_drop1, 0.0)
		var i1b := d1 * r_in + Vector3(0.0, -h1 - y_drop1, 0.0)

		var n_out := ((d0 + d1) * 0.5).normalized()
		_tri_out(st, o0t, o1t, o1b, n_out)
		_tri_out(st, o0t, o1b, o0b, n_out)
		_tri_out(st, i1t, i0t, i0b, -n_out)
		_tri_out(st, i1t, i0b, i1b, -n_out)
		_tri_out(st, i0t, i1t, o1t, Vector3.UP)
		_tri_out(st, i0t, o1t, o0t, Vector3.UP)
		_tri_out(st, o0b, o1b, i1b, Vector3.DOWN)
		_tri_out(st, o0b, i1b, i0b, Vector3.DOWN)
	st.generate_normals()
	return st.commit()


func _build_curved_brim_mesh(inner_r: float, brim_len: float, half_arc_rad: float, thickness: float) -> ArrayMesh:
	# Authentic curved baseball-cap brim extending smoothly forward (-Z) with arched front curve.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 16
	var ht := thickness * 0.5
	for i in segs:
		var t0 := float(i) / float(segs)
		var t1 := float(i + 1) / float(segs)
		var a0 := lerpf(-half_arc_rad, half_arc_rad, t0)
		var a1 := lerpf(-half_arc_rad, half_arc_rad, t1)
		var l0 := brim_len * cos(a0 * 1.15)
		var l1 := brim_len * cos(a1 * 1.15)
		var arch0 := -pow(absf(a0) / half_arc_rad, 1.8) * 0.028
		var arch1 := -pow(absf(a1) / half_arc_rad, 1.8) * 0.028
		var dip0 := -l0 * 0.14
		var dip1 := -l1 * 0.14

		var dir0 := Vector3(sin(a0), 0.0, -cos(a0))
		var dir1 := Vector3(sin(a1), 0.0, -cos(a1))
		var in0 := dir0 * inner_r + Vector3(0.0, arch0, 0.0)
		var in1 := dir1 * inner_r + Vector3(0.0, arch1, 0.0)
		var out0 := dir0 * (inner_r + l0) + Vector3(0.0, arch0 + dip0, 0.0)
		var out1 := dir1 * (inner_r + l1) + Vector3(0.0, arch1 + dip1, 0.0)

		var u0t := in0 + Vector3(0, ht, 0)
		var u1t := in1 + Vector3(0, ht, 0)
		var u0b := out0 + Vector3(0, ht, 0)
		var u1b := out1 + Vector3(0, ht, 0)
		var d0t := in0 - Vector3(0, ht, 0)
		var d1t := in1 - Vector3(0, ht, 0)
		var d0b := out0 - Vector3(0, ht, 0)
		var d1b := out1 - Vector3(0, ht, 0)

		_tri_out(st, u0t, u1t, u1b, Vector3.UP)
		_tri_out(st, u0t, u1b, u0b, Vector3.UP)
		_tri_out(st, d1t, d0t, d0b, Vector3.DOWN)
		_tri_out(st, d1t, d0b, d1b, Vector3.DOWN)
		var fn := ((dir0 + dir1) * 0.5).normalized()
		_tri_out(st, u0b, u1b, d1b, fn)
		_tri_out(st, u0b, d1b, d0b, fn)
	st.generate_normals()
	return st.commit()


func _build_deck_mesh(half_w: float, half_l: float, thickness: float) -> ArrayMesh:
	var outline: Array[Vector2] = []
	var segs := 20
	for i in segs:
		var ang := (float(i) / float(segs)) * TAU
		var sx := sin(ang)
		var cz := cos(ang)
		var taper := 0.88 if cz < 0.0 else 0.98
		var x := signf(sx) * pow(absf(sx), 0.74) * half_w * taper
		var z := signf(cz) * pow(absf(cz), 0.68) * half_l
		outline.append(Vector2(x, z))

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hy := thickness * 0.5
	var n := outline.size()
	for i in n:
		var a := outline[i]
		var b := outline[(i + 1) % n]
		var ya := pow(absf(a.y) / half_l, 2.3) * 0.068
		var yb := pow(absf(b.y) / half_l, 2.3) * 0.068

		var p_at := Vector3(a.x * 0.96, hy + ya, a.y * 0.96)
		var p_bt := Vector3(b.x * 0.96, hy + yb, b.y * 0.96)
		var p_ab := Vector3(a.x * 0.84, -hy + ya * 0.75, a.y * 0.84)
		var p_bb := Vector3(b.x * 0.84, -hy + yb * 0.75, b.y * 0.84)

		var edge_n := Vector3(b.y - a.y, 0.0, -(b.x - a.x)).normalized()
		if edge_n.dot(Vector3((a.x + b.x) * 0.5, 0.0, (a.y + b.y) * 0.5)) < 0.0:
			edge_n = -edge_n
		_tri_out(st, p_at, p_bt, p_bb, edge_n)
		_tri_out(st, p_at, p_bb, p_ab, edge_n)
		_tri_out(st, Vector3(0.0, hy, 0.0), p_at, p_bt, Vector3.UP)
		_tri_out(st, Vector3(0.0, -hy, 0.0), p_bb, p_ab, Vector3.DOWN)
	return st.commit()


func _build_nacelle_mesh() -> ArrayMesh:
	# Tapered beveled thruster nacelle hugging hoverboard side edge cleanly (length along Z).
	var rings: Array[Vector4] = [
		Vector4(-0.26, 0.036, 0.032, 0.0),   # Tapered front intake lip
		Vector4(-0.18, 0.062, 0.052, 0.0),   # Wide cowling shoulder
		Vector4(0.14, 0.064, 0.054, 0.0),    # Main housing body
		Vector4(0.26, 0.052, 0.046, 0.0),    # Tapered rear nozzle ring
	]
	var mesh := _build_lofted_oval_mesh(rings, 12)
	return mesh


# ---------------------------------------------------------------------------
# Rig Construction
# ---------------------------------------------------------------------------

func _build_contact_shadow() -> void:
	_contact_shadow = MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(1.30, 1.66)
	_contact_shadow.mesh = qm
	_contact_shadow.material_override = _mat_shadow
	_contact_shadow.position = Vector3(0.0, 0.025, 0.0)
	_contact_shadow.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_contact_shadow)


func _build_hoverboard() -> void:
	_board_root = Node3D.new()
	_board_root.name = "Hoverboard"
	_board_root.position = Vector3(0.0, BOARD_BASE_Y, 0.0)
	add_child(_board_root)

	# Translucent glowing hover cushion ring anchored cleanly ABOVE rails/podium (never clips sleepers!).
	_hover_ring = MeshInstance3D.new()
	var hqm := QuadMesh.new()
	hqm.size = Vector2(1.18, 1.62)
	_hover_ring.mesh = hqm
	_hover_ring.material_override = _mat_hover_ring
	_hover_ring.position = Vector3(0.0, 0.236, 0.0)
	_hover_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_hover_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_hover_ring)

	# Sculpted twin-tip curved deck slab (slightly wider/longer to cradle athletic surf stance cleanly!).
	var deck := MeshInstance3D.new()
	deck.mesh = _build_deck_mesh(0.275, 0.65, 0.056)
	deck.material_override = _mat_board_body
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_board_root.add_child(deck)

	# Recessed dark grip tape top pad + graphic racing center stripe + nose chevron.
	_board_root.add_child(_box(Vector3(0.35, 0.014, 0.86), Vector3(0.0, 0.030, 0.0), _mat_board_grip, Vector3.ZERO, false))
	_board_root.add_child(_box(Vector3(0.072, 0.016, 0.96), Vector3(0.0, 0.032, 0.0), _mat_board_stripe, Vector3.ZERO, false))
	_board_root.add_child(_box(Vector3(0.16, 0.016, 0.06), Vector3(-0.04, 0.046, -0.37), _mat_board_stripe, Vector3(-7.0, 24.0, 0.0), false))
	_board_root.add_child(_box(Vector3(0.16, 0.016, 0.06), Vector3(0.04, 0.046, -0.37), _mat_board_stripe, Vector3(-7.0, -24.0, 0.0), false))

	# Sleek integrated side bumper nacelles (tucked right into board edge — ZERO detached floating cylinders!).
	var nac_mesh := _build_nacelle_mesh()
	for side: float in [-1.0, 1.0]:
		var nx := side * 0.232
		# Fairing strut blending nacelle into deck edge seamlessly.
		_board_root.add_child(_box(Vector3(0.085, 0.042, 0.42), Vector3(side * 0.205, -0.008, 0.08), _mat_dark, Vector3.ZERO, true))
		var nac := MeshInstance3D.new()
		nac.mesh = nac_mesh
		nac.material_override = _mat_dark
		nac.position = Vector3(nx, -0.006, 0.10)
		nac.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		nac.scale = Vector3(0.95, 1.0, 1.05)
		nac.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		_board_root.add_child(nac)
		# Metallic front intake bezel ring.
		_board_root.add_child(_torus(0.030, 0.046, 14, 8, Vector3(nx, -0.006, -0.155), _mat_metal, Vector3(90.0, 0.0, 0.0)))
		# Glowing emissive side energy trim strip tucked flush along outer flank.
		_board_root.add_child(_box(Vector3(0.016, 0.024, 0.30), Vector3(nx + side * 0.056, -0.002, 0.09), _mat_thruster, Vector3.ZERO, false))
		# Glowing rear plasma thruster nozzle ring + recessed glowing exhaust core!
		_board_root.add_child(_torus(0.034, 0.054, 16, 8, Vector3(nx, -0.006, 0.365), _mat_metal, Vector3(90.0, 0.0, 0.0)))
		_board_root.add_child(_torus(0.022, 0.042, 16, 8, Vector3(nx, -0.006, 0.376), _mat_thruster, Vector3(90.0, 0.0, 0.0)))
		_board_root.add_child(_cyl(0.032, 0.024, 0.022, 12, Vector3(nx, -0.006, 0.372), _mat_thruster, Vector3(90.0, 0.0, 0.0), false))
		# Underside hover turbine glow discs.
		for az: float in [-0.28, 0.28]:
			_board_root.add_child(_torus(0.068, 0.098, 16, 8, Vector3(side * 0.095, -0.034, az), _mat_metal, Vector3.ZERO))
			_board_root.add_child(_cyl(0.072, 0.066, 0.018, 12, Vector3(side * 0.095, -0.038, az), _mat_thruster, Vector3.ZERO, false))

	# Distinct board silhouette extras!
	_board_sunbeam_extras = Node3D.new()
	for side: float in [-1.0, 1.0]:
		_board_sunbeam_extras.add_child(_box(Vector3(0.024, 0.075, 0.26), Vector3(side * 0.16, -0.042, 0.36), _mat_board_stripe, Vector3(-8.0, 0.0, side * 24.0), false))
	_board_root.add_child(_board_sunbeam_extras)

	_board_flare_extras = Node3D.new()
	for side: float in [-1.0, 1.0]:
		_board_flare_extras.add_child(_box(Vector3(0.24, 0.032, 0.36), Vector3(side * 0.31, 0.004, 0.20), _mat_board_body, Vector3(0.0, side * -22.0, side * 9.0)))
		_board_flare_extras.add_child(_box(Vector3(0.075, 0.024, 0.30), Vector3(side * 0.40, 0.014, 0.24), _mat_thruster, Vector3(0.0, side * -22.0, 0.0), false))
	_board_flare_extras.visible = false
	_board_root.add_child(_board_flare_extras)

	_board_prism_extras = Node3D.new()
	for side: float in [-1.0, 1.0]:
		_board_prism_extras.add_child(_box(Vector3(0.036, 0.125, 0.44), Vector3(side * 0.29, 0.040, 0.30), _mat_thruster, Vector3(12.0, side * -12.0, side * -24.0), false))
		_board_prism_extras.add_child(_box(Vector3(0.026, 0.026, 0.90), Vector3(side * 0.22, 0.028, 0.0), _mat_thruster, Vector3.ZERO, false))
	_board_prism_extras.visible = false
	_board_root.add_child(_board_prism_extras)


func _build_runner() -> void:
	_body_root = Node3D.new()
	_body_root.name = "RunnerBody"
	_body_root.position = Vector3(0.0, BOARD_BASE_Y + DECK_SURFACE_OFFSET, 0.0)
	add_child(_body_root)

	# 1. Sculpted pelvis / athletic jogger hip block tapered cleanly inside jacket hem.
	var pelvis_rings: Array[Vector4] = [
		Vector4(0.66, 0.150, 0.106, 0.0),
		Vector4(0.74, 0.158, 0.112, 0.0),
		Vector4(0.81, 0.142, 0.100, 0.0),
	]
	var pelvis := MeshInstance3D.new()
	pelvis.mesh = _build_lofted_oval_mesh(pelvis_rings, 20)
	pelvis.material_override = _mat_pants
	pelvis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_body_root.add_child(pelvis)

	# 2. Articulated legs with staggered athletic surf stance INSIDE deck footprint!
	_leg_l_pivot = Node3D.new()
	_leg_l_pivot.position = Vector3(-0.098, 0.72, -0.04)
	_body_root.add_child(_leg_l_pivot)
	var l_refs := _populate_leg(_leg_l_pivot, -1.0)
	_knee_l_pivot = l_refs[0] as Node3D
	_foot_l_pivot = l_refs[1] as Node3D

	_leg_r_pivot = Node3D.new()
	_leg_r_pivot.position = Vector3(0.098, 0.72, 0.05)
	_body_root.add_child(_leg_r_pivot)
	var r_refs := _populate_leg(_leg_r_pivot, 1.0)
	_knee_r_pivot = r_refs[0] as Node3D
	_foot_r_pivot = r_refs[1] as Node3D

	# 3. Sculpted tapered athletic bomber jacket torso (NO flat rectangular slab!).
	_torso_pivot = Node3D.new()
	_torso_pivot.position = Vector3(0.0, 0.78, 0.0)
	_body_root.add_child(_torso_pivot)

	# Ribbed dark waist cuff hem clearing pelvis cleanly (+0.024 m radial clearance — zero seam z-fight!).
	var hem_rings: Array[Vector4] = [
		Vector4(-0.022, 0.168, 0.126, 0.0),
		Vector4(0.008, 0.174, 0.130, 0.0),
		Vector4(0.058, 0.172, 0.128, 0.0),
	]
	var hem := MeshInstance3D.new()
	hem.mesh = _build_lofted_oval_mesh(hem_rings, 22)
	hem.material_override = _mat_dark
	hem.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_torso_pivot.add_child(hem)

	# Smooth sculpted athletic chest torso (broad shoulders tapering down to trim waist).
	var torso_rings: Array[Vector4] = [
		Vector4(0.05, 0.158, 0.116, 0.0),
		Vector4(0.16, 0.172, 0.126, -0.004),
		Vector4(0.30, 0.198, 0.138, -0.008),
		Vector4(0.41, 0.214, 0.128, -0.004),
		Vector4(0.47, 0.180, 0.106, 0.004),
		Vector4(0.51, 0.098, 0.088, 0.005),
	]
	var torso := MeshInstance3D.new()
	torso.mesh = _build_lofted_oval_mesh(torso_rings, 22)
	torso.material_override = _mat_jacket
	torso.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_torso_pivot.add_child(torso)

	# Layered upper chest color-block yoke (slightly proud of torso for crisp graphic bomber style!).
	var yoke_rings: Array[Vector4] = [
		Vector4(0.33, 0.205, 0.143, -0.008),
		Vector4(0.41, 0.218, 0.132, -0.004),
		Vector4(0.475, 0.182, 0.108, 0.004),
	]
	var yoke := MeshInstance3D.new()
	yoke.mesh = _build_lofted_oval_mesh(yoke_rings, 22)
	yoke.material_override = _mat_jacket_yoke
	yoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_torso_pivot.add_child(yoke)

	# Crisp thin accent chest piping separating yoke and jacket body.
	_torso_pivot.add_child(_torus(0.124, 0.138, 22, 8, Vector3(0.0, 0.332, -0.008), _mat_accent, Vector3.ZERO, Vector3(1.52, 0.72, 1.07)))

	# Sleek recessed center front zipper seam following chest slope cleanly (NO protruding black bars!).
	_torso_pivot.add_child(_box(Vector3(0.011, 0.27, 0.016), Vector3(0.0, 0.20, -0.135), _mat_dark, Vector3(-7.0, 0.0, 0.0), false))
	_torso_pivot.add_child(_box(Vector3(0.011, 0.15, 0.016), Vector3(0.0, 0.40, -0.137), _mat_dark, Vector3(12.0, 0.0, 0.0), false))
	_torso_pivot.add_child(_box(Vector3(0.017, 0.030, 0.022), Vector3(0.0, 0.42, -0.141), _mat_metal, Vector3.ZERO, false))

	# Padded stand-up collar & tucked hoodie hood behind neck (+Z).
	_torso_pivot.add_child(_torus(0.068, 0.104, 18, 10, Vector3(0.0, 0.505, 0.0), _mat_dark, Vector3.ZERO, Vector3(1.06, 1.25, 0.98)))
	_torso_pivot.add_child(_cap(0.072, 0.24, Vector3(0.0, 0.465, 0.118), _mat_jacket_yoke, Vector3(14.0, 0.0, 90.0), Vector3(0.95, 1.0, 0.88)))

	# Sleek chamfered rounded-corner backpack on back (+Z) with glowing diamond emblem!
	var pack := MeshInstance3D.new()
	pack.mesh = _build_chamfer_box_mesh(0.24, 0.30, 0.115, 0.045)
	pack.material_override = _mat_bag
	pack.position = Vector3(0.0, 0.285, 0.168)
	pack.rotation_degrees = Vector3(6.0, 0.0, 0.0)
	pack.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	_torso_pivot.add_child(pack)
	var pocket := MeshInstance3D.new()
	pocket.mesh = _build_chamfer_box_mesh(0.185, 0.115, 0.042, 0.026)
	pocket.material_override = _mat_dark
	pocket.position = Vector3(0.0, 0.215, 0.228)
	pocket.rotation_degrees = Vector3(6.0, 0.0, 0.0)
	pocket.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_torso_pivot.add_child(pocket)
	# Glowing diamond/chevron emblem on upper backpack!
	_torso_pivot.add_child(_box(Vector3(0.056, 0.056, 0.018), Vector3(0.0, 0.345, 0.228), _mat_accent, Vector3(6.0, 0.0, 45.0), false))
	_torso_pivot.add_child(_box(Vector3(0.026, 0.026, 0.022), Vector3(0.0, 0.345, 0.232), _mat_dark, Vector3(6.0, 0.0, 45.0), false))
	# Curved top carry loop handle.
	_torso_pivot.add_child(_torus(0.024, 0.036, 12, 6, Vector3(0.0, 0.445, 0.15), _mat_dark, Vector3(90.0, 0.0, 0.0)))
	# Contoured shoulder straps tucked cleanly over shoulder crest (ZERO chest clipping sliver!).
	for sx: float in [-0.118, 0.118]:
		_torso_pivot.add_child(_torus(0.102, 0.120, 16, 8, Vector3(sx, 0.372, 0.068), _mat_dark, Vector3(0.0, 90.0, 0.0), Vector3(1.06, 1.02, 0.42)))

	# 4. Raglan sloped sleeves & articulated arms (no bulbous marshmallow shoulder balls!).
	_arm_l_pivot = Node3D.new()
	_arm_l_pivot.position = Vector3(-0.205, 0.415, 0.0)
	_torso_pivot.add_child(_arm_l_pivot)
	_forearm_l_pivot = _populate_arm(_arm_l_pivot, -1.0)

	_arm_r_pivot = Node3D.new()
	_arm_r_pivot.position = Vector3(0.205, 0.415, 0.0)
	_torso_pivot.add_child(_arm_r_pivot)
	_forearm_r_pivot = _populate_arm(_arm_r_pivot, 1.0)

	# 5. Neck + sleek sculpted over-ear headphones resting clearly around collar!
	_torso_pivot.add_child(_cyl(0.062, 0.070, 0.115, 14, Vector3(0.0, 0.545, 0.0), _mat_skin))
	# Smooth headband arc resting behind neck.
	_torso_pivot.add_child(_torus(0.102, 0.124, 18, 8, Vector3(0.0, 0.518, 0.025), _mat_dark, Vector3(26.0, 0.0, 0.0), Vector3(1.14, 0.90, 1.0)))
	for hx: float in [-0.132, 0.132]:
		var cup := Node3D.new()
		cup.position = Vector3(hx, 0.530, -0.052)
		cup.rotation_degrees = Vector3(-10.0, hx * -140.0, 90.0)
		_torso_pivot.add_child(cup)
		cup.add_child(_cyl(0.048, 0.048, 0.042, 14, Vector3.ZERO, _mat_dark))
		cup.add_child(_torus(0.028, 0.046, 14, 8, Vector3(0.0, -0.018, 0.0), _mat_dark))
		cup.add_child(_torus(0.022, 0.036, 14, 8, Vector3(0.0, 0.022, 0.0), _mat_accent))

	_head_pivot = Node3D.new()
	_head_pivot.position = Vector3(0.0, 0.59, 0.0)
	_torso_pivot.add_child(_head_pivot)
	_populate_head(_head_pivot)


func _populate_leg(pivot: Node3D, side: float) -> Array:
	# Seamless tapered athletic jogger thigh (oval slightly front-to-back, ZERO bulbous sphere overlap!).
	var thigh := _cyl(0.088, 0.066, 0.34, 14, Vector3(0.0, -0.155, 0.0), _mat_pants, Vector3.ZERO, true, Vector3(0.95, 1.0, 1.06))
	pivot.add_child(thigh)
	# Subtle side seam piping along outer thigh.
	pivot.add_child(_box(Vector3(0.012, 0.25, 0.020), Vector3(side * 0.072, -0.155, 0.0), _mat_accent, Vector3(0.0, 0.0, side * -3.5), false))

	# Articulated knee pivot tucked cleanly inside thigh/shin transition.
	var knee := Node3D.new()
	knee.position = Vector3(0.0, -0.315, 0.0)
	pivot.add_child(knee)
	knee.add_child(_sph(0.064, Vector3.ZERO, _mat_pants, Vector3(0.94, 1.0, 1.02)))

	# Slim tapered jogger shin.
	knee.add_child(_cyl(0.066, 0.048, 0.29, 14, Vector3(0.0, -0.145, 0.0), _mat_pants, Vector3.ZERO, true, Vector3(0.96, 1.0, 1.02)))
	knee.add_child(_box(Vector3(0.011, 0.22, 0.018), Vector3(side * 0.056, -0.145, 0.0), _mat_accent, Vector3(0.0, 0.0, side * -3.5), false))
	# Dark ribbed elastic ankle cuff band.
	knee.add_child(_cyl(0.056, 0.050, 0.055, 14, Vector3(0.0, -0.29, 0.0), _mat_dark))

	# Articulated sneaker pivot anchored cleanly at bottom of ankle (sole bottom at -0.095 -> total leg drop 0.72!).
	var foot := Node3D.new()
	foot.position = Vector3(0.0, -0.335, 0.0)
	knee.add_child(foot)

	# Chunky stylized high-top sneaker with rounded toe box & contrasting thick rubber sole!
	var sole_mesh := _build_chamfer_box_mesh(0.132, 0.265, 0.048, 0.048)
	var sole := MeshInstance3D.new()
	sole.mesh = sole_mesh
	sole.material_override = _mat_shoe_sole
	sole.position = Vector3(0.0, -0.046, -0.036)
	sole.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	sole.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	foot.add_child(sole)

	var upper_mesh := _build_chamfer_box_mesh(0.118, 0.205, 0.072, 0.040)
	var upper := MeshInstance3D.new()
	upper.mesh = upper_mesh
	upper.material_override = _mat_shoes
	upper.position = Vector3(0.0, 0.008, -0.012)
	upper.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	upper.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	foot.add_child(upper)

	# Rounded white toe box extending cleanly forward (-Z) + raised ankle collar.
	foot.add_child(_sph(0.056, Vector3(0.0, -0.002, -0.118), _mat_white, Vector3(0.98, 0.70, 1.15)))
	foot.add_child(_cyl(0.056, 0.058, 0.068, 12, Vector3(0.0, 0.042, 0.034), _mat_shoes))
	# Accent side swoosh strip & laces patch.
	foot.add_child(_box(Vector3(0.124, 0.022, 0.10), Vector3(0.0, 0.004, -0.020), _mat_accent, Vector3(4.0, 0.0, 0.0), false))
	foot.add_child(_box(Vector3(0.074, 0.018, 0.075), Vector3(0.0, 0.046, -0.042), _mat_white, Vector3(-28.0, 0.0, 0.0), false))
	return [knee, foot]


func _populate_arm(pivot: Node3D, side: float) -> Node3D:
	# Sloped raglan shoulder blend tucked seamlessly inside upper chest (NO bulbous marshmallow spheres!).
	pivot.add_child(_sph(0.064, Vector3(side * -0.012, 0.0, 0.0), _mat_accent, Vector3(1.06, 0.94, 0.96)))
	# Tapered raglan upper sleeve.
	pivot.add_child(_cyl(0.062, 0.050, 0.255, 14, Vector3(0.0, -0.125, 0.0), _mat_accent))
	var forearm := Node3D.new()
	forearm.position = Vector3(0.0, -0.255, 0.0)
	pivot.add_child(forearm)
	# Smooth cuffed elbow blend + rolled dark cuff + exposed athletic forearm + wristband.
	forearm.add_child(_sph(0.049, Vector3.ZERO, _mat_accent))
	forearm.add_child(_cyl(0.056, 0.052, 0.046, 12, Vector3(0.0, -0.026, 0.0), _mat_dark))
	forearm.add_child(_cyl(0.049, 0.040, 0.205, 12, Vector3(0.0, -0.118, 0.0), _mat_skin))
	forearm.add_child(_cyl(0.045, 0.044, 0.036, 12, Vector3(0.0, -0.198, 0.0), _mat_accent, Vector3.ZERO, false))
	# Sculpted stylized hand + thumb.
	forearm.add_child(_sph(0.046, Vector3(0.0, -0.252, 0.0), _mat_skin, Vector3(0.84, 1.12, 0.88)))
	forearm.add_child(_sph(0.022, Vector3(side * -0.032, -0.232, -0.024), _mat_skin))
	return forearm


func _populate_head(pivot: Node3D) -> void:
	# Refined sculpted head: slightly wider brow tapering softly to a clean jaw/chin.
	var head_rings: Array[Vector4] = [
		Vector4(0.015, 0.062, 0.072, -0.008),  # Chin tip
		Vector4(0.068, 0.114, 0.118, -0.005),  # Jawline
		Vector4(0.138, 0.138, 0.142, 0.0),     # Cheekbones
		Vector4(0.208, 0.136, 0.144, 0.004),   # Brow/temples
		Vector4(0.268, 0.098, 0.106, 0.008),   # Upper skull under cap
		Vector4(0.292, 0.040, 0.044, 0.008),
	]
	var head := MeshInstance3D.new()
	head.mesh = _build_lofted_oval_mesh(head_rings, 22)
	head.material_override = _mat_skin
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	pivot.add_child(head)

	# Ears.
	for sx: float in [-0.134, 0.134]:
		pivot.add_child(_sph(0.034, Vector3(sx, 0.145, 0.012), _mat_skin, Vector3(0.52, 1.0, 0.82)))
	# Subtle sculpted nose (-Z front).
	pivot.add_child(_sph(0.020, Vector3(0.0, 0.116, -0.142), _mat_skin, Vector3(0.88, 0.78, 1.25), false))

	# Stylish curved sport sunglasses/visor (glossy reflective sky-tinted lens + bold accent frame!).
	var visor_node := Node3D.new()
	visor_node.position = Vector3(0.0, 0.165, 0.0)
	pivot.add_child(visor_node)
	# Reflective curved shield lens wrapping smoothly across the brow.
	var lens := MeshInstance3D.new()
	lens.mesh = _build_curved_visor_ribbon(0.146, 0.054, 0.014, 0.80, 18, 0.007)
	lens.material_override = _mat_visor_lens
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visor_node.add_child(lens)
	# Bold colored top brow frame + thin lower lip frame matching skin accent!
	var brow_frame := MeshInstance3D.new()
	brow_frame.mesh = _build_curved_visor_ribbon(0.149, 0.014, 0.018, 0.86, 18, 0.007)
	brow_frame.material_override = _mat_accent
	brow_frame.position = Vector3(0.0, 0.028, 0.0)
	brow_frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visor_node.add_child(brow_frame)
	var low_frame := MeshInstance3D.new()
	low_frame.mesh = _build_curved_visor_ribbon(0.146, 0.009, 0.013, 0.74, 16, 0.007)
	low_frame.material_override = _mat_accent
	low_frame.position = Vector3(0.0, -0.027, 0.0)
	low_frame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visor_node.add_child(low_frame)
	# Side temple arms tucking neatly over the ears.
	for sx: float in [-1.0, 1.0]:
		visor_node.add_child(_box(Vector3(0.014, 0.018, 0.125), Vector3(sx * 0.132, 0.014, -0.036), _mat_accent, Vector3(6.0, sx * -10.0, 0.0), false))

	# Clean expressive eyebrows peeking slightly above visor frame.
	for sx: float in [-0.048, 0.048]:
		var brow_tilt := -9.0 if sx < 0.0 else 7.0
		pivot.add_child(_box(Vector3(0.042, 0.011, 0.012), Vector3(sx, 0.205, -0.136), _mat_hair, Vector3(0.0, 0.0, brow_tilt), false))

	# Confident subtle asymmetric smirk (natural warm tone, zero dark slit box!).
	pivot.add_child(_cap(0.006, 0.044, Vector3(0.010, 0.072, -0.122), _mat_smirk, Vector3(0.0, -14.0, 79.0), Vector3(1.0, 1.0, 0.6)))

	# Stylized hair tufts framing temples & nape neatly beneath cap rim!
	pivot.add_child(_sph(0.118, Vector3(0.0, 0.155, 0.064), _mat_hair, Vector3(1.02, 0.72, 0.84)))
	for sx: float in [-0.112, 0.112]:
		pivot.add_child(_cap(0.022, 0.058, Vector3(sx, 0.165, 0.030), _mat_hair, Vector3(12.0, 0.0, sx * 24.0)))

	# Clean sculpted baseball cap — ZERO Z-fighting & ZERO front sticker patch!
	var cap_group := Node3D.new()
	cap_group.position = Vector3(0.0, 0.220, 0.002)
	cap_group.rotation_degrees = Vector3(6.0, 0.0, 0.0)
	pivot.add_child(cap_group)
	# Smooth oval dome crown.
	cap_group.add_child(_sph(0.146, Vector3(0.0, 0.010, 0.004), _mat_cap, Vector3(1.0, 0.78, 1.05)))
	# Raised lower sweatband rim cleanly OUTSIDE crown radius (+0.015 m clearance — ZERO dark slivers!).
	cap_group.add_child(_torus(0.138, 0.162, 22, 10, Vector3(0.0, -0.008, 0.004), _mat_dark, Vector3.ZERO, Vector3(1.0, 0.85, 1.05)))
	# Sleek curved top crown button + seam accent ribs.
	cap_group.add_child(_sph(0.019, Vector3(0.0, 0.126, 0.004), _mat_accent, Vector3(1.0, 0.65, 1.0), false))
	# Proper curved visor brim extending forward (-Z) with subtle accent piping!
	var brim := MeshInstance3D.new()
	brim.mesh = _build_curved_brim_mesh(0.134, 0.132, 0.94, 0.016)
	brim.material_override = _mat_cap
	brim.position = Vector3(0.0, -0.014, 0.004)
	brim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	cap_group.add_child(brim)
	var brim_edge := MeshInstance3D.new()
	brim_edge.mesh = _build_curved_visor_ribbon(0.264, 0.010, 0.012, 0.60, 14, 0.006)
	brim_edge.material_override = _mat_accent
	brim_edge.position = Vector3(0.0, -0.032, 0.004)
	brim_edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cap_group.add_child(brim_edge)


func _build_gameplay_props() -> void:
	# 1. Translucent Hoverboard Shield Bubble (visible ONLY when hoverboard is active in PLAYING!).
	_shield_bubble = Node3D.new()
	_shield_bubble.name = "ShieldBubble"
	_shield_bubble.position = Vector3(0.0, 1.16, 0.0)
	_shield_bubble.visible = false
	add_child(_shield_bubble)

	_shield_mat = StandardMaterial3D.new()
	_shield_mat.albedo_color = Color(0.18, 0.90, 1.0, 0.16)
	_shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_shield_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_shield_mat.cull_mode = BaseMaterial3D.CULL_BACK
	_shield_mat.render_priority = 4

	var b_sphere := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.02
	sm.height = 2.18
	sm.radial_segments = 24
	sm.rings = 14
	b_sphere.mesh = sm
	b_sphere.material_override = _shield_mat
	b_sphere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shield_bubble.add_child(b_sphere)

	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color("#5CEEFF")
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	ring_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	ring_mat.render_priority = 5
	_shield_ring = _torus(0.96, 1.01, 28, 8, Vector3.ZERO, ring_mat, Vector3(18.0, 0.0, 14.0), Vector3.ONE, false)
	_shield_bubble.add_child(_shield_ring)

	# 2. Dual-thruster Solar Jetpack mounted over backpack (hidden unless jetpack active).
	_jetpack_root = Node3D.new()
	_jetpack_root.name = "SolarJetpack"
	_jetpack_root.position = Vector3(0.0, 0.28, 0.23)
	_jetpack_root.visible = false
	_torso_pivot.add_child(_jetpack_root)

	var jet_body_mat := _make_gloss_mat(Color("#FF7A1A"), 0.28, 0.45)
	jet_body_mat.clearcoat_enabled = true
	jet_body_mat.clearcoat = 0.7
	var flame_mat := StandardMaterial3D.new()
	flame_mat.albedo_color = Color(1.0, 0.78, 0.25, 0.92)
	flame_mat.emission_enabled = true
	flame_mat.emission = Color("#FF9A1F")
	flame_mat.emission_energy_multiplier = 2.4
	flame_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	flame_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

	_jetpack_root.add_child(_box(Vector3(0.32, 0.16, 0.10), Vector3(0.0, 0.06, -0.02), _mat_metal, Vector3.ZERO, false))
	var flames: Array[MeshInstance3D] = []
	for side: float in [-1.0, 1.0]:
		var cx := side * 0.155
		_jetpack_root.add_child(_cyl(0.068, 0.072, 0.34, 14, Vector3(cx, 0.02, 0.02), jet_body_mat, Vector3.ZERO, true))
		_jetpack_root.add_child(_sph(0.068, Vector3(cx, 0.19, 0.02), _mat_metal, Vector3(1.0, 0.85, 1.0), false))
		_jetpack_root.add_child(_torus(0.056, 0.076, 12, 8, Vector3(cx, -0.15, 0.02), _mat_dark, Vector3.ZERO, Vector3.ONE, false))
		# Outer stylized wing fin.
		_jetpack_root.add_child(_box(Vector3(0.14, 0.18, 0.022), Vector3(cx + side * 0.09, 0.0, 0.02), _mat_accent, Vector3(0.0, side * -12.0, side * -18.0), false))
		# Exhaust flame cone.
		var cone := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.062
		cm.bottom_radius = 0.008
		cm.height = 0.56
		cm.radial_segments = 10
		cone.mesh = cm
		cone.material_override = flame_mat
		cone.position = Vector3(cx, -0.44, 0.02)
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_jetpack_root.add_child(cone)
		flames.append(cone)
	_jet_flame_l = flames[0]
	_jet_flame_r = flames[1]

	# 3. Magnet floating energy halo around torso/hips.
	_magnet_halo = Node3D.new()
	_magnet_halo.name = "MagnetHalo"
	_magnet_halo.position = Vector3(0.0, 1.02, 0.0)
	_magnet_halo.visible = false
	add_child(_magnet_halo)
	var mag_mat := StandardMaterial3D.new()
	mag_mat.albedo_color = Color("#FF4D6D")
	mag_mat.emission_enabled = true
	mag_mat.emission = Color("#FF4D6D")
	mag_mat.emission_energy_multiplier = 1.6
	mag_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mag_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_magnet_halo.add_child(_torus(0.54, 0.585, 28, 8, Vector3.ZERO, mag_mat, Vector3(22.0, 0.0, 0.0), Vector3.ONE, false))
	var tip_mat := _make_gloss_mat(Color("#E2E8F0"), 0.25, 0.85)
	_magnet_halo.add_child(_box(Vector3(0.11, 0.09, 0.09), Vector3(0.56, 0.0, 0.0), tip_mat, Vector3.ZERO, false))
	_magnet_halo.add_child(_box(Vector3(0.11, 0.09, 0.09), Vector3(-0.56, 0.0, 0.0), tip_mat, Vector3.ZERO, false))

	# 4. Air Sneakers spring glow rings under each shoe.
	var snk_mat := StandardMaterial3D.new()
	snk_mat.albedo_color = Color("#34D399")
	snk_mat.emission_enabled = true
	snk_mat.emission = Color("#34D399")
	snk_mat.emission_energy_multiplier = 1.9
	snk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	snk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sneaker_glow_l = _torus(0.13, 0.175, 16, 6, Vector3(0.0, -0.068, -0.03), snk_mat, Vector3.ZERO, Vector3(0.85, 1.0, 1.35), false)
	_sneaker_glow_l.visible = false
	_foot_l_pivot.add_child(_sneaker_glow_l)
	_sneaker_glow_r = _torus(0.13, 0.175, 16, 6, Vector3(0.0, -0.068, -0.03), snk_mat, Vector3.ZERO, Vector3(0.85, 1.0, 1.35), false)
	_sneaker_glow_r.visible = false
	_foot_r_pivot.add_child(_sneaker_glow_r)


# ---------------------------------------------------------------------------
# Public API for World Controller & GameSession
# ---------------------------------------------------------------------------

func apply_skin(skin_dict: Dictionary) -> void:
	var jacket: Color = skin_dict.get("jacket", Color("#FF5A26"))
	var accent: Color = skin_dict.get("accent", Color("#FFD644"))
	var pants: Color = skin_dict.get("pants", Color("#1D2E5E"))
	var cap: Color = skin_dict.get("cap", Color("#FF3B2F"))
	var skin: Color = skin_dict.get("skin", Color("#F2B892"))
	var shoes: Color = skin_dict.get("shoes", Color("#FFFFFF"))

	_mat_jacket.albedo_color = jacket
	_mat_jacket_yoke.albedo_color = jacket.darkened(0.20)
	_mat_accent.albedo_color = accent
	_mat_accent.emission = accent
	_mat_pants.albedo_color = pants
	_mat_cap.albedo_color = cap
	_mat_skin.albedo_color = skin
	_mat_shoes.albedo_color = shoes
	_mat_shoe_sole.albedo_color = accent if shoes.get_luminance() > 0.72 else Color("#FFF5E4")


func apply_board(board_dict: Dictionary) -> void:
	var body_col: Color = board_dict.get("body", Color("#00D4E6"))
	var stripe_col: Color = board_dict.get("stripe", Color("#FFD644"))
	var glow_col: Color = board_dict.get("glow", Color("#38BDF8"))
	var board_id := str(board_dict.get("id", "sunbeam"))

	_mat_board_body.albedo_color = body_col
	_mat_board_stripe.albedo_color = stripe_col
	_mat_thruster.set_shader_parameter("base_color", body_col)
	_mat_thruster.set_shader_parameter("glow_color", glow_col)
	_mat_hover_ring.albedo_color = glow_col

	_board_sunbeam_extras.visible = (board_id == "sunbeam")
	_board_flare_extras.visible = (board_id == "flare")
	_board_prism_extras.visible = (board_id == "prism")


func set_target_lane(lane: int) -> void:
	_target_lane = clampi(lane, -1, 1)
	_target_x = float(_target_lane) * LANE_WIDTH


func set_lane_instant(lane: int, bank_dir: float = 0.0) -> void:
	var clamped := clampi(lane, -1, 1)
	var changed := (clamped != _target_lane)
	_target_lane = clamped
	_target_x = float(_target_lane) * LANE_WIDTH
	if changed or absf(bank_dir) > 0.01:
		var dir := bank_dir if absf(bank_dir) > 0.01 else signf(_target_x - position.x)
		# Immediate visual micro-launch on the VERY same frame as swipe input!
		position.x = lerpf(position.x, _target_x, 0.16)
		_bank_impulse = clampf(-dir * 0.42, -0.52, 0.52)
		_cur_bank = clampf(_cur_bank * 0.35 + _bank_impulse, -0.52, 0.52)


func snap_x(x: float) -> void:
	position.x = x


func set_run_mode(active: bool) -> void:
	_run_mode = active
	_state_time = 0.0
	if active:
		_facing_camera = false
		_manual_yaw_mode = false
		_target_yaw = HERO_FACING_TRACK_YAW
		rotation.y = HERO_FACING_TRACK_YAW
		_body_root.scale = Vector3.ONE
		_squash_impulse = 0.0
		_squash_vel = 0.0
		_update_board_visibility()
		_contact_shadow.position.y = 0.025
	else:
		_hoverboard_active = false
		_hoverboard_flicker = false
		_jetpack_active = false
		_sneakers_active = false
		_magnet_active = false
		_invuln_blink = 0.0
		_stumble_timer = 0.0
		visible = true
		_body_root.scale = Vector3.ONE
		_board_root.visible = true
		_hover_ring.visible = true
		if _shield_bubble != null:
			_shield_bubble.visible = false
		if _jetpack_root != null:
			_jetpack_root.visible = false
		if _magnet_halo != null:
			_magnet_halo.visible = false
		if _sneaker_glow_l != null:
			_sneaker_glow_l.visible = false
		if _sneaker_glow_r != null:
			_sneaker_glow_r.visible = false


func _update_board_visibility() -> void:
	var show_board := (not _run_mode) or _hoverboard_active
	if _board_root != null:
		_board_root.visible = show_board
	if _hover_ring != null:
		_hover_ring.visible = show_board and (_ground_rel_y < 1.6)
	if _shield_bubble != null:
		_shield_bubble.visible = _run_mode and _hoverboard_active


func set_hoverboard_active(active: bool, flicker: bool = false) -> void:
	var was := _hoverboard_active
	_hoverboard_active = active
	_hoverboard_flicker = flicker
	_update_board_visibility()
	if active and not was:
		trigger_land_squash(0.65)


func set_jetpack_active(active: bool) -> void:
	_jetpack_active = active
	if _jetpack_root != null:
		_jetpack_root.visible = _run_mode and active


func set_sneakers_active(active: bool) -> void:
	_sneakers_active = active
	if _sneaker_glow_l != null:
		_sneaker_glow_l.visible = _run_mode and active
	if _sneaker_glow_r != null:
		_sneaker_glow_r.visible = _run_mode and active


func set_magnet_active(active: bool) -> void:
	_magnet_active = active
	if _magnet_halo != null:
		_magnet_halo.visible = _run_mode and active


func set_motion_state(state_name: String, ground_rel_y: float = 0.0) -> void:
	if state_name != _motion_state:
		_motion_state = state_name
		_state_time = 0.0
	_ground_rel_y = maxf(0.0, ground_rel_y)


func set_invuln_timer(t: float) -> void:
	_invuln_blink = maxf(0.0, t)


func trigger_land_squash(strength: float = 1.0) -> void:
	_squash_impulse = maxf(_squash_impulse, clampf(strength, 0.25, 1.35))
	_squash_vel = -4.2 * strength


func trigger_stumble() -> void:
	_stumble_timer = 0.55
	_squash_impulse = 0.55


func trigger_shield_pop() -> void:
	_hoverboard_active = false
	_hoverboard_flicker = false
	_update_board_visibility()
	trigger_land_squash(0.95)


func set_facing_mode(facing_camera: bool, keep_manual_yaw: bool = false) -> void:
	_facing_camera = facing_camera
	if not keep_manual_yaw:
		_manual_yaw_mode = false
		_turntable_yaw = HERO_FACING_CAMERA_YAW
	_target_yaw = _turntable_yaw if facing_camera else HERO_FACING_TRACK_YAW


func set_showroom_mode(in_showroom: bool) -> void:
	_in_showroom = in_showroom
	if _contact_shadow != null:
		_contact_shadow.position.y = 0.145 if in_showroom else 0.025
	if _hover_ring != null:
		_hover_ring.position.y = 0.246 if in_showroom else 0.236


func add_yaw(delta_rad: float) -> void:
	_manual_yaw_mode = true
	_turntable_yaw += delta_rad
	if _facing_camera:
		_target_yaw = _turntable_yaw


func get_yaw() -> float:
	return rotation.y


func get_lane_x() -> float:
	return position.x


func get_target_lane() -> int:
	return _target_lane


func update_run_anim(delta: float, speed: float, is_paused: bool) -> void:
	if is_paused:
		return
	var dt := minf(delta, 0.05)
	_time += dt
	_state_time += dt
	_run_phase += dt * clampf(speed * 0.68, 9.0, 21.0)

	# Spring-damper fast lateral lane tracking with banking tilt.
	var prev_x := position.x
	var move_weight := 1.0 - exp(-22.0 * dt)
	position.x = lerpf(position.x, _target_x, move_weight)
	if absf(position.x - _target_x) < 0.015:
		position.x = _target_x
	var vx := (position.x - prev_x) / maxf(dt, 0.001)
	_bank_impulse = lerpf(_bank_impulse, 0.0, 1.0 - exp(-11.0 * dt))
	var target_bank := clampf(-vx * 0.030 + _bank_impulse, -0.46, 0.46)
	_cur_bank = lerpf(_cur_bank, target_bank, 1.0 - exp(-18.0 * dt))

	rotation.y = lerp_angle(rotation.y, HERO_FACING_TRACK_YAW, 1.0 - exp(-16.0 * dt))

	# Spring squash-and-stretch decay.
	if _squash_impulse > 0.001 or absf(_squash_vel) > 0.001:
		var spring_acc := -_squash_impulse * 160.0 - _squash_vel * 16.0
		_squash_vel += spring_acc * dt
		_squash_impulse += _squash_vel * dt
		if absf(_squash_impulse) < 0.005 and absf(_squash_vel) < 0.02:
			_squash_impulse = 0.0
			_squash_vel = 0.0
	if _stumble_timer > 0.0:
		_stumble_timer = maxf(0.0, _stumble_timer - dt)

	# Invulnerability blink flicker after shield break or revive.
	if _invuln_blink > 0.0:
		_invuln_blink = maxf(0.0, _invuln_blink - dt)
		visible = (int(_invuln_blink * 18.0) % 2 == 0)
	else:
		visible = true

	# Grounded contact shadow tracks ground height cleanly underneath hero!
	_contact_shadow.position.y = -_ground_rel_y + 0.028
	var s_scale := clampf(1.0 + _ground_rel_y * 0.24, 0.9, 2.2)
	_contact_shadow.scale = Vector3(s_scale, s_scale, 1.0)
	var s_alpha := clampf(0.95 - _ground_rel_y * 0.16, 0.18, 0.95)
	_mat_shadow.albedo_color = Color(1.0, 1.0, 1.0, s_alpha)

	var base_hip_y := (BOARD_BASE_Y + DECK_SURFACE_OFFSET) if _hoverboard_active else 0.0
	if _hoverboard_active:
		var bob := sin(_time * 4.2) * 0.045
		_board_root.position.y = BOARD_BASE_Y + bob
		_board_root.rotation.z = _cur_bank * 1.15
		_board_root.rotation.x = -0.06 if _motion_state == "run" else (-0.18 if _motion_state == "jump" else 0.08)
		_hover_ring.visible = _ground_rel_y < 1.8
		var rp := 0.92 + sin(_time * 7.5) * 0.10
		_hover_ring.scale = Vector3(rp, rp, 1.0)
		base_hip_y += bob

	# Shield bubble shimmer + expiring flicker!
	if _shield_bubble != null and _shield_bubble.visible:
		_shield_ring.rotation.y = _time * 3.8
		_shield_ring.rotation.x = sin(_time * 2.2) * 0.35
		var pulse := 1.0 + sin(_time * 5.2) * 0.035
		_shield_bubble.scale = Vector3(pulse, pulse, pulse)
		var flick := 1.0 if (not _hoverboard_flicker or int(_time * 14.0) % 2 == 0) else 0.25
		_shield_mat.albedo_color = Color(0.18, 0.90, 1.0, 0.16 * flick)

	# Magnet halo rotation!
	if _magnet_halo != null and _magnet_halo.visible:
		_magnet_halo.rotation.y = _time * 5.5
		_magnet_halo.position.y = base_hip_y + 1.02 + sin(_time * 6.0) * 0.06

	# Jetpack dual flame flicker!
	if _jetpack_root != null and _jetpack_root.visible:
		var f_len := 0.85 + absf(sin(_time * 34.0)) * 0.45
		_jet_flame_l.scale = Vector3(1.0, f_len, 1.0)
		_jet_flame_r.scale = Vector3(1.0, 0.9 + absf(cos(_time * 31.0)) * 0.42, 1.0)

	# Apply expressive squash & stretch to body root!
	var sq_y := clampf(1.0 - _squash_impulse * 0.22, 0.72, 1.24)
	var sq_xz := clampf(1.0 + _squash_impulse * 0.13, 0.86, 1.22)
	var body_scale := Vector3(sq_xz, sq_y, sq_xz)
	var body_y := base_hip_y
	var body_z_rot := _cur_bank * 0.85
	var torso_x := 0.0
	var torso_y := 0.0
	var head_x := 0.0
	var head_y := 0.0
	var leg_l_x := 0.0
	var leg_r_x := 0.0
	var knee_l_x := 0.0
	var knee_r_x := 0.0
	var foot_l_x := 0.0
	var foot_r_x := 0.0
	var arm_l_x := 0.0
	var arm_r_x := 0.0
	var arm_l_z := -18.0
	var arm_r_z := 18.0
	var fore_l_x := 68.0
	var fore_r_x := 68.0

	match _motion_state:
		"jetpack":
			body_y = base_hip_y + 0.12 + sin(_time * 6.5) * 0.05
			torso_x = -56.0
			head_x = 46.0
			leg_l_x = -38.0 + sin(_time * 8.0) * 6.0
			leg_r_x = -46.0 - sin(_time * 8.0) * 6.0
			knee_l_x = -24.0
			knee_r_x = -18.0
			foot_l_x = -25.0
			foot_r_x = -25.0
			arm_l_x = 58.0
			arm_r_x = 58.0
			arm_l_z = -38.0
			arm_r_z = 38.0
			fore_l_x = 24.0
			fore_r_x = 24.0
		"roll":
			# Low athletic slide/tuck well under 1.18 m overhead barriers!
			body_scale = Vector3(1.06, 0.56, 1.14)
			body_y = base_hip_y * 0.45 - 0.04
			torso_x = -42.0
			head_x = 26.0
			leg_l_x = 68.0
			leg_r_x = 54.0
			knee_l_x = -96.0
			knee_r_x = -82.0
			foot_l_x = 20.0
			foot_r_x = 20.0
			arm_l_x = 45.0
			arm_r_x = -20.0
			arm_l_z = -30.0
			arm_r_z = 30.0
			fore_l_x = 95.0
			fore_r_x = 85.0
		"jump":
			body_scale = Vector3(0.92, 1.12, 0.92)
			torso_x = -22.0
			head_x = 14.0
			leg_l_x = 54.0
			leg_r_x = -26.0
			knee_l_x = -76.0
			knee_r_x = -46.0
			foot_l_x = -14.0
			foot_r_x = -20.0
			arm_l_x = -46.0
			arm_r_x = 64.0
			arm_l_z = -28.0
			arm_r_z = 28.0
			fore_l_x = 52.0
			fore_r_x = 66.0
		"fall":
			body_scale = Vector3(0.96, 1.04, 0.96)
			torso_x = -14.0
			head_x = 8.0
			leg_l_x = 22.0
			leg_r_x = -8.0
			knee_l_x = -34.0
			knee_r_x = -22.0
			arm_l_x = -24.0
			arm_r_x = 34.0
			arm_l_z = -46.0
			arm_r_z = 46.0
			fore_l_x = 36.0
			fore_r_x = 36.0
		"caught":
			body_y = base_hip_y + 0.02
			torso_x = 22.0
			head_x = -16.0
			head_y = sin(_time * 18.0) * 14.0
			leg_l_x = 18.0
			leg_r_x = -18.0
			knee_l_x = -30.0
			knee_r_x = -14.0
			arm_l_x = 115.0
			arm_r_x = 115.0
			arm_l_z = -36.0
			arm_r_z = 36.0
			fore_l_x = 22.0
			fore_r_x = 22.0
		_:
			if _hoverboard_active:
				# Surfing carve stance on hoverboard!
				body_y = base_hip_y - 0.06
				torso_x = -18.0
				torso_y = _cur_bank * -42.0
				head_x = 12.0
				leg_l_x = 34.0
				leg_r_x = -6.0
				knee_l_x = -32.0
				knee_r_x = -30.0
				foot_l_x = -2.0
				foot_r_x = 36.0
				arm_l_x = 32.0
				arm_r_x = 18.0
				arm_l_z = -38.0
				arm_r_z = 38.0
				fore_l_x = 46.0
				fore_r_x = 52.0
			else:
				# Snappy dynamic sprint stride cycle!
				var s := sin(_run_phase)
				var c := cos(_run_phase)
				var stride_bob := absf(c) * 0.115
				body_y = base_hip_y + stride_bob
				torso_x = -18.0 - absf(s) * 4.0
				torso_y = -s * 11.0 + _cur_bank * -34.0
				head_x = 12.0 - stride_bob * 24.0
				head_y = s * 5.0
				leg_l_x = s * 52.0
				leg_r_x = -s * 52.0
				knee_l_x = -maxf(0.0, -c) * 68.0 - 16.0
				knee_r_x = -maxf(0.0, c) * 68.0 - 16.0
				foot_l_x = -leg_l_x * 0.35 - knee_l_x * 0.4
				foot_r_x = -leg_r_x * 0.35 - knee_r_x * 0.4
				arm_l_x = -s * 58.0
				arm_r_x = s * 58.0
				arm_l_z = -16.0
				arm_r_z = 16.0
				fore_l_x = 76.0 + maxf(0.0, -s) * 20.0
				fore_r_x = 76.0 + maxf(0.0, s) * 20.0

	if _stumble_timer > 0.0:
		var st_w := _stumble_timer / 0.55
		torso_x += 26.0 * sin(st_w * PI)
		body_z_rot += sin(_time * 42.0) * 0.18 * st_w

	var blend := 1.0 - exp(-22.0 * dt)
	_body_root.position.y = lerpf(_body_root.position.y, body_y, blend)
	_body_root.rotation.z = body_z_rot
	_body_root.scale = _body_root.scale.lerp(body_scale, blend)

	_torso_pivot.rotation.x = lerp_angle(_torso_pivot.rotation.x, deg_to_rad(torso_x), blend)
	_torso_pivot.rotation.y = lerp_angle(_torso_pivot.rotation.y, deg_to_rad(torso_y), blend)
	_head_pivot.rotation.x = lerp_angle(_head_pivot.rotation.x, deg_to_rad(head_x), blend)
	_head_pivot.rotation.y = lerp_angle(_head_pivot.rotation.y, deg_to_rad(head_y), blend)

	_leg_l_pivot.rotation = Vector3(deg_to_rad(leg_l_x), deg_to_rad(-6.0 if not _hoverboard_active else -16.0), deg_to_rad(2.0))
	_knee_l_pivot.rotation = Vector3(deg_to_rad(knee_l_x), 0.0, 0.0)
	_foot_l_pivot.rotation = Vector3(deg_to_rad(foot_l_x), 0.0, 0.0)

	_leg_r_pivot.rotation = Vector3(deg_to_rad(leg_r_x), deg_to_rad(6.0 if not _hoverboard_active else 22.0), deg_to_rad(-2.0))
	_knee_r_pivot.rotation = Vector3(deg_to_rad(knee_r_x), 0.0, 0.0)
	_foot_r_pivot.rotation = Vector3(deg_to_rad(foot_r_x), 0.0, 0.0)

	_arm_l_pivot.rotation = Vector3(deg_to_rad(arm_l_x), 0.0, deg_to_rad(arm_l_z))
	_arm_r_pivot.rotation = Vector3(deg_to_rad(arm_r_x), 0.0, deg_to_rad(arm_r_z))
	_forearm_l_pivot.rotation = Vector3(deg_to_rad(fore_l_x), 0.0, 0.0)
	_forearm_r_pivot.rotation = Vector3(deg_to_rad(fore_r_x), 0.0, 0.0)


func update_anim(delta: float, is_preview: bool) -> void:
	var dt := minf(delta, 0.05)
	_time += dt

	# Smooth blend into Track Preview surfer crouch!
	_preview_blend = lerpf(_preview_blend, 1.0 if is_preview else 0.0, 1.0 - exp(-8.0 * dt))

	# Smooth lane-swap glide + lateral banking tilt!
	var prev_x := position.x
	var move_weight := 1.0 - exp(-9.5 * dt)
	position.x = lerpf(position.x, _target_x if is_preview else 0.0, move_weight)
	var vx := (position.x - prev_x) / maxf(dt, 0.001)
	var target_bank := clampf(-vx * 0.042, -0.34, 0.34)
	_cur_bank = lerpf(_cur_bank, target_bank, 1.0 - exp(-10.0 * dt))

	# Smooth turntable yaw rotation.
	if _facing_camera and _manual_yaw_mode:
		_target_yaw = _turntable_yaw
	var yaw_weight := 1.0 - exp(-8.5 * dt)
	rotation.y = lerp_angle(rotation.y, _target_yaw, yaw_weight)

	# Lively unmistakable hoverboard bob (±0.068 m!) + pitch/roll sway + cushion pulse.
	var bob_speed := 3.1 if is_preview else 2.55
	var bob := sin(_time * bob_speed) * 0.068
	var board_roll := sin(_time * 1.65) * 0.072 + _cur_bank
	var board_pitch := sin(_time * 1.35 + 0.7) * 0.048 + (-0.065 * _preview_blend)
	_board_root.position.y = BOARD_BASE_Y + bob
	_board_root.rotation.z = board_roll
	_board_root.rotation.x = board_pitch

	var ring_pulse := 0.94 + sin(_time * 4.8) * 0.09
	_hover_ring.scale = Vector3(ring_pulse, ring_pulse, 1.0)

	var shadow_scale := 1.0 + (bob + 0.068) * 1.50
	_contact_shadow.scale = Vector3(shadow_scale, shadow_scale, 1.0)
	_mat_shadow.albedo_color = Color(1.0, 1.0, 1.0, clampf(0.95 - bob * 3.0, 0.48, 1.0))

	# Energetic breathing, head glance, arm sway & knee-bent Track Preview surfer crouch!
	var breath := sin(_time * 2.55)
	var sway := sin(_time * 1.75)
	var crouch_hip_drop := _preview_blend * 0.068
	_body_root.position.y = BOARD_BASE_Y + DECK_SURFACE_OFFSET + bob - crouch_hip_drop
	_body_root.rotation.z = board_roll * 0.65
	_body_root.scale = Vector3.ONE

	# Staggered athletic surf stance with gentle knee bend in idle -> deeper surfer crouch in preview!
	var knee_bend := lerpf(10.0, 32.0, _preview_blend) + breath * 2.0
	var leg_l_pitch := lerpf(18.0, 34.0, _preview_blend) + sway * 1.8
	var leg_r_pitch := lerpf(-16.0, -2.0, _preview_blend) - sway * 1.8
	_leg_l_pivot.rotation = Vector3(deg_to_rad(leg_l_pitch), deg_to_rad(-16.0), deg_to_rad(4.0))
	_knee_l_pivot.rotation = Vector3(deg_to_rad(-knee_bend), 0.0, 0.0)
	_foot_l_pivot.rotation = Vector3(deg_to_rad(knee_bend - leg_l_pitch), deg_to_rad(-6.0), deg_to_rad(-4.0))

	_leg_r_pivot.rotation = Vector3(deg_to_rad(leg_r_pitch), deg_to_rad(22.0), deg_to_rad(-4.0))
	_knee_r_pivot.rotation = Vector3(deg_to_rad(-knee_bend), 0.0, 0.0)
	_foot_r_pivot.rotation = Vector3(deg_to_rad(knee_bend - leg_r_pitch), deg_to_rad(6.0), deg_to_rad(4.0))

	# Torso forward lean: athletic poise in idle (-4.5°), energetic surfer forward crouch (-17°) in Track Preview!
	var torso_lean := lerpf(-4.5, -17.0, _preview_blend) + breath * 3.0
	_torso_pivot.rotation.x = deg_to_rad(torso_lean)
	_torso_pivot.rotation.y = deg_to_rad(sway * 8.0 + _cur_bank * -32.0)

	_head_pivot.rotation.y = deg_to_rad(sin(_time * 1.25) * (17.0 if not is_preview else 8.0))
	_head_pivot.rotation.x = deg_to_rad(breath * 2.8 + lerpf(-2.0, 12.5, _preview_blend))

	# Relaxed athletic arm balance with bent elbows (dynamic counter-swinging!).
	var arm_l_x := lerpf(24.0, 38.0, _preview_blend) + sway * 16.0
	var arm_r_x := lerpf(-14.0, 26.0, _preview_blend) - sway * 16.0
	_arm_l_pivot.rotation.x = deg_to_rad(arm_l_x)
	_arm_r_pivot.rotation.x = deg_to_rad(arm_r_x)
	_arm_l_pivot.rotation.z = deg_to_rad(-24.0 - _preview_blend * 14.0 - breath * 4.0)
	_arm_r_pivot.rotation.z = deg_to_rad(26.0 + _preview_blend * 14.0 + breath * 4.0)
	_forearm_l_pivot.rotation.x = deg_to_rad(lerpf(52.0, 58.0, _preview_blend) + breath * 7.5)
	_forearm_r_pivot.rotation.x = deg_to_rad(lerpf(62.0, 62.0, _preview_blend) - breath * 7.5)
