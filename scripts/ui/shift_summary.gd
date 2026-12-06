extends Control
## Game-over screen (Panduan.md 7.3, 7.5): the needle touched the red. Shows why, how far the endless run got
## and the run's counts. "Ulangi" starts a new run at Hari 1. There is no screen between days.
## Pauses the game while open; process_mode is Always so the buttons still work.

const MAIN_MENU_PATH: String = "res://scenes/main_menu.tscn"
const TITLE_TEXT: String = "GAME OVER"
const FAIL_COLOR: Color = Color(1.0, 0.4, 0.35)

@onready var title_label: Label = %Title
@onready var reason_label: Label = %Reason
@onready var stats_label: Label = %Stats
@onready var retry_button: Button = %RetryButton
@onready var menu_button: Button = %MenuButton


func _ready() -> void:
	visible = false
	GameState.game_over.connect(_on_game_over)
	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(_on_menu_pressed)


func _on_game_over(reason: String) -> void:
	title_label.text = TITLE_TEXT
	title_label.add_theme_color_override(&"font_color", FAIL_COLOR)
	reason_label.text = "%s
Bertahan sampai %s." % [reason, GameState.current_day().display_name]
	reason_label.visible = true
	stats_label.text = "
".join([
		"Versi bos: %d" % GameState.served_boss,
		"Sesuai resep: %d" % GameState.served_base,
		"Salah: %d" % GameState.served_wrong,
		"Pelanggan pergi: %d" % GameState.expired,
		"",
		"Pesanan selesai: %d" % GameState.orders_done(),
	])
	visible = true
	get_tree().paused = true
	retry_button.grab_focus()


## A new run from Hari 1: reloading game.tscn starts it.
func _on_retry_pressed() -> void:
	GameState.day_index = 0
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_PATH)
