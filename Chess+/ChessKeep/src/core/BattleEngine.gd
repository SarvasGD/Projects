extends RefCounted
class_name BattleEngine

## Phase 2 rules engine. Move generation is data-driven; classic special rules are
## applied only to the six standard chess piece IDs.

const BoardModelScript = preload("res://src/core/BoardModel.gd")
const WinConditionEvaluatorScript = preload("res://src/core/WinConditionEvaluator.gd")

const WHITE: String = "w"
const BLACK: String = "b"
const STARTING_CLOCK_SECONDS: float = 180.0
const CLOCK_INCREMENT_SECONDS: float = 2.0
const NO_SQUARE: Vector2i = Vector2i(-1, -1)
const PROMOTION_TYPES: Array[String] = ["queen", "rook", "bishop", "knight"]

signal turn_management_phase(color: String)
signal time_updated(white_seconds: float, black_seconds: float)
signal game_over(result: Dictionary)

var board_model: BoardModel
var side_to_move: String = WHITE
var en_passant_target: Vector2i = NO_SQUARE
var halfmove_clock: int = 0
var fullmove_number: int = 1
var move_history: Array[Dictionary] = []
var last_move: Dictionary = {}
var position_counts: Dictionary = {}
var current_status: String = WinConditionEvaluatorScript.ONGOING
var win_condition_type: String = "CHECKMATE"
var is_in_check: bool = false
var is_game_over: bool = false
var game_over_result: Dictionary = {}
var _is_search_snapshot: bool = false
var clock_remaining: Dictionary = {
	WHITE: STARTING_CLOCK_SECONDS,
	BLACK: STARTING_CLOCK_SECONDS
}

var _win_condition_evaluator = WinConditionEvaluatorScript.new()


func _init(
	existing_board: BoardModel = null,
	initial_side_to_move: String = WHITE,
	refresh_initial_status: bool = true
) -> void:
	board_model = existing_board
	if initial_side_to_move == WHITE or initial_side_to_move == BLACK:
		side_to_move = initial_side_to_move
	if board_model == null or not board_model.databases_loaded:
		current_status = "INVALID_POSITION"
		is_game_over = true
		game_over_result = {
			"status": current_status,
			"winner_color": "",
			"is_game_over": true
		}
		return

	position_counts[_position_key()] = 1
	if refresh_initial_status:
		_refresh_status()


## Returns an isolated engine with every rule-relevant field copied.
## AI search must never mutate the live match or drop transient rights.
func create_search_copy() -> BattleEngine:
	if board_model == null:
		return null
	var copied_board: BoardModel = _duplicate_board(board_model)
	if copied_board == null:
		return null
	var duplicate: BattleEngine = BattleEngine.new(copied_board, side_to_move, false)
	duplicate.en_passant_target = en_passant_target
	duplicate.halfmove_clock = halfmove_clock
	duplicate.fullmove_number = fullmove_number
	duplicate.move_history = move_history.duplicate(true)
	duplicate.last_move = last_move.duplicate(true)
	duplicate.position_counts = position_counts.duplicate(true)
	duplicate.current_status = current_status
	duplicate.win_condition_type = win_condition_type
	duplicate.is_in_check = is_in_check
	duplicate.is_game_over = is_game_over
	duplicate.game_over_result = game_over_result.duplicate(true)
	duplicate.clock_remaining = clock_remaining.duplicate(true)
	duplicate._is_search_snapshot = true
	return duplicate


## Returns all legal moves for the side to move, or the legal moves of one piece.
## Every move contains Vector2i values in "from" and "to" and a stable "piece_id".
func get_legal_moves(piece_id: String = "") -> Array[Dictionary]:
	if is_game_over:
		return []
	if not piece_id.is_empty():
		return get_legal_moves_for_piece(piece_id)
	return _get_legal_moves_for_color(side_to_move)


func get_legal_moves_for_color(piece_color: String) -> Array[Dictionary]:
	if is_game_over or piece_color != side_to_move:
		return []
	return _get_legal_moves_for_color(piece_color)


