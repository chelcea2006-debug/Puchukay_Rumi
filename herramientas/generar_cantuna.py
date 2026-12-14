"""Genera resources/cantuna.png: Cantuña en pixel art 16x24.
Filas: abajo, arriba, lado (derecha; izquierda = espejo). Columnas: quieto, caminar 1-4.
Uso: python herramientas/generar_cantuna.py  (necesita Pillow). Arte puede reemplazar el PNG."""
from PIL import Image
import os

PAL = {
    '.': None, 'K': (28, 18, 18), 'H': (30, 22, 18), 'h': (55, 40, 30),
    'S': (176, 116, 74), 's': (136, 84, 52), 'E': (20, 10, 10),
    'P': (158, 42, 32), 'p': (104, 26, 20), 'Y': (218, 176, 64),
    'W': (225, 215, 195), 'L': (64, 52, 46), 'F': (96, 64, 40),
}

ABAJO = [
    "................",
    ".....KKKKKK.....",
    "....KHHHHHHK....",
    "...KHHhHHhHHK...",
    "...KHHSSSSHHK...",
    "...KHSESSESHK...",
    "...KSSSSSSSSK...",
    "....KSSssSSK....",
    ".....KSSSSK.....",
    "...KKPPPPPPKK...",
    "..KPPPYYYYPPPK..",
    "..KPpPPPPPPpPK..",
    ".KSPYYYYYYYYPSK.",
    ".KSPPPPPPPPPPSK.",
    ".KsKpPPYYPPpKsK.",
    "..K.KPPPPPPK.K..",
    "....KWWWWWWK....",
]
ARRIBA = [
    "................",
    ".....KKKKKK.....",
    "....KHHHHHHK....",
    "...KHHhHHhHHK...",
    "...KHHHHHHHHK...",
    "...KHHHhHHHHK...",
    "...KHHHHHHHHK...",
    "....KHHHHHHK....",
    ".....KSSSSK.....",
    "...KKPPPPPPKK...",
    "..KPPPPPPPPPPK..",
    "..KPYYYYYYYYPK..",
    ".KSPPPPPPPPPPSK.",
    ".KSPpPYYYYPpPSK.",
    ".KsKPPPPPPPPKsK.",
    "..K.KPPPPPPK.K..",
    "....KWWWWWWK....",
]
LADO = [
    "................",
    ".....KKKKK......",
    "....KHHHHHK.....",
    "...KHHhHHHHK....",
    "...KHHHHSSSK....",
    "...KHHHSSESK....",
    "...KHHSSSSSSK...",
    "....KHSSSssK....",
    ".....KSSSSK.....",
    "....KKPPPPKK....",
    "...KPPYYYYPPK...",
    "...KPPPPPPPPK...",
    "...KPYYYYYYPK...",
    "...KPPPPPPSSK...",
    "...KpPPYYPPsK...",
    "....KPPPPPPK....",
    "....KWWWWWWK....",
]

def piernas(img, ox, oy, direccion, fase):
    """Dibuja piernas en filas 17-23. fase: 0 quieto, 1-4 caminar."""
    def px(x, y, c):
        img.putpixel((ox + x, oy + y), PAL[c] + (255,))
    # desplazamiento vertical de cada pierna según la fase
    lev = {0: (0, 0), 1: (0, 1), 2: (0, 0), 3: (1, 0), 4: (0, 0)}[fase]
    if direccion == 'lado':
        sep = {0: 0, 1: 2, 2: 0, 3: -2, 4: 0}[fase]
        for i, (x0, d) in enumerate(((6, sep), (8, -sep))):
            for y in range(17, 23):
                xx = x0 + (d * (y - 17)) // 5
                px(xx - 1, y, 'K'); px(xx, y, 'L'); px(xx + 1, y, 'L'); px(xx + 2, y, 'K')
            xx = x0 + d
            px(xx - 1, 23, 'K'); px(xx, 22, 'F'); px(xx + 1, 22, 'F'); px(xx + 2, 22, 'F'); px(xx, 23, 'K'); px(xx + 1, 23, 'K'); px(xx + 2, 23, 'K')
        return
    for lado, (x0, l) in enumerate(((5, lev[0]), (8, lev[1]))):
        alto = 23 - l
        for y in range(17, alto - 1):
            px(x0 - 1, y, 'K'); px(x0, y, 'L'); px(x0 + 1, y, 'L'); px(x0 + 2, y, 'K')
        px(x0 - 1, alto - 1, 'K'); px(x0, alto - 1, 'F'); px(x0 + 1, alto - 1, 'F'); px(x0 + 2, alto - 1, 'K')
        for x in range(x0 - 1, x0 + 3):
            px(x, alto, 'K')

def cuerpo(img, ox, oy, plantilla, bob):
    for y, fila in enumerate(plantilla):
        for x, ch in enumerate(fila):
            if PAL.get(ch):
                yy = y + bob
                if 0 <= yy < 24:
                    img.putpixel((ox + x, oy + yy), PAL[ch] + (255,))

hoja = Image.new('RGBA', (16 * 5, 24 * 3), (0, 0, 0, 0))
for fila, (nombre, plant) in enumerate((('abajo', ABAJO), ('arriba', ARRIBA), ('lado', LADO))):
    for fase in range(5):
        ox, oy = fase * 16, fila * 24
        bob = 1 if fase in (1, 3) else 0
        piernas(hoja, ox, oy, nombre, fase)
        cuerpo(hoja, ox, oy, plant, bob)
destino = os.path.join(os.path.dirname(__file__), '..', 'resources', 'cantuna.png')
hoja.save(destino)
print('ok', destino)
