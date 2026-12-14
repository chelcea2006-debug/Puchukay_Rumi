extends "res://scripts/nivel.gd"
## Nivel 1 · El taller (9 p. m.) · sin peligro.
## Orden: despertar > hablar con el fraile (carta) > mesa (puzzle de planos)
## > aparece el hombre elegante > firmar el pacto > salir por la puerta.

const Puzzle := preload("res://escenas/ui/puzzle_planos.tscn")
const DialogoDatos := preload("res://scripts/objetos/dialogo_datos.gd")

@onready var fraile: Node2D = $Fraile
@onready var hombre: Node2D = $HombreElegante
@onready var oscuridad: CanvasModulate = $Oscuridad


func iniciar() -> void:
	hombre.hide()
	$Mesa.interactuado.connect(_on_mesa)
	$Salida.interactuado.connect(_on_salida)
	$Fraile/Hablar.activo = false
	$Carta.visible = Estado.flag("carta")
	$Carta.activo = $Carta.visible
	if Estado.flag("carta") or Estado.flag("pacto_firmado"):
		fraile.queue_free()
		jugador.position = $AlLevantarse.position
		if Estado.flag("pacto_firmado"):
			oscuridad.color = Color(0.55, 0.5, 0.6)
		return
	_despertar()


func _despertar() -> void:
	$Despertar.mostrar_durmiendo()  # ya está en la cama desde que se ve el taller
	Juego.en_cinematica = true
	jugador.hide()
	jugador.set_physics_process(false)
	await Juego.ambiente.capitulo("I · El taller", "Quito, 1574 · nueve de la noche")
	await $Despertar.reproducir()
	jugador.position = $AlLevantarse.position
	jugador.set_physics_process(true)
	jugador.show()
	jugador.update_facing_direction(Vector2.RIGHT)
	await $Puerta.abrir()
	fraile.show()
	await _caminar_fraile($Recibidor.position, $LugarDelFraile.position)
	await $Puerta.cerrar()

	await Juego.decir([
		["Cantuña", "Achachay… (¡qué frío!) Me quedé dormido sobre la mesa. Y los planos del atrio, sin terminar."],
		["", "Muévete con las FLECHAS o WASD. Interactúa con E, ENTER o Z. ESC = pausa y controles."],
		["Fraile", "Ave María Purísima, Cantuña. Traigo un mensaje del convento… y no es bueno."],
	])
	var entrada := DialogoDatos.variante($Fraile/Hablar.dialogo_archivo)
	await Juego.decir(entrada.get("lineas", []))
	Estado.poner_flag("carta")
	$Carta.show()
	$Carta.activo = true

	await $Puerta.abrir()
	await _caminar_fraile($Recibidor.position, $Umbral.position)
	fraile.queue_free()
	await $Puerta.cerrar()
	Juego.en_cinematica = false


func _caminar_fraile(paso: Vector2, destino: Vector2) -> void:
	var animacion: AnimatedSprite2D = $Fraile/Animacion
	animacion.play(&"caminar")
	var caminar := create_tween()
	caminar.tween_property(fraile, "position", paso, 0.36)
	caminar.tween_property(fraile, "position", destino, 0.42)
	await caminar.finished
	animacion.play(&"idle")


func _on_salida(_id: String) -> void:
	if _buscando:
		await Juego.decir([["Cantuña", "¡No pienso abrir esa puerta! Algo está tocando del otro lado…"]])
		return
	if not Estado.flag("pacto_firmado"):
		await Juego.decir([["Cantuña", "Todavía no. Sin los planos en orden no tengo nada que llevarles a los frailes."]])
		return
	Juego.en_cinematica = true
	await $Puerta.abrir()
	jugador.set_physics_process(false)
	jugador.update_facing_direction(Vector2.UP)
	jugador.update_animation(Vector2.UP)
	var salir := create_tween()
	salir.tween_property(jugador, "position", $Recibidor.position, 0.25)
	salir.tween_property(jugador, "position", $Umbral.position, 0.27)
	await salir.finished
	jugador.hide()
	await $Puerta.cerrar()
	await Juego.cambiar_escena(Datos.NIVEL_2)


