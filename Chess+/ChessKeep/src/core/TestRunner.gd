extends SceneTree

## Full regression suite for setup, collision, legal chess moves and match-state transitions.
## Run from the project directory:
## godot --headless --path . --script res://src/core/TestRunner.gd

const BoardModelScript = preload("res://src/core/BoardModel.gd")
const SetupEngineScript = preload("res://src/core/SetupEngine.gd")
const MatchConfigScript = preload("res://src/core/MatchConfig.gd")
const BattleEngineScript = preload("res://src/core/BattleEngine.gd")
const CollisionResolverScript = preload("res://src/core/CollisionResolver.gd")
const GameStateMachineScript = preload("res://src/core/GameStateMachine.gd")
const ProfileManagerScript = preload("res://src/storage/ProfileManager.gd")
const WinConditionEvaluatorScript = preload("res://src/core/WinConditionEvaluator.gd")
const ChessAIScript = preload("res://src/ai/ChessAI.gd")
const BotDirectorScript = preload("res://src/ai/BotDirector.gd")
const DeckStorageScript = preload("res://src/storage/DeckStorage.gd")
const SiegeStorageScript = preload("res://src/storage/SiegeStorage.gd")
const TargetProviderScript = preload("res://src/ai/TargetProvider.gd")
const MatchLaunchRequestScript = preload("res://src/core/MatchLaunchRequest.gd")
const ResponsiveLayoutScript = preload("res://src/ui/ResponsiveLayout.gd")
const MatchHistoryViewScript = preload("res://src/ui/MatchHistoryView.gd")
const MatchMoveCoordinatorScript = preload("res://src/application/MatchMoveCoordinator.gd")
const BoardView2DScript = preload("res://src/visual/BoardView2D.gd")
const SoundManagerScript = preload("res://src/visual/SoundManager.gd")
const BoardView3DScript = preload("res://src/visual/BoardView3D.gd")
const BoardContainerScript = preload("res://src/visual/BoardContainer.gd")
const STAGE11_TEST_STORAGE_PATH: String = "user://chess_keep_stage11_test_decks.json"
const STAGE13_TEST_STORAGE_PATH: String = "user://chess_keep_stage13_test_siege.json"

var _passed: int = 0
var _failed: int = 0
var _ai_thread_completed: bool = false
var _ai_thread_move: Dictionary = {}
var _ai_thread_promotion: String = "queen"
var _ai_thread_stats: Dictionary = {}
var _ai_test_elapsed_msec: int = 0


func _script_can_instantiate(script_resource: Script) -> bool:
	return script_resource != null and script_resource.can_instantiate()


func _initialize() -> void:
	var user_args: PackedStringArray = OS.get_cmdline_user_args()
	if user_args.has("--stage20-6-only"):
		call_deferred("_run_stage20_6_tests")
		return
	if user_args.has("--stage20-4-only"):
		call_deferred("_run_stage20_4_tests")
		return
	if user_args.has("--stage20-3-only"):
		call_deferred("_run_stage20_3_tests")
		return
	if user_args.has("--stage19-only"):
		call_deferred("_run_stage19_tests")
		return
	if user_args.has("--stage18-only"):
		call_deferred("_run_stage18_tests")
		return
	if user_args.has("--stage17-only"):
		_test_stage17_visual_contracts()
		call_deferred("_finish_stage17_tests")
		return
	if user_args.has("--stage15-only"):
		_test_stage15_feature_contracts()
		call_deferred("_finish_stage15_tests")
		return
	if user_args.has("--stage14-only"):
		call_deferred("_run_stage14_ui_smoke_test", true)
		return
	if user_args.has("--stage13-only"):
		_test_training_settings_and_asymmetric_bot_setups()
		_test_siege_storage_and_target_provider_contract()
		_test_siege_local_battle_flow()
		call_deferred("_run_stage13_ui_smoke_test", true)
		return
	if user_args.has("--stage12-only"):
		_test_profile_progression_and_persistence()
		call_deferred("_finish_stage12_tests")
		return
	if user_args.has("--stage11-only"):
		_test_deck_storage_roundtrip_and_slots()
		call_deferred("_run_stage11_ui_smoke_test")
		return
	if user_args.has("--stage10-only"):
		_run_stage10_tests()
		call_deferred("_run_stage10_ui_smoke_test")
		return
	_run_all_tests()
	call_deferred("_run_ai_thread_smoke_test")


func _run_stage10_tests() -> void:
	_test_bot_presets_validate_through_setup_engine()
	_test_bot_director_builds_golden_and_intermediate_limits()
	_test_bot_director_recon_counter_selection()
	_test_bot_director_white_paradox_resolution()


func _run_stage11_tests() -> void:
	_test_deck_storage_roundtrip_and_slots()


