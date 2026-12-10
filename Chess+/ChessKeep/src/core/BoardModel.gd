extends RefCounted
class_name BoardModel

## Data model only: no Node, scene, renderer or EventBus dependency.
## Grid coordinates use x = file and y = zero-based rank.

class BoardCell extends RefCounted:
	var coords: Vector2i = Vector2i.ZERO
	var terrain_id: String = "NORMAL"
	var occupant_piece_id: String = ""
	var zone_tags: Array[String] = []

	func _init(
		initial_coords: Vector2i,
		initial_terrain_id: String = "NORMAL",
		initial_zone_tags: Array[String] = []
	) -> void:
		coords = initial_coords
		terrain_id = initial_terrain_id
		zone_tags = initial_zone_tags.duplicate()


class PieceInstance extends RefCounted:
	var id: String = ""
	var type_id: String = ""
	var color: String = ""
	var origin_pos: Vector2i = Vector2i.ZERO
	var size: Vector2i = Vector2i.ONE
	var has_moved: bool = false
	var modifiers: Array[String] = []

	func _init(
		initial_id: String = "",
		initial_type_id: String = "",
		initial_color: String = "",
		initial_origin_pos: Vector2i = Vector2i.ZERO,
		initial_size: Vector2i = Vector2i.ONE
	) -> void:
		id = initial_id
		type_id = initial_type_id
		color = initial_color
		origin_pos = initial_origin_pos
		size = initial_size


var board_width: int
var board_height: int
var cells: Array = []
var pieces: Dictionary = {}
var piece_definitions: Dictionary = {}
var terrain_definitions: Dictionary = {}
var standard_setup: Dictionary = {}
var databases_loaded: bool = false


func _init(
	initial_width: int = Constants.DEFAULT_BOARD_WIDTH,
	initial_height: int = Constants.DEFAULT_BOARD_HEIGHT,
	pieces_db_path: String = "res://data/pieces_db.json",
	terrain_db_path: String = "res://data/terrain_db.json",
	initialize_databases: bool = true
) -> void:
	board_width = maxi(1, initial_width)
	board_height = maxi(1, initial_height)
	databases_loaded = load_databases(pieces_db_path, terrain_db_path) if initialize_databases else false
	_build_empty_board()


## Creates an isolated position copy without reopening JSON registries for every search node.
## Piece definitions, terrain, setup metadata, cell tags and piece movement state are retained.
func duplicate_model() -> BoardModel:
	var duplicate: BoardModel = BoardModel.new(board_width, board_height, "", "", false)
	duplicate.databases_loaded = databases_loaded
	duplicate.piece_definitions = piece_definitions.duplicate(true)
	duplicate.terrain_definitions = terrain_definitions.duplicate(true)
	duplicate.standard_setup = standard_setup.duplicate(true)

	for y in range(board_height):
		for x in range(board_width):
			var position: Vector2i = Vector2i(x, y)
			var source_cell: BoardCell = get_cell(position)
			var duplicate_cell: BoardCell = duplicate.get_cell(position)
			duplicate_cell.terrain_id = source_cell.terrain_id
			duplicate_cell.zone_tags = source_cell.zone_tags.duplicate()

	for source_piece in pieces.values():
		var duplicate_piece: PieceInstance = PieceInstance.new(
			source_piece.id,
			source_piece.type_id,
			source_piece.color,
			source_piece.origin_pos,
			source_piece.size
		)
		duplicate_piece.has_moved = source_piece.has_moved
		duplicate_piece.modifiers = source_piece.modifiers.duplicate()
		if not duplicate.add_piece(duplicate_piece):
			push_error("BoardModel: could not duplicate piece '%s'." % source_piece.id)
			return null
	return duplicate


