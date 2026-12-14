class_name Efectos
extends RefCounted
## Efectos visuales cortos para el combate: textos flotantes, humo, sacudidas y cámara lenta.
## Se usan así: Efectos.texto(self, global_position, "¡-10!", Color.RED)


## Material que ignora la oscuridad del nivel (para que los efectos siempre se vean).
static func sin_sombra() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m


## Texto que sube y se desvanece (daño, avisos cortos).
static func texto(desde: Node, pos: Vector2, contenido: String, color := Color.WHITE, tamano := 9) -> void:
	var nivel := _nivel(desde)
	if nivel == null:
		return
	var l := Label.new()
	l.text = contenido
	l.material = sin_sombra()
	l.z_index = 50
	# La fuente pixel solo se ve nítida en múltiplos de 9
	l.add_theme_font_size_override("font_size", maxi(9, roundi(tamano / 9.0) * 9))
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 3)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(160, 14)
	l.position = (pos - Vector2(80, 22)).round()
	nivel.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "position:y", l.position.y - 14, 0.7).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.35)
	t.tween_callback(l.queue_free)


## Nubecita de humo (cuando un enemigo desaparece o algo explota).
static func humo(desde: Node, pos: Vector2, color := Color(0.25, 0.2, 0.25), cantidad := 8) -> void:
	var nivel := _nivel(desde)
	if nivel == null:
		return
	for i in cantidad:
		var p := Polygon2D.new()
		var r := randf_range(2.0, 4.5)
		p.polygon = PackedVector2Array([Vector2(-r, -r), Vector2(r, -r), Vector2(r, r), Vector2(-r, r)])
		p.color = color
		p.material = sin_sombra()
		p.position = pos
		p.z_index = 40
		nivel.add_child(p)
		var dir := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(8, 22)
		var t := p.create_tween()
		t.tween_property(p, "position", pos + dir + Vector2(0, -6), 0.5).set_ease(Tween.EASE_OUT)
		t.parallel().tween_property(p, "modulate:a", 0.0, 0.5)
		t.tween_callback(p.queue_free)


## Sacude la cámara de Cantuña.
static func sacudir(desde: Node, fuerza := 3.0, duracion := 0.2) -> void:
	var j := desde.get_tree().get_first_node_in_group("jugador")
	if j == null or not j.has_node("Camera2D"):
		return
	var cam: Camera2D = j.get_node("Camera2D")
	var t := cam.create_tween()
	var pasos := int(duracion / 0.04)
	for i in pasos:
		t.tween_property(cam, "offset", Vector2(randf_range(-fuerza, fuerza), randf_range(-fuerza, fuerza)), 0.04)
	t.tween_property(cam, "offset", Vector2.ZERO, 0.04)


## Cámara lenta un momento (esquiva perfecta, golpe final).
static func camara_lenta(desde: Node, escala := 0.35, duracion := 0.35) -> void:
	Engine.time_scale = escala
	await desde.get_tree().create_timer(duracion, true, false, true).timeout
	Engine.time_scale = 1.0


## Material aditivo: lo que se dibuja con él BRILLA (suma luz) y no le afecta la oscuridad.
static func brillo() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


static var _textura_luz: GradientTexture2D

## Textura radial para luces cortas (destellos, fuego).
static func textura_luz() -> GradientTexture2D:
	if _textura_luz == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.4, Color(1, 1, 1, 0.55))
		_textura_luz = GradientTexture2D.new()
		_textura_luz.gradient = g
		_textura_luz.fill = GradientTexture2D.FILL_RADIAL
		_textura_luz.fill_from = Vector2(0.5, 0.5)
		_textura_luz.fill_to = Vector2(1.0, 0.5)
		_textura_luz.width = 64
		_textura_luz.height = 64
	return _textura_luz


## Un destello de luz real que ilumina el lugar un instante (rayos, golpes, explosiones).
static func destello_luz(desde: Node, pos: Vector2, color: Color, tam := 1.5, energia := 1.6, dur := 0.3) -> void:
	var nivel := _nivel(desde)
	if nivel == null:
		return
	var l := PointLight2D.new()
	l.texture = textura_luz()
	l.texture_scale = tam
	l.color = color
	l.energy = energia
	l.position = pos
	nivel.add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "energy", 0.0, dur).set_ease(Tween.EASE_OUT)
	t.tween_callback(l.queue_free)


