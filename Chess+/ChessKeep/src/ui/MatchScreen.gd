extends Control

const MatchConfigScript = preload("res://src/core/MatchConfig.gd")
const BoardModelScript = preload("res://src/core/BoardModel.gd")
const SetupEngineScript = preload("res://src/core/SetupEngine.gd")
const CollisionResolverScript = preload("res://src/core/CollisionResolver.gd")
const GameStateMachineScript = preload("res://src/core/GameStateMachine.gd")
const BattleEngineScript = preload("res://src/core/BattleEngine.gd")

@onready var main_layout: BoxContainer = $ContentScroll/MarginContainer/MainLayout
@onready var board_view: BoardView2D = $ContentScroll/MarginContainer/MainLayout/BoardView
@onready var color_option: OptionButton = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/ColorOption
@onready var moves_spin_box: SpinBox = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/MovesRow/MovesSpinBox
@onready var scout_check: CheckBox = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/ScoutCheck
@onready var subtitle_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/Subtitle
@onready var tempo_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/TempoLabel
@onready var blitz_panel: PanelContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/BlitzPanel
@onready var blitz_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/BlitzPanel/BlitzLabel
@onready var turn_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/TurnLabel
@onready var clock_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ClockLabel
@onready var claim_draw_button: Button = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ClaimDrawButton
@onready var status_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/StatusLabel
@onready var history_title: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/HistoryTitle
@onready var move_list: VBoxContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/HistoryScroll/MoveList
@onready var reset_button: Button = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ActionRow/ResetButton
@onready var ready_button: Button = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ActionRow/ReadyButton
@onready var debug_panel: PanelContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel
@onready var handover_overlay: Control = $HandoverOverlay
@onready var handover_title: Label = $HandoverOverlay/CenterContainer/HandoverCard/HandoverContents/HandoverTitle
@onready var handover_button: Button = $HandoverOverlay/CenterContainer/HandoverCard/HandoverContents/HandoverButton
@onready var promotion_overlay: Control = $PromotionOverlay
@onready var promotion_queen_button: Button = $PromotionOverlay/CenterContainer/PromotionCard/PromotionContents/PromotionChoices/QueenButton
@onready var promotion_rook_button: Button = $PromotionOverlay/CenterContainer/PromotionCard/PromotionContents/PromotionChoices/RookButton
@onready var promotion_bishop_button: Button = $PromotionOverlay/CenterContainer/PromotionCard/PromotionContents/PromotionChoices/BishopButton
@onready var promotion_knight_button: Button = $PromotionOverlay/CenterContainer/PromotionCard/PromotionContents/PromotionChoices/KnightButton
@onready var game_over_overlay: Control = $GameOverOverlay
@onready var game_over_title: Label = $GameOverOverlay/CenterContainer/GameOverCard/GameOverContents/GameOverTitle
@onready var game_over_button: Button = $GameOverOverlay/CenterContainer/GameOverCard/GameOverContents/GameOverButton

var match_config
var game_state_machine
var collision_resolver
var battle_engine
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
var pending_promotion: Dictionary = {}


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
	claim_draw_button.pressed.connect(_on_claim_draw_pressed)
	promotion_queen_button.pressed.connect(_on_promotion_choice.bind("queen"))
	promotion_rook_button.pressed.connect(_on_promotion_choice.bind("rook"))
	promotion_bishop_button.pressed.connect(_on_promotion_choice.bind("bishop"))
	promotion_knight_button.pressed.connect(_on_promotion_choice.bind("knight"))
	game_over_button.pressed.connect(_on_game_over_button_pressed)

	var root: Window = get_tree().root
	hotseat_mode = bool(root.get_meta("chess_keep_hotseat", false))
	if root.has_meta("chess_keep_hotseat"):
		root.remove_meta("chess_keep_hotseat")

	_set_battle_controls_visible(false)
	promotion_overlay.visible = false
	game_over_overlay.visible = false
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
	elif (
		game_state_machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE
		and battle_engine != null
	):
		battle_engine.tick_clock(delta)
		if battle_engine.is_finished:
			game_state_machine.complete_battle(battle_engine.last_result)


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
	battle_engine = null
	pending_promotion.clear()
	handover_overlay.visible = false
	blitz_panel.visible = false
	promotion_overlay.visible = false
	game_over_overlay.visible = false
	_set_battle_controls_visible(false)
	subtitle_label.text = "Фаза 1 · Построение позиции"
	history_title.text = "История расстановки"
	reset_button.visible = true
	ready_button.visible = true
	tempo_label.visible = true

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
	battle_engine = null
	_set_battle_controls_visible(false)
	subtitle_label.text = "Фаза 1 · Построение позиции"
	history_title.text = "История расстановки"
	reset_button.visible = true
	ready_button.visible = true
	tempo_label.visible = true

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
	if game_state_machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE:
		_handle_battle_square_clicked(position)
		return
	if setup_engine == null or not _is_setup_editable():
		return

	var clicked_piece = board_model.get_piece_at(position)
	if not selected_piece_id.is_empty() and selected_moves.has(position):
		_commit_setup_move(position)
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


