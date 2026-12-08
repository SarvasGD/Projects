extends RefCounted
class_name SetupEngine

## Phase 1 setup movement reads all piece geometry from pieces_db.json.
## This class owns no independent piece matrix or hard-coded piece vectors.

const WHITE: String = "w"
const BLACK: String = "b"

var color: String = WHITE
var board_model: BoardModel

## The configured setup pool is inclusive: 4..54 moves.
var moves_limit: int = Constants.MIN_HANDICAP_MOVES
var remaining_moves: int = Constants.MIN_HANDICAP_MOVES

## Each entry is a complete state after N moves (and therefore before move N+1).
## Entry 0 is the initial state; entry N can be restored by undo_to_step(N).
var move_history: Array[Dictionary] = []
var _uci_moves: Array[String] = []
var _initial_snapshot: Dictionary = {}


func _init(
	selected_color: String = WHITE,
	existing_board: BoardModel = null,
	selected_moves_limit: int = Constants.MIN_HANDICAP_MOVES
) -> void:
	initialize(selected_color, existing_board, selected_moves_limit)


func initialize(
	selected_color: String,
	existing_board: BoardModel = null,
	selected_moves_limit: int = Constants.MIN_HANDICAP_MOVES
) -> bool:
	if selected_color != WHITE and selected_color != BLACK:
		push_error("SetupEngine: color must be 'w' or 'b', got '%s'." % selected_color)
		return false
	if (
		selected_moves_limit < Constants.MIN_HANDICAP_MOVES
		or selected_moves_limit > Constants.MAX_SANDBOX_MOVES
	):
		push_error("SetupEngine: moves_limit must be between 4 and 54.")
		return false

	color = selected_color
	moves_limit = selected_moves_limit
	remaining_moves = moves_limit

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

	_uci_moves.clear()
	move_history.clear()
	_initial_snapshot = _capture_snapshot()
	move_history.append(_initial_snapshot.duplicate(true))
	return true


## Change the pool before any moves have been made.
func configure_moves_limit(value: int) -> bool:
	if value < Constants.MIN_HANDICAP_MOVES or value > Constants.MAX_SANDBOX_MOVES:
		return false
	if not _uci_moves.is_empty():
		return false

	moves_limit = value
	remaining_moves = value
	_initial_snapshot = _capture_snapshot()
	move_history.clear()
	move_history.append(_initial_snapshot.duplicate(true))
	return true


## Returns legal setup destinations. Phase 1 does not capture pieces.
func get_legal_moves(piece_id: String) -> Array[Vector2i]:
	if board_model == null or remaining_moves <= 0:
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

	if piece.type_id == "king":
		for castling_option in _get_castling_options(piece):
			_append_unique(moves, castling_option["king_target"])

	return moves


## Commit one legal setup move. Both a normal move and castling cost one tempo.
func try_move(piece_id: String, target_origin: Vector2i) -> bool:
	if board_model == null or remaining_moves <= 0:
		return false

	var piece = board_model.get_piece(piece_id)
	if piece == null or piece.color != color:
		return false
	if not get_legal_moves(piece_id).has(target_origin):
		return false

	var origin: Vector2i = piece.origin_pos
	var uci_move: String = _make_uci_move(origin, target_origin)
	if uci_move.is_empty():
		return false

	var castling_option: Dictionary = _get_castling_option_for_target(piece, target_origin)
	var before_move: Dictionary = _capture_snapshot()

	if not castling_option.is_empty():
		var rook_id: String = str(castling_option["rook_id"])
		var rook_target: Vector2i = castling_option["rook_target"]
		if not board_model.move_piece(rook_id, rook_target):
			return false
		if not board_model.move_piece(piece_id, target_origin):
			_restore_snapshot(before_move)
			return false
	else:
		if not board_model.move_piece(piece_id, target_origin):
			return false

	remaining_moves -= 1
	_uci_moves.append(uci_move)
	move_history.append(_capture_snapshot())
	return true


## Restore the complete position after step_index committed moves.
## Step 0 is the initial setup; the current step is move_history.size() - 1.
func undo_to_step(step_index: int) -> bool:
	if step_index < 0 or step_index >= move_history.size():
		return false

	var snapshot: Dictionary = move_history[step_index].duplicate(true)
	if not _restore_snapshot(snapshot):
		return false

	while move_history.size() > step_index + 1:
		move_history.remove_at(move_history.size() - 1)
	return true


func export_moves_uci() -> Array[String]:
	return _uci_moves.duplicate()


## Reset to the engine's initial position and replay every UCI move through try_move().
## Invalid sequences are rejected atomically and leave the initial position restored.
func load_from_uci(moves: Array[String]) -> bool:
	if board_model == null or _initial_snapshot.is_empty():
		return false
	if moves.size() > moves_limit:
		return false
	if not _restore_snapshot(_initial_snapshot):
		return false

	move_history.clear()
	move_history.append(_capture_snapshot())

	for move_text in moves:
		var normalized_move: String = move_text.strip_edges().to_lower()
		if normalized_move.length() != 4:
			_reset_to_initial_position()
			return false

		var from_position: Vector2i = _uci_square_to_position(normalized_move.substr(0, 2))
		var to_position: Vector2i = _uci_square_to_position(normalized_move.substr(2, 2))
		if from_position == Vector2i(-1, -1) or to_position == Vector2i(-1, -1):
			_reset_to_initial_position()
			return false

		var moving_piece = board_model.get_piece_at(from_position)
		if moving_piece == null or moving_piece.color != color:
			_reset_to_initial_position()
			return false
		if not try_move(moving_piece.id, to_position):
			_reset_to_initial_position()
			return false

	return true


