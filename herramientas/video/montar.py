"""Monta el vídeo de presentación de Glaux (1080x1920, 30 fps) con las
capturas reales de la app, el estilo Noche comfy y la voz de voz.py.

Uso:  <python con numpy y pillow> herramientas/video/montar.py            → entregas/Glaux-presentacion.mp4
      <python ...> herramientas/video/montar.py --fotos 3,20,40          → solo esos segundos, en PNG (para revisar)
"""
import json
import math
import subprocess
import sys
import wave
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
from guion import ESCENAS  # noqa: E402

RAIZ = AQUI.parents[1]
SALIDA = AQUI / 'salida'
CAPTURAS = RAIZ / 'test_capturas' / 'capturas'
FUENTES = RAIZ / 'assets' / 'fonts'
SIMBOLOS = sorted((Path.home() / 'AppData/Local/Pub/Cache/hosted/pub.dev').glob(
    'material_symbols_icons-*/lib/fonts/MaterialSymbolsRounded.ttf'))[-1]
ICONO = RAIZ / 'macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_1024.png'
VIDEO = RAIZ / 'entregas' / 'Glaux-presentacion.mp4'

W, H, FPS = 1080, 1920, 30

# Colores de Noche comfy.
FONDO = (23, 21, 28)
SUPERFICIE = (34, 31, 42)
SUPERFICIE2 = (44, 40, 54)
TEXTO = (243, 239, 232)
TEXTO2 = (168, 161, 179)
LIMA = (214, 242, 124)
LAVANDA = (201, 194, 255)
MELOCOTON = (255, 213, 154)
ROSA = (255, 196, 225)
CIELO = (168, 216, 255)
AGUA = (146, 227, 218)
MENTA = (142, 221, 176)
CORAL = (255, 184, 166)
OSCURO = (23, 21, 28)

ACENTO = {
    'intro': LIMA, 'hoy': MELOCOTON, 'horario': CIELO, 'examenes': LAVANDA, 'apuntes': LAVANDA,
    'estudiar': LIMA, 'compartir': AGUA, 'notas': MENTA, 'pomodoro': CORAL, 'colores': ROSA,
    'aparatos': CIELO, 'grupos': LIMA, 'final': LIMA,
}

ICONOS = {
    'today': 0xe8df, 'calendar_month': 0xebcc, 'event_note': 0xe616, 'folder_open': 0xe2c8,
    'auto_awesome': 0xe65f, 'share': 0xe80d, 'school': 0xe80c, 'timer': 0xe425, 'palette': 0xe40a,
    'devices': 0xe326, 'groups': 0xf233, 'check_circle': 0xf0be, 'emoji_events': 0xea23, 'chat': 0xe0c9,
}


@lru_cache(None)
def fuente(peso, tam):
    return ImageFont.truetype(str(FUENTES / f'Nunito-{peso}.ttf'), tam)


@lru_cache(None)
def fuente_iconos(tam):
    return ImageFont.truetype(str(SIMBOLOS), tam)


def limitar(x, a=0.0, b=1.0):
    return max(a, min(b, x))


def suave(x):  # ease in-out
    x = limitar(x)
    return x * x * (3 - 2 * x)


def salida_cubica(x):  # ease out
    x = limitar(x)
    return 1 - (1 - x) ** 3


def rebote(x):  # ease out back
    x = limitar(x)
    c1, c3 = 1.70158, 2.70158
    return 1 + c3 * (x - 1) ** 3 + c1 * (x - 1) ** 2


def mezclar(a, b, t):
    return tuple(round(a[i] + (b[i] - a[i]) * t) for i in range(3))


def con_alfa(img, alfa):
    """La misma imagen RGBA con su transparencia multiplicada por alfa."""
    if alfa >= 0.999:
        return img
    r, g, b, a = img.split()
    a = a.point(lambda v: int(v * alfa))
    return Image.merge('RGBA', (r, g, b, a))


def pegar(lienzo, img, x, y, alfa=1.0):
    if alfa <= 0.003:
        return
    lienzo.alpha_composite(con_alfa(img, alfa), (int(round(x)), int(round(y))))


# ============================================================================
# Fondo: color de la noche con dos brillos que se mueven despacio
# ============================================================================

