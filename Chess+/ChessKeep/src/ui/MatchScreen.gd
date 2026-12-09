extends Control

const MatchConfigScript = preload("res://src/core/MatchConfig.gd")
const BoardModelScript = preload("res://src/core/BoardModel.gd")
const SetupEngineScript = preload("res://src/core/SetupEngine.gd")
const CollisionResolverScript = preload("res://src/core/CollisionResolver.gd")
const GameStateMachineScript = preload("res://src/core/GameStateMachine.gd")

@onready var main_layout: BoxContainer = $ContentScroll/MarginContainer/MainLayout
@onready var board_view: BoardView2D = $ContentScroll/MarginContainer/MainLayout/BoardView
@onready var color_option: OptionButton = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/ColorOption
@onready var moves_spin_box: SpinBox = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/MovesRow/MovesSpinBox
@onready var scout_check: CheckBox = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/ScoutCheck
@onready var tempo_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/TempoLabel
@onready var blitz_panel: PanelContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/BlitzPanel
@onready var blitz_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/BlitzPanel/BlitzLabel
@onready var status_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/StatusLabel
@onready var move_list: VBoxContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/HistoryScroll/MoveList
@onready var reset_button: Button = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ActionRow/ResetButton
@onready var ready_button: Button = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ActionRow/ReadyButton
@onready var debug_panel: PanelContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel
@onready var handover_overlay: Control = $HandoverOverlay
@onready var handover_title: Label = $HandoverOverlay/CenterContainer/HandoverCard/HandoverContents/HandoverTitle
@onready var handover_button: Button = $HandoverOverlay/CenterContainer/HandoverCard/HandoverContents/HandoverButton

var match_config
var game_state_machine
var collision_resolver
var board_model
var setup_engine
var white_setup
var black_setup
var merged_board

var hotseat_mode: bool = false
var active_color: String = "w"
var selected_piece_id: String = ""
var selected_moves: Array[Vector2i] = []
var handover_action: String = ""


func _ready() -> void:
	match_config = MatchConfigScript.new()
	game_state_machine = GameStateMachineScript.new()
	collision_resolver = CollisionResolverScript.new()
	game_state_machine.game_over.connect(_on_game_over)
	game_state_machine.paradox_timer_updated.connect(_on_paradox_timer_updated)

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
	handover_button.pressed.connect(_on_handover_continue_pressed)

	var root: Window = get_tree().root
	hotseat_mode = bool(root.get_meta("chess_keep_hotseat", false))
	if root.has_meta("chess_keep_hotseat"):
		root.remove_meta("chess_keep_hotseat")

	if hotseat_mode:
		match_config.is_defender_visible = false
		debug_panel.visible = false
		game_state_machine.start_match(true)
		_start_hotseat_side_setup("w")
	else:
		_create_session()

	_update_layout()


