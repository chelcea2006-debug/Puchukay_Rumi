@tool
extends Area2D
## Se puede configurar desde el Inspector o conectar la señal a la lógica del nivel.

signal interactuado(id: String)

const DialogoDatos := preload("res://scripts/objetos/dialogo_datos.gd")

@export var id := ""
@export var radio := 14.0:
	set(valor):
		radio = valor
		queue_redraw()
@export var pista := "Interactuar"
@export_file("*.json") var dialogo_archivo := ""
@export_multiline var lineas: PackedStringArray = []
@export var activo := true

const INDICADOR := preload("res://escenas/objetos/indicador_interaccion.tscn")

var _marca: Node2D


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	add_to_group("interactuable")
	var forma := CircleShape2D.new()
	forma.radius = radio
	var col := CollisionShape2D.new()
	col.shape = forma
	add_child(col)

	_marca = INDICADOR.instantiate()
	_marca.top_level = true          # se ubica en coordenadas globales (ver _ubicar_marca)
	_marca.hide()
	add_child(_marca)
	set_process(false)


func mostrar_indicador(mostrar: bool) -> void:
	if is_instance_valid(_marca):
		_marca.visible = mostrar and activo
		set_process(_marca.visible)
		if _marca.visible:
			_ubicar_marca()


func _process(_delta: float) -> void:
	if Engine.is_editor_hint():
		return
	if is_instance_valid(_marca) and _marca.visible:
		_ubicar_marca()


# ---------------- Ubicación de la "e" ----------------
# La tecla aparece en el BORDE del objeto, en la dirección que va del centro del objeto
# hacia Cantuña, con 1 px de margen fuera del sprite, y nunca a menos de 5 px de Cantuña.
# Se recalcula cada cuadro mientras Cantuña se mueve.

const LADO_MARCA := 9.0
const MARGEN_BORDE := 1.0
const DISTANCIA_MINIMA := 5.0


func _rect_objeto() -> Rect2:
	var fuentes: Array[Node] = get_children()
	var padre := get_parent()
	if padre and not padre.has_method("iniciar") and padre is Node2D:  # el objeto es el padre (no el nivel)
		fuentes.append(padre)
		fuentes.append_array(padre.get_children())
	var r := Rect2()
	var hay := false
	for n in fuentes:
		if n == _marca or not (n is Sprite2D or n is AnimatedSprite2D) or not n.visible:
			continue
		var local: Rect2
		if n is Sprite2D:
			local = n.get_rect()
		else:
			var tex: Texture2D = n.sprite_frames.get_frame_texture(n.animation, n.frame) if n.sprite_frames else null
			if tex == null:
				continue
			var t := tex.get_size()
			local = Rect2(n.offset - (t / 2.0 if n.centered else Vector2.ZERO), t)
		var g: Transform2D = n.global_transform
		var a := g * local.position
		var b := g * local.end
		var rg := Rect2(a, Vector2.ZERO).expand(b)
		r = rg if not hay else r.merge(rg)
		hay = true
	if not hay:
		r = Rect2(global_position - Vector2(radio, radio), Vector2(radio, radio) * 2.0)
	return r


func _rect_jugador() -> Rect2:
	var j := get_tree().get_first_node_in_group("jugador") as Node2D
	if j == null:
		return Rect2()
	return Rect2(j.global_position + Vector2(-6, -16), Vector2(12, 22))


func _ubicar_marca() -> void:
	var obj := _rect_objeto()
	var jug := _rect_jugador()
	var centro := obj.get_center()
	var hacia := (jug.get_center() - centro)
	var base_ang := hacia.angle() if hacia.length() > 0.5 else -PI / 2.0
	var mitad := Vector2(LADO_MARCA, LADO_MARCA) / 2.0
	var mejor := Vector2.ZERO
	# prueba la dirección hacia Cantuña y, si queda muy cerca de él, se va girando por el borde
	for paso in 13:
		var giro := (paso + 1) / 2 * deg_to_rad(15.0) * (1.0 if paso % 2 == 1 else -1.0)
		var d := Vector2.RIGHT.rotated(base_ang + giro)
		var p := _salida_rect(obj, centro, d) + d * (MARGEN_BORDE + mitad.length() * 0.75)
		var caja := Rect2(p - mitad, Vector2(LADO_MARCA, LADO_MARCA))
		mejor = p
		if jug.grow(DISTANCIA_MINIMA).intersects(caja) == false:
			break
	_marca.global_position = (mejor - mitad).round()


## Punto donde el rayo que sale del centro en dirección d cruza el borde del rectángulo.
func _salida_rect(r: Rect2, c: Vector2, d: Vector2) -> Vector2:
	var tx := INF
	var ty := INF
	if absf(d.x) > 0.0001:
		tx = ((r.end.x if d.x > 0 else r.position.x) - c.x) / d.x
	if absf(d.y) > 0.0001:
		ty = ((r.end.y if d.y > 0 else r.position.y) - c.y) / d.y
	return c + d * minf(tx, ty)


func interactuar() -> void:
	if not activo:
		return
	if not dialogo_archivo.is_empty():
		var entrada := DialogoDatos.variante(dialogo_archivo)
		await Juego.decir(entrada.get("lineas", []))
		var flag := str(entrada.get("al_cerrar", ""))
		if not flag.is_empty():
			Estado.poner_flag(flag)
	elif not lineas.is_empty():
		var lista := []
		for linea in lineas:
			var partes := linea.split(":", true, 1)
			if partes.size() == 2:
				lista.append([partes[0].strip_edges(), partes[1].strip_edges()])
			else:
				lista.append(["", linea])
		await Juego.decir(lista)
	interactuado.emit(id)


func _draw() -> void:
	if Engine.is_editor_hint():
		draw_circle(Vector2.ZERO, radio, Color(1, 0.85, 0.2, 0.2))
