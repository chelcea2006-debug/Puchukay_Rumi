"""Genera el arte provisional del juego (pixel art original, libre de derechos).
Salida: resources/cantuna.png, resources/personajes/*.png, resources/arte/*.png
Uso: python herramientas/generar_arte.py   (necesita Pillow y numpy)"""
import os, random
import numpy as np
from PIL import Image

RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'resources')
ARTE = os.path.join(RAIZ, 'arte'); os.makedirs(ARTE, exist_ok=True)
PERS = os.path.join(RAIZ, 'personajes'); os.makedirs(PERS, exist_ok=True)
rng = random.Random(1574)

def img(w, h): return Image.new('RGBA', (w, h), (0, 0, 0, 0))
def C(*c): return tuple(c) + ((255,) if len(c) == 3 else ())
def var(c, a): return tuple(max(0, min(255, int(v + a))) for v in c[:3]) + (255,)

def plantilla(filas, pal, w=None):
    w = w or max(len(f) for f in filas)
    im = img(w, len(filas))
    for y, f in enumerate(filas):
        for x, ch in enumerate(f):
            if ch in pal and pal[ch]:
                im.putpixel((x, y), C(*pal[ch]))
    return im

# =====================================================================
# CANTUÑA: sombrero de paño, poncho rojo con franjas, calzón blanco, alpargatas, trenza
# =====================================================================
PAL_C = {
    'K': (24, 14, 14), 'N': (40, 34, 32), 'n': (70, 60, 55), 'B': (120, 30, 25),
    'H': (22, 16, 14), 'S': (172, 112, 72), 's': (130, 80, 50), 'E': (16, 8, 8),
    'P': (176, 32, 26), 'p': (112, 16, 12), 'Y': (222, 172, 60), 'f': (130, 22, 16),
    'W': (232, 226, 212), 'w': (190, 184, 170), 'A': (196, 172, 128),
}
C_ABAJO = [
    "................",
    ".....KKKKKK.....",
    "....KNNNNNNK....",
    "....KBBBBBBK....",
    "..KKNNNNNNNNKK..",
    ".KnnnnnnnnnnnnK.",
    "..KKHSSSSSSHKK..",
    "...KHSESSESHK...",
    "...KHSSssSSHK...",
    "....KSSSSSSK....",
    "...KKPPPPPPKK...",
    "..KPPPpPPpPPPK..",
    ".KPYPPpPPpPPYPK.",
    "KPPYPPpPPpPPYPPK",
    "KPPYPPpPPpPPYPPK",
    "KSPYPPpPPpPPYPSK",
    "KPPYPPpPPpPPYPPK",
    ".KfKfKfKfKfKfKK.",
]
C_ARRIBA = [
    "................",
    ".....KKKKKK.....",
    "....KNNNNNNK....",
    "....KBBBBBBK....",
    "..KKNNNNNNNNKK..",
    ".KnnnnnnnnnnnnK.",
    "..KKHHHHHHHHKK..",
    "...KHHHHHHHHK...",
    "...KHHHHHHHHK...",
    "....KHHHHHHK....",
    "...KKPPHHPPKK...",
    "..KPPPpHHpPPPK..",
    ".KPYPPpHHpPPYPK.",
    "KPPYPPpPHpPPYPPK",
    "KPPYPPpPPpPPYPPK",
    "KPPYPPpPPpPPYPPK",
    "KPPYPPpPPpPPYPPK",
    ".KfKfKfKfKfKfKK.",
]
C_LADO = [
    "................",
    ".....KKKKK......",
    "....KNNNNNK.....",
    "....KBBBBBK.....",
    "...KNNNNNNNKK...",
    "..KnnnnnnnnnnnK.",
    "...KHHHSSSSK....",
    "...KHHSSSESK....",
    "...KHHSSSSSSK...",
    "....KHSSssK.....",
    "...KKPPPPPPK....",
    "..KPPYPPpPPPK...",
    "..KPPYPPpPPPPK..",
    ".KPPPYPPpPPPPK..",
    ".KPPPYPPpPPPSK..",
    ".KPPPYPPpPPPPK..",
    ".KPPPYPPpPPPPK..",
    "..KfKfKfKfKfK...",
]

