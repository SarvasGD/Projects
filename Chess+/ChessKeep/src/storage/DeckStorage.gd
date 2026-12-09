extends RefCounted
class_name DeckStorage

## Local library of reusable Phase 1 setups.
## The only persisted move representation is UCI, revalidated on every import/load.

const SetupEngineScript = preload("res://src/core/SetupEngine.gd")
const DEFAULT_PATH: String = "user://decks.json"
const SCHEMA_VERSION: int = 1
const MAX_SLOTS_PER_SIDE: int = 15
const SIDES: Array[String] = ["w", "b"]

var storage_path: String = DEFAULT_PATH
var last_error: String = ""
var _library_valid: bool = false
var _decks: Dictionary = {"w": [], "b": []}


func _init(path: String = DEFAULT_PATH) -> void:
	storage_path = path
	load_library()


func load_library() -> bool:
	last_error = ""
	_library_valid = false
	_decks = {"w": [], "b": []}
	if not FileAccess.file_exists(storage_path):
		_library_valid = true
		return true

	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(storage_path))
	if not parsed is Dictionary or int(parsed.get("schema_version", 0)) != SCHEMA_VERSION:
		last_error = "Файл Книги повреждён или имеет неподдерживаемую версию."
		return false

	var stored: Variant = parsed.get("decks", {})
	if not stored is Dictionary:
		last_error = "В файле Книги отсутствует список построений."
		return false

	# Parse into a temporary structure: a bad Black entry must not expose
	# a partially loaded White library.
	var loaded_decks: Dictionary = {"w": [], "b": []}
	for color in SIDES:
		var entries: Variant = stored.get(color, [])
		if not entries is Array or entries.size() > MAX_SLOTS_PER_SIDE:
			last_error = "Некорректный список построений для стороны %s." % color
			return false

		var validated: Array[Dictionary] = []
		for entry in entries:
			if not entry is Dictionary:
				last_error = "В Книге найден некорректный слот."
				return false
			var normalized: Dictionary = _normalize_deck(entry, color)
			if normalized.is_empty():
				last_error = "Построение «%s» не прошло проверку SetupEngine." % str(entry.get("name", ""))
				return false
			validated.append(normalized)
		loaded_decks[color] = validated

	_decks = loaded_decks
	_library_valid = true
	return true

func list_decks(color: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not _library_valid or not SIDES.has(color):
		return result
	for deck in _decks.get(color, []):
		result.append(deck.duplicate(true))
	return result


func get_deck(color: String, slot_index: int) -> Dictionary:
	if not _library_valid or not SIDES.has(color):
		return {}
	var entries: Array = _decks.get(color, [])
	if slot_index < 0 or slot_index >= entries.size():
		return {}
	return entries[slot_index].duplicate(true)


## Saves a new slot when slot_index = -1; otherwise replaces that side's slot.
func save_deck(
	name: String,
	color: String,
	moves_limit: int,
	moves_sequence: Array,
	slot_index: int = -1
) -> Dictionary:
	last_error = ""
	if not _library_valid:
		return _failure("Книга не загружена: исправьте файл decks.json перед сохранением.")
	var clean_name: String = name.strip_edges()
	if clean_name.is_empty():
		return _failure("Укажите название построения.")
	if clean_name.length() > 40:
		return _failure("Название не должно превышать 40 символов.")
	var validation: Dictionary = validate_sequence(color, moves_limit, moves_sequence)
	if not bool(validation.get("ok", false)):
		return _failure(str(validation.get("error", "Построение нелегально.")))

	var entries: Array = _decks.get(color, []).duplicate(true)
	var resolved_index: int = slot_index
	if slot_index == -1:
		if entries.size() >= MAX_SLOTS_PER_SIDE:
			return _failure("В Книге заняты все %d слотов этой стороны." % MAX_SLOTS_PER_SIDE)
		resolved_index = entries.size()
	elif slot_index < 0 or slot_index >= entries.size():
		return _failure("Выбранный слот больше не существует.")

	var deck: Dictionary = {
		"name": clean_name,
		"color": color,
		"moves_limit": moves_limit,
		"moves_sequence": validation["moves_sequence"]
	}
	if resolved_index == entries.size():
		entries.append(deck)
	else:
		entries[resolved_index] = deck

	var previous: Array = _decks[color]
	_decks[color] = entries
	if not _write_library():
		_decks[color] = previous
		return _failure("Не удалось сохранить Книгу: %s." % error_string(FileAccess.get_open_error()))

	return {"ok": true, "slot_index": resolved_index, "deck": deck.duplicate(true)}


func delete_deck(color: String, slot_index: int) -> bool:
	last_error = ""
	if not _library_valid:
		last_error = "Книга не загружена: файл decks.json требует исправления."
		return false
	if not SIDES.has(color):
		last_error = "Неизвестная сторона."
		return false
	var entries: Array = _decks[color].duplicate(true)
	if slot_index < 0 or slot_index >= entries.size():
		last_error = "Выбранный слот больше не существует."
		return false
	entries.remove_at(slot_index)
	var previous: Array = _decks[color]
	_decks[color] = entries
	if not _write_library():
		_decks[color] = previous
		last_error = "Не удалось сохранить изменения Книги."
		return false
	return true


func validate_sequence(color: String, moves_limit: int, moves_sequence: Array) -> Dictionary:
	if not SIDES.has(color):
		return {"ok": false, "error": "Цвет построения должен быть Белым или Чёрным."}
	if moves_limit < Constants.MIN_HANDICAP_MOVES or moves_limit > Constants.MAX_SANDBOX_MOVES:
		return {"ok": false, "error": "Лимит должен находиться в диапазоне 4–54."}
	if moves_sequence.size() > moves_limit:
		return {"ok": false, "error": "Последовательность превышает лимит ходов."}

	var normalized_moves: Array[String] = []
	for move_value in moves_sequence:
		var move_text: String = str(move_value).strip_edges().to_lower()
		if move_text.length() != 4:
			return {"ok": false, "error": "Ходы должны быть UCI-строками вида e2e4."}
		normalized_moves.append(move_text)

	var engine = SetupEngineScript.new(color, null, moves_limit)
	if not engine.load_from_uci(normalized_moves):
		return {"ok": false, "error": "В последовательности есть нелегальный ход."}
	return {"ok": true, "moves_sequence": normalized_moves}


func export_deck(color: String, slot_index: int) -> Dictionary:
	var deck: Dictionary = get_deck(color, slot_index)
	if deck.is_empty():
		return {"ok": false, "error": "Выберите построение для экспорта."}
	return export_data(deck)


func export_data(deck: Dictionary) -> Dictionary:
	var validation: Dictionary = validate_sequence(
		str(deck.get("color", "")),
		int(deck.get("moves_limit", 0)),
		deck.get("moves_sequence", [])
	)
	if not bool(validation.get("ok", false)):
		return {"ok": false, "error": str(validation.get("error", "Построение нелегально."))}
	var export_name: String = str(deck.get("name", "Построение")).strip_edges()
	if export_name.is_empty() or export_name.length() > 40:
		return {"ok": false, "error": "Название должно содержать от 1 до 40 символов."}
	var payload: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"name": export_name,
		"color": str(deck.get("color", "")),
		"moves_limit": int(deck.get("moves_limit", 0)),
		"moves_sequence": validation["moves_sequence"]
	}
	var encoded: String = Marshalls.raw_to_base64(JSON.stringify(payload).to_utf8_buffer())
	return {"ok": true, "code": "CK1:" + encoded}


