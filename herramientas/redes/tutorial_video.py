"""Tutorial en vídeo: cómo instalar Glaux en Android (~50 s, 1080x1920, para Reels, TikTok y Shorts).

Uso:  <python con numpy, pillow y edge_tts> herramientas/redes/tutorial_video.py        → entregas/Glaux-tutorial-android.mp4
      <python ...> herramientas/redes/tutorial_video.py --fotos 1,5.5,20               → esos segundos, en PNG (salida/)

Lo monta motor.py (voz de Álvaro, subtítulos palabra a palabra, música, efectos y -14 LUFS) con
las pantallas de Android dibujadas en android.py. Cada toque del dedo cae en la palabra que lo dice
("...y toca *Instalar*"): el botón se resalta un momento antes y suena un clic.
"""
import android as A
from comun import AGUA, CIELO, CORAL, LAVANDA, LIMA, MELOCOTON, MENTA, RAIZ, ROSA
from montar import limitar, suave  # noqa: E402  (comun ya ha puesto herramientas/video en el path)
from motor import animada, pantalla_fija, render

VIDEO = RAIZ / 'entregas' / 'Glaux-tutorial-android.mp4'
PORTADA = RAIZ / 'entregas' / 'Glaux-tutorial-android-portada.jpg'

ESCENAS = [
    dict(id='gancho', acento=LIMA, pastilla=None, titulo='Instala Glaux\nen *1 minuto*',
         texto='¿Cómo se instala Glaux en Android? Te lo enseño en un minuto.',
         pasos=[dict(pantalla=pantalla_fija(A.navegador))]),
    dict(id='paso1', acento=CIELO, pastilla='Paso 1', titulo='Toca *Descargar*',
         texto='Entra en el enlace del perfil, y toca Descargar para Android.',
         pasos=[dict(pantalla=pantalla_fija(A.navegador), toque='android', en='Descargar')]),
    dict(id='paso2', acento=MELOCOTON, pastilla='Paso 2', titulo='*Descárgala* igual',
         texto='Si Chrome te avisa, toca Descargar de todos modos. Es normal: no viene de Play Store.',
         pasos=[dict(pantalla=pantalla_fija(A.aviso_descarga), toque='igual', en='Descargar'),
                dict(pantalla=pantalla_fija(A.navegador))]),
    dict(id='paso3', acento=MENTA, pastilla='Paso 3', titulo='Toca *Abrir*',
         texto='Cuando termine la descarga, toca Abrir.',
         pasos=[dict(pantalla=pantalla_fija(A.navegador), dura=0.7),
                dict(pantalla=pantalla_fija(A.descargado), toque='abrir', en='Abrir')]),
    dict(id='paso4', acento=LAVANDA, pastilla='Paso 4 · solo la 1.ª vez', titulo='Dale *permiso*',
         texto='La primera vez te pedirá permiso. Toca Ajustes, y activa Permitir desde esta fuente.',
         pasos=[dict(pantalla=pantalla_fija(A.permiso), toque='ajustes', en='Ajustes'),
                dict(pantalla=animada(A.ajustes, lambda tt, tq: suave((tq or 0) / 0.3) if tq is not None else 0.0),
                     toque='permitir', en='activa')]),
    dict(id='paso5', acento=AGUA, pastilla='Paso 5', titulo='Toca *Instalar*',
         texto='Vuelve atrás, y toca Instalar.',
         pasos=[dict(pantalla=pantalla_fija(A.ajustes, 1.0), toque='atras', en='Vuelve'),
                dict(pantalla=pantalla_fija(A.instalador), toque='instalar', en='Instalar')]),
    dict(id='protect', acento=CORAL, pastilla='Si te sale', titulo='¿Sale *Play Protect*?',
         texto='Si sale Play Protect, es porque no está en Play Store. Toca Más detalles, e Instalar de todos modos.',
         pasos=[dict(pantalla=pantalla_fija(A.play_protect, False), toque='detalles', en='Más'),
                dict(pantalla=pantalla_fija(A.play_protect, True), toque='igual', en='Instalar')]),
    dict(id='listo', acento=LIMA, pastilla='¡Listo!', titulo='¡Ya la *tienes*!',
         texto='Espera unos segundos, y ya está. Toca Abrir, y a organizar tu curso.',
         pasos=[dict(pantalla=animada(A.instalando, lambda tt, tq: limitar(tt / 1.4)), dura=1.6),
                dict(pantalla=pantalla_fija(A.instalada), toque='abrir', en='Abrir'),
                dict(pantalla=pantalla_fija(A.bienvenida))]),
    dict(id='actualizar', acento=ROSA, pastilla='Para actualizar', titulo='Para *actualizar*',
         texto='Para actualizar, haz lo mismo: se instala encima, y no pierdes nada.',
         pasos=[dict(pantalla=pantalla_fija(A.instalador, True), toque='instalar', en='encima')]),
    dict(id='cierre', tipo='cierre', acento=LIMA, titulo='Glaux',
         texto='Guarda este vídeo para luego. Tienes el enlace en el perfil.'),
]


TEXTOS = """LUCERO · TUTORIAL: CÓMO INSTALARLA EN ANDROID ({dur:.0f} s, 1080x1920, sonido a -14 LUFS)
Archivo: Glaux-tutorial-android.mp4   ·   Portada: Glaux-tutorial-android-portada.jpg

======================================================================
INSTAGRAM (REELS)
======================================================================
Descripción:
Cómo instalar Glaux en Android en 1 minuto 📲 Guárdalo para cuando la instales 🔖
1️⃣ Enlace de la bio › Descargar para Android
2️⃣ Si Chrome avisa: Descargar de todos modos
3️⃣ Abrir
4️⃣ Solo la 1.ª vez: Ajustes › Permitir desde esta fuente
5️⃣ Instalar
🛡️ ¿Play Protect? Más detalles › Instalar de todos modos
Para actualizar, lo mismo: se instala encima y no pierdes nada ✨

Hashtags:
#estudiar #bachillerato #ebau #studygram #appsparaestudiar #android

======================================================================
TIKTOK
======================================================================
Descripción:
Así se instala Glaux en Android 📲 Guárdalo para luego 🔖 Enlace en el perfil

Hashtags:
#estudiar #bachillerato #ebau #studytok #android

======================================================================
YOUTUBE SHORTS
======================================================================
Título:
Cómo instalar Glaux en Android (1 minuto) 📲 #shorts

Descripción:
Paso a paso: descarga, permiso para instalar (solo la primera vez), Play Protect e Instalar.
Descarga: https://futurekiddo.github.io/lucero-app/

======================================================================
CONSEJOS
======================================================================
- Publícalo después del vídeo de presentación: quien lo vea y quiera la app, ya sabe cómo instalarla.
- Fíjalo en tu perfil (los 3 puntos › Fijar): es el vídeo que más te van a pedir.
- Cuando alguien pregunte en comentarios "¿cómo se instala?", responde con este vídeo.
"""


if __name__ == '__main__':
    render(ESCENAS, 'tutorial', VIDEO, PORTADA, TEXTOS)
