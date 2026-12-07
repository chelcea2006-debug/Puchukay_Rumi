extends Control

@export var tv_button: BaseButton
@export var screen_container: SubViewportContainer
@export var rpg_world: Node

var is_on: bool = false

func _ready() -> void:
	if tv_button:
		tv_button.pressed.connect(_on_tv_button_pressed)
	_apply_power_state(false)


func _on_tv_button_pressed() -> void:
	is_on = not is_on
	_apply_power_state(is_on)

func _apply_power_state(powered_on: bool) -> void:
	if screen_container:
		screen_container.visible = powered_on
	if rpg_world:
		rpg_world.process_mode = Node.PROCESS_MODE_INHERIT if powered_on else Node.PROCESS_MODE_DISABLED
	
