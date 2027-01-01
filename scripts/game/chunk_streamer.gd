class_name ChunkStreamer
extends Node3D
## Endless pooled recycling rail corridor + fair obstacle/train/ramp/coin/power-up streamer.
## Reuses WorldBuilder PBR materials & high-craft R160 metro trains, gantries, billboards, trees, lamps, & towers!

const LANES: Array[float] = [-2.80, 0.0, 2.80]
const CHUNK_LEN := 36.0
const CHUNK_COUNT := 7
const GROUND_Y := WorldBuilder.SLEEPER_TOP_Y  # 0.095 m
const TRAIN_ROOF_Y := 3.23
const SKY_COIN_Y := 8.35
const RECYCLE_Z := 26.0
const SPAWN_HORIZON_Z := -168.0
const TRAIN_HALF_LEN := 7.15
const RAMP_HALF_LEN := 3.60

var _mats: Dictionary = {}
var _dummy_beacons: Array[MeshInstance3D] = []
var _chunks: Array[Node3D] = []
var _obstacles_root: Node3D
var _coins_root: Node3D
var _powerups_root: Node3D

var obstacles: Array[Dictionary] = []
var coins: Array[Dictionary] = []
var powerups: Array[Dictionary] = []

var _wave_z: float = -42.0
var _prev_safe_lane: int = 0
var _rng := RandomNumberGenerator.new()
var _sky_coin_mode_end_z: float = 0.0
var _waves_spawned: int = 0
var _fairness_violations: int = 0
var _lane_moving_busy_until: Array[float] = [-999.0, -999.0, -999.0]
var _last_run_speed: float = 16.0

# Pre-allocated object pools (zero mid-run R160 mesh rebuild spikes!).
var _train_pools: Dictionary = {"teal": [], "red": [], "cobalt": []}
var _barrier_low_pool: Array[Node3D] = []
var _barrier_high_pool: Array[Node3D] = []
var _ramp_pool: Array[Node3D] = []
var _coin_pool: Array[Node3D] = []
var _powerup_pools: Dictionary = {"magnet": [], "jetpack": [], "sneakers": [], "double_x": []}

# Shared reusable meshes & materials for pickups/ramps/high-barriers.
var _mat_ramp_deck: StandardMaterial3D
var _mat_ramp_glow: StandardMaterial3D
var _mat_mag_red: StandardMaterial3D
var _mat_mag_silver: StandardMaterial3D
var _mat_jet_orange: StandardMaterial3D
var _mat_snk_mint: StandardMaterial3D
var _mat_x2_blue: StandardMaterial3D
var _mat_gold_glow: StandardMaterial3D
var _ramp_mesh: ArrayMesh


func _init() -> void:
	name = "EndlessCorridor"
	_rng.seed = 20261231
	_mats = WorldBuilder._create_material_library()
	_init_shared_materials()
	_build_corridor_chunks()

	_obstacles_root = Node3D.new()
	_obstacles_root.name = "Obstacles"
	add_child(_obstacles_root)

	_coins_root = Node3D.new()
	_coins_root.name = "Coins"
	add_child(_coins_root)

	_powerups_root = Node3D.new()
	_powerups_root.name = "PowerUps"
	add_child(_powerups_root)

	_init_pools()


func _init_shared_materials() -> void:
	_mat_ramp_deck = StandardMaterial3D.new()
	_mat_ramp_deck.albedo_color = Color("#1F3352")
	_mat_ramp_deck.roughness = 0.52
	_mat_ramp_deck.metallic = 0.25
	_mat_ramp_deck.cull_mode = BaseMaterial3D.CULL_DISABLED

	_mat_ramp_glow = StandardMaterial3D.new()
	_mat_ramp_glow.albedo_color = Color("#00E5FF")
	_mat_ramp_glow.emission_enabled = true
	_mat_ramp_glow.emission = Color("#00E5FF")
	_mat_ramp_glow.emission_energy_multiplier = 1.9
	_mat_ramp_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_mat_mag_red = _glow_mat("#FF3B5C", 0.35, 0.2, 0.55)
	_mat_mag_silver = _glow_mat("#E2E8F0", 0.22, 0.85, 0.2)
	_mat_jet_orange = _glow_mat("#FF7A1A", 0.28, 0.35, 0.65)
	_mat_snk_mint = _glow_mat("#22C55E", 0.32, 0.12, 0.65)
	_mat_x2_blue = _glow_mat("#38BDF8", 0.24, 0.45, 0.85)
	_mat_gold_glow = _glow_mat("#FFD02E", 0.20, 0.85, 0.55)

	# Build sloped triangular wedge ramp with verified Godot CW outward winding!
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hw := 1.16
	var z_low := RAMP_HALF_LEN
	var z_high := -RAMP_HALF_LEN
	var y_low := GROUND_Y + 0.02
	var y_high := TRAIN_ROOF_Y - 0.02

	var l0 := Vector3(-hw, y_low, z_low)
	var r0 := Vector3(hw, y_low, z_low)
	var l1 := Vector3(-hw, y_high, z_high)
	var r1 := Vector3(hw, y_high, z_high)
	var lb := Vector3(-hw, y_low, z_high)
	var rb := Vector3(hw, y_low, z_high)

	var slope_n := Vector3(0.0, z_low - z_high, y_high - y_low).normalized()
	_tri_out(st, l0, r0, r1, slope_n)
	_tri_out(st, l0, r1, l1, slope_n)
	_tri_out(st, l0, l1, lb, Vector3.LEFT)
	_tri_out(st, r0, rb, r1, Vector3.RIGHT)
	_tri_out(st, lb, l1, r1, Vector3.FORWARD)
	_tri_out(st, lb, r1, rb, Vector3.FORWARD)
	_ramp_mesh = st.commit()


