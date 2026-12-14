extends CanvasLayer
## MENÚ DE DESARROLLO (debug).
## Se abre con el código:  ^ ^ v v < > < >  C  H
## (en mando: cruceta + botones B y A). Se cierra con ESC o repitiendo el código.
##
## - Izquierda: lista para editar valores, saltar a cualquier nivel o final y activar/desactivar decisiones.
##     ^ v  elegir    < >  cambiar valor (con SHIFT cambia ×10)    E / Enter  activar
## - Derecha: estadísticas en vivo del estado de la partida.

const CODIGO := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_C, KEY_H]
const CODIGO_MANDO := [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN,
	JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_B, JOY_BUTTON_A]
var FILAS_VISIBLES := 20  ## se recalcula para llenar la pantalla hasta abajo (ver _pintar)
const ALTO_FILA := 13.0
const MARGEN := Vector2(48, 40)  ## Zona segura: el tubo de la TV recorta los bordes

## Decisiones de la historia que se pueden activar/desactivar a mano
const FLAGS := [
	["carta", "Leyó la carta del fraile"],
	["pacto_firmado", "Firmó el pacto"],
	["oferta1_resuelta", "Oferta 1 del diablo (cantera) resuelta"],
	["capataz_saltado", "Aceptó saltarse al Capataz"],
	["obrero_ayudado", "Ayudó al obrero"],
	["obrero_diablo", "Entregó al obrero al diablo"],
	["piedra_marcada", "Tiene la piedra marcada"],
	["oferta2_aceptada", "Aceptó el camino del diablo (criptas)"],
	["fraile_desenmascarado", "Desenmascaró al fraile falso"],
	["escondite_bendito", "Bendijo el escondite"],
	["rastro_falso", "Dejó un rastro falso"],
	["piedra_escondida", "Escondió la piedra"],
	["piedra_falsa_retirada", "Sacó la piedra falsa del hueco"],
]

var abierto := false
var dios := false          ## Modo dios: no pierdes Vida
var sin_sospecha := false  ## La Sospecha se queda en 0

var _progreso := 0
var _progreso_mando := 0
var _ultimo := 0
var _filas: Array = []     ## {tipo: "titulo"|"numero"|"toggle"|"accion", texto, ...}
var _sel := 1
var _desde := 0
var _fondo: ColorRect
var _lista: Label
var _stats: Label
var _pie: Label


func _ready() -> void:
	layer = 80  # por encima de todo, incluida la pausa
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	_fondo = ColorRect.new()
	_fondo.color = Color(0.01, 0.02, 0.03, 0.97)
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_fondo)
	var titulo := _label(9, Color(0.4, 1, 0.55))
	titulo.text = "DEV MENU · Puchukai Rumi"
	titulo.position = MARGEN + Vector2(0, -12)
	_fondo.add_child(titulo)
	_lista = _label(9, Color(0.85, 0.85, 0.8))
	_lista.position = MARGEN + Vector2(0, 4)
	_fondo.add_child(_lista)
	_stats = _label(9, Color(0.7, 0.9, 1.0))
	_fondo.add_child(_stats)
	_pie = _label(9, Color(0.55, 0.55, 0.5))
	_pie.text = "^v elegir · <> cambiar (SHIFT ×10) · E activar · ESC cerrar"
	_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fondo.add_child(_pie)
	_construir_filas()


