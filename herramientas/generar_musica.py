"""Compone y sintetiza la música del juego (100% original, generada por código).
No usa grabaciones ni samples de nadie: no tiene derechos de autor de terceros (CC0).
Instrumentos sintetizados: quena, rondador, charango, bombo legüero, campanas, drones.
Escalas andinas pentatónicas (La menor: A C D E G), estilo yaraví y sanjuanito, en clave de terror.
Versión 2 (más miedo): churo (bocina de caracol), voces de lamento tipo yaraví cantado,
matraca de Semana Santa (procesiones del Quito colonial), quena que "llora" con glissando
y campanas desafinadas del convento.
Uso: python herramientas/generar_musica.py   (necesita numpy, scipy y ffmpeg con libvorbis)"""
import os, subprocess, tempfile
import numpy as np
from scipy.signal import lfilter, butter
from scipy.io import wavfile

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'sonidos', 'musica')
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1534)  # fundación de Quito

def hz(nota):
    """'A4', 'C#3'… → frecuencia."""
    nombres = {'C': -9, 'D': -7, 'E': -5, 'F': -4, 'G': -2, 'A': 0, 'B': 2}
    n = nombres[nota[0]]; resto = nota[1:]
    if resto.startswith('#'): n += 1; resto = resto[1:]
    elif resto.startswith('b'): n -= 1; resto = resto[1:]
    return 440.0 * 2 ** ((n + (int(resto) - 4) * 12) / 12)

def env(n, a, r, sus=1.0):
    e = np.ones(n) * sus
    na, nr = int(a * SR), int(r * SR)
    na = min(na, n); nr = min(nr, n - na)
    if na: e[:na] = np.linspace(0, sus, na)
    if nr: e[n - nr:] = np.linspace(sus, 0, nr)
    return e

def filtro(x, f, tipo='low', orden=2):
    b, a = butter(orden, min(f / (SR / 2), 0.99), btype=tipo)
    return lfilter(b, a, x)

def quena(f, dur, vol=0.3, vib=0.006, aire=0.25):
    n = int(dur * SR); t = np.arange(n) / SR
    v = 1 + vib * np.sin(2 * np.pi * 5.2 * t) * np.clip((t - 0.25) / 0.3, 0, 1)
    fase = 2 * np.pi * f * np.cumsum(v) / SR
    s = np.sin(fase) + 0.28 * np.sin(2 * fase) + 0.12 * np.sin(3 * fase) + 0.05 * np.sin(4 * fase)
    soplo = filtro(rng.standard_normal(n), f * 2.5, 'low') * aire
    soplo *= env(n, 0.02, 0.1) * (0.4 + 0.6 * np.exp(-t * 6))
    return (s * env(n, 0.07, min(0.25, dur * 0.4)) + soplo) * vol

def rondador(notas, dur, vol=0.2):
    """El rondador suena dos tubos a la vez (terceras)."""
    return sum(quena(hz(x), dur, vol, vib=0.002, aire=0.5) for x in notas)

def charango(f, dur, vol=0.25):
    """Karplus-Strong con cuerdas dobles (órdenes del charango)."""
    out = np.zeros(int(dur * SR))
    for det in (1.0, 1.004):
        N = int(SR / (f * det))
        ruido = rng.uniform(-1, 1, N)
        x = np.zeros(len(out)); x[:N] = ruido
        a = np.zeros(N + 2); a[0] = 1; a[N] = -0.498; a[N + 1] = -0.498
        out += lfilter([1], a, x)
    return filtro(out, 5000) * vol * env(len(out), 0.001, 0.05)

def bombo(dur=0.6, vol=0.8, f0=70):
    n = int(dur * SR); t = np.arange(n) / SR
    f = f0 * (1 + 1.5 * np.exp(-t * 30))
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t * 7)
    golpe = filtro(rng.standard_normal(n), 900) * np.exp(-t * 60) * 0.5
    return (s + golpe) * vol

