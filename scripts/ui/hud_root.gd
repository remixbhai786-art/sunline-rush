extends Control
## Sunline Rush — Modern Liquid Glass Portrait Mobile UI (720x1280)
## Frosted obsidian-violet glass (liquid_glass.gdshader), capsule 999px pill CTAs,
## sunlit aqua-mint / coral-peach / champagne-gold palette, TweenFX-inspired motion.
## Root uses PRESET_FULL_RECT + MOUSE_FILTER_IGNORE so empty areas pass swipes straight to GameSession.

# Modern WCAG-verified palette (workspace/findings/glass_and_motion_spec.md)
const C_ICE := Color("#F8FAFC")
const C_MIST := Color("#D8E0EE")
const C_SUN_ICE := Color("#FFF9F2")
const C_OBSIDIAN := Color("#0B1924")
const C_PLUM := Color("#1A1024")
const C_PLUM_GOLD := Color("#1A1328")
const C_FROST_BASE := Color("#16132B")
const C_OUTLINE_SOFT := Color(0.086, 0.075, 0.169, 0.82)

const C_MINT := Color("#2EE6B8")
const C_AQUA := Color("#5EEAD4")
const C_CORAL := Color("#FF8E72")
const C_GOLD := Color("#F7CB56")
const C_GOLD_COIN := Color("#FFD02E")
const C_VIOLET := Color("#5D4BE6")
const C_VIOLET_SOFT := Color("#A78BFA")
const C_ROSE := Color("#C93B4E")
const C_ROSE_SOFT := Color("#FF6B7F")
const C_DIS_INK := Color("#9EA6BE")

const SAFE_TOP_MIN := 38
const SAFE_BOTTOM_MIN := 24
const SAFE_SIDE_MIN := 20

const GLASS_SHADER_PATH := "res://shaders/liquid_glass.gdshader"

# Cached presets for Liquid Glass panels
const PRESET_MODAL := {
	"tint": Color(0.086, 0.075, 0.169, 0.72),
	"radius": 30.0,
	"blur_lod": 1.8,
	"blur_radius": 4.0,
	"refraction": 5.0,
	"chroma": 1.2,
	"rim_accent": Color("#5EEAD4"),
	"rim_strength": 0.65,
	"bounce_strength": 0.28,
	"sheen_strength": 0.10,
	"sheen_period": 0.0,
	"shadow_size": 24,
	"shadow_y": 12.0,
	"shadow_alpha": 0.44,
}
const PRESET_DRAWER := {
	"tint": Color(0.086, 0.075, 0.169, 0.74),
	"radius": 32.0,
	"blur_lod": 1.8,
	"blur_radius": 4.0,
	"refraction": 5.0,
	"chroma": 1.2,
	"rim_accent": Color("#5EEAD4"),
	"rim_strength": 0.68,
	"bounce_strength": 0.26,
	"sheen_strength": 0.08,
	"sheen_period": 0.0,
	"shadow_size": 22,
	"shadow_y": 8.0,
	"shadow_alpha": 0.42,
}
const PRESET_PILL := {
	"tint": Color(0.086, 0.075, 0.169, 0.62),
	"radius": 999.0,
	"blur_lod": 1.5,
	"blur_radius": 3.0,
	"refraction": 4.0,
	"chroma": 1.0,
	"rim_accent": Color("#F7D774"),
	"rim_strength": 0.62,
	"bounce_strength": 0.24,
	"sheen_strength": 0.14,
	"sheen_period": 6.0,
	"shadow_size": 12,
	"shadow_y": 5.0,
	"shadow_alpha": 0.34,
}
const PRESET_DOCK := {
	"tint": Color(0.086, 0.075, 0.169, 0.58),
	"radius": 32.0,
	"blur_lod": 1.6,
	"blur_radius": 3.5,
	"refraction": 4.5,
	"chroma": 1.0,
	"rim_accent": Color("#FF8E72"),
	"rim_strength": 0.64,
	"bounce_strength": 0.26,
	"sheen_strength": 0.10,
	"sheen_period": 7.5,
	"shadow_size": 18,
	"shadow_y": 8.0,
	"shadow_alpha": 0.38,
}
const PRESET_SECONDARY := {
	"tint": Color(0.137, 0.118, 0.259, 0.62),
	"radius": 999.0,
	"blur_lod": 1.4,
	"blur_radius": 2.5,
	"refraction": 3.5,
	"chroma": 0.9,
	"rim_accent": Color("#FFF9F2"),
	"rim_strength": 0.66,
	"bounce_strength": 0.20,
	"sheen_strength": 0.15,
	"sheen_period": 6.0,
	"shadow_size": 12,
	"shadow_y": 5.0,
	"shadow_alpha": 0.34,
}


## Container-safe Liquid Glass frosted backdrop panel (zero nested screen reads inside modals!).
class GlassPanel extends Container:
	var pad_l: float = 16.0
	var pad_t: float = 12.0
	var pad_r: float = 16.0
	var pad_b: float = 12.0
	var _preset: Dictionary = {}
	var _shadow: Panel
	var _glass: ColorRect
	var _mat: ShaderMaterial
	var _content: Control
	var _last_size := Vector2.ZERO
	var _base_tint_a: float = 0.62
	var _base_blur_r: float = 3.0
	var _base_chroma: float = 1.0
	var _base_refract: float = 4.0
	var _base_sheen: float = 0.12
	var _base_period: float = 6.0

	func _init(shader: Shader, preset: Dictionary, pl: float = 16.0, pt: float = 12.0, pr: float = 16.0, pb: float = 12.0) -> void:
		_preset = preset.duplicate()
		pad_l = pl
		pad_t = pt
		pad_r = pr
		pad_b = pb
		mouse_filter = Control.MOUSE_FILTER_IGNORE

		_shadow = Panel.new()
		_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_shadow)

		_glass = ColorRect.new()
		_glass.color = Color.WHITE
		_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mat = ShaderMaterial.new()
		_mat.shader = shader
		_glass.material = _mat
		add_child(_glass)

		_apply_preset_values()

	func _apply_preset_values() -> void:
		var tint: Color = _preset.get("tint", Color(0.086, 0.075, 0.169, 0.62))
		var r: float = float(_preset.get("radius", 28.0))
		_base_tint_a = tint.a
		_base_blur_r = float(_preset.get("blur_radius", 3.0))
		_base_chroma = float(_preset.get("chroma", 1.0))
		_base_refract = float(_preset.get("refraction", 4.0))
		_base_sheen = float(_preset.get("sheen_strength", 0.12))
		_base_period = float(_preset.get("sheen_period", 0.0))

		_mat.set_shader_parameter("glass_tint", tint)
		_mat.set_shader_parameter("radius_px", r)
		_mat.set_shader_parameter("blur_lod", float(_preset.get("blur_lod", 1.5)))
		_mat.set_shader_parameter("blur_radius_px", _base_blur_r)
		_mat.set_shader_parameter("refraction_px", _base_refract)
		_mat.set_shader_parameter("chroma_px", _base_chroma)
		_mat.set_shader_parameter("rim_color", Color("#FFF9F2"))
		_mat.set_shader_parameter("rim_accent", _preset.get("rim_accent", Color("#5EEAD4")))
		_mat.set_shader_parameter("rim_strength", float(_preset.get("rim_strength", 0.64)))
		_mat.set_shader_parameter("bounce_strength", float(_preset.get("bounce_strength", 0.24)))
		_mat.set_shader_parameter("sheen_strength", _base_sheen)
		_mat.set_shader_parameter("auto_sheen_period", _base_period)
		_mat.set_shader_parameter("sheen_progress", -1.0)
		_mat.set_shader_parameter("interaction_energy", 0.0)
		_update_shadow_style(r)

	func _update_shadow_style(r: float) -> void:
		var sh := StyleBoxFlat.new()
		sh.draw_center = false
		sh.set_border_width_all(0)
		sh.set_corner_radius_all(int(minf(r, 999.0)))
		sh.corner_detail = 16
		sh.shadow_color = Color(0.035, 0.025, 0.085, float(_preset.get("shadow_alpha", 0.36)))
		sh.shadow_size = int(_preset.get("shadow_size", 14))
		sh.shadow_offset = Vector2(0.0, float(_preset.get("shadow_y", 6.0)))
		sh.anti_aliasing = true
		_shadow.add_theme_stylebox_override("panel", sh)

	func set_content(ctrl: Control) -> void:
		if _content != null and _content.get_parent() == self:
			remove_child(_content)
			_content.queue_free()
		_content = ctrl
		add_child(_content)
		queue_sort()

	func set_tint(col: Color) -> void:
		_preset["tint"] = col
		_base_tint_a = col.a
		_mat.set_shader_parameter("glass_tint", col)

	func set_accent_rim(col: Color, bounce: float = 0.32) -> void:
		_preset["rim_accent"] = col
		_preset["bounce_strength"] = bounce
		_mat.set_shader_parameter("rim_accent", col)
		_mat.set_shader_parameter("bounce_strength", bounce)

	func set_interaction_energy(val: float) -> void:
		_mat.set_shader_parameter("interaction_energy", clampf(val, 0.0, 1.0))

	func trigger_sheen(duration: float = 0.90) -> void:
		if _base_sheen <= 0.001:
			return
		_mat.set_shader_parameter("sheen_progress", 0.0)
		var tw := create_tween()
		tw.set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_IN_OUT)
		tw.tween_method(func(v: float) -> void:
			_mat.set_shader_parameter("sheen_progress", v),
			0.0, 1.25, duration
		)
		tw.tween_callback(func() -> void:
			_mat.set_shader_parameter("sheen_progress", -1.0)
		)

	func apply_quality(q_name: String, calm_mode: bool = false) -> void:
		var base_tint: Color = _preset.get("tint", Color(0.086, 0.075, 0.169, 0.62))
		var sheen_fac := 0.38 if calm_mode else 1.0
		match q_name:
			"LOW":
				_mat.set_shader_parameter("glass_tint", Color(base_tint.r, base_tint.g, base_tint.b, minf(_base_tint_a + 0.08, 0.90)))
				_mat.set_shader_parameter("blur_lod", 2.0)
				_mat.set_shader_parameter("blur_radius_px", 0.0)
				_mat.set_shader_parameter("refraction_px", 2.0)
				_mat.set_shader_parameter("chroma_px", 0.0)
				_mat.set_shader_parameter("sheen_strength", 0.0)
				_mat.set_shader_parameter("auto_sheen_period", 0.0)
			"MED":
				_mat.set_shader_parameter("glass_tint", Color(base_tint.r, base_tint.g, base_tint.b, minf(_base_tint_a + 0.02, 0.88)))
				_mat.set_shader_parameter("blur_lod", float(_preset.get("blur_lod", 1.5)))
				_mat.set_shader_parameter("blur_radius_px", minf(_base_blur_r, 2.4))
				_mat.set_shader_parameter("refraction_px", _base_refract * 0.75)
				_mat.set_shader_parameter("chroma_px", 0.0)
				_mat.set_shader_parameter("sheen_strength", _base_sheen * sheen_fac)
				_mat.set_shader_parameter("auto_sheen_period", 0.0 if calm_mode else _base_period)
			_:
				_mat.set_shader_parameter("glass_tint", base_tint)
				_mat.set_shader_parameter("blur_lod", float(_preset.get("blur_lod", 1.5)))
				_mat.set_shader_parameter("blur_radius_px", _base_blur_r)
				_mat.set_shader_parameter("refraction_px", _base_refract)
				_mat.set_shader_parameter("chroma_px", _base_chroma)
				_mat.set_shader_parameter("sheen_strength", _base_sheen * sheen_fac)
				_mat.set_shader_parameter("auto_sheen_period", 0.0 if calm_mode else _base_period)

	func _get_minimum_size() -> Vector2:
		if _content == null:
			return Vector2(pad_l + pad_r, pad_t + pad_b)
		return _content.get_combined_minimum_size() + Vector2(pad_l + pad_r, pad_t + pad_b)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_SORT_CHILDREN:
			var full := Rect2(Vector2.ZERO, size)
			if _shadow != null:
				fit_child_in_rect(_shadow, full)
			if _glass != null:
				fit_child_in_rect(_glass, full)
			if _content != null:
				var inner_sz := Vector2(maxf(0.0, size.x - pad_l - pad_r), maxf(0.0, size.y - pad_t - pad_b))
				fit_child_in_rect(_content, Rect2(Vector2(pad_l, pad_t), inner_sz))
			for child: Node in get_children():
				if child != _shadow and child != _glass and child != _content and child is Control:
					if child.get_meta("glass_full_rect", false):
						fit_child_in_rect(child as Control, full)
			if size != _last_size and _mat != null:
				_last_size = size
				_mat.set_shader_parameter("rect_size", size)
				var r := minf(float(_preset.get("radius", 28.0)), minf(size.x, size.y) * 0.5)
				_update_shadow_style(r)


## Pure _draw() capsule-clipped diagonal gloss sweep for primary CTA pills (zero stencil quirks!).
class CapsuleSheen extends Control:
	var period: float = 3.8
	var sweep_fraction: float = 0.28
	var band_alpha: float = 0.30
	var _t: float = 0.0

	func _init(p_period: float = 3.8, p_alpha: float = 0.30) -> void:
		period = p_period
		band_alpha = p_alpha
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		_t = fmod(_t + dt, period)
		queue_redraw()

	func _draw() -> void:
		var phase := _t / maxf(period, 0.1)
		if phase > sweep_fraction:
			return
		var u := phase / sweep_fraction
		var w := size.x
		var h := size.y
		if w <= 8.0 or h <= 8.0:
			return
		var r := h * 0.5
		var cx := lerpf(-w * 0.24, w * 1.24, smoothstep(0.0, 1.0, u))
		var half_band := 30.0
		var skew := h * 0.34
		# Build capsule-clipped quad strips across the diagonal sheen band
		var slices := 12
		for i in slices:
			var y0 := h * (float(i) / float(slices))
			var y1 := h * (float(i + 1) / float(slices))
			var inset0 := _capsule_inset(y0, r)
			var inset1 := _capsule_inset(y1, r)
			var min_x0 := inset0 + 2.0
			var max_x0 := w - inset0 - 2.0
			var min_x1 := inset1 + 2.0
			var max_x1 := w - inset1 - 2.0
			var dy0 := (y0 / h - 0.5) * skew
			var dy1 := (y1 / h - 0.5) * skew
			var xl0 := clampf(cx - half_band - dy0, min_x0, max_x0)
			var xr0 := clampf(cx + half_band - dy0, min_x0, max_x0)
			var xl1 := clampf(cx - half_band - dy1, min_x1, max_x1)
			var xr1 := clampf(cx + half_band - dy1, min_x1, max_x1)
			if xr0 - xl0 <= 0.5 and xr1 - xl1 <= 0.5:
				continue
			var edge_fade := sin(u * PI)
			var col := Color(1.0, 0.99, 0.96, band_alpha * edge_fade * 0.72)
			draw_colored_polygon(PackedVector2Array([
				Vector2(xl0, y0), Vector2(xr0, y0), Vector2(xr1, y1), Vector2(xl1, y1)
			]), col)
			# Crisp thinner hot core
			var c_l0 := clampf(cx - half_band * 0.36 - dy0, min_x0, max_x0)
			var c_r0 := clampf(cx + half_band * 0.36 - dy0, min_x0, max_x0)
			var c_l1 := clampf(cx - half_band * 0.36 - dy1, min_x1, max_x1)
			var c_r1 := clampf(cx + half_band * 0.36 - dy1, min_x1, max_x1)
			if c_r0 - c_l0 > 0.5 or c_r1 - c_l1 > 0.5:
				draw_colored_polygon(PackedVector2Array([
					Vector2(c_l0, y0), Vector2(c_r0, y0), Vector2(c_r1, y1), Vector2(c_l1, y1)
				]), Color(1.0, 1.0, 1.0, band_alpha * edge_fade))

	func _capsule_inset(y: float, r: float) -> float:
		var dy := absf(y - r)
		if dy >= r:
			return r
		return r - sqrt(maxf(r * r - dy * dy, 0.0))


