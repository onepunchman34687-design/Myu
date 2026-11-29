class_name DialogueBox
extends PanelContainer
## Warm parchment-style dialogue box showing speaker name and lines, advanced with E or click.

signal dialogue_box_finished()

var _lines: PackedStringArray = PackedStringArray()
var _speakers: PackedStringArray = PackedStringArray()
var _speaker_name: String = ""
var _current_index: int = 0
var _active: bool = false

@onready var speaker_label: Label = $MarginContainer/VBoxContainer/SpeakerLabel
@onready var text_label: Label = $MarginContainer/VBoxContainer/TextLabel
@onready var advance_hint: Label = $MarginContainer/VBoxContainer/AdvanceHint


func _ready() -> void:
	visible = false
	set_process_unhandled_input(false)


func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("touch_interact") or (event is InputEventMouseButton and event.pressed):
		get_viewport().set_input_as_handled()
		_advance()


func show_dialogue(speaker_name: String, lines: PackedStringArray, line_speakers: PackedStringArray = PackedStringArray()) -> void:
	if lines.is_empty():
		return
	_lines = lines
	_speakers = line_speakers
	_speaker_name = speaker_name
	_current_index = 0
	_active = true
	_show_current_line()
	visible = true
	set_process_unhandled_input(true)

	var game_events := get_node_or_null("/root/GameEvents")
	if game_events != null:
		game_events.dialogue_started.emit()


func _show_current_line() -> void:
	var speaker := _speaker_name
	if _current_index < _speakers.size() and not _speakers[_current_index].is_empty():
		speaker = _speakers[_current_index]
	speaker_label.text = speaker
	text_label.text = _lines[_current_index]
	var has_touch := DisplayServer.is_touchscreen_available() or (OS.has_feature("web") and bool(JavaScriptBridge.eval("navigator.maxTouchPoints > 0 || ('ontouchstart' in window)")))
	var action_hint := "[USE]" if has_touch else "[E]"
	if _current_index < _lines.size() - 1:
		advance_hint.text = "%s Continue..." % action_hint
	else:
		advance_hint.text = "%s Close" % action_hint


func _advance() -> void:
	_current_index += 1
	if _current_index >= _lines.size():
		_close()
	else:
		_show_current_line()


func _close() -> void:
	_active = false
	visible = false
	set_process_unhandled_input(false)
	dialogue_box_finished.emit()

	var game_events := get_node_or_null("/root/GameEvents")
	if game_events != null:
		game_events.dialogue_finished.emit()
