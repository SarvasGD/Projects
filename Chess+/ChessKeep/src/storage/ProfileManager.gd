extends Node

## Persistent local player profile and ranked handicap progression.
## Test/setup and local Hotseat matches must never call record_ranked_match().

const DEFAULT_PROFILE_PATH: String = "user://profile.json"
const PROFILE_SCHEMA_VERSION: int = 1
const DEFAULT_RATING: int = 1000
const ELO_K_FACTOR: int = 32

signal profile_updated

var storage_path: String = DEFAULT_PROFILE_PATH
var rating: int = DEFAULT_RATING
var unlocked_max_moves: int = Constants.MIN_HANDICAP_MOVES
var wins: int = 0
var losses: int = 0
var draws: int = 0
var rated_matches: int = 0
var board_view_mode: String = "2d"


func _init(path: String = DEFAULT_PROFILE_PATH) -> void:
	storage_path = path


func _ready() -> void:
	load_profile()


func load_profile() -> bool:
	if not FileAccess.file_exists(storage_path):
		_reset_profile()
		return save_profile()

	var file: FileAccess = FileAccess.open(storage_path, FileAccess.READ)
	if file == null:
		push_warning("ProfileManager: cannot open profile for reading: %s" % storage_path)
		return false

	var parser: JSON = JSON.new()
	var parse_error: Error = parser.parse(file.get_as_text())
	file.close()
	if parse_error != OK or typeof(parser.data) != TYPE_DICTIONARY:
		push_warning("ProfileManager: profile JSON is invalid; defaults kept without overwriting the file.")
		return false

	var data: Dictionary = parser.data
	var schema_version: int = int(data.get("schema_version", PROFILE_SCHEMA_VERSION))
	if schema_version > PROFILE_SCHEMA_VERSION:
		push_warning("ProfileManager: profile schema is newer than this game version.")
		return false

	rating = maxi(0, int(data.get("rating", DEFAULT_RATING)))
	unlocked_max_moves = clampi(
		int(data.get("unlocked_max_moves", Constants.MIN_HANDICAP_MOVES)),
		Constants.MIN_HANDICAP_MOVES,
		Constants.MAX_COMPETITIVE_MOVES
	)

	var raw_stats: Variant = data.get("stats", {})
	var stats: Dictionary = raw_stats if typeof(raw_stats) == TYPE_DICTIONARY else {}
	wins = maxi(0, int(stats.get("wins", 0)))
	losses = maxi(0, int(stats.get("losses", 0)))
	draws = maxi(0, int(stats.get("draws", 0)))
	rated_matches = maxi(0, int(stats.get("rated_matches", wins + losses + draws)))
	board_view_mode = "3d" if str(data.get("board_view_mode", "2d")).to_lower() == "3d" else "2d"
	profile_updated.emit()
	return true


func save_profile() -> bool:
	var file: FileAccess = FileAccess.open(storage_path, FileAccess.WRITE)
	if file == null:
		push_error("ProfileManager: cannot open profile for writing: %s" % storage_path)
		return false

	file.store_string(JSON.stringify(_serialize_profile(), "\t"))
	file.flush()
	var write_error: Error = file.get_error()
	file.close()
	if write_error != OK:
		push_error("ProfileManager: failed to write profile: %s" % storage_path)
		return false
	return true


## Read the user's persisted renderer preference.
func get_board_view_mode() -> String:
	return board_view_mode


## Persist the renderer preference without changing the profile progression schema.
func set_board_view_mode(mode: String) -> bool:
	var normalized: String = "3d" if mode.to_lower() == "3d" else "2d"
	if normalized == board_view_mode:
		return true
	var previous_mode: String = board_view_mode
	board_view_mode = normalized
	if not save_profile():
		board_view_mode = previous_mode
		return false
	profile_updated.emit()
	return true