## Loads and validates both JSON registries before allowing piece creation.
func load_databases(
	pieces_db_path: String = "res://data/pieces_db.json",
	terrain_db_path: String = "res://data/terrain_db.json"
) -> bool:
	databases_loaded = false
	piece_definitions.clear()
	terrain_definitions.clear()
	standard_setup.clear()

	var pieces_root: Dictionary = _read_json_dictionary(pieces_db_path)
	var terrain_root: Dictionary = _read_json_dictionary(terrain_db_path)
	if pieces_root.is_empty() or terrain_root.is_empty():
		return false

	var loaded_pieces: Variant = pieces_root.get("pieces", {})
	var loaded_terrains: Variant = terrain_root.get("terrains", {})
	if not loaded_pieces is Dictionary or not loaded_terrains is Dictionary:
		push_error("BoardModel: JSON registries must contain dictionary roots 'pieces' and 'terrains'.")
		return false

	var required_piece_ids: Array[String] = [
		"pawn", "knight", "bishop", "rook", "queen", "king"
	]
	var required_piece_fields: Array[String] = [
		"fen_symbol", "slide_vectors", "step_vectors", "can_jump", "is_royal"
	]

	for required_id in required_piece_ids:
		if not loaded_pieces.has(required_id):
			push_error("BoardModel: pieces_db.json is missing classic definition '%s'." % required_id)
			return false

	for definition_id in loaded_pieces:
		var definition: Variant = loaded_pieces[definition_id]
		if not definition is Dictionary:
			push_error("BoardModel: piece definition '%s' must be a dictionary." % definition_id)
			return false

		if str(definition.get("id", definition_id)) != str(definition_id):
			push_error("BoardModel: piece definition key and id differ for '%s'." % definition_id)
			return false

		for field_name in required_piece_fields:
			if not definition.has(field_name):
				push_error("BoardModel: piece '%s' is missing field '%s'." % [definition_id, field_name])
				return false

		var fen_symbol: String = str(definition.get("fen_symbol", ""))
		if fen_symbol.length() != 1:
			push_error("BoardModel: piece '%s' must define a one-character fen_symbol." % definition_id)
			return false

		if typeof(definition.get("can_jump")) != TYPE_BOOL:
			push_error("BoardModel: piece '%s' can_jump must be boolean." % definition_id)
			return false
		if typeof(definition.get("is_royal")) != TYPE_BOOL:
			push_error("BoardModel: piece '%s' is_royal must be boolean." % definition_id)
			return false

		for vector_field in ["slide_vectors", "step_vectors"]:
			var vectors: Variant = definition.get(vector_field)
			if not vectors is Array:
				push_error("BoardModel: piece '%s' field '%s' must be an array." % [definition_id, vector_field])
				return false
			if not _validate_vectors(vectors, "%s.%s" % [definition_id, vector_field]):
				return false

		if definition.has("capture_vectors"):
			var capture_vectors: Variant = definition["capture_vectors"]
			if not capture_vectors is Array:
				push_error("BoardModel: piece '%s' capture_vectors must be an array." % definition_id)
				return false
			if not _validate_vectors(capture_vectors, "%s.capture_vectors" % definition_id):
				return false

		if definition.has("directional_by_color") and typeof(definition["directional_by_color"]) != TYPE_BOOL:
			push_error("BoardModel: piece '%s' directional_by_color must be boolean." % definition_id)
			return false

		if definition.has("size") and not _validate_size(definition["size"], "%s.size" % definition_id):
			return false

		if definition.has("material_value"):
			var material_value: Variant = definition["material_value"]
			if (
				(typeof(material_value) != TYPE_INT and typeof(material_value) != TYPE_FLOAT)
				or float(material_value) < 0.0
			):
				push_error("BoardModel: piece '%s' material_value must be a non-negative number." % definition_id)
				return false

		if definition.has("double_step"):
			var double_step: Variant = definition["double_step"]
			if not double_step is Dictionary:
				push_error("BoardModel: piece '%s' double_step must be a dictionary." % definition_id)
				return false
			if typeof(double_step.get("enabled", false)) != TYPE_BOOL:
				push_error("BoardModel: piece '%s' double_step.enabled must be boolean." % definition_id)
				return false
			if bool(double_step.get("enabled", false)):
				var start_rows: Variant = double_step.get("starting_rows_by_color", {})
				if not start_rows is Dictionary or not start_rows.has("w") or not start_rows.has("b"):
					push_error("BoardModel: piece '%s' double_step requires starting rows for both colors." % definition_id)
					return false

	if not loaded_terrains.has("NORMAL"):
		push_error("BoardModel: terrain registry must define NORMAL.")
		return false

	for terrain_id in loaded_terrains:
		var terrain_definition: Variant = loaded_terrains[terrain_id]
		if not terrain_definition is Dictionary:
			push_error("BoardModel: terrain definition '%s' must be a dictionary." % terrain_id)
			return false
		if str(terrain_definition.get("id", terrain_id)) != str(terrain_id):
			push_error("BoardModel: terrain definition key and id differ for '%s'." % terrain_id)
			return false
		if typeof(terrain_definition.get("passable")) != TYPE_BOOL:
			push_error("BoardModel: terrain '%s' passable must be boolean." % terrain_id)
			return false
		var move_cost: Variant = terrain_definition.get("move_cost", 0)
		if typeof(move_cost) != TYPE_INT and typeof(move_cost) != TYPE_FLOAT:
			push_error("BoardModel: terrain '%s' move_cost must be numeric." % terrain_id)
			return false
		if float(move_cost) <= 0.0:
			push_error("BoardModel: terrain '%s' move_cost must be greater than zero." % terrain_id)
			return false

	var normal_terrain: Dictionary = loaded_terrains["NORMAL"]
	if not bool(normal_terrain.get("passable", false)):
		push_error("BoardModel: NORMAL terrain must be passable.")
		return false
	if int(normal_terrain.get("move_cost", 0)) != 1:
		push_error("BoardModel: NORMAL terrain move_cost must equal 1.")
		return false

	var standard_setup_data: Variant = pieces_root.get("standard_setup", {})
	if not standard_setup_data is Dictionary:
		push_error("BoardModel: standard_setup must be a dictionary.")
		return false

	var back_rank_order: Variant = standard_setup_data.get("back_rank_order", [])
	if not back_rank_order is Array or back_rank_order.size() != 8:
		push_error("BoardModel: standard_setup.back_rank_order must contain 8 definitions.")
		return false
	for definition_id in back_rank_order:
		if not loaded_pieces.has(str(definition_id)):
			push_error("BoardModel: standard setup references unknown piece '%s'." % definition_id)
			return false

	var pawn_definition: String = str(standard_setup_data.get("pawn_definition", ""))
	if not loaded_pieces.has(pawn_definition):
		push_error("BoardModel: standard setup references an unknown pawn definition.")
		return false

	piece_definitions = loaded_pieces.duplicate(true)
	terrain_definitions = loaded_terrains.duplicate(true)
	standard_setup = standard_setup_data.duplicate(true)
	databases_loaded = true
	return true


