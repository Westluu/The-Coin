extends Node
## The signal bus: events that systems far apart care about. Actors emit them;
## the HUD, sound, camera and self-play tests listen, without being wired to
## each actor. Keep it to events, never state.

## The mallet came down at `at` (on the ground) with this reach.
signal slammed(at: Vector3, reach: float)
## Something asked for screen shake (0..1, added to the current shake).
signal shake_requested(amount: float)
## The bowl lost health. `health` and `most` are in half hearts.
signal bowl_hit(health: int, most: int)
signal bowl_repaired(health: int, most: int)
signal bowl_broken
## Coins changed (after the change).
signal coins_changed(coins: float)
