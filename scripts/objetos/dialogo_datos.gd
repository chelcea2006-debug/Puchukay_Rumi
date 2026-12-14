extends RefCounted
## Lee diálogos editables. Aplica la primera variante cuyas condiciones se cumplan.

static func cargar(ruta: String) -> Dictionary:
	var archivo := FileAccess.open(ruta, FileAccess.READ)
	if archivo == null:
		push_error("No se pudo abrir el diálogo: %s" % ruta)
		return {}
	var json := JSON.new()
	if json.parse(archivo.get_as_text()) != OK or not json.data is Dictionary:
		push_error("Diálogo JSON inválido: %s (línea %d)" % [ruta, json.get_error_line()])
		return {}
	return json.data


static func variante(ruta: String) -> Dictionary:
	for entrada in cargar(ruta).get("variantes", []):
		var cuando: Dictionary = entrada.get("cuando", {})
		if cumple(cuando):
			return entrada
	return {}


static func cumple(cuando: Dictionary) -> bool:
	for flag in cuando.get("flags", {}):
		if Estado.flag(flag) != cuando.flags[flag]:
			return false
	return Estado.sospecha >= cuando.get("sospecha_min", 0)
