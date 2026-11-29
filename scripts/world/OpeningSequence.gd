extends Node
## Controls the bedroom opening: Myu wakes, auto-walks to window, camera reveals vista, player gains control.
## Attach as a child of MyuBedroom. Skippable with any key press.

@export var auto_walk_target_x: float = 700.0  ## X position near the window
@export var wake_pause_duration: float = 1.2
@export var camera_pan_offset: float = 160.0
@export var camera_pan_duration: float = 2.0

enum Phase { SLEEPING, WAKING, WALKING, PANNING, DONE }
var _phase: Phase = Phase.SLEEPING
var _timer: float = 0.0
var _myu: MyuController = null
var _camera: Camera2D = null
var _skipped: bool = false


func _ready() -> void:
	# The wake-up only plays the first time this session; later visits start in play.
	var game_events := get_node_or_null("/root/GameEvents")
	if game_events != null:
		if game_events.opening_sequence_played:
			_finish()
			return
		game_events.opening_sequence_played = true

	# Give the scene one frame to settle before starting
	await get_tree().process_frame
	_find_references()
	if _myu == null:
		_finish()
		return
	_start_sequence()


func _find_references() -> void:
	var main := get_node_or_null("/root/Main")
	if main != null:
		_myu = main.get_node_or_null("Myu") as MyuController
		_camera = main.get_node_or_null("Myu/Camera2D") as Camera2D


func _start_sequence() -> void:
	_myu.controls_enabled = false
	_myu.velocity = Vector2.ZERO
	_phase = Phase.SLEEPING
	_timer = wake_pause_duration
	set_process_unhandled_input(true)


func _unhandled_input(event: InputEvent) -> void:
	if _phase == Phase.DONE:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_skip()
		get_viewport().set_input_as_handled()


func _skip() -> void:
	if _skipped:
		return
	_skipped = true
	if _myu != null:
		_myu.velocity.x = 0.0
	if _camera != null:
		var tween := create_tween()
		tween.tween_property(_camera, "offset", Vector2.ZERO, 0.3)
	_finish()


func _physics_process(delta: float) -> void:
	match _phase:
		Phase.SLEEPING:
			_timer -= delta
			if _timer <= 0.0:
				_phase = Phase.WAKING
				_timer = 0.3  # brief pause before walk
		Phase.WAKING:
			_timer -= delta
			if _timer <= 0.0:
				_phase = Phase.WALKING
		Phase.WALKING:
			if _myu == null:
				_finish()
				return
			# Auto-walk toward window
			var dir := signf(auto_walk_target_x - _myu.global_position.x)
			_myu.velocity.x = dir * _myu.move_speed * 0.55
			# Update facing and animation manually
			if _myu.sprite != null:
				_myu.sprite.flip_h = dir < 0
				if _myu.sprite.animation != &"walk":
					_myu.sprite.play(&"walk")
			if absf(_myu.global_position.x - auto_walk_target_x) < 12.0:
				_myu.velocity.x = 0.0
				if _myu.sprite != null and _myu.sprite.animation != &"idle":
					_myu.sprite.play(&"idle")
				_phase = Phase.PANNING
				_start_camera_pan()
		Phase.PANNING:
			pass  # Tween handles it
		Phase.DONE:
			pass


func _start_camera_pan() -> void:
	if _camera == null:
		_finish()
		return
	var tween := create_tween()
	tween.tween_property(_camera, "offset", Vector2(camera_pan_offset, -40.0), camera_pan_duration).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_interval(0.8)
	tween.tween_property(_camera, "offset", Vector2.ZERO, 1.0).set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_QUAD)
	tween.tween_callback(_finish)


func _finish() -> void:
	_phase = Phase.DONE
	set_process_unhandled_input(false)
	if _myu != null:
		_myu.controls_enabled = true
		_myu.velocity.x = 0.0
