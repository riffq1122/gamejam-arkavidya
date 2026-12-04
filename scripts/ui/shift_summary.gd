extends Control
## End-of-shift summary (Panduan.md 7.3): pass / fail, why, the counts and where the needle ended.
## Passed with a day left: "Lanjut Hari N". Failed: "Ulangi" replays the same day.
## Pauses the game while open; process_mode is Always so the buttons still work.

const MAIN_MENU_PATH: String = "res://scenes/main_menu.tscn"
const PASS_TEXT: String = "LULUS!"
## Passed with the needle inside the SEIMBANG segment.
const PERFECT_TEXT: String = "SEMPURNA!"
const PERFECT_COLOR: Color = Color(1.0, 0.85, 0.3)
const FAIL_TEXT: String = "GAGAL"
const FINISHED_TEXT: String = "Semua hari selesai! Terima kasih sudah bermain."
const PASS_COLOR: Color = Color(0.4, 0.9, 0.45)
const FAIL_COLOR: Color = Color(1.0, 0.4, 0.35)

@onready var title_label: Label = %Title
@onready var reason_label: Label = %Reason
@onready var stats_label: Label = %Stats
@onready var next_button: Button = %NextButton
@onready var retry_button: Button = %RetryButton
@onready var menu_button: Button = %MenuButton


func _ready() -> void:
	visible = false
	GameState.shift_ended.connect(_on_shift_ended)
	next_button.pressed.connect(_on_next_pressed)
	retry_button.pressed.connect(_on_retry_pressed)
	menu_button.pressed.connect(_on_menu_pressed)


func _on_shift_ended(passed: bool, reason: String) -> void:
	var day: DayData = GameState.current_day()
	var perfect: bool = passed and GameState.lean() == 0
	var verdict: String = PERFECT_TEXT if perfect else (PASS_TEXT if passed else FAIL_TEXT)
	title_label.text = "%s %s" % [day.display_name, verdict]
	title_label.add_theme_color_override(&"font_color",
			PERFECT_COLOR if perfect else (PASS_COLOR if passed else FAIL_COLOR))
	var last_day_done: bool = passed and not GameState.has_next_day()
	reason_label.text = FINISHED_TEXT if last_day_done else reason
	reason_label.visible = not passed or last_day_done
	stats_label.text = "\n".join([
		"Versi bos: %d" % GameState.served_boss,
		"Resep dasar: %d" % GameState.served_base,
		"Salah: %d" % GameState.served_wrong,
		"Pelanggan pergi: %d" % GameState.expired,
		"",
		"Pesanan selesai: %d" % GameState.orders_done(),
		"Jarum: %s (zona aman ±%d)" % [_needle_text(GameState.balance), roundi(day.safe_zone)],
	])
	next_button.visible = passed and GameState.has_next_day()
	if next_button.visible:
		next_button.text = "Lanjut " + GameState.days[GameState.day_index + 1].display_name
	retry_button.visible = not next_button.visible
	visible = true
	get_tree().paused = true
	(next_button if next_button.visible else retry_button).grab_focus()


## e.g. "condong ke Bos +23" / "seimbang +4".
func _needle_text(value: float) -> String:
	if absf(value) <= Balance.BALANCED_ZONE:
		return "seimbang %+d" % roundi(value)
	return "condong ke %s %+d" % ["Bos" if value > 0.0 else "Pelanggan", roundi(value)]


func _on_next_pressed() -> void:
	GameState.day_index += 1
	_on_retry_pressed()


## Reloading game.tscn starts a fresh shift of GameState.current_day().
func _on_retry_pressed() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_PATH)
