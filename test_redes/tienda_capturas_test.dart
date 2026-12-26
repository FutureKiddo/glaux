// Las 5 capturas de Glaux para la tienda de Elysium: al tamaño real del móvil (1080 × 2340,
// 360 × 780 a 3 píxeles por punto), con la letra normal, en oscuro y con los datos de ejemplo
// (la estudiante «Lucía», ningún dato real del usuario).
//
// Uso:  flutter test test_redes/tienda_capturas_test.dart --update-goldens
// Quedan en test_redes/tienda/ (se copian a tienda-nueva/glaux/capturas).
import 'package:app_estudios/app.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/features/habitos/tarjeta_kosmia.dart' show claveAvisoKosmia;
import 'package:app_estudios/features/hoy/inicio_g.dart';
import 'package:flutter/widgets.dart' show Size;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../test_capturas/capturas_test.dart' show cargarFuentes;
import 'glaux2_capturas_test.dart' show abrirMenu, glaux, tarde;

Future<void> foto(String nombre) => expectLater(find.byType(AppEstudios), matchesGoldenFile('tienda/$nombre.png'));

/// Glaux a las 17:40 de un martes con los datos de ejemplo, ya al tamaño del móvil de la tienda.
Future<void> movil(WidgetTester tester) async {
  await glaux(
    tester,
    tarde,
    ancho: 360,
    alto: 780,
    // Los avisos que salen una vez ya se cerraron: «Tus hábitos ahora viven en Kosmia» y la
    // sugerencia del modo exámenes («No, gracias» ese mismo martes).
    guardado: const {
      'perfil.nombre': 'Lucía',
      'perfil.bienvenidaCompletada': true,
      claveAvisoKosmia: true,
      'examenes.sugerenciaCerrada': '2026-10-13T00:00:00.000',
    },
  );
  tester.view.devicePixelRatio = 3;
  tester.view.physicalSize = const Size(1080, 2340);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
  });

  testWidgets('01 Hoy', (tester) async {
    await movil(tester);
    expect(find.byType(CirculosAbajo), findsOneWidget);
    expect(find.text('Tus hábitos ahora viven en Kosmia'), findsNothing);
    await foto('01-hoy');
  });

  testWidgets('02 Tu día', (tester) async {
    await movil(tester);
    await abrirMenu(tester, 'Tu día');
    await foto('02-tu-dia');
  });

  testWidgets('03 Foco, estudiando', (tester) async {
    await movil(tester);
    await abrirMenu(tester, 'Estudiar');
    // Con una asignatura, no «Estudio libre».
    await tester.tap(find.text('Toca para elegir asignatura'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Física').last);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('^Empezar')).last);
    await tester.pump(const Duration(minutes: 7, seconds: 12));
    await tester.pump(const Duration(seconds: 1));
    await foto('03-foco');
  });

  testWidgets('04 Apuntes (las asignaturas)', (tester) async {
    await movil(tester);
    await tester.tap(find.descendant(of: find.byType(CirculosAbajo), matching: find.byTooltip('Apuntes')));
    await tester.pumpAndSettle();
    await foto('04-apuntes');
  });

  testWidgets('05 Resumen', (tester) async {
    await movil(tester);
    await abrirMenu(tester, 'Resumen');
    await foto('05-resumen');
  });
}
