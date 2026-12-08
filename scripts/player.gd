extends CharacterBody2D
@onready var animated_sprite_2d: AnimatedSprite2D = $AnimatedSprite2D
@onready var tongue_cast: RayCast2D = $TongueCast
@onready var tongue_line: Line2D = $TongueLine
const SPEED = 300.0
const JUMP_VELOCITY=-800
const TONGUE_RANGE = 500.0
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
		
func _ready() -> void:
	tongue_line.visible = false
	tongue_line.width = 6.0
	tongue_line.default_color = Color(1.0, 0.4, 0.6)
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("shoot_tongue"): 
		shoot_tongue()
		
func shoot_tongue() -> void:
	
	if animated_sprite_2d.flip_h:
		tongue_cast.target_position = Vector2(-TONGUE_RANGE, 0)
	else:
		tongue_cast.target_position = Vector2(TONGUE_RANGE, 0)
		
	tongue_cast.force_raycast_update()
	
	tongue_line.clear_points()
	tongue_line.add_point(Vector2.ZERO) 
	
	if tongue_cast.is_colliding():
		
		var hit_point = tongue_cast.get_collision_point()
		tongue_line.add_point(tongue_line.to_local(hit_point))
		
		var collider = tongue_cast.get_collider()
		print("Tongue hit: ", collider.name)
	else:
		
		tongue_line.add_point(tongue_cast.target_position)
		
	tongue_line.visible = true
	
	# 4. Hide the tongue line quickly after 0.15 seconds (retract effect)
	await get_tree().create_timer(0.15).timeout
	tongue_line.visible = false