## Import validates the complete decoded sequence before allocating a library slot.
func import_code(code: String) -> Dictionary:
	last_error = ""
	var clean_code: String = code.strip_edges()
	if not clean_code.begins_with("CK1:"):
		return _failure("Неизвестный формат. Ожидается префикс CK1:.")
	var encoded: String = clean_code.substr(4)
	if encoded.is_empty():
		return _failure("Код построения пуст.")
	var decoded: PackedByteArray = Marshalls.base64_to_raw(encoded)
	if decoded.is_empty():
		return _failure("Не удалось декодировать Base64.")
	var parsed: Variant = JSON.parse_string(decoded.get_string_from_utf8())
	if not parsed is Dictionary or int(parsed.get("schema_version", 0)) != SCHEMA_VERSION:
		return _failure("Код повреждён или версия формата не поддерживается.")

	var imported_color: String = str(parsed.get("color", ""))
	var imported_limit: int = int(parsed.get("moves_limit", 0))
	var imported_moves: Variant = parsed.get("moves_sequence", [])
	if not imported_moves is Array:
		return _failure("В коде отсутствует список ходов.")
	var result: Dictionary = save_deck(
		str(parsed.get("name", "Импортированное построение")),
		imported_color,
		imported_limit,
		imported_moves
	)
	if not bool(result.get("ok", false)):
		return result
	result["imported"] = true
	return result


func get_slot_count(color: String) -> int:
	if not _library_valid or not SIDES.has(color):
		return 0
	return _decks[color].size()


func _normalize_deck(entry: Dictionary, expected_color: String) -> Dictionary:
	var color: String = str(entry.get("color", ""))
	if color != expected_color:
		return {}
	var validation: Dictionary = validate_sequence(
		color,
		int(entry.get("moves_limit", 0)),
		entry.get("moves_sequence", [])
	)
	if not bool(validation.get("ok", false)):
		return {}
	var clean_name: String = str(entry.get("name", "")).strip_edges()
	if clean_name.is_empty() or clean_name.length() > 40:
		return {}
	return {
		"name": clean_name,
		"color": color,
		"moves_limit": int(entry.get("moves_limit", 0)),
		"moves_sequence": validation["moves_sequence"]
	}


func _write_library() -> bool:
	var payload: Dictionary = {
		"schema_version": SCHEMA_VERSION,
		"decks": _decks
	}
	var file := FileAccess.open(storage_path, FileAccess.WRITE)
	if file == null:
		last_error = "Не удалось открыть файл Книги для записи."
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.flush()
	var write_ok: bool = file.get_error() == OK
	file.close()
	return write_ok


func _failure(message: String) -> Dictionary:
	last_error = message
	return {"ok": false, "error": message}
