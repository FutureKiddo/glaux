"""Carrusel de presentación de Glaux para Instagram (10 imágenes de 1080x1350).

Uso: <python con pillow y numpy> herramientas/redes/carrusel.py
Deja entregas/instagram/presentacion/presentacion-01.png ... -10.png y texto.txt (el pie de la publicación).
"""
from comun import (
    AGUA, CIELO, CORAL, LAVANDA, LIMA, MELOCOTON, MENTA, RAIZ, ROSA, TEXTO2, chip, fondo, icono_app, marca, movil,
    pantalla_de, pegatina, texto,
)
from comun import cabecera as cabecera_comun
from PIL import Image

import sys
sys.path.insert(0, str(RAIZ / 'herramientas' / 'video'))
from corto import portatil  # noqa: E402

W, H = 1080, 1350
SALIDA = RAIZ / 'entregas' / 'instagram' / 'presentacion'
MARGEN = 72

DIAPOSITIVAS = [
    dict(tipo='portada'),
    dict(icono='today', seccion='Hoy', acento=MELOCOTON, titulo='Tu día, *de un vistazo*',
         texto='La clase de ahora, lo que viene después, tu próximo examen y tus hábitos.', captura='04_hoy_dia'),
    dict(icono='event_note', seccion='Semana', acento=CIELO, titulo='Ni un examen *olvidado*',
         texto='Pega el mensaje del grupo de clase y los exámenes y deberes se apuntan solos. Con avisos.', captura='16_pegar'),
    dict(icono='auto_awesome', seccion='Estudiar', acento=LAVANDA, titulo='Estudia *con IA*',
         texto='Sube tus PDF y fotos: resumen, tarjetas de repaso y test sacados de tus apuntes. Gratis.',
         captura='88_estudiar_resumen'),
    dict(icono='school', seccion='Notas', acento=MENTA, titulo='Tu media,\n*sin calculadora*',
         texto='La media de cada evaluación, la nota que necesitas para tu objetivo y la calculadora de la EBAU.',
         captura='07_notas'),
    dict(icono='groups', seccion='Grupo', acento=AGUA, titulo='Estudia *con tus amigos*',
         texto='Un grupo para todo el curso: ranking de horas de la semana, calendario compartido, apuntes y chat.',
         captura='110_grupo_ranking'),
    dict(icono='timer', seccion='Concentración', acento=CORAL, titulo='Concéntrate\ny *sube de nivel*',
         texto='Pomodoro con sonidos, rachas de hábitos y medallas que se ganan solas.', captura='24_pomodoro'),
    dict(tipo='aparatos', icono='devices', seccion='Móvil y PC', acento=ROSA, titulo='En el móvil *y en el PC*',
         texto='Widgets en tu pantalla de inicio, y todo se pasa por wifi entre el móvil y el ordenador.'),
    dict(icono='lock', seccion='Privacidad', acento=LIMA, titulo='Tus datos, *en tu móvil*',
         texto='Sin cuenta y sin anuncios. Nada sale del móvil, salvo lo que compartas en un grupo.', captura='08_yo'),
    dict(tipo='final'),
]


def cabecera(lienzo, d, n):
    return cabecera_comun(lienzo, d['icono'], d['seccion'], d['acento'], d['titulo'], d['texto'], n, len(DIAPOSITIVAS), MARGEN)


