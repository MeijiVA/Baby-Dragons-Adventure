extends RefCounted
class_name UiTheme

## One gold-and-forest pixel palette and theme for every GUI screen: the main
## menu, settings, the in-game HUD, dialogs, the shop, the gear screen, results
## and credits. Screens never hardcode their own panel/button colours; they call
## these helpers so every dialog reads the same.

const CREAM := Color(0.965, 0.906, 0.757, 1)
const GOLD := Color(0.941, 0.706, 0.161, 1)
const GOLD_DEEP := Color(0.769, 0.518, 0.114, 1)
const FOREST := Color(0.118, 0.302, 0.227, 1)
const FOREST_LIFT := Color(0.184, 0.420, 0.314, 1)
const FOREST_DEEP := Color(0.078, 0.208, 0.157, 1)
const NIGHT := Color(0.063, 0.125, 0.157, 1)
const INK := Color(0.102, 0.071, 0.047, 1)
const LOCKED := Color(0.541, 0.506, 0.459, 1)
## Secondary text (taglines, hints): cream at reduced opacity.
const CREAM_DIM := Color(0.965, 0.906, 0.757, 0.82)
## Full-screen dim behind a modal dialog, derived from the night background.
const BACKDROP_SHADE := Color(0.063, 0.125, 0.157, 0.72)
## Slider track: a deeper night tone so the gold fill reads clearly.
const TRACK := Color(0.035, 0.075, 0.095, 1)

const TITLE_FONT_PATH := "res://assets/theme/fonts/LilitaOne-Regular.ttf"
const BODY_FONT_PATH := "res://assets/theme/fonts/Nunito-Variable.ttf"
## Pixel-art UI grid. Borders, corners and screens are drawn on hard edges in
## multiples of this many pixels so the GUI matches the 4 px art grid. No pixel
## font ships with the project yet, so the existing title and body fonts stay.
const PIXEL_BORDER := 4
const BUTTON_STATES := ["normal", "hover", "pressed", "disabled", "focus"]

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
	theme.default_font_size = 18
	for type_name in ["Label", "Button", "CheckButton", "OptionButton", "LineEdit"]:
		theme.set_font("font", type_name, body)
		theme.set_font_size("font_size", type_name, 18)
		theme.set_color("font_color", type_name, CREAM)
	# Every clickable control shares the same forest face, gold border and text
	# colours, so buttons look identical on every screen and dialog.
	for type_name in ["Button", "OptionButton"]:
		_apply_button_colors(theme, type_name)
		for state in BUTTON_STATES:
			theme.set_stylebox(state, type_name, button_style(state))
	_apply_button_colors(theme, "CheckButton")
	theme.set_color("icon_normal_color", "CheckButton", GOLD)
	theme.set_color("icon_pressed_color", "CheckButton", GOLD)
	theme.set_color("icon_hover_color", "CheckButton", GOLD)
	theme.set_color("icon_hover_pressed_color", "CheckButton", GOLD)
	theme.set_color("icon_focus_color", "CheckButton", GOLD)
	theme.set_color("icon_disabled_color", "CheckButton", LOCKED)
	theme.set_color("font_hover_color", "LineEdit", CREAM)
	theme.set_stylebox("normal", "LineEdit", input_style())
	theme.set_stylebox("focus", "LineEdit", input_style())
	# Popup lists (OptionButton menus) use the same night panel, gold border and
	# cream-on-forest hover as every other dialog.
	theme.set_color("font_color", "PopupMenu", CREAM)
	theme.set_color("font_hover_color", "PopupMenu", GOLD)
	theme.set_color("font_disabled_color", "PopupMenu", LOCKED)
	theme.set_font("font", "PopupMenu", body)
	theme.set_font_size("font_size", "PopupMenu", 18)
	theme.set_stylebox("panel", "PopupMenu", panel_style())
	theme.set_stylebox("hover", "PopupMenu", hover_style())
	# Tooltips follow the same panel language.
	theme.set_stylebox("panel", "TooltipPanel", panel_style())
	theme.set_color("font_color", "TooltipLabel", CREAM)
	theme.set_font("font", "TooltipLabel", body)
	theme.set_font_size("font_size", "TooltipLabel", 16)
	var title_color := GOLD
	theme.set_color("title_color", "Window", title_color)
	theme.set_font_size("title_font_size", "Window", 22)
	theme.set_font("title_font", "Window", title)
	# Hard-edged pixel panels and buttons so any Control given this theme
	# (settings, pause menu, dialogue card) draws without touching its scene.
	theme.set_stylebox("panel", "Panel", panel_style())
	theme.set_stylebox("panel", "PanelContainer", panel_style())
	for state in BUTTON_STATES:
		theme.set_stylebox(state, "Button", button_style(state))
	theme.set_stylebox("background", "ProgressBar", bar_background_style())
	theme.set_stylebox("fill", "ProgressBar", bar_fill_style())
	_apply_slider_styles(theme)
	_theme = theme
	return theme


