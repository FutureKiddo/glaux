// Glaux para PC: las pantallas de ordenador (lib/escritorio/*_pc.dart) en Windows, con los datos
// de ejemplo (la estudiante «Lucía»), para revisarlas a ojo. Comprueba también que salen las de PC
// (y no las de la tablet), los atajos Ctrl+K / Ctrl+P, el menú del clic derecho y la ventana pequeña.
//
// Uso:  flutter test test_redes/pc_test.dart --update-goldens
// Quedan en test_redes/pc/.
import 'package:app_estudios/app.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/escritorio/asignaturas_pc.dart' show AsignaturasPc;
import 'package:app_estudios/escritorio/barras.dart' show BarraLateral;
import 'package:app_estudios/escritorio/hoy_pc.dart' show HoyPc;
import 'package:app_estudios/escritorio/semana_pc.dart' show SemanaPc;
import 'package:app_estudios/escritorio/tu_pc.dart' show TuPc;
import 'package:app_estudios/escritorio/ventana_pequena.dart' show RelojPequeno, VentanaPequena;
import 'package:app_estudios/features/habitos/tarjeta_kosmia.dart' show claveAvisoKosmia;
import 'package:app_estudios/features/pomodoro/pomodoro_page.dart' show PomodoroPage;
import 'package:app_estudios/features/pomodoro/pomodoro_provider.dart' show pomodoroProvider;
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter/widgets.dart' show EditableText, Size;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../test_capturas/capturas_test.dart' show cargarFuentes;
import 'glaux2_capturas_test.dart' show glaux, tarde;

Future<void> foto(WidgetTester tester, String nombre) async {
  await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
  await tester.pump();
  await expectLater(find.byType(AppEstudios), matchesGoldenFile('pc/$nombre.png'));
}

/// Glaux en una ventana de Windows de [ancho] × [alto] (al 100 %), a las 17:40 de un martes.
Future<void> enPc(WidgetTester tester, Future<void> Function() cuerpo, {double ancho = 1440, double alto = 900}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.windows;
  try {
    await glaux(
      tester,
      tarde,
      ancho: ancho,
      alto: alto,
      guardado: const {
        'perfil.nombre': 'Lucía',
        'perfil.bienvenidaCompletada': true,
        claveAvisoKosmia: true,
        'examenes.sugerenciaCerrada': '2026-10-13T00:00:00.000',
      },
    );
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(ancho, alto);
    await tester.pumpAndSettle();
    expect(find.byType(BarraLateral), findsOneWidget);
    // El Pomodoro con la hora del ejemplo, no la del reloj de la prueba.
    final inicio = tester.binding.clock.now();
    ProviderScope.containerOf(tester.element(find.byType(AppEstudios))).read(pomodoroProvider.notifier).ahora =
        () => tarde.add(tester.binding.clock.now().difference(inicio));
    await cuerpo();
  } finally {
    VentanaPequena.activa.value = false;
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

/// El Pomodoro de Física, empezado hace 7 min 12 s.
Future<void> estudiarFisica(WidgetTester tester) async {
  await ctrl(tester, LogicalKeyboardKey.keyP);
  expect(find.byType(PomodoroPage), findsOneWidget);
  await tester.tap(find.text('Toca para elegir asignatura'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Física').last);
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel(RegExp('^Empezar')).last);
  await tester.pump(const Duration(minutes: 7, seconds: 12));
  await tester.pump(const Duration(seconds: 1));
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
  });

  testWidgets('PC 01 Hoy, en tres columnas', (tester) async {
    await enPc(tester, () async {
      expect(find.byType(HoyPc), findsOneWidget);
      await foto(tester, 'pc-01-hoy');
    });
  });

  testWidgets('PC 02 Semana', (tester) async {
    await enPc(tester, () async {
      await irA(tester, 'Semana');
      expect(find.byType(SemanaPc), findsOneWidget);
      await foto(tester, 'pc-02-semana');
      await tester.tap(find.text('Tareas').last);
      await tester.pumpAndSettle();
      await foto(tester, 'pc-02b-semana-tareas');
    });
  });

  testWidgets('PC 03 Asignaturas', (tester) async {
    await enPc(tester, () async {
      await irA(tester, 'Asignaturas');
      expect(find.byType(AsignaturasPc), findsOneWidget);
      await tester.tap(find.descendant(of: find.byType(AsignaturasPc), matching: find.text('Física')).first);
      await tester.pumpAndSettle();
      await foto(tester, 'pc-03-asignaturas');
    });
  });

  testWidgets('PC 04 Foco en grande', (tester) async {
    await enPc(tester, () async {
      await estudiarFisica(tester);
      await foto(tester, 'pc-04-foco');
    });
  });

  testWidgets('PC 05 Tú', (tester) async {
    await enPc(tester, () async {
      await irA(tester, 'Tú');
      expect(find.byType(TuPc), findsOneWidget);
      await foto(tester, 'pc-05-tu');
    });
  });

  testWidgets('PC 06 Buscar con Ctrl+K', (tester) async {
    await enPc(tester, () async {
      await ctrl(tester, LogicalKeyboardKey.keyK);
      expect(find.text('Busca una tarea, un tema o algo de tus PDF'), findsOneWidget);
      await foto(tester, 'pc-06a-buscar');
      await tester.enterText(find.byType(EditableText).last, 'fís');
      await tester.pumpAndSettle();
      await foto(tester, 'pc-06b-buscar-fis');
    });
  });

  testWidgets('PC 07 Ventana pequeña', (tester) async {
    await enPc(tester, () async {
      await estudiarFisica(tester);
      await tester.tap(find.text('Ventana pequeña'));
      await tester.pump();
      expect(VentanaPequena.activa.value, isTrue);
      // En las pruebas no hay ventana de verdad: se pone del tamaño del reloj pequeño a mano.
      tester.view.physicalSize = const Size(380, 116);
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(RelojPequeno), findsOneWidget);
      await foto(tester, 'pc-07-ventana-pequena');
    });
  });

  testWidgets('PC 08 Clic derecho en una tarea', (tester) async {
    await enPc(tester, () async {
      // Una fila de «Tareas» (la clase es privada: se busca por su nombre).
      final fila = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_FilaTarea').first;
      await tester.tap(fila, buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(find.text('Borrar'), findsOneWidget);
      await foto(tester, 'pc-08-menu');
    });
  });

  testWidgets('PC 09 Ventana mediana: dos columnas', (tester) async {
    await enPc(ancho: 1200, alto: 800, tester, () async {
      expect(find.byType(HoyPc), findsOneWidget);
      await foto(tester, 'pc-09-hoy-mediana');
      await irA(tester, 'Asignaturas');
      await foto(tester, 'pc-09b-asignaturas-mediana');
    });
  });

  testWidgets('PC 10 Ventana estrecha: las de la tablet', (tester) async {
    await enPc(ancho: 1000, alto: 760, tester, () async {
      expect(find.byType(HoyPc), findsNothing);
      await foto(tester, 'pc-10-hoy-estrecha');
    });
  });
}
