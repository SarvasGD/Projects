extends Node3D
class_name BoardView3D

## Standalone procedural 3D board renderer.
## This view reads BoardModel only; it does not own or mutate game rules.
signal square_clicked(position: Vector2i)

const BoardModelScript = preload("res://src/core/BoardModel.gd")
const BOARD_MARBLE_SHADER = preload("res://src/visual/shaders/board_marble.gdshader")
const PIECE_MATERIAL_SHADER = preload("res://src/visual/shaders/piece_material.gdshader")
const FOG_OF_WAR_SHADER = preload("res://src/visual/shaders/fog_of_war_3d.gdshader")

const BOARD_SURFACE_Y: float = 0.015
const PIECE_BASE_Y: float = 0.025
const DEFAULT_CAMERA_PITCH: float = 0.9424778
const MIN_CAMERA_PITCH: float = 0.48
const MAX_CAMERA_PITCH: float = 1.30
const CAMERA_ORBIT_SENSITIVITY: float = 0.008
const TOUCH_DRAG_THRESHOLD: float = 12.0
const INVALID_POSITION: Vector2i = Vector2i(-1, -1)

const LIGHT_SQUARE: Color = Color("#e8e4d8")
const DARK_SQUARE: Color = Color("#779080")
const BOARD_BASE_COLOR: Color = Color("#263340")
const BOARD_TRIM_COLOR: Color = Color("#c2a16b")
const WHITE_PIECE_COLOR: Color = Color("#f6f0df")
const BLACK_PIECE_COLOR: Color = Color("#202b38")
const ACCENT_COLOR: Color = Color("#d7b46b")
const BACKGROUND_COLOR: Color = Color("#101a24")

@export var preview_standard_position: bool = false

var board_model
var selected_color: String = "w"
var defender_visible: bool = false
var selected_piece_id: String = ""
var legal_moves: Array[Vector2i] = []

var _board_dimensions: Vector2i = Vector2i.ZERO
var _board_geometry: Node3D
var _pieces_root: Node3D
var _camera: Camera3D
var _camera_viewport: Viewport
var _camera_resize_callback: Callable
var _external_model_scenes: Dictionary = {}
var _last_screen_touch_msec: int = -1
var _fog_instance: MeshInstance3D
var _fog_material: ShaderMaterial
var _fog_tween: Tween
var _fog_progress: float = 0.0
var _piece_nodes: Dictionary = {}
var _piece_animation_tween: Tween
var _piece_visual_signature: String = ""
var _camera_distance: float = 12.0
var _camera_yaw: float = 0.0
var _camera_pitch: float = DEFAULT_CAMERA_PITCH
var _mouse_orbit_active: bool = false
var _touch_positions: Dictionary = {}
var _touch_orbit_active: bool = false
var _single_touch_pending: bool = false
var _single_touch_index: int = -1
var _single_touch_position: Vector2 = Vector2.ZERO


func _ready() -> void:
	if board_model == null and preview_standard_position:
		var preview_model = BoardModelScript.new()
		if preview_model.initialize_standard_position():
			board_model = preview_model
			selected_color = "w"
			defender_visible = true
	_ensure_presentation_nodes()
	_load_external_model_catalog()
	_ensure_visual_roots()
	if board_model != null:
		_ensure_board_geometry()
		_rebuild_pieces()
		_sync_fog_state(defender_visible)
	_fit_camera()
	_camera_viewport = get_viewport()
	_camera_resize_callback = Callable(self, "_fit_camera")
	if _camera_viewport != null and not _camera_viewport.size_changed.is_connected(_camera_resize_callback):
		_camera_viewport.size_changed.connect(_camera_resize_callback)


func _exit_tree() -> void:
	_cancel_fog_reveal()
	_cancel_piece_animation()
	if (
		_camera_viewport != null
		and _camera_resize_callback.is_valid()
		and _camera_viewport.size_changed.is_connected(_camera_resize_callback)
	):
		_camera_viewport.size_changed.disconnect(_camera_resize_callback)
	_camera_resize_callback = Callable()
	_camera_viewport = null


## Compatible with the data handoff used by BoardView2D.
## Stage 19 will place both renderers behind the shared board container.
func set_board_state(
	model,
	active_color: String,
	show_defender: bool,
	selected_id: String,
	moves: Array[Vector2i]
) -> void:
	var previous_defender_visible: bool = defender_visible
	board_model = model
	selected_color = active_color
	defender_visible = show_defender
	selected_piece_id = selected_id
	legal_moves = moves.duplicate()
	if not is_node_ready():
		return
	if board_model == null:
		_cancel_fog_reveal()
		_cancel_piece_animation()
		if _board_geometry != null:
			remove_child(_board_geometry)
			_board_geometry.free()
			_board_geometry = null
		_fog_instance = null
		_fog_material = null
		_fog_progress = 0.0
		_board_dimensions = Vector2i.ZERO
		_rebuild_pieces()
		return
	var previous_dimensions: Vector2i = _board_dimensions
	_ensure_board_geometry()
	if _board_dimensions != previous_dimensions:
		_fit_camera()
	var next_piece_signature: String = _make_piece_visual_signature()
	if next_piece_signature != _piece_visual_signature:
		_rebuild_pieces()
	_sync_fog_state(previous_defender_visible)


