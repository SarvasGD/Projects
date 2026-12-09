extends SceneTree

## Stage 8 regression suite for setup, collision, Phase 2 rules, draws and clocks.
## Run from the project directory:
## godot --headless --path . --script res://src/core/TestRunner.gd

const BoardModelScript = preload("res://src/core/BoardModel.gd")
const SetupEngineScript = preload("res://src/core/SetupEngine.gd")
const MatchConfigScript = preload("res://src/core/MatchConfig.gd")
const BattleEngineScript = preload("res://src/core/BattleEngine.gd")
const CollisionResolverScript = preload("res://src/core/CollisionResolver.gd")
const GameStateMachineScript = preload("res://src/core/GameStateMachine.gd")
const ProfileManagerScript = preload("res://src/storage/ProfileManager.gd")

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	_run_all_tests()
	print("")
	print("Chess Keep Stage 7: %d passed, %d failed." % [_passed, _failed])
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
	_test_short_and_long_castling()
	_test_move_pool_and_undo()
	_test_castling_undo_restores_rights_and_modifiers()
	_test_uci_export_and_stepwise_load()
	_test_match_config_defaults_and_limits()
	_test_collision_clean_start_and_fen()
	_test_collision_white_in_check()
	_test_collision_black_checkmate_by_knight()
	_test_collision_mutual_knight_check()
	_test_attack_vectors_and_blocking()
	_test_hotseat_state_flow_and_paradox_repair()
	_test_paradox_timeout_awards_black_technical_win()
	_test_game_state_collision_outcomes()
	_test_battle_opening_moves_and_turn_order()
	_test_battle_rejects_moves_that_expose_the_king()
	_test_battle_castling_rules()
	_test_battle_en_passant()
	_test_battle_en_passant_cannot_expose_king()
	_test_battle_promotion_choices()
	_test_battle_stalemate_and_checkmate()
	_test_battle_insufficient_material_and_50_move_rule()
	_test_battle_threefold_repetition()
	_test_battle_clock_and_increment()
	_test_battle_timeout_with_insufficient_material()
	_test_battle_automatic_75_move_and_fivefold_draws()
	_test_battle_king_cannot_move_into_check()
	_test_battle_initial_position_adjudication()
	_test_game_state_accepts_battle_terminal_results()
	_test_profile_progression_and_persistence()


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


func _test_short_and_long_castling() -> void:
	var blocked_engine = SetupEngineScript.new("w", null, 8)
	var blocked_moves: Array[Vector2i] = blocked_engine.get_legal_moves("w_king_e1")
	_expect(not blocked_moves.has(Vector2i(6, 0)), "Short castling is blocked while f1 and g1 are occupied.")
	_expect(not blocked_moves.has(Vector2i(2, 0)), "Long castling is blocked while b1, c1 and d1 are occupied.")

	var short_engine = SetupEngineScript.new("w", null, 8)
	short_engine.board_model.remove_piece("w_bishop_f1")
	short_engine.board_model.remove_piece("w_knight_g1")
	var short_moves: Array[Vector2i] = short_engine.get_legal_moves("w_king_e1")
	_expect(short_moves.has(Vector2i(6, 0)), "Short castling is generated when the king, rook and path are eligible.")
	_expect(short_engine.try_move("w_king_e1", Vector2i(6, 0)), "Short castling commits as a single setup move.")
	_expect(short_engine.board_model.get_piece("w_king_e1").origin_pos == Vector2i(6, 0), "Short castling places the king on g1.")
	_expect(short_engine.board_model.get_piece("w_rook_h1").origin_pos == Vector2i(5, 0), "Short castling places the h1 rook on f1.")
	_expect(short_engine.remaining_moves == 7, "Short castling consumes exactly one tempo.")

	var long_engine = SetupEngineScript.new("w", null, 8)
	long_engine.board_model.remove_piece("w_knight_b1")
	long_engine.board_model.remove_piece("w_bishop_c1")
	long_engine.board_model.remove_piece("w_queen_d1")
	var long_moves: Array[Vector2i] = long_engine.get_legal_moves("w_king_e1")
	_expect(long_moves.has(Vector2i(2, 0)), "Long castling is generated when all squares between king and rook are clear.")
	_expect(long_engine.try_move("w_king_e1", Vector2i(2, 0)), "Long castling commits as a single setup move.")
	_expect(long_engine.board_model.get_piece("w_king_e1").origin_pos == Vector2i(2, 0), "Long castling places the king on c1.")
	_expect(long_engine.board_model.get_piece("w_rook_a1").origin_pos == Vector2i(3, 0), "Long castling places the a1 rook on d1.")


func _test_move_pool_and_undo() -> void:
	var range_engine = SetupEngineScript.new("w", null, 4)
	_expect(range_engine.configure_moves_limit(54), "Setup move pool accepts the 54-move sandbox maximum.")
	_expect(range_engine.moves_limit == 54 and range_engine.remaining_moves == 54, "Configuring the maximum updates both move-pool counters.")
	_expect(not range_engine.configure_moves_limit(3), "Setup move pool rejects limits below four.")

	var engine = SetupEngineScript.new("w", null, 4)
	_expect(engine.moves_limit == 4 and engine.remaining_moves == 4, "SetupEngine initializes the configured move pool.")
	_expect(engine.try_move("w_pawn_a2", Vector2i(0, 2)), "First setup move is committed.")
	_expect(engine.try_move("w_pawn_b2", Vector2i(1, 2)), "Second setup move is committed.")
	_expect(engine.try_move("w_knight_b1", Vector2i(0, 2)) == false, "A move onto an occupied square is rejected.")
	_expect(engine.try_move("w_knight_b1", Vector2i(2, 2)), "Third setup move is committed.")
	_expect(engine.try_move("w_knight_g1", Vector2i(5, 2)), "Fourth setup move is committed.")
	_expect(engine.remaining_moves == 0, "The move pool reaches zero after four committed moves.")
	_expect(engine.get_legal_moves("w_rook_a1").is_empty(), "No legal moves are offered after the pool is exhausted.")
	_expect(not engine.try_move("w_pawn_c2", Vector2i(2, 2)), "Moves are blocked when remaining_moves is zero.")

	_expect(engine.undo_to_step(2), "History can restore the position after the second move.")
	_expect(engine.remaining_moves == 2, "Undo restores the exact remaining move count.")
	_expect(engine.board_model.get_piece("w_pawn_a2").origin_pos == Vector2i(0, 2), "Undo keeps the first move.")
	_expect(engine.board_model.get_piece("w_pawn_b2").origin_pos == Vector2i(1, 2), "Undo keeps the second move.")
	_expect(engine.board_model.get_piece("w_knight_b1").origin_pos == Vector2i(1, 0), "Undo returns later pieces to their earlier squares.")
	_expect(engine.export_moves_uci().size() == 2, "Undo truncates the exported move sequence to the selected step.")


