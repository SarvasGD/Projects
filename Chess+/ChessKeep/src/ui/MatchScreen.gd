extends Control

const MatchConfigScript = preload("res://src/core/MatchConfig.gd")
const BoardModelScript = preload("res://src/core/BoardModel.gd")
const SetupEngineScript = preload("res://src/core/SetupEngine.gd")
const CollisionResolverScript = preload("res://src/core/CollisionResolver.gd")
const GameStateMachineScript = preload("res://src/core/GameStateMachine.gd")
const BattleEngineScript = preload("res://src/core/BattleEngine.gd")
const ChessAIScript = preload("res://src/ai/ChessAI.gd")
const BotDirectorScript = preload("res://src/ai/BotDirector.gd")
const DeckStorageScript = preload("res://src/storage/DeckStorage.gd")
const TrainingViewScript = preload("res://src/ui/TrainingView.gd")
const SiegeStorageScript = preload("res://src/storage/SiegeStorage.gd")
const ResponsiveLayoutScript = preload("res://src/ui/ResponsiveLayout.gd")

@onready var main_layout: BoxContainer = $ContentScroll/MarginContainer/MainLayout
@onready var sidebar: PanelContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar
@onready var sidebar_contents: VBoxContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents
@onready var board_container: BoardContainer = $ContentScroll/MarginContainer/MainLayout/BoardContainer
@onready var color_option: OptionButton = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/ColorOption
@onready var moves_spin_box: SpinBox = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/MovesRow/MovesSpinBox
@onready var scout_check: CheckBox = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DebugPanel/DebugContents/ScoutCheck
@onready var tempo_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/TempoLabel
@onready var fire_lanes_button: CheckButton = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/FireLanesButton
@onready var deck_quick_panel: PanelContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DeckQuickPanel
@onready var deck_quick_list: VBoxContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/DeckQuickPanel/DeckQuickContents/DeckQuickScroll/DeckQuickList
@onready var blitz_panel: PanelContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/BlitzPanel
@onready var blitz_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/BlitzPanel/BlitzLabel
@onready var status_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/StatusLabel
@onready var subtitle_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/Subtitle
@onready var ai_setup_panel: PanelContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/AISetupPanel
@onready var ai_enabled_check: CheckBox = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/AISetupPanel/AISetupContents/AIEnabledCheck
@onready var ai_rating_slider: HSlider = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/AISetupPanel/AISetupContents/AIRatingSlider
@onready var ai_rating_label: Label = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/AISetupPanel/AISetupContents/AIRatingLabel
@onready var move_list: VBoxContainer = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/HistoryScroll/MoveList
@onready var reset_button: Button = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ActionRow/ResetButton
@onready var ready_button: Button = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ActionRow/ReadyButton
@onready var claim_draw_button: Button = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/ActionRow/ClaimDrawButton
@onready var sound_button: Button = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/SoundButton
@onready var annotation_mode_button: CheckButton = $ContentScroll/MarginContainer/MainLayout/Sidebar/SidebarContents/AnnotationModeButton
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
var battle_engine
var ai_controller
var bot_director
var deck_storage
var ai_opponent_enabled: bool = false
var ai_rating: int = 1200
var ai_color: String = "b"
var training_mode: bool = false
var training_settings: Dictionary = {}
var training_human_color: String = "w"
var training_scout_mode: bool = false
var training_show_fire_lanes: bool = false
var siege_mode: bool = false
var siege_settings: Dictionary = {}
var siege_target: Dictionary = {}
var siege_storage
var siege_result_recorded: bool = false
var promotion_dialog: Window
var promotion_option: OptionButton
var result_dialog: AcceptDialog
var pending_promotion_piece_id: String = ""
var pending_promotion_move: Dictionary = {}
var _responsive_hud: PanelContainer
var _responsive_hud_row: HBoxContainer

var hotseat_mode: bool = false
var active_color: String = "w"
var selected_piece_id: String = ""
var selected_moves: Array[Vector2i] = []
var handover_action: String = ""
var _last_paradox_sound_second: int = -1


