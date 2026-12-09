extends Node

signal estadisticas_cambiadas
signal recursos_cambiados
signal progreso_cambiado
signal aviso_solicitado(texto: String)
signal reaparicion_solicitada(nivel: StringName, posicion: Vector2)
signal condenacion(motivo: StringName)

enum Hito {
	LEER_CARTA, RECONSTRUIR_PLANOS, FIRMAR_PACTO, RECOGER_HERRAMIENTAS,
	ROBAR_PIEDRA, ESCONDER_PIEDRA, LLEGAR_AL_ATRIO, QUITAR_PIEDRA_FALSA,
	RESISTIR, AMANECER
}
enum Piedra { SIN_RECOGER, EN_POSESION, ESCONDIDA }
enum Herramienta { FAROL, AGUA_BENDITA, ROSARIO }

const MAXIMO := 100
const TOTAL_CAMPANADAS := 6
const PAGINAS: Array[StringName] = [
	&"contrato_pagina_01", &"contrato_pagina_02", &"contrato_pagina_03"
]
const OBJETIVOS := [
	"Lee la carta.", "Reconstruye los planos.", "Firma el pacto.",
	"Recoge las herramientas.", "Roba la piedra marcada.",
	"Esconde la piedra en el nicho.", "Llega al atrio.", "Retira la piedra falsa.",
	"Resiste hasta el amanecer.", "Ha amanecido."
]

var vida := MAXIMO
var alma := MAXIMO
var sospecha := 0
var aceite := 0
var agua_bendita := 0
var rosario := 0

var hito: Hito = Hito.LEER_CARTA
var piedra: Piedra = Piedra.SIN_RECOGER
var campanadas := 0
var nivel_actual: StringName = &""
var motivo_condena: StringName = &""

var _herramientas: Dictionary = {}
var _altares_usados: Dictionary = {}
var _paginas_leidas: Dictionary = {}
var _decisiones: Dictionary = {}
var _checkpoint := Vector2.ZERO


func reiniciar_partida() -> void:
	vida = MAXIMO
	alma = MAXIMO
	sospecha = 0
	aceite = 0
	agua_bendita = 0
	rosario = 0
	hito = Hito.LEER_CARTA
	piedra = Piedra.SIN_RECOGER
	campanadas = 0
	nivel_actual = &""
	motivo_condena = &""
	_herramientas.clear()
	_altares_usados.clear()
	_paginas_leidas.clear()
	_decisiones.clear()
	_checkpoint = Vector2.ZERO
	estadisticas_cambiadas.emit()
	recursos_cambiados.emit()
	progreso_cambiado.emit()
	aviso_solicitado.emit("")


func partida_activa() -> bool:
	return motivo_condena == &"" and hito != Hito.AMANECER


func recibir_dano(cantidad: int) -> void:
	if cantidad <= 0 or not partida_activa():
		return
	if cantidad < vida:
		vida -= cantidad
		estadisticas_cambiadas.emit()
		return
	if rosario > 0:
		rosario -= 1
		vida = 1
		estadisticas_cambiadas.emit()
		recursos_cambiados.emit()
		mostrar_aviso("El rosario te salvó.")
		return
	revivir()


func revivir() -> void:
	if not partida_activa():
		return
	alma = maxi(alma - 25, 0)
	if alma == 0:
		vida = 0
		_publicar_estadisticas()
		return
	vida = 50
	estadisticas_cambiadas.emit()
	mostrar_aviso("El diablo te revivió. −25 Alma.")
	reaparicion_solicitada.emit(nivel_actual, _checkpoint)


func gastar_alma(cantidad: int) -> void:
	aplicar_costo(cantidad, 0)


func aumentar_sospecha(cantidad: int) -> void:
	aplicar_costo(0, cantidad)


func aplicar_costo(costo_alma: int, cambio_sospecha: int) -> void:
	if not partida_activa():
		return
	alma = maxi(alma - maxi(costo_alma, 0), 0)
	sospecha = clampi(sospecha + cambio_sospecha, 0, MAXIMO)
	_publicar_estadisticas()


func _publicar_estadisticas() -> void:
	if alma == 0:
		motivo_condena = &"sin_alma"
	elif sospecha == MAXIMO:
		motivo_condena = &"piedra_descubierta"
	estadisticas_cambiadas.emit()
	if motivo_condena != &"":
		condenacion.emit(motivo_condena)


func fijar_checkpoint(nivel: StringName, posicion: Vector2) -> void:
	nivel_actual = nivel
	_checkpoint = posicion


