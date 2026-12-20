extends Control
class_name BoardView2D

## Data-only board renderer and input surface for Phase 1.
## The model and SetupEngine remain the source of truth.

signal square_clicked(position: Vector2i)

const PIECE_TEXTURE_PATHS: Dictionary = {
	"pawn": "res://assets/pieces/pawn.svg",
	"knight": "res://assets/pieces/knight.svg",
	"bishop": "res://assets/pieces/bishop.svg",
	"rook": "res://assets/pieces/rook.svg",
	"queen": "res://assets/pieces/queen.svg",
	"king": "res://assets/pieces/king.svg"
}

const LIGHT_SQUARE: Color = Color("#e8e4d8")
const DARK_SQUARE: Color = Color("#779080")
const OWN_ZONE_TINT: Color = Color(0.82, 0.89, 0.78, 0.13)
const WHITE_PIECE_TINT: Color = Color("#f7f3e8")
const BLACK_PIECE_TINT: Color = Color("#202b38")
const BOARD_OUTLINE: Color = Color("#263342")
const LEGAL_MOVE_TINT: Color = Color(0.15, 0.55, 0.3, 0.68)
const FOG_COLOR: Color = Color(0.055, 0.075, 0.105, 0.96)
const ANNOTATION_COLORS: Dictionary = {
	"green": Color(0.24, 0.86, 0.38, 0.78),
	"yellow": Color(0.98, 0.78, 0.22, 0.82),
	"red": Color(0.96, 0.28, 0.25, 0.82)
}
const INVALID_POSITION: Vector2i = Vector2i(-1, -1)

var board_model: BoardModel
var selected_color: String = "w"
var defender_visible: bool = false
var selected_piece_id: String = ""
var legal_moves: Array[Vector2i] = []
var last_move_from: Vector2i = Vector2i(-1, -1)
var last_move_to: Vector2i = Vector2i(-1, -1)
var checked_king_position: Vector2i = Vector2i(-1, -1)
var fire_lanes_enabled: bool = false

var _fog_reveal_active: bool = false
var _fog_reveal_progress: float = 0.0
var _fog_tween: Tween
var _piece_textures: Dictionary = {}
var _board_rect: Rect2 = Rect2()
var _cell_size: float = 0.0
var _animated_moves: Array[Dictionary] = []
var _animation_progress: float = 0.0
var _animation_tween: Tween

var _tactical_annotations: Array[Dictionary] = []
var annotation_mode: bool = false
var _annotation_anchor: Vector2i = INVALID_POSITION
var _right_dragging: bool = false
var _right_drag_start: Vector2i = INVALID_POSITION
var _right_drag_current: Vector2i = INVALID_POSITION
var _right_drag_color: String = "green"
var _last_screen_touch_msec: int = -1000


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(320, 320)
	for piece_type in PIECE_TEXTURE_PATHS:
		var texture_path: String = str(PIECE_TEXTURE_PATHS[piece_type])
		var texture: Texture2D = load(texture_path) as Texture2D
		if texture != null:
			_piece_textures[piece_type] = texture


func _exit_tree() -> void:
	_cancel_fog_reveal()
	_cancel_piece_animation()


func _cancel_fog_reveal() -> void:
	if _fog_tween != null and _fog_tween.is_running():
		_fog_tween.kill()
	_fog_tween = null


func _cancel_piece_animation() -> void:
	if _animation_tween != null and _animation_tween.is_running():
		_animation_tween.kill()
	_animation_tween = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func set_board_state(
	model: BoardModel,
	active_color: String,
	show_defender: bool,
	selected_id: String,
	moves: Array[Vector2i]
) -> void:
	board_model = model
	selected_color = active_color
	defender_visible = show_defender
	if not show_defender:
		_fog_reveal_active = false
		_fog_reveal_progress = 0.0
	elif not _fog_reveal_active:
		_fog_reveal_progress = 1.0
	selected_piece_id = selected_id
	legal_moves = moves.duplicate()
	queue_redraw()


## Visual overlays used by the Phase 2 controller.
func set_battle_overlays(from_position: Vector2i, to_position: Vector2i, king_in_check: Vector2i) -> void:
	last_move_from = from_position
	last_move_to = to_position
	checked_king_position = king_in_check
	queue_redraw()