## Crisp procedural vector icon renderer (zero missing-glyph emoji/unicode tofu!).
class UiIcon extends Control:
	var kind: String = "coin"
	var primary: Color = Color("#FFD02E")
	var secondary: Color = Color("#F8FAFC")
	var accent: Color = Color("#5EEAD4")
	var outline: Color = Color(0.086, 0.075, 0.169, 0.85)
	var skin_data: Dictionary = {}

	func _init(
		p_kind: String = "coin",
		p_size: Vector2 = Vector2(28, 28),
		p_primary: Color = Color("#FFD02E"),
		p_secondary: Color = Color("#F8FAFC"),
		p_accent: Color = Color("#5EEAD4"),
		p_outline: Color = Color(0.086, 0.075, 0.169, 0.85)
	) -> void:
		kind = p_kind
		primary = p_primary
		secondary = p_secondary
		accent = p_accent
		outline = p_outline
		custom_minimum_size = p_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_skin_data(p_skin: Dictionary) -> void:
		skin_data = p_skin.duplicate()
		queue_redraw()

	func configure(
		p_kind: String,
		p_primary: Color = primary,
		p_secondary: Color = secondary,
		p_accent: Color = accent
	) -> void:
		kind = p_kind
		primary = p_primary
		secondary = p_secondary
		accent = p_accent
		queue_redraw()

	func _draw() -> void:
		var s := minf(size.x, size.y)
		if s <= 2.0:
			return
		var c := size * 0.5
		var r := s * 0.44
		match kind:
			"coin":
				draw_circle(c, r, Color(0.14, 0.10, 0.24, 0.55))
				draw_circle(c, r * 0.90, Color("#C78A16"))
				draw_circle(c + Vector2(0, -r * 0.05), r * 0.80, primary)
				draw_arc(c, r * 0.56, 0.0, TAU, 24, Color("#FFF4B8"), maxf(1.4, s * 0.065), true)
				var d := r * 0.34
				draw_colored_polygon(PackedVector2Array([
					c + Vector2(0, -d),
					c + Vector2(d * 0.78, 0),
					c + Vector2(0, d),
					c + Vector2(-d * 0.78, 0),
				]), Color("#FFF8D6"))
			"key":
				var bow_c := c + Vector2(0.0, -r * 0.42)
				var shaft_x := c.x
				var shaft_top := bow_c.y + r * 0.24
				var shaft_bot := c.y + r * 0.88
				draw_line(Vector2(shaft_x, shaft_top), Vector2(shaft_x, shaft_bot), outline, maxf(6.5, s * 0.30), false)
				draw_line(Vector2(shaft_x, c.y + r * 0.32), Vector2(shaft_x + r * 0.50, c.y + r * 0.32), outline, maxf(4.8, s * 0.21), false)
				draw_line(Vector2(shaft_x, c.y + r * 0.64), Vector2(shaft_x + r * 0.62, c.y + r * 0.64), outline, maxf(4.8, s * 0.21), false)
				draw_circle(bow_c, r * 0.52, outline)
				draw_line(Vector2(shaft_x, shaft_top), Vector2(shaft_x, shaft_bot - r * 0.08), primary, maxf(3.8, s * 0.18), false)
				draw_line(Vector2(shaft_x, c.y + r * 0.32), Vector2(shaft_x + r * 0.42, c.y + r * 0.32), primary, maxf(2.6, s * 0.12), false)
				draw_line(Vector2(shaft_x, c.y + r * 0.64), Vector2(shaft_x + r * 0.54, c.y + r * 0.64), primary, maxf(2.6, s * 0.12), false)
				draw_circle(bow_c, r * 0.39, primary)
				draw_circle(bow_c, r * 0.17, Color("#16132B"))
				draw_arc(bow_c, r * 0.28, PI * 1.05, PI * 1.72, 10, secondary, maxf(1.4, s * 0.06), true)
			"board":
				_draw_board_shape(c + Vector2(s * 0.02, -s * 0.01), size.x * 0.44, size.y * 0.18, -0.44)
			"board_swatch":
				draw_circle(c + Vector2(-s * 0.16, s * 0.10), s * 0.24, Color(accent.r, accent.g, accent.b, 0.28))
				draw_circle(c + Vector2(s * 0.04, s * 0.06), s * 0.34, Color(accent.r, accent.g, accent.b, 0.15))
				_draw_board_shape(c + Vector2(s * 0.02, 0.0), size.x * 0.40, size.y * 0.15, -0.26)
			"shield":
				var sh_pts := PackedVector2Array([
					c + Vector2(0, -r * 0.86),
					c + Vector2(r * 0.72, -r * 0.54),
					c + Vector2(r * 0.60, r * 0.24),
					c + Vector2(0, r * 0.88),
					c + Vector2(-r * 0.60, r * 0.24),
					c + Vector2(-r * 0.72, -r * 0.54),
				])
				draw_colored_polygon(_inset_poly(sh_pts, c, 1.08), outline)
				draw_colored_polygon(sh_pts, primary)
				draw_colored_polygon(_inset_poly(sh_pts, c, 0.68), Color(1.0, 1.0, 1.0, 0.28))
			"trophy":
				draw_arc(c + Vector2(-r * 0.56, -r * 0.22), r * 0.28, PI * 0.45, PI * 1.60, 12, primary, maxf(2.0, s * 0.11), true)
				draw_arc(c + Vector2(r * 0.56, -r * 0.22), r * 0.28, -PI * 0.60, PI * 0.55, 12, primary, maxf(2.0, s * 0.11), true)
				var cup := PackedVector2Array([
					c + Vector2(-r * 0.58, -r * 0.68),
					c + Vector2(r * 0.58, -r * 0.68),
					c + Vector2(r * 0.40, r * 0.10),
					c + Vector2(0.0, r * 0.30),
					c + Vector2(-r * 0.40, r * 0.10),
				])
				draw_colored_polygon(cup, outline)
				var cup_in := _inset_poly(cup, c + Vector2(0, -r * 0.20), 0.84)
				draw_colored_polygon(cup_in, primary)
				draw_rect(Rect2(c.x - r * 0.12, c.y + r * 0.22, r * 0.24, r * 0.32), primary)
				draw_rect(Rect2(c.x - r * 0.44, c.y + r * 0.52, r * 0.88, r * 0.22), primary)
				draw_line(c + Vector2(-r * 0.24, -r * 0.52), c + Vector2(-r * 0.18, -r * 0.05), secondary, maxf(1.4, s * 0.07), true)
			"speaker_on":
				var body := PackedVector2Array([
					c + Vector2(-r * 0.72, -r * 0.28),
					c + Vector2(-r * 0.28, -r * 0.28),
					c + Vector2(r * 0.18, -r * 0.70),
					c + Vector2(r * 0.18, r * 0.70),
					c + Vector2(-r * 0.28, r * 0.28),
					c + Vector2(-r * 0.72, r * 0.28),
				])
				draw_colored_polygon(body, primary)
				draw_arc(c + Vector2(r * 0.16, 0), r * 0.40, -0.78, 0.78, 12, primary, maxf(2.0, s * 0.10), true)
				draw_arc(c + Vector2(r * 0.16, 0), r * 0.68, -0.72, 0.72, 14, secondary, maxf(1.8, s * 0.09), true)
			"speaker_off":
				var body_m := PackedVector2Array([
					c + Vector2(-r * 0.72, -r * 0.28),
					c + Vector2(-r * 0.28, -r * 0.28),
					c + Vector2(r * 0.18, -r * 0.70),
					c + Vector2(r * 0.18, r * 0.70),
					c + Vector2(-r * 0.28, r * 0.28),
					c + Vector2(-r * 0.72, r * 0.28),
				])
				draw_colored_polygon(body_m, Color("#9EA6BE"))
				draw_line(c + Vector2(-r * 0.66, -r * 0.66), c + Vector2(r * 0.72, r * 0.66), C_ROSE_SOFT, maxf(2.5, s * 0.14), true)
			"gear":
				for i in 8:
					var ang := float(i) * TAU / 8.0
					var dir := Vector2(cos(ang), sin(ang))
					draw_line(c + dir * (r * 0.35), c + dir * (r * 0.88), primary, maxf(3.0, s * 0.20), false)
				draw_circle(c, r * 0.66, primary)
				draw_circle(c, r * 0.30, Color("#16132B"))
			"play":
				var tri := PackedVector2Array([
					c + Vector2(-r * 0.42, -r * 0.68),
					c + Vector2(r * 0.72, 0.0),
					c + Vector2(-r * 0.42, r * 0.68),
				])
				draw_colored_polygon(tri, primary)
			"crew":
				# Clean rounded head + angled cap brim + smooth shoulders silhouette
				draw_circle(c + Vector2(0, -r * 0.28), r * 0.34, primary)
				draw_line(c + Vector2(-r * 0.26, -r * 0.44), c + Vector2(r * 0.50, -r * 0.42), primary, maxf(2.6, s * 0.13), true)
				var sh := PackedVector2Array([
					c + Vector2(-r * 0.68, r * 0.72),
					c + Vector2(-r * 0.58, r * 0.28),
					c + Vector2(-r * 0.30, r * 0.12),
					c + Vector2(r * 0.30, r * 0.12),
					c + Vector2(r * 0.58, r * 0.28),
					c + Vector2(r * 0.68, r * 0.72),
				])
				draw_colored_polygon(sh, primary)
			"skin_swatch":
				var jacket_col: Color = skin_data.get("jacket", primary)
				var accent_col: Color = skin_data.get("accent", accent)
				var pants_col: Color = skin_data.get("pants", Color("#1D2E5E"))
				var cap_col: Color = skin_data.get("cap", accent)
				var skin_col: Color = skin_data.get("skin", secondary)
				var shoes_col: Color = skin_data.get("shoes", Color("#FFFFFF"))

				draw_circle(c + Vector2(0, -r * 0.02), r * 0.96, Color(jacket_col.r, jacket_col.g, jacket_col.b, 0.22))
				draw_circle(c + Vector2(0, -r * 0.02), r * 0.80, Color(accent_col.r, accent_col.g, accent_col.b, 0.16))
				draw_arc(c + Vector2(0, -r * 0.02), r * 0.94, 0.0, TAU, 32, Color(1.0, 0.98, 0.95, 0.22), 1.5, true)

				var sleeve_l := PackedVector2Array([
					c + Vector2(-r * 0.78, r * 0.78),
					c + Vector2(-r * 0.70, r * 0.24),
					c + Vector2(-r * 0.38, r * 0.12),
					c + Vector2(-r * 0.32, r * 0.78),
				])
				var sleeve_r := PackedVector2Array([
					c + Vector2(r * 0.32, r * 0.78),
					c + Vector2(r * 0.38, r * 0.12),
					c + Vector2(r * 0.70, r * 0.24),
					c + Vector2(r * 0.78, r * 0.78),
				])
				draw_colored_polygon(_inset_poly(sleeve_l, c + Vector2(-r * 0.55, r * 0.48), 1.12), outline)
				draw_colored_polygon(sleeve_l, accent_col)
				draw_colored_polygon(_inset_poly(sleeve_r, c + Vector2(r * 0.55, r * 0.48), 1.12), outline)
				draw_colored_polygon(sleeve_r, accent_col)

				var torso := PackedVector2Array([
					c + Vector2(-r * 0.48, r * 0.84),
					c + Vector2(-r * 0.46, r * 0.14),
					c + Vector2(-r * 0.18, r * 0.04),
					c + Vector2(r * 0.18, r * 0.04),
					c + Vector2(r * 0.46, r * 0.14),
					c + Vector2(r * 0.48, r * 0.84),
				])
				draw_colored_polygon(_inset_poly(torso, c + Vector2(0, r * 0.44), 1.09), outline)
				draw_colored_polygon(torso, jacket_col)
				draw_rect(Rect2(c.x - r * 0.10, c.y + r * 0.08, r * 0.20, r * 0.62), accent_col)
				draw_line(c + Vector2(0.0, r * 0.08), c + Vector2(0.0, r * 0.70), outline, maxf(1.4, s * 0.024), true)
				draw_rect(Rect2(c.x - r * 0.36, c.y + r * 0.14, r * 0.09, r * 0.48), Color("#1E2536"))
				draw_rect(Rect2(c.x + r * 0.27, c.y + r * 0.14, r * 0.09, r * 0.48), Color("#1E2536"))
				draw_rect(Rect2(c.x - r * 0.44, c.y + r * 0.71, r * 0.88, r * 0.13), pants_col)
				draw_rect(Rect2(c.x - r * 0.11, c.y + r * 0.72, r * 0.22, r * 0.11), shoes_col)

				draw_rect(Rect2(c.x - r * 0.14, c.y - r * 0.02, r * 0.28, r * 0.18), skin_col.darkened(0.14))
				draw_circle(c + Vector2(-r * 0.34, -r * 0.22), r * 0.095, skin_col)
				draw_circle(c + Vector2(r * 0.34, -r * 0.22), r * 0.095, skin_col)
				draw_circle(c + Vector2(0, -r * 0.25), r * 0.38, outline)
				draw_circle(c + Vector2(0, -r * 0.25), r * 0.33, skin_col)
				draw_arc(c + Vector2(0, -r * 0.11), r * 0.10, 0.25, PI - 0.25, 10, Color("#261C18"), maxf(1.5, s * 0.028), true)

				var visor := PackedVector2Array([
					c + Vector2(-r * 0.31, -r * 0.32),
					c + Vector2(r * 0.31, -r * 0.32),
					c + Vector2(r * 0.28, -r * 0.18),
					c + Vector2(r * 0.08, -r * 0.16),
					c + Vector2(0.0, -r * 0.22),
					c + Vector2(-r * 0.08, -r * 0.16),
					c + Vector2(-r * 0.28, -r * 0.18),
				])
				draw_colored_polygon(visor, Color("#0F172A"))
				draw_line(c + Vector2(-r * 0.23, -r * 0.21), c + Vector2(-r * 0.13, -r * 0.29), Color("#7DD3FC"), maxf(1.8, s * 0.036), true)
				draw_line(c + Vector2(r * 0.10, -r * 0.21), c + Vector2(r * 0.20, -r * 0.29), Color("#E0F2FE"), maxf(1.8, s * 0.032), true)

				var cap_center := c + Vector2(0, -r * 0.38)
				var cap_pts := PackedVector2Array()
				for i in 15:
					var a := PI + float(i) / 14.0 * PI
					cap_pts.append(cap_center + Vector2(cos(a) * r * 0.42, sin(a) * r * 0.38))
				draw_colored_polygon(cap_pts, outline)
				draw_colored_polygon(_inset_poly(cap_pts, cap_center, 0.88), cap_col)
				draw_arc(cap_center, r * 0.26, PI * 1.12, PI * 1.65, 12, Color(1.0, 1.0, 1.0, 0.28), maxf(1.6, s * 0.030), true)
				draw_circle(cap_center + Vector2(0, -r * 0.36), r * 0.055, accent_col)
				draw_rect(Rect2(cap_center.x - r * 0.10, cap_center.y - r * 0.22, r * 0.20, r * 0.11), accent_col)
				draw_line(c + Vector2(-r * 0.42, -r * 0.38), c + Vector2(r * 0.52, -r * 0.36), outline, maxf(4.6, s * 0.092), true)
				draw_line(c + Vector2(-r * 0.39, -r * 0.38), c + Vector2(r * 0.49, -r * 0.36), cap_col.lightened(0.08), maxf(2.6, s * 0.052), true)
			"bolt":
				var bolt := PackedVector2Array([
					c + Vector2(r * 0.16, -r * 0.82),
					c + Vector2(-r * 0.58, r * 0.08),
					c + Vector2(-r * 0.04, r * 0.08),
					c + Vector2(-r * 0.22, r * 0.82),
					c + Vector2(r * 0.60, -r * 0.14),
					c + Vector2(r * 0.04, -r * 0.14),
				])
				draw_colored_polygon(bolt, primary)
			"pause":
				var pw := r * 0.36
				var ph := r * 1.32
				for sx_bar: float in [-r * 0.32, r * 0.32]:
					draw_rect(Rect2(c.x + sx_bar - pw * 0.5, c.y - ph * 0.5, pw, ph), primary)
			"home":
				var roof := PackedVector2Array([
					c + Vector2(-r * 0.78, -r * 0.04),
					c + Vector2(0.0, -r * 0.76),
					c + Vector2(r * 0.78, -r * 0.04),
				])
				draw_colored_polygon(roof, primary)
				draw_rect(Rect2(c.x - r * 0.54, c.y - r * 0.06, r * 1.08, r * 0.76), primary)
				draw_rect(Rect2(c.x - r * 0.18, c.y + r * 0.22, r * 0.36, r * 0.48), Color("#16132B"))
			"left":
				draw_polyline(PackedVector2Array([
					c + Vector2(r * 0.28, -r * 0.54),
					c + Vector2(-r * 0.36, 0.0),
					c + Vector2(r * 0.28, r * 0.54),
				]), primary, maxf(3.2, s * 0.17), true)
			"right":
				draw_polyline(PackedVector2Array([
					c + Vector2(-r * 0.28, -r * 0.54),
					c + Vector2(r * 0.36, 0.0),
					c + Vector2(-r * 0.28, r * 0.54),
				]), primary, maxf(3.2, s * 0.17), true)
			"rot_ccw":
				var rad := r * 0.58
				var a_start := -PI * 0.68
				var a_end := PI * 0.88
				draw_arc(c, rad, a_start, a_end, 24, primary, maxf(3.2, s * 0.13), true)
				var tip := c + Vector2(cos(a_start), sin(a_start)) * rad
				var tan_dir := Vector2(sin(a_start), -cos(a_start)).normalized()
				var norm := Vector2(-tan_dir.y, tan_dir.x)
				draw_colored_polygon(PackedVector2Array([
					tip + tan_dir * (r * 0.34),
					tip - tan_dir * (r * 0.18) + norm * (r * 0.30),
					tip - tan_dir * (r * 0.18) - norm * (r * 0.30),
				]), primary)
			"rot_cw":
				var rad2 := r * 0.58
				var b_start := PI * 0.12
				var b_end := PI * 1.68
				draw_arc(c, rad2, b_start, b_end, 24, primary, maxf(3.2, s * 0.13), true)
				var tip2 := c + Vector2(cos(b_end), sin(b_end)) * rad2
				var tan_dir2 := Vector2(-sin(b_end), cos(b_end)).normalized()
				var norm2 := Vector2(-tan_dir2.y, tan_dir2.x)
				draw_colored_polygon(PackedVector2Array([
					tip2 + tan_dir2 * (r * 0.34),
					tip2 - tan_dir2 * (r * 0.18) + norm2 * (r * 0.30),
					tip2 - tan_dir2 * (r * 0.18) - norm2 * (r * 0.30),
				]), primary)
			"close":
				var k := r * 0.50
				var w2 := maxf(3.0, s * 0.17)
				draw_line(c + Vector2(-k, -k), c + Vector2(k, k), primary, w2, true)
				draw_line(c + Vector2(k, -k), c + Vector2(-k, k), primary, w2, true)
			"check":
				draw_polyline(PackedVector2Array([
					c + Vector2(-r * 0.56, r * 0.04),
					c + Vector2(-r * 0.14, r * 0.46),
					c + Vector2(r * 0.60, -r * 0.42),
				]), primary, maxf(3.0, s * 0.18), true)
			"star":
				var pts := PackedVector2Array()
				for i in 10:
					var a := float(i) * TAU / 10.0 - PI * 0.5
					var rr := r * (0.94 if i % 2 == 0 else 0.44)
					pts.append(c + Vector2(cos(a), sin(a)) * rr)
				draw_colored_polygon(pts, primary)
			"swipe":
				draw_line(c + Vector2(-r * 0.72, 0), c + Vector2(r * 0.72, 0), primary, maxf(2.0, s * 0.10), true)
				draw_polyline(PackedVector2Array([
					c + Vector2(-r * 0.42, -r * 0.34),
					c + Vector2(-r * 0.78, 0),
					c + Vector2(-r * 0.42, r * 0.34),
				]), primary, maxf(2.0, s * 0.10), true)
				draw_polyline(PackedVector2Array([
					c + Vector2(r * 0.42, -r * 0.34),
					c + Vector2(r * 0.78, 0),
					c + Vector2(r * 0.42, r * 0.34),
				]), primary, maxf(2.0, s * 0.10), true)
			"magnet":
				draw_arc(c + Vector2(0, -r * 0.08), r * 0.52, 0.0, PI, 20, primary, maxf(3.8, s * 0.25), true)
				draw_line(c + Vector2(-r * 0.52, -r * 0.08), c + Vector2(-r * 0.52, -r * 0.62), primary, maxf(3.8, s * 0.25), false)
				draw_line(c + Vector2(r * 0.52, -r * 0.08), c + Vector2(r * 0.52, -r * 0.62), primary, maxf(3.8, s * 0.25), false)
				draw_rect(Rect2(c.x - r * 0.65, c.y - r * 0.68, r * 0.26, r * 0.28), secondary)
				draw_rect(Rect2(c.x + r * 0.39, c.y - r * 0.68, r * 0.26, r * 0.28), secondary)
			"jetpack":
				for fx: float in [-r * 0.38, r * 0.38]:
					draw_colored_polygon(PackedVector2Array([
						c + Vector2(fx - r * 0.19, r * 0.28),
						c + Vector2(fx, r * 0.94),
						c + Vector2(fx + r * 0.19, r * 0.28),
					]), Color("#FF8E72"))
					draw_colored_polygon(PackedVector2Array([
						c + Vector2(fx - r * 0.10, r * 0.30),
						c + Vector2(fx, r * 0.72),
						c + Vector2(fx + r * 0.10, r * 0.30),
					]), Color("#FFF0B8"))
				draw_rect(Rect2(c.x - r * 0.20, c.y - r * 0.19, r * 0.40, r * 0.20), Color("#D8E0EE"))
				for tx: float in [-r * 0.38, r * 0.38]:
					var tw_rect := r * 0.46
					var th_rect := r * 0.90
					var x0 := c.x + tx - tw_rect * 0.5
					var y0 := c.y - r * 0.60
					draw_rect(Rect2(x0, y0, tw_rect, th_rect), primary)
					draw_circle(Vector2(c.x + tx, y0), tw_rect * 0.5, primary.lightened(0.14))
					draw_line(Vector2(x0 + tw_rect * 0.28, y0 - r * 0.04), Vector2(x0 + tw_rect * 0.28, y0 + th_rect - r * 0.14), Color(1.0, 0.98, 0.94, 0.65), maxf(1.8, s * 0.06), true)
					draw_rect(Rect2(x0 + r * 0.04, y0 + th_rect - r * 0.06, tw_rect - r * 0.08, r * 0.14), Color("#2D2A42"))
			"sneaker":
				var shoe := PackedVector2Array([
					c + Vector2(-r * 0.68, r * 0.28),
					c + Vector2(-r * 0.58, -r * 0.48),
					c + Vector2(-r * 0.06, -r * 0.48),
					c + Vector2(r * 0.12, r * 0.02),
					c + Vector2(r * 0.72, r * 0.14),
					c + Vector2(r * 0.72, r * 0.42),
					c + Vector2(-r * 0.68, r * 0.42),
				])
				draw_colored_polygon(shoe, primary)
				draw_rect(Rect2(c.x - r * 0.68, c.y + r * 0.36, r * 1.40, r * 0.22), secondary)
				draw_line(c + Vector2(-r * 0.22, -r * 0.22), c + Vector2(r * 0.48, -r * 0.50), secondary, maxf(2.0, s * 0.10), true)
			"x2":
				var outer_pts := PackedVector2Array()
				var star_n := 10
				for i in star_n * 2:
					var a := float(i) * TAU / float(star_n * 2) - PI * 0.5
					var rr := r * (1.02 if i % 2 == 0 else 0.84)
					outer_pts.append(c + Vector2(cos(a), sin(a)) * rr)
				draw_colored_polygon(_inset_poly(outer_pts, c, 1.06), outline)
				draw_colored_polygon(outer_pts, primary)
				draw_circle(c, r * 0.66, secondary)
			_:
				draw_circle(c, r * 0.6, primary)

	func _inset_poly(pts: PackedVector2Array, pivot: Vector2, scale_fac: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		out.resize(pts.size())
		for i in pts.size():
			out[i] = pivot + (pts[i] - pivot) * scale_fac
		return out

	func _draw_board_shape(c: Vector2, hw: float, hh: float, angle: float) -> void:
		var pts := PackedVector2Array([
			Vector2(-hw * 0.92, -hh * 0.28),
			Vector2(-hw * 0.72, -hh),
			Vector2(hw * 0.46, -hh),
			Vector2(hw, 0.0),
			Vector2(hw * 0.46, hh),
			Vector2(-hw * 0.72, hh),
			Vector2(-hw * 0.92, hh * 0.28),
		])
		var xform := Transform2D(angle, c)
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		for p in pts:
			outer.append(xform * (p * 1.14))
			inner.append(xform * p)
		draw_circle(xform * Vector2(-hw * 0.98, 0.0), hh * 0.68, Color(accent.r, accent.g, accent.b, 0.42))
		draw_circle(xform * Vector2(-hw * 0.92, 0.0), hh * 0.36, accent)
		var fin_top := PackedVector2Array([
			xform * Vector2(-hw * 0.44, -hh * 0.95),
			xform * Vector2(-hw * 0.78, -hh * 1.62),
			xform * Vector2(-hw * 0.14, -hh * 0.98),
		])
		var fin_bot := PackedVector2Array([
			xform * Vector2(-hw * 0.44, hh * 0.95),
			xform * Vector2(-hw * 0.78, hh * 1.62),
			xform * Vector2(-hw * 0.14, hh * 0.98),
		])
		draw_colored_polygon(fin_top, accent)
		draw_colored_polygon(fin_bot, accent)
		draw_colored_polygon(outer, outline)
		draw_colored_polygon(inner, primary)
		draw_colored_polygon(PackedVector2Array([
			xform * Vector2(-hw * 0.72, -hh * 0.28),
			xform * Vector2(hw * 0.70, -hh * 0.24),
			xform * Vector2(hw * 0.86, 0.0),
			xform * Vector2(hw * 0.70, hh * 0.24),
			xform * Vector2(-hw * 0.72, hh * 0.28),
		]), secondary)


## Luminous golden-hour aurora crest + sleek glass-wing ribbons behind SUNLINE RUSH (zero black cartoon outlines!).
class TitleEmblemBg extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var cx := size.x * 0.5
		var sun_c := Vector2(cx, 56.0)

		# Soft layered sunlit glow halos
		draw_circle(sun_c, 112.0, Color(0.14, 0.08, 0.24, 0.14))
		draw_circle(sun_c, 92.0, Color(1.0, 0.56, 0.44, 0.18))
		draw_circle(sun_c, 72.0, Color(0.97, 0.80, 0.34, 0.28))

		# Crisp luminous rays radiating upward
		var ray_angles := [-158.0, -140.0, -122.0, -106.0, -90.0, -74.0, -58.0, -40.0, -22.0]
		for i in ray_angles.size():
			var a := deg_to_rad(ray_angles[i])
			var dir := Vector2(cos(a), sin(a))
			var perp := Vector2(-dir.y, dir.x)
			var major := (i % 2 == 0)
			var p_tip := sun_c + dir * (96.0 if major else 76.0)
			var half_w := 11.0 if major else 7.0
			draw_colored_polygon(PackedVector2Array([
				sun_c + dir * 26.0 - perp * (half_w + 1.8),
				sun_c + dir * (98.0 if major else 78.0),
				sun_c + dir * 26.0 + perp * (half_w + 1.8),
			]), Color(0.14, 0.08, 0.24, 0.36))
			var col := Color(1.0, 0.58, 0.42, 0.72 if major else 0.56)
			draw_colored_polygon(PackedVector2Array([
				sun_c + dir * 28.0 - perp * half_w,
				p_tip,
				sun_c + dir * 28.0 + perp * half_w,
			]), col)

		# Frosted sunset orb with warm-plum outer contrast rim + sunlit specular arc
		draw_circle(sun_c, 53.0, Color(0.16, 0.09, 0.26, 0.48))
		draw_circle(sun_c, 50.0, Color("#FF7E60"))
		draw_circle(sun_c + Vector2(0, -3), 42.0, Color("#F7CB56"))
		draw_circle(sun_c + Vector2(0, -8), 28.0, Color("#FFF4C2"))
		draw_arc(sun_c, 51.0, PI * 1.05, PI * 1.95, 24, Color(1.0, 0.98, 0.95, 0.84), 2.4, true)

		# Sleek luminous glass-ribbon speed wings flanking RUSH
		var wy := 132.0
		_draw_ribbon_wing(Vector2(cx - 108.0, wy - 4.0), Vector2(22.0, wy - 14.0), -1.0, 18.0, Color(1.0, 0.52, 0.40, 0.94), Color(1.0, 0.96, 0.88, 0.90))
		_draw_ribbon_wing(Vector2(cx - 116.0, wy + 18.0), Vector2(72.0, wy + 12.0), -1.0, 10.0, Color(0.97, 0.80, 0.34, 0.92), Color(1.0, 0.98, 0.92, 0.84))

		_draw_ribbon_wing(Vector2(cx + 108.0, wy - 4.0), Vector2(size.x - 22.0, wy - 14.0), 1.0, 18.0, Color(0.18, 0.90, 0.72, 0.94), Color(0.88, 1.0, 0.97, 0.90))
		_draw_ribbon_wing(Vector2(cx + 116.0, wy + 18.0), Vector2(size.x - 72.0, wy + 12.0), 1.0, 10.0, Color(0.37, 0.92, 0.83, 0.90), Color(1.0, 0.98, 0.94, 0.84))

	func _draw_ribbon_wing(base_pt: Vector2, tip_pt: Vector2, side_sign: float, base_h: float, fill: Color, spec: Color) -> void:
		var skew := side_sign * base_h * 0.52
		var p_top := base_pt + Vector2(skew, -base_h * 0.5)
		var p_bot := base_pt + Vector2(-skew * 0.35, base_h * 0.5)
		var p_mid := (p_top + p_bot) * 0.5
		draw_colored_polygon(PackedVector2Array([p_top, tip_pt, p_bot]), fill)
		draw_colored_polygon(PackedVector2Array([p_top, tip_pt, p_mid]), Color(1.0, 0.99, 0.96, 0.34))
		draw_line(p_top, tip_pt, spec, 1.8, true)


# Node refs & state
var _glass_shader: Shader
var _glass_panels: Array[GlassPanel] = []
var _active_tweens: Dictionary = {}

var _safe_area: MarginContainer
var _top_bar_host: MarginContainer
var _top_bar: Control
var _coins_pill: GlassPanel
var _coins_label: Label
var _keys_label: Label
var _boards_label: Label
var _best_label: Label
var _mute_btn: Button
var _mute_icon: UiIcon
var _settings_btn: Button
var _last_coins_val: int = -1

var _title_layer: Control
var _logo_emblem: Control
var _play_btn: Button
var _goals_dot: PanelContainer
var _goals_dot_label: Label
var _play_pulse_tween: Tween
var _emblem_bob_tween: Tween

var _playing_layer: Control
var _play_score_label: Label
var _play_mult_pill: PanelContainer
var _play_mult_label: Label
var _play_dist_label: Label
var _play_coins_pill: GlassPanel
var _play_coins_label: Label
var _powerup_box: VBoxContainer
var _powerup_pills: Dictionary = {}
var _hoverboard_btn: Button
var _hoverboard_btn_count: Label
var _hoverboard_glow_panel: PanelContainer
var _swipe_hint_pill: GlassPanel
var _swipe_hint_tween: Tween
var _last_run_coins: int = 0

var _showroom_layer: Control
var _showroom_drawer: GlassPanel
var _tab_runners_btn: Button
var _tab_boards_btn: Button
var _showroom_cards_box: HBoxContainer
var _showroom_cta_btn: Button
var _showroom_tab: String = "runners"

var _upgrades_modal: Control
var _upgrades_coins_label: Label
var _upgrades_list: VBoxContainer
var _hoverboard_pack_owned: Label
var _hoverboard_pack_btn: Button

var _missions_modal: Control
var _missions_coins_label: Label
var _stat_best: Label
var _stat_shifts: Label
var _stat_skins: Label
var _missions_list: VBoxContainer

var _settings_modal: Control
var _master_slider: HSlider
var _master_val: Label
var _sfx_slider: HSlider
var _sfx_val: Label
var _music_slider: HSlider
var _music_val: Label
var _quality_btns: Dictionary = {}
var _sound_toggle_btn: Button
var _haptics_toggle_btn: Button
var _shake_toggle_btn: Button
var _reset_btn: Button
var _reset_confirm_row: HBoxContainer
var _suppress_slider_signal: bool = false

var _pause_modal: Control

var _game_over_modal: Control
var _go_best_badge: PanelContainer
var _go_reason_label: Label
var _go_score_label: Label
var _go_coins_label: Label
var _go_dist_label: Label
var _go_third_title: Label
var _go_third_val: Label
var _go_revive_btn: Button

var _popup_layer: Control
var _combo_pill: PanelContainer
var _combo_label: Label
var _toast_pill: GlassPanel
var _toast_label: Label

var _font_display: FontFile
var _font_semi: FontVariation
var _font_bold: FontVariation
var _font_black: FontVariation


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_glass_shader = load(GLASS_SHADER_PATH) as Shader
	_font_display = load("res://assets/fonts/LilitaOne.ttf") as FontFile
	var rubik := load("res://assets/fonts/Rubik.ttf") as FontFile
	var ts := TextServerManager.get_primary_interface()
	_font_semi = FontVariation.new()
	_font_semi.base_font = rubik
	_font_semi.variation_opentype = {ts.name_to_tag("wght"): 600.0}
	_font_bold = FontVariation.new()
	_font_bold.base_font = rubik
	_font_bold.variation_opentype = {ts.name_to_tag("wght"): 700.0}
	_font_black = FontVariation.new()
	_font_black.base_font = rubik
	_font_black.variation_opentype = {ts.name_to_tag("wght"): 800.0}

	_build_root_layout()
	_connect_signals()
	_apply_display_safe_area()
	get_viewport().size_changed.connect(_apply_display_safe_area)

	_last_coins_val = SaveStore.get_coins()
	_refresh_resources()
	_refresh_showroom()
	_refresh_upgrades()
	_refresh_missions()
	_refresh_settings()
	_apply_glass_quality(str(SaveStore.get_setting("quality", "HIGH")), false)
	_apply_screen(GameState.current_screen, false)


func _exit_tree() -> void:
	_stop_play_pulse()
	for tw: Variant in _active_tweens.values():
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
	_active_tweens.clear()


func _connect_signals() -> void:
	GameState.screen_changed.connect(_on_screen_changed)
	GameState.preview_skin_changed.connect(_on_preview_skin_changed)
	GameState.preview_board_changed.connect(_on_preview_board_changed)
	GameState.quality_changed.connect(_on_quality_changed)
	GameState.toast_requested.connect(_on_toast_requested)
	GameState.run_stats_changed.connect(_on_run_stats_changed)
	GameState.powerup_changed.connect(_on_powerup_changed)
	GameState.near_miss_triggered.connect(_on_near_miss_triggered)
	GameState.game_over_triggered.connect(_on_game_over_triggered)
	SaveStore.changed.connect(_on_save_changed)


func _apply_display_safe_area() -> void:
	if _safe_area == null:
		return
	var top := SAFE_TOP_MIN
	var bottom := SAFE_BOTTOM_MIN
	var side := SAFE_SIDE_MIN
	var safe := DisplayServer.get_display_safe_area()
	var win_sz := DisplayServer.window_get_size()
	if OS.has_feature("mobile") and win_sz.y > 0 and safe.size.y > 0:
		var scale_y := 1280.0 / float(win_sz.y)
		top = maxi(SAFE_TOP_MIN, clampi(int(safe.position.y * scale_y), 0, 110) + 8)
		bottom = maxi(SAFE_BOTTOM_MIN, clampi(int((win_sz.y - safe.end.y) * scale_y), 0, 96) + 8)
	_safe_area.add_theme_constant_override("margin_top", top)
	_safe_area.add_theme_constant_override("margin_bottom", bottom)
	_safe_area.add_theme_constant_override("margin_left", side)
	_safe_area.add_theme_constant_override("margin_right", side)
	if _top_bar_host != null:
		_top_bar_host.offset_left = side
		_top_bar_host.offset_right = -side
		_top_bar_host.offset_top = top
		_top_bar_host.offset_bottom = top + 62
	if _toast_pill != null:
		_toast_pill.offset_top = top + 74
		_toast_pill.offset_bottom = top + 124


func _build_root_layout() -> void:
	# Single shared viewport copy for ALL Liquid Glass panels (zero per-card BackBufferCopy!)
	var bbc := BackBufferCopy.new()
	bbc.name = "GlassBackBuffer"
	bbc.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	add_child(bbc)

	_safe_area = MarginContainer.new()
	_safe_area.name = "SafeArea"
	_safe_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_safe_area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_safe_area)

	var layers := Control.new()
	layers.name = "Layers"
	layers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layers.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layers.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_safe_area.add_child(layers)

	_title_layer = _build_title_overlay()
	layers.add_child(_title_layer)

	_playing_layer = _build_playing_hud()
	layers.add_child(_playing_layer)

	_showroom_layer = _build_showroom_drawer()
	layers.add_child(_showroom_layer)

	# Top resource bar visible on TITLE & SHOWROOM
	_top_bar = _build_top_bar()
	_top_bar_host = MarginContainer.new()
	_top_bar_host.name = "TopBarHost"
	_top_bar_host.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_top_bar_host.offset_left = SAFE_SIDE_MIN
	_top_bar_host.offset_right = -SAFE_SIDE_MIN
	_top_bar_host.offset_top = SAFE_TOP_MIN
	_top_bar_host.offset_bottom = SAFE_TOP_MIN + 62
	_top_bar_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_top_bar_host.add_child(_top_bar)
	add_child(_top_bar_host)

	# Floating popups above HUD, below modals (single reusable pill -> zero overlap!)
	_popup_layer = Control.new()
	_popup_layer.name = "FloatingPopups"
	_popup_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_popup_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_popup_layer)

	var combo_cc := CenterContainer.new()
	combo_cc.anchor_left = 0.0
	combo_cc.anchor_right = 1.0
	combo_cc.anchor_top = 0.0
	combo_cc.anchor_bottom = 0.0
	combo_cc.offset_top = 216
	combo_cc.offset_bottom = 272
	combo_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup_layer.add_child(combo_cc)

	_combo_pill = PanelContainer.new()
	_combo_pill.name = "NearMissComboPill"
	_combo_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_combo_pill.visible = false
	_combo_pill.modulate.a = 0.0
	_combo_pill.add_theme_stylebox_override("panel", _make_pill_box(Color(0.086, 0.075, 0.169, 0.84), C_AQUA, 999, 2, 22, 8))
	_combo_label = _make_label("", 22, C_AQUA, "DisplayLabel")
	_combo_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_combo_pill.add_child(_combo_label)
	combo_cc.add_child(_combo_pill)

	# Frosted Liquid Glass Modals (strictly above TopBarHost)
	_upgrades_modal = _build_upgrades_modal()
	add_child(_upgrades_modal)
	_missions_modal = _build_missions_modal()
	add_child(_missions_modal)
	_settings_modal = _build_settings_modal()
	add_child(_settings_modal)
	_pause_modal = _build_pause_modal()
	add_child(_pause_modal)
	_game_over_modal = _build_game_over_modal()
	add_child(_game_over_modal)

	# Toast notification pill floats cleanly above EVERYTHING
	_toast_pill = _build_toast_pill()
	add_child(_toast_pill)