func _test_castling_undo_restores_rights_and_modifiers() -> void:
	var board = BoardModelScript.new(8, 8)
	_expect(board.initialize_side("w"), "Castling undo fixture initializes the white army.")
	var king = board.get_piece("w_king_e1")
	var rook = board.get_piece("w_rook_h1")
	king.modifiers.append("king_test_modifier")
	rook.modifiers.append("rook_test_modifier")
	board.remove_piece("w_bishop_f1")
	board.remove_piece("w_knight_g1")

	var engine = SetupEngineScript.new("w", board, 8)
	_expect(engine.try_move("w_king_e1", Vector2i(6, 0)), "Castling undo fixture performs short castling.")
	_expect(engine.board_model.get_piece("w_king_e1").has_moved, "Castling marks the king as moved.")
	_expect(engine.board_model.get_piece("w_rook_h1").has_moved, "Castling marks the rook as moved.")
	_expect(engine.undo_to_step(0), "Castling can be rolled back to the initial step.")

	var restored_king = engine.board_model.get_piece("w_king_e1")
	var restored_rook = engine.board_model.get_piece("w_rook_h1")
	_expect(restored_king.origin_pos == Vector2i(4, 0), "Undo restores the king's original square.")
	_expect(restored_rook.origin_pos == Vector2i(7, 0), "Undo restores the rook's original square.")
	_expect(not restored_king.has_moved and not restored_rook.has_moved, "Undo restores both castling rights.")
	_expect(restored_king.modifiers.has("king_test_modifier"), "Undo preserves the king's modifiers.")
	_expect(restored_rook.modifiers.has("rook_test_modifier"), "Undo preserves the rook's modifiers.")
	_expect(engine.remaining_moves == engine.moves_limit, "Undo restores the complete move pool.")


func _test_uci_export_and_stepwise_load() -> void:
	var source_engine = SetupEngineScript.new("w", null, 8)
	_expect(source_engine.try_move("w_pawn_e2", Vector2i(4, 3)), "UCI source commits e2e4.")
	_expect(source_engine.try_move("w_knight_b1", Vector2i(2, 2)), "UCI source commits b1c3.")
	var exported: Array[String] = source_engine.export_moves_uci()
	_expect(exported == ["e2e4", "b1c3"], "UCI export returns the committed move sequence in order.")

	var replay_engine = SetupEngineScript.new("w", null, 8)
	_expect(replay_engine.load_from_uci(exported), "UCI loading replays each move through legal-move validation.")
	_expect(replay_engine.board_model.get_piece("w_pawn_e2").origin_pos == Vector2i(4, 3), "UCI replay restores the pawn's final square.")
	_expect(replay_engine.board_model.get_piece("w_knight_b1").origin_pos == Vector2i(2, 2), "UCI replay restores the knight's final square.")
	_expect(replay_engine.remaining_moves == 6, "UCI replay consumes one tempo per move.")
	_expect(replay_engine.export_moves_uci() == exported, "UCI replay rebuilds the exact exported move history.")

	var invalid_sequence: Array[String] = ["e2e5"]
	_expect(not replay_engine.load_from_uci(invalid_sequence), "An illegal UCI move rejects the whole sequence.")
	_expect(replay_engine.board_model.get_piece("w_pawn_e2").origin_pos == Vector2i(4, 1), "Failed UCI loading rolls back to the initial position.")
	_expect(replay_engine.remaining_moves == 8, "Failed UCI loading restores the initial move pool.")


func _test_match_config_defaults_and_limits() -> void:
	var config = MatchConfigScript.new()
	_expect(config.board_width == 8 and config.board_height == 8, "MatchConfig defaults to an 8x8 board.")
	_expect(config.white_moves_limit == 4 and config.black_moves_limit == 4, "Both sides default to the four-move Outpost pool.")
	_expect(not config.is_defender_visible, "MatchConfig defaults to blind setup visibility.")
	_expect(config.win_condition_type == "CHECKMATE", "MatchConfig defaults to the CHECKMATE win condition.")
	_expect(config.set_moves_limit_for("w", 16), "MatchConfig accepts a legal white move limit.")
	_expect(config.get_moves_limit_for("w") == 16, "MatchConfig returns the configured white move limit.")
	_expect(config.get_moves_limit_for("b") == 4, "Changing the white pool does not modify the black pool.")
	_expect(not config.set_moves_limit_for("b", 55), "MatchConfig rejects a move limit above the 54-move sandbox maximum.")
	_expect(not config.set_moves_limit_for("x", 8), "MatchConfig rejects an unknown player color.")