## IMPACTO de un ataque enemigo: rayos que chisporrotean, resplandor, chispas y luz.
## forma "circulo" (radio) o "linea" (dir, largo).
static func impacto(desde: Node, pos: Vector2, color: Color, forma := "circulo", radio := 24.0, dir := Vector2.RIGHT, largo := 60.0) -> void:
	var nivel := _nivel(desde)
	if nivel == null:
		return
	var r := Rayos.new()
	r.position = pos
	r.color = color
	r.forma = forma
	r.radio = radio
	r.dir = dir.normalized()
	r.largo = largo
	nivel.add_child(r)
	var centro := pos if forma == "circulo" else pos + dir.normalized() * largo * 0.5
	destello_luz(desde, centro, color.lerp(Color.WHITE, 0.2), maxf(radio, largo * 0.5) / 22.0, 1.8, 0.35)


## Dibujo de los rayos: cada cuadro se regeneran en zigzag (parpadean como electricidad).
class Rayos extends Node2D:
	var color := Color.RED
	var forma := "circulo"
	var radio := 24.0
	var dir := Vector2.RIGHT
	var largo := 60.0
	var _t := 0.0
	const DUR := 0.32
	var _chispas: Array = []   # [pos, vel]

	func _ready() -> void:
		material = Efectos.brillo()
		z_index = 45
		for i in 14:
			var origen := Vector2.ZERO if forma == "circulo" else dir * randf() * largo
			var v := Vector2.RIGHT.rotated(randf() * TAU) * randf_range(40, 110)
			_chispas.append([origen, v])

	func _process(delta: float) -> void:
		_t += delta
		for c in _chispas:
			c[0] += c[1] * delta
			c[1] *= 0.88
		if _t >= DUR:
			queue_free()
		queue_redraw()

	func _zigzag(a: Vector2, b: Vector2, tramos: int, salto: float) -> PackedVector2Array:
		var pts := PackedVector2Array([a])
		var n := (b - a).orthogonal().normalized()
		for i in range(1, tramos):
			pts.append(a.lerp(b, float(i) / tramos) + n * randf_range(-salto, salto))
		pts.append(b)
		return pts

	func _draw() -> void:
		var k := 1.0 - _t / DUR
		var resplandor := Color(color, 0.35 * k)
		var nucleo := Color(color.lerp(Color.WHITE, 0.65), k)
		var rayos: Array = []
		if forma == "circulo":
			draw_circle(Vector2.ZERO, radio * (0.6 + 0.5 * (1.0 - k)), Color(color, 0.18 * k))
			for i in 7:
				var fin := Vector2.RIGHT.rotated(TAU * i / 7.0 + randf_range(-0.3, 0.3)) * radio * randf_range(0.8, 1.15)
				rayos.append(_zigzag(Vector2.ZERO, fin, 5, 4.0))
			draw_arc(Vector2.ZERO, radio, 0, TAU, 40, Color(color, 0.6 * k), 2.0)
		else:
			var fin := dir * largo
			rayos.append(_zigzag(Vector2.ZERO, fin, 9, 5.0))
			rayos.append(_zigzag(Vector2.ZERO, fin, 7, 3.0))
			for i in 3:  # ramitas
				var desde := dir * largo * randf_range(0.2, 0.8)
				rayos.append(_zigzag(desde, desde + dir.rotated(randf_range(-1.2, 1.2)) * randf_range(8, 18), 3, 3.0))
		for pts in rayos:
			draw_polyline(pts, resplandor, 4.0)
			draw_polyline(pts, nucleo, 1.0)
		for c in _chispas:
			var p: Vector2 = c[0]
			draw_rect(Rect2(p.round(), Vector2(1, 1)), Color(nucleo, k))


static func _nivel(desde: Node) -> Node:
	if not is_instance_valid(desde) or not desde.is_inside_tree():
		return null
	# El nivel es el hijo del contenedor de escenas de Juego
	if Juego.contenedor and Juego.contenedor.get_child_count() > 0:
		return Juego.contenedor.get_child(0)
	return desde.get_tree().current_scene
