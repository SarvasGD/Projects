extends RefCounted
class_name CollisionResolver

## Combines the two independently authored setup halves and classifies opening checks.

const BoardModelScript = preload("res://src/core/BoardModel.gd")
const BattleEngineScript = preload("res://src/core/BattleEngine.gd")

const CLEAN_START: String = "CLEAN_START"
const WHITE_IN_CHECK: String = "WHITE_IN_CHECK"
const BLACK_IN_CHECK_MATE: String = "BLACK_IN_CHECK_MATE"
const MUTUAL_CHECK_PARADOX: String = "MUTUAL_CHECK_PARADOX"
const INVALID_SETUP: String = "INVALID_SETUP"

var last_merged_board: BoardModel
var last_fen: String = ""


## Merge White's lower half and Black's upper half into one BoardModel.
## Source pieces, movement flags, modifiers, terrain and zone tags are preserved.
func merge_setups(white_setup: SetupEngine, black_setup: SetupEngine) -> BoardModel:
	last_merged_board = null
	last_fen = ""

	if white_setup == null or black_setup == null:
		push_error("CollisionResolver: both setup engines are required.")
		return null
	if white_setup.color != "w" or black_setup.color != "b":
		push_error("CollisionResolver: expected a White setup and a Black setup.")
		return null

	var white_board: BoardModel = white_setup.board_model
	var black_board: BoardModel = black_setup.board_model
	if white_board == null or black_board == null:
		push_error("CollisionResolver: setup engine has no BoardModel.")
		return null
	if (
		white_board.board_width != black_board.board_width
		or white_board.board_height != black_board.board_height
	):
		push_error("CollisionResolver: setup board dimensions do not match.")
		return null
	if not white_board.databases_loaded or not black_board.databases_loaded:
		push_error("CollisionResolver: both setup databases must be loaded.")
		return null
	if not _registries_are_compatible(white_board, black_board):
		push_error("CollisionResolver: piece or terrain registries differ between setups.")
		return null

	var merged: BoardModel = BoardModelScript.new(white_board.board_width, white_board.board_height)
	if not merged.databases_loaded:
		return null
	merged.piece_definitions = white_board.piece_definitions.duplicate(true)
	merged.terrain_definitions = white_board.terrain_definitions.duplicate(true)

	var half_height: int = int(merged.board_height / 2)
	for y in range(merged.board_height):
		for x in range(merged.board_width):
			var position: Vector2i = Vector2i(x, y)
			var source_board: BoardModel = white_board if y < half_height else black_board
			var source_cell = source_board.get_cell(position)
			var zone_tags: Array[String] = []
			for tag in source_cell.zone_tags:
				zone_tags.append(str(tag))
			if not merged.set_zone_tags(position, zone_tags):
				return null
			if source_cell.terrain_id != "NORMAL":
				if not merged.set_terrain(position, source_cell.terrain_id):
					push_error("CollisionResolver: could not copy terrain '%s' at %s." % [source_cell.terrain_id, position])
					return null

	if not _copy_side_pieces(white_board, merged, "w"):
		return null
	if not _copy_side_pieces(black_board, merged, "b"):
		return null
	if not _has_exactly_one_royal(merged, "w") or not _has_exactly_one_royal(merged, "b"):
		push_error("CollisionResolver: each side must contain exactly one royal piece.")
		return null

	last_merged_board = merged
	last_fen = generate_fen(merged)
	return merged


## Evaluate the opening geometry after the two setup halves are joined.
func evaluate_collision(white_setup: SetupEngine, black_setup: SetupEngine) -> String:
	var merged: BoardModel = merge_setups(white_setup, black_setup)
	if merged == null:
		return INVALID_SETUP

	var battle_engine = BattleEngineScript.new(merged, "CHECKMATE", BattleEngineScript.DEFAULT_CLOCK_SECONDS, BattleEngineScript.DEFAULT_INCREMENT_SECONDS, false)
	var white_in_check: bool = battle_engine.is_king_attacked("w")
	var black_in_check: bool = battle_engine.is_king_attacked("b")

	if white_in_check and black_in_check:
		return MUTUAL_CHECK_PARADOX
	if white_in_check:
		return WHITE_IN_CHECK
	if black_in_check:
		return BLACK_IN_CHECK_MATE
	return CLEAN_START