func _commit_setup_move(target: Vector2i) -> void:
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
		move_list.add_child(_make_history_button("%02d. %s" % [index + 1, _format_uci_move(moves[index])], index + 1))


func _refresh_battle_history() -> void:
	for child in move_list.get_children():
		move_list.remove_child(child)
		child.queue_free()
	move_list.add_child(_make_history_button("Начало боя", 0))
	if battle_engine == null:
		return
	var moves: Array[Dictionary] = battle_engine.get_move_history()
	for index in range(moves.size()):
		var move_text: String = str(moves[index].get("notation", ""))
		move_list.add_child(_make_history_button("%02d. %s" % [index + 1, _format_uci_move(move_text)], index + 1))


func _make_history_button(label_text: String, step_index: int) -> Button:
	var button: Button = Button.new()
	button.text = label_text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = 34.0
	if game_state_machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE or battle_engine != null:
		button.disabled = true
	else:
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
		status_label.text = "Тестовая расстановка завершена. Для проверки боя выберите «Локальная дуэль (Hotseat)»."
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
		_start_battle_phase(result)
		return
	# GameStateMachine already emitted game_over synchronously.


func _start_battle_phase(result: String) -> void:
	merged_board = collision_resolver.last_merged_board
	if merged_board == null:
		status_label.text = "Стыковка не создала общую доску."
		return
	board_model = merged_board
	setup_engine = null
	active_color = "w"
	match_config.is_defender_visible = true
	selected_piece_id = ""
	selected_moves.clear()
	pending_promotion.clear()
	battle_engine = BattleEngineScript.new(
		merged_board,
		match_config.win_condition_type,
		BattleEngineScript.DEFAULT_CLOCK_SECONDS,
		BattleEngineScript.DEFAULT_INCREMENT_SECONDS,
		true
	)
	battle_engine.game_finished.connect(_on_battle_game_finished)
	battle_engine.clock_updated.connect(_on_battle_clock_updated)
	battle_engine.turn_changed.connect(_on_battle_turn_changed)
	subtitle_label.text = "Фаза 2 · Боевая партия"
	history_title.text = "История боя"
	tempo_label.visible = false
	blitz_panel.visible = false
	reset_button.visible = false
	ready_button.visible = false
	debug_panel.visible = false
	_set_battle_controls_visible(true)
	board_view.set_board_state(board_model, active_color, true, "", [])
	board_view.reveal_full_board(0.9)
	board_view.set_phase_two_markers({}, _current_check_square())
	status_label.text = (
		"Чистый старт. Ход Белых."
		if result == CollisionResolverScript.CLEAN_START
		else "Белые под шахом. Необходимо ответить на шах."
	)
	_refresh_battle_history()
	_refresh_battle_controls()
	# The constructor checks the merged starting position before external signals
	# can be connected. Forward an opening mate, stalemate or dead position now.
	if battle_engine.is_finished:
		game_state_machine.complete_battle(battle_engine.last_result)