@lru_cache(None)
def brillo(color, tam=1500, fuerza=0.16):
    y, x = np.mgrid[0:tam, 0:tam]
    r = np.hypot(x - tam / 2, y - tam / 2) / (tam / 2)
    a = (np.exp(-(r * 1.9) ** 2) * 255 * fuerza).astype(np.uint8)
    img = np.zeros((tam, tam, 4), np.uint8)
    img[..., 0], img[..., 1], img[..., 2], img[..., 3] = color[0], color[1], color[2], a
    return Image.fromarray(img, 'RGBA')


def fondo(t, acento):
    lienzo = Image.new('RGBA', (W, H), FONDO + (255,))
    b1 = brillo(acento)
    b2 = brillo(LAVANDA, 1700, 0.10)
    lienzo.alpha_composite(b1, (int(-500 + 180 * math.sin(t * 0.21)), int(-350 + 140 * math.cos(t * 0.17))))
    lienzo.alpha_composite(b2, (int(250 + 160 * math.cos(t * 0.13)), int(900 + 180 * math.sin(t * 0.19))))
    return lienzo


# ============================================================================
# Textos
# ============================================================================

def texto_img(texto, peso, tam, color, ancho_max=None, interlineado=1.12, centrado=False):
    """Un texto (con saltos de línea automáticos) en una imagen RGBA."""
    f = fuente(peso, tam)
    lineas = []
    for parrafo in texto.split('\n'):
        actual = ''
        for p in parrafo.split(' '):
            prueba = f'{actual} {p}'.strip()
            if ancho_max and f.getlength(prueba) > ancho_max and actual:
                lineas.append(actual)
                actual = p
            else:
                actual = prueba
        lineas.append(actual)
    alto_linea = int(tam * interlineado * 1.18)
    ancho = int(max(f.getlength(l) for l in lineas)) + 8
    img = Image.new('RGBA', (ancho, alto_linea * len(lineas) + 10), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i, l in enumerate(lineas):
        x = (ancho - f.getlength(l)) / 2 if centrado else 0
        d.text((x, i * alto_linea), l, font=f, fill=color)
    return img


@lru_cache(None)
def etiqueta(icono, texto, color):
    """Píldora con icono: "📅 Hoy"."""
    fi, ft = fuente_iconos(46), fuente('ExtraBold', 38)
    ancho = int(46 + 14 + ft.getlength(texto) + 64)
    img = Image.new('RGBA', (ancho, 76), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, ancho - 1, 75), radius=38, fill=SUPERFICIE2 + (235,))
    d.text((30, 38), chr(ICONOS[icono]), font=fi, fill=color, anchor='lm')
    d.text((30 + 46 + 14, 39), texto, font=ft, fill=color, anchor='lm')
    return img


# ============================================================================
# Subtítulos (la palabra que se dice, en color)
# ============================================================================

def _norm(s):
    return ''.join(ch for ch in s.lower() if ch.isalnum())


def lineas_subtitulos(texto, palabras, desfase, ancho_max=920):
    """Las líneas de subtítulos de una escena: [(inicio, fin, [(palabra, ini)])]."""
    tokens = texto.split()
    tiempos = []
    j = 0
    for tok in tokens:
        n = _norm(tok)
        t_ini = None
        for k in range(j, min(j + 4, len(palabras))):
            if n and (_norm(palabras[k]['texto']) == n or _norm(palabras[k]['texto']).startswith(n[:4])):
                t_ini = palabras[k]['ini']
                j = k + 1
                break
        if t_ini is None:  # sin pareja (signos sueltos): justo después del anterior
            t_ini = tiempos[-1] + 0.05 if tiempos else 0.0
        tiempos.append(t_ini)
    f = fuente('ExtraBold', 54)
    lineas, actual = [], []
    for tok, t in zip(tokens, tiempos):
        prueba = ' '.join([w for w, _ in actual] + [tok])
        if actual and (f.getlength(prueba) > ancho_max or actual[-1][0][-1] in '.?!'):
            lineas.append(actual)
            actual = []
        actual.append((tok, t + desfase))
    if actual:
        lineas.append(actual)
    fin_voz = palabras[-1]['fin'] + desfase
    resultado = []
    for i, l in enumerate(lineas):
        ini = l[0][1] - 0.05
        fin = lineas[i + 1][0][1] - 0.05 if i + 1 < len(lineas) else fin_voz + 0.5
        resultado.append((ini, fin, l))
    return resultado


