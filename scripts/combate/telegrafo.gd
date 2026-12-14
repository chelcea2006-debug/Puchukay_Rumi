class_name Telegrafo
extends Node2D
## La marca roja en el suelo que AVISA un ataque antes de que llegue.
## Se va llenando; cuando se llena, golpea a Cantuña si sigue dentro.
## Así el combate es justo: siempre se puede ver venir y esquivar.
##
## Uso:
##   var t := Telegrafo.crear("circulo", {"radio": 26, "aviso": 0.7, "dano": 15})
##   enemigo.add_child(t)      # se mueve con el enemigo
##   await t.termino           # true si golpeó

signal termino(golpeo: bool)

var forma := "circulo"         ## "circulo" o "linea"
var radio := 24.0
var largo := 60.0
var ancho := 14.0
var direccion := Vector2.RIGHT ## Para "linea"
var aviso := 0.7               ## Segundos hasta el golpe
var dano := 15
var quita_alma := 0
var sube_sospecha := 0
var color := Color(1, 0.12, 0.08)

var _t := 0.0
var _cancelado := false


static func crear(p_forma: String, datos: Dictionary) -> Telegrafo:
	var t := Telegrafo.new()
	t.forma = p_forma
	t.radio = datos.get("radio", 24.0)
	t.largo = datos.get("largo", 60.0)
	t.ancho = datos.get("ancho", 14.0)
	t.aviso = datos.get("aviso", 0.7)
	t.dano = datos.get("dano", 15)
	t.quita_alma = datos.get("alma", 0)
	t.sube_sospecha = datos.get("sospecha", 0)
	if datos.has("color"):
		t.color = datos.color
	return t


var _brillo: Node2D  ## Capa aditiva: borde que resplandece y chispas antes del golpe


func _ready() -> void:
	material = Efectos.sin_sombra()
	# La marca va EN EL SUELO: debajo de Cantuña, enemigos y objetos (encima de las baldosas)
	z_as_relative = false
	z_index = -1
	_brillo = Node2D.new()
	_brillo.material = Efectos.brillo()
	_brillo.draw.connect(_dibujar_brillo)
	add_child(_brillo)


func _chisporroteo(_p: float) -> void:
	if is_instance_valid(_brillo):
		_brillo.queue_redraw()


## El borde brilla más a medida que se acerca el golpe; al final chisporrotea.
func _dibujar_brillo() -> void:
	var p := clampf(_t / aviso, 0.0, 1.0)
	var pulso := 0.5 + 0.5 * sin(_t * 30.0)
	var c := Color(color, (0.15 + 0.45 * p) * (0.7 + 0.3 * pulso))
	match forma:
		"linea":
			var d := direccion.normalized()
			var n := d.orthogonal() * ancho / 2.0
			var fin := d * largo
			_brillo.draw_polyline(PackedVector2Array([n, fin + n, fin - n, -n, n]), c, 3.0)
		_:
			_brillo.draw_arc(Vector2.ZERO, radio, 0, TAU, 40, c, 3.0)
	if p > 0.6:  # chispas sueltas en el borde: ¡ya viene!
		for i in int(4 + 10 * p):
			var q: Vector2
			if forma == "linea":
				var d := direccion.normalized()
				q = d * randf() * largo + d.orthogonal() * (ancho / 2.0) * (1 if randf() < 0.5 else -1)
			else:
				q = Vector2.RIGHT.rotated(randf() * TAU) * radio
			_brillo.draw_rect(Rect2(q.round(), Vector2(1, 1)), Color(color.lerp(Color.WHITE, 0.6), p))


## Cancela el ataque (por ejemplo, si el enemigo queda aturdido).
func cancelar() -> void:
	if _cancelado:
		return
	_cancelado = true
	termino.emit(false)
	queue_free()


func _physics_process(delta: float) -> void:
	if _cancelado:
		return
	if not Juego.jugador_puede_moverse():
		return  # en diálogos el tiempo del ataque se congela
	_t += delta
	queue_redraw()
	if _t >= aviso:
		var golpeo := _golpear()
		Efectos.impacto(self, global_position, color, forma, radio, direccion, largo)
		Sonido.tocar("golpe", randf_range(1.3, 1.6))
		_cancelado = true
		termino.emit(golpeo)
		queue_free()


func contiene(punto_global: Vector2) -> bool:
	var p := to_local(punto_global)
	match forma:
		"linea":
			var d := direccion.normalized()
			var a := p.dot(d)
			var lado := absf(p.dot(d.orthogonal()))
			return a >= -4.0 and a <= largo and lado <= ancho / 2.0
		_:
			return p.length() <= radio


func _golpear() -> bool:
	var j := get_tree().get_first_node_in_group("jugador")
	if j == null or not contiene(j.global_position + Vector2(0, 2)):
		return false
	var r: String = j.recibir_golpe(dano, global_position, {"alma": quita_alma, "sospecha": sube_sospecha})
	return r == "golpe"


func _draw() -> void:
	var p := clampf(_t / aviso, 0.0, 1.0)
	var borde := Color(color, 0.75)
	var relleno := Color(color, 0.18 + 0.32 * p)
	_chisporroteo(p)
	match forma:
		"linea":
			var d := direccion.normalized()
			var n := d.orthogonal() * ancho / 2.0
			var fin := d * largo
			draw_colored_polygon(PackedVector2Array([n, fin + n, fin - n, -n]), Color(color, 0.12))
			var lleno := d * largo * p
			draw_colored_polygon(PackedVector2Array([n, lleno + n, lleno - n, -n]), relleno)
			draw_polyline(PackedVector2Array([n, fin + n, fin - n, -n, n]), borde, 1.0)
		_:
			draw_circle(Vector2.ZERO, radio, Color(color, 0.1))
			draw_circle(Vector2.ZERO, radio * p, relleno)
			draw_arc(Vector2.ZERO, radio, 0, TAU, 32, borde, 1.0)
