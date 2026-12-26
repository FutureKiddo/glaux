"""Carrusel "Tu Glaux, a tu gusto": el icono que cambia, sus colores y dibujos, los colores de la app,
cuántas combinaciones hay y las combinaciones ya preparadas (10 imágenes de 1080x1350).

Uso: <python con pillow y numpy> herramientas/redes/colores.py
Necesita las capturas de test_redes (flutter test test_redes --update-goldens) y los iconos de iconos.py.
Deja entregas/instagram/colores/colores-01.png ... -10.png y texto.txt (el pie de la publicación).
"""
import re

from PIL import Image, ImageDraw, ImageFilter

from comun import (
    AGUA, CIELO, LAVANDA, LIMA, MELOCOTON, MENTA, OSCURO, RAIZ, ROSA, SUPERFICIE2, TEXTO, TEXTO2, cabecera, chip,
    codigo_icono, etiqueta, fondo, fuente, fuente_iconos, marca, movil, pantalla_de, texto,
)
from iconos import ACENTOS, NOMBRES, RADIO, icono

W, H = 1080, 1350
MARGEN = 72
TOTAL = 10
SALIDA = RAIZ / 'entregas' / 'instagram' / 'colores'
CAPTURAS = RAIZ / 'test_redes' / 'capturas'
BORDE_ICONO = (62, 57, 74)


def _hex(h):
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def paletas():
    """Los colores de lib/theme/palettes.dart (versión de noche)."""
    s = (RAIZ / 'lib' / 'theme' / 'palettes.dart').read_text(encoding='utf-8')
    acentos = {i: dict(nombre=n, color=_hex(c)) for i, n, c in
               re.findall(r"OpcionAcento\('(\w+)', '([^']+)', noche: Color\(0xFF(\w{6})\)", s)}
    fondos = {i: dict(nombre=n, fondo=_hex(f), superficie=_hex(c)) for i, n, f, c in re.findall(
        r"OpcionFondo\('(\w+)', '([^']+)',\s*fondoNoche: const Color\(0xFF(\w{6})\), superficieNoche: const Color\(0xFF(\w{6})\)", s)}
    tonales = {i: dict(nombre=n, fondo=_hex(f), texto=_hex(t)) for i, n, f, t in re.findall(
        r"OpcionTonal\('(\w+)', '([^']+)',\s*noche: ParTonal\(Color\(0xFF(\w{6})\), Color\(0xFF(\w{6})\)\)", s)}
    combinaciones = [dict(nombre=n, acento=a, fondo=f, clases=c, media=m, examenes=e) for n, a, f, c, m, e in re.findall(
        r"Combinacion\('([^']+)', acento: '(\w+)', fondo: '(\w+)', clases: '(\w+)', media: '(\w+)', examenes: '(\w+)'\)", s)]
    assert (len(acentos), len(fondos), len(tonales), len(combinaciones)) == (12, 12, 10, 14), 'palettes.dart ha cambiado'
    return acentos, fondos, tonales, combinaciones


ACENTOS_P, FONDOS_P, TONALES_P, COMBINACIONES = paletas()
TOTAL_COMBINACIONES = len(ACENTOS_P) * len(FONDOS_P) * len(TONALES_P) ** 3 * 3  # × 3 dibujos de icono


def miles(n):
    return f'{n:,}'.replace(',', '.')


