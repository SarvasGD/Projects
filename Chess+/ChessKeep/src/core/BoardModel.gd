extends RefCounted
class_name BoardModel

## Grid data model. Board coordinates use x = file and y = zero-based rank.
## The model owns terrain, zones, piece instances and cell occupancy. It has
## no dependency on Nodes, scenes, rendering or the global EventBus.

class BoardCell extends RefCounted:
	var position: Vector2i = Vector2i.ZERO
	var terrain_id: String = "NORMAL"
	var zone_tags: Array[String] = []
	var piece_id: String = ""

	func _init(
		initial_position: Vector2i,
		initial_terrain_id: String = "NORMAL",
		initial_zone_tags: Array[String] = []
	) -> void:
		position = initial_position
		terrain_id = initial_terrain_id
		zone_tags = initial_zone_tags.duplicate()


class PieceInstance extends RefCounted:
	var id: String = ""
	var definition_id: String = ""
	var color: String = ""
	var position: Vector2i = Vector2i.ZERO
	var size: Vector2i = Vector2i.ONE
	var has_moved: bool = false
	var modifiers: Array[String] = []

	func _init(
		initial_id: String = "",
		initial_definition_id: String = "",
		initial_color: String = "",
		initial_position: Vector2i = Vector2i.ZERO,
		initial_size: Vector2i = Vector2i.ONE
	) -> void:
		id = initial_id
		definition_id = initial_definition_id
		color = initial_color
		position = initial_position
		size = initial_size


var board_width: int
var board_height: int
var cells: Array = []
var pieces: Dictionary = {}
var piece_definitions: Dictionary = {}
var terrain_definitions: Dictionary = {}
var standard_setup: Dictionary = {}
var capture_rule: String = ""
var databases_loaded: bool = false


func _init(
	initial_width: int = Constants.DEFAULT_BOARD_WIDTH,
	initial_height: int = Constants.DEFAULT_BOARD_HEIGHT,
	pieces_db_path: String = "res://data/pieces_db.json",
	terrain_db_path: String = "res://data/terrain_db.json"
) -> void:
	board_width = maxi(1, initial_width)
	board_height = maxi(1, initial_height)
	databases_loaded = load_databases(pieces_db_path, terrain_db_path)
	_build_empty_board()


## Loads both registries. Invalid or incomplete databases return false.
func load_databases(
	pieces_db_path: String = "res://data/pieces_db.json",
	terrain_db_path: String = "res://data/terrain_db.json"
) -> bool:
	databases_loaded = false
	piece_definitions.clear()
	terrain_definitions.clear()
	standard_setup.clear()
	capture_rule = ""

	var pieces_root: Dictionary = _read_json_dictionary(pieces_db_path)
	var terrain_root: Dictionary = _read_json_dictionary(terrain_db_path)
	if pieces_root.is_empty() or terrain_root.is_empty():
		return false

	var loaded_pieces: Variant = pieces_root.get("pieces", {})
	var loaded_terrains: Variant = terrain_root.get("terrains", {})
	if not loaded_pieces is Dictionary or not loaded_terrains is Dictionary:
		push_error("BoardModel: JSON registries must contain dictionary roots 'pieces' and 'terrains'.")
		return false

	capture_rule = str(pieces_root.get("capture_rule", ""))
	if capture_rule != "move_to_target_cell":
		push_error("BoardModel: capture_rule must be 'move_to_target_cell'.")
		return false

	if not loaded_terrains.has("NORMAL"):
		push_error("BoardModel: terrain registry must define NORMAL.")
		return false

	var normal_terrain: Dictionary = loaded_terrains["NORMAL"]
	if not bool(normal_terrain.get("passable", false)):
		push_error("BoardModel: NORMAL terrain must be passable.")
		return false
	if int(normal_terrain.get("move_cost", 0)) != 1:
		push_error("BoardModel: NORMAL terrain move_cost must equal 1.")
		return false

	var required_piece_fields: Array[String] = [
		"fen_symbol",
		"slide_vectors",
		"step_vectors",
		"can_jump",
		"is_royal"
	]
	for definition_id in loaded_pieces:
		var definition: Variant = loaded_pieces[definition_id]
		if not definition is Dictionary:
			push_error("BoardModel: piece definition '%s' must be a dictionary." % definition_id)
			return false
		for field_name in required_piece_fields:
			if not definition.has(field_name):
				push_error("BoardModel: piece '%s' is missing field '%s'." % [definition_id, field_name])
				return false
		if str(definition.get("fen_symbol", "")).is_empty():
			push_error("BoardModel: piece '%s' has an empty fen_symbol." % definition_id)
			return false
		if typeof(definition.get("can_jump")) != TYPE_BOOL or typeof(definition.get("is_royal")) != TYPE_BOOL:
			push_error("BoardModel: can_jump/is_royal must be boolean for '%s'." % definition_id)
			return false
		for vector_field in ["slide_vectors", "step_vectors"]:
			var vectors: Variant = definition.get(vector_field)
			if not vectors is Array:
				push_error("BoardModel: '%s' must be an array for '%s'." % [vector_field, definition_id])
				return false
			for vector_data in vectors:
				if not vector_data is Array or vector_data.size() != 2:
					push_error("BoardModel: invalid vector in '%s.%s'." % [definition_id, vector_field])
					return false

	for terrain_id in loaded_terrains:
		var terrain_definition: Variant = loaded_terrains[terrain_id]
		if not terrain_definition is Dictionary:
			push_error("BoardModel: terrain definition '%s' must be a dictionary." % terrain_id)
			return false
		if typeof(terrain_definition.get("passable")) != TYPE_BOOL:
			push_error("BoardModel: terrain '%s' passable must be boolean." % terrain_id)
			return false
		var move_cost: Variant = terrain_definition.get("move_cost", 0)
		if typeof(move_cost) != TYPE_INT and typeof(move_cost) != TYPE_FLOAT:
			push_error("BoardModel: terrain '%s' move_cost must be numeric." % terrain_id)
			return false
		if float(move_cost) < 1.0:
			push_error("BoardModel: terrain '%s' move_cost must be >= 1." % terrain_id)
			return false

	var standard_setup_data: Variant = pieces_root.get("standard_setup", {})
	if not standard_setup_data is Dictionary:
		push_error("BoardModel: standard_setup must be a dictionary.")
		return false

	piece_definitions = loaded_pieces.duplicate(true)
	terrain_definitions = loaded_terrains.duplicate(true)
	standard_setup = standard_setup_data.duplicate(true)
	databases_loaded = true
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
	var white_split: int = int(board_height / 2)

	for y in range(board_height):
		var row: Array = []
		for x in range(board_width):
			var zone_tag: String = (
				Constants.WHITE_SETUP_ZONE
				if y < white_split
				else Constants.BLACK_SETUP_ZONE
			)
			var tags: Array[String] = [zone_tag]
			row.append(BoardCell.new(Vector2i(x, y), "NORMAL", tags))
		cells.append(row)