func _make_glass(preset: Dictionary, pl: float = 16.0, pt: float = 12.0, pr: float = 16.0, pb: float = 12.0) -> GlassPanel:
	var gp := GlassPanel.new(_glass_shader, preset, pl, pt, pr, pb)
	_glass_panels.append(gp)
	return gp


func _apply_glass_quality(q_name: String, calm_mode: bool) -> void:
	for i in range(_glass_panels.size() - 1, -1, -1):
		var gp := _glass_panels[i]
		if not is_instance_valid(gp):
			_glass_panels.remove_at(i)
			continue
		gp.apply_quality(q_name, calm_mode)


# ==============================================================================
# MOTION ENGINE (TweenFX-inspired, container-safe offset_transform_*)
# ==============================================================================
func _kill_tween(node: Object, key: String) -> void:
	if node == null:
		return
	var k := "%d:%s" % [node.get_instance_id(), key]
	if _active_tweens.has(k):
		var prev: Variant = _active_tweens[k]
		if prev is Tween and (prev as Tween).is_valid():
			(prev as Tween).kill()
		_active_tweens.erase(k)


func _track_tween(node: Node, key: String, tw: Tween) -> Tween:
	var k := "%d:%s" % [node.get_instance_id(), key]
	_active_tweens[k] = tw
	tw.finished.connect(func() -> void:
		if _active_tweens.get(k) == tw:
			_active_tweens.erase(k)
	, CONNECT_ONE_SHOT)
	return tw


