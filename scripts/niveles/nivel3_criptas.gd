extends "res://scripts/nivel.gd"
## Nivel 3 · Las criptas (3 a. m.) · sigilo.
## Cruzar el laberinto sin ser visto y esconder la piedra marcada detrás de una calavera.
## - Almas en pena (cono de visión) > si te ven, te persiguen: cálmalas con luz o huye (alma_hostil.gd).
## - El Escribano oye los pasos: pasar con Shift (sigilo). Si te oye, el diablo te revive (−25 Alma).
## - 3 páginas del contrato (cláusulas para la pelea final).
## - Fraile falso (decisión) y oferta 2 del diablo.
## El mapa y sus encuentros se editan en nivel3_criptas.tscn.

const FRAGMENTOS := {
	"1": ["«El pacto será cumplido…»", ""],
	"2": ["«…si y solo si TODA piedra ocupa su lugar…»", Datos.CLAUSULA_SI_Y_SOLO_SI],
	"3": ["«…al primer rayo del sol.»", Datos.CLAUSULA_PRIMER_RAYO],
}

@onready var almas: Node2D = $Almas
@onready var escribano: Node2D = $Escribano
@onready var fraile: Node2D = $FraileFalso


func iniciar() -> void:
	for pagina in $Paginas.get_children():
		if Estado.flag("pagina_" + pagina.id):
			pagina.queue_free()
		else:
			pagina.interactuado.connect(_on_pagina.bind(pagina))

	if Estado.flag("fraile_resuelto"):
		fraile.queue_free()
	else:
		$FraileFalso/Hablar.interactuado.connect(_on_fraile.bind(fraile))

	var oferta_aceptada := Estado.flag("oferta2_aceptada")
	escribano.sordo = oferta_aceptada
	escribano.atrapado.connect(_on_escribano)
	for alma in almas.get_children():
		if Juego.clave_enemigo(alma.name) in Estado.enemigos_derrotados:
			alma.queue_free()
		else:
			alma.congelado = oferta_aceptada
			alma.detectado.connect(_on_alma_detecta)

	$Nicho.interactuado.connect(_on_nicho)
	if Estado.flag("oferta2_resuelta"):
		$OfertaDiablo.queue_free()
	else:
		$OfertaDiablo.body_entered.connect(_al_entrar_oferta)

	if not Estado.flag("criptas_intro"):
		Estado.poner_flag("criptas_intro")
		_entrada()


func _al_entrar_oferta(cuerpo: Node2D) -> void:
	if cuerpo == jugador and Juego.jugador_puede_moverse():
		$OfertaDiablo.queue_free()
		_oferta_diablo()


func _entrada() -> void:
	Juego.en_cinematica = true
	await Juego.ambiente.capitulo("III · Las criptas", "Tres de la madrugada · donde duermen los frailes")
	Sonido.tension_base = 0.3  # el laberinto es terreno del diablo: la música nunca baja del todo
	await Juego.decir([
		["", "3 de la madrugada. Las criptas del convento."],
		["", "Se oye una pluma que rasga el papel sin parar… y, más al fondo, lamentos."],
		["Cantuña", "Achachay… (¡qué frío!) Aquí descansan los frailes muertos. Y no todos descansan en paz."],
		["Cantuña", "Tengo que esconder la piedra en un nicho al fondo de las criptas (abajo a la derecha). Sin que nadie me vea."],
		["", "Mantén SHIFT para caminar en sigilo. Las paredes te ocultan de los conos de luz."],
		["", "Si un alma te ve, te perseguirá. No se pueden matar: cálmalas con luz (J, K, L) o aléjate."],
	])
	await Juego.decir(VozDiablo.entrada_criptas())
	Juego.en_cinematica = false


func _on_pagina(id: String, nodo: Node) -> void:
	Sonido.tocar("pagina")
	Estado.poner_flag("pagina_" + id)
	Estado.paginas += 1
	var f: Array = FRAGMENTOS[id]
	if f[1] != "":
		Estado.agregar_clausula(f[1])
	nodo.queue_free()
	var lineas := [["", "Encuentras una página del contrato (%d/3):" % Estado.paginas], ["", f[0]]]
	if id == "2" and not Estado.flag("susto_criptas"):
		Estado.poner_flag("susto_criptas")
		await Juego.decir(lineas)
		await Juego.ambiente.susto("…Te estoy viendo, Cantuña.")
		return
	if Estado.paginas == 3:
		lineas.append(["Cantuña", "«El pacto será cumplido si y solo si TODA piedra ocupa su lugar al primer rayo del sol.»"])
		lineas.append(["Cantuña", "Si falta una sola piedra cuando salga el sol… el pacto se rompe."])
	elif f[1] != "":
		lineas.append(["", "Nueva cláusula para discutir con el diablo: «%s»" % f[1]])
	await Juego.decir(lineas)


