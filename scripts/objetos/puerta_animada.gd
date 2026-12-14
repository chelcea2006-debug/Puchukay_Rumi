extends AnimatedSprite2D

func abrir() -> void:
	play(&"abrir")
	await animation_finished


func cerrar() -> void:
	play_backwards(&"abrir")
	await animation_finished
	play(&"cerrada")
