extends Control

## Entry point for the Phase 1 playable setup screen.


func _ready() -> void:
	var start_button: Button = get_node_or_null("StartButton") as Button
	if start_button != null:
		start_button.pressed.connect(_on_start_pressed)


func _on_start_pressed() -> void:
	get_tree().change_scene_to_file("res://src/ui/MatchScreen.tscn")