func _finish_stage13_tests() -> void:
	print("")
	print("Chess Keep Stage 13: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _finish_stage12_tests() -> void:
	print("")
	print("Chess Keep Stage 12: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _finish_stage11_tests() -> void:
	print("")
	print("Chess Keep Stage 11: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _finish_stage10_tests() -> void:
	print("")
	print("Chess Keep Stage 10: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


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
	_test_battle_initial_legal_moves_and_turn_order()
	_test_battle_rejects_self_check()
	_test_battle_en_passant()
	_test_battle_promotion()
	_test_battle_castling_and_attack_validation()
	_test_battle_fools_mate()
	_test_hotseat_setup_to_phase2_mate()
	_test_battle_stalemate_and_insufficient_material()
	_test_variant_win_condition_hook()
	_test_battle_fifty_move_draw()
	_test_battle_threefold_repetition_claim()
	_test_battle_fivefold_repetition_auto_draw()
	_test_battle_repetition_en_passant_key()
	_test_battle_clocks_and_timeout()
	_test_battle_timeout_material_uses_both_sides()
	_test_battle_search_copy_preserves_rule_state()
	_test_chess_ai_rating_profiles_and_custom_material()
	_test_chess_ai_prefers_free_material()
	_test_bot_presets_validate_through_setup_engine()
	_test_bot_director_builds_golden_and_intermediate_limits()
	_test_bot_director_recon_counter_selection()
	_test_bot_director_white_paradox_resolution()
	_test_deck_storage_roundtrip_and_slots()
	_test_battle_state_machine_completion()
	_test_profile_progression_and_persistence()
	_test_training_settings_and_asymmetric_bot_setups()
	_test_siege_storage_and_target_provider_contract()
	_test_siege_local_battle_flow()
	_test_stage15_feature_contracts()
	_test_match_history_view_contracts()
	_test_match_move_coordinator_contracts()


func _finish_stage15_tests() -> void:
	print("")
	print("Chess Keep Stage 15: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _run_stage20_4_tests() -> void:
	_test_match_history_view_contracts()
	_test_match_move_coordinator_contracts()
	await process_frame
	print("")
	print("Chess Keep Stage 20.4: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _run_stage20_6_tests() -> void:
	await _run_ai_match_gameplay_runtime_smoke_test()
	await _run_stage11_ui_smoke_test(false)
	_test_profile_progression_and_persistence()
	_test_stage15_feature_contracts()
	_test_training_settings_and_asymmetric_bot_setups()
	_test_siege_storage_and_target_provider_contract()
	await _run_stage13_ui_smoke_test(false)
	await _run_stage14_ui_smoke_test(false)
	await _test_stage19_board_container_contracts()
	await process_frame
	await process_frame
	print("")
	print("Chess Keep Stage 20.6: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _run_ai_match_gameplay_runtime_smoke_test() -> void:
	var root: Window = get_root()
	if root.has_meta(MatchLaunchRequestScript.ROOT_META_KEY):
		root.remove_meta(MatchLaunchRequestScript.ROOT_META_KEY)
	_set_hotseat_launch_request()

	var match_scene: PackedScene = load("res://src/ui/MatchScreen.tscn") as PackedScene
	_expect(match_scene != null, "Stage 20.6 loads the Hotseat MatchScreen for an end-to-end AI match.")
	if match_scene == null:
		if root.has_meta(MatchLaunchRequestScript.ROOT_META_KEY):
			root.remove_meta(MatchLaunchRequestScript.ROOT_META_KEY)
		return

	var screen = match_scene.instantiate()
	root.add_child(screen)
	await process_frame
	var hotseat_ready: bool = (
		screen.hotseat_mode
		and screen.setup_engine != null
		and screen.game_state_machine.current_state == GameStateMachineScript.State.STATE_SETUP_PHASE
		and screen.board_container.get_2d_view() != null
	)
	_expect(hotseat_ready, "Hotseat opens in editable White Phase 1 with a live 2D board input surface.")
	if not hotseat_ready:
		screen.queue_free()
		await process_frame
		return

	# Exercise an actual Phase 1 board-input path before starting the AI match.
	screen._on_ai_enabled_toggled(true)
	screen._on_ai_rating_changed(600.0)
	var setup_piece = screen.board_model.get_piece("w_knight_b1")
	var setup_destinations: Array[Vector2i] = screen.setup_engine.get_legal_moves("w_knight_b1")
	var setup_move_available: bool = setup_piece != null and not setup_destinations.is_empty()
	_expect(setup_move_available, "The White Phase 1 knight exposes a legal setup move.")
	if setup_move_available:
		var setup_target: Vector2i = setup_destinations[0]
		screen.board_container.get_2d_view().square_clicked.emit(setup_piece.origin_pos)
		var setup_selection_ok: bool = (
			screen.selected_piece_id == "w_knight_b1"
			and screen.selected_moves.has(setup_target)
		)
		_expect(setup_selection_ok, "A 2D board signal selects a Phase 1 piece and exposes its legal destinations.")
		if setup_selection_ok:
			screen.board_container.get_2d_view().square_clicked.emit(setup_target)
		_expect(
			screen.setup_engine.export_moves_uci().size() == 1
			and screen.setup_engine.remaining_moves == screen.setup_engine.moves_limit - 1
			and screen.board_container.get_board_model() == screen.setup_engine.board_model,
			"A 2D board destination commits a setup move and refreshes the shared board state."
		)

	# Use the actual Ready button signal: this builds the opposing setup and runs collision resolution.
	screen.ready_button.pressed.emit()
	await process_frame
	var battle_ready: bool = (
		screen.battle_engine != null
		and screen.game_state_machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE
		and screen.ai_controller != null
		and screen.battle_engine.side_to_move == "w"
	)
	_expect(
		battle_ready,
		"Completing Phase 1 creates the merged Phase 2 battle and connects the AI controller."
	)
	if not battle_ready:
		screen.queue_free()
		await process_frame
		return

	# Select a legal first White move through the 2D renderer and let the real AI worker answer.
	var initial_white_moves: Array[Dictionary] = screen.battle_engine.get_legal_moves_for_color("w")
	var white_move: Dictionary = {}
	for candidate in initial_white_moves:
		if not bool(candidate.get("is_promotion", false)):
			white_move = candidate
			break
	var white_piece_id: String = str(white_move.get("piece_id", ""))
	var white_piece = screen.board_model.get_piece(white_piece_id) if not white_piece_id.is_empty() else null
	var white_target: Vector2i = white_move.get("to", Vector2i(-1, -1))
	var white_move_available: bool = white_piece != null and white_target != Vector2i(-1, -1)
	_expect(white_move_available, "The merged Phase 2 position exposes a legal non-promotion White move.")
	if white_move_available:
		screen.board_container.get_2d_view().square_clicked.emit(white_piece.origin_pos)
		var battle_selection_ok: bool = (
			screen.selected_piece_id == white_piece_id
			and screen.selected_moves.has(white_target)
		)
		_expect(battle_selection_ok, "The 2D board routes Phase 2 piece selection to MatchScreen.")
		if battle_selection_ok:
			screen.board_container.get_2d_view().square_clicked.emit(white_target)
		var human_move_committed: bool = (
			screen.battle_engine.move_history.size() == 1
			and screen.battle_engine.side_to_move == "b"
			and screen._is_ai_turn()
		)
		_expect(human_move_committed, "A 2D destination commits the legal White battle move and hands control to AI.")
		if human_move_committed:
			var ai_started_msec: int = Time.get_ticks_msec()
			while (
				screen.battle_engine.move_history.size() < 2
				and not screen.battle_engine.is_game_over
				and Time.get_ticks_msec() - ai_started_msec < 10000
			):
				await process_frame
		var ai_replied: bool = screen.battle_engine.move_history.size() >= 2
		_expect(
			ai_replied,
			"The live AI worker returns a legal reply through MatchScreen and commits the Black ply."
		)
		if ai_replied:
			var shared_board_ok: bool = (
				screen.active_color == screen.battle_engine.side_to_move
				and screen.board_container.get_board_model() == screen.battle_engine.board_model
				and screen.board_container.get_2d_view().board_model == screen.battle_engine.board_model
				and screen.board_container.get_3d_view().board_model == screen.battle_engine.board_model
			)
			_expect(
				shared_board_ok,
				"After the AI reply, MatchScreen and both 2D/3D renderers reference the authoritative battle board."
			)

			# Switch the live match to 3D, then send another legal move through the 3D renderer signal.
			if not screen.battle_engine.is_game_over:
				screen.board_container.set_view_mode("3d", false)
				await process_frame
				_expect(
					screen.board_container.is_3d_view_active()
					and screen.board_container.get_board_model() == screen.battle_engine.board_model,
					"The live Phase 2 match switches to 3D without replacing its board model."
				)
				var next_white_moves: Array[Dictionary] = screen.battle_engine.get_legal_moves_for_color("w")
				var next_white_move: Dictionary = {}
				for candidate in next_white_moves:
					if not bool(candidate.get("is_promotion", false)):
						next_white_move = candidate
						break
				var next_piece_id: String = str(next_white_move.get("piece_id", ""))
				var next_piece = screen.board_model.get_piece(next_piece_id) if not next_piece_id.is_empty() else null
				var next_target: Vector2i = next_white_move.get("to", Vector2i(-1, -1))
				var next_move_available: bool = (
					not screen.battle_engine.is_game_over
					and next_piece != null
					and next_target != Vector2i(-1, -1)
				)
				_expect(next_move_available, "The post-AI White position exposes another move for 3D input.")
				if next_move_available:
					screen.board_container.get_3d_view().square_clicked.emit(next_piece.origin_pos)
					var next_selection_ok: bool = (
						screen.selected_piece_id == next_piece_id
						and screen.selected_moves.has(next_target)
					)
					_expect(next_selection_ok, "The 3D board routes piece selection to MatchScreen.")
					if next_selection_ok:
						screen.board_container.get_3d_view().square_clicked.emit(next_target)
					var three_d_move_committed: bool = (
						screen.battle_engine.move_history.size() == 3
						and screen.battle_engine.side_to_move == "b"
						and screen._is_ai_turn()
					)
					_expect(
						three_d_move_committed,
						"A 3D destination commits the second human move through the same authoritative BattleEngine."
					)
					if three_d_move_committed:
						var second_ai_started_msec: int = Time.get_ticks_msec()
						while (
							screen.battle_engine.move_history.size() < 4
							and not screen.battle_engine.is_game_over
							and Time.get_ticks_msec() - second_ai_started_msec < 10000
						):
							await process_frame
						_expect(
							screen.battle_engine.move_history.size() >= 4,
							"The AI worker completes the second Black reply after a 3D-originated move."
						)
						screen.board_container.set_view_mode("2d", false)
							await process_frame
							_expect(
								screen.board_container.get_active_view_mode() == "2d"
								and screen.board_container.get_board_model() == screen.battle_engine.board_model,
							"Returning to 2D preserves the same live battle position."
							)

	screen.queue_free()
	await process_frame
	await process_frame
	if root.has_meta(MatchLaunchRequestScript.ROOT_META_KEY):
		root.remove_meta(MatchLaunchRequestScript.ROOT_META_KEY)


func _run_stage20_3_tests() -> void:
	_test_match_launch_request_contracts()
	await _run_standard_launch_smoke_test()
	await _run_ai_ui_smoke_test()
	await _run_stage13_ui_smoke_test(false)
	await process_frame
	_finish_stage20_3_tests()


func _finish_stage20_3_tests() -> void:
	print("")
	print("Chess Keep Stage 20.3: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _run_standard_launch_smoke_test() -> void:
	var root: Window = get_root()
	if root.has_meta(MatchLaunchRequestScript.ROOT_META_KEY):
		root.remove_meta(MatchLaunchRequestScript.ROOT_META_KEY)
	var match_scene: PackedScene = load("res://src/ui/MatchScreen.tscn") as PackedScene
	var standard_screen: Node = match_scene.instantiate() if match_scene != null else null
	if standard_screen != null:
		root.add_child(standard_screen)
	await process_frame
	_expect(
		standard_screen != null
		and standard_screen.launch_request.mode == MatchLaunchRequestScript.Mode.STANDARD
		and not standard_screen.hotseat_mode
		and not standard_screen.training_mode
		and not standard_screen.siege_mode
		and standard_screen.setup_engine != null,
		"MatchScreen defaults to a validated Standard request when opened without an explicit mode request."
	)
	if standard_screen != null:
		standard_screen.queue_free()
	await process_frame


func _test_match_launch_request_contracts() -> void:
	var standard = MatchLaunchRequestScript.new()
	_expect(
		standard.mode == MatchLaunchRequestScript.Mode.STANDARD
		and standard.get_validation_error().is_empty(),
		"Standard launch request has a valid typed default."
	)
	var hotseat = MatchLaunchRequestScript.new()
	hotseat.mode = MatchLaunchRequestScript.Mode.HOTSEAT
	_expect(
		hotseat.get_validation_error().is_empty(),
		"Hotseat launch request validates without optional AI configuration."
	)

	var training = MatchLaunchRequestScript.new()
	var training_error: String = training.configure_training({
		"player_color": "b",
		"player_moves_limit": 20,
		"ai_moves_limit": 16,
		"ai_rating": 2000,
		"scout_mode": true,
		"show_fire_lanes": true
	})
	_expect(
		training_error.is_empty()
		and training.mode == MatchLaunchRequestScript.Mode.TRAINING
		and training.player_color == "b"
		and training.player_moves_limit == 20
		and training.ai_moves_limit == 16
		and training.ai_rating == 2000
		and training.scout_mode
		and training.show_fire_lanes,
		"Training request normalizes its six typed settings and preserves both optional toggles."
	)
	var invalid_training = MatchLaunchRequestScript.new()
	_expect(
		not invalid_training.configure_training({
			"player_color": "w",
			"player_moves_limit": 20,
			"ai_moves_limit": 54,
			"ai_rating": 2000
		}).is_empty(),
		"Training request rejects an AI handicap above the supported 36 moves."
	)

	var target: Dictionary = {
		"source": "local_ai",
		"id": "local-ai-contract-test",
		"moves_limit": 8,
		"rating": 1200,
		"seed": 20261216,
		"archetype": "contract_test",
		"preset_id": "contract_test_v1",
		"name": "Contract test fortress"
	}
	var siege = MatchLaunchRequestScript.new()
	var siege_error: String = siege.configure_siege(target, 4, true)
	target["id"] = "mutated_after_handoff"
	_expect(
		siege_error.is_empty()
		and siege.mode == MatchLaunchRequestScript.Mode.SIEGE
		and siege.player_moves_limit == 4
		and siege.ai_moves_limit == 8
		and siege.ai_rating == 1200
		and siege.scout_mode
		and str(siege.siege_target.get("id", "")) == "local-ai-contract-test",
		"Siege request validates and snapshots the selected AI target before scene change."
	)
	var invalid_siege = MatchLaunchRequestScript.new()
	target["source"] = "online_player"
	_expect(
		not invalid_siege.configure_siege(target, 4, false).is_empty(),
		"Siege request rejects non-local targets in the offline MVP."
	)


func _set_hotseat_launch_request() -> void:
	var request = MatchLaunchRequestScript.new()
	request.mode = MatchLaunchRequestScript.Mode.HOTSEAT
	get_root().set_meta(MatchLaunchRequestScript.ROOT_META_KEY, request)


func _run_stage19_tests() -> void:
	await _test_stage19_board_container_contracts()
	await process_frame
	_finish_stage19_tests()


func _run_stage18_tests() -> void:
	_test_stage18_visual_contracts()
	await process_frame
	_finish_stage18_tests()


func _finish_stage19_tests() -> void:
	print("")
	print("Chess Keep Stage 19: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _finish_stage18_tests() -> void:
	print("")
	print("Chess Keep Stage 18: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _finish_stage17_tests() -> void:
	print("")
	print("Chess Keep Stage 17: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _test_stage17_visual_contracts() -> void:
	_expect(_script_can_instantiate(BoardView3DScript), "BoardView3D GDScript compiles.")
	if not _script_can_instantiate(BoardView3DScript):
		return
	_expect(
		BoardView3DScript.local_to_board_position(Vector3(-3.5, 0.0, 3.5), 8, 8) == Vector2i(0, 0),
		"Stage 17 maps the lower-left 3D board-cell center to a1 coordinates."
	)
	_expect(
		BoardView3DScript.local_to_board_position(Vector3(3.5, 0.0, -3.5), 8, 8) == Vector2i(7, 7),
		"Stage 17 maps the upper-right 3D board-cell center to h8 coordinates."
	)
	_expect(
		BoardView3DScript.local_to_board_position(Vector3(-1.5, 0.0, 3.5), 4, 8) == Vector2i(0, 0),
		"3D coordinate mapping supports rectangular 4×8 boards."
	)
	_expect(
		BoardView3DScript.local_to_board_position(Vector3(4.0, 0.0, 0.0), 8, 8) == Vector2i(-1, -1),
		"3D coordinate mapping rejects points outside the board."
	)
	for piece_type in ["pawn", "rook", "knight", "bishop", "queen", "king"]:
		var profile: Array[Vector2] = BoardView3DScript.get_piece_profile(piece_type)
		var mesh: ArrayMesh = BoardView3DScript.build_lathe_mesh(profile, 12)
		_expect(
			profile.size() >= 2 and mesh != null and mesh.get_surface_count() == 1,
			"Procedural %s profile builds an indexed lathe mesh." % piece_type
		)
	var light_surface: ArrayMesh = BoardView3DScript.build_tile_surface(8, 8, true)
	var dark_surface: ArrayMesh = BoardView3DScript.build_tile_surface(4, 8, false)
	_expect(
		light_surface != null and light_surface.get_surface_count() == 1
		and dark_surface != null and dark_surface.get_surface_count() == 1,
		"Dynamic light/dark tile ArrayMeshes are generated for square and rectangular boards."
	)
	var board_scene: PackedScene = load("res://src/visual/Board3DScene.tscn") as PackedScene
	_expect(board_scene != null, "Board3DScene can be loaded as a reusable PackedScene.")


func _test_stage19_board_container_contracts() -> void:
	_expect(
		_script_can_instantiate(BoardContainerScript) and _script_can_instantiate(BoardView3DScript),
		"Stage 19 controller and both renderer scripts compile."
	)
	if not _script_can_instantiate(BoardContainerScript) or not _script_can_instantiate(BoardView3DScript):
		return
	var profile_path: String = "user://chess_keep_stage19_view_preference.json"
	if FileAccess.file_exists(profile_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path))
	var profile = ProfileManagerScript.new(profile_path)
	_expect(
		profile.load_profile() and profile.get_board_view_mode() == "2d",
		"New profiles default to the 2D renderer."
	)
	_expect(profile.set_board_view_mode("3d"), "A profile can persist the 3D renderer preference.")
	var reloaded_profile = ProfileManagerScript.new(profile_path)
	_expect(
		reloaded_profile.load_profile() and reloaded_profile.get_board_view_mode() == "3d",
		"Renderer preference survives profile reload."
	)
	_expect(
		reloaded_profile.set_board_view_mode("unexpected")
		and reloaded_profile.get_board_view_mode() == "2d",
		"Unknown renderer preference values safely normalize to 2D."
	)
	profile.free()
	reloaded_profile.free()

	var match_scene: PackedScene = load("res://src/ui/MatchScreen.tscn") as PackedScene
	var deck_scene: PackedScene = load("res://src/ui/DeckBuilderView.tscn") as PackedScene
	var match_instance: Node = match_scene.instantiate() if match_scene != null else null
	var deck_instance: Node = deck_scene.instantiate() if deck_scene != null else null
	if match_instance != null:
		root.add_child(match_instance)
	if deck_instance != null:
		root.add_child(deck_instance)
	var match_board_node: Node = (
		match_instance.get_node_or_null("ContentScroll/MarginContainer/MainLayout/BoardContainer")
		if match_instance != null else null
	)
	var deck_board_node: Node = (
		deck_instance.get_node_or_null("ContentScroll/MarginContainer/MainLayout/BoardContainer")
		if deck_instance != null else null
	)
	_expect(
		match_board_node != null and match_board_node.get_script() == BoardContainerScript,
		"MatchScreen embeds BoardContainer.gd directly on its board node."
	)
	_expect(
		deck_board_node != null and deck_board_node.get_script() == BoardContainerScript,
		"DeckBuilderView embeds BoardContainer.gd directly on its board node."
	)
	if match_instance != null:
		match_instance.queue_free()
	if deck_instance != null:
		deck_instance.queue_free()
	await process_frame

	var board_container = BoardContainerScript.new()
	root.add_child(board_container)
	var board = BoardModelScript.new(8, 8)
	_expect(board.initialize_standard_position(), "Stage 19 creates a standard board fixture.")
	board_container.set_board_state(board, "w", false, "", [])
	_expect(
		board_container.get_2d_view() != null
		and board_container.get_3d_view() != null
		and board_container.get_2d_view().board_model == board
		and board_container.get_3d_view().board_model == board,
		"Both renderers receive the same BoardModel through the shared container."
	)
	var camera: Camera3D = board_container.get_3d_view().get_node("Camera3D") as Camera3D
	_expect(
		camera != null and camera.position.length() > 0.1,
		"BoardView3D fits its camera when the first model arrives after _ready()."
	)
	board_container.set_view_mode("3d", false)
	_expect(
		board_container.is_3d_view_active()
		and not board_container.get_2d_view().visible
		and board_container.get_node("BoardSurface/Board3DViewport").visible,
		"Switching to 3D changes only presentation visibility."
	)
	board_container.set_view_mode("2d", false)
	_expect(
		board_container.get_active_view_mode() == "2d"
		and board_container.get_board_model() == board
		and board_container.get_2d_view().visible,
		"Switching back to 2D preserves the same board state."
	)
	_expect(
		str(ProjectSettings.get_setting("autoload/EventBus", "")).is_empty()
		and root.get_node_or_null("EventBus") == null,
		"Board presentation no longer depends on a global EventBus autoload."
	)
	var animation_piece = board.get_piece_at(Vector2i(0, 1))
	var animation_moves: Array[Dictionary] = []
	if animation_piece != null:
		animation_moves.append({
			"id": str(animation_piece.id),
			"from": Vector2i(0, 1),
			"to": Vector2i(0, 2)
		})
	board_container.animate_piece_moves(animation_moves)
	await process_frame
	_expect(
		animation_piece != null
		and board_container.get_2d_view()._animated_moves.size() == 1
		and board_container.get_3d_view()._piece_animation_tween != null,
		"BoardContainer forwards one deferred move batch directly to both renderers."
	)
	board_container.get_3d_view().reset_camera()
	_expect(
		board_container.get_3d_view().get_node_or_null("Camera3D") != null,
		"3D camera reset is available through the shared controller."
	)
	board_container.queue_free()
	await process_frame
	await process_frame
	if FileAccess.file_exists(profile_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(profile_path))


func _test_stage18_visual_contracts() -> void:
	_expect(_script_can_instantiate(BoardView3DScript), "BoardView3D GDScript compiles for Stage 18.")
	if not _script_can_instantiate(BoardView3DScript):
		return
	var board_shader: Shader = load("res://src/visual/shaders/board_marble.gdshader") as Shader
	var piece_shader: Shader = load("res://src/visual/shaders/piece_material.gdshader") as Shader
	var fog_shader: Shader = load("res://src/visual/shaders/fog_of_war_3d.gdshader") as Shader
	_expect(
		board_shader != null and piece_shader != null and fog_shader != null,
		"Stage 18 shader library loads all three spatial shaders."
	)
	_expect(
		is_equal_approx(BoardView3DScript.get_enemy_half_center_z(8, "w"), -2.0)
		and is_equal_approx(BoardView3DScript.get_enemy_half_center_z(8, "b"), 2.0),
		"3D fog placement mirrors the opposing half for White and Black."
	)
	var arc_start := Vector3(-1.0, 0.025, 0.0)
	var arc_finish := Vector3(1.0, 0.025, -2.0)
	var arc_midpoint: Vector3 = BoardView3DScript.get_piece_arc_position(arc_start, arc_finish, 0.5, 0.6)
	_expect(
		arc_start.is_equal_approx(BoardView3DScript.get_piece_arc_position(arc_start, arc_finish, 0.0, 0.6))
		and arc_finish.is_equal_approx(BoardView3DScript.get_piece_arc_position(arc_start, arc_finish, 1.0, 0.6))
		and arc_midpoint.y > arc_start.y + 0.55,
		"Piece arc interpolation preserves endpoints and lifts its midpoint."
	)

	var board_view = BoardView3DScript.new()
	root.add_child(board_view)
	var model = BoardModelScript.new(8, 8)
	_expect(model.initialize_standard_position(), "Stage 18 scene fixture initializes a standard board.")
	board_view.set_board_state(model, "w", false, "", [])
	var light_tiles := board_view.get_node_or_null("BoardGeometry/LightTiles") as MeshInstance3D
	var fog_overlay := board_view.get_node_or_null("BoardGeometry/FogOfWar") as MeshInstance3D
	_expect(
		light_tiles != null and light_tiles.material_override is ShaderMaterial,
		"Board cells use the procedural marble ShaderMaterial."
	)
	_expect(
		fog_overlay != null and board_view.is_fog_overlay_visible()
		and is_zero_approx(board_view.get_fog_dissolve_progress()),
		"Enemy-half fog appears at full opacity before the merge."
	)
	board_view.set_board_state(model, "w", true, "", [])
	_expect(
		board_view.is_fog_overlay_visible(),
		"Changing defender visibility starts the animated fog reveal."
	)
	board_view.queue_free()


func _test_stage15_feature_contracts() -> void:
	var board = BoardModelScript.new(8, 8)
	_expect(board.initialize_standard_position(), "Stage 15 fixture initializes the board model.")
	if not board.is_inside(Vector2i(0, 0)):
		return
	var board_view = BoardView2DScript.new()
	board_view.set_board_state(board, "w", true, "", [])
	_expect(
		board_view.add_tactical_annotation(Vector2i(1, 2), Vector2i(4, 5)),
		"BoardView2D accepts a valid tactical arrow without changing board state."
	)
	_expect(
		board_view.get_tactical_annotations().size() == 1
		and board_view.get_tactical_annotations()[0].get("kind") == "arrow",
		"Arrow annotations are stored as presentation-only overlay data."
	)
	_expect(
		not board_view.add_tactical_annotation(Vector2i(8, 0), Vector2i(4, 5))
		and board_view.get_tactical_annotations().size() == 1,
		"Out-of-bounds tactical annotations are rejected."
	)
	board_view.set_annotation_mode(true)
	board_view.handle_annotation_tap(Vector2i(2, 2))
	_expect(
		board_view.handle_annotation_tap(Vector2i(5, 5))
		and board_view.get_tactical_annotations().size() == 2,
		"Touch annotation mode turns two square taps into an arrow."
	)
	board_view.handle_annotation_tap(Vector2i(3, 3))
	board_view.handle_annotation_tap(Vector2i(3, 3))
	_expect(
		board_view.get_tactical_annotations().size() == 3
		and board_view.get_tactical_annotations()[2].get("kind") == "circle",
		"Touching the same square twice creates a circular highlight."
	)
	board_view.clear_tactical_annotations()
	_expect(board_view.get_tactical_annotations().is_empty(), "A normal board click can clear all tactical annotations.")
	var sound_manager = SoundManagerScript.new()
	sound_manager.set_enabled(false)
	_expect(not sound_manager.enabled, "SoundManager can mute procedural audio.")
	_expect(sound_manager.toggle_enabled(), "SoundManager can restore procedural audio.")
	sound_manager.free()
	board_view.free()


func _test_training_settings_and_asymmetric_bot_setups() -> void:
	var training_request = MatchLaunchRequestScript.new()
	var training_error: String = training_request.configure_training({
		"player_color": "w",
		"player_moves_limit": 20,
		"ai_moves_limit": 16,
		"ai_rating": 2000,
		"scout_mode": true,
		"show_fire_lanes": true
	})
	_expect(
		training_error.is_empty()
		and training_request.mode == MatchLaunchRequestScript.Mode.TRAINING
		and training_request.player_moves_limit == 20
		and training_request.ai_moves_limit == 16
		and training_request.ai_rating == 2000,
		"Training configuration accepts the documented 20-vs-16 scout scenario."
	)
	var invalid_training_request = MatchLaunchRequestScript.new()
	_expect(
		not invalid_training_request.configure_training({
			"player_color": "b",
			"player_moves_limit": 20,
			"ai_moves_limit": 54,
			"ai_rating": 2000
		}).is_empty(),
		"Training rejects an AI handicap above 36."
	)

	var director = BotDirectorScript.new()
	var white_bot: Dictionary = director.build_setup("w", 16, false, null, 13013)
	var black_bot: Dictionary = director.build_setup("b", 16, false, null, 13014)
	_expect(
		bool(white_bot.get("ok", false))
		and bool(black_bot.get("ok", false))
		and white_bot["setup"].export_moves_uci().size() == 16
		and black_bot["setup"].export_moves_uci().size() == 16,
		"BotDirector can prepare either AI color at the configured training limit."
	)
	if not bool(white_bot.get("ok", false)) or not bool(black_bot.get("ok", false)):
		return

	var white_player_board = BoardModelScript.new()
	var black_player_board = BoardModelScript.new()
	_expect(
		white_player_board.initialize_side("w")
		and black_player_board.initialize_side("b"),
		"Training can initialize a player's half independently of the AI fortress."
	)
	for piece in black_bot["setup"].board_model.get_pieces_for_color("b"):
		var copy = BoardModelScript.PieceInstance.new(
			piece.id, piece.type_id, piece.color, piece.origin_pos, piece.size
		)
		copy.has_moved = piece.has_moved
		copy.modifiers = piece.modifiers.duplicate()
		white_player_board.add_piece(copy)
	for piece in white_bot["setup"].board_model.get_pieces_for_color("w"):
		var black_view_copy = BoardModelScript.PieceInstance.new(
			piece.id, piece.type_id, piece.color, piece.origin_pos, piece.size
		)
		black_view_copy.has_moved = piece.has_moved
		black_view_copy.modifiers = piece.modifiers.duplicate()
		black_player_board.add_piece(black_view_copy)
	var white_training_engine = SetupEngineScript.new("w", white_player_board, 20)
	var black_training_engine = SetupEngineScript.new("b", black_player_board, 20)
	_expect(
		white_training_engine.board_model.get_pieces_for_color("b").size() == 16
		and black_training_engine.board_model.get_pieces_for_color("w").size() == 16
		and not white_training_engine.get_legal_moves("w_knight_b1").is_empty()
		and not black_training_engine.get_legal_moves("b_knight_b8").is_empty(),
		"Scout visibility can include an opponent setup without corrupting own-side move generation."
	)


func _test_siege_storage_and_target_provider_contract() -> void:
	if FileAccess.file_exists(STAGE13_TEST_STORAGE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STAGE13_TEST_STORAGE_PATH))
	var storage = SiegeStorageScript.new(STAGE13_TEST_STORAGE_PATH)
	var fortress: Dictionary = {
		"name": "Проверочная крепость",
		"color": "b",
		"moves_limit": 4,
		"moves_sequence": []
	}
	_expect(storage.assign_active_fortress(4, fortress), "A valid Black setup can be assigned to its handicap slot.")
	var saved: Dictionary = storage.get_active_fortress(4)
	_expect(
		saved.get("name", "") == "Проверочная крепость"
		and saved.get("color", "") == "b"
		and saved.get("moves_limit", 0) == 4,
		"Active fortress assignments persist in the local siege store."
	)
	_expect(
		not storage.assign_active_fortress(5, fortress)
		and not storage.assign_active_fortress(4, {
			"name": "Повреждённая",
			"color": "b",
			"moves_limit": 4,
			"moves_sequence": ["a1a1"]
		}),
		"Siege storage rejects mismatched limits and illegal setup sequences."
	)

	var local_entry: Dictionary = {
		"source": "local_ai",
		"target_id": "local-bot",
		"target_name": "AI-крепость",
		"score": 1.0,
		"result": "ПОБЕДА"
	}
	_expect(
		storage.record_raid_result(local_entry)
		and storage.get_chronicle().size() == 1
		and storage.get_chronicle()[0].get("source", "") == "local_ai",
		"An explicitly local AI raid can be recorded without pretending it was server-verified."
	)
	_expect(
		not storage.record_raid_result({
			"target_id": "unverified",
			"score": 1.0,
			"verified_online": false
		}),
		"Raid results without the local_ai source or server verification are rejected."
	)
	var appended_all: bool = true
	for index in range(21):
		if not storage.record_raid_result({
			"source": "local_ai",
			"target_id": "archive-%d" % index,
			"score": 0.5,
			"result": "НИЧЬЯ"
		}):
			appended_all = false
	var history: Array[Dictionary] = storage.get_chronicle()
	_expect(appended_all, "Valid local raid results are accepted by the chronicle.")
	_expect(
		history.size() == 20
		and str(history[0].get("target_id", "")) == "archive-1"
		and str(history[19].get("target_id", "")) == "archive-20",
		"Local raid chronicle keeps only the most recent 20 results."
	)
	var reloaded = SiegeStorageScript.new(STAGE13_TEST_STORAGE_PATH)
	_expect(
		reloaded.get_chronicle().size() == 20
		and str(reloaded.get_chronicle()[19].get("source", "")) == "local_ai"
		and reloaded.get_active_fortress(4).get("name", "") == "Проверочная крепость",
		"AI raid history and personal fortress assignments persist after reload."
	)

	var provider = TargetProviderScript.new()
	var result: Dictionary = provider.fetch_targets(1000, 4)
	var targets: Array = result.get("targets", [])
	_expect(
		bool(result.get("ok", false))
		and str(result.get("source", "")) == "local_ai"
		and targets.size() == 3,
		"TargetProvider generates exactly three offline AI targets."
	)
	if targets.size() == 3:
		var director = BotDirectorScript.new()
		var archetypes: Dictionary = {}
		var limits: Dictionary = {}
		var all_presets_rebuild: bool = true
		for target in targets:
			var archetype: String = str(target.get("archetype", ""))
			var limit: int = int(target.get("moves_limit", 0))
			archetypes[archetype] = true
			limits[str(limit)] = true
			var rebuilt: Dictionary = director.build_setup(
				"b",
				limit,
				false,
				null,
				int(target.get("seed", -1))
			)
			if (
				not bool(rebuilt.get("ok", false))
				or str(rebuilt.get("archetype", "")) != archetype
				or str(rebuilt.get("preset_id", "")) != str(target.get("preset_id", ""))
				or rebuilt.get("setup").export_moves_uci().size() != limit
			):
				all_presets_rebuild = false
		_expect(
			archetypes.size() == 3 and limits.size() == 3,
			"AI target cards have three different archetypes and handicap levels."
		)
		_expect(
			all_presets_rebuild,
			"Each advertised target reconstructs the same legal Black fortress from its local seed."
		)

	reloaded = null
	storage = null
	DirAccess.remove_absolute(ProjectSettings.globalize_path(STAGE13_TEST_STORAGE_PATH))


func _test_siege_local_battle_flow() -> void:
	var provider = TargetProviderScript.new()
	var targets_result: Dictionary = provider.fetch_targets(1000, 4)
	if not bool(targets_result.get("ok", false)) or targets_result.get("targets", []).is_empty():
		_expect(false, "Local AI raid flow requires a generated target.")
		return

	var target: Dictionary = targets_result["targets"][0]
	var director = BotDirectorScript.new()
	var black_result: Dictionary = director.build_setup(
		"b",
		int(target["moves_limit"]),
		false,
		null,
		int(target["seed"])
	)
	_expect(bool(black_result.get("ok", false)), "The selected AI fortress can be rebuilt for the raid.")
	if not bool(black_result.get("ok", false)):
		return

	var white_setup = SetupEngineScript.new("w")
	var resolver = CollisionResolverScript.new()
	var opening: String = resolver.evaluate_collision(white_setup, black_result["setup"])
	_expect(
		opening == CollisionResolverScript.CLEAN_START
		or opening == CollisionResolverScript.WHITE_IN_CHECK,
		"Generated target creates a playable opening instead of an invalid or forced-paradox setup."
	)
	if (
		opening != CollisionResolverScript.CLEAN_START
		and opening != CollisionResolverScript.WHITE_IN_CHECK
	):
		return

	var engine = BattleEngineScript.new(resolver.last_merged_board)
	_expect(not engine.is_game_over, "The local AI fortress reaches a playable Phase 2 match.")
	if engine.is_game_over:
		return

	var selected_piece_id: String = ""
	var selected_target: Vector2i = Vector2i(-1, -1)
	for piece in engine.board_model.get_pieces_for_color("w"):
		var legal_destinations: Array[Vector2i] = engine.get_legal_destinations(piece.id)
		if not legal_destinations.is_empty():
			selected_piece_id = piece.id
			selected_target = legal_destinations[0]
			break
	_expect(
		not selected_piece_id.is_empty(),
		"The human attacker has at least one legal White response."
	)
	if selected_piece_id.is_empty():
		return
	_expect(
		engine.try_move(selected_piece_id, selected_target),
		"The human attacker completes a legal White move against the AI fortress."
	)
	if engine.is_game_over:
		return

	var ai = ChessAIScript.new()
	var decision: Dictionary = ai.find_best_move(engine, int(target.get("rating", 1000)))
	var ai_move: Dictionary = decision.get("move", {})
	_expect(
		not ai_move.is_empty()
		and engine.side_to_move == "b",
		"ChessAI returns a Black defensive move at the selected target rating."
	)
	if not ai_move.is_empty():
		_expect(
			engine.try_move(
				str(ai_move.get("piece_id", "")),
				ai_move.get("to", Vector2i(-1, -1)),
				str(decision.get("promotion_type", "queen"))
			),
			"The selected ChessAI defensive move is accepted by the live BattleEngine."
		)
	ai = null
	engine = null
	resolver = null
	black_result = {}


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


func _test_match_history_view_contracts() -> void:
	var container := VBoxContainer.new()
	get_root().add_child(container)
	var history_view = MatchHistoryViewScript.new()
	var selected_steps: Array[int] = []
	var on_step_selected := func(step_index: int) -> void:
		selected_steps.append(step_index)
	var setup_moves: Array[String] = ["e2e4", "g8f6"]
	history_view.render_setup_history(container, setup_moves, on_step_selected)
	_expect(
		container.get_child_count() == 3
		and container.get_child(0) is Button
		and (container.get_child(0) as Button).text == "Начальная позиция"
		and (container.get_child(1) as Button).text == "01. e2 → e4"
		and (container.get_child(2) as Button).text == "02. g8 → f6",
		"Stage 20.4 setup history renders the initial position and formatted move buttons."
	)
	(container.get_child(1) as Button).pressed.emit()
	_expect(
		selected_steps == [1],
		"Stage 20.4 setup history delegates undo selection through its narrow callback."
	)
	var battle_history: Array[Dictionary] = [
		{"uci": "e2e4", "fullmove_number": 1, "color": "w", "promotion": ""},
		{"uci": "e7e8", "fullmove_number": 1, "color": "b", "promotion": "queen"}
	]
	history_view.render_battle_history(container, battle_history)
	_expect(
		container.get_child_count() == 3
		and (container.get_child(0) as Label).text == "Начальная позиция"
		and (container.get_child(1) as Label).text == "1. e2e4"
		and (container.get_child(2) as Label).text == "1.… e7e8 = queen",
		"Stage 20.4 battle history preserves move numbering, side marker and promotion text."
	)
	history_view.render_setup_history(container, ["bad"], on_step_selected)
	_expect(
		container.get_child_count() == 2
		and (container.get_child(1) as Button).text == "01. bad",
		"Stage 20.4 history preserves unrecognized move text instead of silently dropping it."
	)
	history_view.clear(container)
	_expect(container.get_child_count() == 0, "Stage 20.4 history view clears prior rows before rendering a new state.")
	container.queue_free()


func _test_match_move_coordinator_contracts() -> void:
	var board := BoardModelScript.new(8, 8)
	_expect(board.initialize_standard_position(), "Stage 20.4.2 fixture initializes a standard board.")
	var engine := BattleEngineScript.new(board)
	var coordinator = MatchMoveCoordinatorScript.new()
	var before_positions: Dictionary = coordinator.capture_positions(board)
	_expect(
		before_positions.size() == board.pieces.size()
		and before_positions.has("w_pawn_e2"),
		"MatchMoveCoordinator captures a transient snapshot without replacing the authoritative BoardModel."
	)

	var result: BattleMoveResult = coordinator.commit_battle_move(
		engine,
		"w_pawn_e2",
		Vector2i(4, 3),
		"queen"
	)
	_expect(
		result.accepted
		and engine.side_to_move == "b"
		and engine.move_history.size() == 1,
		"MatchMoveCoordinator commits a legal move through BattleEngine and leaves turn/history ownership there."
	)
	_expect(
		result.animated_moves.size() == 1
		and result.animated_moves[0]["id"] == "w_pawn_e2"
		and result.animated_moves[0]["from"] == Vector2i(4, 1)
		and result.animated_moves[0]["to"] == Vector2i(4, 3),
		"MatchMoveCoordinator returns the exact before/after delta needed by the renderer."
	)

	var rejected_board := BoardModelScript.new(8, 8)
	_expect(rejected_board.initialize_standard_position(), "Rejected-move fixture initializes a standard board.")
	var rejected_engine := BattleEngineScript.new(rejected_board)
	var rejected := coordinator.commit_battle_move(
		rejected_engine,
		"b_pawn_e7",
		Vector2i(4, 4),
		"queen"
	)
	_expect(
		not rejected.accepted
		and rejected_engine.side_to_move == "w"
		and rejected_engine.move_history.is_empty()
		and rejected_engine.board_model.get_piece("b_pawn_e7").origin_pos == Vector2i(4, 6),
		"Rejected commands leave the live battle position, turn and history unchanged."
	)


func _test_battle_initial_legal_moves_and_turn_order() -> void:
	var board = BoardModelScript.new(8, 8)
	_expect(board.initialize_standard_position(), "Stage 8 fixture initializes a standard chess position.")
	var engine = BattleEngineScript.new(board)
	_expect(not engine.is_game_over, "A standard opening is not a terminal position.")
	_expect(engine.side_to_move == "w", "Phase 2 begins with White to move.")
	_expect(engine.get_legal_moves().size() == 20, "The standard starting position has exactly 20 legal moves.")
	_expect(engine.get_legal_destinations("w_pawn_e2").has(Vector2i(4, 3)), "White e-pawn receives e4 as a legal double-step.")
	_expect(not engine.try_move("b_pawn_e7", Vector2i(4, 4)), "Black cannot move before White in the opening.")
	_expect(engine.try_move("w_pawn_e2", Vector2i(4, 3)), "White can commit e2-e4.")
	_expect(engine.side_to_move == "b", "A committed White move hands the turn to Black.")
	_expect(engine.en_passant_target == Vector2i(4, 2), "A double pawn move records the intermediate en-passant square.")


func _test_battle_rejects_self_check() -> void:
	var board = _make_battle_fixture(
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
	_expect(not engine.is_king_attacked("w"), "A rook pin fixture starts with White's king safe.")
	_expect(
		not engine.get_legal_destinations("w_rook_e2").has(Vector2i(5, 1)),
		"A pinned rook cannot move sideways and expose its king."
	)
	_expect(
		not engine.try_move("w_rook_e2", Vector2i(5, 1)),
		"The engine rejects a move that leaves the moving king in check."
	)


func _test_battle_en_passant() -> void:
	var board = _make_battle_fixture(
		[
			{"id": "w_king_a1", "type_id": "king", "position": Vector2i(0, 0)},
			{"id": "w_pawn_e5", "type_id": "pawn", "position": Vector2i(4, 4), "has_moved": true}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)},
			{"id": "b_pawn_d5", "type_id": "pawn", "position": Vector2i(3, 4), "has_moved": true}
		]
	)
	var engine = BattleEngineScript.new(board)
	engine.en_passant_target = Vector2i(3, 5)
	var legal_moves: Array[Dictionary] = engine.get_legal_moves_for_piece("w_pawn_e5")
	var found_en_passant: bool = false
	for move in legal_moves:
		if bool(move.get("is_en_passant", false)) and move["to"] == Vector2i(3, 5):
			found_en_passant = true
	_expect(found_en_passant, "A pawn may capture en passant on the immediately recorded target square.")
	_expect(engine.try_move("w_pawn_e5", Vector2i(3, 5)), "En-passant capture commits as a normal legal move.")
	_expect(board.get_piece("b_pawn_d5") == null, "En-passant removes the captured pawn from the adjacent square.")
	_expect(board.get_piece_at(Vector2i(3, 5)).id == "w_pawn_e5", "The capturing pawn occupies the en-passant target square.")
	_expect(engine.en_passant_target == Vector2i(-1, -1), "En-passant rights expire after the reply move.")


func _test_battle_promotion() -> void:
	var board = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_pawn_a7", "type_id": "pawn", "position": Vector2i(0, 6), "has_moved": true}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)}
		]
	)
	var engine = BattleEngineScript.new(board)
	_expect(engine.try_move("w_pawn_a7", Vector2i(0, 7), "queen"), "A pawn reaching the final rank can promote to a queen.")
	var promoted_piece = board.get_piece_at(Vector2i(0, 7))
	_expect(promoted_piece != null and promoted_piece.type_id == "queen", "Promotion replaces the pawn with the selected piece.")
	_expect(engine.move_history.size() == 1, "Promotion is recorded in move history.")
	_expect(str(engine.move_history[0].get("promotion", "")) == "queen", "Move history records the chosen promotion type.")
	_expect(str(engine.move_history[0].get("uci", "")).ends_with("q"), "Queen promotion is encoded in the UCI move suffix.")

	var knight_board = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_pawn_h7", "type_id": "pawn", "position": Vector2i(7, 6), "has_moved": true}
		],
		[
			{"id": "b_king_a8", "type_id": "king", "position": Vector2i(0, 7)}
		]
	)
	var knight_engine = BattleEngineScript.new(knight_board)
	_expect(knight_engine.try_move("w_pawn_h7", Vector2i(7, 7), "knight"), "Underpromotion to a knight is legal.")
	_expect(
		str(knight_engine.move_history[0].get("uci", "")).ends_with("n"),
		"Knight promotion uses the standard UCI n suffix."
	)


func _test_battle_castling_and_attack_validation() -> void:
	var safe_board = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_rook_h1", "type_id": "rook", "position": Vector2i(7, 0)}
		],
		[
			{"id": "b_king_a8", "type_id": "king", "position": Vector2i(0, 7)}
		]
	)
	var safe_engine = BattleEngineScript.new(safe_board)
	_expect(
		safe_engine.get_legal_destinations("w_king_e1").has(Vector2i(6, 0)),
		"Short castling is legal when the king, rook and transit squares satisfy the rules."
	)
	_expect(safe_engine.try_move("w_king_e1", Vector2i(6, 0)), "Short castling commits as a single king move.")
	_expect(safe_board.get_piece_at(Vector2i(6, 0)).id == "w_king_e1", "Castling places the king on g1.")
	_expect(safe_board.get_piece_at(Vector2i(5, 0)).id == "w_rook_h1", "Castling moves the rook from h1 to f1.")

	var attacked_board = _make_battle_fixture(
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
	_expect(
		not attacked_engine.get_legal_destinations("w_king_e1").has(Vector2i(6, 0)),
		"Castling is forbidden when a square the king crosses is attacked."
	)

	var long_castle_board = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_rook_a1", "type_id": "rook", "position": Vector2i(0, 0)}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)}
		]
	)
	var long_castle_engine = BattleEngineScript.new(long_castle_board)
	_expect(
		long_castle_engine.try_move("w_king_e1", Vector2i(2, 0)),
		"Long castling is legal when the b-, c- and d-file path is clear."
	)
	_expect(long_castle_board.get_piece_at(Vector2i(2, 0)).id == "w_king_e1", "Long castling places the king on c1.")
	_expect(long_castle_board.get_piece_at(Vector2i(3, 0)).id == "w_rook_a1", "Long castling moves the rook from a1 to d1.")


func _test_battle_fools_mate() -> void:
	var board = BoardModelScript.new(8, 8)
	board.initialize_standard_position()
	var engine = BattleEngineScript.new(board)
	_expect(engine.try_move("w_pawn_f2", Vector2i(5, 2)), "Fool's Mate: White plays f3.")
	_expect(engine.try_move("b_pawn_e7", Vector2i(4, 4)), "Fool's Mate: Black plays e5.")
	_expect(engine.try_move("w_pawn_g2", Vector2i(6, 3)), "Fool's Mate: White plays g4.")
	_expect(engine.try_move("b_queen_d8", Vector2i(7, 3)), "Fool's Mate: Black plays Qh4#.")
	_expect(engine.is_game_over, "The game ends immediately after checkmate.")
	_expect(engine.current_status == "CHECKMATE", "Fool's Mate is classified as CHECKMATE.")
	_expect(str(engine.game_over_result.get("winner_color", "")) == "b", "Black is the winner after Fool's Mate.")


func _test_hotseat_setup_to_phase2_mate() -> void:
	var white_setup = SetupEngineScript.new("w")
	var black_setup = SetupEngineScript.new("b")
	var resolver = CollisionResolverScript.new()
	var machine = GameStateMachineScript.new()

	machine.start_match(true)
	_expect(machine.complete_setup_phase("w"), "End-to-end Hotseat: White finishes Phase 1 setup.")
	_expect(machine.complete_setup_phase("b"), "End-to-end Hotseat: Black finishes Phase 1 setup.")
	var collision_result: String = resolver.evaluate_collision(white_setup, black_setup)
	_expect(collision_result == CollisionResolverScript.CLEAN_START, "End-to-end Hotseat: standard setup halves merge into a clean opening.")
	_expect(machine.complete_collision_check(collision_result), "End-to-end Hotseat: the merged board advances into Phase 2.")

	var merged_board: BoardModel = resolver.last_merged_board
	var engine = BattleEngineScript.new(merged_board)
	_expect(engine.try_move("w_pawn_f2", Vector2i(5, 2)), "End-to-end Hotseat: White plays f3.")
	_expect(engine.try_move("b_pawn_e7", Vector2i(4, 4)), "End-to-end Hotseat: Black plays e5.")
	_expect(engine.try_move("w_pawn_g2", Vector2i(6, 3)), "End-to-end Hotseat: White plays g4.")
	_expect(engine.try_move("b_queen_d8", Vector2i(7, 3)), "End-to-end Hotseat: Black delivers Fool's Mate.")
	_expect(engine.current_status == "CHECKMATE", "The end-to-end match reaches a checkmate result.")
	_expect(
		machine.complete_battle(
			engine.current_status,
			str(engine.game_over_result.get("winner_color", ""))
		),
		"The match state machine accepts the final result from the live battle engine."
	)
	_expect(machine.current_state == GameStateMachineScript.State.STATE_GAME_OVER, "The complete Phase 1 to Phase 2 flow ends in STATE_GAME_OVER.")


func _test_battle_stalemate_and_insufficient_material() -> void:
	var stalemate_board = _make_battle_fixture(
		[
			{"id": "w_king_c6", "type_id": "king", "position": Vector2i(2, 5)},
			{"id": "w_queen_b6", "type_id": "queen", "position": Vector2i(1, 5)}
		],
		[
			{"id": "b_king_a8", "type_id": "king", "position": Vector2i(0, 7)}
		]
	)
	var stalemate_engine = BattleEngineScript.new(stalemate_board, "b")
	_expect(not stalemate_engine.is_in_check, "The stalemate fixture leaves the Black king outside check.")
	_expect(stalemate_engine.is_game_over, "A side with no legal moves and no check ends the game.")
	_expect(stalemate_engine.current_status == "STALEMATE", "The no-legal-move position is classified as stalemate.")
	_expect(str(stalemate_engine.game_over_result.get("winner_color", "")) == "", "Stalemate awards no winner.")

	var bare_kings_board = _make_battle_fixture(
		[
			{"id": "w_king_a1", "type_id": "king", "position": Vector2i(0, 0)}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)}
		]
	)
	var bare_kings_engine = BattleEngineScript.new(bare_kings_board)
	_expect(bare_kings_engine.is_game_over, "Bare kings are automatically an insufficient-material draw.")
	_expect(
		bare_kings_engine.current_status == "DRAW_INSUFFICIENT_MATERIAL",
		"Bare kings produce the insufficient-material result."
	)

	var two_knights_board = _make_battle_fixture(
		[
			{"id": "w_king_a1", "type_id": "king", "position": Vector2i(0, 0)},
			{"id": "w_knight_b3", "type_id": "knight", "position": Vector2i(1, 2)},
			{"id": "w_knight_c3", "type_id": "knight", "position": Vector2i(2, 2)}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)}
		]
	)
	var evaluator = WinConditionEvaluatorScript.new()
	_expect(
		evaluator.has_insufficient_material(two_knights_board),
		"Two knights versus a bare king are insufficient mating material under FIDE rules."
	)
	var two_knights_engine = BattleEngineScript.new(two_knights_board)
	_expect(
		two_knights_engine.current_status == "DRAW_INSUFFICIENT_MATERIAL",
		"Two knights versus a bare king are automatically drawn."
	)
	var timeout_draw: Dictionary = evaluator.evaluate_timeout(bare_kings_board, "w")
	_expect(
		str(timeout_draw.get("status", "")) == "TIMEOUT_DRAW",
		"A flagged player is not declared lost when the opponent cannot possibly mate."
	)


