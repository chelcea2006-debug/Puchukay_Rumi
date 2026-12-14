extends CanvasLayer
## Fundidos a negro y destellos para las transiciones.

var rect := ColorRect.new()


func _ready() -> void:
	layer = 50
	rect.color = Color.BLACK
	rect.modulate.a = 0.0
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func oscurecer(tiempo := 0.35) -> void:
	rect.color = Color.BLACK
	var t := create_tween()
	t.tween_property(rect, "modulate:a", 1.0, tiempo)
	await t.finished


func aclarar(tiempo := 0.35) -> void:
	var t := create_tween()
	t.tween_property(rect, "modulate:a", 0.0, tiempo)
	await t.finished


func destello(color := Color.WHITE, veces := 2) -> void:
	rect.color = color
	for i in veces:
		var t := create_tween()
		t.tween_property(rect, "modulate:a", 0.8, 0.06)
		t.tween_property(rect, "modulate:a", 0.0, 0.1)
		await t.finished
	rect.color = Color.BLACK
