extends SceneTree
## Programmatically builds and saves res://ui/theme.tres for Sunline Rush (720x1280 portrait).
## Modern Liquid Glass aesthetic palette (WCAG verified in workspace/findings/glass_and_motion_spec.md).
## Run with:
##   /home/antigravity/.local/bin/godot4 --headless --path /home/antigravity/SunlineRush --script res://tests/build_theme.gd

const OUT_PATH := "res://ui/theme.tres"

# Modern sunlit obsidian-violet glass + luminous accents (WCAG verified)
const C_ICE := Color("#F8FAFC")
const C_MIST := Color("#D8E0EE")
const C_SUN_ICE := Color("#FFF9F2")
const C_OBSIDIAN := Color("#0B1924")
const C_PLUM := Color("#1A1024")
const C_PLUM_GOLD := Color("#1A1328")
const C_SHADOW_VIOLET := Color(0.035, 0.027, 0.078, 0.38)

# Primary CTAs — Electric Aqua-Mint (#2EE6B8 w/ #0B1924 ink = 11.14:1 CR)
const C_MINT_FILL := Color("#2EE6B8")
const C_MINT_HOVER := Color("#54F0C9")
const C_MINT_PRESS := Color("#1FD0A3")
const C_MINT_RIM := Color("#A7FDE6")
const C_MINT_LIP := Color("#0F8C78")

# Secondary CTAs — Coral-Peach (#FF8E72 w/ #1A1024 ink = 8.19:1 CR)
const C_CORAL_FILL := Color("#FF8E72")
const C_CORAL_HOVER := Color("#FFA68F")
const C_CORAL_PRESS := Color("#EB7357")
const C_CORAL_RIM := Color("#FFD2C4")
const C_CORAL_LIP := Color("#C24B3B")

# Premium / Unlock / Rewards — Champagne Gold (#F7CB56 w/ #1A1328 ink = 11.67:1 CR)
const C_GOLD_FILL := Color("#F7CB56")
const C_GOLD_HOVER := Color("#FCD877")
const C_GOLD_PRESS := Color("#E0B23A")
const C_GOLD_RIM := Color("#FFF0B8")
const C_GOLD_LIP := Color("#B8861A")

# Selected / Revive — Iris-Violet (#5D4BE6 w/ #F8FAFC ink = 5.55:1 CR)
const C_VIOLET_FILL := Color("#5D4BE6")
const C_VIOLET_HOVER := Color("#7161EE")
const C_VIOLET_PRESS := Color("#4B39CC")
const C_VIOLET_RIM := Color("#B7AEFF")
const C_VIOLET_LIP := Color("#36299E")

# Aqua-Sky accent (#5EEAD4 w/ #0B1924 ink = 11.8:1 CR)
const C_AQUA_FILL := Color("#5EEAD4")
const C_AQUA_HOVER := Color("#80F2E1")
const C_AQUA_PRESS := Color("#3FD4BE")
const C_AQUA_RIM := Color("#CCFBF1")
const C_AQUA_LIP := Color("#0F8578")

# Danger / Close / Reset — Coral-Rose (#C93B4E w/ #FFF8F5 ink = 4.74:1 CR)
const C_ROSE_FILL := Color("#C93B4E")
const C_ROSE_HOVER := Color("#DC4D60")
const C_ROSE_PRESS := Color("#AD2C3D")
const C_ROSE_RIM := Color("#FFA3B0")
const C_ROSE_LIP := Color("#7D1D2C")
const C_ROSE_TEXT := Color("#FFF8F5")

# Neutral translucent glass pill button / panel
const C_GLASS_BTN := Color(0.149, 0.129, 0.275, 0.80)      # #262146 @ 80%
const C_GLASS_BTN_HOV := Color(0.200, 0.173, 0.357, 0.88)
const C_GLASS_BTN_PRS := Color(0.106, 0.090, 0.208, 0.88)
const C_GLASS_BTN_RIM := Color(1.0, 0.976, 0.949, 0.34)
const C_GLASS_BTN_LIP := Color(0.063, 0.051, 0.133, 0.92)

