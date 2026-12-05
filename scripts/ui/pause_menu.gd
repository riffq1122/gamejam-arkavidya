extends Control
## Pause menu, opened with Esc or the HUD button: stops the shift (get_tree().paused) and offers
## volume sliders and Lanjutkan / Ulangi Hari / Menu Utama. process_mode is Always so it keeps working while paused.

const MAIN_MENU_PATH: String = "res://scenes/main_menu.tscn"

@onready var pause_button: Button = %PauseButton
@onready var overlay: Control = %Overlay
@onready var day_label: Label = %DayLabel
@onready var music_slider: HSlider = %MusicSlider
@onready var sfx_slider: HSlider = %SfxSlider
@onready var resume_button: Button = %ResumeButton
@onready var restart_button: Button = %RestartButton
@onready var menu_button: Button = %MenuButton


func _ready() -> void:
	overlay.visible = false
	pause_button.pressed.connect(open)
	resume_button.pressed.connect(close)
	restart_button.pressed.connect(_on_restart_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	music_slider.value_changed.connect(AudioManager.set_volume.bind(AudioManager.MUSIC_BUS))
	sfx_slider.value_changed.connect(AudioManager.set_volume.bind(AudioManager.SFX_BUS))


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed(&"pause"):
		return
	if overlay.visible:
		close()
	elif not get_tree().paused:
		open()
	else:
		return # the recipe book or shift summary owns the screen and handles Esc itself
	get_viewport().set_input_as_handled()


func open() -> void:
	# Already paused means something else (recipe book, shift summary) owns the screen.
	if overlay.visible or get_tree().paused:
		return
	day_label.text = GameState.current_day().display_name
	# set_value_no_signal: showing the current volume must not write it back.
	music_slider.set_value_no_signal(AudioManager.get_volume(AudioManager.MUSIC_BUS))
	sfx_slider.set_value_no_signal(AudioManager.get_volume(AudioManager.SFX_BUS))
	overlay.visible = true
	get_tree().paused = true
	resume_button.grab_focus()


func close() -> void:
	if not overlay.visible:
		return
	get_viewport().gui_release_focus() # so Space (interact) doesn't press a hidden button
	overlay.visible = false
	get_tree().paused = false


## Reloading game.tscn starts the current day again from 0.
func _on_restart_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_PATH)