func _attach_juicy(btn: BaseButton, sfx: String = "click", glass_ref: GlassPanel = null) -> void:
	btn.pivot_offset_ratio = Vector2(0.5, 0.5)
	btn.offset_transform_enabled = true
	btn.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	btn.button_down.connect(func() -> void:
		if btn.disabled:
			return
		_kill_tween(btn, "press")
		var tw := btn.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "offset_transform_scale", Vector2(0.94, 0.94), 0.07)
		_track_tween(btn, "press", tw)
		if glass_ref != null:
			glass_ref.set_interaction_energy(1.0)
	)
	btn.button_up.connect(func() -> void:
		if btn.disabled:
			return
		_kill_tween(btn, "press")
		var tw := btn.create_tween()
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "offset_transform_scale", Vector2(1.05, 1.05), 0.14)
		tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "offset_transform_scale", Vector2.ONE, 0.12)
		_track_tween(btn, "press", tw)
		if glass_ref != null:
			glass_ref.set_interaction_energy(0.0)
	)
	btn.mouse_entered.connect(func() -> void:
		if btn.disabled:
			return
		_kill_tween(btn, "press")
		var tw := btn.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "offset_transform_scale", Vector2(1.03, 1.03), 0.12)
		_track_tween(btn, "press", tw)
		if glass_ref != null:
			glass_ref.set_interaction_energy(0.45)
	)
	btn.mouse_exited.connect(func() -> void:
		if btn.disabled:
			return
		_kill_tween(btn, "press")
		var tw := btn.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "offset_transform_scale", Vector2.ONE, 0.12)
		_track_tween(btn, "press", tw)
		if glass_ref != null:
			glass_ref.set_interaction_energy(0.0)
	)
	if sfx != "":
		btn.pressed.connect(func() -> void:
			if btn.disabled:
				return
			AudioBus.start_music()
			AudioBus.play(sfx)
		)


func _pop_in(node: Control, from_scale: Vector2 = Vector2(0.88, 0.88), y_offset: float = 26.0, duration: float = 0.24) -> void:
	_kill_tween(node, "pop")
	node.offset_transform_enabled = true
	node.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	node.offset_transform_scale = from_scale
	node.offset_transform_position = Vector2(0.0, y_offset)
	node.modulate.a = 0.0
	var tw := create_tween().set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "offset_transform_scale", Vector2.ONE, duration)
	tw.tween_property(node, "offset_transform_position", Vector2.ZERO, duration)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate:a", 1.0, minf(0.18, duration * 0.78))
	_track_tween(node, "pop", tw)
	if node is GlassPanel:
		(node as GlassPanel).trigger_sheen(0.85)


func _stagger_children(container: Container, delay_step: float = 0.045) -> void:
	var n := container.get_child_count()
	for i in n:
		var child := container.get_child(i) as Control
		if child == null:
			continue
		_kill_tween(child, "stagger")
		child.offset_transform_enabled = true
		child.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
		child.offset_transform_scale = Vector2(0.90, 0.90)
		child.offset_transform_position = Vector2(0.0, 20.0)
		child.modulate.a = 0.0
		var wait_s := minf(float(i) * delay_step, 0.27)
		var tw := create_tween()
		if wait_s > 0.001:
			tw.tween_interval(wait_s)
		tw.set_parallel(true)
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(child, "offset_transform_scale", Vector2.ONE, 0.22)
		tw.tween_property(child, "offset_transform_position", Vector2.ZERO, 0.22)
		tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(child, "modulate:a", 1.0, 0.16)
		_track_tween(child, "stagger", tw)


func _pop_counter(ctrl: Control) -> void:
	if ctrl == null:
		return
	_kill_tween(ctrl, "coin_pop")
	ctrl.offset_transform_enabled = true
	ctrl.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "offset_transform_scale", Vector2(1.18, 1.18), 0.06)
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "offset_transform_scale", Vector2.ONE, 0.14)
	_track_tween(ctrl, "coin_pop", tw)


func _headshake_control(ctrl: Control) -> void:
	_kill_tween(ctrl, "shake")
	ctrl.offset_transform_enabled = true
	ctrl.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var ang := deg_to_rad(5.0)
	tw.tween_property(ctrl, "offset_transform_rotation", -ang, 0.045)
	tw.tween_property(ctrl, "offset_transform_rotation", ang, 0.055)
	tw.tween_property(ctrl, "offset_transform_rotation", -ang * 0.7, 0.05)
	tw.tween_property(ctrl, "offset_transform_rotation", ang * 0.7, 0.05)
	tw.tween_property(ctrl, "offset_transform_rotation", -ang * 0.35, 0.045)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(ctrl, "offset_transform_rotation", 0.0, 0.055)
	_track_tween(ctrl, "shake", tw)


func _make_pill_box(bg: Color, border: Color, radius: int = 999, border_w: int = 1, pad_h: int = 12, pad_v: int = 5) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 16
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.anti_aliasing = true
	return sb


func _make_label(
	text: String,
	font_size: int = 20,
	color: Color = C_ICE,
	variation: String = "",
	outline: int = 0
) -> Label:
	var lbl := Label.new()
	lbl.text = text
	if variation != "":
		lbl.theme_type_variation = variation
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if outline > 0:
		lbl.add_theme_color_override("font_outline_color", C_OUTLINE_SOFT)
		lbl.add_theme_constant_override("outline_size", outline)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _make_glass_icon_btn(icon_kind: String, size_px: float, ic_col: Color, ic_sec: Color, node_name: String, sfx: String = "tab") -> Button:
	var btn := Button.new()
	btn.name = node_name
	btn.custom_minimum_size = Vector2(size_px, size_px)
	btn.flat = true
	var empty := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", empty)
	btn.add_theme_stylebox_override("hover", empty)
	btn.add_theme_stylebox_override("pressed", empty)
	btn.add_theme_stylebox_override("disabled", empty)
	btn.add_theme_stylebox_override("focus", _make_pill_box(Color(0, 0, 0, 0), C_SUN_ICE, 999, 2, 0, 0))

	var gp := _make_glass(PRESET_SECONDARY, 0, 0, 0, 0)
	gp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic := UiIcon.new(icon_kind, Vector2(size_px * 0.48, size_px * 0.48), ic_col, ic_sec)
	cc.add_child(ic)
	gp.set_content(cc)
	btn.add_child(gp)
	btn.set_meta("icon_node", ic)
	btn.set_meta("glass_node", gp)
	_attach_juicy(btn, sfx, gp)
	return btn


# ==============================================================================
# 1. TOP RESOURCE BAR (TITLE & SHOWROOM)
# ==============================================================================
func _build_top_bar() -> Control:
	var row := HBoxContainer.new()
	row.name = "TopResourceBar"
	row.add_theme_constant_override("separation", 8)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_coins_pill = _make_resource_pill("coin", C_GOLD_COIN, Color("#FFF4B8"), C_CORAL, 128)
	_coins_label = _coins_pill.get_meta("val_label") as Label
	row.add_child(_coins_pill)

	var key_pill := _make_resource_pill("key", C_AQUA, C_ICE, C_AQUA, 84)
	_keys_label = key_pill.get_meta("val_label") as Label
	row.add_child(key_pill)

	var board_pill := _make_resource_pill("board", C_CORAL, C_ICE, C_AQUA, 86)
	_boards_label = board_pill.get_meta("val_label") as Label
	row.add_child(board_pill)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(sp)

	var best_pill := _make_glass(PRESET_PILL, 14, 6, 14, 6)
	best_pill.custom_minimum_size = Vector2(106, 54)
	var bh := HBoxContainer.new()
	bh.add_theme_constant_override("separation", 6)
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bh.add_child(UiIcon.new("trophy", Vector2(22, 22), C_GOLD, C_ICE))
	_best_label = _make_label("0", 19, C_GOLD, "MetricLabel")
	bh.add_child(_best_label)
	best_pill.set_content(bh)
	row.add_child(best_pill)

	_mute_btn = _make_glass_icon_btn("speaker_on", 54.0, C_ICE, C_AQUA, "MuteButton", "")
	_mute_btn.tooltip_text = "Toggle Sound"
	_mute_icon = _mute_btn.get_meta("icon_node") as UiIcon
	_mute_btn.pressed.connect(_on_toggle_mute)
	row.add_child(_mute_btn)

	_settings_btn = _make_glass_icon_btn("gear", 54.0, C_GOLD, C_ICE, "SettingsButton", "tab")
	_settings_btn.tooltip_text = "Settings"
	_settings_btn.pressed.connect(func() -> void: GameState.go_to(GameState.Screen.SETTINGS))
	row.add_child(_settings_btn)

	return row


func _make_resource_pill(icon_kind: String, c1: Color, c2: Color, c3: Color, min_w: int) -> GlassPanel:
	var pill := _make_glass(PRESET_PILL, 13, 6, 14, 6)
	pill.custom_minimum_size = Vector2(min_w, 54)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 7)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(UiIcon.new(icon_kind, Vector2(25, 25), c1, c2, c3))
	var val := _make_label("0", 20, C_ICE, "MetricLabel")
	h.add_child(val)
	pill.set_content(h)
	pill.set_meta("val_label", val)
	return pill


# ==============================================================================
# 2. TITLE OVERLAY
# ==============================================================================
func _build_title_overlay() -> Control:
	var root := Control.new()
	root.name = "TitleOverlay"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	_logo_emblem = Control.new()
	_logo_emblem.name = "LogoEmblem"
	_logo_emblem.anchor_left = 0.5
	_logo_emblem.anchor_right = 0.5
	_logo_emblem.anchor_top = 0.0
	_logo_emblem.anchor_bottom = 0.0
	_logo_emblem.offset_left = -310
	_logo_emblem.offset_right = 310
	_logo_emblem.offset_top = 84
	_logo_emblem.offset_bottom = 282
	_logo_emblem.pivot_offset = Vector2(310, 99)
	_logo_emblem.rotation = deg_to_rad(-2.2)
	_logo_emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_logo_emblem)

	var emblem_bg := TitleEmblemBg.new()
	emblem_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_logo_emblem.add_child(emblem_bg)

	# SUNLINE (soft sunlit depth drop + crisp ice-cream display face!)
	var sunline_sh := Label.new()
	sunline_sh.text = "SUNLINE"
	sunline_sh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sunline_sh.position = Vector2(0, 30)
	sunline_sh.size = Vector2(620, 92)
	sunline_sh.add_theme_font_override("font", _font_display)
	sunline_sh.add_theme_font_size_override("font_size", 86)
	sunline_sh.add_theme_color_override("font_color", Color(0.14, 0.08, 0.24, 0.52))
	sunline_sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_emblem.add_child(sunline_sh)

	var sunline_fg := Label.new()
	sunline_fg.text = "SUNLINE"
	sunline_fg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sunline_fg.position = Vector2(0, 22)
	sunline_fg.size = Vector2(620, 92)
	sunline_fg.add_theme_font_override("font", _font_display)
	sunline_fg.add_theme_font_size_override("font_size", 86)
	sunline_fg.add_theme_color_override("font_color", C_ICE)
	sunline_fg.add_theme_color_override("font_outline_color", Color(0.114, 0.071, 0.200, 0.80))
	sunline_fg.add_theme_constant_override("outline_size", 7)
	sunline_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_emblem.add_child(sunline_fg)

	# RUSH (champagne gold luminous display!)
	var rush_sh := Label.new()
	rush_sh.text = "RUSH"
	rush_sh.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rush_sh.position = Vector2(0, 102)
	rush_sh.size = Vector2(620, 82)
	rush_sh.add_theme_font_override("font", _font_display)
	rush_sh.add_theme_font_size_override("font_size", 76)
	rush_sh.add_theme_color_override("font_color", Color(0.55, 0.24, 0.14, 0.68))
	rush_sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_emblem.add_child(rush_sh)

	var rush_fg := Label.new()
	rush_fg.text = "RUSH"
	rush_fg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rush_fg.position = Vector2(0, 94)
	rush_fg.size = Vector2(620, 82)
	rush_fg.add_theme_font_override("font", _font_display)
	rush_fg.add_theme_font_size_override("font_size", 76)
	rush_fg.add_theme_color_override("font_color", C_GOLD)
	rush_fg.add_theme_color_override("font_outline_color", Color(0.114, 0.071, 0.200, 0.78))
	rush_fg.add_theme_constant_override("outline_size", 6)
	rush_fg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_logo_emblem.add_child(rush_fg)

	# Bottom CTA Stack (center 3D hero & skyline completely unobstructed!)
	var stack := VBoxContainer.new()
	stack.name = "BottomCtaStack"
	stack.anchor_left = 0.0
	stack.anchor_right = 1.0
	stack.anchor_top = 1.0
	stack.anchor_bottom = 1.0
	stack.offset_top = -270
	stack.offset_bottom = 0
	stack.add_theme_constant_override("separation", 14)
	stack.alignment = BoxContainer.ALIGNMENT_END
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(stack)

	# Translucent frosted tagline pill
	var tag_cc := CenterContainer.new()
	tag_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag_pill := _make_glass(PRESET_PILL, 18, 6, 18, 6)
	tag_pill.set_accent_rim(C_GOLD, 0.30)
	var tag_lbl := _make_label("GOLDEN-HOUR EXPRESS", 13, C_GOLD, "MetricLabel")
	tag_pill.set_content(tag_lbl)
	tag_cc.add_child(tag_pill)
	stack.add_child(tag_cc)

	# Primary PLAY capsule pill (999px radius + Electric Aqua-Mint glow + animated sheen!)
	var play_cc := CenterContainer.new()
	play_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_btn = Button.new()
	_play_btn.name = "PlayButton"
	_play_btn.theme_type_variation = "PlayButton"
	_play_btn.custom_minimum_size = Vector2(348, 86)
	_play_btn.add_child(CapsuleSheen.new(3.6, 0.34))

	var play_row := HBoxContainer.new()
	play_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	play_row.offset_bottom = -3
	play_row.alignment = BoxContainer.ALIGNMENT_CENTER
	play_row.add_theme_constant_override("separation", 12)
	play_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_row.add_child(UiIcon.new("play", Vector2(34, 34), C_OBSIDIAN))
	var play_lbl := Label.new()
	play_lbl.text = "PLAY"
	play_lbl.add_theme_font_override("font", _font_display)
	play_lbl.add_theme_font_size_override("font_size", 42)
	play_lbl.add_theme_color_override("font_color", C_OBSIDIAN)
	play_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_row.add_child(play_lbl)
	_play_btn.add_child(play_row)

	_attach_juicy(_play_btn, "launch")
	_play_btn.pressed.connect(func() -> void: GameState.request_action("start"))
	play_cc.add_child(_play_btn)
	stack.add_child(play_cc)

	# Frosted Liquid Glass 3-tile dock shell
	var dock_cc := CenterContainer.new()
	dock_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dock_shell := _make_glass(PRESET_DOCK, 14, 12, 14, 12)
	var dock := HBoxContainer.new()
	dock.name = "UtilityDock"
	dock.alignment = BoxContainer.ALIGNMENT_CENTER
	dock.add_theme_constant_override("separation", 12)
	dock.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var crew_btn := _make_dock_tile("CREW", "crew", "DockCyanButton", C_OBSIDIAN)
	crew_btn.name = "CrewButton"
	crew_btn.pressed.connect(func() -> void:
		_showroom_tab = "runners"
		GameState.go_to(GameState.Screen.SHOWROOM)
	)
	dock.add_child(crew_btn)

	var gear_btn := _make_dock_tile("GEAR", "bolt", "DockCoralButton", C_PLUM)
	gear_btn.name = "GearButton"
	gear_btn.pressed.connect(func() -> void: GameState.go_to(GameState.Screen.UPGRADES))
	dock.add_child(gear_btn)

	var goals_btn := _make_dock_tile("GOALS", "trophy", "DockGoldButton", C_PLUM_GOLD)
	goals_btn.name = "GoalsButton"
	goals_btn.pressed.connect(func() -> void: GameState.go_to(GameState.Screen.MISSIONS))
	_goals_dot = PanelContainer.new()
	_goals_dot.name = "GoalsBadge"
	_goals_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goals_dot.anchor_left = 1.0
	_goals_dot.anchor_right = 1.0
	_goals_dot.anchor_top = 0.0
	_goals_dot.anchor_bottom = 0.0
	_goals_dot.offset_left = -26
	_goals_dot.offset_right = 2
	_goals_dot.offset_top = -5
	_goals_dot.offset_bottom = 23
	var dot_sb := _make_pill_box(C_ROSE, C_SUN_ICE, 999, 2, 0, 0)
	_goals_dot.add_theme_stylebox_override("panel", dot_sb)
	_goals_dot_label = _make_label("1", 14, C_ICE, "MetricLabel")
	_goals_dot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goals_dot_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_goals_dot.add_child(_goals_dot_label)
	goals_btn.add_child(_goals_dot)
	dock.add_child(goals_btn)

	dock_shell.set_content(dock)
	dock_cc.add_child(dock_shell)
	stack.add_child(dock_cc)

	return root


func _make_dock_tile(label_text: String, icon_kind: String, variation: String, ink: Color) -> Button:
	var btn := Button.new()
	btn.theme_type_variation = variation
	btn.custom_minimum_size = Vector2(182, 78)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_top = 4
	box.offset_bottom = -6
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ic_cc := CenterContainer.new()
	ic_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic_cc.add_child(UiIcon.new(icon_kind, Vector2(28, 28), ink, C_ICE))
	box.add_child(ic_cc)
	var lbl := Label.new()
	lbl.text = label_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", _font_display)
	lbl.add_theme_font_size_override("font_size", 21)
	lbl.add_theme_color_override("font_color", ink)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(lbl)
	btn.add_child(box)
	_attach_juicy(btn, "tab")
	return btn