const C_PILL_BG := Color(0.086, 0.075, 0.169, 0.68)        # #16132B @ 68%
const C_PILL_RIM := Color(1.0, 0.976, 0.949, 0.30)

const C_FROST_MODAL := Color(0.086, 0.075, 0.169, 0.78)    # #16132B @ 78%
const C_FROST_CARD := Color(0.137, 0.118, 0.259, 0.76)     # #231E42 @ 76%
const C_FROST_CARD_SEL := Color(0.169, 0.145, 0.322, 0.88) # #2B2552 @ 88%
const C_FROST_RIM := Color(1.0, 0.976, 0.949, 0.18)

# Opaque Mint Equipped / Maxed / Claimed (#133A36 / #5EEAD4 = 8.42:1 CR)
const C_EQ_BG := Color("#133A36")
const C_EQ_HOVER := Color("#194B45")
const C_EQ_PRESS := Color("#0E2C29")
const C_EQ_RIM := Color("#5EEAD4")
const C_EQ_LIP := Color("#0A2422")

# Opaque Disabled (#2D2A42 / #9EA6BE = 5.69:1 CR)
const C_DIS_BG := Color("#2D2A42")
const C_DIS_RIM := Color("#4A446B")
const C_DIS_LIP := Color("#1D1B2E")
const C_DIS_TEXT := Color("#9EA6BE")


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://ui"))
	var theme := _build_theme()
	var err := ResourceSaver.save(theme, OUT_PATH)
	if err != OK:
		push_error("Failed to save theme to %s (err=%d)" % [OUT_PATH, err])
		quit(1)
		return
	print("Saved modern Liquid Glass theme to %s" % OUT_PATH)
	quit(0)


func _make_rubik(weight: float) -> FontVariation:
	var base := load("res://assets/fonts/Rubik.ttf") as FontFile
	var fv := FontVariation.new()
	fv.base_font = base
	var ts := TextServerManager.get_primary_interface()
	fv.variation_opentype = {ts.name_to_tag("wght"): weight}
	return fv


