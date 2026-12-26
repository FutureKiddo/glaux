"""Vídeos tutoriales de Glaux por dentro (9:16, ~45 s cada uno, para Reels, TikTok y Shorts).

Uso:  <python con numpy, pillow y edge_tts> herramientas/redes/tutoriales.py grupos        → un vídeo
      <python ...> herramientas/redes/tutoriales.py todos                                → todos
      <python ...> herramientas/redes/tutoriales.py grupos --fotos 2,10.5                → esos segundos, en PNG

Las pantallas son capturas reales de la app que graba test_redes/tutoriales_test.dart (antes:
flutter test test_redes/tutoriales_test.dart --update-goldens). La pantalla de inicio y el chat del
grupo de clase están dibujados en android.py. Lo monta motor.py.
Deja entregas/tutoriales/Glaux-tutorial-<nombre>.mp4, su portada (.jpg) y sus textos (.txt).
"""
import sys

import android as A
from comun import AGUA, CIELO, CORAL, LAVANDA, LIMA, MELOCOTON, MENTA, RAIZ, ROSA
from motor import app, pantalla_fija, render

SALIDA = RAIZ / 'entregas' / 'tutoriales'


def inicio(acento, modo, **opciones):
    return dict(pantalla=pantalla_fija(A.inicio, acento, modo), **opciones)


def chat(fase, **opciones):
    return dict(pantalla=pantalla_fija(A.chat_clase, fase), **opciones)


K, T, P = 'colores', 'tareas', 'apuntes'
HO, N, PO, S = 'horario', 'notas', 'pomodoro', 'sinc'

