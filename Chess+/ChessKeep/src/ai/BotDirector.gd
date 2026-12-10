extends RefCounted
class_name BotDirector

## Phase 1 opponent director. Every authored preset is replayed through SetupEngine;
## filler moves are also committed only through SetupEngine.try_move().

const SetupEngineScript = preload("res://src/core/SetupEngine.gd")
const CollisionResolverScript = preload("res://src/core/CollisionResolver.gd")
const PRESET_PATH: String = "res://data/bot_presets.json"

const WHITE: String = "w"
const BLACK: String = "b"
const PLATEAUS = [4, 8, 16, 24, 28, 36]
const REQUIRED_ARCHETYPES = [
	"monolithic_fortress",
	"porous_artillery",
	"quick_aggressive_thrust",
	"flank_fist",
	"fianchetto"
]

var presets: Array[Dictionary] = []
var archetype_catalog: Dictionary = {}
var selection_triangle: Dictionary = {}
var last_error: String = ""


func _init() -> void:
	load_presets()


## Load and structurally validate the data-driven preset registry.
func load_presets() -> bool:
	presets.clear()
	archetype_catalog.clear()
	selection_triangle.clear()
	last_error = ""

	if not FileAccess.file_exists(PRESET_PATH):
		last_error = "Preset registry is missing: %s." % PRESET_PATH
		return false

	var source: String = FileAccess.get_file_as_string(PRESET_PATH)
	var parsed: Variant = JSON.parse_string(source)
	if not parsed is Dictionary:
		last_error = "Preset registry root must be a JSON object."
		return false

	if int(parsed.get("schema_version", 0)) != 1 or str(parsed.get("ruleset", "")) != "classic_setup_v1":
		last_error = "Unsupported bot preset schema or ruleset version."
		return false

	var plateau_data: Variant = parsed.get("golden_plateaus", [])
	if not plateau_data is Array or plateau_data.size() != PLATEAUS.size():
		last_error = "Preset registry golden plateaus do not match Constants."
		return false
	for index in range(PLATEAUS.size()):
		if int(plateau_data[index]) != PLATEAUS[index]:
			last_error = "Preset registry golden plateaus do not match Constants."
			return false

	var archetypes: Variant = parsed.get("archetypes", [])
	if not archetypes is Array or archetypes.size() < 5:
		last_error = "Preset registry must define at least five archetypes."
		return false
	for archetype_variant in archetypes:
		if not archetype_variant is Dictionary:
			last_error = "Archetype entries must be objects."
			return false
		var archetype_id: String = str(archetype_variant.get("id", ""))
		if archetype_id.is_empty() or archetype_catalog.has(archetype_id):
			last_error = "Archetype IDs must be unique and non-empty."
			return false
		archetype_catalog[archetype_id] = archetype_variant.duplicate(true)

	for required_archetype in REQUIRED_ARCHETYPES:
		if not archetype_catalog.has(required_archetype):
			last_error = "Preset registry is missing required archetype: %s." % required_archetype
			return false

	var triangle: Variant = parsed.get("selection_triangle", {})
	if not triangle is Dictionary:
		last_error = "Selection triangle must be an object."
		return false
	selection_triangle = triangle.duplicate(true)
	if (
		str(selection_triangle.get("control", "")) != "combo"
		or str(selection_triangle.get("combo", "")) != "aggro"
		or str(selection_triangle.get("aggro", "")) != "control"
	):
		last_error = "Selection triangle does not match GAME_BALANCE.md."
		return false

	var entries: Variant = parsed.get("presets", [])
	if not entries is Array:
		last_error = "Preset list must be an array."
		return false

	var seen_ids: Dictionary = {}
	for preset_variant in entries:
		if not preset_variant is Dictionary:
			last_error = "Preset entries must be objects."
			presets.clear()
			return false
		var preset: Dictionary = preset_variant.duplicate(true)
		var preset_id: String = str(preset.get("id", ""))
		var preset_color: String = str(preset.get("color", ""))
		var plateau: int = int(preset.get("plateau", 0))
		var archetype_id: String = str(preset.get("archetype", ""))
		var sequence: Variant = preset.get("moves_sequence", [])
		if (
			preset_id.is_empty()
			or seen_ids.has(preset_id)
			or (preset_color != WHITE and preset_color != BLACK)
			or not PLATEAUS.has(plateau)
			or int(preset.get("moves_limit", -1)) != plateau
			or not archetype_catalog.has(archetype_id)
			or not sequence is Array
			or sequence.size() != plateau
		):
			last_error = "Preset '%s' has invalid metadata or move count." % preset_id
			presets.clear()
			return false
		if str(preset.get("family", "")) != str(archetype_catalog[archetype_id].get("family", "")):
			last_error = "Preset '%s' family does not match its archetype." % preset_id
			presets.clear()
			return false
		for move_variant in sequence:
			var move_text: String = str(move_variant).strip_edges().to_lower()
			if move_text.length() != 4:
				last_error = "Preset '%s' contains a malformed UCI move." % preset_id
				presets.clear()
				return false
		seen_ids[preset_id] = true
		presets.append(preset)

	if archetype_catalog.size() != REQUIRED_ARCHETYPES.size() or presets.size() != PLATEAUS.size() * 2 * REQUIRED_ARCHETYPES.size():
		last_error = "Preset registry is incomplete: expected %d entries, found %d." % [
			PLATEAUS.size() * 2 * archetype_catalog.size(),
			presets.size()
		]
		presets.clear()
		return false

	return true


