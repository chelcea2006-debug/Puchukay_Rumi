@tool
extends StaticBody2D
## Bloque sólido (pared, mueble, columna). Se dibuja solo y crea su colisión.
## La posición es la esquina superior izquierda. Cambia "tamano" desde el Inspector.
## Vista 3/4: "cara_frontal" es la franja de abajo que simula la cara vertical.
## Cuando haya arte: deja color transparente y pon un Sprite2D como hijo.

@export var tamano := Vector2(32, 16):
	set(v):
		tamano = v
		queue_redraw()
@export var color := Color(0.35, 0.22, 0.14):
	set(v):
		color = v
		queue_redraw()
@export var cara_frontal := 6.0:
	set(v):
		cara_frontal = v
		queue_redraw()
@export var textura_arriba: Texture2D:  ## Textura de la cara superior (se repite)
	set(v):
		textura_arriba = v
		queue_redraw()
@export var textura_frente: Texture2D:  ## Textura de la cara frontal (se repite)
	set(v):
		textura_frente = v
		queue_redraw()
@export var dibujar := true:
	set(v):
		dibujar = v
		queue_redraw()


func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	if Engine.is_editor_hint():
		return
	var forma := RectangleShape2D.new()
	forma.size = tamano
	var col := CollisionShape2D.new()
	col.shape = forma
	col.position = tamano / 2.0
	add_child(col)


func _draw() -> void:
	if not dibujar and not Engine.is_editor_hint():
		return
	var c := color if dibujar else Color(1, 0, 1, 0.25)
	var frente := minf(cara_frontal, tamano.y)
	if dibujar and (textura_arriba or textura_frente):
		var arriba := Rect2(Vector2.ZERO, Vector2(tamano.x, tamano.y - frente))
		var cara := Rect2(0, tamano.y - frente, tamano.x, frente)
		if textura_arriba:
			draw_texture_rect(textura_arriba, arriba, true)
		else:
			draw_rect(arriba, c.lightened(0.12))
		if frente > 0:
			if textura_frente:
				draw_texture_rect(textura_frente, cara, true, Color(0.85, 0.85, 0.85))
			else:
				draw_rect(cara, c.darkened(0.3))
		draw_line(Vector2(0, tamano.y - frente), Vector2(tamano.x, tamano.y - frente), Color(0, 0, 0, 0.35), 1.0)
		return
	# Cara superior
	draw_rect(Rect2(Vector2.ZERO, Vector2(tamano.x, tamano.y - frente)), c.lightened(0.12))
	# Cara frontal (más oscura)
	draw_rect(Rect2(0, tamano.y - frente, tamano.x, frente), c.darkened(0.3))
	# Borde
	draw_rect(Rect2(Vector2.ZERO, tamano), c.darkened(0.6), false, 1.0)