func _process(delta: float) -> void:
	if game_state_machine == null:
		return
	if game_state_machine.current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX:
		game_state_machine.tick(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_update_layout()


func _update_layout() -> void:
	main_layout.vertical = size.x < size.y * 1.05


func _create_session() -> void:
	if game_state_machine.current_state != GameStateMachineScript.State.STATE_MENU:
		if not game_state_machine.return_to_menu():
			return
	game_state_machine.start_match(false)

	selected_piece_id = ""
	selected_moves.clear()
	white_setup = null
	black_setup = null
	merged_board = null
	setup_engine = null
	handover_overlay.visible = false
	blitz_panel.visible = false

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


func _start_hotseat_side_setup(color: String) -> void:
	active_color = color
	selected_piece_id = ""
	selected_moves.clear()
	match_config.is_defender_visible = false

	var moves_limit: int = match_config.get_moves_limit_for(color)
	setup_engine = SetupEngineScript.new(color, null, moves_limit)
	board_model = setup_engine.board_model
	if color == "w":
		white_setup = setup_engine
	else:
		black_setup = setup_engine

	status_label.text = "Расстановка за Белых." if color == "w" else "Расстановка за Чёрных."
	board_view.set_board_state(board_model, active_color, false, "", [])
	_refresh_history()
	_refresh_controls()
	_refresh_view()


func _on_board_square_clicked(position: Vector2i) -> void:
	if setup_engine == null or not _is_setup_editable():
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


func _is_setup_editable() -> bool:
	return (
		game_state_machine.current_state == GameStateMachineScript.State.STATE_SETUP_PHASE
		or (
			game_state_machine.current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX
			and active_color == "w"
		)
	)


func _commit_move(target: Vector2i) -> void:
	var before_positions: Dictionary = _capture_piece_positions()
	var moving_id: String = selected_piece_id
	if not setup_engine.try_move(moving_id, target):
		status_label.text = "Ход отклонён движком."
		return

	var animated_moves: Array[Dictionary] = _build_animation_moves(before_positions)
	selected_piece_id = ""
	selected_moves.clear()
	board_view.set_board_state(board_model, active_color, match_config.is_defender_visible, "", [])
	board_view.animate_piece_moves(animated_moves)
	status_label.text = "Ход выполнен. Можно продолжать расстановку."
	_refresh_history()
	_refresh_controls()
	_refresh_view()

	if game_state_machine.current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX:
		_refresh_paradox_validation()


func _on_history_step_selected(step_index: int) -> void:
	if setup_engine == null or not _is_setup_editable():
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

	if game_state_machine.current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX:
		_refresh_paradox_validation()


func _capture_piece_positions() -> Dictionary:
	var positions: Dictionary = {}
	if board_model == null:
		return positions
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
	if board_model == null:
		return result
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

	if setup_engine == null:
		return

	var moves: Array[String] = setup_engine.export_moves_uci()
	move_list.add_child(_make_history_button("Начальная позиция", 0))

	for index in range(moves.size()):
		var move_text: String = _format_uci_move(moves[index])
		move_list.add_child(_make_history_button("%02d. %s" % [index + 1, move_text], index + 1))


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
		ready_button.disabled = true
		reset_button.disabled = true
		return

	reset_button.disabled = not _is_setup_editable()
	var current_state: int = game_state_machine.current_state
	var is_paradox: bool = current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX
	var is_setup: bool = current_state == GameStateMachineScript.State.STATE_SETUP_PHASE
	var has_moves: bool = setup_engine.export_moves_uci().size() > 0

	tempo_label.text = "Осталось: %d / %d" % [setup_engine.remaining_moves, setup_engine.moves_limit]
	blitz_panel.visible = is_paradox
	if is_paradox:
		ready_button.text = "Подтвердить исправление"
		ready_button.disabled = not game_state_machine.paradox_repair_confirm_enabled
		color_option.disabled = true
		moves_spin_box.editable = false
	else:
		ready_button.text = "Готов к бою"
		ready_button.disabled = not is_setup
		color_option.disabled = hotseat_mode or has_moves
		moves_spin_box.editable = not hotseat_mode and not has_moves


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
	if hotseat_mode:
		return
	active_color = "w" if index == 0 else "b"
	moves_spin_box.value = match_config.get_moves_limit_for(active_color)
	_create_session()


func _on_moves_limit_changed(value: float) -> void:
	if match_config == null or hotseat_mode:
		return
	if not match_config.set_moves_limit_for(active_color, int(value)):
		return
	_create_session()


func _on_scout_toggled(enabled: bool) -> void:
	if hotseat_mode:
		return
	match_config.is_defender_visible = enabled
	_refresh_view()
	status_label.text = "Режим Разведки включён." if enabled else "Режим Слепой расстановки включён."


func _on_reset_pressed() -> void:
	if hotseat_mode:
		if setup_engine != null and _is_setup_editable():
			setup_engine.undo_to_step(0)
			selected_piece_id = ""
			selected_moves.clear()
			_refresh_view()
			_refresh_history()
			_refresh_controls()
			if game_state_machine.current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX:
				_refresh_paradox_validation()
		return
	_create_session()


func _on_ready_pressed() -> void:
	var current_state: int = game_state_machine.current_state
	if current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX:
		if game_state_machine.confirm_paradox_repair():
			_handle_completed_collision(game_state_machine.last_collision_result)
		else:
			status_label.text = "Сначала снимите шах со своего короля."
		_refresh_controls()
		return

	if not hotseat_mode:
		status_label.text = "Тестовая расстановка завершена. Для проверки стыковки выберите «Локальная дуэль (Hotseat)»."
		return

	if current_state != GameStateMachineScript.State.STATE_SETUP_PHASE:
		return
	if not game_state_machine.complete_setup_phase(active_color):
		return

	if active_color == "w":
		_show_handover(
			"Белая расстановка сохранена. Передайте устройство игроку за Чёрных.",
			"Игрок за Чёрных — начать",
			"BLACK_SETUP"
		)
	else:
		_run_hotseat_collision_check()


func _run_hotseat_collision_check() -> void:
	var result: String = collision_resolver.evaluate_collision(white_setup, black_setup)
	if not game_state_machine.complete_collision_check(result):
		status_label.text = "Не удалось выполнить стыковку: проверьте обе расстановки."
		return
	_handle_completed_collision(result)


func _handle_completed_collision(result: String) -> void:
	var current_state: int = game_state_machine.current_state
	if current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX:
		_show_handover(
			"Конфликт геометрии: взаимный шах. Передайте устройство игроку за Белых для исправления позиции.",
			"Вернуться к исправлению Белым",
			"WHITE_REPAIR"
		)
		_refresh_controls()
		return

	if current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE:
		merged_board = collision_resolver.last_merged_board
		board_model = merged_board
		setup_engine = null
		active_color = "w"
		match_config.is_defender_visible = true
		selected_piece_id = ""
		selected_moves.clear()
		board_view.set_board_state(board_model, active_color, true, "", [])
		blitz_panel.visible = false
		status_label.text = (
			"Чистый старт. Боевая фаза начнётся после подключения боевого движка."
			if result == CollisionResolverScript.CLEAN_START
			else "Шах Белым. В боевой фазе необходимо первым ходом ответить на шах."
		)
		_refresh_history()
		_refresh_controls()
		return

	if current_state == GameStateMachineScript.State.STATE_GAME_OVER:
		_on_game_over(game_state_machine.game_over_reason, game_state_machine.winner_color)


func _refresh_paradox_validation() -> void:
	if game_state_machine.current_state != GameStateMachineScript.State.STATE_RESOLVE_PARADOX:
		return

	var result: String = collision_resolver.evaluate_collision(white_setup, black_setup)
	var can_confirm: bool = game_state_machine.update_paradox_validation(result)
	if can_confirm:
		status_label.text = "Шах снят. Подтвердите исправленную позицию."
	else:
		status_label.text = "Конфликт геометрии: снимите шах со своего короля!"
	_refresh_controls()


func _show_handover(title_text: String, button_text: String, action: String) -> void:
	handover_action = action
	handover_title.text = title_text
	handover_button.text = button_text
	handover_overlay.visible = true
	blitz_panel.visible = game_state_machine.current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX


func _on_handover_continue_pressed() -> void:
	if handover_action == "BLACK_SETUP":
		if game_state_machine.current_state != GameStateMachineScript.State.STATE_SETUP_PHASE:
			return
		handover_overlay.visible = false
		_start_hotseat_side_setup("b")
	elif handover_action == "WHITE_REPAIR":
		if game_state_machine.current_state != GameStateMachineScript.State.STATE_RESOLVE_PARADOX:
			return
		handover_overlay.visible = false
		active_color = "w"
		setup_engine = white_setup
		board_model = white_setup.board_model
		match_config.is_defender_visible = false
		selected_piece_id = ""
		selected_moves.clear()
		status_label.text = "Конфликт геометрии: снимите шах со своего короля!"
		_refresh_view()
		_refresh_history()
		_refresh_controls()
		_refresh_paradox_validation()
	handover_action = ""


func _on_paradox_timer_updated(seconds_remaining: float) -> void:
	blitz_label.text = "Блиц Белых: %.1f с" % seconds_remaining


func _on_game_over(reason: String, winning_color: String) -> void:
	handover_overlay.visible = false
	blitz_panel.visible = false
	ready_button.disabled = true
	reset_button.disabled = true
	if collision_resolver.last_merged_board != null:
		merged_board = collision_resolver.last_merged_board
		board_model = merged_board
		setup_engine = null
		active_color = "w"
	selected_piece_id = ""
	selected_moves.clear()
	match_config.is_defender_visible = true
	if reason == "WHITE_TECHNICAL_LOSS":
		status_label.text = "Время истекло. Техническое поражение Белых. Победа Чёрных."
	elif reason == "WHITE_OPENING_MATE":
		status_label.text = "Победа Белых: король Чёрных под шахом при вскрытии позиции."
	else:
		status_label.text = "Матч завершён. Победитель: %s." % ("Белые" if winning_color == "w" else "Чёрные")
	_refresh_history()
	_refresh_controls()
	_refresh_view()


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
