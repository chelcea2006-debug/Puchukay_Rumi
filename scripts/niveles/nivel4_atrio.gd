extends "res://scripts/nivel.gd"
## Nivel 4 · El atrio, en la superficie (amanecer).
## Parte A: el Diablo patrulla la plaza con su mirada roja.
##          Hay que acercarse al hueco sin ser visto y sacar la piedra falsa.
##          Oferta 3: "Dime dónde está la piedra" (aceptar = Condenación).
## Parte B: JEFE FINAL en tiempo real (scripts/combate/lucifer.gd): aguantar ocho campanadas.
## El mapa y sus encuentros se editan en nivel4_atrio.tscn.

const DANO_MIRADA := 40
const SOSPECHA_MIRADA := 15
const ENCUADRE_ATRIO := Vector2(0, -16)

@onready var diablo: Node2D = $Diablo
@onready var hueco: Area2D = $Hueco
@onready var piedra_falsa: Sprite2D = $Hueco/PiedraFalsa
var lucifer: Node2D
const CIELO_NOCHE := Color(0.5, 0.42, 0.6)
const CIELO_DIA := Color(1.0, 0.93, 0.82)
## Puntos donde el Diablo se planta durante la pelea final (el atrio es abierto).
const PUNTOS_JEFE := [Vector2(328, 28), Vector2(150, 58), Vector2(500, 58), Vector2(328, 128)]


func iniciar() -> void:
	hueco.interactuado.connect(_on_hueco)
	diablo.detectado.connect(_on_visto)
	if Estado.flag("rastro_falso"):
		diablo.alcance = 70.0  # el rastro falso lo distrae: mira menos lejos
	jugador.camara.offset = ENCUADRE_ATRIO
	if Estado.flag("piedra_falsa_retirada"):
		hueco.activo = true
		hueco.pista = "Enfrentar al Diablo"
	elif Estado.flag("piedra_falsa_colocada"):
		piedra_falsa.show()
		hueco.activo = true
	else:
		_entrada()


func _entrada() -> void:
	Juego.en_cinematica = true
	diablo.congelado = true
	jugador.camara.offset = Vector2(0, -108)
	Sonido.tocar("campana")
	await Juego.ambiente.capitulo("IV · El atrio", "Antes del primer rayo de sol")
	await Juego.decir([
		["", "Está por amanecer. Las campanas de San Francisco empiezan a sonar solas."],
		["Cantuña", "Inti ya casi sale… (el sol) Aguanta, Cantuña. Solo un poco más."],
		["", "El atrio está terminado… salvo por un hueco en el suelo."],
		["Diablo", "FALTA UNA. ¿DÓNDE ESTÁ, CANTUÑA?"],
	])
	await Juego.decir(VozDiablo.entrada_atrio())
	var encuadre := create_tween()
	encuadre.tween_property(jugador.camara, "offset", ENCUADRE_ATRIO, 0.85)
	Sonido.tocar("trueno")
	await Juego.fade.destello(Color(0.8, 0.1, 0.05), 2)
	piedra_falsa.visible = true
	var escala := piedra_falsa.scale
	piedra_falsa.scale = escala * 0.1
	var t := create_tween()
	t.tween_property(piedra_falsa, "scale", escala, 0.5)
	await t.finished
	await Juego.decir([
		["Diablo", "No importa. Traje otra. Cuando salga el sol, mi obra estará completa… y tú serás mío."],
		["Cantuña", "Una piedra falsa… Si se queda en el hueco, el pacto se cumple."],
		["", "Bordea la plaza o usa los muretes de los lados. Acércate al hueco cuando el Diablo mire en otra dirección."],
	])
	Estado.poner_flag("piedra_falsa_colocada")
	hueco.activo = true
	diablo.congelado = false
	Juego.en_cinematica = false


func _on_visto(_v: Node2D) -> void:
	Sonido.tocar("descubierto")
	Juego.en_cinematica = true
	await Juego.fade.destello(Color(1, 0.1, 0.05), 2)
	var r := Estado.danar(DANO_MIRADA)
	Estado.sospecha += SOSPECHA_MIRADA
	await Juego.decir([
		["Diablo", "¡TE VEO, CANTUÑA!"],
		["", "Su mirada te quema. (−%d Vida, +%d Sospecha)" % [DANO_MIRADA, SOSPECHA_MIRADA]],
	])
	if Juego.revisar_final():
		return
	if r == "revive":
		await revivir_en_mapa()
		return
	if r == "rosario":
		await Juego.decir([["", "¡El rosario se rompe y te salva!"]])
	await Juego.fade.oscurecer(0.3)
	volver_al_checkpoint()
	await Juego.fade.aclarar(0.3)
	Juego.en_cinematica = false