def piernas(im, ox, oy, dir_, fase):
    def px(x, y, c): im.putpixel((ox + x, oy + y), C(*PAL_C[c]))
    if dir_ == 'lado':
        sep = {0: 0, 1: 2, 2: 0, 3: -2, 4: 0}[fase]
        for x0, d in ((6, sep), (8, -sep)):
            for y in range(18, 23):
                xx = x0 + (d * (y - 18)) // 4
                px(xx - 1, y, 'K'); px(xx, y, 'W'); px(xx + 1, y, 'w'); px(xx + 2, y, 'K')
            xx = x0 + d
            for k in range(-1, 3): px(xx + k, 23, 'K')
            px(xx, 22, 'A'); px(xx + 1, 22, 'A'); px(xx + 2, 22, 'A')
        return
    lev = {0: (0, 0), 1: (0, 1), 2: (0, 0), 3: (1, 0), 4: (0, 0)}[fase]
    for x0, l in ((5, lev[0]), (8, lev[1])):
        alto = 23 - l
        for y in range(18, alto - 1):
            px(x0 - 1, y, 'K'); px(x0, y, 'W'); px(x0 + 1, y, 'w'); px(x0 + 2, y, 'K')
        px(x0 - 1, alto - 1, 'K'); px(x0, alto - 1, 'A'); px(x0 + 1, alto - 1, 'A'); px(x0 + 2, alto - 1, 'K')
        for x in range(x0 - 1, x0 + 3): px(x, alto, 'K')

hoja = img(80, 72)
for fila, (n, plant) in enumerate((('abajo', C_ABAJO), ('arriba', C_ARRIBA), ('lado', C_LADO))):
    for fase in range(5):
        ox, oy = fase * 16, fila * 24
        piernas(hoja, ox, oy, n, fase)
        bob = 1 if fase in (1, 3) else 0
        t = plantilla(plant, PAL_C, 16)
        hoja.alpha_composite(t, (ox, oy + bob))
hoja.save(os.path.join(RAIZ, 'cantuna.png'))

