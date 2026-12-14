extends Node
## EstadoJugador: vive siempre (autoload), aunque cambies de escena.
## Aquí están Vida, Alma, Sospecha, herramientas y decisiones del jugador.

signal cambio  ## Se emite cada vez que cambia algo (la HUD se actualiza sola).

const VIDA_MAX := 100
const ALMA_MAX := 100
const SOSPECHA_MAX := 100
const VIDA_AL_REVIVIR := 50
const ALMA_POR_REVIVIR := 25

var vida := VIDA_MAX:
	set(v):
		vida = clampi(v, 0, VIDA_MAX)
		cambio.emit()
var alma := ALMA_MAX:
	set(v):
		alma = clampi(v, 0, ALMA_MAX)
		cambio.emit()
var sospecha := 0:
	set(v):
		sospecha = clampi(v, 0, SOSPECHA_MAX)
		cambio.emit()

var tiene_herramientas := false  ## Farol, rosario y agua bendita (se obtienen en el pacto)
var aceite := 6:
	set(v):
		aceite = maxi(v, 0)
		cambio.emit()
var agua_bendita := 2:
	set(v):
		agua_bendita = maxi(v, 0)
		cambio.emit()
var rosario := 1:
	set(v):
		rosario = maxi(v, 0)
		cambio.emit()

var clausulas: Array[String] = []  ## Argumentos del contrato para la batalla del atrio
var flags := {}                    ## Decisiones: "obrero_ayudado", "pacto_firmado", etc.
var enemigos_derrotados: Array[String] = []
var altares_usados: Array[String] = []
var checkpoint := {"escena": "", "pos": Vector2.ZERO}  ## Donde revives (lo marcan los altares)
var paginas := 0  ## Páginas del contrato encontradas en las criptas (0..3)
var tiempo_inicio := 0  ## Para medir la duración de la partida
var muertes := 0        ## Veces que el diablo te revivió (él lo recuerda)


func reiniciar() -> void:
	vida = VIDA_MAX
	alma = ALMA_MAX
	sospecha = 0
	tiene_herramientas = false
	aceite = 6
	agua_bendita = 2
	rosario = 1
	clausulas.clear()
	flags.clear()
	altares_usados.clear()
	enemigos_derrotados.clear()
	checkpoint = {"escena": "", "pos": Vector2.ZERO}
	paginas = 0
	muertes = 0
	tiempo_inicio = Time.get_ticks_msec()
	cambio.emit()


func agregar_clausula(c: String) -> void:
	if c not in clausulas:
		clausulas.append(c)
	cambio.emit()


func flag(nombre: String) -> bool:
	return flags.get(nombre, false)


func poner_flag(nombre: String, valor := true) -> void:
	flags[nombre] = valor
	cambio.emit()


## Aplica daño. Devuelve:
##  "ok"      -> recibió el golpe y sigue vivo
##  "rosario" -> el golpe era mortal y el rosario lo salvó (queda con 1)
##  "revive"  -> Vida llegó a 0: el diablo lo revive (quien llama decide qué hacer)
func danar(cantidad: int) -> String:
	if cantidad >= vida and rosario > 0 and tiene_herramientas:
		rosario -= 1
		vida = 1
		return "rosario"
	vida -= cantidad
	if vida <= 0:
		return "revive"
	return "ok"


## Una derrota devuelve a Cantuña al punto de control y cuesta Alma.
func revivir() -> void:
	muertes += 1
	alma -= ALMA_POR_REVIVIR
	vida = maxi(vida, VIDA_AL_REVIVIR)


## "" si no hay final; si no, el tipo de condenación.
func final_pendiente() -> String:
	if alma <= 0:
		return "condenacion_alma"
	if sospecha >= SOSPECHA_MAX:
		return "condenacion_sospecha"
	return ""


## Se evalúa después de la sexta campanada, con precedencia para las condenaciones.
func resultado_amanecer() -> String:
	var condenacion := final_pendiente()
	if not condenacion.is_empty():
		return condenacion
	if not flag("amanecer"):
		return ""
	if not flag("piedra_escondida") or not flag("piedra_falsa_retirada"):
		return "condenacion_sospecha"
	if flag("obrero_ayudado") and flag("fraile_desenmascarado"):
		return "verdad_oculta"
	return "salvacion"


## Umbral de alma baja (para alucinaciones y enemigos más rápidos).
func nivel_alma() -> int:
	if alma >= 60:
		return 0
	if alma >= 30:
		return 1
	return 2
