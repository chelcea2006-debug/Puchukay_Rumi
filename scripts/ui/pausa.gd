extends CanvasLayer
## Menú de pausa (ESC o P): Continuar · Controles · Reiniciar partida.
## Sigue funcionando con el juego pausado (process_mode = ALWAYS).
## Se maneja con las flechas / WASD y E / Enter, o con el mouse.

const OPCIONES := ["Continuar", "Controles", "Reiniciar partida"]
const CONTROLES := [
	["Flechas / WASD", "Moverse"],
	["Shift", "Caminar en sigilo"],
	["E / Enter / Z", "Hablar, revisar, cortar cuerdas"],
	["J", "Orar: círculo de luz a tu alrededor"],
	["K", "Farol: aturde (gasta aceite)"],
	["L", "Agua bendita: frasco que explota"],
	["Espacio", "Rodar (invulnerable)"],
	["ESC / P", "Pausa"],
	["F11", "Pantalla completa"],
]

var abierto := false
var _sel := 0
var _viendo_controles := false
var _fondo: ColorRect
var _caja: VBoxContainer
var _etiquetas: Array[Label] = []
var _titulo: Label
var _ayuda: Label


func _ready() -> void:
	layer = 70  # por encima del diálogo (60) y del fundido (50)
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_fondo = ColorRect.new()
	_fondo.color = Color(0.02, 0.01, 0.03, 0.82)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fondo)
	_caja = VBoxContainer.new()
	_caja.set_anchors_preset(Control.PRESET_CENTER)
	_caja.alignment = BoxContainer.ALIGNMENT_CENTER
	_caja.add_theme_constant_override("separation", 6)
	_fondo.add_child(_caja)
	_titulo = _crear_label("PAUSA", 27, Color(0.9, 0.75, 0.45))
	_caja.add_child(_titulo)
	_ayuda = _crear_label("", 9, Color(0.7, 0.65, 0.6))
	_caja.add_child(_ayuda)
	for i in OPCIONES.size():
		var l := _crear_label(OPCIONES[i], 18, Color.WHITE)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.gui_input.connect(_al_clic.bind(i))
		l.mouse_entered.connect(func(): _sel = i; _pintar())
		_caja.add_child(l)
		_etiquetas.append(l)


func _crear_label(texto: String, tam: int, color: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	return l


func _puede_pausar() -> bool:
	return Juego.escena_actual != "" and Juego.escena_actual != Datos.ESCENA_FINAL \
		and not Juego.en_transicion


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pausa") and not event.is_echo():
		get_viewport().set_input_as_handled()
		if abierto:
			cerrar()
		elif _puede_pausar():
			abrir()
		return
	if not abierto:
		return
	if _viendo_controles:
		if event.is_action_pressed("aceptar") or event.is_action_pressed("cancelar"):
			get_viewport().set_input_as_handled()
			_viendo_controles = false
			_pintar()
		return
	if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		_sel = wrapi(_sel - 1, 0, OPCIONES.size())
		Sonido.tocar("seleccion")
		_pintar()
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		_sel = wrapi(_sel + 1, 0, OPCIONES.size())
		Sonido.tocar("seleccion")
		_pintar()
	elif event.is_action_pressed("aceptar"):
		_elegir(_sel)
	else:
		return
	get_viewport().set_input_as_handled()


func _al_clic(event: InputEvent, i: int) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_elegir(i)


func abrir() -> void:
	abierto = true
	visible = true
	_sel = 0
	_viendo_controles = false
	get_tree().paused = true
	Sonido.pausar(true)
	Sonido.tocar("seleccion", 0.8)
	_pintar()


func cerrar() -> void:
	abierto = false
	visible = false
	get_tree().paused = false
	Sonido.pausar(false)


func _elegir(i: int) -> void:
	Sonido.tocar("seleccion", 1.2)
	match i:
		0:
			cerrar()
		1:
			_viendo_controles = true
			_pintar()
		2:
			cerrar()
			Juego.nueva_partida()


func _pintar() -> void:
	if _viendo_controles:
		_titulo.text = "CONTROLES"
		var texto := ""
		for c in CONTROLES:
			texto += "%s  —  %s\n" % c
		_ayuda.text = texto + "\nE / Enter para volver"
		_ayuda.add_theme_font_size_override("font_size", 9)
		for l in _etiquetas:
			l.visible = false
	else:
		_titulo.text = "PAUSA"
		_ayuda.text = "Quito, 1574 · la noche sigue esperando"
		_ayuda.add_theme_font_size_override("font_size", 9)
		for k in _etiquetas.size():
			_etiquetas[k].visible = true
			_etiquetas[k].text = (">  %s  <" if k == _sel else "%s") % OPCIONES[k]
			_etiquetas[k].add_theme_color_override("font_color", Color(1, 0.85, 0.5) if k == _sel else Color(0.75, 0.72, 0.7))
	# re-centrar la caja
	await get_tree().process_frame
	_caja.position = (_fondo.size - _caja.size) / 2.0