func altar_usado(id: StringName) -> bool:
	return _altares_usados.has(id)


func usar_altar(id: StringName) -> bool:
	if not partida_activa() or id == &"" or altar_usado(id) or vida == MAXIMO:
		return false
	var curacion := mini(15, MAXIMO - vida)
	_altares_usados[id] = true
	vida += curacion
	estadisticas_cambiadas.emit()
	mostrar_aviso("+%d Vida" % curacion)
	return true


func tiene_herramienta(tipo: Herramienta) -> bool:
	return _herramientas.has(tipo)


func recoger_herramienta(tipo: Herramienta) -> bool:
	if not partida_activa() or hito != Hito.RECOGER_HERRAMIENTAS:
		return false
	if tiene_herramienta(tipo):
		return false
	match tipo:
		Herramienta.FAROL:
			aceite = 6
		Herramienta.AGUA_BENDITA:
			agua_bendita = 2
		Herramienta.ROSARIO:
			rosario = 1
	_herramientas[tipo] = true
	recursos_cambiados.emit()
	if _herramientas.size() == 3:
		avanzar_hito(Hito.RECOGER_HERRAMIENTAS, Hito.ROBAR_PIEDRA)
	return true


func gastar_aceite() -> bool:
	if not partida_activa() or aceite == 0:
		return false
	aceite -= 1
	recursos_cambiados.emit()
	return true


func gastar_agua_bendita() -> bool:
	if not partida_activa() or agua_bendita == 0:
		return false
	agua_bendita -= 1
	recursos_cambiados.emit()
	return true


func objetivo_actual() -> String:
	if hito == Hito.LLEGAR_AL_ATRIO and piedra == Piedra.EN_POSESION:
		return OBJETIVOS[Hito.ESCONDER_PIEDRA]
	return OBJETIVOS[hito]


func avanzar_hito(actual: Hito, siguiente: Hito) -> bool:
	if not partida_activa() or hito != actual or siguiente != actual + 1:
		return false
	hito = siguiente
	progreso_cambiado.emit()
	return true


func cantidad_paginas() -> int:
	return _paginas_leidas.size()


func tiene_pagina(id: StringName) -> bool:
	return _paginas_leidas.has(id)


func registrar_pagina(id: StringName) -> bool:
	if not partida_activa() or not PAGINAS.has(id) or tiene_pagina(id):
		return false
	_paginas_leidas[id] = true
	progreso_cambiado.emit()
	mostrar_aviso("Página del contrato encontrada.")
	return true


func registrar_decision(id: StringName, opcion: StringName) -> bool:
	if not partida_activa() or id == &"" or opcion == &"" or _decisiones.has(id):
		return false
	_decisiones[id] = opcion
	progreso_cambiado.emit()
	return true


func decision_tomada(id: StringName) -> StringName:
	return _decisiones.get(id, &"")


func recoger_piedra() -> bool:
	if not partida_activa() or hito != Hito.ROBAR_PIEDRA:
		return false
	piedra = Piedra.EN_POSESION
	avanzar_hito(Hito.ROBAR_PIEDRA, Hito.ESCONDER_PIEDRA)
	aumentar_sospecha(10)
	return true


func esconder_piedra() -> bool:
	if not partida_activa() or piedra != Piedra.EN_POSESION:
		return false
	piedra = Piedra.ESCONDIDA
	if not avanzar_hito(Hito.ESCONDER_PIEDRA, Hito.LLEGAR_AL_ATRIO):
		progreso_cambiado.emit()
	return true


func sacar_piedra() -> bool:
	if not partida_activa() or piedra != Piedra.ESCONDIDA:
		return false
	piedra = Piedra.EN_POSESION
	progreso_cambiado.emit()
	return true


func clausula_disponible(id: StringName) -> bool:
	if id == &"losa_obrero":
		return decision_tomada(&"obrero") == &"ayudado"
	return tiene_pagina(id)


func aceptar_clausula(
	id: StringName, correcta: bool, ajuste: int
) -> bool:
	if not partida_activa() or hito != Hito.RESISTIR or not clausula_disponible(id):
		return false
	aumentar_sospecha(-absi(ajuste) if correcta else absi(ajuste))
	return correcta


func registrar_campanada() -> void:
	if not partida_activa() or hito != Hito.RESISTIR:
		return
	campanadas += 1
	if campanadas == TOTAL_CAMPANADAS:
		avanzar_hito(Hito.RESISTIR, Hito.AMANECER)
	else:
		progreso_cambiado.emit()


func mostrar_aviso(texto: String) -> void:
	aviso_solicitado.emit(texto)
