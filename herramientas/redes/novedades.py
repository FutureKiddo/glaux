"""Carrusel "Glaux 1.16: novedades" (8 imágenes de 1080x1350) para avisar de la nueva versión.

Uso: <python con pillow y numpy> herramientas/redes/novedades.py
Necesita las capturas de test_redes/revision_test.dart (flutter test test_redes/revision_test.dart --update-goldens).
Deja entregas/instagram/novedades-1.16/novedades-01.png ... -08.png y texto.txt.
"""
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

import android as A
from comun import (
    AGUA, CIELO, CORAL, LAVANDA, LIMA, MELOCOTON, MENTA, OSCURO, RAIZ, ROSA, TEXTO, TEXTO2, cabecera, chip,
    codigo_icono, fondo, fuente, fuente_iconos, icono_app, marca, movil, pantalla_de, pegatina, texto,
)
from comunicado import tarjetas

import corto as C  # noqa: E402  (comun ya ha puesto herramientas/video en el path)

W, H = 1080, 1350
MARGEN = 72
TOTAL = 8
VERSION = '1.16'
SALIDA = RAIZ / 'entregas' / 'instagram' / f'novedades-{VERSION}'
REVISION = RAIZ / 'test_redes' / 'revision'


def captura(nombre):
    return pantalla_de(Image.open(REVISION / f'{nombre}.png').convert('RGB'))


def roboto(peso, tam):
    return ImageFont.truetype(str(A.FUENTES_WIN / A.ROBOTO[peso]), tam)


# ============================================================================
# Diapositivas
# ============================================================================

