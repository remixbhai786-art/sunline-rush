# Sunline Rush — Liquid Glass, Aesthetic Palette & Motion Spec

> **Target:** Godot 4.8-stable · `gl_compatibility` (OpenGL ES 3.0 / RGBA8 LDR) · `720×1280` portrait (`stretch/mode="canvas_items"`, `stretch/aspect="expand"`)
> **Scope:** Authoritative spec for `shaders/liquid_glass.gdshader`, `tests/build_theme.gd` / `ui/theme.tres`, and `scripts/ui/hud_root.gd`.
> **Supersedes:** Old dark-navy cartoon-bevel UI palette/boxes from Step 2 (`art_direction.md §5`). Golden-hour 3D world palette (`art_direction.md §1.1–1.4`) remains untouched.

---

## 1. Source Audit Findings (Actual Code via `gh api`)

### 1.1 `1234igor/godot-liquid-glass` (MIT, Godot 4.7 `gl_compatibility`, `pushedAt: 2026-09-27`)
Inspected: `addons/liquid_glass/liquid_glass.gdshader`, `glass_shadow.gdshader`, `liquid_glass_panel.gd`, `PERFORMANCE.md`, `project.godot`, `validation/performance/test_capture_strategy.gd`, `examples/media_player/media_player.gd`.

| Mechanism in source | Works on Godot 4.8 `gl_compatibility`? | Verdict for Sunline Rush |
|---|---|---|
| `rounded_rect_sdf` + central-diff gradient normal (`eps = 0.5`) | **Yes** (4 cheap ALU ops, zero texture taps) | **Adopt** — clamp `radius_px` to `min(half.x, half.y)` so pill `999px` never inverts |
| `hint_screen_texture, repeat_disable, filter_linear_mipmap` + `textureLod` | **Yes, with caveats** | **Adopt carefully** — `filter_linear_mipmap` rebuilds full mip chain every frame (multi-ms cost on mobile/iGPU per Godot `#108935`); high LOD alone can look blocky on GLES3/software GL (`#72823`, `#91474`). Use moderate LOD (`1.4–2.0`) + multi-tap spread. Also `hint_screen_texture` forces `alpha = 1.0` (`#78413`). |
| **49-tap `7×7` Gaussian loop** (`for y=-3..3; for x=-3..3`) | **Compiles, but too heavy for mobile** | **REJECT** — a `640×900` modal triggers **28.2M texture fetches/frame**. `PERFORMANCE.md` only benchmarked on Apple M4 Pro (Metal-backed OpenGL 4.1), NOT Android GLES 3.0 or software GL. Replace with **9-tap ring + 1-tap `LOW` fallback** (`5.4×` fewer taps). |
| **Hardcoded 3×3 color-fit matrices** (lines 69–144, e.g. `+211.7/255` red, `-95.3/255` green) | **Visually broken for our theme** | **REJECT** — linear regressions fitted strictly to Apple/GPUI white light-mode media player backgrounds. Destroys color harmony over golden-hour 3D scenes & dark obsidian-violet glass. Replace with luminance-preserving saturation lift + clean `mix(col, glass_tint.rgb, glass_tint.a)`. |
| `uniform vec2 screen_pixel_size` manual uniform | **Error-prone** | **REJECT** — shadows Godot's built-in `SCREEN_PIXEL_SIZE` and goes stale on `expand` resize. Use built-in `SCREEN_PIXEL_SIZE` directly. |
| Single shared framebuffer capture (`BackBufferCopy.COPY_MODE_VIEWPORT` on lowest-z visible peer) | **Yes** | **Adopt principle** — never stack one `BackBufferCopy` per card. Either place **zero** `BackBufferCopy` nodes (Godot performs 1 automatic full-screen copy before the first `hint_screen_texture` reader in draw order) or **one** `COPY_MODE_VIEWPORT` right before the glass layer. **Never** use `COPY_MODE_RECT` (stale/partial refresh bug, Godot `#111096`). |
| `interaction_energy` uniform (`0.0` idle, `0.48` hover, `1.0` pressed) | **Yes** | **Adopt** — drives crisp interactive glow lift on hover/focus/tap. |
| `glass_shadow.gdshader` Gaussian SDF outside glass (`exp(-outside^2 / (2*12^2))`) | **Yes** | **Optional** — cheap (zero screen read), or use `StyleBoxFlat` soft shadow behind the `ColorRect` for modals/pills. |
| Chromatic edge dispersion / diagonal sheen sweep | *(Not present in repo)* | **Add** — 2 conditional bevel-only R/B taps + GLES3-safe Gaussian sheen sweep. |