func _test_variant_win_condition_hook() -> void:
	var hill_board = _make_battle_fixture(
		[
			{"id": "w_king_a1", "type_id": "king", "position": Vector2i(0, 0)}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)}
		]
	)
	var hill_tags: Array[String] = ["HILL_TARGET"]
	_expect(
		hill_board.set_zone_tags(Vector2i(0, 0), hill_tags),
		"Variant fixture can designate a King's Hill target cell."
	)
	var evaluator = WinConditionEvaluatorScript.new()
	var hill_result: Dictionary = evaluator.evaluate_variant("KING_OF_THE_HILL", hill_board)
	var hill_outcome: Dictionary = hill_result.get("result", {})
	_expect(bool(hill_result.get("handled", false)), "WinConditionEvaluator recognizes the KING_OF_THE_HILL extension point.")
	_expect(str(hill_outcome.get("winner_color", "")) == "w", "A royal piece on HILL_TARGET wins the variant.")
	_expect(str(hill_outcome.get("status", "")) == "KING_OF_THE_HILL", "The variant win reason is preserved in the result.")


func _test_battle_fifty_move_draw() -> void:
	var board = BoardModelScript.new(8, 8)
	board.initialize_standard_position()
	var engine = BattleEngineScript.new(board)
	engine.halfmove_clock = 99
	_expect(engine.try_move("w_knight_b1", Vector2i(2, 2)), "A non-pawn, non-capture move advances the half-move clock.")
	_expect(not engine.is_game_over, "The fifty-move draw is claimable rather than forced immediately.")
	_expect(engine.can_claim_fifty_move_draw(), "A player may claim a draw after 50 full moves without a pawn move or capture.")
	_expect(engine.claim_fifty_move_draw(), "A valid fifty-move claim ends the game.")
	_expect(engine.current_status == "DRAW_FIFTY_MOVE", "The claimed fifty-move result is recorded.")

	var seventy_five_board = BoardModelScript.new(8, 8)
	seventy_five_board.initialize_standard_position()
	var seventy_five_engine = BattleEngineScript.new(seventy_five_board)
	seventy_five_engine.halfmove_clock = 149
	_expect(seventy_five_engine.try_move("w_knight_b1", Vector2i(2, 2)), "A quiet move can reach the automatic seventy-five-move threshold.")
	_expect(seventy_five_engine.is_game_over, "The 75-move threshold ends the game automatically.")
	_expect(
		seventy_five_engine.current_status == "DRAW_SEVENTY_FIVE_MOVE",
		"The 150th half-move is classified as an automatic seventy-five-move draw."
	)


