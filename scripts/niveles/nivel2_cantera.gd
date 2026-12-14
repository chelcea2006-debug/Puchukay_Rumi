extends "res://scripts/nivel.gd"
## Nivel 2 · La cantera (medianoche) · combate en tiempo real.
## - Demonios cargadores (scripts/combate/cargador.gd): pelea o escóndete (Shift).
## - Un alma en pena vigila el paso: si te ve, hay que calmarla con luz o huir.
## - Obrero atrapado (decisión) y oferta 1 del diablo.
## - JEFE: el Capataz (scripts/combate/capataz.gd), en la arena del fondo.

var capataz: Node2D
var _barrera: StaticBody2D


func iniciar() -> void:
	var vigia := $VigiaCantera
	if Juego.clave_enemigo(vigia.name) in Estado.enemigos_derrotados:
		vigia.queue_free()
	else:
		vigia.detectado.connect(_al_ver_el_vigia)
	$Obrero/Hablar.interactuado.connect(_on_obrero)
	$OfertaDiablo.body_entered.connect(_al_entrar_oferta)
	$EntradaArena.body_entered.connect(_al_entrar_arena)
	if Estado.flag("obrero_ayudado") or Estado.flag("obrero_diablo"):
		_liberar_obrero_visual()
	if Estado.flag("piedra_marcada"):
		$Capataz.queue_free()
		$Piedras.queue_free()
	if not Estado.flag("cantera_intro"):
		Estado.poner_flag("cantera_intro")
		_entrada()


func _al_ver_el_vigia(vigia: Node2D) -> void:
	if vigia.hostil:
		return
	Estado.sospecha += Datos.SOSPECHA_POR_PATRULLA
	if Juego.revisar_final():
		return
	vigia.volverse_hostil()


func _al_entrar_oferta(cuerpo: Node2D) -> void:
	if cuerpo == jugador and Juego.jugador_puede_moverse() and not Estado.flag("oferta1_resuelta"):
		_oferta_diablo()


var _arena_usada := false  ## la puerta del Capataz solo se dispara (y suena) una vez


func _al_entrar_arena(cuerpo: Node2D) -> void:
	if _arena_usada:
		return
	if cuerpo == jugador and Juego.jugador_puede_moverse() and not Estado.flag("piedra_marcada"):
		_arena_usada = true
		_arena_capataz()


func _entrada() -> void:
	Juego.en_cinematica = true
	await Juego.ambiente.capitulo("II · La cantera", "Medianoche · bajo los cimientos de San Francisco")
	await Juego.decir([
		["", "Medianoche. La cantera bajo los cimientos de San Francisco. Huele a azufre y a tierra mojada."],
		["Cantuña", "Supaykuna… (demonios) cargando rumikuna, piedra tras piedra. Mi atrio… lo están levantando ellos."],
		["", "Puedes pelear o pasar escondido. Mantén SHIFT para caminar en sigilo: así te ven menos."],
		["", "Recuerda: J orar · K farol · L agua bendita · ESPACIO rodar. Cuando el suelo se marque en rojo, ¡sal de ahí!"],
	])
	Juego.en_cinematica = false


func _on_obrero(_id: String) -> void:
	if Estado.flag("obrero_resuelto"):
		if Estado.flag("obrero_ayudado"):
			await Juego.decir([["Obrero", "Recuerda: el de la capa negra le teme a su propia palabra."]])
		return
	await Juego.decir([["Obrero", "¡Yanapaway, wawki! (¡Ayúdame, hermano!) Una piedra me aplastó la pierna… y ellos se ríen."]])
	var r := await Juego.preguntar("Cantuña", "¿Qué hago?", ["Ayudarlo", "Ignorarlo", "Pedirle al diablo (−10 Alma)"])
	match r:
		0:
			await Juego.decir([
				["", "Empujas la piedra con todas tus fuerzas. El obrero queda libre."],
				["Obrero", "Yupaychani, wawki. (Gracias, hermano.) Te digo algo que oí aquí abajo: el de la capa negra le teme a su propia palabra."],
				["", "Pista guardada en el Contrato."],
			])
			Estado.poner_flag("obrero_ayudado")
			Estado.clausulas.append(Datos.PISTA_OBRERO)
		1:
			await Juego.decir([["Cantuña", "Perdóname, hermano. Si me detengo, no llego al amanecer."]])
		2:
			Estado.alma -= 10
			Estado.poner_flag("obrero_diablo")
			await Juego.decir([
				["Diablo", "Un favor pequeño… pero favor al fin."],
				["", "La piedra se levanta sola. El obrero huye sin mirarte. (−10 Alma)"],
			])
			if Juego.revisar_final():
				return
	Estado.poner_flag("obrero_resuelto")
	if r != 1:
		_liberar_obrero_visual()
	# Susto: las antorchas se apagan y algo te mira desde la oscuridad
	if not Estado.flag("susto_cantera"):
		Estado.poner_flag("susto_cantera")
		await get_tree().create_timer(2.5, false).timeout
		await Juego.ambiente.apagon()


func _liberar_obrero_visual() -> void:
	if $Obrero.has_node("PiedraEncima"):
		$Obrero/PiedraEncima.queue_free()


func _oferta_diablo() -> void:
	Juego.en_cinematica = true
	await Juego.decir([
		["Diablo", "Cantuña… ¿paseando por mi obra? Más adelante te espera mi Capataz."],
		["Diablo", "Es grande, es cruel y odia a los ladrones. Sería una pena que te rompiera antes de tiempo."],
	])
	var r := await Juego.preguntar("Diablo", "Puedo ordenarle que se aparte. ¿Quieres?", ["Rechazar", "Aceptar (−30 Alma, +20 Sospecha)"])
	Estado.poner_flag("oferta1_resuelta")
	if r == 1:
		Estado.alma -= 30
		Estado.sospecha += 20
		Estado.poner_flag("capataz_saltado")
		await Juego.decir([["Diablo", "Hecho. Aunque me pregunto… ¿para qué tanta prisa, si ya vendiste tu alma?"]])
		if Juego.revisar_final():
			return
	else:
		await Juego.decir([["Cantuña", "Me las arreglaré solo, supay. (demonio)"]])
	Juego.en_cinematica = false