> **Critical GLSL ES 3.0 mobile bug avoided:** Never write `pow(negative, 2.0)` or `pow(0.0, y)` (undefined / NaN black streaks on Android Adreno/Mali!). Replace `pow(x, 2.0)` with `x * x`, `pow(x, 4.0)` with `(x * x) * (x * x)`, and guard fractional powers with `pow(max(x, 0.0001), p)`.
>
> **Critical fade-animation gotcha:** Capture `float parent_alpha = COLOR.a;` at line 1 of `fragment()` and output `mask * parent_alpha` so `modulate:a` modal fades work instead of staying locked opaque! Keep `ColorRect.color = Color.WHITE`; control frost opacity strictly via `glass_tint.a`.

### 1.2 `EvilBunnyMan/TweenFX` (MIT, `pushedAt: 2026-03-28`, 190★)
Inspected: `addons/TweenFX/TweenFX.gd`, `addons/TweenFX/TweenManager.gd`.
Concrete formulas extracted from source:
- **Anti-drift tracking (`TweenManager.gd`):** Track active tweens per `(node, anim_key)` and `.kill()` the prior tween before creating a new one; clean up on `finished` and `tree_exiting` (`CONNECT_ONE_SHOT`).
- **`press(0.3s, squash=0.8, overshoot=1.1)`** (lines 1046–1054): `0.24d` `TRANS_CUBIC EASE_OUT` squash → `0.45d` `TRANS_BACK EASE_OUT` overshoot → `0.30d` `TRANS_SINE EASE_OUT` settle. *(Too slow/cartoony at `0.3s / 0.8` for rapid mobile UI taps — tighten to `0.07s` down / `0.94` squash + `0.22s` release overshoot `1.06` below!)*
- **`pop_in(0.3s, overshoot=0.1)`** (lines 792–803): start `scale=0, alpha=0`; `scale → 1+overshoot` over `d` (`TRANS_BACK EASE_OUT`), then `scale → 1.0` over `0.33d`, parallel `modulate:a → orig` over `0.66d`. *(Tighten modal start scale to `0.86` instead of `0.0` so glass cards feel crisp & premium, never balloon-poppy!)*
- **`pop_out(0.3s, overshoot=0.1)`** (lines 806–814): `0.2d` `TRANS_BACK EASE_OUT` swell → `0.8d` `TRANS_BACK EASE_IN` shrink + parallel alpha `0`.
- **`squash` / `stretch(0.2s, amount=0.3)`** (lines 665–683): `0.5d` `TRANS_SINE` squash `(1+amt, 1-amt)` → `0.5d` return.
- **`glow_pulse(1.2s, scale_amt=0.05, alpha_amt=0.3)`** (lines 308–319): looping `0.5d` + `0.5d` `TRANS_SINE EASE_IN_OUT` on scale & alpha.
- **`float_bob(2.0s, height=5.0)`** (lines 297–305): looping `0.5d` + `0.5d` `TRANS_SINE EASE_IN_OUT`.
- **`impact_land(0.5s)`** (lines 940–952): `0.15d` `CUBIC OUT` `(1.4, 0.6)` → `0.20d` `BACK OUT` `(0.85, 1.2)` + `y-12` → `0.15d` `SINE` `(1.05, 0.97)` → `0.20d` settle.
- **`rubber_band(0.5s, strength=0.4)`** (lines 889–898): `0.3d` `CUBIC OUT` → `0.2d` `BACK OUT` → `0.2d` `SINE` → `0.3d` `ELASTIC OUT`.
- **`snap(0.1s, scale=1.3)`** (lines 686–699): `TRANS_BACK EASE_OUT` hold / `EASE_IN` release.
- **`headshake(0.5s, amount=8°, times=3)`** (lines 1083–1092): alternating `TRANS_SINE EASE_IN_OUT` rotations + `0.25d` `TRANS_BACK EASE_OUT` return (great for insufficient coins / error!).

