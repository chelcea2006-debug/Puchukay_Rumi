class_name VozDiablo
extends RefCounted
## El diablo RECUERDA lo que hiciste. Aquí están sus frases según tus decisiones,
## tus muertes, tu Alma y tu Sospecha. Al principio es elegante; luego se burla y amenaza.
## Cada función devuelve líneas listas para Juego.decir([...]).


## Cuando te revive tras morir.
static func al_revivir() -> Array:
	var m := Estado.muertes
	if Estado.alma <= 35:
		return [["Diablo", "Mírate, Cantuña. Ni tu sombra te reconoce ya. Queda tan poquito de ti…"]]
	match m:
		1:
			return [["Diablo", "Levántate, Cantuña. Tu alma no se me escapa tan fácil."]]
		2:
			return [["Diablo", "¿Otra vez en el suelo? Cada vez que te levanto me quedo con un pedacito más."]]
		_:
			return [["Diablo", "Sigue muriendo, hermano. Me ahorras trabajo."]]


## Al entrar a las criptas: comenta lo que hiciste en la cantera.
static func entrada_criptas() -> Array:
	var lineas := []
	if Estado.flag("capataz_saltado"):
		lineas.append(["Diablo", "(Una voz en tu oído) Te abrí paso en la cantera y ni las gracias me diste. No importa: ya está anotado."])
	else:
		lineas.append(["Diablo", "(Una voz en tu oído) Rechazaste mi ayuda con el Capataz. Orgulloso… como todos los que terminan rogando."])
	if Estado.flag("obrero_ayudado"):
		lineas.append(["Diablo", "Y perdiste tiempo con ese obrero. Qué conmovedor. Qué inútil."])
	elif Estado.flag("obrero_diablo"):
		lineas.append(["Diablo", "Y me pediste salvar al obrero. Pagas por los demás… qué buen cliente eres."])
	elif Estado.flag("obrero_resuelto"):
		lineas.append(["Diablo", "Dejaste al obrero bajo la piedra. ¿Ves? No somos tan distintos, tú y yo."])
	return lineas


## Al llegar al atrio: según la Sospecha y cómo escondiste la piedra.
static func entrada_atrio() -> Array:
	var lineas := []
	if Estado.flag("rastro_falso"):
		lineas.append(["Diablo", "Seguí tus huellas hasta la puerta norte de las criptas… y NADA. Muy astuto, Cantuña. Muy astuto."])
	if Estado.flag("escondite_bendito"):
		lineas.append(["Diablo", "Hay un olor a agua bendita allá abajo que me quema la nariz… ¿Qué escondiste, ladrón?"])
	if Estado.sospecha >= 60:
		lineas.append(["Diablo", "Algo tramas. Te huelo la mentira desde el campanario."])
	elif Estado.muertes == 0:
		lineas.append(["Diablo", "Ni una sola vez caíste esta noche… Eso me inquieta, Cantuña."])
	else:
		lineas.append(["Diablo", "Qué callado has estado esta noche… demasiado callado."])
	return lineas
