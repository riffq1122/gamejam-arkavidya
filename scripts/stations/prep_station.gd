@tool
class_name PrepStation
extends Station
## Potong (cutting board) or Mashing (bowl): an in-place minigame turns input_state into output_state.
## Put an item down -> the minigame starts and the player can't move. Kitchen timers keep running.
## Cancelling leaves the item here with its progress; interact again to resume, or to pick up the result.

const MINIGAME_PATH: String = "res://scenes/ui/station_minigame.tscn"
## Potong opens its own full-screen scene (like the recipe book) instead of the small pop-up.
const CHOP_SCENE_PATH: String = "res://scenes/ui/chop_scene.tscn"
## Screen layer for the cutting scene: under the HUD (layer 2) so bars, recipe book and pause stay on top.
const CHOP_LAYER: int = 1
## Gap between the station and the pop-up, so the player standing in front doesn't cover it.
const POPUP_GAP: float = 90.0
## Bits thrown around by a MESSY result (Panduan.md 6.2.1), and the sparkle of a PERFECT one.
const MESSY_COLOR: Color = Color(0.85, 0.55, 0.25)
const PERFECT_COLOR: Color = Color(1.0, 0.9, 0.4)

@export var mode: StationMinigame.Mode = StationMinigame.Mode.ALTERNATE
## State the item must be in to go on this station (RAW for potong, BOILED for mashing).
@export var input_state: Item.State = Item.State.RAW
## State the item has after the minigame (CHOPPED or MASHED).
@export var output_state: Item.State = Item.State.CHOPPED

var _minigame: StationMinigame = null
var _player: Player = null
## Holds the cutting scene in screen space; kept and reused after the first cut.
var _chop_layer: CanvasLayer = null


func can_interact(player: Player) -> bool:
	if item == null:
		var held: Item = player.held_item as Item
		return held != null and held.state == input_state and held.can_become(output_state)
	# Resume an unfinished item, or pick up / plate a finished one.
	return not _food_is_ready() or _can_scoop(player) or player.can_hold_more()


func interact(player: Player) -> void:
	if item == null:
		place_item(player.release_item())
		_start_minigame(player)
	elif not _food_is_ready():
		_start_minigame(player)
	elif _can_scoop(player):
		_scoop(player)
	else:
		player.hold(take_item())


## Food still waiting for its minigame stays on the station.
func _food_is_ready() -> bool:
	return item is Item and (item as Item).state == output_state


func _start_minigame(player: Player) -> void:
	_player = player
	player.input_locked = true
	if _minigame == null:
		if mode == StationMinigame.Mode.ALTERNATE:
			_minigame = (load(CHOP_SCENE_PATH) as PackedScene).instantiate()
			_get_chop_layer().add_child(_minigame)
			_minigame.setup(mode)
			(_minigame as ChopScene).show_item(item as Item)
		else:
			_minigame = (load(MINIGAME_PATH) as PackedScene).instantiate()
			add_child(_minigame)
			_minigame.setup(mode)
			_minigame.position = Vector2(_drawn_size.x / 2.0 + POPUP_GAP, -_drawn_size.y * 0.25 - _minigame.size.y)
		_minigame.finished.connect(_on_finished)
		_minigame.cancelled.connect(_on_cancelled)
	_minigame.start()


func _get_chop_layer() -> CanvasLayer:
	if _chop_layer == null:
		_chop_layer = CanvasLayer.new()
		_chop_layer.layer = CHOP_LAYER
		add_child(_chop_layer)
	return _chop_layer


func _on_finished(quality: Item.PrepQuality) -> void:
	var food: Item = item as Item
	food.set_state(output_state)
	food.set_prep_quality(quality)
	AudioManager.play_sfx(&"mash_done" if output_state == Item.State.MASHED else &"prep_done")
	var top: Vector2 = global_position + Vector2(0.0, -_drawn_size.y / 2.0)
	if quality == Item.PrepQuality.MESSY:
		Juice.burst(self, top, MESSY_COLOR, 20, 340.0)
		Juice.shake(self)
	else:
		Juice.burst(self, top, PERFECT_COLOR, 10, 160.0)
	_minigame.queue_free()
	_minigame = null
	_release_player()


func _on_cancelled() -> void:
	_minigame.stop()  # keeps progress for the next interact
	_release_player()


func _release_player() -> void:
	_player.input_locked = false
	_player = null