def campana(f, dur=4.0, vol=0.3):
    n = int(dur * SR); t = np.arange(n) / SR
    s = sum(a * np.sin(2 * np.pi * f * r * t) * np.exp(-t * (1.0 + r * 0.6))
            for r, a in ((0.5, 0.4), (1, 1), (2.0, 0.5), (2.4, 0.35), (3.0, 0.2), (4.2, 0.12)))
    return s * vol * env(n, 0.002, 0.1)

def dron(notas, dur, vol=0.15):
    n = int(dur * SR); t = np.arange(n) / SR
    s = np.zeros(n)
    for x in notas:
        f = hz(x)
        s += np.sin(2 * np.pi * f * t + 0.3 * np.sin(2 * np.pi * 0.1 * t)) + 0.3 * np.sin(2 * np.pi * f * 2.003 * t)
    return s * vol * (0.8 + 0.2 * np.sin(2 * np.pi * t / dur))

def viento(dur, vol=0.12, centro=400):
    n = int(dur * SR); t = np.arange(n) / SR
    s = filtro(filtro(rng.standard_normal(n), centro * 2, 'low'), centro / 3, 'high')
    return s * vol * (0.5 + 0.5 * np.sin(2 * np.pi * t / (dur / 2)) ** 2)

def susurros(dur, vol=0.08):
    n = int(dur * SR); s = np.zeros(n)
    for _ in range(int(dur / 4)):
        i = rng.integers(0, n - SR * 2); m = int(SR * rng.uniform(0.6, 1.6))
        trozo = filtro(filtro(rng.standard_normal(m), 3000), 900, 'high')
        mod = 0.5 + 0.5 * np.sin(2 * np.pi * rng.uniform(4, 9) * np.arange(m) / SR)
        s[i:i + m] += trozo * mod * env(m, 0.3, 0.4)
    return s * vol

def reverb(x, mezcla=0.35, tam=1.0):
    salida = np.zeros_like(x)
    for d, g in ((1557, 0.84), (1617, 0.83), (1491, 0.82), (1422, 0.81), (1277, 0.80), (1356, 0.79)):
        N = int(d * tam * SR / 44100)
        a = np.zeros(N + 1); a[0] = 1; a[N] = -g
        salida += lfilter([1], a, x)
    for d in (225, 556):
        N = int(d * SR / 44100)
        b = np.zeros(N + 1); b[0] = -0.5; b[N] = 1
        a = np.zeros(N + 1); a[0] = 1; a[N] = -0.5
        salida = lfilter(b, a, salida)
    salida = filtro(salida, 4500)
    return x * (1 - mezcla) + salida / 6 * mezcla * 3


# ------------------------------------------------------------ Instrumentos nuevos (versión 2: más miedo)
def churo(f, dur, vol=0.25):
    """Churo / bocina de caracol: sonido grave que crece y se apaga, como un llamado lejano."""
    n = int(dur * SR); t = np.arange(n) / SR
    bend = 1 - 0.03 * np.exp(-t * 3)  # sube un poco al empezar
    fase = 2 * np.pi * f * np.cumsum(bend) / SR
    s = np.sin(fase) + 0.5 * np.sin(2 * fase) + 0.35 * np.sin(3 * fase) + 0.2 * np.sin(5 * fase)
    s = filtro(s, f * 6)
    aire = filtro(rng.standard_normal(n), f * 3) * 0.15
    forma = np.sin(np.pi * np.clip(t / dur, 0, 1)) ** 1.5
    return (s + aire) * forma * vol

def voz(f, dur, vol=0.15, vocal='a', caida=0.0):
    """Voz de lamento (como un yaraví cantado a lo lejos). caida: semitonos que baja al final."""
    n = int(dur * SR); t = np.arange(n) / SR
    glis = 2 ** (-caida * np.clip((t - dur * 0.6) / (dur * 0.4), 0, 1) / 12)
    vib = 1 + 0.012 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.5, 0, 1)
    fase = np.cumsum(f * glis * vib) / SR
    saw = 2 * (fase % 1) - 1
    formantes = {'a': (730, 1090, 2440), 'o': (570, 840, 2410), 'u': (300, 870, 2240), 'e': (530, 1840, 2480)}[vocal]
    s = np.zeros(n)
    for k, fo in enumerate(formantes):
        b, a = butter(2, [max(fo * 0.85, 40) / (SR / 2), min(fo * 1.15, SR / 2.1) / (SR / 2)], btype='band')
        s += lfilter(b, a, saw) * (1.0, 0.6, 0.3)[k]
    return s * env(n, 0.35, min(0.8, dur * 0.4)) * vol