func _test_battle_threefold_repetition_claim() -> void:
	var board = BoardModelScript.new(8, 8)
	board.initialize_standard_position()
	var engine = BattleEngineScript.new(board)
	# Piece IDs are stable across moves; only origin_pos changes.
	for cycle in range(2):
		_expect(engine.try_move("w_knight_g1", Vector2i(5, 2)), "Repetition cycle: White develops the king knight.")
		_expect(engine.try_move("b_knight_g8", Vector2i(5, 5)), "Repetition cycle: Black develops the king knight.")
		_expect(engine.try_move("w_knight_g1", Vector2i(6, 0)), "Repetition cycle: White returns the knight.")
		_expect(engine.try_move("b_knight_g8", Vector2i(6, 7)), "Repetition cycle: Black returns the knight.")
	_expect(engine.can_claim_threefold_repetition(), "The initial position occurring for the third time is claimable.")
	_expect(engine.claim_threefold_repetition(), "A valid threefold-repetition claim ends the game.")
	_expect(engine.current_status == "DRAW_REPETITION", "Threefold repetition is recorded as a draw.")


func _test_battle_fivefold_repetition_auto_draw() -> void:
	var board = BoardModelScript.new(8, 8)
	board.initialize_standard_position()
	var engine = BattleEngineScript.new(board)
	for cycle in range(4):
		if engine.is_game_over:
			break
		_expect(engine.try_move("w_knight_g1", Vector2i(5, 2)), "Fivefold repetition: White develops the king knight.")
		_expect(engine.try_move("b_knight_g8", Vector2i(5, 5)), "Fivefold repetition: Black develops the king knight.")
		_expect(engine.try_move("w_knight_g1", Vector2i(6, 0)), "Fivefold repetition: White returns the knight.")
		_expect(engine.try_move("b_knight_g8", Vector2i(6, 7)), "Fivefold repetition: Black returns the knight.")
	_expect(engine.is_game_over, "Five occurrences of the same position end the game automatically.")
	_expect(
		engine.current_status == "DRAW_REPETITION",
		"Automatic fivefold repetition is distinguished from a claimable threefold draw."
	)


