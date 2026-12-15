extends Control

@onready var video_player: VideoStreamPlayer = $VideoStreamPlayer
@onready var fade_rect: ColorRect = $ColorRect
@export_file("*.tscn") var next_scene: String = "res://level_2.tscn"

var _transitioning := false

func _ready() -> void:
	fade_rect.color.a = 1.0
	video_player.finished.connect(_on_video_finished)
	video_player.play()

	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 0.0, 0.8)

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or event.is_action_pressed("jump"):
		_on_video_finished()

func _on_video_finished() -> void:
	if _transitioning:
		return
	_transitioning = true

	var tween := create_tween()
	tween.tween_property(fade_rect, "color:a", 1.0, 0.6)
	await tween.finished
	get_tree().change_scene_to_file(next_scene)