def diapositiva_funcion(d, n):
    lienzo = fondo(W, H, d['acento'])
    fin_texto = cabecera(lienzo, d, n)
    tel = movil(pantalla_de(d['captura']), escala=0.84)
    y = max(fin_texto + 30, 640)
    lienzo.alpha_composite(tel, ((W - tel.width) // 2, y))
    pega = pegatina(d['icono'], d['acento'], 130)
    lienzo.alpha_composite(pega, ((W + tel.width) // 2 - 160, y - 20))
    return lienzo


def diapositiva_aparatos(d, n):
    lienzo = fondo(W, H, d['acento'])
    fin_texto = cabecera(lienzo, d, n)
    lap = portatil('95_pc_apuntes')
    lap = lap.resize((int(lap.width * 0.98), int(lap.height * 0.98)), Image.LANCZOS)
    y = max(fin_texto + 40, 660)
    lienzo.alpha_composite(lap, ((W - lap.width) // 2 - 40, y))
    tel = movil(pantalla_de('04_hoy_dia'), escala=0.5)
    lienzo.alpha_composite(tel, (W - tel.width - 30, y + 150))
    pega = pegatina('devices', d['acento'], 120)
    lienzo.alpha_composite(pega, (MARGEN - 10, y + 380))
    return lienzo


def portada():
    lienzo = fondo(W, H, LIMA)
    marca(lienzo, MARGEN, 56, tam=34)
    tit = texto('Todo tu curso\nen *una app*', 104, W - 2 * MARGEN, LIMA, centrado=True)
    lienzo.alpha_composite(tit, (MARGEN, 150))
    sub = texto('Horario, exámenes, apuntes, notas y Pomodoro. Gratis.', 40, W - 2 * MARGEN - 60,
                peso='SemiBold', color=TEXTO2, centrado=True, interlineado=1.3)
    lienzo.alpha_composite(sub, (MARGEN + 30, 150 + tit.height + 4))
    tel = movil(pantalla_de('04_hoy_dia'), escala=0.84)
    y = 150 + tit.height + sub.height + 40
    lienzo.alpha_composite(tel, ((W - tel.width) // 2, y))
    pega = pegatina('auto_awesome', LIMA, 130)
    lienzo.alpha_composite(pega, ((W + tel.width) // 2 - 160, y - 20))
    desliza = chip('Desliza', LIMA, 42, icono_final='arrow_forward')
    lienzo.alpha_composite(desliza, (W - desliza.width - MARGEN + 20, H - desliza.height - 60))
    return lienzo


def final():
    lienzo = fondo(W, H, LIMA, segundo=MELOCOTON)
    lado = 300
    lienzo.alpha_composite(icono_app(lado), ((W - lado) // 2, 150))
    nombre = texto('Glaux', 120, W, LIMA, centrado=True)
    lienzo.alpha_composite(nombre, (0, 480))
    lema = texto('Tu curso, *en una app*', 50, W, LIMA, peso='Bold', centrado=True)
    lienzo.alpha_composite(lema, (0, 640))
    chips = [chip('Gratis', LIMA, 42), chip('Sin anuncios', MELOCOTON, 42), chip('Sin cuenta', LAVANDA, 42)]
    ancho = sum(c.width for c in chips) + 20 * (len(chips) - 1)
    x = (W - ancho) // 2
    for c in chips:
        lienzo.alpha_composite(c, (x, 760))
        x += c.width + 20
    cta = texto('*Descárgala gratis*\ncon el enlace de la bio', 70, W - 2 * MARGEN, LIMA, centrado=True)
    lienzo.alpha_composite(cta, (MARGEN, 920))
    url = texto('futurekiddo.github.io/lucero-app', 36, W, peso='Bold', color=TEXTO2, centrado=True)
    lienzo.alpha_composite(url, (0, 1120))
    plataformas = texto('Android · Windows', 36, W, peso='Bold', color=TEXTO2, centrado=True)
    lienzo.alpha_composite(plataformas, (0, 1175))
    return lienzo


TEXTO_PUBLICACION = """Todo tu curso en una sola app 📚 Desliza 👉

Glaux es una app gratis para estudiantes:
📅 Tu día de un vistazo: la clase de ahora y lo siguiente
📝 Los exámenes se apuntan solos desde el grupo de clase
📚 Tus apuntes ordenados, y busca una palabra en todos tus PDF
🎓 Tu media y la nota que necesitas
⏱️ Pomodoro, rachas y medallas

Gratis, sin anuncios y sin cuenta 🌙
Descárgala con el enlace de la bio (Android y Windows).

#estudiar #bachillerato #ebau #studygram #organizacion #appsparaestudiar
"""


def main():
    SALIDA.mkdir(parents=True, exist_ok=True)
    for n, d in enumerate(DIAPOSITIVAS, start=1):
        tipo = d.get('tipo')
        img = portada() if tipo == 'portada' else final() if tipo == 'final' else (
            diapositiva_aparatos(d, n) if tipo == 'aparatos' else diapositiva_funcion(d, n))
        img.convert('RGB').save(SALIDA / f'presentacion-{n:02d}.png', optimize=True)
        print(f'presentacion-{n:02d}.png')
    (SALIDA / 'texto.txt').write_text(TEXTO_PUBLICACION, encoding='utf-8')


if __name__ == '__main__':
    main()