func _test_collision_clean_start_and_fen() -> void:
	var white_setup = SetupEngineScript.new("w")
	var black_setup = SetupEngineScript.new("b")
	var resolver = CollisionResolverScript.new()
	var merged = resolver.merge_setups(white_setup, black_setup)

	_expect(merged != null, "CollisionResolver merges the two standard setup halves.")
	if merged == null:
		return
	_expect(merged.pieces.size() == 32, "Merged standard position contains all 32 chess pieces.")
	_expect(
		resolver.generate_fen(merged) == "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1",
		"Standard opening position exports the exact six-field FEN with KQkq rights."
	)
	_expect(resolver.evaluate_collision(white_setup, black_setup) == CollisionResolverScript.CLEAN_START, "A standard opening position is classified as CLEAN_START.")

	white_setup.board_model.remove_piece("w_pawn_a2")
	white_setup.board_model.get_piece("w_rook_a1").modifiers.append("merged_rook_modifier")
	_expect(
		white_setup.board_model.move_piece("w_rook_a1", Vector2i(0, 1)),
		"Fixture moves the a1 rook after clearing its destination."
	)
	var moved_rook_board = resolver.merge_setups(white_setup, black_setup)
	_expect(moved_rook_board != null, "Position with a moved rook still merges.")
	if moved_rook_board != null:
		_expect(resolver.get_castling_rights(moved_rook_board) == "Kkq", "FEN castling rights omit only the moved a1 rook's queenside right.")
		_expect(moved_rook_board.get_piece("w_rook_a1").has_moved, "Board merge preserves the rook's has_moved flag.")
		_expect(moved_rook_board.get_piece("w_rook_a1").modifiers.has("merged_rook_modifier"), "Board merge preserves piece modifiers.")


func _test_collision_white_in_check() -> void:
	var white_pieces: Array[Dictionary] = [
		{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)}
	]
	var black_pieces: Array[Dictionary] = [
		{"id": "b_king_a8", "type_id": "king", "position": Vector2i(0, 7)},
		{"id": "b_rook_e8", "type_id": "rook", "position": Vector2i(4, 7)}
	]
	var white_setup = _make_fixture_setup("w", white_pieces)
	var black_setup = _make_fixture_setup("b", black_pieces)
	var resolver = CollisionResolverScript.new()
	_expect(
		resolver.evaluate_collision(white_setup, black_setup) == CollisionResolverScript.WHITE_IN_CHECK,
		"An unobstructed black rook attack on the white king is classified as WHITE_IN_CHECK."
	)


func _test_collision_black_checkmate_by_knight() -> void:
	var white_pieces: Array[Dictionary] = [
		{"id": "w_king_a1", "type_id": "king", "position": Vector2i(0, 0)},
		{"id": "w_knight_f4", "type_id": "knight", "position": Vector2i(5, 3)}
	]
	var black_pieces: Array[Dictionary] = [
		{"id": "b_king_e6", "type_id": "king", "position": Vector2i(4, 5)}
	]
	var white_setup = _make_fixture_setup("w", white_pieces)
	var black_setup = _make_fixture_setup("b", black_pieces)
	var resolver = CollisionResolverScript.new()
	_expect(
		resolver.evaluate_collision(white_setup, black_setup) == CollisionResolverScript.BLACK_IN_CHECK_MATE,
		"White knight on f4 attacks the black king on e6 and triggers the opening sniper win."
	)


func _test_collision_mutual_knight_check() -> void:
	var white_pieces: Array[Dictionary] = [
		{"id": "w_king_e3", "type_id": "king", "position": Vector2i(4, 2)},
		{"id": "w_knight_f4", "type_id": "knight", "position": Vector2i(5, 3)}
	]
	var black_pieces: Array[Dictionary] = [
		{"id": "b_king_e6", "type_id": "king", "position": Vector2i(4, 5)},
		{"id": "b_knight_f5", "type_id": "knight", "position": Vector2i(5, 4)}
	]
	var white_setup = _make_fixture_setup("w", white_pieces)
	var black_setup = _make_fixture_setup("b", black_pieces)
	var resolver = CollisionResolverScript.new()
	_expect(
		resolver.evaluate_collision(white_setup, black_setup) == CollisionResolverScript.MUTUAL_CHECK_PARADOX,
		"Knights simultaneously attack the opposing kings and produce MUTUAL_CHECK_PARADOX."
	)


func _test_attack_vectors_and_blocking() -> void:
	var pawn_board = BoardModelScript.new(8, 8)
	_expect(
		pawn_board.add_piece(BoardModelScript.PieceInstance.new("w_king_a1", "king", "w", Vector2i(0, 0))),
		"Pawn attack fixture places the white king."
	)
	_expect(
		pawn_board.add_piece(BoardModelScript.PieceInstance.new("w_pawn_e4", "pawn", "w", Vector2i(4, 3))),
		"Pawn attack fixture places a white pawn on e4."
	)
	_expect(
		pawn_board.add_piece(BoardModelScript.PieceInstance.new("b_king_e5", "king", "b", Vector2i(4, 4))),
		"Pawn attack fixture places a black king directly ahead of the pawn."
	)
	var pawn_battle = BattleEngineScript.new(pawn_board)
	_expect(not pawn_battle.is_king_attacked("b"), "A pawn's forward move vector is not treated as an attack.")
	_expect(
		pawn_board.move_piece("b_king_e5", Vector2i(5, 4)),
		"Move the black king to the pawn's diagonal attack square."
	)
	_expect(pawn_battle.is_king_attacked("b"), "Pawn capture_vectors correctly detect diagonal attacks.")

	var black_pawn_board = BoardModelScript.new(8, 8)
	black_pawn_board.add_piece(BoardModelScript.PieceInstance.new("w_king_e4", "king", "w", Vector2i(4, 3)))
	black_pawn_board.add_piece(BoardModelScript.PieceInstance.new("b_king_a8", "king", "b", Vector2i(0, 7)))
	black_pawn_board.add_piece(BoardModelScript.PieceInstance.new("b_pawn_d5", "pawn", "b", Vector2i(3, 4)))
	var black_pawn_battle = BattleEngineScript.new(black_pawn_board)
	_expect(black_pawn_battle.is_king_attacked("w"), "Black pawn attack vectors are mirrored toward decreasing ranks.")

	var blocked_board = BoardModelScript.new(8, 8)
	blocked_board.add_piece(BoardModelScript.PieceInstance.new("w_king_e1", "king", "w", Vector2i(4, 0)))
	blocked_board.add_piece(BoardModelScript.PieceInstance.new("w_pawn_e4", "pawn", "w", Vector2i(4, 3)))
	blocked_board.add_piece(BoardModelScript.PieceInstance.new("b_king_a8", "king", "b", Vector2i(0, 7)))
	blocked_board.add_piece(BoardModelScript.PieceInstance.new("b_rook_e8", "rook", "b", Vector2i(4, 7)))
	var blocked_battle = BattleEngineScript.new(blocked_board)
	_expect(not blocked_battle.is_king_attacked("w"), "A friendly piece blocks a sliding rook attack on the king.")
	blocked_board.remove_piece("w_pawn_e4")
	_expect(blocked_battle.is_king_attacked("w"), "The rook ray attacks the king after the blocking piece is removed.")