## Generate standard six-field FEN for an 8x8 combined position.
## Phase 1 always hands the first move to White; en-passant is not available.
func generate_fen(position: BoardModel) -> String:
	if position == null or position.board_width != 8 or position.board_height != 8:
		return ""

	var fen_ranks: Array[String] = []
	for rank in range(7, -1, -1):
		var rank_text: String = ""
		var empty_count: int = 0
		for file_index in range(8):
			var piece = position.get_piece_at(Vector2i(file_index, rank))
			if piece == null:
				empty_count += 1
				continue

			if empty_count > 0:
				rank_text += str(empty_count)
				empty_count = 0
			var definition: Dictionary = position.get_piece_definition(piece.type_id)
			var symbol: String = str(definition.get("fen_symbol", ""))
			if symbol.length() != 1:
				return ""
			rank_text += symbol.to_upper() if piece.color == "w" else symbol.to_lower()

		if empty_count > 0:
			rank_text += str(empty_count)
		fen_ranks.append(rank_text)

	var castling_rights: String = get_castling_rights(position)
	return "%s w %s - 0 1" % [_join_fen_ranks(fen_ranks), castling_rights]


## Return KQkq in canonical order, based on the king/rook positions and has_moved flags.
func get_castling_rights(position: BoardModel) -> String:
	if position == null or position.board_width != 8 or position.board_height != 8:
		return ""

	var rights: String = ""
	if _has_castling_right(position, "w", 7):
		rights += "K"
	if _has_castling_right(position, "w", 0):
		rights += "Q"
	if _has_castling_right(position, "b", 7):
		rights += "k"
	if _has_castling_right(position, "b", 0):
		rights += "q"
	return rights if not rights.is_empty() else "-"


func _join_fen_ranks(ranks: Array[String]) -> String:
	var result: String = ""
	for index in range(ranks.size()):
		if index > 0:
			result += "/"
		result += ranks[index]
	return result


func _has_castling_right(position: BoardModel, color: String, rook_file: int) -> bool:
	var home_rank: int = 0 if color == "w" else 7
	var king = position.get_piece_at(Vector2i(4, home_rank))
	var rook = position.get_piece_at(Vector2i(rook_file, home_rank))
	return (
		king != null
		and king.type_id == "king"
		and king.color == color
		and not king.has_moved
		and rook != null
		and rook.type_id == "rook"
		and rook.color == color
		and not rook.has_moved
	)


func _copy_side_pieces(
	source_board: BoardModel,
	target_board: BoardModel,
	piece_color: String
) -> bool:
	for piece in source_board.get_pieces_for_color(piece_color):
		if not _piece_stays_in_its_setup_zone(source_board, piece, piece_color):
			push_error("CollisionResolver: piece '%s' crosses its setup-zone boundary." % piece.id)
			return false

		var cloned_piece = BoardModelScript.PieceInstance.new(
			piece.id,
			piece.type_id,
			piece.color,
			piece.origin_pos,
			piece.size
		)
		cloned_piece.has_moved = piece.has_moved
		cloned_piece.modifiers = piece.modifiers.duplicate()
		if not target_board.add_piece(cloned_piece):
			push_error("CollisionResolver: could not place piece '%s' during board merge." % piece.id)
			return false
	return true


func _piece_stays_in_its_setup_zone(source_board: BoardModel, piece, piece_color: String) -> bool:
	var required_tag: String = (
		Constants.WHITE_SETUP_ZONE if piece_color == "w" else Constants.BLACK_SETUP_ZONE
	)
	for offset_y in range(piece.size.y):
		for offset_x in range(piece.size.x):
			var cell_position: Vector2i = piece.origin_pos + Vector2i(offset_x, offset_y)
			if (
				not source_board.is_inside(cell_position)
				or not source_board.has_zone_tag(cell_position, required_tag)
			):
				return false
	return true


func _has_exactly_one_royal(position: BoardModel, piece_color: String) -> bool:
	var royal_count: int = 0
	for piece in position.get_pieces_for_color(piece_color):
		var definition: Dictionary = position.get_piece_definition(piece.type_id)
		if bool(definition.get("is_royal", false)):
			royal_count += 1
	return royal_count == 1


func _registries_are_compatible(white_board: BoardModel, black_board: BoardModel) -> bool:
	if white_board.piece_definitions != black_board.piece_definitions:
		return false
	return white_board.terrain_definitions == black_board.terrain_definitions
