extends Interactable

@export var character_name: String = "NPC"

@export var dialogue_id: StringName

func interact(actor: Node) -> void:

	if not can_interact(actor):
		return

	print("Iniciando conversación con: ", character_name)

	print("Diálogo: ", dialogue_id)