func get_board_dimensions() -> Vector2i:
	return _board_dimensions


static func local_to_board_position(local_position: Vector3, board_width: int, board_height: int) -> Vector2i:
	if board_width < 1 or board_height < 1:
		return INVALID_POSITION
	var file_index: int = int(floor(local_position.x + float(board_width) * 0.5))
	var rank_index: int = int(floor(float(board_height) * 0.5 - local_position.z))
	if file_index < 0 or file_index >= board_width or rank_index < 0 or rank_index >= board_height:
		return INVALID_POSITION
	return Vector2i(file_index, rank_index)


static func board_to_local_position(
	position: Vector2i,
	board_width: int,
	board_height: int,
	height: float = PIECE_BASE_Y
) -> Vector3:
	return Vector3(
		float(position.x) - float(board_width) * 0.5 + 0.5,
		height,
		float(board_height) * 0.5 - float(position.y) - 0.5
	)


## Center of the opposing half in the renderer local X/Z plane.
static func get_enemy_half_center_z(board_height: int, active_color: String) -> float:
	return -float(board_height) * 0.25 if active_color == "w" else float(board_height) * 0.25


## Returns the local position for a piece moving on a smooth vertical arc.
static func get_piece_arc_position(start: Vector3, finish: Vector3, progress: float, arc_height: float) -> Vector3:
	var eased_progress: float = clampf(progress, 0.0, 1.0)
	return start.lerp(finish, eased_progress) + Vector3.UP * sin(eased_progress * PI) * maxf(0.0, arc_height)


static func get_piece_profile(piece_type: String) -> Array[Vector2]:
	var profile: Array[Vector2] = []
	match piece_type:
		"pawn":
			profile = [
				Vector2(0.255, 0.00), Vector2(0.335, 0.055), Vector2(0.325, 0.12),
				Vector2(0.225, 0.18), Vector2(0.165, 0.25), Vector2(0.13, 0.42),
				Vector2(0.165, 0.48), Vector2(0.12, 0.55)
			]
		"rook":
			profile = [
				Vector2(0.28, 0.00), Vector2(0.36, 0.06), Vector2(0.34, 0.14),
				Vector2(0.24, 0.21), Vector2(0.235, 0.60), Vector2(0.30, 0.67),
				Vector2(0.31, 0.77)
			]
		"knight":
			profile = [
				Vector2(0.26, 0.00), Vector2(0.34, 0.06), Vector2(0.32, 0.13),
				Vector2(0.205, 0.20), Vector2(0.16, 0.35), Vector2(0.145, 0.48),
				Vector2(0.12, 0.55)
			]
		"bishop":
			profile = [
				Vector2(0.26, 0.00), Vector2(0.34, 0.06), Vector2(0.32, 0.13),
				Vector2(0.205, 0.20), Vector2(0.15, 0.40), Vector2(0.19, 0.52),
				Vector2(0.11, 0.76)
			]
		"queen":
			profile = [
				Vector2(0.28, 0.00), Vector2(0.37, 0.06), Vector2(0.34, 0.14),
				Vector2(0.22, 0.21), Vector2(0.19, 0.48), Vector2(0.24, 0.56),
				Vector2(0.17, 0.70), Vector2(0.12, 0.79)
			]
		"king":
			profile = [
				Vector2(0.29, 0.00), Vector2(0.38, 0.06), Vector2(0.35, 0.14),
				Vector2(0.225, 0.21), Vector2(0.19, 0.49), Vector2(0.245, 0.58),
				Vector2(0.165, 0.72), Vector2(0.13, 0.82)
			]
		_:
			profile = get_piece_profile("pawn")
	return profile


## Shared lathe builder for the six data-driven piece silhouettes.
static func build_lathe_mesh(profile: Array[Vector2], radial_segments: int = 24) -> ArrayMesh:
	if profile.size() < 2 or radial_segments < 6:
		return null
	var segment_count: int = maxi(6, radial_segments)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)

	for ring_index in range(profile.size()):
		var ring: Vector2 = profile[ring_index]
		for segment_index in range(segment_count):
			var angle: float = TAU * float(segment_index) / float(segment_count)
			surface.add_vertex(Vector3(
				cos(angle) * ring.x,
				ring.y,
				sin(angle) * ring.x
			))

	for ring_index in range(profile.size() - 1):
		for segment_index in range(segment_count):
			var next_index: int = (segment_index + 1) % segment_count
			var lower_a: int = ring_index * segment_count + segment_index
			var lower_b: int = ring_index * segment_count + next_index
			var upper_a: int = (ring_index + 1) * segment_count + segment_index
			var upper_b: int = (ring_index + 1) * segment_count + next_index
			surface.add_index(lower_a)
			surface.add_index(upper_a)
			surface.add_index(lower_b)
			surface.add_index(lower_b)
			surface.add_index(upper_a)
			surface.add_index(upper_b)

	var bottom_center_index: int = profile.size() * segment_count
	surface.add_vertex(Vector3(0.0, profile[0].y, 0.0))
	for segment_index in range(segment_count):
		var next_index: int = (segment_index + 1) % segment_count
		surface.add_index(bottom_center_index)
		surface.add_index(segment_index)
		surface.add_index(next_index)

	var top_center_index: int = bottom_center_index + 1
	surface.add_vertex(Vector3(0.0, profile[profile.size() - 1].y, 0.0))
	var top_ring_offset: int = (profile.size() - 1) * segment_count
	for segment_index in range(segment_count):
		var next_index: int = (segment_index + 1) % segment_count
		surface.add_index(top_center_index)
		surface.add_index(top_ring_offset + next_index)
		surface.add_index(top_ring_offset + segment_index)

	surface.generate_normals()
	return surface.commit()


