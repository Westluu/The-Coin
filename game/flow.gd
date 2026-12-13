class_name Flow
extends Node
## The flow state machine (architecture section 4). Only Flow changes the state, and
## systems ask allows() instead of keeping flags of their own. Game forwards
## state_changed to Events.flow_changed.

signal state_changed(from: State, to: State)

enum State { TITLE, ARRIVING, PLAYING, TANK_BROKEN, BOSS_INTRO, BOSS_FIGHT, BOSS_WON, MOVING }
enum Action { ORDER, GLOVE, STEER_TANK, ENTER_CASINO, SKIP }

## Every move in the diagram. Anything else is a bug.
const MOVES: Dictionary[State, Array] = {
	State.TITLE: [State.ARRIVING],
	State.ARRIVING: [State.PLAYING],
	State.PLAYING: [State.TANK_BROKEN, State.BOSS_INTRO],
	State.TANK_BROKEN: [State.PLAYING],
	State.BOSS_INTRO: [State.BOSS_FIGHT],
	State.BOSS_FIGHT: [State.PLAYING, State.BOSS_WON],
	State.BOSS_WON: [State.MOVING],
	State.MOVING: [State.ARRIVING],
}

## What each state lets the player do.
const ALLOWS: Dictionary[State, Array] = {
	State.TITLE: [],
	State.ARRIVING: [Action.SKIP],
	State.PLAYING: [Action.ORDER, Action.GLOVE, Action.ENTER_CASINO],
	State.TANK_BROKEN: [Action.SKIP],
	State.BOSS_INTRO: [Action.GLOVE],
	State.BOSS_FIGHT: [Action.STEER_TANK],
	State.BOSS_WON: [Action.SKIP],
	State.MOVING: [Action.SKIP],
}

var state := State.TITLE


static func can_go(from: State, to: State) -> bool:
	return to in MOVES[from]


func allows(action: Action) -> bool:
	return action in ALLOWS[state]


## Moves to `to`, or refuses a move the diagram lacks: that is a bug, so it is reported.
func go(to: State) -> bool:
	if not can_go(state, to):
		push_error("flow: no move from %s to %s" % [State.keys()[state], State.keys()[to]])
		return false
	var from := state
	state = to
	state_changed.emit(from, to)
	return true