func get_preset_count() -> int:
	return presets.size()


func get_presets() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for preset in presets:
		copy.append(preset.duplicate(true))
	return copy


## Build a complete Phase 1 position. Blind mode deliberately never inspects
## opponent_setup; Recon may classify it and select a counter-family.
func build_setup(
	piece_color: String,
	requested_limit: int,
	scout_mode: bool = false,
	opponent_setup = null,
	seed: int = -1
) -> Dictionary:
	if piece_color != WHITE and piece_color != BLACK:
		return _failure("Bot color must be 'w' or 'b'.")
	if requested_limit < Constants.MIN_HANDICAP_MOVES or requested_limit > Constants.MAX_SANDBOX_MOVES:
		return _failure("Move limit must be between 4 and 54.")
	if presets.is_empty() and not load_presets():
		return _failure(last_error)

	var base_plateau: int = _get_base_plateau(requested_limit)
	if base_plateau <= 0:
		return _failure("No preset plateau supports this move limit.")

	var rng := RandomNumberGenerator.new()
	if seed < 0:
		rng.randomize()
	else:
		rng.seed = seed

	var candidates: Array[Dictionary] = []
	for preset in presets:
		if str(preset.get("color", "")) == piece_color and int(preset.get("plateau", 0)) == base_plateau:
			candidates.append(preset)

	var opponent_archetype: String = ""
	var selected_counter_family: String = ""
	var selection_mode: String = "blind_random"
	# Important: the blind branch does not read or classify the opponent's setup.
	if scout_mode and opponent_setup != null:
		opponent_archetype = classify_setup(opponent_setup)
		var opponent_family: String = _family_for_archetype(opponent_archetype)
		selected_counter_family = str(selection_triangle.get(opponent_family, ""))
		if not selected_counter_family.is_empty():
			var counter_candidates: Array[Dictionary] = []
			for preset in candidates:
				if str(preset.get("family", "")) == selected_counter_family:
					counter_candidates.append(preset)
			if not counter_candidates.is_empty():
				candidates = counter_candidates
				selection_mode = "recon_counter"
			else:
				selection_mode = "recon_random_fallback"
		else:
			selection_mode = "recon_random_fallback"

	if candidates.is_empty():
		return _failure("No bot presets found for %s at plateau %d." % [piece_color, base_plateau])

	var chosen: Dictionary = candidates[rng.randi_range(0, candidates.size() - 1)].duplicate(true)
	var engine = SetupEngineScript.new(piece_color, null, requested_limit)
	if engine.board_model == null:
		return _failure("SetupEngine failed to initialize the bot board.")

	var authored_sequence: Array[String] = []
	for move_variant in chosen.get("moves_sequence", []):
		authored_sequence.append(str(move_variant))
	if not engine.load_from_uci(authored_sequence):
		return _failure("Preset '%s' failed SetupEngine replay." % str(chosen.get("id", "")))

	var authored_move_count: int = engine.export_moves_uci().size()
	var added_moves: int = 0
	while engine.remaining_moves > 0:
		var legal_candidates: Array[Dictionary] = _collect_legal_candidates(engine, rng)
		if legal_candidates.is_empty():
			return _failure(
				"SetupEngine has no legal filler move after %d of %d tempos." % [
					engine.export_moves_uci().size(),
					requested_limit
				]
			)
		var picked: Dictionary = legal_candidates[0]
		if not engine.try_move(str(picked["piece_id"]), picked["target"]):
			return _failure("SetupEngine rejected a generated filler move.")
		added_moves += 1

	return {
		"ok": true,
		"setup": engine,
		"preset_id": str(chosen.get("id", "")),
		"archetype": str(chosen.get("archetype", "")),
		"family": str(chosen.get("family", "")),
		"base_plateau": base_plateau,
		"requested_limit": requested_limit,
		"authored_moves": authored_move_count,
		"added_moves": added_moves,
		"selection_mode": selection_mode,
		"opponent_archetype": opponent_archetype,
		"counter_family": selected_counter_family,
		"moves_sequence": engine.export_moves_uci()
	}


