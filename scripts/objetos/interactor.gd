extends Area2D
## Elige un solo objeto, según alcance, orientación y distancia.

@export var distancia_frontal := 8.0
var objetivo: Area2D


func set_facing_direction(direccion: Vector2) -> void:
	position = direccion * distancia_frontal


func _process(_delta: float) -> void:
	var siguiente: Area2D
	if Juego.jugador_puede_moverse():
		var menor := INF
		for area in get_overlapping_areas():
			if not area.is_in_group("interactuable") or not area.activo or area.is_queued_for_deletion():
				continue
			var distancia := global_position.distance_squared_to(area.global_position)
			if distancia < menor:
				siguiente = area
				menor = distancia

	if objetivo != siguiente:
		if is_instance_valid(objetivo):
			objetivo.mostrar_indicador(false)
		objetivo = siguiente
		if is_instance_valid(objetivo):
			objetivo.mostrar_indicador(true)

	if is_instance_valid(objetivo) and Input.is_action_just_pressed("aceptar"):
		objetivo.interactuar()
