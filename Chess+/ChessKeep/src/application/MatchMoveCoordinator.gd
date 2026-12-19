extends RefCounted
class_name MatchMoveCoordinator

const BattleMoveResultScript = preload("res://src/application/BattleMoveResult.gd")


## Captures only the piece data needed to build a renderer animation delta.
## The returned snapshot is transient and never becomes a second board state.
func capture_positions(board_model: BoardModel) -> Dictionary:
	var positions: Dictionary = {}
	if board_model == null:
		return positions
	for piece_id in board_model.pieces:
		var piece = board_model.get_piece(str(piece_id))
		if piece == null:
			continue
		positions[piece.id] = {
			"position": piece.origin_pos,
			"type_id": piece.type_id,
			"color": piece.color
		}
	return positions


## Converts a before-snapshot and the current authoritative board into renderer move data.
func build_animation_moves(
	board_model: BoardModel,
	before_positions: Dictionary
) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if board_model == null:
		return result
	for piece_id in board_model.pieces:
		var piece = board_model.get_piece(str(piece_id))
		if piece == null:
			continue
		var previous: Dictionary = before_positions.get(piece.id, {})
		if previous.is_empty() or previous["position"] == piece.origin_pos:
			continue
		result.append({
			"id": piece.id,
			"from": previous["position"],
			"to": piece.origin_pos,
			"type_id": piece.type_id,
			"color": piece.color
		})
	return result


## Applies one live Phase 2 command through BattleEngine and returns its animation delta.
## Legality, turn order, promotion rules, clocks, history and game-over remain in BattleEngine.
func commit_battle_move(
	engine: BattleEngine,
	piece_id: String,
	target: Vector2i,
	promotion_type: String
) -> BattleMoveResult:
	var result: BattleMoveResult = BattleMoveResultScript.new()
	if engine == null or engine.is_game_over or engine.board_model == null:
		return result

	var before_positions: Dictionary = capture_positions(engine.board_model)
	if not engine.try_move(piece_id, target, promotion_type):
		return result

	result.accepted = true
	result.animated_moves = build_animation_moves(engine.board_model, before_positions)
	return result
