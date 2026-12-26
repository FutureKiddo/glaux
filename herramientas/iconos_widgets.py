"""Saca iconos de Material Symbols Rounded (los mismos que usa la app) como
VectorDrawable de Android, para los widgets de la pantalla de inicio.

Uso: python herramientas/iconos_widgets.py   (necesita fonttools: pip install fonttools)
Deja android/app/src/main/res/drawable/ic_w_<nombre>.xml
"""
import glob
import os
import re

from fontTools.pens.svgPathPen import SVGPathPen
from fontTools.ttLib import TTFont

ICONOS = [
    'today_rounded', 'calendar_month_rounded', 'local_fire_department_rounded', 'bedtime_rounded',
    'flag_rounded', 'quiz_rounded', 'timer_rounded', 'check_rounded', 'school_rounded',
    'assignment_turned_in_rounded', 'coffee_rounded', 'schedule_rounded',
    # Los de los hábitos (lib/features/habitos/iconos_habito.dart), para el widget de un hábito.
    'edit_note_rounded', 'auto_stories_rounded', 'water_drop_rounded', 'directions_run_rounded',
    'directions_walk_rounded', 'fitness_center_rounded', 'self_improvement_rounded', 'restaurant_rounded',
    'nutrition_rounded', 'music_note_rounded', 'translate_rounded', 'phonelink_off_rounded',
    'cleaning_services_rounded', 'history_edu_rounded', 'medication_rounded', 'check_circle_rounded',
    # Tiempo, alarma y tareas (los widgets nuevos de la 1.18.1).
    'sunny_rounded', 'clear_night_rounded', 'partly_cloudy_day_rounded', 'partly_cloudy_night_rounded',
    'cloud_rounded', 'foggy_rounded', 'rainy_rounded', 'thunderstorm_rounded', 'weather_snowy_rounded',
    'alarm_rounded', 'alarm_off_rounded', 'add_rounded', 'radio_button_unchecked_rounded', 'location_on_rounded',
]

paquete = sorted(glob.glob(os.path.expanduser(r'~\AppData\Local\Pub\Cache\hosted\pub.dev\material_symbols_icons-*')))[-1]
codigos = dict(re.findall(r'static const IconData (\w+) =\s*IconData\(\s*0x([0-9a-f]+)', open(os.path.join(paquete, 'lib', 'symbols.dart'), encoding='utf-8').read()))
fuente = TTFont(os.path.join(paquete, 'lib', 'fonts', 'MaterialSymbolsRounded.ttf'))
glifos = fuente.getGlyphSet()
mapa = fuente.getBestCmap()
upm = fuente['head'].unitsPerEm
salida = os.path.join(os.path.dirname(__file__), '..', 'android', 'app', 'src', 'main', 'res', 'drawable')

for nombre in ICONOS:
    glifo = mapa[int(codigos[nombre], 16)]
    pluma = SVGPathPen(glifos)
    glifos[glifo].draw(pluma)
    camino = pluma.getCommands()
    corto = nombre.replace('_rounded', '')
    # La fuente va con la y hacia arriba; el dibujo de Android, hacia abajo: se da la vuelta.
    xml = f'''<?xml version="1.0" encoding="utf-8"?>
<!-- Material Symbols Rounded «{nombre}» (generado por herramientas/iconos_widgets.py). -->
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="{upm}"
    android:viewportHeight="{upm}">
    <group android:pivotY="{upm / 2:g}" android:scaleY="-1">
        <path android:fillColor="#FFFFFFFF" android:pathData="{camino}" />
    </group>
</vector>
'''
    with open(os.path.join(salida, f'ic_w_{corto}.xml'), 'w', encoding='utf-8', newline='\n') as f:
        f.write(xml)
    print('ic_w_' + corto, len(camino), 'caracteres')
