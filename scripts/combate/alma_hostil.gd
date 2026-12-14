extends Node2D
## Convierte a un alma en pena (vigia.gd) en una pelea en tiempo real cuando te ve.
## Las almas NO se matan: se CALMAN. Cada golpe de luz llena su barra de calma
## (orar, farol, agua bendita). Con la barra llena, el alma descansa en paz.
## Mientras tanto te persigue, suelta chispas heladas y lamentos (marca en el suelo).
## Si te alejas mucho, pierde el interés y vuelve a su ronda.

signal calmada

var vigia: Node2D
var calma := 0
var calma_max := 30
var _espera := 1.2
var _lejos := 0.0
var _activo := true
var _destello := 0.0


func _ready() -> void:
	vigia = get_parent()
	vigia.add_to_group("enemigos")
	calma_max = Datos.ENEMIGOS.alma.calma
	vigia.set_meta("hostil", self)
	Sonido.tocar("susurro")
	Efectos.texto(vigia, vigia.global_position + Vector2(0, -26), "¿Quién anda ahí…?", Color(0.7, 0.85, 1.0), 9)
	if not Estado.flag("tuto_almas"):
		Estado.poner_flag("tuto_almas")
		Juego.hud.combate.avisar("Las almas no se matan: cálmalas con luz (J, K, L) o huye lejos.", 4.0)


## La llaman las habilidades de Cantuña (a través de vigia.gd).
func recibir_golpe(dano: int, _desde: Vector2, tipo_golpe: String) -> void:
	if not _activo:
		return
	var suma := {"orar": 10, "farol": 15, "agua": 30}.get(tipo_golpe, dano) as int
	calma = mini(calma + suma, calma_max)
	_destello = 0.12
	Efectos.texto(vigia, vigia.global_position + Vector2(0, -22), "+calma", Color(0.7, 0.9, 1.0), 9)
	if tipo_golpe != "orar":
		_espera = maxf(_espera, 1.5)
	if calma >= calma_max:
		_calmar()


func _physics_process(delta: float) -> void:
	if not _activo or not Juego.jugador_puede_moverse():
		return
	_destello = maxf(_destello - delta, 0.0)
	vigia.modulate = Color(2, 2, 2) if _destello > 0 else Color.WHITE
	vigia.queue_redraw()
	var j := get_tree().get_first_node_in_group("jugador") as Node2D
	var hacia := j.global_position - vigia.global_position
	var dist := hacia.length()
	# Se acerca pero mantiene un poco de distancia (las almas atraviesan paredes)
	var vel: float = Datos.ENEMIGOS.alma.velocidad * (1.3 if Estado.nivel_alma() == 2 else 1.0)
	if dist > 22:
		vigia.position += hacia.normalized() * vel * delta
	vigia.mirando = hacia.normalized()
	if dist > 170:
		_lejos += delta
		if _lejos > 2.5:
			_rendirse()
			return
	else:
		_lejos = 0.0
	_espera -= delta
	if _espera <= 0:
		if randf() < 0.5:
			_chispas(hacia)
		else:
			_lamento(j.global_position)
		_espera = randf_range(1.6, 2.2)


func _chispas(hacia: Vector2) -> void:
	Sonido.tocar("susurro", 1.4)
	for k in 3:
		var dir := hacia.normalized().rotated(deg_to_rad(-15 + 15 * k))
		var p := Proyectil.fuego(vigia.global_position + Vector2(0, -8), dir, 70.0, Datos.ENEMIGOS.alma.chispa_dano)
		p.color = Color(0.55, 0.8, 1.0)
		p.radio = 3.0
		Efectos._nivel(self).add_child(p)


func _lamento(donde: Vector2) -> void:
	var d: Dictionary = Datos.ENEMIGOS.alma.ataques.lamento
	var marca := Telegrafo.crear("circulo", d.merged({"color": Color(0.4, 0.6, 1.0)}))
	marca.position = donde
	Efectos._nivel(self).add_child(marca)


func _calmar() -> void:
	_activo = false
	Sonido.tocar("victoria")
	Efectos.texto(vigia, vigia.global_position + Vector2(0, -30), "…Gracias. Nadie rezaba por nosotros.", Color(0.8, 0.95, 1.0), 9)
	var clave: String = Juego.clave_enemigo(vigia.name)
	if clave not in Estado.enemigos_derrotados:
		Estado.enemigos_derrotados.append(clave)
	calmada.emit()
	var t := vigia.create_tween()
	t.tween_property(vigia, "position:y", vigia.position.y - 20, 1.2)
	t.parallel().tween_property(vigia, "modulate:a", 0.0, 1.2)
	t.tween_callback(vigia.queue_free)


func _rendirse() -> void:
	_activo = false
	Efectos.texto(vigia, vigia.global_position + Vector2(0, -24), "…", Color(0.7, 0.85, 1.0))
	vigia.remove_from_group("enemigos")
	vigia.dejar_de_perseguir()
	queue_free()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not _activo:
		return
	# barra de calma sobre el alma
	var ancho := 20.0
	var y := -30.0
	draw_rect(Rect2(-ancho / 2 - 1, y - 1, ancho + 2, 4), Color(0, 0, 0, 0.8))
	draw_rect(Rect2(-ancho / 2, y, ancho * float(calma) / calma_max, 2), Color(0.6, 0.85, 1.0))
