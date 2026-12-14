extends PointLight2D
## Oscilación de la luz. La textura y el alcance pertenecen a la escena.

@export var energia := 0.8

var _fase := randf() * 10.0


func _process(delta: float) -> void:
	_fase += delta * 9.0
	energy = energia * (0.85 + 0.1 * sin(_fase) + 0.08 * sin(_fase * 2.7))