def coro(notas, dur, vol=0.1, vocal='u'):
    """Varias voces juntas, un poco desafinadas: suena a almas."""
    return sum(voz(hz(x) * (1 + rng.uniform(-0.004, 0.004)), dur, vol, vocal) for x in notas)

def matraca(dur=1.2, vol=0.25):
    """Matraca de madera de las procesiones de Semana Santa: ráfaga de golpecitos secos."""
    n = int(dur * SR); s = np.zeros(n)
    t = 0.0
    while t < dur - 0.03:
        i = int(t * SR); m = int(0.025 * SR)
        golpe = filtro(filtro(rng.standard_normal(m), 3500), 700, 'high') * np.exp(-np.arange(m) / SR * 160)
        s[i:i + m] += golpe * rng.uniform(0.6, 1.0)
        t += rng.uniform(0.035, 0.055)
    return s * env(n, 0.05, 0.3) * vol

def quena_llora(f, dur, vol=0.25, caida=3):
    """Quena que se quiebra hacia abajo al final de la nota (como un llanto)."""
    n = int(dur * SR); t = np.arange(n) / SR
    glis = 2 ** (-caida * np.clip((t - dur * 0.55) / (dur * 0.45), 0, 1) ** 2 / 12)
    v = (1 + 0.01 * np.sin(2 * np.pi * 6 * t) * np.clip((t - 0.2) / 0.3, 0, 1)) * glis
    fase = 2 * np.pi * f * np.cumsum(v) / SR
    s = np.sin(fase) + 0.25 * np.sin(2 * fase) + 0.1 * np.sin(3 * fase)
    soplo = filtro(rng.standard_normal(n), f * 2.5) * 0.3 * (0.4 + 0.6 * np.exp(-t * 5))
    return (s + soplo) * env(n, 0.08, min(0.3, dur * 0.4)) * vol

def campana_rota(f, dur=5.0, vol=0.25):
    """Campana del convento, rajada y desafinada."""
    return campana(f, dur, vol) + campana(f * 1.031, dur, vol * 0.6) + campana(f * 0.5 * 0.987, dur, vol * 0.4)

class Pista:
    def __init__(self, dur):
        self.dur = dur; self.n = int(dur * SR); self.s = np.zeros(self.n + SR * 6)
    def poner(self, x, t):
        i = int(t * SR)
        if i >= len(self.s):
            return
        x = x[: len(self.s) - i]; self.s[i:i + len(x)] += x
    def terminar(self, nombre, rev=0.35, tam=1.0, vol=0.8):
        s = reverb(self.s, rev, tam)
        cola = s[self.n:]; s = s[:self.n].copy()
        s[:len(cola)] += cola[:self.n]  # el bucle empalma sin cortes
        s = filtro(s, 30, 'high')
        s = s / (np.max(np.abs(s)) + 1e-9) * vol
        with tempfile.NamedTemporaryFile(suffix='.wav', delete=False) as f:
            wavfile.write(f.name, SR, (s * 32767).astype(np.int16))
            destino = os.path.join(OUT, nombre + '.ogg')
            subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', f.name, '-c:a', 'libvorbis', '-q:a', '3', destino], check=True)
        os.unlink(f.name)
        print('ok', nombre)

def melodia(p, notas, t0, negra, vol=0.3, inst='quena'):
    """notas: lista de (nota o None, duración en negras)."""
    t = t0
    for nota, d in notas:
        if nota:
            dur = d * negra
            x = quena(hz(nota), dur * 1.05, vol) if inst == 'quena' else charango(hz(nota), max(dur, 1.2), vol)
            p.poner(x, t)
        t += d * negra
    return t