### 1.3 `CiaNCI-Studio/UiJuicer` (MIT, `pushedAt: 2025-01-03`, 14★)
Inspected all 6 scripts (`Bouncer.gd`, `Fader.gd`, `bounce_button.gd`, `fadeButton.gd`, `fadeLabel.gd`, `timed_label.gd`):
- `Bouncer.gd`: Loops `AnimationPlayer` Bezier track on `..:position:y` with symmetric half-period tangents (`±BounceTime/2, ±BounceAmplitude`, default `1.0s`, `10px`). **Do NOT copy directly into containers** (fights container layout sort!) — use `offset_transform_position:y` with `Tween.TRANS_SINE` instead.
- `Fader.gd`: Simple linear `modulate:a` fade toggling `visible` before fade-in / after fade-out (`await tween.finished`). Note: `fadeButton.gd` and `fadeLabel.gd` have a minor duplicate line bug and default `FadeOut` arg to `FadeInTime`; skip wrapper nodes and write direct helper methods.
- `timed_label.gd`: Typewriter reveal (`Interval=0.2`, `±0.1`, pitch jitter `±0.2`). Useful concept for celebratory score tally ticks, not needed for core buttons.

### 1.4 Godot 4.8 Runtime Check (Verified via Local Binary)
Checked `/home/antigravity/.local/bin/godot4 --headless` (`4.8.stable.official.6b1d9928d`):
- `Tween.TransitionType` **includes `TRANS_SPRING`** in Godot 4.8:
  `["TRANS_LINEAR", "TRANS_SINE", "TRANS_QUINT", "TRANS_QUART", "TRANS_QUAD", "TRANS_EXPO", "TRANS_ELASTIC", "TRANS_CUBIC", "TRANS_CIRC", "TRANS_BOUNCE", "TRANS_BACK", "TRANS_SPRING"]`.
- **Container-safe transform mandate:** Never animate `position`, `scale`, or `rotation` on children of `VBoxContainer`/`HBoxContainer`/`GridContainer`/`MarginContainer`. Always enable `offset_transform_enabled = true`, `pivot_offset_ratio = Vector2(0.5, 0.5)`, and tween **`offset_transform_scale`**, **`offset_transform_position`**, and **`offset_transform_rotation`**.

---

## 2. `gl_compatibility`-Safe Liquid Glass `.gdshader` Blueprint

**Compile-verified on Godot 4.8-stable headless** (`Uniform count: 18`, zero `SHADER ERROR`). Ready for `@glass-ui` to adapt into `res://shaders/liquid_glass.gdshader`.

