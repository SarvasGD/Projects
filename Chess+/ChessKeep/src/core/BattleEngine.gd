extends RefCounted
class_name BattleEngine

## Standard chess rules for Phase 2. Movement geometry is read from pieces_db.json;
## this engine owns turn order, legal-move filtering, special moves, draw rules and clocks.

const WinConditionEvaluatorScript = preload("res://src/core/WinConditionEvaluator.gd")

const WHITE: String = "w"
const BLACK: String = "b"
const PROMOTION_TYPES: Array[String] = ["queen", "rook", "bishop", "knight"]
const DEFAULT_CLOCK_SECONDS: float = 180.0
const DEFAULT_INCREMENT_SECONDS: float = 2.0

signal clock_updated(white_seconds: float, black_seconds: float, active_color: String)
signal turn_changed(active_color: String)
signal game_finished(result: Dictionary)

var board_model: BoardModel
var active_color: String = WHITE
var win_condition_type: String = "CHECKMATE"
var win_condition_evaluator: WinConditionEvaluator
var initial_clock_seconds: float = DEFAULT_CLOCK_SECONDS
var increment_seconds: float = DEFAULT_INCREMENT_SECONDS
var clock_seconds: Dictionary = {"w": DEFAULT_CLOCK_SECONDS, "b": DEFAULT_CLOCK_SECONDS}
var clock_running: bool = true

var en_passant_target: Vector2i = Vector2i(-1, -1)
var en_passant_pawn_id: String = ""
var halfmove_clock: int = 0
var fullmove_number: int = 1
var last_move_info: Dictionary = {}
var move_history: Array[Dictionary] = []
var repetition_counts: Dictionary = {}
var is_finished: bool = false
var last_result: Dictionary = {}


func _init(
	existing_board: BoardModel = null,
	condition_type: String = "CHECKMATE",
	clock_seconds_per_side: float = DEFAULT_CLOCK_SECONDS,
	increment_per_move: float = DEFAULT_INCREMENT_SECONDS,
	evaluate_initial_position: bool = true
) -> void:
	board_model = existing_board
	win_condition_type = condition_type
	initial_clock_seconds = maxf(1.0, clock_seconds_per_side)
	increment_seconds = maxf(0.0, increment_per_move)
	clock_seconds = {"w": initial_clock_seconds, "b": initial_clock_seconds}
	win_condition_evaluator = WinConditionEvaluatorScript.new()
	if board_model != null:
		_record_current_position()
		on_turn_management_phase(active_color)
		clock_updated.emit(clock_seconds[WHITE], clock_seconds[BLACK], active_color)
		if evaluate_initial_position:
			var initial_outcome: Dictionary = win_condition_evaluator.evaluate(self, win_condition_type)
			if bool(initial_outcome.get("finished", false)):
				_finish(initial_outcome)


## Required turn-management extension point. Stage 8 deliberately leaves it empty.
func on_turn_management_phase(_side: String) -> void:
	pass


