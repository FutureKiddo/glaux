# Glaux

**Tus estudios del insti, en orden.** Tus clases, exámenes, apuntes y sesiones de estudio en un mismo sitio, pensado para el instituto. Antes se llamaba Lucero.

Página: https://futurekiddo.github.io/glaux/

<p>
  <img src="docs/media/01-hoy.webp" width="24%" alt="Hoy: el siguiente bloque de estudio, la cartera de minutos y «Tus 3 de hoy»">
  <img src="docs/media/02-tu-dia.webp" width="24%" alt="Tu día: las clases, el recreo y los ratos libres en una línea">
  <img src="docs/media/03-foco.webp" width="24%" alt="Foco: una sesión de estudio de Física con su cuenta atrás">
  <img src="docs/media/04-apuntes.webp" width="24%" alt="Apuntes: las asignaturas con su nota, sus temas y el próximo examen">
</p>

<img src="docs/media/06-windows-hoy.webp" width="98%" alt="Glaux en Windows: Hoy en tres columnas, con la barra a la izquierda">

## Qué hace

- **Hoy:** el siguiente bloque de estudio, la cartera de minutos, «Tus 3 de hoy» y Semana, Apuntes, Tú y Ajustes siempre abajo.
- **Tu día:** clases, recreos, bloques de estudio y ratos libres en una línea.
- **Apuntes:** tus apuntes y PDF por asignatura, con su temario, tus notas y el diario de cada clase.
- **Foco:** estudio por bloques con descansos; el tiempo se apunta en su asignatura.
- **Copias:** exportar e importar por partes, y «Copiar la semana».
- **En Windows:** Hoy, la semana y las asignaturas en columnas, el buscador con Ctrl+K (también dentro de los PDF) y el Foco en una ventana pequeña siempre encima.
- Sin cuenta y sin anuncios. Los hábitos se pasan a Ethia con un toque.

## Descargar

- **Tienda de Elysium:** en Elysium para Android o en Ágora, en el PC, busca Glaux y pulsa Instalar. Te avisa cuando hay una versión nueva.
- **Android:** el APK está en [la última versión](https://github.com/FutureKiddo/glaux/releases/latest). Si tienes Glaux 2.2.0 o anterior, instala antes `Glaux-2.2.1-puente.apk` (está en la misma página) para no perder tus datos.
- **Windows:** el instalador (`Glaux-…-Instalador.exe`) está en la misma página.

Pide Android 8.0 o más nuevo, o Windows 10 u 11.

## Tus datos

- Todo se guarda en tu móvil (o en tu PC, en la versión de Windows). No hay cuenta ni registro, y Glaux no manda nada a nadie para funcionar.
- Las copias (exportar e importar) son archivos que guardas tú, donde quieras.
- **Solo si enlazas Glaux con Elysium** (es opcional), el Glaux principal manda a la casa de tu PC un resumen para sus widgets y avisos: las clases de la semana, las tareas pendientes, los hábitos y lo que llevas estudiado hoy. Lo puedes desconectar cuando quieras en Ajustes › Tus apps conectadas.
- Si emparejas el móvil con Glaux para Windows, se pasan los cambios directamente por la Wi-Fi de casa (sin pasar por internet) mientras los dos tienen Glaux abierto.

## Desarrollo

App de Flutter (Android y Windows).

| Qué quieres hacer | Comando |
|---|---|
| Abrir la app en el móvil (modo pruebas) | `flutter run` |
| Pasar los tests | `flutter test` |
| Buscar errores en el código | `flutter analyze` |
| Crear la APK | `flutter build apk --release` |
| Crear la versión de Windows | `flutter build windows --release` |
| Rehacer las capturas de la tienda | `flutter test test_redes/tienda_capturas_test.dart --update-goldens` |

La APK firmada necesita una clave propia en `android/key.properties`, que no está en el repositorio.

## Licencia

Código abierto bajo la [GPL-3.0](LICENSE). Es parte de la familia Elysium: [Elysium](https://futurekiddo.github.io/elysium/), [Elysium para Android](https://futurekiddo.github.io/elysium-movil/), [Apolus](https://futurekiddo.github.io/apolus/), [Glaux](https://futurekiddo.github.io/glaux/), [Ethia](https://futurekiddo.github.io/ethia/), [Nemeus](https://futurekiddo.github.io/nemeus/), [Argeus](https://futurekiddo.github.io/argeus/) y [Graphis](https://futurekiddo.github.io/graphis/).

Las imágenes griegas de la página web (carpeta `docs/`) son de Wikimedia Commons y del Metropolitan Museum of Art; su autor y su licencia salen al pie de la página.
