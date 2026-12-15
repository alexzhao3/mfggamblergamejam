extends AudioStreamPlayer

func _ready() -> void:
	if stream and not playing:
		play()
