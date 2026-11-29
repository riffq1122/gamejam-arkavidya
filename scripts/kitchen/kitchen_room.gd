extends Node2D
## Root controller for the 640x360 kitchen room layout and station helpers.

signal order_bell_rung
signal station_interacted(station_name: String)

@onready var board_pesanan: Node2D = $Stations/BoardPesanan
@onready var cashier_window: Node2D = $Stations/CashierWindow
@onready var order_bell: Node2D = $Stations/OrderBell
@onready var serving_counter: Node2D = $Stations/ServingCounter
@onready var station_kompor: Node2D = $Stations/StationKompor
@onready var station_potong: Node2D = $Stations/StationPotong
@onready var station_cuci: Node2D = $Stations/StationCuci
@onready var station_minuman: Node2D = $Stations/StationMinuman
@onready var station_bahan: Node2D = $Stations/StationBahan


func _ready() -> void:
	if order_bell and order_bell.has_signal("bell_rung"):
		order_bell.bell_rung.connect(_on_order_bell_rung)


func ring_order_bell() -> void:
	if order_bell and order_bell.has_method("ring_bell"):
		order_bell.ring_bell()


func get_order_board() -> Node2D:
	return board_pesanan


func get_station(station_name: String) -> Node2D:
	var stations_root := get_node_or_null("Stations")
	if stations_root == null:
		return null
	return stations_root.get_node_or_null(station_name) as Node2D


func get_all_stations() -> Array[Node2D]:
	var result: Array[Node2D] = []
	var candidates: Array[Node2D] = [
		board_pesanan,
		cashier_window,
		order_bell,
		serving_counter,
		station_kompor,
		station_potong,
		station_cuci,
		station_minuman,
		station_bahan,
	]
	for node in candidates:
		if node != null:
			result.append(node)
	return result


func get_serve_slots() -> Array[Marker2D]:
	var slots: Array[Marker2D] = []
	if serving_counter == null:
		return slots
	for i in range(1, 5):
		var marker := serving_counter.get_node_or_null("ServeSlot%d" % i) as Marker2D
		if marker != null:
			slots.append(marker)
	return slots


func notify_station_interacted(station_name: String) -> void:
	station_interacted.emit(station_name)


func _on_order_bell_rung() -> void:
	order_bell_rung.emit()
