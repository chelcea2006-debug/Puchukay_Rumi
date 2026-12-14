class_name Proyectil
extends Node2D
## Algo que vuela: bolas de fuego de Lucifer, chispas de las almas o el frasco de agua bendita.
## - Si es "enemigo", daña a Cantuña al tocarlo.
## - Si es "agua", vuela hasta un punto y explota dañando a los enemigos cercanos.
## Las paredes y columnas lo detienen (sirven de escudo).

var velocidad := Vector2.ZERO
var radio := 4.0
var dano := 10
var quita_alma := 0
var color := Color(1, 0.45, 0.1)
var vida := 4.0               ## Segundos antes de desaparecer
var de_jugador := false       ## true = frasco de agua bendita
var destino := Vector2.ZERO   ## Para el frasco
var _inicio := Vector2.ZERO
var _t := 0.0
var _duracion_arco := 0.45


static func fuego(desde: Vector2, direccion: Vector2, rapidez: float, p_dano: int) -> Proyectil:
	var p := Proyectil.new()
	# resplandor: la bola de fuego ilumina el suelo por donde pasa
	var luz := PointLight2D.new()
	luz.texture = Efectos.textura_luz()
	luz.texture_scale = 0.9
	luz.color = Color(1, 0.45, 0.15)
	luz.energy = 1.2
	p.add_child(luz)
	p.position = desde
	p.velocidad = direccion.normalized() * rapidez
	p.dano = p_dano
	return p


const FRASCO := preload("res://resources/Export/Ui/items/Agua bendita.png")


static func frasco(desde: Vector2, hasta: Vector2) -> Proyectil:
	var p := Proyectil.new()
	p.position = desde
	p.de_jugador = true
	p.destino = hasta
	p.color = Color(0.45, 0.75, 1.0)
	p.radio = 3.0
	return p


func _ready() -> void:
	material = Efectos.sin_sombra()
	z_index = 30
	_inicio = position


func _physics_process(delta: float) -> void:
	if not Juego.jugador_puede_moverse():
		return
	_t += delta
	if de_jugador:
		_volar_frasco()
		return
	position += velocidad * delta
	vida -= delta
	queue_redraw()
	if vida <= 0 or _choca_pared():
		_apagar()
		return
	var j := get_tree().get_first_node_in_group("jugador") as Node2D
	if j and global_position.distance_to(j.global_position + Vector2(0, -2)) <= radio + 5.0:
		j.recibir_golpe(dano, global_position, {"alma": quita_alma})
		_apagar()


func _volar_frasco() -> void:
	var k := clampf(_t / _duracion_arco, 0.0, 1.0)
	var base := _inicio.lerp(destino, k)
	position = base + Vector2(0, -sin(k * PI) * 18.0)
	rotation += 0.4
	queue_redraw()
	if k >= 1.0 or (k > 0.15 and _choca_pared()):
		_explotar()


func _explotar() -> void:
	Sonido.tocar("golpe")
	Efectos.humo(self, global_position, Color(0.5, 0.8, 1.0, 0.9), 12)
	Efectos.sacudir(self, 2.0, 0.15)
	for e in get_tree().get_nodes_in_group("enemigos"):
		if is_instance_valid(e) and e.global_position.distance_to(global_position) <= Datos.AGUA_RADIO + 8.0:
			e.recibir_golpe(Datos.AGUA_DANO, global_position, "agua")
	queue_free()


func _choca_pared() -> bool:
	var q := PhysicsPointQueryParameters2D.new()
	q.position = global_position
	q.collision_mask = 1
	q.collide_with_bodies = true
	for r in get_world_2d().direct_space_state.intersect_point(q, 4):
		if not r.collider.is_in_group("jugador"):
			return true
	return false


func _apagar() -> void:
	Efectos.humo(self, global_position, Color(color, 0.7), 4)
	if not de_jugador:
		Efectos.impacto(self, global_position, color, "circulo", 8.0)
	queue_free()


func _draw() -> void:
	if de_jugador:
		# El frasco que vuela es el sprite del agua bendita (gira en el aire)
		var tex := FRASCO
		var esc := 10.0 / maxf(tex.get_width(), tex.get_height())
		draw_set_transform(Vector2.ZERO, _t * 9.0, Vector2(esc, esc))
		draw_texture(tex, -tex.get_size() / 2.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	draw_circle(Vector2.ZERO, radio + 3.0 + sin(_t * 40.0), Color(color, 0.18))  # halo que vibra
	draw_circle(Vector2.ZERO, radio + 1.5, Color(color, 0.35))
	draw_circle(Vector2.ZERO, radio, color)
	draw_circle(Vector2.ZERO, radio * 0.45, Color(1, 0.95, 0.7))
