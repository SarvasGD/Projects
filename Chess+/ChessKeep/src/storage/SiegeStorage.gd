extends RefCounted
class_name SiegeStorage

## Local player fortress assignments and the last 20 locally completed AI raids.
## Online results remain a separate future source and must be server-verified.

const DEFAULT_PATH: String = "user://siege.json"
const SCHEMA_VERSION: int = 1
const DeckStorageScript = preload("res://src/storage/DeckStorage.gd")

var storage_path: String = DEFAULT_PATH
var last_error: String = ""
var _fortresses: Dictionary = {}
var _chronicle: Array[Dictionary] = []


func _init(path: String = DEFAULT_PATH) -> void:
	storage_path = path
	load_storage()


func load_storage() -> bool:
	last_error = ""
	_fortresses.clear()
	_chronicle.clear()
	if not FileAccess.file_exists(storage_path):
		return true

	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(storage_path))
	if not parsed is Dictionary or int(parsed.get("schema_version", 0)) != SCHEMA_VERSION:
		return _fail("Файл Осады повреждён или имеет неподдерживаемую версию.")

	var raw_fortresses: Variant = parsed.get("active_fortresses", {})
	var raw_chronicle: Variant = parsed.get("chronicle", [])
	if not raw_fortresses is Dictionary or not raw_chronicle is Array:
		return _fail("В файле Осады отсутствуют корректные разделы данных.")

	var loaded: Dictionary = {}
	for raw_limit in raw_fortresses:
		var move_limit: int = int(raw_limit)
		var normalized: Dictionary = _normalize_fortress(move_limit, raw_fortresses[raw_limit])
		if normalized.is_empty():
			return _fail("Защитная крепость для лимита %d не прошла проверку." % move_limit)
		loaded[str(move_limit)] = normalized

	var history: Array[Dictionary] = []
	for entry in raw_chronicle:
		if not entry is Dictionary:
			continue
		var source: String = str(entry.get("source", ""))
		var score: float = float(entry.get("score", -1.0))
		var valid_source: bool = source == "local_ai" or bool(entry.get("verified_online", false))
		if (
			valid_source
			and not str(entry.get("target_id", "")).is_empty()
			and (score == 0.0 or score == 0.5 or score == 1.0)
		):
			history.append(entry.duplicate(true))
	_fortresses = loaded
	_chronicle = history.slice(maxi(0, history.size() - 20))
	return true


func get_active_fortress(move_limit: int) -> Dictionary:
	return _fortresses.get(str(move_limit), {}).duplicate(true)


func get_assigned_limits(max_unlocked_moves: int) -> Array[int]:
	var result: Array[int] = []
	for move_limit in range(Constants.MIN_HANDICAP_MOVES, mini(max_unlocked_moves, Constants.MAX_COMPETITIVE_MOVES) + 1):
		if _fortresses.has(str(move_limit)):
			result.append(move_limit)
	return result


func assign_active_fortress(move_limit: int, deck: Dictionary) -> bool:
	last_error = ""
	if move_limit < Constants.MIN_HANDICAP_MOVES or move_limit > Constants.MAX_COMPETITIVE_MOVES:
		return _fail("Защитный слот доступен для лимита 4–36.")
	var normalized: Dictionary = _normalize_fortress(move_limit, deck)
	if normalized.is_empty():
		return _fail("Выбранное построение должно быть валидным построением Чёрных с таким же лимитом ходов.")

	var previous: Dictionary = _fortresses.duplicate(true)
	_fortresses[str(move_limit)] = normalized
	if not _save():
		_fortresses = previous
		return _fail("Не удалось сохранить назначение защитной крепости.")
	return true


func remove_active_fortress(move_limit: int) -> bool:
	last_error = ""
	if not _fortresses.has(str(move_limit)):
		return false
	var previous: Dictionary = _fortresses.duplicate(true)
	_fortresses.erase(str(move_limit))
	if not _save():
		_fortresses = previous
		return _fail("Не удалось сохранить удаление защитной крепости.")
	return true


## Local AI matches are stored honestly as local_ai, never as verified_online.
func record_raid_result(entry: Dictionary) -> bool:
	last_error = ""
	var source: String = str(entry.get("source", ""))
	var score: float = float(entry.get("score", -1.0))
	var valid_source: bool = source == "local_ai" or (
		source == "online" and bool(entry.get("verified_online", false))
	)
	if not valid_source:
		return _fail("Для локального рейда нужен source=local_ai; онлайн-результат требует серверного подтверждения.")
	if (
		str(entry.get("target_id", "")).is_empty()
		or (score != 0.0 and score != 0.5 and score != 1.0)
	):
		return _fail("В результате рейда отсутствует идентификатор цели или корректный исход.")

	var previous: Array[Dictionary] = _chronicle.duplicate(true)
	_chronicle.append(entry.duplicate(true))
	if _chronicle.size() > 20:
		_chronicle = _chronicle.slice(_chronicle.size() - 20)
	if not _save():
		_chronicle = previous
		return _fail("Не удалось сохранить хронику Осады.")
	return true


func get_chronicle() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in _chronicle:
		result.append(entry.duplicate(true))
	return result


func _normalize_fortress(move_limit: int, deck: Variant) -> Dictionary:
	if not deck is Dictionary:
		return {}
	if (
		move_limit < Constants.MIN_HANDICAP_MOVES
		or move_limit > Constants.MAX_COMPETITIVE_MOVES
		or str(deck.get("color", "")) != "b"
		or int(deck.get("moves_limit", -1)) != move_limit
	):
		return {}
	var clean_name: String = str(deck.get("name", "")).strip_edges()
	if clean_name.is_empty() or clean_name.length() > 40:
		return {}
	var validator = DeckStorageScript.new()
	var validation: Dictionary = validator.validate_sequence(
		"b",
		move_limit,
		deck.get("moves_sequence", [])
	)
	if not bool(validation.get("ok", false)):
		return {}
	return {
		"name": clean_name,
		"color": "b",
		"moves_limit": move_limit,
		"moves_sequence": validation["moves_sequence"]
	}


func _save() -> bool:
	var payload: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"active_fortresses": _fortresses,
		"chronicle": _chronicle
	}
	var file := FileAccess.open(storage_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	var ok: bool = file.get_error() == OK
	file.close()
	return ok


func _fail(message: String) -> bool:
	last_error = message
	return false
