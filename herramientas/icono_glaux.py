# El icono de Glaux: el búho en 2D plano (blanco y gris claro sobre negro, rasgos en negro).
# Es el mismo diseño de la familia Dylancius (Elysium, Apolus) que eligió el usuario el 10-12-2026.
#
# Genera, desde un único dibujo:
#  - Android: el icono adaptable (búho delante, negro detrás) y la versión monocroma
#    (Material You), el icono pequeño de las notificaciones;
#  - la imagen del búho para la app (assets/glaux.png);
#  - Windows: windows/runner/resources/app_icon.ico;
#  - iPhone/iPad y Mac: los AppIcon de Assets.xcassets.
#
# Uso (desde la carpeta del proyecto):  python herramientas/icono_glaux.py
# Necesita Google Chrome (para pasar los dibujos a PNG) y Pillow.
import io
import json
import math
import pathlib
import subprocess
import tempfile

from PIL import Image

RAIZ = pathlib.Path(__file__).resolve().parent.parent
CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
C = 54.0
BLANCO, GRIS = "#FFFFFF", "#E2E2E7"

# ---------------------------------------------------------------- el dibujo

# Medio cuerpo (el lado derecho; el izquierdo es su espejo): (distancia al centro, altura, suavidad).
# Suavidad 1 = curva redonda; casi 0 = punta (los penachos de las orejas).
CUERPO = [(0, 33.2, 1), (9, 31.6, 1), (19.5, 25, 0.12), (15.8, 34, 0.7), (20.2, 44, 1), (22.2, 58, 1),
          (19.6, 71, 1), (12.5, 79.5, 1), (0, 83.5, 1)]
OJOS_Y = 49.5


def espejo(mitad):
    der = [(C + dx, y, k) for dx, y, k in mitad]
    izq = [(C - dx, y, k) for dx, y, k in reversed(mitad) if dx != 0]
    return der + izq


def curva(puntos):
    """Contorno cerrado con curvas que pasan por cada punto (Catmull-Rom → Bézier)."""
    n = len(puntos)
    P = [(x, y) for x, y, _ in puntos]
    K = [k for _, _, k in puntos]
    d = f"M {P[0][0]:.2f},{P[0][1]:.2f} "
    for i in range(n):
        p0, p1, p2, p3 = P[i - 1], P[i], P[(i + 1) % n], P[(i + 2) % n]
        k1, k2 = K[i], K[(i + 1) % n]
        c1 = (p1[0] + k1 * (p2[0] - p0[0]) / 6, p1[1] + k1 * (p2[1] - p0[1]) / 6)
        c2 = (p2[0] - k2 * (p3[0] - p1[0]) / 6, p2[1] - k2 * (p3[1] - p1[1]) / 6)
        d += f"C {c1[0]:.2f},{c1[1]:.2f} {c2[0]:.2f},{c2[1]:.2f} {p2[0]:.2f},{p2[1]:.2f} "
    return d + "Z"


def ceno(cy=OJOS_Y):
    """El ceño: una curva suave que muerde los discos y las pupilas por arriba (mirada seria)."""
    v = cy + 1.5
    return (f"M {C - 30},{v - 14} Q {C - 9},{v - 7.5} {C},{v} Q {C + 9},{v - 7.5} {C + 30},{v - 14} "
            f"L {C + 30},100 L {C - 30},100 Z")


def pico(cy=OJOS_Y):
    p = [(C, cy + 2.6), (C + 2.2, cy + 6.2), (C, cy + 11.4), (C - 2.2, cy + 6.2)]
    return " ".join(f"{x:.2f},{y:.2f}" for x, y in p)


def alas():
    return [f"M {C + s * 15.5},58 Q {C + s * 15},70 {C + s * 9},77.5" for s in (1, -1)]


def buho(cuerpo=BLANCO, disco=GRIS, rasgos="#000"):
    """El búho entero (sin fondo), en las coordenadas del icono (el cuadro visible va de 18 a 90)."""
    b = f'<path d="{curva(espejo(CUERPO))}" fill="{cuerpo}"/>'
    b += "".join(f'<path d="{a}" fill="none" stroke="{rasgos}" stroke-width="1.6" stroke-linecap="round"/>' for a in alas())
    b += '<g clip-path="url(#ceno)">'
    b += "".join(f'<circle cx="{C + s * 9}" cy="{OJOS_Y}" r="8.6" fill="{disco}"/>' for s in (1, -1))
    b += "".join(f'<circle cx="{C + s * 9}" cy="{OJOS_Y - 0.2}" r="3.7" fill="{rasgos}"/>' for s in (1, -1))
    b += "</g>"
    b += f'<polygon points="{pico()}" fill="{rasgos}" stroke="{rasgos}" stroke-width="1.4" stroke-linejoin="round"/>'
    return b


DEFS = f'<defs><clipPath id="ceno"><path d="{ceno()}"/></clipPath></defs>'