```glsl
shader_type canvas_item;
render_mode unshaded;

// Sunline Rush Liquid Glass (Godot 4.8 gl_compatibility / GLES 3.0 safe)
// 9-tap ring frosted blur (5.4x cheaper than 49-tap) + bevel refraction + subtle chroma + specular rim + sheen.
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear_mipmap;

uniform vec2 rect_size = vec2(320.0, 96.0);
uniform float radius_px : hint_range(0.0, 999.0) = 28.0;
uniform float aa_px : hint_range(0.5, 2.5) = 1.0;

uniform vec4 glass_tint : source_color = vec4(0.086, 0.075, 0.169, 0.68); // #16132B @ 68%
uniform vec4 rim_color : source_color = vec4(1.0, 0.976, 0.949, 1.0);      // #FFF9F2 sunlit ice
uniform vec4 rim_accent : source_color = vec4(0.369, 0.918, 0.831, 1.0);   // #5EEAD4 aqua-mint bounce

uniform float blur_lod : hint_range(0.0, 4.0) = 1.6;
uniform float blur_radius_px : hint_range(0.0, 12.0) = 3.5; // Set 0.0 on LOW quality for 1-tap mip frost
uniform float refraction_px : hint_range(0.0, 16.0) = 4.5;
uniform float chroma_px : hint_range(0.0, 4.0) = 1.2;       // Set 0.0 on LOW quality
uniform float saturation_boost : hint_range(0.8, 1.6) = 1.18;

uniform float border_width_px : hint_range(0.5, 4.0) = 1.5;
uniform float rim_strength : hint_range(0.0, 1.0) = 0.62;
uniform float bounce_strength : hint_range(0.0, 0.8) = 0.24;

// Set sheen_progress in [0.0, 1.5] to drive manually; leave < 0.0 for periodic auto sheen.
uniform float sheen_progress : hint_range(-1.0, 2.0) = -1.0;
uniform float auto_sheen_period : hint_range(0.0, 60.0) = 6.0; // Divides 3600s rollover cleanly
uniform float sheen_strength : hint_range(0.0, 0.6) = 0.16;
uniform float interaction_energy : hint_range(0.0, 1.0) = 0.0;

float sd_rounded_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - (half_size - vec2(r));
	return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r;
}

vec3 sample_frosted_9tap(vec2 uv, vec2 px, float lod, float spread_px) {
	vec2 lo = vec2(0.001);
	vec2 hi = vec2(0.999);
	if (spread_px <= 0.01) {
		return textureLod(screen_tex, clamp(uv, lo, hi), lod).rgb;
	}
	vec2 s1 = px * spread_px * 0.55;
	vec2 s2 = px * spread_px * 1.15;
	vec3 c = textureLod(screen_tex, clamp(uv, lo, hi), lod).rgb * 0.20;
	// Inner cardinal ring (4 taps * 0.12 = 0.48)
	c += textureLod(screen_tex, clamp(uv + vec2( s1.x,  0.0), lo, hi), lod).rgb * 0.12;
	c += textureLod(screen_tex, clamp(uv + vec2(-s1.x,  0.0), lo, hi), lod).rgb * 0.12;
	c += textureLod(screen_tex, clamp(uv + vec2( 0.0,  s1.y), lo, hi), lod).rgb * 0.12;
	c += textureLod(screen_tex, clamp(uv + vec2( 0.0, -s1.y), lo, hi), lod).rgb * 0.12;
	// Outer rotated diagonal ring (4 taps * 0.08 = 0.32)
	vec2 d = s2 * 0.7071;
	c += textureLod(screen_tex, clamp(uv + vec2( d.x,  d.y), lo, hi), lod).rgb * 0.08;
	c += textureLod(screen_tex, clamp(uv + vec2(-d.x,  d.y), lo, hi), lod).rgb * 0.08;
	c += textureLod(screen_tex, clamp(uv + vec2( d.x, -d.y), lo, hi), lod).rgb * 0.08;
	c += textureLod(screen_tex, clamp(uv + vec2(-d.x, -d.y), lo, hi), lod).rgb * 0.08;
	return c;
}

void fragment() {
	float parent_alpha = COLOR.a;
	vec2 safe_size = max(rect_size, vec2(2.0));
	vec2 half_size = safe_size * 0.5;
	float r = clamp(radius_px, 0.0, min(half_size.x, half_size.y));
	vec2 p = UV * safe_size - half_size;
	float sdf = sd_rounded_box(p, half_size, r);

	float mask = smoothstep(aa_px * 0.75, -aa_px * 0.75, sdf);
	if (mask <= 0.001) {
		COLOR = vec4(0.0); // Avoid discard to preserve mobile tile early-Z
	} else {
		float eps = 0.5;
		vec2 grad = vec2(
			sd_rounded_box(p + vec2(eps, 0.0), half_size, r) - sd_rounded_box(p - vec2(eps, 0.0), half_size, r),
			sd_rounded_box(p + vec2(0.0, eps), half_size, r) - sd_rounded_box(p - vec2(0.0, eps), half_size, r)
		);
		vec2 n = grad / max(length(grad), 0.0001);

		float bevel_w = clamp(min(r, 18.0), 4.0, 18.0);
		float edge = clamp(1.0 + sdf / bevel_w, 0.0, 1.0);
		float e2 = edge * edge;
		float lens = e2 * (3.0 - 2.0 * edge);

		vec2 base_uv = clamp(SCREEN_UV - n * (refraction_px * lens) * SCREEN_PIXEL_SIZE, vec2(0.001), vec2(0.999));
		vec3 col = sample_frosted_9tap(base_uv, SCREEN_PIXEL_SIZE, blur_lod, blur_radius_px);

		// Subtle chromatic edge hint strictly inside the beveled perimeter (2 extra taps).
		if (chroma_px > 0.01 && edge > 0.02) {
			vec2 ch = n * (chroma_px * lens) * SCREEN_PIXEL_SIZE;
			float c_lod = max(blur_lod - 0.5, 0.0);
			float cr = textureLod(screen_tex, clamp(base_uv + ch, vec2(0.001), vec2(0.999)), c_lod).r;
			float cb = textureLod(screen_tex, clamp(base_uv - ch, vec2(0.001), vec2(0.999)), c_lod).b;
			float ca_mix = lens * 0.55;
			col.r = mix(col.r, cr, ca_mix);
			col.b = mix(col.b, cb, ca_mix);
		}

		// Vibrancy-preserving frost + clean tint (zero light-mode fit matrices).
		float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
		col = mix(vec3(luma), col, saturation_boost) * 1.03;

		vec2 light_dir = vec2(-0.7071, -0.7071);
		float key_lit = clamp(dot(n, light_dir) * 0.5 + 0.5, 0.0, 1.0);
		float inner_frost = pow(max(edge, 0.0001), 2.2) * (0.04 + 0.08 * key_lit);
		float inner_shade = (e2 * e2) * (1.0 - key_lit) * 0.10;
		col = mix(col, glass_tint.rgb, glass_tint.a);
		col = mix(col, rim_color.rgb, inner_frost) * (1.0 - inner_shade);

		// Hairline top-left specular rim + subtle bottom-right bounce tint.
		float hairline = smoothstep(border_width_px + 0.75, 0.0, -sdf);
		float top_spec = pow(max(key_lit, 0.0001), 2.2) * hairline * rim_strength;
		float edge_base = hairline * 0.15;
		float bot_bounce = pow(max(1.0 - key_lit, 0.0001), 2.6) * hairline * bounce_strength;
		col = mix(col, rim_color.rgb, clamp(edge_base + top_spec, 0.0, 1.0));
		col = mix(col, rim_accent.rgb, clamp(bot_bounce, 0.0, 0.65));

		// Animated diagonal glass sheen sweep (GLES3-safe dd*dd Gaussian).
		float sheen_t = -1.0;
		if (sheen_progress >= 0.0) {
			sheen_t = sheen_progress;
		} else if (auto_sheen_period > 0.0) {
			float phase = fract(TIME / auto_sheen_period);
			if (phase < 0.28) {
				sheen_t = phase / 0.28;
			}
		}
		if (sheen_t >= 0.0 && sheen_t <= 1.5 && sheen_strength > 0.001) {
			float diag = UV.x * 0.76 + UV.y * 0.24;
			float center = mix(-0.25, 1.25, sheen_t);
			float dd = (diag - center) / 0.095;
			float band = exp(-(dd * dd));
			col = mix(col, rim_color.rgb, clamp(band * sheen_strength, 0.0, 0.45));
		}

		// Interactive hover / focus / press luminance lift.
		if (interaction_energy > 0.001) {
			float lift = interaction_energy * (0.055 + e2 * 0.12);
			col = mix(col, rim_color.rgb, clamp(lift, 0.0, 0.28));
		}

		COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), mask * parent_alpha);
	}
}
```