## A colored ArrayMesh surface for one parity of a W × H board.
static func build_tile_surface(board_width: int, board_height: int, light_tiles: bool) -> ArrayMesh:
	if board_width < 1 or board_height < 1:
		return null
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var indices := PackedInt32Array()
	for rank_index in range(board_height):
		for file_index in range(board_width):
			var is_light: bool = (file_index + rank_index) % 2 != 0
			if is_light != light_tiles:
				continue
			var x0: float = float(file_index) - float(board_width) * 0.5
			var x1: float = x0 + 1.0
			var z0: float = float(board_height) * 0.5 - float(rank_index)
			var z1: float = z0 - 1.0
			var start_index: int = vertices.size()
			vertices.append_array(PackedVector3Array([
				Vector3(x0, BOARD_SURFACE_Y, z0),
				Vector3(x1, BOARD_SURFACE_Y, z0),
				Vector3(x1, BOARD_SURFACE_Y, z1),
				Vector3(x0, BOARD_SURFACE_Y, z1)
			]))
			normals.append_array(PackedVector3Array([
				Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP
			]))
			indices.append_array(PackedInt32Array([
				start_index, start_index + 1, start_index + 2,
				start_index, start_index + 2, start_index + 3
			]))
	if vertices.is_empty():
		return null
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _ensure_presentation_nodes() -> void:
	_camera = get_node_or_null("Camera3D") as Camera3D
	if _camera == null:
		_camera = Camera3D.new()
		_camera.name = "Camera3D"
		add_child(_camera)
	_camera.current = true
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.near = 0.05
	_camera.far = 500.0

	if get_node_or_null("KeyLight") == null:
		var light := DirectionalLight3D.new()
		light.name = "KeyLight"
		light.rotation_degrees = Vector3(-54.0, -34.0, 0.0)
		light.light_energy = 1.55
		light.shadow_enabled = true
		light.shadow_blur = 1.0
		add_child(light)

	if get_node_or_null("WorldEnvironment") == null:
		var environment := Environment.new()
		environment.background_mode = Environment.BG_COLOR
		environment.background_color = BACKGROUND_COLOR
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = Color("#b7c8d8")
		environment.ambient_light_energy = 0.72
		var world := WorldEnvironment.new()
		world.name = "WorldEnvironment"
		world.environment = environment
		add_child(world)


func _ensure_visual_roots() -> void:
	# Board geometry is created lazily when a model arrives; avoid a temporary
	# empty BoardGeometry node shadowing the populated node during same-frame setup.
	_board_geometry = get_node_or_null("BoardGeometry") as Node3D
	_pieces_root = get_node_or_null("Pieces") as Node3D
	if _pieces_root == null:
		_pieces_root = Node3D.new()
		_pieces_root.name = "Pieces"
		add_child(_pieces_root)


func _load_external_model_catalog() -> void:
	_external_model_scenes.clear()
	var directory: DirAccess = DirAccess.open("res://assets/models")
	if directory == null:
		return
	directory.list_dir_begin()
	var file_name: String = directory.get_next()
	while not file_name.is_empty():
		if not directory.current_is_dir() and file_name.to_lower().ends_with(".glb"):
			var resource_path: String = "res://assets/models/" + file_name
			var packed_scene: PackedScene = load(resource_path) as PackedScene
			if packed_scene != null:
				var model_key: String = file_name.get_basename().to_lower()
				_external_model_scenes[model_key] = packed_scene
		file_name = directory.get_next()
	directory.list_dir_end()


