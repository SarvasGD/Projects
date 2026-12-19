extends RefCounted

## Owns only the visual construction of the match move-history list.
## MatchScreen remains the owner of game state and undo behavior.


func clear(target: VBoxContainer) -> void:
	_clear_children(target)


func render_battle_history(target: VBoxContainer, records: Array[Dictionary]) -> void:
	_clear_children(target)
	var start_label := Label.new()
	start_label.text = "Начальная позиция"
	target.add_child(start_label)
	for index in range(records.size()):
		var record: Dictionary = records[index]
		var move_label := Label.new()
		var move_number: int = int(record.get("fullmove_number", index + 1))
		var color_prefix: String = " " if str(record.get("color", "w")) == "w" else "… "
		var move_text: String = (
			str(record.get("uci", ""))
			+ (" = " + str(record.get("promotion", "")) if not str(record.get("promotion", "")).is_empty() else "")
		)
		move_label.text = "%d.%s%s" % [move_number, color_prefix, move_text]
		move_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		target.add_child(move_label)


func render_setup_history(
	target: VBoxContainer,
	moves: Array[String],
	on_step_selected: Callable
) -> void:
	_clear_children(target)
	target.add_child(_make_setup_button("Начальная позиция", 0, on_step_selected))
	for index in range(moves.size()):
		var move_text: String = _format_uci_move(moves[index])
		target.add_child(
			_make_setup_button("%02d. %s" % [index + 1, move_text], index + 1, on_step_selected)
		)


func _clear_children(target: VBoxContainer) -> void:
	for child in target.get_children():
		target.remove_child(child)
		child.queue_free()


func _make_setup_button(label_text: String, step_index: int, on_step_selected: Callable) -> Button:
	var button := Button.new()
	button.text = label_text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(48.0, 48.0)
	if on_step_selected.is_valid():
		button.pressed.connect(on_step_selected.bind(step_index))
	return button


func _format_uci_move(uci_move: String) -> String:
	if uci_move.length() != 4:
		return uci_move
	return "%s → %s" % [uci_move.substr(0, 2), uci_move.substr(2, 2)]