func _tri_out(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, outward_n: Vector3) -> void:
	# Godot front-face winding is CW: (b - a).cross(c - a) points inward for front faces.
	if (b - a).cross(c - a).dot(outward_n) > 0.0:
		st.set_normal(outward_n); st.set_uv(Vector2(a.x * 0.5 + 0.5, a.z * 0.25)); st.add_vertex(a)
		st.set_normal(outward_n); st.set_uv(Vector2(c.x * 0.5 + 0.5, c.z * 0.25)); st.add_vertex(c)
		st.set_normal(outward_n); st.set_uv(Vector2(b.x * 0.5 + 0.5, b.z * 0.25)); st.add_vertex(b)
	else:
		st.set_normal(outward_n); st.set_uv(Vector2(a.x * 0.5 + 0.5, a.z * 0.25)); st.add_vertex(a)
		st.set_normal(outward_n); st.set_uv(Vector2(b.x * 0.5 + 0.5, b.z * 0.25)); st.add_vertex(b)
		st.set_normal(outward_n); st.set_uv(Vector2(c.x * 0.5 + 0.5, c.z * 0.25)); st.add_vertex(c)


func _glow_mat(hex: String, rough: float, metal: float, emit_e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	m.emission_enabled = true
	m.emission = Color(hex)
	m.emission_energy_multiplier = emit_e
	m.rim_enabled = true
	m.rim = 0.45
	return m


func _build_corridor_chunks() -> void:
	var billboards_arr: Array = _mats["billboards"]
	for i in CHUNK_COUNT:
		var chunk := _make_single_chunk(i, billboards_arr)
		# Place chunk 0 spanning behind camera (+24..-12), chunk 1 (-12..-48), etc.
		chunk.position.z = 6.0 - float(i) * CHUNK_LEN
		add_child(chunk)
		_chunks.append(chunk)


func _make_single_chunk(idx: int, billboards_arr: Array) -> Node3D:
	var c := Node3D.new()
	c.name = "Chunk_%d" % idx

	# Earth sub-base to seal sky leaks under track.
	c.add_child(WorldBuilder._make_box_node(Vector3(240.0, 0.1, CHUNK_LEN + 0.2), Vector3(0.0, WorldBuilder.GROUND_SUB_Y - 0.05, 0.0), _mats["earth"], false))

	# Trapezoid gravel ballast bed + lane crowns.
	var profile: Array[Vector2] = [
		Vector2(-5.30, WorldBuilder.GROUND_SUB_Y),
		Vector2(-4.48, WorldBuilder.BALLAST_TOP_Y),
		Vector2(4.48, WorldBuilder.BALLAST_TOP_Y),
		Vector2(5.30, WorldBuilder.GROUND_SUB_Y),
	]
	var ballast := MeshInstance3D.new()
	ballast.mesh = WorldBuilder._build_extruded_profile(profile, CHUNK_LEN + 0.06, 0.34, 0.24)
	ballast.material_override = _mats["ballast"]
	ballast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(ballast)

	# MultiMesh sleepers across all 3 lanes!
	var tie_pitch := WorldBuilder.SLEEPER_PITCH
	var tie_count := int(floor(CHUNK_LEN / tie_pitch))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(2.26, 0.095, 0.24)
	mm.mesh = bm
	mm.instance_count = tie_count * 3
	var t_idx := 0
	for s in tie_count:
		var z := -CHUNK_LEN * 0.5 + (float(s) + 0.5) * tie_pitch
		for lx: float in LANES:
			mm.set_instance_transform(t_idx, Transform3D(Basis.IDENTITY, Vector3(lx, WorldBuilder.BALLAST_TOP_Y + 0.032, z)))
			t_idx += 1
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mats["sleeper"]
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.add_child(mmi)

	# Split steel railheads + oxidized rust rail webs for all 3 lanes.
	var half_g := WorldBuilder.HALF_GAUGE
	for lx: float in LANES:
		for side: float in [-1.0, 1.0]:
			var rx := lx + side * half_g
			c.add_child(WorldBuilder._make_box_node(Vector3(0.085, 0.068, CHUNK_LEN + 0.04), Vector3(rx, 0.145, 0.0), _mats["rail_rust"], false))
			c.add_child(WorldBuilder._make_box_node(Vector3(0.068, 0.044, CHUNK_LEN + 0.04), Vector3(rx, 0.196, 0.0), _mats["rail_head"], false))

	# Side platforms, coping, safety strips, retaining walls, pilasters, brick bays, conduits.
	var plat_y := WorldBuilder.PLATFORM_Y
	for side: float in [-1.0, 1.0]:
		c.add_child(WorldBuilder._make_box_node(Vector3(3.80, 1.37, CHUNK_LEN + 0.06), Vector3(side * 6.50, plat_y - 0.685, 0.0), _mats["platform"], true))
		c.add_child(WorldBuilder._make_box_node(Vector3(0.46, 0.13, CHUNK_LEN + 0.06), Vector3(side * 4.66, plat_y + 0.015, 0.0), _mats["coping"], false))
		c.add_child(WorldBuilder._make_box_node(Vector3(0.26, 0.025, CHUNK_LEN + 0.06), Vector3(side * 5.04, plat_y + 0.012, 0.0), _mats["amber_warn"], false))
		c.add_child(WorldBuilder._make_box_node(Vector3(0.90, 3.65, CHUNK_LEN + 0.06), Vector3(side * 8.65, plat_y + 1.825, 0.0), _mats["wall_conc"], false))
		c.add_child(WorldBuilder._make_box_node(Vector3(1.22, 0.28, CHUNK_LEN + 0.06), Vector3(side * 8.57, plat_y + 3.74, 0.0), _mats["coping"], false))
		c.add_child(WorldBuilder._make_box_node(Vector3(3.20, 0.40, CHUNK_LEN + 0.06), Vector3(side * 10.50, plat_y + 3.45, 0.0), _mats["wall_conc"], false))
		for pz: float in [-12.0, 0.0, 12.0]:
			c.add_child(WorldBuilder._make_box_node(Vector3(0.42, 3.48, 0.68), Vector3(side * 8.08, plat_y + 1.74, pz), _mats["wall_conc"], false))
			c.add_child(WorldBuilder._make_box_node(Vector3(0.56, 0.28, 0.84), Vector3(side * 8.08, plat_y + 0.14, pz), _mats["coping"], false))
		for bz: float in [-6.0, 6.0]:
			c.add_child(WorldBuilder._make_box_node(Vector3(0.14, 2.72, 6.20), Vector3(side * 8.16, plat_y + 1.52, bz), _mats["brick"], false))

	# 1 Catenary gantry arch per chunk!
	var gantry := WorldBuilder._build_single_gantry(_mats)
	gantry.position = Vector3(0.0, 0.0, -4.0)
	c.add_child(gantry)

	# Street lamps flanking both sides.
	for side: float in [-1.0, 1.0]:
		var lamp := WorldBuilder._build_single_lamp(_mats)
		lamp.position = Vector3(side * 5.85, plat_y, 8.0 if side < 0.0 else -8.0)
		lamp.rotation_degrees = Vector3(0.0, 0.0 if side < 0.0 else 180.0, 0.0)
		c.add_child(lamp)

	# Crisp framed billboard alternating sides.
	var bb_side := -1.0 if (idx % 2 == 0) else 1.0
	var bb := WorldBuilder._build_billboard(billboards_arr[idx % billboards_arr.size()] as Material, _mats)
	bb.position = Vector3(bb_side * 7.80, plat_y + 2.38, 0.0)
	bb.rotation_degrees = Vector3(0.0, 90.0 if bb_side < 0.0 else -90.0, 0.0)
	c.add_child(bb)

	# Urban trees & stepped skyline buildings behind retaining walls!
	var tree_rng := RandomNumberGenerator.new()
	tree_rng.seed = 300 + idx * 17
	for side: float in [-1.0, 1.0]:
		var tr := WorldBuilder._build_single_tree(_mats, tree_rng.randf_range(0.88, 1.24), tree_rng)
		tr.position = Vector3(side * 10.6, plat_y + 3.55, tree_rng.randf_range(-10.0, 10.0))
		c.add_child(tr)

	var fg_mats: Array = _mats["bldg_fg"]
	var mid_mats: Array = _mats["bldg_mid"]
	for side: float in [-1.0, 1.0]:
		var b_w := tree_rng.randf_range(10.0, 15.0)
		var b_d := tree_rng.randf_range(12.0, 16.0)
		var b_h := tree_rng.randf_range(18.0, 36.0)
		var f_mat := fg_mats[(idx + (1 if side > 0.0 else 0)) % fg_mats.size()] as Material
		var bldg := WorldBuilder._build_stylized_building(
			b_w, b_h, b_d, f_mat, _mats["bldg_cornice_fg"] as Material, _mats,
			(idx + (0 if side < 0.0 else 1)) % 3, _dummy_beacons, false
		)
		bldg.position = Vector3(side * (18.5 + b_w * 0.5), 0.0, tree_rng.randf_range(-6.0, 6.0))
		c.add_child(bldg)

		# Midground atmospheric tower slice.
		var mh := tree_rng.randf_range(26.0, 48.0)
		var m_mat := mid_mats[(idx + (1 if side > 0.0 else 0)) % mid_mats.size()] as Material
		var mb := WorldBuilder._build_stylized_building(
			16.0, mh, 16.0, m_mat, _mats["bldg_cornice_mid"] as Material, _mats,
			0, _dummy_beacons, false
		)
		mb.position = Vector3(side * 44.0, 0.0, tree_rng.randf_range(-8.0, 8.0))
		c.add_child(mb)

	return c


func _init_pools() -> void:
	for liv: String in ["teal", "red", "cobalt"]:
		var arr: Array = _train_pools[liv]
		for i in 5:
			var tr := WorldBuilder._build_metro_train(liv, _mats)
			tr.visible = false
			_obstacles_root.add_child(tr)
			arr.append(tr)
	for i in 18:
		var bl := WorldBuilder._build_single_barrier(_mats, _dummy_beacons)
		bl.visible = false
		_obstacles_root.add_child(bl)
		_barrier_low_pool.append(bl)
		var bh := _build_high_roll_barrier()
		bh.visible = false
		_obstacles_root.add_child(bh)
		_barrier_high_pool.append(bh)
	for i in 8:
		var rp := _build_ramp_node()
		rp.visible = false
		_obstacles_root.add_child(rp)
		_ramp_pool.append(rp)
	var coin_mat := _mats["coin"] as Material
	for i in 140:
		var coin := WorldBuilder._build_embossed_coin(coin_mat)
		coin.visible = false
		_coins_root.add_child(coin)
		_coin_pool.append(coin)
	for p_type: String in ["magnet", "jetpack", "sneakers", "double_x"]:
		var parr: Array = _powerup_pools[p_type]
		for i in 4:
			var pn := _build_powerup_mesh(p_type)
			pn.visible = false
			_powerups_root.add_child(pn)
			parr.append(pn)


func _release_obstacle(o: Dictionary) -> void:
	var n := o["node"] as Node3D
	if not is_instance_valid(n):
		return
	n.visible = false
	var t := str(o["type"])
	if t == "train_static" or t == "train_moving":
		var liv := str(o.get("livery", "teal"))
		var arr: Array = _train_pools.get(liv, _train_pools["teal"])
		arr.append(n)
	elif t == "ramp":
		_ramp_pool.append(n)
	elif t == "barrier_high":
		_barrier_high_pool.append(n)
	else:
		_barrier_low_pool.append(n)


func _release_coin(c: Dictionary) -> void:
	var n := c["node"] as Node3D
	if is_instance_valid(n):
		n.visible = false
		_coin_pool.append(n)


func _release_powerup(p: Dictionary) -> void:
	var n := p["node"] as Node3D
	if is_instance_valid(n):
		n.visible = false
		var pt := str(p.get("type", "magnet"))
		if _powerup_pools.has(pt):
			(_powerup_pools[pt] as Array).append(n)


func _acquire_train(liv: String) -> Node3D:
	var arr: Array = _train_pools[liv]
	if arr.size() > 0:
		var n := arr.pop_back() as Node3D
		n.visible = true
		return n
	var built := WorldBuilder._build_metro_train(liv, _mats)
	_obstacles_root.add_child(built)
	return built


func _acquire_ramp() -> Node3D:
	if _ramp_pool.size() > 0:
		var n := _ramp_pool.pop_back() as Node3D
		n.visible = true
		return n
	var built := _build_ramp_node()
	_obstacles_root.add_child(built)
	return built


func _acquire_barrier(is_high_roll: bool) -> Node3D:
	var pool := _barrier_high_pool if is_high_roll else _barrier_low_pool
	if pool.size() > 0:
		var n := pool.pop_back() as Node3D
		n.visible = true
		return n
	var built := _build_high_roll_barrier() if is_high_roll else WorldBuilder._build_single_barrier(_mats, _dummy_beacons)
	_obstacles_root.add_child(built)
	return built


func _acquire_coin() -> Node3D:
	if _coin_pool.size() > 0:
		var n := _coin_pool.pop_back() as Node3D
		n.visible = true
		return n
	var built := WorldBuilder._build_embossed_coin(_mats["coin"] as Material)
	_coins_root.add_child(built)
	return built


func _acquire_powerup(p_type: String) -> Node3D:
	var arr: Array = _powerup_pools[p_type]
	if arr.size() > 0:
		var n := arr.pop_back() as Node3D
		n.visible = true
		return n
	var built := _build_powerup_mesh(p_type)
	_powerups_root.add_child(built)
	return built


func reset_run() -> void:
	clear_dynamic()
	for i in _chunks.size():
		_chunks[i].position.z = 6.0 - float(i) * CHUNK_LEN
	_prev_safe_lane = 0
	_wave_z = -34.0
	_waves_spawned = 0
	_fairness_violations = 0
	_sky_coin_mode_end_z = 0.0
	_lane_moving_busy_until = [-999.0, -999.0, -999.0]
	_last_run_speed = 16.0

	# Friendly welcoming starter coin line down center lane right ahead of hero!
	_spawn_coin_line(0, -10.0, -28.0, 6, GROUND_Y + 0.92, false)
	while _wave_z > SPAWN_HORIZON_Z:
		_spawn_next_wave(0.0)


func clear_dynamic() -> void:
	for o: Dictionary in obstacles:
		_release_obstacle(o)
	obstacles.clear()
	for c: Dictionary in coins:
		_release_coin(c)
	coins.clear()
	for p: Dictionary in powerups:
		_release_powerup(p)
	powerups.clear()


func clear_obstacles_near_player(z_front: float = -24.0, z_back: float = 6.0) -> void:
	for o: Dictionary in obstacles:
		var oz := float(o["z"])
		var hlen := float(o["half_len"])
		if oz - hlen < z_back and oz + hlen > z_front:
			o["hit_consumed"] = true
			o["near_miss_awarded"] = true
			var n := o["node"] as Node3D
			if is_instance_valid(n):
				n.visible = false


func activate_jetpack_sky_coins(duration_s: float, speed: float) -> void:
	var dist := clampf(duration_s * speed, 90.0, 260.0)
	var start_z := -14.0
	var end_z := -dist
	_sky_coin_mode_end_z = end_z
	var seg_z := start_z
	var active_lane := _rng.randi_range(-1, 1)
	while seg_z > end_z:
		var next_z := maxf(end_z, seg_z - 16.0)
		var count := maxi(4, int(absf(seg_z - next_z) / 3.0))
		_spawn_coin_line(active_lane, seg_z, next_z, count, SKY_COIN_Y + 0.65, true)
		seg_z = next_z - 4.0
		var shift := _rng.randi_range(-1, 1)
		active_lane = clampi(active_lane + shift, -1, 1)


func update_stream(delta: float, run_speed: float, anim_time: float, difficulty_01: float) -> void:
	_last_run_speed = maxf(run_speed, 16.0)
	var dz := run_speed * delta

	# Recycle endless rail corridor chunks seamlessly!
	var min_z := 9999.0
	for ch: Node3D in _chunks:
		ch.position.z += dz
		if ch.position.z < min_z:
			min_z = ch.position.z
	for ch: Node3D in _chunks:
		if ch.position.z > RECYCLE_Z + CHUNK_LEN * 0.5:
			ch.position.z = min_z - CHUNK_LEN
			min_z = ch.position.z

	# Advance & recycle obstacles into pool (moving trains rush oncoming!).
	var keep_obs: Array[Dictionary] = []
	for o: Dictionary in obstacles:
		var extra := float(o["extra_speed"])
		o["z"] = float(o["z"]) + (run_speed + extra) * delta
		var n := o["node"] as Node3D
		if is_instance_valid(n):
			n.position.z = float(o["z"])
		if float(o["z"]) - float(o["half_len"]) > RECYCLE_Z:
			_release_obstacle(o)
		else:
			keep_obs.append(o)
	obstacles = keep_obs

	# Advance, spin & recycle coins.
	var keep_coins: Array[Dictionary] = []
	for c: Dictionary in coins:
		if bool(c["collected"]):
			_release_coin(c)
			continue
		c["z"] = float(c["z"]) + dz
		var n := c["node"] as Node3D
		if is_instance_valid(n):
			var phase := float(c["phase"])
			n.position.x = float(c["x"])
			n.position.y = float(c["y"]) + sin(anim_time * 3.8 + phase) * 0.085
			n.position.z = float(c["z"])
			n.rotation.y = anim_time * 3.8 + phase
		if float(c["z"]) > RECYCLE_Z - 4.0:
			_release_coin(c)
		else:
			keep_coins.append(c)
	coins = keep_coins

	# Advance, bob & recycle power-ups.
	var keep_pw: Array[Dictionary] = []
	for p: Dictionary in powerups:
		if bool(p["collected"]):
			_release_powerup(p)
			continue
		p["z"] = float(p["z"]) + dz
		var n := p["node"] as Node3D
		if is_instance_valid(n):
			var phase := float(p["phase"])
			n.position.y = float(p["base_y"]) + sin(anim_time * 3.6 + phase) * 0.14
			n.position.z = float(p["z"])
			n.rotation.y = anim_time * 2.4 + phase
		if float(p["z"]) > RECYCLE_Z - 4.0:
			_release_powerup(p)
		else:
			keep_pw.append(p)
	powerups = keep_pw

	# Stream new waves ahead of spawn horizon!
	_wave_z += dz
	for li in 3:
		_lane_moving_busy_until[li] = float(_lane_moving_busy_until[li]) + dz
	while _wave_z > SPAWN_HORIZON_Z:
		_spawn_next_wave(difficulty_01)


func get_fairness_violations() -> int:
	return _fairness_violations


func get_waves_spawned() -> int:
	return _waves_spawned


func _is_lane_clear_for_static(lane: int, z_front: float, z_back: float) -> bool:
	for o: Dictionary in obstacles:
		if bool(o["hit_consumed"]) or int(o["lane"]) != lane:
			continue
		var oz := float(o["z"])
		var oh := float(o["half_len"])
		var o_front := oz + oh
		var o_back := oz - oh
		# Immediate spatial overlap check.
		if z_front > o_back - 1.5 and z_back < o_front + 1.5:
			return false
		# Closing projection if existing obstacle is a moving train behind this static slot!
		var extra := float(o["extra_speed"])
		if extra > 0.1 and o_front <= z_back + 1.0:
			var t_catch := (z_back - o_front) / extra
			var t_clear := maxf(0.0, (RECYCLE_Z - z_back) / _last_run_speed)
			if t_catch <= t_clear + 0.65:
				return false
	return true


func _is_lane_clear_for_moving(lane: int, z_center: float, extra_speed: float) -> bool:
	var m_front := z_center + TRAIN_HALF_LEN
	var m_back := z_center - TRAIN_HALF_LEN
	if m_front > float(_lane_moving_busy_until[lane + 1]) and m_back < float(_lane_moving_busy_until[lane + 1]) + 22.0:
		return false
	for o: Dictionary in obstacles:
		if bool(o["hit_consumed"]) or int(o["lane"]) != lane:
			continue
		var oz := float(o["z"])
		var oh := float(o["half_len"])
		var o_front := oz + oh
		var o_back := oz - oh
		if m_front > o_back - 3.0 and m_back < o_front + 3.0:
			return false
		# Check closing time against ANY obstacle ahead of this moving train!
		var rel_speed := extra_speed - float(o["extra_speed"])
		if rel_speed > 0.1 and o_back >= m_front - 1.0:
			var t_catch := (o_back - m_front) / rel_speed
			var t_clear := maxf(0.0, (RECYCLE_Z - o_back) / maxf(_last_run_speed + float(o["extra_speed"]), 16.0))
			if t_catch <= t_clear + 0.75:
				return false
	return true


func _pick_distinct_livery(used: Array[String]) -> String:
	var all_liv := ["teal", "red", "cobalt"]
	var candidates: Array[String] = []
	for l: String in all_liv:
		if not used.has(l):
			candidates.append(l)
	if candidates.is_empty():
		return all_liv[_rng.randi() % all_liv.size()]
	var chosen := candidates[_rng.randi() % candidates.size()]
	used.append(chosen)
	return chosen


func _spawn_next_wave(difficulty_01: float) -> void:
	_waves_spawned += 1
	var z := _wave_z
	var safe_shift := _rng.randi_range(-1, 1)
	var safe_lane := clampi(_prev_safe_lane + safe_shift, -1, 1)
	var pattern := _rng.randi_range(0, 6)

	var wave_len := 24.0
	var solid_blocked := [false, false, false]
	var used_liveries: Array[String] = []

	match pattern:
		0:
			var placed := 0
			for lane in [-1, 0, 1]:
				if lane == safe_lane:
					_spawn_coin_line(lane, z + 5.0, z - 7.0, 5, GROUND_Y + 0.92, false)
					continue
				if (placed == 0 or _rng.randf() < (0.42 + difficulty_01 * 0.35)) and _is_lane_clear_for_static(lane, z + 0.4, z - 0.4):
					var is_high := _rng.randf() < 0.45
					_spawn_barrier(lane, z, is_high)
					if not is_high:
						_spawn_coin_arc(lane, z + 4.8, z - 4.8, 5, GROUND_Y + 0.92, GROUND_Y + 2.45)
					placed += 1
			wave_len = 22.0
		1:
			# Ramp + elevated Metro Train rooftop run; guarantee at least 1 non-train lane!
			var ramp_lane := safe_lane
			var train_z := z - TRAIN_HALF_LEN
			if _is_lane_clear_for_static(ramp_lane, z + 7.2, train_z - TRAIN_HALF_LEN):
				_spawn_ramp(ramp_lane, z + 3.6)
				_spawn_train(ramp_lane, train_z, false, 0.0, _pick_distinct_livery(used_liveries))
				_spawn_coin_line(ramp_lane, z - 1.5, z - 13.0, 5, TRAIN_ROOF_Y + 0.92, false)
			var side_trains := 0
			for lane in [-1, 0, 1]:
				if lane == ramp_lane:
					continue
				if side_trains == 0 and _rng.randf() < 0.62 and _is_lane_clear_for_static(lane, train_z + TRAIN_HALF_LEN, train_z - TRAIN_HALF_LEN):
					_spawn_train(lane, train_z, false, 0.0, _pick_distinct_livery(used_liveries))
					solid_blocked[lane + 1] = true
					side_trains += 1
				elif _rng.randf() < 0.65 and _is_lane_clear_for_static(lane, z + 0.4, z - 0.4):
					_spawn_barrier(lane, z, _rng.randf() < 0.5)
			wave_len = 29.0
		2:
			var train_z := z - TRAIN_HALF_LEN
			for lane in [-1, 0, 1]:
				if lane == safe_lane:
					_spawn_coin_line(lane, z + 4.0, z - 12.0, 6, GROUND_Y + 0.92, false)
				elif _is_lane_clear_for_static(lane, train_z + TRAIN_HALF_LEN, train_z - TRAIN_HALF_LEN):
					_spawn_train(lane, train_z, false, 0.0, _pick_distinct_livery(used_liveries))
					solid_blocked[lane + 1] = true
			wave_len = 28.0
		3:
			# Oncoming moving metro train express (verified zero catch-up overlap!).
			var move_lane := ((safe_lane + 1) % 3) - 1
			if move_lane == safe_lane:
				move_lane = 1 if safe_lane != 1 else -1
			var extra_spd := 12.0 + difficulty_01 * 5.0
			var move_z := z - 24.0
			if _is_lane_clear_for_moving(move_lane, move_z, extra_spd):
				_spawn_train(move_lane, move_z, true, extra_spd, _pick_distinct_livery(used_liveries))
				_lane_moving_busy_until[move_lane + 1] = move_z - TRAIN_HALF_LEN - 18.0
				solid_blocked[move_lane + 1] = true
			elif _is_lane_clear_for_static(move_lane, z, z - TRAIN_HALF_LEN * 2.0):
				_spawn_train(move_lane, z - TRAIN_HALF_LEN, false, 0.0, _pick_distinct_livery(used_liveries))
				solid_blocked[move_lane + 1] = true
			_spawn_coin_line(safe_lane, z + 5.0, z - 9.0, 6, GROUND_Y + 0.92, false)
			var third := 0
			for lane in [-1, 0, 1]:
				if lane != safe_lane and lane != move_lane:
					third = lane
			if _rng.randf() < 0.62 and _is_lane_clear_for_static(third, z + 0.4, z - 0.4):
				_spawn_barrier(third, z, _rng.randf() < 0.45)
			wave_len = 27.0
		4:
			if _is_lane_clear_for_static(safe_lane, z + 0.4, z - 0.4):
				_spawn_barrier(safe_lane, z, false)
			_spawn_coin_arc(safe_lane, z + 4.5, z - 4.5, 5, GROUND_Y + 0.92, GROUND_Y + 2.5)
			for lane in [-1, 0, 1]:
				if lane != safe_lane and _rng.randf() < 0.65 and _is_lane_clear_for_static(lane, z - 5.6, z - 6.4):
					_spawn_barrier(lane, z - 6.0, true)
			wave_len = 23.0
		5:
			var t1_z := z - TRAIN_HALF_LEN
			var t2_z := z - TRAIN_HALF_LEN * 3.0 - 2.0
			if _is_lane_clear_for_static(safe_lane, z + 7.2, t2_z - TRAIN_HALF_LEN):
				_spawn_ramp(safe_lane, z + 3.6)
				_spawn_train(safe_lane, t1_z, false, 0.0, _pick_distinct_livery(used_liveries))
				_spawn_train(safe_lane, t2_z, false, 0.0, _pick_distinct_livery(used_liveries))
				_spawn_coin_line(safe_lane, z - 1.5, z - 26.0, 9, TRAIN_ROOF_Y + 0.92, false)
			var side_b := 1 if safe_lane <= 0 else -1
			if _is_lane_clear_for_static(side_b, t1_z + TRAIN_HALF_LEN, t1_z - TRAIN_HALF_LEN):
				_spawn_train(side_b, t1_z, false, 0.0, _pick_distinct_livery(used_liveries))
				solid_blocked[side_b + 1] = true
			wave_len = 41.0
		_:
			_spawn_coin_line(safe_lane, z + 4.0, z - 8.0, 5, GROUND_Y + 0.92, false)
			for lane in [-1, 0, 1]:
				if lane != safe_lane and _rng.randf() < 0.55 and _is_lane_clear_for_static(lane, z - 1.6, z - 2.4):
					_spawn_barrier(lane, z - 2.0, _rng.randf() < 0.5)
			wave_len = 23.0

	if solid_blocked[0] and solid_blocked[1] and solid_blocked[2]:
		_fairness_violations += 1

	if _waves_spawned >= 2 and (_waves_spawned % 3 == 0 or _rng.randf() < 0.24):
		var p_types := ["magnet", "jetpack", "sneakers", "double_x"]
		var p_type := str(p_types[_rng.randi() % p_types.size()])
		var py := (TRAIN_ROOF_Y + 1.05) if (pattern == 1 or pattern == 5) else (GROUND_Y + 1.15)
		var pz := (z - 6.0) if (pattern == 1 or pattern == 5) else (z - 1.0)
		_spawn_powerup(p_type, safe_lane, py, pz)

	_prev_safe_lane = safe_lane
	_wave_z = z - wave_len


func _spawn_train(lane: int, z_center: float, is_moving: bool, extra_speed: float = 12.0, forced_livery: String = "") -> void:
	var liveries := ["teal", "red", "cobalt"]
	var livery := forced_livery if forced_livery != "" else str(liveries[_rng.randi() % liveries.size()])
	var node := _acquire_train(livery)
	node.position = Vector3(LANES[lane + 1], 0.0, z_center)
	obstacles.append({
		"type": "train_moving" if is_moving else "train_static",
		"livery": livery,
		"lane": lane,
		"x": LANES[lane + 1],
		"z": z_center,
		"half_len": TRAIN_HALF_LEN,
		"half_w": 1.18,
		"base_y": GROUND_Y,
		"top_y": TRAIN_ROOF_Y,
		"under_y": 0.0,
		"extra_speed": extra_speed if is_moving else 0.0,
		"near_miss_awarded": false,
		"hit_consumed": false,
		"node": node,
	})


func _build_ramp_node() -> Node3D:
	var root := Node3D.new()
	var body := MeshInstance3D.new()
	body.mesh = _ramp_mesh
	body.material_override = _mat_ramp_deck
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(body)

	var slope_len := sqrt(pow(RAMP_HALF_LEN * 2.0, 2.0) + pow(TRAIN_ROOF_Y - GROUND_Y, 2.0))
	var slope_pitch := atan2(TRAIN_ROOF_Y - GROUND_Y, RAMP_HALF_LEN * 2.0)
	var mid_y := (GROUND_Y + TRAIN_ROOF_Y) * 0.5 + 0.05
	for sx: float in [-1.06, 1.06]:
		var rail := WorldBuilder._make_box_node(Vector3(0.09, 0.08, slope_len), Vector3(sx, mid_y, 0.0), _mat_ramp_glow, false)
		rail.rotation.x = slope_pitch
		root.add_child(rail)
	for step in 3:
		var t := (float(step) + 0.5) / 3.0
		var sz := lerpf(RAMP_HALF_LEN - 0.6, -RAMP_HALF_LEN + 0.6, t)
		var sy := lerpf(GROUND_Y + 0.07, TRAIN_ROOF_Y + 0.07, t)
		for side: float in [-1.0, 1.0]:
			var bar := WorldBuilder._make_box_node(Vector3(0.55, 0.05, 0.14), Vector3(side * 0.24, sy, sz), _mat_ramp_glow, false)
			bar.rotation.x = slope_pitch
			bar.rotation.y = side * -0.45
			root.add_child(bar)
	return root


func _spawn_ramp(lane: int, z_center: float) -> void:
	var root := _acquire_ramp()
	root.position = Vector3(LANES[lane + 1], 0.0, z_center)
	obstacles.append({
		"type": "ramp",
		"lane": lane,
		"x": LANES[lane + 1],
		"z": z_center,
		"half_len": RAMP_HALF_LEN,
		"half_w": 1.18,
		"base_y": GROUND_Y,
		"top_y": TRAIN_ROOF_Y,
		"under_y": 0.0,
		"extra_speed": 0.0,
		"near_miss_awarded": true,
		"hit_consumed": false,
		"node": root,
	})


func _spawn_barrier(lane: int, z_center: float, is_high_roll: bool) -> void:
	var node := _acquire_barrier(is_high_roll)
	node.position = Vector3(LANES[lane + 1], 0.0, z_center)
	obstacles.append({
		"type": "barrier_high" if is_high_roll else "barrier_low",
		"lane": lane,
		"x": LANES[lane + 1],
		"z": z_center,
		"half_len": 0.36,
		"half_w": 1.04,
		"base_y": 1.18 if is_high_roll else GROUND_Y,
		"top_y": 2.42 if is_high_roll else 1.12,
		"under_y": 1.18 if is_high_roll else 0.0,
		"extra_speed": 0.0,
		"near_miss_awarded": false,
		"hit_consumed": false,
		"node": node,
	})


func _build_high_roll_barrier() -> Node3D:
	var b := Node3D.new()
	for lx: float in [-1.06, 1.06]:
		b.add_child(WorldBuilder._make_box_node(Vector3(0.11, 2.46, 0.11), Vector3(lx, GROUND_Y + 1.23, 0.0), _mats["barrier_leg"], true))
		b.add_child(WorldBuilder._make_box_node(Vector3(0.22, 0.09, 0.36), Vector3(lx, GROUND_Y + 0.045, 0.0), _mats["barrier_leg"], false))
		b.add_child(WorldBuilder._make_box_node(Vector3(0.16, 0.12, 0.16), Vector3(lx, GROUND_Y + 2.48, 0.0), _mats["barrier_cap"], false))
	b.add_child(WorldBuilder._make_box_node(Vector3(2.26, 0.96, 0.14), Vector3(0.0, 1.72, 0.0), _mats["barrier_leg"], true))
	b.add_child(WorldBuilder._make_box_node(Vector3(2.14, 0.84, 0.165), Vector3(0.0, 1.72, 0.0), _mats["barrier_board"], false))
	for cx: float in [-0.42, 0.42]:
		var arrow := WorldBuilder._make_box_node(Vector3(0.42, 0.09, 0.05), Vector3(cx, 1.24, 0.09), _mat_ramp_glow, false, Vector3(0.0, 0.0, 22.0 if cx < 0.0 else -22.0))
		b.add_child(arrow)
	return b


func _spawn_coin_line(lane: int, z_start: float, z_end: float, count: int, y_val: float, is_sky: bool) -> void:
	for i in count:
		var t := float(i) / float(maxi(1, count - 1))
		var z := lerpf(z_start, z_end, t)
		var coin := _acquire_coin()
		coin.position = Vector3(LANES[lane + 1], y_val, z)
		coins.append({
			"node": coin,
			"lane": lane,
			"x": LANES[lane + 1],
			"y": y_val,
			"z": z,
			"base_y": y_val,
			"phase": float(i) * 0.48,
			"collected": false,
			"is_sky": is_sky,
		})


func _spawn_coin_arc(lane: int, z_start: float, z_end: float, count: int, y_low: float, y_peak: float) -> void:
	for i in count:
		var t := float(i) / float(maxi(1, count - 1))
		var z := lerpf(z_start, z_end, t)
		var y_val := lerpf(y_low, y_peak, sin(t * PI))
		var coin := _acquire_coin()
		coin.position = Vector3(LANES[lane + 1], y_val, z)
		coins.append({
			"node": coin,
			"lane": lane,
			"x": LANES[lane + 1],
			"y": y_val,
			"z": z,
			"base_y": y_val,
			"phase": float(i) * 0.55,
			"collected": false,
			"is_sky": false,
		})


func _spawn_powerup(p_type: String, lane: int, y_val: float, z_val: float) -> void:
	var node := _acquire_powerup(p_type)
	node.position = Vector3(LANES[lane + 1], y_val, z_val)
	powerups.append({
		"type": p_type,
		"node": node,
		"lane": lane,
		"x": LANES[lane + 1],
		"y": y_val,
		"base_y": y_val,
		"z": z_val,
		"phase": _rng.randf_range(0.0, TAU),
		"collected": false,
	})


func _build_powerup_mesh(p_type: String) -> Node3D:
	var root := Node3D.new()
	var ring_col := _mat_gold_glow
	match p_type:
		"magnet":
			ring_col = _mat_mag_red
			for sx: float in [-0.22, 0.22]:
				root.add_child(WorldBuilder._make_box_node(Vector3(0.16, 0.42, 0.14), Vector3(sx, 0.08, 0.0), _mat_mag_red, false))
				root.add_child(WorldBuilder._make_box_node(Vector3(0.16, 0.12, 0.14), Vector3(sx, 0.34, 0.0), _mat_mag_silver, false))
			root.add_child(WorldBuilder._make_box_node(Vector3(0.60, 0.16, 0.14), Vector3(0.0, -0.14, 0.0), _mat_mag_red, false))
		"jetpack":
			ring_col = _mat_jet_orange
			for sx: float in [-0.18, 0.18]:
				root.add_child(WorldBuilder._make_cyl_node(0.13, 0.13, 0.48, 12, Vector3(sx, 0.0, 0.0), _mat_jet_orange, false))
				root.add_child(WorldBuilder._make_cyl_node(0.10, 0.02, 0.24, 10, Vector3(sx, -0.34, 0.0), _mat_gold_glow, false))
			root.add_child(WorldBuilder._make_box_node(Vector3(0.38, 0.20, 0.14), Vector3(0.0, 0.05, 0.0), _mat_mag_silver, false))
		"sneakers":
			ring_col = _mat_snk_mint
			root.add_child(WorldBuilder._make_box_node(Vector3(0.56, 0.14, 0.28), Vector3(0.0, -0.16, 0.0), _mat_mag_silver, false))
			root.add_child(WorldBuilder._make_box_node(Vector3(0.46, 0.28, 0.24), Vector3(-0.04, 0.04, 0.0), _mat_snk_mint, false))
			root.add_child(WorldBuilder._make_box_node(Vector3(0.28, 0.14, 0.08), Vector3(0.22, 0.14, 0.14), _mat_gold_glow, false, Vector3(0.0, 0.0, 26.0)))
			root.add_child(WorldBuilder._make_box_node(Vector3(0.28, 0.14, 0.08), Vector3(0.22, 0.14, -0.14), _mat_gold_glow, false, Vector3(0.0, 0.0, 26.0)))
		_:
			ring_col = _mat_x2_blue
			root.add_child(WorldBuilder._make_box_node(Vector3(0.44, 0.44, 0.12), Vector3.ZERO, _mat_x2_blue, false, Vector3(0.0, 0.0, 45.0)))
			root.add_child(WorldBuilder._make_box_node(Vector3(0.28, 0.075, 0.16), Vector3.ZERO, _mat_gold_glow, false, Vector3(0.0, 0.0, 45.0)))
			root.add_child(WorldBuilder._make_box_node(Vector3(0.28, 0.075, 0.16), Vector3.ZERO, _mat_gold_glow, false, Vector3(0.0, 0.0, -45.0)))

	var tm := TorusMesh.new()
	tm.inner_radius = 0.44
	tm.outer_radius = 0.50
	tm.rings = 20
	tm.ring_segments = 6
	var ring := MeshInstance3D.new()
	ring.mesh = tm
	ring.material_override = ring_col
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(ring)
	return root
