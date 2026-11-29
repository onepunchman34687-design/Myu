class_name NpcController
extends Area2D
## Reusable NPC node playing idle/work loops and triggering dialogue on interaction.

@export var profile: NpcProfile

var prompt_text: String = "Talk"
var _talk_count: int = 0
var _is_talking: bool = false

@onready var visuals: Node2D = $Visuals
@onready var sprite: AnimatedSprite2D = $Visuals/AnimatedSprite2D


func _ready() -> void:
	apply_profile()
	var game_events := get_node_or_null("/root/GameEvents")
	if game_events != null:
		game_events.dialogue_finished.connect(_on_dialogue_finished)


func apply_profile() -> void:
	if profile == null:
		return

	prompt_text = "Talk to %s" % profile.display_name
	sprite.flip_h = profile.facing_left
	if profile.sprite_frames != null:
		sprite.sprite_frames = profile.sprite_frames
		_play_default_anim()


func _play_default_anim() -> void:
	if sprite.sprite_frames == null:
		return
	var anim := profile.default_animation if profile != null else &"idle"
	if not sprite.sprite_frames.has_animation(anim):
		anim = &"idle"
	if sprite.sprite_frames.has_animation(anim):
		sprite.play(anim)


func interact(actor: Node) -> void:
	if profile == null or _is_talking:
		return

	if actor is Node2D:
		sprite.flip_h = (actor as Node2D).global_position.x < global_position.x

	if sprite.sprite_frames != null and sprite.sprite_frames.has_animation(&"idle"):
		sprite.play(&"idle")

	var lines := profile.dialogue_lines
	var line_speakers := profile.line_speakers
	if _talk_count > 0 and not profile.repeat_lines.is_empty():
		lines = profile.repeat_lines
		line_speakers = PackedStringArray()
	_talk_count += 1
	_is_talking = true

	var speaker := profile.display_name
	if not profile.role_title.is_empty():
		speaker = "%s — %s" % [profile.display_name, profile.role_title]

	var game_events := get_node_or_null("/root/GameEvents")
	if game_events != null and not lines.is_empty():
		game_events.dialogue_requested.emit(speaker, lines, line_speakers)
	else:
		_is_talking = false


func _on_dialogue_finished() -> void:
	if not _is_talking:
		return
	_is_talking = false
	if profile != null:
		sprite.flip_h = profile.facing_left
	_play_default_anim()
