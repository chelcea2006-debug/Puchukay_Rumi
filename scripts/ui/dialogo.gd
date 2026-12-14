extends CanvasLayer
## Presenta conversaciones y elecciones. El contenido se abre en el marco de la TV.

signal avanzar

const MARCO := preload("res://resources/derivados/perfil_marco.png")
const PERFILES := {
	"Cantuña": preload("res://resources/Export/Ui/dialogo/Cantuña perfil.png"),
	"Fraile": preload("res://resources/Export/Ui/dialogo/Fraile perfil.png"),
	"Diablo": preload("res://resources/Export/Ui/dialogo/Diablo perfil.png"),
	"Hombre elegante": preload("res://resources/Export/Ui/dialogo/Diablo perfil.png"),
	"Capataz": preload("res://resources/Export/Ui/dialogo/Capataz perfil.png"),
	"Obrero": preload("res://resources/Export/Ui/dialogo/Hombre atorado perfil.png"),
	"Contrato": preload("res://resources/Export/Ui/dialogo/Contrato perfil.png"),
	"Carta": preload("res://resources/Export/Ui/dialogo/Carta perfil.png"),
	"Voz detrás de la puerta": preload("res://resources/Export/Ui/dialogo/Hombre de la puerta perfil.png"),
}
const CARAS := {
	"Alma en pena": preload("res://resources/personajes/alma.png"),
	"Escribano": preload("res://resources/personajes/escribano.png"),
}

@export_range(5.0, 60.0, 1.0) var letras_por_segundo := 45.0

@onready var perfil: Control = $Panel/Perfil
@onready var retrato: TextureRect = $Panel/Perfil/Retrato
@onready var cara: TextureRect = $Panel/Perfil/Cara
@onready var nombre: Label = $Panel/Perfil/Nombre
@onready var margen: MarginContainer = $Panel/Margen
@onready var marco: TextureRect = $Panel/Marco
@onready var texto: Label = $Panel/Margen/Contenido/Texto
@onready var indicador: Label = $Panel/Margen/Contenido/Indicador
@onready var opciones_panel: PanelContainer = $Panel/Opciones
@onready var opciones_caja: VBoxContainer = $Panel/Opciones/Respuestas
@onready var tecleo: AudioStreamPlayer = $Tecleo

var _botones: Array[Button] = []
var _activo := false
var _escribiendo := false
var _seleccion := 0


func mostrar(lineas: Array) -> void:
	await _abrir()
	for linea in lineas:
		if linea is Dictionary:
			await _escribir(str(linea.get("hablante", "")), str(linea.get("texto", "")))
		elif linea is Array and linea.size() >= 2:
			await _escribir(str(linea[0]), str(linea[1]))
		else:
			await _escribir("", str(linea))
		await avanzar
	cerrar()


func preguntar(quien: String, contenido: String, opciones: Array) -> int:
	await _abrir()
	await _escribir(quien, contenido)
	_seleccion = 0
	for i in opciones.size():
		var boton := Button.new()
		boton.text = str(opciones[i])
		boton.alignment = HORIZONTAL_ALIGNMENT_LEFT
		boton.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		boton.focus_mode = Control.FOCUS_NONE
		boton.flat = true
		boton.mouse_entered.connect(_seleccionar.bind(i))
		boton.pressed.connect(_elegir.bind(i))
		opciones_caja.add_child(boton)
		_botones.append(boton)
	_seleccionar(0)
	opciones_panel.size.y = 0.0
	opciones_panel.show()
	_ubicar_opciones()
	indicador.hide()
	await avanzar
	var elegida := _seleccion
	cerrar()
	return elegida


func cerrar() -> void:
	Sonido.diablo_hablando = false
	_activo = false
	_escribiendo = false
	tecleo.stop()
	for boton in _botones:
		opciones_caja.remove_child(boton)
		boton.queue_free()
	_botones.clear()
	opciones_panel.hide()
	hide()


func _abrir() -> void:
	show()
	await get_tree().process_frame
	_activo = true


