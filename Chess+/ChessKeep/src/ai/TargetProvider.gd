extends RefCounted
class_name TargetProvider

## Offline MVP target generator. Every target is a deterministic local AI fortress,
## built and validated by BotDirector; it never represents a real player.

const BotDirectorScript = preload("res://src/ai/BotDirector.gd")
const SetupEngineScript = preload("res://src/core/SetupEngine.gd")
const CollisionResolverScript = preload("res://src/core/CollisionResolver.gd")
const BattleEngineScript = preload("res://src/core/BattleEngine.gd")
const MIN_RATING: int = 600
const MAX_RATING: int = 2400
const ARCHETYPE_NAMES: Dictionary = {
	"monolithic_fortress": "Монолит",
	"porous_artillery": "Артиллерия",
	"quick_aggressive_thrust": "Быстрый натиск",
	"flank_fist": "Фланговый кулак",
	"fianchetto": "Фианкетто"
}


func fetch_targets(player_rating: int, move_limit: int) -> Dictionary:
	if move_limit < Constants.MIN_HANDICAP_MOVES or move_limit > Constants.MAX_COMPETITIVE_MOVES:
		return _failure("invalid_move_limit", "Уровень гандикапа должен находиться в диапазоне 4–36.")

	var director = BotDirectorScript.new()
	if director.presets.is_empty() and not director.load_presets():
		return _failure("preset_registry_unavailable", director.last_error)

	var target_limits: Array[int] = _get_target_move_limits(move_limit)
	var rating_offsets: Array[int] = [-150, 0, 150]
	var targets: Array[Dictionary] = []
	var used_archetypes: Dictionary = {}

	for index in range(3):
		var generated: Dictionary = {}
		var chosen_seed: int = 0
		for attempt in range(100):
			var seed: int = 731_000 + move_limit * 101 + index * 1_003 + attempt
			var candidate: Dictionary = director.build_setup(
				"b",
				target_limits[index],
				false,
				null,
				seed
			)
			if not bool(candidate.get("ok", false)):
				continue
			var archetype: String = str(candidate.get("archetype", ""))
			if archetype.is_empty() or used_archetypes.has(archetype):
				continue
			var baseline_white = SetupEngineScript.new("w")
			var collision = CollisionResolverScript.new()
			var opening_result: String = collision.evaluate_collision(
				baseline_white,
				candidate.get("setup")
			)
			if opening_result != CollisionResolverScript.CLEAN_START and opening_result != CollisionResolverScript.WHITE_IN_CHECK:
				continue
			var opening_engine = BattleEngineScript.new(collision.last_merged_board)
			if opening_engine.is_game_over:
				continue
			generated = candidate
			chosen_seed = seed
			break

		if generated.is_empty():
			return _failure(
				"target_generation_failed",
				"Не удалось собрать три разные валидные AI-крепости из локальных пресетов."
			)

		var archetype_id: String = str(generated.get("archetype", ""))
		used_archetypes[archetype_id] = true
		var safe_rating: int = clampi(
			player_rating + rating_offsets[index],
			MIN_RATING,
			MAX_RATING
		)
		var archetype_name: String = str(ARCHETYPE_NAMES.get(archetype_id, archetype_id))
		targets.append({
			"id": "local-ai-%d-%s" % [index + 1, archetype_id],
			"source": "local_ai",
			"name": "Крепость · %s" % archetype_name,
			"badge": "ИИ",
			"archetype": archetype_id,
			"archetype_name": archetype_name,
			"family": str(generated.get("family", "")),
			"rating": safe_rating,
			"moves_limit": target_limits[index],
			"seed": chosen_seed,
			"preset_id": str(generated.get("preset_id", "")),
			"scout_available": true
		})

	return {
		"ok": true,
		"source": "local_ai",
		"targets": targets
	}


func _get_target_move_limits(player_limit: int) -> Array[int]:
	if player_limit <= 8:
		return [4, 8, 16]
	if player_limit <= 16:
		return [4, player_limit, mini(36, player_limit + 8)]
	if player_limit <= 28:
		return [player_limit - 4, player_limit, player_limit + 4]
	return [player_limit - 8, player_limit - 4, player_limit]


func _failure(code: String, message: String) -> Dictionary:
	return {
		"ok": false,
		"code": code,
		"message": message,
		"targets": []
	}
