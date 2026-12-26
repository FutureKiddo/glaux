"""Piezas de diseño para las publicaciones (mismo estilo que los vídeos: Noche comfy,
Nunito, la palabra clave en color, el móvil con capturas reales y pegatinas con iconos)."""
import sys
from functools import lru_cache
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parents[1]
sys.path.insert(0, str(RAIZ / 'herramientas' / 'video'))
from montar import (  # noqa: E402,F401
    AGUA, CIELO, CORAL, FONDO, ICONOS, LAVANDA, LIMA, MELOCOTON, MENTA, OSCURO, ROSA, SUPERFICIE, SUPERFICIE2, TEXTO,
    TEXTO2, captura, fuente, fuente_iconos, icono_app, marco_movil,
)

# Códigos de Material Symbols Rounded (comprobados en symbols.dart del paquete).
ICONOS_EXTRA = {
    'devices': 0xe326, 'event_note': 0xe616, 'auto_awesome': 0xe65f, 'download': 0xf090, 'lock': 0xe899,
    'android': 0xe859, 'touch_app': 0xe913, 'settings': 0xe8b8, 'install_mobile': 0xf2cd, 'check_circle': 0xf0be,
    'swipe_left': 0xeb59, 'link': 0xe250, 'shield': 0xe9e0, 'rocket_launch': 0xeb9b, 'update': 0xe923,
    'arrow_forward': 0xe5c8, 'forum': 0xe8af, 'leaderboard': 0xf20c, 'quiz': 0xf04c, 'event_available': 0xe614,
    'lightbulb': 0xe90f, 'palette': 0xe40a, 'bedtime': 0xf159, 'light_mode': 0xe518, 'brush': 0xe3ae, 'sync': 0xe627,
    'star': 0xf09a, 'planet': 0xf387, 'calculate': 0xea5f, 'style': 0xe41d, 'contrast': 0xeb37, 'favorite': 0xe87e,
    'phone_iphone': 0xf2da, 'campaign': 0xef49, 'share': 0xe80d, 'group_add': 0xe7f0, 'notifications_active': 0xe7f7,
    'hourglass_top': 0xea5b, 'desktop_windows': 0xe30c, 'laptop_mac': 0xe320, 'person_add': 0xea4d,
    'volunteer_activism': 0xea70, 'local_fire_department': 0xef55, 'calendar_view_week': 0xefe8, 'widgets': 0xe1bd,
    'swap_vert': 0xe8d5, 'animation': 0xe71c, 'new_releases': 0xef76, 'auto_fix_high': 0xe663, 'delete_sweep': 0xe16c,
    'folder_open': 0xe2c8, 'sort': 0xe164, 'check': 0xe668,
}


def codigo_icono(nombre):
    return ICONOS.get(nombre) or ICONOS_EXTRA[nombre]


@lru_cache(None)
def brillo(color, tam, fuerza):
    y, x = np.mgrid[0:tam, 0:tam]
    r = np.hypot(x - tam / 2, y - tam / 2) / (tam / 2)
    a = (np.exp(-(r * 1.9) ** 2) * 255 * fuerza).astype(np.uint8)
    img = np.zeros((tam, tam, 4), np.uint8)
    img[..., 0], img[..., 1], img[..., 2], img[..., 3] = color[0], color[1], color[2], a
    return Image.fromarray(img, 'RGBA')


def fondo(ancho, alto, acento, segundo=LAVANDA):
    lienzo = Image.new('RGBA', (ancho, alto), FONDO + (255,))
    lienzo.alpha_composite(brillo(acento, 1500, 0.24), (-560, -520))
    lienzo.alpha_composite(brillo(segundo, 1500, 0.12), (ancho - 760, alto - 700))
    return lienzo


def partir(texto, f, ancho_max):
    """Parte un texto en líneas que caben (respetando los saltos de línea)."""
    lineas = []
    for parrafo in texto.split('\n'):
        actual = ''
        for p in parrafo.split(' '):
            prueba = f'{actual} {p}'.strip()
            if actual and f.getlength(prueba.replace('*', '')) > ancho_max:
                lineas.append(actual)
                actual = p
            else:
                actual = prueba
        lineas.append(actual)
    return lineas


