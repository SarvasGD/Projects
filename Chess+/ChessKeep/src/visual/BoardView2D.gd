extends Control
class_name BoardView2D

## Data-only board renderer for setup and battle phases.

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
const LAST_MOVE_FROM: Color = Color(0.28, 0.52, 0.82, 0.34)
const LAST_MOVE_TO: Color = Color(0.95, 0.72, 0.27, 0.48)
const CHECK_SQUARE: Color = Color(0.85, 0.16, 0.16, 0.52)

var board_model: BoardModel
var selected_color: String = "w"
var defender_visible: bool = false
var selected_piece_id: String = ""
var legal_moves: Array[Vector2i] = []
var last_move: Dictionary = {}
var checked_king_square: Vector2i = Vector2i(-1, -1)

var _piece_textures: Dictionary = {}
var _board_rect: Rect2 = Rect2()
var _cell_size: float = 0.0
var _animated_moves: Array[Dictionary] = []
var _animation_progress: float = 0.0
var _animation_tween: Tween
var _fog_alpha: float = 0.0
var _fog_tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(320, 320)
	for piece_type in PIECE_TEXTURE_PATHS:
		var texture_path: String = str(PIECE_TEXTURE_PATHS[piece_type])
		var texture: Texture2D = load(texture_path) as Texture2D
		if texture != null:
			_piece_textures[piece_type] = texture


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
	selected_piece_id = selected_id
	legal_moves = moves.duplicate()
	queue_redraw()


func set_phase_two_markers(last_move_data: Dictionary, king_square_in_check: Vector2i = Vector2i(-1, -1)) -> void:
	last_move = last_move_data.duplicate(true)
	checked_king_square = king_square_in_check
	queue_redraw()


## Shows the opponent's half while fading the setup fog away.
func reveal_full_board(duration: float = 0.9) -> void:
	defender_visible = true
	_fog_alpha = FOG_COLOR.a
	if _fog_tween != null and _fog_tween.is_running():
		_fog_tween.kill()
	_fog_tween = create_tween()
	_fog_tween.tween_method(_set_fog_alpha, FOG_COLOR.a, 0.0, maxf(0.05, duration))
	queue_redraw()


func _set_fog_alpha(value: float) -> void:
	_fog_alpha = value
	queue_redraw()


func animate_piece_moves(moves: Array[Dictionary]) -> void:
	if moves.is_empty():
		return
	if _animation_tween != null and _animation_tween.is_running():
		_animation_tween.kill()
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
	_draw_last_move()
	_draw_checked_king()
	_draw_selection()
	_draw_legal_moves()
	_draw_pieces()
	_draw_animated_pieces()
	_draw_fog()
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
	if defender_visible:
		return
	var own_zone_tag: String = Constants.WHITE_SETUP_ZONE if selected_color == "w" else Constants.BLACK_SETUP_ZONE
	for screen_row in range(board_model.board_height):
		for screen_column in range(board_model.board_width):
			var position: Vector2i = _screen_to_board(screen_column, screen_row)
			if board_model.has_zone_tag(position, own_zone_tag):
				draw_rect(_screen_cell_rect(screen_column, screen_row), OWN_ZONE_TINT, true)


func _draw_last_move() -> void:
	if last_move.is_empty():
		return
	var from_square: Vector2i = last_move.get("from", Vector2i(-1, -1))
	var to_square: Vector2i = last_move.get("to", Vector2i(-1, -1))
	var from_rect: Rect2 = _board_cell_rect(from_square)
	var to_rect: Rect2 = _board_cell_rect(to_square)
	if from_rect.size != Vector2.ZERO:
		draw_rect(from_rect, LAST_MOVE_FROM, true)
	if to_rect.size != Vector2.ZERO:
		draw_rect(to_rect, LAST_MOVE_TO, true)


func _draw_checked_king() -> void:
	if checked_king_square.x < 0:
		return
	var check_rect: Rect2 = _board_cell_rect(checked_king_square)
	if check_rect.size != Vector2.ZERO:
		draw_rect(check_rect, CHECK_SQUARE, true)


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
	if defender_visible:
		if _fog_alpha <= 0.01:
			return
		var full_fog: Color = Color(FOG_COLOR.r, FOG_COLOR.g, FOG_COLOR.b, _fog_alpha)
		draw_rect(_board_rect, full_fog, true)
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
		draw_rect(fog_rect, FOG_COLOR, true)
		var font: Font = ThemeDB.fallback_font
		var label: String = "ТУМАН ВОЙНЫ"
		var label_size: Vector2 = font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, 17)
		draw_string(
			font,
			fog_rect.get_center() + Vector2(-label_size.x * 0.5, 6.0),
			label,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			17,
			Color("#b7c1cc")
		)


func _draw_zone_divider() -> void:
	if defender_visible or board_model.board_height < 2:
		return
	var divider_y: float
	var white_zone_rows: int = int(board_model.board_height / 2)
	if selected_color == "w":
		divider_y = _board_rect.position.y + float(board_model.board_height - white_zone_rows) * _cell_size
	else:
		divider_y = _board_rect.position.y + float(white_zone_rows) * _cell_size
	draw_line(
		Vector2(_board_rect.position.x, divider_y),
		Vector2(_board_rect.end.x, divider_y),
		Color("#f0c879"),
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
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		var position: Vector2i = _position_at(event.position)
		if position.x >= 0:
			square_clicked.emit(position)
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