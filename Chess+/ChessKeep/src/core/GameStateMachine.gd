extends RefCounted
class_name GameStateMachine

const CollisionResolverScript = preload("res://src/core/CollisionResolver.gd")

## Match flow and mutual-check paradox resolution.
## This class owns state only; MatchScreen owns presentation and setup board references.

enum State {
	STATE_MENU,
	STATE_SETUP_PHASE,
	STATE_COLLISION_CHECK,
	STATE_RESOLVE_PARADOX,
	STATE_BATTLE_PHASE,
	STATE_GAME_OVER
}

const WHITE: String = "w"
const BLACK: String = "b"

signal state_changed(previous_state: int, new_state: int)
signal setup_color_changed(color: String)
signal paradox_timer_updated(seconds_remaining: float)
signal game_over(reason: String, winner_color: String)

var current_state: int = State.STATE_MENU
var is_hotseat: bool = false
var current_setup_color: String = WHITE
var paradox_time_remaining: float = 0.0
var paradox_repair_confirm_enabled: bool = false
var latest_repair_result: String = ""
var last_collision_result: String = ""
var game_over_reason: String = ""
var winner_color: String = ""


func start_match(use_hotseat: bool = false) -> bool:
	if current_state != State.STATE_MENU and current_state != State.STATE_GAME_OVER:
		return false

	is_hotseat = use_hotseat
	current_setup_color = WHITE
	paradox_time_remaining = 0.0
	paradox_repair_confirm_enabled = false
	latest_repair_result = ""
	last_collision_result = ""
	game_over_reason = ""
	winner_color = ""
	_transition(State.STATE_SETUP_PHASE)
	setup_color_changed.emit(current_setup_color)
	return true


## Completes the current player's setup. In Hotseat, White passes to Black first.
func complete_setup_phase(color: String) -> bool:
	if current_state != State.STATE_SETUP_PHASE or color != current_setup_color:
		return false

	if is_hotseat and color == WHITE:
		current_setup_color = BLACK
		setup_color_changed.emit(current_setup_color)
		return true

	_transition(State.STATE_COLLISION_CHECK)
	return true


## Applies the result returned by CollisionResolver after both setup halves are ready.
func complete_collision_check(result: String) -> bool:
	if current_state != State.STATE_COLLISION_CHECK:
		return false
	return _apply_collision_result(result)


## Called after each White edit/undo during the paradox blitz.
## The confirm action remains locked while White's king is attacked or the setup is invalid.
func update_paradox_validation(result: String) -> bool:
	if current_state != State.STATE_RESOLVE_PARADOX:
		return false

	latest_repair_result = result
	paradox_repair_confirm_enabled = (
		result == CollisionResolverScript.CLEAN_START
		or result == CollisionResolverScript.BLACK_IN_CHECK_MATE
	)
	return paradox_repair_confirm_enabled


## Re-evaluates and commits only a repair that has passed the hidden collision check.
func confirm_paradox_repair() -> bool:
	if current_state != State.STATE_RESOLVE_PARADOX or not paradox_repair_confirm_enabled:
		return false

	var result_to_apply: String = latest_repair_result
	paradox_repair_confirm_enabled = false
	_transition(State.STATE_COLLISION_CHECK)
	return _apply_collision_result(result_to_apply)


## Drive the 15-second paradox countdown from the owning scene's _process(delta).
func tick(delta: float) -> void:
	if current_state != State.STATE_RESOLVE_PARADOX or delta <= 0.0:
		return

	paradox_time_remaining = maxf(0.0, paradox_time_remaining - delta)
	paradox_timer_updated.emit(paradox_time_remaining)
	if paradox_time_remaining <= 0.0:
		_finish_game("WHITE_TECHNICAL_LOSS", BLACK)


## Completes a Phase 2 result reported by BattleEngine.
func complete_battle(reason: String, winning_color: String) -> bool:
	if current_state != State.STATE_BATTLE_PHASE:
		return false
	if winning_color != "" and winning_color != WHITE and winning_color != BLACK:
		return false
	_finish_game(reason, winning_color)
	return true


func return_to_menu() -> bool:
	if current_state == State.STATE_BATTLE_PHASE:
		return false
	paradox_time_remaining = 0.0
	paradox_repair_confirm_enabled = false
	_transition(State.STATE_MENU)
	return true


func get_state_name() -> String:
	match current_state:
		State.STATE_MENU:
			return "STATE_MENU"
		State.STATE_SETUP_PHASE:
			return "STATE_SETUP_PHASE"
		State.STATE_COLLISION_CHECK:
			return "STATE_COLLISION_CHECK"
		State.STATE_RESOLVE_PARADOX:
			return "STATE_RESOLVE_PARADOX"
		State.STATE_BATTLE_PHASE:
			return "STATE_BATTLE_PHASE"
		State.STATE_GAME_OVER:
			return "STATE_GAME_OVER"
	return "STATE_UNKNOWN"


func _apply_collision_result(result: String) -> bool:
	last_collision_result = result
	match result:
		CollisionResolverScript.CLEAN_START, CollisionResolverScript.WHITE_IN_CHECK:
			paradox_time_remaining = 0.0
			_transition(State.STATE_BATTLE_PHASE)
			return true
		CollisionResolverScript.BLACK_IN_CHECK_MATE:
			_finish_game("WHITE_OPENING_MATE", WHITE)
			return true
		CollisionResolverScript.MUTUAL_CHECK_PARADOX:
			_enter_paradox()
			return true
		CollisionResolverScript.INVALID_SETUP:
			return false
	return false


func _enter_paradox() -> void:
	current_setup_color = WHITE
	paradox_time_remaining = Constants.PARADOX_BLITZ_SECONDS
	paradox_repair_confirm_enabled = false
	latest_repair_result = CollisionResolverScript.MUTUAL_CHECK_PARADOX
	_transition(State.STATE_RESOLVE_PARADOX)
	setup_color_changed.emit(WHITE)
	paradox_timer_updated.emit(paradox_time_remaining)


func _finish_game(reason: String, winning_color: String) -> void:
	game_over_reason = reason
	winner_color = winning_color
	paradox_time_remaining = 0.0
	paradox_repair_confirm_enabled = false
	_transition(State.STATE_GAME_OVER)
	game_over.emit(game_over_reason, winner_color)


func _transition(new_state: int) -> void:
	if current_state == new_state:
		return
	var previous_state: int = current_state
	current_state = new_state
	state_changed.emit(previous_state, current_state)
