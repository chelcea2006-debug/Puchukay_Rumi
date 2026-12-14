extends Node2D
## Alucinaciones cuando el Alma está baja (59–30): sombras y susurros falsos.
## Con Alma < 30 son más frecuentes. Las agrega nivel.gd automáticamente.

var _espera := 6.0


func _process(delta: float) -> void:
	if not Juego.jugador_puede_moverse():
		return
	_espera -= delta
	if _espera > 0:
		return
	_espera = randf_range(5.0, 10.0) if Estado.nivel_alma() == 1 else randf_range(2.5, 5.0)
	var jugador := get_tree().get_first_node_in_group("jugador") as Node2D
	if jugador == null:
		return
	if randf() < 0.5:
		_sombra(jugador.global_position + Vector2.from_angle(randf() * TAU) * randf_range(50, 90))
	else:
		_susurro(jugador.global_position + Vector2(randf_range(-40, 40), -30))


func _sombra(pos: Vector2) -> void:
	var s := preload("res://scripts/objetos/figura.gd").new()
	s.solido = false
	s.color_cuerpo = Color(0, 0, 0, 0.8)
	s.color_ojos = Color(1, 0.1, 0.1)
	s.alto = 22
	s.global_position = pos
	s.modulate.a = 0
	get_parent().add_child(s)
	var t := s.create_tween()
	t.tween_property(s, "modulate:a", 0.8, 0.4)
	t.tween_interval(0.5)
	t.tween_property(s, "modulate:a", 0.0, 0.2)
	t.tween_callback(s.queue_free)


func _susurro(pos: Vector2) -> void:
	Sonido.tocar("susurro", randf_range(0.8, 1.2))
	var l := Label.new()
	l.text = ["Cantuña…", "…dámela…", "…ríndete…", "…es mío…", "…¿dónde está?…"].pick_random()
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", Color(0.8, 0.2, 0.2))
	l.global_position = pos
	l.modulate.a = 0
	get_parent().add_child(l)
	var t := l.create_tween()
	t.tween_property(l, "modulate:a", 0.9, 0.5)
	t.parallel().tween_property(l, "position:y", pos.y - 10, 1.5)
	t.tween_property(l, "modulate:a", 0.0, 0.5)
	t.tween_callback(l.queue_free)
