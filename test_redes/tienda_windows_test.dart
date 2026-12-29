// Las capturas de Glaux para Windows en la tienda de Elysium: 1600 × 1000 (una ventana de
// 1440 × 900, con las pantallas de PC en tres columnas), como en Windows (barra lateral), en oscuro y con los
// datos de ejemplo (la estudiante «Lucía», ningún dato real del usuario). Sin la barra de título de Windows,
// como las de Apolus para PC: en las pruebas no hay ventana.
//
// Uso:  flutter test test_redes/tienda_windows_test.dart --update-goldens
// Quedan en test_redes/tienda/ (se copian a tienda-nueva/glaux/capturas).
import 'package:app_estudios/app.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/escritorio/asignaturas_pc.dart' show AsignaturasPc;
import 'package:app_estudios/escritorio/barras.dart' show BarraLateral;
import 'package:app_estudios/features/habitos/tarjeta_kosmia.dart' show claveAvisoKosmia;
import 'package:app_estudios/features/pomodoro/pomodoro_provider.dart' show pomodoroProvider;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart' show EditableText, Size;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../test_capturas/capturas_test.dart' show cargarFuentes;
import 'glaux2_capturas_test.dart' show glaux, tarde;

/// La foto, después de dejar que se carguen las imágenes (el búho de la barra lateral).
Future<void> foto(WidgetTester tester, String nombre) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
  await tester.pump();
  await expectLater(find.byType(AppEstudios), matchesGoldenFile('tienda/$nombre.png'));
}

/// Glaux en Windows a las 17:40 de un martes, con los datos de ejemplo, al tamaño de la tienda.
/// [cuerpo] va dentro para dejar la plataforma como estaba aunque algo falle.
Future<void> enWindows(WidgetTester tester, Future<void> Function() cuerpo) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  try {
    await glaux(
      tester,
      tarde,
      ancho: 1440,
      alto: 900,
      // Los avisos que salen una vez ya se cerraron (como en las del móvil).
      guardado: const {
        'perfil.nombre': 'Lucía',
        'perfil.bienvenidaCompletada': true,
        claveAvisoKosmia: true,
        'examenes.sugerenciaCerrada': '2026-10-13T00:00:00.000',
      },
    );
    tester.view.devicePixelRatio = 1600 / 1440;
    tester.view.physicalSize = const Size(1600, 1000);
    await tester.pumpAndSettle();
    expect(find.byType(BarraLateral), findsOneWidget);
    await cuerpo();
  } finally {
    debugDefaultTargetPlatformOverride = null;
  }
}

Future<void> irA(WidgetTester tester, String seccion) async {
  await tester.tap(find.descendant(of: find.byType(BarraLateral), matching: find.text(seccion)).first);
  await tester.pumpAndSettle();
}

Future<void> ctrl(WidgetTester tester, LogicalKeyboardKey tecla) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(tecla);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
  });

  testWidgets('Windows 01 Hoy', (tester) async {
    await enWindows(tester, () => foto(tester, 'windows-01-hoy'));
  });

  testWidgets('Windows 02 Semana', (tester) async {
    await enWindows(tester, () async {
      await irA(tester, 'Semana');
      await foto(tester, 'windows-02-semana');
    });
  });

  testWidgets('Windows 03 Asignaturas', (tester) async {
    await enWindows(tester, () async {
      await irA(tester, 'Asignaturas');
      // Con Física elegida: sus temas en medio.
      await tester.tap(find.descendant(of: find.byType(AsignaturasPc), matching: find.text('Física')).first);
      await tester.pumpAndSettle();
      await foto(tester, 'windows-03-asignaturas');
    });
  });

  testWidgets('Windows 04 Foco, estudiando', (tester) async {
    await enWindows(tester, () async {
      // El Pomodoro, con la hora del ejemplo (17:40) y no la del reloj de la prueba:
      // así «Acaba a las…» de la barra lateral sale bien.
      final inicio = tester.binding.clock.now();
      ProviderScope.containerOf(tester.element(find.byType(AppEstudios))).read(pomodoroProvider.notifier).ahora =
          () => tarde.add(tester.binding.clock.now().difference(inicio));
      await ctrl(tester, LogicalKeyboardKey.keyP);
      // Con una asignatura, no «Estudio libre».
      await tester.tap(find.text('Toca para elegir asignatura'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Física').last);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(RegExp('^Empezar')).last);
      await tester.pump(const Duration(minutes: 7, seconds: 12));
      await tester.pump(const Duration(seconds: 1));
      await foto(tester, 'windows-04-foco');
    });
  });

  testWidgets('Windows 05 Buscar con Ctrl+K', (tester) async {
    await enWindows(tester, () async {
      await ctrl(tester, LogicalKeyboardKey.keyK);
      await tester.enterText(find.byType(EditableText).last, 'fís');
      await tester.pumpAndSettle();
      await foto(tester, 'windows-05-buscar');
    });
  });

  testWidgets('Windows 06 Tú', (tester) async {
    await enWindows(tester, () async {
      await irA(tester, 'Tú');
      await foto(tester, 'windows-06-tu');
    });
  });
}
