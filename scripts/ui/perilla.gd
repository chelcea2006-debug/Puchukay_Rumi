extends Range
## Arrastre relativo vertical de una perilla. Shift permite ajustes precisos.

@export_range(0.1, 2.0, 0.05) var sensibilidad := 0.55

@onready var indicador: Sprite2D = $Indicador
@onready var rotulo: Label = $Rotulo

var _arrastrando := false
var _modo_anterior := Input.MOUSE_MODE_VISIBLE
var _origen_mouse := Vector2.ZERO


func _ready() -> void:
	set_process_input(false)
	value_changed.connect(_girar)
	_girar(value)


func inicializar(valor: float) -> void:
	set_value_no_signal(valor)
	_girar(value)


func _girar(_valor: float) -> void:
	indicador.rotation_degrees = lerpf(-135.0, 135.0, ratio)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		_origen_mouse = get_viewport().get_mouse_position()
		_modo_anterior = Input.mouse_mode
		_arrastrando = true
		set_process_input(true)
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		accept_event()


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		var factor := sensibilidad * (0.2 if event.shift_pressed else 1.0)
		value -= event.screen_relative.y * factor
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		_soltar(true)
		get_viewport().set_input_as_handled()


func _soltar(volver_al_cursor: bool) -> void:
	if not _arrastrando:
		return
	_arrastrando = false
	set_process_input(false)
	Input.mouse_mode = _modo_anterior
	if volver_al_cursor:
		get_viewport().warp_mouse(_origen_mouse)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_soltar(false)


func _exit_tree() -> void:
	_soltar(false)


func _get_tooltip(_posicion: Vector2) -> String:
	return "%s · %.1f / 100" % [rotulo.text, value]
