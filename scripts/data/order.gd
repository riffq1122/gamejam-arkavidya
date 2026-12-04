class_name Order
extends RefCounted
## One active ticket on the order board: a dish, maybe a boss request, a customer and a patience timer.
## A food + drink ticket is served in two parts (plate and drink, any order); it is done when both are in.

## How served items were judged. GameState turns these into boss / rating bar changes.
enum Result {
	BOSS, ## the boss version of a ticket with a boss request
	BASE, ## the original base recipe ("back to basics")
	WRONG, ## matches no ticket
	DRINK, ## the drink part of a food + drink ticket
}

var dish: DishData
## The boss request for this ticket, or null for a plain order.
var modifier: ModifierData
var customer: CustomerData
## A drink ordered with the food (served separately, by hand), or null.
var drink: DishData = null
var food_served: bool = false
var drink_served: bool = false
var patience: float
var time_left: float


func _init(order_dish: DishData, order_modifier: ModifierData, order_customer: CustomerData) -> void:
	dish = order_dish
	modifier = order_modifier
	customer = order_customer
	patience = order_customer.patience
	time_left = patience


## How served items fit the part of this ticket still waiting: the drink (DRINK), or the food
## (BOSS / BASE). WRONG if they fit neither.
func judge(items: Array[Item]) -> Result:
	if drink != null and not drink_served and drink.matches(items):
		return Result.DRINK
	if food_served:
		return Result.WRONG
	if modifier != null and modifier.matches(items):
		return Result.BOSS
	if dish.matches(items):
		return Result.BASE
	return Result.WRONG


## Marks the judged part as served. Returns true when the whole ticket is done.
func mark_served(result: Result) -> bool:
	if result == Result.DRINK:
		drink_served = true
	else:
		food_served = true
	return is_done()


## True once every part (food, and the drink if any) has been served.
func is_done() -> bool:
	return food_served and (drink == null or drink_served)
