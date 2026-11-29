extends Node
## Persistent root controller managing the active area scene, player placement,
## camera limits, area transitions (with fade), and dialogue flow.

@export var initial_area_scene: PackedScene
@export var initial_spawn_id: String = "default"

const FADE_DURATION: float = 0.35
const CAMERA_ZOOM: float = 1.12
const BACKGROUND_MUSIC: AudioStreamMP3 = preload("res://assets/audio/Through_the_Open_Window.mp3")
const BACKGROUND_MUSIC_VOLUME_DB: float = -16.0

var current_area: GameArea = null
var _transitioning: bool = false
var _touch_controls_available: bool = false
var _background_music_player: AudioStreamPlayer
var _music_button: Button
var _music_muted: bool = false
var _fullscreen_button: Button

@onready var world_container: Node2D = $WorldContainer
@onready var myu: MyuController = $Myu
@onready var camera: Camera2D = $Myu/Camera2D
@onready var interaction_hint: Label = $UI/InteractionHint
@onready var area_label: Label = $UI/AreaLabel
@onready var controls_hint: Label = $UI/ControlsHint
@onready var transition_fade: ColorRect = $UI/TransitionFade
@onready var dialogue_box: DialogueBox = $UI/DialogueBox


func _ready() -> void:
	camera.zoom = Vector2.ONE * CAMERA_ZOOM
	_start_background_music()
	_create_fullscreen_button()
	get_viewport().size_changed.connect(_update_fullscreen_button_label)
	_update_fullscreen_button_label()
	_touch_controls_available = DisplayServer.is_touchscreen_available() or (OS.has_feature("web") and bool(JavaScriptBridge.eval("navigator.maxTouchPoints > 0 || ('ontouchstart' in window)")))
	if _touch_controls_available:
		controls_hint.text = "Touch arrows: move / climb   JUMP   USE"
		controls_hint.autowrap_mode = TextServer.AUTOWRAP_WORD
		get_viewport().size_changed.connect(_on_touch_viewport_size_changed)
		_on_touch_viewport_size_changed()

	var game_events := get_node_or_null("/root/GameEvents")
	if game_events != null:
		game_events.interaction_prompt_changed.connect(_on_interaction_prompt_changed)
		game_events.area_transition_requested.connect(_on_area_transition_requested)
		game_events.dialogue_requested.connect(_on_dialogue_requested)
	transition_fade.color.a = 0.0
	interaction_hint.visible = false

	if dialogue_box != null:
		dialogue_box.dialogue_box_finished.connect(_on_dialogue_box_finished)

	if initial_area_scene != null:
		load_area_packed(initial_area_scene, initial_spawn_id)

	_check_verification_runner()


func _start_background_music() -> void:
	var music_stream := BACKGROUND_MUSIC
	music_stream.loop = true
	_background_music_player = AudioStreamPlayer.new()
	_background_music_player.name = "BackgroundMusic"
	_background_music_player.stream = music_stream
	_background_music_player.volume_db = BACKGROUND_MUSIC_VOLUME_DB
	add_child(_background_music_player)
	_background_music_player.play()
	_create_music_button()


func _create_music_button() -> void:
	_music_button = Button.new()
	_music_button.name = "MusicMuteButton"
	_music_button.text = "Music: On"
	_music_button.tooltip_text = "Mute background music"
	_music_button.focus_mode = Control.FOCUS_NONE
	_music_button.anchor_left = 1.0
	_music_button.anchor_right = 1.0
	_music_button.offset_left = -164.0
	_music_button.offset_right = -24.0
	_music_button.anchor_top = 0.0
	_music_button.anchor_bottom = 0.0
	_music_button.offset_top = 60.0
	_music_button.offset_bottom = 96.0
	_music_button.add_theme_font_size_override("font_size", 16)
	_music_button.add_theme_color_override("font_color", Color(0.96, 0.9, 0.78, 1.0))
	_music_button.add_theme_stylebox_override("normal", _make_music_button_style(Color(0.15, 0.1, 0.07, 0.92)))
	_music_button.add_theme_stylebox_override("hover", _make_music_button_style(Color(0.27, 0.18, 0.1, 0.96)))
	_music_button.add_theme_stylebox_override("pressed", _make_music_button_style(Color(0.08, 0.06, 0.05, 0.96)))
	_music_button.pressed.connect(_toggle_music_mute)
	$UI.add_child(_music_button)


func _create_fullscreen_button() -> void:
	_fullscreen_button = Button.new()
	_fullscreen_button.name = "FullscreenButton"
	_fullscreen_button.tooltip_text = "Toggle full screen"
	_fullscreen_button.focus_mode = Control.FOCUS_NONE
	_fullscreen_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_fullscreen_button.anchor_left = 1.0
	_fullscreen_button.anchor_right = 1.0
	_fullscreen_button.offset_left = -164.0
	_fullscreen_button.offset_right = -24.0
	_fullscreen_button.anchor_top = 0.0
	_fullscreen_button.anchor_bottom = 0.0
	_fullscreen_button.offset_top = 18.0
	_fullscreen_button.offset_bottom = 54.0
	_fullscreen_button.add_theme_font_size_override("font_size", 16)
	_fullscreen_button.add_theme_color_override("font_color", Color(0.96, 0.9, 0.78, 1.0))
	_fullscreen_button.add_theme_stylebox_override("normal", _make_music_button_style(Color(0.15, 0.1, 0.07, 0.92)))
	_fullscreen_button.add_theme_stylebox_override("hover", _make_music_button_style(Color(0.27, 0.18, 0.1, 0.96)))
	_fullscreen_button.add_theme_stylebox_override("pressed", _make_music_button_style(Color(0.08, 0.06, 0.05, 0.96)))
	_fullscreen_button.pressed.connect(_toggle_fullscreen)
	$UI.add_child(_fullscreen_button)


