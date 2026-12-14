@tool
extends Node2D
## El Escribano del Diablo: cuenta piedras en un libro gigante y reacciona al SONIDO.
## Si Cantuña camina normal dentro de "oido", lo atrapa. Hay que pasar en sigilo (Shift).

signal atrapado

@export var oido := 56.0:
	set(v):
		oido = v
		queue_redraw()
@export var sordo := false

var _alerta := 0.0


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	queue_redraw()
	if sordo or not Juego.jugador_puede_moverse():
		_alerta = 0.0
		return
	var j := get_tree().get_first_node_in_group("jugador")
	if j == null:
		return
	var cerca: bool = j.global_position.distance_to(global_position) < oido
	if cerca and j.haciendo_ruido():
		_alerta += delta * 3.0
	else:
		_alerta = maxf(_alerta - delta, 0.0)
	if _alerta >= 1.0:
		_alerta = 0.0
		atrapado.emit()


func _draw() -> void:
	var t := Time.get_ticks_msec() / 1000.0
	# zona de oído (solo un aro tenue)
	var c := Color(0.8, 0.6, 1.0, 0.10 + _alerta * 0.3) if not sordo else Color(0.5, 0.5, 0.5, 0.05)
	draw_arc(Vector2.ZERO, oido, 0, TAU, 32, c, 1.0)
	# escritorio y libro gigante
	draw_rect(Rect2(-14, -4, 28, 10), Color(0.3, 0.2, 0.12))
	draw_rect(Rect2(-12, -9, 24, 6), Color(0.85, 0.8, 0.65))
	draw_line(Vector2(0, -9), Vector2(0, -3), Color(0.4, 0.3, 0.2), 1.0)
	draw_texture(preload("res://resources/personajes/escribano.png"), Vector2(-8, -26), Color(1, 0.85, 0.4) if _alerta > 0.3 else Color.WHITE)
	# pluma que escribe sin parar
	var px := sin(t * 9.0) * 6.0
	draw_line(Vector2(px, -8), Vector2(px + 4, -16), Color(0.95, 0.95, 0.95), 1.0)
	if _alerta > 0.3:
		draw_string(preload("res://resources/derivados/Minecraft_pixel_1px_spacing_es.res"), Vector2(-3, -36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 0.8, 0.2))