func _ensure_board_geometry() -> void:
	if board_model == null:
		return
	var new_dimensions := Vector2i(board_model.board_width, board_model.board_height)
	if _board_geometry != null and new_dimensions == _board_dimensions:
		return
	_board_dimensions = new_dimensions
	_cancel_fog_reveal()
	_fog_instance = null
	_fog_material = null
	_fog_progress = 0.0
	_piece_visual_signature = ""
	if _board_geometry != null:
		remove_child(_board_geometry)
		_board_geometry.free()
	_board_geometry = Node3D.new()
	_board_geometry.name = "BoardGeometry"
	add_child(_board_geometry)

	var width: int = board_model.board_width
	var height: int = board_model.board_height
	_add_box_mesh(
		_board_geometry,
		"BoardFoundation",
		Vector3(float(width) + 0.24, 0.18, float(height) + 0.24),
		Vector3(0.0, -0.09, 0.0),
		_make_material(BOARD_BASE_COLOR, 0.24, 0.48)
	)

	var light_mesh := MeshInstance3D.new()
	light_mesh.name = "LightTiles"
	light_mesh.mesh = build_tile_surface(width, height, true)
	light_mesh.material_override = _make_board_marble_material(
		LIGHT_SQUARE, Color("#b7ad99"), 0.16, 0.72
	)
	_board_geometry.add_child(light_mesh)

	var dark_mesh := MeshInstance3D.new()
	dark_mesh.name = "DarkTiles"
	dark_mesh.mesh = build_tile_surface(width, height, false)
	dark_mesh.material_override = _make_board_marble_material(
		DARK_SQUARE, Color("#31483e"), 0.18, 0.78
	)
	_board_geometry.add_child(dark_mesh)

	var trim_material := _make_material(BOARD_TRIM_COLOR, 0.52, 0.38)
	_add_box_mesh(
		_board_geometry,
		"NorthTrim",
		Vector3(float(width) + 0.28, 0.075, 0.085),
		Vector3(0.0, 0.035, -float(height) * 0.5 - 0.055),
		trim_material
	)
	_add_box_mesh(
		_board_geometry,
		"SouthTrim",
		Vector3(float(width) + 0.28, 0.075, 0.085),
		Vector3(0.0, 0.035, float(height) * 0.5 + 0.055),
		trim_material
	)
	_add_box_mesh(
		_board_geometry,
		"WestTrim",
		Vector3(0.085, 0.075, float(height) + 0.12),
		Vector3(-float(width) * 0.5 - 0.055, 0.035, 0.0),
		trim_material
	)
	_add_box_mesh(
		_board_geometry,
		"EastTrim",
		Vector3(0.085, 0.075, float(height) + 0.12),
		Vector3(float(width) * 0.5 + 0.055, 0.035, 0.0),
		trim_material
	)
	_build_fog_overlay(width, height)


func _make_piece_visual_signature() -> String:
	if board_model == null:
		return ""
	var signature_parts: Array[String] = [
		selected_color,
		"defender:%s" % str(defender_visible),
		"selected:%s" % selected_piece_id
	]
	var piece_ids: Array = board_model.pieces.keys()
	piece_ids.sort()
	for raw_id in piece_ids:
		var piece = board_model.get_piece(str(raw_id))
		if piece == null or (piece.color != selected_color and not defender_visible):
			continue
		signature_parts.append(
			"%s:%s:%s:%d:%d:%d:%d" % [
				str(piece.id),
				str(piece.type_id),
				str(piece.color),
				piece.origin_pos.x,
				piece.origin_pos.y,
				piece.size.x,
				piece.size.y
			]
		)
	return "|".join(signature_parts)


func _rebuild_pieces() -> void:
	if _pieces_root == null:
		return
	_cancel_piece_animation()
	_piece_nodes.clear()
	for child in _pieces_root.get_children():
		_pieces_root.remove_child(child)
		child.queue_free()
	if board_model == null:
		_piece_visual_signature = ""
		return

	for piece_variant in board_model.pieces.values():
		var piece = piece_variant
		if piece == null or (piece.color != selected_color and not defender_visible):
			continue
		var piece_root := Node3D.new()
		piece_root.name = "Piece_" + str(piece.id).replace(" ", "_")
		piece_root.position = board_to_local_position(
			piece.origin_pos,
			board_model.board_width,
			board_model.board_height,
			PIECE_BASE_Y
		)
		piece_root.scale = Vector3(float(piece.size.x), 1.0, float(piece.size.y))
		if piece.color == "b":
			piece_root.rotation.y = PI
		_pieces_root.add_child(piece_root)
		_piece_nodes[str(piece.id)] = piece_root
		_build_piece_visual(
			piece_root, str(piece.type_id), str(piece.color), str(piece.id) == selected_piece_id
		)
	_piece_visual_signature = _make_piece_visual_signature()