func _handle_battle_square_clicked(position: Vector2i) -> void:
	if battle_engine == null or battle_engine.is_finished or promotion_overlay.visible:
		return
	var clicked_piece: BoardModel.PieceInstance = board_model.get_piece_at(position)
	if not selected_piece_id.is_empty() and selected_moves.has(position):
		var moving_piece: BoardModel.PieceInstance = board_model.get_piece(selected_piece_id)
		if moving_piece != null and moving_piece.type_id == "pawn" and _is_promotion_rank(position.y, moving_piece.color):
			pending_promotion = {"piece_id": selected_piece_id, "target": position}
			promotion_overlay.visible = true
			return
		_commit_battle_move(position)
		return
	if clicked_piece != null and clicked_piece.color == battle_engine.active_color:
		selected_piece_id = clicked_piece.id
		selected_moves = battle_engine.get_legal_moves(selected_piece_id)
		status_label.text = "Выбрано: %s. Легальных ходов: %d." % [_piece_name(clicked_piece), selected_moves.size()]
	else:
		selected_piece_id = ""
		selected_moves.clear()
		status_label.text = "Выберите фигуру стороны, чей сейчас ход."
	_refresh_battle_view()


func _commit_battle_move(target: Vector2i, promotion_type: String = "") -> void:
	if battle_engine == null:
		return
	var before_positions: Dictionary = _capture_piece_positions()
	var moving_id: String = selected_piece_id
	if not battle_engine.try_move(moving_id, target, promotion_type):
		status_label.text = "Недопустимый ход. Проверьте шах, правила хода и выбор превращения."
		return
	var animated_moves: Array[Dictionary] = _build_animation_moves(before_positions)
	selected_piece_id = ""
	selected_moves.clear()
	active_color = battle_engine.active_color
	board_view.set_board_state(board_model, active_color, true, "", [])
	board_view.set_phase_two_markers(battle_engine.last_move_info, _current_check_square())
	board_view.animate_piece_moves(animated_moves)
	_refresh_battle_history()
	_refresh_battle_controls()
	if not battle_engine.is_finished:
		status_label.text = "Шах! Необходимо защитить короля." if battle_engine.is_king_attacked(active_color) else "Ход выполнен."
	if game_state_machine.current_state == GameStateMachineScript.State.STATE_GAME_OVER:
		return


func _refresh_battle_view() -> void:
	if board_view == null or battle_engine == null:
		return
	board_view.set_board_state(board_model, battle_engine.active_color, true, selected_piece_id, selected_moves)
	board_view.set_phase_two_markers(battle_engine.last_move_info, _current_check_square())


func _current_check_square() -> Vector2i:
	if battle_engine == null or not battle_engine.is_king_attacked(battle_engine.active_color):
		return Vector2i(-1, -1)
	return battle_engine.get_king_square(battle_engine.active_color)


func _refresh_battle_controls() -> void:
	if battle_engine == null:
		return
	turn_label.text = "Ход: %s" % ("Белые" if battle_engine.active_color == "w" else "Чёрные")
	clock_label.text = "Белые  %s\nЧёрные  %s" % [
		battle_engine.get_clock_text("w"),
		battle_engine.get_clock_text("b")
	]
	claim_draw_button.disabled = not battle_engine.can_claim_draw_by_rule()
	if battle_engine.can_claim_fifty_move_draw():
		claim_draw_button.text = "Заявить ничью · 50 ходов"
	elif battle_engine.can_claim_threefold_repetition():
		claim_draw_button.text = "Заявить ничью · повтор"
	else:
		claim_draw_button.text = "Заявить ничью"


func _set_battle_controls_visible(visible_value: bool) -> void:
	turn_label.visible = visible_value
	clock_label.visible = visible_value
	claim_draw_button.visible = visible_value


func _on_battle_clock_updated(_white_seconds: float, _black_seconds: float, _side_to_move: String) -> void:
	if battle_engine != null:
		_refresh_battle_controls()


func _on_battle_turn_changed(_side_to_move: String) -> void:
	if battle_engine != null:
		_refresh_battle_controls()


func _on_claim_draw_pressed() -> void:
	if battle_engine == null:
		return
	if not battle_engine.claim_draw_by_rule():
		status_label.text = "Оснований для заявления ничьей пока нет."
	_refresh_battle_controls()