## Standard Elo update. score is 1.0 for a win, 0.5 for a draw, 0.0 for a loss.
func calculate_elo_change(
	player_rating: int,
	opponent_rating: int,
	score: float,
	k_factor: int = ELO_K_FACTOR
) -> int:
	var expected_score: float = 1.0 / (
		1.0 + pow(10.0, float(opponent_rating - player_rating) / 400.0)
	)
	return int(round(float(k_factor) * (score - expected_score)))


## Call only after a completed ranked match with a verified opponent rating and move limit.
## Eligibility is evaluated against the player's pre-match rating.
func record_ranked_match(
	opponent_rating: int,
	score: float,
	match_moves_limit: int
) -> Dictionary:
	if (
		opponent_rating < 0
		or (score != 0.0 and score != 0.5 and score != 1.0)
		or match_moves_limit < Constants.MIN_HANDICAP_MOVES
		or match_moves_limit > Constants.MAX_COMPETITIVE_MOVES
	):
		return {"ok": false, "reason": "invalid_match_result"}

	var rating_before: int = rating
	var moves_before: int = unlocked_max_moves
	var rating_change: int = calculate_elo_change(rating_before, opponent_rating, score)
	var unlocked_new_move: bool = (
		score == 1.0
		and match_moves_limit == moves_before
		and opponent_rating >= rating_before - 50
		and moves_before < Constants.MAX_COMPETITIVE_MOVES
	)

	rating = maxi(0, rating_before + rating_change)
	rated_matches += 1
	if score == 1.0:
		wins += 1
	elif score == 0.0:
		losses += 1
	else:
		draws += 1

	if unlocked_new_move:
		unlocked_max_moves += 1

	if not save_profile():
		rating = rating_before
		unlocked_max_moves = moves_before
		rated_matches -= 1
		if score == 1.0:
			wins -= 1
		elif score == 0.0:
			losses -= 1
		else:
			draws -= 1
		return {"ok": false, "reason": "profile_save_failed"}

	profile_updated.emit()
	return {
		"ok": true,
		"rating_before": rating_before,
		"rating_after": rating,
		"rating_change": rating_change,
		"moves_before": moves_before,
		"moves_after": unlocked_max_moves,
		"unlocked_new_move": unlocked_new_move
	}


## UI-facing summary for the current named plateau and the next named milestone.
func get_progress_summary() -> Dictionary:
	var thresholds: Array = Constants.GOLDEN_PLATEAUS.keys()
	thresholds.sort()

	var current_plateau_name: String = ""
	var next_plateau_name: String = ""
	var next_plateau_moves: int = 0
	for raw_threshold in thresholds:
		var threshold: int = int(raw_threshold)
		var plateau_name: String = str(Constants.GOLDEN_PLATEAUS[threshold])
		if unlocked_max_moves >= threshold:
			current_plateau_name = plateau_name
		elif next_plateau_moves == 0:
			next_plateau_moves = threshold
			next_plateau_name = plateau_name

	return {
		"rating": rating,
		"unlocked_max_moves": unlocked_max_moves,
		"max_moves": Constants.MAX_COMPETITIVE_MOVES,
		"current_plateau_name": current_plateau_name,
		"next_plateau_name": next_plateau_name,
		"next_plateau_moves": next_plateau_moves,
		"wins_to_next_plateau": maxi(0, next_plateau_moves - unlocked_max_moves),
		"wins": wins,
		"losses": losses,
		"draws": draws,
		"rated_matches": rated_matches
	}


func _reset_profile() -> void:
	rating = DEFAULT_RATING
	unlocked_max_moves = Constants.MIN_HANDICAP_MOVES
	wins = 0
	losses = 0
	draws = 0
	rated_matches = 0
	board_view_mode = "2d"


func _serialize_profile() -> Dictionary:
	return {
		"schema_version": PROFILE_SCHEMA_VERSION,
		"rating": rating,
		"unlocked_max_moves": unlocked_max_moves,
		"board_view_mode": board_view_mode,
		"stats": {
			"wins": wins,
			"losses": losses,
			"draws": draws,
			"rated_matches": rated_matches
		}
	}
