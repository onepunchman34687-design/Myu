class_name NpcProfile
extends Resource
## Reusable data resource describing an inhabitant's identity, animations, and dialogue.

@export var npc_id: String = ""
@export var display_name: String = "Inhabitant"
@export var role_title: String = ""
@export var sprite_frames: SpriteFrames
@export var facing_left: bool = false
@export var default_animation: StringName = &"work"
@export_multiline var dialogue_lines: PackedStringArray = PackedStringArray()
## Optional speaker per dialogue line; an empty entry keeps this NPC as the speaker.
@export var line_speakers: PackedStringArray = PackedStringArray()
@export_multiline var repeat_lines: PackedStringArray = PackedStringArray()
@export var schedule_hint: String = ""