func _make_music_button_style(background_color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background_color
	style.border_color = Color(0.5, 0.38, 0.25, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	return style


func _toggle_music_mute() -> void:
	_music_muted = not _music_muted
	_background_music_player.stream_paused = _music_muted
	_music_button.text = "Music: Muted" if _music_muted else "Music: On"
	_music_button.tooltip_text = "Turn background music on" if _music_muted else "Mute background music"


func _toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	_update_fullscreen_button_label()


func _update_fullscreen_button_label() -> void:
	if _fullscreen_button == null:
		return
	var is_fullscreen := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
	_fullscreen_button.text = "Exit Full" if is_fullscreen else "Full Screen"
	_fullscreen_button.tooltip_text = "Exit full screen" if is_fullscreen else "Fill the screen"


func _check_verification_runner() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--verify-script="):
			var script_path := arg.trim_prefix("--verify-script=")
			var script_res := load(script_path) as GDScript
			if script_res == null:
				push_error("Main: Failed to load verify script '%s'." % script_path)
				get_tree().quit(1)
				return
			var runner := script_res.new() as Node
			if runner == null:
				push_error("Main: Verify script must extend Node.")
				get_tree().quit(1)
				return
			add_child(runner)
			return


# ── Area Loading ──────────────────────────────────────────────────────────────

func load_area(scene_path: String, spawn_id: String = "default") -> void:
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("Main: Could not load area scene at '%s'." % scene_path)
		return
	load_area_packed(packed, spawn_id)


func load_area_packed(packed_scene: PackedScene, spawn_id: String = "default") -> void:
	if current_area != null:
		current_area.queue_free()
		current_area = null

	var instance := packed_scene.instantiate()
	current_area = instance as GameArea
	if current_area == null:
		push_error("Main: Area scene root must extend GameArea.")
		instance.queue_free()
		return

	world_container.add_child(current_area)
	myu.global_position = current_area.get_spawn_position(spawn_id)
	myu.velocity = Vector2.ZERO

	_apply_camera_limits(current_area.get_camera_limits())
	area_label.text = current_area.area_title
	var game_events := get_node_or_null("/root/GameEvents")
	if game_events != null:
		game_events.area_loaded.emit(current_area.area_title)


func _apply_camera_limits(bounds: Rect2i) -> void:
	camera.limit_left = bounds.position.x
	camera.limit_top = bounds.position.y
	camera.limit_right = bounds.position.x + bounds.size.x
	camera.limit_bottom = bounds.position.y + bounds.size.y
	camera.reset_smoothing()


# ── Area Transitions (Fade) ──────────────────────────────────────────────────

func _on_area_transition_requested(target_scene_path: String, target_spawn_id: String) -> void:
	if _transitioning:
		return
	_transitioning = true
	myu.controls_enabled = false
	myu.velocity = Vector2.ZERO

	var tween := create_tween()
	tween.tween_property(transition_fade, "color:a", 1.0, FADE_DURATION)
	tween.tween_callback(load_area.bind(target_scene_path, target_spawn_id))
	tween.tween_interval(0.1)
	tween.tween_property(transition_fade, "color:a", 0.0, FADE_DURATION)
	tween.tween_callback(_on_transition_finished)


func _on_transition_finished() -> void:
	_transitioning = false
	myu.controls_enabled = true


# ── Dialogue ─────────────────────────────────────────────────────────────────

func _on_dialogue_requested(speaker_name: String, lines: PackedStringArray, line_speakers: PackedStringArray) -> void:
	if dialogue_box == null:
		return
	myu.controls_enabled = false
	myu.velocity.x = 0.0
	interaction_hint.visible = false
	# The dialogue sits at the top of the screen; clear the corner labels so they don't collide.
	area_label.visible = false
	controls_hint.visible = false
	dialogue_box.show_dialogue(speaker_name, lines, line_speakers)


func _on_dialogue_box_finished() -> void:
	area_label.visible = true
	controls_hint.visible = true
	myu.controls_enabled = true
	myu.refresh_interaction_prompt()


# ── Interaction Prompt ───────────────────────────────────────────────────────

func _on_interaction_prompt_changed(prompt_text: String, is_visible: bool) -> void:
	var action_hint := "[USE]" if _touch_controls_available else "[E]"
	interaction_hint.text = "%s %s" % [action_hint, prompt_text]
	interaction_hint.visible = is_visible

func _on_touch_viewport_size_changed() -> void:
	if not _touch_controls_available:
		return
	var viewport_width := get_viewport().get_visible_rect().size.x
	controls_hint.offset_right = viewport_width - 184.0
