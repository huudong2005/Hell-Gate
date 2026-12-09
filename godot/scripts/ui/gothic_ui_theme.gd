extends RefCounted

## Shared Gothic Prison UI styling & palette tokens (docs/DESIGN.md §2, §3, §9).
## Ensures zero off-palette colors and a single consistent button style.

const COL_BG_ABYSS := Color("070910")
const COL_STONE_VOID := Color("0e121c")
const COL_STONE_BG_DARK := Color("161c2a")
const COL_STONE_MID := Color("222a3d")
const COL_STONE_LIT := Color("2f3a52")
const COL_STONE_RIM := Color("455678")
const COL_MIST_COLD := Color("6b84ad")

const COL_TORCH_CORE := Color("ffc23d")
const COL_TORCH_MID := Color("ff8a2a")
const COL_TORCH_EMBER := Color("c9281f")

const COL_BLOOD_DEEP := Color("6e121b")
const COL_BLOOD_MID := Color("9e1b24")
const COL_BLOOD_BRIGHT := Color("e03c3c")

const COL_JADE_DEEP := Color("1aa89e")
const COL_JADE_BRIGHT := Color("5ef2d6")

const COL_FERVOUR_DEEP := Color("3b2478")
const COL_FERVOUR_MID := Color("6a3fd4")
const COL_FERVOUR_BRIGHT := Color("b48cff")

const COL_STEEL_EDGE := Color("9ab0c4")
const COL_SLASH_PEAK := Color("f2f6fa")


static func make_panel_style(
	bg_color: Color,
	border_color: Color,
	border_width: int = 1,
	pad_h: int = 6,
	pad_v: int = 4
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.border_width_left = border_width
	sb.border_width_top = border_width
	sb.border_width_right = border_width
	sb.border_width_bottom = border_width
	sb.corner_radius_top_left = 0
	sb.corner_radius_top_right = 0
	sb.corner_radius_bottom_right = 0
	sb.corner_radius_bottom_left = 0
	sb.content_margin_left = pad_h
	sb.content_margin_right = pad_h
	sb.content_margin_top = pad_v
	sb.content_margin_bottom = pad_v
	sb.anti_aliasing = false
	return sb


static func apply_primary_button(btn: Button, pad_h: int = 12, pad_v: int = 5) -> void:
	if btn == null:
		return
	var normal := make_panel_style(COL_STONE_BG_DARK, COL_TORCH_MID, 1, pad_h, pad_v)
	var hover := make_panel_style(COL_STONE_MID, COL_TORCH_CORE, 1, pad_h, pad_v)
	var pressed := make_panel_style(COL_STONE_VOID, COL_TORCH_CORE, 1, pad_h, pad_v + 1)
	pressed.content_margin_bottom = maxi(0, pad_v - 1)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", COL_TORCH_CORE)
	btn.add_theme_color_override("font_hover_color", COL_TORCH_CORE)
	btn.add_theme_color_override("font_focus_color", COL_TORCH_CORE)
	btn.add_theme_color_override("font_pressed_color", COL_TORCH_CORE)
	btn.add_theme_color_override("font_outline_color", COL_BG_ABYSS)
	btn.add_theme_constant_override("outline_size", 1)
	btn.flat = false


static func apply_secondary_button(btn: Button, pad_h: int = 10, pad_v: int = 4) -> void:
	if btn == null:
		return
	var normal := make_panel_style(COL_STONE_VOID, COL_STONE_RIM, 1, pad_h, pad_v)
	var hover := make_panel_style(COL_STONE_BG_DARK, COL_MIST_COLD, 1, pad_h, pad_v)
	var pressed := make_panel_style(COL_BG_ABYSS, COL_MIST_COLD, 1, pad_h, pad_v + 1)
	pressed.content_margin_bottom = maxi(0, pad_v - 1)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", COL_STEEL_EDGE)
	btn.add_theme_color_override("font_hover_color", COL_SLASH_PEAK)
	btn.add_theme_color_override("font_focus_color", COL_SLASH_PEAK)
	btn.add_theme_color_override("font_pressed_color", COL_SLASH_PEAK)
	btn.add_theme_color_override("font_outline_color", COL_BG_ABYSS)
	btn.add_theme_constant_override("outline_size", 1)
	btn.flat = false
