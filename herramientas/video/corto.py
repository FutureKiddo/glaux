"""Vídeo corto de Glaux para TikTok, Instagram Reels y YouTube Shorts (~45 s, 1080x1920).

Uso:  <python con numpy, pillow y edge_tts> herramientas/video/corto.py              → entregas/Glaux-corto.mp4
      <python ...> herramientas/video/corto.py --fotos 0.5,6,20                       → esos segundos, en PNG

Lo que lo hace "de vídeo corto" (ver guion_corto.py): gancho en el primer segundo,
cambios cada ~2 s, subtítulos grandes palabra a palabra en la zona segura, música
con ritmo que baja cuando habla la voz, efectos en los cortes y sonido a -14 LUFS.
"""
import asyncio
import hashlib
import json
import math
import subprocess
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

AQUI = Path(__file__).resolve().parent
sys.path.insert(0, str(AQUI))
from guion_corto import ESCENAS, TONO, VELOCIDAD, VOZ  # noqa: E402
from montar import (  # noqa: E402
    AGUA, CIELO, CORAL, FONDO, ICONOS, LAVANDA, LIMA, MELOCOTON, MENTA, OSCURO, ROSA, SUPERFICIE2, TEXTO,
    brillo, captura, fuente, fuente_iconos, icono_app, limitar, marco_movil, mezclar, pegar, rebote, salida_cubica,
    suave,
)

RAIZ = AQUI.parents[1]
SALIDA = AQUI / 'salida'
VIDEO = RAIZ / 'entregas' / 'Glaux-corto.mp4'
PORTADA = RAIZ / 'entregas' / 'Glaux-corto-portada.jpg'
W, H, FPS, SR = 1080, 1920, 30, 44100
PULSO = 0.5  # 120 pulsaciones por minuto: los cortes caen en el ritmo
PREFIJO = 'corto'  # nombre de los archivos de voz y mezcla en salida/ (el tutorial usa otro)

ACENTO = {
    'gancho': LIMA, 'hoy': MELOCOTON, 'semana': CIELO, 'ia': LAVANDA, 'notas': MENTA,
    'grupo': AGUA, 'pomodoro': CORAL, 'aparatos': ROSA, 'cierre': LIMA,
}
ICONOS_EXTRA = {'devices': 0xe326, 'event_note': 0xe616, 'auto_awesome': 0xe65f}

# Zona segura de TikTok, Reels y Shorts: arriba (pestañas), abajo (descripción) y a la
# derecha (me gusta, comentarios...). Lo importante va dentro.
SEGURA_X0, SEGURA_X1 = 70, 900
TITULO_Y = 270
SUBTITULO_Y = 1395


# ============================================================================
# Voz (Edge TTS, con el momento de cada palabra)
# ============================================================================

async def _voz(e):
    import edge_tts

    mp3, js = SALIDA / f"{PREFIJO}_{e['id']}.mp3", SALIDA / f"{PREFIJO}_{e['id']}.json"
    huella = hashlib.sha1(f"{VOZ}{VELOCIDAD}{TONO}{e['texto']}".encode()).hexdigest()
    if js.exists() and json.loads(js.read_text(encoding='utf-8')).get('huella') == huella and mp3.exists():
        return
    palabras = []
    com = edge_tts.Communicate(e['texto'], VOZ, rate=VELOCIDAD, pitch=TONO, boundary='WordBoundary')
    with open(mp3, 'wb') as f:
        async for trozo in com.stream():
            if trozo['type'] == 'audio':
                f.write(trozo['data'])
            elif trozo['type'] == 'WordBoundary':
                ini = trozo['offset'] / 1e7
                palabras.append({'texto': trozo['text'], 'ini': ini, 'fin': ini + trozo['duration'] / 1e7})
    js.write_text(json.dumps({'huella': huella, 'palabras': palabras}, ensure_ascii=False), encoding='utf-8')
    print(f"voz {e['id']}: {palabras[-1]['fin']:.1f} s")


def voces():
    SALIDA.mkdir(exist_ok=True)

    async def todas():
        for e in ESCENAS:
            await _voz(e)

    asyncio.run(todas())