def dibujar_subtitulos(lienzo, t, lineas):
    for ini, fin, palabras in lineas:
        if not (ini <= t < fin):
            continue
        f = fuente('ExtraBold', 54)
        texto = ' '.join(w for w, _ in palabras)
        ancho = f.getlength(texto)
        x0 = (W - ancho) / 2
        y = 1792
        caja = Image.new('RGBA', (int(ancho + 64), 92), (0, 0, 0, 0))
        ImageDraw.Draw(caja).rounded_rectangle((0, 0, caja.width - 1, 91), radius=46, fill=OSCURO + (200,))
        entrada = salida_cubica((t - ini) / 0.18)
        pegar(lienzo, caja, x0 - 32, y - 46 + (1 - entrada) * 12, entrada)
        d = ImageDraw.Draw(lienzo)
        x = x0
        for w, tw in palabras:
            color = LIMA if tw <= t < tw + 0.45 else (TEXTO if tw <= t else TEXTO2)
            d.text((x, y + (1 - entrada) * 12), w, font=f, fill=color + (int(255 * entrada),), anchor='lm')
            x += f.getlength(w + ' ')


# ============================================================================
# Móvil y tablet con las capturas
# ============================================================================

PANT_W, PANT_H, BISEL = 560, 1214, 16


def alto_util(img):
    """Hasta dónde hay contenido en una captura (sin el hueco vacío de abajo)."""
    a = np.asarray(img.convert('RGB')).astype(np.int16)
    fondo_col = np.median(a[:, 4, :], axis=0)
    filas = (np.abs(a[:, 20:-20:4, :] - fondo_col).sum(axis=2) > 30).any(axis=1)
    ultimo, hueco = 0, 0
    for y, hay in enumerate(filas):
        if hay:
            if hueco > 260 and ultimo > 600:
                break
            ultimo, hueco = y, 0
        else:
            hueco += 1
    return min(a.shape[0], ultimo + 50)


@lru_cache(None)
def captura(nombre, ancho=PANT_W):
    img = Image.open(CAPTURAS / f'{nombre}.png').convert('RGB')
    util = alto_util(img)
    escala = ancho / img.width
    img = img.resize((ancho, int(img.height * escala)), Image.LANCZOS)
    return img, int(util * escala), escala


@lru_cache(None)
def marco_movil(pw=PANT_W, ph=PANT_H, bisel=BISEL):
    w, h = pw + 2 * bisel, ph + 2 * bisel
    img = Image.new('RGBA', (w + 120, h + 120), (0, 0, 0, 0))
    sombra = Image.new('L', img.size, 0)
    ImageDraw.Draw(sombra).rounded_rectangle((60, 80, 60 + w, 80 + h), radius=int(pw * 0.11) + bisel, fill=150)
    sombra = sombra.filter(ImageFilter.GaussianBlur(28))
    img.paste((0, 0, 0, 255), (0, 0), sombra)
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((60, 60, 60 + w, 60 + h), radius=int(pw * 0.11) + bisel, fill=(52, 48, 64))
    d.rounded_rectangle((62, 62, 58 + w, 58 + h), radius=int(pw * 0.11) + bisel - 2, fill=(30, 28, 38))
    mascara = Image.new('L', (pw, ph), 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, pw - 1, ph - 1), radius=int(pw * 0.09), fill=255)
    return img, mascara


