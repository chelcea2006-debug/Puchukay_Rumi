@tool
extends Node2D
## Enemigo con cono de visión que patrulla (almas en pena, el diablo en el atrio).
## Si Cantuña entra al cono y no hay una pared en medio, emite "detectado".
## Las paredes (y columnas) tapan la vista: sirven para esconderse.

signal detectado(vigia: Node2D)

@export var puntos: PackedVector2Array = [Vector2.ZERO, Vector2(64, 0)]  ## Ruta (relativa al inicio)
@export var velocidad := 28.0
@export var pausa := 1.0              ## Segundos mirando alrededor en cada punto
@export var alcance := 60.0:
	set(v):
		alcance = v
		queue_redraw()
@export var angulo := 60.0            ## Apertura del cono en grados
@export var color_cono := Color(0.6, 0.8, 1.0, 0.18)
@export_enum("alma", "diablo", "vivo") var estilo := "alma"  ## vivo = persona (la ronda): no flota
@export var congelado := false        ## true = no se mueve ni ve (p. ej. tras aceptar ayuda del diablo)
var hostil := false                   ## true = te está persiguiendo (ver scripts/combate/alma_hostil.gd)

var mirando := Vector2.RIGHT
var _inicio := Vector2.ZERO
var _destino := 1
var _espera := 0.0
var _enfriamiento := 0.0
var _cono := PackedVector2Array()
@onready var animacion: AnimatedSprite2D = $Animacion
var _flotacion := 0.0
var _cuadro := randi() % 2


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if estilo == "diablo":
		Escenario.oclusor_de_pies(self, 12.0, 0.0)
	_inicio = position
	if puntos.size() > 1:
		mirando = (puntos[1] - puntos[0]).normalized()
	animacion.orientar(Vector2.ZERO)
	# El cono y el fantasma brillan aunque el nivel esté oscuro
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = m
	animacion.material = m


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	_tension()
	if hostil:
		_flotacion += delta
		animacion.position.y = -10.0 + sin(_flotacion * 6.0) * 2.0
		animacion.modulate.a = 0.9
		_cono = PackedVector2Array()
		queue_redraw()
		return
	if not congelado and Juego.jugador_puede_moverse():
		_mover(delta)
	if estilo == "alma":
		_flotacion += delta
		animacion.position.y = -10.0 + sin(_flotacion * 3.0) * 2.0
		animacion.modulate.a = 0.28 if congelado else 0.72 + sin(_flotacion * 5.0) * 0.15
	else:
		animacion.flip_h = mirando.x > 0.0
		var anim: StringName = &"idle" if congelado or _espera > 0.0 else &"caminar"
		if animacion.sprite_frames and animacion.sprite_frames.has_animation(anim) and animacion.animation != anim:
			animacion.play(anim)
	# Optimización: el cono (14 rayos) se recalcula cada 2 cuadros
	_cuadro += 1
	if _cuadro % 2 == 0:
		_calcular_cono()
		queue_redraw()
	_enfriamiento = maxf(_enfriamiento - delta, 0.0)
	if congelado or _enfriamiento > 0 or not Juego.jugador_puede_moverse():
		return
	var j := get_tree().get_first_node_in_group("jugador") as Node2D
	if j and _ve(j.global_position):
		_enfriamiento = 2.0
		detectado.emit(self)


## La música se vuelve pesada cuando el diablo (o un alma, en el laberinto) se acerca.
func _tension() -> void:
	if congelado:
		return
	var j := get_tree().get_first_node_in_group("jugador") as Node2D
	if j == null:
		return
	var d := global_position.distance_to(j.global_position)
	if estilo == "vivo":
		return
	if hostil:
		Sonido.pedir_tension(1.0)
	elif estilo == "diablo":
		Sonido.pedir_tension(clampf(1.0 - (d - 50.0) / 170.0, 0.0, 1.0))
	else:
		Sonido.pedir_tension(clampf(1.0 - (d - 30.0) / 130.0, 0.0, 1.0) * 0.75)


func _mover(delta: float) -> void:
	if puntos.size() < 2:
		mirando = mirando.rotated(delta * 0.8)
		return
	if _espera > 0:
		_espera -= delta
		mirando = mirando.rotated(sin(Time.get_ticks_msec() / 300.0) * delta * 2.0)
		return
	var vel := velocidad * (1.4 if Estado.nivel_alma() == 2 else 1.0)
	var objetivo := _inicio + puntos[_destino]
	var paso := objetivo - position
	if paso.length() <= vel * delta:
		position = objetivo
		_destino = (_destino + 1) % puntos.size()
		_espera = pausa
	else:
		mirando = mirando.lerp(paso.normalized(), 0.2).normalized()
		position += paso.normalized() * vel * delta


func _ve(punto: Vector2) -> bool:
	var dif := punto - global_position
	if dif.length() > alcance:
		return false
	if abs(rad_to_deg(mirando.angle_to(dif))) > angulo / 2.0:
		return false
	var consulta := PhysicsRayQueryParameters2D.create(global_position, punto, 1)
	var j := get_tree().get_first_node_in_group("jugador") as CollisionObject2D
	if j:
		consulta.exclude = [j.get_rid()]
	var choque := get_world_2d().direct_space_state.intersect_ray(consulta)
	return choque.is_empty()


## Cono recortado por las paredes (para dibujarlo).
func _calcular_cono() -> void:
	_cono = PackedVector2Array([Vector2.ZERO])
	if congelado:
		return
	var espacio := get_world_2d().direct_space_state
	var rayos := 14
	for i in rayos + 1:
		var a := deg_to_rad(-angulo / 2.0 + angulo * i / rayos)
		var dir := mirando.rotated(a)
		var fin := global_position + dir * alcance
		var q := PhysicsRayQueryParameters2D.create(global_position, fin, 1)
		var j := get_tree().get_first_node_in_group("jugador") as CollisionObject2D
		if j:
			q.exclude = [j.get_rid()]
		var c := espacio.intersect_ray(q)
		var p: Vector2 = c.position if not c.is_empty() else fin
		_cono.append(p - global_position)


func _draw() -> void:
	if Engine.is_editor_hint():
		for i in puntos.size():
			draw_line(puntos[i], puntos[(i + 1) % puntos.size()], Color(1, 0.3, 0.3, 0.6), 1.0)
		draw_arc(Vector2.ZERO, alcance, 0, TAU, 24, Color(1, 1, 0, 0.2), 1.0)
	elif _cono.size() >= 3:
		draw_colored_polygon(_cono, color_cono)


# ---------------- Combate en tiempo real ----------------

## El alma te vio: deja su ronda y te persigue (ver alma_hostil.gd).
func volverse_hostil() -> Node:
	if hostil:
		return get_meta("hostil")
	hostil = true
	var h := preload("res://scripts/combate/alma_hostil.gd").new()
	add_child(h)
	return h


## Las habilidades de Cantuña golpean a todo lo que está en el grupo "enemigos".
func recibir_golpe(dano: int, desde: Vector2, tipo_golpe: String) -> void:
	if has_meta("hostil") and is_instance_valid(get_meta("hostil")):
		get_meta("hostil").recibir_golpe(dano, desde, tipo_golpe)


## Pierde el interés y vuelve flotando a su ronda.
func dejar_de_perseguir() -> void:
	hostil = false
	remove_meta("hostil")
	_enfriamiento = 3.0
	var t := create_tween()
	t.tween_property(self, "position", _inicio, 1.5)
	_destino = 0
	_espera = pausa
