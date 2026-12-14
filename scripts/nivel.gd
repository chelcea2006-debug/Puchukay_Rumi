extends Node2D
## Base de todos los niveles del mapa. Cada nivel extiende este script.
## Requiere un hijo "Jugador" (escenas/player.tscn) y un Marker2D "Inicio".

var muestra_hud := true

@export var limites := Rect2(0, 0, 320, 180)  ## Límites de la cámara
@export var oscuro := false                    ## Enciende la luz alrededor de Cantuña
@export var ambiente := "cueva"                 ## Sonido de fondo (ver sonido.gd)

@onready var jugador: CharacterBody2D = $Jugador
const MARGEN_CAMARA := 32.0  ## 2 baldosas

func _ready() -> void:
	# 2 baldosas de margen: las paredes no quedan pegadas al borde de la cámara
	jugador.poner_limites_camara(limites.grow(MARGEN_CAMARA))
	jugador.luz.enabled = oscuro
	var retorno: Variant = Juego.consumir_posicion_retorno()
	if retorno is Vector2:
		jugador.global_position = retorno
	elif Estado.checkpoint.escena == Juego.escena_actual:
		jugador.global_position = Estado.checkpoint.pos
	elif has_node("Inicio"):
		jugador.global_position = $Inicio.global_position
	jugador.camara.reset_smoothing()
	Sonido.ambiente(ambiente)
	if Estado.nivel_alma() >= 1:
		add_child(preload("res://scripts/objetos/alucinaciones.gd").new())
	jugador.murio.connect(_al_morir_jugador)
	iniciar()
	# Y-sort, sombras, obstáculos e instrumentos (espera a que existan las colisiones del mapa)
	await get_tree().physics_frame
	if is_inside_tree():
		Escenario.preparar(self)


## Sobrescribe esto en cada nivel para su lógica propia.
func iniciar() -> void:
	pass


## Marca el punto donde Cantuña revive si el diablo lo levanta.
func guardar_checkpoint(pos: Vector2) -> void:
	Estado.checkpoint = {"escena": Juego.escena_actual, "pos": pos}


## Reinicia la sala: vuelve al último punto de control (o al inicio).
func volver_al_checkpoint() -> void:
	if Estado.checkpoint.escena == Juego.escena_actual:
		jugador.global_position = Estado.checkpoint.pos
	elif has_node("Inicio"):
		jugador.global_position = $Inicio.global_position
	jugador.velocity = Vector2.ZERO
	jugador.camara.reset_smoothing()


## Cantuña se quedó sin Vida en el mapa. Por defecto el diablo lo revive en el último altar.
## Los niveles con jefe lo sobrescriben (por ejemplo, para reiniciar la arena).
func _al_morir_jugador() -> void:
	await revivir_en_mapa()


## El diablo te revive en el mapa cuando Vida llega a 0. Devuelve true si el juego terminó.
func revivir_en_mapa() -> bool:
	Juego.en_cinematica = true
	await Juego.fade.oscurecer(0.5)
	volver_al_checkpoint()
	Estado.revivir()
	await Juego.decir(VozDiablo.al_revivir() + [["", "El diablo te revive. (−25 Alma)"]])
	await Juego.fade.aclarar(0.3)
	Juego.en_cinematica = false
	return Juego.revisar_final()


func crear_item(textura: Texture2D = preload("res://resources/arte/piedra.png")) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = textura
	return sprite


## Crea una zona invisible que llama a "accion" la primera vez que Cantuña entra.
func crear_zona(rect: Rect2, accion: Callable, una_vez := true) -> Area2D:
	var zona := Area2D.new()
	zona.collision_layer = 0
	zona.collision_mask = 1
	zona.position = rect.position
	var forma := RectangleShape2D.new()
	forma.size = rect.size
	var col := CollisionShape2D.new()
	col.shape = forma
	col.position = rect.size / 2.0
	zona.add_child(col)
	add_child(zona)
	zona.body_entered.connect(func(cuerpo):
		if cuerpo.is_in_group("jugador") and Juego.jugador_puede_moverse():
			if una_vez:
				zona.queue_free()
			accion.call()
	)
	return zona


# ---------------- Mapas en texto (niveles 3 y 4) ----------------
# Cada carácter es una baldosa de TAM×TAM. '#' = pared, 'o' = columna, '.' = piso.
# Cualquier otro carácter es piso y su posición se devuelve para colocar cosas.

const TAM := 16
const Pared := preload("res://scripts/objetos/pared.gd")

var grid: PackedStringArray = []  ## El mapa (lo usan también las pruebas automáticas)


