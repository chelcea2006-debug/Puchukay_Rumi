extends Control
## Pantalla de final (salvación, condenaciones) o de "fin de la demo".

var muestra_hud := false

const FINALES := {
	"condenacion_alma": {
		"titulo": "CONDENACIÓN",
		"texto": "«Me pagaste antes de tiempo.»\nDesde esa noche, un cargador más acarrea piedras bajo San Francisco. Dicen que llora en kichwa.",
		"color": Color(0.8, 0.1, 0.1),
	},
	"condenacion_sospecha": {
		"titulo": "CONDENACIÓN",
		"texto": "El diablo encuentra la piedra escondida y la coloca en su lugar.\nEl atrio está completo. El pacto se cumple.",
		"color": Color(0.8, 0.1, 0.1),
	},
	"salvacion": {
		"titulo": "SALVACIÓN",
		"texto": "«Shuk rumi illanmi. Falta una piedra. Y así se quedará.»\nHasta hoy, en el atrio de San Francisco falta una piedra.",
		"color": Color(1, 0.85, 0.5),
		"creditos": true,
	},
	"verdad_oculta": {
		"titulo": "LA VERDAD OCULTA",
		"texto": "El fraile que trajo la carta aquella noche… era el diablo.\nÉl mismo puso el plazo imposible para cazar un alma desesperada.\nPero falta una piedra, y así se quedará.",
		"color": Color(1, 0.6, 0.3),
		"creditos": true,
	},
	"demo": {
		"titulo": "FIN",
		"texto": "",
		"color": Color(0.85, 0.75, 0.55),
	},
}

var _listo := false


func _ready() -> void:
	size = get_viewport_rect().size
	var datos: Dictionary = FINALES.get(Juego.final_tipo, FINALES["demo"]).duplicate()
	if Juego.final_tipo == "condenacion_sospecha" and not Estado.flag("piedra_escondida"):
		datos.texto = "El diablo descubre el plan de Cantuña antes de que esconda la piedra.\nEl atrio está completo. El pacto se cumple."
	Juego.final_tipo = ""

	var fondo := ColorRect.new()
	fondo.color = Color(0.02, 0.0, 0.01)
	fondo.size = size
	add_child(fondo)

	var t := Label.new()
	t.text = datos.titulo
	t.size = Vector2(size.x, 50)
	t.position.y = 100
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 27)
	t.add_theme_color_override("font_color", datos.color)
	add_child(t)

	var d := Label.new()
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.add_theme_font_size_override("font_size", 18)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.text = datos.texto
	d.position = Vector2(48, 161)
	d.size = Vector2(size.x - 96, 96)
	add_child(d)

	var stats := Label.new()
	stats.text = "Alma: %d   Sospecha: %d" % [Estado.alma, Estado.sospecha]
	stats.size = Vector2(size.x, 20)
	stats.position.y = 250
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 18)
	stats.add_theme_color_override("font_color", Color(0.6, 0.6, 0.6))
	add_child(stats)

	var p := Label.new()
	p.text = "Presiona ENTER para volver a empezar"
	p.size = Vector2(size.x, 20)
	p.position.y = 300
	p.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_theme_font_size_override("font_size", 18)
	add_child(p)
	var seg := (Time.get_ticks_msec() - Estado.tiempo_inicio) / 1000
	stats.text += "   Tiempo: %d:%02d" % [seg / 60, seg % 60]
	if datos.get("creditos", false):
		Sonido.ambiente("amanecer")
		Sonido.tocar("campana")
		p.visible = false
		_creditos(p)
	else:
		Sonido.ambiente("criptas")
		Sonido.tocar("descubierto", 0.6)
		get_tree().create_timer(1.0, false).timeout.connect(func(): _listo = true)


func _creditos(aviso: Label) -> void:
	await get_tree().create_timer(4.0, false).timeout
	var c := Label.new()
	c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	c.text = CREDITOS
	c.size = Vector2(size.x - 96, 590)
	c.position = Vector2(48, size.y)
	c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_theme_font_size_override("font_size", 18)
	c.add_theme_color_override("font_color", Color(0.9, 0.85, 0.75))
	var fondo := ColorRect.new()
	fondo.color = Color(0, 0, 0, 0)
	fondo.size = size
	add_child(fondo)
	add_child(c)
	var t := create_tween()
	t.tween_property(fondo, "color:a", 0.92, 1.0)
	t.tween_property(c, "position:y", -420.0, 18.0)
	_listo = true
	aviso.visible = true
	aviso.position.y = size.y - 54
	move_child(aviso, -1)
	await t.finished


const CREDITOS := """Puchukai Rumi

Basado en la leyenda de Cantuña
Quito, 1574


EQUIPO

Wesly Paul Pinela Piza — Programación
Luis Fabiano Mucarsel Farías — Mecánicas
Chelcea Lilibeth Jimenez Zambrano — Arte
Joshua Francisco Vizuete Malavé — Historia y audio


PyWeekend 19
ESPOL


Yupaychani. Gracias por jugar.
Shuk rumi illanmi: falta una piedra. Y así se quedará.


Arte y música de los materiales del proyecto.


PALABRAS EN KICHWA
Achachay: ¡qué frío!  ·  Arrarray: ¡quema!
Ayayay: ¡qué dolor!  ·  Supay: diablo
Rumi: piedra  ·  Inti: sol  ·  Taita: padre, señor
Wawki: hermano  ·  Yanapaway: ayúdame
Yupaychani: gracias  ·  Shunku: corazón"""


func _process(_delta: float) -> void:
	if _listo and Input.is_action_just_pressed("aceptar") and not Juego.en_transicion:
		_listo = false
		Juego.nueva_partida()
