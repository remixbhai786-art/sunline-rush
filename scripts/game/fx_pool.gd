class_name FxPool
extends Node3D
## Pooled VFX manager (gl_compatibility safe): coin sparkles, ballast dust, near-miss rings,
## power-up starbursts, shield shatter shards, jetpack exhaust, and peripheral speed-line streaks.

const COIN_BURST_POOL := 10
const DUST_BURST_POOL := 6
const POWER_BURST_POOL := 5
const RING_POOL := 6
const SPEED_LINE_COUNT := 26
const SHARD_COUNT := 14

var _coin_bursts: Array[CPUParticles3D] = []
var _coin_idx: int = 0
var _dust_bursts: Array[CPUParticles3D] = []
var _dust_idx: int = 0
var _power_bursts: Array[CPUParticles3D] = []
var _power_idx: int = 0
var _rings: Array[Dictionary] = []
var _ring_idx: int = 0
var _jet_trail: CPUParticles3D
var _speed_lines_root: Node3D
var _speed_lines: Array[Dictionary] = []
var _speed_mat: StandardMaterial3D
var _shards: Array[Dictionary] = []


func _init() -> void:
	name = "FxPool"
	_build_coin_bursts()
	_build_dust_bursts()
	_build_power_bursts()
	_build_shock_rings()
	_build_jet_trail()
	_build_speed_lines()
	_build_shield_shards()


func _unshaded_mat(col: Color, additive: bool = false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if additive:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return m


func _build_coin_bursts() -> void:
	var mat := _unshaded_mat(Color("#FFE26A"), true)
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.09, 0.09, 0.09)
	for i in COIN_BURST_POOL:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.92
		p.amount = 10
		p.lifetime = 0.42
		p.mesh = mesh
		p.material_override = mat
		p.direction = Vector3(0.0, 1.0, 0.0)
		p.spread = 180.0
		p.initial_velocity_min = 2.8
		p.initial_velocity_max = 6.2
		p.gravity = Vector3(0.0, -9.5, 0.0)
		p.scale_amount_min = 0.65
		p.scale_amount_max = 1.35
		add_child(p)
		_coin_bursts.append(p)


func _build_dust_bursts() -> void:
	var mat := _unshaded_mat(Color(0.86, 0.78, 0.66, 0.58), false)
	var mesh := SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.24
	mesh.radial_segments = 8
	mesh.rings = 5
	for i in DUST_BURST_POOL:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.85
		p.amount = 7
		p.lifetime = 0.36
		p.mesh = mesh
		p.material_override = mat
		p.direction = Vector3(0.0, 0.55, 0.85)
		p.spread = 70.0
		p.initial_velocity_min = 1.2
		p.initial_velocity_max = 3.2
		p.gravity = Vector3(0.0, -1.6, 0.0)
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.4
		add_child(p)
		_dust_bursts.append(p)


func _build_power_bursts() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.09
	mesh.height = 0.18
	mesh.radial_segments = 8
	mesh.rings = 4
	for i in POWER_BURST_POOL:
		var p := CPUParticles3D.new()
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 0.95
		p.amount = 18
		p.lifetime = 0.60
		p.mesh = mesh
		p.material_override = _unshaded_mat(Color("#5CEEFF"), true)
		p.direction = Vector3(0.0, 1.0, 0.0)
		p.spread = 180.0
		p.initial_velocity_min = 3.8
		p.initial_velocity_max = 8.4
		p.gravity = Vector3(0.0, -4.0, 0.0)
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.5
		add_child(p)
		_power_bursts.append(p)


func _build_shock_rings() -> void:
	var tm := TorusMesh.new()
	tm.inner_radius = 0.80
	tm.outer_radius = 0.855
	tm.rings = 28
	tm.ring_segments = 6
	for i in RING_POOL:
		var mat := _unshaded_mat(Color("#FFF0A6"), true)
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = mat
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_rings.append({"node": mi, "mat": mat, "age": 1.0, "dur": 0.34, "max_scale": 1.48, "base_col": Color("#FFF0A6")})


