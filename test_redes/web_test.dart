// Capturas para la página de descarga (futurekiddo.github.io/lucero-app): las
// mismas pantallas con cada combinación de colores, de noche y de día, porque la
// página cambia de paleta cada vez que se entra.
// No forma parte de los tests normales.
//
// Uso:  flutter test test_redes/web_test.dart --update-goldens
// Quedan en test_redes/web/ (luego herramientas/redes/web.py las pasa a la página).
import 'package:app_estudios/app.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/features/apuntes/modelos.dart';
import 'package:app_estudios/theme/palettes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../test_capturas/capturas_test.dart' show arrancar, cargarFuentes, irAPestana;

void main() {
  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
  });

  final martesManana = DateTime(2026, 10, 13, 10, 40);

  for (final comb in Paletas.combinaciones) {
    final id = sinTildes(comb.nombre.toLowerCase()).replaceAll(' ', '-');
    for (final (modo, tema) in [('noche', 'oscuro'), ('dia', 'claro')]) {
      testWidgets('web: ${comb.nombre} ($modo)', (tester) async {
        Future<void> foto(String pantalla) =>
            expectLater(find.byType(AppEstudios), matchesGoldenFile('web/${id}_${modo}_$pantalla.png'));

        await arrancar(
          tester,
          ahora: martesManana,
          alto: 780,
          guardado: {
            'perfil.nombre': 'Lucía',
            'perfil.bienvenidaCompletada': true,
            'tema.modo': tema,
            'colores.acento': comb.acento,
            'colores.fondo': comb.fondo,
            'colores.clases': comb.clases,
            'colores.media': comb.media,
            'colores.examenes': comb.examenes,
          },
          antes: (repo) async {
            // Unos apuntes, para que no salga todo "sin temas".
            await repo.anadirTemas('fil', ['Tema 1: Platón', 'Tema 2: Aristóteles', 'Tema 3: Descartes', 'Tema 4: Kant']);
            await repo.anadirTemas('fis', ['Tema 1: Carga eléctrica', 'Tema 2: Campo eléctrico', 'Tema 3: Potencial']);
            await repo.anadirTemas('his', ['Tema 1: Al-Ándalus', 'Tema 2: Reinos cristianos']);
            await repo.anadirTemas('ing', ['Unit 1', 'Unit 2', 'Unit 3']);
            await repo.anadirTemas('len', ['Tema 1: La Generación del 27', 'Tema 2: El comentario de texto']);
            for (final (i, (asig, nombre)) in [
              ('fil', 'Apuntes de Platón'), ('fil', 'Esquema Kant'), ('fis', 'Ejercicios tema 2'),
              ('fis', 'Formulario'), ('his', 'Mapa de Al-Ándalus'), ('len', 'Comentario resuelto'),
            ].indexed) {
              await repo.guardarArchivo(Archivo(id: 'w$i', nombre: nombre, extension: 'pdf', tamano: 800000 + i,
                  asignaturaId: asig, paginas: 3 + i, anadidoEn: DateTime(2026, 10, 1 + i)));
            }
          },
        );
        // Sin la sugerencia del modo exámenes: así se ve la clase de ahora.
        if (find.text('No, gracias').evaluate().isNotEmpty) {
          await tester.tap(find.text('No, gracias'));
          await tester.pumpAndSettle();
        }
        await foto('hoy');
        await irAPestana(tester, 'Semana');
        await tester.tap(find.byTooltip('Toda la semana'));
        await tester.pumpAndSettle();
        await foto('semana');
        await irAPestana(tester, 'Apuntes');
        await foto('apuntes');
        await irAPestana(tester, 'Notas');
        await foto('notas');
      });
    }
  }
}
