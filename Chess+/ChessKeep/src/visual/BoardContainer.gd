extends Control
class_name BoardContainer

## Shared presentation facade; the game controllers retain ownership of BoardModel.
signal square_clicked(position: Vector2i)

const BoardView2DScript = preload("res://src/visual/BoardView2D.gd")
const BoardView3DScript = preload("res://src/visual/BoardView3D.gd")

var _board_area: Control
var _view_2d: BoardView2D
var _viewport_container: SubViewportContainer
var _viewport: SubViewport
var _view_3d: BoardView3D
var _toolbar: PanelContainer
var _mode_button: Button
var _camera_reset_button: Button

var _board_model
var _active_color: String = "w"
var _defender_visible: bool = false
var _selected_piece_id: String = ""
var _legal_moves: Array[Vector2i] = []
var _annotation_mode: bool = false
var _fire_lanes_enabled: bool = false
var _last_move_from: Vector2i = Vector2i(-1, -1)
var _last_move_to: Vector2i = Vector2i(-1, -1)
var _checked_king_position: Vector2i = Vector2i(-1, -1)
var _view_mode: String = "2d"
var _has_board_state: bool = false
var _pending_event_moves: Array[Dictionary] = []
var _event_flush_scheduled: bool = false


func _ready() -> void:
	custom_minimum_size = Vector2(320.0, 372.0)
	_build_views()
	_build_toolbar()
	_connect_event_bus()
	_set_view_mode(str(ProfileManager.get_board_view_mode()), false)


func _exit_tree() -> void:
	_disconnect_event_bus()
	_pending_event_moves.clear()


func _build_views() -> void:
	_board_area = Control.new()
	_board_area.name = "BoardSurface"
	_board_area.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_board_area.offset_top = 52.0
	_board_area.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_board_area)

	_view_2d = BoardView2DScript.new()
	_view_2d.name = "BoardView2D"
	_view_2d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_view_2d.mouse_filter = Control.MOUSE_FILTER_STOP
	_board_area.add_child(_view_2d)
	_view_2d.square_clicked.connect(_on_2d_square_clicked)

	_viewport_container = SubViewportContainer.new()
	_viewport_container.name = "Board3DViewport"
	_viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_viewport_container.stretch = true
	_viewport_container.mouse_filter = Control.MOUSE_FILTER_STOP
	_board_area.add_child(_viewport_container)

	_viewport = SubViewport.new()
	_viewport.name = "BoardViewport"
	_viewport.size = Vector2i(512, 512)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_viewport_container.add_child(_viewport)

	_view_3d = BoardView3DScript.new()
	_view_3d.name = "BoardView3D"
	_viewport.add_child(_view_3d)
	_view_3d.square_clicked.connect(_on_3d_square_clicked)


func _build_toolbar() -> void:
	_toolbar = PanelContainer.new()
	_toolbar.name = "ViewToolbar"
	_toolbar.anchor_left = 1.0
	_toolbar.anchor_right = 1.0
	_toolbar.anchor_top = 0.0
	_toolbar.anchor_bottom = 0.0
	_toolbar.offset_left = -124.0
	_toolbar.offset_right = -8.0
	_toolbar.offset_top = 4.0
	_toolbar.offset_bottom = 48.0
	_toolbar.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_toolbar)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	_toolbar.add_child(row)

	_mode_button = Button.new()
	_mode_button.name = "ViewModeButton"
	_mode_button.custom_minimum_size = Vector2(110.0, 40.0)
	_mode_button.focus_mode = Control.FOCUS_NONE
	_mode_button.pressed.connect(_on_view_toggle_pressed)
	row.add_child(_mode_button)

	_camera_reset_button = Button.new()
	_camera_reset_button.name = "CameraResetButton"
	_camera_reset_button.custom_minimum_size = Vector2(112.0, 40.0)
	_camera_reset_button.focus_mode = Control.FOCUS_NONE
	_camera_reset_button.text = "Сброс камеры"
	_camera_reset_button.tooltip_text = "Вернуть исходный изометрический ракурс."
	_camera_reset_button.pressed.connect(_on_camera_reset_pressed)
	row.add_child(_camera_reset_button)


