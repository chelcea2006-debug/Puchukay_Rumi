extends Node2D
## JEFE FINAL · Lucifer (nivel 4, el atrio al amanecer).
## A Lucifer no se le gana a golpes: hay que AGUANTAR 8 CAMPANADAS hasta que salga el sol.
## Ataques (siempre con aviso):
##   - Fuego: bolas de fuego. Las columnas te protegen.
##   - Susurro: marcas azules en el suelo. Si te alcanzan, pierdes ALMA.
##   - Mirada: un cono rojo que barre el atrio. Si te ve (sin columna en medio), sube la SOSPECHA.
## Páginas del contrato brillan en el suelo: al recogerlas, Cantuña cita la cláusula
## y Lucifer se tambalea unos segundos (no ataca).

signal amanecio

var datos: Dictionary = Datos.ENEMIGOS.lucifer
var campanada := 0
var _t_campanada := 0.0
var _espera := 2.5
var _tambaleo := 0.0
var _activo := false
var _mirada_activa := false
var _mirada_dir := Vector2.DOWN
var _mirada_giro := 0.0
var _mirada_t := 0.0
var _mirada_golpeo := false
var _cono := PackedVector2Array()
var _paginas_pendientes: Array = []
var _burla := 0.0
var puntos: Array[Vector2] = []   ## Lugares a los que se teletransporta (los da el nivel)
var suelo_libre: Array[Vector2] = []  ## Baldosas libres para poner páginas

@onready var animacion := AnimatedSprite2D.new()


func _ready() -> void:
	Escenario.oclusor_de_pies(self, 14.0, 0.0)
	add_to_group("enemigos")
	material = Efectos.sin_sombra()
	z_index = 3
	animacion.sprite_frames = crear_frames()
	animacion.set_script(preload("res://scripts/objetos/animacion_enemigo.gd"))
	animacion.mira_izquierda = true
	animacion.scale = Vector2(0.85, 0.85)
	animacion.position = Vector2(0, -16)
	animacion.material = Efectos.sin_sombra()
	add_child(animacion)
	animacion.play("idle")
	_paginas_pendientes = Estado.clausulas.duplicate()


## Animaciones del diablo elegante (arte del equipo: Diablo_idle y Diablo_camina).
## Las usa también el diablo que patrulla el atrio (vigia.gd con estilo "diablo").
static func crear_frames() -> SpriteFrames:
	var f := SpriteFrames.new()
	var idle: Texture2D = preload("res://resources/Export/Personajes/Diablo_idle.png")
	var camina: Texture2D = preload("res://resources/Export/Personajes/Diablo_camina.png")
	for anim in ["idle", "down", "up"]:
		if not f.has_animation(anim):
			f.add_animation(anim)
		f.set_animation_speed(anim, 3.0)
		for i in 2:
			var a := AtlasTexture.new()
			a.atlas = idle
			a.region = Rect2(i * 45, 0, 45, 45)
			f.add_frame(anim, a)
	f.add_animation("right")
	f.set_animation_speed("right", 6.0)
	for i in 3:
		var a := AtlasTexture.new()
		a.atlas = camina
		a.region = Rect2(i * 44, 0, 44, 44)
		f.add_frame("right", a)
	return f


func empezar() -> void:
	_activo = true
	campanada = 0
	_t_campanada = 0.0
	Juego.hud.combate.mostrar_jefe("El Diablo", datos.campanadas, "CAMPANADAS", Color(1, 0.8, 0.3))
	Juego.hud.combate.actualizar_jefe(0)
	Juego.hud.combate.avisar("¡Aguanta %d campanadas hasta el amanecer! Escóndete tras las columnas." % datos.campanadas, 4.0)


