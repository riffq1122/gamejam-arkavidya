extends Panel
## Order board on the back wall: shows OrderManager's active orders on the three tickets, oldest on the left.

@onready var tickets: Array[OrderTicket] = [$Tickets/Ticket1, $Tickets/Ticket2, $Tickets/Ticket3]


func _ready() -> void:
	OrderManager.order_added.connect(_refresh.unbind(1))
	OrderManager.order_removed.connect(_refresh.unbind(1))
	OrderManager.order_served.connect(_refresh.unbind(3)) # ticks a served part of a food + drink ticket
	_refresh()


func _refresh() -> void:
	for i: int in tickets.size():
		if i < OrderManager.orders.size():
			tickets[i].show_order(OrderManager.orders[i])
		else:
			tickets[i].clear()
