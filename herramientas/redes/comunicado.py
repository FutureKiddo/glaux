"""Comunicado "¿Glaux para iPhone?": por qué todavía no, cómo ayudar y dónde ya está.

Uso: <python con pillow y numpy> herramientas/redes/comunicado.py
Deja en entregas/instagram/comunicado/: comunicado-01.png ... -04.png (carrusel 1080x1350),
comunicado-historia.png (1080x1920) y texto.txt (el pie de la publicación).
"""
from PIL import Image, ImageDraw

from comun import (
    CORAL, FONDO, LAVANDA, LIMA, MELOCOTON, MENTA, OSCURO, RAIZ, SUPERFICIE2, TEXTO, TEXTO2, cabecera, chip,
    codigo_icono, fondo, fuente, fuente_iconos, icono_app, marca, movil, pegatina, texto,
)

W, H = 1080, 1350
MARGEN = 72
TOTAL = 4
SALIDA = RAIZ / 'entregas' / 'instagram' / 'comunicado'
def simbolo(nombre):
    return chr(codigo_icono(nombre))


def tarjeta(icono, texto_, acento, ancho, tam=38):
    cuerpo = texto(texto_, tam, ancho - 160, peso='SemiBold', interlineado=1.3)
    alto = max(130, cuerpo.height + 56)
    img = Image.new('RGBA', (ancho, alto), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, ancho - 1, alto - 1), radius=38, fill=SUPERFICIE2 + (235,))
    d.ellipse((28, alto / 2 - 40, 108, alto / 2 + 40), fill=acento + (255,))
    d.text((68, alto / 2), simbolo(icono), font=fuente_iconos(48), fill=OSCURO, anchor='mm')
    img.alpha_composite(cuerpo, (136, (alto - cuerpo.height) // 2 + 6))
    return img


def tarjetas(lienzo, lista, y, acento_por_defecto, hueco=26):
    """Las tarjetas una debajo de otra, centradas en el hueco que queda hasta abajo."""
    hechas = [tarjeta(icono, texto_, acento or acento_por_defecto, W - 2 * MARGEN, tam=40) for icono, texto_, acento in lista]
    total = sum(t.height for t in hechas) + hueco * (len(hechas) - 1)
    y += max(0, (H - 70 - y - total) / 2)
    for t in hechas:
        lienzo.alpha_composite(t, (MARGEN, int(y)))
        y += t.height + hueco
    return y


def pantalla_proximamente(ancho=640, alto=1386):
    """La pantalla del móvil de la portada: el icono y "Próximamente"."""
    img = Image.new('RGBA', (ancho, alto), FONDO + (255,))
    from comun import brillo
    img.alpha_composite(brillo(LIMA, 900, 0.25), ((ancho - 900) // 2, 20))
    lado = 230
    img.alpha_composite(icono_app(lado), ((ancho - lado) // 2, 250))
    t = texto('Glaux', 76, ancho, LIMA, centrado=True)
    img.alpha_composite(t, (0, 510))
    c = chip('Próximamente', LIMA, 40)
    img.alpha_composite(c, ((ancho - c.width) // 2, 650))
    return img.convert('RGB')


def portada():
    lienzo = fondo(W, H, LIMA, segundo=LAVANDA)
    marca(lienzo, MARGEN, 56, tam=34)
    tit = texto('¿Glaux\n*para iPhone*?', 104, W - 2 * MARGEN, LIMA, centrado=True)
    lienzo.alpha_composite(tit, (MARGEN, 150))
    y = 150 + tit.height
    sub = texto('Me lo habéis preguntado mucho. Os lo cuento.', 42, W - 2 * MARGEN, peso='SemiBold', color=TEXTO2,
                centrado=True)
    lienzo.alpha_composite(sub, (MARGEN, y))
    y += sub.height + 40
    tel = movil(pantalla_proximamente(), escala=0.78)
    lienzo.alpha_composite(tel, ((W - tel.width) // 2, y))
    pega = pegatina('phone_iphone', LIMA, 130)
    lienzo.alpha_composite(pega, ((W + tel.width) // 2 - 170, y - 20))
    desliza = chip('Desliza', TEXTO, 42, icono_final='arrow_forward')
    lienzo.alpha_composite(desliza, (W - desliza.width - MARGEN + 20, H - desliza.height - 60))
    return lienzo


def por_que(n):
    lienzo = fondo(W, H, CORAL)
    fin = cabecera(lienzo, 'hourglass_top', 'Por qué todavía no', CORAL, 'Apple *no lo pone fácil*',
                   'Glaux ya funciona en iPhone, pero instalarla es otra historia:', n, TOTAL, MARGEN)
    tarjetas(lienzo, [
        ('lock', 'En iPhone solo se pueden instalar apps de la App Store o de sus pruebas (TestFlight).', CORAL),
        ('volunteer_activism', 'Para publicar ahí, Apple cobra 99 € al año. Glaux es gratis y sin anuncios: no gano nada con ella.', MELOCOTON),
        ('update', 'Hay trucos para instalarla, pero caduca cada 7 días y hace falta un ordenador. No quiero eso para vosotros.', LAVANDA),
    ], max(fin + 40, 520), CORAL)
    return lienzo


def ayuda(n):
    lienzo = fondo(W, H, LIMA)
    fin = cabecera(lienzo, 'campaign', 'Cómo ayudarme', LIMA, 'Cuantos más seamos, *antes llegará*',
                   'Cuando la comunidad crezca, daré el paso y Glaux llegará al iPhone.', n, TOTAL, MARGEN)
    tarjetas(lienzo, [
        ('person_add', 'Sígueme para no perdértelo', LIMA),
        ('share', 'Comparte el perfil con tu clase', MELOCOTON),
        ('group_add', '¿Amigos con Android? Pásales la app', LAVANDA),
        ('notifications_active', 'Activa las notificaciones del perfil: te enterarás de los primeros', MENTA),
    ], max(fin + 36, 520), LIMA, hueco=20)
    return lienzo


def plataformas(n):
    lienzo = fondo(W, H, MENTA, segundo=LIMA)
    fin = cabecera(lienzo, 'check_circle', 'Mientras tanto', MENTA, 'Ya puedes *usarla*',
                   'Gratis, sin anuncios y sin cuenta, con el enlace de la bio.', n, TOTAL, MARGEN)
    alto_t, hueco = 320, 24
    enlace = chip('Enlace en la bio', TEXTO, 40)
    total = 2 * alto_t + hueco + 50 + enlace.height
    y = max(fin + 40, 500)
    y += max(0, (H - 70 - y - total) // 2)
    ancho = (W - 2 * MARGEN - 24) // 2
    d = ImageDraw.Draw(lienzo)
    for k, (icono, nombre, estado, color) in enumerate([
        ('android', 'Android', 'Disponible', LIMA), ('desktop_windows', 'Windows', 'Disponible', LIMA),
        ('phone_iphone', 'iPhone', 'Próximamente', MELOCOTON), ('laptop_mac', 'Mac', 'Próximamente', MELOCOTON),
    ]):
        f, c = divmod(k, 2)
        x, yy = MARGEN + c * (ancho + 24), y + f * (alto_t + hueco)
        d.rounded_rectangle((x, yy, x + ancho, yy + alto_t), radius=44, fill=SUPERFICIE2 + (240,))
        d.text((x + ancho / 2, yy + 90), simbolo(icono), font=fuente_iconos(104), fill=color, anchor='mm')
        d.text((x + ancho / 2, yy + 182), nombre, font=fuente('ExtraBold', 50), fill=TEXTO, anchor='mm')
        e = chip(estado, color, 34)
        lienzo.alpha_composite(e, (int(x + (ancho - e.width) / 2), int(yy + 226)))
    lienzo.alpha_composite(enlace, ((W - enlace.width) // 2, int(y + 2 * alto_t + hueco + 50)))
    return lienzo


def historia():
    """Para las historias (1080x1920): deja libre el centro de abajo para la pegatina de mención o enlace."""
    lienzo = fondo(W, 1920, LIMA, segundo=LAVANDA)
    lado = 260
    lienzo.alpha_composite(icono_app(lado), ((W - lado) // 2, 330))
    tit = texto('Glaux\n*para iPhone*', 110, W - 2 * MARGEN, LIMA, centrado=True)
    lienzo.alpha_composite(tit, (MARGEN, 640))
    c = chip('Próximamente', LIMA, 50)
    lienzo.alpha_composite(c, ((W - c.width) // 2, 640 + tit.height + 10))
    sub = texto('Ayúdame a llegar antes:\n*comparte el perfil* con tu clase', 50, W - 2 * MARGEN, LIMA, peso='Bold',
                color=TEXTO, centrado=True)
    lienzo.alpha_composite(sub, (MARGEN, 1080))
    return lienzo


TEXTO_PUBLICACION = """¿Glaux para iPhone? 🍏 Me lo habéis preguntado un montón, así que os lo cuento 👇

Glaux ya funciona en iPhone, pero Apple no deja instalar apps fuera de la App Store. Para publicarla ahí hay que pagar 99 € al año, y Glaux es gratis y sin anuncios: no gano nada con ella.

Hay trucos para instalarla, pero caduca cada 7 días y necesitas un ordenador. No quiero eso para vosotros 🙅

Por eso os necesito: cuantos más seamos, antes daré el paso y llegará al iPhone 🚀
✅ Sígueme para no perdértelo
📲 Comparte el perfil con tu clase
👥 ¿Amigos con Android? Pásales la app

Mientras tanto, ya la tienes gratis para Android y Windows (enlace en la bio) 💛

#estudiar #bachillerato #ebau #studygram #iphone
"""


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    for n, img in enumerate([portada(), por_que(2), ayuda(3), plataformas(4)], start=1):
        img.convert('RGB').save(SALIDA / f'comunicado-{n:02d}.png', optimize=True)
        print(f'comunicado-{n:02d}.png')
    historia().convert('RGB').save(SALIDA / 'comunicado-historia.png', optimize=True)
    (SALIDA / 'texto.txt').write_text(TEXTO_PUBLICACION, encoding='utf-8')


if __name__ == '__main__':
    main()