def leer_mp3(ruta):
    """El mp3 como muestras float a 44,1 kHz (con ffmpeg)."""
    datos = subprocess.run(['ffmpeg', '-loglevel', 'error', '-i', str(ruta), '-f', 'f32le', '-ac', '1', '-ar', str(SR), '-'],
                           check=True, capture_output=True).stdout
    return np.frombuffer(datos, np.float32).copy()


# ============================================================================
# Tiempos: cada escena dura su voz (más un respiro), redondeado al ritmo
# ============================================================================

def preparar():
    escenas, t = [], 0.0
    for e in ESCENAS:
        palabras = json.loads((SALIDA / f"{PREFIJO}_{e['id']}.json").read_text(encoding='utf-8'))['palabras']
        antes = 0.08 if e['id'] == 'gancho' else 0.12
        despues = 2.4 if e.get('tipo') == 'cierre' else 0.3
        dur = math.ceil((antes + palabras[-1]['fin'] + despues) / PULSO) * PULSO
        escenas.append(dict(e, t0=t, dur=dur, voz=t + antes, palabras=palabras, trozos=trozos_subtitulos(e['texto'], palabras, t + antes)))
        t += dur
    return escenas, t


def _norm(s):
    return ''.join(ch for ch in s.lower() if ch.isalnum())


def trozos_subtitulos(texto, palabras, desfase):
    """Subtítulos de 1 a 3 palabras: [(inicio, fin, [(palabra, inicio)])]."""
    tokens, tiempos, j = texto.split(), [], 0
    for tok in tokens:
        n, t_ini = _norm(tok), None
        for k in range(j, min(j + 4, len(palabras))):
            if n and (_norm(palabras[k]['texto']) == n or _norm(palabras[k]['texto']).startswith(n[:4])):
                t_ini, j = palabras[k]['ini'], k + 1
                break
        tiempos.append(t_ini if t_ini is not None else (tiempos[-1] + 0.12 if tiempos else 0.0))
    f = fuente('Black' if (AQUI.parents[1] / 'assets/fonts/Nunito-Black.ttf').exists() else 'ExtraBold', 82)
    trozos, actual = [], []
    for tok, t in zip(tokens, tiempos):
        prueba = ' '.join([w for w, _ in actual] + [tok])
        corta = actual and (len(actual) >= 3 or f.getlength(prueba) > SEGURA_X1 - SEGURA_X0 - 40 or actual[-1][0][-1] in '.,:?!')
        if corta:
            trozos.append(actual)
            actual = []
        actual.append((tok, t + desfase))
    if actual:
        trozos.append(actual)
    fin_voz = palabras[-1]['fin'] + desfase
    return [(tr[0][1] - 0.04, trozos[i + 1][0][1] - 0.04 if i + 1 < len(trozos) else fin_voz + 0.35, tr)
            for i, tr in enumerate(trozos)]


# ============================================================================
# Dibujo
# ============================================================================

def fondo(t, acento):
    lienzo = Image.new('RGBA', (W, H), FONDO + (255,))
    lienzo.alpha_composite(brillo(acento, 1600, 0.22), (int(-560 + 220 * math.sin(t * 0.9)), int(-420 + 160 * math.cos(t * 0.7))))
    lienzo.alpha_composite(brillo(LAVANDA, 1700, 0.12), (int(220 + 180 * math.cos(t * 0.6)), int(980 + 200 * math.sin(t * 0.8))))
    return lienzo


