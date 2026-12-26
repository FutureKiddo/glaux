"""Guion del vídeo de presentación de Glaux (vertical, ~2-3 min, voz de Álvaro).

Cada escena: una etiqueta (con su icono de Material Symbols), un título, lo
que dice la voz y las capturas que se ven (de test_capturas/capturas).
Una captura puede llevar desde qué altura se enseña: ("81_sinc_codigo", 120).
"""

VOZ = 'es-ES-AlvaroNeural'
VELOCIDAD = '+4%'

ESCENAS = [
    {
        'id': 'intro',
        'tipo': 'intro',
        'texto': 'Esto es Glaux, tu agenda del insti. Todo lo que necesitas para estudiar, en un solo sitio. Y gratis.',
    },
    {
        'id': 'hoy',
        'etiqueta': ('today', 'Hoy'),
        'titulo': 'Tu día, de un vistazo',
        'texto': 'Al abrirla, Hoy te dice qué clase tienes ahora, cuánto le queda y qué viene después. '
                 'Ves tu próximo examen, tu media y tus hábitos. Y por la noche, te prepara el día siguiente.',
        'capturas': ['04_hoy_dia', '05_hoy_noche'],
    },
    {
        'id': 'horario',
        'etiqueta': ('calendar_month', 'Semana'),
        'titulo': 'Tu horario, a tu manera',
        'texto': 'En Semana tienes tu horario, con horas distintas cada día, recreos y extraescolares. '
                 '¿Lo tienes en papel? Hazle una foto, y Glaux lo lee por ti.',
        'capturas': ['14_semana_horario', '74_foto_revisar'],
    },
    {
        'id': 'examenes',
        'etiqueta': ('event_note', 'Exámenes y tareas'),
        'titulo': 'Que no se te pase nada',
        'texto': 'Apunta deberes, entregas y exámenes. Pega el mensaje del grupo de clase, y se crean solos. '
                 'Y cuando llegan los exámenes, el modo exámenes te enseña solo lo que toca estudiar.',
        'capturas': ['36_examenes_noche', '16_pegar', '52_hoy_modo_examenes'],
    },
    {
        'id': 'apuntes',
        'etiqueta': ('folder_open', 'Apuntes'),
        'titulo': 'Todos tus apuntes, ordenados',
        'texto': 'En Apuntes organizas cada asignatura en bloques y temas, con los PDF que os da el profesorado. '
                 'Y Glaux te avisa de cuándo repasar cada tema, para que no se te olvide.',
        'capturas': ['83_apuntes', '85_apuntes_bloque', '86_apuntes_tema'],
    },
    {
        'id': 'compartir',
        'etiqueta': ('share', 'Compartir'),
        'titulo': 'Pásaselos a tus amigos',
        'texto': '¿Un amigo necesita tus apuntes? Compártelos por QR o por WhatsApp, y le llegan ya organizados.',
        'capturas': [('81_sinc_codigo', 110)],
    },
    {
        'id': 'notas',
        'etiqueta': ('school', 'Notas'),
        'titulo': '¿Qué nota necesito?',
        'texto': 'Lleva tus notas con su peso, mira tu media y qué nota necesitas para llegar a tu objetivo. '
                 'Y calcula tu nota de la EBAU, con las notas de corte.',
        'capturas': ['19_notas', '59_ebau'],
    },
    {
        'id': 'pomodoro',
        'etiqueta': ('timer', 'Concentración'),
        'titulo': 'Estudia más, agobiate menos',
        'texto': 'Concéntrate con el Pomodoro y sonidos de lluvia, y mira tu progreso: '
                 'horas por asignatura, rachas y logros.',
        'capturas': ['67_pomodoro_sonidos', '62_progreso'],
    },
    {
        'id': 'colores',
        'etiqueta': ('palette', 'A tu gusto'),
        'titulo': 'Tus colores, tu icono',
        'texto': 'Ponla a tu gusto, con catorce combinaciones de colores, tema de día y de noche, '
                 'y un icono que cambia contigo.',
        'capturas': ['68_colores_sakura', ('70_tema_icono', 1900)],
    },
    {
        'id': 'aparatos',
        'etiqueta': ('devices', 'Móvil, tablet y PC'),
        'titulo': 'En todos tus aparatos',
        'texto': 'Y tenla en el móvil, la tablet y el ordenador, sincronizada por wifi, y sin crear ninguna cuenta.',
        'capturas': ['77_tablet_hoy', '95_pc_apuntes'],
        'horizontal': True,
    },
    {
        'id': 'final',
        'tipo': 'final',
        'texto': 'Glaux. Gratis, sin anuncios, y hecha para estudiar mejor.',
    },
]
