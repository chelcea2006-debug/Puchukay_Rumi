extends EnemigoBase
## JEFE · El Capataz (nivel 2, arena de la cantera).
## Es de piedra: orar casi no le hace nada. La única forma de vencerlo es
## TIRARLE ENCIMA las 3 piedras que cuelgan sobre la arena:
##   1. Atráelo hasta la sombra de una piedra colgante.
##   2. Atúrdelo con el farol (K) o haz que se estrelle contra la pared al embestir.
##   3. Párate junto a la sombra y presiona E para cortar la cuerda… ¡y aléjate!
## La tercera piedra es la piedra marcada.

signal vencido

const RADIO_SOMBRA := 18.0

var piedras: Array[Dictionary] = []   ## {"sprite", "cuerda", "sombra": Vector2, "colgada": bool}
var restantes := 3
var _espera := 1.0
var _cargando := false
var _vel_carga := Vector2.ZERO
var _recorrido_carga := 0.0
var _furia := 1.0
var _aviso_mostrado := 0.0
var sombras: Node2D


func _ready() -> void:
	tipo = "capataz"
	clave = "capataz"
	super._ready()
	restantes = datos.piedras
	vida_max = restantes
	vida = restantes
	var anim := AnimatedSprite2D.new()
	anim.name = "Animacion"
	# Arte del equipo (Personajes/Capataz.aseprite, 32×32): una sola imagen para todas las direcciones
	var frames := SpriteFrames.new()
	var tex := preload("res://resources/Export/Personajes/Capataz.png")
	for a in ["idle", "down", "up", "right"]:
		if not frames.has_animation(a):
			frames.add_animation(a)
		frames.add_frame(a, tex)
	anim.sprite_frames = frames
	anim.set_script(preload("res://scripts/objetos/animacion_enemigo.gd"))
	anim.position = Vector2(0, -15)
	add_child(anim)
	animacion = anim
	anim.play("idle")
	var forma := CircleShape2D.new()
	forma.radius = 8.0
	var col := CollisionShape2D.new()
	col.shape = forma
	add_child(col)
	sombras = Sombras.new()
	sombras.jefe = self
	get_parent().add_child.call_deferred(sombras)


## Registra una piedra colgante (la llama el nivel).
func agregar_piedra(sprite: Node2D, cuerda: Control) -> void:
	piedras.append({"sprite": sprite, "cuerda": cuerda, "sombra": sprite.position + Vector2(0, 22), "colgada": true, "y_original": sprite.position.y})


func recibir_golpe(dano: int, desde: Vector2, tipo_golpe: String) -> void:
	if muerto:
		return
	match tipo_golpe:
		"farol":
			aturdir(2.4)
			_cancelar_carga()
			_mostrar_barra = 0
		"agua":
			aturdir(1.6)
			_cancelar_carga()
		_:
			if Time.get_ticks_msec() / 1000.0 - _aviso_mostrado > 3.0:
				_aviso_mostrado = Time.get_ticks_msec() / 1000.0
				Efectos.texto(self, global_position + Vector2(0, -36), "¡Es de piedra!", Color(0.85, 0.8, 0.75), 9)
				Juego.hud.combate.avisar("Orar no le hace daño. Usa las piedras colgantes.", 2.5)
			Sonido.tocar("piedra", 1.6)
	_destello = 0.08


func _physics_process(delta: float) -> void:
	if muerto:
		return
	_revisar_corte()
	if _cargando:
		_cargar(delta)
		return
	if not procesar_base(delta) or not activo():
		return
	if is_instance_valid(ataque_actual):
		return
	_espera -= delta
	var j := jugador()
	var hacia := j.global_position - global_position
	var dist := hacia.length()
	if _espera > 0 or dist > 46:
		# camina hacia Cantuña
		velocity = hacia.normalized() * datos.velocidad * _furia
		move_and_slide()
		mirar(hacia)
		if _espera <= 0 and dist > 80 and randf() < 0.02:
			_embestir(hacia)
		return
	velocity = Vector2.ZERO
	if randf() < 0.55:
		_atacar("latigazo", hacia.normalized())
	else:
		_atacar("pisoton", Vector2.ZERO)


func _atacar(nombre: String, dir: Vector2) -> void:
	mirar(dir if dir != Vector2.ZERO else Vector2.DOWN)
	await preparar_ataque(nombre, dir)
	if muerto:
		return
	Efectos.sacudir(self, 2.0 if nombre == "pisoton" else 1.0, 0.15)
	_espera = randf_range(0.5, 0.9) / _furia


func _embestir(hacia: Vector2) -> void:
	var dir := hacia.normalized()
	mirar(dir)
	Efectos.texto(self, global_position + Vector2(0, -36), "¡GRRR!", Color(1, 0.4, 0.3), 9)
	await preparar_ataque("embestida", dir)
	if muerto or aturdido > 0:
		return
	# ahora sí, corre en línea recta
	_cargando = true
	_vel_carga = dir * 300.0
	_recorrido_carga = 0.0