func _ready() -> void:
	match_config = MatchConfigScript.new()
	bot_director = BotDirectorScript.new()
	var storage_root: Window = get_tree().root
	var deck_path: String = str(storage_root.get_meta("chess_keep_decks_path", DeckStorageScript.DEFAULT_PATH))
	deck_storage = DeckStorageScript.new(deck_path)
	game_state_machine = GameStateMachineScript.new()
	if not deck_storage.last_error.is_empty():
		status_label.text = deck_storage.last_error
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

	board_container.square_clicked.connect(_on_board_square_clicked)
	color_option.item_selected.connect(_on_color_selected)
	moves_spin_box.value_changed.connect(_on_moves_limit_changed)
	scout_check.toggled.connect(_on_scout_toggled)
	reset_button.pressed.connect(_on_reset_pressed)
	ready_button.pressed.connect(_on_ready_pressed)
	claim_draw_button.pressed.connect(_on_claim_draw_pressed)
	ai_enabled_check.toggled.connect(_on_ai_enabled_toggled)
	ai_rating_slider.min_value = 600
	ai_rating_slider.max_value = 2400
	ai_rating_slider.step = 100
	ai_rating_slider.value = ai_rating
	ai_rating_slider.value_changed.connect(_on_ai_rating_changed)
	ai_rating_label.text = "Сила ИИ: %d Эло" % ai_rating
	handover_button.pressed.connect(_on_handover_continue_pressed)
	fire_lanes_button.toggled.connect(_on_fire_lanes_toggled)
	sound_button.pressed.connect(_on_sound_button_pressed)
	annotation_mode_button.toggled.connect(_on_annotation_mode_toggled)
	_sync_sound_button_label()
	_create_battle_dialogs()
	_setup_responsive_hud()
	if not get_viewport().size_changed.is_connected(_update_layout):
		get_viewport().size_changed.connect(_update_layout)
	ResponsiveLayoutScript.apply_touch_targets(self)

	var root: Window = get_tree().root
	training_mode = root.has_meta("chess_keep_training_config")
	siege_mode = root.has_meta("chess_keep_siege_config") and not training_mode
	if siege_mode:
		var raw_siege: Variant = root.get_meta("chess_keep_siege_config")
		root.remove_meta("chess_keep_siege_config")
		if not raw_siege is Dictionary or not raw_siege.get("target", {}) is Dictionary:
			status_label.text = "Настройки локального рейда повреждены."
			return
		siege_settings = raw_siege.duplicate(true)
		siege_target = siege_settings.get("target", {}).duplicate(true)
		var player_limit: int = int(siege_settings.get("player_moves_limit", 0))
		var target_limit: int = int(siege_target.get("moves_limit", 0))
		var target_rating: int = int(siege_target.get("rating", 0))
		if (
			str(siege_target.get("source", "")) != "local_ai"
			or str(siege_target.get("id", "")).is_empty()
			or player_limit < Constants.MIN_HANDICAP_MOVES
			or player_limit > Constants.MAX_COMPETITIVE_MOVES
			or target_limit < Constants.MIN_HANDICAP_MOVES
			or target_limit > Constants.MAX_COMPETITIVE_MOVES
			or target_rating < 600
			or target_rating > 2400
		):
			status_label.text = "Выбранная AI-крепость содержит недопустимые параметры."
			return
		ai_color = "b"
		ai_rating = target_rating
		ai_opponent_enabled = true
		training_scout_mode = bool(siege_settings.get("scout_mode", false))
		match_config.set_moves_limit_for("w", player_limit)
		match_config.set_moves_limit_for("b", target_limit)
		match_config.is_defender_visible = training_scout_mode
		siege_storage = SiegeStorageScript.new()
		ai_setup_panel.visible = false
		debug_panel.visible = false
		fire_lanes_button.visible = false
	if training_mode:
		var raw_training: Variant = root.get_meta("chess_keep_training_config")
		root.remove_meta("chess_keep_training_config")
		var normalized: Dictionary = TrainingViewScript.normalize_match_settings(
			raw_training if raw_training is Dictionary else {}
		)
		if not bool(normalized.get("ok", false)):
			status_label.text = str(normalized.get("error", "Настройки тренировки недопустимы."))
			return
		training_settings = normalized["config"]
		training_human_color = str(training_settings["player_color"])
		ai_color = "b" if training_human_color == "w" else "w"
		ai_rating = int(training_settings["ai_rating"])
		training_scout_mode = bool(training_settings["scout_mode"])
		training_show_fire_lanes = bool(training_settings["show_fire_lanes"])
		match_config.set_moves_limit_for(training_human_color, int(training_settings["player_moves_limit"]))
		match_config.set_moves_limit_for(ai_color, int(training_settings["ai_moves_limit"]))
		match_config.is_defender_visible = training_scout_mode
		ai_opponent_enabled = true
		ai_setup_panel.visible = false
		debug_panel.visible = false
		fire_lanes_button.button_pressed = training_show_fire_lanes
		fire_lanes_button.visible = true
	elif bool(root.get_meta("chess_keep_hotseat", false)):
		hotseat_mode = true
		root.remove_meta("chess_keep_hotseat")
	ai_setup_panel.visible = hotseat_mode
	if training_mode:
		_prepare_training_match()
	elif siege_mode:
		_prepare_siege_match()
	elif hotseat_mode:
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
		battle_engine.tick(delta)
		_refresh_battle_clock()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_update_layout()


func _exit_tree() -> void:
	if ai_controller != null:
		ai_controller.cancel_search()


func _update_layout() -> void:
	if _responsive_hud == null:
		return
	var viewport_size: Vector2 = get_viewport_rect().size
	var portrait: bool = ResponsiveLayoutScript.is_portrait(viewport_size)
	main_layout.vertical = portrait
	main_layout.add_theme_constant_override("separation", 8 if portrait else 20)
	_responsive_hud.visible = portrait

	if portrait:
		var board_extent: float = maxf(280.0, viewport_size.x - 24.0)
		board_container.custom_minimum_size = Vector2(board_extent, board_extent + 52.0)
		sidebar.custom_minimum_size = Vector2(0.0, 0.0)
		if tempo_label.get_parent() != _responsive_hud_row:
			tempo_label.reparent(_responsive_hud_row, false)
		if blitz_panel.get_parent() != _responsive_hud_row:
			blitz_panel.reparent(_responsive_hud_row, false)
		if sound_button.get_parent() != _responsive_hud_row:
			sound_button.reparent(_responsive_hud_row, false)
		annotation_mode_button.visible = OS.has_feature("mobile") or portrait
		if portrait and annotation_mode_button.get_parent() != _responsive_hud_row:
			annotation_mode_button.reparent(_responsive_hud_row, false)
	else:
		board_container.custom_minimum_size = Vector2(340.0, 392.0)
		sidebar.custom_minimum_size = Vector2(292.0, 520.0)
		if tempo_label.get_parent() != sidebar_contents:
			tempo_label.reparent(sidebar_contents, false)
			sidebar_contents.move_child(tempo_label, 2)
		if blitz_panel.get_parent() != sidebar_contents:
			blitz_panel.reparent(sidebar_contents, false)
			sidebar_contents.move_child(blitz_panel, 6)
		if sound_button.get_parent() != sidebar_contents:
			sound_button.reparent(sidebar_contents, false)
		sidebar_contents.move_child(sound_button, 3)
		annotation_mode_button.visible = OS.has_feature("mobile")
		if annotation_mode_button.get_parent() != sidebar_contents:
			annotation_mode_button.reparent(sidebar_contents, false)
		sidebar_contents.move_child(annotation_mode_button, 4)

	var handover_card: Control = get_node_or_null("HandoverOverlay/CenterContainer/HandoverCard")
	if handover_card != null:
		handover_card.custom_minimum_size = Vector2(minf(420.0, maxf(280.0, viewport_size.x - 32.0)), 220.0)
	var handover_title_control: Control = get_node_or_null("HandoverOverlay/CenterContainer/HandoverCard/HandoverContents/HandoverTitle")
	if handover_title_control != null:
		handover_title_control.custom_minimum_size.x = 0.0
	if promotion_dialog != null:
		var dialog_width: int = mini(340, maxi(280, int(viewport_size.x - 24.0)))
		promotion_dialog.size = Vector2i(dialog_width, 190)
		promotion_dialog.min_size = Vector2i(dialog_width, 190)
	ResponsiveLayoutScript.apply_touch_targets(self)


