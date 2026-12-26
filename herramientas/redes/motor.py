"""Motor de los vídeos tutoriales (1080x1920): un móvil con pantallas que cambian, el dedo tocando
cada botón justo cuando la voz lo nombra, título, subtítulos palabra a palabra, música y efectos.

Lo usan tutorial_video.py (instalar en Android, con pantallas dibujadas) y tutoriales.py (la app por
dentro, con las capturas que graba test_redes/tutoriales_test.dart).

Cada escena: dict(id, acento, titulo, texto (lo que dice la voz), pastilla (opcional), pasos),
dict(..., tipo='portatil', captura='77_tablet_hoy') (una captura de test_capturas en un portátil) o
dict(id='cierre', tipo='cierre', ...). Cada paso: dict(pantalla=f(tt, tq) -> (imagen, {botón: caja}), y
  toque='botón' + en='palabra'   → el dedo toca ese botón cuando la voz dice esa palabra; o
  en='palabra' (sin toque)       → la pantalla cambia a la siguiente en esa palabra; o
  dura=segundos                  → la pantalla cambia a la siguiente pasado ese tiempo.
"""
import asyncio
import json
import math
import subprocess
import sys
from functools import lru_cache

import numpy as np
from PIL import Image

import android as A
from comun import RAIZ, chip

import corto as C  # noqa: E402  (comun ya ha puesto herramientas/video en el path)
from montar import limitar, mezclar, pegar, salida_cubica, suave  # noqa: E402

W, H, FPS, SR = C.W, C.H, C.FPS, C.SR
MOVIL_Y, MOVIL_ESCALA = 520, 0.9
C.SUBTITULO_Y = 1450  # un poco más abajo que en el vídeo corto: así no tapan los botones de los diálogos
PASTILLA_Y = 172
FUNDIDO = 0.15  # cambio de pantalla dentro del móvil
GRABACIONES = RAIZ / 'test_redes' / 'tutoriales'

_cache = {}


def pantalla_fija(fn, *args):
    def dar(tt, tq):
        if (fn, args) not in _cache:
            _cache[(fn, args)] = fn(*args)
        return _cache[(fn, args)]
    return dar


def animada(fn, valor):
    """Una pantalla que cambia con el tiempo; [valor](tt, tq) da su argumento (0-1), redondeado para la caché."""
    def dar(tt, tq):
        return pantalla_fija(fn, round(valor(tt, tq) * 20) / 20)(tt, tq)
    return dar


@lru_cache(None)
def _pasos_grabados(video):
    return {p['paso']: p for p in json.loads((GRABACIONES / video / 'pasos.json').read_text(encoding='utf-8'))}


@lru_cache(None)
def _captura(video, paso):
    """Una captura de la app (720 px de ancho) a la medida de la pantalla del móvil, y dónde se toca."""
    p = _pasos_grabados(video)[paso]
    img = Image.open(GRABACIONES / video / p['captura']).convert('RGB')
    escala = A.ANCHO / img.width
    img = img.resize((A.ANCHO, round(img.height * escala)), Image.LANCZOS)
    if img.height != A.ALTO:
        lienzo = Image.new('RGB', (A.ANCHO, A.ALTO), img.getpixel((4, img.height - 1)))
        lienzo.paste(img.crop((0, 0, A.ANCHO, min(img.height, A.ALTO))), (0, 0))
        img = lienzo
    cajas = {'toque': tuple(v * escala for v in p['toque'])} if 'toque' in p else {}
    return img, cajas


def app(video, paso, **opciones):
    """Un paso con una captura grabada de la app. Si en la grabación se tocaba algo, hay que decir en qué palabra."""
    cajas = _captura(video, paso)[1]
    if cajas and 'en' not in opciones:
        raise ValueError(f'{video}/{paso}: se toca algo; falta en="palabra"')
    return dict(pantalla=lambda tt, tq: _captura(video, paso), **({'toque': 'toque'} if cajas else {}), **opciones)


# ============================================================================
# Tiempos: escenas al ritmo de la voz, y los toques en su palabra
# ============================================================================

def voces(escenas):
    C.SALIDA.mkdir(exist_ok=True)

    async def todas():
        for e in escenas:
            await C._voz(e)

    asyncio.run(todas())


