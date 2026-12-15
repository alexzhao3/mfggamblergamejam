extends Area2D

@export var music_player: AudioStreamPlayer
@export var fade_rect: ColorRect
@export_file("*.tscn") var cutscene_scene: String = "res://cutscene.tscn"
@export var fade_duration: float = 1.0

var triggered := false

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node2D) -> void:
	if triggered:
		return
	if body is CharacterBody2D:
		triggered = true
		_start_fade_to_cutscene()

func _start_fade_to_cutscene() -> void:
	for player in get_tree().get_nodes_in_group("player"):
		player.set_physics_process(false)

	if music_player != null:
		music_player.stop()

	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, fade_duration)
	await tween.finished
	get_tree().change_scene_to_file(cutscene_scene)
