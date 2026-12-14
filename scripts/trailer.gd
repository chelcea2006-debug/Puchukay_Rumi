extends Node
## TRÁILER EN TIEMPO REAL (estilo Undertale).
## No son videos: es el juego de verdad, jugándose solo según un guion. Se activa con:
##   · la versión web del tráiler (preset de exportación "Trailer", característica "trailer")
##   · o desde la línea de comandos:  godot --path . -- --trailer
## Para RENDERIZAR el video (con audio, sin perder cuadros):
##   godot --path . --write-movie trailer.avi --fixed-fps 30 -- --trailer
##   ffmpeg -i trailer.avi -c:v libx264 -crf 18 -pix_fmt yuv420p -c:a aac trailer.mp4

const FUENTE := preload("res://resources/derivados/Minecraft_pixel_1px_spacing_es.res")

var menu: Control
var _capa: CanvasLayer
var _negro: ColorRect
var _texto: Label
var _sub: Label
var _auto_dialogos := false
var _t0 := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_capa = CanvasLayer.new()
	_capa.layer = 100
	add_child(_capa)
	_negro = ColorRect.new()
	_negro.color = Color.BLACK
	_negro.set_anchors_preset(Control.PRESET_FULL_RECT)
	_capa.add_child(_negro)
	_texto = _label(18)
	_sub = _label(9)
	_negro.add_child(_texto)
	_negro.add_child(_sub)
	_texto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sub.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_sub.offset_top = 70.0   # debajo del título
	menu = get_parent()
	_guion.call_deferred()


