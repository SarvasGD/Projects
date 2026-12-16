extends Control

## Offline siege lobby, personal fortress management and local AI target selection.

const DeckStorageScript = preload("res://src/storage/DeckStorage.gd")
const SiegeStorageScript = preload("res://src/storage/SiegeStorage.gd")
const TargetProviderScript = preload("res://src/ai/TargetProvider.gd")
const ResponsiveLayoutScript = preload("res://src/ui/ResponsiveLayout.gd")
const MatchLaunchRequestScript = preload("res://src/core/MatchLaunchRequest.gd")

var deck_storage
var siege_storage
var target_provider
var current_limit: int = Constants.MIN_HANDICAP_MOVES
var selected_limit: int = Constants.MIN_HANDICAP_MOVES
var black_decks: Array[Dictionary] = []
var limit_option: OptionButton
var deck_option: OptionButton
var fortress_status: Label
var fortress_registry: VBoxContainer
var raid_status: Label
var chronicle_list: VBoxContainer
var target_list: VBoxContainer
var scout_check: CheckBox
var current_targets: Array[Dictionary] = []
var _root_margin: MarginContainer
var _main_layout: VBoxContainer
var _assign_row: BoxContainer


func _ready() -> void:
	deck_storage = DeckStorageScript.new()
	siege_storage = SiegeStorageScript.new()
	target_provider = TargetProviderScript.new()
	current_limit = int(ProfileManager.unlocked_max_moves)
	_build_interface()
	_refresh_fortress_tab()
	_refresh_raid_tab()
	_refresh_chronicle_tab()
	if not get_viewport().size_changed.is_connected(_update_layout):
		get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	ResponsiveLayoutScript.apply_touch_targets(self)


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#131a22")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	_root_margin = MarginContainer.new()
	_root_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root_margin.add_theme_constant_override("margin_left", 24)
	_root_margin.add_theme_constant_override("margin_right", 24)
	_root_margin.add_theme_constant_override("margin_top", 20)
	_root_margin.add_theme_constant_override("margin_bottom", 20)
	add_child(_root_margin)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_root_margin.add_child(scroll)

	_main_layout = VBoxContainer.new()
	_main_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_main_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_main_layout.add_theme_constant_override("separation", 10)
	scroll.add_child(_main_layout)
	var layout: VBoxContainer = _main_layout

	var title := Label.new()
	title.text = "Асинхронная Осада"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#f0dfb8"))
	layout.add_child(title)

	var profile := Label.new()
	profile.text = "Локальный PvE-рейтинг: %d Эло · активный гандикап: %d / 36 ходов" % [
		ProfileManager.rating,
		current_limit
	]
	profile.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	profile.add_theme_color_override("font_color", Color("#b8c2ca"))
	layout.add_child(profile)

	var tabs := TabContainer.new()
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(tabs)

	var fortress_page := VBoxContainer.new()
	fortress_page.name = "Моя Крепость"
	fortress_page.add_theme_constant_override("separation", 10)
	tabs.add_child(fortress_page)
	_build_fortress_page(fortress_page)

	var raid_page := VBoxContainer.new()
	raid_page.name = "Штурм"
	raid_page.add_theme_constant_override("separation", 10)
	tabs.add_child(raid_page)
	_build_raid_page(raid_page)

	var chronicle_page := VBoxContainer.new()
	chronicle_page.name = "Хроника Осад"
	chronicle_page.add_theme_constant_override("separation", 10)
	tabs.add_child(chronicle_page)
	_build_chronicle_page(chronicle_page)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	layout.add_child(actions)
	var back := Button.new()
	back.text = "В меню"
	back.custom_minimum_size = Vector2(0, 48)
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://src/ui/MainMenu.tscn")
	)
	actions.add_child(back)
	var training := Button.new()
	training.text = "Тренировочный полигон"
	training.custom_minimum_size = Vector2(0, 48)
	training.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	training.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://src/ui/TrainingView.tscn")
	)
	actions.add_child(training)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_update_layout()


func _update_layout() -> void:
	if _root_margin == null or _assign_row == null:
		return
	var viewport_size: Vector2 = get_viewport_rect().size
	var portrait: bool = ResponsiveLayoutScript.is_portrait(viewport_size)
	var horizontal_inset: int = 8 if portrait else 24
	var vertical_inset: int = 12 if portrait else 20
	_root_margin.add_theme_constant_override("margin_left", horizontal_inset)
	_root_margin.add_theme_constant_override("margin_right", horizontal_inset)
	_root_margin.add_theme_constant_override("margin_top", vertical_inset)
	_root_margin.add_theme_constant_override("margin_bottom", vertical_inset)
	_main_layout.custom_minimum_size.x = maxf(280.0, viewport_size.x - horizontal_inset * 2.0 - 8.0) if portrait else 0.0
	_assign_row.vertical = portrait
	ResponsiveLayoutScript.apply_touch_targets(self)


