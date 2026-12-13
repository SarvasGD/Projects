extends RefCounted
class_name TargetProvider

## Contract for asynchronous raid matchmaking.
## The MVP deliberately has no fake/local ranked opponents: GDD requires real player
## fortresses and verified server results. A network-backed provider can implement this API.

func fetch_targets(_player_rating: int, _move_limit: int) -> Dictionary:
	return {
		"ok": false,
		"code": "network_provider_unavailable",
		"message": "Сетевой подбор целей ещё не подключён. Осада станет доступна после серверной интеграции."
	}


func submit_attack(_target_id: String, _white_moves: Array[String], _scout_mode: bool) -> Dictionary:
	return {
		"ok": false,
		"code": "network_provider_unavailable",
		"message": "Рейд не отправлен: нет сетевого сервиса подтверждения результата."
	}


func get_chronicle() -> Array[Dictionary]:
	return []
