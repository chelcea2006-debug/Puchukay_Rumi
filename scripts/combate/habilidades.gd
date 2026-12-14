extends Node2D
## Las 3 habilidades de Cantuña (se activan después de firmar el pacto):
##   J  Orar          > una oración: onda de luz en CÍRCULO alrededor de él (golpea en todas direcciones).
##                      3 rezos seguidos = el último hace el doble y llega más lejos.
##   K  Farol         > destello en cono: daña y ATURDE. Gasta 1 aceite.
##   L  Agua bendita  > lanza un frasco que explota. Busca al enemigo más cercano.
## (Rodar con Espacio está en player.gd.)

signal usada(habilidad: String)   ## La HUD la escucha para mostrar la recarga

const DURACION_ORAR := 0.32       ## Lo que tarda en abrirse la onda de la oración

var espera := {"orar": 0.0, "farol": 0.0, "agua": 0.0}
var _combo := 0
var _ultimo_orar := 0
var _efecto := ""          ## Qué se está dibujando ahora
var _efecto_t := 0.0
var _efecto_dir := Vector2.DOWN
var _efecto_fuerte := false

@onready var j: CharacterBody2D = get_parent()


func _ready() -> void:
	material = Efectos.sin_sombra()
	z_index = 5


func _physics_process(delta: float) -> void:
	for k in espera:
		espera[k] = maxf(espera[k] - delta, 0.0)
	if _efecto_t > 0:
		_efecto_t -= delta
		queue_redraw()
	if not Estado.tiene_herramientas or not Juego.jugador_puede_moverse() or j.esta_rodando():
		return
	if Input.is_action_just_pressed("orar") and espera.orar <= 0:
		_orar()
	elif Input.is_action_just_pressed("farol") and espera.farol <= 0:
		_farol()
	elif Input.is_action_just_pressed("agua_bendita") and espera.agua <= 0:
		_agua()


func _centro() -> Vector2:
	return j.global_position + Vector2(0, -4)


# ---------------- J · Orar ----------------
func _orar() -> void:
	var ahora := Time.get_ticks_msec()
	_combo = _combo + 1 if ahora - _ultimo_orar < 700 else 1
	_ultimo_orar = ahora
	var fuerte := _combo >= 3
	if fuerte:
		_combo = 0
	espera.orar = Datos.ORAR_ESPERA * (1.5 if fuerte else 1.0)
	# Una oración no tiene dirección: la luz sale de Cantuña hacia todos lados.
	var centro := _centro()
	var radio := Datos.ORAR_RADIO_FUERTE if fuerte else Datos.ORAR_RADIO
	_dibujar("orar", Vector2.ZERO, fuerte)
	Sonido.tocar("oracion", 0.9 if fuerte else randf_range(1.0, 1.12))
	var acerto := false
	for e in get_tree().get_nodes_in_group("enemigos"):
		if is_instance_valid(e) and e.global_position.distance_to(centro) <= radio + 7.0:
			e.recibir_golpe(Datos.ORAR_DANO * (2 if fuerte else 1), centro, "orar")
			acerto = true
	if acerto and fuerte:
		Efectos.sacudir(self, 2.0, 0.12)
	usada.emit("orar")


# ---------------- K · Farol ----------------
func _farol() -> void:
	if Estado.aceite <= 0:
		Efectos.texto(self, j.global_position + Vector2(0, -20), "Sin aceite", Color(0.8, 0.8, 0.8), 9)
		espera.farol = 0.4
		return
	Estado.aceite -= 1
	espera.farol = Datos.FAROL_ESPERA
	var dir: Vector2 = j.facing_direction
	_dibujar("farol", dir)
	Sonido.tocar("encendido", 1.5)
	# la luz de Cantuña se enciende de golpe
	var luz: PointLight2D = j.luz
	# energía "de diseño" (la LuzGemela reparte la energía real entre dos luces)
	var antes := [luz.enabled, luz.get_meta("energia_total", luz.energy), luz.texture_scale]
	luz.enabled = true
	luz.energy = 3.0
	luz.texture_scale = 3.0
	var t := create_tween()
	t.tween_property(luz, "energy", antes[1], 0.4)
	t.parallel().tween_property(luz, "texture_scale", antes[2], 0.4)
	t.tween_callback(func(): luz.enabled = antes[0])
	for e in get_tree().get_nodes_in_group("enemigos"):
		if not is_instance_valid(e):
			continue
		var d: Vector2 = e.global_position - _centro()
		if d.length() <= 78.0 and absf(dir.angle_to(d)) <= deg_to_rad(40) and _sin_pared(e.global_position):
			e.recibir_golpe(Datos.FAROL_DANO, _centro(), "farol")
	usada.emit("farol")