func _build_fortress_page(page: VBoxContainer) -> void:
	var intro := Label.new()
	intro.text = "Назначьте сохранённое построение Чёрных защитой для каждого достигнутого лимита."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(intro)

	_assign_row = BoxContainer.new()
	page.add_child(_assign_row)
	limit_option = OptionButton.new()
	limit_option.custom_minimum_size = Vector2(0, 48)
	limit_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	limit_option.item_selected.connect(_on_fortress_limit_selected)
	_assign_row.add_child(limit_option)
	deck_option = OptionButton.new()
	deck_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_assign_row.add_child(deck_option)
	var assign_button := Button.new()
	assign_button.text = "Назначить"
	assign_button.custom_minimum_size = Vector2(0, 48)
	assign_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	assign_button.pressed.connect(_assign_selected_fortress)
	_assign_row.add_child(assign_button)

	fortress_status = Label.new()
	fortress_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fortress_status.add_theme_color_override("font_color", Color("#d5b879"))
	page.add_child(fortress_status)

	var registry_title := Label.new()
	registry_title.text = "Назначенные крепости"
	page.add_child(registry_title)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 180
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	fortress_registry = VBoxContainer.new()
	fortress_registry.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(fortress_registry)


func _build_raid_page(page: VBoxContainer) -> void:
	var title := Label.new()
	title.text = "Три локальные AI-крепости"
	title.add_theme_font_size_override("font_size", 18)
	page.add_child(title)
	raid_status = Label.new()
	raid_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raid_status.add_theme_color_override("font_color", Color("#d5b879"))
	page.add_child(raid_status)

	var explanation := Label.new()
	explanation.text = "Это симулируемые гарнизоны ИИ, а не реальные игроки. Все построения создаются локально и проверяются движком расстановки. Рейды полностью офлайн."
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	page.add_child(explanation)

	scout_check = CheckBox.new()
	scout_check.text = "Разведка: показывать крепость противника до начала штурма"
	scout_check.button_pressed = false
	page.add_child(scout_check)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	target_list = VBoxContainer.new()
	target_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_list.add_theme_constant_override("separation", 8)
	scroll.add_child(target_list)


func _build_chronicle_page(page: VBoxContainer) -> void:
	var intro := Label.new()
	intro.text = "Последние 20 локальных рейдов против ИИ."
	page.add_child(intro)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(scroll)
	chronicle_list = VBoxContainer.new()
	chronicle_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(chronicle_list)


func _refresh_fortress_tab() -> void:
	black_decks = deck_storage.list_decks("b")
	limit_option.clear()
	for move_limit in range(Constants.MIN_HANDICAP_MOVES, current_limit + 1):
		limit_option.add_item("%d ходов" % move_limit, move_limit)
	limit_option.select(clampi(selected_limit - Constants.MIN_HANDICAP_MOVES, 0, limit_option.item_count - 1))
	_refresh_fortress_deck_options()


func _refresh_fortress_deck_options() -> void:
	selected_limit = int(limit_option.get_item_id(limit_option.selected)) if limit_option.item_count > 0 else current_limit
	deck_option.clear()
	var matching: int = 0
	for index in range(black_decks.size()):
		var deck: Dictionary = black_decks[index]
		if int(deck.get("moves_limit", 0)) != selected_limit:
			continue
		deck_option.add_item("%s · %d ходов" % [
			str(deck.get("name", "Крепость")),
			selected_limit
		])
		deck_option.set_item_metadata(matching, index)
		matching += 1
	var assigned: Dictionary = siege_storage.get_active_fortress(selected_limit)
	if assigned.is_empty():
		fortress_status.text = "Для %d ходов пока не назначена защитная крепость." % selected_limit
	else:
		fortress_status.text = "Активная крепость: %s (%d ходов)." % [
			str(assigned.get("name", "")),
			selected_limit
		]

	for child in fortress_registry.get_children():
		fortress_registry.remove_child(child)
		child.queue_free()
	var assigned_limits: Array[int] = siege_storage.get_assigned_limits(current_limit)
	if assigned_limits.is_empty():
		var empty := Label.new()
		empty.text = "Назначений пока нет."
		fortress_registry.add_child(empty)
	else:
		for move_limit in assigned_limits:
			var fortress: Dictionary = siege_storage.get_active_fortress(move_limit)
			var row := Label.new()
			row.text = "%d ходов — %s" % [move_limit, str(fortress.get("name", "Крепость"))]
			fortress_registry.add_child(row)