func _make_glass_pill_box(
	fill: Color,
	border: Color,
	radius: int = 999,
	border_top: int = 2,
	border_side: int = 2,
	border_bot: int = 3,
	pad_h: int = 20,
	pad_top: int = 10,
	pad_bottom: int = 13,
	shadow_col: Color = C_SHADOW_VIOLET,
	shadow_size: int = 12,
	shadow_off_y: float = 6.0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.border_width_left = border_side
	sb.border_width_top = border_top
	sb.border_width_right = border_side
	sb.border_width_bottom = border_bot
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 16
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_top
	sb.content_margin_bottom = pad_bottom
	sb.shadow_color = shadow_col
	sb.shadow_size = shadow_size
	sb.shadow_offset = Vector2(0.0, shadow_off_y)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.2
	return sb


func _make_focus_ring(radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.draw_center = false
	sb.border_color = C_SUN_ICE
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 16
	sb.expand_margin_left = 4
	sb.expand_margin_right = 4
	sb.expand_margin_top = 4
	sb.expand_margin_bottom = 4
	sb.anti_aliasing = true
	return sb


func _register_pill_button(
	theme: Theme,
	type_name: String,
	font: Font,
	font_size: int,
	text_color: Color,
	fill: Color,
	hover_fill: Color,
	press_fill: Color,
	rim_col: Color,
	lip_col: Color,
	radius: int = 999,
	pad_h: int = 20,
	pad_top: int = 10,
	pad_bottom: int = 13,
	glow_col: Color = C_SHADOW_VIOLET,
	glow_size: int = 12,
	lip_w: int = 3
) -> void:
	if type_name != "Button":
		theme.set_type_variation(type_name, "Button")

	var normal := _make_glass_pill_box(fill, rim_col, radius, 2, 1, lip_w, pad_h, pad_top, pad_bottom, glow_col, glow_size, 6.0)
	var hover := _make_glass_pill_box(hover_fill, rim_col.lightened(0.08), radius, 2, 2, lip_w, pad_h, pad_top, pad_bottom, glow_col, glow_size + 4, 7.0)
	var pressed := _make_glass_pill_box(press_fill, lip_col, radius, 1, 1, 2, pad_h, pad_top + 2, maxi(6, pad_bottom - 2), C_SHADOW_VIOLET, 6, 2.0)
	var disabled := _make_glass_pill_box(C_DIS_BG, C_DIS_RIM, radius, 1, 1, 2, pad_h, pad_top, pad_bottom - 1, Color(0.04, 0.03, 0.08, 0.25), 6, 3.0)
	var focus := _make_focus_ring(radius)

	theme.set_stylebox("normal", type_name, normal)
	theme.set_stylebox("hover", type_name, hover)
	theme.set_stylebox("hover_pressed", type_name, pressed)
	theme.set_stylebox("pressed", type_name, pressed)
	theme.set_stylebox("disabled", type_name, disabled)
	theme.set_stylebox("focus", type_name, focus)

	theme.set_font("font", type_name, font)
	theme.set_font_size("font_size", type_name, font_size)
	theme.set_color("font_color", type_name, text_color)
	theme.set_color("font_hover_color", type_name, text_color)
	theme.set_color("font_focus_color", type_name, text_color)
	theme.set_color("font_pressed_color", type_name, text_color)
	theme.set_color("font_hover_pressed_color", type_name, text_color)
	theme.set_color("font_disabled_color", type_name, C_DIS_TEXT)
	theme.set_color("font_outline_color", type_name, Color(0, 0, 0, 0))
	theme.set_constant("outline_size", type_name, 0)
	theme.set_constant("h_separation", type_name, 8)


func _make_circle_icon(size_px: int, fill: Color, border: Color, border_w: float, outer_rim: Color = Color("#16132B")) -> ImageTexture:
	# 4x supersampled SDF anti-aliased circle downsampled via Lanczos
	var ss := 4
	var hi := size_px * ss
	var img := Image.create(hi, hi, false, Image.FORMAT_RGBA8)
	var center := Vector2(hi * 0.5, hi * 0.5)
	var rim_r := hi * 0.5 - 2.0 * ss
	var rim_w := 1.2 * ss
	var outer_r := rim_r - rim_w
	var inner_r := outer_r - border_w * ss
	var aa_w := 1.2 * ss
	for y in hi:
		for x in hi:
			var p := Vector2(x + 0.5, y + 0.5)
			var d := p.distance_to(center)
			if d > rim_r + aa_w:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			var ny := clampf((p.y - (center.y - inner_r)) / maxf(inner_r * 2.0, 1.0), 0.0, 1.0)
			var face := fill.lerp(fill.darkened(0.05), ny * ny)
			var col := face
			var t_border := clampf((d - (inner_r - aa_w * 0.5)) / aa_w, 0.0, 1.0)
			col = col.lerp(border, t_border)
			var t_rim := clampf((d - (outer_r - aa_w * 0.5)) / aa_w, 0.0, 1.0)
			col = col.lerp(outer_rim, t_rim)
			var alpha := clampf((rim_r + aa_w * 0.5 - d) / aa_w, 0.0, 1.0)
			col.a *= alpha
			img.set_pixel(x, y, col)
	img.resize(size_px, size_px, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)


func _build_theme() -> Theme:
	var theme := Theme.new()
	var font_display := load("res://assets/fonts/LilitaOne.ttf") as FontFile
	var font_semi := _make_rubik(600.0)
	var font_bold := _make_rubik(700.0)
	var font_black := _make_rubik(800.0)

	theme.default_font = font_bold
	theme.default_font_size = 20

	# Clean modern typography (no heavy dark-navy cartoon outlines!)
	theme.set_font("font", "Label", font_bold)
	theme.set_font_size("font_size", "Label", 20)
	theme.set_color("font_color", "Label", C_ICE)
	theme.set_color("font_outline_color", "Label", Color(0.086, 0.075, 0.169, 0.85))

	theme.set_type_variation("DisplayLabel", "Label")
	theme.set_font("font", "DisplayLabel", font_display)
	theme.set_font_size("font_size", "DisplayLabel", 36)
	theme.set_color("font_color", "DisplayLabel", C_ICE)
	theme.set_color("font_outline_color", "DisplayLabel", Color(0.086, 0.075, 0.169, 0.72))
	theme.set_constant("outline_size", "DisplayLabel", 2)
	theme.set_color("font_shadow_color", "DisplayLabel", Color(0.05, 0.04, 0.12, 0.55))
	theme.set_constant("shadow_offset_x", "DisplayLabel", 0)
	theme.set_constant("shadow_offset_y", "DisplayLabel", 3)

	theme.set_type_variation("HeadingLabel", "Label")
	theme.set_font("font", "HeadingLabel", font_display)
	theme.set_font_size("font_size", "HeadingLabel", 32)
	theme.set_color("font_color", "HeadingLabel", C_ICE)
	theme.set_color("font_outline_color", "HeadingLabel", Color(0.086, 0.075, 0.169, 0.65))
	theme.set_constant("outline_size", "HeadingLabel", 1)
	theme.set_color("font_shadow_color", "HeadingLabel", Color(0.05, 0.04, 0.12, 0.45))
	theme.set_constant("shadow_offset_x", "HeadingLabel", 0)
	theme.set_constant("shadow_offset_y", "HeadingLabel", 2)

	theme.set_type_variation("MetricLabel", "Label")
	theme.set_font("font", "MetricLabel", font_black)
	theme.set_font_size("font_size", "MetricLabel", 21)
	theme.set_color("font_color", "MetricLabel", C_ICE)
	theme.set_color("font_outline_color", "MetricLabel", Color(0.086, 0.075, 0.169, 0.60))
	theme.set_constant("outline_size", "MetricLabel", 0)

	theme.set_type_variation("MutedLabel", "Label")
	theme.set_font("font", "MutedLabel", font_semi)
	theme.set_font_size("font_size", "MutedLabel", 15)
	theme.set_color("font_color", "MutedLabel", C_MIST)

	# Full-capsule modern rounded pill buttons (999px radius + luminous rims + soft shadows!)
	_register_pill_button(
		theme, "Button", font_bold, 19, C_ICE,
		C_GLASS_BTN, C_GLASS_BTN_HOV, C_GLASS_BTN_PRS, C_GLASS_BTN_RIM, C_GLASS_BTN_LIP,
		999, 18, 10, 12, C_SHADOW_VIOLET, 10, 2
	)
	_register_pill_button(
		theme, "PlayButton", font_display, 38, C_OBSIDIAN,
		C_MINT_FILL, C_MINT_HOVER, C_MINT_PRESS, C_MINT_RIM, C_MINT_LIP,
		999, 32, 12, 15, Color(0.18, 0.90, 0.72, 0.34), 20, 4
	)
	_register_pill_button(
		theme, "MintButton", font_display, 23, C_OBSIDIAN,
		C_MINT_FILL, C_MINT_HOVER, C_MINT_PRESS, C_MINT_RIM, C_MINT_LIP,
		999, 20, 10, 13, Color(0.18, 0.90, 0.72, 0.26), 14, 3
	)
	# Preserve legacy variation names mapped to the modern luminous palette
	_register_pill_button(
		theme, "GreenButton", font_display, 23, C_OBSIDIAN,
		C_MINT_FILL, C_MINT_HOVER, C_MINT_PRESS, C_MINT_RIM, C_MINT_LIP,
		999, 20, 10, 13, Color(0.18, 0.90, 0.72, 0.26), 14, 3
	)
	_register_pill_button(
		theme, "CoralButton", font_display, 23, C_PLUM,
		C_CORAL_FILL, C_CORAL_HOVER, C_CORAL_PRESS, C_CORAL_RIM, C_CORAL_LIP,
		999, 20, 10, 13, Color(1.0, 0.56, 0.45, 0.26), 14, 3
	)
	_register_pill_button(
		theme, "OrangeButton", font_display, 23, C_PLUM,
		C_CORAL_FILL, C_CORAL_HOVER, C_CORAL_PRESS, C_CORAL_RIM, C_CORAL_LIP,
		999, 20, 10, 13, Color(1.0, 0.56, 0.45, 0.26), 14, 3
	)
	_register_pill_button(
		theme, "GoldButton", font_display, 23, C_PLUM_GOLD,
		C_GOLD_FILL, C_GOLD_HOVER, C_GOLD_PRESS, C_GOLD_RIM, C_GOLD_LIP,
		999, 20, 10, 13, Color(0.97, 0.80, 0.34, 0.28), 14, 3
	)
	_register_pill_button(
		theme, "VioletButton", font_display, 23, C_ICE,
		C_VIOLET_FILL, C_VIOLET_HOVER, C_VIOLET_PRESS, C_VIOLET_RIM, C_VIOLET_LIP,
		999, 22, 10, 13, Color(0.365, 0.294, 0.902, 0.34), 16, 3
	)
	_register_pill_button(
		theme, "BlueButton", font_display, 22, C_ICE,
		C_VIOLET_FILL, C_VIOLET_HOVER, C_VIOLET_PRESS, C_VIOLET_RIM, C_VIOLET_LIP,
		999, 18, 10, 13, Color(0.365, 0.294, 0.902, 0.30), 14, 3
	)
	_register_pill_button(
		theme, "CyanButton", font_display, 23, C_OBSIDIAN,
		C_AQUA_FILL, C_AQUA_HOVER, C_AQUA_PRESS, C_AQUA_RIM, C_AQUA_LIP,
		999, 20, 10, 13, Color(0.369, 0.918, 0.831, 0.26), 14, 3
	)
	_register_pill_button(
		theme, "DangerButton", font_display, 21, C_ROSE_TEXT,
		C_ROSE_FILL, C_ROSE_HOVER, C_ROSE_PRESS, C_ROSE_RIM, C_ROSE_LIP,
		999, 18, 10, 12, Color(0.788, 0.231, 0.306, 0.26), 12, 3
	)
	_register_pill_button(
		theme, "ErrorButton", font_display, 21, C_ROSE_TEXT,
		C_ROSE_FILL, C_ROSE_HOVER, C_ROSE_PRESS, C_ROSE_RIM, C_ROSE_LIP,
		999, 18, 10, 12, Color(0.788, 0.231, 0.306, 0.22), 10, 3
	)
	_register_pill_button(
		theme, "IconPillButton", font_bold, 18, C_ICE,
		C_PILL_BG, C_GLASS_BTN_HOV, C_GLASS_BTN_PRS, C_PILL_RIM, C_GLASS_BTN_LIP,
		999, 12, 8, 10, C_SHADOW_VIOLET, 12, 2
	)

	# Dock tile buttons (rounder 24px frosted-accent pills inside the glass dock shell!)
	_register_pill_button(
		theme, "DockCyanButton", font_display, 21, C_OBSIDIAN,
		C_AQUA_FILL, C_AQUA_HOVER, C_AQUA_PRESS, C_AQUA_RIM, C_AQUA_LIP,
		26, 12, 10, 12, Color(0.369, 0.918, 0.831, 0.24), 12, 3
	)
	_register_pill_button(
		theme, "DockCoralButton", font_display, 21, C_PLUM,
		C_CORAL_FILL, C_CORAL_HOVER, C_CORAL_PRESS, C_CORAL_RIM, C_CORAL_LIP,
		26, 12, 10, 12, Color(1.0, 0.56, 0.45, 0.24), 12, 3
	)
	_register_pill_button(
		theme, "DockGoldButton", font_display, 21, C_PLUM_GOLD,
		C_GOLD_FILL, C_GOLD_HOVER, C_GOLD_PRESS, C_GOLD_RIM, C_GOLD_LIP,
		26, 12, 10, 12, Color(0.97, 0.80, 0.34, 0.26), 12, 3
	)

	# EquippedButton: opaque deep-mint glass pill with crisp #5EEAD4 aqua-mint rim (8.42:1 CR)
	theme.set_type_variation("EquippedButton", "Button")
	var eq_normal := _make_glass_pill_box(C_EQ_BG, C_EQ_RIM, 999, 2, 2, 2, 20, 10, 12, Color(0.18, 0.90, 0.72, 0.16), 10, 3.0)
	var eq_hover := _make_glass_pill_box(C_EQ_HOVER, C_EQ_RIM, 999, 2, 2, 2, 20, 10, 12, Color(0.18, 0.90, 0.72, 0.22), 12, 3.0)
	var eq_press := _make_glass_pill_box(C_EQ_PRESS, C_EQ_RIM, 999, 2, 2, 2, 20, 11, 11, C_EQ_LIP, 6, 2.0)
	theme.set_stylebox("normal", "EquippedButton", eq_normal)
	theme.set_stylebox("hover", "EquippedButton", eq_hover)
	theme.set_stylebox("pressed", "EquippedButton", eq_press)
	theme.set_stylebox("hover_pressed", "EquippedButton", eq_press)
	theme.set_stylebox("disabled", "EquippedButton", eq_normal)
	theme.set_stylebox("focus", "EquippedButton", _make_focus_ring(999))
	theme.set_font("font", "EquippedButton", font_display)
	theme.set_font_size("font_size", "EquippedButton", 22)
	theme.set_color("font_color", "EquippedButton", C_EQ_RIM)
	theme.set_color("font_hover_color", "EquippedButton", C_EQ_RIM)
	theme.set_color("font_focus_color", "EquippedButton", C_EQ_RIM)
	theme.set_color("font_pressed_color", "EquippedButton", C_EQ_RIM)
	theme.set_color("font_hover_pressed_color", "EquippedButton", C_EQ_RIM)
	theme.set_color("font_disabled_color", "EquippedButton", C_EQ_RIM)
	theme.set_color("icon_normal_color", "EquippedButton", C_EQ_RIM)
	theme.set_color("icon_hover_color", "EquippedButton", C_EQ_RIM)
	theme.set_color("icon_pressed_color", "EquippedButton", C_EQ_RIM)
	theme.set_color("icon_disabled_color", "EquippedButton", C_EQ_RIM)
	theme.set_constant("h_separation", "EquippedButton", 10)

	# Translucent obsidian-violet glass fallback panels + nested sub-cards (24px rounded, crisp rim!)
	var default_panel := _make_glass_pill_box(C_FROST_MODAL, C_FROST_RIM, 28, 1, 1, 2, 18, 16, 18, C_SHADOW_VIOLET, 18, 8.0)
	theme.set_stylebox("panel", "PanelContainer", default_panel)

	theme.set_type_variation("HudPill", "PanelContainer")
	var pill_sb := _make_glass_pill_box(C_PILL_BG, C_PILL_RIM, 999, 1, 1, 2, 14, 6, 8, C_SHADOW_VIOLET, 12, 5.0)
	theme.set_stylebox("panel", "HudPill", pill_sb)

	theme.set_type_variation("ModalPanel", "PanelContainer")
	var modal_sb := _make_glass_pill_box(C_FROST_MODAL, C_PILL_RIM, 30, 2, 1, 2, 22, 20, 22, Color(0.035, 0.027, 0.078, 0.44), 24, 12.0)
	theme.set_stylebox("panel", "ModalPanel", modal_sb)

	theme.set_type_variation("DrawerPanel", "PanelContainer")
	var drawer_sb := _make_glass_pill_box(C_FROST_MODAL, C_PILL_RIM, 32, 2, 1, 2, 18, 16, 18, Color(0.035, 0.027, 0.078, 0.44), 22, 10.0)
	theme.set_stylebox("panel", "DrawerPanel", drawer_sb)

	theme.set_type_variation("ItemCard", "PanelContainer")
	var card_sb := _make_glass_pill_box(C_FROST_CARD, Color(1.0, 0.976, 0.949, 0.16), 24, 1, 1, 2, 14, 14, 14, Color(0.03, 0.02, 0.07, 0.24), 8, 4.0)
	theme.set_stylebox("panel", "ItemCard", card_sb)

	theme.set_type_variation("ItemCardSelected", "PanelContainer")
	var card_sel_sb := _make_glass_pill_box(C_FROST_CARD_SEL, C_AQUA_FILL, 24, 2, 2, 3, 14, 14, 14, Color(0.369, 0.918, 0.831, 0.22), 14, 5.0)
	theme.set_stylebox("panel", "ItemCardSelected", card_sel_sb)

	# HSlider (sleek capsule rail + aqua-mint/gold fill + SDF pearl knob)
	var slider_track := StyleBoxFlat.new()
	slider_track.bg_color = Color(0.063, 0.051, 0.133, 0.82)
	slider_track.border_color = Color(1.0, 0.976, 0.949, 0.18)
	slider_track.set_border_width_all(1)
	slider_track.set_corner_radius_all(999)
	slider_track.corner_detail = 12
	slider_track.content_margin_top = 7
	slider_track.content_margin_bottom = 7

	var slider_fill := StyleBoxFlat.new()
	slider_fill.bg_color = C_MINT_FILL
	slider_fill.border_color = C_MINT_RIM
	slider_fill.border_width_top = 1
	slider_fill.set_corner_radius_all(999)
	slider_fill.corner_detail = 12
	slider_fill.content_margin_top = 7
	slider_fill.content_margin_bottom = 7

	var slider_fill_hi := StyleBoxFlat.new()
	slider_fill_hi.bg_color = C_GOLD_FILL
	slider_fill_hi.border_color = C_GOLD_RIM
	slider_fill_hi.border_width_top = 1
	slider_fill_hi.set_corner_radius_all(999)
	slider_fill_hi.corner_detail = 12
	slider_fill_hi.content_margin_top = 7
	slider_fill_hi.content_margin_bottom = 7

	var grabber := _make_circle_icon(34, C_ICE, C_MINT_FILL, 4.0, Color("#16132B"))
	var grabber_hi := _make_circle_icon(38, C_GOLD_FILL, C_ICE, 4.0, Color("#16132B"))

	theme.set_stylebox("slider", "HSlider", slider_track)
	theme.set_stylebox("grabber_area", "HSlider", slider_fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", slider_fill_hi)
	theme.set_icon("grabber", "HSlider", grabber)
	theme.set_icon("grabber_highlight", "HSlider", grabber_hi)
	theme.set_icon("grabber_disabled", "HSlider", grabber)

	# ProgressBar (sleek 999px capsule track + aqua-mint fill)
	var pb_bg := StyleBoxFlat.new()
	pb_bg.bg_color = Color(0.063, 0.051, 0.133, 0.80)
	pb_bg.border_color = Color(1.0, 0.976, 0.949, 0.18)
	pb_bg.set_border_width_all(1)
	pb_bg.set_corner_radius_all(999)
	pb_bg.corner_detail = 12

	var pb_fill := StyleBoxFlat.new()
	pb_fill.bg_color = C_MINT_FILL
	pb_fill.border_color = C_MINT_RIM
	pb_fill.border_width_top = 1
	pb_fill.set_corner_radius_all(999)
	pb_fill.corner_detail = 12

	theme.set_stylebox("background", "ProgressBar", pb_bg)
	theme.set_stylebox("fill", "ProgressBar", pb_fill)
	theme.set_font("font", "ProgressBar", font_black)
	theme.set_font_size("font_size", "ProgressBar", 14)
	theme.set_color("font_color", "ProgressBar", C_ICE)
	theme.set_color("font_outline_color", "ProgressBar", Color("#16132B"))
	theme.set_constant("outline_size", "ProgressBar", 2)

	return theme