func get_legal_moves(piece_id: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	if board_model == null or is_finished:
		return result
	var piece: BoardModel.PieceInstance = board_model.get_piece(piece_id)
	if piece == null or piece.color != active_color:
		return result
	for move in _get_legal_moves_for_piece(piece, active_color):
		result.append(move["to"])
	return result


func get_legal_move_records(piece_id: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if board_model == null or is_finished:
		return result
	var piece: BoardModel.PieceInstance = board_model.get_piece(piece_id)
	if piece == null or piece.color != active_color:
		return result
	return _expand_promotion_choices(_get_legal_moves_for_piece(piece, active_color))


## Full move records preserve all four promotion choices for clients such as ChessAI.
func get_all_legal_moves(color: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if board_model == null or is_finished or (color != WHITE and color != BLACK):
		return result
	for piece in board_model.get_pieces_for_color(color):
		result.append_array(_expand_promotion_choices(_get_legal_moves_for_piece(piece, color)))
	return result


func _expand_promotion_choices(moves: Array[Dictionary]) -> Array[Dictionary]:
	var expanded: Array[Dictionary] = []
	for move in moves:
		if _is_promotion_move(move):
			for promotion_type in PROMOTION_TYPES:
				var promoted_move: Dictionary = move.duplicate(true)
				promoted_move["promotion_type"] = promotion_type
				expanded.append(promoted_move)
		else:
			var ordinary_move: Dictionary = move.duplicate(true)
			ordinary_move["promotion_type"] = ""
			expanded.append(ordinary_move)
	return expanded


func _get_legal_moves_for_piece(piece: BoardModel.PieceInstance, color: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if piece == null or piece.color != color:
		return result
	for candidate in _get_pseudo_legal_moves(piece):
		if _leaves_king_safe(candidate, color):
			result.append(candidate)
	return result


## Commits one fully legal move. Promotion must be explicitly selected by the UI.
func try_move(piece_id: String, target: Vector2i, promotion_type: String = "") -> bool:
	if board_model == null or is_finished or not clock_running:
		return false
	var piece: BoardModel.PieceInstance = board_model.get_piece(piece_id)
	if piece == null or piece.color != active_color:
		return false

	var selected_move: Dictionary = {}
	for candidate in _get_legal_moves_for_piece(piece, active_color):
		if candidate["to"] == target:
			selected_move = candidate
			break
	if selected_move.is_empty():
		return false

	var is_promotion: bool = piece.type_id == "pawn" and _is_promotion_rank(target.y, piece.color)
	if is_promotion and not PROMOTION_TYPES.has(promotion_type):
		return false
	if not is_promotion:
		promotion_type = ""

	var mover_color: String = active_color
	var mover_was_pawn: bool = piece.type_id == "pawn"
	var was_capture: bool = not str(selected_move.get("capture_piece_id", "")).is_empty()
	var move_record: Dictionary = selected_move.duplicate(true)
	move_record["promotion_type"] = promotion_type
	move_record["notation"] = _move_to_uci(selected_move, promotion_type)

	if not _apply_move_to_board(selected_move, promotion_type):
		return false

	if mover_was_pawn or was_capture:
		halfmove_clock = 0
	else:
		halfmove_clock += 1
	if mover_color == BLACK:
		fullmove_number += 1

	clock_seconds[mover_color] = float(clock_seconds[mover_color]) + increment_seconds
	active_color = _opposite(mover_color)
	last_move_info = move_record
	move_history.append(move_record)
	_record_current_position()
	on_turn_management_phase(active_color)
	turn_changed.emit(active_color)
	clock_updated.emit(clock_seconds[WHITE], clock_seconds[BLACK], active_color)

	var outcome: Dictionary = win_condition_evaluator.evaluate(self, win_condition_type)
	if bool(outcome.get("finished", false)):
		_finish(outcome)
	return true


## Advances the active player's clock. Called by MatchScreen._process(delta).
func tick_clock(delta: float) -> void:
	if not clock_running or is_finished or delta <= 0.0:
		return
	clock_seconds[active_color] = maxf(0.0, float(clock_seconds[active_color]) - delta)
	clock_updated.emit(clock_seconds[WHITE], clock_seconds[BLACK], active_color)
	if float(clock_seconds[active_color]) <= 0.0:
		var timeout_result: Dictionary = win_condition_evaluator.evaluate_timeout(self, active_color)
		_finish(timeout_result)


func can_claim_fifty_move_draw() -> bool:
	return not is_finished and halfmove_clock >= 100


func can_claim_threefold_repetition() -> bool:
	return not is_finished and get_current_position_repetition_count() >= 3


func can_claim_draw_by_rule() -> bool:
	return can_claim_fifty_move_draw() or can_claim_threefold_repetition()


func claim_draw_by_rule() -> bool:
	if is_finished:
		return false
	if can_claim_fifty_move_draw():
		_finish({"finished": true, "draw": true, "reason": "FIFTY_MOVE_DRAW", "winner_color": ""})
		return true
	if can_claim_threefold_repetition():
		_finish({"finished": true, "draw": true, "reason": "THREEFOLD_REPETITION", "winner_color": ""})
		return true
	return false


func is_king_attacked(color: String) -> bool:
	if board_model == null or (color != WHITE and color != BLACK):
		return false
	for royal_piece in board_model.get_pieces_for_color(color):
		var definition: Dictionary = board_model.get_piece_definition(royal_piece.type_id)
		if not bool(definition.get("is_royal", false)):
			continue
		for offset_y in range(royal_piece.size.y):
			for offset_x in range(royal_piece.size.x):
				var royal_cell: Vector2i = royal_piece.origin_pos + Vector2i(offset_x, offset_y)
				if is_square_attacked(royal_cell, _opposite(color)):
					return true
	return false


func get_king_square(color: String) -> Vector2i:
	if board_model == null:
		return Vector2i(-1, -1)
	for piece in board_model.get_pieces_for_color(color):
		if bool(board_model.get_piece_definition(piece.type_id).get("is_royal", false)):
			return piece.origin_pos
	return Vector2i(-1, -1)


func is_square_attacked(target: Vector2i, attacking_color: String) -> bool:
	if board_model == null or not board_model.is_inside(target):
		return false
	if attacking_color != WHITE and attacking_color != BLACK:
		return false
	for attacker in board_model.get_pieces_for_color(attacking_color):
		if _piece_attacks_square(attacker, target):
			return true
	return false


func _piece_attacks_square(attacker: BoardModel.PieceInstance, target: Vector2i) -> bool:
	var definition: Dictionary = board_model.get_piece_definition(attacker.type_id)
	if definition.is_empty():
		return false
	var directional: bool = bool(definition.get("directional_by_color", false))
	var can_jump: bool = bool(definition.get("can_jump", false))
	var vectors: Variant = (
		definition.get("capture_vectors", definition.get("step_vectors", []))
		if attacker.type_id == "pawn"
		else definition.get("step_vectors", [])
	)
	if vectors is Array:
		for vector_data in vectors:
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
			while board_model.is_inside(cursor):
				if cursor == target:
					return true
				var blocker: BoardModel.PieceInstance = board_model.get_piece_at(cursor)
				if blocker != null and blocker.id != attacker.id and not can_jump:
					break
				cursor += direction
	return false


func is_insufficient_material() -> bool:
	if board_model == null:
		return false
	var non_royal: Array[BoardModel.PieceInstance] = []
	for piece_variant in board_model.pieces.values():
		var piece: BoardModel.PieceInstance = piece_variant as BoardModel.PieceInstance
		if not bool(board_model.get_piece_definition(piece.type_id).get("is_royal", false)):
			non_royal.append(piece)

	for piece in non_royal:
		if piece.type_id == "pawn" or piece.type_id == "rook" or piece.type_id == "queen":
			return false

	if non_royal.size() <= 1:
		return true

	var white_minors: Array[BoardModel.PieceInstance] = []
	var black_minors: Array[BoardModel.PieceInstance] = []
	for minor in non_royal:
		if minor.color == WHITE:
			white_minors.append(minor)
		else:
			black_minors.append(minor)

	# K+NN versus K is also a dead position when the defender has no material.
	if non_royal.size() == 2:
		if (white_minors.size() == 2 and black_minors.is_empty()) or (black_minors.size() == 2 and white_minors.is_empty()):
			if non_royal[0].type_id == "knight" and non_royal[1].type_id == "knight":
				return true

	var all_bishops: bool = true
	var square_colors: Dictionary = {}
	for minor in non_royal:
		if minor.type_id != "bishop":
			all_bishops = false
			break
		square_colors[(minor.origin_pos.x + minor.origin_pos.y) % 2] = true
	if all_bishops and square_colors.size() <= 1:
		return true
	return false


func has_mating_material(color: String) -> bool:
	if board_model == null:
		return false
	var minor_count: int = 0
	var bishop_count: int = 0
	var knight_count: int = 0
	var opponent_has_non_king: bool = false
	for enemy_piece in board_model.get_pieces_for_color(_opposite(color)):
		if not bool(board_model.get_piece_definition(enemy_piece.type_id).get("is_royal", false)):
			opponent_has_non_king = true

	for piece in board_model.get_pieces_for_color(color):
		if bool(board_model.get_piece_definition(piece.type_id).get("is_royal", false)):
			continue
		match piece.type_id:
			"pawn", "rook", "queen":
				return true
			"bishop":
				minor_count += 1
				bishop_count += 1
			"knight":
				minor_count += 1
				knight_count += 1

	# A lone minor piece cannot mate a bare king, but the opponent's own
	# material may make a mating position possible by blocking escape squares.
	if minor_count == 1:
		return opponent_has_non_king
	if minor_count >= 2:
		if bishop_count == 2:
			var square_colors: Dictionary = {}
			for piece in board_model.get_pieces_for_color(color):
				if piece.type_id == "bishop":
					square_colors[(piece.origin_pos.x + piece.origin_pos.y) % 2] = true
			return square_colors.size() > 1 or opponent_has_non_king
		if knight_count == 2 and not opponent_has_non_king:
			return false
		return true
	return false


func get_current_position_repetition_count() -> int:
	return int(repetition_counts.get(_position_key(), 0))


func get_clock_text(color: String) -> String:
	var seconds: float = maxf(0.0, float(clock_seconds.get(color, 0.0)))
	var total_tenths: int = int(ceil(seconds * 10.0))
	var whole_seconds: int = int(total_tenths / 10)
	var tenths: int = total_tenths % 10
	return "%d:%02d.%d" % [int(whole_seconds / 60), whole_seconds % 60, tenths]


func get_move_history() -> Array[Dictionary]:
	return move_history.duplicate(true)


func _get_pseudo_legal_moves(piece: BoardModel.PieceInstance) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var definition: Dictionary = board_model.get_piece_definition(piece.type_id)
	if definition.is_empty():
		return result
	if piece.type_id == "pawn":
		_append_pawn_moves(result, piece, definition)
	else:
		_append_step_moves(result, piece, definition)
		_append_slide_moves(result, piece, definition)
		if piece.type_id == "king":
			_append_castling_moves(result, piece)
	return result


func _append_pawn_moves(result: Array[Dictionary], pawn: BoardModel.PieceInstance, definition: Dictionary) -> void:
	var direction: int = 1 if pawn.color == WHITE else -1
	var one_step: Vector2i = pawn.origin_pos + Vector2i(0, direction)
	if _is_empty_passable(one_step):
		result.append(_make_move(pawn, one_step))
		var double_step: Dictionary = definition.get("double_step", {})
		var starts: Dictionary = double_step.get("starting_rows_by_color", {})
		var start_row: int = int(starts.get(pawn.color, -99))
		var multiplier: int = int(double_step.get("vector_multiplier", 2))
		var two_step: Vector2i = pawn.origin_pos + Vector2i(0, direction * multiplier)
		if bool(double_step.get("enabled", false)) and not pawn.has_moved and pawn.origin_pos.y == start_row and _is_empty_passable(two_step):
			result.append(_make_move(pawn, two_step))

	var captures: Variant = definition.get("capture_vectors", [])
	if captures is Array:
		for vector_data in captures:
			var offset: Vector2i = _read_vector(vector_data)
			if pawn.color == BLACK:
				offset.y = -offset.y
			var target: Vector2i = pawn.origin_pos + offset
			if not board_model.is_inside(target) or not board_model.is_cell_passable(target):
				continue
			var victim: BoardModel.PieceInstance = board_model.get_piece_at(target)
			if victim != null and victim.color != pawn.color and not _is_royal(victim):
				result.append(_make_move(pawn, target, victim.id))
			elif target == en_passant_target and not en_passant_pawn_id.is_empty():
				var ep_victim: BoardModel.PieceInstance = board_model.get_piece(en_passant_pawn_id)
				if ep_victim != null and ep_victim.type_id == "pawn" and ep_victim.color != pawn.color:
					var ep_move: Dictionary = _make_move(pawn, target, ep_victim.id)
					ep_move["en_passant"] = true
					result.append(ep_move)


func _append_step_moves(result: Array[Dictionary], piece: BoardModel.PieceInstance, definition: Dictionary) -> void:
	var vectors: Variant = definition.get("step_vectors", [])
	if not vectors is Array:
		return
	for vector_data in vectors:
		var offset: Vector2i = _read_vector(vector_data)
		if bool(definition.get("directional_by_color", false)) and piece.color == BLACK:
			offset.y = -offset.y
		var target: Vector2i = piece.origin_pos + offset
		if not board_model.is_inside(target) or not board_model.is_cell_passable(target):
			continue
		var occupant: BoardModel.PieceInstance = board_model.get_piece_at(target)
		if occupant == null:
			result.append(_make_move(piece, target))
		elif occupant.color != piece.color and not _is_royal(occupant):
			result.append(_make_move(piece, target, occupant.id))


func _append_slide_moves(result: Array[Dictionary], piece: BoardModel.PieceInstance, definition: Dictionary) -> void:
	var vectors: Variant = definition.get("slide_vectors", [])
	if not vectors is Array:
		return
	for vector_data in vectors:
		var direction: Vector2i = _read_vector(vector_data)
		if bool(definition.get("directional_by_color", false)) and piece.color == BLACK:
			direction.y = -direction.y
		if direction == Vector2i.ZERO:
			continue
		var target: Vector2i = piece.origin_pos + direction
		while board_model.is_inside(target) and board_model.is_cell_passable(target):
			var occupant: BoardModel.PieceInstance = board_model.get_piece_at(target)
			if occupant == null:
				result.append(_make_move(piece, target))
			else:
				if occupant.color != piece.color and not _is_royal(occupant):
					result.append(_make_move(piece, target, occupant.id))
				break
			target += direction


func _append_castling_moves(result: Array[Dictionary], king: BoardModel.PieceInstance) -> void:
	if king.has_moved or king.size != Vector2i.ONE:
		return
	var home_rank: int = 0 if king.color == WHITE else 7
	if king.origin_pos != Vector2i(4, home_rank) or is_king_attacked(king.color):
		return
	for side in ["short", "long"]:
		var rook_file: int = 7 if side == "short" else 0
		var rook: BoardModel.PieceInstance = board_model.get_piece_at(Vector2i(rook_file, home_rank))
		if rook == null or rook.type_id != "rook" or rook.color != king.color or rook.has_moved:
			continue
		var empty_files: Array[int] = [5, 6] if side == "short" else [1, 2, 3]
		var clear_path: bool = true
		for file_index in empty_files:
			var square: Vector2i = Vector2i(file_index, home_rank)
			if board_model.get_piece_at(square) != null or not board_model.is_cell_passable(square):
				clear_path = false
				break
		if not clear_path:
			continue
		var transit_file: int = 5 if side == "short" else 3
		var destination_file: int = 6 if side == "short" else 2
		if is_square_attacked(Vector2i(transit_file, home_rank), _opposite(king.color)):
			continue
		if is_square_attacked(Vector2i(destination_file, home_rank), _opposite(king.color)):
			continue
		var move: Dictionary = _make_move(king, Vector2i(destination_file, home_rank))
		move["castling"] = side
		result.append(move)


func _make_move(piece: BoardModel.PieceInstance, target: Vector2i, capture_piece_id: String = "") -> Dictionary:
	return {
		"piece_id": piece.id,
		"from": piece.origin_pos,
		"to": target,
		"capture_piece_id": capture_piece_id,
		"en_passant": false,
		"castling": ""
	}


func _leaves_king_safe(move: Dictionary, color: String) -> bool:
	var clone: BoardModel = _clone_board()
	if clone == null:
		return false
	var simulation: BattleEngine = BattleEngine.new(
		clone,
		win_condition_type,
		initial_clock_seconds,
		increment_seconds,
		false
	)
	simulation.en_passant_target = en_passant_target
	simulation.en_passant_pawn_id = en_passant_pawn_id
	var promotion: String = "queen" if _is_promotion_move(move) else ""
	if not simulation._apply_move_to_board(move, promotion):
		return false
	return not simulation.is_king_attacked(color)


func _apply_move_to_board(move: Dictionary, promotion_type: String) -> bool:
	var piece_id: String = str(move.get("piece_id", ""))
	var mover: BoardModel.PieceInstance = board_model.get_piece(piece_id)
	if mover == null:
		return false
	var target: Vector2i = move.get("to", Vector2i(-1, -1))
	if not board_model.is_inside(target):
		return false

	var capture_id: String = str(move.get("capture_piece_id", ""))
	if not capture_id.is_empty():
		var victim: BoardModel.PieceInstance = board_model.get_piece(capture_id)
		if victim == null or victim.color == mover.color or _is_royal(victim):
			return false
		if not board_model.remove_piece(capture_id):
			return false

	var from: Vector2i = mover.origin_pos
	var was_pawn: bool = mover.type_id == "pawn"
	en_passant_target = Vector2i(-1, -1)
	en_passant_pawn_id = ""
	if not board_model.move_piece(piece_id, target):
		return false

	var castling: String = str(move.get("castling", ""))
	if not castling.is_empty():
		var home_rank: int = 0 if mover.color == WHITE else 7
		var rook_from: Vector2i = Vector2i(7 if castling == "short" else 0, home_rank)
		var rook_to: Vector2i = Vector2i(5 if castling == "short" else 3, home_rank)
		var rook: BoardModel.PieceInstance = board_model.get_piece_at(rook_from)
		if rook == null or rook.type_id != "rook" or rook.color != mover.color or rook.has_moved:
			return false
		if not board_model.move_piece(rook.id, rook_to):
			return false

	if was_pawn and abs(target.y - from.y) == 2:
		en_passant_target = Vector2i(from.x, int((from.y + target.y) / 2))
		en_passant_pawn_id = piece_id
	if was_pawn and _is_promotion_rank(target.y, mover.color):
		if not PROMOTION_TYPES.has(promotion_type):
			return false
		mover.type_id = promotion_type
	return true


func _clone_board() -> BoardModel:
	if board_model == null:
		return null
	var clone: BoardModel = BoardModel.new(board_model.board_width, board_model.board_height)
	for y in range(board_model.board_height):
		for x in range(board_model.board_width):
			var coords: Vector2i = Vector2i(x, y)
			var source_cell: BoardModel.BoardCell = board_model.get_cell(coords)
			var target_cell: BoardModel.BoardCell = clone.get_cell(coords)
			target_cell.terrain_id = source_cell.terrain_id
			target_cell.zone_tags = source_cell.zone_tags.duplicate()
	for source_piece in board_model.pieces.values():
		var copy: BoardModel.PieceInstance = BoardModel.PieceInstance.new(
			source_piece.id,
			source_piece.type_id,
			source_piece.color,
			source_piece.origin_pos,
			source_piece.size
		)
		copy.has_moved = source_piece.has_moved
		copy.modifiers = source_piece.modifiers.duplicate()
		if not clone.add_piece(copy):
			return null
	return clone


func _is_empty_passable(coords: Vector2i) -> bool:
	return board_model.is_inside(coords) and board_model.is_cell_passable(coords) and board_model.get_piece_at(coords) == null


func _is_royal(piece: BoardModel.PieceInstance) -> bool:
	return bool(board_model.get_piece_definition(piece.type_id).get("is_royal", false))


func _is_promotion_move(move: Dictionary) -> bool:
	var piece: BoardModel.PieceInstance = board_model.get_piece(str(move.get("piece_id", "")))
	var target: Vector2i = move.get("to", Vector2i(-1, -1))
	return piece != null and piece.type_id == "pawn" and _is_promotion_rank(target.y, piece.color)


func _is_promotion_rank(rank: int, color: String) -> bool:
	var last_rank: int = board_model.board_height - 1 if color == WHITE else 0
	return rank == last_rank


func _read_vector(vector_data: Variant) -> Vector2i:
	if not vector_data is Array or vector_data.size() != 2:
		return Vector2i.ZERO
	return Vector2i(int(vector_data[0]), int(vector_data[1]))


func _position_key() -> String:
	if board_model == null:
		return ""
	var tokens: Array[String] = []
	for piece_variant in board_model.pieces.values():
		var piece: BoardModel.PieceInstance = piece_variant as BoardModel.PieceInstance
		tokens.append("%s:%s:%d:%d" % [
			piece.color,
			piece.type_id,
			piece.origin_pos.x,
			piece.origin_pos.y
		])
	tokens.sort()
	var castling_key: String = _castling_rights_key()
	var en_passant_key: String = _effective_en_passant_key()
	return "%s|%s|%s|%s" % [",".join(tokens), active_color, castling_key, en_passant_key]


func _castling_rights_key() -> String:
	var rights: String = ""
	for color in [WHITE, BLACK]:
		var rank: int = 0 if color == WHITE else board_model.board_height - 1
		var king: BoardModel.PieceInstance = board_model.get_piece_at(Vector2i(4, rank))
		if king == null or king.type_id != "king" or king.color != color or king.has_moved:
			continue
		for rook_file in [7, 0]:
			var rook: BoardModel.PieceInstance = board_model.get_piece_at(Vector2i(rook_file, rank))
			if rook != null and rook.type_id == "rook" and rook.color == color and not rook.has_moved:
				rights += color + ("k" if rook_file == 7 else "q")
	return rights if not rights.is_empty() else "-"


func _effective_en_passant_key() -> String:
	if en_passant_target.x < 0 or board_model == null:
		return "-"
	for pawn in board_model.get_pieces_for_color(active_color):
		if pawn.type_id != "pawn":
			continue
		var direction: int = 1 if active_color == WHITE else -1
		if pawn.origin_pos.y + direction != en_passant_target.y:
			continue
		if abs(pawn.origin_pos.x - en_passant_target.x) != 1:
			continue
		if en_passant_pawn_id.is_empty() or board_model.get_piece(en_passant_pawn_id) == null:
			continue
		var candidate: Dictionary = _make_move(pawn, en_passant_target, en_passant_pawn_id)
		candidate["en_passant"] = true
		if _leaves_king_safe(candidate, active_color):
			return "%d,%d" % [en_passant_target.x, en_passant_target.y]
	return "-"


func _record_current_position() -> void:
	var key: String = _position_key()
	repetition_counts[key] = int(repetition_counts.get(key, 0)) + 1


func _move_to_uci(move: Dictionary, promotion_type: String) -> String:
	var from_text: String = _square_to_algebraic(move["from"])
	var to_text: String = _square_to_algebraic(move["to"])
	var suffix: String = ""
	match promotion_type:
		"queen": suffix = "q"
		"rook": suffix = "r"
		"bishop": suffix = "b"
		"knight": suffix = "n"
	return from_text + to_text + suffix


func _square_to_algebraic(square: Vector2i) -> String:
	return "%s%d" % [String.chr(97 + square.x), square.y + 1]


func _opposite(color: String) -> String:
	return BLACK if color == WHITE else WHITE


func _finish(result: Dictionary) -> void:
	if is_finished:
		return
	is_finished = true
	clock_running = false
	last_result = result.duplicate(true)
	game_finished.emit(last_result)