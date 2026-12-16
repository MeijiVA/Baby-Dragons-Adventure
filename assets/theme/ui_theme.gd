extends RefCounted
class_name UiTheme

const CREAM := Color(0.965, 0.906, 0.757, 1)
const GOLD := Color(0.941, 0.706, 0.161, 1)
const GOLD_DEEP := Color(0.769, 0.518, 0.114, 1)
const FOREST := Color(0.118, 0.302, 0.227, 1)
const FOREST_LIFT := Color(0.184, 0.420, 0.314, 1)
const FOREST_DEEP := Color(0.078, 0.208, 0.157, 1)
const NIGHT := Color(0.063, 0.125, 0.157, 1)
const INK := Color(0.102, 0.071, 0.047, 1)
const LOCKED := Color(0.541, 0.506, 0.459, 1)

const TITLE_FONT_PATH := "res://assets/theme/fonts/LilitaOne-Regular.ttf"
const BODY_FONT_PATH := "res://assets/theme/fonts/Nunito-Variable.ttf"
## Pixel-art UI grid. Borders, corners and screens are drawn on hard edges in
## multiples of this many pixels so the GUI matches the 4 px art grid. No pixel
## font ships with the project yet, so the existing title and body fonts stay.
const PIXEL_BORDER := 4

static var _theme: Theme
static var _styles: Dictionary = {}


static func title_font() -> Font:
	return load(TITLE_FONT_PATH) as Font


static func body_font() -> Font:
	var variation := FontVariation.new()
	variation.base_font = load(BODY_FONT_PATH) as Font
	variation.set_variation_opentype({"wght": 640})
	return variation


static func menu_theme() -> Theme:
	if _theme != null:
		return _theme
	var theme := Theme.new()
	var title := title_font()
	var body := body_font()
	theme.default_font = body
	for type_name in ["Label", "Button", "CheckButton", "OptionButton", "LineEdit"]:
		theme.set_font("font", type_name, body)
		theme.set_font_size("font_size", type_name, 18)
		theme.set_color("font_color", type_name, CREAM)
	theme.set_color("font_hover_color", "Button", GOLD)
	theme.set_color("font_pressed_color", "Button", GOLD)
	theme.set_color("font_disabled_color", "Button", LOCKED)
	theme.set_color("font_hover_color", "CheckButton", GOLD)
	theme.set_color("font_focus_color", "CheckButton", GOLD)
	theme.set_color("font_color", "PopupMenu", INK)
	theme.set_font("font", "PopupMenu", body)
	var title_color := GOLD
	theme.set_color("title_color", "Window", title_color)
	theme.set_font_size("title_font_size", "Window", 22)
	theme.set_font("title_font", "Window", title)
	# Hard-edged pixel panels and buttons so any Control given this theme
	# (settings, pause menu, dialogue card) draws without touching its scene.
	theme.set_stylebox("panel", "Panel", panel_style())
	theme.set_stylebox("panel", "PanelContainer", panel_style())
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		theme.set_stylebox(state, "Button", button_style(state))
	_apply_slider_styles(theme)
	_theme = theme
	return theme


## Gives a screen the pixel gold-and-forest look in one call: the shared theme
## for its panels, fonts and buttons, plus nearest filtering so any texture or
## nine-patch it draws keeps crisp pixel edges. Children inherit both.
static func apply_pixel_ui(root: Control) -> void:
	root.theme = menu_theme()
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func button_style(state: String) -> StyleBoxFlat:
	if _styles.has(state):
		return _styles[state] as StyleBoxFlat
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(0)
	style.anti_aliasing = false
	style.set_content_margin_all(10)
	style.border_color = GOLD
	match state:
		"hover":
			style.bg_color = FOREST_LIFT
			style.set_border_width_all(PIXEL_BORDER)
		"pressed":
			style.bg_color = FOREST_DEEP
			style.set_border_width_all(PIXEL_BORDER)
		"disabled":
			style.bg_color = Color(NIGHT.r, NIGHT.g, NIGHT.b, 0.85)
			style.border_color = LOCKED
			style.set_border_width_all(PIXEL_BORDER)
		"focus":
			style.bg_color = Color(0, 0, 0, 0)
			style.set_border_width_all(PIXEL_BORDER)
		_:
			style.bg_color = FOREST
			style.set_border_width_all(PIXEL_BORDER)
	style.shadow_size = 0
	_styles[state] = style
	return style


static func panel_style() -> StyleBoxFlat:
	if _styles.has("panel"):
		return _styles["panel"] as StyleBoxFlat
	var style := StyleBoxFlat.new()
	style.bg_color = Color(NIGHT.r, NIGHT.g, NIGHT.b, 0.92)
	style.border_color = GOLD
	style.set_border_width_all(PIXEL_BORDER)
	style.set_corner_radius_all(0)
	style.anti_aliasing = false
	style.set_content_margin_all(12)
	style.shadow_size = 0
	_styles["panel"] = style
	return style


static func _apply_slider_styles(theme: Theme) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.08, 0.11, 0.13, 1)
	track.set_corner_radius_all(4)
	track.content_margin_top = 7
	track.content_margin_bottom = 7
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	fill.set_corner_radius_all(4)
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
