extends RefCounted
class_name WinConditionEvaluator

## Resolves standard chess outcomes. Variant win conditions remain plug-in points.

const ONGOING: String = "ONGOING"
const CHECK: String = "CHECK"
const CHECKMATE: String = "CHECKMATE"
const STALEMATE: String = "STALEMATE"
const DRAW_INSUFFICIENT_MATERIAL: String = "DRAW_INSUFFICIENT_MATERIAL"
const DRAW_FIFTY_MOVE: String = "DRAW_FIFTY_MOVE"
const DRAW_REPETITION: String = "DRAW_REPETITION"
const TIMEOUT: String = "TIMEOUT"
const TIMEOUT_DRAW: String = "TIMEOUT_DRAW"


func evaluate_position(
	board: BoardModel,
	side_to_move: String,
	has_legal_moves: bool,
	is_in_check: bool,
	halfmove_clock: int,
	repetition_count: int
) -> Dictionary:
	if not has_legal_moves:
		if is_in_check:
			return _result(CHECKMATE, _opposite_color(side_to_move))
		return _result(STALEMATE, "")

	if has_insufficient_material(board):
		return _result(DRAW_INSUFFICIENT_MATERIAL, "")

	# MVP resolves the FIDE 50-move threshold automatically (100 half-moves).
	if halfmove_clock >= 100:
		return _result(DRAW_FIFTY_MOVE, "")

	# FIDE's automatic repetition threshold is five occurrences.
	if repetition_count >= 5:
		return _result(DRAW_REPETITION, "")

	return _result(CHECK if is_in_check else ONGOING, "")


func evaluate_timeout(board: BoardModel, losing_color: String) -> Dictionary:
	if has_insufficient_material(board):
		return _result(TIMEOUT_DRAW, "")
	return _result(TIMEOUT, _opposite_color(losing_color))


func has_insufficient_material(board: BoardModel) -> bool:
	if board == null:
		return true

	var non_king_pieces: Array = []
	var bishops_square_colors: Array[int] = []

	for piece in board.pieces.values():
		var definition: Dictionary = board.get_piece_definition(piece.type_id)
		if bool(definition.get("is_royal", false)):
			continue
		non_king_pieces.append(piece)

	if non_king_pieces.is_empty():
		return true

	if non_king_pieces.size() == 1:
		var lone_type: String = str(non_king_pieces[0].type_id)
		return lone_type == "bishop" or lone_type == "knight"

	var only_bishops: bool = true
	for piece in non_king_pieces:
		if str(piece.type_id) != "bishop":
			only_bishops = false
			break
		bishops_square_colors.append((piece.origin_pos.x + piece.origin_pos.y) % 2)

	if only_bishops:
		var first_square_color: int = bishops_square_colors[0]
		for square_color in bishops_square_colors:
			if square_color != first_square_color:
				return false
		return true

	return false


func _result(status: String, winner_color: String) -> Dictionary:
	return {
		"status": status,
		"winner_color": winner_color,
		"is_game_over": status != ONGOING and status != CHECK
	}


func _opposite_color(color: String) -> String:
	return "b" if color == "w" else "w"