func _setup_responsive_hud() -> void:
	_responsive_hud = PanelContainer.new()
	_responsive_hud.name = "ResponsiveHUD"
	_responsive_hud.visible = false
	_responsive_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_responsive_hud.custom_minimum_size = Vector2(0.0, 48.0)
	_responsive_hud_row = HBoxContainer.new()
	_responsive_hud_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_responsive_hud_row.add_theme_constant_override("separation", 8)
	_responsive_hud.add_child(_responsive_hud_row)
	main_layout.add_child(_responsive_hud)
	main_layout.move_child(_responsive_hud, 0)


func _sync_sound_button_label() -> void:
	sound_button.text = "Звук: Вкл" if SoundManager.enabled else "Звук: Выкл"


func _on_sound_button_pressed() -> void:
	SoundManager.toggle_enabled()
	_sync_sound_button_label()


func _on_annotation_mode_toggled(enabled: bool) -> void:
	board_container.set_annotation_mode(enabled)
	if enabled:
		status_label.text = "Разметка: коснитесь двух клеток для стрелки или одной клетки дважды для круга."
	else:
		status_label.text = "Режим разметки выключен."


func _create_session() -> void:
	if game_state_machine.current_state != GameStateMachineScript.State.STATE_MENU:
		if not game_state_machine.return_to_menu():
			return
	game_state_machine.start_match(false)

	selected_piece_id = ""
	selected_moves.clear()
	board_container.clear_tactical_annotations()
	_last_paradox_sound_second = -1
	white_setup = null
	black_setup = null
	merged_board = null
	setup_engine = null
	battle_engine = null
	pending_promotion_piece_id = ""
	pending_promotion_move.clear()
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
	_refresh_deck_quick_panel()


func _prepare_training_match() -> void:
	if not game_state_machine.start_match(true):
		status_label.text = "Не удалось запустить тренировочный матч."
		return

	var bot_result: Dictionary = bot_director.build_setup(
		ai_color,
		int(training_settings["ai_moves_limit"]),
		false,
		null
	)
	if not bool(bot_result.get("ok", false)):
		status_label.text = "Не удалось построить позицию ИИ: %s" % str(bot_result.get("error", "неизвестная ошибка"))
		return

	var opponent_setup = bot_result["setup"]
	if ai_color == "w":
		white_setup = opponent_setup
		if not game_state_machine.complete_setup_phase("w"):
			status_label.text = "Не удалось подготовить ход расстановки за Чёрных."
			return
	else:
		black_setup = opponent_setup

	var player_board = BoardModelScript.new()
	if not player_board.initialize_side(training_human_color):
		status_label.text = "Не удалось создать доску игрока."
		return
	if training_scout_mode and not _copy_setup_pieces_to_board(opponent_setup, player_board, ai_color):
		status_label.text = "Не удалось показать разведданные построения ИИ."
		return

	setup_engine = SetupEngineScript.new(
		training_human_color,
		player_board,
		int(training_settings["player_moves_limit"])
	)
	if setup_engine.board_model == null:
		status_label.text = "Не удалось инициализировать тренировочную расстановку."
		return

	active_color = training_human_color
	board_model = setup_engine.board_model
	if active_color == "w":
		white_setup = setup_engine
	else:
		black_setup = setup_engine
	subtitle_label.text = "Тренировка · %s против ИИ %d Эло" % [
		"Белые" if active_color == "w" else "Чёрные",
		ai_rating
	]
	status_label.text = (
		"Разведка включена: построение ИИ видно. Составьте контр-позицию."
		if training_scout_mode
		else "Слепая тренировка: постройте свою позицию, не видя крепость ИИ."
	)
	ai_rating_label.text = "Сила ИИ: %d Эло" % ai_rating
	board_container.set_board_state(board_model, active_color, training_scout_mode, "", [])
	_refresh_view()
	_refresh_history()
	_refresh_controls()
	_refresh_deck_quick_panel()


func _prepare_siege_match() -> void:
	if not game_state_machine.start_match(true):
		status_label.text = "Не удалось запустить локальный рейд."
		return

	var bot_result: Dictionary = bot_director.build_setup(
		"b",
		int(siege_target["moves_limit"]),
		false,
		null,
		int(siege_target["seed"])
	)
	if not bool(bot_result.get("ok", false)):
		status_label.text = "Не удалось восстановить AI-крепость: %s" % str(bot_result.get("error", "ошибка пресета"))
		return
	if (
		str(bot_result.get("archetype", "")) != str(siege_target.get("archetype", ""))
		or str(bot_result.get("preset_id", "")) != str(siege_target.get("preset_id", ""))
	):
		status_label.text = "Локальный AI-пресет не совпал с выбранной целью."
		return

	black_setup = bot_result["setup"]
	var player_board = BoardModelScript.new(match_config.board_width, match_config.board_height)
	if not player_board.initialize_side("w"):
		status_label.text = "Не удалось создать сторону атакующего."
		return
	if training_scout_mode and not _copy_setup_pieces_to_board(black_setup, player_board, "b"):
		status_label.text = "Не удалось загрузить разведданные AI-крепости."
		return

	setup_engine = SetupEngineScript.new(
		"w",
		player_board,
		match_config.get_moves_limit_for("w")
	)
	if setup_engine.board_model == null:
		status_label.text = "Не удалось инициализировать расстановку атакующего."
		return

	white_setup = setup_engine
	active_color = "w"
	board_model = setup_engine.board_model
	color_option.select(0)
	moves_spin_box.set_value_no_signal(match_config.get_moves_limit_for("w"))
	scout_check.button_pressed = training_scout_mode
	ai_rating_label.text = "Сила гарнизона ИИ: %d Эло" % ai_rating
	subtitle_label.text = "Осада · %s · ИИ %d Эло" % [
		str(siege_target.get("archetype_name", "AI-крепость")),
		ai_rating
	]
	status_label.text = (
		"Разведка включена: крепость Чёрных видна. Составьте штурмовую расстановку за Белых."
		if training_scout_mode
		else "Слепой штурм: составьте расстановку за Белых, не видя крепость ИИ."
	)
	board_container.set_board_state(board_model, active_color, training_scout_mode, "", [])
	_refresh_history()
	_refresh_controls()
	_refresh_view()
	_refresh_deck_quick_panel()