func set_fire_lanes_enabled(enabled: bool) -> void:
	fire_lanes_enabled = enabled
	queue_redraw()


## Reveal the opponent's half with a short alpha fade after the collision phase.
func animate_fog_reveal(duration: float = 0.85) -> void:
	defender_visible = true
	_fog_reveal_active = true
	_fog_reveal_progress = 0.0
	_cancel_fog_reveal()
	_fog_tween = create_tween()
	_fog_tween.tween_method(_set_fog_reveal_progress, 0.0, 1.0, maxf(0.05, duration))
	_fog_tween.tween_callback(_finish_fog_reveal)
	queue_redraw()


func _set_fog_reveal_progress(value: float) -> void:
	_fog_reveal_progress = value
	queue_redraw()


func _finish_fog_reveal() -> void:
	_fog_reveal_active = false
	_fog_reveal_progress = 1.0
	queue_redraw()


## Smoothly animate all pieces changed by one committed move (including castling rook).
func animate_piece_moves(moves: Array[Dictionary]) -> void:
	if moves.is_empty():
		return
	_cancel_piece_animation()
	_animated_moves = moves.duplicate(true)
	_animation_progress = 0.0
	_animation_tween = create_tween()
	_animation_tween.tween_method(_set_animation_progress, 0.0, 1.0, 0.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_animation_tween.tween_callback(_finish_animation)
	queue_redraw()


func _set_animation_progress(value: float) -> void:
	_animation_progress = value
	queue_redraw()


func _finish_animation() -> void:
	_animated_moves.clear()
	_animation_progress = 0.0
	queue_redraw()


## Annotation data is local presentation state; it never mutates BoardModel.
func set_annotation_mode(enabled: bool) -> void:
	annotation_mode = enabled
	_annotation_anchor = INVALID_POSITION
	queue_redraw()


func add_tactical_annotation(from_position: Vector2i, to_position: Vector2i, color_id: String = "green") -> bool:
	if board_model == null or not board_model.is_inside(from_position) or not board_model.is_inside(to_position):
		return false
	var normalized_color: String = color_id if ANNOTATION_COLORS.has(color_id) else "green"
	for index in range(_tactical_annotations.size() - 1, -1, -1):
		var existing: Dictionary = _tactical_annotations[index]
		if (
			existing.get("from") == from_position
			and existing.get("to") == to_position
			and str(existing.get("color", "green")) == normalized_color
		):
			_tactical_annotations.remove_at(index)
			queue_redraw()
			return true
	_tactical_annotations.append({
		"from": from_position,
		"to": to_position,
		"kind": "circle" if from_position == to_position else "arrow",
		"color": normalized_color
	})
	queue_redraw()
	return true


func get_tactical_annotations() -> Array[Dictionary]:
	return _tactical_annotations.duplicate(true)


func clear_tactical_annotations() -> void:
	_tactical_annotations.clear()
	_annotation_anchor = INVALID_POSITION
	_right_dragging = false
	_right_drag_start = INVALID_POSITION
	_right_drag_current = INVALID_POSITION
	queue_redraw()


## Two taps in annotation mode form an arrow; tapping the same square twice forms a circle.
func handle_annotation_tap(position: Vector2i) -> bool:
	if not annotation_mode or board_model == null or not board_model.is_inside(position):
		return false
	if _annotation_anchor == INVALID_POSITION:
		_annotation_anchor = position
		queue_redraw()
		return true
	var start_position: Vector2i = _annotation_anchor
	_annotation_anchor = INVALID_POSITION
	add_tactical_annotation(start_position, position, "green")
	return true


func _draw_tactical_annotations() -> void:
	for annotation in _tactical_annotations:
		var from_position: Vector2i = annotation.get("from", INVALID_POSITION)
		var to_position: Vector2i = annotation.get("to", INVALID_POSITION)
		var color_id: String = str(annotation.get("color", "green"))
		var tint: Color = ANNOTATION_COLORS["green"]
		if ANNOTATION_COLORS.has(color_id):
			tint = ANNOTATION_COLORS[color_id]
		if str(annotation.get("kind", "arrow")) == "circle":
			_draw_tactical_circle(from_position, tint)
		else:
			_draw_tactical_arrow(from_position, to_position, tint)

	if _annotation_anchor != INVALID_POSITION:
		_draw_tactical_circle(_annotation_anchor, Color(0.98, 0.88, 0.54, 0.46))
	if _right_dragging and board_model != null and board_model.is_inside(_right_drag_start) and board_model.is_inside(_right_drag_current):
		var preview: Color = ANNOTATION_COLORS["green"]
		if ANNOTATION_COLORS.has(_right_drag_color):
			preview = ANNOTATION_COLORS[_right_drag_color]
		preview.a *= 0.62
		_draw_tactical_arrow(_right_drag_start, _right_drag_current, preview)


func _draw_tactical_circle(position: Vector2i, tint: Color) -> void:
	if board_model == null or not board_model.is_inside(position):
		return
	var rect: Rect2 = _board_cell_rect(position)
	if rect.size == Vector2.ZERO:
		return
	draw_arc(rect.get_center(), _cell_size * 0.34, 0.0, TAU, 32, tint, maxf(3.0, _cell_size * 0.055), true)


func _draw_tactical_arrow(from_position: Vector2i, to_position: Vector2i, tint: Color) -> void:
	if board_model == null or not board_model.is_inside(from_position) or not board_model.is_inside(to_position):
		return
	if from_position == to_position:
		_draw_tactical_circle(from_position, tint)
		return
	var start: Vector2 = _board_cell_rect(from_position).get_center()
	var finish: Vector2 = _board_cell_rect(to_position).get_center()
	var direction: Vector2 = (finish - start).normalized()
	var line_width: float = maxf(4.0, _cell_size * 0.075)
	var head_length: float = _cell_size * 0.28
	draw_line(start, finish, tint, line_width, true)
	draw_line(finish, finish + direction.rotated(PI * 0.78) * head_length, tint, line_width, true)
	draw_line(finish, finish + direction.rotated(-PI * 0.78) * head_length, tint, line_width, true)


func _annotation_color_for_event(event: InputEventMouseButton) -> String:
	if event.ctrl_pressed:
		return "red"
	if event.shift_pressed:
		return "yellow"
	return "green"


func _draw() -> void:
	if board_model == null or board_model.board_width < 1 or board_model.board_height < 1:
		return

	var label_margin: Vector2 = Vector2(34.0, 30.0)
	var available: Vector2 = size - label_margin
	_cell_size = minf(
		available.x / float(board_model.board_width),
		available.y / float(board_model.board_height)
	)
	if _cell_size <= 1.0:
		return

	var board_size: Vector2 = Vector2(
		_cell_size * board_model.board_width,
		_cell_size * board_model.board_height
	)
	_board_rect = Rect2(
		Vector2(
			label_margin.x + (available.x - board_size.x) * 0.5,
			(available.y - board_size.y) * 0.5
		),
		board_size
	)

	_draw_squares()
	_draw_own_zone_tint()
	_draw_tactical_overlays()
	_draw_fire_lanes()
	_draw_selection()
	_draw_legal_moves()
	_draw_pieces()
	_draw_animated_pieces()
	_draw_fog()
	_draw_tactical_annotations()
	_draw_zone_divider()
	_draw_coordinates()
	draw_rect(_board_rect, BOARD_OUTLINE, false, 2.0)


func _draw_squares() -> void:
	for screen_row in range(board_model.board_height):
		for screen_column in range(board_model.board_width):
			var board_position: Vector2i = _screen_to_board(screen_column, screen_row)
			var square_color: Color = DARK_SQUARE if (board_position.x + board_position.y) % 2 == 0 else LIGHT_SQUARE
			draw_rect(_screen_cell_rect(screen_column, screen_row), square_color, true)


func _draw_own_zone_tint() -> void:
	var own_zone_tag: String = Constants.WHITE_SETUP_ZONE if selected_color == "w" else Constants.BLACK_SETUP_ZONE
	for screen_row in range(board_model.board_height):
		for screen_column in range(board_model.board_width):
			var position: Vector2i = _screen_to_board(screen_column, screen_row)
			if board_model.has_zone_tag(position, own_zone_tag):
				draw_rect(_screen_cell_rect(screen_column, screen_row), OWN_ZONE_TINT, true)


func _draw_tactical_overlays() -> void:
	var last_move_color: Color = Color(0.95, 0.72, 0.25, 0.28)
	var check_color: Color = Color(0.88, 0.22, 0.19, 0.42)
	if board_model.is_inside(last_move_from):
		draw_rect(_board_cell_rect(last_move_from), last_move_color, true)
	if board_model.is_inside(last_move_to):
		draw_rect(_board_cell_rect(last_move_to), last_move_color, true)
	if board_model.is_inside(checked_king_position):
		draw_rect(_board_cell_rect(checked_king_position), check_color, true)


func _draw_fire_lanes() -> void:
	if not fire_lanes_enabled or board_model == null:
		return
	var lane_color: Color = Color(0.92, 0.28, 0.20, 0.34)
	var font_color: Color = Color(0.98, 0.56, 0.34, 0.38)
	for piece_variant in board_model.pieces.values():
		var piece: BoardModel.PieceInstance = piece_variant as BoardModel.PieceInstance
		if piece.color != selected_color and not defender_visible:
			continue
		if piece.type_id == "pawn" or piece.type_id == "king":
			continue
		var definition: Dictionary = board_model.get_piece_definition(piece.type_id)
		var origin_center: Vector2 = _board_cell_rect(piece.origin_pos).get_center()
		var slide_vectors: Variant = definition.get("slide_vectors", [])
		if slide_vectors is Array:
			for raw_vector in slide_vectors:
				if not raw_vector is Array or raw_vector.size() < 2:
					continue
				var direction := Vector2i(int(raw_vector[0]), int(raw_vector[1]))
				var target: Vector2i = piece.origin_pos + direction
				while board_model.is_inside(target):
					var target_center: Vector2 = _board_cell_rect(target).get_center()
					draw_line(origin_center, target_center, lane_color, maxf(2.0, _cell_size * 0.045), true)
					var occupant = board_model.get_piece_at(target)
					if occupant != null:
						break
					target += direction
		var step_vectors: Variant = definition.get("step_vectors", [])
		if step_vectors is Array:
			for raw_vector in step_vectors:
				if not raw_vector is Array or raw_vector.size() < 2:
					continue
				var target := piece.origin_pos + Vector2i(int(raw_vector[0]), int(raw_vector[1]))
				if board_model.is_inside(target):
					var target_center: Vector2 = _board_cell_rect(target).get_center()
					draw_line(origin_center, target_center, font_color, maxf(1.0, _cell_size * 0.025), true)


func _draw_selection() -> void:
	if selected_piece_id.is_empty():
		return
	var selected_piece = board_model.get_piece(selected_piece_id)
	if selected_piece == null:
		return
	var selected_rect: Rect2 = _board_cell_rect(selected_piece.origin_pos, selected_piece.size)
	draw_rect(selected_rect.grow(-2.0), Color("#f0c879"), false, 3.0)


func _draw_legal_moves() -> void:
	for position in legal_moves:
		var cell_rect: Rect2 = _board_cell_rect(position)
		if cell_rect.size == Vector2.ZERO:
			continue
		var center: Vector2 = cell_rect.position + cell_rect.size * 0.5
		var radius: float = _cell_size * 0.14
		draw_circle(center, radius, LEGAL_MOVE_TINT)


func _draw_pieces() -> void:
	for piece_variant in board_model.pieces.values():
		var piece: BoardModel.PieceInstance = piece_variant as BoardModel.PieceInstance
		if piece.color != selected_color and not defender_visible:
			continue
		if _is_animating_piece(piece.id):
			continue
		_draw_piece_at(piece.type_id, piece.color, _board_cell_rect(piece.origin_pos, piece.size))


func _draw_animated_pieces() -> void:
	for move in _animated_moves:
		var from_position: Vector2i = move["from"]
		var to_position: Vector2i = move["to"]
		var piece_type: String = str(move["type_id"])
		var piece_color: String = str(move["color"])
		var from_rect: Rect2 = _board_cell_rect(from_position)
		var to_rect: Rect2 = _board_cell_rect(to_position)
		var animated_rect: Rect2 = from_rect
		animated_rect.position = from_rect.position.lerp(to_rect.position, _animation_progress)
		animated_rect.size = from_rect.size.lerp(to_rect.size, _animation_progress)
		_draw_piece_at(piece_type, piece_color, animated_rect)


func _draw_piece_at(piece_type: String, piece_color: String, target_rect: Rect2) -> void:
	if target_rect.size == Vector2.ZERO:
		return
	var inset: float = maxf(3.0, _cell_size * 0.12)
	var icon_rect: Rect2 = target_rect.grow(-inset)
	var texture: Texture2D = _piece_textures.get(piece_type) as Texture2D
	var tint: Color = WHITE_PIECE_TINT if piece_color == "w" else BLACK_PIECE_TINT
	if texture != null:
		draw_texture_rect(texture, icon_rect, false, tint)
	else:
		var fallback_font: Font = ThemeDB.fallback_font
		draw_string(fallback_font, icon_rect.position + Vector2(_cell_size * 0.25, _cell_size * 0.68), piece_type.left(1).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(_cell_size * 0.55), tint)


func _draw_fog() -> void:
	if defender_visible and not _fog_reveal_active:
		return
	var alpha: float = 1.0 if not defender_visible else 1.0 - _fog_reveal_progress
	if alpha <= 0.01:
		return
	var enemy_zone_tag: String = Constants.BLACK_SETUP_ZONE if selected_color == "w" else Constants.WHITE_SETUP_ZONE
	var fog_rect: Rect2 = Rect2()
	var has_fog: bool = false
	for screen_row in range(board_model.board_height):
		for screen_column in range(board_model.board_width):
			var position: Vector2i = _screen_to_board(screen_column, screen_row)
			if board_model.has_zone_tag(position, enemy_zone_tag):
				var cell_rect: Rect2 = _screen_cell_rect(screen_column, screen_row)
				if not has_fog:
					fog_rect = cell_rect
					has_fog = true
				else:
					fog_rect = fog_rect.merge(cell_rect)
	if has_fog:
		var fog_tint: Color = FOG_COLOR
		fog_tint.a *= alpha
		draw_rect(fog_rect, fog_tint, true)
		var font: Font = ThemeDB.fallback_font
		var label: String = "ТУМАН ВОЙНЫ"
		var label_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 17)
		var label_color: Color = Color("#b7c1cc")
		label_color.a *= alpha
		draw_string(
			font,
			fog_rect.get_center() + Vector2(-label_size.x * 0.5, 6.0),
			label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			17,
			label_color
		)

