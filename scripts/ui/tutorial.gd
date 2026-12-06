class_name Tutorial
extends Control
## Interactive tutorial before Hari 1 (Panduan.md 7.6): one instruction at a time in the real kitchen,
## and the next one appears once the player has done it. No timer and the needle only moves to show how it
## works; one Fried Chicken ticket that never expires. Finishing or skipping reloads the kitchen and starts Hari 1.

const TUTORIAL_DISH: DishData = preload("res://data/dishes/fried_chicken.tres")
## How far above a station's top edge the arrow floats (clears the "E" badge), and how much it bobs.
const ARROW_GAP: float = 52.0
const ARROW_BOB: float = 8.0
## Short pause between steps so a finished step does not flash away instantly.
const STEP_DELAY: float = 0.5
## How far the player must walk to finish the first step.
const MOVE_DISTANCE: float = 150.0
## Arrow points (screen) just under the top bar: its customers' half, its boss half, and its middle.
const BAR_LEFT: Vector2 = Vector2(720, 104)
const BAR_RIGHT: Vector2 = Vector2(1180, 104)
const BAR_CENTER: Vector2 = Vector2(950, 104)
## How far the panel moves up while the boss box is showing under it.
const BOSS_BOX_ROOM: float = 210.0

## The game root (game.tscn), set by game.gd before this is added.
var game: Node2D

var _player: Player
var _stations: Node
var _steps: Array[Dictionary] = []
var _index: int = -1
var _wait: float = 0.0
var _time: float = 0.0
var _served: bool = false
var _start_position: Vector2
## How far the panel is moved up right now (see BOSS_BOX_ROOM).
var _panel_lift: float = 0.0

@onready var panel: PanelContainer = $Panel
@onready var step_label: Label = %Step
@onready var text_label: Label = %Text
@onready var skip_button: Button = %SkipButton
@onready var arrow: Polygon2D = %Arrow


func _ready() -> void:
	_player = game.get_node("Player") as Player
	_stations = game.get_node("Stations")
	_start_position = _player.global_position
	# No keyboard focus: Space (interact) must not press "Lewati" by accident.
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.pressed.connect(_finish)
	OrderManager.add_order(TUTORIAL_DISH)
	OrderManager.order_served.connect(_on_served)

	_steps = [
		_step("Selamat datang di dapur! Jalan dengan W A S D.", "", _moved),
		_step("Hadap Kulkas lalu tekan E. Pilih Mentega dengan A / D, ambil dengan E.", "Kulkas",
				_holding.bind(&"mentega")),
		_step("Menggoreng pakai teflon. Masukkan mentega ke teflon di kompor Goreng (E).", "Goreng",
				_butter_in),
		_step("Mentega sedang meleleh. Sambil menunggu, ambil Ayam dari Kulkas.", "Kulkas", _chicken_ready),
		_step("Tunggu mentega meleleh (kotak kuning di teflon hilang jadi minyak), lalu masukkan ayam ke teflon (E).",
				"Goreng", _chicken_frying),
		_step("Ayam matang sendiri, jadi kamu bisa kerja lain. Ambil piring dari rak Piring (E).", "Piring",
				_holding_plate),
		_step("Taruh piring di Counter yang kosong (E).", "Counter1", _plate_down),
		_step("Ambil Nasi dari Rak Bahan, lalu taruh di atas piring (E di Counter).", "RakBahan",
				_plate_has.bind(&"nasi", Item.State.RAW)),
		_step("Saat jarum meteran di zona hijau, angkat ayam (E), lalu taruh di piring. "
				+ "Kalau gosong, buang ke Sampah dan goreng lagi.", "Goreng",
				_plate_has.bind(&"ayam", Item.State.FRIED)),
		_step("Fried Chicken siap! Ambil piringnya dan bawa ke Meja Saji (E).", "MejaSaji", _was_served),
		_step("Hebat! Sekarang lihat bar di atas. Jarumnya mulai di tengah. Menyajikan sesuai RESEP "
				+ "(seperti barusan) menarik jarum ke KIRI: pelanggan senang, tapi bos kesal.  [E lanjut]",
				BAR_LEFT, _pressed_interact, GameState.set_balance.bind(-30.0)),
		_step("Kadang bos punya permintaan aneh. Wajah dan perintahnya muncul di kotak bawah, juga di tiket. "
				+ "Mengikuti versi bos menarik jarum ke KANAN: bos senang, pelanggan kurang suka.  [E lanjut]",
				BAR_RIGHT, _pressed_interact, _boss_example, true),
		_step("Usahakan jarum di SEIMBANG (hijau tengah). Condong ke Pelanggan: bos kesal, permintaan aneh makin "
				+ "sering. Condong ke Bos: restoran sepi, pelanggan jarang datang. Jarum menyentuh MERAH = kalah! "
				+ "Pelanggan pergi = rating anjlok, jarum loncat ke kanan. Waktu habis = langsung lanjut ke hari "
				+ "berikutnya, makin lama makin sulit. Bertahanlah selama mungkin!  [E lanjut]",
				BAR_CENTER, _pressed_interact, GameState.set_balance.bind(0.0)),
		_step("Tips: R = Buku Resep. G = jatuhkan barang (minuman / sup bisa tumpah, lantai jadi licin). "
				+ "Potong: A / D bergantian. Tumbuk: E berulang. Soup & Ramen: semua bahan masuk panci Rebus, sayur dipotong dulu.\n"
				+ "Tekan E untuk mulai Hari 1.", "", _pressed_interact),
	]
	_show_step(0)


