extends CharacterBody2D

@onready var audio_stream_player: AudioStreamPlayer = $AudioStreamPlayer
@onready var swing_sound: AudioStreamPlayer = $SwingSound
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var tongue_cast: RayCast2D = $TongueCast

const SPEED := 300.0
const JUMP_VELOCITY := -800.0
const SWING_PUMP_FORCE := 500.0
const MAX_SWING_SPEED := 950.0
const REEL_SPEED := 400
const MIN_ROPE_LENGTH := 40.0
const REEL_PULL_FORCE := 1000
const FALL_Y_LIMIT := 900.0

var is_swinging := false
var swing_anchor := Vector2.ZERO
var rope_length := 0.0

var last_safe_pos := Vector2.ZERO
var has_safe_pos := false

func _ready() -> void:
	tongue_cast.ground_launched.connect(_on_tongue_ground_launched)
	tongue_cast.latched_to_surface.connect(_on_tongue_latched)
	tongue_cast.released.connect(_on_tongue_released)

	last_safe_pos = global_position
	has_safe_pos = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			tongue_cast.shoot_toward_mouse()
		else:
			tongue_cast.release_tongue()

func _physics_process(delta: float) -> void:
	var direction := Input.get_axis("left", "right")
	if is_on_floor():
		tongue_cast.position.y = -2.0   
	else:
		tongue_cast.position.y = -10.0  

	if is_swinging:
		_handle_swing_physics(delta, direction)
	else:
		_stop_swing_sound()
		_handle_normal_movement(delta, direction)

	move_and_slide()

	if is_on_floor():
		_stop_swing_sound()
		last_safe_pos = global_position + Vector2(0.0, -8.0)
		has_safe_pos = true

	if global_position.y > FALL_Y_LIMIT:
		_respawn_at_safe_ground()

	_update_animations(direction)

func _handle_normal_movement(delta: float, direction: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta

	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
		_play_jump_sound()

	if direction != 0:
		if not is_on_floor() and abs(velocity.x) > SPEED and sign(velocity.x) == sign(direction):
			velocity.x = move_toward(velocity.x, direction * SPEED, 400.0 * delta)
		else:
			velocity.x = direction * SPEED
	else:
		var friction := SPEED if is_on_floor() else 250.0 * delta
		velocity.x = move_toward(velocity.x, 0.0, friction)

func _handle_swing_physics(delta: float, direction: float) -> void:
	velocity += get_gravity() * delta

	var to_anchor := swing_anchor - tongue_cast.global_position
	var dist := to_anchor.length()

	var is_reeling: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_action_pressed("ui_up")
	_update_swing_sound(is_reeling)

	if is_reeling and dist > 0.0:
		rope_length = max(MIN_ROPE_LENGTH, rope_length - REEL_SPEED * delta)
		var reel_dir := to_anchor / dist
		velocity += reel_dir * REEL_PULL_FORCE * delta

	if dist > 0.0:
		var rope_dir := to_anchor / dist
		var tangent := Vector2(-rope_dir.y, rope_dir.x)

		if direction != 0:
			velocity += tangent * direction * SWING_PUMP_FORCE * delta

		if dist > rope_length:
			var radial_speed := velocity.dot(rope_dir)
			if radial_speed < 0:
				velocity -= rope_dir * radial_speed
			velocity += rope_dir * (dist - rope_length) * 15.0

	velocity = velocity.limit_length(MAX_SWING_SPEED)

	if Input.is_action_just_pressed("jump"):
		_stop_swing_sound()
		tongue_cast.release_tongue()
		velocity.y = min(velocity.y, JUMP_VELOCITY * 0.8)
		_play_jump_sound()

func _update_swing_sound(is_reeling: bool) -> void:
	if is_on_floor():
		_stop_swing_sound()
		return
	if not swing_sound or not swing_sound.stream:
		return
	if not swing_sound.playing:
		swing_sound.play()
	var target_pitch := 1.22 if is_reeling else 0.96
	swing_sound.pitch_scale = lerpf(swing_sound.pitch_scale, target_pitch, 0.25)

func _stop_swing_sound() -> void:
	if swing_sound and swing_sound.playing:
		swing_sound.stop()

func _play_jump_sound() -> void:
	if audio_stream_player and audio_stream_player.stream:
		audio_stream_player.pitch_scale = randf_range(0.92, 1.08)
		audio_stream_player.play()

func _update_animations(direction: float) -> void:
	if not is_on_floor():
		animated_sprite_2d.animation = "jumping"
	elif abs(velocity.x) > 1.0:
		animated_sprite_2d.animation = "running"
	else:
		animated_sprite_2d.animation = "idle"

	if direction > 0:
		animated_sprite_2d.flip_h = false
		tongue_cast.position.x = abs(tongue_cast.position.x)
	elif direction < 0:
		animated_sprite_2d.flip_h = true
		tongue_cast.position.x = -abs(tongue_cast.position.x)

func _respawn_at_safe_ground() -> void:
	if not has_safe_pos:
		return
	_stop_swing_sound()
	tongue_cast.release_tongue()
	is_swinging = false
	velocity = Vector2.ZERO
	global_position = last_safe_pos

func _on_tongue_ground_launched(launch_velocity: Vector2) -> void:
	_stop_swing_sound()
	is_swinging = false
	velocity = launch_velocity

func _on_tongue_latched(anchor: Vector2) -> void:
	is_swinging = true
	swing_anchor = anchor
	rope_length = tongue_cast.global_position.distance_to(anchor)

func _on_tongue_released() -> void:
	_stop_swing_sound()
	is_swinging = false
	if animated_sprite_2d.flip_h:
		tongue_cast.position.x = -abs(tongue_cast.position.x)
	else:
		tongue_cast.position.x = abs(tongue_cast.position.x)
