"""Pasa las capturas y los iconos a la página de descarga (lucero-app, la carpeta de al lado de app_estudios).

Uso: <python con pillow> herramientas/redes/web.py [carpeta_de_la_pagina]
Antes: flutter test test_redes/web_test.dart --update-goldens  (las capturas de cada paleta)
       y herramientas/redes/iconos.py  (los iconos de cada color).
Deja img/web/<paleta>_<noche|dia>_<pantalla>.webp e img/iconos/<luna|sol>_<acento>.png.
"""
import sys
from pathlib import Path

from PIL import Image

RAIZ = Path(__file__).resolve().parents[2]
PAGINA = Path(sys.argv[1]) if len(sys.argv) > 1 else RAIZ.parent / 'lucero-app'
CAPTURAS = RAIZ / 'test_redes' / 'web'
ICONOS = RAIZ / 'herramientas' / 'redes' / 'salida' / 'iconos'


def main():
    destino = PAGINA / 'img' / 'web'
    destino.mkdir(parents=True, exist_ok=True)
    total = 0
    for png in sorted(CAPTURAS.glob('*.png')):
        nombre = png.stem.replace('ñ', 'n')
        img = Image.open(png).convert('RGB')
        ancho = 540
        img = img.resize((ancho, round(img.height * ancho / img.width)), Image.LANCZOS)
        salida = destino / f'{nombre}.webp'
        img.save(salida, 'WEBP', quality=80, method=6)
        total += salida.stat().st_size
    print(f'{len(list(destino.glob("*.webp")))} capturas, {total / 1e6:.1f} MB')

    iconos = PAGINA / 'img' / 'iconos'
    iconos.mkdir(parents=True, exist_ok=True)
    for png in sorted(ICONOS.glob('*.png')):
        if not png.stem.startswith(('luna_', 'sol_')):
            continue
        Image.open(png).resize((192, 192), Image.LANCZOS).save(iconos / png.name, optimize=True)
    print(f'{len(list(iconos.glob("*.png")))} iconos')


if __name__ == '__main__':
    main()
