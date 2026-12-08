extends SceneTree

## Stage 2 Data-Driven foundation checks.
## Run from the project directory:
## godot --headless --path . --script res://src/core/TestRunner.gd

const BoardModelScript = preload("res://src/core/BoardModel.gd")
const SetupEngineScript = preload("res://src/core/SetupEngine.gd")

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	_run_all_tests()
	print("")
	print("Chess Keep data/core tests: %d passed, %d failed." % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _run_all_tests() -> void:
	_test_json_registries_and_board_model()
	_test_piece_initialization_and_ids()
	_test_pawn_zone_boundary()
	_test_rook_blocking()
	_test_knight_jump()


func _test_json_registries_and_board_model() -> void:
	var board = BoardModelScript.new(8, 8)
	_expect(board.databases_loaded, "Both JSON registries pass structural validation.")
	_expect(board.capture_rule == "move_to_target_cell", "Capture contract requires moving onto the target cell.")
	_expect(board.piece_definitions.size() == 6, "pieces_db.json loads all 6 classic pieces.")
	_expect(board.terrain_definitions.has("NORMAL"), "terrain_db.json loads NORMAL terrain.")
	_expect(bool(board.terrain_definitions.get("NORMAL", {}).get("passable", false)), "NORMAL terrain is passable.")
	_expect(int(board.terrain_definitions.get("NORMAL", {}).get("move_cost", 0)) == 1, "NORMAL terrain has move_cost 1.")
	_expect(board.initialize_standard_position(), "BoardModel initializes an 8x8 standard position.")
	_expect(board.board_width == 8 and board.board_height == 8, "BoardModel dimensions are 8x8.")
	_expect(board.pieces.size() == 32, "Standard position contains 32 pieces.")
	_expect(board.has_zone_tag(Vector2i(0, 0), "WHITE_SETUP_ZONE"), "White setup zone tag is assigned.")
	_expect(board.has_zone_tag(Vector2i(0, 7), "BLACK_SETUP_ZONE"), "Black setup zone tag is assigned.")

	print("Starting position (rank 8 to rank 1):")
	for row_text in board.get_position_matrix():
		print(row_text)


func _test_piece_initialization_and_ids() -> void:
	var board = BoardModelScript.new(8, 8)
	board.initialize_standard_position()

	var ids: Dictionary = {}
	for piece_variant in board.pieces.values():
		var piece = piece_variant
		ids[piece.id] = true

	_expect(ids.size() == 32, "All 32 piece IDs are unique.")
	_expect(board.get_piece_at(Vector2i(4, 0)).definition_id == "king", "White king starts on e1.")
	_expect(board.get_piece_at(Vector2i(4, 7)).definition_id == "king", "Black king starts on e8.")
	_expect(board.get_piece_at(Vector2i(0, 1)).definition_id == "pawn", "White pawn starts on a2.")
	_expect(board.get_piece_at(Vector2i(0, 6)).definition_id == "pawn", "Black pawn starts on a7.")


func _test_pawn_zone_boundary() -> void:
	var white_engine = SetupEngineScript.new("w")
	_expect(white_engine.board_model.move_piece("w_pawn_e2", Vector2i(4, 3)), "Move white test pawn to rank 4.")
	_expect(
		white_engine.get_legal_moves("w_pawn_e2").is_empty(),
		"White pawn cannot cross into the black setup zone."
	)

	var black_engine = SetupEngineScript.new("b")
	_expect(black_engine.board_model.move_piece("b_pawn_e7", Vector2i(4, 4)), "Move black test pawn to rank 5.")
	_expect(
		black_engine.get_legal_moves("b_pawn_e7").is_empty(),
		"Black pawn cannot cross into the white setup zone."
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
