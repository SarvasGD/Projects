extends Control

const ResponsiveLayoutScript = preload("res://src/ui/ResponsiveLayout.gd")

## Entry point for the Phase 1 setup screen and local Hotseat flow.

@onready var profile_rating_label: Label = $ProfilePanel/ProfileMargin/ProfileContent/RatingLabel
@onready var profile_plateau_label: Label = $ProfilePanel/ProfileMargin/ProfileContent/PlateauLabel
@onready var profile_progress_bar: ProgressBar = $ProfilePanel/ProfileMargin/ProfileContent/MoveProgressBar
@onready var profile_progress_label: Label = $ProfilePanel/ProfileMargin/ProfileContent/ProgressLabel
@onready var profile_stats_label: Label = $ProfilePanel/ProfileMargin/ProfileContent/StatsLabel


func _ready() -> void:
	var start_button: Button = get_node_or_null("StartButton") as Button
	var hotseat_button: Button = get_node_or_null("HotseatButton") as Button
	var deck_button: Button = get_node_or_null("DeckBuilderButton") as Button
	var training_button: Button = get_node_or_null("TrainingButton") as Button
	var siege_button: Button = get_node_or_null("SiegeButton") as Button
	if start_button != null:
		start_button.pressed.connect(_on_start_pressed)
	if hotseat_button != null:
		hotseat_button.pressed.connect(_on_hotseat_pressed)
	if deck_button != null:
		deck_button.pressed.connect(_on_deck_builder_pressed)
	if training_button != null:
		training_button.pressed.connect(_on_training_pressed)
	if siege_button != null:
		siege_button.pressed.connect(_on_siege_pressed)
	if not ProfileManager.profile_updated.is_connected(_refresh_profile):
		ProfileManager.profile_updated.connect(_refresh_profile)
	_refresh_profile()
	get_viewport().size_changed.connect(_update_responsive_layout)
	_update_responsive_layout()
	ResponsiveLayoutScript.apply_touch_targets(self)


func _update_responsive_layout() -> void:
	var viewport_size: Vector2 = get_viewport_rect().size
	if size.x > 0.0 and size.y > 0.0:
		viewport_size = size
	var available_width: float = maxf(0.0, viewport_size.x - 32.0)
	var compact: bool = viewport_size.y < 620.0
	_set_centered_rect($Title, minf(440.0, available_width), 18.0 if compact else 25.0, 66.0 if compact else 82.0)
	_set_centered_rect($Subtitle, minf(560.0, available_width), 68.0 if compact else 88.0, 98.0 if compact else 122.0)
	var button_paths: Array[String] = ["StartButton", "HotseatButton", "TrainingButton", "SiegeButton", "DeckBuilderButton"]
	var first_button_y: float = 108.0 if compact else 142.0
	for index in range(button_paths.size()):
		var button := get_node(button_paths[index]) as Control
		_set_centered_rect(button, minf(360.0, available_width), first_button_y + index * 56.0, first_button_y + index * 56.0 + 48.0)
	var profile_top: float = first_button_y + button_paths.size() * 48.0 + (button_paths.size() - 1) * 8.0 + 16.0
	var profile_bottom: float = maxf(profile_top + 120.0, minf(600.0, viewport_size.y - 12.0))
	_set_centered_rect($ProfilePanel, minf(540.0, available_width), profile_top, profile_bottom)


func _set_centered_rect(control: Control, width: float, top: float, bottom: float) -> void:
	control.offset_left = -width * 0.5
	control.offset_right = width * 0.5
	control.offset_top = top
	control.offset_bottom = bottom


func _refresh_profile() -> void:
	var summary: Dictionary = ProfileManager.get_progress_summary()
	var moves: int = int(summary["unlocked_max_moves"])
	var maximum: int = int(summary["max_moves"])
	var current_plateau: String = str(summary["current_plateau_name"])
	var next_plateau: String = str(summary["next_plateau_name"])
	var wins_to_next: int = int(summary["wins_to_next_plateau"])

	profile_rating_label.text = "Рейтинг: %d Эло" % int(summary["rating"])
	profile_progress_bar.max_value = maximum
	profile_progress_bar.value = moves

	if next_plateau.is_empty():
		profile_plateau_label.text = "Текущее плато: %s · максимум достигнут" % current_plateau
		profile_progress_label.text = "%d / %d ходов · Цитадель построена" % [moves, maximum]
	else:
		profile_plateau_label.text = "Плато: %s  →  %s" % [current_plateau, next_plateau]
		profile_progress_label.text = "%d / %d ходов · до следующего плато: %d %s" % [
			moves, maximum, wins_to_next, _victory_word(wins_to_next)
		]

	profile_stats_label.text = "Рейтинговые матчи: %d · Победы: %d · Ничьи: %d · Поражения: %d" % [
		int(summary["rated_matches"]),
		int(summary["wins"]),
		int(summary["draws"]),
		int(summary["losses"])
	]



func _victory_word(count: int) -> String:
	var last_two: int = count % 100
	if last_two >= 11 and last_two <= 14:
		return "побед"
	match count % 10:
		1:
			return "победа"
		2, 3, 4:
			return "победы"
	return "побед"


func _on_start_pressed() -> void:
	get_tree().root.set_meta("chess_keep_hotseat", false)
	get_tree().change_scene_to_file("res://src/ui/MatchScreen.tscn")


func _on_hotseat_pressed() -> void:
	get_tree().root.set_meta("chess_keep_hotseat", true)
	get_tree().change_scene_to_file("res://src/ui/MatchScreen.tscn")

func _on_deck_builder_pressed() -> void:
	get_tree().change_scene_to_file("res://src/ui/DeckBuilderView.tscn")


func _on_training_pressed() -> void:
	get_tree().change_scene_to_file("res://src/ui/TrainingView.tscn")


func _on_siege_pressed() -> void:
	get_tree().change_scene_to_file("res://src/ui/SiegeModeView.tscn")
