extends RefCounted
class_name WinConditionEvaluator

## Pluggable end-of-game rules. CHECKMATE is the active MVP ruleset.
## Alternative game modes are intentionally extension points, not silently approximated.

const CHECKMATE: String = "CHECKMATE"
const KING_OF_THE_HILL: String = "KING_OF_THE_HILL"
const BOSS_DEFEAT: String = "BOSS_DEFEAT"


func evaluate(engine, condition_type: String = CHECKMATE) -> Dictionary:
	if engine == null or engine.board_model == null:
		return _ongoing()

	match condition_type:
		KING_OF_THE_HILL:
			return _evaluate_king_of_the_hill(engine)
		BOSS_DEFEAT:
			return _evaluate_boss_defeat(engine)
		_:
			return _evaluate_checkmate_rules(engine)


func evaluate_timeout(engine, expired_color: String) -> Dictionary:
	var winner: String = "b" if expired_color == "w" else "w"
	if engine.has_mating_material(winner):
		return {
			"finished": true,
			"draw": false,
			"reason": "TIME_FORFEIT",
			"winner_color": winner
		}
	return {
		"finished": true,
		"draw": true,
		"reason": "TIMEOUT_DRAW",
		"winner_color": ""
	}


func _evaluate_checkmate_rules(engine) -> Dictionary:
	var side_to_move: String = engine.active_color
	var legal_moves: Array[Dictionary] = engine.get_all_legal_moves(side_to_move)
	var in_check: bool = engine.is_king_attacked(side_to_move)

	if legal_moves.is_empty():
		if in_check:
			return {
				"finished": true,
				"draw": false,
				"reason": "CHECKMATE",
				"winner_color": "b" if side_to_move == "w" else "w"
			}
		return {
			"finished": true,
			"draw": true,
			"reason": "STALEMATE",
			"winner_color": ""
		}

	if engine.is_insufficient_material():
		return {
			"finished": true,
			"draw": true,
			"reason": "INSUFFICIENT_MATERIAL",
			"winner_color": ""
		}

	# FIDE's 75-move rule is automatic (150 half-moves), except when the
	# immediately preceding move delivered checkmate, handled above.
	if engine.halfmove_clock >= 150:
		return {
			"finished": true,
			"draw": true,
			"reason": "SEVENTY_FIVE_MOVE_DRAW",
			"winner_color": ""
		}

	# Fivefold repetition is automatic. Threefold repetition remains claimable.
	if engine.get_current_position_repetition_count() >= 5:
		return {
			"finished": true,
			"draw": true,
			"reason": "FIVEFOLD_REPETITION",
			"winner_color": ""
		}

	return _ongoing(in_check)


func _ongoing(in_check: bool = false) -> Dictionary:
	return {
		"finished": false,
		"draw": false,
		"reason": "CHECK" if in_check else "ONGOING",
		"winner_color": ""
	}


func _evaluate_king_of_the_hill(_engine) -> Dictionary:
	# Objective implementation is reserved for a future game-mode stage.
	return _ongoing()


func _evaluate_boss_defeat(_engine) -> Dictionary:
	# Objective implementation is reserved for a future game-mode stage.
	return _ongoing()