func _validate_vectors(vectors: Array, context: String) -> bool:
	for vector_data in vectors:
		if not vector_data is Array or vector_data.size() != 2:
			push_error("BoardModel: invalid vector in '%s'." % context)
			return false
		for component in vector_data:
			if typeof(component) != TYPE_INT and typeof(component) != TYPE_FLOAT:
				push_error("BoardModel: vector components in '%s' must be numeric." % context)
				return false
		if float(vector_data[0]) == 0.0 and float(vector_data[1]) == 0.0:
			push_error("BoardModel: zero vector is not valid in '%s'." % context)
			return false
	return true


func _validate_size(size_data: Variant, context: String) -> bool:
	if not size_data is Array or size_data.size() != 2:
		push_error("BoardModel: '%s' must be a two-value array." % context)
		return false
	for component in size_data:
		if typeof(component) != TYPE_INT and typeof(component) != TYPE_FLOAT:
			push_error("BoardModel: '%s' values must be numeric positive integers." % context)
			return false
		var numeric_value: float = float(component)
		if numeric_value < 1.0 or not is_equal_approx(numeric_value, float(roundi(numeric_value))):
			push_error("BoardModel: '%s' values must be positive integers." % context)
			return false
	return true


func _read_json_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("BoardModel: database file not found: %s" % path)
		return {}

	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("BoardModel: cannot open database file: %s" % path)
		return {}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		push_error("BoardModel: invalid JSON dictionary in %s" % path)
		return {}
	return parsed


func _build_empty_board() -> void:
	cells.clear()
	var white_zone_height: int = int(board_height / 2)

	for y in range(board_height):
		var row: Array = []
		for x in range(board_width):
			var zone_tag: String = (
				Constants.WHITE_SETUP_ZONE
				if y < white_zone_height
				else Constants.BLACK_SETUP_ZONE
			)
			var zone_tags: Array[String] = [zone_tag]
			row.append(BoardCell.new(Vector2i(x, y), "NORMAL", zone_tags))
		cells.append(row)


