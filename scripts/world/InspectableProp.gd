class_name InspectableProp
extends Area2D
## Simple interactable environmental prop showing a short narration line when examined.

@export var prompt_text: String = "Inspect"
@export var speaker_name: String = "Myu"
@export_multiline var inspection_note: String = "A carved wooden marker from the Heartwood."

signal inspected(note: String)


func interact(_actor: Node) -> void:
	inspected.emit(inspection_note)
	var game_events := get_node_or_null("/root/GameEvents")
	if game_events != null:
		game_events.prop_inspected.emit(name, inspection_note)
		if not inspection_note.strip_edges().is_empty():
			game_events.dialogue_requested.emit(speaker_name, PackedStringArray([inspection_note]), PackedStringArray())