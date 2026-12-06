class_name CustomerData
extends Resource
## One customer type (Panduan.md 7.4). Each one is a .tres file in res://data/customers/.
## The scales multiply the rating change from Balance, so a negative scale turns a loss into a gain.

@export var id: StringName
@export var display_name: String
## What kind of customer this is, shown next to the name in the recipe book, e.g. "Pejabat".
@export var role: String
## One line for the recipe book: who this customer is.
@export_multiline var description: String
## Recipe book bullets: how this customer judges food, in on-screen words (no WEIRD/CHAOS).
@export var notes: PackedStringArray = []
## Short line under their dialogue in the bottom box. Empty = description.
@export var bubble_hint: String
## Ticket icon, also the portrait in the dialogue box. While it is empty the ticket shows a coloured badge with display_name instead.
@export var icon: Texture2D
## Lines said in the dialogue box when this customer's ticket arrives (one picked at random). Empty = no dialogue.
@export var lines: PackedStringArray = []
@export var badge_color: Color = Color(0.4, 0.4, 0.4)
## The ordinary customer: no badge on the ticket, and not counted as "special" by DayData.
@export var hide_badge: bool = false
## Seconds this customer waits before leaving.
@export var patience: float = 90.0
## How often this type shows up compared to the others in its group (special or ordinary).
## The chance of a special customer at all is DayData.special_customer_chance.
@export var spawn_weight: float = 1.0

@export_group("Rating scale")
## Base recipe served.
@export var base_rating_scale: float = 1.0
## Boss version served, per weirdness of the request.
@export var boss_normal_rating_scale: float = 1.0
@export var boss_weird_rating_scale: float = 1.0
@export var boss_chaos_rating_scale: float = 1.0


func boss_rating_scale(weirdness: ModifierData.Weirdness) -> float:
	match weirdness:
		ModifierData.Weirdness.WEIRD:
			return boss_weird_rating_scale
		ModifierData.Weirdness.CHAOS:
			return boss_chaos_rating_scale
		_:
			return boss_normal_rating_scale
