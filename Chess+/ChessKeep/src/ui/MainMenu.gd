extends Control

## Entry point for the Phase 1 setup screen and local Hotseat flow.


func _ready() -> void:
	var start_button: Button = get_node_or_null("StartButton") as Button
	var hotseat_button: Button = get_node_or_null("HotseatButton") as Button
	var deck_button: Button = get_node_or_null("DeckBuilderButton") as Button
	if start_button != null:
		start_button.pressed.connect(_on_start_pressed)
	if hotseat_button != null:
		hotseat_button.pressed.connect(_on_hotseat_pressed)
	if deck_button != null:
		deck_button.pressed.connect(_on_deck_builder_pressed)


func _on_start_pressed() -> void:
	get_tree().root.set_meta("chess_keep_hotseat", false)
	get_tree().change_scene_to_file("res://src/ui/MatchScreen.tscn")


func _on_hotseat_pressed() -> void:
	get_tree().root.set_meta("chess_keep_hotseat", true)
	get_tree().change_scene_to_file("res://src/ui/MatchScreen.tscn")


func _on_deck_builder_pressed() -> void:
	get_tree().change_scene_to_file("res://src/ui/DeckBuilderView.tscn")