func reset_pieces() -> void:
	for y in range(board_height):
		for x in range(board_width):
			var cell: BoardCell = cells[y][x] as BoardCell
			cell.occupant_piece_id = ""
	pieces.clear()


func is_inside(coords: Vector2i) -> bool:
	return (
		coords.x >= 0
		and coords.x < board_width
		and coords.y >= 0
		and coords.y < board_height
	)


func get_cell(coords: Vector2i) -> BoardCell:
	if not is_inside(coords):
		return null
	return cells[coords.y][coords.x] as BoardCell


func has_zone_tag(coords: Vector2i, zone_tag: String) -> bool:
	var cell: BoardCell = get_cell(coords)
	return cell != null and cell.zone_tags.has(zone_tag)


func set_zone_tags(coords: Vector2i, zone_tags: Array[String]) -> bool:
	var cell: BoardCell = get_cell(coords)
	if cell == null:
		return false
	cell.zone_tags = zone_tags.duplicate()
	return true


func add_zone_tag(coords: Vector2i, zone_tag: String) -> bool:
	var cell: BoardCell = get_cell(coords)
	if cell == null:
		return false
	if not cell.zone_tags.has(zone_tag):
		cell.zone_tags.append(zone_tag)
	return true


func is_cell_passable(coords: Vector2i) -> bool:
	var cell: BoardCell = get_cell(coords)
	if cell == null:
		return false
	var terrain: Dictionary = terrain_definitions.get(cell.terrain_id, {})
	return bool(terrain.get("passable", false))


func get_terrain_move_cost(coords: Vector2i) -> float:
	var cell: BoardCell = get_cell(coords)
	if cell == null:
		return 0.0
	var terrain: Dictionary = terrain_definitions.get(cell.terrain_id, {})
	return float(terrain.get("move_cost", 0.0))


func set_terrain(coords: Vector2i, terrain_id: String) -> bool:
	var cell: BoardCell = get_cell(coords)
	if cell == null or not terrain_definitions.has(terrain_id):
		return false
	var terrain: Dictionary = terrain_definitions[terrain_id]
	if not bool(terrain.get("passable", false)) and not cell.occupant_piece_id.is_empty():
		return false
	cell.terrain_id = terrain_id
	return true


func get_piece(piece_id: String) -> PieceInstance:
	return pieces.get(piece_id) as PieceInstance


func get_piece_at(coords: Vector2i) -> PieceInstance:
	var cell: BoardCell = get_cell(coords)
	if cell == null or cell.occupant_piece_id.is_empty():
		return null
	return get_piece(cell.occupant_piece_id)


func get_piece_definition(type_id: String) -> Dictionary:
	return piece_definitions.get(type_id, {}).duplicate(true)


func get_pieces_for_color(piece_color: String) -> Array[PieceInstance]:
	var result: Array[PieceInstance] = []
	for piece_variant in pieces.values():
		var piece: PieceInstance = piece_variant as PieceInstance
		if piece.color == piece_color:
			result.append(piece)
	return result


func add_piece(piece: PieceInstance) -> bool:
	if not databases_loaded or piece == null or piece.id.is_empty():
		return false
	if pieces.has(piece.id) or not piece_definitions.has(piece.type_id):
		return false
	if piece.color != "w" and piece.color != "b":
		return false
	if not _can_place_piece(piece, piece.origin_pos, ""):
		return false

	pieces[piece.id] = piece
	_write_piece_occupancy(piece, piece.origin_pos)
	return true


func remove_piece(piece_id: String) -> bool:
	var piece: PieceInstance = get_piece(piece_id)
	if piece == null:
		return false
	_clear_piece_occupancy(piece, piece.origin_pos)
	pieces.erase(piece_id)
	return true


func move_piece(piece_id: String, target_origin: Vector2i) -> bool:
	var piece: PieceInstance = get_piece(piece_id)
	if piece == null:
		return false
	if not _can_place_piece(piece, target_origin, piece.id):
		return false

	_clear_piece_occupancy(piece, piece.origin_pos)
	piece.origin_pos = target_origin
	piece.has_moved = true
	_write_piece_occupancy(piece, piece.origin_pos)
	return true