### Surface Presets & Quality Knobs
| Surface | `glass_tint` | `radius_px` | `blur_lod` / `blur_radius_px` | `refraction_px` / `chroma_px` | `rim_accent` | `sheen_strength` |
|---|---|---:|---:|---:|---|---:|
| **Modal / Drawer Sheet** | `#16132B` @ `0.72` | `30.0` | `1.8` / `4.0` | `5.0` / `1.2` | `#5EEAD4` (aqua) | `0.10` (or `auto_sheen_period=0.0`) |
| **HUD Resource Pill** | `#16132B` @ `0.62` | `999.0` | `1.5` / `3.0` | `4.0` / `1.0` | `#F7D774` (gold) | `0.14` (`period=6.0`) |
| **Bottom Dock Shell** | `#16132B` @ `0.58` | `32.0` | `1.6` / `3.5` | `4.5` / `1.0` | `#FF8E72` (coral) | `0.08` |
| **Glass Secondary Pill** | `#231E42` @ `0.62` | `999.0` | `1.4` / `2.5` | `3.5` / `0.9` | `#FFF9F2` (ice) | `0.16` |
| **LOW Quality Mode** | Same tint (+`0.06` alpha) | Same | `2.0` / `0.0` (**1-tap**) | `2.0` / `0.0` (**0 chroma taps**) | Same | `0.0` |

> **Wiring rule:** Place a `ColorRect` (`color = Color.WHITE`, `mouse_filter = MOUSE_FILTER_IGNORE`, `PRESET_FULL_RECT`) behind container content (`show_behind_parent = true` or child index `0`), bind `resized` → `mat.set_shader_parameter("rect_size", size)`. Keep **zero** `BackBufferCopy` nodes on child cards (one shared automatic copy per `CanvasLayer`). Note: if a glass button sits *inside* a glass modal sheet, use a translucent `StyleBoxFlat` on the inner button (or crisp solid gradient pill) so it doesn't trigger a redundant nested screen-read pass!