func _build_piece_visual(
	parent: Node3D,
	piece_type: String,
	piece_color: String,
	is_selected: bool
) -> void:
	var body_material := _make_piece_shader_material(piece_color, is_selected, false)
	var accent_material := _make_piece_shader_material(piece_color, is_selected, true)
	var model := _instantiate_external_model(piece_type, piece_color)
	if model != null:
		parent.add_child(model)
		_apply_piece_material_to_model(model, body_material)
		return
	var body := MeshInstance3D.new()
	body.name = "ProceduralBody"
	body.mesh = build_lathe_mesh(get_piece_profile(piece_type), 28)
	body.material_override = body_material
	parent.add_child(body)

	match piece_type:
		"pawn":
			_add_sphere(parent, "PawnOrb", Vector3(0.0, 0.665, 0.0), Vector3(0.145, 0.155, 0.145), body_material)
		"rook":
			for x_sign in [-1.0, 1.0]:
				for z_sign in [-1.0, 1.0]:
					_add_box_mesh(
						parent,
						"RookMerlon_%s_%s" % [x_sign, z_sign],
						Vector3(0.13, 0.16, 0.13),
						Vector3(x_sign * 0.205, 0.815, z_sign * 0.205),
						body_material
					)
			_add_cylinder(parent, "RookCrownBand", 0.265, 0.265, 0.055, Vector3(0.0, 0.745, 0.0), accent_material)
		"knight":
			_add_capsule(parent, "KnightNeck", Vector3(0.0, 0.59, -0.045), Vector3(0.17, 0.29, 0.16), body_material, Vector3(18.0, 0.0, -12.0))
			_add_sphere(parent, "KnightHead", Vector3(0.0, 0.81, -0.15), Vector3(0.18, 0.19, 0.145), body_material)
			_add_box_mesh(parent, "KnightMuzzle", Vector3(0.17, 0.105, 0.26), Vector3(0.0, 0.755, -0.275), body_material)
			_add_cone(parent, "KnightEarNear", 0.075, 0.19, Vector3(-0.105, 0.975, -0.12), body_material)
			_add_cone(parent, "KnightEarFar", 0.075, 0.19, Vector3(0.105, 0.975, -0.12), body_material)
		"bishop":
			_add_sphere(parent, "BishopOrb", Vector3(0.0, 0.83, 0.0), Vector3(0.12, 0.14, 0.12), accent_material)
			_add_box_mesh(parent, "BishopMitreSlash", Vector3(0.045, 0.31, 0.045), Vector3(0.0, 0.88, 0.0), accent_material, Vector3(0.0, 0.0, 32.0))
			_add_cone(parent, "BishopMitre", 0.15, 0.28, Vector3(0.0, 0.79, 0.0), body_material)
		"queen":
			_add_sphere(parent, "QueenCrownCore", Vector3(0.0, 0.855, 0.0), Vector3(0.135, 0.115, 0.135), accent_material)
			for spike_index in range(5):
				var angle: float = TAU * float(spike_index) / 5.0
				_add_cone(
					parent,
					"QueenPoint_%d" % spike_index,
					0.052,
					0.22,
					Vector3(cos(angle) * 0.16, 0.91, sin(angle) * 0.16),
					accent_material
				)
		"king":
			_add_sphere(parent, "KingCrownCore", Vector3(0.0, 0.90, 0.0), Vector3(0.13, 0.12, 0.13), accent_material)
			_add_box_mesh(parent, "KingCrossVertical", Vector3(0.075, 0.32, 0.075), Vector3(0.0, 1.075, 0.0), accent_material)
			_add_box_mesh(parent, "KingCrossHorizontal", Vector3(0.27, 0.075, 0.075), Vector3(0.0, 1.09, 0.0), accent_material)


func _make_board_marble_material(
	stone_color: Color,
	vein_color: Color,
	metallic: float,
	roughness: float
) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = BOARD_MARBLE_SHADER
	material.set_shader_parameter("stone_color", stone_color)
	material.set_shader_parameter("vein_color", vein_color)
	material.set_shader_parameter("marble_scale", 1.35)
	material.set_shader_parameter("vein_strength", 0.34)
	material.set_shader_parameter("metallic", metallic)
	material.set_shader_parameter("base_roughness", roughness)
	material.set_shader_parameter("roughness_variation", 0.12)
	return material


func _make_piece_shader_material(piece_color: String, is_selected: bool, is_accent: bool) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = PIECE_MATERIAL_SHADER
	var albedo: Color = WHITE_PIECE_COLOR if piece_color == "w" else BLACK_PIECE_COLOR
	var vein: Color = Color("#d0c4aa") if piece_color == "w" else Color("#52616f")
	var metallic: float = 0.025 if piece_color == "w" else 0.72
	var roughness: float = 0.27 if piece_color == "w" else 0.31
	var marble_strength: float = 0.16 if piece_color == "w" else 0.10
	if is_accent:
		albedo = ACCENT_COLOR if piece_color == "w" else Color("#8d7043")
		vein = Color("#f0d7a0") if piece_color == "w" else Color("#c1a06b")
		metallic = 0.62
		roughness = 0.29
		marble_strength = 0.035
	material.set_shader_parameter("albedo_color", albedo)
	material.set_shader_parameter("vein_color", vein)
	material.set_shader_parameter("metallic", metallic)
	material.set_shader_parameter("roughness", roughness)
	material.set_shader_parameter("marble_strength", marble_strength)
	material.set_shader_parameter("rim_color", Color("#f7d58d"))
	material.set_shader_parameter("rim_power", 2.4)
	material.set_shader_parameter("rim_intensity", 1.8)
	material.set_shader_parameter("selected_strength", 1.0 if is_selected else 0.0)
	return material


