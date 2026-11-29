class_name GameArea
extends Node2D
## Base script for playable area scenes providing spawn points and camera bounds.

@export var area_title: String = "Heartwood"

@onready var spawn_points: Node2D = get_node_or_null("SpawnPoints")
@onready var camera_bounds: Node2D = get_node_or_null("CameraBounds")


func get_spawn_position(spawn_id: String = "default") -> Vector2:
	if spawn_points == null:
		return Vector2.ZERO

	var marker := spawn_points.get_node_or_null(spawn_id) as Marker2D
	if marker == null and spawn_points.get_child_count() > 0:
		marker = spawn_points.get_child(0) as Marker2D

	return marker.global_position if marker != null else Vector2.ZERO


func get_camera_limits() -> Rect2i:
	if camera_bounds == null:
		return Rect2i(-100000, -100000, 200000, 200000)

	var top_left := camera_bounds.get_node_or_null("TopLeft") as Marker2D
	var bottom_right := camera_bounds.get_node_or_null("BottomRight") as Marker2D
	if top_left == null or bottom_right == null:
		return Rect2i(-100000, -100000, 200000, 200000)

	var min_pos := Vector2i(top_left.global_position.round())
	var max_pos := Vector2i(bottom_right.global_position.round())
	return Rect2i(min_pos, max_pos - min_pos)
