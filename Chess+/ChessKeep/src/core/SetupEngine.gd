extends RefCounted
class_name SetupEngine

## Phase 1 setup movement reads all piece geometry from pieces_db.json.
## This class owns no independent piece matrix or hard-coded piece vectors.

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
		if not board_model.databases_loaded:
			push_error("SetupEngine: cannot use a BoardModel whose databases failed to load.")
			return false
		if not board_model.has_pieces_for_color(color):
			if not board_model.initialize_side(color):
				return false

	return true


## Returns pseudo-legal setup destinations. Phase 1 does not capture pieces.
func get_legal_moves(piece_id: String) -> Array[Vector2i]:
	if board_model == null:
		return []

	var piece = board_model.get_piece(piece_id)
	if piece == null or piece.color != color:
		return []

	# A piece outside its owner's setup zone must not generate moves back into it.
	# Check the complete footprint, not only its anchor coordinate.
	if not _fits_setup_zone(piece, piece.origin_pos):
		return []
	if not _fits_passable_terrain(piece, piece.origin_pos):
		return []

	var definition: Dictionary = board_model.get_piece_definition(piece.type_id)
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
			var target_origin: Vector2i = piece.origin_pos + offset
			if _is_available_setup_position(piece, target_origin):
				_append_unique(moves, target_origin)

	_add_optional_double_step(piece, definition, moves, directional)

	var slide_vectors: Variant = definition.get("slide_vectors", [])
	if slide_vectors is Array:
		for vector_data in slide_vectors:
			var direction: Vector2i = _read_vector(vector_data)
			if directional and color == BLACK:
				direction.y = -direction.y
			if direction != Vector2i.ZERO:
				_collect_ray_moves(piece, direction, can_jump, moves)

	return moves


func _add_optional_double_step(
	piece,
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
	if int(start_rows.get(color, -1000)) != piece.origin_pos.y:
		return

	var step_vectors: Variant = definition.get("step_vectors", [])
	if not step_vectors is Array or step_vectors.is_empty():
		return

	var base_offset: Vector2i = _read_vector(step_vectors[0])
	if directional and color == BLACK:
		base_offset.y = -base_offset.y

	var first_step: Vector2i = piece.origin_pos + base_offset
	var multiplier: int = maxi(2, int(double_step.get("vector_multiplier", 2)))
	var second_step: Vector2i = piece.origin_pos + base_offset * multiplier

	if (
		_is_available_setup_position(piece, first_step)
		and _is_available_setup_position(piece, second_step)
	):
		_append_unique(moves, second_step)


func _collect_ray_moves(
	piece,
	direction: Vector2i,
	can_jump: bool,
	moves: Array[Vector2i]
) -> void:
	var target_origin: Vector2i = piece.origin_pos + direction
	while _fits_setup_zone(piece, target_origin):
		if not _fits_passable_terrain(piece, target_origin):
			break

		if _has_other_piece_on_footprint(piece, target_origin):
			if not can_jump:
				break
			target_origin += direction
			continue

		_append_unique(moves, target_origin)
		target_origin += direction


func _is_available_setup_position(piece, target_origin: Vector2i) -> bool:
	return (
		_fits_setup_zone(piece, target_origin)
		and _fits_passable_terrain(piece, target_origin)
		and not _has_other_piece_on_footprint(piece, target_origin)
	)


func _fits_setup_zone(piece, target_origin: Vector2i) -> bool:
	for offset_y in range(piece.size.y):
		for offset_x in range(piece.size.x):
			var coords: Vector2i = target_origin + Vector2i(offset_x, offset_y)
			if not board_model.is_inside(coords):
				return false
			var required_zone: String = (
				Constants.WHITE_SETUP_ZONE
				if color == WHITE
				else Constants.BLACK_SETUP_ZONE
			)
			if not board_model.has_zone_tag(coords, required_zone):
				return false
	return true


func _fits_passable_terrain(piece, target_origin: Vector2i) -> bool:
	for offset_y in range(piece.size.y):
		for offset_x in range(piece.size.x):
			var coords: Vector2i = target_origin + Vector2i(offset_x, offset_y)
			if not board_model.is_cell_passable(coords):
				return false
	return true


func _has_other_piece_on_footprint(piece, target_origin: Vector2i) -> bool:
	for offset_y in range(piece.size.y):
		for offset_x in range(piece.size.x):
			var coords: Vector2i = target_origin + Vector2i(offset_x, offset_y)
			var occupant = board_model.get_piece_at(coords)
			if occupant != null and occupant.id != piece.id:
				return true
	return false


func _read_vector(vector_data: Variant) -> Vector2i:
	if not vector_data is Array or vector_data.size() != 2:
		return Vector2i.ZERO
	return Vector2i(int(vector_data[0]), int(vector_data[1]))


func _append_unique(moves: Array[Vector2i], position: Vector2i) -> void:
	if not moves.has(position):
		moves.append(position)