func _start_play_pulse() -> void:
	_stop_play_pulse()
	if _play_btn != null:
		_play_pulse_tween = create_tween().set_loops()
		_play_pulse_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_play_pulse_tween.tween_property(_play_btn, "offset_transform_scale", Vector2(1.035, 1.035), 0.90)
		_play_pulse_tween.tween_property(_play_btn, "offset_transform_scale", Vector2.ONE, 0.90)
	if _logo_emblem != null:
		_logo_emblem.offset_transform_enabled = true
		_emblem_bob_tween = create_tween().set_loops()
		_emblem_bob_tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_emblem_bob_tween.tween_property(_logo_emblem, "offset_transform_position", Vector2(0.0, -5.0), 1.30)
		_emblem_bob_tween.tween_property(_logo_emblem, "offset_transform_position", Vector2(0.0, 3.0), 1.30)


func _stop_play_pulse() -> void:
	if _play_pulse_tween != null and _play_pulse_tween.is_valid():
		_play_pulse_tween.kill()
	_play_pulse_tween = null
	if _play_btn != null:
		_play_btn.offset_transform_scale = Vector2.ONE
	if _emblem_bob_tween != null and _emblem_bob_tween.is_valid():
		_emblem_bob_tween.kill()
	_emblem_bob_tween = null
	if _logo_emblem != null:
		_logo_emblem.offset_transform_position = Vector2.ZERO


# ==============================================================================
# 3. LIVE PLAYING HUD (SWIPE-ONLY GAMEPLAY)
# ==============================================================================
func _build_playing_hud() -> Control:
	var root := Control.new()
	root.name = "PlayingHud"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Top Minimalist Glass Bar: Pause | Score + xN + Distance | Coins
	var top := HBoxContainer.new()
	top.name = "PlayingTopBar"
	top.anchor_left = 0.0
	top.anchor_right = 1.0
	top.offset_top = 0
	top.offset_bottom = 66
	top.add_theme_constant_override("separation", 10)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top)

	var pause_btn := _make_glass_icon_btn("pause", 58.0, C_ICE, C_AQUA, "PauseButton", "tab")
	pause_btn.tooltip_text = "Pause"
	pause_btn.pressed.connect(func() -> void: GameState.request_action("pause"))
	top.add_child(pause_btn)

	var sp_l := Control.new()
	sp_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp_l)

	# Score + Multiplier + Distance pill
	var score_pill := _make_glass(PRESET_PILL, 18, 6, 18, 6)
	score_pill.name = "ScorePill"
	score_pill.custom_minimum_size = Vector2(216, 60)
	var score_row := HBoxContainer.new()
	score_row.alignment = BoxContainer.ALIGNMENT_CENTER
	score_row.add_theme_constant_override("separation", 10)
	score_row.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var score_vb := VBoxContainer.new()
	score_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	score_vb.add_theme_constant_override("separation", -3)
	score_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_score_label = _make_label("00000", 26, C_ICE, "DisplayLabel")
	_play_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_vb.add_child(_play_score_label)
	_play_dist_label = _make_label("0 m", 12, C_MIST, "MutedLabel")
	_play_dist_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_vb.add_child(_play_dist_label)
	score_row.add_child(score_vb)

	_play_mult_pill = PanelContainer.new()
	_play_mult_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_mult_pill.add_theme_stylebox_override("panel", _make_pill_box(C_GOLD, Color("#FFF0B8"), 999, 1, 10, 3))
	_play_mult_label = _make_label("x1", 17, C_PLUM_GOLD, "MetricLabel")
	_play_mult_pill.add_child(_play_mult_label)
	score_row.add_child(_play_mult_pill)

	score_pill.set_content(score_row)
	top.add_child(score_pill)

	var sp_r := Control.new()
	sp_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(sp_r)

	_play_coins_pill = _make_glass(PRESET_PILL, 14, 6, 16, 6)
	_play_coins_pill.name = "RunCoinsPill"
	_play_coins_pill.custom_minimum_size = Vector2(114, 58)
	var ch := HBoxContainer.new()
	ch.alignment = BoxContainer.ALIGNMENT_CENTER
	ch.add_theme_constant_override("separation", 7)
	ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch.add_child(UiIcon.new("coin", Vector2(24, 24), C_GOLD_COIN, Color("#FFF4B8")))
	_play_coins_label = _make_label("0", 22, C_GOLD, "MetricLabel")
	ch.add_child(_play_coins_label)
	_play_coins_pill.set_content(ch)
	top.add_child(_play_coins_pill)

	# Left-edge Active Power-Up Timer Pills
	_powerup_box = VBoxContainer.new()
	_powerup_box.name = "ActivePowerUps"
	_powerup_box.anchor_left = 0.0
	_powerup_box.anchor_top = 0.0
	_powerup_box.offset_top = 86
	_powerup_box.offset_right = 196
	_powerup_box.add_theme_constant_override("separation", 8)
	_powerup_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_powerup_box)

	var pu_defs := [
		{"id": "magnet", "label": "MAGNET", "icon": "magnet", "col": C_CORAL},
		{"id": "jetpack", "label": "JETPACK", "icon": "jetpack", "col": C_GOLD},
		{"id": "sneakers", "label": "SNEAKERS", "icon": "sneaker", "col": C_MINT},
		{"id": "double_x", "label": "2X SCORE", "icon": "x2", "col": C_VIOLET_SOFT},
		{"id": "hoverboard", "label": "SHIELD", "icon": "shield", "col": C_AQUA},
	]
	_powerup_pills.clear()
	for d: Dictionary in pu_defs:
		var pid := str(d["id"])
		var col := d["col"] as Color
		var gp := _make_glass(PRESET_PILL, 10, 5, 12, 5)
		gp.custom_minimum_size = Vector2(164, 42)
		gp.set_accent_rim(col, 0.45)
		gp.visible = false
		var pr := HBoxContainer.new()
		pr.add_theme_constant_override("separation", 8)
		pr.alignment = BoxContainer.ALIGNMENT_BEGIN
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := UiIcon.new(str(d["icon"]), Vector2(22, 22), col, C_ICE)
		pr.add_child(ic)
		var bar_vb := VBoxContainer.new()
		bar_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		bar_vb.add_theme_constant_override("separation", 2)
		bar_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var lbl := _make_label(str(d["label"]), 11, C_ICE, "MetricLabel")
		bar_vb.add_child(lbl)
		var pb := ProgressBar.new()
		pb.min_value = 0.0
		pb.max_value = 1.0
		pb.value = 1.0
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(96, 8)
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill_sb := _make_pill_box(col, col.lightened(0.28), 999, 0, 0, 0)
		pb.add_theme_stylebox_override("fill", fill_sb)
		bar_vb.add_child(pb)
		pr.add_child(bar_vb)
		gp.set_content(pr)
		_powerup_box.add_child(gp)
		_powerup_pills[pid] = {"panel": gp, "bar": pb, "pulsing": false}

	# Bottom-right subtle Hoverboard activation pill (tap OR double-tap anywhere!)
	_hoverboard_btn = Button.new()
	_hoverboard_btn.name = "HoverboardButton"
	_hoverboard_btn.anchor_left = 1.0
	_hoverboard_btn.anchor_right = 1.0
	_hoverboard_btn.anchor_top = 1.0
	_hoverboard_btn.anchor_bottom = 1.0
	_hoverboard_btn.offset_left = -74
	_hoverboard_btn.offset_right = -2
	_hoverboard_btn.offset_top = -78
	_hoverboard_btn.offset_bottom = -6
	_hoverboard_btn.flat = true
	var empty := StyleBoxEmpty.new()
	_hoverboard_btn.add_theme_stylebox_override("normal", empty)
	_hoverboard_btn.add_theme_stylebox_override("hover", empty)
	_hoverboard_btn.add_theme_stylebox_override("pressed", empty)
	_hoverboard_btn.add_theme_stylebox_override("focus", _make_pill_box(Color(0, 0, 0, 0), C_AQUA, 999, 2, 0, 0))
	var hb_gp := _make_glass(PRESET_SECONDARY, 0, 0, 0, 0)
	hb_gp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb_gp.set_accent_rim(C_AQUA, 0.42)
	var hb_cc := CenterContainer.new()
	hb_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb_cc.add_child(UiIcon.new("board", Vector2(40, 32), C_CORAL, C_ICE, C_AQUA))
	hb_gp.set_content(hb_cc)
	_hoverboard_btn.add_child(hb_gp)

	_hoverboard_glow_panel = PanelContainer.new()
	_hoverboard_glow_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hoverboard_glow_panel.anchor_left = 1.0
	_hoverboard_glow_panel.anchor_right = 1.0
	_hoverboard_glow_panel.anchor_top = 0.0
	_hoverboard_glow_panel.anchor_bottom = 0.0
	_hoverboard_glow_panel.offset_left = -24
	_hoverboard_glow_panel.offset_right = 4
	_hoverboard_glow_panel.offset_top = -6
	_hoverboard_glow_panel.offset_bottom = 22
	_hoverboard_glow_panel.add_theme_stylebox_override("panel", _make_pill_box(C_AQUA, Color("#16132B"), 999, 2, 0, 0))
	_hoverboard_btn_count = _make_label("3", 13, C_OBSIDIAN, "MetricLabel")
	_hoverboard_btn_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hoverboard_btn_count.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_hoverboard_glow_panel.add_child(_hoverboard_btn_count)
	_hoverboard_btn.add_child(_hoverboard_glow_panel)

	_attach_juicy(_hoverboard_btn, "click", hb_gp)
	_hoverboard_btn.pressed.connect(func() -> void: GameState.request_action("hoverboard"))
	root.add_child(_hoverboard_btn)

	# Subtle fading swipe-only hint at start of run (holds 1.6s, fades 0.9s, then hidden!)
	_swipe_hint_pill = _make_glass(PRESET_PILL, 20, 9, 20, 9)
	_swipe_hint_pill.name = "SwipeHintPill"
	_swipe_hint_pill.anchor_left = 0.5
	_swipe_hint_pill.anchor_right = 0.5
	_swipe_hint_pill.anchor_top = 1.0
	_swipe_hint_pill.anchor_bottom = 1.0
	_swipe_hint_pill.offset_left = -212
	_swipe_hint_pill.offset_right = 212
	_swipe_hint_pill.offset_top = -140
	_swipe_hint_pill.offset_bottom = -94
	_swipe_hint_pill.set_accent_rim(C_AQUA, 0.35)
	var sh_row := HBoxContainer.new()
	sh_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sh_row.add_theme_constant_override("separation", 10)
	sh_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sh_row.add_child(UiIcon.new("swipe", Vector2(24, 20), C_AQUA))
	sh_row.add_child(_make_label("SWIPE TO MOVE · JUMP · ROLL", 14, C_ICE, "MetricLabel"))
	_swipe_hint_pill.set_content(sh_row)
	root.add_child(_swipe_hint_pill)

	return root


func _trigger_swipe_hint() -> void:
	if _swipe_hint_pill == null:
		return
	if _swipe_hint_tween != null and _swipe_hint_tween.is_valid():
		_swipe_hint_tween.kill()
	_swipe_hint_pill.visible = true
	_swipe_hint_pill.modulate.a = 0.0
	_swipe_hint_pill.offset_transform_enabled = true
	_swipe_hint_pill.offset_transform_position = Vector2(0.0, 12.0)
	_swipe_hint_tween = create_tween()
	_swipe_hint_tween.set_parallel(true)
	_swipe_hint_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_swipe_hint_tween.tween_property(_swipe_hint_pill, "modulate:a", 1.0, 0.22)
	_swipe_hint_tween.tween_property(_swipe_hint_pill, "offset_transform_position", Vector2.ZERO, 0.22)
	_swipe_hint_tween.chain().tween_interval(1.40)
	_swipe_hint_tween.chain().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_swipe_hint_tween.tween_property(_swipe_hint_pill, "modulate:a", 0.0, 0.88)
	_swipe_hint_tween.chain().tween_callback(func() -> void:
		_swipe_hint_pill.visible = false
	)


func _on_run_stats_changed(stats: Dictionary) -> void:
	if _play_score_label == null:
		return
	var sc := int(stats.get("score", 0))
	var dist := int(stats.get("distance", 0))
	var coins := int(stats.get("coins", 0))
	var mult := maxi(1, int(stats.get("multiplier", 1)))
	var boards := int(stats.get("boards", SaveStore.get_hoverboards()))
	var hb_active := bool(stats.get("hoverboard_active", false))

	_play_score_label.text = "%05d" % sc
	_play_dist_label.text = "%d m" % dist
	_play_mult_label.text = "x%d" % mult
	if mult > int(stats.get("base_multiplier", 1)):
		_play_mult_pill.add_theme_stylebox_override("panel", _make_pill_box(C_VIOLET, Color("#B7AEFF"), 999, 1, 10, 3))
		_play_mult_label.add_theme_color_override("font_color", C_ICE)
	else:
		_play_mult_pill.add_theme_stylebox_override("panel", _make_pill_box(C_GOLD, Color("#FFF0B8"), 999, 1, 10, 3))
		_play_mult_label.add_theme_color_override("font_color", C_PLUM_GOLD)

	if coins > _last_run_coins:
		_pop_counter(_play_coins_pill)
	_last_run_coins = coins
	_play_coins_label.text = str(coins)

	if float(stats.get("elapsed", 0.0)) >= 2.5 and _swipe_hint_pill != null and _swipe_hint_pill.visible:
		if _swipe_hint_tween != null and _swipe_hint_tween.is_valid():
			_swipe_hint_tween.kill()
		_swipe_hint_pill.visible = false
		_swipe_hint_pill.modulate.a = 0.0

	if _hoverboard_btn != null:
		_hoverboard_btn_count.text = "ON" if hb_active else str(boards)
		_hoverboard_btn.visible = (boards > 0) or hb_active
		var bg_c := C_MINT if hb_active else C_AQUA
		_hoverboard_glow_panel.add_theme_stylebox_override("panel", _make_pill_box(bg_c, Color("#16132B"), 999, 2, 0, 0))


func _on_powerup_changed(powerups: Dictionary) -> void:
	for pid: String in _powerup_pills.keys():
		var entry: Dictionary = _powerup_pills[pid]
		var gp := entry["panel"] as GlassPanel
		var bar := entry["bar"] as ProgressBar
		var t := float(powerups.get(pid, 0.0))
		var t_max := maxf(float(powerups.get("%s_max" % pid, 10.0)), 0.01)
		if t > 0.01:
			gp.visible = true
			bar.value = clampf(t / t_max, 0.0, 1.0)
			if t < 2.5 and not bool(entry["pulsing"]):
				entry["pulsing"] = true
				gp.offset_transform_enabled = true
				gp.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
				var ptw := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
				ptw.tween_property(gp, "offset_transform_scale", Vector2(1.06, 1.06), 0.22)
				ptw.tween_property(gp, "offset_transform_scale", Vector2.ONE, 0.22)
				_track_tween(gp, "pu_pulse", ptw)
			elif t >= 2.5 and bool(entry["pulsing"]):
				entry["pulsing"] = false
				_kill_tween(gp, "pu_pulse")
				gp.offset_transform_scale = Vector2.ONE
		else:
			if gp.visible:
				gp.visible = false
				entry["pulsing"] = false
				_kill_tween(gp, "pu_pulse")
				gp.offset_transform_scale = Vector2.ONE


func _on_near_miss_triggered(combo: int, bonus: int) -> void:
	if _combo_pill == null or _combo_label == null or GameState.current_screen != GameState.Screen.PLAYING:
		return
	_kill_tween(_combo_pill, "combo")
	var accent := C_AQUA if combo < 3 else (C_GOLD if combo < 8 else C_CORAL)
	var txt := "NEAR MISS  +%d" % bonus if combo <= 1 else "COMBO x%d  +%d" % [combo, bonus]
	_combo_label.text = txt
	_combo_label.add_theme_font_size_override("font_size", 21 if combo <= 1 else 24)
	_combo_label.add_theme_color_override("font_color", accent)
	_combo_pill.add_theme_stylebox_override("panel", _make_pill_box(Color(0.086, 0.075, 0.169, 0.86), accent, 999, 2, 22, 8))
	_combo_pill.visible = true
	_combo_pill.offset_transform_enabled = true
	_combo_pill.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	_combo_pill.offset_transform_scale = Vector2(1.22, 1.22)
	_combo_pill.offset_transform_position = Vector2.ZERO
	_combo_pill.modulate.a = 1.0

	var tw := create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_combo_pill, "offset_transform_scale", Vector2.ONE, 0.16)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_combo_pill, "offset_transform_position", Vector2(0.0, -16.0), 0.72)
	tw.chain().tween_interval(0.32)
	tw.chain().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_combo_pill, "modulate:a", 0.0, 0.24)
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(_combo_pill):
			_combo_pill.visible = false
	)
	_track_tween(_combo_pill, "combo", tw)


