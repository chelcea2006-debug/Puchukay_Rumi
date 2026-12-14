@tool
extends Area2D
## Transición por contacto. Si se asigna un diálogo, se reproduce antes del cambio.

const DialogoDatos := preload("res://scripts/objetos/dialogo_datos.gd")

@export_file("*.tscn") var destino := ""
@export_file("*.json") var dialogo_archivo := ""
@export var requiere_flag := ""
@export var mensaje_cerrada := "Todavía no puedo irme."
@export var tamano := Vector2(24, 8):
	set(valor):
		tamano = valor
		queue_redraw()

var _avisado := false


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 0
	collision_mask = 1
	var forma := RectangleShape2D.new()
	forma.size = tamano
	var col := CollisionShape2D.new()
	col.shape = forma
	col.position = tamano / 2.0
	add_child(col)
	body_entered.connect(_al_entrar)
	body_exited.connect(func(_cuerpo): _avisado = false)


func abierta() -> bool:
	return requiere_flag == "" or Estado.flag(requiere_flag)


func _al_entrar(cuerpo: Node) -> void:
	if not cuerpo.is_in_group("jugador") or not Juego.jugador_puede_moverse():
		return
	if abierta():
		Juego.en_cinematica = true
		if not dialogo_archivo.is_empty():
			var entrada := DialogoDatos.variante(dialogo_archivo)
			await Juego.decir(entrada.get("lineas", []))
		Juego.cambiar_escena(destino)
	elif not _avisado:
		_avisado = true
		await Juego.decir([["Cantuña", mensaje_cerrada]])


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_rect(Rect2(Vector2.ZERO, tamano), Color(0.2, 1, 0.3, 0.5), false, 1.0)
