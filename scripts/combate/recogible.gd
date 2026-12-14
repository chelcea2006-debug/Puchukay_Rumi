extends Node2D
## Objeto en el suelo que se recoge al pasar encima (gota de aceite, página brillante…).

signal recogido

var tipo := "aceite"        ## "aceite" o "pagina"
var _t := randf() * 10.0

const CONTRATO := preload("res://resources/Export/Ui/items/Contrato.png")


func _ready() -> void:
	material = Efectos.sin_sombra()
	z_index = 3


func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	if not Juego.jugador_puede_moverse():
		return
	var j := get_tree().get_first_node_in_group("jugador") as Node2D
	if j and j.global_position.distance_to(global_position) < 12.0:
		match tipo:
			"aceite":
				Estado.aceite = mini(Estado.aceite + 1, 6)
				Efectos.texto(self, global_position, "+1 aceite", Color(1, 0.85, 0.4))
				Sonido.tocar("altar")
		recogido.emit()
		queue_free()


func _draw() -> void:
	var y := sin(_t * 4.0) * 1.5
	match tipo:
		"pagina":
			draw_circle(Vector2(0, y), 9.0 + sin(_t * 6.0), Color(1, 0.85, 0.4, 0.25))
			draw_texture(CONTRATO, Vector2(-8, -8 + round(y)))
		_:
			draw_circle(Vector2(0, y), 5.0, Color(1, 0.75, 0.3, 0.25))
			draw_circle(Vector2(0, y), 2.5, Color(1, 0.8, 0.35))