# ------------------------------------------------------------ 1. INTRO / TÍTULO (yaraví)
def intro():
    D = 48.0; p = Pista(D); negra = 60 / 54
    lluvia = filtro(rng.standard_normal(p.n), 6000) * 0.05
    p.poner(lluvia, 0)
    p.poner(dron(['A1', 'E2'], D, 0.12), 0)
    frase1 = [('E5', 1.5), ('D5', 0.5), ('C5', 1), ('A4', 2), (None, 1), ('C5', 1), ('D5', 1), ('E5', 1), ('G5', 1.5), ('E5', 0.5), ('D5', 2), (None, 1)]
    frase2 = [('E5', 1), ('D5', 1), ('C5', 1), ('D5', 1.5), ('C5', 0.5), ('A4', 1), ('G4', 1), ('A4', 3), (None, 2)]
    t = melodia(p, frase1, 2.0, negra, 0.32)
    t = melodia(p, frase2, t, negra, 0.32)
    for i in range(int(D / (negra * 3))):  # arpegio suave de charango (6/8)
        for k, nt in enumerate(['A3', 'E4', 'A4']):
            p.poner(charango(hz(nt), 1.5, 0.08), i * negra * 3 + k * negra)
    p.poner(campana(hz('A3'), 6, 0.15), 0.5)
    # más miedo: voces de lamento y un churo lejano
    p.poner(coro(['A3', 'E4'], 10, 0.05, 'u'), 20)
    p.poner(voz(hz('E4'), 6, 0.06, 'a', caida=2), 34)
    p.poner(churo(hz('A1'), 7, 0.12), 12)
    p.poner(campana_rota(hz('A2'), 6, 0.12), 40)
    p.terminar('intro', 0.4, 1.2)

# ------------------------------------------------------------ 2. TALLER (nocturno, inquietante)
def taller():
    D = 40.0; p = Pista(D); negra = 60 / 60
    p.poner(dron(['D2', 'A2'], D, 0.1), 0)
    for i in range(int(D / (negra * 3))):
        for k, nt in enumerate(['D4', 'F4', 'A4']):
            p.poner(charango(hz(nt), 1.4, 0.09), i * 3 * negra + k * negra)
    frase = [('A4', 2), ('G4', 1), ('F4', 1.5), ('E4', 0.5), ('D4', 3), (None, 2), ('F4', 1), ('G4', 1), ('A4', 1), ('C5', 2), ('A4', 1), ('G4', 3), (None, 4),
             ('D5', 1.5), ('C5', 0.5), ('A4', 2), ('G4', 1), ('F4', 1), ('E4', 1), ('D4', 4)]
    melodia(p, frase, 4.0, negra, 0.22)
    # una procesión pasa a lo lejos por la calle (matraca y bombo apagado)
    for t0 in (10.0, 11.6, 26.0):
        p.poner(filtro(matraca(1.4, 0.18), 1800), t0)
    for k in range(6):
        p.poner(filtro(bombo(0.8, 0.35, 55), 300), 24 + k * 1.1)
    p.poner(voz(hz('D4'), 5, 0.04, 'o', caida=2), 30)
    p.terminar('taller', 0.35, 1.0, 0.7)


# ------------------------------------------------------------ 3. CANTERA (latido de bombo, quena lejana)
def cueva():
    D = 32.0; p = Pista(D)
    p.poner(dron(['A1', 'Bb1'], D, 0.16), 0)  # segunda menor: tensión
    p.poner(viento(D, 0.1, 250), 0)
    t = 0.0
    while t < D:  # latido: bum-bum
        p.poner(bombo(0.8, 0.7), t); p.poner(bombo(0.6, 0.45), t + 0.35); t += 2.0
    for t0, frase in ((6.0, [('E5', 2), ('Eb5', 3)]), (18.0, [('A4', 1), ('C5', 1), ('B4', 4)])):
        melodia(p, frase, t0, 0.9, 0.14)
    for _ in range(10):  # gotas
        t = rng.uniform(0, D); p.poner(quena(rng.uniform(1600, 2400), 0.07, 0.05, 0, 0), t)
    # el churo de los demonios y una quena que llora
    p.poner(churo(hz('A1'), 6, 0.18), 2.0)
    p.poner(churo(hz('Bb1'), 5, 0.14), 20.0)
    p.poner(quena_llora(hz('E5'), 3.0, 0.12, caida=4), 12.0)
    p.poner(quena_llora(hz('C5'), 3.5, 0.1, caida=3), 27.0)
    p.terminar('cueva', 0.5, 1.4, 0.75)

