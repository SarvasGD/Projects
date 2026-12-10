extends RefCounted
class_name ChessAI

## Self-contained, data-driven Phase 2 opponent.
## Native builds search on a worker Thread. Web builds cooperatively yield to process_frame.
## All search positions are isolated BattleEngine snapshots; the live match is never mutated.

const BattleEngineScript = preload("res://src/core/BattleEngine.gd")

const MIN_RATING: int = 600
const MAX_RATING: int = 2400
const MIN_THINK_MSEC: int = 200
const SEARCH_BUDGET_MSEC: int = 820
const WEB_YIELD_INTERVAL: int = 64
const MATE_SCORE: float = 100000.0
const PROMOTION_TYPES: Array[String] = ["queen", "rook", "bishop", "knight"]

const CLASSIC_MATERIAL_VALUES: Dictionary = {
	"pawn": 100.0,
	"knight": 320.0,
	"bishop": 330.0,
	"rook": 500.0,
	"queen": 900.0,
	"king": 20000.0
}

signal search_started(rating: int, maximum_depth: int)
signal move_ready(move: Dictionary, promotion_type: String, stats: Dictionary)

var _thread: Thread
var _busy: bool = false
var _request_id: int = 0
var _request_started_msec: int = 0
var _scene_tree: SceneTree


static func strength_profile_for_rating(rating: int) -> Dictionary:
	var safe_rating: int = clampi(rating, MIN_RATING, MAX_RATING)
	var depth: int = 1
	if safe_rating >= 1950:
		depth = 4
	elif safe_rating >= 1500:
		depth = 3
	elif safe_rating >= 1050:
		depth = 2

	var noise_margin: float = 170.0
	if depth == 2:
		noise_margin = 105.0
	elif depth == 3:
		noise_margin = 55.0
	elif depth == 4:
		noise_margin = 20.0

	return {
		"rating": safe_rating,
		"maximum_depth": depth,
		"noise_margin": noise_margin,
		"time_budget_msec": SEARCH_BUDGET_MSEC,
		"web_yield_interval": WEB_YIELD_INTERVAL,
		"seed": int(Time.get_ticks_usec() % 2147483647)
	}


func is_busy() -> bool:
	return _busy


## Starts a non-blocking request. The caller receives move_ready on the main thread.
func request_move(
	engine: BattleEngine,
	rating: int = 1200,
	active_scene_tree: SceneTree = null
) -> bool:
	if _busy or engine == null or engine.is_game_over:
		return false

	var search_state: BattleEngine = engine.create_search_copy()
	if search_state == null or search_state.is_game_over:
		return false

	var profile: Dictionary = strength_profile_for_rating(rating)
	_request_id += 1
	var current_request: int = _request_id
	_request_started_msec = Time.get_ticks_msec()
	_busy = true
	_scene_tree = active_scene_tree
	search_started.emit(int(profile["rating"]), int(profile["maximum_depth"]))

	if OS.has_feature("web"):
		if _scene_tree == null:
			_busy = false
			return false
		call_deferred("_begin_web_search", search_state, profile, current_request)
		return true

	_thread = Thread.new()
	var error: Error = _thread.start(
		Callable(self, "_run_thread_search").bind(search_state, profile, current_request)
	)
	if error != OK:
		_thread = null
		_busy = false
		return false
	return true


## Synchronous entry point used by deterministic tests and non-UI integrations.
## UI code should use request_move() so search never blocks input.
func find_best_move(engine: BattleEngine, rating: int = 1200) -> Dictionary:
	if engine == null or engine.is_game_over:
		return {}
	var search_state: BattleEngine = engine.create_search_copy()
	if search_state == null:
		return {}
	return _find_best_move(search_state, strength_profile_for_rating(rating))


func cancel_search() -> void:
	_request_id += 1
	_busy = false
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null
	_scene_tree = null


func _run_thread_search(
	search_state: BattleEngine,
	profile: Dictionary,
	request_id: int
) -> void:
	var result: Dictionary = _find_best_move(search_state, profile)
	var elapsed: int = Time.get_ticks_msec() - _request_started_msec
	var remaining_minimum: int = MIN_THINK_MSEC - elapsed
	if remaining_minimum > 0:
		OS.delay_msec(remaining_minimum)
	call_deferred("_complete_search", request_id, result)


func _begin_web_search(
	search_state: BattleEngine,
	profile: Dictionary,
	request_id: int
) -> void:
	var result: Dictionary = await _find_best_move_async(search_state, profile)
	var elapsed: int = Time.get_ticks_msec() - _request_started_msec
	var remaining_minimum: int = MIN_THINK_MSEC - elapsed
	if remaining_minimum > 0 and _scene_tree != null:
		await _scene_tree.create_timer(float(remaining_minimum) / 1000.0).timeout
	_complete_search(request_id, result)