func _make_fixture_setup(piece_color: String, fixtures: Array[Dictionary]) -> SetupEngine:
	var board = BoardModelScript.new(8, 8)
	for fixture in fixtures:
		var piece = BoardModelScript.PieceInstance.new(
			str(fixture["id"]),
			str(fixture["type_id"]),
			piece_color,
			fixture["position"],
			Vector2i.ONE
		)
		piece.has_moved = bool(fixture.get("has_moved", false))
		var modifiers: Variant = fixture.get("modifiers", [])
		if modifiers is Array:
			for modifier in modifiers:
				piece.modifiers.append(str(modifier))
		if not board.add_piece(piece):
			push_error("TestRunner: failed to place collision fixture '%s'." % piece.id)
			return null
	return SetupEngineScript.new(piece_color, board, Constants.MIN_HANDICAP_MOVES)


func _test_hotseat_state_flow_and_paradox_repair() -> void:
	var machine = GameStateMachineScript.new()
	_expect(machine.current_state == GameStateMachineScript.State.STATE_MENU, "GameStateMachine starts in STATE_MENU.")
	_expect(machine.start_match(true), "GameStateMachine starts a Hotseat match.")
	_expect(machine.current_state == GameStateMachineScript.State.STATE_SETUP_PHASE, "Hotseat enters STATE_SETUP_PHASE.")
	_expect(machine.current_setup_color == "w", "Hotseat always starts with White.")
	_expect(not machine.complete_setup_phase("b"), "Black cannot finish setup before White.")
	_expect(machine.complete_setup_phase("w"), "White can complete the first setup handover.")
	_expect(machine.current_state == GameStateMachineScript.State.STATE_SETUP_PHASE, "White-to-Black handover remains in setup phase.")
	_expect(machine.current_setup_color == "b", "The next Hotseat setup belongs to Black.")
	_expect(machine.complete_setup_phase("b"), "Black can complete the second setup.")
	_expect(machine.current_state == GameStateMachineScript.State.STATE_COLLISION_CHECK, "Both setups lead to STATE_COLLISION_CHECK.")

	_expect(machine.complete_collision_check(CollisionResolverScript.MUTUAL_CHECK_PARADOX), "Mutual check enters the paradox resolver.")
	_expect(machine.current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX, "Mutual check enters STATE_RESOLVE_PARADOX.")
	_expect(is_equal_approx(machine.paradox_time_remaining, Constants.PARADOX_BLITZ_SECONDS), "Paradox timer starts at exactly 15 seconds.")
	_expect(machine.current_setup_color == "w", "Paradox repair returns control to White.")
	_expect(not machine.update_paradox_validation(CollisionResolverScript.MUTUAL_CHECK_PARADOX), "Confirm remains locked while both kings are checked.")
	_expect(not machine.confirm_paradox_repair(), "White cannot confirm an unresolved mutual check.")
	_expect(not machine.update_paradox_validation(CollisionResolverScript.WHITE_IN_CHECK), "Confirm remains locked while White's king is still checked.")
	_expect(machine.update_paradox_validation(CollisionResolverScript.CLEAN_START), "Confirm unlocks after White's king is safe.")
	_expect(machine.confirm_paradox_repair(), "White can confirm a validated repair.")
	_expect(machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE, "A clean repair enters STATE_BATTLE_PHASE.")


func _test_paradox_timeout_awards_black_technical_win() -> void:
	var machine = GameStateMachineScript.new()
	machine.start_match(true)
	machine.complete_setup_phase("w")
	machine.complete_setup_phase("b")
	machine.complete_collision_check(CollisionResolverScript.MUTUAL_CHECK_PARADOX)

	machine.tick(14.5)
	_expect(machine.current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX, "White still has time before the blitz deadline.")
	_expect(is_equal_approx(machine.paradox_time_remaining, 0.5), "The paradox countdown decreases by elapsed time.")
	machine.tick(0.5)
	_expect(machine.current_state == GameStateMachineScript.State.STATE_GAME_OVER, "Expiring the paradox timer enters STATE_GAME_OVER.")
	_expect(machine.winner_color == "b", "Black wins when White does not repair the check in time.")
	_expect(machine.game_over_reason == "WHITE_TECHNICAL_LOSS", "Timeout is recorded as a White technical loss.")
	_expect(is_zero_approx(machine.paradox_time_remaining), "The paradox countdown stops at zero.")


