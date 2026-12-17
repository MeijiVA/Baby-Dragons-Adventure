extends Panel

## One Settings panel shared by the main menu and the pause menu.
##
## Every control writes straight through to the GameSettings autoload, which
## persists the value, so changes apply immediately whether the game is running
## or paused. Difficulty is deliberately absent: it belongs to the adventure
## picker, not to these options.

## Emitted after Back hides the panel, so the screen that opened it can return.
signal closed

@onready var volume_slider: HSlider = $Volume
@onready var music_slider: HSlider = $MusicVolume
@onready var sfx_slider: HSlider = $SfxVolume
@onready var fullscreen_toggle: CheckButton = $Fullscreen
@onready var touch_slider: HSlider = $TouchSensitivity
@onready var dialogue_speed_slider: HSlider = $DialogueSpeed
@onready var dialogue_size_slider: HSlider = $DialogueSize
@onready var reduced_flash_toggle: CheckButton = $ReducedFlash
@onready var screen_shake_toggle: CheckButton = $ScreenShake
@onready var assist_toggle: CheckButton = $AssistMode
@onready var colorblind_picker: OptionButton = $ColorblindMode


func _ready() -> void:
	# Shared gold-and-forest pixel look: panels, sliders, toggles, the option
	# menu and tooltips all come from UiTheme.
	UiTheme.apply_pixel_ui(self)
	UiTheme.style_panel(self)
	UiTheme.style_heading($Title as Label, 30)
	UiTheme.style_button($Close as Button)
	volume_slider.value_changed.connect(GameSettings.set_volume)
	music_slider.value_changed.connect(GameSettings.set_music_volume)
	sfx_slider.value_changed.connect(GameSettings.set_sfx_volume)
	fullscreen_toggle.toggled.connect(GameSettings.set_fullscreen)
	touch_slider.value_changed.connect(GameSettings.set_touch_sensitivity)
	dialogue_speed_slider.value_changed.connect(GameSettings.set_dialogue_text_speed)
	dialogue_size_slider.value_changed.connect(GameSettings.set_dialogue_text_scale)
	reduced_flash_toggle.toggled.connect(GameSettings.set_reduced_flash)
	screen_shake_toggle.toggled.connect(GameSettings.set_screen_shake_enabled)
	assist_toggle.toggled.connect(GameSettings.set_assist_mode)
	colorblind_picker.item_selected.connect(GameSettings.set_colorblind_mode)
	colorblind_picker.clear()
	colorblind_picker.add_item("Off")
	colorblind_picker.add_item("Protanopia")
	colorblind_picker.add_item("Deuteranopia")
	colorblind_picker.add_item("Tritanopia")
	$Close.pressed.connect(close)
	refresh()


## Copies the live settings into the controls without re-running their setters.
func refresh() -> void:
	volume_slider.set_value_no_signal(GameSettings.volume)
	music_slider.set_value_no_signal(GameSettings.music_volume)
	sfx_slider.set_value_no_signal(GameSettings.sfx_volume)
	fullscreen_toggle.set_pressed_no_signal(GameSettings.fullscreen)
	touch_slider.set_value_no_signal(GameSettings.touch_sensitivity)
	dialogue_speed_slider.set_value_no_signal(GameSettings.dialogue_text_speed)
	dialogue_size_slider.set_value_no_signal(GameSettings.dialogue_text_scale)
	reduced_flash_toggle.set_pressed_no_signal(GameSettings.reduced_flash)
	screen_shake_toggle.set_pressed_no_signal(GameSettings.screen_shake_enabled)
	assist_toggle.set_pressed_no_signal(GameSettings.assist_mode)
	colorblind_picker.select(GameSettings.colorblind_mode)


## Shows the panel and focuses Back so keyboard and gamepad players can leave.
func open() -> void:
	refresh()
	visible = true
	$Close.grab_focus()


## Hides the panel and tells the screen that opened it to come back.
func close() -> void:
	visible = false
	closed.emit()
