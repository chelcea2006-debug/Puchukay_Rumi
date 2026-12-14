@tool
extends "res://scripts/objetos/interactuable.gd"
## Altar: recupera +15 de Vida, una sola vez. Hay 3 en el juego.

const CURA := 15


func _ready() -> void:
	super._ready()
	if not Engine.is_editor_hint():
		_actualizar_velas()


func interactuar() -> void:
	var clave := Juego.escena_actual + ":" + id
	Estado.checkpoint = {"escena": Juego.escena_actual, "pos": global_position + Vector2(0, 16)}
	if clave in Estado.altares_usados:
		await Juego.decir([["", "Las velas del altar ya se consumieron."]])
		return
	Estado.altares_usados.append(clave)
	Estado.vida += CURA
	Sonido.tocar("altar")
	_actualizar_velas()
	queue_redraw()
	await Juego.decir([["", "Rezas frente al altar. Sientes algo de calor en el pecho. (+%d Vida)\nPunto de control guardado." % CURA]])


func _actualizar_velas() -> void:
	if has_node("VelasEncendidas") and has_node("VelasApagadas"):
		var usado := (Juego.escena_actual + ":" + id) in Estado.altares_usados
		$VelasEncendidas.visible = not usado
		$VelasApagadas.visible = usado


func _draw() -> void:
	super._draw()
	if has_node("Base"):
		return
	var usado := not Engine.is_editor_hint() and (Juego.escena_actual + ":" + id) in Estado.altares_usados
	draw_rect(Rect2(-8, -4, 16, 8), Color(0.4, 0.38, 0.35))
	draw_rect(Rect2(-8, 2, 16, 3), Color(0.25, 0.23, 0.2))
	draw_rect(Rect2(-1, -16, 2, 12), Color(0.8, 0.7, 0.3))
	draw_rect(Rect2(-4, -13, 8, 2), Color(0.8, 0.7, 0.3))
	if not usado:
		for x in [-6, 5]:
			draw_rect(Rect2(x, -8, 2, 4), Color(0.95, 0.9, 0.8))
			draw_circle(Vector2(x + 1, -9.5), 1.3, Color(1, 0.7, 0.2))