func _test_battle_repetition_en_passant_key() -> void:
	var legal_board = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_pawn_e5", "type_id": "pawn", "position": Vector2i(4, 4), "has_moved": true}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)},
			{"id": "b_pawn_d5", "type_id": "pawn", "position": Vector2i(3, 4), "has_moved": true}
		]
	)
	var legal_engine = BattleEngineScript.new(legal_board)
	legal_engine.en_passant_target = Vector2i(3, 5)
	_expect(
		legal_engine._position_key().ends_with(" d6"),
		"An actually legal en-passant capture is represented in the repetition key."
	)

	var pinned_board = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_pawn_e5", "type_id": "pawn", "position": Vector2i(4, 4), "has_moved": true}
		],
		[
			{"id": "b_king_a8", "type_id": "king", "position": Vector2i(0, 7)},
			{"id": "b_rook_e8", "type_id": "rook", "position": Vector2i(4, 7)},
			{"id": "b_pawn_d5", "type_id": "pawn", "position": Vector2i(3, 4), "has_moved": true}
		]
	)
	var pinned_engine = BattleEngineScript.new(pinned_board)
	pinned_engine.en_passant_target = Vector2i(3, 5)
	var pinned_key: String = pinned_engine._position_key()
	pinned_engine.en_passant_target = Vector2i(-1, -1)
	_expect(
		pinned_key == pinned_engine._position_key(),
		"An en-passant capture exposing the king is illegal and excluded from the repetition key."
	)


func _test_battle_clocks_and_timeout() -> void:
	var board = BoardModelScript.new(8, 8)
	board.initialize_standard_position()
	var engine = BattleEngineScript.new(board)
	_expect(is_equal_approx(engine.get_clock_seconds("w"), 180.0), "Each player starts with three minutes.")
	_expect(is_equal_approx(engine.get_clock_seconds("b"), 180.0), "Black also starts with three minutes.")
	engine.tick(1.0)
	_expect(is_equal_approx(engine.get_clock_seconds("w"), 179.0), "Only the side to move loses clock time.")
	_expect(engine.try_move("w_pawn_e2", Vector2i(4, 3)), "White completes a move before the clock expires.")
	_expect(is_equal_approx(engine.get_clock_seconds("w"), 181.0), "The two-second increment is added after a completed move.")
	engine.tick(180.0)
	_expect(engine.is_game_over, "A flag fall ends the battle.")
	_expect(engine.current_status == "TIMEOUT", "The result records a timeout.")
	_expect(str(engine.game_over_result.get("flagged_color", "")) == "b", "The result identifies the side whose clock expired.")
	_expect(str(engine.game_over_result.get("winner_color", "")) == "w", "The opponent wins when they retain mating material.")


func _test_battle_timeout_material_uses_both_sides() -> void:
	var evaluator = WinConditionEvaluatorScript.new()

	var rook_vs_bishop = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_rook_a1", "type_id": "rook", "position": Vector2i(0, 0)}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)},
			{"id": "b_bishop_c6", "type_id": "bishop", "position": Vector2i(2, 5)}
		]
	)
	_expect(
		str(evaluator.evaluate_timeout(rook_vs_bishop, "w").get("status", "")) == "TIMEOUT_DRAW",
		"FIDE timeout table: K+R flagging against K+B is a draw."
	)

	var rook_vs_knight = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_rook_a1", "type_id": "rook", "position": Vector2i(0, 0)}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)},
			{"id": "b_knight_c6", "type_id": "knight", "position": Vector2i(2, 5)}
		]
	)
	_expect(
		str(evaluator.evaluate_timeout(rook_vs_knight, "w").get("status", "")) == "TIMEOUT",
		"FIDE timeout table: K+R flagging against K+N is a win for the knight side."
	)

	var queen_vs_knight = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_queen_a1", "type_id": "queen", "position": Vector2i(0, 0)}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)},
			{"id": "b_knight_c6", "type_id": "knight", "position": Vector2i(2, 5)}
		]
	)
	_expect(
		str(evaluator.evaluate_timeout(queen_vs_knight, "w").get("status", "")) == "TIMEOUT_DRAW",
		"FIDE timeout table: K+Q flagging against K+N is a draw."
	)

	var same_color_bishops = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_bishop_b1", "type_id": "bishop", "position": Vector2i(1, 0)}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)},
			{"id": "b_bishop_d3", "type_id": "bishop", "position": Vector2i(3, 2)}
		]
	)
	_expect(
		str(evaluator.evaluate_timeout(same_color_bishops, "w").get("status", "")) == "TIMEOUT_DRAW",
		"FIDE timeout table: same-coloured bishops cannot produce mate."
	)

	var opposite_color_bishops = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_bishop_b1", "type_id": "bishop", "position": Vector2i(1, 0)}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)},
			{"id": "b_bishop_d4", "type_id": "bishop", "position": Vector2i(3, 3)}
		]
	)
	_expect(
		str(evaluator.evaluate_timeout(opposite_color_bishops, "w").get("status", "")) == "TIMEOUT",
		"FIDE timeout table: opposite-coloured bishops allow a possible mate."
	)

	var queen_and_pawn_vs_knight = _make_battle_fixture(
		[
			{"id": "w_king_e1", "type_id": "king", "position": Vector2i(4, 0)},
			{"id": "w_queen_a1", "type_id": "queen", "position": Vector2i(0, 0)},
			{"id": "w_pawn_b2", "type_id": "pawn", "position": Vector2i(1, 1)}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)},
			{"id": "b_knight_c6", "type_id": "knight", "position": Vector2i(2, 5)}
		]
	)
	_expect(
		str(evaluator.evaluate_timeout(queen_and_pawn_vs_knight, "w").get("status", "")) == "TIMEOUT",
		"FIDE timeout table: a flagged pawn can underpromote, so K+Q+P versus K+N is a win."
	)