static func _apply_button_colors(theme: Theme, type_name: String) -> void:
	theme.set_color("font_color", type_name, CREAM)
	theme.set_color("font_hover_color", type_name, GOLD)
	theme.set_color("font_pressed_color", type_name, GOLD)
	theme.set_color("font_hover_pressed_color", type_name, GOLD)
	theme.set_color("font_focus_color", type_name, CREAM)
	theme.set_color("font_disabled_color", type_name, LOCKED)


## Gives a screen the pixel gold-and-forest look in one call: the shared theme
## for its panels, fonts and buttons, plus nearest filtering so any texture or
## nine-patch it draws keeps crisp pixel edges. Children inherit both.
static func apply_pixel_ui(root: Control) -> void:
	if not is_instance_valid(root):
		return
	root.theme = menu_theme()
	root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Gold pixel border around a Panel/PanelContainer, matching every dialog.
static func style_panel(panel: Control) -> void:
	if is_instance_valid(panel):
		panel.add_theme_stylebox_override("panel", panel_style())


## Dialog and screen titles: Lilita One in gold.
static func style_heading(label: Label, font_size: int = 28) -> void:
	if not is_instance_valid(label):
		return
	label.add_theme_font_override("font", title_font())
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", GOLD)


## Applies the shared button look directly on a button built in code, or on a
## button the scene keeps outside the themed tree.
static func style_button(button: Button) -> void:
	if not is_instance_valid(button):
		return
	for state in BUTTON_STATES:
		button.add_theme_stylebox_override(state, button_style(state))
	button.add_theme_color_override("font_color", CREAM)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_color_override("font_hover_pressed_color", GOLD)
	button.add_theme_color_override("font_focus_color", CREAM)
	button.add_theme_color_override("font_disabled_color", LOCKED)


## Dark outline behind text drawn over the game world or a bright backdrop.
static func outline_label(label: Label, outline_size: int = PIXEL_BORDER + 2) -> void:
	if not is_instance_valid(label):
		return
	label.add_theme_color_override("font_outline_color", NIGHT)
	label.add_theme_constant_override("outline_size", outline_size)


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


static func hover_style() -> StyleBoxFlat:
	if _styles.has("hover_item"):
		return _styles["hover_item"] as StyleBoxFlat
	var style := StyleBoxFlat.new()
	style.bg_color = FOREST_LIFT
	style.set_corner_radius_all(0)
	style.anti_aliasing = false
	style.set_content_margin_all(4)
	style.shadow_size = 0
	_styles["hover_item"] = style
	return style


static func input_style() -> StyleBoxFlat:
	if _styles.has("input"):
		return _styles["input"] as StyleBoxFlat
	var style := StyleBoxFlat.new()
	style.bg_color = Color(NIGHT.r, NIGHT.g, NIGHT.b, 0.92)
	style.border_color = GOLD
	style.set_border_width_all(PIXEL_BORDER)
	style.set_corner_radius_all(0)
	style.anti_aliasing = false
	style.set_content_margin_all(8)
	style.shadow_size = 0
	_styles["input"] = style
	return style


static func bar_background_style() -> StyleBoxFlat:
	if _styles.has("bar_background"):
		return _styles["bar_background"] as StyleBoxFlat
	var style := StyleBoxFlat.new()
	style.bg_color = Color(NIGHT.r, NIGHT.g, NIGHT.b, 0.92)
	style.border_color = GOLD
	style.set_border_width_all(PIXEL_BORDER)
	style.set_corner_radius_all(0)
	style.anti_aliasing = false
	style.shadow_size = 0
	_styles["bar_background"] = style
	return style


static func bar_fill_style() -> StyleBoxFlat:
	if _styles.has("bar_fill"):
		return _styles["bar_fill"] as StyleBoxFlat
	var style := StyleBoxFlat.new()
	style.bg_color = GOLD
	style.border_color = GOLD_DEEP
	style.set_border_width_all(PIXEL_BORDER)
	style.set_corner_radius_all(0)
	style.anti_aliasing = false
	style.shadow_size = 0
	_styles["bar_fill"] = style
	return style


static func _apply_slider_styles(theme: Theme) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = TRACK
	track.border_color = FOREST_LIFT
	track.set_border_width_all(PIXEL_BORDER)
	track.set_corner_radius_all(0)
	track.anti_aliasing = false
	track.content_margin_top = 7
	track.content_margin_bottom = 7
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	fill.set_corner_radius_all(0)
	fill.anti_aliasing = false
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", fill)
	theme.set_stylebox("grabber_area_highlight", "HSlider", fill)
