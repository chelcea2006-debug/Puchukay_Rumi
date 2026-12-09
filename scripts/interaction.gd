class_name Interactable
extends Area2D

@export var prompt_text: String = "Interactuar"

@export var interaction_priority: int = 0

@export var starts_enabled: bool = true

@onready var prompt_label: Label = get_node_or_null(
    "PromptLabel"
) as Label

var is_enabled: bool = true


func _ready() -> void:
	is_enabled = starts_enabled

	# Este objeto puede ser detectado por otras Area2D,
	# pero no necesita detectar otros objetos.
	monitoring = false
	monitorable = true

	if prompt_label:
		prompt_label.visible = false


# Comprueba si el actor puede interactuar.
func can_interact(actor: Node) -> bool:
	return is_enabled


# Acción que se ejecuta al pulsar Interactuar.
# Los objetos específicos reemplazarán esta función.
func interact(actor: Node) -> void:
	pass


# Muestra u oculta la indicación de interacción.
func set_focused(value: bool) -> void:
	if prompt_label == null:
		return
	#print("sale la e")
	prompt_label.text = "[E] " + prompt_text
	prompt_label.visible = value and is_enabled


# Permite activar y desactivar el objeto.
func set_enabled(value: bool) -> void:
	is_enabled = value
	#print("se quita la e")
	if not is_enabled:
		set_focused(false)