func _test_game_state_collision_outcomes() -> void:
	var clean_machine = GameStateMachineScript.new()
	clean_machine.start_match(true)
	clean_machine.complete_setup_phase("w")
	clean_machine.complete_setup_phase("b")
	clean_machine.complete_collision_check(CollisionResolverScript.CLEAN_START)
	_expect(clean_machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE, "CLEAN_START proceeds to the battle state.")

	var white_check_machine = GameStateMachineScript.new()
	white_check_machine.start_match(true)
	white_check_machine.complete_setup_phase("w")
	white_check_machine.complete_setup_phase("b")
	white_check_machine.complete_collision_check(CollisionResolverScript.WHITE_IN_CHECK)
	_expect(white_check_machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE, "WHITE_IN_CHECK starts the battle with White required to answer check.")

	var black_check_machine = GameStateMachineScript.new()
	black_check_machine.start_match(true)
	black_check_machine.complete_setup_phase("w")
	black_check_machine.complete_setup_phase("b")
	black_check_machine.complete_collision_check(CollisionResolverScript.BLACK_IN_CHECK_MATE)
	_expect(black_check_machine.current_state == GameStateMachineScript.State.STATE_GAME_OVER, "BLACK_IN_CHECK_MATE ends the match immediately.")
	_expect(black_check_machine.winner_color == "w", "White wins the opening sniper checkmate.")
	_expect(black_check_machine.game_over_reason == "WHITE_OPENING_MATE", "The opening victory is recorded distinctly.")

	var repaired_mate_machine = GameStateMachineScript.new()
	repaired_mate_machine.start_match(true)
	repaired_mate_machine.complete_setup_phase("w")
	repaired_mate_machine.complete_setup_phase("b")
	repaired_mate_machine.complete_collision_check(CollisionResolverScript.MUTUAL_CHECK_PARADOX)
	_expect(repaired_mate_machine.update_paradox_validation(CollisionResolverScript.BLACK_IN_CHECK_MATE), "A repair that leaves only Black in check unlocks confirmation.")
	_expect(repaired_mate_machine.confirm_paradox_repair(), "White can confirm a safe position that still checks Black.")
	_expect(repaired_mate_machine.current_state == GameStateMachineScript.State.STATE_GAME_OVER, "Black remaining in check after paradox repair ends the match.")
	_expect(repaired_mate_machine.winner_color == "w", "White wins when the corrected position still checks Black.")

	var invalid_machine = GameStateMachineScript.new()
	invalid_machine.start_match(true)
	invalid_machine.complete_setup_phase("w")
	invalid_machine.complete_setup_phase("b")
	_expect(not invalid_machine.complete_collision_check(CollisionResolverScript.INVALID_SETUP), "Invalid collision data is not accepted as a completed result.")
	_expect(invalid_machine.current_state == GameStateMachineScript.State.STATE_COLLISION_CHECK, "Invalid collision data does not advance the state machine.")


func _expect(condition: bool, description: String) -> void:
	if condition:
		_passed += 1
		print("PASS: %s" % description)
	else:
		_failed += 1
		push_error("FAIL: %s" % description)



func _test_battle_opening_moves_and_turn_order() -> void:
	var board = BoardModelScript.new(8, 8)
	_expect(board.initialize_standard_position(), "Battle fixture initializes the standard position.")
	var engine = BattleEngineScript.new(board)
	_expect(engine.get_all_legal_moves("w").size() == 20, "The orthodox initial position has exactly 20 legal White moves.")
	_expect(not engine.try_move("w_pawn_e2", Vector2i(4, 4)), "A pawn cannot move three squares from its starting rank.")
	_expect(engine.try_move("w_pawn_e2", Vector2i(4, 3)), "White can play the legal two-square e-pawn move.")
	_expect(engine.active_color == "b", "A committed White move passes the turn to Black.")
	_expect(engine.halfmove_clock == 0, "A pawn move resets the half-move clock.")
	_expect(is_equal_approx(float(engine.clock_seconds["w"]), 182.0), "The mover receives the two-second increment after the move.")


func _test_battle_rejects_moves_that_expose_the_king() -> void:
	var board = _make_battle_board(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_rook_e2", "type_id": "rook", "position": Vector2i(4, 1)}
		],
		[
			{"id": "b_king_a8", "type_id": "king", "position": Vector2i(0, 7)},
			{"id": "b_rook_e8", "type_id": "rook", "position": Vector2i(4, 7)}
		]
	)
	var engine = BattleEngineScript.new(board)
	var legal_rook_moves: Array[Vector2i] = engine.get_legal_moves("w_rook_e2")
	_expect(not legal_rook_moves.has(Vector2i(3, 1)), "A pinned rook cannot move sideways and expose its king to the e-file rook.")
	_expect(not engine.try_move("w_rook_e2", Vector2i(3, 1)), "The engine rejects a move that leaves the mover's king in check.")
	_expect(not engine.is_king_attacked("w"), "Rejecting the pinned move leaves the White king safe.")


func _test_battle_castling_rules() -> void:
	var castle_board = _make_battle_board(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_rook_h1", "type_id": "rook", "position": Vector2i(7, 0)}
		],
		[{"id": "b_king_a8", "type_id": "king", "position": Vector2i(0, 7)}]
	)
	var castle_engine = BattleEngineScript.new(castle_board)
	_expect(castle_engine.get_legal_moves("w_king_e1").has(Vector2i(6, 0)), "Short castling is legal when the path is clear and safe.")
	_expect(castle_engine.try_move("w_king_e1", Vector2i(6, 0)), "The engine commits short castling as a king move.")
	_expect(castle_board.get_piece_at(Vector2i(6, 0)).type_id == "king", "Castling moves the king to g1.")
	_expect(castle_board.get_piece_at(Vector2i(5, 0)).type_id == "rook", "Castling moves the rook to f1.")
	_expect(castle_board.get_piece_at(Vector2i(5, 0)).has_moved, "Castling marks the rook as moved.")

	var attacked_board = _make_battle_board(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_rook_h1", "type_id": "rook", "position": Vector2i(7, 0)}
		],
		[
			{"id": "b_king_a8", "type_id": "king", "position": Vector2i(0, 7)},
			{"id": "b_rook_f8", "type_id": "rook", "position": Vector2i(5, 7)}
		]
	)
	var attacked_engine = BattleEngineScript.new(attacked_board)
	_expect(not attacked_engine.get_legal_moves("w_king_e1").has(Vector2i(6, 0)), "Castling is forbidden when the king crosses an attacked f1 square.")


func _test_battle_en_passant() -> void:
	var board = BoardModelScript.new(8, 8)
	board.initialize_standard_position()
	var engine = BattleEngineScript.new(board)
	_expect(engine.try_move("w_pawn_e2", Vector2i(4, 3)), "En-passant sequence: White advances e2-e4.")
	_expect(engine.try_move("b_pawn_a7", Vector2i(0, 5)), "En-passant sequence: Black makes a waiting pawn move.")
	_expect(engine.try_move("w_pawn_e2", Vector2i(4, 4)), "En-passant sequence: White advances e4-e5.")
	_expect(engine.try_move("b_pawn_d7", Vector2i(3, 4)), "En-passant sequence: Black advances d7-d5 alongside the White pawn.")
	_expect(engine.get_legal_moves("w_pawn_e2").has(Vector2i(3, 5)), "The adjacent White pawn receives the one-turn en-passant capture.")
	_expect(engine.try_move("w_pawn_e2", Vector2i(3, 5)), "White can capture d5 en passant on d6.")
	_expect(board.get_piece("b_pawn_d7") == null, "En passant removes the bypassed pawn from d5.")
	_expect(board.get_piece("w_pawn_e2").origin_pos == Vector2i(3, 5), "The capturing pawn occupies d6.")