## Read the opponent's actual final shape, rather than assuming it used a bot preset.
func classify_setup(opponent_setup) -> String:
	if opponent_setup == null or opponent_setup.board_model == null:
		return ""
	var color: String = str(opponent_setup.color)
	if color != WHITE and color != BLACK:
		return ""
	var pieces: Array = opponent_setup.board_model.get_pieces_for_color(color)
	var moved_rooks: int = 0
	var fianchetto_bishops: int = 0
	var central_pawns: int = 0
	var flank_pawns: int = 0
	var flank_knights: int = 0
	for piece in pieces:
		var relative_rank: int = (
			int(piece.origin_pos.y) if color == WHITE else 7 - int(piece.origin_pos.y)
		)
		if piece.type_id == "rook" and relative_rank == 1:
			moved_rooks += 1
		elif piece.type_id == "bishop":
			if relative_rank == 1 and (piece.origin_pos.x == 1 or piece.origin_pos.x == 6):
				fianchetto_bishops += 1
		elif piece.type_id == "pawn":
			if piece.origin_pos.x in [3, 4] and relative_rank >= 3:
				central_pawns += 1
			if piece.origin_pos.x in [0, 7] and relative_rank >= 2:
				flank_pawns += 1
		elif piece.type_id == "knight":
			if piece.origin_pos.x in [0, 7] and relative_rank >= 2:
				flank_knights += 1

	if moved_rooks > 0:
		return "porous_artillery"
	if fianchetto_bishops > 0:
		return "fianchetto"
	if central_pawns >= 2:
		return "quick_aggressive_thrust"
	if flank_pawns > 0 or flank_knights > 0:
		return "flank_fist"
	return "monolithic_fortress"


## Mutual-check paradoxes are repaired by rolling the White bot back one
## committed tempo at a time until White's king is no longer attacked.
func resolve_white_paradox(white_setup, black_setup, collision_resolver = null) -> Dictionary:
	if (
		white_setup == null
		or black_setup == null
		or white_setup.color != WHITE
		or black_setup.color != BLACK
	):
		return {"resolved": false, "error": "Expected White and Black setup engines."}

	var resolver = collision_resolver
	if resolver == null:
		resolver = CollisionResolverScript.new()
	var initial_result: String = resolver.evaluate_collision(white_setup, black_setup)
	if initial_result != CollisionResolverScript.MUTUAL_CHECK_PARADOX:
		return {
			"resolved": false,
			"reason": "not_mutual_check",
			"result": initial_result,
			"rolled_back": 0
		}

	var starting_move_count: int = white_setup.export_moves_uci().size()
	var rolled_back: int = 0
	while white_setup.move_history.size() > 1:
		var previous_step: int = white_setup.move_history.size() - 2
		if not white_setup.undo_to_step(previous_step):
			break
		rolled_back += 1
		var collision_result: String = resolver.evaluate_collision(white_setup, black_setup)
		if (
			collision_result == CollisionResolverScript.CLEAN_START
			or collision_result == CollisionResolverScript.BLACK_IN_CHECK_MATE
		):
			return {
				"resolved": true,
				"result": collision_result,
				"rolled_back": rolled_back,
				"remaining_white_moves": white_setup.export_moves_uci().size(),
				"removed_moves": starting_move_count - white_setup.export_moves_uci().size()
			}

	return {
		"resolved": false,
		"reason": "white_remains_in_check",
		"result": resolver.evaluate_collision(white_setup, black_setup),
		"rolled_back": rolled_back,
		"remaining_white_moves": white_setup.export_moves_uci().size()
	}


func _collect_legal_candidates(engine, rng: RandomNumberGenerator) -> Array[Dictionary]:
	var candidates: Array[Dictionary] = []
	var last_moves: Array[String] = engine.export_moves_uci()
	var previous_move: String = last_moves[last_moves.size() - 1] if not last_moves.is_empty() else ""
	for piece in engine.board_model.get_pieces_for_color(engine.color):
		for target in engine.get_legal_moves(piece.id):
			var from_square: String = _position_to_uci_square(piece.origin_pos)
			var to_square: String = _position_to_uci_square(target)
			if from_square.is_empty() or to_square.is_empty():
				continue
			var move_text: String = from_square + to_square
			if (
				not previous_move.is_empty()
				and previous_move.substr(2, 2) == from_square
				and previous_move.substr(0, 2) == to_square
			):
				continue
			var weight: int = rng.randi_range(0, 100)
			if not piece.has_moved:
				weight += 20
			if piece.type_id == "king":
				weight -= 100
			elif piece.type_id == "pawn":
				weight += 12
			elif piece.type_id == "knight" or piece.type_id == "bishop":
				weight += 8
			candidates.append({
				"piece_id": piece.id,
				"target": target,
				"uci": move_text,
				"weight": weight
			})
	candidates.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.get("weight", 0)) > int(b.get("weight", 0))
	)
	return candidates


func _get_base_plateau(requested_limit: int) -> int:
	var result: int = 0
	for plateau in PLATEAUS:
		if plateau <= requested_limit:
			result = plateau
	return result


func _family_for_archetype(archetype_id: String) -> String:
	if not archetype_catalog.has(archetype_id):
		return ""
	return str(archetype_catalog[archetype_id].get("family", ""))


func _position_to_uci_square(position: Vector2i) -> String:
	if position.x < 0 or position.x > 7 or position.y < 0 or position.y > 7:
		return ""
	return String.chr(97 + position.x) + str(position.y + 1)


func _failure(message: String) -> Dictionary:
	last_error = message
	return {"ok": false, "error": message}