def silueta():
    """El búho de un solo color con los rasgos vacíos (transparentes): para el icono
    monocromo de Android y el de las notificaciones."""
    mascara = (f'<mask id="m" maskUnits="userSpaceOnUse" x="0" y="0" width="108" height="108">'
               f'{buho(cuerpo="#fff", disco="#000", rasgos="#000")}</mask>')
    # Las pupilas vuelven a ser del color (dentro del disco vacío), como en el icono.
    pupilas = "".join(f'<circle cx="{C + s * 9}" cy="{OJOS_Y - 0.2}" r="3.7" fill="#fff"/>' for s in (1, -1))
    return (f'<defs><clipPath id="ceno"><path d="{ceno()}"/></clipPath>{mascara}</defs>'
            f'<rect x="0" y="0" width="108" height="108" fill="#fff" mask="url(#m)"/>'
            f'<g clip-path="url(#ceno)">{pupilas}</g>')


def svg(cuerpo, caja="18 18 72 72", px=432, fondo="", escala=1.0):
    """Un SVG cuadrado de px × px. escala < 1 encoge el búho hacia el centro."""
    g = cuerpo if escala == 1 else f'<g transform="translate({C} {C}) scale({escala}) translate({-C} {-C})">{cuerpo}</g>'
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{caja}" width="{px}" height="{px}">'
            f'{fondo}{g}</svg>')


AZULEJO = '<rect x="18" y="18" width="72" height="72" rx="20.2" fill="#000"/>'
CUADRADO_NEGRO = '<rect x="0" y="0" width="108" height="108" fill="#000"/>'


def a_png(contenido_svg, px):
    """Pasa un SVG a PNG (con transparencia) usando Chrome sin ventana."""
    with tempfile.TemporaryDirectory() as tmp:
        html = pathlib.Path(tmp) / "i.html"
        png = pathlib.Path(tmp) / "i.png"
        html.write_text(f'<html><body style="margin:0;background:transparent">{contenido_svg}</body></html>',
                        encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars",
                        "--default-background-color=00000000", f"--screenshot={png}",
                        f"--window-size={px},{px}", html.as_uri()],
                       check=True, capture_output=True)
        return Image.open(png).convert("RGBA").copy()


def guardar(img, ruta):
    ruta = RAIZ / ruta
    ruta.parent.mkdir(parents=True, exist_ok=True)
    img.save(ruta)
    print("  ", ruta.relative_to(RAIZ))


def main():
    res = "android/app/src/main/res"
    print("Android")
    # Delante: el búho (un poco más pequeño para que quepa en cualquier forma de icono:
    # la zona segura de Android es un círculo de 66 dp en el centro de 108).
    frente = svg(DEFS + buho(), caja="0 0 108 108", escala=0.86)
    guardar(a_png(frente, 432), f"{res}/drawable-nodpi/ic_glaux_frente.png")
    mono = svg(silueta(), caja="0 0 108 108", escala=0.86)
    guardar(a_png(mono, 432), f"{res}/drawable-nodpi/ic_glaux_mono.png")
    # Notificaciones: solo la silueta, bien grande (Android la pinta de un color).
    noti = svg(silueta(), caja="22 22 64 64", px=192)
    guardar(a_png(noti, 192).resize((96, 96), Image.LANCZOS), f"{res}/drawable-nodpi/ic_notificacion.png")

    print("App (Flutter)")
    guardar(a_png(svg(DEFS + buho(), fondo=AZULEJO, px=512), 512), "assets/glaux.png")

    print("Windows")
    grande = a_png(svg(DEFS + buho(), fondo=AZULEJO, px=256), 256)
    ico = RAIZ / "windows/runner/resources/app_icon.ico"
    grande.save(ico, sizes=[(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)])
    print("  ", ico.relative_to(RAIZ))

    # iPhone/iPad y Mac: cuadrado negro entero (el sistema le pone las esquinas) y sin transparencia.
    cuadrado = a_png(svg(DEFS + buho(), caja="18 18 72 72", fondo=CUADRADO_NEGRO, px=1024), 1024).convert("RGB")
    # En el Mac los iconos llevan su forma redondeada dibujada (y un margen alrededor).
    azulejo = a_png(svg(DEFS + buho(), fondo=AZULEJO, px=1024), 1024).resize((824, 824), Image.LANCZOS)
    mac = Image.new("RGBA", (1024, 1024), (0, 0, 0, 0))
    mac.paste(azulejo, (100, 100), azulejo)
    for carpeta in ("ios/Runner/Assets.xcassets/AppIcon.appiconset", "macos/Runner/Assets.xcassets/AppIcon.appiconset"):
        dir_ = RAIZ / carpeta
        indice = dir_ / "Contents.json"
        if not indice.exists():
            continue
        print(carpeta.split("/")[0])
        datos = json.loads(indice.read_text(encoding="utf-8"))
        for img in datos.get("images", []):
            nombre = img.get("filename")
            if not nombre:
                continue
            lado = float(img["size"].split("x")[0]) * float(img.get("scale", "1x").rstrip("x"))
            px = int(round(lado))
            fuente = mac if carpeta.startswith("macos") else cuadrado
            fuente.resize((px, px), Image.LANCZOS).save(dir_ / nombre)
        print("   ", len(datos.get("images", [])), "tamaños")


if __name__ == "__main__":
    main()
