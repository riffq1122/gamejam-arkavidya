extends Control
## Main menu "Tidak Tertata Boga" (art: assets/ui/main_menu): Mainkan, Tutorial, Pengaturan (music & sound
## effect volume, art: assets/ui/settings), Keluar. The 1280x720 art keeps its 16:9 shape in the middle of the
## screen (Page is an AspectRatioContainer); buttons and sliders sit on it by anchors taken from the mock-ups.
## Mainkan shows the tutorial first the first time this session; Tutorial always does.

const GAME_SCENE: String = "res://scenes/game.tscn"
const SLIDER_KNOB: Texture2D = preload("res://assets/ui/settings/slider.png")
## The knob PNG is drawn for the 1080-wide mock-up; Godot draws slider icons at their pixel size, so scale it.
const SLIDER_KNOB_SIZE: int = 36
## Highlight for the button under the mouse or with keyboard focus (the art has no hover state).
const HOVER_MODULATE: Color = Color(1.25, 1.25, 1.25)

@onready var main_buttons: Control = %MainButtons
@onready var options_panel: Control = %OptionsPanel
@onready var start_button: BaseButton = %StartButton
@onready var tutorial_button: BaseButton = %TutorialButton
@onready var options_button: BaseButton = %OptionsButton
@onready var exit_button: BaseButton = %ExitButton
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var back_button: BaseButton = %BackButton


func _ready() -> void:
	start_button.pressed.connect(_start.bind(false))
	tutorial_button.pressed.connect(_start.bind(true))
	options_button.pressed.connect(_show_options.bind(true))
	back_button.pressed.connect(_show_options.bind(false))
	exit_button.pressed.connect(get_tree().quit)

	# Sliders start at the bus's current volume, then write back on every change.
	music_slider.value = AudioManager.get_volume(AudioManager.MUSIC_BUS)
	sfx_slider.value = AudioManager.get_volume(AudioManager.SFX_BUS)
	music_slider.value_changed.connect(AudioManager.set_volume.bind(AudioManager.MUSIC_BUS))
	sfx_slider.value_changed.connect(AudioManager.set_volume.bind(AudioManager.SFX_BUS))
	AudioManager.play_music(&"menu")

	# A game can't close a browser tab, so Exit is useless on web.
	exit_button.visible = not OS.has_feature("web")

	for button: BaseButton in [start_button, tutorial_button, options_button, exit_button, back_button]:
		_add_highlight(button)
	var knob: ImageTexture = _scaled(SLIDER_KNOB, SLIDER_KNOB_SIZE)
	for slider: HSlider in [music_slider, sfx_slider]:
		slider.add_theme_icon_override(&"grabber", knob)
		slider.add_theme_icon_override(&"grabber_highlight", knob)
		slider.add_theme_stylebox_override(&"grabber_area", StyleBoxEmpty.new())
		slider.add_theme_stylebox_override(&"grabber_area_highlight", StyleBoxEmpty.new())

	_show_options(false)
	start_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if options_panel.visible and event.is_action_pressed(&"ui_cancel"):
		_show_options(false)
		get_viewport().set_input_as_handled()


## Brightens the button while it has the mouse or keyboard focus.
func _add_highlight(button: BaseButton) -> void:
	var refresh: Callable = func() -> void:
		var lit: bool = button.has_focus() or button.is_hovered()
		button.modulate = HOVER_MODULATE if lit else Color.WHITE
	button.focus_entered.connect(refresh)
	button.focus_exited.connect(refresh)
	button.mouse_entered.connect(refresh.call_deferred)
	button.mouse_exited.connect(refresh.call_deferred)


func _scaled(texture: Texture2D, size: int) -> ImageTexture:
	var image: Image = texture.get_image()
	image.resize(size, size, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(image)


func _start(tutorial: bool) -> void:
	GameState.day_index = 0 # no saved progress: Play always starts at day 1
	GameState.tutorial_pending = tutorial or not GameState.tutorial_seen
	var err: Error = get_tree().change_scene_to_file(GAME_SCENE)
	if err != OK:
		push_error("Failed to open %s (error %d)" % [GAME_SCENE, err])


func _show_options(show: bool) -> void:
	main_buttons.visible = not show
	options_panel.visible = show
	if show:
		music_slider.grab_focus()
	else:
		options_button.grab_focus()
