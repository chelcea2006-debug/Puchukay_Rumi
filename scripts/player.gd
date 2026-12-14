extends CharacterBody2D

const FACTOR_SIGILO := 0.4
const RUIDO_MINIMO := 45.0

@export var max_speed: float = 100.0
var _frenos := 0   ## Cuántos adornos del suelo pisa ahora (escenario.gd): caminar sobre ellos es más lento


## Lo llaman las zonas de los adornos del suelo (calaveras, instrumentos…).
func frenar(cambio: int) -> void:
	_frenos = maxi(_frenos + cambio, 0)
@export var acceleration: float = 1500.0
@export var friction: float = 4000.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interactor: Area2D = get_node_or_null("Interactor")
@onready var camara: Camera2D = $Camera2D
@onready var luz: PointLight2D = $Luz

var facing_direction := Vector2.DOWN

## --- Combate en tiempo real ---
## Se emite cuando la Vida llega a 0 (el nivel decide: el diablo te revive).
signal murio
var invulnerable := 0.0          ## Segundos sin recibir daño (tras un golpe o rodando)
var _rodando := 0.0
var _rodar_espera := 0.0
var _rodar_inicio := 0           ## ms en que empezó a rodar (para la esquiva perfecta)
var _dir_rodar := Vector2.DOWN
var _empuje := Vector2.ZERO
var habilidades: Node            ## Orar, farol y agua bendita (scripts/combate/habilidades.gd)


func _ready() -> void:
	add_to_group("jugador")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	sprite.play("idle")
	update_interactor()
	habilidades = preload("res://scripts/combate/habilidades.gd").new()
	add_child(habilidades)


func _physics_process(delta: float) -> void:
	invulnerable = maxf(invulnerable - delta, 0.0)
	_rodar_espera = maxf(_rodar_espera - delta, 0.0)
	# Parpadeo mientras es invulnerable por un golpe
	sprite.modulate.a = 0.45 if invulnerable > 0 and _rodando <= 0 and fmod(invulnerable, 0.16) < 0.08 else 1.0
	if _rodando > 0:
		_rodar(delta)
		return
	if _empuje.length() > 2.0:
		velocity = _empuje
		_empuje = _empuje.move_toward(Vector2.ZERO, 900.0 * delta)
		move_and_slide()
		return
	var direction := Vector2.ZERO
	if Juego.jugador_puede_moverse():
		direction = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if Input.is_action_just_pressed("rodar") and _rodar_espera <= 0:
			_empezar_rodar(direction if direction != Vector2.ZERO else facing_direction)
			return
	if direction != Vector2.ZERO:
		update_facing_direction(direction)
		var speed := max_speed * (FACTOR_SIGILO if Input.is_action_pressed("sigilo") else 1.0)
		if _frenos > 0:
			speed *= 0.6
		velocity = velocity.move_toward(direction * speed, acceleration * delta)
	else:
		velocity = velocity.move_toward(Vector2.ZERO, friction * delta)
	move_and_slide()
	update_animation(direction)


func update_facing_direction(direction: Vector2) -> void:
	if absf(direction.x) > absf(direction.y):
		facing_direction = Vector2.RIGHT if direction.x > 0.0 else Vector2.LEFT
	else:
		facing_direction = Vector2.DOWN if direction.y > 0.0 else Vector2.UP
	update_interactor()


func update_animation(direction: Vector2) -> void:
	sprite.flip_h = direction != Vector2.ZERO and facing_direction == Vector2.LEFT
	if direction == Vector2.ZERO:
		play_if_available(&"idle")
	elif facing_direction == Vector2.UP:
		play_if_available(&"up")
	elif facing_direction == Vector2.DOWN:
		play_if_available(&"down")
	else:
		play_if_available(&"right")


func update_interactor() -> void:
	if interactor != null:
		interactor.set_facing_direction(facing_direction)


func play_if_available(animation_name: StringName) -> void:
	if sprite.sprite_frames.has_animation(animation_name):
		if sprite.animation != animation_name or not sprite.is_playing():
			sprite.play(animation_name)