def preparar(escenas_guion):
    """Las escenas con sus tiempos, y la línea de tiempo de lo que sale en el móvil (tramos y toques)."""
    escenas, tramos, toques, t = [], [], [], 0.0
    for e in escenas_guion:
        palabras = json.loads((C.SALIDA / f"{C.PREFIJO}_{e['id']}.json").read_text(encoding='utf-8'))['palabras']
        antes = 0.08 if e['id'] == 'gancho' else 0.12
        voz = t + antes
        j, inicio, ultimo = 0, t, voz + palabras[-1]['fin']

        def en_palabra(buscada):
            # La palabra que lo dice, buscando hacia delante desde la anterior.
            nonlocal j
            buscada = C._norm(buscada)
            while not C._norm(palabras[j]['texto']).startswith(buscada):
                j += 1
                if j >= len(palabras):
                    raise ValueError(f"{e['id']}: la voz no dice «{buscada}» (o no en ese orden)")
            momento = voz + palabras[j]['ini']
            j += 1
            return momento

        for paso in e.get('pasos', []):
            tramo = dict(paso, t0=inicio)
            if paso.get('toque'):
                momento = en_palabra(paso['en']) + 0.05
                tramo['t_toque'] = momento
                toques.append(momento)
                ultimo = max(ultimo, momento + 0.6)
                inicio = momento + 0.35
            elif paso.get('en'):
                inicio = en_palabra(paso['en'])
            elif paso.get('dura'):
                inicio += paso['dura']
            tramos.append(tramo)
        despues = 2.4 if e.get('tipo') == 'cierre' else 0.35
        dur = math.ceil((max(ultimo, voz + palabras[-1]['fin']) - t + despues) / C.PULSO) * C.PULSO
        escenas.append(dict(e, t0=t, dur=dur, voz=voz, palabras=palabras,
                            trozos=C.trozos_subtitulos(e['texto'], palabras, voz)))
        t += dur
    for k, tramo in enumerate(tramos):
        tramo['t1'] = tramos[k + 1]['t0'] if k + 1 < len(tramos) else t
    return escenas, tramos, toques, t


# ============================================================================
# Dibujo
# ============================================================================

def pintar_tramo(tramo, t, con_toque=True):
    tt = t - tramo['t0']
    tq = t - tramo['t_toque'] if 't_toque' in tramo and t >= tramo['t_toque'] else None
    img, cajas = tramo['pantalla'](tt, tq)
    if con_toque and 't_toque' in tramo:
        caja = cajas[tramo['toque']]
        falta = tramo['t_toque'] - t
        # El botón se resalta (latiendo un poco) desde 0,7 s antes del toque.
        if -0.2 < falta < 0.7:
            fuerza = limitar((0.7 - falta) / 0.2) * limitar((falta + 0.2) / 0.2)
            img = A.resaltar(img, caja, fuerza, crecer=int(3 * math.sin(t * 2 * math.pi * 2.5)))
        img = A.toque(img, A.centro(caja), t - tramo['t_toque'])
    return img


def pantalla(tramos, t):
    k = next((i for i, tr in enumerate(tramos) if tr['t0'] <= t < tr['t1']), len(tramos) - 1)
    img = pintar_tramo(tramos[k], t)
    local = t - tramos[k]['t0']
    if k > 0 and local < FUNDIDO:
        antes = pintar_tramo(tramos[k - 1], t, con_toque=False)
        img = Image.blend(antes, img, suave(local / FUNDIDO))
    # El toque anterior sigue haciendo su onda aunque ya haya cambiado la pantalla.
    if k > 0 and 't_toque' in tramos[k - 1]:
        anterior = tramos[k - 1]
        caja = anterior['pantalla'](0, None)[1][anterior['toque']]
        img = A.toque(img, A.centro(caja), t - anterior['t_toque']) if t - anterior['t_toque'] < 0.5 else img
    return img


def escena_movil(lienzo, e, local, tramos, t):
    # El móvil se queda quieto (es la misma pantalla todo el rato); solo entra en el gancho.
    entra = 1.0 if e['id'] != 'gancho' else salida_cubica(limitar(local / 0.35))
    y = MOVIL_Y + (1 - entra) * 120
    escala = MOVIL_ESCALA * (1 + 0.012 * math.sin(t * 0.9))
    C.movil(lienzo, pantalla(tramos, t), W / 2, y, escala, 1.0)


def escena_portatil(lienzo, e, local):
    # El portátil entra deslizándose desde la derecha.
    lap = C.portatil(e['captura'])
    q = salida_cubica(limitar(local / 0.4)) if e['id'] != 'gancho' else 1.0
    pegar(lienzo, lap, (W - lap.width) / 2 + (1 - q) * 500, 640, q)