# ==============================================================================
# 4. SHOWROOM DRAWER (Top 64% live 3D rotating hero!)
# ==============================================================================
func _build_showroom_drawer() -> Control:
	var root := Control.new()
	root.name = "ShowroomOverlay"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var rot_l := _make_glass_icon_btn("rot_ccw", 68.0, C_ICE, C_AQUA, "RotateLeftButton", "")
	rot_l.anchor_left = 0.0
	rot_l.anchor_top = 0.34
	rot_l.offset_left = 4
	rot_l.offset_right = 72
	rot_l.offset_top = -34
	rot_l.offset_bottom = 34
	rot_l.pressed.connect(func() -> void:
		AudioBus.play("whoosh")
		get_tree().call_group("world_controller", "rotate_showroom", -38.0)
	)
	root.add_child(rot_l)

	var rot_r := _make_glass_icon_btn("rot_cw", 68.0, C_ICE, C_AQUA, "RotateRightButton", "")
	rot_r.anchor_left = 1.0
	rot_r.anchor_right = 1.0
	rot_r.anchor_top = 0.34
	rot_r.offset_left = -72
	rot_r.offset_right = -4
	rot_r.offset_top = -34
	rot_r.offset_bottom = 34
	rot_r.pressed.connect(func() -> void:
		AudioBus.play("whoosh")
		get_tree().call_group("world_controller", "rotate_showroom", 38.0)
	)
	root.add_child(rot_r)

	_showroom_drawer = _make_glass(PRESET_DRAWER, 18, 16, 18, 18)
	_showroom_drawer.name = "ShowroomDrawer"
	_showroom_drawer.anchor_left = 0.0
	_showroom_drawer.anchor_right = 1.0
	_showroom_drawer.anchor_top = 1.0
	_showroom_drawer.anchor_bottom = 1.0
	_showroom_drawer.offset_top = -428
	_showroom_drawer.offset_bottom = 0
	_showroom_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_showroom_drawer)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)

	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 10)
	vb.add_child(tab_row)

	_tab_runners_btn = Button.new()
	_tab_runners_btn.name = "RunnersTabButton"
	_tab_runners_btn.text = "RUNNERS"
	_tab_runners_btn.custom_minimum_size = Vector2(158, 54)
	_attach_juicy(_tab_runners_btn, "tab")
	_tab_runners_btn.pressed.connect(func() -> void:
		_showroom_tab = "runners"
		_refresh_showroom()
		_stagger_children(_showroom_cards_box, 0.045)
	)
	tab_row.add_child(_tab_runners_btn)

	_tab_boards_btn = Button.new()
	_tab_boards_btn.name = "BoardsTabButton"
	_tab_boards_btn.text = "BOARDS"
	_tab_boards_btn.custom_minimum_size = Vector2(158, 54)
	_attach_juicy(_tab_boards_btn, "tab")
	_tab_boards_btn.pressed.connect(func() -> void:
		_showroom_tab = "boards"
		_refresh_showroom()
		_stagger_children(_showroom_cards_box, 0.045)
	)
	tab_row.add_child(_tab_boards_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tab_row.add_child(sp)

	var back_btn := Button.new()
	back_btn.name = "ShowroomBackButton"
	back_btn.theme_type_variation = "Button"
	back_btn.custom_minimum_size = Vector2(114, 54)
	var b_row := HBoxContainer.new()
	b_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b_row.offset_bottom = -2
	b_row.alignment = BoxContainer.ALIGNMENT_CENTER
	b_row.add_theme_constant_override("separation", 6)
	b_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b_row.add_child(UiIcon.new("left", Vector2(18, 18), C_ICE))
	b_row.add_child(_make_label("BACK", 17, C_ICE, "MetricLabel"))
	back_btn.add_child(b_row)
	_attach_juicy(back_btn, "click")
	back_btn.pressed.connect(func() -> void: GameState.back_from_modal())
	tab_row.add_child(back_btn)

	_showroom_cards_box = HBoxContainer.new()
	_showroom_cards_box.name = "ShowroomCards"
	_showroom_cards_box.add_theme_constant_override("separation", 10)
	_showroom_cards_box.custom_minimum_size = Vector2(0, 224)
	vb.add_child(_showroom_cards_box)

	_showroom_cta_btn = Button.new()
	_showroom_cta_btn.name = "ShowroomActionButton"
	_showroom_cta_btn.custom_minimum_size = Vector2(0, 70)
	_showroom_cta_btn.text = "EQUIPPED"
	_attach_juicy(_showroom_cta_btn, "")
	_showroom_cta_btn.pressed.connect(_on_showroom_action_pressed)
	vb.add_child(_showroom_cta_btn)

	_showroom_drawer.set_content(vb)
	return root


func _refresh_showroom() -> void:
	if _showroom_cards_box == null:
		return
	_tab_runners_btn.theme_type_variation = "CyanButton" if _showroom_tab == "runners" else "Button"
	_tab_boards_btn.theme_type_variation = "CyanButton" if _showroom_tab == "boards" else "Button"

	for child: Node in _showroom_cards_box.get_children():
		_showroom_cards_box.remove_child(child)
		child.queue_free()

	if _showroom_tab == "runners":
		var selected_id := str(SaveStore.data["selected_skin"])
		for skin: Dictionary in SaveStore.SKINS:
			var sid := str(skin["id"])
			_showroom_cards_box.add_child(_build_showroom_card(
				str(skin["name"]),
				str(skin["tag"]),
				int(skin["cost"]),
				SaveStore.is_skin_owned(sid),
				sid == selected_id,
				sid == GameState.preview_skin_id,
				"skin_swatch",
				skin["jacket"] as Color,
				skin["skin"] as Color,
				skin["accent"] as Color,
				func() -> void:
					AudioBus.play("tab")
					GameState.set_preview_skin(sid),
				skin
			))
		_update_showroom_cta(
			SaveStore.get_skin_by_id(GameState.preview_skin_id),
			SaveStore.is_skin_owned(GameState.preview_skin_id),
			GameState.preview_skin_id == selected_id
		)
	else:
		var selected_bid := str(SaveStore.data["selected_board"])
		for board: Dictionary in SaveStore.BOARDS:
			var bid := str(board["id"])
			_showroom_cards_box.add_child(_build_showroom_card(
				str(board["name"]),
				str(board["perk"]),
				int(board["cost"]),
				SaveStore.is_board_owned(bid),
				bid == selected_bid,
				bid == GameState.preview_board_id,
				"board_swatch",
				board["body"] as Color,
				board["stripe"] as Color,
				board["glow"] as Color,
				func() -> void:
					AudioBus.play("tab")
					GameState.set_preview_board(bid)
			))
		_update_showroom_cta(
			SaveStore.get_board_by_id(GameState.preview_board_id),
			SaveStore.is_board_owned(GameState.preview_board_id),
			GameState.preview_board_id == selected_bid
		)


func _build_showroom_card(
	title: String,
	tag: String,
	cost: int,
	owned: bool,
	equipped: bool,
	selected: bool,
	icon_kind: String,
	c1: Color,
	c2: Color,
	c3: Color,
	on_pick: Callable,
	skin_dict: Dictionary = {}
) -> Control:
	var panel := PanelContainer.new()
	panel.theme_type_variation = "ItemCardSelected" if selected else "ItemCard"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 5)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)

	var tag_cc := CenterContainer.new()
	tag_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag_pill := PanelContainer.new()
	tag_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_pill.add_theme_stylebox_override("panel", _make_pill_box(Color(0.08, 0.07, 0.16, 0.72), C_AQUA if selected else Color(1, 0.98, 0.95, 0.18), 999, 1, 9, 2))
	tag_pill.add_child(_make_label(tag, 10, C_AQUA if selected else C_MIST, "MetricLabel"))
	tag_cc.add_child(tag_pill)
	vb.add_child(tag_cc)

	var sw_cc := CenterContainer.new()
	sw_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sz := Vector2(86, 82) if icon_kind == "skin_swatch" else Vector2(124, 82)
	var ic := UiIcon.new(icon_kind, sz, c1, c2, c3)
	if not skin_dict.is_empty():
		ic.set_skin_data(skin_dict)
	sw_cc.add_child(ic)
	vb.add_child(sw_cc)

	var name_lbl := _make_label(title, 14, C_ICE, "MetricLabel")
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.custom_minimum_size = Vector2(0, 36)
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vb.add_child(name_lbl)

	var st_cc := CenterContainer.new()
	st_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st_pill := PanelContainer.new()
	st_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := HBoxContainer.new()
	sh.alignment = BoxContainer.ALIGNMENT_CENTER
	sh.add_theme_constant_override("separation", 5)
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if equipped:
		st_pill.add_theme_stylebox_override("panel", _make_pill_box(Color("#133A36"), C_AQUA, 999, 1, 10, 3))
		sh.add_child(_make_label("EQUIPPED", 11, C_AQUA, "MetricLabel"))
	elif owned:
		st_pill.add_theme_stylebox_override("panel", _make_pill_box(Color(0.20, 0.16, 0.42, 0.85), C_VIOLET_SOFT, 999, 1, 10, 3))
		sh.add_child(_make_label("OWNED", 11, C_ICE, "MetricLabel"))
	else:
		st_pill.add_theme_stylebox_override("panel", _make_pill_box(Color(0.24, 0.18, 0.08, 0.85), C_GOLD, 999, 1, 10, 3))
		sh.add_child(UiIcon.new("coin", Vector2(15, 15), C_GOLD_COIN))
		sh.add_child(_make_label(str(cost), 12, C_GOLD, "MetricLabel"))
	st_pill.add_child(sh)
	st_cc.add_child(st_pill)
	vb.add_child(st_cc)

	var hit := Button.new()
	hit.name = "Card_%s" % title.replace(" ", "_")
	hit.flat = true
	hit.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hit.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	hit.add_theme_stylebox_override("hover", _make_pill_box(Color(1, 0.99, 0.96, 0.07), C_SUN_ICE, 24, 1, 0, 0))
	hit.add_theme_stylebox_override("pressed", _make_pill_box(Color(0, 0, 0, 0.12), C_AQUA, 24, 2, 0, 0))
	hit.add_theme_stylebox_override("focus", _make_pill_box(Color(0, 0, 0, 0), C_SUN_ICE, 24, 2, 0, 0))
	hit.focus_mode = Control.FOCUS_ALL
	hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	panel.offset_transform_enabled = true
	panel.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	hit.button_down.connect(func() -> void:
		var tw := panel.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(panel, "offset_transform_scale", Vector2(0.95, 0.95), 0.07)
	)
	hit.button_up.connect(func() -> void:
		var tw := panel.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(panel, "offset_transform_scale", Vector2.ONE, 0.18)
	)
	hit.pressed.connect(on_pick)
	panel.add_child(hit)

	return panel


func _set_equipped_badge_content(btn: Button, active: bool, label_text: String = "EQUIPPED", font_size: int = 22) -> void:
	var old := btn.get_node_or_null("EquippedCenteredRow")
	if old != null:
		btn.remove_child(old)
		old.queue_free()
	btn.icon = null
	if not active:
		return
	btn.text = ""
	var row := HBoxContainer.new()
	row.name = "EquippedCenteredRow"
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_bottom = -2
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiIcon.new("check", Vector2(22, 22), C_AQUA))
	var lbl := Label.new()
	lbl.text = label_text
	lbl.add_theme_font_override("font", _font_display)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", C_AQUA)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(lbl)
	btn.add_child(row)


func _update_showroom_cta(item: Dictionary, owned: bool, equipped: bool) -> void:
	var cost := int(item["cost"])
	var coins := SaveStore.get_coins()
	_showroom_cta_btn.disabled = false
	_showroom_cta_btn.modulate = Color.WHITE
	if equipped:
		_showroom_cta_btn.theme_type_variation = "EquippedButton"
		_set_equipped_badge_content(_showroom_cta_btn, true, "EQUIPPED", 22)
	elif owned:
		_set_equipped_badge_content(_showroom_cta_btn, false)
		_showroom_cta_btn.theme_type_variation = "MintButton"
		_showroom_cta_btn.text = "EQUIP  %s" % str(item["name"])
	elif coins >= cost:
		_set_equipped_badge_content(_showroom_cta_btn, false)
		_showroom_cta_btn.theme_type_variation = "GoldButton"
		_showroom_cta_btn.text = "BUY · %d" % cost
	else:
		_set_equipped_badge_content(_showroom_cta_btn, false)
		_showroom_cta_btn.theme_type_variation = "ErrorButton"
		_showroom_cta_btn.text = "NEED %d COINS" % cost


func _on_showroom_action_pressed() -> void:
	if _showroom_tab == "runners":
		var sid := GameState.preview_skin_id
		var skin := SaveStore.get_skin_by_id(sid)
		if sid == str(SaveStore.data["selected_skin"]):
			AudioBus.play("click")
			GameState.show_toast("%s is already equipped!" % str(skin["name"]), C_AQUA)
			return
		var was_owned := SaveStore.is_skin_owned(sid)
		if SaveStore.buy_or_equip_skin(sid):
			AudioBus.play("upgrade" if was_owned else "coin")
			GameState.show_toast(("Equipped %s!" if was_owned else "Unlocked %s!") % str(skin["name"]), C_MINT if was_owned else C_GOLD)
		else:
			AudioBus.play("error")
			_headshake_control(_showroom_cta_btn)
			GameState.show_toast("Not enough coins!", C_ROSE_SOFT)
	else:
		var bid := GameState.preview_board_id
		var board := SaveStore.get_board_by_id(bid)
		if bid == str(SaveStore.data["selected_board"]):
			AudioBus.play("click")
			GameState.show_toast("%s is already equipped!" % str(board["name"]), C_AQUA)
			return
		var was_owned_b := SaveStore.is_board_owned(bid)
		if SaveStore.buy_or_equip_board(bid):
			AudioBus.play("upgrade" if was_owned_b else "coin")
			GameState.show_toast(("Equipped %s!" if was_owned_b else "Unlocked %s!") % str(board["name"]), C_MINT if was_owned_b else C_GOLD)
		else:
			AudioBus.play("error")
			_headshake_control(_showroom_cta_btn)
			GameState.show_toast("Not enough coins!", C_ROSE_SOFT)


# ==============================================================================
# 5. UPGRADES MODAL
# ==============================================================================
func _build_upgrades_modal() -> Control:
	var wrap := _make_modal_wrapper("UpgradesModal", "GEAR & UPGRADES", "bolt", C_CORAL, 668, true)
	_upgrades_coins_label = wrap.get_meta("coins_label") as Label
	var body := wrap.get_meta("body") as VBoxContainer

	_upgrades_list = VBoxContainer.new()
	_upgrades_list.add_theme_constant_override("separation", 10)
	body.add_child(_upgrades_list)

	var pack := PanelContainer.new()
	pack.theme_type_variation = "ItemCardSelected"
	var ph := HBoxContainer.new()
	ph.add_theme_constant_override("separation", 14)
	ph.alignment = BoxContainer.ALIGNMENT_CENTER
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(64, 64)
	badge.add_theme_stylebox_override("panel", _make_pill_box(Color(0.08, 0.24, 0.26, 0.90), C_AQUA, 20, 1, 0, 0))
	var bcc := CenterContainer.new()
	bcc.add_child(UiIcon.new("board", Vector2(44, 34), C_CORAL, C_ICE, C_AQUA))
	badge.add_child(bcc)
	ph.add_child(badge)

	var txt := VBoxContainer.new()
	txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt.add_theme_constant_override("separation", 2)
	txt.add_child(_make_label("+1 HOVERBOARD PACK", 19, C_ICE, "MetricLabel"))
	_hoverboard_pack_owned = _make_label("OWNED: 3", 13, C_AQUA, "MutedLabel")
	txt.add_child(_hoverboard_pack_owned)
	ph.add_child(txt)

	_hoverboard_pack_btn = Button.new()
	_hoverboard_pack_btn.name = "BuyHoverboardButton"
	_hoverboard_pack_btn.theme_type_variation = "CyanButton"
	_hoverboard_pack_btn.custom_minimum_size = Vector2(158, 58)
	_hoverboard_pack_btn.text = "BUY · 50"
	_attach_juicy(_hoverboard_pack_btn, "")
	_hoverboard_pack_btn.pressed.connect(func() -> void:
		if SaveStore.buy_hoverboard_pack(50):
			AudioBus.play("coin")
			GameState.show_toast("+1 Hoverboard added!", C_AQUA)
		else:
			AudioBus.play("error")
			_headshake_control(_hoverboard_pack_btn)
			GameState.show_toast("Not enough coins!", C_ROSE_SOFT)
	)
	ph.add_child(_hoverboard_pack_btn)
	pack.add_child(ph)
	body.add_child(pack)

	return wrap


func _refresh_upgrades() -> void:
	if _upgrades_list == null:
		return
	for c: Node in _upgrades_list.get_children():
		_upgrades_list.remove_child(c)
		c.queue_free()

	var coins := SaveStore.get_coins()
	var icon_map := {"magnet": "magnet", "jetpack": "jetpack", "sneakers": "sneaker", "multiplier": "x2"}
	var color_map := {"magnet": C_CORAL, "jetpack": C_GOLD, "sneakers": C_MINT, "multiplier": C_VIOLET_SOFT}

	for u: Dictionary in SaveStore.UPGRADES:
		var uid := str(u["id"])
		var lvl := SaveStore.get_upgrade_level(uid)
		var max_lvl := SaveStore.get_upgrade_max_level(uid)
		var cost := SaveStore.get_upgrade_cost(uid)
		var col: Color = color_map.get(uid, u["color"] as Color)
		var is_max := lvl >= max_lvl

		var card := PanelContainer.new()
		card.theme_type_variation = "ItemCard"
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		row.alignment = BoxContainer.ALIGNMENT_CENTER

		var badge := PanelContainer.new()
		badge.custom_minimum_size = Vector2(62, 62)
		badge.add_theme_stylebox_override("panel", _make_pill_box(Color(col.r * 0.24, col.g * 0.24, col.b * 0.28, 0.90), col, 20, 1, 0, 0))
		var bcc := CenterContainer.new()
		bcc.add_child(UiIcon.new(str(icon_map.get(uid, "bolt")), Vector2(40, 40), col, C_ICE))
		if uid == "multiplier":
			var x2_lbl := Label.new()
			x2_lbl.text = "x2"
			x2_lbl.add_theme_font_override("font", _font_display)
			x2_lbl.add_theme_font_size_override("font_size", 18)
			x2_lbl.add_theme_color_override("font_color", C_PLUM_GOLD)
			x2_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			x2_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			x2_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bcc.add_child(x2_lbl)
		badge.add_child(bcc)
		row.add_child(badge)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		info.add_child(_make_label(str(u["name"]), 19, C_ICE, "MetricLabel"))
		info.add_child(_make_label(str(u["desc"]), 13, C_MIST, "MutedLabel"))
		var pips := HBoxContainer.new()
		pips.add_theme_constant_override("separation", 6)
		for p in max_lvl:
			var pip := Panel.new()
			pip.custom_minimum_size = Vector2(36, 12)
			var filled := p < lvl
			var psb := _make_pill_box(col if filled else Color(0.06, 0.05, 0.13, 0.85), col.lightened(0.28) if filled else Color(1, 0.98, 0.95, 0.18), 999, 1, 0, 0)
			pip.add_theme_stylebox_override("panel", psb)
			pips.add_child(pip)
		info.add_child(pips)
		row.add_child(info)

		var btn := Button.new()
		btn.name = "Upgrade_%s" % uid
		btn.custom_minimum_size = Vector2(174, 58)
		btn.add_theme_font_size_override("font_size", 19)
		if is_max:
			btn.theme_type_variation = "EquippedButton"
			_set_equipped_badge_content(btn, true, "MAXED", 19)
		elif coins >= cost:
			btn.theme_type_variation = "GoldButton"
			btn.text = "UPGRADE · %d" % cost
		else:
			btn.theme_type_variation = "ErrorButton"
			btn.text = "NEED · %d" % cost
		_attach_juicy(btn, "")
		btn.pressed.connect(func() -> void:
			if is_max:
				AudioBus.play("click")
				GameState.show_toast("%s is already maxed!" % str(u["name"]), C_MINT)
			elif SaveStore.buy_upgrade(uid):
				AudioBus.play("upgrade")
				GameState.show_toast("%s upgraded to Lv.%d!" % [str(u["name"]), SaveStore.get_upgrade_level(uid)], C_GOLD)
			else:
				AudioBus.play("error")
				_headshake_control(btn)
				GameState.show_toast("Not enough coins!", C_ROSE_SOFT)
		)
		row.add_child(btn)
		card.add_child(row)
		_upgrades_list.add_child(card)

	if _hoverboard_pack_owned != null:
		_hoverboard_pack_owned.text = "OWNED: %d  ·  SHIELD IN RUN" % SaveStore.get_hoverboards()
		_hoverboard_pack_btn.theme_type_variation = "CyanButton" if coins >= 50 else "ErrorButton"