def texto(texto_, tam, ancho_max, acento=LIMA, peso='ExtraBold', color=TEXTO, centrado=False, interlineado=1.18):
    """Texto en varias líneas; lo que va entre *asteriscos* sale en [acento]."""
    f = fuente(peso, tam)
    lineas = partir(texto_, f, ancho_max)
    alto_linea = int(tam * interlineado)
    ancho = int(max(f.getlength(l.replace('*', '')) for l in lineas)) + 8
    img = Image.new('RGBA', (ancho_max if centrado else ancho, alto_linea * len(lineas) + int(tam * 0.35)), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    resaltado = False
    for i, linea in enumerate(lineas):
        x = (ancho_max - f.getlength(linea.replace('*', ''))) / 2 if centrado else 0
        for k, parte in enumerate(linea.split('*')):
            if k > 0:
                resaltado = not resaltado
            if parte:
                d.text((x, i * alto_linea), parte, font=f, fill=(acento if resaltado else color) + (255,))
                x += f.getlength(parte)
    return img


def etiqueta(icono, texto_, color, tam=34):
    """Píldora con icono: "✨ Estudiar"."""
    fi, ft = fuente_iconos(int(tam * 1.25)), fuente('ExtraBold', tam)
    ancho = int(tam * 1.25 + 12 + ft.getlength(texto_) + 56)
    alto = int(tam * 2)
    img = Image.new('RGBA', (ancho, alto), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, ancho - 1, alto - 1), radius=alto // 2, fill=SUPERFICIE2 + (240,))
    d.text((26, alto / 2), chr(codigo_icono(icono)), font=fi, fill=color, anchor='lm')
    d.text((26 + tam * 1.25 + 12, alto / 2 + 1), texto_, font=ft, fill=color, anchor='lm')
    return img


def chip(texto_, fondo_, tam=40, color=OSCURO, icono_final=None):
    """Píldora de color; [icono_final] pone un icono detrás del texto (Nunito no tiene flechas)."""
    f = fuente('ExtraBold', tam)
    extra = int(tam * 1.35) if icono_final else 0
    ancho = int(f.getlength(texto_)) + int(tam * 1.6) + extra
    alto = int(tam * 1.9)
    img = Image.new('RGBA', (ancho, alto), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, ancho - 1, alto - 1), radius=alto // 2, fill=fondo_ + (255,))
    d.text(((ancho - extra) / 2, alto / 2 + 1), texto_, font=f, fill=color, anchor='mm')
    if icono_final:
        d.text((ancho - tam * 0.8, alto / 2), chr(codigo_icono(icono_final)), font=fuente_iconos(int(tam * 1.2)),
               fill=color, anchor='rm')
    return img


def pegatina(icono, acento, lado=140):
    img = Image.new('RGBA', (lado + 40, lado + 40), (0, 0, 0, 0))
    sombra = Image.new('L', img.size, 0)
    ImageDraw.Draw(sombra).ellipse((20, 28, 20 + lado, 28 + lado), fill=140)
    img.paste((0, 0, 0, 255), (0, 0), sombra.filter(ImageFilter.GaussianBlur(10)))
    d = ImageDraw.Draw(img)
    d.ellipse((20, 20, 20 + lado, 20 + lado), fill=acento + (255,))
    d.text((20 + lado / 2, 20 + lado / 2), chr(codigo_icono(icono)), font=fuente_iconos(int(lado * 0.56)), fill=OSCURO, anchor='mm')
    return img


def pantalla_de(nombre_o_img, ancho=640, alto=1386, desde=0):
    """La pantalla del móvil: una captura de la app (por nombre) o una imagen ya hecha."""
    if isinstance(nombre_o_img, Image.Image):
        img = nombre_o_img.convert('RGB')
        if img.width != ancho:
            img = img.resize((ancho, int(img.height * ancho / img.width)), Image.LANCZOS)
    else:
        img, _, escala = captura(nombre_o_img, ancho)
        desde = int(desde * escala)
    recorte = img.crop((0, desde, ancho, desde + alto))
    if recorte.height < alto:
        relleno = Image.new('RGB', (ancho, alto), img.getpixel((4, img.height - 1)))
        relleno.paste(recorte, (0, 0))
        recorte = relleno
    return recorte


def movil(pantalla, escala=1.0):
    """El móvil (marco, sombra y cámara) con [pantalla] dentro, como imagen RGBA."""
    marco, mascara = marco_movil(pantalla.width, pantalla.height)
    img = marco.copy()
    img.paste(pantalla, (60 + 16, 60 + 16), mascara)
    ImageDraw.Draw(img).ellipse((60 + 16 + pantalla.width / 2 - 10, 60 + 30, 60 + 16 + pantalla.width / 2 + 10, 60 + 50), fill=(12, 11, 16))
    if escala != 1.0:
        img = img.resize((int(img.width * escala), int(img.height * escala)), Image.LANCZOS)
    return img


def marca(lienzo, x, y, tam=40):
    """Icono pequeño + "Glaux" (la firma de cada imagen)."""
    lado = int(tam * 1.5)
    lienzo.alpha_composite(icono_app(lado), (x, y))
    ImageDraw.Draw(lienzo).text((x + lado + 14, y + lado / 2 + 1), 'Glaux', font=fuente('ExtraBold', tam), fill=TEXTO, anchor='lm')


def puntos(lienzo, actual, total, y, color=LIMA):
    """Los puntos de "página X de N" (para que se vea que hay que deslizar)."""
    d = ImageDraw.Draw(lienzo)
    paso = 30
    x0 = lienzo.width / 2 - (total - 1) * paso / 2
    for i in range(total):
        r = 9 if i == actual else 6
        d.ellipse((x0 + i * paso - r, y - r, x0 + i * paso + r, y + r), fill=(color if i == actual else TEXTO2) + (255,))


def cabecera(lienzo, icono, seccion, acento, titulo, sub, n, total, margen=72):
    """Firma, "n/total", etiqueta, título (en una línea si cabe) y texto. Devuelve dónde acaban."""
    W = lienzo.width
    marca(lienzo, margen, 56, tam=34)
    ImageDraw.Draw(lienzo).text((W - margen, 56 + 26), f'{n}/{total}', font=fuente('Bold', 30), fill=TEXTO2, anchor='rm')
    y = 150
    eti = etiqueta(icono, seccion, acento)
    lienzo.alpha_composite(eti, (margen, y))
    y += eti.height + 26
    tit = next((t for tam in (82, 76, 70) if (t := texto(titulo, tam, W - 2 * margen, acento)).height < tam * 1.6),
               texto(titulo, 82, W - 2 * margen, acento))
    lienzo.alpha_composite(tit, (margen, y))
    y += tit.height + 6
    sub_img = texto(sub, 38, W - 2 * margen - 20, peso='SemiBold', color=TEXTO2, interlineado=1.32)
    lienzo.alpha_composite(sub_img, (margen, y))
    return y + sub_img.height
