extends RefCounted
class_name WinConditionEvaluator

## Resolves standard chess outcomes. Variant win conditions remain plug-in points.

const ONGOING: String = "ONGOING"
const CHECK: String = "CHECK"
const CHECKMATE: String = "CHECKMATE"
const STALEMATE: String = "STALEMATE"
const DRAW_INSUFFICIENT_MATERIAL: String = "DRAW_INSUFFICIENT_MATERIAL"
const DRAW_FIFTY_MOVE: String = "DRAW_FIFTY_MOVE"
const DRAW_SEVENTY_FIVE_MOVE: String = "DRAW_SEVENTY_FIVE_MOVE"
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

	# Fifty moves is claimable; the automatic FIDE threshold is seventy-five moves.
	if halfmove_clock >= 150:
		return _result(DRAW_SEVENTY_FIVE_MOVE, "")

	# FIDE's automatic repetition threshold is five occurrences.
	if repetition_count >= 5:
		return _result(DRAW_REPETITION, "")

	return _result(CHECK if is_in_check else ONGOING, "")


## Extension point for non-standard win conditions used by future modes.
## Returns handled=false when the requested condition is not implemented.
func evaluate_variant(condition_type: String, board: BoardModel) -> Dictionary:
	if board == null:
		return {"handled": false}

	match condition_type:
		"KING_OF_THE_HILL":
			for piece_color in ["w", "b"]:
				for piece in board.get_pieces_for_color(piece_color):
					var definition: Dictionary = board.get_piece_definition(piece.type_id)
					if bool(definition.get("is_royal", false)) and board.has_zone_tag(piece.origin_pos, "HILL_TARGET"):
						return {
							"handled": true,
							"result": _result("KING_OF_THE_HILL", piece_color)
						}
			return {"handled": true, "result": _result(ONGOING, "")}
		"BOSS_DEFEAT":
			var has_boss: bool = false
			var boss_colors: Dictionary = {}
			for piece in board.pieces.values():
				if str(piece.type_id) == "boss":
					has_boss = true
					boss_colors[str(piece.color)] = true
			if not has_boss:
				return {"handled": false}
			for piece_color in ["w", "b"]:
				if not boss_colors.has(piece_color):
					return {
						"handled": true,
						"result": _result("BOSS_DEFEAT", "b" if piece_color == "w" else "w")
					}
			return {"handled": true, "result": _result(ONGOING, "")}
		_:
			return {"handled": false}


func evaluate_timeout(board: BoardModel, losing_color: String) -> Dictionary:
	if board == null or (losing_color != "w" and losing_color != "b"):
		return _result(TIMEOUT_DRAW, "")
	if not _can_opponent_mate_after_timeout(board, losing_color):
		return _result(TIMEOUT_DRAW, "")
	return _result(TIMEOUT, _opposite_color(losing_color))


## FIDE Article 6.9: a flag fall is a draw when the non-flagged side cannot
## checkmate by any legal sequence. This evaluates both armies, not just the
## total material on the board. The common arbiter-table edge cases are explicit.
func _can_opponent_mate_after_timeout(board: BoardModel, losing_color: String) -> bool:
	if has_insufficient_material(board):
		return false

	var winning_color: String = _opposite_color(losing_color)
	var winning_material: Array = _get_non_royal_pieces(board, winning_color)
	var losing_material: Array = _get_non_royal_pieces(board, losing_color)
	if winning_material.is_empty():
		return false

	# A pawn can promote; a rook or queen can deliver mate without assistance.
	for piece in winning_material:
		if str(piece.type_id) == "pawn" or str(piece.type_id) == "rook" or str(piece.type_id) == "queen":
			return true

	# Two or more minor pieces can mate unless the entire position was already
	# classified as dead by has_insufficient_material().
	if winning_material.size() >= 2:
		return true

	# A lone bishop or knight cannot mate a bare king. It may mate with help
	# from the flagged side's remaining pieces; apply the FIDE arbiter examples.
	if losing_material.is_empty():
		return false

	for piece in losing_material:
		if str(piece.type_id) == "pawn":
			return true # A pawn may block escape squares or promote.
	if losing_material.size() >= 2:
		return true

	var winning_minor: String = str(winning_material[0].type_id)
	var flagged_piece = losing_material[0]
	var flagged_type: String = str(flagged_piece.type_id)

	if winning_minor == "bishop":
		if flagged_type == "queen" or flagged_type == "rook":
			return false
		if flagged_type == "bishop":
			var winning_bishop = winning_material[0]
			var winning_square_color: int = (winning_bishop.origin_pos.x + winning_bishop.origin_pos.y) % 2
			var flagged_square_color: int = (flagged_piece.origin_pos.x + flagged_piece.origin_pos.y) % 2
			return winning_square_color != flagged_square_color
		return true # K+B versus K+N can produce mate.
	if winning_minor == "knight":
		return flagged_type != "queen" # K+N cannot mate K+Q; it can mate K+R/B/N.
	return false


func _get_non_royal_pieces(board: BoardModel, piece_color: String) -> Array:
	var result: Array = []
	for piece in board.get_pieces_for_color(piece_color):
		var definition: Dictionary = board.get_piece_definition(piece.type_id)
		if not bool(definition.get("is_royal", false)):
			result.append(piece)
	return result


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

	# K+NN versus a bare king cannot force or construct checkmate without another unit.
	var only_knights: bool = true
	var knight_colors: Dictionary = {}
	for piece in non_king_pieces:
		if str(piece.type_id) != "knight":
			only_knights = false
			break
		knight_colors[str(piece.color)] = int(knight_colors.get(str(piece.color), 0)) + 1
	if only_knights and non_king_pieces.size() == 2 and knight_colors.size() == 1:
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