func _on_mesa(_id: String) -> void:
	if Estado.flag("pacto_firmado"):
		await Juego.decir([["Cantuña", "Toda piedra… ¿y si falta una?"]])
		return
	if not Estado.flag("carta"):
		await Juego.decir([["Cantuña", "Los planos del atrio, hechos pedazos… Primero veré qué quiere el fraile."]])
		return
	Juego.en_cinematica = true
	var puzzle := Puzzle.instantiate()
	Juego.contenedor.get_parent().add_child(puzzle)  # dentro de la pantalla, encima del nivel
	await puzzle.resuelto
	await Juego.decir([["Cantuña", "Ya están en orden… Cientos de piedras sin colocar. Ni con cien mitayos lo termino antes del alba."]])
	await _pacto()
	Juego.en_cinematica = false


func _pacto() -> void:
	# Las velas se apagan
	var t := create_tween()
	t.tween_property(oscuridad, "color", Color(0.12, 0.08, 0.12), 1.2)
	await t.finished
	jugador.luz.enabled = true
	hombre.visible = true
	hombre.modulate.a = 0.0
	var t2 := create_tween()
	t2.tween_property(hombre, "modulate:a", 1.0, 1.0)
	await t2.finished
	await Juego.decir([
		["Cantuña", "¿Pitak kanki? (¿Quién eres?) ¿Cómo entraste? La puerta tenía tranca."],
		["Hombre elegante", "Alguien que escucha a los hombres desesperados, Cantuña. Y tú gritas muy fuerte."],
		["Hombre elegante", "Mis obreros no comen, no duermen, no se cansan. Antes del primer rayo de sol, tu atrio estará terminado."],
		["Hombre elegante", "A cambio te pido una cosita nomás… tu alma."],
	])
	while true:
		var r := await Juego.preguntar("Hombre elegante", "Firma aquí, con tu nombre. TODA piedra estará en su lugar.", ["Firmar", "Negarme"])
		if r == 0:
			break
		await Juego.decir([
			["Cantuña", "No… tiene que haber otra forma. Taita Dios, ayúdame."],
			["Hombre elegante", "Dios no vino esta noche, Cantuña. Vine yo. ¿Prefieres la cárcel?"],
		])
	await Juego.fade.destello(Color(0.8, 0.1, 0.1), 2)
	await Juego.decir([
		["Hombre elegante", "TODA piedra estará en su lugar al amanecer. Tienes mi palabra… y yo tengo tu firma."],
		["", "El hombre se deshace en humo negro. Huele a azufre."],
	])
	var t3 := create_tween()
	t3.tween_property(hombre, "modulate:a", 0.0, 0.5)
	await t3.finished
	hombre.visible = false
	Estado.clausulas.append(Datos.CLAUSULA_TODA_PIEDRA)
	Estado.poner_flag("pacto_firmado")
	await _apagon()
	var t4 := create_tween()
	t4.tween_property(oscuridad, "color", Color(0.55, 0.5, 0.6), 1.0)
	await Juego.decir([
		["Cantuña", "Ñuka shunku… (mi corazón) late como bombo de fiesta. ¿Qué hice?"],
		["Cantuña", "Espera… «TODA piedra». Eso dijo él mismo."],
		["Cantuña", "Si una sola piedra falta cuando salga el sol, el trato no se cumple. ¡Esa es mi salida!"],
		["Cantuña", "Tengo que bajar a la cantera, bajo los cimientos de San Francisco… y robarles una piedra."],
		["", "Sal por la puerta junto al reloj."],
	])


# ---------------- APAGÓN ----------------
# Las velas mueren y los regalos del diablo quedan regados en la oscuridad.
# Hay que encontrarlos con la poca luz que queda mientras algo golpea la puerta.

var _faltan := 3
var _golpes := 0.0
var _buscando := false
var _luz_normal := 1.6


