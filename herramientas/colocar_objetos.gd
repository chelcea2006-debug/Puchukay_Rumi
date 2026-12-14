extends SceneTree
## Herramienta: calcula dónde poner los instrumentos y objetos de cada nivel (junto a paredes y
## esquinas) y los imprime. herramientas/colocar_objetos.py los escribe como NODOS en las escenas,
## para poder moverlos a mano desde el árbol de nodos.
##   godot --headless --path . -s herramientas/colocar_objetos.gd
const NIVELES := ["res://escenas/niveles/nivel1_taller.tscn", "res://escenas/niveles/nivel2_cantera.tscn",
	"res://escenas/niveles/nivel3_criptas.tscn", "res://escenas/niveles/nivel4_atrio.tscn"]

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	for ruta in NIVELES:
		var escena: Node2D = load(ruta).instantiate()
		escena.set_script(null)  # sin lógica del nivel: solo el mapa
		root.add_child(escena)
		for i in 3:
			await physics_frame
		var viejo := escena.get_node_or_null("Instrumentos")
		if viejo:
			viejo.free()
		Escenario.repartir_objetos(escena)
		var cont := escena.get_node_or_null("Instrumentos")
		if cont:
			for s in cont.get_children():
				print("OBJ|%s|%s|%d|%d|%s" % [ruta, s.texture.resource_path, roundi(s.position.x), roundi(s.position.y), s.flip_h])
		escena.queue_free()
		await process_frame
	quit()
