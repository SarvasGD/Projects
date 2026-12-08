extends Resource
class_name MatchConfig

## Runtime configuration for a Phase 1 match. UI-only debug options remain in MatchScreen.

@export_range(1, 32, 1) var board_width: int = Constants.DEFAULT_BOARD_WIDTH
@export_range(1, 32, 1) var board_height: int = Constants.DEFAULT_BOARD_HEIGHT
@export_range(4, 54, 1) var white_moves_limit: int = Constants.MIN_HANDICAP_MOVES
@export_range(4, 54, 1) var black_moves_limit: int = Constants.MIN_HANDICAP_MOVES
@export var is_defender_visible: bool = false
@export var win_condition_type: String = "CHECKMATE"


func get_moves_limit_for(color: String) -> int:
	return white_moves_limit if color == "w" else black_moves_limit


func set_moves_limit_for(color: String, value: int) -> bool:
	if value < Constants.MIN_HANDICAP_MOVES or value > Constants.MAX_SANDBOX_MOVES:
		return false
	if color == "w":
		white_moves_limit = value
	elif color == "b":
		black_moves_limit = value
	else:
		return false
	return true
