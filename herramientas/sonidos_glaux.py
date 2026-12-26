"""Los sonidos de Glaux, hechos desde cero (nada de bancos de sonidos): «madera y hoja», con la lechuza al acabar.

Uso: python -I herramientas/sonidos_glaux.py            -> escribe assets/sonidos/g_*.wav
     python -I herramientas/sonidos_glaux.py --muestra  -> además, herramientas/muestra_sonidos.wav con todos seguidos

Cada sonido es corto, suave y sin chasquidos (ataque y salida con rampa). 44,1 kHz, mono, 16 bits.
"""
import math
import pathlib
import random
import struct
import sys
import wave

TASA = 44100
RAIZ = pathlib.Path(__file__).resolve().parent.parent
SALIDA = RAIZ / "assets" / "sonidos"
azar = random.Random(7)


def vacio(segundos: float) -> list[float]:
    return [0.0] * int(TASA * segundos)


def mezclar(base: list[float], otro: list[float], desde: float = 0.0, volumen: float = 1.0) -> list[float]:
    i0 = int(TASA * desde)
    if len(base) < i0 + len(otro):
        base = base + [0.0] * (i0 + len(otro) - len(base))
    for i, v in enumerate(otro):
        base[i0 + i] += v * volumen
    return base


def campana(f: float, dur: float, caida: float, parciales=((1.0, 1.0), (2.76, 0.28), (5.40, 0.08)),
            ataque: float = 0.004, desde_f: float | None = None, glide: float = 0.0) -> list[float]:
    """Una nota de cristal: senos con caída exponencial (los parciales altos caen antes)."""
    n = int(TASA * dur)
    out = []
    fases = [0.0] * len(parciales)
    for i in range(n):
        t = i / TASA
        fi = f if desde_f is None or glide <= 0 else f + (desde_f - f) * math.exp(-t / glide)
        env = min(1.0, t / ataque) * math.exp(-t / caida)
        v = 0.0
        for k, (mult, amp) in enumerate(parciales):
            fases[k] += 2 * math.pi * fi * mult / TASA
            v += amp * math.sin(fases[k]) * math.exp(-t * (mult - 1) * 2.2)
        out.append(v * env)
    return out


def ruido(dur: float, desde_corte: float, hasta_corte: float, forma=lambda x: math.sin(math.pi * x)) -> list[float]:
    """Soplo: ruido por un paso bajo que se abre o se cierra (un «fiu»)."""
    n = int(TASA * dur)
    out, y = [], 0.0
    for i in range(n):
        x = i / max(1, n - 1)
        corte = desde_corte * (hasta_corte / desde_corte) ** x
        a = 1 - math.exp(-2 * math.pi * corte / TASA)
        y += a * ((azar.random() * 2 - 1) - y)
        out.append(y * forma(x))
    return out


def rampa_final(s: list[float], ms: float = 12) -> list[float]:
    n = int(TASA * ms / 1000)
    for i in range(min(n, len(s))):
        s[-1 - i] *= i / n
    return s


def normalizar(s: list[float], pico: float) -> list[float]:
    m = max(1e-9, max(abs(v) for v in s))
    return [v / m * pico for v in s]