# ------------------------------------------------------------ 4. CRIPTAS (rondador disonante, susurros)
def criptas():
    D = 40.0; p = Pista(D)
    p.poner(dron(['D1', 'Ab1'], D, 0.18), 0)  # tritono
    p.poner(susurros(D, 0.12), 0)
    p.poner(viento(D, 0.08, 600), 0)
    for t0, notas in ((3, ['D5', 'Eb5']), (11, ['A4', 'Bb4']), (19, ['F5', 'Gb5']), (29, ['D5', 'Ab5'])):
        p.poner(rondador(notas, 3.5, 0.12), t0)
    p.poner(campana(hz('D3'), 6, 0.2), 15)
    p.poner(campana(hz('Ab2'), 6, 0.15), 35)
    for k in range(5):
        p.poner(charango(hz(['D4', 'Eb4', 'A3', 'Ab3', 'D4'][k]), 2.0, 0.07), 24 + k * 0.45)
    # coro de almas en pena (voces en "u", disonantes) y campana rota
    p.poner(coro(['D3', 'Ab3'], 9, 0.06, 'u'), 5)
    p.poner(coro(['F3', 'B3'], 9, 0.05, 'o'), 22)
    p.poner(voz(hz('A4'), 5, 0.05, 'a', caida=5), 30)
    p.poner(campana_rota(hz('D2'), 6, 0.12), 2)
    p.poner(filtro(matraca(0.9, 0.12), 1500), 18)
    p.terminar('criptas', 0.6, 1.6, 0.75)

# ------------------------------------------------------------ 5. ATRIO (amanecer, campanas y quena de lamento)
def atrio():
    D = 40.0; p = Pista(D)
    p.poner(dron(['E2', 'B2'], D, 0.12), 0)
    p.poner(viento(D, 0.12, 500), 0)
    for t in range(0, 40, 5):
        p.poner(campana(hz('E3'), 5, 0.22), t)
    frase = [('B4', 1), ('D5', 1), ('E5', 2), ('D5', 1), ('B4', 1), ('A4', 2), (None, 1), ('G4', 1), ('A4', 1), ('B4', 3), (None, 3),
             ('E5', 1.5), ('F5', 0.5), ('E5', 1), ('D5', 1), ('B4', 4)]
    melodia(p, frase, 6.0, 1.0, 0.2)
    # el diablo vigila: churo grave y voces que se quiebran
    p.poner(churo(hz('E1'), 8, 0.14), 14)
    p.poner(coro(['E3', 'B3'], 8, 0.04, 'u'), 26)
    p.poner(quena_llora(hz('B4'), 3, 0.1, caida=3), 33)
    p.terminar('atrio', 0.45, 1.3, 0.72)

# ------------------------------------------------------------ 6. BATALLA (sanjuanito oscuro)
def batalla():
    negra = 60 / 112; compases = 16; D = compases * 2 * negra; p = Pista(D)
    for c in range(compases):
        t = c * 2 * negra
        p.poner(bombo(0.5, 0.8), t); p.poner(bombo(0.4, 0.5, 90), t + negra * 0.75); p.poner(bombo(0.4, 0.6), t + negra)
        acorde = ['A3', 'C4', 'E4'] if c % 4 < 2 else (['G3', 'B3', 'D4'] if c % 4 == 2 else ['E3', 'G#3', 'B3'])
        for k in range(4):  # rasgueo de charango
            for j, nt in enumerate(acorde):
                p.poner(charango(hz(nt), 0.5, 0.06), t + k * negra / 2 + j * 0.012)
    frase = [('A4', 0.5), ('C5', 0.5), ('E5', 1), ('D5', 0.5), ('C5', 0.5), ('A4', 1), ('G4', 0.5), ('A4', 0.5), ('C5', 1), ('B4', 2),
             ('E5', 0.5), ('E5', 0.5), ('G5', 1), ('E5', 0.5), ('D5', 0.5), ('C5', 1), ('D5', 0.5), ('C5', 0.5), ('B4', 0.5), ('G#4', 0.5), ('A4', 2)]
    t = melodia(p, frase, 0.0, negra, 0.2)
    melodia(p, frase, t + 4 * negra, negra, 0.2)
    p.poner(dron(['A1'], D, 0.1), 0)
    # sanjuanito oscuro: matraca y churo en cada vuelta
    p.poner(matraca(1.0, 0.16), 0)
    p.poner(matraca(1.0, 0.16), D / 2)
    p.poner(churo(hz('A1'), 2.5, 0.16), D / 4)
    p.poner(churo(hz('G1'), 2.5, 0.16), 3 * D / 4)
    p.terminar('batalla', 0.25, 0.9, 0.8)