def icono_con_borde(acento, modo, lado, sombra=True):
    """El icono con un filo (para que el de noche no se pierda en el fondo oscuro) y sombra."""
    b = max(2, lado // 60)
    margen = 24 if sombra else 0
    img = Image.new('RGBA', (lado + 2 * b + 2 * margen, lado + 2 * b + 2 * margen), (0, 0, 0, 0))
    radio = int(RADIO / 72 * lado) + b
    if sombra:
        capa = Image.new('L', img.size, 0)
        ImageDraw.Draw(capa).rounded_rectangle((margen, margen + 10, margen + lado + 2 * b, margen + lado + 2 * b + 10),
                                               radius=radio, fill=130)
        img.paste((0, 0, 0, 255), (0, 0), capa.filter(ImageFilter.GaussianBlur(12)))
    ImageDraw.Draw(img).rounded_rectangle((margen, margen, margen + lado + 2 * b - 1, margen + lado + 2 * b - 1),
                                          radius=radio, fill=BORDE_ICONO + (255,))
    img.alpha_composite(icono(acento, modo, lado), (margen + b, margen + b))
    return img


def pegar_centro(lienzo, img, cx, y):
    lienzo.alpha_composite(img, (int(cx - img.width / 2), int(y)))


def texto_centrado(lienzo, texto_, tam, y, acento=LIMA, peso='ExtraBold', color=TEXTO, ancho=None):
    ancho = ancho or W - 2 * MARGEN
    img = texto(texto_, tam, ancho, acento, peso=peso, color=color, centrado=True)
    lienzo.alpha_composite(img, ((W - ancho) // 2, int(y)))
    return img.height


# ============================================================================
# Diapositivas
# ============================================================================

def portada():
    lienzo = fondo(W, H, LIMA, segundo=ROSA)
    # Un muro de iconos inclinado, que aparece por debajo del título.
    orden = ['luna', 'sol', 'estrella_noche', 'planeta_dia', 'estrella_dia', 'planeta_noche']
    lado, hueco, cols, filas = 170, 38, 8, 5
    muro = Image.new('RGBA', (cols * (lado + hueco) + 60, filas * (lado + hueco) + 60), (0, 0, 0, 0))
    for f in range(filas):
        for c in range(cols):
            ic = icono_con_borde(ACENTOS[(c + 2 * f) % 12], orden[(c * 2 + f) % 6], lado)
            muro.alpha_composite(ic, (c * (lado + hueco), f * (lado + hueco)))
    muro = muro.rotate(-9, resample=Image.BICUBIC, expand=True)
    capa = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    capa.alpha_composite(muro, ((W - muro.width) // 2, 520))
    alfa = capa.getchannel('A')
    rampa = Image.linear_gradient('L').resize((W, 200))
    tapa = Image.new('L', (W, H), 255)
    tapa.paste(0, (0, 0, W, 560))
    tapa.paste(rampa, (0, 560))
    capa.putalpha(Image.composite(alfa, Image.new('L', (W, H), 0), tapa))
    lienzo.alpha_composite(capa)
    marca(lienzo, MARGEN, 56, tam=34)
    y = 160
    y += texto_centrado(lienzo, 'Tu Glaux,\n*a tu gusto*', 110, y)
    texto_centrado(lienzo, 'Cambia el icono y los colores de la app', 42, y + 4, peso='SemiBold', color=TEXTO2)
    desliza = chip('Desliza', TEXTO, 42, icono_final='arrow_forward')
    lienzo.alpha_composite(desliza, (W - desliza.width - MARGEN + 20, H - desliza.height - 60))
    return lienzo


def icono_que_cambia(n):
    lienzo = fondo(W, H, LIMA)
    fin = cabecera(lienzo, 'bedtime', 'El icono', LIMA, 'Un icono que *cambia solo*',
                   'Con el tema oscuro, la luna. Con el claro, el sol. Y siempre en tu color.', n, TOTAL, MARGEN)
    y = max(fin + 50, 560)
    lado = 300
    for cx, modo, etiqueta_, fondo_chip, color_chip, hora in [
        (W / 2 - 230, 'luna', 'De noche', SUPERFICIE2, TEXTO, 'desde las 20:00'),
        (W / 2 + 230, 'sol', 'De día', LIMA, OSCURO, 'desde las 7:00'),
    ]:
        ic = icono_con_borde('lima', modo, lado)
        pegar_centro(lienzo, ic, cx, y)
        c = chip(etiqueta_, fondo_chip, 40, color=color_chip)
        pegar_centro(lienzo, c, cx, y + ic.height + 6)
        h = texto(hora, 32, 400, peso='Bold', color=TEXTO2, centrado=True)
        pegar_centro(lienzo, h, cx, y + ic.height + c.height + 22)
    # Las flechas de "cambia" entre los dos.
    d = ImageDraw.Draw(lienzo)
    d.text((W / 2, y + 24 + lado / 2), chr(codigo_icono('sync')), font=fuente_iconos(84), fill=TEXTO2, anchor='mm')
    texto_centrado(lienzo, 'Cambia solo con tu horario (y cuando sales de la app, nunca mientras la usas). '
                   'El icono que cambia es de Android.', 32, H - 170, peso='SemiBold', color=TEXTO2, ancho=W - 2 * MARGEN - 40)
    return lienzo


def dibujos(n):
    lienzo = fondo(W, H, LAVANDA)
    fin = cabecera(lienzo, 'star', 'Tres dibujos', LAVANDA, 'Elige tu *dibujo*',
                   'Luna y sol, estrella o planeta. Cada uno, con su versión de noche y de día.', n, TOTAL, MARGEN)
    y = max(fin + 40, 520)
    alto, hueco = 232, 26
    for nombre, (noche, dia), acento in [
        ('Luna y sol', ('luna', 'sol'), 'lima'),
        ('Estrella', ('estrella_noche', 'estrella_dia'), 'rosa'),
        ('Planeta', ('planeta_noche', 'planeta_dia'), 'cielo'),
    ]:
        tarjeta = Image.new('RGBA', (W - 2 * MARGEN, alto), (0, 0, 0, 0))
        ImageDraw.Draw(tarjeta).rounded_rectangle((0, 0, tarjeta.width - 1, alto - 1), radius=44, fill=SUPERFICIE2 + (235,))
        for k, modo in enumerate((noche, dia)):
            ic = icono_con_borde(acento, modo, 168, sombra=False)
            tarjeta.alpha_composite(ic, (30 + k * 196, (alto - ic.height) // 2))
        titulo_t = texto(nombre, 56, 460, ACENTOS_P[acento]['color'])
        tarjeta.alpha_composite(titulo_t, (440, alto // 2 - titulo_t.height + 14))
        sub = texto('Noche  ·  Día', 32, 460, peso='Bold', color=TEXTO2)
        tarjeta.alpha_composite(sub, (442, alto // 2 + 14))
        lienzo.alpha_composite(tarjeta, (MARGEN, y))
        y += alto + hueco
    return lienzo


def doce_colores(n):
    lienzo = fondo(W, H, MELOCOTON)
    fin = cabecera(lienzo, 'palette', 'Colores', MELOCOTON, '*12 colores* para tu icono',
                   'El icono lleva el color de acento que elijas para la app.', n, TOTAL, MARGEN)
    y0 = max(fin + 36, 510)
    ancho_celda, lado = (W - 2 * MARGEN) / 4, 168
    for i, acento in enumerate(ACENTOS):
        f, c = divmod(i, 4)
        cx = MARGEN + ancho_celda * (c + 0.5)
        y = y0 + f * 236
        pegar_centro(lienzo, icono_con_borde(acento, 'luna', lado, sombra=False), cx, y)
        nombre = texto(NOMBRES[acento], 32, int(ancho_celda), peso='Bold', color=ACENTOS_P[acento]['color'], centrado=True)
        pegar_centro(lienzo, nombre, cx, y + lado + 12)
    return lienzo


def colores_app(n):
    lienzo = fondo(W, H, CIELO)
    fin = cabecera(lienzo, 'brush', 'Toda la app', CIELO, 'Y la app, *a tu gusto*',
                   'Eliges cada color en Ajustes › Colores, viendo cómo queda.', n, TOTAL, MARGEN)
    d = ImageDraw.Draw(lienzo)
    y = max(fin + 26, 500)
    ancho = W - 2 * MARGEN

    def titulo_seccion(t):
        nonlocal y
        img = texto(t, 40, ancho, CIELO)
        lienzo.alpha_composite(img, (MARGEN, int(y)))
        y += img.height + 6

    titulo_seccion('*12* acentos')
    lado = 62
    paso = (ancho - lado) / 11
    for i, a in enumerate(ACENTOS_P.values()):
        x = MARGEN + i * paso
        d.ellipse((x, y, x + lado, y + lado), fill=a['color'])
    y += lado + 34
    titulo_seccion('*12* fondos')
    for i, f in enumerate(FONDOS_P.values()):
        x = MARGEN + i * paso
        d.rounded_rectangle((x, y, x + lado, y + lado), radius=16, fill=f['fondo'], outline=BORDE_ICONO, width=2)
        d.rounded_rectangle((x + 10, y + 34, x + lado - 10, y + 48), radius=7, fill=f['superficie'])
        d.ellipse((x + 12, y + 14, x + 24, y + 26), fill=LIMA)
    y += lado + 34
    titulo_seccion('*10* colores para cada tarjeta')
    lado_t = 76
    paso_t = (ancho - lado_t) / 9
    for i, t in enumerate(TONALES_P.values()):
        x = MARGEN + i * paso_t
        d.rounded_rectangle((x, y, x + lado_t, y + lado_t), radius=20, fill=t['fondo'])
        d.text((x + lado_t / 2, y + lado_t / 2 + 2), 'Aa', font=fuente('ExtraBold', 32), fill=t['texto'], anchor='mm')
    y += lado_t + 40
    # Las tres tarjetas que se pueden colorear, como en Hoy.
    ancho_tarjeta = (ancho - 2 * 22) / 3
    for k, (tonal, arriba, grande) in enumerate([('melocoton', 'Clases', 'Filosofía'), ('menta', 'Media', '7,8'),
                                                ('lavanda', 'Exámenes', 'Física')]):
        t = TONALES_P[tonal]
        x = MARGEN + k * (ancho_tarjeta + 22)
        d.rounded_rectangle((x, y, x + ancho_tarjeta, y + 170), radius=34, fill=t['fondo'])
        d.text((x + 26, y + 30), arriba, font=fuente('Bold', 30), fill=t['texto'])
        d.text((x + 26, y + 76), grande, font=fuente('ExtraBold', 54), fill=t['texto'])
    return lienzo


def cuantas(n):
    lienzo = fondo(W, H, MENTA, segundo=LIMA)
    marca(lienzo, MARGEN, 56, tam=34)
    ImageDraw.Draw(lienzo).text((W - MARGEN, 82), f'{n}/{TOTAL}', font=fuente('Bold', 30), fill=TEXTO2, anchor='rm')
    lienzo.alpha_composite(etiqueta('calculate', 'Combinaciones', MENTA), (MARGEN, 150))
    y = 244
    y += texto_centrado(lienzo, '¿Cuántas *combinaciones*?', 76, y, MENTA)
    numero = texto(f'*{miles(TOTAL_COMBINACIONES)}*', 210, W, MENTA, centrado=True)
    lienzo.alpha_composite(numero, (0, y - 10))
    y += numero.height + 10
    piezas = [('12', 'acentos', LIMA), ('12', 'fondos', LAVANDA), ('10', 'tarjeta de clases', MELOCOTON),
              ('10', 'tarjeta de media', MENTA), ('10', 'tarjeta de exámenes', CIELO), ('3', 'dibujos de icono', ROSA)]
    caja_w, caja_h, hueco = 262, 196, 75
    x0 = (W - 3 * caja_w - 2 * hueco) / 2
    d = ImageDraw.Draw(lienzo)
    for i, (num, etq, color) in enumerate(piezas):
        f, c = divmod(i, 3)
        x, yy = x0 + c * (caja_w + hueco), y + f * (caja_h + 30)
        d.rounded_rectangle((x, yy, x + caja_w, yy + caja_h), radius=36, fill=SUPERFICIE2 + (240,))
        d.text((x + caja_w / 2, yy + 62), num, font=fuente('ExtraBold', 76), fill=color, anchor='mm')
        etq_img = texto(etq, 28, caja_w - 20, peso='Bold', color=TEXTO2, centrado=True)
        lienzo.alpha_composite(etq_img, (int(x + 10), int(yy + 106)))
        # El "×" entre las cajas (y al empezar la segunda fila, que sigue multiplicando).
        if c > 0 or f > 0:
            xm = x - hueco / 2 if c > 0 else x - hueco / 2 + 6
            if c == 0:
                xm = x0 - 34
            d.text((xm, yy + caja_h / 2), '×', font=fuente('ExtraBold', 60), fill=TEXTO2, anchor='mm')
    y += 2 * caja_h + 30 + 44
    texto_centrado(lienzo, 'Y todas pensadas para leerse bien de día y de noche.', 36, y, peso='SemiBold', color=TEXTO2)
    return lienzo


def captura_combinacion(i, comb, momento='noche'):
    return Image.open(CAPTURAS / f"{i + 1:02d}_{comb['acento']}_{comb['fondo']}_{momento}.png").convert('RGB')


def dia_y_noche(n):
    lienzo = fondo(W, H, AGUA)
    fin = cabecera(lienzo, 'contrast', 'Día y noche', AGUA, 'Cada una, *de día y de noche*',
                   'Glaux cambia de tema sola con tu horario, o la dejas siempre clara u oscura.', n, TOTAL, MARGEN)
    y = max(fin + 40, 560)
    i, comb = next((k, c) for k, c in enumerate(COMBINACIONES) if c['nombre'] == 'Océano')
    for k, (momento, nombre, fondo_chip, color_chip) in enumerate([('noche', 'De noche', SUPERFICIE2, TEXTO),
                                                                   ('dia', 'De día', AGUA, OSCURO)]):
        tel = movil(pantalla_de(captura_combinacion(i, comb, momento)), escala=0.6)
        x = 40 if k == 0 else W - 40 - tel.width
        lienzo.alpha_composite(tel, (x, y))
        c = chip(nombre, fondo_chip, 36, color=color_chip)
        lienzo.alpha_composite(c, (x + tel.width // 2 - c.width // 2, y - c.height // 2 + 20))
    return lienzo


def tarjeta_combinacion(i, comb, ancho=296):
    alto_cap = int((ancho - 24) * 300 / 272)
    alto = 12 + alto_cap + 12 + 56 + 14
    img = Image.new('RGBA', (ancho, alto), (0, 0, 0, 0))
    ImageDraw.Draw(img).rounded_rectangle((0, 0, ancho - 1, alto - 1), radius=32, fill=SUPERFICIE2 + (245,))
    cap = captura_combinacion(i, comb).crop((0, 440, 720, 1240)).resize((ancho - 24, alto_cap), Image.LANCZOS)
    mascara = Image.new('L', cap.size, 0)
    ImageDraw.Draw(mascara).rounded_rectangle((0, 0, cap.width - 1, cap.height - 1), radius=22, fill=255)
    img.paste(cap, (12, 12), mascara)
    ic = icono(comb['acento'], 'luna', 50)
    y = 12 + alto_cap + 14
    img.alpha_composite(ic, (16, y))
    nombre = texto(comb['nombre'], 32 if len(comb['nombre']) < 11 else 28, ancho - 84)
    img.alpha_composite(nombre, (78, y + 25 - nombre.height // 2 + 4))
    return img


def combinaciones(n, desde, hasta, titulo, sub):
    lienzo = fondo(W, H, ROSA, segundo=LIMA)
    fin = cabecera(lienzo, 'style', 'Combinaciones', ROSA, titulo, sub, n, TOTAL, MARGEN)
    y0 = max(fin + 30, 450)
    for k, i in enumerate(range(desde, hasta)):
        f, c = divmod(k, 3)
        t = tarjeta_combinacion(i, COMBINACIONES[i])
        lienzo.alpha_composite(t, (int(MARGEN + c * (t.width + 24)), int(y0 + f * (t.height + 22))))
    return lienzo


def final(n):
    lienzo = fondo(W, H, ROSA, segundo=LIMA)
    marca(lienzo, MARGEN, 56, tam=34)
    ImageDraw.Draw(lienzo).text((W - MARGEN, 82), f'{n}/{TOTAL}', font=fuente('Bold', 30), fill=TEXTO2, anchor='rm')
    lienzo.alpha_composite(etiqueta('style', 'Combinaciones 13 y 14', ROSA), (MARGEN, 150))
    y = 250
    tarjetas = [tarjeta_combinacion(i, COMBINACIONES[i]) for i in (12, 13)]
    x = (W - 2 * tarjetas[0].width - 24) // 2
    for t in tarjetas:
        lienzo.alpha_composite(t, (x, y))
        x += t.width + 24
    y += tarjetas[0].height + 50
    y += texto_centrado(lienzo, '¿Cuál es *la tuya*?', 88, y, ROSA)
    y += texto_centrado(lienzo, 'Cuéntamelo en comentarios', 42, y, peso='SemiBold', color=TEXTO2) + 30
    enlace = chip('Descárgala gratis · enlace en la bio', TEXTO, 38)
    lienzo.alpha_composite(enlace, ((W - enlace.width) // 2, int(y)))
    # Fila de lunas de todos los colores, de adorno.
    lado = 64
    paso = (W - 2 * MARGEN - lado) / 11
    for k, a in enumerate(ACENTOS):
        lienzo.alpha_composite(icono_con_borde(a, 'luna', lado, sombra=False), (int(MARGEN + k * paso) - 1, H - 130))
    return lienzo


NOMBRES_COMB = ', '.join(c['nombre'] for c in COMBINACIONES)
TEXTO_PUBLICACION = f"""Tu Glaux, a tu gusto 🎨 Desliza 👉

🌙 Un icono que cambia solo: luna de noche y sol de día (en Android)
⭐ 3 dibujos: luna y sol, estrella o planeta
🎨 12 colores para tu icono
✨ Y toda la app: 12 acentos, 12 fondos y 10 colores para cada tarjeta

En total, {miles(TOTAL_COMBINACIONES)} combinaciones 🤯 Y todas se leen bien de día y de noche.

¿No te quieres complicar? Elige una de nuestras 14 combinaciones: {NOMBRES_COMB}.

¿Cuál es la tuya? Cuéntamelo en comentarios 👇
Descárgala gratis con el enlace de la bio 📲

#estudiar #bachillerato #ebau #studygram #appsparaestudiar #aesthetic
"""


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    imagenes = [
        portada(), icono_que_cambia(2), dibujos(3), doce_colores(4), colores_app(5), cuantas(6), dia_y_noche(7),
        combinaciones(8, 0, 6, 'O elige *una de las nuestras*', '14 combinaciones listas para usar con un toque.'),
        combinaciones(9, 6, 12, 'Más *combinaciones*', 'Y luego cambias el color que tú quieras.'),
        final(10),
    ]
    for n, img in enumerate(imagenes, start=1):
        img.convert('RGB').save(SALIDA / f'colores-{n:02d}.png', optimize=True)
        print(f'colores-{n:02d}.png')
    (SALIDA / 'texto.txt').write_text(TEXTO_PUBLICACION, encoding='utf-8')


if __name__ == '__main__':
    main()