## Early-exit legality query used at minimax leaves to identify stalemate
## without materializing every legal destination in a position.
func has_any_legal_move() -> bool:
	if is_game_over or board_model == null:
		return false
	var original_board: BoardModel = board_model
	for piece in original_board.get_pieces_for_color(side_to_move):
		var pseudo_moves: Array[Dictionary] = _generate_pseudo_legal_moves(piece)
		for candidate in pseudo_moves:
			if bool(candidate.get("is_castling", false)) and not _is_castling_path_safe(candidate):
				continue
			var simulated_board: BoardModel = _duplicate_board(original_board)
			if simulated_board == null or not _apply_move_to_board(simulated_board, candidate, "queen"):
				continue
			board_model = simulated_board
			var king_is_safe: bool = not is_king_attacked(side_to_move)
			board_model = original_board
			if king_is_safe:
				return true
	board_model = original_board
	return false


func get_legal_moves_for_piece(piece_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if is_game_over or board_model == null:
		return result

	var piece = board_model.get_piece(piece_id)
	if piece == null or piece.color != side_to_move:
		return result

	var pseudo_moves: Array[Dictionary] = _generate_pseudo_legal_moves(piece)
	for candidate in pseudo_moves:
		if bool(candidate.get("is_castling", false)) and not _is_castling_path_safe(candidate):
			continue

		var simulated_board: BoardModel = _duplicate_board(board_model)
		if simulated_board == null:
			continue
		if not _apply_move_to_board(simulated_board, candidate, "queen"):
			continue

		var original_board: BoardModel = board_model
		board_model = simulated_board
		var king_is_safe: bool = not is_king_attacked(piece.color)
		board_model = original_board

		if king_is_safe:
			result.append(candidate)
	return result


func get_legal_destinations(piece_id: String) -> Array[Vector2i]:
	var destinations: Array[Vector2i] = []
	for move in get_legal_moves_for_piece(piece_id):
		var target: Vector2i = move["to"]
		if not destinations.has(target):
			destinations.append(target)
	return destinations


## Commits a move by piece ID and destination. Promotion defaults to a queen.
func try_move(piece_id: String, target: Vector2i, promotion_type: String = "queen") -> bool:
	if is_game_over:
		return false
	for move in get_legal_moves_for_piece(piece_id):
		if move["to"] != target:
			continue
		if bool(move.get("is_promotion", false)) and not PROMOTION_TYPES.has(promotion_type):
			return false
		return _commit_move(move, promotion_type)
	return false


## Commits a previously generated move after revalidating it against the current board.
## This is the stable entry point intended for ChessAI and future controllers.
func play_move(move: Dictionary, promotion_type: String = "queen") -> bool:
	var piece_id: String = str(move.get("piece_id", ""))
	var target: Variant = move.get("to", NO_SQUARE)
	if typeof(target) != TYPE_VECTOR2I:
		return false
	return try_move(piece_id, target, promotion_type)


## Fast path for a move already obtained from this snapshot's legal-move list.
## Restricted to AI search snapshots; live matches must use play_move()/try_move().
func play_generated_move(move: Dictionary, promotion_type: String = "queen") -> bool:
	if not _is_search_snapshot or is_game_over or board_model == null:
		return false
	var piece_id: String = str(move.get("piece_id", ""))
	var moving_piece = board_model.get_piece(piece_id)
	var from_position: Variant = move.get("from", NO_SQUARE)
	var target: Variant = move.get("to", NO_SQUARE)
	if moving_piece == null or typeof(from_position) != TYPE_VECTOR2I or typeof(target) != TYPE_VECTOR2I:
		return false
	if moving_piece.color != side_to_move or moving_piece.origin_pos != from_position:
		return false
	if str(move.get("color", "")) != side_to_move or str(move.get("piece_type", "")) != moving_piece.type_id:
		return false
	if not board_model.is_inside(target):
		return false
	if bool(move.get("is_promotion", false)) and not PROMOTION_TYPES.has(promotion_type):
		return false
	return _commit_move(move, promotion_type)


func on_turn_management_phase(_color: String) -> void:
	# Intentionally empty in the classic ruleset. Future variants hook economy here.
	pass


func tick(delta: float) -> void:
	if is_game_over or delta <= 0.0:
		return
	var remaining: float = maxf(0.0, get_clock_seconds(side_to_move) - delta)
	clock_remaining[side_to_move] = remaining
	time_updated.emit(
		get_clock_seconds(WHITE),
		get_clock_seconds(BLACK)
	)
	if remaining <= 0.0:
		var timeout_result: Dictionary = _win_condition_evaluator.evaluate_timeout(board_model, side_to_move)
		timeout_result["flagged_color"] = side_to_move
		_finish_game(timeout_result)


func get_clock_seconds(piece_color: String) -> float:
	return float(clock_remaining.get(piece_color, 0.0))


func can_claim_threefold_repetition() -> bool:
	return not is_game_over and int(position_counts.get(_position_key(), 0)) >= 3


func claim_threefold_repetition() -> bool:
	if not can_claim_threefold_repetition():
		return false
	_finish_game({
		"status": WinConditionEvaluatorScript.DRAW_REPETITION,
		"winner_color": "",
		"is_game_over": true
	})
	return true


func can_claim_fifty_move_draw() -> bool:
	return not is_game_over and halfmove_clock >= 100


func claim_fifty_move_draw() -> bool:
	if not can_claim_fifty_move_draw():
		return false
	_finish_game({
		"status": WinConditionEvaluatorScript.DRAW_FIFTY_MOVE,
		"winner_color": "",
		"is_game_over": true
	})
	return true


## Returns true when any royal footprint cell belonging to color is attacked.
func is_king_attacked(piece_color: String) -> bool:
	if board_model == null or (piece_color != WHITE and piece_color != BLACK):
		return false

	var attacking_color: String = BLACK if piece_color == WHITE else WHITE
	for royal_piece in board_model.get_pieces_for_color(piece_color):
		var definition: Dictionary = board_model.get_piece_definition(royal_piece.type_id)
		if not bool(definition.get("is_royal", false)):
			continue
		for offset_y in range(royal_piece.size.y):
			for offset_x in range(royal_piece.size.x):
				var royal_cell: Vector2i = royal_piece.origin_pos + Vector2i(offset_x, offset_y)
				if is_square_attacked(royal_cell, attacking_color):
					return true
	return false


func is_square_attacked(target: Vector2i, attacking_color: String) -> bool:
	if board_model == null or not board_model.is_inside(target):
		return false
	if attacking_color != WHITE and attacking_color != BLACK:
		return false
	for attacker in board_model.get_pieces_for_color(attacking_color):
		if _piece_attacks_square(attacker, target):
			return true
	return false


func get_king_position(piece_color: String) -> Vector2i:
	if board_model == null:
		return NO_SQUARE
	for piece in board_model.get_pieces_for_color(piece_color):
		var definition: Dictionary = board_model.get_piece_definition(piece.type_id)
		if bool(definition.get("is_royal", false)):
			return piece.origin_pos
	return NO_SQUARE


func _commit_move(move: Dictionary, promotion_type: String) -> bool:
	var piece_id: String = str(move.get("piece_id", ""))
	var moving_piece = board_model.get_piece(piece_id)
	if moving_piece == null:
		return false

	var moving_color: String = moving_piece.color
	var moving_type: String = moving_piece.type_id
	var from_position: Vector2i = moving_piece.origin_pos
	var to_position: Vector2i = move["to"]
	var captured_position: Vector2i = (
		move.get("en_passant_capture_position", to_position)
		if bool(move.get("is_en_passant", false))
		else to_position
	)
	var captured_piece = board_model.get_piece_at(captured_position)
	var captured_type: String = "" if captured_piece == null else captured_piece.type_id

	turn_management_phase.emit(moving_color)
	on_turn_management_phase(moving_color)

	if not _apply_move_to_board(board_model, move, promotion_type):
		return false

	var next_en_passant_target: Vector2i = NO_SQUARE
	if moving_type == "pawn" and absi(to_position.y - from_position.y) == 2:
		next_en_passant_target = Vector2i(from_position.x, int((from_position.y + to_position.y) / 2))
	en_passant_target = next_en_passant_target

	if moving_type == "pawn" or captured_piece != null:
		halfmove_clock = 0
	else:
		halfmove_clock += 1

	var committed_promotion: String = promotion_type if bool(move.get("is_promotion", false)) else ""
	var uci: String = _square_to_name(from_position) + _square_to_name(to_position)
	if not committed_promotion.is_empty():
		var promotion_suffixes: Dictionary = {
			"queen": "q",
			"rook": "r",
			"bishop": "b",
			"knight": "n"
		}
		uci += str(promotion_suffixes.get(committed_promotion, ""))

	var record: Dictionary = {
		"color": moving_color,
		"piece_type": moving_type,
		"from": from_position,
		"to": to_position,
		"captured_type": captured_type,
		"promotion": committed_promotion,
		"is_en_passant": bool(move.get("is_en_passant", false)),
		"is_castling": bool(move.get("is_castling", false)),
		"fullmove_number": fullmove_number,
		"uci": uci
	}
	move_history.append(record)
	last_move = move.duplicate(true)
	last_move["from"] = from_position
	last_move["to"] = to_position
	last_move["promotion"] = committed_promotion

	if moving_color == BLACK:
		fullmove_number += 1
	side_to_move = BLACK if moving_color == WHITE else WHITE
	clock_remaining[moving_color] = get_clock_seconds(moving_color) + CLOCK_INCREMENT_SECONDS

	var current_key: String = _position_key()
	position_counts[current_key] = int(position_counts.get(current_key, 0)) + 1
	if _is_search_snapshot:
		# Search itself asks for the next legal move list; avoid generating it twice.
		is_in_check = is_king_attacked(side_to_move)
		current_status = WinConditionEvaluatorScript.CHECK if is_in_check else WinConditionEvaluatorScript.ONGOING
	else:
		_refresh_status()
	time_updated.emit(
		get_clock_seconds(WHITE),
		get_clock_seconds(BLACK)
	)
	return true


func _refresh_status() -> void:
	if board_model == null or is_game_over:
		return
	if win_condition_type != "CHECKMATE":
		var variant_result: Dictionary = _win_condition_evaluator.evaluate_variant(win_condition_type, board_model)
		if bool(variant_result.get("handled", false)):
			var resolved_variant: Dictionary = variant_result.get("result", {})
			if bool(resolved_variant.get("is_game_over", false)):
				_finish_game(resolved_variant)
				return

	var legal_moves: Array[Dictionary] = _get_legal_moves_for_color(side_to_move)
	is_in_check = is_king_attacked(side_to_move)
	var repetition_count: int = int(position_counts.get(_position_key(), 1))
	var result: Dictionary = _win_condition_evaluator.evaluate_position(
		board_model,
		side_to_move,
		not legal_moves.is_empty(),
		is_in_check,
		halfmove_clock,
		repetition_count
	)
	current_status = str(result.get("status", WinConditionEvaluatorScript.ONGOING))
	if bool(result.get("is_game_over", false)):
		_finish_game(result)


func _finish_game(result: Dictionary) -> void:
	if is_game_over:
		return
	game_over_result = result.duplicate(true)
	current_status = str(game_over_result.get("status", "GAME_OVER"))
	is_game_over = true
	game_over.emit(game_over_result.duplicate(true))


func _get_legal_moves_for_color(piece_color: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if board_model == null:
		return result
	for piece in board_model.get_pieces_for_color(piece_color):
		var piece_moves: Array[Dictionary] = get_legal_moves_for_piece(piece.id)
		for move in piece_moves:
			result.append(move)
	return result


func _generate_pseudo_legal_moves(piece) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var definition: Dictionary = board_model.get_piece_definition(piece.type_id)
	if definition.is_empty():
		return result

	if piece.type_id == "pawn":
		return _generate_pawn_moves(piece, definition)

	var directional: bool = bool(definition.get("directional_by_color", false))
	var can_jump: bool = bool(definition.get("can_jump", false))
	var step_vectors: Variant = definition.get("step_vectors", [])
	if step_vectors is Array:
		for vector_data in step_vectors:
			var offset: Vector2i = _read_vector(vector_data)
			if directional and piece.color == BLACK:
				offset.y = -offset.y
			var target: Vector2i = piece.origin_pos + offset
			if not board_model.is_inside(target) or not board_model.is_cell_passable(target):
				continue
			var occupant = board_model.get_piece_at(target)
			if occupant != null and (
				occupant.color == piece.color or _is_royal_piece(occupant)
			):
				continue
			result.append(_make_move(piece, target, occupant != null))

	var slide_vectors: Variant = definition.get("slide_vectors", [])
	if slide_vectors is Array:
		for vector_data in slide_vectors:
			var direction: Vector2i = _read_vector(vector_data)
			if directional and piece.color == BLACK:
				direction.y = -direction.y
			if direction == Vector2i.ZERO:
				continue
			var target: Vector2i = piece.origin_pos + direction
			while board_model.is_inside(target) and board_model.is_cell_passable(target):
				var occupant = board_model.get_piece_at(target)
				if occupant == null:
					result.append(_make_move(piece, target, false))
				else:
					if occupant.color != piece.color and not _is_royal_piece(occupant):
						result.append(_make_move(piece, target, true))
					if not can_jump:
						break
				target += direction

	if piece.type_id == "king":
		var castling_moves: Array[Dictionary] = _generate_castling_moves(piece)
		for castling_move in castling_moves:
			result.append(castling_move)
	return result


func _generate_pawn_moves(piece, definition: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var direction: int = 1 if piece.color == WHITE else -1
	var step_vectors: Variant = definition.get("step_vectors", [])
	if step_vectors is Array and not step_vectors.is_empty():
		var forward: Vector2i = _read_vector(step_vectors[0])
		if bool(definition.get("directional_by_color", false)) and piece.color == BLACK:
			forward.y = -forward.y
		var one_step: Vector2i = piece.origin_pos + forward
		if board_model.is_inside(one_step) and board_model.is_cell_passable(one_step):
			if board_model.get_piece_at(one_step) == null:
				result.append(_make_pawn_move(piece, one_step, false, false, NO_SQUARE))

				var double_step: Variant = definition.get("double_step", {})
				if double_step is Dictionary and bool(double_step.get("enabled", false)):
					var start_rows: Variant = double_step.get("starting_rows_by_color", {})
					var start_row: int = int(start_rows.get(piece.color, -1))
					var multiplier: int = int(double_step.get("vector_multiplier", 2))
					var double_target: Vector2i = piece.origin_pos + forward * multiplier
					if (
						not piece.has_moved
						and piece.origin_pos.y == start_row
						and board_model.is_inside(double_target)
						and board_model.is_cell_passable(double_target)
						and board_model.get_piece_at(double_target) == null
					):
						result.append(_make_pawn_move(piece, double_target, false, false, NO_SQUARE))

	var capture_vectors: Variant = definition.get("capture_vectors", [])
	if capture_vectors is Array:
		for vector_data in capture_vectors:
			var offset: Vector2i = _read_vector(vector_data)
			if bool(definition.get("directional_by_color", false)) and piece.color == BLACK:
				offset.y = -offset.y
			var target: Vector2i = piece.origin_pos + offset
			if not board_model.is_inside(target):
				continue
			var occupant = board_model.get_piece_at(target)
			if occupant != null and occupant.color != piece.color and not _is_royal_piece(occupant):
				result.append(_make_pawn_move(piece, target, true, false, NO_SQUARE))
			elif (
				occupant == null
				and target == en_passant_target
				and en_passant_target != NO_SQUARE
			):
				var captured_position: Vector2i = target - Vector2i(0, direction)
				var captured_piece = board_model.get_piece_at(captured_position)
				if (
					captured_piece != null
					and captured_piece.color != piece.color
					and captured_piece.type_id == "pawn"
				):
					result.append(_make_pawn_move(piece, target, true, true, captured_position))
	return result


func _make_pawn_move(
	piece,
	target: Vector2i,
	is_capture: bool,
	is_en_passant: bool,
	en_passant_capture_position: Vector2i
) -> Dictionary:
	var move: Dictionary = _make_move(piece, target, is_capture)
	move["is_en_passant"] = is_en_passant
	if is_en_passant:
		move["en_passant_capture_position"] = en_passant_capture_position
	var promotion_rank: int = board_model.board_height - 1 if piece.color == WHITE else 0
	if target.y == promotion_rank:
		move["is_promotion"] = true
		move["promotion_options"] = PROMOTION_TYPES.duplicate()
	return move


func _make_move(piece, target: Vector2i, is_capture: bool) -> Dictionary:
	return {
		"piece_id": piece.id,
		"piece_type": piece.type_id,
		"color": piece.color,
		"from": piece.origin_pos,
		"to": target,
		"is_capture": is_capture,
		"is_en_passant": false,
		"is_castling": false,
		"is_promotion": false
	}


func _generate_castling_moves(king) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if board_model.board_width != 8 or board_model.board_height != 8 or king.has_moved:
		return result
	var home_rank: int = 0 if king.color == WHITE else 7
	if king.origin_pos != Vector2i(4, home_rank):
		return result

	for castle_side in ["king", "queen"]:
		var rook_file: int = 7 if castle_side == "king" else 0
		var rook = board_model.get_piece_at(Vector2i(rook_file, home_rank))
		if (
			rook == null
			or rook.type_id != "rook"
			or rook.color != king.color
			or rook.has_moved
		):
			continue

		# Build a typed array explicitly; Godot 4.7 does not implicitly
		# convert an untyped Array literal into Array[int].
		var path_files: Array[int] = []
		if castle_side == "king":
			path_files.append(5)
			path_files.append(6)
		else:
			path_files.append(3)
			path_files.append(2)
			path_files.append(1)
		var path_clear: bool = true
		for file_index in path_files:
			var path_position: Vector2i = Vector2i(file_index, home_rank)
			if not board_model.is_cell_passable(path_position) or board_model.get_piece_at(path_position) != null:
				path_clear = false
				break
		if not path_clear:
			continue

		var target_file: int = 6 if castle_side == "king" else 2
		var rook_target_file: int = 5 if castle_side == "king" else 3
		var move: Dictionary = _make_move(king, Vector2i(target_file, home_rank), false)
		move["is_castling"] = true
		move["rook_piece_id"] = rook.id
		move["rook_from"] = rook.origin_pos
		move["rook_to"] = Vector2i(rook_target_file, home_rank)
		result.append(move)
	return result


func _is_castling_path_safe(move: Dictionary) -> bool:
	var color: String = str(move["color"])
	if is_king_attacked(color):
		return false
	var from_position: Vector2i = move["from"]
	var to_position: Vector2i = move["to"]
	var step: int = 1 if to_position.x > from_position.x else -1
	var attacking_color: String = BLACK if color == WHITE else WHITE
	var file_index: int = from_position.x + step
	while true:
		if is_square_attacked(Vector2i(file_index, from_position.y), attacking_color):
			return false
		if file_index == to_position.x:
			break
		file_index += step
	return true


func _apply_move_to_board(target_board: BoardModel, move: Dictionary, promotion_type: String) -> bool:
	var piece_id: String = str(move.get("piece_id", ""))
	var moving_piece = target_board.get_piece(piece_id)
	if moving_piece == null:
		return false
	var target: Vector2i = move["to"]

	if bool(move.get("is_en_passant", false)):
		var capture_position: Vector2i = move.get("en_passant_capture_position", NO_SQUARE)
		var en_passant_piece = target_board.get_piece_at(capture_position)
		if (
			en_passant_piece == null
			or en_passant_piece.color == moving_piece.color
			or en_passant_piece.type_id != "pawn"
		):
			return false
		target_board.remove_piece(en_passant_piece.id)
	else:
		var target_piece = target_board.get_piece_at(target)
		if target_piece != null and target_piece.id != moving_piece.id:
			if target_piece.color == moving_piece.color or _is_royal_piece(target_piece):
				return false
			target_board.remove_piece(target_piece.id)

	if not target_board.move_piece(piece_id, target):
		return false

	if bool(move.get("is_castling", false)):
		var rook_id: String = str(move.get("rook_piece_id", ""))
		var rook_target: Vector2i = move.get("rook_to", NO_SQUARE)
		if target_board.get_piece(rook_id) == null or not target_board.move_piece(rook_id, rook_target):
			return false

	if bool(move.get("is_promotion", false)):
		if not PROMOTION_TYPES.has(promotion_type):
			return false
		var pawn_after_move = target_board.get_piece(piece_id)
		if pawn_after_move == null:
			return false
		var promotion_definition: Dictionary = target_board.get_piece_definition(promotion_type)
		if promotion_definition.is_empty():
			return false
		var size_data: Array = promotion_definition.get("size", [1, 1])
		var promoted_size: Vector2i = Vector2i.ONE
		if size_data.size() == 2:
			promoted_size = Vector2i(int(size_data[0]), int(size_data[1]))
		var promoted_id: String = "%s_promoted_%s_%d" % [
			piece_id,
			promotion_type,
			move_history.size() + 1
		]
		var promoted_color: String = pawn_after_move.color
		var promoted_position: Vector2i = pawn_after_move.origin_pos
		target_board.remove_piece(piece_id)
		var promoted_piece = BoardModelScript.PieceInstance.new(
			promoted_id,
			promotion_type,
			promoted_color,
			promoted_position,
			promoted_size
		)
		promoted_piece.has_moved = true
		if not target_board.add_piece(promoted_piece):
			return false
	return true


func _duplicate_board(source: BoardModel) -> BoardModel:
	if source == null:
		return null
	return source.duplicate_model()


func _is_royal_piece(piece) -> bool:
	var definition: Dictionary = board_model.get_piece_definition(piece.type_id)
	return bool(definition.get("is_royal", false))


func _piece_attacks_square(attacker, target: Vector2i) -> bool:
	var definition: Dictionary = board_model.get_piece_definition(attacker.type_id)
	if definition.is_empty():
		return false

	var directional: bool = bool(definition.get("directional_by_color", false))
	var can_jump: bool = bool(definition.get("can_jump", false))
	var step_vectors: Variant = definition.get("capture_vectors", definition.get("step_vectors", []))
	if step_vectors is Array:
		for vector_data in step_vectors:
			var offset: Vector2i = _read_vector(vector_data)
			if directional and attacker.color == BLACK:
				offset.y = -offset.y
			if attacker.origin_pos + offset == target:
				return true

	var slide_vectors: Variant = definition.get("slide_vectors", [])
	if slide_vectors is Array:
		for vector_data in slide_vectors:
			var direction: Vector2i = _read_vector(vector_data)
			if directional and attacker.color == BLACK:
				direction.y = -direction.y
			if direction == Vector2i.ZERO:
				continue
			var cursor: Vector2i = attacker.origin_pos + direction
			while board_model.is_inside(cursor) and board_model.is_cell_passable(cursor):
				if cursor == target:
					return true
				var blocker = board_model.get_piece_at(cursor)
				if blocker != null and blocker.id != attacker.id and not can_jump:
					break
				cursor += direction
	return false


func _read_vector(vector_data: Variant) -> Vector2i:
	if not vector_data is Array or vector_data.size() != 2:
		return Vector2i.ZERO
	return Vector2i(int(vector_data[0]), int(vector_data[1]))


func _position_key() -> String:
	if board_model == null:
		return ""
	var placement: String = ""
	for rank_text in board_model.get_position_matrix():
		if not placement.is_empty():
			placement += "/"
		placement += rank_text
	var castling: String = _get_castling_rights_key()
	var en_passant: String = _square_to_name(en_passant_target) if _has_legal_en_passant_capture() else "-"
	return "%s %s %s %s" % [placement, side_to_move, castling, en_passant]


## FIDE repetition identity includes an en-passant target only when the side
## to move has at least one legal en-passant capture (including king safety).
func _has_legal_en_passant_capture() -> bool:
	if board_model == null or en_passant_target == NO_SQUARE:
		return false
	var original_board: BoardModel = board_model
	for pawn in original_board.get_pieces_for_color(side_to_move):
		if pawn.type_id != "pawn":
			continue
		var definition: Dictionary = original_board.get_piece_definition(pawn.type_id)
		for candidate in _generate_pawn_moves(pawn, definition):
			if not bool(candidate.get("is_en_passant", false)):
				continue
			var simulated_board: BoardModel = _duplicate_board(original_board)
			if simulated_board == null or not _apply_move_to_board(simulated_board, candidate, "queen"):
				continue
			board_model = simulated_board
			var king_is_safe: bool = not is_king_attacked(side_to_move)
			board_model = original_board
			if king_is_safe:
				return true
	board_model = original_board
	return false


func _get_castling_rights_key() -> String:
	if board_model == null or board_model.board_width != 8 or board_model.board_height != 8:
		return "-"
	var rights: String = ""
	for color in [WHITE, BLACK]:
		var home_rank: int = 0 if color == WHITE else 7
		var king = board_model.get_piece_at(Vector2i(4, home_rank))
		if king == null or king.type_id != "king" or king.color != color or king.has_moved:
			continue
		var short_rook = board_model.get_piece_at(Vector2i(7, home_rank))
		var long_rook = board_model.get_piece_at(Vector2i(0, home_rank))
		if short_rook != null and short_rook.type_id == "rook" and short_rook.color == color and not short_rook.has_moved:
			rights += "K" if color == WHITE else "k"
		if long_rook != null and long_rook.type_id == "rook" and long_rook.color == color and not long_rook.has_moved:
			rights += "Q" if color == WHITE else "q"
	return rights if not rights.is_empty() else "-"


func _square_to_name(position: Vector2i) -> String:
	if position == NO_SQUARE:
		return "-"
	var file_label: String = ""
	var file_index: int = position.x + 1
	while file_index > 0:
		file_index -= 1
		file_label = String.chr(97 + file_index % 26) + file_label
		file_index = int(file_index / 26)
	return "%s%d" % [file_label, position.y + 1]