## tema: {"arriba": Texture2D, "frente": Texture2D, "nicho": Texture2D (variante de frente),
##        "piso": Texture2D, "piso2": Texture2D (variante), "columna": Texture2D}
func construir_mapa(filas: PackedStringArray, color_pared: Color, color_piso: Color, color_columna := Color(0.5, 0.47, 0.42), tema := {}) -> Dictionary:
	grid = filas
	var marcas := {}
	# El suelo se dibuja en trozos de 8×8 baldosas: así cada luz solo vuelve a pintar
	# los trozos que toca (mucho más liviano en el navegador).
	var trozos := Node2D.new()
	trozos.name = "Suelo"
	trozos.z_index = -10
	add_child(trozos)
	move_child(trozos, 0)
	for cy in range(0, filas.size(), Suelo.TROZO):
		for cx in range(0, filas[0].length(), Suelo.TROZO):
			var suelo := Suelo.new()
			suelo.filas = filas
			suelo.desde = Vector2i(cx, cy)
			suelo.color = color_piso
			suelo.textura = tema.get("piso")
			suelo.textura2 = tema.get("piso2")
			trozos.add_child(suelo)
	var paredes := Node2D.new()
	paredes.name = "ParedesMapa"
	add_child(paredes)
	for y in filas.size():
		var fila := filas[y]
		var x := 0
		while x < fila.length():
			var ch := fila[x]
			if ch == "#":
				var inicio := x
				while x < fila.length() and fila[x] == "#":
					x += 1
				var abajo_libre := y + 1 < filas.size() and filas[y + 1].substr(inicio, 1) != "#"
				var p := Pared.new()
				p.position = Vector2(inicio * TAM, y * TAM)
				p.tamano = Vector2((x - inicio) * TAM, TAM)
				p.color = color_pared
				p.cara_frontal = 7.0 if abajo_libre else 0.0
				p.textura_arriba = tema.get("arriba")
				p.textura_frente = tema.get("frente")
				paredes.add_child(p)
				# nichos con calaveras en algunas paredes (decoración)
				if abajo_libre and tema.has("nicho"):
					for k in range(inicio, x):
						if (k * 7 + y * 3) % 9 == 0:
							var n := Sprite2D.new()
							n.texture = tema.nicho
							n.centered = false
							n.position = Vector2(k * TAM, y * TAM + TAM - 7.0)
							n.region_enabled = true
							n.region_rect = Rect2(0, 9, 16, 7)
							paredes.add_child(n)
				continue
			if ch == "o":
				var c := Pared.new()
				c.position = Vector2(x * TAM + 3, y * TAM + 6)
				c.tamano = Vector2(TAM - 6, TAM - 6)
				c.color = color_columna
				c.cara_frontal = 10.0
				if tema.has("columna"):
					c.dibujar = false
					var spr := Sprite2D.new()
					spr.texture = tema.columna
					spr.centered = false
					spr.position = Vector2(-3, -16 - 6)
					c.add_child(spr)
				paredes.add_child(c)
			elif ch != ".":
				if not marcas.has(ch):
					marcas[ch] = []
				marcas[ch].append(Vector2(x * TAM + TAM / 2.0, y * TAM + TAM / 2.0))
			x += 1
	limites = Rect2(0, 0, filas[0].length() * TAM, filas.size() * TAM)
	jugador.poner_limites_camara(limites)
	return marcas


## Decoración que no bloquea el paso. tipo: "retablo", "vela", "calaveras", "cruz".
func decorar(tipo: String, pos: Vector2) -> Node2D:
	var tex: Texture2D = load("res://resources/arte/%s.png" % tipo)
	var s := Sprite2D.new()
	s.texture = tex
	s.offset = Vector2(0, -tex.get_height() / 2.0)
	s.position = pos + Vector2(0, TAM / 2.0)
	add_child(s)
	if tipo == "vela" or tipo == "retablo":
		var luz := Vela.new()
		luz.position = Vector2(0, -10 if tipo == "vela" else -24)
		luz.energia = 0.8 if tipo == "vela" else 0.6
		s.add_child(luz)
	return s


## Luz de vela que titila.
class Vela extends PointLight2D:
	var energia := 0.8
	var _t := randf() * 10.0

	func _ready() -> void:
		var g := Gradient.new()
		g.colors = PackedColorArray([Color(1, 0.8, 0.45, 1), Color(1, 0.5, 0.2, 0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.width = 64
		tex.height = 64
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1, 0.5)
		texture = tex
		texture_scale = 1.6
		color = Color(1, 0.75, 0.45)

	var _revisar := randf() * 0.3

	func _process(delta: float) -> void:
		# Optimización: las velas lejos de Cantuña se apagan (no se ven y cuestan mucho dibujarlas)
		_revisar -= delta
		if _revisar <= 0:
			_revisar = 0.3
			var j := get_tree().get_first_node_in_group("jugador") as Node2D
			enabled = j == null or j.global_position.distance_squared_to(global_position) < 165.0 * 165.0
		if not enabled:
			return
		_t += delta * 9.0
		energy = energia * (0.85 + 0.1 * sin(_t) + 0.08 * sin(_t * 2.7))


class Suelo extends Node2D:
	const TROZO := 8
	var filas: PackedStringArray
	var desde := Vector2i.ZERO
	var color := Color(0.2, 0.2, 0.22)
	var textura: Texture2D
	var textura2: Texture2D

	func _draw() -> void:
		for y in range(desde.y, mini(desde.y + TROZO, filas.size())):
			for x in range(desde.x, mini(desde.x + TROZO, filas[y].length())):
				var r := Rect2(x * 16, y * 16, 16, 16)
				if textura:
					var t := textura2 if textura2 and (x * 13 + y * 7) % 11 == 0 else textura
					draw_texture_rect(t, r, false)
					continue
				var v := 0.04 * float((x * 7 + y * 13) % 5) / 4.0
				draw_rect(r, color.lightened(v))
				draw_rect(r, color.darkened(0.25), false, 1.0)