func _build_jet_trail() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.14
	mesh.height = 0.28
	mesh.radial_segments = 8
	mesh.rings = 5
	_jet_trail = CPUParticles3D.new()
	_jet_trail.emitting = false
	_jet_trail.amount = 28
	_jet_trail.lifetime = 0.45
	_jet_trail.mesh = mesh
	_jet_trail.material_override = _unshaded_mat(Color(1.0, 0.72, 0.25, 0.78), true)
	_jet_trail.direction = Vector3(0.0, -0.35, 1.0)
	_jet_trail.spread = 22.0
	_jet_trail.initial_velocity_min = 6.0
	_jet_trail.initial_velocity_max = 11.0
	_jet_trail.gravity = Vector3.ZERO
	_jet_trail.scale_amount_min = 0.6
	_jet_trail.scale_amount_max = 1.6
	add_child(_jet_trail)


func _build_speed_lines() -> void:
	_speed_lines_root = Node3D.new()
	_speed_lines_root.name = "SpeedLines"
	_speed_lines_root.visible = false
	add_child(_speed_lines_root)

	_speed_mat = _unshaded_mat(Color(1.0, 0.96, 0.85, 0.0), true)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.036, 0.036, 5.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 909
	for i in SPEED_LINE_COUNT:
		var ang := (float(i) / float(SPEED_LINE_COUNT)) * TAU + rng.randf_range(-0.18, 0.18)
		var rad := rng.randf_range(3.3, 5.4)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = _speed_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var base_x := cos(ang) * rad
		var base_y := 2.4 + sin(ang) * rad * 0.82
		var z := rng.randf_range(-42.0, 4.0)
		mi.position = Vector3(base_x, base_y, z)
		_speed_lines_root.add_child(mi)
		_speed_lines.append({
			"node": mi,
			"ox": base_x,
			"oy": base_y,
			"speed_mult": rng.randf_range(1.15, 1.90),
		})


func _build_shield_shards() -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3(0.24, 0.34, 0.06)
	var mat := _unshaded_mat(Color(0.32, 0.92, 1.0, 0.88), true)
	for i in SHARD_COUNT:
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = mat
		mi.visible = false
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_shards.append({
			"node": mi,
			"vel": Vector3.ZERO,
			"rot_vel": Vector3.ZERO,
			"age": 2.0,
		})


func spawn_coin_burst(pos: Vector3) -> void:
	var p := _coin_bursts[_coin_idx]
	_coin_idx = (_coin_idx + 1) % _coin_bursts.size()
	p.position = pos
	p.restart()
	p.emitting = true


func spawn_dust(pos: Vector3, scale_mult: float = 1.0) -> void:
	var p := _dust_bursts[_dust_idx]
	_dust_idx = (_dust_idx + 1) % _dust_bursts.size()
	p.position = pos
	p.scale = Vector3.ONE * scale_mult
	p.restart()
	p.emitting = true


func spawn_powerup_burst(pos: Vector3, col: Color) -> void:
	var p := _power_bursts[_power_idx]
	_power_idx = (_power_idx + 1) % _power_bursts.size()
	(p.material_override as StandardMaterial3D).albedo_color = col
	p.position = pos
	p.restart()
	p.emitting = true
	spawn_ring(pos, col, 2.8, 0.42, true)


func spawn_ring(pos: Vector3, col: Color, max_scale: float = 2.4, dur: float = 0.36, flat_vertical: bool = false) -> void:
	var r: Dictionary = _rings[_ring_idx]
	_ring_idx = (_ring_idx + 1) % _rings.size()
	var mi := r["node"] as MeshInstance3D
	var mat := r["mat"] as StandardMaterial3D
	mi.position = pos
	mi.rotation_degrees = Vector3(90.0, 0.0, 0.0) if flat_vertical else Vector3.ZERO
	mi.scale = Vector3.ONE * 0.35
	mi.visible = true
	mat.albedo_color = col
	r["age"] = 0.0
	r["dur"] = dur
	r["max_scale"] = max_scale
	r["base_col"] = col


