extends CanvasLayer
## Top-bar HUD for the kitchen scene with pixel-art controls, 3-tier rating meter, and placeholder overlays.

signal pause_pressed
signal recipe_pressed
signal audio_toggled(muted: bool)

const TIER_COUNT: int = 3
const TIER_SEGMENT_WIDTH: float = 36.0

@export var initial_rating: float = 4.5
@export var max_rating: float = 5.0

@onready var pause_button: Button = $HUDRoot/TopBar/TopBarMargin/TopBarRow/MenuButtons/PauseButton
@onready var recipe_button: Button = $HUDRoot/TopBar/TopBarMargin/TopBarRow/MenuButtons/RecipeButton
@onready var audio_button: Button = $HUDRoot/TopBar/TopBarMargin/TopBarRow/MenuButtons/AudioButton

@onready var speaker_body: Control = $HUDRoot/TopBar/TopBarMargin/TopBarRow/MenuButtons/AudioButton/IconCenter/AudioIcon/SpeakerBody
@onready var sound_waves: Control = $HUDRoot/TopBar/TopBarMargin/TopBarRow/MenuButtons/AudioButton/IconCenter/AudioIcon/SoundWaves
@onready var mute_mark: Control = $HUDRoot/TopBar/TopBarMargin/TopBarRow/MenuButtons/AudioButton/IconCenter/AudioIcon/MuteMark

@onready var tier_fills: Array[ColorRect] = [
	$HUDRoot/TopBar/TopBarMargin/TopBarRow/RatingBar/RatingMeter/Tier1/Tier1Fill,
	$HUDRoot/TopBar/TopBarMargin/TopBarRow/RatingBar/RatingMeter/Tier2/Tier2Fill,
	$HUDRoot/TopBar/TopBarMargin/TopBarRow/RatingBar/RatingMeter/Tier3/Tier3Fill,
]
@onready var rating_label: Label = $HUDRoot/TopBar/TopBarMargin/TopBarRow/RatingBar/RatingLabel

@onready var pause_overlay: Control = $HUDRoot/PauseOverlay
@onready var resume_button: Button = $HUDRoot/PauseOverlay/Center/PauseCard/PauseVBox/ResumeButton
@onready var recipe_overlay: Control = $HUDRoot/RecipeOverlay
@onready var close_recipe_button: Button = $HUDRoot/RecipeOverlay/Center/RecipeCard/RecipeVBox/CloseRecipeButton

var _is_muted: bool = false


func _ready() -> void:
	_setup_focus_navigation()
	_connect_signals()
	_sync_audio_state()
	pause_overlay.visible = false
	recipe_overlay.visible = false
	set_rating(initial_rating, max_rating)
	pause_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if pause_overlay.visible:
			_close_pause_overlay()
			get_viewport().set_input_as_handled()
		elif recipe_overlay.visible:
			_close_recipe_overlay()
			get_viewport().set_input_as_handled()


## Updates the 3-tier segmented rating bar and numeric rating label.
func set_rating(value: float, max_value: float = 5.0) -> void:
	var safe_max: float = maxf(max_value, 0.0)
	var clamped_value: float = clampf(value, 0.0, safe_max) if safe_max > 0.0 else 0.0
	var normalized: float = clamped_value / safe_max if safe_max > 0.0 else 0.0
	var tier_progress: float = normalized * float(TIER_COUNT)

	for i in range(TIER_COUNT):
		var fill_rect: ColorRect = tier_fills[i]
		var segment_ratio: float = clampf(tier_progress - float(i), 0.0, 1.0)
		var fill_px: int = roundi(segment_ratio * TIER_SEGMENT_WIDTH)
		fill_rect.visible = fill_px > 0
		fill_rect.offset_right = float(fill_px)

	rating_label.text = "%.1f" % clamped_value


func _setup_focus_navigation() -> void:
	var hud_buttons: Array[Button] = [pause_button, recipe_button, audio_button]
	for btn in hud_buttons:
		btn.focus_mode = Control.FOCUS_ALL

	pause_button.focus_neighbor_left = audio_button.get_path()
	pause_button.focus_neighbor_right = recipe_button.get_path()
	recipe_button.focus_neighbor_left = pause_button.get_path()
	recipe_button.focus_neighbor_right = audio_button.get_path()
	audio_button.focus_neighbor_left = recipe_button.get_path()
	audio_button.focus_neighbor_right = pause_button.get_path()

	resume_button.focus_mode = Control.FOCUS_ALL
	close_recipe_button.focus_mode = Control.FOCUS_ALL


func _connect_signals() -> void:
	pause_button.pressed.connect(_on_pause_button_pressed)
	recipe_button.pressed.connect(_on_recipe_button_pressed)
	audio_button.toggled.connect(_on_audio_button_toggled)
	resume_button.pressed.connect(_close_pause_overlay)
	close_recipe_button.pressed.connect(_close_recipe_overlay)


func _sync_audio_state() -> void:
	var bus_idx: int = AudioServer.get_bus_index("Master")
	_is_muted = AudioServer.is_bus_mute(bus_idx) if bus_idx >= 0 else false
	audio_button.set_pressed_no_signal(_is_muted)
	_update_audio_visual()


func _update_audio_visual() -> void:
	sound_waves.visible = not _is_muted
	mute_mark.visible = _is_muted
	speaker_body.modulate = Color(0.55, 0.50, 0.60, 1.0) if _is_muted else Color.WHITE
	audio_button.tooltip_text = "Pengaturan Audio (Mati)" if _is_muted else "Pengaturan Audio"


func _on_pause_button_pressed() -> void:
	pause_pressed.emit()
	if pause_overlay.visible:
		_close_pause_overlay()
	else:
		recipe_overlay.visible = false
		pause_overlay.visible = true
		resume_button.grab_focus()


func _on_recipe_button_pressed() -> void:
	recipe_pressed.emit()
	if recipe_overlay.visible:
		_close_recipe_overlay()
	else:
		pause_overlay.visible = false
		recipe_overlay.visible = true
		close_recipe_button.grab_focus()


func _on_audio_button_toggled(toggled_on: bool) -> void:
	_is_muted = toggled_on
	var bus_idx: int = AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		AudioServer.set_bus_mute(bus_idx, _is_muted)
	_update_audio_visual()
	audio_toggled.emit(_is_muted)


func _close_pause_overlay() -> void:
	pause_overlay.visible = false
	pause_button.grab_focus()


func _close_recipe_overlay() -> void:
	recipe_overlay.visible = false
	recipe_button.grab_focus()
