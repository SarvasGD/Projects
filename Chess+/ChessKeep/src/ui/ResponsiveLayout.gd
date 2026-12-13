extends RefCounted

## Shared responsive breakpoint and touch-target policy for all game screens.

static func is_portrait(viewport_size: Vector2) -> bool:
	return viewport_size.y > viewport_size.x


static func apply_touch_targets(root: Node) -> void:
	_apply_touch_targets_recursive(root)


static func _apply_touch_targets_recursive(node: Node) -> void:
	if node is BaseButton:
		var button: BaseButton = node as BaseButton
		button.custom_minimum_size = Vector2(
			maxf(button.custom_minimum_size.x, 48.0),
			maxf(button.custom_minimum_size.y, 48.0)
		)
	elif node is LineEdit or node is SpinBox:
		var field: Control = node as Control
		field.custom_minimum_size.y = maxf(field.custom_minimum_size.y, 48.0)
	elif node is Range:
		var slider: Control = node as Control
		slider.custom_minimum_size.y = maxf(slider.custom_minimum_size.y, 40.0)

	for child in node.get_children():
		_apply_touch_targets_recursive(child)