def fotograma(escenas, tramos, t):
    i = next(k for k, e in enumerate(escenas) if e['t0'] <= t < e['t0'] + e['dur'] or k == len(escenas) - 1)
    e = escenas[i]
    local = t - e['t0']
    acento = e['acento']
    acento_fondo = mezclar(escenas[i - 1]['acento'], acento, suave(local / 0.3)) if i > 0 and local < 0.3 else acento
    lienzo = C.fondo(t, acento_fondo)
    if e.get('tipo') == 'cierre':
        C.escena_cierre(lienzo, e, local, acento)
    else:
        if e.get('tipo') == 'portatil':
            escena_portatil(lienzo, e, local)
        else:
            escena_movil(lienzo, e, local, tramos, t)
        tit = C.titulo_img(e['titulo'], acento)
        q = salida_cubica(limitar(local / 0.22)) if e['id'] != 'gancho' else 1.0
        if q < 0.999:
            tit = tit.resize((int(tit.width * (1.12 - 0.12 * q)), int(tit.height * (1.12 - 0.12 * q))), Image.BILINEAR)
        pegar(lienzo, tit, (W - tit.width) / 2, C.TITULO_Y - (tit.height - C.titulo_img(e['titulo'], acento).height) / 2, q)
        if e.get('pastilla'):
            p = chip(e['pastilla'], acento, 38)
            s = C.rebote(limitar((local - 0.1) / 0.3))
            if s > 0.01:
                p = p.resize((max(1, int(p.width * s)), max(1, int(p.height * s))), Image.BILINEAR)
                pegar(lienzo, p, (W - p.width) / 2, PASTILLA_Y + (72 - p.height) / 2)
        C.subtitulos(lienzo, t, e['trozos'], acento)
    if i > 0 and local < 0.08:
        lienzo.alpha_composite(Image.new('RGBA', (W, H), (255, 255, 255, int(60 * (1 - local / 0.08)))))
    return lienzo.convert('RGB')


# ============================================================================
# Sonido: lo del vídeo corto, más un clic en cada toque
# ============================================================================

def con_clics(toques, base):
    def efectos(escenas, total):
        out = base(escenas, total)
        L = int(0.035 * SR)
        tt = np.arange(L) / SR
        clic = (np.sin(2 * np.pi * 2200 * tt) * 0.6 + np.random.default_rng(5).standard_normal(L) * 0.4) * np.exp(-tt * 160)
        for momento in toques:
            k = int(momento * SR)
            if 0 <= k < len(out) - L:
                out[k:k + L] += 0.3 * clic
        return out
    return efectos


_EFECTOS_CORTO = C.efectos


def render(escenas_guion, prefijo, video, portada, textos=None, momento_portada=0.9):
    """Hace el vídeo (o, con --fotos 1,5.5, solo esos segundos en PNG en herramientas/video/salida/)."""
    C.PREFIJO = prefijo
    voces(escenas_guion)
    escenas, tramos, toques, total = preparar(escenas_guion)
    print(f'{video.name}: {total:.1f} s · ' + ' '.join(f"{e['id']} {e['dur']:.1f}" for e in escenas))
    if '--fotos' in sys.argv:
        for s in sys.argv[sys.argv.index('--fotos') + 1].split(','):
            fotograma(escenas, tramos, float(s)).save(C.SALIDA / f'{prefijo}_{float(s):05.1f}.png')
        return total
    C.efectos = con_clics(toques, _EFECTOS_CORTO)
    sonido = C.SALIDA / f'{prefijo}_audio.wav'
    C.audio(escenas, total, sonido)
    sin_audio = C.SALIDA / f'{prefijo}_sin_audio.mp4'
    proc = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}',
                             '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-preset', 'medium', '-crf', '18',
                             '-pix_fmt', 'yuv420p', str(sin_audio)], stdin=subprocess.PIPE)
    for f in range(int(total * FPS)):
        proc.stdin.write(fotograma(escenas, tramos, f / FPS).tobytes())
        if f % (FPS * 10) == 0:
            print(f'  {f / FPS:5.1f} s de {total:.1f}', flush=True)
    proc.stdin.close()
    proc.wait()
    video.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(['ffmpeg', '-y', '-loglevel', 'error', '-i', str(sin_audio), '-i', str(sonido), '-c:v', 'copy',
                    '-c:a', 'aac', '-b:a', '192k', '-movflags', '+faststart', '-shortest', str(video)], check=True)
    fotograma(escenas, tramos, momento_portada).save(portada, quality=92)
    if textos:
        video.with_name(video.stem + '-textos.txt').write_text(textos.format(dur=total), encoding='utf-8')
    print(f'Listo: {video}')
    return total