func reset_pieces() -> void:
	for y in range(board_height):
		for x in range(board_width):
			var cell: BoardCell = cells[y][x]
			cell.piece_id = ""
	pieces.clear()


func is_inside(position: Vector2i) -> bool:
	return (
		position.x >= 0
		and position.x < board_width
		and position.y >= 0
		and position.y < board_height
	)


func get_cell(position: Vector2i) -> BoardCell:
	if not is_inside(position):
		return null
	return cells[position.y][position.x] as BoardCell


func has_zone_tag(position: Vector2i, zone_tag: String) -> bool:
	var cell: BoardCell = get_cell(position)
	return cell != null and cell.zone_tags.has(zone_tag)


func is_cell_passable(position: Vector2i) -> bool:
	var cell: BoardCell = get_cell(position)
	if cell == null:
		return false
	var terrain: Dictionary = terrain_definitions.get(cell.terrain_id, {})
	return bool(terrain.get("passable", false))


func get_terrain_move_cost(position: Vector2i) -> int:
	var cell: BoardCell = get_cell(position)
	if cell == null:
		return 0
	var terrain: Dictionary = terrain_definitions.get(cell.terrain_id, {})
	return int(terrain.get("move_cost", 0))


func set_terrain(position: Vector2i, terrain_id: String) -> bool:
	var cell: BoardCell = get_cell(position)
	if cell == null or not terrain_definitions.has(terrain_id):
		return false
	var terrain: Dictionary = terrain_definitions[terrain_id]
	if not bool(terrain.get("passable", false)) and not cell.piece_id.is_empty():
		return false
	cell.terrain_id = terrain_id
	return true


func get_piece(piece_id: String) -> PieceInstance:
	return pieces.get(piece_id) as PieceInstance


func get_piece_at(position: Vector2i) -> PieceInstance:
	var cell: BoardCell = get_cell(position)
	if cell == null or cell.piece_id.is_empty():
		return null
	return get_piece(cell.piece_id)


func get_piece_definition(definition_id: String) -> Dictionary:
	return piece_definitions.get(definition_id, {}).duplicate(true)


func get_pieces_for_color(piece_color: String) -> Array[PieceInstance]:
	var result: Array[PieceInstance] = []
	for piece_variant in pieces.values():
		var piece: PieceInstance = piece_variant as PieceInstance
		if piece.color == piece_color:
			result.append(piece)
	return result


func add_piece(piece: PieceInstance) -> bool:
	if piece == null or piece.id.is_empty():
		return false
	if pieces.has(piece.id) or not piece_definitions.has(piece.definition_id):
		return false
	if piece.color != "w" and piece.color != "b":
		return false
	if not _can_place_piece(piece, piece.position, ""):
		return false

	pieces[piece.id] = piece
	_write_piece_occupancy(piece, piece.position)
	return true


