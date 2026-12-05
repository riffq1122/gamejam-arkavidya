class_name Balance
## All gameplay tuning numbers in one place (Panduan.md 7.2: "satu tempat konfigurasi").
## Per-ingredient cook times live in each IngredientData .tres instead.

# --- Goreng & rebus (Panduan.md 6.2.2) ---
## Cook-time multiplier per cooking method: rebus is a bit slower than goreng.
const COOK_TIME_SCALE: Dictionary = {
	Item.State.FRIED: 1.0,
	Item.State.BOILED: 1.3,
}
## Width of the PERFECT band in the middle of the "Matang" zone, as a fraction of that zone.
const COOK_PERFECT_WINDOW: float = 0.25
## Seconds before "Gosong" when the meter starts blinking a warning.
const COOK_WARNING_TIME: float = 2.5
## Seconds the mentega takes to melt in the teflon before food can go in.
const BUTTER_MELT_TIME: float = 2.0
## Frying in a dry teflon (no mentega): the "Matang" zone shrinks to this fraction, so it burns much sooner.
const DRY_PAN_COOK_WINDOW: float = 0.35

# --- Potong & mashing minigames (Panduan.md 6.2.1) ---
## Alternating A/D presses needed to finish chopping.
const CHOP_CUTS: int = 6
## Wrong-order presses allowed before the result counts as MESSY.
const CHOP_MAX_MISTAKES: int = 0
## E presses needed to fill the mash bar (if the player never stops).
const MASH_PRESSES: int = 10
## Bar fraction lost per second while the player isn't pressing.
const MASH_DECAY: float = 0.15
## Finishing the mash within this many seconds counts as PERFECT, slower is MESSY.
const MASH_PERFECT_TIME: float = 3.0

# --- Pesanan & bos (Panduan.md 7.1) ---
## Tickets on the order board at once.
const MAX_ORDERS: int = 3
## Seconds the boss dialogue box stays up.
const BOSS_LINE_TIME: float = 5.0
## Below this fraction of patience left, the ticket blinks red, wobbles and plays a warning sound.
const ORDER_HURRY_RATIO: float = 0.25

# --- Tumpahan & lantai licin (Panduan.md 7.7) ---
## Chance that a drink or a soup set down on the floor (G) splashes a puddle. The food itself stays.
const SPILL_CHANCE: float = 0.5
## Seconds a puddle lasts before it has dried up.
const PUDDLE_LIFETIME: float = 12.0
## How quickly the player's speed follows the keys on a wet floor (per second; lower = slipperier).
const SLIDE_GRIP: float = 2.5
## Seconds the slide carries on after leaving the puddle.
const SLIDE_AFTER: float = 0.3

# --- Jarum tarik-tambang (Panduan.md 7.2 - 7.3) ---
# Shift length, safe zone, order target, order pace and boss / customer / drink chances are per day: res://data/days/.
## The needle runs from -NEEDLE_LIMIT (customers' side) to +NEEDLE_LIMIT (boss's side); reaching an end fails the shift.
const NEEDLE_LIMIT: float = 100.0

# Effects are Vector2(boss change, rating change). The needle moves by boss change - rating change:
# pleasing the boss pulls it right, pleasing the customers pulls it left.
## Serving the boss version, per weirdness of the request.
const BOSS_VERSION_EFFECT: Dictionary = {
	ModifierData.Weirdness.NORMAL: Vector2(8, -2),
	ModifierData.Weirdness.WEIRD: Vector2(14, -7),
	ModifierData.Weirdness.CHAOS: Vector2(22, -14),
}
## Rating gained by serving the base recipe.
const BASE_RATING_GAIN: float = 12.0
## Extra rating for a food order served with its drink (more work than food alone).
const DRINK_RATING_BONUS: float = 4.0
## Boss loss when the base recipe is served instead of his request, per weirdness of the ignored request.
const IGNORED_REQUEST_BOSS_LOSS: Dictionary = {
	ModifierData.Weirdness.NORMAL: 4.0,
	ModifierData.Weirdness.WEIRD: 8.0,
	ModifierData.Weirdness.CHAOS: 12.0,
}
## A plate that matches no ticket.
const WRONG_EFFECT: Vector2 = Vector2(-5, -5)
## Half-width of the middle "SEIMBANG" segment of the needle bar (same units as the needle).
## Ending the shift inside it = "Sempurna!"; outside it (but inside the safe zone) the needle "leans".
const BALANCED_ZONE: float = 15.0
## Leaning toward Pelanggan: the annoyed boss adds requests (added to the day's boss_request_chance).
const LEAN_BOSS_CHANCE_BONUS: float = 0.25
## Leaning toward Bos: the restaurant empties, new customers come this many times slower.
const LEAN_SPAWN_SLOWDOWN: float = 1.5
## A customer who left because the ticket ran out of time: the rating plunges, so the needle jumps right
## (+20). There is no order target, so this is what makes idling fail.
const EXPIRED_EFFECT: Vector2 = Vector2(-5, -25)

# Food quality only changes the rating, per item on the served plate.
const QUALITY_PERFECT_BONUS: float = 2.0 ## doneness PERFECT (the star)
const QUALITY_BAD_COOK_PENALTY: float = 3.0 ## UNDERCOOKED or BURNT (unless the boss asked for it)
const QUALITY_MESSY_PENALTY: float = 2.0 ## messy chopping or mashing