func _record_siege_result(reason: String, winning_color: String) -> void:
	if siege_result_recorded or not siege_mode or siege_storage == null:
		return
	siege_result_recorded = true

	var score: float = 0.5
	if winning_color == "w":
		score = 1.0
	elif winning_color == "b":
		score = 0.0
	var rating_before: int = ProfileManager.rating
	var progression: Dictionary = ProfileManager.record_ranked_match(
		int(siege_target.get("rating", 1000)),
		score,
		match_config.get_moves_limit_for("w")
	)
	var rating_change: int = int(progression.get("rating_change", 0)) if bool(progression.get("ok", false)) else 0
	var result_label: String = "ПОБЕДА" if score == 1.0 else ("ПОРАЖЕНИЕ" if score == 0.0 else "НИЧЬЯ")
	var entry: Dictionary = {
		"source": "local_ai",
		"target_id": str(siege_target.get("id", "")),
		"target_name": str(siege_target.get("name", "AI-крепость")),
		"target_rating": int(siege_target.get("rating", 1000)),
		"target_moves_limit": int(siege_target.get("moves_limit", 4)),
		"player_moves_limit": match_config.get_moves_limit_for("w"),
		"score": score,
		"result": result_label,
		"winner_color": winning_color,
		"game_reason": reason,
		"timestamp": Time.get_datetime_string_from_system(),
		"scout_mode": training_scout_mode,
		"rating_before": rating_before,
		"rating_after": ProfileManager.rating,
		"rating_change": rating_change,
		"moves_before": int(progression.get("moves_before", ProfileManager.unlocked_max_moves)),
		"moves_after": int(progression.get("moves_after", ProfileManager.unlocked_max_moves)),
		"progression_saved": bool(progression.get("ok", false)),
		"battle_plies": battle_engine.move_history.size() if battle_engine != null else 0
	}
	var chronicle_saved: bool = siege_storage.record_raid_result(entry)
	if bool(progression.get("ok", false)):
		status_label.text += "\nЛокальный PvE-рейтинг: %+d Эло · %d / 36 ходов." % [
			rating_change,
			ProfileManager.unlocked_max_moves
		]
	else:
		status_label.text += "\nНе удалось обновить PvE-профиль: %s." % str(progression.get("reason", "ошибка сохранения"))
	if not chronicle_saved:
		status_label.text += "\nНе удалось сохранить хронику: %s." % siege_storage.last_error


func _on_result_dialog_confirmed() -> void:
	if siege_mode:
		get_tree().change_scene_to_file("res://src/ui/SiegeModeView.tscn")


func _copy_setup_pieces_to_board(source_setup, target_board, source_color: String) -> bool:
	if source_setup == null or source_setup.board_model == null or target_board == null:
		return false
	for source_piece in source_setup.board_model.get_pieces_for_color(source_color):
		var copy = BoardModelScript.PieceInstance.new(
			source_piece.id,
			source_piece.type_id,
			source_piece.color,
			source_piece.origin_pos,
			source_piece.size
		)
		copy.has_moved = source_piece.has_moved
		copy.modifiers = source_piece.modifiers.duplicate()
		if not target_board.add_piece(copy):
			return false
	return true


func _run_training_collision_check() -> void:
	var result: String = collision_resolver.evaluate_collision(white_setup, black_setup)
	if not game_state_machine.complete_collision_check(result):
		status_label.text = "Не удалось выполнить стыковку тренировочных построений."
		return
	_handle_completed_collision(result)


func _start_hotseat_side_setup(color: String) -> void:
	if color == "w":
		battle_engine = null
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
	board_container.set_board_state(board_model, active_color, false, "", [])
	_refresh_history()
	_refresh_controls()
	_refresh_view()
	_refresh_deck_quick_panel()


func _refresh_deck_quick_panel() -> void:
	if deck_storage == null or deck_quick_list == null:
		return
	for child in deck_quick_list.get_children():
		deck_quick_list.remove_child(child)
		child.queue_free()
	var decks: Array[Dictionary] = deck_storage.list_decks(active_color)
	if decks.is_empty():
		var empty_label := Label.new()
		empty_label.text = "Нет сохранённых построений для этой стороны."
		empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		deck_quick_list.add_child(empty_label)
	else:
		for index in range(decks.size()):
			var deck: Dictionary = decks[index]
			var button := Button.new()
			button.text = "%s · %d темпов" % [
				str(deck.get("name", "Построение")),
				int(deck.get("moves_limit", 0))
			]
			button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			button.custom_minimum_size = Vector2(48.0, 48.0)
			button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			button.pressed.connect(_on_quick_deck_selected.bind(index))
			deck_quick_list.add_child(button)