---

## 3. Modern Aesthetic Color Palette (WCAG Contrast Verified)

Replaces heavy dark-navy (`#141E36` + thick `#0B1222` cartoon outlines) with luminous **sunlit obsidian-violet frost**, **electric aqua-mint**, **vibrant coral-peach**, and **champagne gold** harmonized with the golden-hour 3D city (`#FFB06B` horizon, `#2A4F8C` zenith).

### 3.1 Glass Surfaces & Typography Ink (Alpha-Composited Against Live 3D Backdrops)
| Role | Hex / Alpha | Ink Color | Verified CR vs `cream_roof #F5EFE2` | Verified CR vs `sky_horizon #FFB06B` | Verified CR vs `sky_zenith #2A4F8C` | Verified CR vs `concrete #8E847A` |
|---|---|---|---:|---:|---:|---:|
| **Modal Frost Base** | `#16132B` @ `0.72` | Ice `#F8FAFC` | **7.41:1** | **9.19:1** | **14.47:1** | **11.74:1** |
| **Modal Muted Body** | `#16132B` @ `0.72` | Mist `#D8E0EE` | **5.84:1** | **7.24:1** | **11.40:1** | **9.25:1** |
| **Modal Accent Text (Mint)** | `#16132B` @ `0.72` | `#5EEAD4` | **5.24:1** | **6.50:1** | **10.23:1** | **8.30:1** |
| **Modal Accent Text (Gold)** | `#16132B` @ `0.72` | `#F7D774` | **5.51:1** | **6.83:1** | **10.76:1** | **8.73:1** |
| **HUD Pill Frost** | `#16132B` @ `0.62` | Ice `#F8FAFC` | **5.31:1** | **7.02:1** | **13.40:1** | **9.90:1** |
| **HUD Pill Label (Large/Bold)** | `#16132B` @ `0.62` | Mist `#D8E0EE` | **4.18:1*** | **5.53:1** | **10.56:1** | **7.80:1** |
| **Glass Dock** | `#16132B` @ `0.58–0.62` | Ice `#F8FAFC` | **5.31:1** *(at 0.62)* | **7.02:1** | **13.40:1** | **9.90:1** |

*\*Do NOT drop HUD/Dock frost alpha below `0.58` if small white text sits over sunlit sky or cream train roofs (`0.50` drops to `3.65:1` over `#F5EFE2`).*
*\*Do NOT use light translucent `#FFF7F0 @ 0.24` glass behind text (fails BOTH dark ink `3.96:1` over zenith AND white ink `1.51:1` over horizon!).*
*\*Reserve coral text `#FFB0A2` for badges/icons/large bold labels inside `0.72`-alpha modals (`4.42:1` over cream roof, `5.48–8.64:1` over sky/concrete).*

### 3.2 Interactive Pill Buttons & Semantic Accents
Replace thick `6–7px` cartoon bevel lips with sleek **`1.5px` luminous inner specular border + soft diffused drop shadow (`shadow_size = 10–14`, `alpha = 0.28–0.38`) + `2–3px` subtle bottom depth lip**.

| Role | Face Fill | Rim / Hover Top Sheen | Soft Bottom Depth | Label Ink | Verified CR |
|---|---|---|---|---|---:|
| **`PLAY` / Primary (Electric Aqua-Mint)** | `#2EE6B8` *(alt `#26D0BE`)* | `#A7FDE6` (`1.5px` rim) | `#0F8C78` (`3px` subtle lip) | Deep Obsidian `#0B1924` | **11.14:1** *(alt **9.29:1**)* |
| **Secondary Action (Coral-Peach)** | `#FF8E72` | `#FFD2C4` (`1.5px` rim) | `#C24B3B` (`3px`) | Deep Plum `#1A1024` | **8.19:1** |
| **Upgrade / Shop / Coins (Champagne Gold)** | `#F7CB56` | `#FFF0B8` (`1.5px` rim) | `#B8861A` (`3px`) | Deep Plum `#1A1328` | **11.67:1** |
| **Active / Selected / Revive (Iris-Violet)** | `#5D4BE6` | `#B7AEFF` (`1.5px` rim) | `#36299E` (`3px`) | Ice White `#F8FAFC` | **5.55:1** |
| **Danger / Reset / Close (Coral-Rose)** | `#C93B4E` | `#FFA3B0` (`1.5px` rim) | `#7D1D2C` (`3px`) | Warm Ice `#FFF8F5` | **4.74:1** |
| **Equipped / Maxed / Claimed (Soft Mint Glass)** | `#133A36` (opaque!) | `#5EEAD4` (`1.5px` rim) | `#0A2422` (`2px`) | Aqua Mint `#5EEAD4` | **8.42:1** |
| **Disabled (Opaque Slate-Violet)** | `#2D2A42` | `#464164` (`1.5px` rim) | `#1D1B2E` (`2px`) | Cool Mist `#9EA6BE` | **5.69:1** |
| **Hairline Specular Glass Rim** | — | `#FFF9F2` @ `55%` top-left / `#5EEAD4` @ `22%` bot-right | — | — | Decorative |
| **Focus Ring (Gamepad/Keyboard)** | — | `#FFF9F2` (`2.5px` outer ring + `1.03` scale) | — | — | Distinct non-color cue |