func _test_battle_promotion_choices() -> void:
	var board = _make_battle_board(
		[
			{"id": "w_king_a1", "type_id": "king", "position": Vector2i(0, 0)},
			{"id": "w_pawn_b7", "type_id": "pawn", "position": Vector2i(1, 6), "has_moved": true}
		],
		[{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)}]
	)
	var engine = BattleEngineScript.new(board)
	var promotion_records: Array[Dictionary] = engine.get_legal_move_records("w_pawn_b7")
	var promotion_types: Array[String] = []
	for record in promotion_records:
		if record["to"] == Vector2i(1, 7):
			promotion_types.append(str(record["promotion_type"]))
	_expect(promotion_types.size() == 4, "Legal move records expose all four promotion choices for the destination.")
	_expect(promotion_types.has("queen") and promotion_types.has("rook") and promotion_types.has("bishop") and promotion_types.has("knight"), "Promotion move records include queen, rook, bishop and knight.")
	_expect(not engine.try_move("w_pawn_b7", Vector2i(1, 7)), "Promotion cannot be committed without an explicit piece choice.")
	_expect(engine.try_move("w_pawn_b7", Vector2i(1, 7), "knight"), "The player can promote a pawn to a knight.")
	var promoted = board.get_piece("w_pawn_b7")
	_expect(promoted.type_id == "knight", "Promotion changes the pawn definition to the selected knight.")
	_expect(promoted.origin_pos == Vector2i(1, 7), "The promoted piece remains on the final rank.")


func _test_battle_stalemate_and_checkmate() -> void:
	var stalemate_board = _make_battle_board(
		[
			{"id": "w_king_f7", "type_id": "king", "position": Vector2i(5, 6)},
			{"id": "w_queen_g6", "type_id": "queen", "position": Vector2i(6, 5)}
		],
		[{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)}]
	)
	var stalemate_engine = BattleEngineScript.new(stalemate_board)
	stalemate_engine.active_color = "b"
	_expect(not stalemate_engine.is_king_attacked("b"), "The stalemate fixture leaves the Black king out of check.")
	_expect(stalemate_engine.get_all_legal_moves("b").is_empty(), "The Black king has no legal move in the stalemate fixture.")
	var stalemate_result: Dictionary = stalemate_engine.win_condition_evaluator.evaluate(stalemate_engine, "CHECKMATE")
	_expect(bool(stalemate_result.get("finished", false)), "WinConditionEvaluator ends a stalemated game.")
	_expect(bool(stalemate_result.get("draw", false)), "Stalemate is recorded as a draw.")
	_expect(stalemate_result.get("reason", "") == "STALEMATE", "Stalemate receives its own terminal reason.")

	var mate_board = _make_battle_board(
		[
			{"id": "w_king_f6", "type_id": "king", "position": Vector2i(5, 5)},
			{"id": "w_queen_g7", "type_id": "queen", "position": Vector2i(6, 6)}
		],
		[{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)}]
	)
	var mate_engine = BattleEngineScript.new(mate_board)
	mate_engine.active_color = "b"
	var mate_result: Dictionary = mate_engine.win_condition_evaluator.evaluate(mate_engine, "CHECKMATE")
	_expect(bool(mate_result.get("finished", false)) and not bool(mate_result.get("draw", true)), "WinConditionEvaluator recognizes checkmate.")
	_expect(mate_result.get("winner_color", "") == "w", "The side delivering checkmate is returned as the winner.")


func _test_battle_insufficient_material_and_50_move_rule() -> void:
	var bare_kings = _make_battle_board(
		[{"id": "w_king_a1", "type_id": "king", "position": Vector2i(0, 0)}],
		[{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)}]
	)
	var material_engine = BattleEngineScript.new(bare_kings)
	_expect(material_engine.is_insufficient_material(), "Bare kings are automatically insufficient material.")
	var material_result: Dictionary = material_engine.win_condition_evaluator.evaluate(material_engine, "CHECKMATE")
	_expect(material_result.get("reason", "") == "INSUFFICIENT_MATERIAL", "Insufficient material ends the game as a draw.")

	var fifty_board = BoardModelScript.new(8, 8)
	fifty_board.initialize_standard_position()
	var fifty_engine = BattleEngineScript.new(fifty_board)
	fifty_engine.halfmove_clock = 99
	_expect(fifty_engine.try_move("w_knight_g1", Vector2i(5, 2)), "A quiet knight move completes the hundredth half-move.")
	_expect(fifty_engine.can_claim_fifty_move_draw(), "The 50-move draw claim becomes available after 100 half-moves.")
	_expect(fifty_engine.claim_draw_by_rule(), "A player can claim a draw under the 50-move rule.")
	_expect(fifty_engine.last_result.get("reason", "") == "FIFTY_MOVE_DRAW", "The 50-move claim is recorded distinctly.")


func _test_battle_threefold_repetition() -> void:
	var board = BoardModelScript.new(8, 8)
	board.initialize_standard_position()
	var engine = BattleEngineScript.new(board)
	for cycle in range(3):
		_expect(engine.try_move("w_knight_g1", Vector2i(5, 2)), "Repetition cycle %d: White develops the g1 knight." % (cycle + 1))
		_expect(engine.try_move("b_knight_g8", Vector2i(5, 5)), "Repetition cycle %d: Black develops the g8 knight." % (cycle + 1))
		_expect(engine.try_move("w_knight_g1", Vector2i(6, 0)), "Repetition cycle %d: White returns the knight." % (cycle + 1))
		_expect(engine.try_move("b_knight_g8", Vector2i(6, 7)), "Repetition cycle %d: Black returns the knight." % (cycle + 1))
	_expect(engine.get_current_position_repetition_count() >= 3, "The current position is counted three times.")
	_expect(engine.can_claim_threefold_repetition(), "The threefold repetition draw claim becomes available.")
	_expect(engine.claim_draw_by_rule(), "A player can claim a draw by threefold repetition.")