## Synchronous main-thread completion. Keeping this callback non-coroutine avoids
## a suspended deferred call retaining the controller after move_ready is emitted.
func _complete_search(request_id: int, result: Dictionary) -> void:
	if request_id != _request_id:
		return
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null
	_busy = false
	var selected_move: Dictionary = result.get("move", {})
	var promotion_type: String = str(result.get("promotion_type", "queen"))
	var stats: Dictionary = result.get("stats", {})
	move_ready.emit(selected_move.duplicate(true), promotion_type, stats.duplicate(true))
	_scene_tree = null


func _find_best_move(engine: BattleEngine, profile: Dictionary) -> Dictionary:
	var legal_moves: Array[Dictionary] = engine.get_legal_moves()
	if legal_moves.is_empty():
		return {"move": {}, "promotion_type": "queen", "stats": {"nodes": 0, "depth": 0}}

	var root_entries: Array[Dictionary] = _ordered_move_variants(engine, legal_moves)
	if root_entries.is_empty():
		return {"move": {}, "promotion_type": "queen", "stats": {"nodes": 0, "depth": 0}}

	var fallback: Dictionary = root_entries[0]
	var best_entry: Dictionary = fallback
	var best_score: float = -INF
	var completed_depth: int = 0
	var started_msec: int = Time.get_ticks_msec()
	var context: Dictionary = {
		"deadline": started_msec + int(profile.get("time_budget_msec", SEARCH_BUDGET_MSEC)),
		"nodes": 0,
		"aborted": false
	}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(profile.get("seed", 1))
	var ai_color: String = engine.side_to_move
	var maximum_depth: int = clampi(int(profile.get("maximum_depth", 1)), 1, 4)
	var noise_margin: float = float(profile.get("noise_margin", 0.0))

	for depth in range(1, maximum_depth + 1):
		if _deadline_reached(context):
			break
		context["aborted"] = false
		var depth_result: Dictionary = _search_root(
			engine,
			root_entries,
			depth,
			ai_color,
			context,
			rng,
			noise_margin
		)
		if not bool(depth_result.get("complete", false)):
			break
		best_entry = depth_result.get("entry", best_entry)
		best_score = float(depth_result.get("score", best_score))
		completed_depth = depth

	var elapsed: int = Time.get_ticks_msec() - started_msec
	return {
		"move": best_entry.get("move", fallback.get("move", {})).duplicate(true),
		"promotion_type": str(best_entry.get("promotion_type", "queen")),
		"score": best_score,
		"stats": {
			"rating": int(profile.get("rating", 1200)),
			"depth": completed_depth,
			"nodes": int(context["nodes"]),
			"elapsed_msec": elapsed,
			"maximum_depth": maximum_depth
		}
	}


func _find_best_move_async(engine: BattleEngine, profile: Dictionary) -> Dictionary:
	var legal_moves: Array[Dictionary] = engine.get_legal_moves()
	if legal_moves.is_empty():
		return {"move": {}, "promotion_type": "queen", "stats": {"nodes": 0, "depth": 0}}

	var root_entries: Array[Dictionary] = _ordered_move_variants(engine, legal_moves)
	if root_entries.is_empty():
		return {"move": {}, "promotion_type": "queen", "stats": {"nodes": 0, "depth": 0}}

	var fallback: Dictionary = root_entries[0]
	var best_entry: Dictionary = fallback
	var best_score: float = -INF
	var completed_depth: int = 0
	var started_msec: int = Time.get_ticks_msec()
	var context: Dictionary = {
		"deadline": started_msec + int(profile.get("time_budget_msec", SEARCH_BUDGET_MSEC)),
		"nodes": 0,
		"aborted": false,
		"yield_interval": int(profile.get("web_yield_interval", WEB_YIELD_INTERVAL))
	}
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = int(profile.get("seed", 1))
	var ai_color: String = engine.side_to_move
	var maximum_depth: int = clampi(int(profile.get("maximum_depth", 1)), 1, 4)
	var noise_margin: float = float(profile.get("noise_margin", 0.0))

	for depth in range(1, maximum_depth + 1):
		if _deadline_reached(context):
			break
		context["aborted"] = false
		var depth_result: Dictionary = await _search_root_async(
			engine,
			root_entries,
			depth,
			ai_color,
			context,
			rng,
			noise_margin
		)
		if not bool(depth_result.get("complete", false)):
			break
		best_entry = depth_result.get("entry", best_entry)
		best_score = float(depth_result.get("score", best_score))
		completed_depth = depth

	var elapsed: int = Time.get_ticks_msec() - started_msec
	return {
		"move": best_entry.get("move", fallback.get("move", {})).duplicate(true),
		"promotion_type": str(best_entry.get("promotion_type", "queen")),
		"score": best_score,
		"stats": {
			"rating": int(profile.get("rating", 1200)),
			"depth": completed_depth,
			"nodes": int(context["nodes"]),
			"elapsed_msec": elapsed,
			"maximum_depth": maximum_depth
		}
	}