func _label(tam: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", FUENTE)
	l.add_theme_font_size_override("font_size", tam)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


# ================================================================ GUION

func _guion() -> void:
	Juego.limpiar_partida()
	Sonido.musica_fija = "-"   # silencio: nadie cambia la música salvo el guion
	_negro.show()
	# En la web el navegador exige un clic antes de reproducir sonido
	if OS.has_feature("web") and Engine.get_write_movie_path() == "":
		_texto.text = "Haz clic para ver el tráiler"
		await _esperar_clic()
		_texto.text = ""
	await _seg(0.6)
	_t0 = Time.get_ticks_msec()

	# A · 0–4 s
	await _tarjeta("Quito, 1574.", 3.2)

	# B · la TV apagada con el LED... y se enciende
	_negro.hide()
	await _seg(1.4)
	await _encender_tv()
	_musica("taller")
	Estado.poner_flag("trailer")
	Juego.cambiar_escena(Datos.NIVEL_1)
	await _hud_oculto()
	await _seg(7.5)                              # Cantuña despierta (con el título del capítulo)

	# C · tarjeta mientras el juego sigue (debajo pasan rápido las líneas de Cantuña)
	_auto_dialogos = true
	_auto_avanzar(0.7)
	await _tarjeta("Un indio.\nUn atrio sin terminar.\nUn solo amanecer.", 4.2)
	_auto_dialogos = false

	# D · el fraile y la carta
	await _seg(0.8)
	_auto_dialogos = true
	_auto_avanzar(1.6)
	await _seg(3.8)
	_auto_dialogos = false

	# E · tarjeta
	await _tarjeta("Alguien le ofreció ayuda.", 2.6)

	# F · el hombre elegante y la firma (se recarga el taller ya con la carta leída)
	Estado.poner_flag("carta")
	await _cargar(Datos.NIVEL_1)
	_musica("taller")
	var taller := _nivel()
	taller.jugador.camara.reset_smoothing()
	_negro.hide()
	taller.hombre.show()
	taller.hombre.modulate.a = 1.0
	Juego.decir([["Hombre elegante", "Buenas noches, Cantuña. Te noto… preocupado."],
		["Hombre elegante", "Yo puedo terminar tu atrio antes del amanecer. Solo necesito una firma."]])
	_auto_dialogos = true
	_auto_avanzar(2.0)
	await _seg(4.4)
	_auto_dialogos = false
	Juego.dialogo.cerrar()
	Juego.bloqueado = false
	Sonido.musica_fija = "-"
	Sonido.ambiente("")
	Sonido.tocar("trueno")
	Juego.fade.destello(Color(0.8, 0.1, 0.1), 2)
	await _seg(1.0)
	_negro.show()
	await _seg(0.8)                              # silencio total

	# G · apagón
	await _tarjeta("Toda ayuda tiene un precio.", 2.6)
	taller.jugador.position = Vector2(150, 125)
	taller.hombre.hide()
	_negro.hide()
	taller._apagon()
	_auto_dialogos = true
	_auto_avanzar(1.1)
	await _seg(4.2)
	_auto_dialogos = false

	# H · MONTAJE (música pesada, un corte por golpe)
	_musica("lucifer")
	Sonido.tension_base = 1.0
	Estado.tiene_herramientas = true
	await _montaje_cantera()
	await _montaje_capataz()
	await _montaje_criptas()

	# I · el susto
	Sonido.musica_fija = "-"
	Sonido.ambiente("")
	await _seg(0.6)
	await Juego.ambiente.susto("…Te estoy viendo, Cantuña.")
	_negro.show()
	await _seg(0.5)

	# J · el engaño
	await _tarjeta("Engaña al Diablo.", 2.2)
	await _escena_nicho()
	await _tarjeta("Cada decisión cuenta.", 2.2)

	# K · la pelea final
	await _tarjeta("Sobrevive hasta el amanecer.", 2.4)
	await _escena_diablo()

	# L · FALTA UNA
	var atrio := _nivel()
	if atrio.lucifer:
		atrio.lucifer.process_mode = Node.PROCESS_MODE_DISABLED
	for t in get_tree().get_nodes_in_group("telegrafo"):
		t.queue_free()
	Sonido.tocar("campana")
	Juego.decir([["Diablo", "FALTA UNA. ¿DÓNDE ESTÁ, CANTUÑA?"]])
	await _seg(3.4)
	Sonido.musica_fija = "-"
	Sonido.ambiente("")
	Juego.dialogo.cerrar()
	Juego.bloqueado = false

	# M · título
	_negro.show()
	_texto.text = ""
	await _seg(1.0)
	_texto.add_theme_font_size_override("font_size", 27)
	_texto.text = "PUCHUKAI RUMI"
	Sonido.tocar("campana", 0.7)
	_sub.text = "PyWeekend 19  ·  ESPOL"
	await _seg(4.5)
	print("Tráiler: %.1f s" % ((Time.get_ticks_msec() - _t0) / 1000.0))
	if Engine.get_write_movie_path() != "" or "--trailer" in OS.get_cmdline_user_args():
		get_tree().quit()


# ================================================================ ESCENAS DEL MONTAJE

func _montaje_cantera() -> void:
	Estado.poner_flag("cantera_intro")
	await _cargar(Datos.NIVEL_2)
	var n := _nivel()
	var c: Node2D = n.get_node("Cargador1")
	n.jugador.global_position = c.global_position + Vector2(-40, 4)
	n.jugador.camara.reset_smoothing()
	_negro.hide()
	await _seg(0.3)
	c._descubrir()
	await _seg(0.8)
	Input.action_press("move_left")
	await _seg(0.25)
	await _pulsar("rodar")
	await _seg(0.5)
	Input.action_release("move_left")
	n.jugador.facing_direction = Vector2.RIGHT
	for i in 3:
		await _pulsar("orar")
		await _seg(0.5)


func _montaje_capataz() -> void:
	for f in ["oferta1_resuelta", "obrero_resuelto"]:
		Estado.poner_flag(f)
	await _cargar(Datos.NIVEL_2)
	var n := _nivel()
	n.jugador.global_position = n.get_node("AntesArena").global_position + Vector2(0, 22)
	n.jugador.camara.reset_smoothing()
	_negro.hide()
	_auto_dialogos = true
	_auto_avanzar(0.8)
	await _seg(4.2)
	_auto_dialogos = false


func _montaje_criptas() -> void:
	for f in ["piedra_marcada", "criptas_intro"]:
		Estado.poner_flag(f)
	await _cargar(Datos.NIVEL_3)
	var n := _nivel()
	var a: Node2D = n.almas.get_child(1)
	n.jugador.global_position = a.global_position + Vector2(-34, 8)
	n.jugador.camara.reset_smoothing()
	_negro.hide()
	await _seg(0.3)
	n._on_alma_detecta(a)
	await _seg(0.9)
	n.jugador.facing_direction = Vector2.RIGHT
	for i in 3:
		await _pulsar("orar")
		await _seg(0.5)


func _escena_nicho() -> void:
	await _cargar(Datos.NIVEL_3)
	var n := _nivel()
	n.jugador.global_position = n.get_node("Nicho").global_position + Vector2(0, 14)
	n.jugador.camara.reset_smoothing()
	_musica("criptas")
	_negro.hide()
	Juego.bloqueado = true
	Juego.dialogo.preguntar("Cantuña", "¿Cómo protejo la piedra?", ["Esconderla bajo la calavera",
		"Bendecir el escondite (−1 agua, −15 Sospecha)", "Dejar un rastro falso (−15 Vida, −10 Sospecha)"])
	await _seg(1.4)
	await _pulsar("move_down")
	await _seg(0.8)
	await _pulsar("move_down")
	await _seg(1.4)
	await _pulsar("aceptar")   # cierra la pregunta para que el diálogo quede libre
	await _seg(0.4)
	Juego.bloqueado = false


func _escena_diablo() -> void:
	for f in ["piedra_escondida", "pacto_firmado", "piedra_falsa_colocada", "piedra_falsa_retirada"]:
		Estado.poner_flag(f)
	if Juego.devmenu:
		Juego.devmenu.dios = true   # que no muera en el tráiler
	_musica("lucifer")
	Sonido.tension_base = 1.0
	await _cargar(Datos.NIVEL_4)
	var n := _nivel()
	n.jugador.global_position = Vector2(328, 112)
	n.jugador.camara.reset_smoothing()
	_negro.hide()
	n._enfrentar_diablo()       # destello rojo + "Ocho campanadas, Cantuña…"
	await _seg(3.6)             # se lee la primera línea del Diablo
	# Arranca la pelea sin esperar el resto del diálogo
	Juego.dialogo.cerrar()
	Juego.bloqueado = false
	Juego.en_cinematica = false
	n.jugador.camara.zoom = Vector2(1.7, 1.7)
	if n.lucifer and not n.lucifer._activo:
		n.lucifer.empezar()
	Juego.hud.visible = false
	if n.lucifer:
		n.lucifer.campanada = 4
		n.lucifer._espera = 0.0
	for i in 6:
		Input.action_press("move_right" if i % 2 == 0 else "move_left")
		await _seg(0.45)
		await _pulsar("rodar")
		Input.action_release("move_right")
		Input.action_release("move_left")
		await _seg(0.3)


# ================================================================ AYUDAS

func _tarjeta(texto: String, dur: float) -> void:
	_negro.show()
	_texto.add_theme_font_size_override("font_size", 18)
	_texto.text = ""
	_sub.text = ""
	for i in texto.length():
		_texto.text = texto.substr(0, i + 1)
		if texto[i] != " " and texto[i] != "\n":
			Sonido.tocar("texto", 0.9)
		await _seg(0.045 if texto[i] != "\n" else 0.35)
	await _seg(maxf(dur - texto.length() * 0.045, 0.6))
	_texto.text = ""
	_negro.hide()


func _encender_tv() -> void:
	menu.iniciada = true
	menu.encendida = true
	Sonido.tocar("encendido")
	var t := create_tween()
	t.tween_method(menu._apertura, 0.0, 0.27, 0.16)
	t.tween_method(menu._apertura, 0.27, 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	await t.finished


func _musica(nombre: String) -> void:
	Sonido.musica_fija = nombre
	Sonido.ambiente(nombre)


func _cargar(ruta: String) -> void:
	_negro.show()
	Juego.en_transicion = false
	Juego.dialogo.cerrar()
	Juego.bloqueado = false
	await Juego.cambiar_escena(ruta)
	Juego.hud.visible = false
	await get_tree().physics_frame


func _hud_oculto() -> void:
	while Juego.contenedor.get_child_count() == 0:
		await get_tree().process_frame
	await get_tree().process_frame
	Juego.hud.visible = false


func _nivel() -> Node:
	return Juego.contenedor.get_child(0) if Juego.contenedor.get_child_count() > 0 else null


func _auto_avanzar(cada: float) -> void:
	while _auto_dialogos:
		await _seg(cada)
		if _auto_dialogos and Juego.bloqueado:
			await _pulsar("aceptar")
	Juego.hud.visible = false


func _pulsar(accion: String) -> void:
	var e := InputEventAction.new()
	e.action = accion
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().process_frame
	var e2 := InputEventAction.new()
	e2.action = accion
	e2.pressed = false
	Input.parse_input_event(e2)


func _seg(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


var _clic := false


func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventKey or event is InputEventScreenTouch) and event.is_pressed():
		_clic = true


func _esperar_clic() -> void:
	_clic = false
	while not _clic:
		await get_tree().process_frame