func _test_battle_clock_and_increment() -> void:
	var board = BoardModelScript.new(8, 8)
	board.initialize_standard_position()
	var engine = BattleEngineScript.new(board)
	_expect(is_equal_approx(float(engine.clock_seconds["w"]), 180.0), "Each player starts with three minutes.")
	_expect(is_equal_approx(float(engine.clock_seconds["b"]), 180.0), "Black also starts with three minutes.")
	_expect(engine.try_move("w_pawn_e2", Vector2i(4, 3)), "White makes a legal move before the clock test.")
	_expect(engine.get_clock_text("w") == "3:02.0", "The 2-second increment is added to White's clock.")
	engine.tick_clock(1.0)
	_expect(is_equal_approx(float(engine.clock_seconds["b"]), 179.0), "Only the side to move loses time.")
	_expect(engine.active_color == "b", "The clock switches to Black after White's move.")
	engine.tick_clock(179.0)
	_expect(engine.is_finished, "A player's clock reaching zero ends the game.")
	_expect(engine.last_result.get("reason", "") == "TIME_FORFEIT", "Flag fall is recorded as a time forfeit.")
	_expect(engine.last_result.get("winner_color", "") == "w", "The opponent with mating material wins on time.")


func _test_battle_timeout_with_insufficient_material() -> void:
	var board = _make_battle_board(
		[{"id": "w_king_a1", "type_id": "king", "position": Vector2i(0, 0)}],
		[{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)}]
	)
	# Bypass the initial dead-position adjudication here to isolate the flag-fall
	# rule itself; in a real match bare kings are already an immediate draw.
	var engine = BattleEngineScript.new(board, "CHECKMATE", 180.0, 2.0, false)
	engine.tick_clock(180.0)
	_expect(engine.is_finished, "The clock expires in the bare-kings timeout fixture.")
	_expect(engine.last_result.get("reason", "") == "TIMEOUT_DRAW", "Flag fall is a draw when the opponent cannot possibly mate.")


func _test_game_state_accepts_battle_terminal_results() -> void:
	var machine = GameStateMachineScript.new()
	machine.start_match(true)
	machine.complete_setup_phase("w")
	machine.complete_setup_phase("b")
	machine.complete_collision_check(CollisionResolverScript.CLEAN_START)
	_expect(machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE, "A clean collision enters the battle state.")
	_expect(not machine.complete_battle({"finished": false}), "The state machine rejects a non-terminal battle result.")
	_expect(machine.complete_battle({"finished": true, "draw": true, "reason": "STALEMATE"}), "The state machine accepts a terminal draw from BattleEngine.")
	_expect(machine.current_state == GameStateMachineScript.State.STATE_GAME_OVER, "A battle draw transitions the match to game over.")
	_expect(machine.game_over_reason == "STALEMATE" and machine.winner_color.is_empty(), "The terminal draw reason is preserved without a winner.")


func _make_battle_board(
	white_fixtures: Array[Dictionary],
	black_fixtures: Array[Dictionary]
) -> BoardModel:
	var board = BoardModelScript.new(8, 8)
	for fixture in white_fixtures:
		var piece = BoardModelScript.PieceInstance.new(
			str(fixture["id"]),
			str(fixture["type_id"]),
			"w",
			fixture["position"],
			Vector2i.ONE
		)
		piece.has_moved = bool(fixture.get("has_moved", false))
		if not board.add_piece(piece):
			push_error("TestRunner: unable to add White battle fixture '%s'." % piece.id)
			return board
	for fixture in black_fixtures:
		var piece = BoardModelScript.PieceInstance.new(
			str(fixture["id"]),
			str(fixture["type_id"]),
			"b",
			fixture["position"],
			Vector2i.ONE
		)
		piece.has_moved = bool(fixture.get("has_moved", false))
		if not board.add_piece(piece):
			push_error("TestRunner: unable to add Black battle fixture '%s'." % piece.id)
			return board
	return board



func _test_battle_automatic_75_move_and_fivefold_draws() -> void:
	var seventy_five_board = BoardModelScript.new(8, 8)
	seventy_five_board.initialize_standard_position()
	var seventy_five_engine = BattleEngineScript.new(seventy_five_board)
	seventy_five_engine.halfmove_clock = 149
	_expect(seventy_five_engine.try_move("w_knight_g1", Vector2i(5, 2)), "The 75-move fixture completes its 150th quiet half-move.")
	_expect(seventy_five_engine.is_finished, "The 75-move rule ends the game automatically.")
	_expect(seventy_five_engine.last_result.get("reason", "") == "SEVENTY_FIVE_MOVE_DRAW", "The automatic 75-move draw has a distinct result code.")

	var repetition_board = BoardModelScript.new(8, 8)
	repetition_board.initialize_standard_position()
	var repetition_engine = BattleEngineScript.new(repetition_board)
	for cycle in range(4):
		if repetition_engine.is_finished:
			break
		_expect(repetition_engine.try_move("w_knight_g1", Vector2i(5, 2)), "Fivefold repetition cycle %d: White knight out." % (cycle + 1))
		_expect(repetition_engine.try_move("b_knight_g8", Vector2i(5, 5)), "Fivefold repetition cycle %d: Black knight out." % (cycle + 1))
		_expect(repetition_engine.try_move("w_knight_g1", Vector2i(6, 0)), "Fivefold repetition cycle %d: White knight back." % (cycle + 1))
		_expect(repetition_engine.try_move("b_knight_g8", Vector2i(6, 7)), "Fivefold repetition cycle %d: Black knight back." % (cycle + 1))
	_expect(repetition_engine.is_finished, "The fifth occurrence of the same position ends the game automatically.")
	_expect(repetition_engine.last_result.get("reason", "") == "FIVEFOLD_REPETITION", "Automatic fivefold repetition has a distinct result code.")