func _on_promotion_choice(piece_type: String) -> void:
	if pending_promotion.is_empty():
		return
	var target: Vector2i = pending_promotion["target"]
	promotion_overlay.visible = false
	var promotion_piece_id: String = str(pending_promotion["piece_id"])
	pending_promotion.clear()
	selected_piece_id = promotion_piece_id
	_commit_battle_move(target, piece_type)


func _on_battle_game_finished(result: Dictionary) -> void:
	game_state_machine.complete_battle(result)


func _on_game_over(reason: String, winning_color: String) -> void:
	handover_overlay.visible = false
	blitz_panel.visible = false
	promotion_overlay.visible = false
	ready_button.disabled = true
	reset_button.disabled = true
	claim_draw_button.disabled = true
	if battle_engine != null:
		merged_board = battle_engine.board_model
		board_model = merged_board
		setup_engine = null
	elif collision_resolver.last_merged_board != null:
		merged_board = collision_resolver.last_merged_board
		board_model = merged_board
		setup_engine = null
		active_color = "w"
	selected_piece_id = ""
	selected_moves.clear()
	match_config.is_defender_visible = true
	game_over_title.text = _game_over_message(reason, winning_color)
	game_over_overlay.visible = true
	status_label.text = game_over_title.text
	if battle_engine == null:
		_refresh_history()
	else:
		_refresh_battle_history()
	_refresh_controls()
	_refresh_view()
	if battle_engine != null:
		_refresh_battle_controls()
		_refresh_battle_view()


func _game_over_message(reason: String, winning_color: String) -> String:
	match reason:
		"WHITE_TECHNICAL_LOSS":
			return "Время исправления истекло.\nТехническая победа Чёрных."
		"WHITE_OPENING_MATE":
			return "Победа Белых!\nКороль Чёрных под шахом при вскрытии."
		"CHECKMATE":
			return "Мат!\nПобедили %s." % ("Белые" if winning_color == "w" else "Чёрные")
		"STALEMATE":
			return "Пат.\nНичья."
		"INSUFFICIENT_MATERIAL":
			return "Недостаточно материала для мата.\nНичья."
		"FIFTY_MOVE_DRAW":
			return "Заявлена ничья по правилу 50 ходов."
		"SEVENTY_FIVE_MOVE_DRAW":
			return "Автоматическая ничья: 75 ходов без взятия и хода пешкой."
		"THREEFOLD_REPETITION":
			return "Заявлена ничья троекратным повторением позиции."
		"FIVEFOLD_REPETITION":
			return "Автоматическая ничья: пятикратное повторение позиции."
		"TIMEOUT_DRAW":
			return "Время истекло, но у соперника недостаточно материала для мата.\nНичья."
		"TIME_FORFEIT":
			return "Время истекло.\nПобедили %s." % ("Белые" if winning_color == "w" else "Чёрные")
		_:
			return "Матч завершён.\n%s." % ("Ничья" if winning_color.is_empty() else ("Победили Белые" if winning_color == "w" else "Победили Чёрные"))


func _on_game_over_button_pressed() -> void:
	get_tree().change_scene_to_file("res://src/ui/MainMenu.tscn")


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


func _piece_name(piece: BoardModel.PieceInstance) -> String:
	var names: Dictionary = {
		"pawn": "пешка",
		"knight": "конь",
		"bishop": "слон",
		"rook": "ладья",
		"queen": "ферзь",
		"king": "король"
	}
	return "%s (%s)" % [str(names.get(piece.type_id, piece.type_id)), piece.color.to_upper()]


func _is_promotion_rank(rank: int, color: String) -> bool:
	return rank == (board_model.board_height - 1 if color == "w" else 0)


func _format_uci_move(uci_move: String) -> String:
	if uci_move.length() < 4:
		return uci_move
	var text: String = "%s → %s" % [uci_move.substr(0, 2), uci_move.substr(2, 2)]
	if uci_move.length() > 4:
		var names: Dictionary = {"q": "Ф", "r": "Л", "b": "С", "n": "К"}
		text += " = %s" % str(names.get(uci_move.substr(4, 1), uci_move.substr(4, 1)))
	return text