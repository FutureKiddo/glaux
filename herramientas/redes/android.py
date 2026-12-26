"""Pantallas de Android dibujadas para el tutorial de instalación (Chrome, avisos, ajustes e instalador).

Imitan Android 14 en modo claro con Roboto; en cada móvil (Samsung, Xiaomi...) cambian un poco.
Cada pantalla devuelve (imagen 640x1386, {botón: (x0, y0, x1, y1)}), para saber dónde "tocar".
"""
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont

from comun import AQUI, LIMA, OSCURO, RAIZ, fuente_iconos, icono_app, partir

ANCHO, ALTO = 640, 1386
DP = 1.72  # píxeles por dp (un poco más grande que un móvil real, para que se lea en el vídeo)
FUENTES_WIN = Path('C:/Windows/Fonts')
ROBOTO = {'Light': 'Roboto-Light.ttf', 'Regular': 'Roboto-Regular.ttf', 'Medium': 'Roboto-Medium.ttf', 'Bold': 'Roboto-Bold_2.ttf'}

# Colores de Android en claro (Material 3).
SUPERFICIE = (254, 251, 255)
DIALOGO = (243, 238, 246)
TINTA = (29, 27, 32)
TINTA2 = (73, 69, 79)
CONTORNO = (121, 116, 126)
PRIMARIO = (11, 87, 208)
BARRA_CHROME = (255, 255, 255)
CAJA_URL = (237, 240, 245)
VERDE = (30, 142, 62)

SIMBOLOS = {
    'wifi': 0xe63e, 'signal_cellular_alt': 0xe202, 'battery_full': 0xe1a5, 'arrow_back': 0xe5c4, 'more_vert': 0xe5d4,
    'home': 0xe9b2, 'expand_more': 0xe5cf, 'expand_less': 0xe5ce, 'check': 0xe668, 'tune': 0xe429,
    'download_done': 0xf091, 'info': 0xe88e, 'shield': 0xe9e0, 'public': 0xe80b, 'warning': 0xf083,
    'photo_camera': 0xe412, 'call': 0xf0d4, 'sms': 0xe625, 'image': 0xe3f4, 'mail': 0xe159, 'calendar_month': 0xebcc,
    'music_note': 0xe405, 'map': 0xe55b, 'cloud': 0xf15c, 'settings': 0xe8b8, 'content_copy': 0xe14d, 'reply': 0xe15e,
    'forward': 0xf57a, 'mic': 0xe31d, 'sentiment_satisfied': 0xe813, 'attach_file': 0xe226, 'videocam': 0xe04b,
    'groups': 0xf233, 'share': 0xe80d,
}

ALTO_ESTADO = int(32 * DP)
ALTO_BARRA = int(56 * DP)
PAGINA_Y = ALTO_ESTADO + ALTO_BARRA


def dp(x):
    return int(round(x * DP))


@lru_cache(None)
def roboto(peso, sp):
    return ImageFont.truetype(str(FUENTES_WIN / ROBOTO[peso]), dp(sp))


def simbolo(nombre):
    return chr(SIMBOLOS[nombre])


# ============================================================================
# Piezas comunes
# ============================================================================

def barra_estado(img, oscuro=False):
    d = ImageDraw.Draw(img)
    color = (236, 234, 240) if oscuro else TINTA
    yc = ALTO_ESTADO / 2 + dp(2)
    d.text((dp(24), yc), '10:24', font=roboto('Medium', 14), fill=color, anchor='lm')
    x = ANCHO - dp(20)
    for nombre, tam in (('battery_full', 18), ('signal_cellular_alt', 17), ('wifi', 17)):
        d.text((x, yc), simbolo(nombre), font=fuente_iconos(dp(tam)), fill=color, anchor='rm')
        x -= dp(tam) + dp(3)


def barra_gestos(img, oscuro=False):
    d = ImageDraw.Draw(img)
    color = (220, 218, 226) if oscuro else (60, 58, 66)
    d.rounded_rectangle((ANCHO / 2 - dp(54), ALTO - dp(13), ANCHO / 2 + dp(54), ALTO - dp(9)), radius=dp(2), fill=color)


def oscurecer(img, fuerza=0.42):
    return Image.blend(img, Image.new('RGB', img.size, (0, 0, 0)), fuerza)


def sombra(img, caja, radio, fuerza=90, desenfoque=18):
    capa = Image.new('L', img.size, 0)
    x0, y0, x1, y1 = caja
    ImageDraw.Draw(capa).rounded_rectangle((x0, y0 + dp(4), x1, y1 + dp(6)), radius=radio, fill=fuerza)
    img.paste((0, 0, 0), (0, 0), capa.filter(ImageFilter.GaussianBlur(desenfoque)))


