extends SceneTree

## Stage 3 regression suite for Data-Driven setup movement.
## Run from the project directory:
## godot --headless --path . --script res://src/core/TestRunner.gd

const BoardModelScript = preload("res://src/core/BoardModel.gd")
const SetupEngineScript = preload("res://src/core/SetupEngine.gd")

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	_run_all_tests()
	print("")
	print("Chess Keep Stage 3: %d passed, %d failed." % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _run_all_tests() -> void:
	_test_data_registries_and_standard_position()
	_test_dynamic_board_and_multicell_occupancy()
	_test_piece_and_cell_data_contracts()
	_test_pawn_forward_direction_and_double_step()
	_test_pawn_double_step_requires_clear_path()
	_test_setup_zone_boundaries()
	_test_piece_origin_must_be_inside_own_zone()
	_test_cell_zone_tags_are_authoritative()
	_test_rook_blocking()
	_test_terrain_blocks_sliding_rays()
	_test_knight_can_jump()
	_test_bishop_queen_and_king_geometry()


func _test_data_registries_and_standard_position() -> void:
	var board = BoardModelScript.new(8, 8)
	_expect(board.databases_loaded, "Both JSON registries load and validate.")
	_expect(board.piece_definitions.size() == 6, "pieces_db.json contains the six classic definitions.")
	_expect(board.terrain_definitions.has("NORMAL"), "terrain_db.json defines NORMAL.")
	_expect(bool(board.terrain_definitions["NORMAL"]["passable"]), "NORMAL terrain is passable.")
	_expect(float(board.terrain_definitions["NORMAL"]["move_cost"]) == 1.0, "NORMAL terrain costs one move.")
	_expect(board.piece_definitions["knight"]["can_jump"], "Knight jump behavior comes from pieces_db.json.")
	_expect(board.piece_definitions["king"]["is_royal"], "King royal status comes from pieces_db.json.")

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


func _test_pawn_forward_direction_and_double_step() -> void:
	var white_engine = SetupEngineScript.new("w")
	var white_moves: Array[Vector2i] = white_engine.get_legal_moves("w_pawn_e2")
	_expect(white_moves.has(Vector2i(4, 2)), "White pawn can advance one rank.")
	_expect(white_moves.has(Vector2i(4, 3)), "White pawn can double-step from its start rank.")
	_expect(white_moves.size() == 2, "White pawn has only its two forward setup moves.")

	var black_engine = SetupEngineScript.new("b")
	var black_moves: Array[Vector2i] = black_engine.get_legal_moves("b_pawn_e7")
	_expect(black_moves.has(Vector2i(4, 5)), "Black pawn advances toward decreasing row indices.")
	_expect(black_moves.has(Vector2i(4, 4)), "Black pawn can double-step from its start rank.")
	_expect(black_moves.size() == 2, "Black pawn has only its two forward setup moves.")


func _test_pawn_double_step_requires_clear_path() -> void:
	var engine = SetupEngineScript.new("w")
	var blocker = BoardModelScript.PieceInstance.new(
		"test_pawn_blocker",
		"knight",
		"w",
		Vector2i(4, 2),
		Vector2i.ONE
	)
	_expect(engine.board_model.add_piece(blocker), "Can place a fixture on the pawn's intermediate square.")

	var moves: Array[Vector2i] = engine.get_legal_moves("w_pawn_e2")
	_expect(moves.is_empty(), "Pawn cannot move one or two ranks through an occupied intermediate square.")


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


func _test_piece_origin_must_be_inside_own_zone() -> void:
	var board = BoardModelScript.new(8, 8)
	var misplaced_piece = BoardModelScript.PieceInstance.new(
		"white_piece_in_black_zone",
		"rook",
		"w",
		Vector2i(0, 5),
		Vector2i.ONE
	)
	_expect(board.add_piece(misplaced_piece), "Fixture can represent a misplaced white piece.")
	var engine = SetupEngineScript.new("w", board)
	_expect(
		engine.get_legal_moves("white_piece_in_black_zone").is_empty(),
		"Piece outside its own setup zone cannot generate moves."
	)


func _test_cell_zone_tags_are_authoritative() -> void:
	var engine = SetupEngineScript.new("w")
	var overridden_tags: Array[String] = [Constants.BLACK_SETUP_ZONE]
	_expect(
		engine.board_model.set_zone_tags(Vector2i(2, 2), overridden_tags),
		"Can override a cell's setup-zone tags for a fixture."
	)

	var moves: Array[Vector2i] = engine.get_legal_moves("w_knight_b1")
	_expect(moves.has(Vector2i(0, 2)), "Knight can still move to a3 inside its tagged zone.")
	_expect(not moves.has(Vector2i(2, 2)), "Knight cannot move to c3 after its white-zone tag is removed.")


func _test_rook_blocking() -> void:
	var engine = SetupEngineScript.new("w")
	var moves: Array[Vector2i] = engine.get_legal_moves("w_rook_a1")
	_expect(not moves.has(Vector2i(0, 1)), "Rook cannot move onto its own pawn.")
	_expect(not moves.has(Vector2i(0, 2)), "Rook ray stops behind its own pawn.")
	_expect(moves.is_empty(), "Initial corner rook has no unobstructed setup destination.")

	_expect(
		engine.board_model.move_piece("w_pawn_a2", Vector2i(0, 2)),
		"Can move the blocking pawn to expose one rook square."
	)
	moves = engine.get_legal_moves("w_rook_a1")
	_expect(moves.has(Vector2i(0, 1)), "Rook can move to the first newly opened square.")
	_expect(not moves.has(Vector2i(0, 2)), "Rook cannot land on the relocated friendly pawn.")
	_expect(not moves.has(Vector2i(0, 3)), "Rook ray stops at the relocated friendly pawn.")


func _test_terrain_blocks_sliding_rays() -> void:
	var board = BoardModelScript.new(8, 8)
	board.terrain_definitions["TEST_BLOCK"] = {
		"id": "TEST_BLOCK",
		"passable": false,
		"move_cost": 1
	}
	_expect(
		board.set_terrain(Vector2i(0, 2), "TEST_BLOCK"),
		"Can assign an impassable terrain fixture to an empty cell."
	)

	var rook = BoardModelScript.PieceInstance.new(
		"terrain_test_rook",
		"rook",
		"w",
		Vector2i(0, 0),
		Vector2i.ONE
	)
	_expect(board.add_piece(rook), "Can place a rook before an impassable cell.")
	var engine = SetupEngineScript.new("w", board)
	var moves: Array[Vector2i] = engine.get_legal_moves("terrain_test_rook")
	_expect(moves.has(Vector2i(0, 1)), "Rook may move up to the cell immediately before impassable terrain.")
	_expect(not moves.has(Vector2i(0, 2)), "Rook cannot enter impassable terrain.")
	_expect(not moves.has(Vector2i(0, 3)), "Rook cannot pass through impassable terrain.")


func _test_knight_can_jump() -> void:
	var engine = SetupEngineScript.new("w")
	var moves: Array[Vector2i] = engine.get_legal_moves("w_knight_b1")
	_expect(moves.has(Vector2i(0, 2)), "Knight jumps over blockers to a3.")
	_expect(moves.has(Vector2i(2, 2)), "Knight jumps over blockers to c3.")
	_expect(moves.size() == 2, "Knight has exactly two in-zone destinations from b1.")


func _test_bishop_queen_and_king_geometry() -> void:
	var bishop_engine = SetupEngineScript.new("w")
	_expect(
		bishop_engine.board_model.move_piece("w_pawn_b2", Vector2i(1, 2)),
		"Move b2 pawn to open the bishop's north-west diagonal."
	)
	_expect(
		bishop_engine.board_model.move_piece("w_pawn_d2", Vector2i(3, 2)),
		"Move d2 pawn to open the bishop's north-east diagonal."
	)
	var bishop_moves: Array[Vector2i] = bishop_engine.get_legal_moves("w_bishop_c1")
	_expect(bishop_moves.has(Vector2i(1, 1)), "Bishop uses diagonal vectors from the data registry.")
	_expect(bishop_moves.has(Vector2i(3, 1)), "Bishop generates the opposite diagonal direction.")

	var queen_engine = SetupEngineScript.new("w")
	_expect(
		queen_engine.board_model.move_piece("w_pawn_d2", Vector2i(3, 2)),
		"Move d2 pawn to open the queen's vertical ray."
	)
	_expect(
		queen_engine.board_model.move_piece("w_pawn_e2", Vector2i(4, 2)),
		"Move e2 pawn to open the queen's diagonal ray."
	)
	var queen_moves: Array[Vector2i] = queen_engine.get_legal_moves("w_queen_d1")
	_expect(queen_moves.has(Vector2i(3, 1)), "Queen uses orthogonal vectors from the data registry.")
	_expect(queen_moves.has(Vector2i(4, 1)), "Queen uses diagonal vectors from the data registry.")

	var king_engine = SetupEngineScript.new("w")
	_expect(king_engine.board_model.move_piece("w_pawn_d2", Vector2i(3, 2)), "Clear d2 for the king.")
	_expect(king_engine.board_model.move_piece("w_pawn_e2", Vector2i(4, 2)), "Clear e2 for the king.")
	_expect(king_engine.board_model.move_piece("w_pawn_f2", Vector2i(5, 2)), "Clear f2 for the king.")
	var king_moves: Array[Vector2i] = king_engine.get_legal_moves("w_king_e1")
	_expect(king_moves.has(Vector2i(3, 1)), "King can step to d2.")
	_expect(king_moves.has(Vector2i(4, 1)), "King can step to e2.")
	_expect(king_moves.has(Vector2i(5, 1)), "King can step to f2.")


func _expect(condition: bool, description: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % description)
	else:
		_failed += 1
		push_error("FAIL: %s" % description)
