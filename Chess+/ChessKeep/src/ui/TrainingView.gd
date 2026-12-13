extends Control

## Offline training configuration. No rating or handicap progression is awarded here.

const MatchScreenPath: String = "res://src/ui/MatchScreen.tscn"
const ResponsiveLayoutScript = preload("res://src/ui/ResponsiveLayout.gd")

var player_color_option: OptionButton
var player_moves_slider: HSlider
var player_moves_value: Label
var ai_moves_slider: HSlider
var ai_moves_value: Label
var ai_rating_slider: HSlider
var ai_rating_value: Label
var scout_check: CheckBox
var fire_lanes_check: CheckBox
var status_label: Label
var margin_container: MarginContainer
var scroll_container: ScrollContainer
var layout_container: VBoxContainer
var color_row_container: BoxContainer
var actions_container: BoxContainer


static func normalize_match_settings(settings: Dictionary) -> Dictionary:
	var player_color: String = str(settings.get("player_color", "w"))
	var player_moves: int = int(settings.get("player_moves_limit", 20))
	var ai_moves: int = int(settings.get("ai_moves_limit", 16))
	var ai_rating: int = int(settings.get("ai_rating", 1200))
	if player_color != "w" and player_color != "b":
		return {"ok": false, "error": "Выберите цвет игрока."}
	if player_moves < Constants.MIN_HANDICAP_MOVES or player_moves > Constants.MAX_SANDBOX_MOVES:
		return {"ok": false, "error": "Лимит игрока должен быть в диапазоне 4–54."}
	if ai_moves < Constants.MIN_HANDICAP_MOVES or ai_moves > Constants.MAX_COMPETITIVE_MOVES:
		return {"ok": false, "error": "Лимит ИИ должен быть в диапазоне 4–36."}
	if ai_rating < 600 or ai_rating > 2400 or ai_rating % 100 != 0:
		return {"ok": false, "error": "Рейтинг ИИ должен быть от 600 до 2400 с шагом 100."}
	return {
		"ok": true,
		"config": {
			"player_color": player_color,
			"player_moves_limit": player_moves,
			"ai_moves_limit": ai_moves,
			"ai_rating": ai_rating,
			"scout_mode": bool(settings.get("scout_mode", false)),
			"show_fire_lanes": bool(settings.get("show_fire_lanes", false))
		}
	}


func _ready() -> void:
	_build_interface()
	get_viewport().size_changed.connect(_update_layout)
	_update_layout()
	ResponsiveLayoutScript.apply_touch_targets(self)


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#131a22")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	margin_container = MarginContainer.new()
	margin_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin_container.add_theme_constant_override("margin_left", 24)
	margin_container.add_theme_constant_override("margin_right", 24)
	margin_container.add_theme_constant_override("margin_top", 20)
	margin_container.add_theme_constant_override("margin_bottom", 20)
	add_child(margin_container)

	scroll_container = ScrollContainer.new()
	scroll_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin_container.add_child(scroll_container)

	layout_container = VBoxContainer.new()
	layout_container.custom_minimum_size.x = 520
	layout_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	layout_container.add_theme_constant_override("separation", 12)
	scroll_container.add_child(layout_container)

	var title := Label.new()
	title.text = "Тренировочный полигон"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color("#f0dfb8"))
	layout_container.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Офлайн-матч против ИИ. Настройки тренировки не меняют рейтинг и прогрессию."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color("#b8c2ca"))
	layout_container.add_child(subtitle)

	var settings_panel := PanelContainer.new()
	layout_container.add_child(settings_panel)
	var settings_layout := VBoxContainer.new()
	settings_layout.add_theme_constant_override("separation", 14)
	settings_panel.add_child(settings_layout)

	color_row_container = HBoxContainer.new()
	settings_layout.add_child(color_row_container)
	var color_label := Label.new()
	color_label.text = "Цвет игрока"
	color_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	color_row_container.add_child(color_label)
	player_color_option = OptionButton.new()
	player_color_option.add_item("Белые", 0)
	player_color_option.add_item("Чёрные", 1)
	player_color_option.custom_minimum_size.x = 170
	color_row_container.add_child(player_color_option)

	player_moves_slider = _add_slider_row(settings_layout, "Ходы игрока", 4, 54, 1, 20)
	player_moves_value = _last_value_label
	ai_moves_slider = _add_slider_row(settings_layout, "Ходы ИИ", 4, 36, 1, 16)
	ai_moves_value = _last_value_label
	ai_rating_slider = _add_slider_row(settings_layout, "Рейтинг ИИ", 600, 2400, 100, 1200)
	ai_rating_value = _last_value_label

	scout_check = CheckBox.new()
	scout_check.text = "Режим Разведки — видеть построение ИИ в Фазе 1"
	settings_layout.add_child(scout_check)
	fire_lanes_check = CheckBox.new()
	fire_lanes_check.text = "Включить подсветку прострелов в Фазе 1"
	settings_layout.add_child(fire_lanes_check)

	actions_container = HBoxContainer.new()
	actions_container.add_theme_constant_override("separation", 10)
	layout_container.add_child(actions_container)
	var back_button := Button.new()
	back_button.text = "В меню"
	back_button.custom_minimum_size = Vector2(0, 48)
	back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_button.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://src/ui/MainMenu.tscn")
	)
	actions_container.add_child(back_button)
	var start_button := Button.new()
	start_button.text = "Начать тренировку"
	start_button.custom_minimum_size = Vector2(0, 48)
	start_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_button.pressed.connect(_start_training)
	actions_container.add_child(start_button)

	status_label = Label.new()
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.add_theme_color_override("font_color", Color("#d5b879"))
	layout_container.add_child(status_label)

	player_moves_slider.value_changed.connect(func(value: float) -> void:
		player_moves_value.text = str(int(value)) + " ходов"
	)
	ai_moves_slider.value_changed.connect(func(value: float) -> void:
		ai_moves_value.text = str(int(value)) + " ходов"
	)
	ai_rating_slider.value_changed.connect(func(value: float) -> void:
		ai_rating_value.text = str(int(value)) + " Эло"
	)