> **Rule:** Never put white text on `#2EE6B8`, `#FF8E72`, or `#F7CB56` — always pair luminous fills with `#0B1924` / `#1A1024` / `#1A1328` deep ink!

---

## 4. Rounder Pill Geometry (`720×1280` Portrait)

| Component | Corner Radius | Height / Min Touch Target | Border & Soft Shadow (`StyleBoxFlat` / Shader) |
|---|---:|---:|---|
| Primary `PLAY` / `PLAY AGAIN` / `REVIVE` | **`999px`** (full capsule pill) | `84–88 px` H × `280–340 px` W | `1.5–2px` luminous top-left rim, `3px` subtle bottom lip, `shadow_size=18`, `shadow_color=#2EE6B8 @ 0.28` glow |
| Secondary CTA / Action Pills (`BUY`, `EQUIP`, `RESUME`) | **`999px`** (capsule pill) | `56–68 px` H (`≥72 px` hit padding) | `1.5px` rim, `2px` lip, `shadow_size=10`, `shadow_offset=(0, 5)` |
| Top Resource Pills & Hoverboard Pill | **`999px`** | `52–58 px` H | Shader glass (`#16132B @ 0.62`) + crisp `1.5px` specular rim |
| Icon Buttons (Pause, Settings, Mute, Close `X`, `↺/↻`) | **`999px`** (perfect circle) | `56–64 px` visual (`≥72×72 px` hit!) | Glass pill or Coral-Rose circle (`X`) |
| Bottom Dock / Nav Shell | **`32 px`** | `88–98 px` H | Glass dock `#16132B @ 0.62`, internal tiles `24 px` radius |
| Modal Cards / Drawers (`UPGRADES`, `MISSIONS`, `SETTINGS`, `PAUSE`, `GAME_OVER`, `SHOWROOM`) | **`30–32 px`** | Width `≤ 660 px` (`30 px` side safe pad) | Glass frost `#16132B @ 0.72`, `shadow_size=24`, `shadow_offset=(0, 12)`, `shadow_color=#090714 @ 0.42` |
| Nested Sub-Cards (Skins, Boards, Upgrades, Mission rows) | **`24 px`** | Comfortable `16 px` inner padding | `#231E42 @ 0.74` + `1px` `#FFF9F2 @ 0.14` rim (selected: `2px` `#5EEAD4` or `#F7CB56` glow border!) |
| Progress Bars (Missions, Power-Up Timers) | **`999px`** | `12–14 px` track height | Track `#100D22 @ 0.78`, Fill `#2EE6B8` → `#5EEAD4` / `#F7CB56` |

---

## 5. Exact Motion Curves (Godot 4.8 Tweens — Container-Safe!)

**Invariant:** Always set `ctrl.offset_transform_enabled = true` and `ctrl.pivot_offset_ratio = Vector2(0.5, 0.5)`. Track & kill prior tweens per `(node, anim_key)` (like `TweenFX/TweenManager.gd`) so rapid taps never drift!