func _on_quick_deck_selected(slot_index: int) -> void:
	if (
		setup_engine == null
		or game_state_machine.current_state != GameStateMachineScript.State.STATE_SETUP_PHASE
	):
		return
	var deck: Dictionary = deck_storage.get_deck(active_color, slot_index)
	if deck.is_empty():
		status_label.text = "Выбранный слот Книги больше не существует."
		_refresh_deck_quick_panel()
		return

	var deck_limit: int = int(deck.get("moves_limit", 0))
	if siege_mode and deck_limit > ProfileManager.unlocked_max_moves:
		status_label.text = "В Осаде нельзя использовать построение выше текущего открытого гандикапа."
		return
	var replacement_board = null
	if not hotseat_mode:
		replacement_board = BoardModelScript.new(
			match_config.board_width,
			match_config.board_height
		)
		if training_mode or siege_mode:
			if not replacement_board.initialize_side(active_color):
				status_label.text = "Не удалось создать доску для загружаемого построения."
				return
			if training_scout_mode:
				var opponent_setup = white_setup if ai_color == "w" else black_setup
				if not _copy_setup_pieces_to_board(opponent_setup, replacement_board, ai_color):
					status_label.text = "Не удалось восстановить разведданные построения ИИ."
					return
		elif not replacement_board.initialize_standard_position():
			status_label.text = "Не удалось создать доску для загружаемого построения."
			return
	var replacement = SetupEngineScript.new(active_color, replacement_board, deck_limit)
	var moves: Array[String] = []
	for move_value in deck.get("moves_sequence", []):
		moves.append(str(move_value))
	if not replacement.load_from_uci(moves):
		status_label.text = "Построение отклонено: последовательность не проходит SetupEngine."
		return
	if not match_config.set_moves_limit_for(active_color, deck_limit):
		status_label.text = "Сохранённый лимит ходов недопустим."
		return

	setup_engine = replacement
	board_model = replacement.board_model
	if active_color == "w":
		white_setup = replacement
	else:
		black_setup = replacement
	moves_spin_box.set_value_no_signal(deck_limit)
	selected_piece_id = ""
	selected_moves.clear()
	status_label.text = "Загружено: %s. Позицию можно продолжить редактировать." % str(deck.get("name", "Построение"))
	_refresh_view()
	_refresh_history()
	_refresh_controls()
	_refresh_deck_quick_panel()


func _on_board_square_clicked(position: Vector2i) -> void:
	if game_state_machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE:
		_on_battle_square_clicked(position)
		return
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

	SoundManager.play_piece_place()
	var animated_moves: Array[Dictionary] = _build_animation_moves(before_positions)
	selected_piece_id = ""
	selected_moves.clear()
	board_container.set_board_state(board_model, active_color, match_config.is_defender_visible, "", [])
	board_container.animate_piece_moves(animated_moves)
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
	board_container.set_board_state(board_model, active_color, match_config.is_defender_visible, "", [])
	board_container.animate_piece_moves(animated_moves)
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

	if battle_engine != null:
		var start_label: Label = Label.new()
		start_label.text = "Начальная позиция"
		move_list.add_child(start_label)
		for index in range(battle_engine.move_history.size()):
			var record: Dictionary = battle_engine.move_history[index]
			var move_label: Label = Label.new()
			var move_number: int = int(record.get("fullmove_number", index + 1))
			var color_prefix: String = " " if str(record.get("color", "w")) == "w" else "… "
			var move_text: String = (
				str(record.get("uci", ""))
				+ (" = " + str(record.get("promotion", "")) if not str(record.get("promotion", "")).is_empty() else "")
			)
			move_label.text = ("%d.%s%s" % [move_number, color_prefix, move_text])
			move_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			move_list.add_child(move_label)
		return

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
	button.custom_minimum_size = Vector2(48.0, 48.0)
	button.pressed.connect(_on_history_step_selected.bind(step_index))
	return button


func _refresh_controls() -> void:
	var current_state: int = game_state_machine.current_state
	var in_setup_or_repair: bool = (
		current_state == GameStateMachineScript.State.STATE_SETUP_PHASE
		or current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX
	)
	fire_lanes_button.visible = training_mode and in_setup_or_repair
	var in_battle: bool = (
		current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE
		or current_state == GameStateMachineScript.State.STATE_GAME_OVER
	) and battle_engine != null
	if in_battle:
		deck_quick_panel.visible = false
		fire_lanes_button.visible = false
		ready_button.visible = false
		reset_button.visible = false
		claim_draw_button.visible = not battle_engine.is_game_over
		claim_draw_button.disabled = not (
			battle_engine.can_claim_fifty_move_draw()
			or battle_engine.can_claim_threefold_repetition()
		)
		tempo_label.text = "Ход: %s" % ("Белые" if battle_engine.side_to_move == "w" else "Чёрные")
		blitz_panel.visible = not battle_engine.is_game_over
		return
	claim_draw_button.visible = false

	ready_button.visible = true
	reset_button.visible = true
	if setup_engine == null:
		ready_button.disabled = true
		reset_button.disabled = true
		return

	reset_button.disabled = not _is_setup_editable()
	var is_paradox: bool = current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX
	var is_setup: bool = current_state == GameStateMachineScript.State.STATE_SETUP_PHASE
	var has_moves: bool = setup_engine.export_moves_uci().size() > 0
	deck_quick_panel.visible = is_setup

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
		color_option.disabled = hotseat_mode or training_mode or siege_mode or has_moves
		moves_spin_box.editable = not hotseat_mode and not training_mode and not siege_mode and not has_moves


func _refresh_view() -> void:
	if board_container == null or board_model == null:
		return
	var show_all_pieces: bool = (
		match_config.is_defender_visible
		or game_state_machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE
		or game_state_machine.current_state == GameStateMachineScript.State.STATE_GAME_OVER
	)
	var in_battle: bool = (
		game_state_machine.current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE
		or game_state_machine.current_state == GameStateMachineScript.State.STATE_GAME_OVER
	)
	board_container.set_fire_lanes_enabled(training_mode and training_show_fire_lanes and not in_battle)
	board_container.set_board_state(
		board_model,
		active_color,
		show_all_pieces,
		selected_piece_id,
		selected_moves
	)
	if battle_engine != null:
		var last_from: Vector2i = Vector2i(-1, -1)
		var last_to: Vector2i = Vector2i(-1, -1)
		if not battle_engine.last_move.is_empty():
			last_from = battle_engine.last_move.get("from", Vector2i(-1, -1))
			last_to = battle_engine.last_move.get("to", Vector2i(-1, -1))
		var checked_king: Vector2i = (
			battle_engine.get_king_position(battle_engine.side_to_move)
			if battle_engine.is_in_check
			else Vector2i(-1, -1)
		)
		board_container.set_battle_overlays(last_from, last_to, checked_king)
	else:
		board_container.set_battle_overlays(Vector2i(-1, -1), Vector2i(-1, -1), Vector2i(-1, -1))
	EventBus.board_changed.emit()