## Las habilidades de Cantuña lo tocan, pero no le hacen daño.
func recibir_golpe(_dano: int, _desde: Vector2, tipo_golpe: String) -> void:
	match tipo_golpe:
		"farol":
			_mirada_activa = false
			_espera = maxf(_espera, 1.5)
			_decir("¡Aaargh! ¡Esa luz!")
		"agua":
			_tambalear(1.5, "¡Agua bendita! ¡Maldito!")
		_:
			if _burla <= 0:
				_burla = 3.0
				_decir("¿Me rezas… A MÍ?")


func _physics_process(delta: float) -> void:
	_burla = maxf(_burla - delta, 0.0)
	queue_redraw()
	if not _activo or not Juego.jugador_puede_moverse():
		return
	var j := get_tree().get_first_node_in_group("jugador") as Node2D
	animacion.orientar(Vector2.ZERO)
	Sonido.pedir_tension(0.45 + campanada * 0.08)

	# El reloj de las campanadas
	_t_campanada += delta
	if _t_campanada >= datos.segundos_por_campanada:
		_t_campanada = 0.0
		_sonar_campanada()
		if not _activo:
			return
	Juego.hud.combate.actualizar_jefe(campanada + _t_campanada / datos.segundos_por_campanada)

	if _mirada_activa:
		_actualizar_mirada(delta, j)
	if _tambaleo > 0:
		_tambaleo -= delta
		animacion.position.x = sin(Time.get_ticks_msec() / 25.0) * 1.5
		return
	animacion.position.x = 0
	_espera -= delta
	if _espera <= 0:
		_elegir_ataque(j)


func _elegir_ataque(j: Node2D) -> void:
	var fase := campanada  # 0..7, más difícil cada campanada
	var opciones := ["fuego", "susurro"]
	if not _mirada_activa:
		opciones.append("mirada")
	if fase >= 2:
		opciones.append("anillo")
	if fase >= 3:
		opciones.append("garra")
		opciones.append("garra")
	var elegido: String = opciones.pick_random()
	_atacar(elegido, j, fase)
	# Desde la 4.ª campanada encadena dos ataques a la vez
	if fase >= 4 and randf() < 0.25 + (fase - 4) * 0.12:
		while opciones.has(elegido):
			opciones.erase(elegido)
		_atacar(opciones.pick_random(), j, fase)
	_espera = maxf(2.1 - fase * 0.2, 0.75)


func _atacar(cual: String, j: Node2D, fase: int) -> void:
	match cual:
		"fuego":
			_fuego(j, 3 + fase / 2)
		"anillo":
			_anillo(10 + fase * 2)
		"susurro":
			_susurro(j, 1 + fase / 2)
		"mirada":
			_empezar_mirada(j)
		"garra":
			_garra(j)


## Desaparece en humo y sale a tu lado: zarpazo con aviso corto. ¡Rueda!
func _garra(j: Node2D) -> void:
	_decir_breve("…¿Dónde está?")
	Efectos.humo(self, global_position, Color(0.4, 0.02, 0.05, 0.9), 10)
	animacion.visible = false
	await get_tree().create_timer(0.35, false).timeout
	if not _activo or not is_instance_valid(j):
		animacion.visible = true
		return
	var lado := Vector2.RIGHT.rotated(randf() * TAU) * 30.0
	global_position = j.global_position + lado
	animacion.visible = true
	Efectos.humo(self, global_position, Color(0.4, 0.02, 0.05, 0.9), 10)
	Sonido.tocar("descubierto")
	var marca := Telegrafo.crear("circulo", {"radio": 34.0, "aviso": maxf(0.85 - campanada * 0.04, 0.6), "dano": datos.garra_dano, "color": Color(1, 0.15, 0.1)})
	marca.position = j.global_position
	get_parent().add_child(marca)
	_decir("¡AQUÍ ESTOY!")
	await get_tree().create_timer(1.2, false).timeout
	if _activo and puntos.size() > 0:  # vuelve a su sitio
		Efectos.humo(self, global_position, Color(0.4, 0.02, 0.05, 0.9), 8)
		global_position = puntos[campanada % puntos.size()]