func _test_battle_search_copy_preserves_rule_state() -> void:
	var board = BoardModelScript.new(8, 8)
	board.initialize_standard_position()
	var engine = BattleEngineScript.new(board)
	engine.en_passant_target = Vector2i(4, 2)
	engine.halfmove_clock = 42
	engine.fullmove_number = 8
	engine.position_counts["search_copy_fixture"] = 3
	engine.clock_remaining["w"] = 177.5
	engine.move_history.append({"uci": "e2e4", "color": "w"})
	var copy = engine.create_search_copy()

	_expect(copy != null, "BattleEngine creates an independent search snapshot.")
	if copy == null:
		return
	_expect(copy.board_model != engine.board_model, "Search snapshot owns a separate BoardModel.")
	_expect(copy._is_search_snapshot, "Only isolated engine copies are marked as search snapshots.")
	_expect(
		not engine.play_generated_move({"piece_id": "w_pawn_e2", "from": Vector2i(4, 1), "to": Vector2i(4, 3), "color": "w", "piece_type": "pawn"}),
		"The live match rejects the AI-only generated-move fast path."
	)
	_expect(copy.en_passant_target == Vector2i(4, 2), "Search snapshot preserves the en-passant right.")
	_expect(copy.halfmove_clock == 42, "Search snapshot preserves the fifty-move counter.")
	_expect(copy.fullmove_number == 8, "Search snapshot preserves the full-move number.")
	_expect(int(copy.position_counts.get("search_copy_fixture", 0)) == 3, "Search snapshot preserves repetition history.")
	_expect(is_equal_approx(copy.get_clock_seconds("w"), 177.5), "Search snapshot preserves both clock states.")
	_expect(copy.move_history.size() == engine.move_history.size(), "Search snapshot preserves prior move history.")
	_expect(copy.try_move("w_pawn_e2", Vector2i(4, 3)), "A search snapshot can advance independently.")
	_expect(engine.side_to_move == "w", "Searching a copy never advances the live side to move.")
	_expect(engine.board_model.get_piece("w_pawn_e2").origin_pos == Vector2i(4, 1), "Searching a copy never mutates the live board.")


func _test_chess_ai_rating_profiles_and_custom_material() -> void:
	var low_profile: Dictionary = ChessAIScript.strength_profile_for_rating(600)
	var mid_profile: Dictionary = ChessAIScript.strength_profile_for_rating(1500)
	var high_profile: Dictionary = ChessAIScript.strength_profile_for_rating(2400)
	_expect(int(low_profile.get("maximum_depth", 0)) == 1, "600 Elo maps to search depth 1.")
	_expect(int(mid_profile.get("maximum_depth", 0)) == 3, "1500 Elo maps to search depth 3.")
	_expect(int(high_profile.get("maximum_depth", 0)) == 4, "2400 Elo maps to search depth 4.")
	_expect(
		float(low_profile.get("noise_margin", 0.0)) > float(high_profile.get("noise_margin", 999.0)),
		"Lower Elo uses a wider evaluation noise margin."
	)
	_expect(int(ChessAIScript.strength_profile_for_rating(100).get("rating", 0)) == 600, "Ratings below the supported range are clamped.")
	_expect(int(ChessAIScript.strength_profile_for_rating(3000).get("rating", 0)) == 2400, "Ratings above the supported range are clamped.")

	var board = BoardModelScript.new(8, 8)
	board.piece_definitions["custom_lancer"] = {
		"id": "custom_lancer",
		"fen_symbol": "l",
		"step_vectors": [[1, 2], [2, 1]],
		"slide_vectors": [[1, 0]],
		"capture_vectors": [],
		"can_jump": true,
		"is_royal": false,
		"material_value": 640
	}
	var ai = ChessAIScript.new()
	_expect(
		is_equal_approx(ai._material_value(board, "custom_lancer"), 640.0),
		"Custom piece evaluation reads material_value from its data definition."
	)
	board.piece_definitions["custom_lancer"].erase("material_value")
	_expect(
		ai._material_value(board, "custom_lancer") > 100.0,
		"Custom pieces without material_value receive a movement-based fallback score."
	)


func _on_ai_thread_test_move_ready(
	move: Dictionary,
	promotion_type: String,
	stats: Dictionary
) -> void:
	_ai_thread_move = move.duplicate(true)
	_ai_thread_promotion = promotion_type
	_ai_thread_stats = stats.duplicate(true)
	_ai_thread_completed = true