func _on_color_selected(index: int) -> void:
	if hotseat_mode or training_mode or siege_mode:
		return
	active_color = "w" if index == 0 else "b"
	moves_spin_box.value = match_config.get_moves_limit_for(active_color)
	_create_session()


func _on_moves_limit_changed(value: float) -> void:
	if match_config == null or hotseat_mode or training_mode or siege_mode:
		return
	if not match_config.set_moves_limit_for(active_color, int(value)):
		return
	_create_session()


func _on_scout_toggled(enabled: bool) -> void:
	if hotseat_mode or training_mode or siege_mode:
		return
	match_config.is_defender_visible = enabled
	_refresh_view()
	status_label.text = "Режим Разведки включён." if enabled else "Режим Слепой расстановки включён."


func _on_reset_pressed() -> void:
	if training_mode or siege_mode:
		if setup_engine != null and _is_setup_editable():
			setup_engine.undo_to_step(0)
			selected_piece_id = ""
			selected_moves.clear()
			_refresh_view()
			_refresh_history()
			_refresh_controls()
		return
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

	if training_mode or siege_mode:
		if current_state != GameStateMachineScript.State.STATE_SETUP_PHASE:
			return
		if not game_state_machine.complete_setup_phase(active_color):
			status_label.text = "Не удалось завершить расстановку игрока."
			return
		if game_state_machine.current_state == GameStateMachineScript.State.STATE_SETUP_PHASE:
			if not game_state_machine.complete_setup_phase(ai_color):
				status_label.text = "Не удалось завершить расстановку ИИ."
				return
		if game_state_machine.current_state == GameStateMachineScript.State.STATE_COLLISION_CHECK:
			_run_training_collision_check()
		return

	if not hotseat_mode:
		status_label.text = "Тестовая расстановка завершена. Для проверки стыковки выберите «Локальная дуэль (Hotseat)»."
		return

	if current_state != GameStateMachineScript.State.STATE_SETUP_PHASE:
		return
	if not game_state_machine.complete_setup_phase(active_color):
		return

	if active_color == "w":
		if ai_opponent_enabled:
			_build_ai_black_setup()
			return
		_show_handover(
			"Белая расстановка сохранена. Передайте устройство игроку за Чёрных.",
			"Игрок за Чёрных — начать",
			"BLACK_SETUP"
		)
	else:
		_run_hotseat_collision_check()



func _build_ai_black_setup() -> void:
	# The human attacks as White; the AI builds its Black defender blindly.
	var bot_result: Dictionary = bot_director.build_setup(
		"b",
		match_config.get_moves_limit_for("b"),
		false,
		null
	)
	if not bool(bot_result.get("ok", false)):
		status_label.text = "Не удалось построить позицию ИИ: %s" % str(bot_result.get("error", "неизвестная ошибка"))
		return

	black_setup = bot_result["setup"]
	setup_engine = black_setup
	board_model = black_setup.board_model
	active_color = "b"
	selected_piece_id = ""
	selected_moves.clear()
	match_config.is_defender_visible = false
	var selection_text: String = "слепой случайный пресет"
	status_label.text = "ИИ построил Чёрных: %s (%d ходов, %s)." % [
		str(bot_result.get("archetype", "")),
		match_config.get_moves_limit_for("b"),
		selection_text
	]
	board_container.set_board_state(board_model, active_color, false, "", [])
	_refresh_history()
	_refresh_controls()
	_refresh_view()

	if not game_state_machine.complete_setup_phase("b"):
		status_label.text = "Не удалось завершить фазу расстановки ИИ."
		return
	_run_hotseat_collision_check()


func _activate_white_paradox_repair() -> void:
	handover_overlay.visible = false
	active_color = "w"
	setup_engine = white_setup
	board_model = white_setup.board_model
	# GDD requires the White side to repair the paradox without seeing Black.
	match_config.is_defender_visible = false
	selected_piece_id = ""
	selected_moves.clear()
	status_label.text = "Конфликт геометрии: снимите шах со своего короля!"
	_refresh_view()
	_refresh_history()
	_refresh_controls()
	_refresh_paradox_validation()


func _run_hotseat_collision_check() -> void:
	var result: String = collision_resolver.evaluate_collision(white_setup, black_setup)
	if not game_state_machine.complete_collision_check(result):
		status_label.text = "Не удалось выполнить стыковку: проверьте обе расстановки."
		return
	_handle_completed_collision(result)


func _handle_completed_collision(result: String) -> void:
	var current_state: int = game_state_machine.current_state
	if current_state == GameStateMachineScript.State.STATE_RESOLVE_PARADOX:
		if training_mode and ai_color == "w":
			var repair: Dictionary = bot_director.resolve_white_paradox(white_setup, black_setup, collision_resolver)
			if bool(repair.get("resolved", false)):
				var repaired_result: String = str(repair.get("result", ""))
				if game_state_machine.update_paradox_validation(repaired_result) and game_state_machine.confirm_paradox_repair():
					_handle_completed_collision(game_state_machine.last_collision_result)
					return
			status_label.text = "ИИ не смог снять взаимный шах. Техническое поражение ИИ."
			game_state_machine.tick(Constants.PARADOX_BLITZ_SECONDS)
		elif training_mode and ai_color == "b":
			_activate_white_paradox_repair()
		elif ai_opponent_enabled:
			_activate_white_paradox_repair()
		else:
			_show_handover(
				"Конфликт геометрии: взаимный шах. Передайте устройство игроку за Белых для исправления позиции.",
				"Вернуться к исправлению Белым",
				"WHITE_REPAIR"
			)
		_refresh_controls()
		return

	if current_state == GameStateMachineScript.State.STATE_BATTLE_PHASE:
		SoundManager.play_board_impact()
		merged_board = collision_resolver.last_merged_board
		board_model = merged_board
		setup_engine = null
		battle_engine = BattleEngineScript.new(merged_board)
		battle_engine.win_condition_type = match_config.win_condition_type
		battle_engine.game_over.connect(_on_battle_game_over)
		if ai_opponent_enabled:
			ai_controller = ChessAIScript.new()
			ai_controller.move_ready.connect(_on_ai_move_ready)
		ai_setup_panel.visible = false
		ai_enabled_check.disabled = true
		ai_rating_slider.editable = false
		active_color = battle_engine.side_to_move
		match_config.is_defender_visible = true
		selected_piece_id = ""
		selected_moves.clear()
		subtitle_label.text = "Фаза 2 · Боевая партия"
		tempo_label.text = "Ход: Белые"
		board_container.set_board_state(board_model, active_color, true, "", [])
		blitz_panel.visible = true
		_refresh_battle_clock()
		if battle_engine.is_game_over:
			_on_battle_game_over(battle_engine.game_over_result)
		else:
			if battle_engine.current_status == "CHECK":
				SoundManager.play_check_alarm()
			status_label.text = (
				"Шах! Белые должны ответить на угрозу."
				if battle_engine.current_status == "CHECK"
				else "Ход Белых. Выберите фигуру, затем клетку назначения."
			)
		_refresh_history()
		_refresh_controls()
		if _is_ai_turn() and not battle_engine.is_game_over:
			_request_ai_turn()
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
		_activate_white_paradox_repair()
	handover_action = ""