func remove_piece(piece_id: String) -> bool:
	var piece: PieceInstance = get_piece(piece_id)
	if piece == null:
		return false
	_clear_piece_occupancy(piece, piece.position)
	pieces.erase(piece_id)
	return true


func move_piece(piece_id: String, target_position: Vector2i) -> bool:
	var piece: PieceInstance = get_piece(piece_id)
	if piece == null:
		return false
	if not _can_place_piece(piece, target_position, piece.id):
		return false

	_clear_piece_occupancy(piece, piece.position)
	piece.position = target_position
	piece.has_moved = true
	_write_piece_occupancy(piece, piece.position)
	return true


func _can_place_piece(piece: PieceInstance, anchor: Vector2i, ignored_piece_id: String) -> bool:
	if piece.size.x < 1 or piece.size.y < 1:
		return false

	for offset_y in range(piece.size.y):
		for offset_x in range(piece.size.x):
			var target: Vector2i = anchor + Vector2i(offset_x, offset_y)
			if not is_inside(target) or not is_cell_passable(target):
				return false
			var occupant: PieceInstance = get_piece_at(target)
			if occupant != null and occupant.id != ignored_piece_id:
				return false
	return true


func _write_piece_occupancy(piece: PieceInstance, anchor: Vector2i) -> void:
	for offset_y in range(piece.size.y):
		for offset_x in range(piece.size.x):
			var cell: BoardCell = get_cell(anchor + Vector2i(offset_x, offset_y))
			cell.piece_id = piece.id


func _clear_piece_occupancy(piece: PieceInstance, anchor: Vector2i) -> void:
	for offset_y in range(piece.size.y):
		for offset_x in range(piece.size.x):
			var cell: BoardCell = get_cell(anchor + Vector2i(offset_x, offset_y))
			if cell != null and cell.piece_id == piece.id:
				cell.piece_id = ""


func has_pieces_for_color(piece_color: String) -> bool:
	return not get_pieces_for_color(piece_color).is_empty()


## Adds the standard 16-piece army for one side. This standard layout is
## intentionally limited to an 8x8 chess board; BoardModel itself is dynamic.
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

	var back_rank_order: Variant = standard_setup.get("back_rank_order", [])
	var pawn_definition: String = str(standard_setup.get("pawn_definition", "pawn"))
	if not back_rank_order is Array or back_rank_order.size() != 8:
		push_error("BoardModel: standard_setup.back_rank_order must contain 8 definitions.")
		return false

	var back_rank: int = 0 if piece_color == "w" else 7
	var pawn_rank: int = 1 if piece_color == "w" else 6

	for file_index in range(8):
		var definition_id: String = str(back_rank_order[file_index])
		var position: Vector2i = Vector2i(file_index, back_rank)
		var piece: PieceInstance = _make_piece(piece_color, definition_id, position)
		if not add_piece(piece):
			push_error("BoardModel: failed to place %s at %s." % [piece.id, position])
			return false

	for file_index in range(8):
		var position: Vector2i = Vector2i(file_index, pawn_rank)
		var piece: PieceInstance = _make_piece(piece_color, pawn_definition, position)
		if not add_piece(piece):
			push_error("BoardModel: failed to place %s at %s." % [piece.id, position])
			return false

	return true


func initialize_standard_position() -> bool:
	if not databases_loaded:
		push_error("BoardModel: cannot initialize a position before valid JSON registries are loaded.")
		return false
	reset_pieces()
	return initialize_side("w") and initialize_side("b")


func _make_piece(piece_color: String, definition_id: String, position: Vector2i) -> PieceInstance:
	var square: String = "%s%d" % [String.chr(97 + position.x), position.y + 1]
	var piece_id: String = "%s_%s_%s" % [piece_color, definition_id, square]
	var definition: Dictionary = piece_definitions.get(definition_id, {})
	var size_data: Variant = definition.get("size", [1, 1])
	var piece_size: Vector2i = Vector2i.ONE
	if size_data is Array and size_data.size() >= 2:
		piece_size = Vector2i(int(size_data[0]), int(size_data[1]))
	return PieceInstance.new(piece_id, definition_id, piece_color, position, piece_size)


## Matrix rows are returned from rank 8 down to rank 1 for console inspection.
func get_position_matrix() -> Array[String]:
	var result: Array[String] = []
	for y in range(board_height - 1, -1, -1):
		var row_text: String = ""
		for x in range(board_width):
			var piece: PieceInstance = get_piece_at(Vector2i(x, y))
			if piece == null:
				row_text += "."
			else:
				var definition: Dictionary = piece_definitions.get(piece.definition_id, {})
				var symbol: String = str(definition.get("fen_symbol", "?"))
				row_text += symbol.to_upper() if piece.color == "w" else symbol.to_lower()
		result.append(row_text)
	return result