func _search_root(
	engine: BattleEngine,
	root_entries: Array[Dictionary],
	depth: int,
	ai_color: String,
	context: Dictionary,
	rng: RandomNumberGenerator,
	noise_margin: float
) -> Dictionary:
	var alpha: float = -INF
	var beta: float = INF
	var best_score: float = -INF
	var best_entry: Dictionary = {}
	for entry in root_entries:
		if _deadline_reached(context):
			context["aborted"] = true
			break
		var child: BattleEngine = engine.create_search_copy()
		if child == null or not child.play_generated_move(entry["move"], str(entry["promotion_type"])):
			continue
		var score: float = _minimax(child, depth - 1, alpha, beta, ai_color, 1, context)
		if bool(context["aborted"]):
			break
		if noise_margin > 0.0:
			score += rng.randf_range(-noise_margin, noise_margin)
		if score > best_score:
			best_score = score
			best_entry = entry
		alpha = maxf(alpha, best_score)
	return {
		"complete": not bool(context["aborted"]) and not best_entry.is_empty(),
		"entry": best_entry,
		"score": best_score
	}


func _search_root_async(
	engine: BattleEngine,
	root_entries: Array[Dictionary],
	depth: int,
	ai_color: String,
	context: Dictionary,
	rng: RandomNumberGenerator,
	noise_margin: float
) -> Dictionary:
	var alpha: float = -INF
	var beta: float = INF
	var best_score: float = -INF
	var best_entry: Dictionary = {}
	for entry in root_entries:
		if _deadline_reached(context):
			context["aborted"] = true
			break
		var child: BattleEngine = engine.create_search_copy()
		if child == null or not child.play_generated_move(entry["move"], str(entry["promotion_type"])):
			continue
		var score: float = await _minimax_async(child, depth - 1, alpha, beta, ai_color, 1, context)
		if bool(context["aborted"]):
			break
		if noise_margin > 0.0:
			score += rng.randf_range(-noise_margin, noise_margin)
		if score > best_score:
			best_score = score
			best_entry = entry
		alpha = maxf(alpha, best_score)
	return {
		"complete": not bool(context["aborted"]) and not best_entry.is_empty(),
		"entry": best_entry,
		"score": best_score
	}


func _minimax(
	engine: BattleEngine,
	depth: int,
	alpha_start: float,
	beta_start: float,
	ai_color: String,
	ply: int,
	context: Dictionary
) -> float:
	context["nodes"] = int(context["nodes"]) + 1
	if _deadline_reached(context):
		context["aborted"] = true
		return _evaluate_position(engine.board_model, ai_color)
	if engine.is_game_over:
		return _terminal_score(engine, ai_color, ply)

	# At a quiet leaf we only need one legal move to disprove stalemate.
	# In check, enumerate every evasion so checkmate takes precedence over
	# the automatic 75-move / fivefold draw thresholds.
	if depth <= 0:
		if not engine.is_in_check:
			var quiet_draw: Variant = _search_automatic_draw_score(engine)
			if quiet_draw != null:
				return float(quiet_draw)
			if not engine.has_any_legal_move():
				return 0.0
			return _evaluate_position(engine.board_model, ai_color)
		var leaf_moves: Array[Dictionary] = engine.get_legal_moves()
		if leaf_moves.is_empty():
			return _score_checkmate(engine, ai_color, ply)
		var checked_draw: Variant = _search_automatic_draw_score(engine)
		if checked_draw != null:
			return float(checked_draw)
		return _evaluate_position(engine.board_model, ai_color)

	var moves: Array[Dictionary] = engine.get_legal_moves()
	if moves.is_empty():
		return _score_no_legal_moves(engine, ai_color, ply)
	var automatic_draw: Variant = _search_automatic_draw_score(engine)
	if automatic_draw != null:
		return float(automatic_draw)
	var entries: Array[Dictionary] = _ordered_move_variants(engine, moves)
	var maximizing: bool = engine.side_to_move == ai_color
	var best_score: float = -INF if maximizing else INF
	var alpha: float = alpha_start
	var beta: float = beta_start

	for entry in entries:
		if _deadline_reached(context):
			context["aborted"] = true
			return _evaluate_position(engine.board_model, ai_color)
		var child: BattleEngine = engine.create_search_copy()
		if child == null or not child.play_generated_move(entry["move"], str(entry["promotion_type"])):
			continue
		var score: float = _minimax(child, depth - 1, alpha, beta, ai_color, ply + 1, context)
		if bool(context["aborted"]):
			return score
		if maximizing:
			best_score = maxf(best_score, score)
			alpha = maxf(alpha, best_score)
		else:
			best_score = minf(best_score, score)
			beta = minf(beta, best_score)
		if beta <= alpha:
			break
	return best_score