func _apply_piece_material_to_model(node: Node, material: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = material
	for child in node.get_children():
		_apply_piece_material_to_model(child, material)


func _build_fog_overlay(width: int, height: int) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(float(width), maxf(0.5, float(height) * 0.5))
	_fog_material = ShaderMaterial.new()
	_fog_material.shader = FOG_OF_WAR_SHADER
	_fog_material.set_shader_parameter("fog_color", Color("#4c9ac5"))
	_fog_material.set_shader_parameter("fog_opacity", 0.42)
	_fog_material.set_shader_parameter("dissolve_progress", 0.0)
	_fog_instance = MeshInstance3D.new()
	_fog_instance.name = "FogOfWar"
	_fog_instance.mesh = plane
	_fog_instance.material_override = _fog_material
	_fog_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fog_instance.position = Vector3(
		0.0, 0.052, get_enemy_half_center_z(height, selected_color)
	)
	_fog_instance.visible = true
	_board_geometry.add_child(_fog_instance)


func _update_fog_alignment() -> void:
	if _fog_instance == null or board_model == null:
		return
	_fog_instance.position.z = get_enemy_half_center_z(board_model.board_height, selected_color)


func _sync_fog_state(previous_defender_visible: bool) -> void:
	_update_fog_alignment()
	if _fog_instance == null:
		return
	if not defender_visible:
		_show_fog_overlay()
	elif _fog_tween != null and _fog_tween.is_running():
		return
	elif not previous_defender_visible:
		animate_fog_reveal()
	else:
		_finish_fog_reveal()


func _show_fog_overlay() -> void:
	_cancel_fog_reveal()
	if _fog_instance == null:
		return
	_fog_instance.visible = true
	_set_fog_progress(0.0)


## Public transition hook for the Stage 19 board container and merge event.
func animate_fog_reveal(duration: float = 0.86) -> void:
	if _fog_instance == null or _fog_material == null:
		return
	_cancel_fog_reveal()
	_fog_instance.visible = true
	var safe_duration: float = maxf(0.05, duration)
	_fog_tween = create_tween()
	_fog_tween.set_trans(Tween.TRANS_CUBIC)
	_fog_tween.set_ease(Tween.EASE_IN_OUT)
	_fog_tween.tween_method(_set_fog_progress, _fog_progress, 1.0, safe_duration)
	_fog_tween.tween_callback(_finish_fog_reveal)


func _set_fog_progress(value: float) -> void:
	_fog_progress = clampf(value, 0.0, 1.0)
	if _fog_material != null:
		_fog_material.set_shader_parameter("dissolve_progress", _fog_progress)


func _finish_fog_reveal() -> void:
	_set_fog_progress(1.0)
	if _fog_instance != null:
		_fog_instance.visible = false
	_fog_tween = null


func _cancel_fog_reveal() -> void:
	if _fog_tween != null and _fog_tween.is_running():
		_fog_tween.kill()
	_fog_tween = null


func get_fog_dissolve_progress() -> float:
	return _fog_progress


func is_fog_overlay_visible() -> bool:
	return _fog_instance != null and _fog_instance.visible


## Animate one or more already-updated model pieces from their previous cells.
## Each move uses the BoardView2D keys: id, from, to; all pieces move in parallel.
func animate_piece_moves(moves: Array[Dictionary], duration: float = 0.34) -> void:
	if board_model == null or _piece_nodes.is_empty() or moves.is_empty():
		return
	var plans: Array[Dictionary] = []
	for move in moves:
		var piece_id: String = str(move.get("id", ""))
		var piece_root: Node3D = _piece_nodes.get(piece_id) as Node3D
		var from_value: Variant = move.get("from", INVALID_POSITION)
		var to_value: Variant = move.get("to", INVALID_POSITION)
		if piece_root == null or not (from_value is Vector2i) or not (to_value is Vector2i):
			continue
		var start: Vector3 = board_to_local_position(
			from_value, board_model.board_width, board_model.board_height, PIECE_BASE_Y
		)
		var finish: Vector3 = board_to_local_position(
			to_value, board_model.board_width, board_model.board_height, PIECE_BASE_Y
		)
		var distance: float = start.distance_to(finish)
		plans.append({
			"id": piece_id,
			"start": start,
			"finish": finish,
			"arc_height": clampf(0.34 + distance * 0.08, 0.34, 0.62)
		})
	if plans.is_empty():
		return
	_cancel_piece_animation()
	_piece_animation_tween = create_tween()
	_piece_animation_tween.set_parallel(true)
	for plan in plans:
		var piece_id: String = str(plan["id"])
		var piece_root: Node3D = _piece_nodes.get(piece_id) as Node3D
		if piece_root == null:
			continue
		var start: Vector3 = plan["start"]
		var finish: Vector3 = plan["finish"]
		piece_root.position = start
		var arc_height: float = float(plan["arc_height"])
		var arc_callable: Callable = Callable(self, "_set_piece_arc_position").bind(
			piece_id, start, finish, arc_height
		)
		_piece_animation_tween.tween_method(arc_callable, 0.0, 1.0, maxf(0.05, duration)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_piece_animation_tween.set_parallel(false)
	_piece_animation_tween.tween_callback(_finish_piece_animation)


func _set_piece_arc_position(progress: float, piece_id: String, start: Vector3, finish: Vector3, arc_height: float) -> void:
	var piece_root: Node3D = _piece_nodes.get(piece_id) as Node3D
	if piece_root == null:
		return
	piece_root.position = get_piece_arc_position(start, finish, progress, arc_height)


func _finish_piece_animation() -> void:
	_piece_animation_tween = null


func _cancel_piece_animation() -> void:
	if _piece_animation_tween != null and _piece_animation_tween.is_running():
		_piece_animation_tween.kill()
	_piece_animation_tween = null


func _instantiate_external_model(piece_type: String, piece_color: String) -> Node3D:
	var color_name: String = "white" if piece_color == "w" else "black"
	var color_short: String = "w" if piece_color == "w" else "b"
	var candidates: Array[String] = [
		color_name + "_" + piece_type,
		color_short + "_" + piece_type,
		piece_type + "_" + color_name,
		piece_type
	]
	var packed: PackedScene
	for candidate in candidates:
		if _external_model_scenes.has(candidate):
			packed = _external_model_scenes[candidate] as PackedScene
			break
	if packed == null:
		return null
	var instance: Node = packed.instantiate()
	var model_root: Node3D
	if instance is Node3D:
		model_root = instance as Node3D
	else:
		model_root = Node3D.new()
		model_root.add_child(instance)
	_normalize_external_model(model_root)
	return model_root


func _normalize_external_model(model_root: Node3D) -> void:
	var bounds: Dictionary = {
		"min": Vector3(INF, INF, INF),
		"max": Vector3(-INF, -INF, -INF),
		"has_mesh": false
	}
	_collect_model_bounds(model_root, Transform3D.IDENTITY, bounds)
	if not bool(bounds["has_mesh"]):
		return
	var bounds_min: Vector3 = bounds["min"]
	var bounds_max: Vector3 = bounds["max"]
	var model_height: float = bounds_max.y - bounds_min.y
	if model_height <= 0.0001:
		return
	var scale_factor: float = 0.95 / model_height
	var center_x: float = (bounds_min.x + bounds_max.x) * 0.5
	var center_z: float = (bounds_min.z + bounds_max.z) * 0.5
	model_root.scale *= scale_factor
	model_root.position += Vector3(-center_x, -bounds_min.y, -center_z) * scale_factor


func _collect_model_bounds(node: Node, parent_transform: Transform3D, bounds: Dictionary) -> void:
	var current_transform: Transform3D = parent_transform
	if node is Node3D:
		current_transform = parent_transform * (node as Node3D).transform
	if node is MeshInstance3D:
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		if mesh_instance.mesh != null:
			var local_bounds: AABB = mesh_instance.mesh.get_aabb()
			for corner_index in range(8):
				var corner := local_bounds.position + Vector3(
					local_bounds.size.x if (corner_index & 1) != 0 else 0.0,
					local_bounds.size.y if (corner_index & 2) != 0 else 0.0,
					local_bounds.size.z if (corner_index & 4) != 0 else 0.0
				)
				var world_corner: Vector3 = current_transform * corner
				var current_min: Vector3 = bounds["min"]
				var current_max: Vector3 = bounds["max"]
				bounds["min"] = Vector3(
					minf(current_min.x, world_corner.x),
					minf(current_min.y, world_corner.y),
					minf(current_min.z, world_corner.z)
				)
				bounds["max"] = Vector3(
					maxf(current_max.x, world_corner.x),
					maxf(current_max.y, world_corner.y),
					maxf(current_max.z, world_corner.z)
				)
				bounds["has_mesh"] = true
	for child in node.get_children():
		_collect_model_bounds(child, current_transform, bounds)


func _fit_camera() -> void:
	if _camera == null:
		return
	var width: int = board_model.board_width if board_model != null else 8
	var height: int = board_model.board_height if board_model != null else 8
	var viewport = get_viewport()
	var viewport_size: Vector2 = (
		viewport.get_visible_rect().size if viewport != null else Vector2(1024.0, 768.0)
	)
	var aspect: float = viewport_size.x / maxf(1.0, viewport_size.y)
	var longest: float = float(maxi(width, height))
	_camera_distance = maxf(4.0, longest * 1.91)
	_camera.size = maxf(float(height) * 1.7, (float(width) / maxf(0.35, aspect)) * 1.22)
	_apply_camera_pose()


func _apply_camera_pose() -> void:
	if _camera == null:
		return
	var horizontal_distance: float = cos(_camera_pitch) * _camera_distance
	_camera.position = Vector3(
		sin(_camera_yaw) * horizontal_distance,
		sin(_camera_pitch) * _camera_distance,
		cos(_camera_yaw) * horizontal_distance
	)
	_camera.look_at(Vector3.ZERO, Vector3.UP)


func reset_camera() -> void:
	_camera_yaw = 0.0
	_camera_pitch = DEFAULT_CAMERA_PITCH
	_fit_camera()


func _rotate_camera(delta: Vector2) -> void:
	_camera_yaw -= delta.x * CAMERA_ORBIT_SENSITIVITY
	_camera_pitch = clampf(
		_camera_pitch - delta.y * CAMERA_ORBIT_SENSITIVITY * 0.72,
		MIN_CAMERA_PITCH,
		MAX_CAMERA_PITCH
	)
	_apply_camera_pose()




func _add_box_mesh(
	parent: Node3D,
	node_name: String,
	box_size: Vector3,
	position: Vector3,
	material: Material,
	rotation_degrees: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = box_size
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = box
	instance.material_override = material
	instance.position = position
	instance.rotation_degrees = rotation_degrees
	parent.add_child(instance)
	return instance


func _add_sphere(
	parent: Node3D,
	node_name: String,
	position: Vector3,
	scale: Vector3,
	material: Material
) -> MeshInstance3D:
	var sphere := SphereMesh.new()
	sphere.radial_segments = 24
	sphere.rings = 12
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = sphere
	instance.material_override = material
	instance.position = position
	instance.scale = scale
	parent.add_child(instance)
	return instance


func _add_cylinder(
	parent: Node3D,
	node_name: String,
	top_radius: float,
	bottom_radius: float,
	height: float,
	position: Vector3,
	material: Material
) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = top_radius
	cylinder.bottom_radius = bottom_radius
	cylinder.height = height
	cylinder.radial_segments = 24
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = cylinder
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance


func _add_cone(
	parent: Node3D,
	node_name: String,
	radius: float,
	height: float,
	position: Vector3,
	material: Material
) -> MeshInstance3D:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = radius
	cone.height = height
	cone.radial_segments = 20
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = cone
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance


func _add_capsule(
	parent: Node3D,
	node_name: String,
	position: Vector3,
	scale: Vector3,
	material: Material,
	rotation_degrees: Vector3
) -> MeshInstance3D:
	var capsule := CapsuleMesh.new()
	capsule.radial_segments = 20
	capsule.rings = 8
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = capsule
	instance.material_override = material
	instance.position = position
	instance.scale = scale
	instance.rotation_degrees = rotation_degrees
	parent.add_child(instance)
	return instance


func _make_material(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_RIGHT:
			_mouse_orbit_active = mouse_event.pressed
			get_viewport().set_input_as_handled()
			return
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			if _last_screen_touch_msec >= 0 and Time.get_ticks_msec() - _last_screen_touch_msec < 250:
				return
			_emit_square_from_screen(mouse_event.position)
	elif event is InputEventMouseMotion and _mouse_orbit_active:
		var mouse_motion := event as InputEventMouseMotion
		_rotate_camera(mouse_motion.relative)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenTouch:
		var touch_event := event as InputEventScreenTouch
		if touch_event.pressed:
			var prior_touches: int = _touch_positions.size()
			_touch_positions[touch_event.index] = touch_event.position
			if prior_touches == 0:
				_single_touch_pending = true
				_single_touch_index = touch_event.index
				_single_touch_position = touch_event.position
			else:
				_single_touch_pending = false
			if _touch_positions.size() >= 2:
				_touch_orbit_active = true
				_single_touch_pending = false
				get_viewport().set_input_as_handled()
		else:
			if (
				_single_touch_pending
				and not _touch_orbit_active
				and touch_event.index == _single_touch_index
			):
				_emit_square_from_screen(touch_event.position)
			_last_screen_touch_msec = Time.get_ticks_msec()
			_touch_positions.erase(touch_event.index)
			if _touch_positions.size() < 2:
				_touch_orbit_active = false
			if _touch_positions.is_empty():
				_single_touch_pending = false
				_single_touch_index = -1
	elif event is InputEventScreenDrag:
		var touch_drag := event as InputEventScreenDrag
		if not _touch_positions.has(touch_drag.index):
			return
		if _touch_positions.size() >= 2:
			var previous_centroid: Vector2 = _touch_centroid()
			_touch_positions[touch_drag.index] = touch_drag.position
			var next_centroid: Vector2 = _touch_centroid()
			_rotate_camera(next_centroid - previous_centroid)
			_touch_orbit_active = true
			_single_touch_pending = false
			get_viewport().set_input_as_handled()
		else:
			_touch_positions[touch_drag.index] = touch_drag.position
			if (
				_single_touch_pending
				and touch_drag.position.distance_to(_single_touch_position) > TOUCH_DRAG_THRESHOLD
			):
				_single_touch_pending = false


func _touch_centroid() -> Vector2:
	if _touch_positions.is_empty():
		return Vector2.ZERO
	var centroid: Vector2 = Vector2.ZERO
	for position_variant in _touch_positions.values():
		centroid += position_variant
	return centroid / float(_touch_positions.size())




func _emit_square_from_screen(screen_position: Vector2) -> void:
	if board_model == null or _camera == null:
		return
	var world_origin: Vector3 = _camera.project_ray_origin(screen_position)
	var world_direction: Vector3 = _camera.project_ray_normal(screen_position)
	var local_origin: Vector3 = to_local(world_origin)
	var local_end: Vector3 = to_local(world_origin + world_direction)
	var local_direction: Vector3 = (local_end - local_origin).normalized()
	if absf(local_direction.y) < 0.00001:
		return
	var ray_distance: float = (BOARD_SURFACE_Y - local_origin.y) / local_direction.y
	if ray_distance < 0.0:
		return
	var local_hit: Vector3 = local_origin + local_direction * ray_distance
	var board_position: Vector2i = local_to_board_position(
		local_hit,
		board_model.board_width,
		board_model.board_height
	)
	if board_position != INVALID_POSITION:
		square_clicked.emit(board_position)
