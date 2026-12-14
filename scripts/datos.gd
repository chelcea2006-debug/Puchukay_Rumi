extends Node
## Datos fijos del juego: rutas, cláusulas y colores.
## Para balancear el juego, casi todo se ajusta aquí sin tocar la lógica.

# Rutas de escenas (cambiar aquí si se mueven archivos)
const ESCENA_FINAL := "res://escenas/final.tscn"
const NIVEL_1 := "res://escenas/niveles/nivel1_taller.tscn"
const NIVEL_2 := "res://escenas/niveles/nivel2_cantera.tscn"
const NIVEL_3 := "res://escenas/niveles/nivel3_criptas.tscn"
const NIVEL_4 := "res://escenas/niveles/nivel4_atrio.tscn"
const SOSPECHA_POR_PATRULLA := 8

# ---------------- Combate en tiempo real ----------------
# Todo el balance de las peleas está aquí. "dano" = Vida que quita el golpe.
# "aviso" = segundos que la marca roja tarda en llenarse (más alto = más fácil de esquivar).

## Cantuña
const ORAR_DANO := 10            ## Oración (J): onda de luz en círculo alrededor de Cantuña.
const ORAR_ESPERA := 0.5         ##   El tercer rezo seguido hace el doble y llega más lejos.
const ORAR_RADIO := 26.0
const ORAR_RADIO_FUERTE := 36.0
const FAROL_DANO := 8            ## Destello en cono (K): daña y aturde. Gasta 1 aceite.
const FAROL_ATURDE := 1.8
const FAROL_ESPERA := 0.9
const AGUA_DANO := 40            ## Frasco que explota (L). Gasta 1 agua bendita.
const AGUA_ATURDE := 1.4
const AGUA_RADIO := 30.0
const RODAR_VELOCIDAD := 230.0   ## Rodar (Espacio): invulnerable mientras rueda.
const RODAR_TIEMPO := 0.24
const RODAR_ESPERA := 0.45
const ESQUIVA_PERFECTA := 0.16   ## Ventana (s) desde que empiezas a rodar para una esquiva perfecta
const INVULNERABLE_TRAS_GOLPE := 0.8

## Enemigos
const ENEMIGOS := {
	"cargador": {
		"nombre": "Demonio cargador", "vida": 40, "velocidad": 52.0, "vision": 72.0,
		"ataques": {
			"mordida": {"forma": "linea", "largo": 58.0, "ancho": 14.0, "aviso": 0.6, "dano": 15},
			"coletazo": {"forma": "circulo", "radio": 26.0, "aviso": 0.75, "dano": 15},
		},
	},
	"latigo": {
		"nombre": "Vigía con látigo", "vida": 40, "velocidad": 50.0, "vision": 80.0,
		"ataques": {
			"mordida": {"forma": "linea", "largo": 78.0, "ancho": 12.0, "aviso": 0.65, "dano": 18},
			"coletazo": {"forma": "circulo", "radio": 26.0, "aviso": 0.75, "dano": 15},
		},
	},
	"capataz": {
		"nombre": "El Capataz", "piedras": 3, "velocidad": 46.0,
		"ataques": {
			"latigazo": {"forma": "linea", "largo": 76.0, "ancho": 16.0, "aviso": 0.7, "dano": 20},
			"embestida": {"forma": "linea", "largo": 120.0, "ancho": 22.0, "aviso": 0.9, "dano": 28},
			"pisoton": {"forma": "circulo", "radio": 42.0, "aviso": 0.85, "dano": 22},
		},
	},
	"alma": {
		"nombre": "Alma en pena", "calma": 30, "velocidad": 40.0,
		"ataques": {
			"lamento": {"forma": "circulo", "radio": 22.0, "aviso": 0.8, "dano": 15},
		},
		"chispa_dano": 10,
	},
	"lucifer": {
		"nombre": "El Diablo", "campanadas": 8, "segundos_por_campanada": 10.0,
		"fuego_dano": 20, "susurro_alma": 10, "mirada_sospecha": 14, "garra_dano": 26,
	},
}

# ---------------- Cláusulas del contrato ----------------
# En la pelea final aparecen como páginas brillantes: recogerlas hace tambalear al Diablo.
const CLAUSULA_TODA_PIEDRA := "TODA piedra debe estar en su lugar"
const CLAUSULA_PRIMER_RAYO := "…al primer rayo del sol"
const CLAUSULA_SI_Y_SOLO_SI := "Si y solo si se cumple todo"
const PISTA_OBRERO := "El de la capa negra le teme a su propia palabra"

# Frases del Diablo y la cláusula que las desarma.
const FRASES_LUCIFER := [
	{"frase": "La obra está completa.", "clausula": CLAUSULA_TODA_PIEDRA},
	{"frase": "El plazo ya terminó. Es hora de pagar.", "clausula": CLAUSULA_PRIMER_RAYO},
	{"frase": "Firmaste. Tu alma ya es mía, falte lo que falte.", "clausula": CLAUSULA_SI_Y_SOLO_SI},
	{"frase": "Puedo cambiar el trato cuando se me antoje.", "clausula": PISTA_OBRERO},
	{"frase": "Una piedra más, una menos… nadie lo notará.", "clausula": CLAUSULA_TODA_PIEDRA},
	{"frase": "Mira el cielo. Ya amanece en mi infierno.", "clausula": CLAUSULA_PRIMER_RAYO},
]

# Paleta de retratos.
const PERSONAJES := {
	"Cantuña": Color(0.75, 0.55, 0.3),
	"Fraile": Color(0.45, 0.35, 0.25),
	"Hombre elegante": Color(0.15, 0.1, 0.12),
	"Diablo": Color(0.6, 0.05, 0.05),
	"Obrero": Color(0.5, 0.45, 0.4),
	"Alma en pena": Color(0.55, 0.7, 0.9),
	"Escribano": Color(0.3, 0.25, 0.35),
	"Capataz": Color(0.5, 0.06, 0.05),
	"Carta": Color(0.55, 0.45, 0.3),
	"Contrato": Color(0.45, 0.12, 0.1),
	"": Color(0.2, 0.2, 0.25),
}