def pantalla(capturas_escena, p, duracion, ancho=PANT_W, alto=PANT_H):
    """La pantalla del móvil en el momento p (0-1) de la escena: capturas que se
    desplazan hacia abajo y se cambian con un fundido."""
    n = len(capturas_escena)
    tramo = 1 / n
    i = min(n - 1, int(p / tramo))
    local = (p - i * tramo) / tramo

    def una(k, q):
        item = capturas_escena[k]
        nombre, desde = (item if isinstance(item, tuple) else (item, 0))
        img, util, escala = captura(nombre, ancho)
        ini = int(desde * escala)
        extra = max(0, util - alto - ini)
        # Despacio (como mucho 75 px por segundo) y después de ver bien el principio.
        recorrido = min(extra, 75 * duracion * tramo)
        y = ini + int(recorrido * suave((q - 0.3) / 0.65))
        recorte = img.crop((0, y, ancho, y + alto))
        if recorte.height < alto:
            fondo_img = Image.new('RGB', (ancho, alto), img.getpixel((4, img.height - 1)))
            fondo_img.paste(recorte, (0, 0))
            recorte = fondo_img
        return recorte

    actual = una(i, local)
    fundido = 0.11
    if i + 1 < n and local > 1 - fundido:
        siguiente = una(i + 1, 0)
        actual = Image.blend(actual, siguiente, suave((local - (1 - fundido)) / fundido))
    return actual


def movil(lienzo, pant, x, y, alfa=1.0):
    marco, mascara = marco_movil(pant.width, pant.height)
    img = marco.copy()
    img.paste(pant, (60 + BISEL, 60 + BISEL), mascara)
    # Cámara.
    ImageDraw.Draw(img).ellipse((60 + BISEL + pant.width / 2 - 9, 60 + BISEL + 14, 60 + BISEL + pant.width / 2 + 9, 60 + BISEL + 32), fill=(12, 11, 16))
    pegar(lienzo, img, x - 60, y - 60, alfa)


# ============================================================================
# Escenas
# ============================================================================

@lru_cache(None)
def icono_app(lado):
    return Image.open(ICONO).convert('RGBA').resize((lado, lado), Image.LANCZOS)


def bloque_titulo(lienzo, e, local, alfa):
    ent = salida_cubica(local / 0.6)
    eti = etiqueta(e['etiqueta'][0], e['etiqueta'][1], ACENTO[e['id']])
    pegar(lienzo, eti, 70 - (1 - ent) * 60, 150, alfa * ent)
    titulo = titulo_img(e['titulo'])
    ent2 = salida_cubica((local - 0.1) / 0.6)
    pegar(lienzo, titulo, 70 - (1 - ent2) * 80, 248, alfa * ent2)


@lru_cache(None)
def titulo_img(texto):
    return texto_img(texto, 'ExtraBold', 76, TEXTO, ancho_max=940, interlineado=1.0)


def escena_capturas(lienzo, e, local, p, alfa):
    bloque_titulo(lienzo, e, local, alfa)
    ent = salida_cubica((local - 0.15) / 0.7)
    if e.get('horizontal'):
        # Tablet con las capturas anchas, y un móvil delante.
        n = len(e['capturas'])
        i = min(n - 1, int(p * n))
        q = p * n - i
        tw = 980
        tab = Image.open(CAPTURAS / f"{e['capturas'][i]}.png").convert('RGB')
        tab = tab.resize((tw, int(tab.height * tw / tab.width)), Image.LANCZOS)
        if i + 1 < n and q > 0.85:
            sig = Image.open(CAPTURAS / f"{e['capturas'][i + 1]}.png").convert('RGB').resize(tab.size, Image.LANCZOS)
            tab = Image.blend(tab, sig, suave((q - 0.85) / 0.15))
        marco, mascara = marco_movil(tab.width, tab.height, 18)
        img = marco.copy()
        img.paste(tab, (60 + 18, 60 + 18), mascara)
        pegar(lienzo, img, (W - tab.width) / 2 - 18 - 60, 520 + (1 - ent) * 120 - 60, alfa * ent)
        ent3 = salida_cubica((local - 0.6) / 0.7)
        pm = pantalla(['04_hoy_dia'], 0, 1, 300, 650)
        movil(lienzo, pm, 700, 1040 + (1 - ent3) * 160, alfa * ent3)
        return
    pant = pantalla(e['capturas'], p, e['dur'])
    movil(lienzo, pant, (W - PANT_W) / 2 - BISEL, 440 + (1 - ent) * 140, alfa * ent)


