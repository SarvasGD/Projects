extends SceneTree

## Headless/manual test runner for Stage 2.
## Run from the project directory:
## godot --headless --path . --script res://src/core/TestRunner.gd

const SetupEngineScript = preload("res://src/core/SetupEngine.gd")

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	_run_all_tests()
	print("")
	print("SetupEngine tests: %d passed, %d failed." % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _run_all_tests() -> void:
	_test_initial_army()
	_test_pawn_cannot_cross_equator()
	_test_rook_is_blocked_by_own_pawn()
	_test_knight_jumps_to_third_rank()


func _test_initial_army() -> void:
	var white = SetupEngineScript.new("w")
	var black = SetupEngineScript.new("b")

	var white_ids: Dictionary = {}
	var black_ids: Dictionary = {}
	for piece in white.pieces:
		white_ids[str(piece["id"])] = true
	for piece in black.pieces:
		black_ids[str(piece["id"])] = true

	_expect(white.pieces.size() == 16, "White initialization creates 16 pieces.")
	_expect(black.pieces.size() == 16, "Black initialization creates 16 pieces.")
	_expect(white_ids.size() == 16, "White piece IDs are unique.")
	_expect(black_ids.size() == 16, "Black piece IDs are unique.")
	_expect(white.get_piece_by_id("w_K_e1").get("pos") == Vector2i(4, 0), "White king starts on e1.")
	_expect(black.get_piece_by_id("b_K_e8").get("pos") == Vector2i(4, 7), "Black king starts on e8.")


func _test_pawn_cannot_cross_equator() -> void:
	var white = SetupEngineScript.new("w")
	var white_pawn_index: int = _find_piece_index(white, "w_P_e2")
	if white_pawn_index >= 0:
		white.pieces[white_pawn_index]["pos"] = Vector2i(4, 3)
		white.pieces[white_pawn_index]["has_moved"] = true
	var white_moves: Array[Vector2i] = white.get_legal_moves("w_P_e2")
	_expect(white_moves.is_empty(), "White pawn on row 4 cannot advance across the equator.")

	var black = SetupEngineScript.new("b")
	var black_pawn_index: int = _find_piece_index(black, "b_P_e7")
	if black_pawn_index >= 0:
		black.pieces[black_pawn_index]["pos"] = Vector2i(4, 4)
		black.pieces[black_pawn_index]["has_moved"] = true
	var black_moves: Array[Vector2i] = black.get_legal_moves("b_P_e7")
	_expect(black_moves.is_empty(), "Black pawn on row 5 cannot advance across the equator.")


func _test_rook_is_blocked_by_own_pawn() -> void:
	var engine = SetupEngineScript.new("w")
	var rook_moves: Array[Vector2i] = engine.get_legal_moves("w_R_a1")

	_expect(not rook_moves.has(Vector2i(0, 1)), "Rook cannot move onto its own pawn.")
	_expect(not rook_moves.has(Vector2i(0, 2)), "Rook ray stops behind its own pawn.")
	_expect(rook_moves.is_empty(), "Corner rook has no initial legal setup moves.")


func _test_knight_jumps_to_third_rank() -> void:
	var engine = SetupEngineScript.new("w")
	var knight_moves: Array[Vector2i] = engine.get_legal_moves("w_N_b1")

	_expect(knight_moves.has(Vector2i(0, 2)), "Knight jumps over blockers to a3 (third rank).")
	_expect(knight_moves.has(Vector2i(2, 2)), "Knight jumps over blockers to c3 (third rank).")


func _find_piece_index(engine, piece_id: String) -> int:
	for index in range(engine.pieces.size()):
		if str(engine.pieces[index].get("id", "")) == piece_id:
			return index
	return -1


func _expect(condition: bool, description: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % description)
	else:
		_failed += 1
		push_error("FAIL: %s" % description)
