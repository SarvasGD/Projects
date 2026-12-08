extends Node

## Global event hub. The pure game model does not depend on this node;
## presentation/controllers may publish and subscribe to these events.
signal board_reset
signal board_changed
signal piece_moved(piece_id: String, from_position: Vector2i, to_position: Vector2i)
signal piece_added(piece_id: String)
signal piece_removed(piece_id: String)
signal terrain_changed(position: Vector2i, terrain_id: String)
