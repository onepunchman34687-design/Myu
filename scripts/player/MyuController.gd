class_name MyuController
extends CharacterBody2D
## Side-scrolling 2D movement controller for Myu with coyote time, jump buffering, variable jump height, and synced animations.

const CLIMB_TOP_TOLERANCE: float = 4.0
const MANTLE_DURATION: float = 0.30

@export_group("Movement")
@export var move_speed: float = 280.0
@export var ground_acceleration: float = 2200.0
@export var ground_deceleration: float = 2600.0
@export var air_acceleration: float = 1500.0
@export var air_deceleration: float = 900.0

@export_group("Jump")
@export var jump_velocity: float = -620.0
@export var gravity: float = 1350.0
@export var fall_gravity_multiplier: float = 1.35
@export var jump_cut_multiplier: float = 0.45
@export var max_fall_speed: float = 780.0
@export var coyote_time: float = 0.10
@export var jump_buffer_time: float = 0.12

@export_group("Animation")
@export var walk_anim_min_speed_scale: float = 0.65
@export var walk_anim_max_speed_scale: float = 1.15
@export var fall_velocity_threshold: float = 35.0
@export var land_impact_min_speed: float = 110.0
@export var visual_squash_return_speed: float = 14.0

@export_group("Climbing")
@export var climb_speed: float = 170.0

@export_group("State")
@export var controls_enabled: bool = true

var _coyote_timer: float = 0.0
var _jump_buffer_timer: float = 0.0
var _facing_dir: int = 1
var _nearby_interactables: Array[Area2D] = []
var _was_on_floor: bool = false
var _last_air_velocity_y: float = 0.0
var _is_landing: bool = false
var _climb_zone: Climbable = null
var _climbing: bool = false
var _climb_armed: bool = true
var _mantling: bool = false

@onready var visuals: Node2D = $Visuals
@onready var sprite: AnimatedSprite2D = $Visuals/AnimatedSprite2D
@onready var interaction_detector: Area2D = $InteractionDetector


func _ready() -> void:
	interaction_detector.area_entered.connect(_on_interaction_area_entered)
	interaction_detector.area_exited.connect(_on_interaction_area_exited)
	sprite.animation_finished.connect(_on_sprite_animation_finished)
	sprite.play(&"idle")


func _unhandled_input(event: InputEvent) -> void:
	if controls_enabled and (event.is_action_pressed("interact") or event.is_action_pressed("touch_interact")):
		_try_interact()


func _physics_process(delta: float) -> void:
	_update_timers(delta)
	_update_climb_detection()

	if _mantling:
		_update_climb_animation(delta)
		return

	if _climbing:
		_process_climb()
		if _climbing:
			move_and_slide()
			_update_climb_animation(delta)
		_was_on_floor = is_on_floor()
		return

	_apply_gravity(delta)

	if controls_enabled:
		_handle_horizontal_movement(delta)
		_handle_jump()
	else:
		velocity.x = move_toward(velocity.x, 0.0, ground_deceleration * delta)

	if not is_on_floor():
		_last_air_velocity_y = velocity.y

	move_and_slide()
	_update_animation(delta)
	_was_on_floor = is_on_floor()


func _update_timers(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = coyote_time
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)

	if controls_enabled and Input.is_action_just_pressed("jump"):
		_jump_buffer_timer = jump_buffer_time
	else:
		_jump_buffer_timer = maxf(0.0, _jump_buffer_timer - delta)


func _apply_gravity(delta: float) -> void:
	if is_on_floor() and velocity.y >= 0.0:
		return

	var current_gravity := gravity
	if velocity.y > 0.0:
		current_gravity *= fall_gravity_multiplier

	velocity.y = minf(velocity.y + current_gravity * delta, max_fall_speed)