| Interaction | Property | From → To | Duration | Transition & Ease | Source Basis |
|---|---|---|---:|---|---|
| **Button Press Down** | `offset_transform_scale` | `current → Vector2(0.94, 0.94)` | `0.07s` | `TRANS_CUBIC` · `EASE_OUT` | Tightened `TweenFX.press` |
| *(parallel on shader)* | `interaction_energy` | `→ 1.0` | `0.07s` | `TRANS_QUAD` · `EASE_OUT` | `godot-liquid-glass` |
| **Button Spring Release** | `offset_transform_scale` | `0.94 → 1.05 → 1.0` | `0.14s` + `0.12s` *(or single `0.24s` `TRANS_SPRING`)* | `TRANS_BACK EASE_OUT` → `TRANS_SINE EASE_OUT` *(alt: `TRANS_SPRING EASE_OUT`)* | `TweenFX.press` (`0.24d/0.45d/0.30d` retuned for snappy mobile feel) |
| *(hover/focus enter)* | `offset_transform_scale` + `interaction_energy` | `→ (1.03, 1.03)` / `→ 0.45` | `0.12s` | `TRANS_CUBIC EASE_OUT` | `godot-liquid-glass` + `art_direction §5.2` |
| **Modal Open (Sheet)** | `modulate:a` + `offset_transform_scale` + `offset_transform_position:y` | `a:0→1`, `s:0.88→1.0`, `y:+26→0` | `0.24s` (fade `0.18s`) | `TRANS_BACK EASE_OUT` (`scale/y`), `TRANS_CUBIC EASE_OUT` (`alpha`) | Retuned `TweenFX.pop_in` (no `0→1` balloon pop) |
| **Modal Close (Sheet)** | `modulate:a` + `offset_transform_scale` + `offset_transform_position:y` | `a:1→0`, `s:1.0→0.92`, `y:0→+18` | `0.16s` | `TRANS_CUBIC EASE_IN` | Snappier than `TweenFX.pop_out` |
| **Staggered Card Pop-In** | `modulate:a` + `offset_transform_scale` + `offset_transform_position:y` | `a:0→1`, `s:0.90→1.0`, `y:+20→0` | `0.22s` per card, **`0.045s` stagger** (`cap ≤ 0.27s` total!) | `TRANS_BACK EASE_OUT` | `TweenFX.pop_in` + staggered cadence |
| **`PLAY` CTA Idle Pulse** | `offset_transform_scale` | `1.00 ↔ 1.035` loop | `1.8s` (`0.9s` up / `0.9s` down) | `TRANS_SINE EASE_IN_OUT` | `TweenFX.glow_pulse` (gentle, no dizzy alpha flicker!) |
| **Glass Sheen Sweep** | shader `sheen_progress` | `0.0 → 1.0` | `0.95s` sweep, every `6.0s` (or on modal open!) | `TRANS_QUINT EASE_IN_OUT` *(auto shader mode uses linear `phase/0.28`)* | New for `liquid_glass.gdshader` |
| **Coin Counter Pop** | `offset_transform_scale` | `1.0 → 1.18 → 1.0` | `0.06s` + `0.14s` | `TRANS_BACK EASE_OUT` → `TRANS_SINE EASE_OUT` | `TweenFX.snap` |
| **Near-Miss / Combo Toast** | `offset_transform_scale` + `y` + `modulate:a` | `s:0.70→1.08→1.0` (`0.18s`), float `y:0→-42` (`0.85s`), fade out last `0.25s` | `0.85s` total | `TRANS_BACK EASE_OUT` (in), `TRANS_CUBIC EASE_OUT` (rise) | `TweenFX.pop_in` + `float_bob` |
| **Error / Insufficient Coins** | `offset_transform_rotation` (or `x` nudge) | `±5°` × 3 toggles → `0°` | `0.30s` total | `TRANS_SINE EASE_IN_OUT` → `TRANS_BACK EASE_OUT` | `TweenFX.headshake` |
| **Swipe Hint Fade (Run Start)** | `modulate:a` | Hold `1.0` (`1.6s`) → fade `0.0` (`0.9s`) | `2.5s` total, then hide | `TRANS_CUBIC EASE_IN` | `UiJuicer.Fader` |
| **Power-Up Timer Drain** | `value` (pill bar) + low-time pulse `<2.5s` | smooth `0→1` drain; pulse `1.0↔1.08` @ `0.45s` | continuous | `TRANS_SINE EASE_IN_OUT` | `TweenFX.glow_pulse` |

> **Accessibility / Readability note:** During `PLAYING`, pause background sheen sweeps on active HUD pills or lower `sheen_strength` to `0.08` so peripheral flashes never distract from approaching red/cream hazard barriers.