# ------------------------------------------------------------ 7. LUCIFER (pelea final)
def lucifer():
    negra = 60 / 128; compases = 16; D = compases * 2 * negra; p = Pista(D)
    for c in range(compases):
        t = c * 2 * negra
        for k in range(4):
            p.poner(bombo(0.4, 0.75 if k % 2 == 0 else 0.5, 60), t + k * negra / 2)
        if c % 4 == 0:
            p.poner(campana(hz('D3'), 3, 0.25), t)
        base = ['D2', 'D2', 'Eb2', 'D2'][c % 4]
        n = int(2 * negra * SR); tt = np.arange(n) / SR
        saw = 2 * ((hz(base) * tt) % 1) - 1
        p.poner(filtro(saw, 600) * 0.25 * env(n, 0.01, 0.1), t)
    frase = [('D5', 1), ('Eb5', 1), ('D5', 0.5), ('A4', 0.5), ('Bb4', 2), ('A4', 1), ('G4', 1), ('F4', 0.5), ('E4', 0.5), ('D4', 2)]
    t = 4 * 2 * negra
    for _ in range(2):
        t = melodia(p, frase, t, negra, 0.22) + 2 * negra
    p.poner(susurros(D, 0.08), 0)
    # el infierno: coro grave, churos y campana rota
    p.poner(coro(['D2', 'A2', 'Eb3'], D, 0.05, 'o'), 0)
    for k in range(4):
        p.poner(churo(hz('D1'), 2.5, 0.2), k * D / 4)
    p.poner(campana_rota(hz('D3'), 4, 0.18), D / 2)
    for k in range(2):
        p.poner(matraca(0.8, 0.15), D / 4 + k * D / 2)
    p.terminar('lucifer', 0.3, 1.0, 0.82)

# ------------------------------------------------------------ 8. AMANECER (final feliz, Do mayor pentatónico)
def amanecer():
    D = 36.0; p = Pista(D); negra = 60 / 72
    p.poner(dron(['C2', 'G2'], D, 0.1), 0)
    for i in range(int(D / (negra * 2))):
        for k, nt in enumerate(['C4', 'G4', 'E4', 'G4']):
            p.poner(charango(hz(nt), 1.2, 0.08), i * 2 * negra + k * negra / 2)
    frase = [('E5', 1), ('G5', 1), ('A5', 2), ('G5', 1), ('E5', 1), ('D5', 2), ('C5', 1), ('D5', 1), ('E5', 1), ('G5', 1), ('E5', 4),
             ('A5', 1), ('G5', 1), ('E5', 1), ('D5', 1), ('C5', 2), ('D5', 1), ('E5', 1), ('C5', 4)]
    melodia(p, frase, 2.0, negra, 0.24)
    p.poner(campana(hz('C4'), 6, 0.15), 0)
    p.terminar('amanecer', 0.4, 1.2, 0.7)


# ============================================================ CAPAS PESADAS
# Misma duración, misma tonalidad y mismo pulso que la pista base: el juego las toca
# EN SINCRONÍA y sube su volumen cuando el diablo está cerca (Sonido.tension).
def saturar(x, g=3.0):
    return np.tanh(x * g) / np.tanh(g)