VIDEOS = {
    'colores': dict(
        titulo='Personaliza Glaux',
        escenas=[
            dict(id='gancho', acento=ROSA, titulo='Tu Glaux,\n*a tu gusto*',
                 texto='¿Sabías que puedes cambiar los colores de Glaux, y hasta su icono? Mira.',
                 pasos=[inicio('lima', 'luna')]),
            dict(id='ajustes', acento=LIMA, pastilla='Paso 1', titulo='Entra en *Colores*',
                 texto='Abre Glaux, toca la rueda de Ajustes, y entra en Colores.',
                 pasos=[inicio('lima', 'luna', toque='lucero', en='Abre'), app(K, 'ajustes', en='rueda'),
                        app(K, 'colores', en='Colores'), app(K, 'colores_ver')]),
            dict(id='combinacion', acento=ROSA, pastilla='Paso 2', titulo='Elige una *combinación*',
                 texto='Elige una de las catorce combinaciones, por ejemplo, Sakura. Y mira cómo cambia todo.',
                 pasos=[app(K, 'sakura', en='Sakura'), app(K, 'sakura_ver')]),
            dict(id='acento', acento=CIELO, pastilla='Paso 3', titulo='O cambia *cada color*',
                 texto='O cambia cada color por separado: el acento, el fondo, y las tarjetas.',
                 pasos=[app(K, 'acento_cielo', en='acento'), app(K, 'cielo_ver')]),
            dict(id='icono', acento=LAVANDA, pastilla='Paso 4', titulo='Elige tu *icono*',
                 texto='Y en Tema y horario, elige el dibujo del icono: luna, estrella, o planeta.',
                 pasos=[app(K, 'tema', en='Tema'), app(K, 'planeta', en='planeta'), app(K, 'planeta_ver')]),
            dict(id='resultado', acento=CIELO, titulo='Tu icono, *en tu color*',
                 texto='Al salir de la app, el icono se pone en tu color. Y de día, cambia solo a su versión clara.',
                 pasos=[inicio('lima', 'luna', en='icono'), inicio('cielo', 'planeta_noche', en='día'),
                        inicio('cielo', 'planeta_dia')]),
            dict(id='cierre', tipo='cierre', acento=ROSA, titulo='Glaux',
                 texto='Hazla tuya. Tienes Glaux gratis en el enlace del perfil.'),
        ],
        descripcion='Cambia los colores de Glaux y hasta su icono 🎨 14 combinaciones listas o crea la tuya '
                    '(el icono que cambia es de Android)',
        hashtags='#estudiar #studytok #aesthetic #bachillerato #personalizacion',
    ),
    'tareas': dict(
        titulo='Importar tareas del grupo de clase',
        escenas=[
            dict(id='gancho', acento=CIELO, titulo='Ni un examen\n*olvidado*',
                 texto='¿Tu grupo de clase manda mil recordatorios? Pásalos a Glaux en segundos.',
                 pasos=[chat(0)]),
            dict(id='copiar', acento=MELOCOTON, pastilla='Paso 1', titulo='*Copia* el mensaje',
                 texto='Mantén pulsado el mensaje, y toca Copiar.',
                 pasos=[chat(0, toque='mensaje', en='Mantén'), chat(1, toque='copiar', en='Copiar'), chat(2)]),
            dict(id='pegar', acento=LIMA, pastilla='Paso 2', titulo='*Pégalo* en Glaux',
                 texto='En Glaux, ve a Semana, Tareas, y toca Pegar recordatorios. Luego, Pegar.',
                 pasos=[app(T, 'tareas', en='Tareas'), app(T, 'pegar_recordatorios', en='Pegar'), app(T, 'pegar', en='Pegar')]),
            dict(id='detecta', acento=MENTA, pastilla='Paso 3', titulo='Glaux lo *entiende*',
                 texto='Glaux encuentra los exámenes, los trabajos y sus fechas. Revísalo, y toca Añadir.',
                 pasos=[app(T, 'detectado', en='Revísalo'), app(T, 'anadir', en='Añadir'), app(T, 'tareas_nuevas')]),
            dict(id='listo', acento=LAVANDA, titulo='¡Y ya *están*!',
                 texto='Y ya las tienes en tus tareas, con avisos antes de cada examen.',
                 pasos=[app(T, 'tareas_nuevas')]),
            dict(id='truco', acento=CORAL, pastilla='Truco', titulo='Aún *más rápido*',
                 texto='Truco: en el mensaje, toca Compartir, y elige Glaux. Se abre ya con el texto.',
                 pasos=[chat(1, toque='compartir', en='Compartir'), app(T, 'detectado')]),
            dict(id='cierre', tipo='cierre', acento=CIELO, titulo='Glaux',
                 texto='Prueba Glaux gratis. Tienes el enlace en el perfil.'),
        ],
        descripcion='Pasa los recordatorios del grupo de clase a Glaux en segundos 📝 Exámenes y deberes que '
                    'se apuntan solos, con avisos',
        hashtags='#estudiar #studytok #bachillerato #ebau #organizacion',
    ),
    'apuntes': dict(
        titulo='Tus apuntes, ordenados',
        escenas=[
            dict(id='gancho', acento=LAVANDA, titulo='Tus apuntes,\n*en un sitio*',
                 texto='¿Tienes los apuntes en mil sitios? Así los ordenas en Glaux.',
                 pasos=[app(P, 'apuntes')]),
            dict(id='subir', acento=LIMA, pastilla='Paso 1', titulo='Sube *tus apuntes*',
                 texto='En Apuntes, entra en una asignatura, toca Añadir, y elige tus PDF o fotos. O haz una foto ahí mismo.',
                 pasos=[app(P, 'fisica', en='asignatura'), app(P, 'anadir', en='Añadir'), app(P, 'anadir_ver')]),
            dict(id='opciones', acento=MENTA, pastilla='Paso 2', titulo='*Ordénalos* a tu manera',
                 texto='En las opciones de un archivo lo abres, le cambias el nombre, o lo compartes con un compañero.',
                 pasos=[app(P, 'opciones', en='opciones'), app(P, 'opciones_ver')]),
            dict(id='cierre', tipo='cierre', acento=LAVANDA, titulo='Glaux',
                 texto='Tus apuntes, siempre a mano. Descarga Glaux con el enlace del perfil.'),
        ],
        descripcion='Sube tus apuntes a Glaux y tenlos ordenados por asignatura 📚 PDF y fotos, y búscalos por una palabra',
        hashtags='#estudiar #studytok #apuntes #bachillerato',
    ),
    'horario': dict(
        titulo='Tu horario con una foto',
        escenas=[
            dict(id='gancho', acento=MELOCOTON, titulo='Tu horario,\n*con una foto*',
                 texto='¿Te da pereza apuntar el horario a mano? Hazle una foto, y Glaux lo apunta solo.',
                 pasos=[app(HO, 'semana')]),
            dict(id='abrir', acento=LIMA, pastilla='Paso 1', titulo='Abre *Horario desde una foto*',
                 texto='En Semana, toca los tres puntos, y luego Horario desde una foto.',
                 pasos=[app(HO, 'mas', en='puntos'), app(HO, 'desde_foto', en='Horario')]),
            dict(id='foto', acento=MELOCOTON, pastilla='Paso 2', titulo='*Hazle una foto*',
                 texto='Haz la foto, o elígela de la galería. Que se vea recta, y con buena luz.',
                 pasos=[app(HO, 'galeria', en='galería'), app(HO, 'revisar')]),
            dict(id='revisar', acento=MENTA, pastilla='Paso 3', titulo='*Revisa* lo que ha leído',
                 texto='Glaux te enseña lo que ha leído. Si algo no lo tiene claro, tócalo, y escribe cuál es.',
                 pasos=[app(HO, 'aclarar', en='tócalo'), app(HO, 'nombre', en='escribe'), app(HO, 'usar', en='cuál')]),
            dict(id='poner', acento=LAVANDA, pastilla='Paso 4', titulo='¡Ya *lo tienes*!',
                 texto='Toca Poner este horario, confirma, y ya lo tienes en Semana y en Hoy.',
                 pasos=[app(HO, 'poner', en='Poner'), app(HO, 'cambiar', en='confirma'), app(HO, 'nueva_semana')]),
            dict(id='cierre', tipo='cierre', acento=MELOCOTON, titulo='Glaux',
                 texto='Tu horario en segundos. Descarga Glaux con el enlace del perfil.'),
        ],
        descripcion='Hazle una foto a tu horario y Glaux lo apunta solo 📸 Sin escribir clase por clase',
        hashtags='#estudiar #studytok #bachillerato #horario #organizacion',
    ),
    'notas': dict(
        titulo='Tu media y la EBAU',
        escenas=[
            dict(id='gancho', acento=MENTA, titulo='Tu media,\n*sin calculadora*',
                 texto='¿Cuánto necesitas sacar para llegar a tu objetivo? Glaux te lo calcula.',
                 pasos=[app(N, 'notas')]),
            dict(id='asignatura', acento=CIELO, pastilla='Paso 1', titulo='Toca *una asignatura*',
                 texto='En Notas, toca una asignatura, y ves su media, cómo va, y qué pasa si sacas un siete.',
                 pasos=[app(N, 'fisica', en='asignatura'), app(N, 'fisica_ver')]),
            dict(id='nueva', acento=LIMA, pastilla='Paso 2', titulo='Apunta *tus notas*',
                 texto='Para apuntar una nota, toca más, y pon lo que has sacado y cuánto cuenta.',
                 pasos=[app(N, 'nueva', en='más'), app(N, 'nueva_ver')]),
            dict(id='ebau', acento=LAVANDA, pastilla='Paso 3', titulo='Calcula *tu EBAU*',
                 texto='Y con la calculadora de la EBAU, ves tu nota de acceso, y cuánto te falta para la carrera que quieres.',
                 pasos=[app(N, 'ebau', en='calculadora'), app(N, 'ebau_ver', en='falta'), app(N, 'carreras')]),
            dict(id='cierre', tipo='cierre', acento=MENTA, titulo='Glaux',
                 texto='Tu media, sin calculadora. Descarga Glaux con el enlace del perfil.'),
        ],
        descripcion='Tu media de cada evaluación, la nota que necesitas y la calculadora de la EBAU en Glaux 🎓',
        hashtags='#estudiar #studytok #ebau #bachillerato #notas',
    ),
    'pomodoro': dict(
        titulo='Pomodoro, progreso y medallas',
        escenas=[
            dict(id='gancho', acento=CORAL, titulo='Concéntrate y\n*sube de nivel*',
                 texto='¿Te cuesta concentrarte? Prueba el Pomodoro de Glaux.',
                 pasos=[app(PO, 'pomodoro', en='Pomodoro')]),
            dict(id='empezar', acento=LIMA, pastilla='Paso 1', titulo='Elige y *empieza*',
                 texto='Elige qué vas a estudiar, y dale a empezar. Puedes salir de la app: la cuenta atrás sigue, y te avisa al terminar.',
                 pasos=[app(PO, 'elegir', en='Elige'), app(PO, 'fisica', en='estudiar'), app(PO, 'empezar', en='empezar'),
                        app(PO, 'contando')]),
            dict(id='progreso', acento=MENTA, pastilla='Paso 2', titulo='Mira *tu progreso*',
                 texto='En Tú, entra en Tu progreso: tus horas de la semana, tus rachas, y tus meses de estudio.',
                 pasos=[app(PO, 'progreso', en='progreso'), app(PO, 'progreso_ver')]),
            dict(id='medallas', acento=MELOCOTON, titulo='Gana *medallas*',
                 texto='Y al estudiar, mantener rachas y repasar, ganas medallas solas.',
                 pasos=[app(PO, 'medallas', en='ganas'), app(PO, 'abrir_logros', en='medallas'), app(PO, 'logros')]),
            dict(id='cierre', tipo='cierre', acento=CORAL, titulo='Glaux',
                 texto='Concéntrate con Glaux. Gratis, con el enlace del perfil.'),
        ],
        descripcion='Pomodoro con tus asignaturas, tu progreso de estudio y medallas que se ganan solas ⏱️',
        hashtags='#estudiar #studytok #pomodoro #productividad #bachillerato',
    ),
    'sinc': dict(
        titulo='Glaux en el móvil y en el PC',
        escenas=[
            dict(id='gancho', tipo='portatil', captura='77_tablet_hoy', acento=AGUA, titulo='En el móvil\n*y en el PC*',
                 texto='¿Estudias también en el ordenador? Glaux se pasa todo entre tus aparatos, por wifi.'),
            dict(id='abrir', acento=LIMA, pastilla='Paso 1', titulo='Entra en *Sincronizar*',
                 texto='En Ajustes, toca Sincronizar aparatos.',
                 pasos=[app(S, 'ajustes', en='Ajustes'), app(S, 'sinc', en='Sincronizar'), app(S, 'sinc_ver')]),
            dict(id='codigo', acento=CIELO, pastilla='Paso 2', titulo='Enseña *tu código*',
                 texto='Toca Enseñar mi código, y escanéalo desde el otro aparato. Tienen que estar en la misma wifi.',
                 pasos=[app(S, 'ensenar', en='Enseñar'), app(S, 'codigo')]),
            dict(id='hecho', acento=MENTA, titulo='¡*Sincronizado*!',
                 texto='Y listo: los dos tienen lo mismo. Sin cuentas, y sin subir nada a internet.',
                 pasos=[app(S, 'hecho')]),
            dict(id='pc', tipo='portatil', captura='95_pc_apuntes', acento=ROSA, titulo='Glaux *para Windows*',
                 texto='Y para el PC, tienes Glaux para Windows, gratis, en la misma web.'),
            dict(id='cierre', tipo='cierre', acento=AGUA, titulo='Glaux',
                 texto='Glaux, en el móvil y en el PC. Tienes el enlace en el perfil.'),
        ],
        descripcion='Pasa tus datos de Glaux entre el móvil y el PC por wifi, sin cuentas y sin subir nada a internet 💻',
        hashtags='#estudiar #studytok #bachillerato #windows #organizacion',
    ),
}

TEXTOS = """LUCERO · TUTORIAL: {titulo_mayus} ({{dur:.0f}} s, 1080x1920, sonido a -14 LUFS)

TIKTOK / INSTAGRAM (REELS)
{descripcion}. Enlace en el perfil 📲
{hashtags}

YOUTUBE SHORTS
Título: {titulo} en Glaux 📚 #shorts
Descripción: {descripcion}. Descarga gratis: https://futurekiddo.github.io/lucero-app/
"""


def hacer(nombre):
    v = VIDEOS[nombre]
    textos = TEXTOS.format(titulo_mayus=v['titulo'].upper(), titulo=v['titulo'], descripcion=v['descripcion'],
                           hashtags=v['hashtags'])
    render(v['escenas'], f'tuto_{nombre}', SALIDA / f'Glaux-tutorial-{nombre}.mp4',
           SALIDA / f'Glaux-tutorial-{nombre}-portada.jpg', textos)


if __name__ == '__main__':
    pedidos = [a for a in sys.argv[1:] if not a.startswith('--') and not a[0].isdigit()]
    for nombre in (list(VIDEOS) if pedidos == ['todos'] else pedidos):
        hacer(nombre)
