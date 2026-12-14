extends Node2D

@onready var cama: Sprite2D = $Cama
@onready var durmiendo: AnimatedSprite2D = $CamaAnimada
@onready var levantandose: AnimatedSprite2D = $SalirDeCama
@onready var vistiendose: AnimatedSprite2D = $PonerseGorra
@onready var gorra: Sprite2D = $Gorra


## Deja a Cantuña dormido en la cama (primer fotograma) desde el primer cuadro del nivel,
## para que no aparezca de la nada cuando empieza la animación.
func mostrar_durmiendo() -> void:
	cama.hide()
	gorra.show()
	durmiendo.show()
	durmiendo.animation = &"dormir"
	durmiendo.frame = 0
	durmiendo.stop()


func reproducir() -> void:
	mostrar_durmiendo()
	durmiendo.play(&"dormir")
	await durmiendo.animation_finished
	durmiendo.play(&"despertar")
	await durmiendo.animation_finished
	durmiendo.hide()
	levantandose.show()
	levantandose.play(&"salir")
	await levantandose.animation_finished
	levantandose.hide()
	cama.show()
	# El primer fotograma de este tramo ya contiene la gorra en el piso.
	gorra.hide()
	vistiendose.show()
	vistiendose.play(&"gorra")
	await vistiendose.animation_finished
	vistiendose.hide()
