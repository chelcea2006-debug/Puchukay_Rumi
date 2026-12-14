extends Control
## Enciende el tubo y conserva el juego dentro de la pantalla de la TV.

const BRILLO_MIN := 0.65
const BRILLO_MAX := 1.45

@onready var pantalla: SubViewportContainer = $MarcoPantalla/screen_container
@onready var viewport: SubViewport = pantalla.get_node("RPGViewport")
@onready var tubo: ShaderMaterial = pantalla.material
var _brillo_tv: ShaderMaterial  ## La luz de la pantalla sobre la carcasa (ui/tv_brillo.gdshader)
var _led: ShaderMaterial        ## Letras de INICIAR que brillan con la TV apagada (ui/boton_led.gdshader)
@onready var prologo: Control = viewport.get_node("Prologo")
@onready var texto: Label = prologo.get_node("Texto")
@onready var boton: TextureButton = $tv_button
@onready var estatica: AudioStreamPlayer = $Estatica
@onready var _estatica_reposo: float = tubo.get_shader_parameter("estatica")

var encendida := false
var iniciada := false
var _apertura_actual := 0.0
var _inicio_pausa := 0


func _ready() -> void:
	_preparar_brillo_tv()
	Juego.registrar(viewport.get_node("Escena"), viewport.get_node("HUD"),
		viewport.get_node("Dialogo"), viewport.get_node("Fade"))
	Juego.reinicio_solicitado.connect(_iniciar_partida)
	boton.pressed.connect(_on_tv_button_pressed)
	$Volumen.inicializar(Sonido.volumen)
	var brillo: float = tubo.get_shader_parameter("brillo")
	$Brillo.inicializar(inverse_lerp(BRILLO_MIN, BRILLO_MAX, brillo) * 100.0)
	# Tráiler: el juego se juega solo según un guion (scripts/trailer.gd)
	if OS.has_feature("trailer") or "--trailer" in OS.get_cmdline_user_args():
		iniciada = true
		boton.disabled = true
		add_child(preload("res://scripts/trailer.gd").new())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pantalla_completa"):
		get_viewport().set_input_as_handled()
		_pantalla_completa()
	elif not iniciada and event.is_action_pressed("aceptar") and not event.is_echo():
		get_viewport().set_input_as_handled()
		_on_tv_button_pressed()


func _on_tv_button_pressed() -> void:
	if not iniciada:
		iniciada = true
		encendida = true
		_iniciar_partida()
		return

	encendida = not encendida
	get_tree().paused = not encendida
	Sonido.pausar(not encendida)
	if estatica.playing:
		estatica.stream_paused = not encendida
	boton.tooltip_text = "Apagar TV" if encendida else "Encender TV"
	tubo.set_shader_parameter("encendido", _apertura_actual if encendida else 0.0)
	if _brillo_tv:
		_brillo_tv.set_shader_parameter("encendido", _apertura_actual if encendida else 0.0)
	_poner_led(0.0 if encendida else 1.0)
	if encendida:
		Estado.tiempo_inicio += Time.get_ticks_msec() - _inicio_pausa
	else:
		_inicio_pausa = Time.get_ticks_msec()


func _iniciar_partida() -> void:
	boton.tooltip_text = "Apagar TV"
	Juego.en_cinematica = true
	Juego.limpiar_partida()
	prologo.show()
	texto.modulate.a = 0.0
	_apertura(0.0)
	var ruido_prologo := maxf(0.035, _estatica_reposo)
	tubo.set_shader_parameter("estatica", 1.0)
	Sonido.tocar("encendido")
	estatica.volume_db = -12.0
	estatica.play()

	var encendido := get_tree().create_tween().bind_node(viewport)
	encendido.tween_method(_apertura, 0.0, 0.27, 0.16)
	encendido.tween_method(_apertura, 0.27, 1.0, 0.42).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	encendido.tween_interval(1.9)
	encendido.tween_method(_ruido, 1.0, ruido_prologo, 0.47)
	encendido.parallel().tween_property(estatica, "volume_db", -48.0, 0.47)
	await encendido.finished
	estatica.stop()

	var relato := get_tree().create_tween().bind_node(viewport)
	relato.tween_property(texto, "modulate:a", 1.0, 0.55)
	relato.tween_interval(4.2)
	relato.tween_property(texto, "modulate:a", 0.0, 0.85)
	relato.parallel().tween_method(_ruido, ruido_prologo, _estatica_reposo, 0.85)
	await relato.finished
	tubo.set_shader_parameter("estatica", _estatica_reposo)
	await Juego.fade.oscurecer(0.18)
	prologo.hide()
	Juego.en_cinematica = false
	await Juego.cambiar_escena(Datos.NIVEL_1)


func _apertura(valor: float) -> void:
	_apertura_actual = valor
	tubo.set_shader_parameter("encendido", valor if encendida else 0.0)
	if _brillo_tv:
		_brillo_tv.set_shader_parameter("encendido", valor if encendida else 0.0)
	_poner_led((1.0 - clampf(valor * 3.0, 0.0, 1.0)) if encendida else 1.0)


func _ruido(valor: float) -> void:
	tubo.set_shader_parameter("estatica", valor)


func _cambiar_volumen(valor: float) -> void:
	Sonido.volumen = valor


func _cambiar_brillo(valor: float) -> void:
	tubo.set_shader_parameter("brillo", lerpf(BRILLO_MIN, BRILLO_MAX, valor / 100.0))
	_intensidad_brillo(valor)


## La perilla de brillo también cambia cuánto ilumina la pantalla a la carcasa.
func _intensidad_brillo(valor: float) -> void:
	if _brillo_tv:
		_brillo_tv.set_shader_parameter("intensidad", lerpf(0.15, 2.0, valor / 100.0))


func _pantalla_completa() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


## La pantalla ilumina la carcasa de la TV con lo que está mostrando.
func _preparar_brillo_tv() -> void:
	var carcasa := get_node_or_null("Carcasa/TextureRect") as TextureRect
	if carcasa == null:
		return
	_brillo_tv = ShaderMaterial.new()
	_brillo_tv.shader = preload("res://scripts/ui/tv_brillo.gdshader")
	_brillo_tv.set_shader_parameter("pantalla", viewport.get_texture())
	# Hueco de la pantalla dentro de la imagen de la TV (en píxeles de la imagen: 28,26 → 285,248)
	var tam := carcasa.texture.get_size()
	_brillo_tv.set_shader_parameter("tam_textura", tam)
	_brillo_tv.set_shader_parameter("rect_pantalla", Vector4(28.0 / tam.x, 26.0 / tam.y, 257.0 / tam.x, 222.0 / tam.y))
	carcasa.material = _brillo_tv
	_intensidad_brillo(inverse_lerp(BRILLO_MIN, BRILLO_MAX, tubo.get_shader_parameter("brillo")) * 100.0)
	_led = ShaderMaterial.new()
	_led.shader = preload("res://scripts/ui/boton_led.gdshader")
	boton.material = _led
	_poner_led(0.0 if encendida else 1.0)


func _poner_led(valor: float) -> void:
	if _led:
		_led.set_shader_parameter("led", valor)
