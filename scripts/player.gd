extends CharacterBody2D
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var tongue_line: Line2D = $TongueLine
@onready var tongue_cast: RayCast2D = $TongueCast

const TONGUE_RANGE := 400.0
const EXTEND_TIME := 0.08
const RETRACT_TIME := 0.08
const SPEED = 300.0
const JUMP_VELOCITY=-800

var is_extending := false

func _physics_process(delta: float) -> void:
	
	if velocity.x > 1 or velocity.x < 1:
		animated_sprite_2d.animation = "running"
	else:
		animated_sprite_2d.animation = "idle"
		
		
	if not is_on_floor():
		velocity += get_gravity() * delta
		animated_sprite_2d.animation = "jumping"
		
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y= JUMP_VELOCITY
		
		
	var direction := Input.get_axis("left", "right")
	if direction:
		velocity.x = direction * SPEED
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	move_and_slide()
	
	if direction == 1.0:
		animated_sprite_2d.flip_h = false
	elif direction == -1.0:
		animated_sprite_2d.flip_h = true
		

func extend_tongue() -> void:
	if is_extending:
		return
	is_extending = true

	# 1. Direction from the mouth toward the mouse cursor
	var mouse_local := to_local(get_global_mouse_position())
	var dir := mouse_local.normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT

	var end_point := dir * TONGUE_RANGE

	# Optional: stop early if raycast hits a surface
	if tongue_cast:
		tongue_cast.target_position = end_point
		tongue_cast.force_raycast_update()
		if tongue_cast.is_colliding():
			end_point = to_local(tongue_cast.get_collision_point())

	# 2. Start line at mouth (0, 0) with a second point that animates outward
	tongue_line.clear_points()
	tongue_line.add_point(Vector2.ZERO)
	tongue_line.add_point(Vector2.ZERO)
	tongue_line.visible = true

	# 3. Animate tip quickly out to end_point, then back to Vector2.ZERO
	var tween := create_tween()
	tween.tween_method(func(pos: Vector2) -> void:
		tongue_line.set_point_position(1, pos)
	, Vector2.ZERO, end_point, EXTEND_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	tween.tween_method(func(pos: Vector2) -> void:
		tongue_line.set_point_position(1, pos)
	, end_point, Vector2.ZERO, RETRACT_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	await tween.finished
	tongue_line.visible = false
	is_extending = false
