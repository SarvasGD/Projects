extends SceneTree

## Stage 2.2 regression checks for the Data-Driven contracts.
## Run from the project directory:
## godot --headless --path . --script res://src/core/TestRunner.gd

const BoardModelScript = preload("res://src/core/BoardModel.gd")
const SetupEngineScript = preload("res://src/core/SetupEngine.gd")

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	_run_all_tests()
	print("")
	print("Chess Keep Stage 2.2: %d passed, %d failed." % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _run_all_tests() -> void:
	_test_data_registries()
	_test_standard_8x8_position()
	_test_dynamic_board_and_multicell_occupancy()
	_test_piece_and_cell_data_contracts()
	_test_setup_zone_boundaries()
	_test_rook_blocking()
	_test_knight_jump()


func _test_data_registries() -> void:
	var board = BoardModelScript.new(8, 8)
	_expect(board.databases_loaded, "Both JSON registries load and validate.")
	_expect(board.piece_definitions.size() == 6, "pieces_db.json contains the six classic definitions.")
	_expect(board.terrain_definitions.has("NORMAL"), "terrain_db.json defines NORMAL.")
	_expect(bool(board.terrain_definitions["NORMAL"]["passable"]), "NORMAL terrain is passable.")
	_expect(float(board.terrain_definitions["NORMAL"]["move_cost"]) == 1.0, "NORMAL terrain costs one move.")
	_expect(board.piece_definitions["knight"]["can_jump"], "Knight jump behavior comes from pieces_db.json.")
	_expect(board.piece_definitions["king"]["is_royal"], "King royal status comes from pieces_db.json.")


func _test_standard_8x8_position() -> void:
	var board = BoardModelScript.new(8, 8)
	_expect(board.initialize_standard_position(), "BoardModel initializes both standard armies.")
	_expect(board.pieces.size() == 32, "Standard 8x8 position contains 32 pieces.")

	var expected_rows: Array[String] = [
		"rnbqkbnr",
		"pppppppp",
		"........",
		"........",
		"........",
		"........",
		"PPPPPPPP",
		"RNBQKBNR"
	]
	_expect(board.get_position_matrix() == expected_rows, "BoardModel generates the correct initial position matrix.")
	print("Starting position (rank 8 to rank 1):")
	for row_text in board.get_position_matrix():
		print(row_text)


func _test_dynamic_board_and_multicell_occupancy() -> void:
	var board = BoardModelScript.new(12, 10)
	_expect(board.board_width == 12 and board.board_height == 10, "BoardModel accepts dynamic W x H dimensions.")
	_expect(board.is_inside(Vector2i(11, 9)), "Dynamic board includes its last coordinate.")
	_expect(not board.is_inside(Vector2i(12, 9)), "Dynamic board rejects coordinates beyond its width.")
	_expect(board.has_zone_tag(Vector2i(0, 0), Constants.WHITE_SETUP_ZONE), "Lower half receives WHITE_SETUP_ZONE.")
	_expect(board.has_zone_tag(Vector2i(0, 9), Constants.BLACK_SETUP_ZONE), "Upper half receives BLACK_SETUP_ZONE.")

	var large_piece = BoardModelScript.PieceInstance.new(
		"test_large_king",
		"king",
		"w",
		Vector2i(8, 3),
		Vector2i(2, 2)
	)
	_expect(board.add_piece(large_piece), "BoardModel can place a 2x2 PieceInstance.")
	_expect(
		board.get_cell(Vector2i(9, 4)).occupant_piece_id == "test_large_king",
		"All cells in a multi-cell footprint reference the same piece ID."
	)
	_expect(board.move_piece("test_large_king", Vector2i(9, 3)), "BoardModel moves a multi-cell piece.")
	_expect(board.get_piece_at(Vector2i(10, 4)).id == "test_large_king", "Moved multi-cell occupancy is updated.")
	_expect(board.get_piece_at(Vector2i(8, 3)) == null, "Old multi-cell footprint is cleared.")


func _test_piece_and_cell_data_contracts() -> void:
	var board = BoardModelScript.new(8, 8)
	_expect(board.initialize_standard_position(), "Data-contract fixture initializes.")
	var e1_cell = board.get_cell(Vector2i(4, 0))
	var white_king = board.get_piece("w_king_e1")

	_expect(e1_cell.coords == Vector2i(4, 0), "BoardCell exposes coords.")
	_expect(e1_cell.occupant_piece_id == "w_king_e1", "BoardCell exposes occupant_piece_id.")
	_expect(white_king.type_id == "king", "PieceInstance exposes type_id.")
	_expect(white_king.origin_pos == Vector2i(4, 0), "PieceInstance exposes origin_pos.")
	_expect(white_king.size == Vector2i.ONE, "PieceInstance exposes a Vector2i size.")
	_expect(not white_king.has_moved, "New PieceInstance has has_moved=false.")
	_expect(white_king.modifiers.is_empty(), "New PieceInstance starts with an empty modifiers array.")


func _test_setup_zone_boundaries() -> void:
	var white_engine = SetupEngineScript.new("w")
	_expect(
		white_engine.board_model.move_piece("w_pawn_e2", Vector2i(4, 3)),
		"White test pawn can be placed on its last setup rank."
	)
	_expect(
		white_engine.get_legal_moves("w_pawn_e2").is_empty(),
		"White pawn cannot cross into BLACK_SETUP_ZONE."
	)

	var black_engine = SetupEngineScript.new("b")
	_expect(
		black_engine.board_model.move_piece("b_pawn_e7", Vector2i(4, 4)),
		"Black test pawn can be placed on its first setup rank."
	)
	_expect(
		black_engine.get_legal_moves("b_pawn_e7").is_empty(),
		"Black pawn cannot cross into WHITE_SETUP_ZONE."
	)


func _test_rook_blocking() -> void:
	var engine = SetupEngineScript.new("w")
	var moves: Array[Vector2i] = engine.get_legal_moves("w_rook_a1")
	_expect(not moves.has(Vector2i(0, 1)), "Rook cannot move onto its own pawn.")
	_expect(not moves.has(Vector2i(0, 2)), "Rook ray stops behind its own pawn.")
	_expect(moves.is_empty(), "Initial corner rook has no unobstructed setup destination.")


func _test_knight_jump() -> void:
	var engine = SetupEngineScript.new("w")
	var moves: Array[Vector2i] = engine.get_legal_moves("w_knight_b1")
	_expect(moves.has(Vector2i(0, 2)), "Knight jumps over blockers to a3.")
	_expect(moves.has(Vector2i(2, 2)), "Knight jumps over blockers to c3.")


func _expect(condition: bool, description: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % description)
	else:
		_failed += 1
		push_error("FAIL: %s" % description)