def bajo_sucio(notas, dur, vol=0.2, corte=420):
    n = int(dur * SR); t = np.arange(n) / SR; s = np.zeros(n)
    for k, nt in enumerate(notas):
        f = hz(nt)
        s += (2 * ((f * t) % 1) - 1) + 0.6 * (2 * ((f * 1.007 * t) % 1) - 1)
    s = saturar(s / len(notas) * 0.8, 4.0)
    lfo = 0.6 + 0.4 * np.sin(2 * np.pi * 0.11 * t)
    return filtro(s, corte) * lfo * env(n, 1.5, 1.5) * vol

def melodia_oscura(p, notas, t0, negra, vol=0.16):
    """La misma melodía, una octava abajo, cantada por voces graves y un churo."""
    t = t0
    for nota, d in notas:
        if nota:
            f = hz(nota) / 2; dur = d * negra
            p.poner(voz(f, dur * 1.1, vol * 0.7, 'o'), t)
            p.poner(saturar(quena(f, dur * 1.05, vol), 2.5) * 0.8, t)
        t += d * negra
    return t

def latido(p, D, cada, vol=0.8, f0=55):
    t = 0.0
    while t < D:
        p.poner(bombo(0.9, vol, f0), t); p.poner(bombo(0.7, vol * 0.65, f0), t + cada * 0.18); t += cada

def pesada(nombre, D, raiz, tenso, frase=None, t0=0.0, negra=1.0, cada=1.6):
    p = Pista(D)
    p.poner(bajo_sucio([raiz, tenso], D, 0.22), 0)
    latido(p, D, cada, 0.85)
    if frase:
        t = t0
        while t < D - 6:
            t = melodia_oscura(p, frase, t, negra) + 4 * negra
    for k in range(4):
        p.poner(churo(hz(raiz) / 2 if hz(raiz) > 60 else hz(raiz), 3.5, 0.22), k * D / 4 + 0.5)
    p.poner(coro([raiz, tenso], D * 0.9, 0.06, 'o'), D * 0.05)
    for k in range(3):
        p.poner(filtro(matraca(1.0, 0.2), 2500), D * (k + 0.5) / 3)
    p.poner(susurros(D, 0.1), 0)
    p.terminar(nombre + '_pesada', 0.35, 1.2, 0.85)

FRASE_TALLER = [('A4', 2), ('G4', 1), ('F4', 1.5), ('E4', 0.5), ('D4', 3), (None, 2), ('F4', 1), ('G4', 1), ('A4', 1), ('C5', 2), ('A4', 1), ('G4', 3), (None, 4)]
FRASE_ATRIO = [('B4', 1), ('D5', 1), ('E5', 2), ('D5', 1), ('B4', 1), ('A4', 2), (None, 1), ('G4', 1), ('A4', 1), ('B4', 3), (None, 3)]
FRASE_LUCIFER = [('D5', 1), ('Eb5', 1), ('D5', 0.5), ('A4', 0.5), ('Bb4', 2), ('A4', 1), ('G4', 1), ('F4', 0.5), ('E4', 0.5), ('D4', 2)]

def pesadas():
    pesada('taller', 40.0, 'D2', 'Ab2', FRASE_TALLER, 4.0, 1.0, 2.0)
    pesada('cueva', 32.0, 'A1', 'Bb1', None, 0, 1, 1.0)
    pesada('criptas', 40.0, 'D1', 'Ab1', [('D5', 2), ('Eb5', 2), (None, 2), ('A4', 2), ('Bb4', 3), (None, 3)], 3.0, 1.0, 1.25)
    pesada('atrio', 40.0, 'E1', 'Bb1', FRASE_ATRIO, 6.0, 1.0, 1.25)
    negra = 60 / 128
    pesada('lucifer', 16 * 2 * negra, 'D1', 'Ab1', FRASE_LUCIFER, 4 * 2 * negra, negra, negra * 2)

import sys
if len(sys.argv) > 1 and sys.argv[1] == 'pesadas':
    pesadas(); sys.exit(0)

for f in (intro, taller, cueva, criptas, atrio, batalla, lucifer, amanecer):
    f()
pesadas()
