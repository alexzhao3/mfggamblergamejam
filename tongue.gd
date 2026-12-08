extends CharacterBody2D

@export var SPEED=100
@export var MAX_DISTANCE = 400.0

var dir : float
var spawnPos : Vector2
var spawnRot : float

func _ready():
	global_position=spawnPos
	global_rotation= spawnRot
	
func _physics_process(delta):
	velocity = Vector2(0,-SPEED).rotated(dir)
	move_and_slide()
	if global_position.distance_to(spawnPos) >= MAX_DISTANCE:
		retract_tongue()
		

func retract_tongue() -> void:

	queue_free()
