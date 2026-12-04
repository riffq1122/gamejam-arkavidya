extends Control
## Main menu: Start, Tutorial, Options (music & sound effect volume), Exit.
## Start shows the tutorial first the first time this session; Tutorial always does.

const GAME_SCENE: String = "res://scenes/game.tscn"

@onready var main_buttons: VBoxContainer = %MainButtons
@onready var options_panel: PanelContainer = %OptionsPanel
@onready var start_button: Button = %StartButton
@onready var tutorial_button: Button = %TutorialButton
@onready var options_button: Button = %OptionsButton
@onready var exit_button: Button = %ExitButton
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var back_button: Button = %BackButton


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

	_show_options(false)
	start_button.grab_focus()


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
		back_button.grab_focus()
	else:
		options_button.grab_focus()