func _apagon() -> void:
	Sonido.tocar("trueno", 0.7)
	var t := create_tween()
	t.tween_property(oscuridad, "color", Color(0.02, 0.015, 0.03), 0.25)
	_luz_normal = jugador.luz.texture_scale
	jugador.luz.texture_scale = 0.7
	jugador.luz.energy = 0.8
	await t.finished
	await Juego.decir([
		["Cantuña", "¡Las velas! No veo nada…"],
		["", "Algo golpea la puerta. Una vez. Dos."],
		["Diablo", "Te dejé unos regalitos, Cantuña. Búscalos… antes de que entre lo que está tocando."],
		["", "Busca a tientas en el taller: el FAROL, el ROSARIO y el AGUA BENDITA brillan apenas."],
	])
	_faltan = 3
	for d in [
		{"pos": Vector2(140, 122), "cual": "farol", "tex": preload("res://resources/Export/Ui/items/Farol.png")},
		{"pos": Vector2(226, 146), "cual": "rosario", "tex": preload("res://resources/Export/Ui/items/Rosario.png")},
		{"pos": Vector2(58, 150), "cual": "agua", "tex": preload("res://resources/Export/Ui/items/Agua bendita.png")},
	]:
		var it := preload("res://scripts/objetos/interactuable.gd").new()
		it.name = "Regalo_" + d.cual
		it.position = d.pos
		it.radio = 14
		it.pista = "Recoger"
		var spr := Sprite2D.new()
		var tex: Texture2D = d.tex
		spr.texture = tex
		var escala := 12.0 / maxf(tex.get_width(), tex.get_height())
		spr.scale = Vector2(escala, escala)
		var m := CanvasItemMaterial.new()
		m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		spr.material = m
		spr.modulate = Color(1, 1, 1, 0.55)
		it.add_child(spr)
		it.interactuado.connect(_recoger.bind(d.cual, it))
		add_child(it)
	_buscando = true
	_golpes = 2.5
	Juego.en_cinematica = false
	while _faltan > 0:
		await get_tree().process_frame
	_buscando = false
	Juego.en_cinematica = true
	await get_tree().create_timer(1.2, false).timeout  # silencio… y luego el susto
	await Juego.ambiente.susto("…Ya estás listo.")
	jugador.luz.texture_scale = _luz_normal
	jugador.luz.energy = 1.1


func _process(delta: float) -> void:
	if not _buscando or not Juego.jugador_puede_moverse():
		return
	Sonido.pedir_tension(0.35 + (3 - _faltan) * 0.2)
	_golpes -= delta
	if _golpes <= 0:
		# los golpes se aceleran con cada objeto que encuentras
		_golpes = randf_range(2.6, 4.0) - (3 - _faltan) * 0.8
		_tocar_puerta(1 + (3 - _faltan))


func _tocar_puerta(veces: int) -> void:
	for i in veces:
		Sonido.tocar("golpe", 0.55 + randf() * 0.1)
		Efectos.sacudir(self, 1.0 + (3 - _faltan), 0.15)
		await get_tree().create_timer(0.28, false).timeout


func _recoger(_id: String, cual: String, nodo: Node) -> void:
	nodo.queue_free()
	Sonido.tocar("seleccion")
	Estado.tiene_herramientas = true
	match cual:
		"farol":
			jugador.luz.texture_scale = _luz_normal * 0.8
			jugador.luz.energy = 1.0
			await Juego.decir([
				["", "Obtienes el FAROL (6 de aceite). Su luz te devuelve un pedazo del cuarto."],
				["", "K = FAROL: un destello que aturde a lo que te ataque (gasta aceite)."],
			])
		"rosario":
			await Juego.decir([
				["", "Obtienes el ROSARIO (1 carga). Está tibio, como si alguien lo acabara de rezar."],
				["", "J = ORAR: una oración en susurros que lanza un círculo de luz a tu alrededor. Tres seguidas, la última pega doble."],
			])
		"agua":
			await Juego.decir([
				["", "Obtienes el AGUA BENDITA (2 usos)."],
				["", "L = AGUA BENDITA: un frasco que explota. ESPACIO = RODAR: mientras ruedas nada te toca."],
				["", "Cuando algo va a atacar, el suelo se marca en ROJO. ¡Sal de la marca! · ESC = pausa y controles."],
			])
	match _faltan:
		3:
			await Juego.decir([["", "Los golpes en la puerta se hacen más fuertes."]])
		2:
			Sonido.tocar("susurro")
			await Juego.decir([["Voz detrás de la puerta", "Cantuñaaa… ábreme…"]])
	_faltan -= 1
