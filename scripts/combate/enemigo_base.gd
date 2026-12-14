class_name EnemigoBase
extends CharacterBody2D
## Base de los enemigos en tiempo real: vida, recibir golpes, aturdirse, morir.
## Cada enemigo (cargador.gd, capataz.gd…) extiende este script y define su propio cerebro.

signal derrotado

@export var tipo := "cargador"     ## Clave en Datos.ENEMIGOS
var datos: Dictionary
var vida := 1
var vida_max := 1
var aturdido := 0.0                 ## Segundos que le quedan aturdido
var muerto := false
var ataque_actual: Telegrafo        ## La marca roja que está preparando (si hay)
var clave := ""                     ## Para recordar que ya lo derrotaste
var _empuje := Vector2.ZERO
var _destello := 0.0
var _mostrar_barra := 0.0

@onready var animacion: AnimatedSprite2D = get_node_or_null("Animacion")


func _ready() -> void:
	add_to_group("enemigos")
	Escenario.oclusor_de_pies(self, 10.0, 6.0)  # tapa la luz del farol
	collision_layer = 4   # capa propia: Cantuña los atraviesa (el daño viene de los ataques)
	collision_mask = 1    # chocan con las paredes
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	datos = Datos.ENEMIGOS.get(tipo, {})
	vida_max = datos.get("vida", 40)
	vida = vida_max
	if clave == "":
		clave = Juego.clave_enemigo(name)
	if clave in Estado.enemigos_derrotados:
		queue_free()


func activo() -> bool:
	return not muerto and Juego.jugador_puede_moverse()


func jugador() -> Node2D:
	return get_tree().get_first_node_in_group("jugador") as Node2D


## Lo llaman las habilidades de Cantuña. tipo_golpe: "orar", "farol" o "agua".
func recibir_golpe(dano: int, desde: Vector2, tipo_golpe: String) -> void:
	if muerto:
		return
	vida -= dano
	_destello = 0.12
	_mostrar_barra = 2.5
	_empuje = (global_position - desde).normalized() * (90.0 if tipo_golpe == "orar" else 140.0)
	Efectos.texto(self, global_position + Vector2(0, -14), str(dano), Color(1, 0.95, 0.6))
	Sonido.tocar("golpe")
	match tipo_golpe:
		"farol":
			aturdir(Datos.FAROL_ATURDE)
		"agua":
			aturdir(Datos.AGUA_ATURDE)
	if vida <= 0:
		morir()


func aturdir(segundos: float) -> void:
	if muerto:
		return
	aturdido = maxf(aturdido, segundos)
	if is_instance_valid(ataque_actual):
		ataque_actual.cancelar()
	Efectos.texto(self, global_position + Vector2(0, -22), "¡Aturdido!", Color(1, 0.9, 0.3), 9)


func morir() -> void:
	if muerto:
		return
	muerto = true
	if is_instance_valid(ataque_actual):
		ataque_actual.cancelar()
	if clave not in Estado.enemigos_derrotados:
		Estado.enemigos_derrotados.append(clave)
	Efectos.humo(self, global_position + Vector2(0, -6), Color(0.3, 0.05, 0.05, 0.9), 14)
	Sonido.tocar("victoria")
	derrotado.emit()
	_al_morir()
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.35)
	t.tween_callback(queue_free)


## Para que cada enemigo suelte algo o diga algo al morir.
func _al_morir() -> void:
	pass


## Prepara un ataque con aviso. Devuelve true si golpeó a Cantuña.
func preparar_ataque(nombre: String, hacia: Vector2 = Vector2.ZERO) -> bool:
	var d: Dictionary = datos.ataques[nombre]
	ataque_actual = Telegrafo.crear(d.forma, d)
	if d.forma == "linea":
		ataque_actual.direccion = hacia if hacia != Vector2.ZERO else Vector2.RIGHT
	add_child(ataque_actual)
	_animar_carga(float(d.get("aviso", 0.6)))
	var golpeo: bool = await ataque_actual.termino
	ataque_actual = null
	_animar_golpe(hacia)
	return golpeo


var _golpeando := false


## Antes del golpe: el demonio se agazapa y se enciende en rojo (se lee el ataque).
func _animar_carga(aviso: float) -> void:
	if animacion == null:
		return
	var t := create_tween().set_parallel()
	t.tween_property(animacion, "scale", Vector2(1.12, 0.88), aviso * 0.8).set_trans(Tween.TRANS_SINE)
	t.tween_property(animacion, "self_modulate", Color(1.6, 0.55, 0.45), aviso * 0.8)


## El golpe: estocada rápida hacia Cantuña y vuelve a su forma.
func _animar_golpe(hacia: Vector2) -> void:
	if animacion == null or not is_instance_valid(animacion):
		return
	var base := Vector2(0, animacion.position.y)
	var d := hacia.normalized() if hacia != Vector2.ZERO else Vector2.ZERO
	_golpeando = true
	var t := create_tween()
	t.tween_property(animacion, "scale", Vector2(0.9, 1.15), 0.06)
	t.parallel().tween_property(animacion, "position", base + d * 6.0, 0.06)
	t.tween_property(animacion, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(animacion, "position", base, 0.14)
	t.parallel().tween_property(animacion, "self_modulate", Color.WHITE, 0.2)
	t.tween_callback(func(): _golpeando = false)


## Mueve con empuje y aturdimiento ya resueltos. Devuelve true si puede pensar este cuadro.
func procesar_base(delta: float) -> bool:
	_destello = maxf(_destello - delta, 0.0)
	_mostrar_barra = maxf(_mostrar_barra - delta, 0.0)
	modulate = Color(3, 3, 3) if _destello > 0 else (Color(1, 1, 0.55) if aturdido > 0 else Color.WHITE)
	queue_redraw()
	if _empuje.length() > 2.0:
		velocity = _empuje
		_empuje = _empuje.move_toward(Vector2.ZERO, 700.0 * delta)
		move_and_slide()
		return false
	if aturdido > 0:
		aturdido -= delta
		if animacion:
			animacion.position.x = sin(Time.get_ticks_msec() / 30.0) * 0.8
		return false
	if animacion and not _golpeando:
		animacion.position.x = 0
	return true


func mirar(dir: Vector2) -> void:
	if animacion and animacion.has_method("orientar"):
		animacion.orientar(dir)


func _draw() -> void:
	if _mostrar_barra > 0 and vida_max > 0 and not muerto:
		var ancho := 18.0
		var y := -26.0
		draw_rect(Rect2(-ancho / 2 - 1, y - 1, ancho + 2, 4), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(-ancho / 2, y, ancho * clampf(float(vida) / vida_max, 0, 1), 2), Color(0.9, 0.2, 0.15))