def escena_intro(lienzo, e, local, alfa):
    ent = rebote((local - 0.1) / 0.9)
    lado = int(380 * (0.6 + 0.4 * ent))
    pegar(lienzo, brillo(LIMA, 900, 0.28), (W - 900) / 2, 760 - 450, alfa * limitar(local / 0.8))
    pegar(lienzo, icono_app(lado), (W - lado) / 2, 760 - lado / 2, alfa * limitar(local / 0.4))
    nombre = titulo_cache('Glaux', 'ExtraBold', 136, TEXTO)
    e2 = salida_cubica((local - 0.6) / 0.7)
    pegar(lienzo, nombre, (W - nombre.width) / 2, 1000 + (1 - e2) * 40, alfa * e2)
    lema = titulo_cache('Tu agenda del insti', 'SemiBold', 56, TEXTO2)
    e3 = salida_cubica((local - 1.0) / 0.7)
    pegar(lienzo, lema, (W - lema.width) / 2, 1190 + (1 - e3) * 30, alfa * e3)


@lru_cache(None)
def titulo_cache(texto, peso, tam, color):
    return texto_img(texto, peso, tam, color, centrado=True)


@lru_cache(None)
def chip(texto, color):
    fi, ft = fuente_iconos(40), fuente('ExtraBold', 40)
    ancho = int(40 + 12 + ft.getlength(texto) + 56)
    img = Image.new('RGBA', (ancho, 80), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, ancho - 1, 79), radius=40, fill=SUPERFICIE2 + (240,))
    d.text((26, 40), chr(ICONOS['check_circle']), font=fi, fill=color, anchor='lm')
    d.text((26 + 40 + 12, 41), texto, font=ft, fill=TEXTO, anchor='lm')
    return img


def escena_final(lienzo, e, local, alfa):
    ent = rebote(local / 0.8)
    lado = int(300 * (0.7 + 0.3 * ent))
    pegar(lienzo, brillo(LIMA, 800, 0.25), (W - 800) / 2, 640 - 400, alfa * limitar(local / 0.6))
    pegar(lienzo, icono_app(lado), (W - lado) / 2, 640 - lado / 2, alfa * limitar(local / 0.3))
    nombre = titulo_cache('Glaux', 'ExtraBold', 128, TEXTO)
    pegar(lienzo, nombre, (W - nombre.width) / 2, 830, alfa * salida_cubica((local - 0.3) / 0.6))
    chips = [chip('Gratis', LIMA), chip('Sin anuncios', LAVANDA), chip('Sin cuentas', MELOCOTON)]
    total = sum(c.width for c in chips) + 24 * (len(chips) - 1)
    x = (W - total) / 2
    for k, c in enumerate(chips):
        ek = salida_cubica((local - 0.8 - 0.25 * k) / 0.5)
        pegar(lienzo, c, x, 1050 + (1 - ek) * 30, alfa * ek)
        x += c.width + 24
    plat = titulo_cache('Android · Windows · Mac · iPhone', 'Bold', 46, TEXTO2)
    pegar(lienzo, plat, (W - plat.width) / 2, 1190, alfa * salida_cubica((local - 1.7) / 0.6))