# =====================================================================
# PERSONAJES
# =====================================================================
PAL_P = {
    'K': (18, 12, 12), 'S': (176, 116, 74), 's': (136, 84, 52), 'E': (20, 10, 10), 'R': (240, 30, 20),
    'B': (96, 68, 44), 'b': (64, 44, 28), 'C': (210, 200, 180), 'N': (20, 16, 22), 'n': (46, 38, 52),
    'G': (200, 160, 60), 'W': (220, 210, 190), 'L': (64, 52, 46), 'F': (90, 60, 38), 'D': (150, 26, 20),
    'd': (96, 14, 10), 'O': (240, 200, 50), 'P': (120, 116, 108), 'p': (86, 82, 76), 'H': (236, 226, 204),
    'M': (196, 186, 176), 'm': (150, 140, 132), 'V': (176, 188, 200), 'v': (104, 116, 138), 'X': (222, 230, 240),
    'Q': (60, 50, 70), 'q': (40, 32, 48), 'T': (200, 60, 120), 'Z': (90, 140, 60),
}
SPR = {
    # Fraile franciscano (hábito café, capucha, cordón blanco)
    "fraile": ["................", ".....KKKKKK.....", "....KbBBBBbK....", "...KbBBBBBBbK...",
               "...KBBSSSSBBK...", "...KBSESSESBK...", "...KBSSSSSSBK...", "....KBSssSBK....",
               "...KKBBBBBBKK...", "..KBBBBHHBBBBK..", "..KBBBBHBBBBBK..", ".KSBBBBHBBBBBSK.",
               ".KSBBBBHBBBBBSK.", "..KBBBBHBBBBBK..", "..KBBBBGBBBBBK..", "..KbBBBBBBBBbK..",
               "..KbBBBBBBBBbK..", "..KbBBBBBBBBbK..", "..KbbBBBBBBbbK..", "..KbbBBBBBBbbK..",
               "..KbbbBBBBbbbK..", "..KKKKKKKKKKKK..", "....KFFKKFFK....", "....KKK..KKK...."],
    # Hombre elegante / Diablo (sombrero de copa, capa, ojos rojos)
    "elegante": ["....KKKKKKKK....", "....KNNNNNNK....", "....KNNNNNNK....", "...KKDDDDDDKK...",
                 "..KKKKKKKKKKKK..", "....KMMMMMMK....", "....KMRMMRMK....", "....KMmMMmMK....",
                 ".....KMddMK.....", "...KKNNWWNNKK...", "..KnNNNWWNNNnK..", ".KnNNNNDNNNNNnK.",
                 ".KnNNNNNNNNNNnK.", ".KnNNNNNNNNNNnK.", ".KnNNNNNNNNNNnK.", ".KnnNNNNNNNNnnK.",
                 "..KnNNNNNNNNnK..", "..KnNNNNNNNNnK..", "..KnNNNNNNNNnK..", "..KnnNNNNNNnnK..",
                 "..KnnnNNNNnnnK..", "..KKKKKKKKKKKK..", "....KNNKKNNK....", "....KKK..KKK...."],
    # Obrero indígena (camisa blanca, faja, sombrero de paja)
    "obrero": ["................", "....KKKKKKKK....", "..KKGGGGGGGGKK..", ".KGGGGGGGGGGGGK.",
               "..KKLSSSSSSLKK..", "...KLSESSESLK...", "...KSSSSSSSSK...", "....KSSssSSK....",
               ".....KSSSSK.....", "...KKWWWWWWKK...", "..KWWWWWWWWWWK..", ".KSWWWWWWWWWWSK.",
               ".KSWWWWWWWWWWSK.", ".KsKWWWWWWWWKsK.", "..K.KDDDDDDK.K..", "....KWWWWWWK....",
               "....KWWWWWWK....", "....KWWKKWWK....", "....KWWKKWWK....", "....KWWKKWWK....",
               "....KWWKKWWK....", "....KWWKKWWK....", "....KFFKKFFK....", "....KKK..KKK...."],
    # Demonio cargador (cuernos, piedra a la espalda)
    "cargador": ["...KKKKKKKK.....", "..KPPPPPPPPK....", "..KPpPPPPpPK....", "..KPPPPPPPPK....",
                 "...KKKKKKKKK.H..", "....KDDDDDDKH...", "...KDDDDDDDDKK..", "..KDDDDDDDOODK..",
                 "..KDDDDDDDDDDK..", "..KDdDDDDDDDdK..", "..KDdDDDDDDDK...", "...KDDDDDDDK....",
                 "...KdKKKKKdK....", "...KdK...KdK....", "..KKKK..KKKK....", "................"],
    # Capataz: máscara del Diablo de Píllaro (cuernos, dientes, látigo)
    "capataz": ["..KK................KK..", "..KHK..............KHK..", "...KHK............KHK...",
                "....KHKK........KKHK....", ".....KHHKKKKKKKKHHK.....", "......KKDDDDDDDDKK......",
                "......KDDDDDDDDDDK......", "......KDOODDDDOODK......", "......KDDDDDDDDDDK......",
                "......KDHHHHHHHHDK......", ".......KDHKHKHKDK.......", "....KKKKDDDDDDDDKKKK....",
                "...KDDDDDDDDDDDDDDDDK...", "..KDDDDDDDDDDDDDDDDDDK..", "..KDDPDDPDDPDDPDDPDDDK..",
                ".KDDdDDDDDDDDDDDDDDdDDK.", ".KDDdDDDDDDDDDDDDDDdDDKF", ".KDDdKDDDDDDDDDDDDKdDDKF",
                ".KDDK.KDDDDDDDDDDK.KDDKF", "..KK..KDDDDDDDDDDK..KK.F", "......KddddddddddK.....F",
                "......KdddKKKKdddK....F.", "......KddK....KddK...F..", "......KddK....KddK......",
                "......KddK....KddK......", ".....KdddK....KdddK.....", ".....KKKKK....KKKKK....."],
    # Alma en pena (aya) con chalina andina
    "alma": ["................", ".....XXXXXX.....", "....XVVVVVVX....", "...XVVVVVVVVX...",
             "...XVKKVVKKVX...", "...XVKKVVKKVX...", "...XVKVVVVKVX...", "...XVVVKKVVVX...",
             "...XTTTTTTTTX...", "..XVTTTTTTTTVX..", "..XVVVVVVVVVVX..", ".XVVVVVVVVVVVVX.",
             ".XVVVVVVVVVVVVX.", ".XvVVVVVVVVVVvX.", "..XvVVVVVVVVvX..", "..XvvVVVVVVvvX..",
             "...XvVVVVVVvX...", "...XvvVvvVvvX...", "....XvX.XvX.X...", ".....X...X......"],
    # Escribano del Diablo (capucha, pluma)
    "escribano": ["................", ".....KKKKKK.....", "....KQQQQQQK....", "...KQQqqqqQQK...",
                  "...KQqMMMMqQK...", "...KQqOMMOqQK...", "...KQqMmmMqQK...", "....KQqMMqQK....",
                  "...KKQQQQQQKK...", "..KQQQQQQQQQQK..", "..KQQQQQQQQQHK..", ".KMQQQQQQQQQHMK.",
                  ".KMQQQQQQQQHQQK.", "..KQQQQQQQQQQK..", "..KqQQQQQQQQqK..", "..KqQQQQQQQQqK..",
                  "..KqqQQQQQQqqK..", "..KqqqQQQQqqqK..", "..KKKKKKKKKKKK..", "................"],
}
for n, f in SPR.items():
    plantilla(f, PAL_P).save(os.path.join(PERS, n + '.png'))