func _on_paradox_timer_updated(seconds_remaining: float) -> void:
	blitz_label.text = "Блиц Белых: %.1f с" % seconds_remaining
	var displayed_second: int = int(ceil(maxf(0.0, seconds_remaining)))
	if displayed_second > 0 and displayed_second != _last_paradox_sound_second:
		SoundManager.play_timer_tick()
	_last_paradox_sound_second = displayed_second


func _on_game_over(reason: String, winning_color: String) -> void:
	var human_color: String = training_human_color if training_mode else "w"
	if winning_color.is_empty():
		SoundManager.play_draw()
	elif winning_color == human_color:
		SoundManager.play_victory()
	else:
		SoundManager.play_defeat()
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

	var winner_name: String = "Белые" if winning_color == "w" else "Чёрные"
	match reason:
		"WHITE_TECHNICAL_LOSS":
			status_label.text = "Время истекло. Техническое поражение Белых. Победа Чёрных."
		"WHITE_OPENING_MATE":
			status_label.text = "Победа Белых: король Чёрных под шахом при вскрытии позиции."
		"CHECKMATE":
			status_label.text = "Мат. Победили %s." % winner_name
		"STALEMATE":
			status_label.text = "Пат. Ничья."
		"DRAW_INSUFFICIENT_MATERIAL":
			status_label.text = "Ничья: недостаточно материала для мата."
		"DRAW_FIFTY_MOVE":
			status_label.text = "Ничья заявлена по правилу 50 ходов."
		"DRAW_SEVENTY_FIVE_MOVE":
			status_label.text = "Ничья по автоматическому правилу 75 ходов."
		"DRAW_REPETITION":
			status_label.text = "Ничья из-за повторения позиции."
		"TIMEOUT":
			status_label.text = "Время %s истекло. Победа %s." % [
				"Белых" if battle_engine != null and str(battle_engine.game_over_result.get("flagged_color", "")) == "w" else "Чёрных",
				winner_name
			]
		"TIMEOUT_DRAW":
			status_label.text = "Время истекло, но соперник не может поставить мат. Ничья."
		_:
			status_label.text = "Матч завершён."
	if siege_mode:
		_record_siege_result(reason, winning_color)
	_refresh_history()
	_refresh_controls()
	_refresh_view()
	result_dialog.dialog_text = status_label.text
	result_dialog.popup_centered()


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


func _on_claim_draw_pressed() -> void:
	if battle_engine == null or battle_engine.is_game_over:
		return
	if battle_engine.can_claim_threefold_repetition():
		battle_engine.claim_threefold_repetition()
	elif battle_engine.can_claim_fifty_move_draw():
		battle_engine.claim_fifty_move_draw()
	else:
		status_label.text = "Оснований для заявления ничьей пока нет."


func _create_battle_dialogs() -> void:
	promotion_dialog = Window.new()
	promotion_dialog.title = "Превращение пешки"
	promotion_dialog.size = Vector2i(340, 190)
	promotion_dialog.min_size = Vector2i(340, 190)
	promotion_dialog.close_requested.connect(_on_promotion_cancelled)

	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	promotion_dialog.add_child(margin)

	var promotion_layout: VBoxContainer = VBoxContainer.new()
	promotion_layout.add_theme_constant_override("separation", 14)
	margin.add_child(promotion_layout)

	var promotion_hint: Label = Label.new()
	promotion_hint.text = "Выберите фигуру для превращения пешки:"
	promotion_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	promotion_layout.add_child(promotion_hint)

	promotion_option = OptionButton.new()
	promotion_option.add_item("Ферзь", 0)
	promotion_option.add_item("Ладья", 1)
	promotion_option.add_item("Слон", 2)
	promotion_option.add_item("Конь", 3)
	promotion_option.select(0)
	promotion_option.custom_minimum_size = Vector2(0, 48)
	promotion_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	promotion_layout.add_child(promotion_option)

	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	promotion_layout.add_child(actions)

	var cancel_button: Button = Button.new()
	cancel_button.text = "Отмена"
	cancel_button.pressed.connect(_on_promotion_cancelled)
	actions.add_child(cancel_button)

	var confirm_button: Button = Button.new()
	confirm_button.text = "Превратить"
	confirm_button.pressed.connect(_on_promotion_confirmed)
	actions.add_child(confirm_button)

	add_child(promotion_dialog)
	promotion_dialog.hide()

	result_dialog = AcceptDialog.new()
	result_dialog.title = "Партия завершена"
	result_dialog.confirmed.connect(_on_result_dialog_confirmed)
	add_child(result_dialog)


