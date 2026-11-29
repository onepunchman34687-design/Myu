class_name Doorway
extends Area2D
## Interactable doorway/archway requesting a smooth transition to another GameArea scene.

@export var prompt_text: String = "Enter"
@export_file("*.tscn") var target_scene_path: String = ""
@export var target_spawn_id: String = "default"


func interact(_actor: Node) -> void:
	if target_scene_path.is_empty():
		push_warning("Doorway '%s' has no target_scene_path set." % name)
		return
	var game_events := get_node_or_null("/root/GameEvents")
	if game_events != null:
		game_events.area_transition_requested.emit(target_scene_path, target_spawn_id)
