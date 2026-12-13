extends Control

const DeckStorageScript = preload("res://src/storage/DeckStorage.gd")
const BoardModelScript = preload("res://src/core/BoardModel.gd")
const SetupEngineScript = preload("res://src/core/SetupEngine.gd")
const ResponsiveLayoutScript = preload("res://src/ui/ResponsiveLayout.gd")

@onready var content_scroll: ScrollContainer = $ContentScroll
@onready var margin_container: MarginContainer = $ContentScroll/MarginContainer
@onready var main_layout: BoxContainer = $ContentScroll/MarginContainer/MainLayout
@onready var board_view: BoardView2D = $ContentScroll/MarginContainer/MainLayout/BoardView
@onready var sidebar: PanelContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar
@onready var name_edit: LineEdit = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/NameEdit
@onready var color_option: OptionButton = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ColorOption
@onready var moves_spin_box: SpinBox = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/MovesRow/MovesSpinBox
@onready var tempo_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/TempoLabel
@onready var slot_list: VBoxContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/SlotsScroll/SlotList
@onready var code_input: TextEdit = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/CodeInput
@onready var status_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/StatusLabel

var storage
var setup_engine
var active_color: String = "w"
var selected_piece_id: String = ""
var selected_moves: Array[Vector2i] = []
var selected_slot_index: int = -1


func _ready() -> void:
	var storage_root: Window = get_tree().root
	var deck_path: String = str(storage_root.get_meta("chess_keep_decks_path", DeckStorageScript.DEFAULT_PATH))
	storage = DeckStorageScript.new(deck_path)
	color_option.add_item("Штурм за Белых", 0)
	color_option.add_item("Оборона за Чёрных", 1)
	color_option.select(0)
	moves_spin_box.min_value = Constants.MIN_HANDICAP_MOVES
	moves_spin_box.max_value = Constants.MAX_SANDBOX_MOVES
	moves_spin_box.step = 1
	moves_spin_box.value = 8
	board_view.square_clicked.connect(_on_board_square_clicked)
	color_option.item_selected.connect(_on_color_selected)
	moves_spin_box.value_changed.connect(_on_moves_limit_changed)
	$ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/SaveButton.pressed.connect(_on_save_pressed)
	$ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DeleteButton.pressed.connect(_on_delete_pressed)
	$ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/EditActions/UndoButton.pressed.connect(_on_undo_pressed)
	$ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/EditActions/ResetButton.pressed.connect(_on_reset_pressed)
	$ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/CodeActions/ExportButton.pressed.connect(_on_export_pressed)
	$ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/CodeActions/ImportButton.pressed.connect(_on_import_pressed)
	$ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/BackButton.pressed.connect(_on_back_pressed)
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	ResponsiveLayoutScript.apply_touch_targets(self)
	_start_setup(active_color, int(moves_spin_box.value))
	_refresh_slots()
	if not storage.last_error.is_empty():
		status_label.text = storage.last_error


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_update_layout()


func _update_layout() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	if size.x > 0.0 and size.y > 0.0:
		viewport_size = size
	var portrait: bool = ResponsiveLayoutScript.is_portrait(viewport_size)
	main_layout.vertical = portrait
	content_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	if portrait:
		var board_side: float = maxf(280.0, viewport_size.x - 48.0)
		board_view.custom_minimum_size = Vector2(board_side, board_side)
		board_view.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		sidebar.custom_minimum_size = Vector2(0.0, 580.0)
		sidebar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		margin_container.add_theme_constant_override("margin_left", 8)
		margin_container.add_theme_constant_override("margin_right", 8)
		margin_container.add_theme_constant_override("margin_top", 8)
		margin_container.add_theme_constant_override("margin_bottom", 8)
	else:
		board_view.custom_minimum_size = Vector2(360.0, 420.0)
		board_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
		sidebar.custom_minimum_size = Vector2(340.0, 620.0)
		sidebar.size_flags_vertical = Control.SIZE_EXPAND_FILL
		margin_container.add_theme_constant_override("margin_left", 12)
		margin_container.add_theme_constant_override("margin_right", 12)
		margin_container.add_theme_constant_override("margin_top", 12)
		margin_container.add_theme_constant_override("margin_bottom", 12)
	ResponsiveLayoutScript.apply_touch_targets(self)


func _start_setup(color: String, limit: int, moves: Array[String] = []) -> bool:
	var candidate = SetupEngineScript.new(color, null, limit)
	if not candidate.load_from_uci(moves):
		status_label.text = "Построение не прошло проверку для выбранного цвета и лимита."
		return false
	active_color = color
	setup_engine = candidate
	selected_piece_id = ""
	selected_moves.clear()
	board_view.set_board_state(setup_engine.board_model, active_color, false, "", [])
	_refresh_tempo()
	_refresh_slots()
	return true


func _on_board_square_clicked(position: Vector2i) -> void:
	if setup_engine == null or setup_engine.remaining_moves <= 0:
		return
	var piece = setup_engine.board_model.get_piece_at(position)
	if not selected_piece_id.is_empty() and selected_moves.has(position):
		if setup_engine.try_move(selected_piece_id, position):
			selected_piece_id = ""
			selected_moves.clear()
			_refresh_board()
			_refresh_tempo()
		return
	if piece != null and piece.color == active_color:
		selected_piece_id = piece.id
		selected_moves = setup_engine.get_legal_moves(piece.id)
	else:
		selected_piece_id = ""
		selected_moves.clear()
	_refresh_board()


