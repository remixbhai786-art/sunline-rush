class_name ChaserRig
extends Node3D
## Stylized Transit Inspector + glowing hover-bot drone trailing dynamically behind the runner.
## Surges close at run start and after stumbles; drops back on clean streaks; catches hero on 2nd stumble.

var _time: float = 0.0
var _stride_phase: float = 0.0
var _cur_z: float = 3.2
var _cur_x: float = 0.0
var _cur_y: float = 0.095
var _caught: bool = false

var _body: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _leg_l: Node3D
var _leg_r: Node3D
var _drone_root: Node3D
var _drone_eye_mat: StandardMaterial3D
var _drone_ring: MeshInstance3D


func _init() -> void:
	name = "InspectorChaser"
	_build_inspector()
	_build_drone()
	visible = false


func _mat(hex: String, rough: float = 0.72, metal: float = 0.0, emit_hex: String = "", emit_e: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(hex)
	m.roughness = rough
	m.metallic = metal
	m.rim_enabled = true
	m.rim = 0.28
	if emit_hex != "":
		m.emission_enabled = true
		m.emission = Color(emit_hex)
		m.emission_energy_multiplier = emit_e
	return m


func _box(sz: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


func _cyl(rt: float, rb: float, h: float, segs: int, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rt
	cm.bottom_radius = rb
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


func _sph(r: float, pos: Vector3, mat: Material, sc: Vector3 = Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 14
	sm.rings = 8
	mi.mesh = sm
	mi.material_override = mat
	mi.position = pos
	mi.scale = sc
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi


func _build_inspector() -> void:
	var uniform := _mat("#1F3054", 0.78)
	var vest := _mat("#F59E0B", 0.42, 0.0, "#F59E0B", 0.16)
	var dark := _mat("#141926", 0.65)
	var skin := _mat("#DFAB84", 0.62)
	var brass := _mat("#FFD02E", 0.25, 0.85, "#FFD02E", 0.28)
	var baton_glow := _mat("#FF4D6D", 0.2, 0.0, "#FF4D6D", 1.8)

	_body = Node3D.new()
	add_child(_body)

	# Stocky, unmistakable silhouette (broader shoulders than sleek runner!).
	_body.add_child(_cyl(0.24, 0.20, 0.60, 16, Vector3(0.0, 1.08, 0.0), uniform, Vector3.ZERO))
	# Contoured cylindrical safety-amber vest bands & belt hugging torso radius cleanly (ZERO clipping corners!).
	_body.add_child(_cyl(0.236, 0.228, 0.105, 16, Vector3(0.0, 1.12, 0.0), vest, Vector3.ZERO))
	_body.add_child(_cyl(0.220, 0.214, 0.068, 16, Vector3(0.0, 0.99, 0.0), vest, Vector3.ZERO))
	_body.add_child(_cyl(0.214, 0.210, 0.082, 16, Vector3(0.0, 0.87, 0.0), dark, Vector3.ZERO))
	_body.add_child(_box(Vector3(0.10, 0.09, 0.04), Vector3(0.0, 0.87, -0.205), brass))
	# Compact back radio pack tucked neatly flat against spine.
	_body.add_child(_box(Vector3(0.20, 0.24, 0.075), Vector3(0.0, 1.12, 0.22), dark))
	_body.add_child(_cyl(0.012, 0.012, 0.16, 6, Vector3(0.07, 1.29, 0.22), brass))
	# Shoulders epaulettes.
	for sx: float in [-0.21, 0.21]:
		_body.add_child(_box(Vector3(0.11, 0.036, 0.13), Vector3(sx, 1.375, 0.0), brass))

	# Head + peaked inspector cap + mustache/jawline!
	var head := Node3D.new()
	head.position = Vector3(0.0, 1.54, 0.0)
	_body.add_child(head)
	head.add_child(_sph(0.155, Vector3.ZERO, skin, Vector3(0.95, 1.05, 0.98)))
	head.add_child(_box(Vector3(0.14, 0.036, 0.05), Vector3(0.0, -0.05, -0.145), dark))
	head.add_child(_box(Vector3(0.18, 0.025, 0.03), Vector3(0.0, 0.05, -0.14), dark, Vector3(0.0, 0.0, 4.0)))
	# Peaked uniform cap with gold emblem badge.
	head.add_child(_cyl(0.175, 0.155, 0.11, 16, Vector3(0.0, 0.135, 0.01), uniform))
	head.add_child(_box(Vector3(0.26, 0.025, 0.16), Vector3(0.0, 0.095, -0.12), dark, Vector3(12.0, 0.0, 0.0)))
	head.add_child(_box(Vector3(0.075, 0.068, 0.03), Vector3(0.0, 0.145, -0.165), brass))

	# Articulated legs.
	_leg_l = Node3D.new()
	_leg_l.position = Vector3(-0.12, 0.78, 0.0)
	_body.add_child(_leg_l)
	_leg_l.add_child(_cyl(0.095, 0.078, 0.66, 12, Vector3(0.0, -0.33, 0.0), uniform))
	_leg_l.add_child(_box(Vector3(0.15, 0.12, 0.28), Vector3(0.0, -0.71, -0.05), dark))

	_leg_r = Node3D.new()
	_leg_r.position = Vector3(0.12, 0.78, 0.0)
	_body.add_child(_leg_r)
	_leg_r.add_child(_cyl(0.095, 0.078, 0.66, 12, Vector3(0.0, -0.33, 0.0), uniform))
	_leg_r.add_child(_box(Vector3(0.15, 0.12, 0.28), Vector3(0.0, -0.71, -0.05), dark))

	# Articulated arms + glowing signal baton in right hand!
	_arm_l = Node3D.new()
	_arm_l.position = Vector3(-0.27, 1.32, 0.0)
	_body.add_child(_arm_l)
	_arm_l.add_child(_cyl(0.072, 0.060, 0.48, 10, Vector3(0.0, -0.24, 0.0), uniform))
	_arm_l.add_child(_sph(0.062, Vector3(0.0, -0.50, 0.0), skin))

	_arm_r = Node3D.new()
	_arm_r.position = Vector3(0.27, 1.32, 0.0)
	_body.add_child(_arm_r)
	_arm_r.add_child(_cyl(0.072, 0.060, 0.48, 10, Vector3(0.0, -0.24, 0.0), uniform))
	_arm_r.add_child(_sph(0.062, Vector3(0.0, -0.50, 0.0), skin))
	_arm_r.add_child(_cyl(0.024, 0.028, 0.50, 8, Vector3(0.02, -0.50, -0.25), baton_glow, Vector3(90.0, 0.0, 0.0)))


func _build_drone() -> void:
	# Sleek angled transit security drone (ZERO Saturn placeholder sphere+ring!).
	_drone_root = Node3D.new()
	_drone_root.position = Vector3(0.68, 1.92, 0.25)
	add_child(_drone_root)

	var chassis := _mat("#2C3B54", 0.30, 0.58)
	var accent := _mat("#F59E0B", 0.38, 0.15)
	var dark_trim := _mat("#141926", 0.52, 0.30)
	_drone_eye_mat = _mat("#38BDF8", 0.15, 0.0, "#38BDF8", 2.2)

	# Forward-pointing sculpted aerodynamic body pod.
	_drone_root.add_child(_box(Vector3(0.32, 0.16, 0.42), Vector3.ZERO, chassis, Vector3(6.0, 0.0, 0.0)))
	_drone_root.add_child(_box(Vector3(0.24, 0.07, 0.30), Vector3(0.0, 0.10, 0.02), accent, Vector3(6.0, 0.0, 0.0)))
	# Recessed dark front bezel + sleek glowing scanner visor slit facing -Z!
	_drone_root.add_child(_box(Vector3(0.26, 0.11, 0.06), Vector3(0.0, 0.0, -0.21), dark_trim))
	_drone_root.add_child(_box(Vector3(0.22, 0.055, 0.04), Vector3(0.0, 0.0, -0.235), _drone_eye_mat))
	# Swept twin thruster pods + glowing rear exhaust cores!
	for sx: float in [-1.0, 1.0]:
		_drone_root.add_child(_box(Vector3(0.14, 0.036, 0.16), Vector3(sx * 0.20, 0.0, 0.04), dark_trim, Vector3(0.0, sx * -16.0, sx * 8.0)))
		_drone_root.add_child(_cyl(0.068, 0.058, 0.28, 10, Vector3(sx * 0.28, -0.01, 0.06), chassis, Vector3(90.0, 0.0, 0.0)))
		_drone_root.add_child(_cyl(0.042, 0.042, 0.04, 10, Vector3(sx * 0.28, -0.01, 0.205), _drone_eye_mat, Vector3(90.0, 0.0, 0.0)))
		# Small upright tail stabilizer fin.
		_drone_root.add_child(_box(Vector3(0.025, 0.14, 0.14), Vector3(sx * 0.15, 0.11, 0.16), accent, Vector3(-18.0, 0.0, sx * -14.0)))
	# Rear subtle status strip / antenna rotor hub (referenced by _drone_ring!).
	_drone_ring = _box(Vector3(0.38, 0.022, 0.04), Vector3(0.0, 0.16, 0.02), _drone_eye_mat)
	_drone_root.add_child(_drone_ring)


func reset_chase(start_z: float = 4.35, lane_x: float = 0.0, ground_y: float = 0.095) -> void:
	_caught = false
	_cur_z = start_z
	_cur_x = lane_x
	_cur_y = ground_y
	position = Vector3(_cur_x, _cur_y, _cur_z)
	visible = true


func get_distance_behind() -> float:
	return _cur_z


func update_chase(
	delta: float,
	hero_x: float,
	hero_y: float,
	run_speed: float,
	stumble_heat: float,
	caught: bool,
	is_paused: bool
) -> void:
	if is_paused:
		return
	var dt := minf(delta, 0.05)
	_time += dt
	_stride_phase += dt * clampf(run_speed * 0.68, 9.0, 20.0)
	_caught = caught

	var target_z := 7.6
	if caught:
		target_z = 1.65
	elif stumble_heat > 0.0:
		target_z = lerpf(5.0, 3.35, clampf(stumble_heat / 6.0, 0.0, 1.0))

	_cur_z = lerpf(_cur_z, target_z, 1.0 - exp(-4.8 * dt))
	_cur_x = lerpf(_cur_x, hero_x, 1.0 - exp(-8.5 * dt))
	_cur_y = lerpf(_cur_y, minf(hero_y, 3.25), 1.0 - exp(-7.5 * dt))
	position = Vector3(_cur_x, _cur_y, _cur_z)

	# Keep drone scanner tinted calm cyan on streak -> fiery coral on stumble alert!
	var alert_col := Color("#FF4D6D") if (stumble_heat > 0.25 or caught) else Color("#38BDF8")
	_drone_eye_mat.albedo_color = alert_col
	_drone_eye_mat.emission = alert_col
	_drone_root.visible = not caught
	_drone_root.position = Vector3(0.68 + sin(_time * 2.4) * 0.12, 1.92 + sin(_time * 4.2) * 0.10, 0.22)
	_drone_ring.rotation.y = _time * 18.0

	if caught:
		_body.position.y = 0.0
		_body.rotation.x = deg_to_rad(-10.0)
		_arm_l.rotation.x = deg_to_rad(82.0)
		_arm_r.rotation.x = deg_to_rad(94.0)
		_leg_l.rotation.x = deg_to_rad(14.0)
		_leg_r.rotation.x = deg_to_rad(-14.0)
	else:
		var s := sin(_stride_phase + 0.8)
		_body.position.y = absf(cos(_stride_phase + 0.8)) * 0.11
		_body.rotation.x = deg_to_rad(-20.0)
		_leg_l.rotation.x = deg_to_rad(s * 48.0)
		_leg_r.rotation.x = deg_to_rad(-s * 48.0)
		_arm_l.rotation.x = deg_to_rad(-s * 54.0)
		_arm_r.rotation.x = deg_to_rad(s * 54.0 + 18.0)
