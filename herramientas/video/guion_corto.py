"""Guion del vídeo corto (TikTok, Reels y Shorts): ~45 s, vertical, voz de Álvaro.

Pensado para vídeo corto:
- Gancho en el primer segundo (texto grande y el móvil ya en pantalla, sin fundido desde negro).
- Escenas de 3-5 s y algo que cambia cada ~2 s (otra captura o un acercamiento).
- Subtítulos grandes palabra a palabra, dentro de la zona segura (lejos de los botones de la app).
- Cierre con llamada a la acción y un final que enlaza con el principio (para que se vea en bucle).

Cada escena: título (con la palabra a resaltar entre *asteriscos*), lo que dice la voz y
las capturas (de test_capturas/capturas). Una captura puede llevar desde qué altura se ve
y cuánto se acerca: ("88_estudiar_resumen", 0, 1.15).
"""

VOZ = 'es-ES-AlvaroNeural'
VELOCIDAD = '+14%'
TONO = '+2Hz'

ESCENAS = [
    {
        'id': 'gancho',
        'titulo': 'Todo tu curso\nen *una app*',
        'texto': '¿Todo tu curso en una sola app? Mira esto.',
        'capturas': ['04_hoy_dia'],
        'icono': 'auto_awesome',
    },
    {
        'id': 'hoy',
        'titulo': 'Tu día, *de un vistazo*',
        'texto': 'Abres Glaux y ya sabes qué clase tienes, qué viene después y tu próximo examen.',
        'capturas': [('04_hoy_dia', 0, 1.0), ('04_hoy_dia', 380, 1.12)],
        'icono': 'today',
    },
    {
        'id': 'semana',
        'titulo': 'Ni un examen *olvidado*',
        'texto': 'Pegas el mensaje del grupo de clase y los exámenes se apuntan solos.',
        'capturas': ['16_pegar', '15_semana_tareas'],
        'icono': 'event_note',
    },
    {
        'id': 'ia',
        'titulo': 'Estudia *con IA*',
        'texto': 'Subes tus apuntes, y la IA te hace un resumen, tarjetas y un test. Gratis.',
        'capturas': ['88_estudiar_resumen', '89_estudiar_tarjeta', '91_estudiar_test'],
        'icono': 'auto_awesome',
    },
    {
        'id': 'notas',
        'titulo': 'Tu media, *sin calculadora*',
        'texto': 'Te calcula la media, y la nota que necesitas para llegar a tu objetivo.',
        'capturas': ['07_notas', '59_ebau'],
        'icono': 'school',
    },
    {
        'id': 'grupo',
        'titulo': 'Estudia *con tus amigos*',
        'texto': 'Crea un grupo con tus amigos: ranking de horas, calendario compartido y chat.',
        'capturas': ['110_grupo_ranking', '111_grupo_calendario', '109_grupo_chat'],
        'icono': 'groups',
    },
    {
        'id': 'pomodoro',
        'titulo': 'Concéntrate y *sube de nivel*',
        'texto': 'Estudia con el Pomodoro, mantén tus rachas, y gana medallas.',
        'capturas': ['24_pomodoro', '63_logros'],
        'icono': 'timer',
    },
    {
        'id': 'aparatos',
        'titulo': 'En el móvil *y en el PC*',
        'texto': 'Funciona en el móvil y en el ordenador, y se pasa todo por wifi.',
        'capturas': ['04_hoy_dia'],
        'tableta': '95_pc_apuntes',
        'icono': 'devices',
    },
    {
        'id': 'cierre',
        'tipo': 'cierre',
        'titulo': 'Glaux',
        'texto': 'Glaux. Gratis, sin anuncios y sin cuenta. Tienes el enlace en el perfil.',
        'icono': 'auto_awesome',
    },
]
