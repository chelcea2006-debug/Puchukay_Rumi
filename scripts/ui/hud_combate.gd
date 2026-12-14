extends Control
## Parte de la HUD para el combate en tiempo real:
##  - Abajo a la derecha: las habilidades con su tecla y su recarga.
##  - Arriba al centro: la barra del jefe (Capataz, Lucifer) cuando hay pelea.
##  - Un cartel de aviso corto para instrucciones ("¡AHORA! Corta la cuerda").
## La crea hud.gd. Se usa desde los niveles con Juego.hud.combate.mostrar_jefe(...).

const ICONOS := {
	"orar": null,
	"farol": preload("res://resources/Export/Ui/items/Farol.png"),
	"agua": preload("res://resources/Export/Ui/items/Agua bendita.png"),
	"rodar": null,
}
const TECLAS := {"orar": "J", "farol": "K", "agua": "L", "rodar": "ESP"}

var _jefe_nombre := ""
var _jefe_valor := 0.0
var _jefe_max := 1.0
var _jefe_color := Color(0.85, 0.2, 0.15)
var _jefe_etiqueta := ""
var _aviso := ""
var _aviso_t := 0.0
var _fuente: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_fuente = get_theme_default_font()


func mostrar_jefe(nombre: String, maximo: float, etiqueta := "", color := Color(0.85, 0.2, 0.15)) -> void:
	_jefe_nombre = nombre
	_jefe_max = maxf(maximo, 1.0)
	_jefe_valor = maximo
	_jefe_etiqueta = etiqueta
	_jefe_color = color


func actualizar_jefe(valor: float) -> void:
	_jefe_valor = valor


func ocultar_jefe() -> void:
	_jefe_nombre = ""


func avisar(texto: String, segundos := 2.5) -> void:
	_aviso = texto
	_aviso_t = segundos


func _process(delta: float) -> void:
	_aviso_t = maxf(_aviso_t - delta, 0.0)
	queue_redraw()


## Zona segura: el tubo de la TV (shader + marco) recorta los bordes de la pantalla.
## Mismos márgenes que usa el panel de Vida/Alma/Sospecha (hud.gd: 48, 40).
const MARGEN := Vector2(48, 40)


func _draw() -> void:
	var tam := get_viewport_rect().size
	if _jefe_nombre != "":
		var ancho := minf(170.0, tam.x * 0.36)
		var x := tam.x - ancho - MARGEN.x
		var y := MARGEN.y + 12.0
		draw_string(_fuente, Vector2(x, y), _jefe_nombre, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 0.9, 0.8))
		if _jefe_etiqueta != "":
			draw_string(_fuente, Vector2(x, y), _jefe_etiqueta, HORIZONTAL_ALIGNMENT_RIGHT, ancho, 9, Color(0.8, 0.75, 0.7))
		draw_rect(Rect2(x - 1, y + 5, ancho + 2, 9), Color(0, 0, 0, 0.8))
		draw_rect(Rect2(x, y + 6, ancho * clampf(_jefe_valor / _jefe_max, 0, 1), 7), _jefe_color)
		draw_rect(Rect2(x - 1, y + 5, ancho + 2, 9), Color(0.7, 0.6, 0.55), false, 1.0)

	if _aviso_t > 0 and _aviso != "":
		var a := clampf(_aviso_t * 2.0, 0, 1)
		# Se parte en varias líneas si no cabe dentro de la zona segura de la TV
		var max_w := tam.x - MARGEN.x * 2.0 - 16.0
		var una := _fuente.get_string_size(_aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 9).x
		var w := minf(una, max_w) + 16.0
		var tam_txt := _fuente.get_multiline_string_size(_aviso, HORIZONTAL_ALIGNMENT_CENTER, max_w, 9)
		var r := Rect2(((tam.x - w) / 2.0), tam.y * 0.62, w, tam_txt.y + 10.0)
		draw_rect(r, Color(0, 0, 0, 0.75 * a))
		draw_multiline_string(_fuente, r.position + Vector2(8, 13), _aviso, HORIZONTAL_ALIGNMENT_CENTER, w - 16.0, 9, -1, Color(1, 0.9, 0.6, a))

	if not Estado.tiene_herramientas or not get_parent().visible:
		return
	var j := get_tree().get_first_node_in_group("jugador")
	if j == null or j.get("habilidades") == null:
		return
	var esp: Dictionary = j.habilidades.espera
	var lista := ["orar", "farol", "agua", "rodar"]
	var lado := 30.0
	var x0 := tam.x - (lado + 6) * lista.size() + 6 - MARGEN.x
	var y0 := tam.y - lado - MARGEN.y
	for i in lista.size():
		var id: String = lista[i]
		var r := Rect2(x0 + i * (lado + 6), y0, lado, lado)
		draw_rect(r, Color(0, 0, 0, 0.6))
		draw_rect(r, Color(0.6, 0.55, 0.5), false, 1.0)
		var icono: Texture2D = ICONOS[id]
		if icono:
			draw_texture_rect(icono, Rect2(r.position + Vector2(7, 5), Vector2(16, 16)), false)
		else:
			var c := r.get_center() + Vector2(0, -3)
			if id == "orar":
				draw_line(c + Vector2(0, -6), c + Vector2(0, 6), Color(1, 0.9, 0.6), 2.0)
				draw_line(c + Vector2(-4, -2), c + Vector2(4, -2), Color(1, 0.9, 0.6), 2.0)
			else:
				draw_arc(c, 5, 0, TAU * 0.8, 12, Color(0.7, 0.9, 1.0), 2.0)
		# recarga
		var total := {"orar": Datos.ORAR_ESPERA, "farol": Datos.FAROL_ESPERA, "agua": 0.8, "rodar": Datos.RODAR_ESPERA}[id] as float
		var falta: float = esp.get(id, 0.0) if id != "rodar" else j._rodar_espera
		if falta > 0:
			draw_rect(Rect2(r.position, Vector2(lado, lado * clampf(falta / maxf(total, 0.01), 0, 1))), Color(0, 0, 0, 0.6))
		var sin_carga := (id == "farol" and Estado.aceite <= 0) or (id == "agua" and Estado.agua_bendita <= 0)
		if sin_carga:
			draw_rect(r, Color(0.3, 0, 0, 0.55))
		draw_string(_fuente, r.position + Vector2(2, lado - 2), TECLAS[id], HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(1, 1, 1))
		var n := ""
		if id == "farol":
			n = str(Estado.aceite)
		elif id == "agua":
			n = str(Estado.agua_bendita)
		if n != "":
			draw_string(_fuente, r.position + Vector2(0, lado - 2), n, HORIZONTAL_ALIGNMENT_RIGHT, lado - 2, 9, Color(1, 0.85, 0.4))
