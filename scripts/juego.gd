extends Node
## Flujo de niveles, diálogos y finales dentro del SubViewport de la TV.

signal reinicio_solicitado

var contenedor: Node
var hud: CanvasLayer
var dialogo: CanvasLayer
var fade: CanvasLayer
var ambiente: CanvasLayer   ## Viñeta, títulos de capítulo y sustos (ui/ambiente.gd)
var pausa: CanvasLayer      ## Menú de pausa con controles (ui/pausa.gd)
var devmenu: CanvasLayer    ## Menú de desarrollo: código Konami ^^vv<><> C H (ui/devmenu.gd)
var escena_actual := ""
var final_tipo := ""
var bloqueado := false
var en_transicion := false
var en_cinematica := false


var mapa_retorno := ""
var clave_retorno := ""
var posicion_retorno: Variant


func jugador_puede_moverse() -> bool:
	return not (bloqueado or en_cinematica or en_transicion)


func registrar(p_contenedor: Node, p_hud: CanvasLayer, p_dialogo: CanvasLayer, p_fade: CanvasLayer) -> void:
	contenedor = p_contenedor
	hud = p_hud
	dialogo = p_dialogo
	fade = p_fade
	var pantalla := contenedor.get_parent()
	ambiente = preload("res://scripts/ui/ambiente.gd").new()
	pantalla.add_child.call_deferred(ambiente)
	pausa = preload("res://scripts/ui/pausa.gd").new()
	pantalla.add_child.call_deferred(pausa)
	if not Estado.cambio.is_connected(_revisar_sospecha):
		Estado.cambio.connect(_revisar_sospecha)
	devmenu = preload("res://scripts/ui/devmenu.gd").new()
	pantalla.add_child.call_deferred(devmenu)


func nueva_partida() -> void:
	reinicio_solicitado.emit()


func limpiar_partida() -> void:
	for hijo in contenedor.get_children():
		hijo.queue_free()
	hud.hide()
	dialogo.cerrar()
	Sonido.ambiente("")
	escena_actual = ""
	final_tipo = ""
	bloqueado = false
	mapa_retorno = ""
	clave_retorno = ""
	posicion_retorno = null
	Estado.reiniciar()


func cambiar_escena(ruta: String) -> void:
	if en_transicion:
		return
	en_transicion = true
	await fade.oscurecer()
	for hijo in contenedor.get_children():
		hijo.queue_free()
	await get_tree().process_frame

	Engine.time_scale = 1.0
	if hud and hud.get("combate"):
		hud.combate.ocultar_jefe()
	var escena: Node = load(ruta).instantiate()
	escena_actual = ruta
	hud.visible = escena.get("muestra_hud") == true
	en_cinematica = false
	contenedor.add_child(escena)
	await fade.aclarar()
	en_transicion = false


func clave_enemigo(nodo: StringName) -> String:
	return "%s:%s" % [escena_actual, nodo]


func consumir_posicion_retorno() -> Variant:
	var posicion: Variant = posicion_retorno if escena_actual == mapa_retorno else null
	if escena_actual == mapa_retorno:
		posicion_retorno = null
		mapa_retorno = ""
		clave_retorno = ""
	return posicion


func completar_amanecer() -> void:
	Estado.poner_flag("amanecer")
	ir_a_final(Estado.resultado_amanecer())


func revisar_final() -> bool:
	# Engaño: si bendijiste el escondite, el diablo no encuentra la piedra la primera vez
	if Estado.sospecha >= Estado.SOSPECHA_MAX and Estado.flag("escondite_bendito") and not Estado.flag("bendicion_usada"):
		Estado.poner_flag("bendicion_usada")
		Estado.sospecha = 80
		if hud and hud.get("combate"):
			hud.combate.avisar("El diablo olfatea las criptas… pero el agua bendita esconde la piedra.", 3.5)
	var tipo := Estado.final_pendiente()
	if tipo == "":
		return false
	ir_a_final(tipo)
	return true


func ir_a_final(tipo: String) -> void:
	final_tipo = tipo
	cambiar_escena(Datos.ESCENA_FINAL)


## Una conversación es una lista de pares [hablante, texto] o entradas de diálogo JSON.
func decir(lineas: Array) -> void:
	if lineas.is_empty():
		return
	bloqueado = true
	await dialogo.mostrar(lineas)
	await _soltar()


func preguntar(quien: String, texto: String, opciones: Array) -> int:
	bloqueado = true
	var eleccion: int = await dialogo.preguntar(quien, texto, opciones)
	await _soltar()
	return eleccion


func _soltar() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	bloqueado = false


## Código Konami del menú de desarrollo: se revisa aquí, en la raíz, para que
## funcione siempre (en el menú de la TV, en pausa o jugando).
func _input(event: InputEvent) -> void:
	if devmenu and is_instance_valid(devmenu) and devmenu.revisar_codigo(event):
		get_viewport().set_input_as_handled()


# ---------------- Aviso de sospecha alta ----------------
var _aviso_sospecha := false

func _revisar_sospecha() -> void:
	var limite := Estado.SOSPECHA_MAX * 0.5
	if Estado.sospecha > limite and not _aviso_sospecha:
		_aviso_sospecha = true
		Sonido.tocar("descubierto", 0.8)
		if hud and hud.get("combate"):
			hud.combate.avisar("¡SOSPECHA ALTA! El Diablo te está notando. Que no te vean los vigías ni su mirada: camina con SHIFT y escóndete.", 6.0)
	elif Estado.sospecha < limite * 0.8:
		_aviso_sospecha = false