func _handle_horizontal_movement(delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")
	var accel := ground_acceleration if is_on_floor() else air_acceleration
	var decel := ground_deceleration if is_on_floor() else air_deceleration

	if not is_zero_approx(direction):
		velocity.x = move_toward(velocity.x, direction * move_speed, accel * delta)
		_facing_dir = 1 if direction > 0.0 else -1
		sprite.flip_h = _facing_dir < 0
	else:
		velocity.x = move_toward(velocity.x, 0.0, decel * delta)


func _handle_jump() -> void:
	if _jump_buffer_timer > 0.0 and _coyote_timer > 0.0:
		velocity.y = jump_velocity
		_coyote_timer = 0.0
		_jump_buffer_timer = 0.0
		_is_landing = false
		visuals.scale = Vector2(0.90, 1.12)

	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut_multiplier


func _update_animation(delta: float) -> void:
	visuals.scale = visuals.scale.lerp(Vector2.ONE, minf(1.0, visual_squash_return_speed * delta))

	if not is_on_floor():
		_is_landing = false
		sprite.speed_scale = 1.0
		var air_anim := &"jump" if velocity.y <= fall_velocity_threshold else &"fall"
		if sprite.animation != air_anim:
			sprite.play(air_anim)
		return

	if not _was_on_floor and _last_air_velocity_y >= land_impact_min_speed:
		visuals.scale = Vector2(1.13, 0.87)
		if absf(velocity.x) <= 15.0:
			_is_landing = true
			sprite.speed_scale = 1.0
			sprite.play(&"land")
		_last_air_velocity_y = 0.0

	if absf(velocity.x) > 15.0:
		_is_landing = false
		var speed_ratio := absf(velocity.x) / maxf(move_speed, 1.0)
		sprite.speed_scale = clampf(speed_ratio, walk_anim_min_speed_scale, walk_anim_max_speed_scale)
		if sprite.animation != &"walk":
			sprite.play(&"walk")
	elif _is_landing:
		sprite.speed_scale = 1.0
		if sprite.animation != &"land":
			sprite.play(&"land")
	else:
		sprite.speed_scale = 1.0
		if sprite.animation != &"idle":
			sprite.play(&"idle")


func _on_sprite_animation_finished() -> void:
	if sprite.animation == &"land":
		_is_landing = false


func _try_interact() -> void:
	var target := _get_nearest_interactable()
	if target != null and target.has_method("interact"):
		target.call("interact", self)


func _get_nearest_interactable() -> Area2D:
	var closest: Area2D = null
	var closest_dist_sq := INF
	for area in _nearby_interactables:
		if not is_instance_valid(area):
			continue
		var dist_sq := global_position.distance_squared_to(area.global_position)
		if dist_sq < closest_dist_sq:
			closest_dist_sq = dist_sq
			closest = area
	return closest


func _on_interaction_area_entered(area: Area2D) -> void:
	if area not in _nearby_interactables:
		_nearby_interactables.append(area)
	_emit_prompt_update()


func _on_interaction_area_exited(area: Area2D) -> void:
	_nearby_interactables.erase(area)
	_emit_prompt_update()


func refresh_interaction_prompt() -> void:
	_emit_prompt_update()


# ── Climbing ─────────────────────────────────────────────────────────────────

func _find_climb_zone() -> Climbable:
	for node in get_tree().get_nodes_in_group("climbable"):
		var zone := node as Climbable
		if zone != null and zone.overlaps_body(self):
			return zone
	return null


func _update_climb_detection() -> void:
	if _climbing or _mantling or not controls_enabled:
		return
	# Only on a ladder, and only on a deliberate W/S + Space. Space anywhere else jumps.
	var touch_climb_pressed := Input.is_action_just_pressed("touch_climb_up") or Input.is_action_just_pressed("touch_climb_down")
	if not Input.is_action_just_pressed("jump") and not touch_climb_pressed:
		return
	if not touch_climb_pressed and not Input.is_action_pressed("climb_up") and not Input.is_action_pressed("climb_down"):
		return
	_climb_zone = _find_climb_zone()
	if _climb_zone == null:
		return
	_climbing = true
	_climb_armed = false
	velocity = Vector2.ZERO
	_jump_buffer_timer = 0.0


func _process_climb() -> void:
	if not controls_enabled:
		_climbing = false
		velocity = Vector2.ZERO
		return
	if not _climb_armed:
		# The press that grabbed the ladder must not also count as hop-off.
		_climb_armed = true
	elif Input.is_action_just_pressed("jump"):
		_climbing = false
		_jump_buffer_timer = 0.0
		velocity = Vector2(-_facing_dir * 90.0, jump_velocity * 0.85)
		return
	# Settle onto the rungs: the sprite is drawn centred on the body, so the climb always
	# happens on the ladder's centreline no matter where he took hold.
	global_position.x = move_toward(global_position.x, _climb_zone.global_position.x, 240.0 * get_physics_process_delta_time())
	var dir := Input.get_axis("climb_up", "climb_down")
	if is_zero_approx(dir):
		dir = Input.get_axis("touch_climb_up", "touch_climb_down")
	velocity = Vector2(0.0, dir * climb_speed)
	if dir < 0.0 and global_position.y <= _climb_zone.top_y + CLIMB_TOP_TOLERANCE:
		_start_mantle()
		return
	if is_on_floor() and dir >= 0.0:
		_climbing = false
		velocity = Vector2.ZERO


func _start_mantle() -> void:
	_climbing = false
	_mantling = true
	_was_on_floor = false
	velocity = Vector2.ZERO
	var from := global_position
	var to := Vector2(_climb_zone.top_exit_x, _climb_zone.top_y - 2.0)
	if is_zero_approx(_climb_zone.top_exit_x):
		to.x = from.x
	# Quadratic arc: up over the lip, then down onto the ledge.
	var peak := Vector2(lerpf(from.x, to.x, 0.5), minf(from.y, to.y) - 14.0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		global_position = from.lerp(peak, t).lerp(peak.lerp(to, t), t)
	, 0.0, 1.0, MANTLE_DURATION).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(_finish_mantle)


func _finish_mantle() -> void:
	_mantling = false
	velocity = Vector2.ZERO
	if sprite != null:
		sprite.speed_scale = 1.0
		sprite.play(&"idle")


func _update_climb_animation(delta: float) -> void:
	visuals.scale = visuals.scale.lerp(Vector2.ONE, minf(1.0, visual_squash_return_speed * delta))
	if sprite == null:
		return
	if sprite.animation != &"climb":
		sprite.play(&"climb")
	var dir := Input.get_axis("climb_up", "climb_down")
	if is_zero_approx(dir):
		dir = Input.get_axis("touch_climb_up", "touch_climb_down")
	sprite.speed_scale = 0.0 if is_zero_approx(dir) else 1.0
	sprite.flip_h = _facing_dir < 0


func _emit_prompt_update() -> void:
	var game_events := get_node_or_null("/root/GameEvents")
	if game_events == null:
		return
	var target := _get_nearest_interactable()
	if target != null:
		var label := "Interact"
		if "prompt_text" in target:
			label = str(target.get("prompt_text"))
		game_events.interaction_prompt_changed.emit(label, true)
	else:
		game_events.interaction_prompt_changed.emit("", false)