func _refresh_board() -> void:
	board_view.set_board_state(
		setup_engine.board_model,
		active_color,
		false,
		selected_piece_id,
		selected_moves
	)


func _refresh_tempo() -> void:
	tempo_label.text = "Осталось темпов: %d / %d" % [
		setup_engine.remaining_moves,
		setup_engine.moves_limit
	]


func _on_color_selected(index: int) -> void:
	var color: String = "w" if index == 0 else "b"
	selected_slot_index = -1
	name_edit.text = ""
	moves_spin_box.value = 8
	_start_setup(color, 8)
	_refresh_slots()


func _on_moves_limit_changed(value: float) -> void:
	if setup_engine == null:
		return
	var sequence: Array[String] = setup_engine.export_moves_uci()
	if sequence.size() > int(value):
		moves_spin_box.value = setup_engine.moves_limit
		status_label.text = "Новый лимит меньше числа ходов в текущем построении."
		return
	_start_setup(active_color, int(value), sequence)


func _on_save_pressed() -> void:
	var result: Dictionary = storage.save_deck(
		name_edit.text,
		active_color,
		setup_engine.moves_limit,
		setup_engine.export_moves_uci(),
		selected_slot_index
	)
	if not bool(result.get("ok", false)):
		status_label.text = str(result.get("error", "Не удалось сохранить построение."))
		return
	selected_slot_index = int(result["slot_index"])
	status_label.text = "Построение сохранено в слот %d из %d." % [
		selected_slot_index + 1,
		DeckStorageScript.MAX_SLOTS_PER_SIDE
	]
	_refresh_slots()


func _on_delete_pressed() -> void:
	if selected_slot_index < 0:
		status_label.text = "Сначала выберите сохранённый слот."
		return
	if not storage.delete_deck(active_color, selected_slot_index):
		status_label.text = storage.last_error
		return
	selected_slot_index = -1
	name_edit.text = ""
	_start_setup(active_color, setup_engine.moves_limit)
	status_label.text = "Построение удалено."
	_refresh_slots()


func _on_undo_pressed() -> void:
	if setup_engine == null:
		return
	var moves: Array[String] = setup_engine.export_moves_uci()
	if moves.is_empty():
		return
	moves.pop_back()
	_start_setup(active_color, setup_engine.moves_limit, moves)


func _on_reset_pressed() -> void:
	selected_slot_index = -1
	name_edit.text = ""
	_start_setup(active_color, setup_engine.moves_limit)
	status_label.text = "Создано новое пустое построение."


func _refresh_slots() -> void:
	for child in slot_list.get_children():
		slot_list.remove_child(child)
		child.queue_free()
	var decks: Array[Dictionary] = storage.list_decks(active_color)
	for index in range(decks.size()):
		var deck: Dictionary = decks[index]
		var button := Button.new()
		button.text = "%02d. %s · %d темпов" % [
			index + 1,
			str(deck.get("name", "Построение")),
			int(deck.get("moves_limit", 0))
		]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 48.0
		button.pressed.connect(_on_slot_selected.bind(index))
		slot_list.add_child(button)
	$ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/SlotsTitle.text = (
		"Сохранённые построения · %d / %d" % [
			decks.size(),
			DeckStorageScript.MAX_SLOTS_PER_SIDE
		]
	)


func _on_slot_selected(slot_index: int) -> void:
	var deck: Dictionary = storage.get_deck(active_color, slot_index)
	if deck.is_empty():
		status_label.text = "Выбранный слот больше не существует."
		return
	var limit: int = int(deck.get("moves_limit", 0))
	if not _start_setup(active_color, limit, deck.get("moves_sequence", [])):
		return
	moves_spin_box.set_value_no_signal(limit)
	name_edit.text = str(deck.get("name", ""))
	selected_slot_index = slot_index
	status_label.text = "Загружен слот %d. Можно изменить ходы и сохранить поверх него." % (slot_index + 1)
	_refresh_slots()


func _on_export_pressed() -> void:
	var deck := {
		"name": name_edit.text if not name_edit.text.strip_edges().is_empty() else "Построение",
		"color": active_color,
		"moves_limit": setup_engine.moves_limit,
		"moves_sequence": setup_engine.export_moves_uci()
	}
	var result: Dictionary = storage.export_data(deck)
	if not bool(result.get("ok", false)):
		status_label.text = str(result.get("error", "Не удалось экспортировать построение."))
		return
	code_input.text = str(result["code"])
	DisplayServer.clipboard_set(code_input.text)
	status_label.text = "Код CK1: скопирован в буфер обмена."


func _on_import_pressed() -> void:
	var result: Dictionary = storage.import_code(code_input.text)
	if not bool(result.get("ok", false)):
		status_label.text = str(result.get("error", "Импорт отклонён."))
		return
	var deck: Dictionary = result["deck"]
	color_option.select(0 if str(deck["color"]) == "w" else 1)
	var imported_color: String = str(deck["color"])
	var limit: int = int(deck["moves_limit"])
	if not _start_setup(imported_color, limit, deck["moves_sequence"]):
		status_label.text = "Код сохранён, но построение не удалось открыть."
		return
	moves_spin_box.set_value_no_signal(limit)
	name_edit.text = str(deck["name"])
	selected_slot_index = int(result["slot_index"])
	status_label.text = "Импортировано в слот %d." % (selected_slot_index + 1)
	_refresh_slots()


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://src/ui/MainMenu.tscn")