func _minimax_async(
	engine: BattleEngine,
	depth: int,
	alpha_start: float,
	beta_start: float,
	ai_color: String,
	ply: int,
	context: Dictionary
) -> float:
	context["nodes"] = int(context["nodes"]) + 1
	var interval: int = maxi(1, int(context.get("yield_interval", WEB_YIELD_INTERVAL)))
	if int(context["nodes"]) % interval == 0:
		if _scene_tree == null:
			context["aborted"] = true
			return _evaluate_position(engine.board_model, ai_color)
		await _scene_tree.process_frame
	if _deadline_reached(context):
		context["aborted"] = true
		return _evaluate_position(engine.board_model, ai_color)
	if engine.is_game_over:
		return _terminal_score(engine, ai_color, ply)

	# At a quiet leaf we only need one legal move to disprove stalemate.
	# In check, enumerate every evasion so checkmate takes precedence over
	# the automatic 75-move / fivefold draw thresholds.
	if depth <= 0:
		if not engine.is_in_check:
			var quiet_draw: Variant = _search_automatic_draw_score(engine)
			if quiet_draw != null:
				return float(quiet_draw)
			if not engine.has_any_legal_move():
				return 0.0
			return _evaluate_position(engine.board_model, ai_color)
		var leaf_moves: Array[Dictionary] = engine.get_legal_moves()
		if leaf_moves.is_empty():
			return _score_checkmate(engine, ai_color, ply)
		var checked_draw: Variant = _search_automatic_draw_score(engine)
		if checked_draw != null:
			return float(checked_draw)
		return _evaluate_position(engine.board_model, ai_color)

	var moves: Array[Dictionary] = engine.get_legal_moves()
	if moves.is_empty():
		return _score_no_legal_moves(engine, ai_color, ply)
	var automatic_draw: Variant = _search_automatic_draw_score(engine)
	if automatic_draw != null:
		return float(automatic_draw)
	var entries: Array[Dictionary] = _ordered_move_variants(engine, moves)
	var maximizing: bool = engine.side_to_move == ai_color
	var best_score: float = -INF if maximizing else INF
	var alpha: float = alpha_start
	var beta: float = beta_start

	for entry in entries:
		if _deadline_reached(context):
			context["aborted"] = true
			return _evaluate_position(engine.board_model, ai_color)
		var child: BattleEngine = engine.create_search_copy()
		if child == null or not child.play_generated_move(entry["move"], str(entry["promotion_type"])):
			continue
		var score: float = await _minimax_async(child, depth - 1, alpha, beta, ai_color, ply + 1, context)
		if bool(context["aborted"]):
			return score
		if maximizing:
			best_score = maxf(best_score, score)
			alpha = maxf(alpha, best_score)
		else:
			best_score = minf(best_score, score)
			beta = minf(beta, best_score)
		if beta <= alpha:
			break
	return best_score


func _search_automatic_draw_score(engine: BattleEngine) -> Variant:
	if engine.halfmove_clock >= 150:
		return 0.0
	if int(engine.position_counts.get(engine._position_key(), 1)) >= 5:
		return 0.0
	if engine._win_condition_evaluator.has_insufficient_material(engine.board_model):
		return 0.0
	return null


func _score_no_legal_moves(engine: BattleEngine, ai_color: String, ply: int) -> float:
	if not engine.is_in_check:
		return 0.0
	return _score_checkmate(engine, ai_color, ply)


func _score_checkmate(engine: BattleEngine, ai_color: String, ply: int) -> float:
	return -MATE_SCORE + float(ply) if engine.side_to_move == ai_color else MATE_SCORE - float(ply)


func _ordered_move_variants(engine: BattleEngine, moves: Array[Dictionary]) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	for move in moves:
		var promotions: Array[String] = ["queen"]
		if bool(move.get("is_promotion", false)):
			promotions = PROMOTION_TYPES
		for promotion_type in promotions:
			entries.append({
				"move": move,
				"promotion_type": promotion_type,
				"order_score": _move_order_score(engine, move, promotion_type)
			})
	entries.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return float(a["order_score"]) > float(b["order_score"])
	)
	return entries