func _on_hueco(_id: String) -> void:
	if Estado.flag("piedra_falsa_retirada"):
		_enfrentar_diablo()
		return
	if not piedra_falsa.visible:
		return
	Juego.en_cinematica = true
	diablo.congelado = true
	Sonido.tocar("piedra")
	var t := create_tween()
	t.tween_property(piedra_falsa, "position", piedra_falsa.position + Vector2(0, 20), 0.4)
	t.parallel().tween_property(piedra_falsa, "modulate:a", 0.0, 0.4)
	await t.finished
	piedra_falsa.visible = false
	Estado.poner_flag("piedra_falsa_retirada")
	await Juego.decir([["", "Cantuña arranca la piedra falsa del hueco y la lanza lejos."]])
	await Juego.ambiente.susto()
	# Oferta 3: la última tentación
	await Juego.decir([["Diablo", "…Estás cansado, Cantuña. Tienes las manos rotas y el alma a medio vender."]])
	var r := await Juego.preguntar("Diablo", "Dime dónde escondiste la piedra y te dejo en paz…",
		["Nunca", "Decirle dónde está"])
	if r == 1:
		await Juego.decir([
			["Cantuña", "Está… en las criptas. Detrás de una calavera."],
			["Diablo", "Gracias, Cantuña. Siempre es más fácil cuando ustedes mismos lo dicen."],
		])
		Estado.sospecha = Estado.SOSPECHA_MAX
		Juego.en_cinematica = false
		Juego.revisar_final()
		return
	await Juego.decir([
		["Cantuña", "Nunca. Shuk rumi illanmi. (Falta una piedra.) Y así se quedará para siempre."],
		["Diablo", "Entonces… se acabaron los juegos."],
	])
	Juego.en_cinematica = false
	_enfrentar_diablo()



# ======================================================================
# JEFE FINAL · El Diablo (tiempo real)
# ======================================================================

func _enfrentar_diablo() -> void:
	if is_instance_valid(lucifer):
		return
	hueco.activo = false
	Juego.en_cinematica = true
	Sonido.ambiente("lucifer")
	Sonido.tocar("trueno")
	await Juego.fade.destello(Color(0.8, 0.1, 0.05), 2)
	if is_instance_valid(diablo):
		diablo.queue_free()
	lucifer = preload("res://scripts/combate/lucifer.gd").new()
	lucifer.position = PUNTOS_JEFE[0]
	lucifer.puntos.assign(PUNTOS_JEFE)
	lucifer.suelo_libre = _suelo_libre()
	add_child(lucifer)
	lucifer.amanecio.connect(_amanecer)
	await Juego.decir([
		["Diablo", "Ocho campanadas, Cantuña. Ocho. Y antes de la última, te arrastro conmigo."],
		["", "Al Diablo no se le vence a golpes. ¡Sobrevive hasta la octava campanada!"],
		["", "Los muretes te protegen del fuego y de su mirada. Recoge las páginas del contrato que aparezcan: lo harán tambalear."],
	])
	guardar_checkpoint(jugador.global_position)
	# La cámara se aleja para ver el atrio y a Lucifer
	# Se aleja la mitad que antes (de 2× a 1.7× en vez de 1.4×) para ver la arena sin perder detalle
	create_tween().tween_property(jugador.camara, "zoom", Vector2(1.7, 1.7), 1.0)
	Juego.en_cinematica = false
	lucifer.empezar()


## Baldosas del atrio donde puede caer un ataque (fuera de los muretes).
func _suelo_libre() -> Array[Vector2]:
	var libres: Array[Vector2] = []
	for y in range(20, 156, 16):
		for x in range(24, 620, 16):
			var p := Vector2(x, y)
			if (x < 90 or x > 550) and y > 74 and y < 112:
				continue
			libres.append(p)
	return libres


func _process(_delta: float) -> void:
	# El cielo se aclara con cada campanada
	if is_instance_valid(lucifer) and has_node("Oscuridad"):
		var k: float = clampf((lucifer.campanada + lucifer._t_campanada / Datos.ENEMIGOS.lucifer.segundos_por_campanada) / float(Datos.ENEMIGOS.lucifer.campanadas), 0, 1)
		$Oscuridad.color = CIELO_NOCHE.lerp(CIELO_DIA, k)


func _al_morir_jugador() -> void:
	if not is_instance_valid(lucifer):
		await super._al_morir_jugador()
		return
	# En la pelea final el diablo te levanta ahí mismo: te quiere entero al amanecer
	Juego.en_cinematica = true
	await Juego.decir([
		["Diablo", "Todavía no te mueras. Te quiero entero al amanecer, Cantuña."],
		["", "El Diablo te levanta del suelo. (−25 Alma)"],
	])
	Estado.revivir()
	jugador.invulnerable = 2.0
	Juego.en_cinematica = false
	Juego.revisar_final()


func _amanecer() -> void:
	Juego.en_cinematica = true
	Sonido.ambiente("amanecer")
	var luz := ColorRect.new()
	luz.color = Color(1, 0.85, 0.5, 0)
	luz.size = Vector2(4000, 4000)
	luz.position = Vector2(-1000, -1000)
	luz.z_index = 60
	luz.material = Efectos.sin_sombra()
	add_child(luz)
	var t := create_tween()
	t.tween_property(luz, "color:a", 0.55, 2.0)
	t.parallel().tween_property(lucifer, "position:y", lucifer.position.y + 40, 2.5)
	t.parallel().tween_property(lucifer, "modulate:a", 0.0, 2.5)
	await Juego.decir([["Diablo", "No… NO… ¡UN INDIO ME ENGAÑÓ CON MI PROPIO CONTRATO!"]])
	await Juego.decir([
		["Cantuña", "¡Inti llukshin! (¡Sale el sol!)"],
		["", "El primer rayo de sol toca las piedras del atrio. El Diablo se hunde en la tierra, aullando."],
		["", "El hueco de la piedra que falta queda vacío… para siempre."],
	])
	Juego.completar_amanecer()