func _run_ai_thread_smoke_test() -> void:
	var board = BoardModelScript.new(8, 8)
	board.initialize_standard_position()
	var engine = BattleEngineScript.new(board)
	var ai = ChessAIScript.new()
	ai.move_ready.connect(_on_ai_thread_test_move_ready)

	var started_msec: int = Time.get_ticks_msec()
	_expect(ai.request_move(engine, 2400, self), "ChessAI starts a non-blocking native search request at maximum Elo.")
	while not _ai_thread_completed and Time.get_ticks_msec() - started_msec < 5000:
		await process_frame
	_ai_test_elapsed_msec = Time.get_ticks_msec() - started_msec

	_expect(_ai_thread_completed, "The worker Thread returns an AI move to the main SceneTree.")
	if _ai_thread_completed:
		var snapshot = engine.create_search_copy()
		_expect(
			snapshot.play_move(_ai_thread_move, _ai_thread_promotion),
			"The asynchronously returned AI move is legal in the source position."
		)
		snapshot = null
		_expect(engine.move_history.is_empty(), "AI search does not mutate the live match history.")
		_expect(int(_ai_thread_stats.get("nodes", 0)) > 0, "AI reports searched nodes.")
		_expect(int(_ai_thread_stats.get("depth", 0)) >= 1, "AI completes at least depth one.")
		_expect(
			_ai_test_elapsed_msec >= 200 and _ai_test_elapsed_msec <= 1000,
			"AI answer returns within the target 0.2–1.0 second window."
		)
		print(
			"AI runtime: Elo=%d depth=%d nodes=%d elapsed=%dms." % [
				int(_ai_thread_stats.get("rating", 0)),
				int(_ai_thread_stats.get("depth", 0)),
				int(_ai_thread_stats.get("nodes", 0)),
				_ai_test_elapsed_msec
			]
		)
	else:
		_expect(false, "AI thread completes within the test timeout.")

	ai.cancel_search()
	ai = null
	engine = null
	board = null
	await process_frame
	await _run_ai_ui_smoke_test()
	await _run_stage10_ui_smoke_test(false)
	await _run_stage11_ui_smoke_test(false)
	await _run_stage13_ui_smoke_test(false)
	await _run_stage14_ui_smoke_test(false)
	print("")
	print("Chess Keep regression through Stage 14: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _test_chess_ai_prefers_free_material() -> void:
	var board = _make_battle_fixture(
		[
			{"id": "w_king_a1", "type_id": "king", "position": Vector2i(0, 0)},
			{"id": "w_queen_e4", "type_id": "queen", "position": Vector2i(4, 3)}
		],
		[
			{"id": "b_king_h8", "type_id": "king", "position": Vector2i(7, 7)},
			{"id": "b_rook_e8", "type_id": "rook", "position": Vector2i(4, 7)}
		]
	)
	var engine = BattleEngineScript.new(board)
	var ai = ChessAIScript.new()
	var decision: Dictionary = ai.find_best_move(engine, 600)
	var move: Dictionary = decision.get("move", {})
	_expect(
		str(move.get("piece_id", "")) == "w_queen_e4"
		and move.get("to", Vector2i(-1, -1)) == Vector2i(4, 7),
		"Even the 600 Elo profile finds a free rook capture rather than making a quiet move."
	)
	_expect(engine.move_history.is_empty(), "Synchronous AI analysis also leaves the source match untouched.")
	ai = null
	engine = null
	board = null


func _run_ai_ui_smoke_test() -> void:
	_set_hotseat_launch_request()
	var packed_scene: PackedScene = load("res://src/ui/MatchScreen.tscn")
	_expect(packed_scene != null, "MatchScreen scene loads for Hotseat AI integration.")
	if packed_scene == null:
		return

	var screen = packed_scene.instantiate()
	get_root().add_child(screen)
	await process_frame

	var ai_panel: PanelContainer = screen.get_node_or_null(
		"ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/AISetupPanel"
	)
	var ai_check: CheckBox = screen.get_node_or_null(
		"ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/AISetupPanel/AISetupContents/AIEnabledCheck"
	)
	var rating_slider: HSlider = screen.get_node_or_null(
		"ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/AISetupPanel/AISetupContents/AIRatingSlider"
	)
	_expect(ai_panel != null and ai_panel.visible, "Hotseat displays the AI opponent setup panel.")
	_expect(ai_check != null, "Hotseat exposes the AI opponent toggle.")
	_expect(rating_slider != null, "Hotseat exposes the AI Elo slider.")
	if ai_check != null and rating_slider != null:
		screen._on_ai_enabled_toggled(true)
		screen._on_ai_rating_changed(2400.0)
		_expect(bool(screen.ai_opponent_enabled), "AI toggle enables the Phase 2 opponent.")
		_expect(int(screen.ai_rating) == 2400, "AI strength slider updates the match Elo setting.")

	screen.queue_free()
	await process_frame



func _test_bot_presets_validate_through_setup_engine() -> void:
	var director = BotDirectorScript.new()
	var registry_ok: bool = director.load_presets()
	if not registry_ok:
		push_error("BotDirector registry: %s" % director.last_error)
	_expect(registry_ok, "Stage 10 registry loads.")
	if not registry_ok:
		return

	var expected_archetypes: Array[String] = [
		"monolithic_fortress", "porous_artillery", "quick_aggressive_thrust",
		"flank_fist", "fianchetto"
	]
	var ids: Dictionary = {}
	var sequences: Dictionary = {}
	var positions: Dictionary = {}
	var metadata_ok: bool = director.get_preset_count() == 60
	var legal_ok: bool = true
	var artillery_ok: bool = false

	# Replay every authored record, but aggregate repeated per-record checks.
	for preset in director.get_presets():
		var preset_id: String = str(preset.get("id", ""))
		var color: String = str(preset.get("color", ""))
		var plateau: int = int(preset.get("plateau", 0))
		var archetype: String = str(preset.get("archetype", ""))
		var moves: Array[String] = []
		for value in preset.get("moves_sequence", []):
			moves.append(str(value))

		if (
			preset_id.is_empty() or ids.has(preset_id)
			or not ["w", "b"].has(color)
			or not [4, 8, 16, 24, 28, 36].has(plateau)
			or int(preset.get("moves_limit", -1)) != plateau
			or not expected_archetypes.has(archetype)
			or moves.size() != plateau
		):
			metadata_ok = false
		ids[preset_id] = true
		var sequence_key: String = color + ":" + " ".join(moves)
		if sequences.has(sequence_key):
			metadata_ok = false
		sequences[sequence_key] = true

		var engine = SetupEngineScript.new(color, null, plateau)
		if not engine.load_from_uci(moves):
			legal_ok = false
			continue
		if engine.export_moves_uci() != moves or engine.remaining_moves != 0:
			legal_ok = false

		var pieces: Array[String] = []
		for piece in engine.board_model.get_pieces_for_color(color):
			pieces.append("%s@%d,%d" % [piece.id, piece.origin_pos.x, piece.origin_pos.y])
		pieces.sort()
		var group: String = "%s_%d" % [color, plateau]
		if not positions.has(group):
			positions[group] = {}
		positions[group]["|".join(pieces)] = true

		if archetype == "porous_artillery" and plateau == 4:
			var back_rank: String = "1" if color == "w" else "8"
			var expected_rank: int = 1 if color == "w" else 6
			var rook_a = engine.board_model.get_piece("%s_rook_a%s" % [color, back_rank])
			var rook_h = engine.board_model.get_piece("%s_rook_h%s" % [color, back_rank])
			artillery_ok = (
				rook_a != null and rook_h != null
				and rook_a.origin_pos == Vector2i(0, expected_rank)
				and rook_h.origin_pos == Vector2i(7, expected_rank)
			)

	for color in ["w", "b"]:
		for plateau in [4, 8, 16, 24, 28, 36]:
			for archetype in expected_archetypes:
				if not ids.has("%s_%d_%s" % [color, plateau, archetype]):
					metadata_ok = false
			if positions.get("%s_%d" % [color, plateau], {}).size() != 5:
				metadata_ok = false

	_expect(metadata_ok, "Registry has 60 unique, complete presets and 12 distinct-position groups.")
	_expect(legal_ok, "All 60 UCI sequences replay legally through SetupEngine.")
	_expect(artillery_ok, "Porous Artillery relocates both rooks for either color.")
func _test_bot_director_builds_golden_and_intermediate_limits() -> void:
	var director = BotDirectorScript.new()
	var golden_ok: bool = true
	for sample in [
		{"color": "w", "limit": 4},
		{"color": "b", "limit": 36}
	]:
		var color: String = sample["color"]
		var limit: int = sample["limit"]
		var result: Dictionary = director.build_setup(color, limit, false, null, limit * 101)
		var setup = result.get("setup", null)
		if (
			not bool(result.get("ok", false)) or setup == null
			or setup.export_moves_uci().size() != limit or setup.remaining_moves != 0
			or int(result.get("added_moves", -1)) != 0
		):
			golden_ok = false
	_expect(golden_ok, "BotDirector builds both colors at representative Golden Plateaus.")

	var filler_ok: bool = true
	# Lower, internal, upper-transition and absolute sandbox boundaries.
	for sample in [
		{"color": "w", "limit": 5},
		{"color": "b", "limit": 17},
		{"color": "w", "limit": 37},
		{"color": "b", "limit": 54}
	]:
		var color: String = sample["color"]
		var limit: int = sample["limit"]
		var result: Dictionary = director.build_setup(color, limit, false, null, limit * 13)
		var setup = result.get("setup", null)
		if not bool(result.get("ok", false)) or setup == null:
			filler_ok = false
			continue
		var moves: Array[String] = setup.export_moves_uci()
		var base_plateau: int = int(result.get("base_plateau", 0))
		var replay = SetupEngineScript.new(color, null, limit)
		if (
			moves.size() != limit or setup.remaining_moves != 0
			or int(result.get("added_moves", -1)) != limit - base_plateau
			or not replay.load_from_uci(moves)
		):
			filler_ok = false
	_expect(filler_ok, "Filler reaches four representative limits on both colors and replays legally.")
func _test_bot_director_recon_counter_selection() -> void:
	var director = BotDirectorScript.new()
	var opponent_setup = SetupEngineScript.new("b", null, 16)
	var artillery_moves: Array[String] = []
	for preset in director.get_presets():
		if str(preset.get("id", "")) == "b_16_porous_artillery":
			for value in preset.get("moves_sequence", []):
				artillery_moves.append(str(value))
			break
	var recon_ok: bool = (
		not artillery_moves.is_empty()
		and opponent_setup.load_from_uci(artillery_moves)
		and director.classify_setup(opponent_setup) == "porous_artillery"
	)
	if recon_ok:
		var result: Dictionary = director.build_setup("w", 16, true, opponent_setup, 7716)
		recon_ok = (
			bool(result.get("ok", false))
			and str(result.get("selection_mode", "")) == "recon_counter"
			and str(result.get("opponent_archetype", "")) == "porous_artillery"
			and str(result.get("family", "")) == "aggro"
		)
	_expect(recon_ok, "Recon selects the counter-family against a visible Black fortress.")

	var blind: Dictionary = director.build_setup("w", 16, false, opponent_setup, 7716)
	_expect(
		bool(blind.get("ok", false))
		and str(blind.get("selection_mode", "")) == "blind_random"
		and str(blind.get("opponent_archetype", "")).is_empty(),
		"Blind selection does not inspect or disclose the supplied opponent position."
	)
func _test_bot_director_white_paradox_resolution() -> void:
	var white_setup = SetupEngineScript.new("w", null, 8)
	var black_setup = SetupEngineScript.new("b", null, 4)
	var white_moves: Array[String] = ["d2d4", "e2e4", "g1e2", "e2f4", "e1d2", "d2c3", "c3c4"]
	var black_moves: Array[String] = ["d7d5", "e7e5", "e8e7", "e7e6"]
	var fixture_ok: bool = white_setup.load_from_uci(white_moves) and black_setup.load_from_uci(black_moves)
	var resolver = CollisionResolverScript.new()
	fixture_ok = fixture_ok and resolver.evaluate_collision(
		white_setup, black_setup
	) == CollisionResolverScript.MUTUAL_CHECK_PARADOX
	_expect(fixture_ok, "Paradox fixture creates the expected mutual-check collision.")
	if not fixture_ok:
		return

	var result: Dictionary = BotDirectorScript.new().resolve_white_paradox(white_setup, black_setup, resolver)
	_expect(
		bool(result.get("resolved", false))
		and int(result.get("rolled_back", 0)) == 1
		and str(result.get("result", "")) == CollisionResolverScript.BLACK_IN_CHECK_MATE
		and white_setup.export_moves_uci().size() == 6,
		"White rollback removes the offending tempo and leaves only Black in check."
	)
func _run_stage10_ui_smoke_test(finish_stage10: bool = true) -> void:
	_set_hotseat_launch_request()
	var packed_scene: PackedScene = load("res://src/ui/MatchScreen.tscn")
	if packed_scene == null:
		_expect(false, "Stage 10 Hotseat scene loads.")
		if finish_stage10:
			_finish_stage10_tests()
		return

	var screen = packed_scene.instantiate()
	get_root().add_child(screen)
	await process_frame
	var ai_panel: PanelContainer = screen.get_node_or_null(
		"ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/AISetupPanel"
	)
	var ai_check: CheckBox = screen.get_node_or_null(
		"ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/AISetupPanel/AISetupContents/AIEnabledCheck"
	)
	var ui_ok: bool = ai_panel != null and ai_panel.visible and ai_check != null
	if ui_ok:
		screen._on_ai_enabled_toggled(true)
		screen._on_ready_pressed()
		ui_ok = (
			screen.black_setup != null
			and screen.black_setup.export_moves_uci().size() == 4
			and (
				screen.game_state_machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE
				or screen.game_state_machine.current_state == GameStateMachineScript.State.STATE_GAME_OVER
			)
			and screen.ai_controller != null
		)
	_expect(ui_ok, "Hotseat AI builds Black and connects its Phase 2 controller.")
	screen.queue_free()
	await process_frame
	if finish_stage10:
		_finish_stage10_tests()


func _test_deck_storage_roundtrip_and_slots() -> void:
	if FileAccess.file_exists(STAGE11_TEST_STORAGE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STAGE11_TEST_STORAGE_PATH))
	var storage = DeckStorageScript.new(STAGE11_TEST_STORAGE_PATH)
	var white_moves: Array[String] = ["e2e4", "d2d4", "g1f3", "b1c3"]
	var black_moves: Array[String] = ["e7e5", "d7d5", "g8f6", "b8c6"]
	var saved: Dictionary = storage.save_deck("Штурм", "w", 4, white_moves)
	var code: Dictionary = storage.export_deck("w", int(saved.get("slot_index", -1)))
	var deleted: bool = storage.delete_deck("w", int(saved.get("slot_index", -1)))
	var imported: Dictionary = storage.import_code(str(code.get("code", "")))
	var persisted = DeckStorageScript.new(STAGE11_TEST_STORAGE_PATH)
	var imported_deck: Dictionary = persisted.get_deck("w", 0)
	var roundtrip_ok: bool = (
		bool(saved.get("ok", false))
		and bool(code.get("ok", false))
		and str(code.get("code", "")).begins_with("CK1:")
		and deleted
		and bool(imported.get("ok", false))
		and imported_deck.get("moves_sequence", []) == white_moves
		and imported_deck.get("name", "") == "Штурм"
		and persisted.get_deck("w", 0).get("moves_limit", 0) == 4
	)
	_expect(roundtrip_ok, "Deck CRUD, CK1 export/import and disk reload preserve the UCI setup.")

	var edited: Dictionary = storage.save_deck("Обновлённый штурм", "w", 4, white_moves, 0)
	var illegal_code: String = _make_test_deck_code("Нелегальный", "w", 4, ["e2e5"])
	var over_limit_code: String = _make_test_deck_code("Слишком длинный", "w", 4, [
		"e2e4", "d2d4", "g1f3", "b1c3", "h2h3"
	])
	var slots_before_reject: int = storage.get_slot_count("w")
	var rejected_inputs: bool = (
		not bool(storage.import_code(illegal_code).get("ok", false))
		and not bool(storage.import_code(over_limit_code).get("ok", false))
		and storage.get_slot_count("w") == slots_before_reject
	)
	_expect(bool(edited.get("ok", false)) and rejected_inputs, "Edited slots persist; illegal and over-limit imports are rejected without writes.")

	var capacity_ok: bool = true
	for index in range(storage.get_slot_count("w"), DeckStorageScript.MAX_SLOTS_PER_SIDE):
		if not bool(storage.save_deck("Белые %02d" % index, "w", 4, white_moves).get("ok", false)):
			capacity_ok = false
	for index in range(DeckStorageScript.MAX_SLOTS_PER_SIDE):
		if not bool(storage.save_deck("Чёрные %02d" % index, "b", 4, black_moves).get("ok", false)):
			capacity_ok = false
	capacity_ok = (
		capacity_ok
		and storage.get_slot_count("w") == 15
		and storage.get_slot_count("b") == 15
		and not bool(storage.save_deck("Шестнадцатый", "w", 4, white_moves).get("ok", false))
		and storage.delete_deck("w", 14)
		and storage.get_slot_count("w") == 14
	)
	_expect(capacity_ok, "Both sides enforce 15 slots and allow deletion to free a slot.")

	# A malformed entry on one side must not leak the other side's partial list.
	var corrupt_path: String = "user://chess_keep_stage11_corrupt.json"
	var corrupt_payload: Dictionary = {
		"schema_version": 1,
		"decks": {
			"w": [{"name": "Valid", "color": "w", "moves_limit": 4, "moves_sequence": ["e2e4"]}],
			"b": [{"name": "Broken", "color": "b", "moves_limit": 4, "moves_sequence": ["e7e9"]}]
		}
	}
	var corrupt_file := FileAccess.open(corrupt_path, FileAccess.WRITE)
	if corrupt_file != null:
		corrupt_file.store_string(JSON.stringify(corrupt_payload))
		corrupt_file.close()
	var corrupt_storage = DeckStorageScript.new(corrupt_path)
	var atomic_load_ok: bool = (
		not corrupt_storage.last_error.is_empty()
		and corrupt_storage.get_slot_count("w") == 0
		and corrupt_storage.get_slot_count("b") == 0
		and corrupt_storage.list_decks("w").is_empty()
		and not bool(corrupt_storage.save_deck("No overwrite", "w", 4, ["e2e4"]).get("ok", false))
	)
	_expect(atomic_load_ok, "Corrupt library loading is atomic and cannot expose or overwrite partial data.")
	if FileAccess.file_exists(corrupt_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(corrupt_path))

	if FileAccess.file_exists(STAGE11_TEST_STORAGE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STAGE11_TEST_STORAGE_PATH))


func _make_test_deck_code(
	deck_name: String,
	color: String,
	moves_limit: int,
	moves_sequence: Array
) -> String:
	var payload: Dictionary = {
		"schema_version": 1,
		"name": deck_name,
		"color": color,
		"moves_limit": moves_limit,
		"moves_sequence": moves_sequence
	}
	return "CK1:" + Marshalls.raw_to_base64(JSON.stringify(payload).to_utf8_buffer())


func _run_stage11_ui_smoke_test(finish_stage11: bool = true) -> void:
	if FileAccess.file_exists(STAGE11_TEST_STORAGE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STAGE11_TEST_STORAGE_PATH))
	var storage = DeckStorageScript.new(STAGE11_TEST_STORAGE_PATH)
	var stored: Dictionary = storage.save_deck("Quick load", "w", 4, ["e2e4"])
	get_root().set_meta("chess_keep_decks_path", STAGE11_TEST_STORAGE_PATH)
	if get_root().has_meta(MatchLaunchRequestScript.ROOT_META_KEY):
		get_root().remove_meta(MatchLaunchRequestScript.ROOT_META_KEY)

	var editor_scene: PackedScene = load("res://src/ui/DeckBuilderView.tscn")
	var match_scene: PackedScene = load("res://src/ui/MatchScreen.tscn")
	var menu_scene: PackedScene = load("res://src/ui/MainMenu.tscn")
	var ui_ok: bool = (
		bool(stored.get("ok", false))
		and editor_scene != null
		and match_scene != null
		and menu_scene != null
	)
	if ui_ok:
		var editor = editor_scene.instantiate()
		get_root().add_child(editor)
		await process_frame
		ui_ok = (
			editor.get_node_or_null("ContentScroll/MarginContainer/MainLayout/BoardContainer") != null
			and editor.storage.get_slot_count("w") == 1
			and editor.get_node_or_null("ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/CodeActions/ImportButton") != null
		)
		editor.queue_free()
		await process_frame

	if ui_ok:
		var screen = match_scene.instantiate()
		get_root().add_child(screen)
		await process_frame
		ui_ok = (
			screen.deck_quick_panel.visible
			and screen.deck_quick_list.get_child_count() == 1
		)
		if ui_ok:
			screen._on_quick_deck_selected(0)
			ui_ok = (
				screen.setup_engine.export_moves_uci() == ["e2e4"]
				and screen.setup_engine.remaining_moves == 3
				and screen.match_config.white_moves_limit == 4
			)
		screen.queue_free()
		await process_frame

	_expect(ui_ok, "Deckbuilder opens and a saved preset loads into an editable Phase 1 match.")
	get_root().remove_meta("chess_keep_decks_path")
	if get_root().has_meta(MatchLaunchRequestScript.ROOT_META_KEY):
		get_root().remove_meta(MatchLaunchRequestScript.ROOT_META_KEY)
	if FileAccess.file_exists(STAGE11_TEST_STORAGE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(STAGE11_TEST_STORAGE_PATH))
	if finish_stage11:
		_finish_stage11_tests()


