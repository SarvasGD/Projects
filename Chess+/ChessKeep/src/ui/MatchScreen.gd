extends Control

const MatchConfigScript = preload("res://src/core/MatchConfig.gd")
const BoardModelScript = preload("res://src/core/BoardModel.gd")
const SetupEngineScript = preload("res://src/core/SetupEngine.gd")

@onready var main_layout: BoxContainer = $ContentScroll/MarginContainer/MainLayout
@onready var board_view: BoardView2D = $ContentScroll/MarginContainer/MainLayout/BoardView
@onready var color_option: OptionButton = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/ColorOption
@onready var moves_spin_box: SpinBox = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/MovesRow/MovesSpinBox
@onready var scout_check: CheckBox = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/ScoutCheck
@onready var tempo_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/TempoLabel
@onready var status_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/StatusLabel
@onready var move_list: VBoxContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/HistoryScroll/MoveList
@onready var reset_button: Button = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ActionRow/ResetButton
@onready var ready_button: Button = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ActionRow/ReadyButton

var match_config
var board_model
var setup_engine
var active_color: String = "w"
var selected_piece_id: String = ""
var selected_moves: Array[Vector2i] = []


func _ready() -> void:
	match_config = MatchConfigScript.new()
	color_option.add_item("Белые", 0)
	color_option.add_item("Чёрные", 1)
	color_option.select(0)
	moves_spin_box.min_value = Constants.MIN_HANDICAP_MOVES
	moves_spin_box.max_value = Constants.MAX_SANDBOX_MOVES
	moves_spin_box.step = 1
	moves_spin_box.value = match_config.white_moves_limit
	scout_check.button_pressed = match_config.is_defender_visible

	board_view.square_clicked.connect(_on_board_square_clicked)
	color_option.item_selected.connect(_on_color_selected)
	moves_spin_box.value_changed.connect(_on_moves_limit_changed)
	scout_check.toggled.connect(_on_scout_toggled)
	reset_button.pressed.connect(_on_reset_pressed)
	ready_button.pressed.connect(_on_ready_pressed)

	_create_session()
	_update_layout()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_update_layout()


func _update_layout() -> void:
	main_layout.vertical = size.x < size.y * 1.05


func _create_session() -> void:
	selected_piece_id = ""
	selected_moves.clear()
	board_model = BoardModelScript.new(match_config.board_width, match_config.board_height)
	if not board_model.initialize_standard_position():
		status_label.text = "Для стандартной расстановки требуется доска 8×8."
		return

	var moves_limit: int = match_config.get_moves_limit_for(active_color)
	setup_engine = SetupEngineScript.new(active_color, board_model, moves_limit)
	if setup_engine.board_model == null:
		status_label.text = "Не удалось инициализировать движок расстановки."
		return

	status_label.text = "Выберите свою фигуру, затем клетку назначения."
	_refresh_view()
	_refresh_history()
	_refresh_controls()


func _on_board_square_clicked(position: Vector2i) -> void:
	if setup_engine == null:
		return

	var clicked_piece = board_model.get_piece_at(position)
	if not selected_piece_id.is_empty() and selected_moves.has(position):
		_commit_move(position)
		return

	if clicked_piece != null and clicked_piece.color == active_color:
		selected_piece_id = clicked_piece.id
		selected_moves = setup_engine.get_legal_moves(selected_piece_id)
		status_label.text = "Выбрано: %s. Доступно клеток: %d." % [_piece_name(clicked_piece), selected_moves.size()]
	else:
		selected_piece_id = ""
		selected_moves.clear()
		status_label.text = "Выберите свою фигуру."

	_refresh_view()


func _commit_move(target: Vector2i) -> void:
	var before_positions: Dictionary = {}
	for piece_id in board_model.pieces:
		var piece = board_model.get_piece(str(piece_id))
		before_positions[piece.id] = {
			"position": piece.origin_pos,
			"type_id": piece.type_id,
			"color": piece.color
		}

	var moving_id: String = selected_piece_id
	if not setup_engine.try_move(moving_id, target):
		status_label.text = "Ход отклонён движком."
		return

	var animated_moves: Array[Dictionary] = []
	for piece_id in board_model.pieces:
		var piece = board_model.get_piece(str(piece_id))
		var previous: Dictionary = before_positions.get(piece.id, {})
		if previous.is_empty():
			continue
		if previous["position"] != piece.origin_pos:
			animated_moves.append({
				"id": piece.id,
				"from": previous["position"],
				"to": piece.origin_pos,
				"type_id": piece.type_id,
				"color": piece.color
			})

	selected_piece_id = ""
	selected_moves.clear()
	board_view.set_board_state(board_model, active_color, match_config.is_defender_visible, "", [])
	board_view.animate_piece_moves(animated_moves)
	status_label.text = "Ход выполнен. Можно продолжать расстановку."
	_refresh_history()
	_refresh_controls()
	_refresh_view()


