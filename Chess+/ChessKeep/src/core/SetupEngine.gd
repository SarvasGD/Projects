extends RefCounted
class_name SetupEngine

## Phase 1 setup-board rules.
## Coordinates use x = file (a..h), y = zero-based rank (1..8).
## White starts on rows 0..1 and is restricted to rows 0..3.
## Black starts on rows 6..7 and is restricted to rows 4..7.

const WHITE: String = "w"
const BLACK: String = "b"

const WHITE_ALLOWED_ROWS: Vector2i = Vector2i(0, 3)
const BLACK_ALLOWED_ROWS: Vector2i = Vector2i(4, 7)

const BACK_RANK_TYPES: Array[String] = ["R", "N", "B", "Q", "K", "B", "N", "R"]

const KNIGHT_OFFSETS: Array[Vector2i] = [
	Vector2i(1, 2),
	Vector2i(2, 1),
	Vector2i(2, -1),
	Vector2i(1, -2),
	Vector2i(-1, -2),
	Vector2i(-2, -1),
	Vector2i(-2, 1),
	Vector2i(-1, 2)
]

const KING_OFFSETS: Array[Vector2i] = [
	Vector2i(0, 1),
	Vector2i(1, 1),
	Vector2i(1, 0),
	Vector2i(1, -1),
	Vector2i(0, -1),
	Vector2i(-1, -1),
	Vector2i(-1, 0),
	Vector2i(-1, 1)
]

const ORTHOGONAL_DIRECTIONS: Array[Vector2i] = [
	Vector2i(0, 1),
	Vector2i(1, 0),
	Vector2i(0, -1),
	Vector2i(-1, 0)
]

const DIAGONAL_DIRECTIONS: Array[Vector2i] = [
	Vector2i(1, 1),
	Vector2i(1, -1),
	Vector2i(-1, -1),
	Vector2i(-1, 1)
]

var color: String = WHITE
var pieces: Array[Dictionary] = []


func _init(selected_color: String = WHITE) -> void:
	initialize(selected_color)


## Rebuilds the standard 16-piece army for the selected side.
## Invalid colors leave the engine empty and report an error.
func initialize(selected_color: String) -> void:
	pieces.clear()

	if selected_color != WHITE and selected_color != BLACK:
		push_error("SetupEngine: color must be 'w' or 'b', got '%s'." % selected_color)
		return

	color = selected_color
	var back_rank: int = 0 if color == WHITE else 7
	var pawn_rank: int = 1 if color == WHITE else 6

	for file_index in range(8):
		var back_rank_type: String = BACK_RANK_TYPES[file_index]
		var back_square: Vector2i = Vector2i(file_index, back_rank)
		pieces.append(_create_piece(back_rank_type, back_square))

	for file_index in range(8):
		var pawn_square: Vector2i = Vector2i(file_index, pawn_rank)
		pieces.append(_create_piece("P", pawn_square))


## Returns pseudo-legal destinations for a piece in the current setup half.
## This stage models one side only: enemy captures and king-safety filtering
## are intentionally handled by later battle/collision stages.
func get_legal_moves(piece_id: String) -> Array[Vector2i]:
	var piece: Dictionary = _find_piece(piece_id)
	if piece.is_empty():
		return []

	var piece_type: String = str(piece.get("type", ""))
	match piece_type:
		"P":
			return _get_pawn_moves(piece)
		"N":
			return _get_knight_moves(piece)
		"B":
			return _get_sliding_moves(piece, DIAGONAL_DIRECTIONS)
		"R":
			return _get_sliding_moves(piece, ORTHOGONAL_DIRECTIONS)
		"Q":
			var queen_directions: Array[Vector2i] = []
			queen_directions.append_array(ORTHOGONAL_DIRECTIONS)
			queen_directions.append_array(DIAGONAL_DIRECTIONS)
			return _get_sliding_moves(piece, queen_directions)
		"K":
			return _get_king_moves(piece)
		_:
			push_warning("SetupEngine: unknown piece type '%s' for id '%s'." % [piece_type, piece_id])
			return []


## Returns a defensive copy; callers cannot mutate the live piece record through it.
func get_piece_by_id(piece_id: String) -> Dictionary:
	return _find_piece(piece_id).duplicate(true)


## Returns a defensive copy of the piece on a cell, or an empty dictionary.
func get_piece_at(position: Vector2i) -> Dictionary:
	for piece in pieces:
		if piece.get("pos", Vector2i(-1, -1)) == position:
			return piece.duplicate(true)
	return {}


func _create_piece(piece_type: String, position: Vector2i) -> Dictionary:
	var square_name: String = "%s%d" % [String.chr(97 + position.x), position.y + 1]
	var piece_id: String = "%s_%s_%s" % [color, piece_type, square_name]
	return {
		"id": piece_id,
		"type": piece_type,
		"color": color,
		"pos": position,
		"has_moved": false
	}


func _find_piece(piece_id: String) -> Dictionary:
	for piece in pieces:
		if str(piece.get("id", "")) == piece_id:
			return piece
	return {}


func _get_pawn_moves(piece: Dictionary) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	var position: Vector2i = piece["pos"]
	var direction: int = 1 if color == WHITE else -1
	var starting_row: int = 1 if color == WHITE else 6

	var one_step: Vector2i = position + Vector2i(0, direction)
	if not _is_inside_allowed_rows(one_step) or _is_occupied(one_step):
		return moves

	moves.append(one_step)

	var can_double_step: bool = (
		position.y == starting_row
		and not bool(piece.get("has_moved", false))
	)
	if can_double_step:
		var two_steps: Vector2i = position + Vector2i(0, direction * 2)
		if _is_inside_allowed_rows(two_steps) and not _is_occupied(two_steps):
			moves.append(two_steps)

	return moves


func _get_knight_moves(piece: Dictionary) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	var position: Vector2i = piece["pos"]

	for offset in KNIGHT_OFFSETS:
		_append_if_available(moves, position + offset)

	return moves


func _get_king_moves(piece: Dictionary) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	var position: Vector2i = piece["pos"]

	for offset in KING_OFFSETS:
		_append_if_available(moves, position + offset)

	return moves


## Sliding pieces stop at the first occupied cell; own pieces cannot be captured.
func _get_sliding_moves(piece: Dictionary, directions: Array[Vector2i]) -> Array[Vector2i]:
	var moves: Array[Vector2i] = []
	var origin: Vector2i = piece["pos"]

	for direction in directions:
		var target: Vector2i = origin + direction
		while _is_inside_allowed_rows(target):
			if _is_occupied(target):
				break

			moves.append(target)
			target += direction

	return moves


func _append_if_available(moves: Array[Vector2i], target: Vector2i) -> void:
	if _is_inside_allowed_rows(target) and not _is_occupied(target):
		moves.append(target)


func _is_inside_allowed_rows(position: Vector2i) -> bool:
	if position.x < 0 or position.x > 7:
		return false

	var allowed_rows: Vector2i = WHITE_ALLOWED_ROWS if color == WHITE else BLACK_ALLOWED_ROWS
	return position.y >= allowed_rows.x and position.y <= allowed_rows.y


func _is_occupied(position: Vector2i) -> bool:
	for piece in pieces:
		if piece.get("pos", Vector2i(-1, -1)) == position:
			return true
	return false