func _reset_to_initial_position() -> void:
	_restore_snapshot(_initial_snapshot)
	move_history.clear()
	move_history.append(_capture_snapshot())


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


## Phase 1 castling is available only from the orthodox king/rook home squares.
## Attack-through-check is intentionally not evaluated here: the opponent's setup
## can be hidden, and the GDD resolves the combined king geometry after collision.
func _get_castling_options(king) -> Array[Dictionary]:
	var options: Array[Dictionary] = []
	if (
		king.type_id != "king"
		or king.color != color
		or king.has_moved
		or king.size != Vector2i.ONE
		or board_model.board_width != 8
		or board_model.board_height != 8
	):
		return options

	var home_rank: int = 0 if color == WHITE else 7
	if king.origin_pos != Vector2i(4, home_rank):
		return options

	for direction in [-1, 1]:
		var rook_file: int = 0 if direction == -1 else 7
		var rook = board_model.get_piece_at(Vector2i(rook_file, home_rank))
		if (
			rook == null
			or rook.type_id != "rook"
			or rook.color != color
			or rook.has_moved
			or rook.size != Vector2i.ONE
		):
			continue

		var king_target: Vector2i = Vector2i(2 if direction == -1 else 6, home_rank)
		var rook_target: Vector2i = Vector2i(3 if direction == -1 else 5, home_rank)
		var path_is_clear: bool = true

		for file_index in range(king.origin_pos.x + direction, rook_file, direction):
			var path_cell: Vector2i = Vector2i(file_index, home_rank)
			if (
				not board_model.is_cell_passable(path_cell)
				or not board_model.has_zone_tag(
					path_cell,
					Constants.WHITE_SETUP_ZONE if color == WHITE else Constants.BLACK_SETUP_ZONE
				)
				or board_model.get_piece_at(path_cell) != null
			):
				path_is_clear = false
				break

		if not path_is_clear:
			continue
		if not _is_available_setup_position(king, king_target):
			continue
		if not _is_available_setup_position(rook, rook_target):
			continue

		options.append({
			"king_target": king_target,
			"rook_id": rook.id,
			"rook_target": rook_target
		})

	return options


func _get_castling_option_for_target(king, target_origin: Vector2i) -> Dictionary:
	for option in _get_castling_options(king):
		if option["king_target"] == target_origin:
			return option
	return {}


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


func _capture_snapshot() -> Dictionary:
	var piece_states: Array[Dictionary] = []
	for piece_variant in board_model.pieces.values():
		var piece = piece_variant as BoardModel.PieceInstance
		piece_states.append({
			"id": piece.id,
			"type_id": piece.type_id,
			"color": piece.color,
			"origin_pos": piece.origin_pos,
			"size": piece.size,
			"has_moved": piece.has_moved,
			"modifiers": piece.modifiers.duplicate()
		})

	return {
		"pieces": piece_states,
		"remaining_moves": remaining_moves,
		"uci_moves": _uci_moves.duplicate()
	}


func _restore_snapshot(snapshot: Dictionary) -> bool:
	if board_model == null:
		return false

	var saved_pieces: Variant = snapshot.get("pieces", [])
	if not saved_pieces is Array:
		return false

	board_model.reset_pieces()
	for saved_piece_variant in saved_pieces:
		if not saved_piece_variant is Dictionary:
			board_model.reset_pieces()
			return false

		var saved_piece: Dictionary = saved_piece_variant
		var restored_piece = BoardModel.PieceInstance.new(
			str(saved_piece.get("id", "")),
			str(saved_piece.get("type_id", "")),
			str(saved_piece.get("color", "")),
			saved_piece.get("origin_pos", Vector2i.ZERO),
			saved_piece.get("size", Vector2i.ONE)
		)
		restored_piece.has_moved = bool(saved_piece.get("has_moved", false))

		var saved_modifiers: Variant = saved_piece.get("modifiers", [])
		if saved_modifiers is Array:
			for modifier in saved_modifiers:
				restored_piece.modifiers.append(str(modifier))

		if not board_model.add_piece(restored_piece):
			board_model.reset_pieces()
			return false

	remaining_moves = int(snapshot.get("remaining_moves", moves_limit))
	_uci_moves.clear()
	var saved_uci_moves: Variant = snapshot.get("uci_moves", [])
	if saved_uci_moves is Array:
		for saved_move in saved_uci_moves:
			_uci_moves.append(str(saved_move))
	return true


func _make_uci_move(from_position: Vector2i, to_position: Vector2i) -> String:
	var from_square: String = _position_to_uci_square(from_position)
	var to_square: String = _position_to_uci_square(to_position)
	if from_square.is_empty() or to_square.is_empty():
		return ""
	return from_square + to_square


func _position_to_uci_square(position: Vector2i) -> String:
	if (
		position.x < 0
		or position.x > 7
		or position.y < 0
		or position.y > 7
	):
		return ""
	return String.chr(97 + position.x) + str(position.y + 1)


func _uci_square_to_position(square: String) -> Vector2i:
	if square.length() != 2:
		return Vector2i(-1, -1)
	var file_code: int = square.unicode_at(0)
	var rank_code: int = square.unicode_at(1)
	if file_code < 97 or file_code > 104 or rank_code < 49 or rank_code > 56:
		return Vector2i(-1, -1)
	return Vector2i(file_code - 97, rank_code - 49)


func _read_vector(vector_data: Variant) -> Vector2i:
	if not vector_data is Array or vector_data.size() != 2:
		return Vector2i.ZERO
	return Vector2i(int(vector_data[0]), int(vector_data[1]))


func _append_unique(moves: Array[Vector2i], position: Vector2i) -> void:
	if not moves.has(position):
		moves.append(position)
