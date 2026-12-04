class_name DayData
extends Resource
## One day (level) of the shift (Panduan.md 7.5). Files in res://data/days/ are played in file-name order
## (day_1, day_2, ...). Later days: weirder boss requests, more special customers, higher pass lines.

## Shown in the HUD and the shift summary, e.g. "Hari 1".
@export var display_name: String = "Hari 1"
## Shift length in seconds.
@export var shift_duration: float = 210.0
## The tug-of-war needle (-100 customers .. 100 boss) must end the shift within this distance of the centre.
@export var safe_zone: float = 40.0
## Dishes and drinks that can be ordered today. Empty = everything in res://data/dishes/.
@export var menu: Array[DishData] = []
## Seconds between new orders while the board has a free slot.
@export var order_interval: float = 20.0
## Chance that a food order also asks for a drink from today's menu.
@export var drink_with_food_chance: float = 0.3

@export_group("Boss requests")
## Chance that a new order comes with a boss request.
@export var boss_request_chance: float = 0.6
## Relative chance of picking a request of each weirdness (0 = never today).
@export var normal_weight: float = 1.0
@export var weird_weight: float = 1.0
@export var chaos_weight: float = 0.0

@export_group("Customers")
## Chance that a customer is special (a type with a badge); the special types are then picked by spawn_weight.
@export var special_customer_chance: float = 0.2


func weirdness_weight(weirdness: ModifierData.Weirdness) -> float:
	match weirdness:
		ModifierData.Weirdness.WEIRD:
			return weird_weight
		ModifierData.Weirdness.CHAOS:
			return chaos_weight
		_:
			return normal_weight