func _fuego(j: Node2D, cantidad: int) -> void:
	_decir_breve("Sus manos se encienden…")
	await get_tree().create_timer(0.45, false).timeout
	for i in cantidad:
		if not _activo or _tambaleo > 0:
			return
		var origen := global_position + Vector2(0, -16)
		# apunta adonde VAS a estar, no adonde estás
		var adelanto: Vector2 = j.velocity * 0.35 if "velocity" in j else Vector2.ZERO
		var dir := (j.global_position + adelanto - origen).normalized().rotated(randf_range(-0.1, 0.1))
		var p := Proyectil.fuego(origen, dir, 105.0 + campanada * 10.0, datos.fuego_dano)
		get_parent().add_child(p)
		Sonido.tocar("golpe", 0.7)
		await get_tree().create_timer(0.22, false).timeout


func _anillo(cantidad: int) -> void:
	_decir_breve("¡ARDE!")
	await get_tree().create_timer(0.6, false).timeout
	if not _activo or _tambaleo > 0:
		return
	var desfase := randf() * TAU
	for i in cantidad:
		var dir := Vector2.RIGHT.rotated(desfase + TAU * i / cantidad)
		var p := Proyectil.fuego(global_position + Vector2(0, -12), dir, 70.0, datos.fuego_dano)
		get_parent().add_child(p)
	Sonido.tocar("trueno", 1.5)


func _susurro(j: Node2D, cantidad: int) -> void:
	_decir_breve("Se inclina hacia tu oído…")
	Sonido.tocar("susurro")
	for i in cantidad:
		var donde := j.global_position + (Vector2.ZERO if i == 0 else Vector2(randf_range(-36, 36), randf_range(-24, 24)))
		var marca := Telegrafo.crear("circulo", {"radio": 20.0, "aviso": 1.0, "dano": 0, "alma": datos.susurro_alma, "color": Color(0.35, 0.45, 1.0)})
		marca.position = donde
		get_parent().add_child(marca)


# ---------------- La mirada (cono que barre) ----------------

func _empezar_mirada(j: Node2D) -> void:
	_decir_breve("Sus ojos buscan dentro de ti…")
	var hacia := (j.global_position - global_position).normalized()
	_mirada_giro = 1.0 if randf() < 0.5 else -1.0
	_mirada_dir = hacia.rotated(-_mirada_giro * deg_to_rad(70))
	_mirada_t = 0.0
	_mirada_golpeo = false
	_mirada_activa = true


func _actualizar_mirada(delta: float, j: Node2D) -> void:
	_mirada_t += delta
	var duracion := maxf(2.4 - campanada * 0.12, 1.6)
	if _mirada_t < 0.6:  # aviso: el cono aparece quieto un momento
		_calcular_cono()
		return
	_mirada_dir = _mirada_dir.rotated(_mirada_giro * deg_to_rad(140) / (duracion - 0.6) * delta)
	_calcular_cono()
	if not _mirada_golpeo and _ve(j.global_position):
		_mirada_golpeo = true
		j.recibir_golpe(0, global_position, {"sospecha": datos.mirada_sospecha})
		_decir("¡TE VEO, CANTUÑA!")
	if _mirada_t >= duracion:
		_mirada_activa = false