func _label(tam: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_constant_override("line_spacing", 1)
	return l


# ---------------------------------------------------------------- filas

func _construir_filas() -> void:
	_filas = [
		{"tipo": "titulo", "texto": "— EDITAR —"},
		{"tipo": "numero", "texto": "Vida", "prop": "vida", "paso": 10},
		{"tipo": "numero", "texto": "Alma", "prop": "alma", "paso": 10},
		{"tipo": "numero", "texto": "Sospecha", "prop": "sospecha", "paso": 10},
		{"tipo": "numero", "texto": "Aceite (farol)", "prop": "aceite", "paso": 1},
		{"tipo": "numero", "texto": "Agua bendita", "prop": "agua_bendita", "paso": 1},
		{"tipo": "numero", "texto": "Rosario", "prop": "rosario", "paso": 1},
		{"tipo": "numero", "texto": "Páginas del contrato", "prop": "paginas", "paso": 1, "max": 3},
		{"tipo": "toggle", "texto": "Tiene herramientas", "get": func(): return Estado.tiene_herramientas,
			"set": func(v): Estado.tiene_herramientas = v; Estado.cambio.emit()},
		{"tipo": "toggle", "texto": "Modo dios (no pierdes Vida)", "get": func(): return dios, "set": func(v): dios = v},
		{"tipo": "toggle", "texto": "Sospecha siempre en 0", "get": func(): return sin_sospecha, "set": func(v): sin_sospecha = v},
		{"tipo": "accion", "texto": "Curar todo y llenar objetos", "f": _curar},
		{"tipo": "accion", "texto": "Dar todas las cláusulas", "f": _clausulas},
		{"tipo": "titulo", "texto": "— IR A NIVEL —"},
		{"tipo": "accion", "texto": "I · Taller (inicio)", "f": _ir.bind("taller")},
		{"tipo": "accion", "texto": "I · Taller (después del pacto)", "f": _ir.bind("taller_pacto")},
		{"tipo": "accion", "texto": "II · Cantera", "f": _ir.bind("cantera")},
		{"tipo": "accion", "texto": "II · Cantera > pelea del Capataz", "f": _ir.bind("capataz")},
		{"tipo": "accion", "texto": "III · Criptas", "f": _ir.bind("criptas")},
		{"tipo": "accion", "texto": "IV · Atrio", "f": _ir.bind("atrio")},
		{"tipo": "accion", "texto": "IV · Atrio > pelea final", "f": _ir.bind("diablo")},
		{"tipo": "titulo", "texto": "— FINALES —"},
		{"tipo": "accion", "texto": "Final: Salvación", "f": _final.bind("salvacion")},
		{"tipo": "accion", "texto": "Final: La verdad oculta", "f": _final.bind("verdad_oculta")},
		{"tipo": "accion", "texto": "Final: Condenación (Alma)", "f": _final.bind("condenacion_alma")},
		{"tipo": "accion", "texto": "Final: Condenación (Sospecha)", "f": _final.bind("condenacion_sospecha")},
		{"tipo": "titulo", "texto": "— HISTORIA (decisiones) —"},
	]
	for f in FLAGS:
		var clave: String = f[0]
		_filas.append({"tipo": "toggle", "texto": f[1], "get": func(): return Estado.flag(clave),
			"set": func(v):
				if v:
					Estado.poner_flag(clave)
				else:
					Estado.flags.erase(clave)
				Estado.cambio.emit()})
	_filas.append({"tipo": "titulo", "texto": "— OTROS —"})
	_filas.append({"tipo": "accion", "texto": "Reiniciar partida", "f": func(): cerrar(); Juego.nueva_partida()})
	_filas.append({"tipo": "accion", "texto": "Cerrar", "f": cerrar})


# ---------------------------------------------------------------- código Konami

## El código se detecta en Juego (autoload en la raíz), porque las teclas no siempre
## llegan hasta la pantalla de la TV. Juego llama a revisar_codigo() con cada tecla.
func revisar_codigo(event: InputEvent) -> bool:
	if event is InputEventKey and event.pressed and not event.echo:
		var tecla: int = event.keycode if event.keycode != 0 else event.physical_keycode
		var fisica: int = event.physical_keycode
		if Time.get_ticks_msec() - _ultimo > 3000:
			_progreso = 0
		_ultimo = Time.get_ticks_msec()
		var esperada: int = CODIGO[_progreso]
		if tecla == esperada or fisica == esperada:
			_progreso += 1
		else:
			_progreso = 1 if (tecla == CODIGO[0] or fisica == CODIGO[0]) else 0
		if _progreso == CODIGO.size():
			_progreso = 0
			_alternar()
			return true
	elif event is InputEventJoypadButton and event.pressed:
		if event.button_index == CODIGO_MANDO[_progreso_mando]:
			_progreso_mando += 1
		else:
			_progreso_mando = 1 if event.button_index == CODIGO_MANDO[0] else 0
		if _progreso_mando == CODIGO_MANDO.size():
			_progreso_mando = 0
			_alternar()
			return true
	return false


func _input(event: InputEvent) -> void:
	if abierto:
		if revisar_codigo(event):  # repetir el código también lo cierra
			get_viewport().set_input_as_handled()
			return
		_navegar(event)
		get_viewport().set_input_as_handled()  # nada llega al juego mientras está abierto


func _alternar() -> void:
	if abierto:
		cerrar()
	else:
		abrir()


func abrir() -> void:
	abierto = true
	visible = true
	if Juego.pausa and Juego.pausa.abierto:
		Juego.pausa.cerrar()
	get_tree().paused = true
	Sonido.pausar(true)
	Sonido.tocar("seleccion", 1.6)
	_pintar()


func cerrar() -> void:
	abierto = false
	visible = false
	get_tree().paused = false
	Sonido.pausar(false)


func _navegar(event: InputEvent) -> void:
	if not (event is InputEventKey or event is InputEventJoypadButton) or not event.is_pressed():
		return
	if event.is_action_pressed("cancelar") or event.is_action_pressed("pausa"):
		cerrar()
		return
	var mucho := 10 if Input.is_key_pressed(KEY_SHIFT) else 1
	if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		_mover(-1)
	elif event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		_mover(1)
	elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		_cambiar(-mucho)
	elif event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		_cambiar(mucho)
	elif event.is_action_pressed("aceptar"):
		_activar()
	_pintar()


func _mover(d: int) -> void:
	var i := _sel
	for _k in _filas.size():
		i = wrapi(i + d, 0, _filas.size())
		if _filas[i].tipo != "titulo":
			break
	_sel = i


func _cambiar(veces: int) -> void:
	var f: Dictionary = _filas[_sel]
	match f.tipo:
		"numero":
			var v: int = Estado.get(f.prop) + f.paso * veces
			if f.has("max"):
				v = clampi(v, 0, f.max)
			Estado.set(f.prop, maxi(v, 0))
			Estado.cambio.emit()
		"toggle":
			f.set.call(not f.get.call())


func _activar() -> void:
	var f: Dictionary = _filas[_sel]
	match f.tipo:
		"toggle":
			f.set.call(not f.get.call())
		"accion":
			f.f.call()
		"numero":
			_cambiar(1)
	Sonido.tocar("seleccion", 1.3)


func _process(_delta: float) -> void:
	# Trucos activos (aunque el menú esté cerrado)
	if dios:
		if Estado.vida < Estado.VIDA_MAX:
			Estado.vida = Estado.VIDA_MAX
		var j := get_tree().get_first_node_in_group("jugador")
		if j and "invulnerable" in j:
			j.invulnerable = maxf(j.invulnerable, 0.2)
	if sin_sospecha and Estado.sospecha > 0:
		Estado.sospecha = 0
	if abierto and Engine.get_process_frames() % 15 == 0:
		_pintar_stats()


# ---------------------------------------------------------------- acciones

func _curar() -> void:
	Estado.vida = Estado.VIDA_MAX
	Estado.alma = Estado.ALMA_MAX
	Estado.sospecha = 0
	Estado.aceite = maxi(Estado.aceite, 9)
	Estado.agua_bendita = maxi(Estado.agua_bendita, 5)
	Estado.rosario = maxi(Estado.rosario, 3)
	Estado.tiene_herramientas = true
	Estado.cambio.emit()


func _clausulas() -> void:
	for c in [Datos.CLAUSULA_TODA_PIEDRA, Datos.CLAUSULA_SI_Y_SOLO_SI, Datos.CLAUSULA_PRIMER_RAYO, Datos.PISTA_OBRERO]:
		if not c in Estado.clausulas:
			Estado.clausulas.append(c)
	Estado.paginas = 3
	Estado.cambio.emit()


## Deja la partida en el estado que necesita cada punto de la historia y salta allí.
func _ir(destino: String) -> void:
	var orden := ["taller", "taller_pacto", "cantera", "capataz", "criptas", "atrio", "diablo"]
	var paso := orden.find(destino)
	if paso == 0:
		Estado.reiniciar()
	if paso >= 1:
		for f in ["carta", "pacto_firmado"]:
			Estado.poner_flag(f)
		Estado.tiene_herramientas = true
		if not Datos.CLAUSULA_TODA_PIEDRA in Estado.clausulas:
			Estado.clausulas.append(Datos.CLAUSULA_TODA_PIEDRA)
	if paso >= 2:
		Estado.poner_flag("cantera_intro")
	if paso >= 3:
		for f in ["oferta1_resuelta", "obrero_resuelto"]:
			Estado.poner_flag(f)
	if paso >= 4:
		Estado.poner_flag("piedra_marcada")
	if paso >= 5:
		Estado.poner_flag("criptas_intro")
		Estado.poner_flag("piedra_escondida")
		_clausulas()
	if paso >= 6:
		Estado.poner_flag("piedra_falsa_colocada")
		Estado.poner_flag("piedra_falsa_retirada")
	var escena: String = [Datos.NIVEL_1, Datos.NIVEL_1, Datos.NIVEL_2, Datos.NIVEL_2, Datos.NIVEL_3, Datos.NIVEL_4, Datos.NIVEL_4][paso]
	Estado.checkpoint = {"escena": "", "pos": Vector2.ZERO}
	Estado.cambio.emit()
	cerrar()
	Juego.dialogo.cerrar()
	Juego.bloqueado = false
	Juego.en_cinematica = false
	Juego.en_transicion = false
	await Juego.cambiar_escena(escena)
	var nivel := Juego.contenedor.get_child(0) if Juego.contenedor.get_child_count() > 0 else null
	if nivel == null:
		return
	match destino:
		"capataz":
			var j: Node2D = nivel.jugador
			j.global_position = nivel.get_node("AntesArena").global_position + Vector2(0, 22)
		"diablo":
			await get_tree().create_timer(0.4, false).timeout
			if nivel.has_method("_enfrentar_diablo"):
				nivel._enfrentar_diablo()


func _final(tipo: String) -> void:
	cerrar()
	Juego.dialogo.cerrar()
	Juego.bloqueado = false
	Juego.en_cinematica = false
	Juego.en_transicion = false
	Juego.ir_a_final(tipo)


# ---------------------------------------------------------------- dibujo

func _pintar() -> void:
	var alto: float = _fondo.size.y if _fondo.size.y > 0 else 402.0
	FILAS_VISIBLES = maxi(int((alto - 30.0 - 14.0 - (MARGEN.y + 4.0)) / ALTO_FILA) - 1, 10)
	if _sel < _desde:
		_desde = _sel
	elif _sel >= _desde + FILAS_VISIBLES:
		_desde = _sel - FILAS_VISIBLES + 1
	_desde = clampi(_desde, 0, maxi(_filas.size() - FILAS_VISIBLES, 0))
	var t := ""
	for i in range(_desde, mini(_desde + FILAS_VISIBLES, _filas.size())):
		var f: Dictionary = _filas[i]
		var marca := "> " if i == _sel else "  "
		match f.tipo:
			"titulo":
				t += f.texto + "\n"
			"numero":
				t += "%s%s:  < %d >\n" % [marca, f.texto, Estado.get(f.prop)]
			"toggle":
				t += "%s[%s] %s\n" % [marca, "x" if f.get.call() else " ", f.texto]
			"accion":
				t += "%s%s\n" % [marca, f.texto]
	if _desde > 0:
		t = "  ^\n" + t
	if _desde + FILAS_VISIBLES < _filas.size():
		t += "  v"
	_lista.text = t
	_pintar_stats()


func _pintar_stats() -> void:
	var tam: Vector2 = _fondo.size
	_stats.position = Vector2(tam.x * 0.53, MARGEN.y + 4)
	_stats.size.x = tam.x * 0.47 - MARGEN.x
	_pie.position = Vector2(MARGEN.x, tam.y - 30.0)
	var s := "ESCENA: %s\n" % (Juego.escena_actual.get_file().get_basename() if Juego.escena_actual != "" else "(menú)")
	s += "Vida %d · Alma %d · Sospecha %d\n" % [Estado.vida, Estado.alma, Estado.sospecha]
	s += "Aceite %d · Agua %d · Rosario %d\n" % [Estado.aceite, Estado.agua_bendita, Estado.rosario]
	s += "Herramientas: %s · Páginas %d/3\n" % ["sí" if Estado.tiene_herramientas else "no", Estado.paginas]
	s += "Muertes: %d · Altares: %d\n" % [Estado.muertes, Estado.altares_usados.size()]
	s += "Enemigos vencidos: %d\n" % Estado.enemigos_derrotados.size()
	var ck: Dictionary = Estado.checkpoint
	s += "Checkpoint: %s\n" % ("—" if ck.escena == "" else "%s %s" % [String(ck.escena).get_file().get_basename(), ck.pos.round()])
	if Estado.tiempo_inicio > 0:
		var seg := (Time.get_ticks_msec() - Estado.tiempo_inicio) / 1000
		s += "Tiempo: %d:%02d\n" % [seg / 60, seg % 60]
	s += "\nCAMINO DE LA HISTORIA\n"
	s += "· Pacto: %s\n" % ("firmado" if Estado.flag("pacto_firmado") else "no")
	s += "· Oferta 1: %s\n" % ("aceptó (sin Capataz)" if Estado.flag("capataz_saltado") else "rechazó" if Estado.flag("oferta1_resuelta") else "—")
	s += "· Obrero: %s\n" % ("ayudado" if Estado.flag("obrero_ayudado") else "entregado" if Estado.flag("obrero_diablo") else "ignorado" if Estado.flag("obrero_resuelto") else "—")
	s += "· Oferta 2: %s\n" % ("aceptó" if Estado.flag("oferta2_aceptada") else "rechazó" if Estado.flag("oferta2_resuelta") else "—")
	s += "· Fraile falso: %s\n" % ("desenmascarado" if Estado.flag("fraile_desenmascarado") else "resuelto" if Estado.flag("fraile_resuelto") else "—")
	var escondite := "—"
	if Estado.flag("piedra_escondida"):
		escondite = "bendito" if Estado.flag("escondite_bendito") else "rastro falso" if Estado.flag("rastro_falso") else "solo calavera"
	s += "· Piedra: %s\n" % escondite
	s += "· Piedra falsa: %s\n" % ("retirada" if Estado.flag("piedra_falsa_retirada") else "puesta" if Estado.flag("piedra_falsa_colocada") else "—")
	s += "· Final probable: %s\n" % _final_probable()
	s += "\nCLÁUSULAS (%d)\n" % Estado.clausulas.size()
	for c in Estado.clausulas:
		s += "· %s\n" % c.left(28)
	_stats.text = s


func _final_probable() -> String:
	if Estado.alma <= 0:
		return "condenación (Alma)"
	if Estado.sospecha >= Estado.SOSPECHA_MAX and not (Estado.flag("escondite_bendito") and not Estado.flag("bendicion_usada")):
		return "condenación (Sospecha)"
	if not Estado.flag("piedra_escondida"):
		return "condenación (sin piedra)"
	if Estado.flag("obrero_ayudado") and Estado.flag("fraile_desenmascarado"):
		return "la verdad oculta"
	return "salvación"