func _test_battle_king_cannot_move_into_check() -> void:
	var board = _make_battle_board(
		[{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)}],
		[
			{"id": "b_king_a8", "type_id": "king", "position": Vector2i(0, 7)},
			{"id": "b_rook_e8", "type_id": "rook", "position": Vector2i(4, 7)}
		]
	)
	var engine = BattleEngineScript.new(board)
	_expect(engine.is_king_attacked("w"), "The fixture begins with White in check from the e-file rook.")
	_expect(not engine.get_legal_moves("w_king_e1").has(Vector2i(4, 1)), "The king cannot step from e1 to the attacked e2 square.")
	_expect(not engine.try_move("w_king_e1", Vector2i(4, 1)), "A king move into an attacked square is rejected.")



func _test_battle_initial_position_adjudication() -> void:
	var opening_mate_board = _make_battle_board(
		[{"id": "w_king_h8", "type_id": "king", "position": Vector2i(7, 7)}],
		[
			{"id": "b_king_f6", "type_id": "king", "position": Vector2i(5, 5)},
			{"id": "b_queen_g7", "type_id": "queen", "position": Vector2i(6, 6)}
		]
	)
	var opening_mate_engine = BattleEngineScript.new(opening_mate_board)
	_expect(opening_mate_engine.is_finished, "BattleEngine evaluates terminal conditions on the merged starting position.")
	_expect(opening_mate_engine.last_result.get("reason", "") == "CHECKMATE", "A White king checkmated at the start is immediately adjudicated.")
	_expect(opening_mate_engine.last_result.get("winner_color", "") == "b", "An opening checkmate awards the win to Black.")

	var opening_stalemate_board = _make_battle_board(
		[{"id": "w_king_h1", "type_id": "king", "position": Vector2i(7, 0)}],
		[
			{"id": "b_king_f2", "type_id": "king", "position": Vector2i(5, 1)},
			{"id": "b_queen_g3", "type_id": "queen", "position": Vector2i(6, 2)}
		]
	)
	var opening_stalemate_engine = BattleEngineScript.new(opening_stalemate_board)
	_expect(opening_stalemate_engine.is_finished, "A starting stalemate is adjudicated before the first move.")
	_expect(opening_stalemate_engine.last_result.get("reason", "") == "STALEMATE", "An opening stalemate is recorded as a draw.")



func _test_battle_en_passant_cannot_expose_king() -> void:
	var board = _make_battle_board(
		[
			{"id": "w_king_h5", "type_id": "king", "position": Vector2i(7, 4)},
			{"id": "w_pawn_g5", "type_id": "pawn", "position": Vector2i(6, 4), "has_moved": true}
		],
		[
			{"id": "b_king_a8", "type_id": "king", "position": Vector2i(0, 7)},
			{"id": "b_rook_a5", "type_id": "rook", "position": Vector2i(0, 4)},
			{"id": "b_pawn_f7", "type_id": "pawn", "position": Vector2i(5, 4), "has_moved": true}
		]
	)
	var engine = BattleEngineScript.new(board)
	engine.en_passant_target = Vector2i(5, 5)
	engine.en_passant_pawn_id = "b_pawn_f7"
	_expect(not engine.is_king_attacked("w"), "The pawns initially shield the White king from the a-file rook's rank attack.")
	_expect(not engine.get_legal_moves("w_pawn_g5").has(Vector2i(5, 5)), "En passant is illegal when removing both pawns would expose the White king.")
	_expect(not engine.try_move("w_pawn_g5", Vector2i(5, 5)), "The engine rejects en passant that reveals a rook attack on the king.")


func _test_profile_progression_and_persistence() -> void:
	var test_path: String = "user://profile_stage12_test.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

	var profile = ProfileManagerScript.new(test_path)
	_expect(
		profile.load_profile()
		and profile.rating == 1000
		and profile.unlocked_max_moves == Constants.MIN_HANDICAP_MOVES,
		"New player profile starts at 1000 Elo and four unlocked moves."
	)

	var initial_progress: Dictionary = profile.get_progress_summary()
	_expect(
		initial_progress["current_plateau_name"] == "Застава"
		and initial_progress["next_plateau_name"] == "Редут"
		and initial_progress["wins_to_next_plateau"] == 4,
		"Profile summary identifies the current and next Golden Plateau."
	)

	_expect(
		profile.calculate_elo_change(1000, 1000, 1.0) == 16
		and profile.calculate_elo_change(1000, 1000, 0.5) == 0
		and profile.calculate_elo_change(1000, 1000, 0.0) == -16,
		"Elo K=32 applies the expected win, draw and loss deltas."
	)

	var eligible_win: Dictionary = profile.record_ranked_match(1000, 1.0, 4)
	_expect(
		eligible_win.get("ok", false)
		and profile.rating == 1016
		and profile.unlocked_max_moves == 5,
		"Qualified win on the current maximum unlocks exactly one move."
	)

	profile.record_ranked_match(2000, 1.0, 4)
	var weak_opponent_win: Dictionary = profile.record_ranked_match(
		profile.rating - 51, 1.0, 5
	)
	_expect(
		weak_opponent_win.get("ok", false)
		and profile.unlocked_max_moves == 5,
		"Non-qualifying limit and opponent rating do not grant progression."
	)

	var reloaded = ProfileManagerScript.new(test_path)
	_expect(
		reloaded.load_profile()
		and reloaded.rating == profile.rating
		and reloaded.unlocked_max_moves == 5
		and reloaded.rated_matches == profile.rated_matches,
		"Rating, handicap unlocks and match statistics survive reload."
	)

	profile.unlocked_max_moves = Constants.MAX_COMPETITIVE_MOVES
	profile.save_profile()
	var capped_win: Dictionary = profile.record_ranked_match(
		profile.rating, 1.0, Constants.MAX_COMPETITIVE_MOVES
	)
	_expect(
		capped_win.get("ok", false)
		and not capped_win.get("unlocked_new_move", true)
		and profile.unlocked_max_moves == Constants.MAX_COMPETITIVE_MOVES,
		"Handicap progression stops at the competitive cap of 36 moves."
	)

	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))

