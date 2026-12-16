extends RefCounted
class_name MatchLaunchRequest

## Typed, in-memory contract passed from a mode screen to MatchScreen.
enum Mode {
	STANDARD,
	HOTSEAT,
	TRAINING,
	SIEGE
}

const ROOT_META_KEY: String = "chess_keep_match_launch_request"

var mode: Mode = Mode.STANDARD
var player_color: String = "w"
var player_moves_limit: int = 20
var ai_moves_limit: int = 16
var ai_rating: int = 1200
var scout_mode: bool = false
var show_fire_lanes: bool = false
var siege_target: Dictionary = {}


func configure_training(settings: Dictionary) -> String:
	var next_player_color: String = str(settings.get("player_color", "w"))
	var next_player_moves: int = int(settings.get("player_moves_limit", 20))
	var next_ai_moves: int = int(settings.get("ai_moves_limit", 16))
	var next_ai_rating: int = int(settings.get("ai_rating", 1200))
	var next_scout_mode: bool = bool(settings.get("scout_mode", false))
	var next_fire_lanes: bool = bool(settings.get("show_fire_lanes", false))

	if next_player_color != "w" and next_player_color != "b":
		return "Выберите цвет игрока."
	if next_player_moves < Constants.MIN_HANDICAP_MOVES or next_player_moves > Constants.MAX_SANDBOX_MOVES:
		return "Лимит игрока должен быть в диапазоне 4–54."
	if next_ai_moves < Constants.MIN_HANDICAP_MOVES or next_ai_moves > Constants.MAX_COMPETITIVE_MOVES:
		return "Лимит ИИ должен быть в диапазоне 4–36."
	if next_ai_rating < 600 or next_ai_rating > 2400 or next_ai_rating % 100 != 0:
		return "Рейтинг ИИ должен быть от 600 до 2400 с шагом 100."

	mode = Mode.TRAINING
	player_color = next_player_color
	player_moves_limit = next_player_moves
	ai_moves_limit = next_ai_moves
	ai_rating = next_ai_rating
	scout_mode = next_scout_mode
	show_fire_lanes = next_fire_lanes
	siege_target.clear()
	return ""


func configure_siege(target: Dictionary, attacker_moves_limit: int, enable_scout: bool) -> String:
	var target_error: String = _get_siege_target_error(target)
	if not target_error.is_empty():
		return target_error
	if attacker_moves_limit < Constants.MIN_HANDICAP_MOVES or attacker_moves_limit > Constants.MAX_COMPETITIVE_MOVES:
		return "Лимит атакующего должен быть в диапазоне 4–36."

	mode = Mode.SIEGE
	player_color = "w"
	player_moves_limit = attacker_moves_limit
	ai_moves_limit = int(target["moves_limit"])
	ai_rating = int(target["rating"])
	scout_mode = enable_scout
	show_fire_lanes = false
	siege_target = target.duplicate(true)
	return ""


func get_validation_error() -> String:
	match mode:
		Mode.STANDARD, Mode.HOTSEAT:
			return ""
		Mode.TRAINING:
			if player_color != "w" and player_color != "b":
				return "Выберите цвет игрока."
			if player_moves_limit < Constants.MIN_HANDICAP_MOVES or player_moves_limit > Constants.MAX_SANDBOX_MOVES:
				return "Лимит игрока должен быть в диапазоне 4–54."
			if ai_moves_limit < Constants.MIN_HANDICAP_MOVES or ai_moves_limit > Constants.MAX_COMPETITIVE_MOVES:
				return "Лимит ИИ должен быть в диапазоне 4–36."
			if ai_rating < 600 or ai_rating > 2400 or ai_rating % 100 != 0:
				return "Рейтинг ИИ должен быть от 600 до 2400 с шагом 100."
			return ""
		Mode.SIEGE:
			var target_error: String = _get_siege_target_error(siege_target)
			if not target_error.is_empty():
				return target_error
			if player_moves_limit < Constants.MIN_HANDICAP_MOVES or player_moves_limit > Constants.MAX_COMPETITIVE_MOVES:
				return "Лимит атакующего должен быть в диапазоне 4–36."
			return ""
	return "Неизвестный режим запуска матча."


func _get_siege_target_error(target: Dictionary) -> String:
	if str(target.get("source", "")) != "local_ai" or str(target.get("id", "")).is_empty():
		return "Выбрана некорректная локальная AI-крепость."
	if (
		not target.has("moves_limit")
		or int(target.get("moves_limit", 0)) < Constants.MIN_HANDICAP_MOVES
		or int(target.get("moves_limit", 0)) > Constants.MAX_COMPETITIVE_MOVES
		or not target.has("rating")
		or int(target.get("rating", 0)) < 600
		or int(target.get("rating", 0)) > 2400
	):
		return "Выбранная AI-крепость содержит недопустимые параметры."
	if (
		not target.has("seed")
		or int(target.get("seed", -1)) < 0
		or str(target.get("archetype", "")).is_empty()
		or str(target.get("preset_id", "")).is_empty()
	):
		return "В конфигурации AI-крепости отсутствуют данные для восстановления пресета."
	return ""