func _run_stage13_ui_smoke_test(finish_stage13: bool = true) -> void:
	var menu_scene: PackedScene = load("res://src/ui/MainMenu.tscn")
	var training_scene: PackedScene = load("res://src/ui/TrainingView.tscn")
	var siege_scene: PackedScene = load("res://src/ui/SiegeModeView.tscn")
	var match_scene: PackedScene = load("res://src/ui/MatchScreen.tscn")
	_expect(
		menu_scene != null and training_scene != null and siege_scene != null and match_scene != null,
		"Main menu, Training, Siege and Match scenes all load."
	)
	if menu_scene == null or training_scene == null or siege_scene == null or match_scene == null:
		if finish_stage13:
			_finish_stage13_tests()
		return

	var menu = menu_scene.instantiate()
	get_root().add_child(menu)
	await process_frame
	_expect(
		menu.get_node_or_null("TrainingButton") != null
		and menu.get_node_or_null("SiegeButton") != null,
		"Main menu exposes direct entry points for Training and Siege."
	)
	menu.queue_free()
	await process_frame

	var training = training_scene.instantiate()
	get_root().add_child(training)
	await process_frame
	_expect(
		training.player_moves_slider.min_value == 4.0
		and training.player_moves_slider.max_value == 54.0
		and training.ai_moves_slider.min_value == 4.0
		and training.ai_moves_slider.max_value == 36.0
		and training.ai_rating_slider.min_value == 600.0
		and training.ai_rating_slider.max_value == 2400.0,
		"Training screen builds all required player, AI and Elo controls."
	)
	training.queue_free()
	await process_frame

	var siege = siege_scene.instantiate()
	get_root().add_child(siege)
	await process_frame
	var raid_target: Dictionary = (
		siege.current_targets[0].duplicate(true)
		if siege.current_targets.size() == 3
		else {}
	)
	_expect(
		siege.limit_option != null and siege.deck_option != null
		and siege.target_provider != null
		and siege.current_targets.size() == 3
		and siege.scout_check != null,
		"Siege screen exposes fortress management, three local AI targets and scout mode."
	)
	siege.queue_free()
	await process_frame

	var training_cases: Array[Dictionary] = [
		{
			"player_color": "w",
			"player_moves_limit": 20,
			"ai_moves_limit": 16,
			"ai_rating": 2000,
			"scout_mode": false,
			"show_fire_lanes": false,
			"ai_color": "b"
		},
		{
			"player_color": "b",
			"player_moves_limit": 20,
			"ai_moves_limit": 16,
			"ai_rating": 2000,
			"scout_mode": true,
			"show_fire_lanes": true,
			"ai_color": "w"
		}
	]
	for settings in training_cases:
		var training_request = MatchLaunchRequestScript.new()
		var training_request_error: String = training_request.configure_training(settings)
		_expect(training_request_error.is_empty(), "Training UI scenario creates a valid typed launch request.")
		get_root().set_meta(MatchLaunchRequestScript.ROOT_META_KEY, training_request)
		var screen = match_scene.instantiate()
		get_root().add_child(screen)
		await process_frame
		var expected_ai_color: String = str(settings["ai_color"])
		var own_engine_ok: bool = (
			screen.training_mode
			and screen.ai_color == expected_ai_color
			and screen.setup_engine != null
			and screen.setup_engine.color == str(settings["player_color"])
			and screen.setup_engine.export_moves_uci().is_empty()
			and screen.game_state_machine.current_state == GameStateMachineScript.State.STATE_SETUP_PHASE
		)
		var opponent_setup = screen.white_setup if expected_ai_color == "w" else screen.black_setup
		var opponent_copied: bool = (
			opponent_setup != null
			and screen.setup_engine.board_model.get_pieces_for_color(expected_ai_color).size() == 16
		) if bool(settings["scout_mode"]) else (
			screen.setup_engine.board_model.get_pieces_for_color(expected_ai_color).is_empty()
		)
		_expect(
			own_engine_ok and opponent_copied
			and screen.board_container.get_fire_lanes_enabled() == bool(settings["show_fire_lanes"]),
			"Training match starts correctly for player %s against AI %s." % [
				str(settings["player_color"]), expected_ai_color
			]
		)
		screen.queue_free()
		await process_frame
		if get_root().has_meta(MatchLaunchRequestScript.ROOT_META_KEY):
			get_root().remove_meta(MatchLaunchRequestScript.ROOT_META_KEY)

	if not raid_target.is_empty():
		var siege_request = MatchLaunchRequestScript.new()
		var siege_request_error: String = siege_request.configure_siege(raid_target, 4, false)
		_expect(siege_request_error.is_empty(), "Siege UI scenario creates a valid typed launch request.")
		get_root().set_meta(MatchLaunchRequestScript.ROOT_META_KEY, siege_request)
		var siege_match = match_scene.instantiate()
		get_root().add_child(siege_match)
		await process_frame
		var siege_setup_ok: bool = (
			siege_match.siege_mode
			and siege_match.ai_opponent_enabled
			and siege_match.ai_color == "b"
			and siege_match.setup_engine != null
			and siege_match.setup_engine.color == "w"
			and siege_match.black_setup != null
			and siege_match.black_setup.color == "b"
			and siege_match.black_setup.export_moves_uci().size() == int(raid_target["moves_limit"])
			and siege_match.game_state_machine.current_state == GameStateMachineScript.State.STATE_SETUP_PHASE
			and siege_match.board_model.get_pieces_for_color("b").is_empty()
		)
		_expect(
			siege_setup_ok,
			"Selected AI fortress opens a blind Phase 1 raid with the player as White and ChessAI as Black."
		)
		if siege_setup_ok:
			siege_match._on_ready_pressed()
			_expect(
				siege_match.game_state_machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE,
				"Completing the attacker's setup merges it with the AI fortress and starts Phase 2."
			)
		siege_match.queue_free()
		await process_frame
		if get_root().has_meta(MatchLaunchRequestScript.ROOT_META_KEY):
			get_root().remove_meta(MatchLaunchRequestScript.ROOT_META_KEY)

	if finish_stage13:
		_finish_stage13_tests()


func _finish_stage14_tests() -> void:
	print("")
	print("Chess Keep Stage 14 UI: %d passed, %d failed." % [_passed, _failed])
	call_deferred("quit", 0 if _failed == 0 else 1)


func _run_stage14_ui_smoke_test(finish_stage14: bool = true) -> void:
	var original_window_size: Vector2i = get_root().size
	get_root().size = Vector2i(390, 844)
	await process_frame
	var portrait_size: Vector2 = Vector2(get_root().size)
	_expect(
		ResponsiveLayoutScript.is_portrait(portrait_size)
		and not ResponsiveLayoutScript.is_portrait(Vector2(1280.0, 720.0)),
		"Responsive breakpoint distinguishes portrait mobile and landscape desktop viewports."
	)

	var menu_scene: PackedScene = load("res://src/ui/MainMenu.tscn")
	var deck_scene: PackedScene = load("res://src/ui/DeckBuilderView.tscn")
	var training_scene: PackedScene = load("res://src/ui/TrainingView.tscn")
	var siege_scene: PackedScene = load("res://src/ui/SiegeModeView.tscn")
	var match_scene: PackedScene = load("res://src/ui/MatchScreen.tscn")
	_expect(
		menu_scene != null and deck_scene != null and training_scene != null
		and siege_scene != null and match_scene != null,
		"All five Stage 14 screens load as PackedScenes."
	)
	if menu_scene == null or deck_scene == null or training_scene == null or siege_scene == null or match_scene == null:
		get_root().size = original_window_size
		if finish_stage14:
			_finish_stage14_tests()
		return

	var menu: Control = menu_scene.instantiate() as Control
	get_root().add_child(menu)
	await process_frame
	menu._update_layout()
	var title_control: Control = menu.get_node("Title") as Control
	var profile_panel: Control = menu.get_node("ProfilePanel") as Control
	var menu_viewport_size: Vector2 = menu.get_viewport_rect().size
	var menu_bounds_ok: bool = (
		title_control.position.x >= 0.0
		and title_control.position.x + title_control.size.x <= menu_viewport_size.x + 1.0
		and profile_panel.position.x >= 0.0
		and profile_panel.position.x + profile_panel.size.x <= menu_viewport_size.x + 1.0
	)
	_expect(menu_bounds_ok and _touch_targets_are_compliant(menu), "Main menu fits the portrait viewport and its buttons meet 48×48 touch targets.")
	menu.queue_free()
	await process_frame

	var deck = deck_scene.instantiate()
	get_root().add_child(deck)
	await process_frame
	deck._update_layout()
	_expect(
		deck.main_layout.vertical
		and deck.sidebar.custom_minimum_size.x == 0.0
		and deck.board_container.custom_minimum_size.x <= deck.get_viewport_rect().size.x
		and _touch_targets_are_compliant(deck),
		"Deck Builder stacks the board and controls on mobile without undersized buttons."
	)
	deck.queue_free()
	await process_frame

	var training = training_scene.instantiate()
	get_root().add_child(training)
	await process_frame
	training._update_layout()
	_expect(
		training._color_row.vertical
		and training._actions_row.vertical
		and training._content_layout.custom_minimum_size.x <= training.get_viewport_rect().size.x
		and _touch_targets_are_compliant(training),
		"Training adapts its option and action rows to portrait and preserves touch targets."
	)
	training.queue_free()
	await process_frame

	var siege = siege_scene.instantiate()
	get_root().add_child(siege)
	await process_frame
	siege._update_layout()
	var siege_scroll: ScrollContainer = (
		siege._root_margin.get_child(0) as ScrollContainer
		if siege._root_margin != null and siege._root_margin.get_child_count() > 0
		else null
	)
	_expect(
		siege._assign_row.vertical,
		"Siege stacks its fortress assignment controls in portrait mode."
	)
	_expect(
		siege_scroll != null,
		"Siege keeps its content inside a vertical ScrollContainer."
	)
	_expect(
		_touch_targets_are_compliant(siege),
		"Siege preserves 48×48 touch targets in portrait mode."
	)
	siege.queue_free()
	await process_frame

	var screen = match_scene.instantiate()
	get_root().add_child(screen)
	await process_frame
	screen._update_layout()
	var mobile_layout_ok: bool = (
		screen.main_layout.vertical
		and screen._responsive_hud.visible
		and screen.tempo_label.get_parent() == screen._responsive_hud_row
		and screen.board_container.custom_minimum_size.x <= screen.get_viewport_rect().size.x
		and _touch_targets_are_compliant(screen)
	)
	get_root().size = Vector2i(1280, 720)
	await process_frame
	screen._update_layout()
	var desktop_restore_ok: bool = (
		not screen.main_layout.vertical
		and not screen._responsive_hud.visible
		and screen.tempo_label.get_parent() == screen.sidebar_contents
	)
	_expect(mobile_layout_ok and desktop_restore_ok, "Match switches to a mobile HUD/board stack and restores the desktop sidebar after rotation.")
	screen.queue_free()
	await process_frame

	get_root().size = original_window_size
	await process_frame
	if finish_stage14:
		_finish_stage14_tests()


func _touch_targets_are_compliant(root: Node) -> bool:
	if root is BaseButton:
		var button: BaseButton = root as BaseButton
		if button.custom_minimum_size.x < 48.0 or button.custom_minimum_size.y < 48.0:
			return false
	for child in root.get_children():
		if not _touch_targets_are_compliant(child):
			return false
	return true




func _test_battle_state_machine_completion() -> void:
	var machine = GameStateMachineScript.new()
	machine.start_match(true)
	machine.complete_setup_phase("w")
	machine.complete_setup_phase("b")
	machine.complete_collision_check(CollisionResolverScript.CLEAN_START)
	_expect(
		machine.complete_battle("CHECKMATE", "w"),
		"GameStateMachine accepts a result from the Phase 2 battle engine."
	)
	_expect(machine.current_state == GameStateMachineScript.State.STATE_GAME_OVER, "A battle result transitions the match to STATE_GAME_OVER.")
	_expect(machine.winner_color == "w", "The battle winner is preserved by the match state machine.")


func _make_battle_fixture(
	white_fixtures: Array,
	black_fixtures: Array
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
			push_error("TestRunner: failed to place White battle fixture '%s'." % piece.id)
			return null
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
			push_error("TestRunner: failed to place Black battle fixture '%s'." % piece.id)
			return null
	return board



func _test_profile_progression_and_persistence() -> void:
	var test_path: String = "user://profile_stage12_test.json"
	if FileAccess.file_exists(test_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	var profile = ProfileManagerScript.new(test_path)
	_expect(profile.load_profile(), "A missing profile is initialized and saved.")
	var progress: Dictionary = profile.get_progress_summary()
	_expect(
		profile.rating == 1000 and profile.unlocked_max_moves == 4
		and progress["current_plateau_name"] == "Застава"
		and progress["next_plateau_name"] == "Редут"
		and progress["wins_to_next_plateau"] == 4,
		"New profile defaults and next Golden Plateau are correct."
	)
	_expect(
		profile.calculate_elo_change(1000, 1000, 1.0) == 16
		and profile.calculate_elo_change(1000, 1000, 0.5) == 0
		and profile.calculate_elo_change(1000, 1000, 0.0) == -16,
		"Elo K=32 handles win, draw and loss."
	)
	var eligible_win: Dictionary = profile.record_ranked_match(1000, 1.0, 4)
	_expect(
		eligible_win.get("ok", false) and profile.rating == 1016
		and profile.unlocked_max_moves == 5,
		"Qualified win on the current move limit unlocks one move."
	)
	profile.record_ranked_match(2000, 1.0, 4)
	var weak_opponent_win: Dictionary = profile.record_ranked_match(profile.rating - 51, 1.0, 5)
	_expect(
		weak_opponent_win.get("ok", false) and profile.unlocked_max_moves == 5,
		"Wrong match limit or insufficient opponent rating cannot unlock a move."
	)
	var invalid_result: Dictionary = profile.record_ranked_match(1000, 0.25, 5)
	_expect(
		not invalid_result.get("ok", true) and profile.unlocked_max_moves == 5,
		"Invalid match results are rejected without changing progression."
	)
	var reloaded = ProfileManagerScript.new(test_path)
	_expect(
		reloaded.load_profile() and reloaded.rating == profile.rating
		and reloaded.unlocked_max_moves == 5 and reloaded.rated_matches == profile.rated_matches,
		"Rating, handicap unlock and match statistics persist after reload."
	)
	profile.unlocked_max_moves = Constants.MAX_COMPETITIVE_MOVES
	_expect(
		profile.save_profile()
		and profile.record_ranked_match(profile.rating, 1.0, Constants.MAX_COMPETITIVE_MOVES).get("ok", false)
		and profile.unlocked_max_moves == Constants.MAX_COMPETITIVE_MOVES,
		"Handicap progression stops at 36 moves."
	)
	reloaded.free()
	profile.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