func _process(delta: float) -> void:
	_time += delta
	_place_arrow()
	if _wait > 0.0:
		_wait -= delta
		return
	if (_steps[_index]["done"] as Callable).call():
		if _index == _steps.size() - 1:
			_finish()
		else:
			AudioManager.play_sfx(&"pickup")
			_show_step(_index + 1)
			_wait = STEP_DELAY


## target: a station node name, "" for no arrow, or a Vector2 point under the top bar (the arrow points up).
## enter runs when the step shows. lift moves the panel up, out of the way of the boss box at the bottom.
func _step(text: String, target: Variant, done: Callable, enter: Callable = Callable(),
		lift: bool = false) -> Dictionary:
	return {"text": text, "target": target, "done": done, "enter": enter, "lift": lift}


func _show_step(index: int) -> void:
	_index = index
	step_label.text = "Tutorial %d / %d" % [_index + 1, _steps.size()]
	text_label.text = _steps[_index]["text"]
	var lift: float = BOSS_BOX_ROOM if _steps[_index]["lift"] else 0.0
	panel.offset_top += _panel_lift - lift
	panel.offset_bottom += _panel_lift - lift
	_panel_lift = lift
	var enter: Callable = _steps[_index]["enter"]
	if enter.is_valid():
		enter.call()


## A sample boss request in the boss box, with the needle pulled toward the boss.
func _boss_example() -> void:
	GameState.set_balance(30.0)
	(game.get_node("HUD/BossBubble") as BossBubble).say("Contoh: \"Ayamnya gosongin aja, biar crispy!\"")


## Bobbing arrow over this step's station or under the top bar (hidden when the step has none).
func _place_arrow() -> void:
	var bob: float = sin(_time * 6.0) * ARROW_BOB
	if _steps[_index]["target"] is Vector2:
		arrow.visible = true
		arrow.rotation = PI
		arrow.position = (_steps[_index]["target"] as Vector2) + Vector2(0.0, bob)
		return
	arrow.rotation = 0.0
	var target: String = _steps[_index]["target"]
	arrow.visible = target != ""
	if not arrow.visible:
		return
	var station: Station = _stations.get_node(target) as Station
	var top: float = (station.collision.shape as RectangleShape2D).size.y / 2.0
	arrow.position = station.global_position + Vector2(0.0, -top - ARROW_GAP + bob)


func _finish() -> void:
	set_process(false)
	GameState.tutorial_pending = false
	get_tree().reload_current_scene()


func _on_served(_order: Order, _result: Order.Result, _items: Array[Item]) -> void:
	_served = true


# --- Step checks: each looks at the kitchen as it is right now. ---

func _moved() -> bool:
	return _player.global_position.distance_to(_start_position) >= MOVE_DISTANCE


func _holding(id: StringName) -> bool:
	for carried: Holdable in _player.held_items:
		if carried is Item and (carried as Item).data.id == id:
			return true
	return false


func _goreng() -> CookingStation:
	return _stations.get_node("Goreng") as CookingStation


func _butter_in() -> bool:
	return _goreng().has_butter() or _goreng().item != null


func _chicken_frying() -> bool:
	return _goreng().item is Item and (_goreng().item as Item).data.id == &"ayam"


func _chicken_ready() -> bool:
	return _holding(&"ayam") or _chicken_frying()


func _holding_plate() -> bool:
	return not _plates().is_empty()


func _plate_down() -> bool:
	return _plates().any(func(plate: Plate) -> bool: return not (plate in _player.held_items))


func _plate_has(id: StringName, state: Item.State) -> bool:
	for plate: Plate in _plates():
		for food: Item in plate.items:
			if food.data.id == id and food.state == state:
				return true
	return false


func _was_served() -> bool:
	return _served


func _pressed_interact() -> bool:
	return Input.is_action_just_pressed(&"interact")


## Every plate in the kitchen: in hand, on a station, or on the floor.
func _plates() -> Array[Plate]:
	var found: Array[Plate] = []
	for carried: Holdable in _player.held_items:
		if carried is Plate:
			found.append(carried as Plate)
	for station: Node in _stations.get_children():
		if station is Station and (station as Station).item is Plate:
			found.append((station as Station).item as Plate)
	for node: Node in get_tree().get_nodes_in_group(&"floor_items"):
		if node is Plate:
			found.append(node as Plate)
	return found
