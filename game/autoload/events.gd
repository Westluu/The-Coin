extends Node
## Signals for observers only: sound, shake, the HUD and self-play (architecture 8.1).
## No game rule may depend on a listener. Events are past tense. A new event needs a line
## in the architecture's events table, and is added here when its sender exists.

signal flow_changed(from: Flow.State, to: Flow.State)
signal money_changed(currency: Price.Currency, amount: float, delta: float, source: StringName)
signal smashed(at: Vector3, things_hit: int, combo: int)
signal junk_hit(kind: StringName, at: Vector3, broke: bool)
signal scrap_burst(at: Vector3, metal: MetalDef, units: int)
signal order_placed(order: OrderDef)
signal conveyor_stalled(stalled: bool)
signal melt_started(batch: Dictionary[StringName, int])
signal coins_stamped(batch: Dictionary[StringName, int], coins: float, at: Vector3)
signal fenced(coins: float, cash: float)
signal tank_hit(hearts: int, most: int)
signal tank_repaired(hearts: int, most: int)
signal tank_broken
signal bot_woke(kind: StringName, at: Vector3)
signal bot_warning(kind: StringName, at: Vector3)
signal bot_attacked(kind: StringName, at: Vector3)
signal bot_broken(kind: StringName, at: Vector3, was_asleep: bool)
signal delivery_landed(order: OrderDef, at: Vector3)
