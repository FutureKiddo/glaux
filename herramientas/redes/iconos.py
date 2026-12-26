"""Los iconos reales de la app (los de Android: luna/sol, estrella y planeta en cada color), como PNG.

Lee los dibujos que crea herramientas/generar_iconos.dart (res/mipmap-anydpi-v26 y res/drawable),
los pasa a SVG con la forma de icono de los móviles (cuadrado redondeado) y los fotografía con
Brave sin ventana (captura.mjs). Quedan en herramientas/redes/salida/iconos/<modo>_<acento>.png.

Uso: <python con pillow> herramientas/redes/iconos.py      (o icono('lima', 'luna') desde otro script)
"""
import subprocess
import xml.etree.ElementTree as ET
from functools import lru_cache
from pathlib import Path

from PIL import Image

AQUI = Path(__file__).resolve().parent
RAIZ = AQUI.parents[1]
RES = RAIZ / 'android' / 'app' / 'src' / 'main' / 'res'
SALIDA = AQUI / 'salida' / 'iconos'
A = '{http://schemas.android.com/apk/res/android}'

ACENTOS = ['lima', 'limon', 'melocoton', 'coral', 'rosa', 'orquidea', 'lavanda', 'pervinca', 'cielo', 'agua', 'menta',
           'salvia']
NOMBRES = {'lima': 'Lima', 'limon': 'Limón', 'melocoton': 'Melocotón', 'coral': 'Coral', 'rosa': 'Rosa',
           'orquidea': 'Orquídea', 'lavanda': 'Lavanda', 'pervinca': 'Pervinca', 'cielo': 'Cielo', 'agua': 'Agua',
           'menta': 'Menta', 'salvia': 'Salvia'}
MODOS = ['luna', 'sol', 'estrella_noche', 'estrella_dia', 'planeta_noche', 'planeta_dia']
CELDA = 256  # px CSS de cada icono en la página (se fotografía al doble)
RADIO = 22  # esquinas del icono, sobre los 72 dp que se ven


@lru_cache(None)
def colores():
    tabla = {}
    for xml in (RES / 'values').glob('*.xml'):
        for c in ET.parse(xml).getroot().iter('color'):
            tabla[c.get('name')] = c.text.strip()
    return tabla


def color(valor):
    if valor is None:
        return 'none'
    if valor.startswith('@color/'):
        return colores()[valor[7:]]
    return valor


class Ids:
    def __init__(self, prefijo):
        self.prefijo, self.n = prefijo, 0

    def nuevo(self):
        self.n += 1
        return f'{self.prefijo}{self.n}'


def a_svg(elem, ids, defs):
    """Un elemento de un VectorDrawable de Android, en SVG."""
    etiqueta = elem.tag
    if etiqueta == 'path':
        attrs = {'d': elem.get(A + 'pathData'), 'fill': color(elem.get(A + 'fillColor'))}
        if elem.get(A + 'strokeColor'):
            attrs['stroke'] = color(elem.get(A + 'strokeColor'))
            attrs['stroke-width'] = elem.get(A + 'strokeWidth', '1')
            attrs['stroke-linecap'] = elem.get(A + 'strokeLineCap', 'butt')
            attrs['stroke-linejoin'] = elem.get(A + 'strokeLineJoin', 'miter')
        if elem.get(A + 'fillType') == 'evenOdd':
            attrs['fill-rule'] = 'evenodd'
        return '<path ' + ' '.join(f'{k}="{v}"' for k, v in attrs.items()) + '/>'
    if etiqueta in ('group', 'vector'):
        hijos, abiertos = [], 0
        for hijo in elem:
            if hijo.tag == 'clip-path':
                # En Android el recorte vale para lo que viene después dentro del grupo.
                id_ = ids.nuevo()
                defs.append(f'<clipPath id="{id_}"><path d="{hijo.get(A + "pathData")}"/></clipPath>')
                hijos.append(f'<g clip-path="url(#{id_})">')
                abiertos += 1
            else:
                hijos.append(a_svg(hijo, ids, defs))
        hijos.append('</g>' * abiertos)
        if etiqueta == 'vector':
            return ''.join(hijos)
        px, py = float(elem.get(A + 'pivotX', 0)), float(elem.get(A + 'pivotY', 0))
        rot = float(elem.get(A + 'rotation', 0))
        tx, ty = float(elem.get(A + 'translateX', 0)), float(elem.get(A + 'translateY', 0))
        return f'<g transform="translate({tx + px} {ty + py}) rotate({rot}) translate({-px} {-py})">' + ''.join(hijos) + '</g>'
    return ''


def svg_icono(acento, modo):
    adaptativo = ET.parse(RES / 'mipmap-anydpi-v26' / f'ic_{modo}_{acento}.xml').getroot()
    fondo = color(adaptativo.find('background').get(A + 'drawable'))
    dibujo = adaptativo.find('foreground').get(A + 'drawable')
    vector = ET.parse(RES / 'drawable' / f'{dibujo[len("@drawable/"):]}.xml').getroot()
    ids, defs = Ids(f'{modo}_{acento}_'), []
    contenido = a_svg(vector, ids, defs)
    mascara = ids.nuevo()
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="18 18 72 72" width="{CELDA}" height="{CELDA}">'
            f'<defs><clipPath id="{mascara}"><rect x="18" y="18" width="72" height="72" rx="{RADIO}"/></clipPath>{"".join(defs)}</defs>'
            f'<g clip-path="url(#{mascara})"><rect width="108" height="108" fill="{fondo}"/>{contenido}</g></svg>')


def generar():
    SALIDA.mkdir(parents=True, exist_ok=True)
    filas = ''.join(
        '<div class="fila">' + ''.join(svg_icono(a, m) for a in ACENTOS) + '</div>' for m in MODOS)
    pagina = SALIDA / 'iconos.html'
    pagina.write_text(
        '<!doctype html><meta charset="utf-8"><style>html,body{margin:0;background:transparent}'
        '.fila{display:flex;height:%dpx}svg{display:block;flex:none}</style>%s' % (CELDA, filas), encoding='utf-8')
    hoja = SALIDA / 'iconos.png'
    subprocess.run(['node', str(AQUI / 'captura.mjs'), str(pagina), str(hoja), str(CELDA * len(ACENTOS)),
                    str(CELDA * len(MODOS))], check=True)
    img = Image.open(hoja).convert('RGBA')
    lado = img.width // len(ACENTOS)
    for f, m in enumerate(MODOS):
        for c, a in enumerate(ACENTOS):
            img.crop((c * lado, f * lado, (c + 1) * lado, (f + 1) * lado)).save(SALIDA / f'{m}_{a}.png')
    print(f'{len(MODOS) * len(ACENTOS)} iconos en {SALIDA}')


def icono(acento, modo='luna', lado=200):
    ruta = SALIDA / f'{modo}_{acento}.png'
    if not ruta.exists():
        generar()
    return Image.open(ruta).convert('RGBA').resize((lado, lado), Image.LANCZOS)


if __name__ == '__main__':
    generar()