def escena_grupos(lienzo, e, local, alfa):
    bloque_titulo(lienzo, e, local, alfa)
    d_alfa = alfa * salida_cubica((local - 0.25) / 0.6)
    # Ranking de la semana.
    tarjeta = Image.new('RGBA', (940, 600), (0, 0, 0, 0))
    d = ImageDraw.Draw(tarjeta)
    d.rounded_rectangle((0, 0, 939, 599), radius=48, fill=SUPERFICIE + (250,))
    d.text((44, 62), chr(ICONOS['emoji_events']), font=fuente_iconos(48), fill=LIMA, anchor='lm')
    d.text((108, 62), 'Ranking de la semana', font=fuente('ExtraBold', 44), fill=TEXTO, anchor='lm')
    filas = [('Lucía', 6 * 60 + 20, LAVANDA), ('Tú', 5 * 60 + 45, LIMA), ('Marcos', 4 * 60 + 10, MELOCOTON), ('Sara', 2 * 60 + 30, CIELO)]
    for k, (nombre, minutos, color) in enumerate(filas):
        y = 150 + k * 108
        crece = suave((local - 0.6 - 0.18 * k) / 1.1)
        d.ellipse((44, y, 44 + 72, y + 72), fill=color)
        d.text((80, y + 37), str(k + 1), font=fuente('ExtraBold', 38), fill=OSCURO, anchor='mm')
        d.text((140, y + 20), nombre, font=fuente('ExtraBold', 38), fill=TEXTO, anchor='lm')
        barra = int(560 * minutos / 400 * crece)
        d.rounded_rectangle((140, y + 50, 140 + 560, y + 66), radius=8, fill=SUPERFICIE2)
        if barra > 8:
            d.rounded_rectangle((140, y + 50, 140 + barra, y + 66), radius=8, fill=color)
        m = int(minutos * crece)
        d.text((896, y + 36), f'{m // 60} h {m % 60:02d}', font=fuente('ExtraBold', 36), fill=TEXTO, anchor='rm')
        if nombre == 'Tú':
            d.rounded_rectangle((26, y - 14, 914, y + 86), radius=26, outline=LIMA, width=3)
    pegar(lienzo, tarjeta, 70, 440 + (1 - d_alfa) * 60, d_alfa)
    # Chat.
    chat = Image.new('RGBA', (940, 520), (0, 0, 0, 0))
    d = ImageDraw.Draw(chat)
    d.rounded_rectangle((0, 0, 939, 519), radius=48, fill=SUPERFICIE + (250,))
    d.text((44, 60), chr(ICONOS['chat']), font=fuente_iconos(46), fill=LAVANDA, anchor='lm')
    d.text((106, 60), 'Chat del grupo', font=fuente('ExtraBold', 44), fill=TEXTO, anchor='lm')
    mensajes = [
        ('Marcos', '¿Alguien tiene los apuntes de Física?', False),
        ('Tú', '¡Te los paso ahora mismo!', True),
        ('Lucía', '¿Estudiamos juntos a las 17:00?', False),
    ]
    ft = fuente('Bold', 36)
    for k, (quien, texto, mio) in enumerate(mensajes):
        ek = salida_cubica((local - 1.1 - 0.7 * k) / 0.4)
        if ek <= 0:
            continue
        y = 130 + k * 124
        ancho = int(ft.getlength(texto)) + 56
        x = 940 - 44 - ancho if mio else 44
        burbuja = Image.new('RGBA', (ancho, 96), (0, 0, 0, 0))
        db = ImageDraw.Draw(burbuja)
        db.rounded_rectangle((0, 0, ancho - 1, 95), radius=34, fill=(LIMA if mio else SUPERFICIE2) + (255,))
        if not mio:
            db.text((28, 24), quien, font=fuente('ExtraBold', 24), fill=LAVANDA, anchor='lm')
        db.text((28, 62 if not mio else 48), texto, font=ft, fill=OSCURO if mio else TEXTO, anchor='lm')
        chat.alpha_composite(con_alfa(burbuja, ek), (x, int(y + (1 - ek) * 20)))
    e2 = alfa * salida_cubica((local - 0.6) / 0.6)
    pegar(lienzo, chat, 70, 1100 + (1 - e2) * 60, e2)


# ============================================================================
# Línea de tiempo, audio y vídeo
# ============================================================================

def preparar():
    escenas, t = [], 0.0
    for e in ESCENAS:
        palabras = json.loads((SALIDA / f"{e['id']}.json").read_text(encoding='utf-8'))
        antes = 0.9 if e.get('tipo') == 'intro' else 0.45
        despues = 2.2 if e.get('tipo') == 'final' else 0.6
        voz = palabras[-1]['fin']
        dur = antes + voz + despues
        escenas.append(dict(e, t0=t, dur=dur, voz=t + antes,
                            lineas=lineas_subtitulos(e['texto'], palabras, t + antes)))
        t += dur
    return escenas, t


def fotograma(escenas, t):
    i = next(k for k, e in enumerate(escenas) if e['t0'] <= t < e['t0'] + e['dur'] or k == len(escenas) - 1)
    e = escenas[i]
    local = t - e['t0']
    p = limitar(local / e['dur'])
    acento = ACENTO[e['id']]
    if i > 0 and local < 0.8:
        acento = mezclar(ACENTO[escenas[i - 1]['id']], acento, suave(local / 0.8))
    lienzo = fondo(t, acento)
    entrada = salida_cubica(local / 0.4)
    salida = 1.0 if i == len(escenas) - 1 else 1 - suave((local - (e['dur'] - 0.35)) / 0.35)
    alfa = entrada * salida
    tipo = e.get('tipo')
    if tipo == 'intro':
        escena_intro(lienzo, e, local, alfa)
    elif tipo == 'final':
        escena_final(lienzo, e, local, alfa)
        lienzo.alpha_composite(Image.new('RGBA', (W, H), (0, 0, 0, int(255 * suave((local - (e['dur'] - 0.8)) / 0.8)))))
    elif tipo == 'grupos':
        escena_grupos(lienzo, e, local, alfa)
    else:
        escena_capturas(lienzo, e, local, p, alfa)
    dibujar_subtitulos(lienzo, t, e['lineas'])
    return lienzo.convert('RGB')


