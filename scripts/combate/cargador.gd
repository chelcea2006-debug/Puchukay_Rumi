@tool
extends EnemigoBase
## Demonio cargador (nivel 2). Patrulla cargando piedras.
## Si ve a Cantuña, suelta la piedra y lo persigue. Ataques con aviso:
##  - Mordida: se lanza en línea recta.
##  - Coletazo: golpe en círculo a su alrededor.
## Se le puede evitar caminando en sigilo (Shift) fuera de su vista.

@export var recorrido := Vector2(64, 0):
	set(valor):
		recorrido = valor
		queue_redraw()
@export var velocidad := 30.0       ## Velocidad de patrulla
@export var enemigo := "cargador"   ## "cargador" o "latigo" (vigía con látigo: alcance más largo)
@export var apariencia: SpriteFrames
@export var tipo_al_azar := true   ## Elige uno de los 4 demonios del equipo al azar (y su ataque)

const TIPOS := [
	["cargador", preload("res://resources/animaciones/cargador.tres")],
	["cargador", preload("res://resources/animaciones/cargador_mascara.tres")],
	["latigo", preload("res://resources/animaciones/cargador_latigo.tres")],
	["latigo", preload("res://resources/animaciones/cargador_latigo_cabeza.tres")],
]

enum Modo { PATRULLA, PERSIGUE, ATACA, VUELVE }
var modo := Modo.PATRULLA
var _inicio := Vector2.ZERO
var _avance := 0.0
var _espera_ataque := 0.0
var _sin_ver := 0.0


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if tipo_al_azar and not Engine.is_editor_hint():
		var t: Array = TIPOS.pick_random()
		enemigo = t[0]
		apariencia = t[1]
	tipo = enemigo
	super._ready()
	_inicio = position
	if apariencia != null and animacion:
		animacion.sprite_frames = apariencia
	if animacion:
		animacion.orientar(recorrido)


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or muerto:
		return
	if not procesar_base(delta) or not activo():
		return
	_espera_ataque = maxf(_espera_ataque - delta, 0.0)
	var j := jugador()
	if j == null:
		return
	var hacia := j.global_position - global_position
	var dist := hacia.length()
	var rapidez: float = datos.velocidad * (1.3 if Estado.nivel_alma() == 2 else 1.0)
	match modo:
		Modo.PATRULLA:
			_patrullar(delta)
			if _lo_ve(j, dist):
				_descubrir()
		Modo.PERSIGUE:
			if dist > 150.0:
				_sin_ver += delta
				if _sin_ver > 1.5:
					modo = Modo.VUELVE
					Efectos.texto(self, global_position + Vector2(0, -18), "?", Color(0.8, 0.8, 0.8))
			else:
				_sin_ver = 0.0
			if dist < 34.0 and _espera_ataque <= 0.0:
				_atacar(hacia)
			else:
				velocity = hacia.normalized() * rapidez
				move_and_slide()
				mirar(hacia)
		Modo.VUELVE:
			var vuelta := _inicio - position
			if vuelta.length() < 3.0:
				modo = Modo.PATRULLA
				_avance = 0.0
			else:
				velocity = vuelta.normalized() * velocidad
				move_and_slide()
				mirar(vuelta)
			if _lo_ve(j, dist):
				_descubrir()


func _patrullar(delta: float) -> void:
	var largo := recorrido.length()
	if largo == 0:
		return
	_avance += delta * velocidad / largo
	position = _inicio + recorrido * pingpong(_avance, 1.0)
	mirar(recorrido if fmod(_avance, 2.0) < 1.0 else -recorrido)


func _lo_ve(j: Node2D, dist: float) -> bool:
	var alcance: float = datos.vision * (0.55 if j.velocity.length() < 50.0 else 1.0)  # en sigilo te ve menos
	if dist > alcance:
		return false
	var q := PhysicsRayQueryParameters2D.create(global_position, j.global_position, 1)
	q.exclude = [get_rid(), (j as CollisionObject2D).get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _descubrir() -> void:
	modo = Modo.PERSIGUE
	Estado.sospecha += Datos.SOSPECHA_POR_PATRULLA
	Juego.revisar_final()
	_sin_ver = 0.0
	_espera_ataque = 0.5
	Sonido.tocar("descubierto")
	Efectos.texto(self, global_position + Vector2(0, -18), "!", Color(1, 0.3, 0.2), 9)


func recibir_golpe(dano: int, desde: Vector2, tipo_golpe: String) -> void:
	super.recibir_golpe(dano, desde, tipo_golpe)
	if modo != Modo.ATACA and not muerto:
		modo = Modo.PERSIGUE


func _atacar(hacia: Vector2) -> void:
	modo = Modo.ATACA
	velocity = Vector2.ZERO
	mirar(hacia)
	if randf() < 0.55:
		var dir := hacia.normalized()
		await preparar_ataque("mordida", dir)
		if muerto:
			return
		if aturdido <= 0:
			# se lanza hacia adelante
			var t := create_tween()
			t.tween_property(self, "position", position + dir * 26.0, 0.12)
	else:
		await preparar_ataque("coletazo")
		if muerto:
			return
	_espera_ataque = 0.7
	if modo == Modo.ATACA:
		modo = Modo.PERSIGUE


func _al_morir() -> void:
	# A veces suelta una gota de aceite para el farol
	if randf() < 0.5 and Estado.aceite < 6:
		var gota := preload("res://scripts/combate/recogible.gd").new()
		gota.tipo = "aceite"
		gota.position = position
		get_parent().add_child.call_deferred(gota)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_line(Vector2.ZERO, recorrido, Color(1, 0.2, 0.2, 0.6), 1.0)
		return
	super._draw()
