extends Control
## Cada deslizador nombra el parámetro del material en sus metadatos.

var _material: ShaderMaterial


func conectar_material(material_crt: ShaderMaterial) -> void:
	_material = material_crt
	for fila in $Panel/Sliders.get_children():
		var deslizador: HSlider = fila.get_node("Control")
		var parametro: StringName = deslizador.get_meta("uniforme")
		var actual: Variant = _material.get_shader_parameter(parametro)
		if actual is float:
			deslizador.set_value_no_signal(actual)
		else:
			_ajustar(deslizador.value, parametro)
		deslizador.value_changed.connect(_ajustar.bind(parametro))


func _ajustar(valor: float, parametro: StringName) -> void:
	_material.set_shader_parameter(parametro, valor)


func _mostrar_panel() -> void:
	$Panel.visible = not $Panel.visible
