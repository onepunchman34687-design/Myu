extends Node
## Lightweight global signal bus for area transitions, dialogue, and interaction prompts.

## One-time story beats, remembered for the lifetime of the session.
var opening_sequence_played: bool = false

@warning_ignore("unused_signal")
signal area_loaded(area_title: String)

@warning_ignore("unused_signal")
signal interaction_prompt_changed(prompt_text: String, visible: bool)

@warning_ignore("unused_signal")
signal dialogue_requested(speaker_name: String, lines: PackedStringArray, line_speakers: PackedStringArray)

@warning_ignore("unused_signal")
signal dialogue_started()

@warning_ignore("unused_signal")
signal dialogue_finished()

@warning_ignore("unused_signal")
signal area_transition_requested(target_scene_path: String, target_spawn_id: String)

@warning_ignore("unused_signal")
signal prop_inspected(prop_name: String, inspection_note: String)
