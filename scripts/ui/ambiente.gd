extends CanvasLayer
## Capa de ambiente de terror encima del juego:
##  - Viñeta oscura en los bordes (más fuerte y rojiza cuando el Alma baja).
##  - Títulos de capítulo al entrar a cada nivel ("II · La cantera").
##  - Sustos: un rostro que aparece de golpe con estruendo.
## Se usa desde los niveles: await Juego.ambiente.capitulo(...), Juego.ambiente.susto().

var _vineta: TextureRect
var _cara: TextureRect
var _destello: ColorRect
var _titulo: Label
var _sub: Label
var _t := 0.0


func _ready() -> void:
	layer = 6
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0.12), Color(0, 0, 0, 0.75)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.05, 0.5)
	tex.width = 128
	tex.height = 96
	_vineta = TextureRect.new()
	_vineta.texture = tex
	_vineta.stretch_mode = TextureRect.STRETCH_SCALE
	_vineta.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vineta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_vineta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vineta)

	_destello = ColorRect.new()
	_destello.color = Color(0.6, 0, 0, 0)
	_destello.set_anchors_preset(Control.PRESET_FULL_RECT)
	_destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_destello)

	_cara = TextureRect.new()
	_cara.texture = preload("res://resources/Export/Ui/dialogo/Diablo sin dialogo.png")
	_cara.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cara.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cara.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cara.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cara.visible = false
	add_child(_cara)

	_titulo = _label(27, Color(0.9, 0.75, 0.45))
	_sub = _label(9, Color(0.75, 0.7, 0.68))
	add_child(_titulo)
	add_child(_sub)


func _label(tam: int, color: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.modulate.a = 0
	return l


func _process(delta: float) -> void:
	_t += delta
	_vineta.visible = Juego.hud != null and Juego.hud.visible
	# Con menos Alma, la viñeta se cierra y late en rojo
	var falta := 1.0 - clampf(Estado.alma / 100.0, 0.0, 1.0)
	var pulso := 0.5 + 0.5 * sin(_t * (2.0 + falta * 3.0))
	_vineta.modulate = Color(1.0, 1.0 - falta * 0.6 * pulso, 1.0 - falta * 0.6 * pulso, 0.75 + falta * 0.25)


## Título de capítulo. No bloquea los controles (se usa durante las cinemáticas de entrada).
func capitulo(titulo: String, sub: String) -> void:
	_titulo.text = titulo
	_sub.text = "\n\n\n" + sub
	Sonido.tocar("campana", 0.6)
	var t := create_tween()
	t.tween_property(_titulo, "modulate:a", 1.0, 0.6)
	t.parallel().tween_property(_sub, "modulate:a", 1.0, 0.9)
	t.tween_interval(1.4)
	t.tween_property(_titulo, "modulate:a", 0.0, 0.6)
	t.parallel().tween_property(_sub, "modulate:a", 0.0, 0.6)
	await t.finished


## Susto: el rostro del diablo aparece de golpe con un estruendo y se esfuma.
func susto(texto := "") -> void:
	Sonido.tocar("trueno", 1.3)
	Sonido.tocar("descubierto", 0.7)
	Efectos.sacudir(self, 6.0, 0.4)
	_cara.visible = true
	_cara.modulate = Color(1.4, 0.7, 0.7, 1)
	_cara.scale = Vector2.ONE
	_destello.color.a = 0.55
	var t := create_tween()
	t.tween_property(_destello, "color:a", 0.0, 0.5)
	t.parallel().tween_property(_cara, "modulate:a", 0.0, 0.45).set_delay(0.22)
	await t.finished
	_cara.visible = false
	if texto != "":
		Juego.hud.combate.avisar(texto, 2.5)


## Apagón: todo se pone negro un momento y aparecen dos ojos rojos.
func apagon(segundos := 1.4) -> void:
	_destello.color = Color(0, 0, 0, 0)
	var ojos := _Ojos.new()
	ojos.set_anchors_preset(Control.PRESET_FULL_RECT)
	ojos.modulate.a = 0
	add_child(ojos)
	Sonido.tocar("susurro", 0.6)
	var t := create_tween()
	t.tween_property(_destello, "color:a", 0.96, 0.08)
	t.tween_interval(0.35)
	t.tween_property(ojos, "modulate:a", 1.0, 0.05)
	t.tween_interval(segundos * 0.5)
	t.tween_callback(func(): Sonido.tocar("descubierto", 0.6))
	t.tween_property(ojos, "modulate:a", 0.0, 0.05)
	t.tween_property(_destello, "color:a", 0.0, 0.25)
	await t.finished
	ojos.queue_free()
	_destello.color = Color(0.6, 0, 0, 0)


class _Ojos extends Control:
	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0 + Vector2(randf_range(-60, 60), -20)
		for dx in [-10.0, 10.0]:
			draw_rect(Rect2(c + Vector2(dx - 3, 0), Vector2(6, 3)), Color(1, 0.1, 0.05))
			draw_rect(Rect2(c + Vector2(dx - 1, 1), Vector2(2, 1)), Color(1, 0.8, 0.5))
