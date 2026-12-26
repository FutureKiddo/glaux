"""Tutorial en fotos: cómo instalar Glaux en Android (carrusel de Instagram, 10 imágenes de 1080x1350).

Uso: <python con pillow y numpy> herramientas/redes/tutorial_fotos.py
Deja entregas/instagram/tutorial/tutorial-01.png ... -10.png y texto.txt (el pie de la publicación).
"""
from PIL import Image, ImageDraw

import android as A
from comun import (
    AGUA, CIELO, CORAL, LAVANDA, LIMA, MELOCOTON, MENTA, OSCURO, RAIZ, ROSA, SUPERFICIE2, TEXTO, TEXTO2, cabecera,
    chip, codigo_icono, etiqueta, fondo, fuente, fuente_iconos, marca, movil, pegatina, texto,
)

W, H = 1080, 1350
SALIDA = RAIZ / 'entregas' / 'instagram' / 'tutorial'
MARGEN = 72
BORDE = 60 + 16  # del borde de la imagen del móvil al de la pantalla (sombra + bisel)


def con_marca(pantalla, boton):
    img, cajas = pantalla
    return A.marcar(img, cajas[boton]) if boton else img, cajas.get(boton)


def un_movil(lienzo, pantalla, caja, arriba, escala=0.9):
    """El móvil centrado; si el botón quedaría muy abajo, sube y se esconde por arriba con un degradado."""
    tel = movil(pantalla, escala)
    objetivo = (caja[3] + A.dp(70)) if caja else 0  # el botón y la mano de debajo
    top = min(arriba, H - 70 - (BORDE + objetivo) * escala) if caja else arriba
    x = (W - tel.width) // 2
    if top >= arriba:
        lienzo.alpha_composite(tel, (x, int(top)))
        return
    fundido = 70
    corte = int(arriba - top) - fundido
    tel = tel.crop((0, corte, tel.width, tel.height))
    alfa = tel.getchannel('A')
    rampa = Image.linear_gradient('L').resize((tel.width, fundido))
    alfa.paste(Image.composite(alfa.crop((0, 0, tel.width, fundido)), Image.new('L', (tel.width, fundido), 0), rampa), (0, 0))
    tel.putalpha(alfa)
    lienzo.alpha_composite(tel, (x, arriba - fundido))