func _on_history_step_selected(step_index: int) -> void:
	if setup_engine == null:
		return
	var before_positions: Dictionary = _capture_piece_positions()
	if not setup_engine.undo_to_step(step_index):
		return
	selected_piece_id = ""
	selected_moves.clear()
	var animated_moves: Array[Dictionary] = _build_animation_moves(before_positions)
	board_view.set_board_state(board_model, active_color, match_config.is_defender_visible, "", [])
	board_view.animate_piece_moves(animated_moves)
	status_label.text = "Позиция возвращена к шагу %d." % step_index
	_refresh_view()
	_refresh_history()
	_refresh_controls()


func _capture_piece_positions() -> Dictionary:
	var positions: Dictionary = {}
	for piece_id in board_model.pieces:
		var piece = board_model.get_piece(str(piece_id))
		positions[piece.id] = {
			"position": piece.origin_pos,
			"type_id": piece.type_id,
			"color": piece.color
		}
	return positions


func _build_animation_moves(before_positions: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for piece_id in board_model.pieces:
		var piece = board_model.get_piece(str(piece_id))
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


func _refresh_history() -> void:
	for child in move_list.get_children():
		move_list.remove_child(child)
		child.queue_free()

	var moves: Array[String] = setup_engine.export_moves_uci()
	var start_button: Button = _make_history_button("Начальная позиция", 0)
	move_list.add_child(start_button)

	for index in range(moves.size()):
		var move_text: String = _format_uci_move(moves[index])
		var button: Button = _make_history_button("%02d. %s" % [index + 1, move_text], index + 1)
		move_list.add_child(button)


func _make_history_button(label_text: String, step_index: int) -> Button:
	var button: Button = Button.new()
	button.text = label_text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 34.0
	button.pressed.connect(_on_history_step_selected.bind(step_index))
	return button


func _refresh_controls() -> void:
	if setup_engine == null:
		return
	tempo_label.text = "Осталось: %d / %d" % [setup_engine.remaining_moves, setup_engine.moves_limit]
	var has_moves: bool = setup_engine.export_moves_uci().size() > 0
	color_option.disabled = has_moves
	moves_spin_box.editable = not has_moves
	ready_button.disabled = false


func _refresh_view() -> void:
	if board_view != null and board_model != null:
		board_view.set_board_state(
			board_model,
			active_color,
			match_config.is_defender_visible,
			selected_piece_id,
			selected_moves
		)


func _on_color_selected(index: int) -> void:
	active_color = "w" if index == 0 else "b"
	moves_spin_box.value = match_config.get_moves_limit_for(active_color)
	_create_session()


func _on_moves_limit_changed(value: float) -> void:
	if match_config == null:
		return
	var new_limit: int = int(value)
	if not match_config.set_moves_limit_for(active_color, new_limit):
		return
	_create_session()


func _on_scout_toggled(enabled: bool) -> void:
	match_config.is_defender_visible = enabled
	_refresh_view()
	status_label.text = "Режим Разведки включён." if enabled else "Режим Слепой расстановки включён."


func _on_reset_pressed() -> void:
	_create_session()


func _on_ready_pressed() -> void:
	status_label.text = "Расстановка завершена. Стыковка досок будет подключена следующим этапом."


func _piece_name(piece) -> String:
	var names: Dictionary = {
		"pawn": "пешка",
		"knight": "конь",
		"bishop": "слон",
		"rook": "ладья",
		"queen": "ферзь",
		"king": "король"
	}
	return "%s (%s)" % [str(names.get(piece.type_id, piece.type_id)), piece.color.to_upper()]


func _format_uci_move(uci_move: String) -> String:
	if uci_move.length() != 4:
		return uci_move
	return "%s → %s" % [uci_move.substr(0, 2), uci_move.substr(2, 2)]
