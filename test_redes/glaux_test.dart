// Capturas de Glaux (estilo Mármol) para revisar a ojo el rediseño (no forma parte de los tests normales).
//
// Uso:  flutter test test_redes/glaux_test.dart --update-goldens
// Quedan en test_redes/glaux/.
import 'package:app_estudios/app.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/escritorio/marco.dart' show claveNavegador;
import 'package:flutter/widgets.dart' show Scrollable;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../test_capturas/capturas_test.dart' show arrancar, cargarFuentes, irAPestana;

Future<void> foto(String nombre) => expectLater(find.byType(AppEstudios), matchesGoldenFile('glaux/$nombre.png'));

void main() {
  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
  });

  final martesManana = DateTime(2026, 10, 13, 10, 40);
  final martesNoche = DateTime(2026, 10, 13, 21, 30);

  testWidgets('Glaux: Hoy de día', (tester) async {
    await arrancar(tester, ahora: martesManana, alto: 1500, ancho: 400);
    await foto('01_hoy_dia');
  });

  testWidgets('Glaux: Hoy de noche', (tester) async {
    await arrancar(tester, ahora: martesNoche, alto: 1500, ancho: 400);
    await foto('02_hoy_noche');
  });

  testWidgets('Glaux: secciones', (tester) async {
    await arrancar(tester, ahora: martesManana, alto: 1100, ancho: 400);
    await irAPestana(tester, 'Asignaturas');
    await foto('03_asignaturas');
    await tester.tap(find.text('Física').first);
    await tester.pumpAndSettle();
    await foto('04_asignatura_fisica');
    await irAPestana(tester, 'Semana');
    await foto('05_semana');
    await irAPestana(tester, 'Tú');
    await foto('06_tu');
  });

  testWidgets('Glaux: tablet', (tester) async {
    await arrancar(tester, ahora: martesManana, alto: 800, ancho: 1280);
    await foto('07_tablet_hoy');
  });
  testWidgets('Glaux: sesión, ajustes, notas y apuntes', (tester) async {
    await arrancar(tester, ahora: martesManana, alto: 1100, ancho: 400);
    await tester.tap(find.text('Estudiar').first);
    await tester.pumpAndSettle();
    await foto('08_sesion');
    await tester.tap(find.text('Elegir asignatura'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Física').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.textContaining('Apuntes de'), 300, scrollable: find.byType(Scrollable).last);
    await foto('08b_sesion_fisica');
    claveNavegador.currentState!.pop();
    await tester.pumpAndSettle();
    await irAPestana(tester, 'Asignaturas');
    await tester.tap(find.text('MEDIA DEL CURSO').first);
    await tester.pumpAndSettle();
    await foto('09_notas');
    claveNavegador.currentState!.pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Física').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apuntes').first);
    await tester.pumpAndSettle();
    await foto('10_apuntes');
    await irAPestana(tester, 'Tú');
    await tester.tap(find.text('Ajustes').first);
    await tester.pumpAndSettle();
    await foto('11_ajustes');
  });
}