func _can_place_piece(piece: PieceInstance, target_origin: Vector2i, ignored_piece_id: String) -> bool:
	if piece.size.x < 1 or piece.size.y < 1:
		return false

	for offset_y in range(piece.size.y):
		for offset_x in range(piece.size.x):
			var target: Vector2i = target_origin + Vector2i(offset_x, offset_y)
			if not is_inside(target) or not is_cell_passable(target):
				return false
			var occupant: PieceInstance = get_piece_at(target)
			if occupant != null and occupant.id != ignored_piece_id:
				return false
	return true


func _write_piece_occupancy(piece: PieceInstance, origin: Vector2i) -> void:
	for offset_y in range(piece.size.y):
		for offset_x in range(piece.size.x):
			var cell: BoardCell = get_cell(origin + Vector2i(offset_x, offset_y))
			cell.occupant_piece_id = piece.id


func _clear_piece_occupancy(piece: PieceInstance, origin: Vector2i) -> void:
	for offset_y in range(piece.size.y):
		for offset_x in range(piece.size.x):
			var cell: BoardCell = get_cell(origin + Vector2i(offset_x, offset_y))
			if cell != null and cell.occupant_piece_id == piece.id:
				cell.occupant_piece_id = ""


func has_pieces_for_color(piece_color: String) -> bool:
	return not get_pieces_for_color(piece_color).is_empty()


## Standard armies are specific to the classic 8x8 board; the data model is W x H.
func initialize_side(piece_color: String) -> bool:
	if not databases_loaded:
		push_error("BoardModel: cannot initialize pieces before valid JSON registries are loaded.")
		return false
	if board_width != 8 or board_height != 8:
		push_error("BoardModel: standard chess armies require an 8x8 board.")
		return false
	if piece_color != "w" and piece_color != "b":
		return false

	for existing_piece in get_pieces_for_color(piece_color):
		remove_piece(existing_piece.id)

	var back_rank_order: Array = standard_setup["back_rank_order"]
	var pawn_definition: String = str(standard_setup["pawn_definition"])
	var back_rank: int = 0 if piece_color == "w" else 7
	var pawn_rank: int = 1 if piece_color == "w" else 6

	for file_index in range(8):
		var type_id: String = str(back_rank_order[file_index])
		var origin: Vector2i = Vector2i(file_index, back_rank)
		var piece: PieceInstance = _make_piece(piece_color, type_id, origin)
		if not add_piece(piece):
			push_error("BoardModel: failed to place %s at %s." % [piece.id, origin])
			return false

	for file_index in range(8):
		var origin: Vector2i = Vector2i(file_index, pawn_rank)
		var piece: PieceInstance = _make_piece(piece_color, pawn_definition, origin)
		if not add_piece(piece):
			push_error("BoardModel: failed to place %s at %s." % [piece.id, origin])
			return false

	return true


func initialize_standard_position() -> bool:
	if not databases_loaded:
		push_error("BoardModel: cannot initialize a position before valid JSON registries are loaded.")
		return false
	reset_pieces()
	return initialize_side("w") and initialize_side("b")


func _make_piece(piece_color: String, type_id: String, origin: Vector2i) -> PieceInstance:
	var square: String = "%s%d" % [String.chr(97 + origin.x), origin.y + 1]
	var piece_id: String = "%s_%s_%s" % [piece_color, type_id, square]
	var definition: Dictionary = piece_definitions.get(type_id, {})
	var size_data: Array = definition.get("size", [1, 1])
	var piece_size: Vector2i = Vector2i.ONE
	if size_data.size() == 2:
		piece_size = Vector2i(int(size_data[0]), int(size_data[1]))
	return PieceInstance.new(piece_id, type_id, piece_color, origin, piece_size)


## Returns rows from rank H down to rank 1, using FEN character casing.
func get_position_matrix() -> Array[String]:
	var result: Array[String] = []
	for y in range(board_height - 1, -1, -1):
		var row_text: String = ""
		for x in range(board_width):
			var piece: PieceInstance = get_piece_at(Vector2i(x, y))
			if piece == null:
				row_text += "."
			else:
				var definition: Dictionary = piece_definitions.get(piece.type_id, {})
				var symbol: String = str(definition.get("fen_symbol", "?"))
				row_text += symbol.to_upper() if piece.color == "w" else symbol.to_lower()
		result.append(row_text)
	return result
