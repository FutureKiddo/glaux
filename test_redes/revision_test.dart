// Capturas para revisar a ojo las pantallas que se van cambiando (no forma parte de los tests normales).
//
// Uso:  flutter test test_redes/revision_test.dart --update-goldens
// Quedan en test_redes/revision/.
import 'package:app_estudios/app.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/features/apuntes/modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../test_capturas/capturas_test.dart' show arrancar, cargarFuentes, irAPestana;

Future<void> foto(String nombre) =>
    expectLater(find.byType(AppEstudios), matchesGoldenFile('revision/$nombre.png'));

void main() {
  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
  });

  final martesManana = DateTime(2026, 10, 13, 10, 40);
  final martesNoche = DateTime(2026, 10, 13, 21, 30);

  for (final (momento, ahora) in [('dia', martesManana), ('noche', martesNoche)]) {
    testWidgets('revisión ($momento)', (tester) async {
      await arrancar(tester, ahora: ahora, alto: 1100);
      await foto('${momento}_01_hoy');
      await tester.scrollUntilVisible(find.text('Hábitos de hoy'), 300, scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await foto('${momento}_02_hoy_habitos');
      await irAPestana(tester, 'Semana');
      await tester.tap(find.byTooltip('Toda la semana'));
      await tester.pumpAndSettle();
      await foto('${momento}_03_semana_entera');
      await tester.tap(find.text('Hábitos'));
      await tester.pumpAndSettle();
      await foto('${momento}_04_semana_habitos');
      await irAPestana(tester, 'Yo');
      await foto('${momento}_05_tu');
    });
  }

  testWidgets('revisión: apuntes', (tester) async {
    await arrancar(tester, ahora: martesNoche, alto: 1100, antes: (repo) async {
      final b1 = await repo.crearCarpeta(asignaturaId: 'fis', nombre: 'Bloque 1 · Electricidad');
      await repo.crearCarpeta(asignaturaId: 'fis', nombre: 'Bloque 2 · Óptica');
      await repo.anadirTemas('fis', ['Tema 1: Carga eléctrica', 'Tema 2: Campo eléctrico', 'Tema 10: Repaso']);
      await repo.anadirTemas('fis', ['Tema 3: Potencial'], carpetaId: b1);
      for (final (i, n) in ['Ejercicios tema 10', 'Ejercicios tema 2', 'Pizarra 13-10', 'Apuntes de clase'].indexed) {
        await repo.guardarArchivo(Archivo(id: 'x$i', nombre: n, extension: i == 2 ? 'jpg' : 'pdf', tamano: 900000 + i,
            asignaturaId: 'fis', paginas: i == 2 ? null : 3 + i, anadidoEn: DateTime(2026, 10, 1 + i)));
      }
    });
    await irAPestana(tester, 'Apuntes');
    await tester.tap(find.text('Física'));
    await tester.pumpAndSettle();
    await foto('apuntes_01_fisica');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
    await tester.pumpAndSettle();
    await foto('apuntes_02_fisica_abajo');
    await tester.tap(find.byTooltip('Ordenar bloques y temas'));
    await tester.pumpAndSettle();
    await foto('apuntes_03_ordenar');
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tema').first);
    await tester.pumpAndSettle();
    await foto('apuntes_04_nuevo_tema');
  });
}
