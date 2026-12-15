extends RayCast2D

@onready var tongue_line: Line2D = $TongueLine
@onready var hit_sound: AudioStreamPlayer = $HitSound

const TONGUE_RANGE := 1500
const TONGUE_SPEED := 3000
const RETRACT_SPEED := 1500
const GROUND_LAUNCH_FORCE := 820
const SNAP_DISTANCE := 6.0

enum State { IDLE, EXTENDING, LATCHED, RETRACTING }
var state := State.IDLE

var current_tip_local := Vector2.ZERO
var target_tip_local := Vector2.ZERO
var anchor_point := Vector2.ZERO

var pending_hit := false
var pending_hit_global := Vector2.ZERO
var pending_hit_normal := Vector2.ZERO
var pending_collider: Object = null
var shot_dir := Vector2.ZERO
var world_shot_dir := Vector2.ZERO

signal ground_launched(launch_velocity: Vector2)
signal latched_to_surface(anchor: Vector2)
signal released

func _ready() -> void:
	enabled = true
	exclude_parent = true
	collide_with_areas = false
	collide_with_bodies = true
	tongue_line.visible = false
	tongue_line.clear_points()
	tongue_line.add_point(Vector2.ZERO)
	tongue_line.add_point(Vector2.ZERO)

func _physics_process(delta: float) -> void:
	match state:
		State.EXTENDING:
			if pending_hit:
				target_tip_local = tongue_line.to_local(pending_hit_global)

			var step := TONGUE_SPEED * delta
			if current_tip_local.distance_to(target_tip_local) <= maxf(step, SNAP_DISTANCE):
				current_tip_local = target_tip_local
				tongue_line.set_point_position(0, Vector2.ZERO)
				tongue_line.set_point_position(1, current_tip_local)
				_on_tip_reached_target()
			else:
				current_tip_local = current_tip_local.move_toward(target_tip_local, step)
				tongue_line.set_point_position(0, Vector2.ZERO)
				tongue_line.set_point_position(1, current_tip_local)

		State.LATCHED:
			tongue_line.set_point_position(0, Vector2.ZERO)
			tongue_line.set_point_position(1, tongue_line.to_local(anchor_point))

		State.RETRACTING:
			var step := RETRACT_SPEED * delta
			if current_tip_local.length() <= maxf(step, SNAP_DISTANCE):
				current_tip_local = Vector2.ZERO
				tongue_line.set_point_position(0, Vector2.ZERO)
				tongue_line.set_point_position(1, Vector2.ZERO)
				state = State.IDLE
				tongue_line.visible = false
			else:
				current_tip_local = current_tip_local.move_toward(Vector2.ZERO, step)
				tongue_line.set_point_position(0, Vector2.ZERO)
				tongue_line.set_point_position(1, current_tip_local)

func shoot_toward_mouse() -> void:
	if state == State.EXTENDING or state == State.LATCHED:
		return

	var mouse_global := get_global_mouse_position()
	world_shot_dir = global_position.direction_to(mouse_global)
	if world_shot_dir == Vector2.ZERO:
		world_shot_dir = Vector2.RIGHT

	shot_dir = to_local(mouse_global).normalized()
	if shot_dir == Vector2.ZERO:
		shot_dir = Vector2.RIGHT

	var max_end := shot_dir * TONGUE_RANGE
	target_position = max_end
	force_raycast_update()

	pending_hit = is_colliding()
	if pending_hit:
		pending_hit_global = get_collision_point()
		pending_hit_normal = get_collision_normal()
		pending_collider = get_collider()
		target_tip_local = tongue_line.to_local(pending_hit_global)
	else:
		pending_collider = null
		target_tip_local = max_end

	current_tip_local = Vector2.ZERO
	tongue_line.set_point_position(0, Vector2.ZERO)
	tongue_line.set_point_position(1, Vector2.ZERO)
	tongue_line.visible = true
	state = State.EXTENDING

func _on_tip_reached_target() -> void:
	if not pending_hit:
		state = State.RETRACTING
		return

	_play_hit_sound()

	var is_sticky_only: bool = _collider_has_layer(pending_collider, 2) or (pending_collider is Node and pending_collider.is_in_group("sticky"))
	var shot_down_into_floor: bool = pending_hit_normal.y < -0.5 and world_shot_dir.y > 0.3

	if shot_down_into_floor and not is_sticky_only:
		ground_launched.emit(-world_shot_dir * GROUND_LAUNCH_FORCE)
		state = State.RETRACTING
	else:
		anchor_point = pending_hit_global
		current_tip_local = tongue_line.to_local(anchor_point)
		tongue_line.set_point_position(1, current_tip_local)
		state = State.LATCHED
		latched_to_surface.emit(anchor_point)

		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			release_tongue()

func _play_hit_sound() -> void:
	if hit_sound and hit_sound.stream:
		hit_sound.pitch_scale = randf_range(0.94, 1.06)
		hit_sound.play()

func release_tongue() -> void:
	if state == State.LATCHED:
		state = State.RETRACTING
		released.emit()

func _collider_has_layer(collider: Object, layer_number: int) -> bool:
	if collider is CollisionObject2D:
		return collider.get_collision_layer_value(layer_number)
	return false