def musica(duracion, ruta, sr=44100):
    """Música de fondo suave hecha aquí mismo (acordes lentos), sin derechos de autor."""
    t = np.arange(int(duracion * sr)) / sr
    nota = lambda n: 440 * 2 ** ((n - 69) / 12)  # noqa: E731
    acordes = [(57, 60, 64, 69), (53, 57, 60, 65), (48, 52, 55, 64), (55, 59, 62, 67)]  # Lam Fa Do Sol
    largo = 4.0
    senal = np.zeros_like(t)
    for k in range(int(duracion / largo) + 2):
        notas = acordes[k % len(acordes)]
        ini = k * largo - 0.8
        env = np.clip((t - ini) / 1.2, 0, 1) * np.clip((ini + largo + 1.6 - t) / 1.6, 0, 1)
        if not env.any():
            continue
        for n in notas:
            f = nota(n)
            senal += env * (np.sin(2 * np.pi * f * t) + 0.5 * np.sin(2 * np.pi * (f + 0.7) * t)
                            + 0.12 * np.sin(2 * np.pi * 2 * f * t))
    senal /= np.abs(senal).max()
    senal *= np.clip(t / 2.0, 0, 1) * np.clip((duracion - t) / 3.0, 0, 1)
    datos = (senal * 0.5 * 32767).astype(np.int16)
    with wave.open(str(ruta), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(sr)
        w.writeframes(datos.tobytes())


def audio(escenas, total, ruta):
    musica(total, SALIDA / 'musica.wav')
    entradas, filtros = ['-i', str(SALIDA / 'musica.wav')], ['[0:a]volume=0.075[m]']
    for k, e in enumerate(escenas, start=1):
        entradas += ['-i', str(SALIDA / f"{e['id']}.mp3")]
        ms = int(e['voz'] * 1000)
        filtros.append(f'[{k}:a]aresample=44100,adelay={ms}|{ms},volume=1.0[v{k}]')
    mezcla = ''.join(f'[v{k}]' for k in range(1, len(escenas) + 1))
    filtros.append(f'[m]{mezcla}amix=inputs={len(escenas) + 1}:normalize=0,'
                   f'loudnorm=I=-16:TP=-1.5:LRA=11,apad,atrim=0:{total:.2f}[a]')
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', *entradas, '-filter_complex', ';'.join(filtros),
                    '-map', '[a]', '-ar', '44100', '-ac', '2', str(ruta)], check=True)


def main():
    escenas, total = preparar()
    print(f'Duración: {total:.1f} s')
    if '--fotos' in sys.argv:
        for s in sys.argv[sys.argv.index('--fotos') + 1].split(','):
            fotograma(escenas, float(s)).save(SALIDA / f'foto_{float(s):05.1f}.png')
        return
    audio(escenas, total, SALIDA / 'audio.wav')
    sin_audio = SALIDA / 'video_sin_audio.mp4'
    proc = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24',
                             '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'medium',
                             '-crf', '20', '-pix_fmt', 'yuv420p', str(sin_audio)], stdin=subprocess.PIPE)
    n = int(total * FPS)
    for f in range(n):
        proc.stdin.write(fotograma(escenas, f / FPS).tobytes())
        if f % (FPS * 10) == 0:
            print(f'  {f / FPS:5.1f} s de {total:.1f}', flush=True)
    proc.stdin.close()
    proc.wait()
    VIDEO.parent.mkdir(exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', str(sin_audio), '-i', str(SALIDA / 'audio.wav'),
                    '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', '-shortest', str(VIDEO)],
                   check=True)
    print(f'Listo: {VIDEO}')


if __name__ == '__main__':
    main()
