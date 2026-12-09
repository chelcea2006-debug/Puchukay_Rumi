class_name PlayerInteractor
extends Area2D

@export var actor_path: NodePath = NodePath("..")

var actor: Node2D

var nearby_objects: Array[Interactable] = []

var current_target: Interactable = null


func _ready() -> void:

	actor = get_node(actor_path) as Node2D

	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)


# Actualiza el objeto seleccionado.
func _physics_process(_delta: float) -> void:
	update_current_target()


# Registrar objetos que entran en el detector.
func _on_area_entered(area: Area2D) -> void:
	print("entro")
	var target := area as Interactable

	if target == null:
		return

	if not nearby_objects.has(target):
		nearby_objects.append(target)


# Eliminar objetos que salen del detector.
func _on_area_exited(area: Area2D) -> void:
	print("salio")
	var target := area as Interactable

	if target == null:
		return

	nearby_objects.erase(target)

	if current_target == target:
		target.set_focused(false)
		current_target = null


# Seleccionar el mejor objeto disponible.
func update_current_target() -> void:

	var best_target: Interactable = null

	var best_priority: int = -1000000
	var best_distance: float = INF

	for target in nearby_objects.duplicate():

		if not is_instance_valid(target):
			nearby_objects.erase(target)
			continue

		if not target.can_interact(actor):
			continue

		var distance := actor.global_position.distance_squared_to(
			target.global_position
		)

		var has_higher_priority = (
			target.interaction_priority > best_priority
		)

		var same_priority_but_closer = (
			target.interaction_priority == best_priority
			and distance < best_distance
		)

		if best_target == null or has_higher_priority \
		or same_priority_but_closer:

			best_target = target
			best_priority = target.interaction_priority
			best_distance = distance


	# Actualizar el objeto seleccionado.
	if best_target != current_target:

		if is_instance_valid(current_target):
			current_target.set_focused(false)

		current_target = best_target

		if is_instance_valid(current_target):
			current_target.set_focused(true)


# Recibir la pulsación de E.
func _unhandled_input(event: InputEvent) -> void:

	if event.is_action_pressed("interact") and not event.is_echo():

		if is_instance_valid(current_target):

			current_target.interact(actor)

			get_viewport().set_input_as_handled()


# Actualizar la dirección del detector.
func set_facing_direction(direction: Vector2) -> void:

	if direction == Vector2.ZERO:
		return

	position = direction.normalized() * 12.0
