extends RefCounted
## Alterna la intervención de un personaje y la respuesta de Cantuña.

const DialogoDatos := preload("res://scripts/objetos/dialogo_datos.gd")


## Devuelve false si una decisión ya condujo a un final.
static func resolver(ruta: String) -> bool:
	var datos := DialogoDatos.cargar(ruta)
	var turnos: Array = datos.get("turnos", [])
	for i in turnos.size():
		var turno: Dictionary = turnos[i]
		var sonido: String = turno.get("sonido", "")
		if sonido != "":
			Sonido.tocar(sonido)
		var opciones: Array[Dictionary] = []
		var nombres: Array[String] = []
		for opcion in turno.get("opciones", []):
			var condicion: String = opcion.get("clausula", "")
			if condicion != "" and condicion not in Estado.clausulas:
				continue
			if not DialogoDatos.cumple(opcion.get("cuando", {})):
				continue
			opciones.append(opcion)
			nombres.append(opcion["texto"])

		var quien: String = turno.get("hablante", "")
		var pregunta: String = turno.get("texto", "")
		if datos.get("mostrar_ronda", false):
			quien += "  ·  %d/%d" % [i + 1, turnos.size()]
		if opciones.is_empty():
			await Juego.decir([[quien, pregunta]])
			continue
		var elegido := await Juego.preguntar(quien, pregunta, nombres)
		var respuesta := opciones[elegido]
		Estado.sospecha += int(respuesta.get("sospecha", 0))
		Estado.alma += int(respuesta.get("alma", 0))
		var flag: String = respuesta.get("flag", "")
		if flag != "":
			Estado.poner_flag(flag)
		await Juego.decir(respuesta.get("lineas", []))
		if Juego.revisar_final():
			return false
	return true