func _connect_event_bus() -> void:
	if not EventBus.board_reset.is_connected(_on_board_reset):
		EventBus.board_reset.connect(_on_board_reset)
	if not EventBus.board_changed.is_connected(_on_board_changed):
		EventBus.board_changed.connect(_on_board_changed)
	if not EventBus.piece_moved.is_connected(_on_piece_moved):
		EventBus.piece_moved.connect(_on_piece_moved)
	if not EventBus.piece_added.is_connected(_on_piece_changed):
		EventBus.piece_added.connect(_on_piece_changed)
	if not EventBus.piece_removed.is_connected(_on_piece_changed):
		EventBus.piece_removed.connect(_on_piece_changed)
	if not EventBus.terrain_changed.is_connected(_on_terrain_changed):
		EventBus.terrain_changed.connect(_on_terrain_changed)


func _disconnect_event_bus() -> void:
	if EventBus.board_reset.is_connected(_on_board_reset):
		EventBus.board_reset.disconnect(_on_board_reset)
	if EventBus.board_changed.is_connected(_on_board_changed):
		EventBus.board_changed.disconnect(_on_board_changed)
	if EventBus.piece_moved.is_connected(_on_piece_moved):
		EventBus.piece_moved.disconnect(_on_piece_moved)
	if EventBus.piece_added.is_connected(_on_piece_changed):
		EventBus.piece_added.disconnect(_on_piece_changed)
	if EventBus.piece_removed.is_connected(_on_piece_changed):
		EventBus.piece_removed.disconnect(_on_piece_changed)
	if EventBus.terrain_changed.is_connected(_on_terrain_changed):
		EventBus.terrain_changed.disconnect(_on_terrain_changed)


func set_board_state(
	model,
	active_color: String,
	show_defender: bool,
	selected_id: String,
	moves: Array[Vector2i]
) -> void:
	var should_reveal: bool = not _defender_visible and show_defender
	_board_model = model
	_active_color = active_color
	_defender_visible = show_defender
	_selected_piece_id = selected_id
	_legal_moves = moves.duplicate()
	_has_board_state = true
	_apply_state()
	if should_reveal and _view_2d != null:
		_view_2d.animate_fog_reveal()


func _apply_state() -> void:
	if not _has_board_state or _view_2d == null or _view_3d == null:
		return
	_view_2d.set_annotation_mode(_annotation_mode)
	_view_2d.set_fire_lanes_enabled(_fire_lanes_enabled)
	_view_2d.set_board_state(
		_board_model,
		_active_color,
		_defender_visible,
		_selected_piece_id,
		_legal_moves
	)
	_view_2d.set_battle_overlays(
		_last_move_from,
		_last_move_to,
		_checked_king_position
	)
	_view_3d.set_board_state(
		_board_model,
		_active_color,
		_defender_visible,
		_selected_piece_id,
		_legal_moves
	)


func set_view_mode(mode: String, persist: bool = true) -> void:
	_set_view_mode(mode, persist)


func _set_view_mode(mode: String, persist: bool) -> void:
	var normalized: String = "3d" if mode.to_lower() == "3d" else "2d"
	if persist and str(ProfileManager.get_board_view_mode()) != normalized:
		if not ProfileManager.set_board_view_mode(normalized):
			push_warning("BoardContainer: view preference could not be saved; current session mode is still applied.")
	_view_mode = normalized
	_view_2d.visible = _view_mode == "2d"
	_viewport_container.visible = _view_mode == "3d"
	_viewport.render_target_update_mode = (
		SubViewport.UPDATE_ALWAYS if _view_mode == "3d" else SubViewport.UPDATE_DISABLED
	)
	_mode_button.text = "Вид: 2D" if _view_mode == "2d" else "Вид: 3D"
	_mode_button.tooltip_text = "Переключить представление 2D / 3D."
	_camera_reset_button.visible = _view_mode == "3d"
	_toolbar.offset_left = -236.0 if _view_mode == "3d" else -124.0