def guardar(nombre: str, s: list[float], pico: float) -> None:
    s = normalizar(rampa_final(s), pico)
    SALIDA.mkdir(parents=True, exist_ok=True)
    with wave.open(str(SALIDA / f"{nombre}.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(TASA)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in s))
    TODOS.append((nombre, s))
    print(f"{nombre:14} {len(s) / TASA * 1000:5.0f} ms")


TODOS: list[tuple[str, list[float]]] = []

# Madera: una marimba (parciales 1, 4 y 9.9: los de una lámina de palisandro), golpe corto y seco.
MADERA = ((1.0, 1.0), (3.93, 0.32), (9.9, 0.06))


def madera(f: float, dur: float = 0.32, caida: float = 0.09) -> list[float]:
    golpe = campana(f, dur, caida, MADERA, ataque=0.002)
    return mezclar(golpe, ruido(0.006, 2500, 5000), 0, 0.12)


def hoja(dur: float, desde: float, hasta: float) -> list[float]:
    """Un roce de hojas: ruido filtrado con un temblor suave."""
    return ruido(dur, desde, hasta, lambda x: math.sin(math.pi * x) * (0.75 + 0.25 * math.sin(x * 40)))


# toque: un golpecito de madera, casi nada (botones, chips)
guardar("g_toque", madera(1567.98, 0.07, 0.014), 0.3)

# abrir una página: dos notas de marimba que suben (la, mi) con un roce de hoja
abrir = mezclar(madera(440.0, 0.3, 0.07), madera(659.25, 0.34, 0.09), 0.055)
guardar("g_abrir", mezclar(abrir, hoja(0.2, 900, 3200), 0, 0.05), 0.34)

# cerrar: al revés
guardar("g_cerrar", mezclar(madera(659.25, 0.26, 0.06), madera(440.0, 0.3, 0.08), 0.05), 0.3)

# marcar (Top 3, tareas, bloques hechos): dos notas brillantes y un destello de hoja
marcar = mezclar(madera(783.99, 0.3, 0.08), madera(1174.66, 0.5, 0.14), 0.06, 0.9)
guardar("g_marcar", mezclar(marcar, hoja(0.16, 3000, 7000), 0.05, 0.05), 0.6)

# desmarcar: una sola nota grave
guardar("g_desmarcar", madera(392.0, 0.22, 0.06), 0.42)

# empezar una sesión: arpegio que sube (re, fa#, la, re) y una respiración
emp = vacio(1.1)
for k, f in enumerate((587.33, 739.99, 880.0, 1174.66)):
    emp = mezclar(emp, madera(f, 0.8 if k == 3 else 0.45, 0.24 if k == 3 else 0.1), 0.07 * k, 0.85)
emp = mezclar(emp, ruido(0.6, 300, 1400, lambda x: math.sin(math.pi * x) ** 2), 0.1, 0.06)
guardar("g_empezar", emp, 0.62)

# pausa: dos notas suaves que bajan
guardar("g_pausa", mezclar(madera(880.0, 0.25, 0.07), madera(659.25, 0.36, 0.1), 0.08), 0.4)

# terminar una sesión: la lechuza («hu-huuu», dos notas graves con un deslizamiento) y una campanita
def ulular(f0: float, f1: float, dur: float) -> list[float]:
    n = int(TASA * dur)
    out, fase = [], 0.0
    for i in range(n):
        t = i / TASA
        x = t / dur
        f = f0 + (f1 - f0) * (1 - math.exp(-x * 4))
        fase += 2 * math.pi * f / TASA
        env = math.sin(math.pi * min(1.0, x * 1.15)) ** 1.6
        v = math.sin(fase) + 0.18 * math.sin(2 * fase) + 0.05 * math.sin(3 * fase)
        out.append(v * env)
    return out


fin = vacio(1.8)
fin = mezclar(fin, ulular(370.0, 392.0, 0.22), 0.0, 0.55)
fin = mezclar(fin, ulular(392.0, 349.23, 0.55), 0.32, 0.75)
fin = mezclar(fin, ruido(0.7, 200, 900, lambda x: math.sin(math.pi * x) ** 3), 0.3, 0.04)
fin = mezclar(fin, madera(1174.66, 0.9, 0.3), 0.95, 0.45)
fin = mezclar(fin, madera(1567.98, 0.8, 0.28), 1.03, 0.35)
guardar("g_terminar", fin, 0.62)

# minutos a la cartera: tres golpecitos altos que caen como monedas de madera
mon = vacio(0.5)
for k, f in enumerate((1760.0, 2093.0, 2637.0)):
    mon = mezclar(mon, madera(f, 0.18, 0.04), 0.06 * k, 0.8)
guardar("g_monedas", mon, 0.42)

# deslizar (cambiar de día): un roce de hoja corto
guardar("g_deslizar", hoja(0.14, 700, 2600), 0.18)

# error: dos golpes graves, como llamar a una puerta
guardar("g_error", mezclar(madera(220.0, 0.2, 0.05), madera(196.0, 0.3, 0.07), 0.11), 0.5)

if "--muestra" in sys.argv:
    muestra: list[float] = []
    for _, s in TODOS:
        muestra = muestra + s + vacio(0.35)
    with wave.open(str(RAIZ / "herramientas" / "muestra_sonidos.wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(TASA)
        w.writeframes(b"".join(struct.pack("<h", int(max(-1, min(1, v)) * 32767)) for v in muestra))
    print("muestra:", RAIZ / "herramientas" / "muestra_sonidos.wav")