def numero(n, acento, lado=86):
    img = Image.new('RGBA', (lado + 16, lado + 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.ellipse((8, 8, 8 + lado, 8 + lado), fill=acento + (255,), outline=OSCURO + (255,), width=6)
    d.text((8 + lado / 2, 8 + lado / 2 + 2), str(n), font=fuente('ExtraBold', int(lado * 0.55)), fill=OSCURO, anchor='mm')
    return img


def dos_moviles(lienzo, pantallas, arriba, acento, escala=0.6):
    """Dos pantallas seguidas (primero esto y luego esto), numeradas."""
    for k, pantalla in enumerate(pantallas):
        tel = movil(pantalla, escala)
        x = 40 if k == 0 else W - 40 - tel.width
        y = arriba + (0 if k == 0 else 30)
        lienzo.alpha_composite(tel, (x, y))
        lienzo.alpha_composite(numero(k + 1, acento), (x + int(BORDE * escala) - 56, y + int(BORDE * escala) - 52))


PASOS = [
    dict(icono='link', seccion='Paso 1', acento=CIELO, titulo='Toca *Descargar para Android*',
         sub='Abre el enlace de la bio en el navegador: futurekiddo.github.io/lucero-app',
         pantallas=[(A.navegador(), 'android')]),
    dict(icono='download', seccion='Paso 2', acento=MELOCOTON, titulo='Si te avisa, *descárgala igual*',
         sub='Toca «Descargar de todos modos». Chrome avisa con todas las apps que no vienen de Play Store.',
         pantallas=[(A.aviso_descarga(), 'igual')]),
    dict(icono='check_circle', seccion='Paso 3', acento=MENTA, titulo='Cuando acabe, toca *Abrir*',
         sub='Si se te pasa, está en las notificaciones o en Mis archivos › Descargas.',
         pantallas=[(A.descargado(), 'abrir')]),
    dict(icono='settings', seccion='Paso 4 · solo la primera vez', acento=LAVANDA, titulo='Dale *permiso* a Chrome',
         sub='Toca Ajustes, activa «Permitir desde esta fuente» y vuelve atrás.',
         pantallas=[(A.permiso(), 'ajustes'), (A.ajustes(1.0), 'permitir')]),
    dict(icono='install_mobile', seccion='Paso 5', acento=AGUA, titulo='Toca *Instalar*',
         sub='En unos segundos la tienes en tu móvil.', pantallas=[(A.instalador(), 'instalar')]),
    dict(icono='shield', seccion='Si te sale', acento=CORAL, titulo='¿Sale *Play Protect*?',
         sub='Es porque la app no está en Play Store. Toca Más detalles › Instalar de todos modos.',
         pantallas=[(A.play_protect(False), 'detalles'), (A.play_protect(True), 'igual')]),
    dict(icono='rocket_launch', seccion='¡Listo!', acento=LIMA, titulo='¡Ya la *tienes*!',
         sub='Toca Abrir y organiza tu curso en un minuto.', pantallas=[(A.instalada(), 'abrir'), (A.bienvenida(), None)]),
    dict(icono='update', seccion='Para actualizar', acento=ROSA, titulo='Para *actualizar*',
         sub='Descárgala otra vez y toca Actualizar: se instala encima y no pierdes nada.',
         pantallas=[(A.instalador(actualizar=True), 'instalar')]),
]
TOTAL = len(PASOS) + 2


def diapositiva_paso(d, n):
    lienzo = fondo(W, H, d['acento'])
    fin = cabecera(lienzo, d['icono'], d['seccion'], d['acento'], d['titulo'], d['sub'], n, TOTAL, MARGEN)
    arriba = max(fin + 36, 560)
    marcadas = [con_marca(p, b) for p, b in d['pantallas']]
    if len(marcadas) == 1:
        img, caja = marcadas[0]
        un_movil(lienzo, img, caja, arriba)
    else:
        dos_moviles(lienzo, [img for img, _ in marcadas], arriba, d['acento'])
    return lienzo


def portada():
    lienzo = fondo(W, H, LIMA, segundo=CIELO)
    marca(lienzo, MARGEN, 56, tam=34)
    tit = texto('Cómo instalar\n*Glaux* en Android', 98, W - 2 * MARGEN, LIMA, centrado=True)
    lienzo.alpha_composite(tit, (MARGEN, 150))
    y = 150 + tit.height
    sub = texto('Paso a paso, en 1 minuto', 42, W - 2 * MARGEN, peso='SemiBold', color=TEXTO2, centrado=True)
    lienzo.alpha_composite(sub, (MARGEN, y))
    y += sub.height + 40
    tel = movil(A.navegador()[0], escala=0.84)
    lienzo.alpha_composite(tel, ((W - tel.width) // 2, y))
    pega = pegatina('android', LIMA, 130)
    lienzo.alpha_composite(pega, ((W + tel.width) // 2 - 160, y - 20))
    desliza = chip('Desliza', TEXTO, 42, icono_final='arrow_forward')
    lienzo.alpha_composite(desliza, (W - desliza.width - MARGEN + 20, H - desliza.height - 60))
    return lienzo


def consejo(icono, texto_, acento, ancho):
    """Una tarjeta con icono y texto."""
    cuerpo = texto(texto_, 38, ancho - 150, peso='SemiBold', color=TEXTO, interlineado=1.3)
    alto = max(120, cuerpo.height + 50)
    img = Image.new('RGBA', (ancho, alto), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rounded_rectangle((0, 0, ancho - 1, alto - 1), radius=36, fill=SUPERFICIE2 + (235,))
    d.ellipse((28, alto / 2 - 38, 104, alto / 2 + 38), fill=acento + (255,))
    d.text((66, alto / 2), chr(codigo_icono(icono)), font=fuente_iconos(46), fill=OSCURO, anchor='mm')
    img.alpha_composite(cuerpo, (130, (alto - cuerpo.height) // 2 + 6))
    return img


def final(n):
    lienzo = fondo(W, H, LIMA, segundo=MELOCOTON)
    marca(lienzo, MARGEN, 56, tam=34)
    lienzo.alpha_composite(etiqueta('lightbulb', 'Consejos', LIMA), (MARGEN, 150))
    tit = texto('¿Algo *no va*?', 82, W - 2 * MARGEN, LIMA)
    lienzo.alpha_composite(tit, (MARGEN, 244))
    y = 244 + tit.height + 20
    for icono, texto_, acento in [
        ('android', 'Las pantallas cambian un poco según la marca (Samsung, Xiaomi…), pero los pasos son los mismos.', CIELO),
        ('download', '¿No se instala? En la web tienes la versión para todos los móviles.', MELOCOTON),
        ('forum', '¿Dudas? Escríbenos por mensaje y te ayudamos.', LAVANDA),
    ]:
        tarjeta = consejo(icono, texto_, acento, W - 2 * MARGEN)
        lienzo.alpha_composite(tarjeta, (MARGEN, y))
        y += tarjeta.height + 22
    y += 40
    cta = texto('*Guárdalo* y compártelo\ncon tu clase', 62, W - 2 * MARGEN, LIMA, centrado=True)
    lienzo.alpha_composite(cta, (MARGEN, y))
    enlace = chip('Enlace en la bio', TEXTO, 40)
    lienzo.alpha_composite(enlace, ((W - enlace.width) // 2, y + cta.height + 24))
    ImageDraw.Draw(lienzo).text((W - MARGEN, 56 + 26), f'{n}/{TOTAL}', font=fuente('Bold', 30), fill=TEXTO2, anchor='rm')
    return lienzo


TEXTO_PUBLICACION = """Cómo instalar Glaux en Android, paso a paso 📲 Guárdalo para cuando la instales 🔖

1️⃣ Abre el enlace de la bio y toca «Descargar para Android»
2️⃣ Si Chrome avisa, toca «Descargar de todos modos»
3️⃣ Cuando acabe, toca «Abrir»
4️⃣ Solo la primera vez: Ajustes › «Permitir desde esta fuente» y vuelve atrás
5️⃣ Toca «Instalar»
🛡️ Si sale Play Protect: «Más detalles» › «Instalar de todos modos» (sale porque no está en Play Store)

Para actualizar, haz lo mismo: se instala encima y no pierdes nada ✨
¿Dudas? Escríbenos por mensaje 💬

#estudiar #bachillerato #ebau #studygram #appsparaestudiar #android
"""


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    imagenes = [portada()] + [diapositiva_paso(d, n) for n, d in enumerate(PASOS, start=2)] + [final(TOTAL)]
    for n, img in enumerate(imagenes, start=1):
        img.convert('RGB').save(SALIDA / f'tutorial-{n:02d}.png', optimize=True)
        print(f'tutorial-{n:02d}.png')
    (SALIDA / 'texto.txt').write_text(TEXTO_PUBLICACION, encoding='utf-8')


if __name__ == '__main__':
    main()