func toggle_view_mode() -> void:
	set_view_mode("3d" if _view_mode == "2d" else "2d")


func get_active_view_mode() -> String:
	return _view_mode


func is_3d_view_active() -> bool:
	return _view_mode == "3d"


func get_board_model():
	return _board_model


func get_2d_view() -> BoardView2D:
	return _view_2d


func get_3d_view() -> BoardView3D:
	return _view_3d


func get_board_dimensions() -> Vector2i:
	if _view_3d == null:
		return Vector2i.ZERO
	return _view_3d.get_board_dimensions()


func set_annotation_mode(enabled: bool) -> void:
	_annotation_mode = enabled
	if _view_2d != null:
		_view_2d.set_annotation_mode(enabled)


func clear_tactical_annotations() -> void:
	if _view_2d != null:
		_view_2d.clear_tactical_annotations()


func add_tactical_annotation(from_position: Vector2i, to_position: Vector2i, color_id: String = "green") -> bool:
	return _view_2d != null and _view_2d.add_tactical_annotation(from_position, to_position, color_id)


func set_fire_lanes_enabled(enabled: bool) -> void:
	_fire_lanes_enabled = enabled
	if _view_2d != null:
		_view_2d.set_fire_lanes_enabled(enabled)


func set_battle_overlays(from_position: Vector2i, to_position: Vector2i, king_in_check: Vector2i) -> void:
	_last_move_from = from_position
	_last_move_to = to_position
	_checked_king_position = king_in_check
	if _view_2d != null:
		_view_2d.set_battle_overlays(from_position, to_position, king_in_check)


func animate_fog_reveal(duration: float = 0.86) -> void:
	if _view_2d != null:
		_view_2d.animate_fog_reveal(duration)
	if _view_3d != null:
		_view_3d.animate_fog_reveal(duration)


## Move notifications are published through EventBus; both views consume the same batch.
func animate_piece_moves(moves: Array[Dictionary]) -> void:
	for move in moves:
		var piece_id: String = str(move.get("id", ""))
		var from_value: Variant = move.get("from", null)
		var to_value: Variant = move.get("to", null)
		if piece_id.is_empty() or not (from_value is Vector2i) or not (to_value is Vector2i):
			continue
		EventBus.piece_moved.emit(piece_id, from_value, to_value)


func _on_board_reset() -> void:
	_pending_event_moves.clear()
	clear_tactical_annotations()
	_apply_state()


func _on_board_changed() -> void:
	_apply_state()


func _on_piece_changed(_piece_id: String) -> void:
	_apply_state()


func _on_terrain_changed(_position: Vector2i, _terrain_id: String) -> void:
	_apply_state()


func _on_piece_moved(piece_id: String, from_position: Vector2i, to_position: Vector2i) -> void:
	if _board_model == null:
		return
	var piece = _board_model.get_piece(piece_id)
	if piece == null:
		return
	_pending_event_moves.append({
		"id": piece_id,
		"from": from_position,
		"to": to_position,
		"type_id": piece.type_id,
		"color": piece.color
	})
	if not _event_flush_scheduled:
		_event_flush_scheduled = true
		call_deferred("_flush_event_piece_moves")


func _flush_event_piece_moves() -> void:
	_event_flush_scheduled = false
	if _board_model == null or _pending_event_moves.is_empty():
		_pending_event_moves.clear()
		return
	var moves: Array[Dictionary] = _pending_event_moves.duplicate(true)
	_pending_event_moves.clear()
	_apply_state()
	_view_2d.animate_piece_moves(moves)
	_view_3d.animate_piece_moves(moves)


func _on_2d_square_clicked(position: Vector2i) -> void:
	if _view_mode == "2d":
		square_clicked.emit(position)


func _on_3d_square_clicked(position: Vector2i) -> void:
	if _view_mode == "3d":
		square_clicked.emit(position)


func _on_view_toggle_pressed() -> void:
	toggle_view_mode()


func _on_camera_reset_pressed() -> void:
	if _view_3d != null:
		_view_3d.reset_camera()
