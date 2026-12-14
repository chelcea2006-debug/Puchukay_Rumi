extends CanvasLayer
## Las 3 barras (Vida, Alma, Sospecha) y las herramientas.
## Se actualiza sola con la señal Estado.cambio.

const BARRA_VIDA := preload("res://resources/Export/Ui/healthbar.png")

var barras := {}
var panel: PanelContainer
var herramientas: HBoxContainer = preload("res://escenas/ui/herramientas.tscn").instantiate()
var combate: Control  ## Habilidades, barra del jefe y avisos (hud_combate.gd)


func _ready() -> void:
	layer = 10
	panel = PanelContainer.new()
	# Margen de la máscara CRT con la abertura más estrecha.
	panel.position = Vector2(48, 40)
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0, 0, 0, 0.55)
	estilo.set_corner_radius_all(3)
	estilo.content_margin_left = 6
	estilo.content_margin_right = 6
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	panel.add_theme_stylebox_override("panel", estilo)
	add_child(panel)

	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", 2)
	panel.add_child(caja)

	_crear_barra(caja, "vida", "VIDA", Color(0.8, 0.15, 0.15))
	_crear_barra(caja, "alma", "ALMA", Color(0.55, 0.75, 1.0))
	_crear_barra(caja, "sospecha", "SOSPECHA", Color(0.95, 0.65, 0.1))

	caja.add_child(herramientas)

	combate = preload("res://scripts/ui/hud_combate.gd").new()
	add_child(combate)

	Estado.cambio.connect(actualizar)
	actualizar()


func _crear_barra(padre: Node, id: String, texto: String, color: Color) -> void:
	var fila := HBoxContainer.new()
	padre.add_child(fila)
	var etiqueta := Label.new()
	etiqueta.text = texto
	etiqueta.custom_minimum_size.x = 64
	etiqueta.add_theme_font_size_override("font_size", 9)
	fila.add_child(etiqueta)

	var barra := ProgressBar.new()
	barra.custom_minimum_size = Vector2(76, 9)
	barra.max_value = 100
	barra.show_percentage = false
	var fondo := StyleBoxFlat.new()
	fondo.bg_color = Color(0.1, 0.08, 0.08)
	fondo.border_color = Color(0.6, 0.55, 0.5)
	fondo.set_border_width_all(1)
	var relleno := StyleBoxFlat.new()
	relleno.bg_color = color
	barra.add_theme_stylebox_override("background", fondo)
	barra.add_theme_stylebox_override("fill", relleno)
	barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila.add_child(barra)

	var numero := Label.new()
	numero.custom_minimum_size.x = 24
	numero.add_theme_font_size_override("font_size", 9)
	fila.add_child(numero)
	barras[id] = {"barra": barra, "numero": numero}


func actualizar() -> void:
	for id in barras:
		var valor: int = Estado.get(id)
		var b: ProgressBar = barras[id].barra
		var anterior := b.value
		create_tween().tween_property(b, "value", float(valor), 0.25)
		barras[id].numero.text = str(valor)
		if valor < anterior and id == "vida":
			_sacudir(b)
	herramientas.visible = Estado.tiene_herramientas
	herramientas.get_node("Aceite/Cantidad").text = "×%d" % Estado.aceite
	herramientas.get_node("AguaBendita/Cantidad").text = "×%d" % Estado.agua_bendita
	herramientas.get_node("Rosario/Cantidad").text = "×%d" % Estado.rosario


func _sacudir(nodo: Control) -> void:
	var base := nodo.position
	var t := create_tween()
	for i in 3:
		t.tween_property(nodo, "position", base + Vector2(2, 0), 0.03)
		t.tween_property(nodo, "position", base - Vector2(2, 0), 0.03)
	t.tween_property(nodo, "position", base, 0.03)


## Si Cantuña camina por detrás de la HUD, la HUD se vuelve transparente.
func _process(_delta: float) -> void:
	if panel == null or not visible:
		return
	var j := get_tree().get_first_node_in_group("jugador") as Node2D
	var objetivo := 1.0
	if j and j.is_inside_tree():
		var p := j.get_global_transform_with_canvas().origin
		if panel.get_rect().grow(16).has_point(p):
			objetivo = 0.25
	panel.modulate.a = move_toward(panel.modulate.a, objetivo, 0.08)