func _cargar(delta: float) -> void:
	var choque := move_and_collide(_vel_carga * delta)
	_recorrido_carga += _vel_carga.length() * delta
	if choque:
		_cancelar_carga()
		Sonido.tocar("piedra")
		Efectos.sacudir(self, 4.0, 0.3)
		Efectos.texto(self, global_position + Vector2(0, -36), "¡Se estrella!", Color(1, 0.9, 0.4), 9)
		aturdir(2.0)
	elif _recorrido_carga >= 120.0:
		_cancelar_carga()
		_espera = 0.8


func _cancelar_carga() -> void:
	_cargando = false
	_vel_carga = Vector2.ZERO


# ---------------- Las piedras colgantes ----------------

func _piedra_cercana(pos: Vector2, radio: float) -> int:
	for i in piedras.size():
		if piedras[i].colgada and pos.distance_to(piedras[i].sombra) <= radio:
			return i
	return -1


## Cantuña presiona E junto a una sombra > corta la cuerda.
func _revisar_corte() -> void:
	if not Juego.jugador_puede_moverse():
		return
	var j := jugador()
	if j == null:
		return
	var i := _piedra_cercana(j.global_position, RADIO_SOMBRA + 10.0)
	sombras.piedra_marcada = i
	if i >= 0 and Input.is_action_just_pressed("aceptar"):
		_soltar_piedra(i)


func _soltar_piedra(i: int) -> void:
	var p: Dictionary = piedras[i]
	p.colgada = false
	Sonido.tocar("piedra", 1.3)
	p.cuerda.visible = false
	var marca := Telegrafo.crear("circulo", {"radio": RADIO_SOMBRA, "aviso": 0.55, "dano": 15})
	marca.position = p.sombra
	get_parent().add_child(marca)
	var t := create_tween()
	t.tween_property(p.sprite, "position:y", p.sombra.y - 4.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await marca.termino
	if not is_instance_valid(self) or muerto:
		return
	Efectos.sacudir(self, 4.0, 0.25)
	Efectos.humo(self, p.sombra, Color(0.45, 0.4, 0.35, 0.9), 10)
	if global_position.distance_to(p.sombra) <= RADIO_SOMBRA + 6.0:
		_impacto(p)
	else:
		Efectos.texto(self, p.sombra + Vector2(0, -10), "¡Falló!", Color(0.8, 0.8, 0.8), 9)
		Juego.hud.combate.avisar("Atráelo bajo la sombra y atúrdelo con el farol (K) antes de cortar.", 3.0)
		await get_tree().create_timer(4.0, false).timeout
		if is_instance_valid(self) and not muerto:
			_volver_a_colgar(p)


func _volver_a_colgar(p: Dictionary) -> void:
	Efectos.texto(self, p.sombra + Vector2(0, -24), "Los cargadores cuelgan otra piedra…", Color(0.8, 0.75, 0.7), 9)
	p.sprite.position.y = p.y_original
	p.cuerda.visible = true
	p.colgada = true


func _impacto(p: Dictionary) -> void:
	restantes -= 1
	vida = restantes
	_mostrar_barra = 0
	Juego.hud.combate.actualizar_jefe(restantes)
	Efectos.texto(self, global_position + Vector2(0, -40), "¡CRASH!", Color(1, 0.6, 0.3), 9)
	Efectos.camara_lenta(self, 0.25, 0.25)
	p.sprite.visible = false
	if restantes <= 0:
		_caer()
		return
	_furia += 0.18
	aturdir(1.6)


func _caer() -> void:
	muerto = true
	if is_instance_valid(ataque_actual):
		ataque_actual.cancelar()
	Sonido.tocar("victoria")
	var t := create_tween()
	t.tween_property(self, "modulate", Color(1, 0.3, 0.2, 0), 1.2)
	await t.finished
	sombras.queue_free()
	vencido.emit()


## Dibuja las sombras de las piedras en el suelo y el aviso "E Cortar".
class Sombras extends Node2D:
	var jefe: Node2D
	var piedra_marcada := -1
	var _t := 0.0

	func _ready() -> void:
		material = Efectos.sin_sombra()
		z_index = 1

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if not is_instance_valid(jefe):
			return
		var fuente := ThemeDB.fallback_font
		for i in jefe.piedras.size():
			var p: Dictionary = jefe.piedras[i]
			if not p.colgada:
				continue
			var dentro: bool = jefe.global_position.distance_to(p.sombra) <= jefe.RADIO_SOMBRA + 6.0
			var color := Color(0, 0, 0, 0.45)
			if dentro:
				color = Color(1, 0.85, 0.3, 0.35 + 0.2 * sin(_t * 10.0)) if jefe.aturdido > 0 else Color(1, 0.6, 0.2, 0.3)
			draw_set_transform(p.sombra, 0, Vector2(1, 0.55))
			draw_circle(Vector2.ZERO, jefe.RADIO_SOMBRA, color)
			draw_arc(Vector2.ZERO, jefe.RADIO_SOMBRA, 0, TAU, 24, Color(0, 0, 0, 0.6), 1.0)
			draw_set_transform(Vector2.ZERO)
			if i == piedra_marcada:
				draw_string(fuente, p.sombra + Vector2(-18, -26), "E  Cortar", HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 0.95, 0.7))