def portada():
    lienzo = fondo(W, H, LIMA, segundo=LAVANDA)
    marca(lienzo, MARGEN, 56, tam=34)
    nueva = chip('Nueva versión', LIMA, 38)
    lienzo.alpha_composite(nueva, ((W - nueva.width) // 2, 150))
    tit = texto(f'Glaux *{VERSION}*', 120, W - 2 * MARGEN, LIMA, centrado=True)
    lienzo.alpha_composite(tit, (MARGEN, 240))
    y = 240 + tit.height
    sub = texto('Hábitos a mano, tu semana entera, apuntes más fáciles y mucho más.', 40, W - 2 * MARGEN - 40,
                peso='SemiBold', color=TEXTO2, centrado=True, interlineado=1.3)
    lienzo.alpha_composite(sub, (MARGEN + 20, y))
    y += sub.height + 40
    tel = movil(captura('dia_01_hoy'), escala=0.78)
    lienzo.alpha_composite(tel, ((W - tel.width) // 2, y))
    desliza = chip('Desliza', TEXTO, 42, icono_final='arrow_forward')
    lienzo.alpha_composite(desliza, (W - desliza.width - MARGEN + 20, H - desliza.height - 60))
    return lienzo


def con_movil(n, icono, seccion, acento, titulo, sub, nombre_captura, pega=None):
    lienzo = fondo(W, H, acento)
    fin = cabecera(lienzo, icono, seccion, acento, titulo, sub, n, TOTAL, MARGEN)
    y = max(fin + 36, 540)
    tel = movil(captura(nombre_captura), escala=0.84)
    lienzo.alpha_composite(tel, ((W - tel.width) // 2, y))
    if pega:
        p = pegatina(pega, acento, 130)
        lienzo.alpha_composite(p, ((W + tel.width) // 2 - 160, y - 20))
    return lienzo


def apuntes(n):
    lienzo = fondo(W, H, LAVANDA)
    fin = cabecera(lienzo, 'folder_open', 'Apuntes', LAVANDA, 'Apuntes *más fáciles*',
                   'Crea temas con «+ Tema» y sube su PDF al momento. Ordena arrastrando y los archivos van en orden.',
                   n, TOTAL, MARGEN)
    y = max(fin + 40, 560)
    for k, nombre in enumerate(['apuntes_01_fisica', 'apuntes_03_ordenar']):
        tel = movil(captura(nombre), escala=0.6)
        x = 40 if k == 0 else W - 40 - tel.width
        lienzo.alpha_composite(tel, (x, y + (0 if k == 0 else 30)))
    return lienzo


def _widget_clases(ancho, alto):
    """El widget de clases tal como lo dibuja Android (Glance), con la combinación Noche comfy."""
    fondo_t, texto_t = (58, 42, 38), (255, 211, 184)
    img = Image.new('RGBA', (ancho, alto), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, ancho - 1, alto - 1), radius=56, fill=fondo_t + (255,))
    x = 36
    pild = roboto('Bold', 24)
    w = pild.getlength('Ahora') + 40
    d.rounded_rectangle((x, 30, x + w, 70), radius=20, fill=texto_t + (255,))
    d.text((x + w / 2, 50), 'Ahora', font=pild, fill=fondo_t, anchor='mm')
    d.text((ancho - 36, 50), '8:30–14:30', font=roboto('Bold', 24), fill=texto_t, anchor='rm')
    d.text((x, 88), 'Filosofía', font=roboto('Bold', 46), fill=texto_t)
    d.text((x, 148), 'Aula 14 · hasta las 11:15', font=roboto('Regular', 26), fill=texto_t)
    # La barra: cuánto ha pasado de la clase.
    y = 196
    d.rounded_rectangle((x, y, ancho - 36, y + 16), radius=8, fill=(87, 70, 64, 255))
    d.rounded_rectangle((x, y, x + (ancho - 72) * 0.58, y + 16), radius=8, fill=texto_t + (255,))
    d.text((x, y + 30), 'Quedan 23 min', font=roboto('Bold', 24), fill=texto_t)
    d.text((x, alto - 44), 'Después: Inglés · 11:45', font=roboto('Regular', 24), fill=texto_t)
    return img


def _widget_habito(lado):
    img = Image.new('RGBA', (lado, lado), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, lado - 1, lado - 1), radius=56, fill=LIMA + (255,))
    r = 54
    cx, cy = lado / 2, 96
    d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=OSCURO + (255,))
    d.text((cx, cy), chr(codigo_icono('check')), font=fuente_iconos(64), fill=LIMA, anchor='mm')
    d.text((cx, 188), 'Beber agua', font=roboto('Bold', 32), fill=OSCURO, anchor='mm')
    f = roboto('Regular', 24)
    t = '7 días'
    ancho_t = f.getlength(t) + 30
    x0 = cx - ancho_t / 2
    d.text((x0, 232), chr(codigo_icono('local_fire_department')), font=fuente_iconos(26), fill=OSCURO, anchor='lm')
    d.text((x0 + 30, 232), t, font=f, fill=OSCURO, anchor='lm')
    return img


def widgets(n):
    lienzo = fondo(W, H, MELOCOTON)
    fin = cabecera(lienzo, 'widgets', 'Widgets', MELOCOTON, 'Widgets *nuevos*',
                   'La clase de ahora con una barra que avanza hasta que acaba. Y un widget para marcar un hábito con un toque.',
                   n, TOTAL, MARGEN)
    y = max(fin + 40, 560)
    # Un trozo de pantalla de inicio con los dos widgets.
    alto_panel = H - y - 50
    panel = A._fondo_inicio().resize((W - 2 * 40, int((W - 80) * A.ALTO / A.ANCHO)), Image.LANCZOS).crop((0, 240, W - 80, 240 + alto_panel))
    mascara = Image.new('L', panel.size, 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, panel.width - 1, panel.height - 1), radius=48, fill=255)
    lienzo.paste(panel.convert('RGB'), (40, y), mascara)
    clases = _widget_clases(W - 80 - 80, 330)
    lienzo.alpha_composite(clases, (80, y + 40))
    hab = _widget_habito(300)
    lienzo.alpha_composite(hab, (80, y + 40 + clases.height + 30))
    d = ImageDraw.Draw(lienzo)
    xt = 80 + hab.width + 40
    for k, linea in enumerate(['Tócalo y', 'queda hecho', 'sin abrir la app']):
        d.text((xt, y + 40 + clases.height + 90 + k * 54), linea, font=fuente('ExtraBold', 42), fill=TEXTO)
    return lienzo


def sincronizacion(n):
    lienzo = fondo(W, H, AGUA)
    fin = cabecera(lienzo, 'sync', 'Móvil y PC', AGUA, 'Se sincronizan *solos*',
                   'Empareja el móvil y el PC una vez y, con Glaux abierto en la misma Wi-Fi, los cambios se pasan solos.',
                   n, TOTAL, MARGEN)
    y = max(fin + 40, 600)
    lap = C.portatil('77_tablet_hoy')
    lienzo.alpha_composite(lap, ((W - lap.width) // 2 - 40, y))
    tel = movil(captura('dia_01_hoy'), escala=0.48)
    lienzo.alpha_composite(tel, (W - tel.width - 20, y + 140))
    return lienzo


def ademas(n):
    lienzo = fondo(W, H, ROSA)
    fin = cabecera(lienzo, 'auto_fix_high', 'Y además', ROSA, 'Más fluida, *más sencilla*',
                   'Pequeños cambios que se notan:', n, TOTAL, MARGEN)
    tarjetas(lienzo, [
        ('auto_awesome', 'Animaciones nuevas al cambiar de pestaña, al abrir pantallas y en las listas.', ROSA),
        ('local_fire_department', 'Hoy y Tú te llevan directo a tus hábitos.', MELOCOTON),
        ('delete_sweep', 'Quitamos Diario, Libros y Metas para que sea más sencilla. Tus datos no se borran.', LAVANDA),
        ('check_circle', 'Arreglos y detalles por toda la app.', MENTA),
    ], max(fin + 36, 480), ROSA, hueco=20)
    return lienzo


def final(n):
    lienzo = fondo(W, H, LIMA, segundo=MELOCOTON)
    marca(lienzo, MARGEN, 56, tam=34)
    ImageDraw.Draw(lienzo).text((W - MARGEN, 82), f'{n}/{TOTAL}', font=fuente('Bold', 30), fill=TEXTO2, anchor='rm')
    lado = 240
    lienzo.alpha_composite(icono_app(lado), ((W - lado) // 2, 170))
    y = 170 + lado + 40
    tit = texto('*Actualiza* gratis', 92, W - 2 * MARGEN, LIMA, centrado=True)
    lienzo.alpha_composite(tit, (MARGEN, y))
    y += tit.height + 20
    y = tarjetas(lienzo, [
        ('android', 'Android: descárgala otra vez desde el enlace de la bio y toca Actualizar.', LIMA),
        ('desktop_windows', 'Windows: descarga el instalador nuevo y ábrelo.', CIELO),
        ('lock', 'Se instala encima: no pierdes nada.', MENTA),
    ], y, LIMA, hueco=18)
    return lienzo


TEXTO_PUBLICACION = f"""¡Glaux {VERSION} ya está aquí! 🌙 Desliza para ver lo nuevo 👉

🔥 Tus hábitos, a mano: nueva pestaña en Semana con la semana entera, para marcar cada día de un toque
📅 Tu horario de la semana entera, como el de papel
📂 Apuntes más fáciles: «+ Tema», sube su PDF al momento y ordena arrastrando
📱 Widgets nuevos: la clase de ahora con una barra hasta que acaba, y uno para marcar un hábito con un toque
🔄 El móvil y el PC se sincronizan solos por tu Wi-Fi
✨ Animaciones nuevas y una app más sencilla (quitamos Diario, Libros y Metas; tus datos no se borran)

Actualiza gratis con el enlace de la bio: se instala encima y no pierdes nada 📲

#estudiar #studygram #bachillerato #ebau #appsparaestudiar
"""


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    imagenes = [
        portada(),
        con_movil(2, 'local_fire_department', 'Hábitos', CORAL, 'Tus hábitos, *a mano*',
                  'Nueva pestaña en Semana: la semana entera de cada hábito, para marcar cada día de un toque. Y en Hoy, los de hoy.',
                  'noche_04_semana_habitos', pega='local_fire_department'),
        con_movil(3, 'calendar_view_week', 'Horario', CIELO, 'Tu semana *de un vistazo*',
                  'En Semana › Horario, toca el último botón y ves la semana entera, como el horario de papel.',
                  'noche_03_semana_entera', pega='calendar_view_week'),
        apuntes(4),
        widgets(5),
        sincronizacion(6),
        ademas(7),
        final(8),
    ]
    for n, img in enumerate(imagenes, start=1):
        img.convert('RGB').save(SALIDA / f'novedades-{n:02d}.png', optimize=True)
        print(f'novedades-{n:02d}.png')
    (SALIDA / 'texto.txt').write_text(TEXTO_PUBLICACION, encoding='utf-8')


if __name__ == '__main__':
    main()
