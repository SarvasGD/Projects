extends RefCounted
class_name BattleEngine

## Stage 6 attack validator. Full legal move generation belongs to Stage 8.

const WHITE: String = "w"
const BLACK: String = "b"

var board_model: BoardModel


func _init(existing_board: BoardModel = null) -> void:
	board_model = existing_board


## Returns true when any royal footprint cell belonging to color is attacked.
func is_king_attacked(color: String) -> bool:
	if board_model == null or (color != WHITE and color != BLACK):
		return false

	var attacking_color: String = BLACK if color == WHITE else WHITE
	for royal_piece in board_model.get_pieces_for_color(color):
		var definition: Dictionary = board_model.get_piece_definition(royal_piece.type_id)
		if not bool(definition.get("is_royal", false)):
			continue

		for offset_y in range(royal_piece.size.y):
			for offset_x in range(royal_piece.size.x):
				var royal_cell: Vector2i = royal_piece.origin_pos + Vector2i(offset_x, offset_y)
				if is_square_attacked(royal_cell, attacking_color):
					return true
	return false


## Tests whether a single cell is attacked by any piece of the requested color.
func is_square_attacked(target: Vector2i, attacking_color: String) -> bool:
	if board_model == null or not board_model.is_inside(target):
		return false
	if attacking_color != WHITE and attacking_color != BLACK:
		return false

	for attacker in board_model.get_pieces_for_color(attacking_color):
		if _piece_attacks_square(attacker, target):
			return true
	return false


func _piece_attacks_square(attacker, target: Vector2i) -> bool:
	var definition: Dictionary = board_model.get_piece_definition(attacker.type_id)
	if definition.is_empty():
		return false

	var directional: bool = bool(definition.get("directional_by_color", false))
	var can_jump: bool = bool(definition.get("can_jump", false))

	# capture_vectors override step_vectors for attack geometry (notably pawns:
	# their forward movement vector is not an attack vector).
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
			while board_model.is_inside(cursor):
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