func _arena_capataz() -> void:
	guardar_checkpoint($AntesArena.global_position)
	if not Estado.flag("capataz_saltado"):
		_pelea_capataz()
		return

	Juego.en_cinematica = true
	await Juego.decir([
		["Capataz", "Grrr… El amo dice que te deje pasar."],
		["", "El Capataz afloja la cuerda y Cantuña recoge la piedra marcada."],
	])
	Sonido.tocar("piedra")
	Estado.poner_flag("piedra_marcada")
	$Piedras.queue_free()
	var t := create_tween()
	t.tween_property($Capataz, "modulate:a", 0.0, 0.65)
	t.tween_callback($Capataz.queue_free)
	Juego.en_cinematica = false


# ======================================================================
# JEFE · El Capataz (tiempo real)
# ======================================================================

func _pelea_capataz() -> void:
	Juego.en_cinematica = true
	Sonido.ambiente("batalla")
	# Cerramos la entrada de la arena
	_barrera = StaticBody2D.new()
	var forma := RectangleShape2D.new()
	forma.size = Vector2(72, 8)
	var col := CollisionShape2D.new()
	col.shape = forma
	_barrera.add_child(col)
	_barrera.position = Vector2(512, 560)
	_barrera.add_child(Rejas.new())
	add_child.call_deferred(_barrera)
	Sonido.tocar("piedra", 0.6)
	Efectos.sacudir(self, 3.0, 0.3)
	# Nada interrumpe la pelea: la escalera se bloquea y los demás demonios se van
	$Escalera.set_deferred("monitoring", false)
	for c in get_tree().get_nodes_in_group("cargadores"):
		if is_instance_valid(c) and c.global_position.distance_to(Vector2(512, 600)) < 150:
			c.position = c._inicio
			c.modo = 0  # PATRULLA
	if is_instance_valid(get_node_or_null("VigiaCantera")) and $VigiaCantera.hostil:
		$VigiaCantera.dejar_de_perseguir()
	await Juego.decir([
		["Capataz", "¿Un humano en MI cantera? Esa piedra marcada va al atrio del amo… y tú, al hoyo."],
		["Capataz", "¡Te voy a moler como a maíz en batán!"],
		["", "Es de piedra: orar no le hará nada. Mira las piedras que cuelgan sobre la arena…"],
		["", "Atráelo bajo una sombra, atúrdelo con el farol (K) o haz que se estrelle al embestir, y corta la cuerda con E."],
	])
	capataz = preload("res://scripts/combate/capataz.gd").new()
	capataz.name = "CapatazJefe"
	capataz.position = $Capataz.position + Vector2(0, 6)
	add_child(capataz)
	for i in [1, 2, 3]:
		capataz.agregar_piedra(get_node("Piedras/Piedra%d" % i), get_node("Piedras/Cuerda%d" % i))
	$Capataz.queue_free()
	capataz.vencido.connect(_capataz_vencido)
	Juego.hud.combate.mostrar_jefe("El Capataz", 3, "PIEDRAS")
	Juego.en_cinematica = false


func _al_morir_jugador() -> void:
	if is_instance_valid(capataz) and not capataz.muerto:
		# Perder contra el jefe: el diablo te revive y la arena se reinicia
		Juego.hud.combate.ocultar_jefe()
		await revivir_en_mapa()
		if Juego.final_tipo == "":
			Juego.cambiar_escena(Juego.escena_actual)
		return
	await super._al_morir_jugador()


func _capataz_vencido() -> void:
	Juego.en_cinematica = true
	Juego.hud.combate.ocultar_jefe()
	await Juego.decir([
		["", "¡El Capataz cae aplastado y se deshace en humo!"],
		["", "Entre los escombros brilla la piedra marcada. Cantuña la recoge."],
		["Capataz", "El amo… lo sabrá… (+10 Sospecha)"],
	])
	Estado.sospecha += 10
	Estado.poner_flag("piedra_marcada")
	Sonido.tocar("piedra")
	Sonido.ambiente(ambiente)
	if is_instance_valid(_barrera):
		_barrera.queue_free()
	$Escalera.set_deferred("monitoring", true)
	Juego.en_cinematica = false
	if Juego.revisar_final():
		return
	await Juego.decir([["Cantuña", "La tengo. Pesa como un pecado. Ahora, a las criptas: la escalera del fondo."]])


## Rejas de hierro que cierran la arena del Capataz.
## Las rejas que cierran la arena: arte del equipo ("Barras puerta capataz").
class Rejas extends Sprite2D:
	func _ready() -> void:
		texture = preload("res://resources/Export/Extras/barras_capataz.png")
		offset = Vector2(0, -8)
		# se repite (sin estirar los píxeles) hasta cubrir todo el paso de 72 px
		texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		region_enabled = true
		region_rect = Rect2(-6, 0, 72, texture.get_height())
		material = Efectos.sin_sombra()
		z_index = 2
		# Caen de golpe desde arriba
		position.y = -24
		modulate.a = 0.0
		var t := create_tween().set_parallel()
		t.tween_property(self, "position:y", 0.0, 0.18).set_ease(Tween.EASE_IN)
		t.tween_property(self, "modulate:a", 1.0, 0.1)
