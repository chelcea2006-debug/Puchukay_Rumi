
extends Interactable

@export_multiline var letter_content: String = ""

var has_been_read: bool = false


func interact(actor: Node) -> void:

	if not can_interact(actor):
		return

	print("Cantuña está leyendo la carta.")

	print(letter_content)

	has_been_read = true