func haciendo_ruido() -> bool:
	return velocity.length() > RUIDO_MINIMO


func poner_limites_camara(rect: Rect2) -> void:
	camara.limit_left = int(rect.position.x)
	camara.limit_top = int(rect.position.y)
	camara.limit_right = int(rect.end.x)
	camara.limit_bottom = int(rect.end.y)
	camara.reset_smoothing()


# ======================================================================
# Combate: rodar y recibir golpes
# ======================================================================

func esta_rodando() -> bool:
	return _rodando > 0


func _empezar_rodar(dir: Vector2) -> void:
	_dir_rodar = dir.normalized()
	_rodando = Datos.RODAR_TIEMPO
	_rodar_espera = Datos.RODAR_TIEMPO + Datos.RODAR_ESPERA
	_rodar_inicio = Time.get_ticks_msec()
	invulnerable = maxf(invulnerable, Datos.RODAR_TIEMPO + 0.06)
	update_facing_direction(_dir_rodar)
	Sonido.tocar("rodar", randf_range(0.95, 1.08))


func _rodar(delta: float) -> void:
	_rodando -= delta
	velocity = _dir_rodar * Datos.RODAR_VELOCIDAD
	move_and_slide()
	# giro y "aplastado" para que se note que rueda
	var k := 1.0 - _rodando / Datos.RODAR_TIEMPO
	sprite.rotation = k * TAU * (1.0 if _dir_rodar.x >= 0 else -1.0)
	sprite.scale = Vector2(1.1, 0.85)
	if _rodando <= 0:
		sprite.rotation = 0
		sprite.scale = Vector2.ONE
		velocity = _dir_rodar * Datos.RODAR_VELOCIDAD * 0.3


## Lo llaman los ataques enemigos. Devuelve "esquiva" o "golpe".
## extra: {"alma": n, "sospecha": n} para ataques que no quitan Vida (Lucifer).
func recibir_golpe(dano: int, desde: Vector2, extra := {}) -> String:
	if not Juego.jugador_puede_moverse():
		return "esquiva"
	if invulnerable > 0:
		if _rodando > 0 and Time.get_ticks_msec() - _rodar_inicio <= int(Datos.ESQUIVA_PERFECTA * 1000):
			_esquiva_perfecta()
		return "esquiva"
	invulnerable = Datos.INVULNERABLE_TRAS_GOLPE
	_empuje = (global_position - desde).normalized() * 160.0
	Efectos.sacudir(self, 3.0, 0.2)
	Sonido.tocar("dano")
	var resultado := "ok"
	if dano > 0:
		Efectos.texto(self, global_position + Vector2(0, -16), "-%d" % dano, Color(1, 0.3, 0.25))
		resultado = Estado.danar(dano)
	if extra.get("alma", 0) > 0:
		Estado.alma -= extra.alma
		Efectos.texto(self, global_position + Vector2(0, -24), "-%d Alma" % extra.alma, Color(0.55, 0.75, 1.0))
	if extra.get("sospecha", 0) > 0:
		Estado.sospecha += extra.sospecha
		Efectos.texto(self, global_position + Vector2(0, -24), "+%d Sospecha" % extra.sospecha, Color(1, 0.7, 0.2))
	match resultado:
		"rosario":
			Efectos.texto(self, global_position + Vector2(0, -30), "¡El rosario te salva!", Color(1, 0.9, 0.5), 9)
			invulnerable = 1.6
		"revive":
			murio.emit()
	if resultado != "revive" and Estado.final_pendiente() != "":
		Juego.revisar_final()
	return "golpe"


func _esquiva_perfecta() -> void:
	Efectos.texto(self, global_position + Vector2(0, -22), "¡ESQUIVA PERFECTA!", Color(0.6, 1, 1), 9)
	Efectos.camara_lenta(self, 0.3, 0.3)
	if Estado.tiene_herramientas and Estado.aceite < 6:
		Estado.aceite += 1
		Efectos.texto(self, global_position + Vector2(0, -32), "+1 aceite", Color(1, 0.85, 0.4), 9)