# ============================================================================
# Chrome con la página de descarga
# ============================================================================

@lru_cache(None)
def web():
    """La página (captura a 2x) a lo ancho de la pantalla, y dónde está el botón de Android."""
    img = Image.open(AQUI / 'recursos' / 'web.png').convert('RGB')
    escala = ANCHO / img.width
    a = np.asarray(img).astype(np.int16)
    lima = np.abs(a - np.array([214, 242, 124])).sum(axis=2) < 40
    filas = np.where(lima.sum(axis=1) > img.width * 0.6)[0]
    y0, y1 = filas.min(), filas.max()
    cols = np.where(lima[(y0 + y1) // 2])[0]
    boton = (cols.min() * escala, y0 * escala, cols.max() * escala, y1 * escala)
    return img.resize((ANCHO, int(img.height * escala)), Image.LANCZOS), boton


def navegador(desde=0):
    pagina, boton = web()
    img = Image.new('RGB', (ANCHO, ALTO), BARRA_CHROME)
    img.paste(pagina.crop((0, desde, ANCHO, desde + ALTO - PAGINA_Y)), (0, PAGINA_Y))
    d = ImageDraw.Draw(img)
    d.rectangle((0, 0, ANCHO, PAGINA_Y - 1), fill=BARRA_CHROME)
    barra_estado(img)
    yc = ALTO_ESTADO + ALTO_BARRA / 2
    d.text((dp(14), yc), simbolo('home'), font=fuente_iconos(dp(24)), fill=TINTA2, anchor='lm')
    x0, x1 = dp(52), ANCHO - dp(92)
    d.rounded_rectangle((x0, yc - dp(20), x1, yc + dp(20)), radius=dp(20), fill=CAJA_URL)
    d.text((x0 + dp(12), yc), simbolo('tune'), font=fuente_iconos(dp(20)), fill=TINTA2, anchor='lm')
    f = roboto('Regular', 16)
    url, hueco = 'futurekiddo.github.io/lucero-app', x1 - x0 - dp(52)
    while f.getlength(url) > hueco:
        url = url[:-2] + '…'
    d.text((x0 + dp(40), yc), url, font=f, fill=TINTA, anchor='lm')
    tx = ANCHO - dp(66)
    d.rounded_rectangle((tx - dp(10), yc - dp(10), tx + dp(10), yc + dp(10)), radius=dp(4), outline=TINTA2, width=dp(2))
    d.text((tx, yc + 1), '2', font=roboto('Bold', 11), fill=TINTA2, anchor='mm')
    d.text((ANCHO - dp(10), yc), simbolo('more_vert'), font=fuente_iconos(dp(24)), fill=TINTA2, anchor='rm')
    d.line((0, PAGINA_Y - 1, ANCHO, PAGINA_Y - 1), fill=(225, 227, 232), width=1)
    barra_gestos(img, oscuro=True)
    bx0, by0, bx1, by1 = boton
    return img, {'android': (bx0, by0 - desde + PAGINA_Y, bx1, by1 - desde + PAGINA_Y)}


def descargado():
    """Chrome avisa arriba de que ha terminado la descarga, con el botón Abrir."""
    img, _ = navegador()
    x0, y0, x1, y1 = dp(10), PAGINA_Y + dp(8), ANCHO - dp(10), PAGINA_Y + dp(8) + dp(68)
    sombra(img, (x0, y0, x1, y1), dp(18))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((x0, y0, x1, y1), radius=dp(18), fill=DIALOGO)
    yc = (y0 + y1) / 2
    d.text((x0 + dp(16), yc), simbolo('download_done'), font=fuente_iconos(dp(26)), fill=PRIMARIO, anchor='lm')
    d.text((x0 + dp(54), yc - dp(10)), 'Descarga completada', font=roboto('Medium', 15), fill=TINTA, anchor='lm')
    d.text((x0 + dp(54), yc + dp(12)), 'Glaux-Android.apk · 33 MB', font=roboto('Regular', 13), fill=TINTA2, anchor='lm')
    f = roboto('Medium', 14)
    ancho_b = f.getlength('Abrir') + dp(32)
    b = (x1 - dp(14) - ancho_b, yc - dp(20), x1 - dp(14), yc + dp(20))
    d.rounded_rectangle(b, radius=dp(20), fill=PRIMARIO)
    d.text(((b[0] + b[2]) / 2, yc), 'Abrir', font=f, fill=(255, 255, 255), anchor='mm')
    return img, {'abrir': b}


# ============================================================================
# Diálogos (avisos de Chrome y del sistema, instalador y Play Protect)
# ============================================================================

def dialogo(base, partes, ancho_dp=320):
    """Un diálogo de Material 3 en el centro, sobre [base] oscurecida.

    partes: ('icono', nombre, color) · ('titulo', texto) · ('texto', texto) · ('app',) · ('progreso', 0-1)
            · ('enlace', texto, clave, icono) · ('botones', [(texto, clave), ...])
    """
    ancho = dp(ancho_dp)
    pad = dp(24)
    interior = ancho - 2 * pad
    centrado = any(p[0] == 'icono' for p in partes)
    img = oscurecer(base)
    trozos = []
    for p in partes:
        tipo = p[0]
        if tipo == 'icono':
            trozos.append((dp(26) + dp(16), lambda d, x, y, p=p: (
                d.text((x + interior / 2, y + dp(13)), simbolo(p[1]), font=fuente_iconos(dp(28)), fill=p[2], anchor='mm'), {})[1]))
        elif tipo in ('titulo', 'texto'):
            f = roboto('Regular', 23 if tipo == 'titulo' else 15)
            lineas = partir(p[1], f, interior)
            alto_l = int(f.size * (1.28 if tipo == 'titulo' else 1.48))
            color = TINTA if tipo == 'titulo' else TINTA2

            def pintar(d, x, y, lineas=lineas, f=f, alto_l=alto_l, color=color, tipo=tipo):
                for i, linea in enumerate(lineas):
                    if centrado and tipo == 'titulo':
                        d.text((x + interior / 2, y + i * alto_l), linea, font=f, fill=color, anchor='ma')
                    else:
                        d.text((x, y + i * alto_l), linea, font=f, fill=color)
                return {}
            trozos.append((alto_l * len(lineas) + (dp(14) if tipo == 'titulo' else 0), pintar))
        elif tipo == 'app':
            def pintar(d, x, y):
                icono = icono_app(dp(40))
                img.paste(icono.convert('RGB'), (int(x), int(y)), icono.split()[3])
                d.text((x + dp(54), y + dp(20)), 'Glaux', font=roboto('Regular', 22), fill=TINTA, anchor='lm')
                return {}
            trozos.append((dp(40) + dp(18), pintar))
        elif tipo == 'progreso':
            def pintar(d, x, y, q=p[1]):
                d.rounded_rectangle((x, y + dp(14), x + interior, y + dp(18)), radius=dp(2), fill=(232, 222, 248))
                d.rounded_rectangle((x, y + dp(14), x + max(dp(4), interior * q), y + dp(18)), radius=dp(2), fill=PRIMARIO)
                return {}
            trozos.append((dp(26), pintar))
        elif tipo == 'enlace':
            def pintar(d, x, y, p=p):
                f = roboto('Medium', 15)
                ancho_t = f.getlength(p[1])
                d.text((x, y + dp(20)), p[1], font=f, fill=PRIMARIO, anchor='lm')
                if p[3]:
                    d.text((x + ancho_t + dp(4), y + dp(20)), simbolo(p[3]), font=fuente_iconos(dp(22)), fill=PRIMARIO, anchor='lm')
                return {p[2]: (x - dp(8), y, x + ancho_t + (dp(30) if p[3] else 0) + dp(8), y + dp(40))}
            trozos.append((dp(40), pintar))
        elif tipo == 'botones':
            def pintar(d, x, y, p=p):
                f = roboto('Medium', 15)
                cajas, xd = {}, x + interior + dp(8)
                for texto_b, clave in reversed(p[1]):
                    ancho_t = f.getlength(texto_b)
                    d.text((xd - dp(12), y + dp(20)), texto_b, font=f, fill=PRIMARIO, anchor='rm')
                    if clave:
                        cajas[clave] = (xd - dp(24) - ancho_t, y, xd, y + dp(40))
                    xd -= ancho_t + dp(24) + dp(8)
                return cajas
            trozos.append((dp(18) + dp(40), lambda d, x, y, pintar=pintar: pintar(d, x, y + dp(18))))
    alto = pad + sum(a for a, _ in trozos) + (dp(14) if partes[-1][0] == 'botones' else pad)
    x0, y0 = (ANCHO - ancho) / 2, (ALTO - alto) / 2
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((x0, y0, x0 + ancho, y0 + alto), radius=dp(28), fill=DIALOGO)
    cajas, y = {}, y0 + pad
    for a, pintar in trozos:
        cajas.update(pintar(d, x0 + pad, y) or {})
        y += a
    return img, cajas


def aviso_descarga():
    base, _ = navegador()
    return dialogo(base, [
        ('texto', 'Este tipo de archivo puede dañar tu dispositivo. ¿Quieres descargar Glaux-Android.apk de todos modos?'),
        ('botones', [('Cancelar', None), ('Descargar de todos modos', 'igual')]),
    ], ancho_dp=330)


def permiso():
    base, _ = descargado()
    return dialogo(base, [
        ('texto', 'Por tu seguridad, tu teléfono no puede instalar aplicaciones desconocidas de esta fuente. '
                  'Puedes cambiar esto en Ajustes.'),
        ('botones', [('Cancelar', None), ('Ajustes', 'ajustes')]),
    ])


def instalador(actualizar=False):
    base, _ = descargado()
    pregunta = '¿Quieres actualizar esta aplicación?' if actualizar else '¿Quieres instalar esta aplicación?'
    return dialogo(base, [
        ('app',), ('texto', pregunta),
        ('botones', [('Cancelar', None), ('Actualizar' if actualizar else 'Instalar', 'instalar')]),
    ])


def play_protect(abierto=False):
    base, _ = descargado()
    partes = [
        ('icono', 'shield', VERDE), ('titulo', 'Bloqueada por Play Protect'),
        ('texto', 'Play Protect no reconoce al desarrollador de esta aplicación. Las aplicaciones de '
                  'desarrolladores desconocidos pueden no ser seguras.'),
        ('enlace', 'Más detalles', 'detalles', 'expand_less' if abierto else 'expand_more'),
    ]
    if abierto:
        partes.append(('enlace', 'Instalar de todos modos', 'igual', None))
    partes.append(('botones', [('Aceptar', None)]))
    return dialogo(base, partes)


def instalando(q):
    base, _ = descargado()
    return dialogo(base, [('app',), ('texto', 'Instalando…'), ('progreso', q)])


def instalada():
    base, _ = descargado()
    return dialogo(base, [('app',), ('texto', 'Aplicación instalada.'), ('botones', [('Hecho', None), ('Abrir', 'abrir')])])


# ============================================================================
# Ajustes: "Instalar aplicaciones desconocidas"
# ============================================================================

def interruptor(d, x, yc, q):
    """El interruptor de Material 3, de apagado (q=0) a encendido (q=1)."""
    mezcla = lambda a, b: tuple(int(a[i] + (b[i] - a[i]) * q) for i in range(3))  # noqa: E731
    w, h = dp(52), dp(32)
    d.rounded_rectangle((x, yc - h / 2, x + w, yc + h / 2), radius=h / 2, fill=mezcla((230, 224, 233), PRIMARIO),
                        outline=mezcla(CONTORNO, PRIMARIO), width=dp(2))
    r = (dp(8) + (dp(12) - dp(8)) * q)
    cx = x + dp(16) + (dp(36) - dp(16)) * q
    d.ellipse((cx - r, yc - r, cx + r, yc + r), fill=mezcla(CONTORNO, (255, 255, 255)))
    if q > 0.6:
        d.text((cx, yc), simbolo('check'), font=fuente_iconos(dp(16)), fill=PRIMARIO, anchor='mm')


def ajustes(q=0.0):
    img = Image.new('RGB', (ANCHO, ALTO), SUPERFICIE)
    barra_estado(img)
    d = ImageDraw.Draw(img)
    y = ALTO_ESTADO + dp(28)
    d.text((dp(16), y), simbolo('arrow_back'), font=fuente_iconos(dp(24)), fill=TINTA, anchor='lm')
    y += dp(40)
    f = roboto('Regular', 30)
    for linea in partir('Instalar aplicaciones desconocidas', f, ANCHO - dp(40)):
        d.text((dp(20), y), linea, font=f, fill=TINTA)
        y += int(f.size * 1.22)
    y += dp(26)
    # La app de la que viene el archivo (el navegador).
    d.ellipse((dp(20), y, dp(20) + dp(44), y + dp(44)), fill=(220, 231, 252))
    d.text((dp(20) + dp(22), y + dp(22)), simbolo('public'), font=fuente_iconos(dp(28)), fill=PRIMARIO, anchor='mm')
    d.text((dp(78), y + dp(22)), 'Chrome', font=roboto('Regular', 20), fill=TINTA, anchor='lm')
    y += dp(44) + dp(26)
    # La opción.
    sx = ANCHO - dp(28) - dp(52)
    fila = (sx - dp(6), y + dp(36) - dp(22), sx + dp(52) + dp(6), y + dp(36) + dp(22))
    d.rounded_rectangle((dp(12), y, ANCHO - dp(12), y + dp(72)), radius=dp(22), fill=(240, 235, 245))
    d.text((dp(28), y + dp(36)), 'Permitir desde esta fuente', font=roboto('Regular', 18), fill=TINTA, anchor='lm')
    interruptor(d, sx, y + dp(36), q)
    y += dp(72) + dp(26)
    d.text((dp(24), y), simbolo('info'), font=fuente_iconos(dp(22)), fill=TINTA2)
    y += dp(34)
    f = roboto('Regular', 14)
    aviso = ('Tu teléfono y tus datos personales son más vulnerables a los ataques de aplicaciones desconocidas. '
             'Al instalar aplicaciones de esta fuente, aceptas que eres responsable de cualquier daño que sufra tu teléfono.')
    for linea in partir(aviso, f, ANCHO - dp(48)):
        d.text((dp(24), y), linea, font=f, fill=TINTA2)
        y += int(f.size * 1.45)
    barra_gestos(img)
    return img, {'permitir': fila, 'atras': (0, ALTO_ESTADO, dp(56), ALTO_ESTADO + dp(56))}


# ============================================================================
# Glaux recién abierta
# ============================================================================

def bienvenida():
    cap = Image.open(RAIZ / 'test_capturas' / 'capturas' / '01_bienvenida.png').convert('RGB')
    color = cap.getpixel((6, 6))
    img = Image.new('RGB', (ANCHO, ALTO), color)
    alto = ALTO - ALTO_ESTADO - dp(16)
    ancho = int(cap.width * alto / cap.height)
    img.paste(cap.resize((ancho, alto), Image.LANCZOS), ((ANCHO - ancho) // 2, ALTO_ESTADO))
    barra_estado(img)
    barra_gestos(img)
    return img, {}


# ============================================================================
# El dedo: dónde se toca
# ============================================================================

def centro(caja):
    return ((caja[0] + caja[2]) / 2, (caja[1] + caja[3]) / 2)


def resaltar(img, caja, fuerza=1.0, crecer=0):
    """Un borde lima (con contorno oscuro, para que se vea en claro y en oscuro) alrededor del botón."""
    if fuerza <= 0:
        return img
    capa = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(capa)
    x0, y0, x1, y1 = caja
    m = dp(5) + crecer
    radio = min(dp(24), (y1 - y0) / 2 + m)
    a = int(255 * fuerza)
    d.rounded_rectangle((x0 - m, y0 - m, x1 + m, y1 + m), radius=radio, outline=OSCURO + (a,), width=dp(6))
    d.rounded_rectangle((x0 - m + 1, y0 - m + 1, x1 + m - 1, y1 + m - 1), radius=radio, outline=LIMA + (a,), width=dp(3))
    salida = img.convert('RGBA')
    salida.alpha_composite(capa)
    return salida.convert('RGB')


def toque(img, punto, t):
    """El toque del dedo en [punto]; t son los segundos desde el toque (negativo: aún no ha llegado)."""
    if t < -0.3 or t > 0.5:
        return img
    capa = Image.new('RGBA', img.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(capa)
    x, y = punto
    if t < 0:
        q = (t + 0.3) / 0.3
        r, a = dp(26) * (1.35 - 0.35 * q), q
    else:
        r, a = dp(22), 1 - t / 0.5
        onda = dp(22) + dp(46) * (t / 0.5) ** 0.6
        d.ellipse((x - onda, y - onda, x + onda, y + onda), outline=LIMA + (int(230 * a),), width=dp(3))
    d.ellipse((x - r, y - r, x + r, y + r), fill=(40, 38, 48, int(70 * a)), outline=LIMA + (int(255 * a),), width=dp(3))
    salida = img.convert('RGBA')
    salida.alpha_composite(capa)
    return salida.convert('RGB')


def mano(lienzo, punta, tam):
    """Una mano señalando, con la punta del dedo en [punta] (sobre una imagen RGBA)."""
    f = fuente_iconos(tam)
    capa = Image.new('RGBA', (tam * 2, tam * 2), (0, 0, 0, 0))
    ImageDraw.Draw(capa).text((tam, tam), chr(0xe913), font=f, fill=(255, 255, 255, 255), anchor='mm',
                              stroke_width=max(2, tam // 14), stroke_fill=OSCURO + (255,))
    # La punta del dedo del icono "touch_app" está arriba, un poco a la izquierda del centro.
    caja = capa.getbbox()
    px, py = caja[0] + (caja[2] - caja[0]) * 0.46, caja[1] + (caja[3] - caja[1]) * 0.1
    lienzo.alpha_composite(capa, (int(punta[0] - px), int(punta[1] - py)))


def marcar(img, caja):
    """Para las fotos: el botón resaltado y una mano que lo señala desde abajo (sin tapar el texto)."""
    salida = resaltar(img, caja).convert('RGBA')
    x0, y0, x1, y1 = caja
    mano(salida, (min(x1 - dp(18), (x0 + x1) / 2 + (x1 - x0) * 0.22), y1 + dp(2)), dp(64))
    return salida.convert('RGB')

# ============================================================================
# La pantalla de inicio del móvil (para ver el icono de Glaux cambiar)
# ============================================================================

APPS_INICIO = [  # (nombre, icono, color): apps genéricas, sin marcas. None es Glaux.
    ('Cámara', 'photo_camera', (72, 72, 84)), ('Galería', 'image', (232, 112, 140)), None,
    ('Calendario', 'calendar_month', (78, 136, 238)), ('Correo', 'mail', (226, 86, 74)), ('Mapas', 'map', (64, 168, 110)),
    ('Música', 'music_note', (240, 140, 60)), ('Tiempo', 'cloud', (92, 160, 232)),
]
DOCK = [('call', (66, 176, 98)), ('sms', (80, 140, 240)), ('public', (236, 238, 244)), ('settings', (122, 122, 134))]


@lru_cache(None)
def _fondo_inicio():
    from comun import brillo
    img = Image.new('RGBA', (ANCHO, ALTO), (24, 22, 38, 255))
    img.alpha_composite(brillo((150, 120, 255), 1300, 0.45), (-520, -380))
    img.alpha_composite(brillo((255, 150, 200), 1200, 0.30), (60, 520))
    img.alpha_composite(brillo((110, 200, 255), 1000, 0.22), (-300, 900))
    return img


def _icono_generico(nombre, color, lado):
    img = Image.new('RGBA', (lado, lado), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, lado - 1, lado - 1), radius=int(lado * 0.3), fill=color + (255,))
    claro = sum(color) > 600
    d.text((lado / 2, lado / 2), simbolo(nombre), font=fuente_iconos(int(lado * 0.52)),
           fill=(70, 110, 220) if claro else (255, 255, 255), anchor='mm')
    return img


def inicio(acento='lima', modo='luna'):
    """La pantalla de inicio con Glaux (en su color y dibujo) entre otras apps."""
    from iconos import icono
    img = _fondo_inicio().copy()
    d = ImageDraw.Draw(img)
    d.text((ANCHO / 2, dp(118)), '10:24', font=roboto('Light', 64), fill=(246, 244, 250), anchor='mm')
    d.text((ANCHO / 2, dp(166)), 'martes, 13 de octubre', font=roboto('Regular', 16), fill=(226, 222, 236), anchor='mm')
    lado, paso = dp(64), ANCHO / 4
    cajas = {}
    for k, app in enumerate(APPS_INICIO):
        f, c = divmod(k, 4)
        cx, y = paso * (c + 0.5), dp(430) + f * dp(108)
        if app is None:
            ic, nombre = icono(acento, modo, lado), 'Glaux'
            cajas['lucero'] = (cx - lado / 2, y, cx + lado / 2, y + lado)
        else:
            ic, nombre = _icono_generico(app[1], app[2], lado), app[0]
        img.alpha_composite(ic, (int(cx - lado / 2), int(y)))
        d.text((cx, y + lado + dp(12)), nombre, font=roboto('Regular', 13), fill=(244, 242, 248), anchor='mm')
    y_dock = ALTO - dp(150)
    capa = Image.new('RGBA', img.size, (0, 0, 0, 0))
    ImageDraw.Draw(capa).rounded_rectangle((dp(14), y_dock - dp(16), ANCHO - dp(14), y_dock + lado + dp(16)),
                                           radius=dp(30), fill=(255, 255, 255, 46))
    img.alpha_composite(capa)
    for i, (simb, color) in enumerate(DOCK):
        img.alpha_composite(_icono_generico(simb, color, lado), (int(paso * (i + 0.5) - lado / 2), int(y_dock)))
    img = img.convert('RGB')
    barra_estado(img, oscuro=True)
    barra_gestos(img, oscuro=True)
    return img, cajas


# ============================================================================
# Un chat de grupo de clase (genérico, sin marcas): copiar el mensaje de los recordatorios
# ============================================================================

CHAT_FONDO = (16, 21, 27)
BURBUJA_OTRO = (33, 43, 52)
BURBUJA_MIA = (36, 66, 96)
RECORDATORIOS = ('RECORDATORIOS:\n1. Examen de física 19 de octubre\n2. Trabajo de química (parejas)\n'
                 '3. Traer para el lunes el dinero de la banda para la orla, 7 euros\n4. Estudiar biología')


def _burbuja(d, x, y, ancho_max, texto_, hora, mia, autor=None, color_autor=None, resaltada=False):
    """Dibuja un mensaje y devuelve su caja."""
    f, fh = roboto('Regular', 15), roboto('Regular', 11)
    lineas = []
    for parrafo in texto_.split('\n'):
        lineas += partir(parrafo, f, ancho_max - dp(24))
    alto_l = int(f.size * 1.35)
    ancho = max(max(f.getlength(l) for l in lineas) + dp(24), (roboto('Medium', 13).getlength(autor) if autor else 0) + dp(24),
                dp(96))
    alto = dp(10) + (dp(20) if autor else 0) + alto_l * len(lineas) + dp(22)
    x0 = ANCHO - dp(12) - ancho if mia else x
    caja = (x0, y, x0 + ancho, y + alto)
    color = BURBUJA_MIA if mia else BURBUJA_OTRO
    if resaltada:
        color = tuple(min(255, c + 34) for c in color)
    d.rounded_rectangle(caja, radius=dp(14), fill=color)
    yy = y + dp(8)
    if autor:
        d.text((x0 + dp(12), yy), autor, font=roboto('Medium', 13), fill=color_autor)
        yy += dp(20)
    for linea in lineas:
        d.text((x0 + dp(12), yy), linea, font=f, fill=(233, 237, 240))
        yy += alto_l
    d.text((caja[2] - dp(10), caja[3] - dp(6)), hora, font=fh, fill=(150, 162, 172), anchor='rd')
    return caja


def chat_clase(fase=0):
    """fase 0: el chat · 1: mensaje pulsado con su menú · 2: «Mensaje copiado»."""
    img = Image.new('RGB', (ANCHO, ALTO), CHAT_FONDO)
    d = ImageDraw.Draw(img)
    # Barra de arriba.
    d.rectangle((0, 0, ANCHO, ALTO_ESTADO + dp(60)), fill=(26, 33, 41))
    barra_estado(img, oscuro=True)
    yc = ALTO_ESTADO + dp(30)
    d.text((dp(12), yc), simbolo('arrow_back'), font=fuente_iconos(dp(24)), fill=(226, 230, 234), anchor='lm')
    d.ellipse((dp(44), yc - dp(19), dp(82), yc + dp(19)), fill=(255, 196, 150))
    d.text((dp(63), yc), simbolo('groups'), font=fuente_iconos(dp(22)), fill=(60, 40, 30), anchor='mm')
    d.text((dp(94), yc - dp(9)), 'Clase 2.º Bach B', font=roboto('Medium', 17), fill=(240, 242, 245), anchor='lm')
    d.text((dp(94), yc + dp(12)), 'Bea, Carlos, tú y 24 más', font=roboto('Regular', 13), fill=(150, 162, 172), anchor='lm')
    for k, s_ in enumerate(('more_vert', 'call', 'videocam')):
        d.text((ANCHO - dp(14) - k * dp(44), yc), simbolo(s_), font=fuente_iconos(dp(23)), fill=(226, 230, 234), anchor='rm')
    # Mensajes.
    y = ALTO_ESTADO + dp(78)
    d.rounded_rectangle((ANCHO / 2 - dp(28), y, ANCHO / 2 + dp(28), y + dp(24)), radius=dp(8), fill=(30, 40, 48))
    d.text((ANCHO / 2, y + dp(12)), 'Hoy', font=roboto('Medium', 12), fill=(170, 180, 190), anchor='mm')
    y += dp(38)
    ancho_max = dp(290)
    c1 = _burbuja(d, dp(12), y, ancho_max, '¿Mañana hay examen de física?', '9:41', False, 'Bea', (255, 150, 190))
    c2 = _burbuja(d, dp(12), c1[3] + dp(8), ancho_max, 'Nooo, es el lunes', '9:43', False, 'Carlos', (255, 210, 120))
    mensaje = _burbuja(d, dp(12), c2[3] + dp(8), ancho_max, RECORDATORIOS, '10:02', False, 'Delegada', (150, 220, 190),
                       resaltada=fase == 1)
    _burbuja(d, dp(12), mensaje[3] + dp(8), ancho_max, 'Gracias!!', '10:05', True)
    # Barra para escribir.
    yb = ALTO - dp(70)
    d.rounded_rectangle((dp(8), yb, ANCHO - dp(62), yb + dp(48)), radius=dp(24), fill=(33, 43, 52))
    d.text((dp(24), yb + dp(24)), simbolo('sentiment_satisfied'), font=fuente_iconos(dp(22)), fill=(150, 162, 172), anchor='lm')
    d.text((dp(56), yb + dp(24)), 'Mensaje', font=roboto('Regular', 16), fill=(130, 142, 152), anchor='lm')
    d.text((ANCHO - dp(78), yb + dp(24)), simbolo('attach_file'), font=fuente_iconos(dp(22)), fill=(150, 162, 172), anchor='rm')
    d.ellipse((ANCHO - dp(56), yb, ANCHO - dp(8), yb + dp(48)), fill=(70, 130, 230))
    d.text((ANCHO - dp(32), yb + dp(24)), simbolo('mic'), font=fuente_iconos(dp(22)), fill=(255, 255, 255), anchor='mm')
    barra_gestos(img, oscuro=True)
    cajas = {'mensaje': mensaje}
    if fase == 1:
        # El menú del mensaje pulsado.
        x0, y0 = dp(40), mensaje[3] + dp(6)
        opciones = [('reply', 'Responder'), ('content_copy', 'Copiar'), ('forward', 'Reenviar'), ('share', 'Compartir')]
        alto_op = dp(46)
        caja_menu = (x0, y0, x0 + dp(210), y0 + alto_op * len(opciones) + dp(12))
        sombra(img, caja_menu, dp(16), fuerza=150)
        d = ImageDraw.Draw(img)
        d.rounded_rectangle(caja_menu, radius=dp(16), fill=(40, 52, 62))
        for k, (s_, nombre) in enumerate(opciones):
            yy = y0 + dp(6) + k * alto_op
            d.text((x0 + dp(18), yy + alto_op / 2), simbolo(s_), font=fuente_iconos(dp(22)), fill=(210, 218, 224), anchor='lm')
            d.text((x0 + dp(56), yy + alto_op / 2), nombre, font=roboto('Regular', 16), fill=(236, 240, 242), anchor='lm')
            cajas[nombre.lower()] = (x0 + dp(6), yy, caja_menu[2] - dp(6), yy + alto_op)
    if fase == 2:
        f = roboto('Regular', 15)
        w = f.getlength('Mensaje copiado') + dp(36)
        caja_t = (ANCHO / 2 - w / 2, ALTO - dp(140), ANCHO / 2 + w / 2, ALTO - dp(100))
        d.rounded_rectangle(caja_t, radius=dp(20), fill=(58, 66, 74))
        d.text((ANCHO / 2, (caja_t[1] + caja_t[3]) / 2), 'Mensaje copiado', font=f, fill=(240, 242, 245), anchor='mm')
    return img, cajas


PANTALLAS = {
    'navegador': navegador, 'aviso': aviso_descarga, 'descargado': descargado, 'permiso': permiso, 'ajustes': ajustes,
    'instalador': instalador, 'play_protect': play_protect, 'instalando': instalando, 'instalada': instalada,
    'bienvenida': bienvenida, 'inicio': inicio, 'chat_clase': chat_clase,
}


if __name__ == '__main__':
    # Prueba: todas las pantallas, con el botón a tocar marcado.
    import sys
    destino = Path(sys.argv[1])
    destino.mkdir(parents=True, exist_ok=True)
    pruebas = [
        ('navegador', navegador(), 'android'), ('aviso', aviso_descarga(), 'igual'), ('descargado', descargado(), 'abrir'),
        ('permiso', permiso(), 'ajustes'), ('ajustes0', ajustes(0), 'permitir'), ('ajustes1', ajustes(1), None),
        ('instalador', instalador(), 'instalar'), ('pp0', play_protect(False), 'detalles'), ('pp1', play_protect(True), 'igual'),
        ('instalando', instalando(0.6), None), ('instalada', instalada(), 'abrir'), ('bienvenida', bienvenida(), None),
        ('actualizar', instalador(True), 'instalar'),
    ]
    for i, (nombre, (img, cajas), boton) in enumerate(pruebas):
        if boton:
            img = marcar(img, cajas[boton])
        img.save(destino / f'{i:02d}_{nombre}.png')