func spawn_shield_shatter(pos: Vector3) -> void:
	spawn_ring(pos, Color("#5CEEFF"), 3.6, 0.48, true)
	spawn_powerup_burst(pos, Color("#5CEEFF"))
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for s: Dictionary in _shards:
		var mi := s["node"] as MeshInstance3D
		mi.position = pos + Vector3(rng.randf_range(-0.4, 0.4), rng.randf_range(-0.3, 0.8), rng.randf_range(-0.4, 0.4))
		mi.visible = true
		s["vel"] = Vector3(rng.randf_range(-7.5, 7.5), rng.randf_range(2.0, 8.5), rng.randf_range(-5.0, 6.0))
		s["rot_vel"] = Vector3(rng.randf_range(-12.0, 12.0), rng.randf_range(-12.0, 12.0), rng.randf_range(-12.0, 12.0))
		s["age"] = 0.0


func set_jetpack_trail(active: bool, pos: Vector3) -> void:
	_jet_trail.emitting = active
	_jet_trail.position = pos


func prewarm() -> void:
	# Warm particle shaders & mesh draw state off-screen before first swipe so cold input < 1ms!
	spawn_dust(Vector3(0.0, -60.0, 0.0), 0.1)
	spawn_coin_burst(Vector3(0.0, -60.0, 0.0))
	spawn_ring(Vector3(0.0, -60.0, 0.0), Color("#FFF0A6"), 1.0, 0.05, true)


func clear_all() -> void:
	_jet_trail.emitting = false
	_speed_lines_root.visible = false
	for r: Dictionary in _rings:
		(r["node"] as MeshInstance3D).visible = false
		r["age"] = 1.0
	for s: Dictionary in _shards:
		(s["node"] as MeshInstance3D).visible = false
		s["age"] = 2.0


func update_fx(delta: float, speed: float, center_pos: Vector3, boost_active: bool) -> void:
	var dt := minf(delta, 0.05)

	# Expanding shock rings.
	for r: Dictionary in _rings:
		var age := float(r["age"])
		var dur := float(r["dur"])
		if age >= dur:
			continue
		age += dt
		r["age"] = age
		var mi := r["node"] as MeshInstance3D
		if age >= dur:
			mi.visible = false
			continue
		var t := age / dur
		var ease_t := 1.0 - pow(1.0 - t, 3.0)
		var sc := lerpf(0.35, float(r["max_scale"]), ease_t)
		mi.scale = Vector3(sc, sc, sc)
		var base_col := r["base_col"] as Color
		(r["mat"] as StandardMaterial3D).albedo_color = Color(base_col.r, base_col.g, base_col.b, (1.0 - t) * 0.78)

	# Shield shatter crystal shards.
	for s: Dictionary in _shards:
		var age := float(s["age"])
		if age >= 0.72:
			continue
		age += dt
		s["age"] = age
		var mi := s["node"] as MeshInstance3D
		if age >= 0.72:
			mi.visible = false
			continue
		var vel := s["vel"] as Vector3
		vel.y -= 16.0 * dt
		s["vel"] = vel
		mi.position += vel * dt
		var rv := s["rot_vel"] as Vector3
		mi.rotation += rv * dt
		mi.scale = Vector3.ONE * clampf(1.0 - age / 0.72, 0.1, 1.0)

	# Peripheral velocity speed lines when running briskly (>17.5 m/s), jumping fast, or on Jetpack!
	var intensity := clampf((speed - 17.5) / 14.0, 0.0, 1.0)
	if boost_active:
		intensity = maxf(intensity, 0.88)
	_speed_lines_root.visible = intensity > 0.03
	if _speed_lines_root.visible:
		_speed_mat.albedo_color = Color(1.0, 0.96, 0.86, intensity * 0.48)
		_speed_lines_root.position = Vector3(center_pos.x * 0.45, center_pos.y * 0.65, 0.0)
		for l: Dictionary in _speed_lines:
			var mi := l["node"] as MeshInstance3D
			mi.position.z += speed * float(l["speed_mult"]) * 2.1 * dt
			if mi.position.z > 9.0:
				mi.position.z = -46.0
				mi.position.x = float(l["ox"])
				mi.position.y = float(l["oy"])