## Most Valuable Victim – Least Valuable Attacker ordering.
func _move_order_score(engine: BattleEngine, move: Dictionary, promotion_type: String) -> float:
	var board: BoardModel = engine.board_model
	var target: Vector2i = move.get("to", Vector2i(-1, -1))
	if bool(move.get("is_en_passant", false)):
		target = move.get("en_passant_capture_position", target)
	var victim = board.get_piece_at(target)
	var attacker_type: String = str(move.get("piece_type", ""))
	var attacker_value: float = _material_value(board, attacker_type)
	if victim != null:
		return 100000.0 + _material_value(board, victim.type_id) * 10.0 - attacker_value
	if bool(move.get("is_promotion", false)):
		return 90000.0 + _material_value(board, promotion_type)
	if bool(move.get("is_castling", false)):
		return 500.0
	return 0.0


func _terminal_score(engine: BattleEngine, ai_color: String, ply: int) -> float:
	if engine.current_status == "CHECKMATE":
		var winner: String = str(engine.game_over_result.get("winner_color", ""))
		return MATE_SCORE - float(ply) if winner == ai_color else -MATE_SCORE + float(ply)
	return 0.0


func _evaluate_position(board: BoardModel, ai_color: String) -> float:
	if board == null:
		return 0.0
	var endgame_material: float = 0.0
	for piece in board.pieces.values():
		var definition: Dictionary = board.get_piece_definition(piece.type_id)
		if not bool(definition.get("is_royal", false)):
			endgame_material += _material_value(board, piece.type_id)
	var endgame: bool = endgame_material <= 2600.0
	var score: float = 0.0
	for piece in board.pieces.values():
		var material: float = _material_value(board, piece.type_id)
		var positional: float = _piece_square_bonus(board, piece, endgame)
		var signed_value: float = material + positional
		score += signed_value if piece.color == ai_color else -signed_value
	return score


func _piece_square_bonus(board: BoardModel, piece, endgame: bool) -> float:
	var width: int = maxi(1, board.board_width)
	var height: int = maxi(1, board.board_height)
	var center_x: float = float(width - 1) * 0.5
	var center_y: float = float(height - 1) * 0.5
	var norm_x: float = maxf(1.0, center_x)
	var norm_y: float = maxf(1.0, center_y)
	var distance_x: float = absf(float(piece.origin_pos.x) - center_x) / norm_x
	var distance_y: float = absf(float(piece.origin_pos.y) - center_y) / norm_y
	var centrality: float = clampf(1.0 - (distance_x + distance_y) * 0.5, 0.0, 1.0)
	var advance: float = float(piece.origin_pos.y) / float(maxi(1, height - 1))
	if piece.color == "b":
		advance = 1.0 - advance

	match piece.type_id:
		"pawn":
			return advance * 18.0 + centrality * 4.0
		"knight":
			return centrality * 22.0
		"bishop":
			return centrality * 14.0
		"rook":
			return advance * 2.0 + centrality * 4.0
		"queen":
			return centrality * 7.0
		"king":
			return centrality * (18.0 if endgame else -13.0)
		_:
			return centrality * 10.0


func _material_value(board: BoardModel, type_id: String) -> float:
	var definition: Dictionary = board.get_piece_definition(type_id)
	if definition.is_empty():
		return 100.0
	var configured_value: Variant = definition.get("material_value", null)
	if (typeof(configured_value) == TYPE_INT or typeof(configured_value) == TYPE_FLOAT) and float(configured_value) >= 0.0:
		return float(configured_value)
	if CLASSIC_MATERIAL_VALUES.has(type_id):
		return float(CLASSIC_MATERIAL_VALUES[type_id])

	# Generic fallback for custom pieces: movement options influence their value.
	var step_vectors: Variant = definition.get("step_vectors", [])
	var slide_vectors: Variant = definition.get("slide_vectors", [])
	var capture_vectors: Variant = definition.get("capture_vectors", [])
	var step_count: int = step_vectors.size() if step_vectors is Array else 0
	var slide_count: int = slide_vectors.size() if slide_vectors is Array else 0
	var capture_count: int = capture_vectors.size() if capture_vectors is Array else 0
	var mobility_value: float = 100.0 + float(step_count * 18 + slide_count * 42 + capture_count * 12)
	return clampf(mobility_value, 100.0, 900.0)


func _deadline_reached(context: Dictionary) -> bool:
	return Time.get_ticks_msec() >= int(context.get("deadline", 0))