func _ve(punto: Vector2) -> bool:
	var dif := punto - global_position
	if dif.length() > 190.0 or absf(_mirada_dir.angle_to(dif)) > deg_to_rad(16):
		return false
	var q := PhysicsRayQueryParameters2D.create(global_position, punto, 1)
	var j := get_tree().get_first_node_in_group("jugador") as CollisionObject2D
	if j:
		q.exclude = [j.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _calcular_cono() -> void:
	_cono = PackedVector2Array([Vector2.ZERO])
	var espacio := get_world_2d().direct_space_state
	for i in 11:
		var a := deg_to_rad(-16 + 32.0 * i / 10.0)
		var fin := global_position + _mirada_dir.rotated(a) * 190.0
		var q := PhysicsRayQueryParameters2D.create(global_position, fin, 1)
		var j := get_tree().get_first_node_in_group("jugador") as CollisionObject2D
		if j:
			q.exclude = [j.get_rid()]
		var c := espacio.intersect_ray(q)
		_cono.append((c.position if not c.is_empty() else fin) - global_position)


# ---------------- Campanadas, páginas y amanecer ----------------

func _sonar_campanada() -> void:
	campanada += 1
	Sonido.tocar("campana")
	Efectos.sacudir(self, 2.0, 0.3)
	Juego.hud.combate.avisar("¡DONG! Campanada %d de %d" % [campanada, datos.campanadas], 2.0)
	if campanada >= datos.campanadas:
		_activo = false
		_mirada_activa = false
		Juego.hud.combate.ocultar_jefe()
		amanecio.emit()
		return
	# Lucifer se mueve a otro lugar y suelta una frase
	if puntos.size() > 0:
		var destino: Vector2 = puntos[campanada % puntos.size()]
		Efectos.humo(self, global_position, Color(0.4, 0.02, 0.05, 0.9), 12)
		global_position = destino
		Efectos.humo(self, global_position, Color(0.4, 0.02, 0.05, 0.9), 12)
	var frase: Dictionary = Datos.FRASES_LUCIFER[(campanada - 1) % Datos.FRASES_LUCIFER.size()]
	_decir(frase.frase)
	_soltar_pagina()


func _soltar_pagina() -> void:
	if _paginas_pendientes.is_empty() or suelo_libre.is_empty():
		return
	var j := get_tree().get_first_node_in_group("jugador") as Node2D
	var opciones := suelo_libre.filter(func(p): return p.distance_to(j.global_position) > 50 and p.distance_to(j.global_position) < 150)
	if opciones.is_empty():
		opciones = suelo_libre
	var clausula: String = _paginas_pendientes.pop_front()
	var pg := preload("res://scripts/combate/recogible.gd").new()
	pg.tipo = "pagina"
	pg.position = opciones.pick_random()
	get_parent().add_child(pg)
	pg.recogido.connect(_citar.bind(clausula))
	Juego.hud.combate.avisar("¡Una página del contrato brilla en el suelo! Recógela.", 2.5)


func _citar(clausula: String) -> void:
	Sonido.tocar("pagina")
	var j := get_tree().get_first_node_in_group("jugador") as Node2D
	Efectos.texto(self, j.global_position + Vector2(0, -26), "«%s»" % clausula, Color(1, 0.9, 0.6), 9)
	Estado.sospecha -= 10
	var segundos := 5.0 if clausula == Datos.PISTA_OBRERO else 3.5
	_tambalear(segundos, "…¡Mi propia palabra!" if clausula == Datos.PISTA_OBRERO else "¡NO! ¡Eso dice el contrato…!")


func _tambalear(segundos: float, texto: String) -> void:
	_tambaleo = maxf(_tambaleo, segundos)
	_mirada_activa = false
	_decir(texto)


func _decir(texto: String) -> void:
	Efectos.texto(self, global_position + Vector2(0, -40), texto, Color(1, 0.55, 0.45), 9)


func _decir_breve(texto: String) -> void:
	Juego.hud.combate.avisar(texto, 1.2)


func _draw() -> void:
	if _mirada_activa and _cono.size() >= 3:
		var a := 0.12 if _mirada_t < 0.6 else 0.3
		draw_colored_polygon(_cono, Color(1, 0.1, 0.05, a))
	if _tambaleo > 0:
		draw_string(preload("res://resources/derivados/Minecraft_pixel_1px_spacing_es.res"), Vector2(-10, -44), "@#!", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 0.9, 0.3))
