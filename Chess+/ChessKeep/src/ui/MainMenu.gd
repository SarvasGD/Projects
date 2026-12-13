extends Control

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