func _draw_zone_divider() -> void:
	if board_model.board_height < 2:
		return
	var divider_y: float
	var white_zone_rows: int = int(board_model.board_height / 2)
	if selected_color == "w":
		divider_y = _board_rect.position.y + float(board_model.board_height - white_zone_rows) * _cell_size
	else:
		divider_y = _board_rect.position.y + float(white_zone_rows) * _cell_size
	var divider_color: Color = Color("#f0c879")
	draw_line(
		Vector2(_board_rect.position.x, divider_y),
		Vector2(_board_rect.end.x, divider_y),
		divider_color,
		3.0,
		true
	)


func _draw_coordinates() -> void:
	var font: Font = ThemeDB.fallback_font
	var font_color: Color = Color("#d4d9dd")
	var font_size: int = 13
	for screen_column in range(board_model.board_width):
		var file_index: int = screen_column if selected_color == "w" else board_model.board_width - 1 - screen_column
		var file_label: String = _file_label(file_index)
		var label_width: float = font.get_string_size(file_label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var x: float = _board_rect.position.x + (float(screen_column) + 0.5) * _cell_size - label_width * 0.5
		draw_string(font, Vector2(x, _board_rect.end.y + 19.0), file_label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, font_color)

	for screen_row in range(board_model.board_height):
		var board_position: Vector2i = _screen_to_board(0, screen_row)
		var rank_label: String = str(board_position.y + 1)
		var label_height: float = font.get_string_size("8", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).y
		var y: float = _board_rect.position.y + (float(screen_row) + 0.5) * _cell_size + label_height * 0.3
		draw_string(font, Vector2(_board_rect.position.x - 22.0, y), rank_label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, font_color)


func _file_label(file_index: int) -> String:
	var remaining: int = file_index + 1
	var result: String = ""
	while remaining > 0:
		remaining -= 1
		result = String.chr(97 + remaining % 26) + result
		remaining = int(remaining / 26)
	return result


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			if event.pressed:
				_right_drag_start = _position_at(event.position)
				_right_drag_current = _right_drag_start
				_right_dragging = board_model != null and board_model.is_inside(_right_drag_start)
				_right_drag_color = _annotation_color_for_event(event)
			elif _right_dragging:
				var target: Vector2i = _position_at(event.position)
				if board_model != null and board_model.is_inside(target):
					add_tactical_annotation(_right_drag_start, target, _right_drag_color)
				_right_dragging = false
				_right_drag_start = INVALID_POSITION
				_right_drag_current = INVALID_POSITION
				queue_redraw()
			accept_event()
			return

		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			# Godot may synthesize a mouse click after InputEventScreenTouch.
			if _last_screen_touch_msec >= 0 and Time.get_ticks_msec() - _last_screen_touch_msec < 250:
				accept_event()
				return
			var position: Vector2i = _position_at(event.position)
			if annotation_mode:
				if board_model != null and board_model.is_inside(position):
					handle_annotation_tap(position)
			else:
				clear_tactical_annotations()
				if board_model != null and board_model.is_inside(position):
					square_clicked.emit(position)
			accept_event()
			return

	elif event is InputEventMouseMotion and _right_dragging:
		var current_position: Vector2i = _position_at(event.position)
		if current_position.x >= 0:
			_right_drag_current = current_position
			queue_redraw()
		accept_event()
		return

	elif event is InputEventScreenTouch and event.pressed:
		_last_screen_touch_msec = Time.get_ticks_msec()
		var touch_position: Vector2i = _position_at(event.position)
		if annotation_mode:
			if board_model != null and board_model.is_inside(touch_position):
				handle_annotation_tap(touch_position)
		else:
			clear_tactical_annotations()
			if board_model != null and board_model.is_inside(touch_position):
				square_clicked.emit(touch_position)
		accept_event()


func _position_at(local_position: Vector2) -> Vector2i:
	if _cell_size <= 0.0 or not _board_rect.has_point(local_position):
		return Vector2i(-1, -1)
	var screen_column: int = int(floor((local_position.x - _board_rect.position.x) / _cell_size))
	var screen_row: int = int(floor((local_position.y - _board_rect.position.y) / _cell_size))
	if screen_column < 0 or screen_column >= board_model.board_width or screen_row < 0 or screen_row >= board_model.board_height:
		return Vector2i(-1, -1)
	return _screen_to_board(screen_column, screen_row)


func _screen_to_board(screen_column: int, screen_row: int) -> Vector2i:
	if selected_color == "w":
		return Vector2i(screen_column, board_model.board_height - 1 - screen_row)
	return Vector2i(board_model.board_width - 1 - screen_column, screen_row)


func _board_to_screen(position: Vector2i) -> Vector2i:
	if selected_color == "w":
		return Vector2i(position.x, board_model.board_height - 1 - position.y)
	return Vector2i(board_model.board_width - 1 - position.x, position.y)


func _screen_cell_rect(screen_column: int, screen_row: int) -> Rect2:
	return Rect2(
		_board_rect.position + Vector2(screen_column, screen_row) * _cell_size,
		Vector2.ONE * _cell_size
	)


func _board_cell_rect(position: Vector2i, footprint: Vector2i = Vector2i.ONE) -> Rect2:
	if not board_model.is_inside(position):
		return Rect2()
	var screen_position: Vector2i = _board_to_screen(position)
	return Rect2(
		_board_rect.position + Vector2(screen_position) * _cell_size,
		Vector2(footprint.x, footprint.y) * _cell_size
	)


func _is_animating_piece(piece_id: String) -> bool:
	for move in _animated_moves:
		if str(move.get("id", "")) == piece_id:
			return true
	return false