func _update_layout() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	if size.x > 0.0 and size.y > 0.0:
		viewport_size = size
	var portrait: bool = ResponsiveLayoutScript.is_portrait(viewport_size)
	layout_container.custom_minimum_size.x = maxf(240.0, minf(520.0, viewport_size.x - 32.0))
	color_row_container.vertical = portrait
	actions_container.vertical = portrait
	player_color_option.custom_minimum_size = Vector2(0.0 if portrait else 170.0, 48.0)
	margin_container.add_theme_constant_override("margin_left", 12 if portrait else 24)
	margin_container.add_theme_constant_override("margin_right", 12 if portrait else 24)
	margin_container.add_theme_constant_override("margin_top", 12 if portrait else 20)
	margin_container.add_theme_constant_override("margin_bottom", 12 if portrait else 20)
	ResponsiveLayoutScript.apply_touch_targets(self)


var _last_value_label: Label


func _add_slider_row(parent: VBoxContainer, title_text: String, minimum: float, maximum: float, step_value: float, initial: float) -> HSlider:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	parent.add_child(row)
	var title := Label.new()
	title.text = title_text
	row.add_child(title)
	var controls := HBoxContainer.new()
	row.add_child(controls)
	var slider := HSlider.new()
	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = step_value
	slider.value = initial
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.custom_minimum_size.y = 36
	controls.add_child(slider)
	_last_value_label = Label.new()
	_last_value_label.custom_minimum_size.x = 90
	_last_value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	controls.add_child(_last_value_label)
	_last_value_label.text = (str(int(initial)) + " Эло") if maximum > 100 else (str(int(initial)) + " ходов")
	return slider


func _start_training() -> void:
	var settings := {
		"player_color": "w" if player_color_option.selected == 0 else "b",
		"player_moves_limit": int(player_moves_slider.value),
		"ai_moves_limit": int(ai_moves_slider.value),
		"ai_rating": int(ai_rating_slider.value),
		"scout_mode": scout_check.button_pressed,
		"show_fire_lanes": fire_lanes_check.button_pressed
	}
	var normalized: Dictionary = normalize_match_settings(settings)
	if not bool(normalized.get("ok", false)):
		status_label.text = str(normalized.get("error", "Проверьте настройки матча."))
		return
	get_tree().root.set_meta("chess_keep_training_config", normalized["config"])
	get_tree().change_scene_to_file(MatchScreenPath)