# ==============================================================================
# 6. MISSIONS MODAL (Consistent "%d / %d" slash spacing!)
# ==============================================================================
func _build_missions_modal() -> Control:
	var wrap := _make_modal_wrapper("MissionsModal", "GOALS & STATS", "trophy", C_GOLD, 668, true)
	_missions_coins_label = wrap.get_meta("coins_label") as Label
	var body := wrap.get_meta("body") as VBoxContainer

	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 10)
	body.add_child(strip)

	var s1 := _make_stat_tile("BEST SCORE", C_GOLD)
	_stat_best = s1.get_meta("val") as Label
	strip.add_child(s1)

	var s2 := _make_stat_tile("LANE SHIFTS", C_AQUA)
	_stat_shifts = s2.get_meta("val") as Label
	strip.add_child(s2)

	var s3 := _make_stat_tile("SKINS SEEN", C_CORAL)
	_stat_skins = s3.get_meta("val") as Label
	strip.add_child(s3)

	_missions_list = VBoxContainer.new()
	_missions_list.add_theme_constant_override("separation", 10)
	body.add_child(_missions_list)

	return wrap


func _make_stat_tile(title: String, val_col: Color = C_GOLD) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = "ItemCard"
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 2)
	var val := _make_label("0", 26, val_col, "DisplayLabel")
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(val)
	var lbl := _make_label(title, 11, C_MIST, "MetricLabel")
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(lbl)
	p.add_child(vb)
	p.set_meta("val", val)
	return p


func _refresh_missions() -> void:
	if _missions_list == null:
		return
	_stat_best.text = str(SaveStore.get_high_score())
	_stat_shifts.text = str(SaveStore.get_stat("lane_shifts"))
	_stat_skins.text = str(SaveStore.get_stat("skins_previewed"))

	for c: Node in _missions_list.get_children():
		_missions_list.remove_child(c)
		c.queue_free()

	var claimable_count := 0
	for m: Dictionary in SaveStore.MISSIONS:
		var mid := str(m["id"])
		var goal := int(m["goal"])
		var prog := mini(SaveStore.get_stat(str(m["stat"])), goal)
		var reward := int(m["reward"])
		var claimed := SaveStore.is_mission_claimed(mid)
		var ready := (not claimed) and (prog >= goal)
		if ready:
			claimable_count += 1

		var card := PanelContainer.new()
		card.theme_type_variation = "ItemCardSelected" if ready else "ItemCard"
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.alignment = BoxContainer.ALIGNMENT_CENTER

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 7)

		var title_row := HBoxContainer.new()
		title_row.add_theme_constant_override("separation", 8)
		var t_lbl := _make_label(str(m["title"]), 17, C_ICE, "MetricLabel")
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_row.add_child(t_lbl)
		var rew_pill := PanelContainer.new()
		rew_pill.add_theme_stylebox_override("panel", _make_pill_box(Color(0.24, 0.18, 0.08, 0.85), C_GOLD, 999, 1, 10, 3))
		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 4)
		rh.add_child(UiIcon.new("coin", Vector2(15, 15), C_GOLD_COIN))
		rh.add_child(_make_label("+%d" % reward, 12, C_GOLD, "MetricLabel"))
		rew_pill.add_child(rh)
		title_row.add_child(rew_pill)
		info.add_child(title_row)

		var pb := ProgressBar.new()
		pb.min_value = 0
		pb.max_value = float(goal)
		pb.value = float(prog)
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(0, 26)
		if claimed or ready:
			var fill_sb := _make_pill_box(C_GOLD if ready else C_MINT, Color("#FFF0B8") if ready else Color("#A7FDE6"), 999, 1, 0, 0)
			pb.add_theme_stylebox_override("fill", fill_sb)
		var ratio := float(prog) / maxf(float(goal), 1.0)
		var rim_c := C_GOLD if ready else (C_MINT if claimed or ratio > 0.0 else Color(1.0, 0.976, 0.949, 0.24))
		var txt_c := C_GOLD if ready else (C_AQUA if claimed else C_ICE)
		var pb_cc := CenterContainer.new()
		pb_cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pb_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pb_chip := PanelContainer.new()
		pb_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pb_chip.add_theme_stylebox_override("panel", _make_pill_box(Color(0.071, 0.055, 0.145, 0.92), rim_c, 999, 1, 12, 1))
		var pb_lbl := _make_label("%d / %d" % [prog, goal], 13, txt_c, "MetricLabel")
		pb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pb_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pb_chip.add_child(pb_lbl)
		pb_cc.add_child(pb_chip)
		pb.add_child(pb_cc)
		info.add_child(pb)
		row.add_child(info)

		var btn := Button.new()
		btn.name = "Mission_%s" % mid
		btn.custom_minimum_size = Vector2(160, 58)
		btn.add_theme_font_size_override("font_size", 18)
		if claimed:
			btn.theme_type_variation = "EquippedButton"
			_set_equipped_badge_content(btn, true, "CLAIMED", 18)
		elif ready:
			btn.theme_type_variation = "GoldButton"
			btn.text = "CLAIM +%d" % reward
			btn.offset_transform_enabled = true
			btn.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
			var ptw := btn.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			ptw.tween_property(btn, "offset_transform_scale", Vector2(1.04, 1.04), 0.72)
			ptw.tween_property(btn, "offset_transform_scale", Vector2.ONE, 0.72)
		else:
			btn.theme_type_variation = "Button"
			btn.text = "IN PROGRESS"
		_attach_juicy(btn, "")
		btn.pressed.connect(func() -> void:
			if claimed:
				AudioBus.play("click")
				GameState.show_toast("Already claimed!", C_AQUA)
			elif ready:
				var gained := SaveStore.claim_mission(mid)
				if gained > 0:
					AudioBus.play("coin")
					GameState.show_toast("Claimed +%d coins!" % gained, C_GOLD)
			else:
				AudioBus.play("click")
				GameState.show_toast("Progress: %d / %d" % [prog, goal], C_AQUA)
		)
		row.add_child(btn)
		card.add_child(row)
		_missions_list.add_child(card)

	_update_goals_badge(claimable_count)


# ==============================================================================
# 7. SETTINGS MODAL
# ==============================================================================
func _build_settings_modal() -> Control:
	var wrap := _make_modal_wrapper("SettingsModal", "SETTINGS", "gear", C_AQUA, 668)
	var body := wrap.get_meta("body") as VBoxContainer

	var audio_card := PanelContainer.new()
	audio_card.theme_type_variation = "ItemCard"
	var ab := VBoxContainer.new()
	ab.add_theme_constant_override("separation", 12)
	ab.add_child(_make_label("AUDIO MIX", 15, C_AQUA, "MetricLabel"))

	var r_master := _make_slider_row("MASTER", "master_volume")
	_master_slider = r_master.get_meta("slider") as HSlider
	_master_val = r_master.get_meta("val") as Label
	ab.add_child(r_master)

	var r_sfx := _make_slider_row("SFX", "sfx_volume")
	_sfx_slider = r_sfx.get_meta("slider") as HSlider
	_sfx_val = r_sfx.get_meta("val") as Label
	ab.add_child(r_sfx)

	var r_music := _make_slider_row("MUSIC", "music_volume")
	_music_slider = r_music.get_meta("slider") as HSlider
	_music_val = r_music.get_meta("val") as Label
	ab.add_child(r_music)

	audio_card.add_child(ab)
	body.add_child(audio_card)

	var q_card := PanelContainer.new()
	q_card.theme_type_variation = "ItemCard"
	var qb := VBoxContainer.new()
	qb.add_theme_constant_override("separation", 10)
	qb.add_child(_make_label("GRAPHICS & LIQUID GLASS", 15, C_AQUA, "MetricLabel"))
	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 10)
	_quality_btns.clear()
	for q_name: String in ["LOW", "MED", "HIGH"]:
		var btn := Button.new()
		btn.name = "Quality_%s" % q_name
		btn.text = q_name
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 56)
		_attach_juicy(btn, "tab")
		btn.pressed.connect(func() -> void:
			GameState.apply_quality(q_name)
			GameState.show_toast("Graphics set to %s" % q_name, C_AQUA)
		)
		q_row.add_child(btn)
		_quality_btns[q_name] = btn
	qb.add_child(q_row)
	q_card.add_child(qb)
	body.add_child(q_card)

	var t_row := HBoxContainer.new()
	t_row.add_theme_constant_override("separation", 10)
	_sound_toggle_btn = Button.new()
	_sound_toggle_btn.name = "SoundToggleButton"
	_sound_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_sound_toggle_btn.custom_minimum_size = Vector2(0, 58)
	_attach_juicy(_sound_toggle_btn, "")
	_sound_toggle_btn.pressed.connect(_on_toggle_mute)
	t_row.add_child(_sound_toggle_btn)

	_haptics_toggle_btn = Button.new()
	_haptics_toggle_btn.name = "HapticsToggleButton"
	_haptics_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_haptics_toggle_btn.custom_minimum_size = Vector2(0, 58)
	_attach_juicy(_haptics_toggle_btn, "tab")
	_haptics_toggle_btn.pressed.connect(func() -> void:
		var next := not bool(SaveStore.get_setting("haptics", true))
		SaveStore.set_setting("haptics", next)
		GameState.show_toast("Haptics %s" % ("ON" if next else "OFF"), C_AQUA)
	)
	t_row.add_child(_haptics_toggle_btn)

	_shake_toggle_btn = Button.new()
	_shake_toggle_btn.name = "ShakeToggleButton"
	_shake_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shake_toggle_btn.custom_minimum_size = Vector2(0, 58)
	_attach_juicy(_shake_toggle_btn, "tab")
	_shake_toggle_btn.pressed.connect(func() -> void:
		var next := not bool(SaveStore.get_setting("camera_shake", true))
		SaveStore.set_setting("camera_shake", next)
		GameState.show_toast("Camera Shake %s" % ("ON" if next else "OFF"), C_AQUA)
	)
	t_row.add_child(_shake_toggle_btn)
	body.add_child(t_row)

	var gap_top := Control.new()
	gap_top.custom_minimum_size = Vector2(0, 10)
	gap_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(gap_top)

	var divider := ColorRect.new()
	divider.custom_minimum_size = Vector2(0, 1)
	divider.color = Color(1.0, 0.976, 0.949, 0.18)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(divider)

	var gap_bot := Control.new()
	gap_bot.custom_minimum_size = Vector2(0, 10)
	gap_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(gap_bot)

	_reset_btn = Button.new()
	_reset_btn.name = "ResetProgressButton"
	_reset_btn.theme_type_variation = "DangerButton"
	_reset_btn.custom_minimum_size = Vector2(0, 58)
	_reset_btn.text = "RESET PROGRESS"
	_attach_juicy(_reset_btn, "error")
	_reset_btn.pressed.connect(func() -> void:
		_reset_confirm_row.visible = not _reset_confirm_row.visible
	)
	body.add_child(_reset_btn)

	_reset_confirm_row = HBoxContainer.new()
	_reset_confirm_row.name = "ResetConfirmStrip"
	_reset_confirm_row.add_theme_constant_override("separation", 12)
	_reset_confirm_row.visible = false

	var confirm_yes := Button.new()
	confirm_yes.name = "ConfirmResetButton"
	confirm_yes.theme_type_variation = "DangerButton"
	confirm_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_yes.custom_minimum_size = Vector2(0, 58)
	confirm_yes.text = "CONFIRM RESET"
	_attach_juicy(confirm_yes, "error")
	confirm_yes.pressed.connect(func() -> void:
		SaveStore.reset_progress()
		_reset_confirm_row.visible = false
		GameState.show_toast("Progress wiped to defaults", C_ROSE_SOFT)
	)
	_reset_confirm_row.add_child(confirm_yes)

	var confirm_no := Button.new()
	confirm_no.name = "CancelResetButton"
	confirm_no.theme_type_variation = "Button"
	confirm_no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	confirm_no.custom_minimum_size = Vector2(0, 58)
	confirm_no.text = "CANCEL"
	_attach_juicy(confirm_no, "click")
	confirm_no.pressed.connect(func() -> void: _reset_confirm_row.visible = false)
	_reset_confirm_row.add_child(confirm_no)
	body.add_child(_reset_confirm_row)

	return wrap