# ---------------- L · Agua bendita ----------------
func _agua() -> void:
	if Estado.agua_bendita <= 0:
		Efectos.texto(self, j.global_position + Vector2(0, -20), "Sin agua bendita", Color(0.8, 0.8, 0.8), 9)
		espera.agua = 0.4
		return
	Estado.agua_bendita -= 1
	espera.agua = 0.8
	var destino: Vector2 = _centro() + j.facing_direction * 70.0
	# apunta solo al enemigo más cercano que esté más o menos enfrente
	var mejor := 120.0
	for e in get_tree().get_nodes_in_group("enemigos"):
		if not is_instance_valid(e):
			continue
		var d: Vector2 = e.global_position - _centro()
		if d.length() < mejor and j.facing_direction.dot(d.normalized()) > 0.2:
			mejor = d.length()
			destino = e.global_position
	var frasco := Proyectil.frasco(_centro(), destino)
	Efectos._nivel(self).add_child(frasco)
	usada.emit("agua")


func _sin_pared(hasta: Vector2) -> bool:
	var q := PhysicsRayQueryParameters2D.create(_centro(), hasta, 1)
	q.exclude = [j.get_rid()]
	return get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _dibujar(cual: String, dir: Vector2, fuerte := false) -> void:
	_efecto = cual
	_efecto_dir = dir
	_efecto_fuerte = fuerte
	_efecto_t = DURACION_ORAR if cual == "orar" else 0.3
	queue_redraw()


func _draw() -> void:
	if _efecto_t <= 0:
		return
	var origen := Vector2(0, -4)
	match _efecto:
		"orar":
			# Onda de oración: un anillo de luz que se abre desde Cantuña
			# con pequeñas cruces que giran a su alrededor.
			var k := _efecto_t / DURACION_ORAR       # 1 > 0
			var avance := 1.0 - k
			var radio_max := Datos.ORAR_RADIO_FUERTE if _efecto_fuerte else Datos.ORAR_RADIO
			var r := radio_max * (0.35 + 0.65 * avance)
			draw_circle(origen, r, Color(1, 0.95, 0.7, 0.16 * k))
			draw_arc(origen, r, 0, TAU, 40, Color(1, 0.9, 0.55, 0.95 * k), 2.0 if _efecto_fuerte else 1.0)
			draw_arc(origen, r * 0.7, 0, TAU, 32, Color(1, 0.95, 0.8, 0.45 * k), 1.0)
			var cruces := 8 if _efecto_fuerte else 6
			for i in cruces:
				var p := origen + Vector2.RIGHT.rotated(TAU * i / cruces + avance * 1.2) * r
				p = p.round()
				draw_line(p + Vector2(0, -3), p + Vector2(0, 3), Color(1, 1, 0.85, k), 1.0)
				draw_line(p + Vector2(-2, -1), p + Vector2(2, -1), Color(1, 1, 0.85, k), 1.0)
		"farol":
			var k := _efecto_t / 0.3
			var puntos := PackedVector2Array([origen])
			for i in 9:
				var a := deg_to_rad(-40 + 80.0 * i / 8.0)
				puntos.append(origen + _efecto_dir.rotated(a) * 78.0)
			draw_colored_polygon(puntos, Color(1, 0.85, 0.45, 0.35 * k))
