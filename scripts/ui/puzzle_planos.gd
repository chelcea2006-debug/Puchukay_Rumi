extends CanvasLayer
## Ordena las cuatro piezas del plano. El tablero y sus texturas se editan en la escena.

signal resuelto

const SOLUCION := [0, 1, 2, 3]

@export var piezas: Array[Texture2D]
@export var marco_normal: StyleBox
@export var marco_cursor: StyleBox
@export var marco_tomado: StyleBox

@onready var celdas := $Tablero.get_children()

var orden := SOLUCION.duplicate()
var cursor := 0
var tomada := -1
var _activo := false


func _ready() -> void:
	while orden == SOLUCION:
		orden.shuffle()
	_dibujar()
	await get_tree().process_frame
	_activo = true


func _dibujar() -> void:
	for i in celdas.size():
		var celda: Panel = celdas[i]
		celda.get_node("Textura").texture = piezas[orden[i]]
		var estilo := marco_normal
		if i == tomada:
			estilo = marco_tomado
		elif i == cursor:
			estilo = marco_cursor
		celda.add_theme_stylebox_override("panel", estilo)


func _process(_delta: float) -> void:
	if not _activo:
		return
	var x := cursor % 2
	var y := cursor >> 1
	if Input.is_action_just_pressed("move_left"):
		x = 0
	elif Input.is_action_just_pressed("move_right"):
		x = 1
	elif Input.is_action_just_pressed("move_up"):
		y = 0
	elif Input.is_action_just_pressed("move_down"):
		y = 1
	var siguiente := y * 2 + x
	if cursor != siguiente:
		cursor = siguiente
		_dibujar()
	if Input.is_action_just_pressed("aceptar"):
		_intercambiar()


func _intercambiar() -> void:
	if tomada == -1:
		tomada = cursor
		_dibujar()
		return
	var pieza := int(orden[tomada])
	orden[tomada] = orden[cursor]
	orden[cursor] = pieza
	tomada = -1
	_dibujar()
	if orden == SOLUCION:
		_activo = false
		await get_tree().create_timer(0.6, false).timeout
		resuelto.emit()
		queue_free()