func _on_battle_square_clicked(position: Vector2i) -> void:
	if battle_engine == null or battle_engine.is_game_over or _is_ai_turn():
		return
	var clicked_piece = board_model.get_piece_at(position)

	if not selected_piece_id.is_empty() and selected_moves.has(position):
		for move in battle_engine.get_legal_moves_for_piece(selected_piece_id):
			if move["to"] != position:
				continue
			if bool(move.get("is_promotion", false)):
				pending_promotion_piece_id = selected_piece_id
				pending_promotion_move = move.duplicate(true)
				promotion_option.select(0)
				promotion_dialog.popup_centered(promotion_dialog.size)
			else:
				_commit_battle_move(selected_piece_id, position, "queen")
			return

	if clicked_piece != null and clicked_piece.color == battle_engine.side_to_move:
		selected_piece_id = clicked_piece.id
		selected_moves = battle_engine.get_legal_destinations(selected_piece_id)
		status_label.text = "Выбрано: %s. Легальных ходов: %d." % [
			_piece_name(clicked_piece),
			selected_moves.size()
		]
	else:
		selected_piece_id = ""
		selected_moves.clear()
		status_label.text = "Выберите фигуру стороны, чей сейчас ход."
	_refresh_view()


func _on_promotion_cancelled() -> void:
	promotion_dialog.hide()
	pending_promotion_piece_id = ""
	pending_promotion_move.clear()


func _on_promotion_confirmed() -> void:
	promotion_dialog.hide()
	if battle_engine == null or pending_promotion_piece_id.is_empty():
		return
	var promotion_types: Array[String] = ["queen", "rook", "bishop", "knight"]
	var selected_index: int = promotion_option.selected
	var promotion_type: String = promotion_types[clampi(selected_index, 0, promotion_types.size() - 1)]
	var target: Vector2i = pending_promotion_move.get("to", Vector2i(-1, -1))
	_commit_battle_move(pending_promotion_piece_id, target, promotion_type)
	pending_promotion_piece_id = ""
	pending_promotion_move.clear()


func _commit_battle_move(piece_id: String, target: Vector2i, promotion_type: String) -> void:
	if battle_engine == null:
		return
	var before_positions: Dictionary = _capture_piece_positions()
	if not battle_engine.try_move(piece_id, target, promotion_type):
		status_label.text = "Ход отклонён: он нарушает правила шахмат."
		return

	SoundManager.play_piece_place()
	var animated_moves: Array[Dictionary] = _build_animation_moves(before_positions)
	active_color = battle_engine.side_to_move
	selected_piece_id = ""
	selected_moves.clear()
	_refresh_view()
	board_container.animate_piece_moves(animated_moves)
	_refresh_history()
	_refresh_controls()
	_refresh_battle_clock()
	# game_over is emitted synchronously by try_move(); don't overwrite the final result UI.
	if battle_engine.is_game_over:
		return

	if battle_engine.current_status == "CHECK":
		SoundManager.play_check_alarm()
	if _is_ai_turn():
		_request_ai_turn()
		return

	if battle_engine.current_status == "CHECK":
		status_label.text = "Шах! %s должны ответить." % ("Белые" if active_color == "w" else "Чёрные")
	else:
		status_label.text = "Ход %s. Выберите фигуру." % ("Белых" if active_color == "w" else "Чёрных")


func _is_ai_turn() -> bool:
	return (
		ai_opponent_enabled
		and battle_engine != null
		and battle_engine.side_to_move == ai_color
	)


func _on_fire_lanes_toggled(enabled: bool) -> void:
	if not training_mode:
		return
	training_show_fire_lanes = enabled
	_refresh_view()


func _request_ai_turn() -> void:
	if not _is_ai_turn() or battle_engine.is_game_over or ai_controller == null:
		return
	selected_piece_id = ""
	selected_moves.clear()
	status_label.text = "ИИ (%d Эло) выбирает ход…" % ai_rating
	_refresh_view()
	if not ai_controller.request_move(battle_engine, ai_rating, get_tree()):
		status_label.text = "Не удалось запустить поиск ИИ. Ход остаётся за ИИ."


func _on_ai_move_ready(move: Dictionary, promotion_type: String, stats: Dictionary) -> void:
	if not _is_ai_turn() or battle_engine.is_game_over:
		return
	var piece_id: String = str(move.get("piece_id", ""))
	var target: Variant = move.get("to", null)
	if piece_id.is_empty() or typeof(target) != TYPE_VECTOR2I:
		status_label.text = "ИИ не вернул допустимый ход. Ход остаётся за Чёрными."
		return
	_commit_battle_move(piece_id, target, promotion_type)


func _on_ai_enabled_toggled(enabled: bool) -> void:
	ai_opponent_enabled = enabled and hotseat_mode
	ai_color = "b"
	ai_rating_slider.editable = ai_opponent_enabled
	if ai_opponent_enabled:
		status_label.text = "ИИ строит позицию Чёрных в Фазе 1 и играет за Чёрных в Фазе 2."
	else:
		status_label.text = "Локальная дуэль: обе стороны управляются игроками."
	_refresh_view()


func _on_ai_rating_changed(value: float) -> void:
	ai_rating = clampi(int(round(value / 100.0) * 100), 600, 2400)
	ai_rating_label.text = "Сила ИИ: %d Эло" % ai_rating


func _on_battle_game_over(result: Dictionary) -> void:
	if game_state_machine == null:
		return
	var reason: String = str(result.get("status", "GAME_OVER"))
	var winner: String = str(result.get("winner_color", ""))
	if not game_state_machine.complete_battle(reason, winner):
		_on_game_over(reason, winner)


func _refresh_battle_clock() -> void:
	if battle_engine == null:
		return
	blitz_panel.visible = not battle_engine.is_game_over
	var white_clock: String = _format_clock(battle_engine.get_clock_seconds("w"))
	var black_clock: String = _format_clock(battle_engine.get_clock_seconds("b"))
	blitz_label.text = (
		"Б %s · Ч %s" % [white_clock, black_clock]
		if ResponsiveLayoutScript.is_portrait(get_viewport_rect().size)
		else "Белые %s  |  Чёрные %s  ·  +2 с/ход" % [white_clock, black_clock]
	)
	tempo_label.text = "Ход: %s" % (
		"Белые" if battle_engine.side_to_move == "w" else "Чёрные"
	)


func _format_clock(seconds: float) -> String:
	var total_seconds: int = maxi(0, int(ceil(seconds)))
	var minutes: int = int(total_seconds / 60)
	var remaining_seconds: int = total_seconds % 60
	return "%02d:%02d" % [minutes, remaining_seconds]