func _on_fraile(_id: String, fraile: Node2D) -> void:
	await Juego.decir([["Fraile", "Hijo… ¿qué haces entre los muertos a estas horas? Confiésate antes del amanecer. Alivia tu carga."]])
	var r := await Juego.preguntar("Cantuña", "(Su sombra no coincide con su cuerpo…)",
		["Confesarme", "Hacerle una pregunta", "Seguir mi camino"])
	match r:
		0:
			Estado.sospecha += 30
			await Juego.decir([
				["Cantuña", "Padre… he pecado. Escondo algo. Una piedra."],
				["Fraile", "Una piedra… Qué interesante. Ve en paz, hijo. Je, je, je…"],
				["", "(+30 Sospecha)"],
			])
			if Juego.revisar_final():
				return
		1:
			await Juego.decir([
				["Cantuña", "Padre, ¿con qué palabras empieza el Ángelus que rezan al mediodía?"],
				["Fraile", "¿El… Ángelus? Eh… «Padre nuestro…» ¿Qué importa eso, hijo?"],
				["Cantuña", "«El ángel del Señor anunció a María.» Cualquier fraile lo sabe. ¡Tú no eres fraile!"],
				["Fraile", "…Muy listo, Cantuña. Demasiado listo para tu propio bien."],
				["", "La figura se deshace en humo negro. Tu sospecha era cierta."],
			])
			Estado.poner_flag("fraile_desenmascarado")
		2:
			await Juego.decir([["Cantuña", "Disculpe, padre. Ya me confesaré cuando salga el sol."]])
			return
	Estado.poner_flag("fraile_resuelto")
	var t := create_tween()
	t.tween_property(fraile, "modulate:a", 0.0, 0.6)
	t.tween_callback(fraile.queue_free)


func _on_escribano() -> void:
	Sonido.tocar("descubierto")
	Juego.en_cinematica = true
	Estado.sospecha += 15
	await Juego.decir([["Escribano", "¡¿Quién anda ahí?! ¡Pasos de vivo! ¡AMO, UN INTRUSO EN LAS CRIPTAS!"], ["", "(+15 Sospecha)"]])
	Juego.en_cinematica = false
	if Juego.revisar_final():
		return
	await revivir_en_mapa()


func _on_alma_detecta(vigia: Node2D) -> void:
	if vigia.hostil:
		return
	Estado.sospecha += Datos.SOSPECHA_POR_PATRULLA
	if Juego.revisar_final():
		return
	vigia.volverse_hostil()

func _oferta_diablo() -> void:
	Juego.en_cinematica = true
	await Juego.decir([["Diablo", "Estas criptas son un laberinto, Cantuña. Y las almas que vagan aquí envidian mucho a los vivos."]])
	var r := await Juego.preguntar("Diablo", "Puedo mostrarte el camino. Nadie te verá.",
		["Rechazar", "Aceptar (−15 Alma, +25 Sospecha)"])
	Estado.poner_flag("oferta2_resuelta")
	if r == 1:
		Estado.alma -= 15
		Estado.sospecha += 25
		Estado.poner_flag("oferta2_aceptada")
		for a in almas.get_children():
			a.congelado = true
		escribano.sordo = true
		await Juego.decir([["Diablo", "Las almas se apartan. Aunque… ¿qué querrás esconder al fondo?"]])
		if Juego.revisar_final():
			return
	else:
		await Juego.decir([["Cantuña", "Encontraré el camino yo solo. Mis taitas me enseñaron a andar en la oscuridad."]])
	Juego.en_cinematica = false


func _on_nicho(_id: String) -> void:
	await Juego.decir([
		["", "Un nicho con una calavera. Detrás hay un hueco del tamaño de una piedra."],
		["Cantuña", "Aquí la esconderé. Pero él la va a buscar… ¿cómo lo engaño?"],
	])
	var r := await Juego.preguntar("Cantuña", "¿Cómo protejo la piedra?", [
		"Solo esconderla detrás de la calavera",
		"Bendecir el escondite (−1 agua bendita)",
		"Dejar un rastro falso hacia la salida norte (−15 Vida)",
	])
	if r == 1 and Estado.agua_bendita <= 0:
		await Juego.decir([["Cantuña", "No me queda agua bendita… tendré que confiar en la calavera."]])
		r = 0
	match r:
		1:
			Estado.agua_bendita -= 1
			Estado.sospecha -= 15
			Estado.poner_flag("escondite_bendito")
			await Juego.decir([
				["", "Cantuña rocía el nicho con agua bendita y reza en voz baja."],
				["", "Si el diablo llega a sospecharlo todo, el agua bendita ocultará la piedra una vez. (−15 Sospecha)"],
			])
		2:
			Estado.vida -= 15
			Estado.sospecha -= 10
			Estado.poner_flag("rastro_falso")
			await Juego.decir([
				["", "Cantuña raspa la piedra contra el muro hasta sangrar y arrastra el polvo hasta la puerta norte."],
				["", "El diablo buscará en el lugar equivocado: en el atrio estará distraído. (−15 Vida, −10 Sospecha)"],
			])
		_:
			await Juego.decir([["", "Cantuña esconde la piedra marcada detrás de la calavera."]])
	Estado.poner_flag("piedra_escondida")
	Sonido.tocar("susurro", 0.6)
	await Juego.decir([["", "Desde la oscuridad se oye una voz: «…¿Seguro?»"]])
	await Juego.decir([["Cantuña", "Ahora solo tengo que llegar vivo al amanecer."]])
	Estado.checkpoint = {"escena": "", "pos": Vector2.ZERO}
	Juego.cambiar_escena(Datos.NIVEL_4)

