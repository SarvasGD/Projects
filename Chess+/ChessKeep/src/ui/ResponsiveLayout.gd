extends RefCounted
class_name ResponsiveLayout

## Shared responsive-layout rules for desktop and portrait touch screens.

static func is_portrait(viewport_size: Vector2) -> bool:
	return viewport_size.y > viewport_size.x


static func apply_touch_targets(root: Node, minimum_size: Vector2 = Vector2(48.0, 48.0)) -> void:
	if root is BaseButton:
		var button := root as Control
		button.custom_minimum_size = Vector2(
			maxf(button.custom_minimum_size.x, minimum_size.x),
			maxf(button.custom_minimum_size.y, minimum_size.y)
		)
	for child in root.get_children():
		apply_touch_targets(child, minimum_size)