func _on_fortress_limit_selected(_index: int) -> void:
	_refresh_fortress_deck_options()


func _assign_selected_fortress() -> void:
	if deck_option.item_count == 0 or deck_option.selected < 0:
		fortress_status.text = "В Книге нет построения Чёрных с лимитом %d. Создайте его в Книге Построений." % selected_limit
		return
	var deck_index: int = int(deck_option.get_item_metadata(deck_option.selected))
	if deck_index < 0 or deck_index >= black_decks.size():
		fortress_status.text = "Выбранный слот Книги больше не существует."
		_refresh_fortress_tab()
		return
	var deck: Dictionary = black_decks[deck_index]
	if not siege_storage.assign_active_fortress(selected_limit, deck):
		fortress_status.text = siege_storage.last_error
		return
	fortress_status.text = "Назначена крепость «%s» для %d ходов." % [
		str(deck.get("name", "")),
		selected_limit
	]
	_refresh_fortress_tab()


func _refresh_raid_tab() -> void:
	current_targets.clear()
	for child in target_list.get_children():
		target_list.remove_child(child)
		child.queue_free()

	var result: Dictionary = target_provider.fetch_targets(
		ProfileManager.rating,
		current_limit
	)
	if not bool(result.get("ok", false)):
		raid_status.text = str(result.get("message", "Не удалось создать локальные AI-цели."))
		return

	for raw_target in result.get("targets", []):
		if not raw_target is Dictionary:
			continue
		var target: Dictionary = raw_target.duplicate(true)
		current_targets.append(target)
		_add_target_card(target)

	raid_status.text = "Доступно локальных AI-целей: %d." % current_targets.size()


func _add_target_card(target: Dictionary) -> void:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_list.add_child(card)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 4)
	card.add_child(content)

	var heading := Label.new()
	heading.text = "ИИ  ·  %s" % str(target.get("name", "AI-крепость"))
	heading.add_theme_font_size_override("font_size", 17)
	heading.add_theme_color_override("font_color", Color("#f0dfb8"))
	content.add_child(heading)

	var details := Label.new()
	details.text = "%d Эло  ·  %d ходов  ·  %s" % [
		int(target.get("rating", 1000)),
		int(target.get("moves_limit", 4)),
		str(target.get("archetype_name", "Архетип"))
	]
	details.add_theme_color_override("font_color", Color("#b8c2ca"))
	content.add_child(details)

	var attack := Button.new()
	attack.text = "Начать штурм"
	attack.custom_minimum_size = Vector2(0, 48)
	attack.pressed.connect(_start_raid.bind(target.duplicate(true)))
	content.add_child(attack)


func _start_raid(target: Dictionary) -> void:
	var request = MatchLaunchRequestScript.new()
	var validation_error: String = request.configure_siege(
		target,
		current_limit,
		scout_check.button_pressed
	)
	if not validation_error.is_empty():
		raid_status.text = validation_error
		return
	var root: Window = get_tree().root
	root.set_meta(MatchLaunchRequestScript.ROOT_META_KEY, request)
	var error: Error = get_tree().change_scene_to_file("res://src/ui/MatchScreen.tscn")
	if error != OK:
		root.remove_meta(MatchLaunchRequestScript.ROOT_META_KEY)
		raid_status.text = "Не удалось открыть экран штурма: %s." % error


func _refresh_chronicle_tab() -> void:
	for child in chronicle_list.get_children():
		chronicle_list.remove_child(child)
		child.queue_free()
	var entries: Array[Dictionary] = siege_storage.get_chronicle()
	if entries.is_empty():
		var empty := Label.new()
		empty.text = "Локальных рейдов пока нет."
		chronicle_list.add_child(empty)
		return
	for entry in entries:
		var row := Label.new()
		row.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var rating_change: int = int(entry.get("rating_change", 0))
		var rating_text: String = "%+d Эло" % rating_change
		row.text = "%s · %s · %s · %s" % [
			str(entry.get("timestamp", "")),
			str(entry.get("target_name", "AI-крепость")),
			str(entry.get("result", "Матч")),
			rating_text
		]
		chronicle_list.add_child(row)