func _make_slider_row(label_text: String, setting_key: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER

	var lbl := _make_label(label_text, 16, C_ICE, "MetricLabel")
	lbl.custom_minimum_size = Vector2(88, 0)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.name = "Slider_%s" % setting_key
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size = Vector2(0, 46)
	slider.focus_mode = Control.FOCUS_ALL
	row.add_child(slider)

	var val_lbl := _make_label("85%", 17, C_GOLD, "MetricLabel")
	val_lbl.custom_minimum_size = Vector2(58, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val_lbl)

	slider.value_changed.connect(func(v: float) -> void:
		val_lbl.text = "%d%%" % int(roundf(v * 100.0))
		if _suppress_slider_signal:
			return
		SaveStore.set_setting(setting_key, v)
		AudioBus.apply_settings()
	)
	slider.drag_ended.connect(func(_changed: bool) -> void: AudioBus.play("click"))

	row.set_meta("slider", slider)
	row.set_meta("val", val_lbl)
	return row


func _refresh_settings() -> void:
	if _master_slider == null:
		return
	_suppress_slider_signal = true
	var mv := float(SaveStore.get_setting("master_volume", 0.85))
	var sv := float(SaveStore.get_setting("sfx_volume", 0.90))
	var uv := float(SaveStore.get_setting("music_volume", 0.55))
	_master_slider.value = mv
	_master_val.text = "%d%%" % int(roundf(mv * 100.0))
	_sfx_slider.value = sv
	_sfx_val.text = "%d%%" % int(roundf(sv * 100.0))
	_music_slider.value = uv
	_music_val.text = "%d%%" % int(roundf(uv * 100.0))
	_suppress_slider_signal = false

	var cur_q := str(SaveStore.get_setting("quality", "HIGH"))
	for q_name: String in _quality_btns.keys():
		var b := _quality_btns[q_name] as Button
		b.theme_type_variation = "CyanButton" if q_name == cur_q else "Button"

	var muted := bool(SaveStore.get_setting("muted", false))
	_sound_toggle_btn.text = "SOUND: OFF" if muted else "SOUND: ON"
	_sound_toggle_btn.theme_type_variation = "DangerButton" if muted else "MintButton"

	var haptics := bool(SaveStore.get_setting("haptics", true))
	_haptics_toggle_btn.text = "HAPTICS: ON" if haptics else "HAPTICS: OFF"
	_haptics_toggle_btn.theme_type_variation = "MintButton" if haptics else "Button"

	var shake := bool(SaveStore.get_setting("camera_shake", true))
	_shake_toggle_btn.text = "SHAKE: ON" if shake else "SHAKE: OFF"
	_shake_toggle_btn.theme_type_variation = "MintButton" if shake else "Button"


# ==============================================================================
# 8. PAUSE MODAL
# ==============================================================================
func _build_pause_modal() -> Control:
	var overlay := Control.new()
	overlay.name = "PauseModal"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.visible = false

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.045, 0.035, 0.110, 0.54)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(cc)

	var card := _make_glass(PRESET_MODAL, 28, 26, 28, 38)
	card.custom_minimum_size = Vector2(480, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	cc.add_child(card)
	overlay.set_meta("card", card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)

	var hdr := HBoxContainer.new()
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_theme_constant_override("separation", 12)
	hdr.add_child(UiIcon.new("pause", Vector2(36, 36), C_GOLD))
	hdr.add_child(_make_label("PAUSED", 40, C_ICE, "DisplayLabel"))
	vb.add_child(hdr)

	var resume_btn := Button.new()
	resume_btn.name = "ResumeButton"
	resume_btn.theme_type_variation = "MintButton"
	resume_btn.custom_minimum_size = Vector2(0, 68)
	resume_btn.text = "RESUME"
	_attach_juicy(resume_btn, "launch")
	resume_btn.pressed.connect(func() -> void: GameState.request_action("resume"))
	vb.add_child(resume_btn)

	var restart_btn := Button.new()
	restart_btn.name = "PauseRestartButton"
	restart_btn.theme_type_variation = "GoldButton"
	restart_btn.custom_minimum_size = Vector2(0, 62)
	restart_btn.text = "RESTART"
	_attach_juicy(restart_btn, "launch")
	restart_btn.pressed.connect(func() -> void: GameState.request_action("restart"))
	vb.add_child(restart_btn)

	var sr_btn := Button.new()
	sr_btn.name = "PauseShowroomButton"
	sr_btn.theme_type_variation = "CyanButton"
	sr_btn.custom_minimum_size = Vector2(0, 60)
	sr_btn.text = "SHOWROOM"
	_attach_juicy(sr_btn, "tab")
	sr_btn.pressed.connect(func() -> void: GameState.request_action("showroom"))
	vb.add_child(sr_btn)

	var st_btn := Button.new()
	st_btn.name = "PauseSettingsButton"
	st_btn.theme_type_variation = "CoralButton"
	st_btn.custom_minimum_size = Vector2(0, 60)
	st_btn.text = "SETTINGS"
	_attach_juicy(st_btn, "tab")
	st_btn.pressed.connect(func() -> void: GameState.go_to(GameState.Screen.SETTINGS))
	vb.add_child(st_btn)

	var menu_btn := Button.new()
	menu_btn.name = "PauseMenuButton"
	menu_btn.theme_type_variation = "Button"
	menu_btn.custom_minimum_size = Vector2(0, 60)
	menu_btn.text = "MAIN MENU"
	_attach_juicy(menu_btn, "click")
	menu_btn.pressed.connect(func() -> void: GameState.request_action("home"))
	vb.add_child(menu_btn)

	card.set_content(vb)
	return overlay


# ==============================================================================
# 9. GAME OVER MODAL
# ==============================================================================
func _build_game_over_modal() -> Control:
	var overlay := Control.new()
	overlay.name = "GameOverModal"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.visible = false

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.045, 0.032, 0.110, 0.58)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(cc)

	var card := _make_glass(PRESET_MODAL, 28, 26, 28, 28)
	card.custom_minimum_size = Vector2(616, 0)
	card.set_accent_rim(C_GOLD, 0.34)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	cc.add_child(card)
	overlay.set_meta("card", card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)

	# NEW BEST pill (hidden if not beaten)
	var nb_cc := CenterContainer.new()
	nb_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_go_best_badge = PanelContainer.new()
	_go_best_badge.name = "NewBestBadge"
	_go_best_badge.add_theme_stylebox_override("panel", _make_pill_box(C_GOLD, Color("#FFF0B8"), 999, 2, 16, 5))
	var nb_row := HBoxContainer.new()
	nb_row.add_theme_constant_override("separation", 6)
	nb_row.add_child(UiIcon.new("star", Vector2(18, 18), C_PLUM_GOLD))
	nb_row.add_child(_make_label("NEW BEST!", 15, C_PLUM_GOLD, "MetricLabel"))
	_go_best_badge.add_child(nb_row)
	_go_best_badge.visible = false
	nb_cc.add_child(_go_best_badge)
	vb.add_child(nb_cc)

	var title_vb := VBoxContainer.new()
	title_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	title_vb.add_theme_constant_override("separation", 2)
	var title_lbl := _make_label("RUN OVER", 42, C_ICE, "DisplayLabel")
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_vb.add_child(title_lbl)
	_go_reason_label = _make_label("", 14, C_MIST, "MutedLabel")
	_go_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_vb.add_child(_go_reason_label)
	vb.add_child(title_vb)

	# Hero score
	var sc_box := PanelContainer.new()
	sc_box.theme_type_variation = "ItemCardSelected"
	var sc_vb := VBoxContainer.new()
	sc_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	sc_vb.add_theme_constant_override("separation", 2)
	var sc_hdr := _make_label("SCORE", 13, C_AQUA, "MetricLabel")
	sc_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc_vb.add_child(sc_hdr)
	_go_score_label = _make_label("0", 54, C_GOLD, "DisplayLabel")
	_go_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc_vb.add_child(_go_score_label)
	sc_box.add_child(sc_vb)
	vb.add_child(sc_box)

	# 3-stat strip
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 10)
	var t_coins := _make_stat_tile("COINS", C_GOLD)
	_go_coins_label = t_coins.get_meta("val") as Label
	strip.add_child(t_coins)

	var t_dist := _make_stat_tile("DISTANCE", C_AQUA)
	_go_dist_label = t_dist.get_meta("val") as Label
	strip.add_child(t_dist)

	var t_third := _make_stat_tile("NEAR MISSES", C_CORAL)
	_go_third_val = t_third.get_meta("val") as Label
	_go_third_title = (t_third.get_child(0).get_child(1) as Label)
	strip.add_child(t_third)
	vb.add_child(strip)

	# REVIVE (1 KEY) button (only visible when player has keys & can revive)
	_go_revive_btn = Button.new()
	_go_revive_btn.name = "ReviveButton"
	_go_revive_btn.theme_type_variation = "VioletButton"
	_go_revive_btn.custom_minimum_size = Vector2(0, 72)
	_go_revive_btn.add_child(CapsuleSheen.new(3.4, 0.28))
	var rv_row := HBoxContainer.new()
	rv_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rv_row.offset_bottom = -2
	rv_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rv_row.add_theme_constant_override("separation", 10)
	rv_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rv_row.add_child(UiIcon.new("key", Vector2(26, 26), C_AQUA, C_ICE))
	var rv_lbl := Label.new()
	rv_lbl.text = "REVIVE  (1 KEY)"
	rv_lbl.add_theme_font_override("font", _font_display)
	rv_lbl.add_theme_font_size_override("font_size", 26)
	rv_lbl.add_theme_color_override("font_color", C_ICE)
	rv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rv_row.add_child(rv_lbl)
	_go_revive_btn.add_child(rv_row)
	_attach_juicy(_go_revive_btn, "launch")
	_go_revive_btn.pressed.connect(func() -> void: GameState.request_action("revive"))
	vb.add_child(_go_revive_btn)

	# PLAY AGAIN glowing aqua-mint pill
	var again_btn := Button.new()
	again_btn.name = "PlayAgainButton"
	again_btn.theme_type_variation = "PlayButton"
	again_btn.custom_minimum_size = Vector2(0, 78)
	again_btn.add_child(CapsuleSheen.new(3.6, 0.30))
	var ag_row := HBoxContainer.new()
	ag_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ag_row.offset_bottom = -3
	ag_row.alignment = BoxContainer.ALIGNMENT_CENTER
	ag_row.add_theme_constant_override("separation", 10)
	ag_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ag_row.add_child(UiIcon.new("play", Vector2(28, 28), C_OBSIDIAN))
	var ag_lbl := Label.new()
	ag_lbl.text = "PLAY AGAIN"
	ag_lbl.add_theme_font_override("font", _font_display)
	ag_lbl.add_theme_font_size_override("font_size", 32)
	ag_lbl.add_theme_color_override("font_color", C_OBSIDIAN)
	ag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ag_row.add_child(ag_lbl)
	again_btn.add_child(ag_row)
	_attach_juicy(again_btn, "launch")
	again_btn.pressed.connect(func() -> void: GameState.request_action("restart"))
	vb.add_child(again_btn)

	# Bottom Row: HOME | CREW
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 12)

	var home_btn := Button.new()
	home_btn.name = "GameOverHomeButton"
	home_btn.theme_type_variation = "Button"
	home_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home_btn.custom_minimum_size = Vector2(0, 62)
	var h_row := HBoxContainer.new()
	h_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h_row.offset_bottom = -2
	h_row.alignment = BoxContainer.ALIGNMENT_CENTER
	h_row.add_theme_constant_override("separation", 8)
	h_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h_row.add_child(UiIcon.new("home", Vector2(22, 22), C_ICE))
	h_row.add_child(_make_label("HOME", 20, C_ICE, "MetricLabel"))
	home_btn.add_child(h_row)
	_attach_juicy(home_btn, "click")
	home_btn.pressed.connect(func() -> void: GameState.request_action("home"))
	bot_row.add_child(home_btn)

	var crew_btn := Button.new()
	crew_btn.name = "GameOverCrewButton"
	crew_btn.theme_type_variation = "CoralButton"
	crew_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	crew_btn.custom_minimum_size = Vector2(0, 62)
	var c_row := HBoxContainer.new()
	c_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c_row.offset_bottom = -2
	c_row.alignment = BoxContainer.ALIGNMENT_CENTER
	c_row.add_theme_constant_override("separation", 8)
	c_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_row.add_child(UiIcon.new("crew", Vector2(22, 22), C_PLUM, C_ICE))
	var cl := Label.new()
	cl.text = "CREW"
	cl.add_theme_font_override("font", _font_display)
	cl.add_theme_font_size_override("font_size", 22)
	cl.add_theme_color_override("font_color", C_PLUM)
	cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c_row.add_child(cl)
	crew_btn.add_child(c_row)
	_attach_juicy(crew_btn, "tab")
	crew_btn.pressed.connect(func() -> void: GameState.request_action("showroom"))
	bot_row.add_child(crew_btn)

	vb.add_child(bot_row)
	card.set_content(vb)
	return overlay


func _on_game_over_triggered(summary: Dictionary) -> void:
	_populate_game_over(summary)


func _populate_game_over(summary: Dictionary) -> void:
	if _go_score_label == null:
		return
	var sc := int(summary.get("score", 0))
	var best := int(summary.get("high_score", SaveStore.get_high_score()))
	var is_best := bool(summary.get("is_new_best", false))
	var coins := int(summary.get("coins", 0))
	var dist := int(summary.get("distance", 0))
	var nm := int(summary.get("near_misses", 0))
	var can_revive := bool(summary.get("can_revive", SaveStore.get_keys() > 0)) and int(summary.get("keys", SaveStore.get_keys())) > 0
	var reason := str(summary.get("reason", ""))

	_go_best_badge.visible = is_best
	_go_reason_label.text = reason.to_upper() if reason != "" else ("BEST: %d" % best)
	_go_score_label.text = str(sc)
	_go_coins_label.text = "+%d" % coins
	_go_dist_label.text = "%d m" % dist
	if is_best:
		_go_third_title.text = "NEAR MISSES"
		_go_third_val.text = str(nm)
	else:
		_go_third_title.text = "BEST"
		_go_third_val.text = str(best)
	_go_revive_btn.visible = can_revive


# ==============================================================================
# SHARED LIQUID GLASS MODAL CHROME
# ==============================================================================
func _make_modal_wrapper(
	node_name: String,
	title_text: String,
	icon_kind: String,
	icon_color: Color,
	card_width: int,
	show_coin_pill: bool = false
) -> Control:
	var overlay := Control.new()
	overlay.name = node_name
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.visible = false

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.045, 0.035, 0.110, 0.54)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dim)

	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mc.add_theme_constant_override("margin_top", 44)
	mc.add_theme_constant_override("margin_bottom", 26)
	mc.add_theme_constant_override("margin_left", 20)
	mc.add_theme_constant_override("margin_right", 20)
	mc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(mc)

	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mc.add_child(cc)

	var card := _make_glass(PRESET_MODAL, 24, 22, 24, 24)
	card.custom_minimum_size = Vector2(card_width, 0)
	card.set_accent_rim(icon_color, 0.28)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	cc.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 12)
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr.add_child(UiIcon.new(icon_kind, Vector2(32, 32), icon_color, C_ICE))
	var t := _make_label(title_text, 29, C_ICE, "HeadingLabel")
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(t)

	if show_coin_pill:
		var coin_hdr := PanelContainer.new()
		coin_hdr.custom_minimum_size = Vector2(106, 44)
		coin_hdr.add_theme_stylebox_override("panel", _make_pill_box(Color(0.16, 0.13, 0.28, 0.85), Color(1, 0.98, 0.95, 0.26), 999, 1, 12, 4))
		var ch := HBoxContainer.new()
		ch.alignment = BoxContainer.ALIGNMENT_CENTER
		ch.add_theme_constant_override("separation", 6)
		ch.add_child(UiIcon.new("coin", Vector2(22, 22), C_GOLD_COIN, Color("#FFF4B8")))
		var cv := _make_label("0", 19, C_GOLD, "MetricLabel")
		ch.add_child(cv)
		coin_hdr.add_child(ch)
		overlay.set_meta("coins_label", cv)
		hdr.add_child(coin_hdr)

	var close_btn := Button.new()
	close_btn.name = "%sCloseButton" % node_name
	close_btn.theme_type_variation = "DangerButton"
	close_btn.custom_minimum_size = Vector2(54, 54)
	var x_cc := CenterContainer.new()
	x_cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	x_cc.offset_bottom = -2
	x_cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	x_cc.add_child(UiIcon.new("close", Vector2(22, 22), C_ICE))
	close_btn.add_child(x_cc)
	_attach_juicy(close_btn, "click")
	close_btn.pressed.connect(func() -> void: GameState.back_from_modal())
	hdr.add_child(close_btn)
	vb.add_child(hdr)

	card.set_content(vb)
	overlay.set_meta("card", card)
	overlay.set_meta("body", vb)
	return overlay


# ==============================================================================
# 10. TOAST NOTIFICATION PILL
# ==============================================================================
func _build_toast_pill() -> GlassPanel:
	var pill := _make_glass(PRESET_PILL, 18, 8, 18, 8)
	pill.name = "ToastPill"
	pill.anchor_left = 0.5
	pill.anchor_right = 0.5
	pill.anchor_top = 0.0
	pill.anchor_bottom = 0.0
	pill.offset_left = -226
	pill.offset_right = 226
	pill.offset_top = 108
	pill.offset_bottom = 156
	pill.visible = false
	pill.modulate.a = 0.0
	_toast_label = _make_label("", 17, C_ICE, "MetricLabel")
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pill.set_content(_toast_label)
	return pill


func _on_toast_requested(message: String, color: Color) -> void:
	if _toast_pill == null:
		return
	_kill_tween(_toast_pill, "toast")
	_toast_label.text = message
	_toast_pill.set_accent_rim(color, 0.52)
	_toast_pill.visible = true
	_toast_pill.offset_transform_enabled = true
	_toast_pill.offset_transform_pivot_ratio = Vector2(0.5, 0.5)
	_toast_pill.offset_transform_scale = Vector2(0.84, 0.84)
	_toast_pill.offset_transform_position = Vector2(0.0, -12.0)
	_toast_pill.modulate.a = 0.0

	var tw := create_tween()
	tw.set_parallel(true)
	tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_toast_pill, "offset_transform_scale", Vector2.ONE, 0.22)
	tw.tween_property(_toast_pill, "offset_transform_position", Vector2.ZERO, 0.22)
	tw.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_toast_pill, "modulate:a", 1.0, 0.15)
	tw.chain().tween_interval(1.50)
	tw.chain().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_toast_pill, "modulate:a", 0.0, 0.24)
	tw.tween_property(_toast_pill, "offset_transform_position", Vector2(0.0, -14.0), 0.24)
	tw.chain().tween_callback(func() -> void: _toast_pill.visible = false)
	_track_tween(_toast_pill, "toast", tw)


# ==============================================================================
# STATE SYNC & ACTIONS
# ==============================================================================
func _on_toggle_mute() -> void:
	var next_muted := not bool(SaveStore.get_setting("muted", false))
	SaveStore.set_setting("muted", next_muted)
	AudioBus.apply_settings()
	if not next_muted:
		AudioBus.start_music()
		AudioBus.play("click")
	GameState.show_toast("Sound MUTED" if next_muted else "Sound ON", C_ROSE_SOFT if next_muted else C_MINT)


func _refresh_resources() -> void:
	if _coins_label == null:
		return
	var cur_coins := SaveStore.get_coins()
	var coins_str := str(cur_coins)
	if _last_coins_val >= 0 and cur_coins != _last_coins_val:
		_pop_counter(_coins_pill)
	_last_coins_val = cur_coins
	_coins_label.text = coins_str
	if _upgrades_coins_label != null:
		_upgrades_coins_label.text = coins_str
	if _missions_coins_label != null:
		_missions_coins_label.text = coins_str
	_keys_label.text = str(SaveStore.get_keys())
	_boards_label.text = str(SaveStore.get_hoverboards())
	_best_label.text = str(SaveStore.get_high_score())
	var muted := bool(SaveStore.get_setting("muted", false))
	_mute_icon.configure("speaker_off" if muted else "speaker_on", C_ROSE_SOFT if muted else C_ICE, C_AQUA)


func _update_goals_badge(override_count: int = -1) -> void:
	if _goals_dot == null:
		return
	var claimable_count := override_count
	if claimable_count < 0:
		claimable_count = 0
		for m: Dictionary in SaveStore.MISSIONS:
			var mid := str(m["id"])
			var goal := int(m["goal"])
			var prog := SaveStore.get_stat(str(m["stat"]))
			if (not SaveStore.is_mission_claimed(mid)) and (prog >= goal):
				claimable_count += 1
	_goals_dot.visible = claimable_count > 0
	_goals_dot_label.text = str(claimable_count)


func _on_save_changed() -> void:
	_refresh_resources()
	_refresh_showroom()
	_refresh_upgrades()
	_refresh_missions()
	_refresh_settings()
	_update_goals_badge()


func _on_screen_changed(new_screen: GameState.Screen, _prev: GameState.Screen) -> void:
	_update_goals_badge()
	_apply_screen(new_screen, true)


func _on_preview_skin_changed(_skin_id: String) -> void:
	_refresh_showroom()


func _on_preview_board_changed(_board_id: String) -> void:
	_refresh_showroom()


func _on_quality_changed(quality: String) -> void:
	_refresh_settings()
	var is_play := (GameState.current_screen == GameState.Screen.PLAYING or GameState.current_screen == GameState.Screen.TRACK_PREVIEW)
	_apply_glass_quality(quality, is_play)


func _apply_screen(screen: GameState.Screen, animate: bool) -> void:
	var is_playing := (screen == GameState.Screen.PLAYING or screen == GameState.Screen.TRACK_PREVIEW)
	_title_layer.visible = (screen == GameState.Screen.TITLE)
	_playing_layer.visible = is_playing
	_showroom_layer.visible = (screen == GameState.Screen.SHOWROOM)
	_upgrades_modal.visible = (screen == GameState.Screen.UPGRADES)
	_missions_modal.visible = (screen == GameState.Screen.MISSIONS)
	_settings_modal.visible = (screen == GameState.Screen.SETTINGS)
	_pause_modal.visible = (screen == GameState.Screen.PAUSE)
	_game_over_modal.visible = (screen == GameState.Screen.GAME_OVER)

	_top_bar_host.visible = (screen == GameState.Screen.TITLE or screen == GameState.Screen.SHOWROOM)
	_apply_glass_quality(str(SaveStore.get_setting("quality", "HIGH")), is_playing)

	if screen == GameState.Screen.TITLE:
		_refresh_missions()
		if animate:
			_pop_in(_title_layer, Vector2(0.95, 0.95), 14.0, 0.24)
		_start_play_pulse()
	else:
		_stop_play_pulse()

	if not is_playing and _combo_pill != null:
		_kill_tween(_combo_pill, "combo")
		_combo_pill.visible = false
		_combo_pill.modulate.a = 0.0

	if is_playing:
		_last_run_coins = int(GameState.last_run_stats.get("coins", 0))
		if not GameState.last_run_stats.is_empty():
			_on_run_stats_changed(GameState.last_run_stats)
		else:
			_play_score_label.text = "00000"
			_play_dist_label.text = "0 m"
			_play_coins_label.text = "0"
			_hoverboard_btn_count.text = str(SaveStore.get_hoverboards())
			_hoverboard_btn.visible = SaveStore.get_hoverboards() > 0
		if float(GameState.last_run_stats.get("elapsed", 0.0)) < 2.5:
			_trigger_swipe_hint()
		elif _swipe_hint_pill != null:
			_swipe_hint_pill.visible = false
			_swipe_hint_pill.modulate.a = 0.0
	elif screen == GameState.Screen.SHOWROOM:
		_refresh_showroom()
		if animate and _showroom_drawer != null:
			_pop_in(_showroom_drawer, Vector2(0.94, 0.94), 30.0, 0.24)
			_stagger_children(_showroom_cards_box, 0.045)
	elif screen == GameState.Screen.UPGRADES:
		_refresh_upgrades()
		if animate:
			_pop_in(_upgrades_modal.get_meta("card") as Control)
			_stagger_children(_upgrades_list, 0.045)
	elif screen == GameState.Screen.MISSIONS:
		_refresh_missions()
		if animate:
			_pop_in(_missions_modal.get_meta("card") as Control)
			_stagger_children(_missions_list, 0.045)
	elif screen == GameState.Screen.SETTINGS:
		_reset_confirm_row.visible = false
		_refresh_settings()
		if animate:
			_pop_in(_settings_modal.get_meta("card") as Control)
	elif screen == GameState.Screen.PAUSE:
		if animate:
			_pop_in(_pause_modal.get_meta("card") as Control)
	elif screen == GameState.Screen.GAME_OVER:
		_populate_game_over(GameState.last_run_summary)
		if animate:
			_pop_in(_game_over_modal.get_meta("card") as Control, Vector2(0.88, 0.88), 28.0, 0.28)
