extends RefCounted
class_name SetupEngine

## Phase 1 movement facade backed by BoardModel and pieces_db.json.
## Geometry is read from piece definitions; this script contains only
## generic traversal, color orientation, zone and occupancy rules.

const WHITE: String = "w"
const BLACK: String = "b"

var color: String = WHITE
var board_model: BoardModel


func _init(selected_color: String = WHITE, existing_board: BoardModel = null) -> void:
	initialize(selected_color, existing_board)


func initialize(selected_color: String, existing_board: BoardModel = null) -> bool:
	if selected_color != WHITE and selected_color != BLACK:
		push_error("SetupEngine: color must be 'w' or 'b', got '%s'." % selected_color)
		return false

	color = selected_color
	if existing_board == null:
		board_model = BoardModel.new()
		if not board_model.initialize_side(color):
			return false
	else:
		board_model = existing_board
		if not board_model.has_pieces_for_color(color):
			if not board_model.initialize_side(color):
				return false

	return true


## Returns pseudo-legal setup destinations; setup moves cannot capture.
func get_legal_moves(piece_id: String) -> Array[Vector2i]:
	var piece: BoardModel.PieceInstance = board_model.get_piece(piece_id)
	if piece == null or piece.color != color:
		return []

	var definition: Dictionary = board_model.get_piece_definition(piece.definition_id)
	if definition.is_empty():
		return []

	var moves: Array[Vector2i] = []
	var can_jump: bool = bool(definition.get("can_jump", false))
	var directional: bool = bool(definition.get("directional_by_color", false))

	var step_vectors: Variant = definition.get("step_vectors", [])
	if step_vectors is Array:
		for vector_data in step_vectors:
			var offset: Vector2i = _read_vector(vector_data)
			if directional and color == BLACK:
				offset.y = -offset.y
			var target: Vector2i = piece.position + offset
			if _is_available_setup_cell(target):
				_append_unique(moves, target)

	_add_optional_double_step(piece, definition, moves, directional)

	var slide_vectors: Variant = definition.get("slide_vectors", [])
	if slide_vectors is Array:
		for vector_data in slide_vectors:
			var direction: Vector2i = _read_vector(vector_data)
			if directional and color == BLACK:
				direction.y = -direction.y
			if direction == Vector2i.ZERO:
				continue
			_collect_ray_moves(piece.position, direction, can_jump, moves)

	return moves


func _add_optional_double_step(
	piece: BoardModel.PieceInstance,
	definition: Dictionary,
	moves: Array[Vector2i],
	directional: bool
) -> void:
	var double_step: Variant = definition.get("double_step", {})
	if not double_step is Dictionary or not bool(double_step.get("enabled", false)):
		return
	if piece.has_moved:
		return

	var start_rows: Variant = double_step.get("starting_rows_by_color", {})
	if not start_rows is Dictionary:
		return
	if int(start_rows.get(color, -1000)) != piece.position.y:
		return

	var step_vectors: Variant = definition.get("step_vectors", [])
	if not step_vectors is Array or step_vectors.is_empty():
		return

	var base_offset: Vector2i = _read_vector(step_vectors[0])
	if directional and color == BLACK:
		base_offset.y = -base_offset.y
	var first_step: Vector2i = piece.position + base_offset
	var multiplier: int = maxi(2, int(double_step.get("vector_multiplier", 2)))
	var second_step: Vector2i = piece.position + base_offset * multiplier

	if _is_available_setup_cell(first_step) and _is_available_setup_cell(second_step):
		_append_unique(moves, second_step)


func _collect_ray_moves(
	origin: Vector2i,
	direction: Vector2i,
	can_jump: bool,
	moves: Array[Vector2i]
) -> void:
	var target: Vector2i = origin + direction
	while _is_in_setup_zone(target):
		if not board_model.is_cell_passable(target):
			break

		var occupant: BoardModel.PieceInstance = board_model.get_piece_at(target)
		if occupant != null:
			if not can_jump:
				break
			target += direction
			continue

		_append_unique(moves, target)
		target += direction


func _is_available_setup_cell(position: Vector2i) -> bool:
	if not _is_in_setup_zone(position):
		return false
	if not board_model.is_cell_passable(position):
		return false
	return board_model.get_piece_at(position) == null


func _is_in_setup_zone(position: Vector2i) -> bool:
	if not board_model.is_inside(position):
		return false
	var zone_tag: String = (
		Constants.WHITE_SETUP_ZONE
		if color == WHITE
		else Constants.BLACK_SETUP_ZONE
	)
	return board_model.has_zone_tag(position, zone_tag)


func _read_vector(vector_data: Variant) -> Vector2i:
	if not vector_data is Array or vector_data.size() < 2:
		return Vector2i.ZERO
	return Vector2i(int(vector_data[0]), int(vector_data[1]))


func _append_unique(moves: Array[Vector2i], position: Vector2i) -> void:
	if not moves.has(position):
		moves.append(position)