# =====================================================================
# TEXTURAS (16x16, se repiten)
# =====================================================================
def ruido(w, h, base, amp, seed):
    r = np.random.default_rng(seed)
    a = np.zeros((h, w, 4), np.uint8)
    n = r.integers(-amp, amp + 1, (h, w))
    for i in range(3): a[:, :, i] = np.clip(base[i] + n, 0, 255)
    a[:, :, 3] = 255
    return a

def guardar(a, n): Image.fromarray(a, 'RGBA').save(os.path.join(ARTE, n + '.png'))

def bloques(w, h, base, mortero, alto_b, ancho_b, seed, amp=10, grietas=0):
    a = ruido(w, h, base, amp, seed)
    r = np.random.default_rng(seed + 1)
    for y in range(h):
        fila = y // alto_b
        off = (ancho_b // 2) if fila % 2 else 0
        if y % alto_b == alto_b - 1:
            a[y, :, :3] = mortero
        for x in range(w):
            if (x + off) % ancho_b == ancho_b - 1:
                a[y, x, :3] = mortero
    for _ in range(grietas):
        x, y = r.integers(1, w - 1), r.integers(1, h - 1)
        for k in range(r.integers(2, 5)):
            if 0 <= x < w and 0 <= y < h: a[y, x, :3] = mortero
            x += r.integers(-1, 2); y += 1
    return a

# Criptas: piedra volcánica oscura, musgo, losas con lápidas
guardar(bloques(16, 16, (58, 54, 62), (28, 24, 30), 8, 16, 1, 8, 2), 'cripta_pared')
a = bloques(16, 16, (46, 42, 50), (22, 20, 26), 4, 8, 2, 6)
guardar(a, 'cripta_pared_arriba')
a = bloques(16, 16, (40, 38, 44), (24, 22, 28), 16, 16, 3, 6, 3)
guardar(a, 'cripta_piso')
# variante de piso: lápida con cruz
a = bloques(16, 16, (40, 38, 44), (24, 22, 28), 16, 16, 4, 6, 1)
a[2:14, 3:13, :3] = (70, 66, 72); a[2:14, 3, :3] = a[2:14, 12, :3] = (30, 28, 34); a[2, 3:13, :3] = a[13, 3:13, :3] = (30, 28, 34)
a[4:11, 7:9, :3] = (40, 36, 44); a[6:8, 5:11, :3] = (40, 36, 44)
guardar(a, 'cripta_piso_lapida')
# nicho con calavera para frente de pared
a = bloques(16, 16, (58, 54, 62), (28, 24, 30), 8, 16, 5, 8)
a[3:14, 3:13, :3] = (14, 10, 14)
cr = (214, 206, 186)
for (y, x0, x1) in ((6, 6, 10), (7, 5, 11), (8, 5, 11), (9, 5, 11), (10, 6, 10), (11, 7, 9)):
    a[y, x0:x1, :3] = cr
a[8, 6:8, :3] = a[8, 9:11, :3] = (20, 14, 14); a[10, 7:9, :3] = (60, 50, 50)
guardar(a, 'cripta_nicho')

# Cantera: roca y tierra
guardar(bloques(16, 16, (92, 66, 46), (52, 36, 24), 6, 11, 6, 14, 3), 'cantera_pared')
guardar(ruido(16, 16, (78, 56, 40), 12, 7), 'cantera_pared_arriba')
a = ruido(16, 16, (70, 58, 48), 10, 8)
r = np.random.default_rng(9)
for _ in range(9):
    x, y = r.integers(0, 15), r.integers(0, 15); a[y:y + 2, x:x + 2, :3] = (100, 90, 80)
guardar(a, 'cantera_piso')

# Taller: adobe y vigas de madera
a = ruido(16, 16, (150, 112, 78), 9, 10)
a[0:2, :, :3] = (82, 52, 30); a[14:16, :, :3] = (82, 52, 30)
guardar(a, 'adobe_pared')
guardar(ruido(16, 16, (110, 78, 52), 8, 11), 'adobe_pared_arriba')

# Atrio: piedra andesita gris azulada y muros encalados
a = bloques(16, 16, (112, 116, 122), (70, 72, 78), 8, 8, 12, 10, 1)
guardar(a, 'atrio_piso')
a = bloques(16, 16, (210, 206, 196), (170, 166, 158), 8, 16, 13, 5)
guardar(a, 'atrio_pared')
guardar(ruido(16, 16, (186, 182, 172), 6, 14), 'atrio_pared_arriba')

# =====================================================================
# DECORACIÓN
# =====================================================================
ORO, ORO2, ORO3 = (226, 176, 52), (170, 120, 30), (110, 72, 18)
def retablo():
    """Retablo barroco dorado quiteño (32x40) con santo en el centro."""
    im = img(32, 40); p = im.putpixel
    for y in range(40):
        for x in range(32):
            if 2 <= x <= 29 and 6 <= y <= 39:
                c = ORO if (x + y) % 3 else ORO2
                if x in (2, 29) or y in (6, 39): c = ORO3
                p((x, y), C(*c))
    # frontón curvo
    for x in range(4, 28):
        h = int(6 - 6 * (1 - ((x - 16) / 12) ** 2))
        for y in range(max(0, h), 7): p((x, y), C(*ORO2))
    # columnas salomónicas
    for cx in (6, 25):
        for y in range(9, 37):
            p((cx + (1 if (y // 2) % 2 else 0), y), C(*ORO3)); p((cx + (0 if (y // 2) % 2 else 1), y), C(255, 220, 120))
    # nicho con santo
    for y in range(10, 34):
        for x in range(10, 22):
            p((x, y), C(40, 16, 18))
    for y in range(14, 32):
        for x in range(13, 19): p((x, y), C(90, 30, 40))
    for y in range(11, 15):
        for x in range(14, 18): p((x, y), C(200, 170, 150))
    p((14, 12), C(10, 0, 0)); p((17, 12), C(10, 0, 0))
    p((15, 14), C(140, 0, 0)); p((16, 15), C(140, 0, 0))  # lágrima de sangre
    for x in range(12, 20): p((x, 10), C(255, 230, 120))  # aureola
    return im
retablo().save(os.path.join(ARTE, 'retablo.png'))

def vela():
    im = img(8, 14); p = im.putpixel
    for y in range(6, 14):
        for x in range(3, 5): p((x, y), C(236, 228, 206))
    p((3, 9), C(200, 190, 170)); p((4, 11), C(200, 190, 170))
    p((3, 5), C(40, 30, 20))
    for (x, y, c) in ((3, 3, (255, 200, 80)), (4, 3, (255, 160, 40)), (3, 4, (255, 240, 160)), (4, 4, (255, 220, 120)), (3, 2, (255, 150, 30))):
        p((x, y), C(*c))
    return im
vela().save(os.path.join(ARTE, 'vela.png'))

def calaveras():
    im = img(16, 10); p = im.putpixel
    for cx, cy in ((4, 5), (11, 5), (8, 2)):
        for y in range(-2, 3):
            for x in range(-2, 3):
                if x * x + y * y <= 5: p((cx + x, cy + y), C(214, 206, 186))
        p((cx - 1, cy), C(20, 14, 14)); p((cx + 1, cy), C(20, 14, 14))
    for x in range(1, 15): p((x, 9), C(160, 150, 130))
    return im
calaveras().save(os.path.join(ARTE, 'calaveras.png'))

def cruz():
    im = img(10, 16); p = im.putpixel
    for y in range(1, 16):
        for x in range(4, 6): p((x, y), C(90, 60, 36))
    for x in range(1, 9):
        for y in range(4, 6): p((x, y), C(90, 60, 36))
    return im
cruz().save(os.path.join(ARTE, 'cruz.png'))

def columna():
    """Columna de piedra (16x32) con capitel."""
    im = img(16, 32); p = im.putpixel
    for y in range(32):
        for x in range(16):
            if y < 4 and 1 <= x <= 14: p((x, y), C(196, 192, 182) if y else C(150, 146, 138))
            elif 4 <= y < 28 and 4 <= x <= 11:
                c = (200, 196, 186) if x in (6, 7) else (176, 172, 162) if x < 9 else (140, 136, 128)
                p((x, y), C(*c))
            elif y >= 28 and 2 <= x <= 13: p((x, y), C(150, 146, 138))
    return im
columna().save(os.path.join(ARTE, 'columna.png'))

def fachada():
    """Fachada de San Francisco (640x48): muros blancos, dos torres, portada de piedra."""
    W, H = 640, 48
    im = img(W, H); p = im.putpixel
    for y in range(H):
        for x in range(W):
            c = (214, 210, 200) if (x // 24 + y // 8) % 2 else (206, 202, 192)
            p((x, y), C(*c))
    for x in range(W): p((x, H - 1), C(120, 116, 108)); p((x, H - 2), C(150, 146, 138))
    for tx in (220, 404):  # torres
        for y in range(0, H):
            for x in range(tx, tx + 16):
                p((x, y), C(232, 228, 218) if x < tx + 13 else C(190, 186, 176))
        for y in range(8, 20):
            for x in range(tx + 4, tx + 12): p((x, y), C(30, 26, 30))
        for x in range(tx + 6, tx + 10): p((x, 12), C(200, 160, 50))  # campana
    for y in range(6, H):  # portada de piedra gris
        for x in range(292, 348):
            p((x, y), C(120, 118, 114) if (x + y) % 4 else C(100, 98, 94))
    for y in range(16, H):
        for x in range(306, 334):
            p((x, y), C(48, 30, 18))
    for x in range(306, 334): p((x, 16), C(30, 18, 10))
    return im
fachada().save(os.path.join(ARTE, 'fachada.png'))
print('arte generado')