func _escribir(quien: String, contenido: String) -> void:
	var personaje := quien.get_slice("  ·  ", 0)
	Sonido.diablo_hablando = personaje in ["Diablo", "Contrato"]
	perfil.visible = not personaje.is_empty()
	nombre.text = personaje
	retrato.texture = PERFILES.get(personaje, MARCO)
	cara.visible = CARAS.has(personaje)
	if cara.visible:
		var imagen: Texture2D = CARAS[personaje]
		var atlas := AtlasTexture.new()
		atlas.atlas = imagen
		atlas.region = Rect2(Vector2.ZERO, imagen.get_size().min(Vector2(24, 22)))
		cara.texture = atlas
		var region: Vector2 = atlas.region.size
		var escala := floorf(minf(84.0 / region.x, 82.0 / region.y))
		atlas.margin = Rect2(Vector2.ZERO, Vector2.ZERO)
		cara.size = region * escala
		cara.position = Vector2(64, 54) - (cara.size * 0.5).floor()

	margen.offset_left = perfil.offset_right if perfil.visible else marco.size.x - margen.offset_right
	texto.text = ""
	await get_tree().process_frame
	var paginas := _paginar(contenido)
	for i in paginas.size():
		await _escribir_pagina(paginas[i], personaje)
		if i + 1 < paginas.size():
			await avanzar


func _paginar(contenido: String) -> Array[String]:
	var fuente := texto.get_theme_font("font")
	var tamano := texto.get_theme_font_size("font_size")
	var parrafo := TextParagraph.new()
	parrafo.width = texto.size.x
	parrafo.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
	parrafo.add_string(contenido, fuente, tamano)
	var paginas: Array[String] = []
	var renglones := maxi(1, int(texto.size.y / (fuente.get_height(tamano) + texto.get_theme_constant("line_spacing"))))
	for i in range(0, parrafo.get_line_count(), renglones):
		var primera := parrafo.get_line_range(i).x
		var ultima := parrafo.get_line_range(mini(i + renglones - 1, parrafo.get_line_count() - 1)).y
		paginas.append(contenido.substr(primera, ultima - primera).strip_edges())
	return paginas if not paginas.is_empty() else [contenido]


func _escribir_pagina(contenido: String, personaje: String) -> void:
	texto.text = contenido
	texto.visible_characters = 0
	indicador.hide()
	_escribiendo = true
	tecleo.pitch_scale = 0.9 if personaje in ["Diablo", "Capataz"] else 1.0
	var limites := TextServerManager.get_primary_interface().string_get_character_breaks(contenido, "es")
	var escritos := 0
	var tiempo := 0.0
	var intervalo := 1.0 / letras_por_segundo
	while _escribiendo and escritos < limites.size():
		await get_tree().process_frame
		if not _escribiendo or not can_process():
			continue
		tiempo += get_process_delta_time()
		if tiempo < intervalo:
			continue
		tiempo = fmod(tiempo, intervalo)
		var inicio := texto.visible_characters
		var fin := limites[escritos]
		texto.visible_characters = fin
		escritos += 1
		if not contenido.substr(inicio, fin - inicio).strip_edges().is_empty():
			tecleo.play()
	texto.visible_characters = -1
	_escribiendo = false
	indicador.show()


func _ubicar_opciones() -> void:
	var caja := $Panel/Opciones as Control
	caja.position.y = -caja.size.y - 6.0


func _ajustar_altura_opciones() -> void:
	# Al repartir el ancho, Godot vuelve a calcular el alto de cada respuesta.
	opciones_panel.set_deferred("size", Vector2(opciones_panel.size.x, 0.0))


func _seleccionar(indice: int) -> void:
	_seleccion = indice
	for i in _botones.size():
		var color := Color(1, 0.85, 0.48) if i == indice else Color(0.83, 0.79, 0.72)
		_botones[i].add_theme_color_override("font_color", color)
		_botones[i].add_theme_color_override("font_hover_color", color)


func _elegir(indice: int) -> void:
	_seleccion = indice
	avanzar.emit()


func _process(_delta: float) -> void:
	if not _activo:
		return
	if not _botones.is_empty():
		if Input.is_action_just_pressed("move_up"):
			_seleccionar(wrapi(_seleccion - 1, 0, _botones.size()))
		elif Input.is_action_just_pressed("move_down"):
			_seleccionar(wrapi(_seleccion + 1, 0, _botones.size()))
	if Input.is_action_just_pressed("aceptar"):
		if _escribiendo:
			_escribiendo = false
			tecleo.stop()
		else:
			avanzar.emit()