@lru_cache(None)
def titulo_img(texto, acento):
    """El título en dos líneas como mucho, centrado, con lo que va entre *asteriscos* en color."""
    f = fuente('ExtraBold', 88)
    lineas = []
    for linea in texto.split('\n'):
        trozos = []
        for i, parte in enumerate(linea.split('*')):
            if parte:
                trozos.append((parte, i % 2 == 1))
        lineas.append(trozos)
    # Si una línea no cabe, se parte en dos por el resaltado.
    ancho_max = SEGURA_X1 - SEGURA_X0
    final = []
    for trozos in lineas:
        if sum(f.getlength(p) for p, _ in trozos) > ancho_max and len(trozos) > 1:
            final.extend([[trozos[0]], trozos[1:]])
        else:
            final.append(trozos)
    alto_linea = 104
    img = Image.new('RGBA', (W, alto_linea * len(final) + 30), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for i, trozos in enumerate(final):
        ancho = sum(f.getlength(p) for p, _ in trozos)
        x = (W - ancho) / 2
        for parte, color in trozos:
            d.text((x, i * alto_linea + 6), parte, font=f, fill=(acento if color else TEXTO) + (255,),
                   stroke_width=4, stroke_fill=OSCURO + (255,))
            x += f.getlength(parte)
    return img


@lru_cache(None)
def pegatina(icono, acento):
    """Icono en un círculo de color (como una pegatina)."""
    lado = 150
    img = Image.new('RGBA', (lado + 30, lado + 30), (0, 0, 0, 0))
    sombra = Image.new('L', img.size, 0)
    ImageDraw.Draw(sombra).ellipse((18, 24, 18 + lado, 24 + lado), fill=140)
    img.paste((0, 0, 0, 255), (0, 0), sombra.filter(ImageFilter.GaussianBlur(10)))
    d = ImageDraw.Draw(img)
    d.ellipse((15, 15, 15 + lado, 15 + lado), fill=acento + (255,))
    codigo = ICONOS.get(icono) or ICONOS_EXTRA[icono]
    d.text((15 + lado / 2, 15 + lado / 2), chr(codigo), font=fuente_iconos(84), fill=OSCURO, anchor='mm')
    return img


PANT_W, PANT_H = 640, 1386


def pantalla(e, p):
    """Lo que se ve en el móvil: cada captura su parte de la escena, con un deslizamiento
    rápido al cambiar (como pasar historias) y un poco de desplazamiento hacia abajo."""
    caps = e['capturas']
    n = len(caps)
    i = min(n - 1, int(p * n))
    local = p * n - i

    def una(k, q):
        nombre, desde, zoom = (caps[k] + (0, 1.0)[len(caps[k]) - 1:] if isinstance(caps[k], tuple) else (caps[k], 0, 1.0))
        img, util, escala = captura(nombre, PANT_W)
        ini = int(desde * escala)
        recorrido = min(max(0, util - PANT_H - ini), 90 * e['dur'] / n)
        y = ini + int(recorrido * suave((q - 0.15) / 0.8))
        recorte = img.crop((0, y, PANT_W, y + PANT_H))
        if recorte.height < PANT_H:
            relleno = Image.new('RGB', (PANT_W, PANT_H), img.getpixel((4, img.height - 1)))
            relleno.paste(recorte, (0, 0))
            recorte = relleno
        if zoom > 1.0:
            z = 1 + (zoom - 1) * suave(q / 0.7)
            ancho, alto = int(PANT_W / z), int(PANT_H / z)
            recorte = recorte.crop(((PANT_W - ancho) // 2, 0, (PANT_W - ancho) // 2 + ancho, alto)).resize((PANT_W, PANT_H), Image.BILINEAR)
        return recorte

    actual = una(i, local)
    # Al cambiar de captura, la nueva entra deslizándose (0,22 s) y la anterior se va a la izquierda.
    umbral = 0.22 / (e['dur'] / n)
    if i > 0 and local < umbral:
        q = salida_cubica(local / umbral)
        anterior = una(i - 1, 1.0)
        lienzo = Image.new('RGB', (PANT_W, PANT_H))
        lienzo.paste(anterior, (int(-PANT_W * q), 0))
        lienzo.paste(actual, (int(PANT_W * (1 - q)), 0))
        return lienzo
    return actual


def movil(lienzo, pant, cx, y, escala=1.0, alfa=1.0):
    marco, mascara = marco_movil(pant.width, pant.height)
    img = marco.copy()
    img.paste(pant, (60 + 16, 60 + 16), mascara)
    ImageDraw.Draw(img).ellipse((60 + 16 + pant.width / 2 - 10, 60 + 30, 60 + 16 + pant.width / 2 + 10, 60 + 50), fill=(12, 11, 16))
    if abs(escala - 1) > 0.002:
        img = img.resize((int(img.width * escala), int(img.height * escala)), Image.BILINEAR)
    pegar(lienzo, img, cx - img.width / 2, y - 60 * escala, alfa)


@lru_cache(None)
def portatil(nombre):
    """Una captura apaisada dentro de un portátil."""
    img = Image.open(RAIZ / 'test_capturas' / 'capturas' / f'{nombre}.png').convert('RGB')
    ancho = 880
    pant = img.resize((ancho, int(img.height * ancho / img.width)), Image.LANCZOS)
    pant = pant.crop((0, 0, ancho, min(pant.height, 550)))
    w, h = ancho + 40, pant.height + 40
    marco = Image.new('RGBA', (w + 120, h + 120), (0, 0, 0, 0))
    sombra = Image.new('L', marco.size, 0)
    ImageDraw.Draw(sombra).rounded_rectangle((60, 80, 60 + w, 80 + h + 40), radius=36, fill=150)
    marco.paste((0, 0, 0, 255), (0, 0), sombra.filter(ImageFilter.GaussianBlur(26)))
    d = ImageDraw.Draw(marco)
    d.rounded_rectangle((60, 60, 60 + w, 60 + h), radius=28, fill=(52, 48, 64))
    mascara = Image.new('L', pant.size, 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, pant.width - 1, pant.height - 1), radius=14, fill=255)
    marco.paste(pant, (80, 80), mascara)
    # La base del portátil.
    d.rounded_rectangle((20, 60 + h - 6, 100 + w, 60 + h + 26), radius=14, fill=(70, 66, 84))
    return marco


def subtitulos(lienzo, t, trozos, acento):
    for ini, fin, palabras in trozos:
        if not (ini <= t < fin):
            continue
        f = fuente('ExtraBold', 82)
        texto = ' '.join(w for w, _ in palabras)
        ancho = f.getlength(texto)
        pop = rebote(limitar((t - ini) / 0.16))
        escala = 0.82 + 0.18 * pop
        capa = Image.new('RGBA', (int(ancho) + 60, 140), (0, 0, 0, 0))
        d = ImageDraw.Draw(capa)
        x = 30
        for w, tw in palabras:
            color = acento if tw <= t < tw + 0.42 else TEXTO
            d.text((x, 70), w, font=f, fill=color + (255,), anchor='lm', stroke_width=9, stroke_fill=OSCURO + (255,))
            x += f.getlength(w + ' ')
        if escala < 0.999:
            capa = capa.resize((int(capa.width * escala), int(capa.height * escala)), Image.BILINEAR)
        pegar(lienzo, capa, (W - capa.width) / 2 - 20, SUBTITULO_Y - capa.height / 2)


# ============================================================================
# Escenas
# ============================================================================

def escena_movil(lienzo, e, local, p, acento):
    ent = rebote(limitar(local / 0.38))
    # El móvil sube desde abajo con un pequeño rebote, y luego respira (se acerca un poco).
    y = 560 + (1 - ent) * 260
    escala = 1.0 + 0.03 * suave(local / e['dur'])
    if e['id'] == 'gancho':
        y, escala = 600 - 40 * suave(local / e['dur']), 1.05 + 0.05 * suave(local / e['dur'])
    movil(lienzo, pantalla(e, p), W / 2, y, escala, limitar(local / 0.12) if e['id'] != 'gancho' else 1.0)
    pega = pegatina(e['icono'], acento)
    q = rebote(limitar((local - 0.18) / 0.3))
    if q > 0.01:
        giro = math.sin(local * 3.2) * 6
        img = pega.rotate(giro, resample=Image.BICUBIC, expand=False)
        if q < 0.999:
            img = img.resize((max(1, int(img.width * q)), max(1, int(img.height * q))), Image.BILINEAR)
        pegar(lienzo, img, 770 - img.width / 2 + 75, 560 - img.height / 2)


def escena_aparatos(lienzo, e, local, p, acento):
    lap = portatil(e['tableta'])
    q = salida_cubica(limitar(local / 0.4))
    pegar(lienzo, lap, (W - lap.width) / 2 - (1 - q) * 500, 560, q)
    m = rebote(limitar((local - 0.35) / 0.4))
    if m > 0.01:
        pant = pantalla(e, p)
        movil(lienzo, pant, 790, 900 + (1 - m) * 500, 0.55, limitar((local - 0.35) / 0.15))
    pega = pegatina(e['icono'], acento)
    s = rebote(limitar((local - 0.2) / 0.3))
    if s > 0.01:
        img = pega.resize((max(1, int(pega.width * s)), max(1, int(pega.height * s))), Image.BILINEAR)
        pegar(lienzo, img, 170 - img.width / 2, 1250 - img.height / 2)


@lru_cache(None)
def chip(texto, acento):
    f = fuente('ExtraBold', 50)
    ancho = int(f.getlength(texto)) + 80
    img = Image.new('RGBA', (ancho, 96), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, ancho - 1, 95), radius=48, fill=acento + (255,))
    d.text((ancho / 2, 49), texto, font=f, fill=OSCURO, anchor='mm')
    return img


def escena_cierre(lienzo, e, local, acento):
    q = rebote(limitar(local / 0.45))
    lado = int(340 * (0.6 + 0.4 * q))
    icono = icono_app(lado)
    pegar(lienzo, icono, (W - lado) / 2, 360 + (340 - lado) / 2, limitar(local / 0.15))
    t2 = salida_cubica(limitar((local - 0.2) / 0.3))
    nombre = titulo_img('Glaux', acento)
    pegar(lienzo, nombre, 0, 740 + (1 - t2) * 40, t2)
    lema = titulo_cache('Tu curso, en una app', 'Bold', 54, TEXTO)
    pegar(lienzo, lema, (W - lema.width) / 2, 870, salida_cubica(limitar((local - 0.35) / 0.3)))
    for k, (texto, color) in enumerate([('Gratis', LIMA), ('Sin anuncios', MELOCOTON), ('Sin cuenta', LAVANDA)]):
        c = chip(texto, color)
        s = rebote(limitar((local - 0.6 - 0.22 * k) / 0.3))
        if s > 0.01:
            img = c.resize((max(1, int(c.width * s)), max(1, int(c.height * s))), Image.BILINEAR)
            pegar(lienzo, img, (W - img.width) / 2, 1000 + k * 118 + (c.height - img.height) / 2)
    # Llamada a la acción, que late con el ritmo.
    cta = chip('Enlace en el perfil', TEXTO)
    s = salida_cubica(limitar((local - 1.4) / 0.3)) * (1 + 0.04 * math.sin(local * math.pi * 2 / PULSO))
    if s > 0.01:
        img = cta.resize((max(1, int(cta.width * s)), max(1, int(cta.height * s))), Image.BILINEAR)
        pegar(lienzo, img, (W - img.width) / 2, 1420 - img.height / 2)


@lru_cache(None)
def titulo_cache(texto, peso, tam, color):
    f = fuente(peso, tam)
    ancho = int(f.getlength(texto)) + 10
    img = Image.new('RGBA', (ancho, int(tam * 1.4)), (0, 0, 0, 0))
    ImageDraw.Draw(img).text((5, 0), texto, font=f, fill=color + (255,))
    return img


def fotograma(escenas, t):
    i = next(k for k, e in enumerate(escenas) if e['t0'] <= t < e['t0'] + e['dur'] or k == len(escenas) - 1)
    e = escenas[i]
    local = t - e['t0']
    p = limitar(local / e['dur'])
    acento = ACENTO[e['id']]
    if i > 0 and local < 0.3:
        acento_fondo = mezclar(ACENTO[escenas[i - 1]['id']], acento, suave(local / 0.3))
    else:
        acento_fondo = acento
    lienzo = fondo(t, acento_fondo)
    if e.get('tipo') == 'cierre':
        escena_cierre(lienzo, e, local, acento)
    elif e['id'] == 'aparatos':
        escena_aparatos(lienzo, e, local, p, acento)
    else:
        escena_movil(lienzo, e, local, p, acento)
    if e.get('tipo') != 'cierre':
        tit = titulo_img(e['titulo'], acento)
        # El título entra de golpe (un poco más grande) y se asienta: nada de fundidos lentos.
        q = salida_cubica(limitar(local / 0.22)) if e['id'] != 'gancho' else 1.0
        if q < 0.999:
            tit = tit.resize((int(tit.width * (1.12 - 0.12 * q)), int(tit.height * (1.12 - 0.12 * q))), Image.BILINEAR)
        pegar(lienzo, tit, (W - tit.width) / 2, TITULO_Y - (tit.height - titulo_img(e['titulo'], acento).height) / 2, q)
    # En el cierre ya se lee todo en pantalla (y los subtítulos taparían las píldoras).
    if e.get('tipo') != 'cierre':
        subtitulos(lienzo, t, e['trozos'], acento)
    # Un destello muy corto en cada corte (marca el ritmo).
    if i > 0 and local < 0.08:
        lienzo.alpha_composite(Image.new('RGBA', (W, H), (255, 255, 255, int(60 * (1 - local / 0.08)))))
    return lienzo.convert('RGB')


# ============================================================================
# Sonido: música con ritmo (hecha aquí, sin derechos), voz, efectos y -14 LUFS
# ============================================================================

def musica(total):
    n = int(total * SR)
    t = np.arange(n) / SR
    out = np.zeros(n)
    nota = lambda m: 440 * 2 ** ((m - 69) / 12)  # noqa: E731
    acordes = [(57, 60, 64), (53, 57, 60), (48, 52, 55), (55, 59, 62)]  # Lam Fa Do Sol
    compas = 4 * PULSO
    rng = np.random.default_rng(7)
    for b in range(int(total / PULSO) + 1):
        ini = b * PULSO
        k = int(ini * SR)
        if k >= n:
            break
        # Bombo en cada pulso.
        L = int(0.28 * SR)
        tt = np.arange(L) / SR
        bombo = np.sin(2 * np.pi * (45 * tt + (110 / 18) * (1 - np.exp(-18 * tt)))) * np.exp(-tt * 11)
        out[k:k + L] += 0.9 * bombo[:max(0, min(L, n - k))]
        # Palmada en el 2 y el 4.
        if b % 2 == 1:
            L2 = int(0.18 * SR)
            ruido = rng.standard_normal(L2)
            ruido = np.diff(ruido, prepend=0) * np.exp(-np.arange(L2) / SR * 22)
            out[k:k + L2] += 0.22 * ruido[:max(0, min(L2, n - k))]
        # Platillo en las corcheas.
        for medio in (0, PULSO / 2):
            k2 = int((ini + medio) * SR)
            L3 = int(0.05 * SR)
            if k2 + L3 < n:
                h = np.diff(rng.standard_normal(L3 + 1)) * np.exp(-np.arange(L3) / SR * 90)
                out[k2:k2 + L3] += 0.07 * h
    # Bajo y acordes, un acorde por compás.
    for c in range(int(total / compas) + 1):
        ini = c * compas
        notas = acordes[c % 4]
        k, L = int(ini * SR), int(compas * SR)
        if k >= n:
            break
        L = min(L, n - k)
        tt = np.arange(L) / SR
        env = np.minimum(1, tt / 0.04) * np.exp(-tt * 0.5)
        acorde = sum(np.sin(2 * np.pi * nota(m) * tt) + 0.3 * np.sin(2 * np.pi * nota(m + 12) * tt) for m in notas)
        out[k:k + L] += 0.10 * env * acorde
        for corchea in range(8):
            k2 = k + int(corchea * PULSO / 2 * SR)
            L2 = int(0.22 * SR)
            if k2 + L2 >= n:
                break
            t2 = np.arange(L2) / SR
            f0 = nota(notas[0] - 24)
            bajo = (np.sin(2 * np.pi * f0 * t2) + 0.35 * np.sin(2 * np.pi * 2 * f0 * t2)) * np.exp(-t2 * 9)
            out[k2:k2 + L2] += 0.32 * bajo
    out /= np.abs(out).max() + 1e-9
    # Entra ya fuerte (es el gancho) y se apaga al final.
    out *= np.clip((total - t) / 1.2, 0, 1)
    return out


def efectos(escenas, total):
    n = int(total * SR)
    out = np.zeros(n)
    rng = np.random.default_rng(3)
    for i, e in enumerate(escenas):
        k = int(e['t0'] * SR)
        if i > 0:  # "whoosh" en cada corte: ruido que sube de tono
            L = int(0.32 * SR)
            r = rng.standard_normal(L)
            env = np.sin(np.linspace(0, np.pi, L)) ** 2
            # Filtro paso alto que se abre: mezcla de ruido y su derivada.
            mezcla = np.linspace(0.2, 1, L)
            woosh = (1 - mezcla) * np.convolve(r, np.ones(12) / 12, 'same') + mezcla * np.diff(r, prepend=0) * 0.5
            out[max(0, k - L // 2):max(0, k - L // 2) + L] += 0.35 * (env * woosh)[:n - max(0, k - L // 2)]
        # "Pop" cuando sale la pegatina.
        k2 = int((e['t0'] + 0.2) * SR)
        L = int(0.09 * SR)
        tt = np.arange(L) / SR
        pop = np.sin(2 * np.pi * (900 * tt - 2400 * tt * tt)) * np.exp(-tt * 45)
        if k2 + L < n:
            out[k2:k2 + L] += 0.18 * pop
    return out


def audio(escenas, total, ruta):
    n = int(total * SR)
    voz = np.zeros(n)
    activa = np.zeros(n)
    for e in escenas:
        clip = leer_mp3(SALIDA / f"{PREFIJO}_{e['id']}.mp3")
        k = int(e['voz'] * SR)
        L = min(len(clip), n - k)
        voz[k:k + L] += clip[:L]
        for pal in e['palabras']:
            a, b = int((e['voz'] + pal['ini'] - 0.12) * SR), int((e['voz'] + pal['fin'] + 0.2) * SR)
            activa[max(0, a):min(n, b)] = 1
    # La música baja cuando habla la voz (suave, para que no "bombee").
    ventana = int(0.12 * SR)
    activa = np.convolve(activa, np.ones(ventana) / ventana, 'same')
    mezcla = 0.42 * musica(total) * (1 - 0.6 * activa) + 1.0 * voz + efectos(escenas, total)
    mezcla /= max(1.0, np.abs(mezcla).max() / 0.95)
    crudo = SALIDA / f'{PREFIJO}_mezcla.wav'
    datos = (np.clip(mezcla, -1, 1) * 32767).astype(np.int16)
    import wave
    with wave.open(str(crudo), 'wb') as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(datos.tobytes())
    # -14 LUFS: el volumen al que TikTok, Instagram y YouTube igualan los vídeos.
    # Dos pasadas: se mide y luego se corrige (en clips cortos, una sola pasada se queda corta).
    objetivo = 'I=-14:TP=-1:LRA=9'
    medida = subprocess.run(['ffmpeg', '-hide_banner', '-i', str(crudo), '-af', f'loudnorm={objetivo}:print_format=json',
                             '-f', 'null', '-'], capture_output=True, text=True).stderr
    m = json.loads(medida[medida.rindex('{'):medida.rindex('}') + 1])
    filtro = (f"loudnorm={objetivo}:measured_I={m['input_i']}:measured_TP={m['input_tp']}:measured_LRA={m['input_lra']}"
              f":measured_thresh={m['input_thresh']}:offset={m['target_offset']}:linear=true")
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', str(crudo), '-af', filtro, '-ar', str(SR), '-ac', '2', str(ruta)],
                   check=True)


def main():
    voces()
    escenas, total = preparar()
    print(f'Duración: {total:.1f} s · ' + ' '.join(f"{e['id']} {e['dur']:.1f}" for e in escenas))
    if '--fotos' in sys.argv:
        for s in sys.argv[sys.argv.index('--fotos') + 1].split(','):
            fotograma(escenas, float(s)).save(SALIDA / f'corto_{float(s):05.1f}.png')
        return
    audio(escenas, total, SALIDA / 'corto_audio.wav')
    sin_audio = SALIDA / 'corto_sin_audio.mp4'
    if '--solo-audio' in sys.argv and sin_audio.exists():
        subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', str(sin_audio), '-i', str(SALIDA / 'corto_audio.wav'),
                        '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', '-shortest', str(VIDEO)],
                       check=True)
        print(f'Listo (solo el sonido): {VIDEO}')
        return
    proc = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}',
                             '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '18',
                             '-pix_fmt', 'yuv420p', str(sin_audio)], stdin=subprocess.PIPE)
    for f in range(int(total * FPS)):
        proc.stdin.write(fotograma(escenas, f / FPS).tobytes())
        if f % (FPS * 10) == 0:
            print(f'  {f / FPS:5.1f} s de {total:.1f}', flush=True)
    proc.stdin.close()
    proc.wait()
    VIDEO.parent.mkdir(exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', str(sin_audio), '-i', str(SALIDA / 'corto_audio.wav'),
                    '-c:v', 'copy', '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', '-shortest', str(VIDEO)],
                   check=True)
    fotograma(escenas, 0.9).save(PORTADA, quality=92)
    print(f'Listo: {VIDEO}')


if __name__ == '__main__':
    main()
