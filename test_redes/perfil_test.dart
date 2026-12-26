// Capturas del inicio con los 4 círculos fijos de abajo y de «Tú» con su banner, su icono y el
// lápiz (la hoja, los colores y encuadrar una foto). También comprueba que lo elegido se guarda.
//
// Uso:  flutter test test_redes/perfil_test.dart --update-goldens
// Quedan en test_redes/perfil/.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:app_estudios/app.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/core/preferencias.dart';
import 'package:app_estudios/features/hoy/inicio_g.dart';
import 'package:app_estudios/features/perfil/editar_perfil.dart';
import 'package:app_estudios/features/perfil/imagenes_perfil.dart';
import 'package:flutter/painting.dart';
import 'package:flutter/widgets.dart' show Navigator, NavigatorState, Scrollable;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderContainer, ProviderScope;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../test_capturas/capturas_test.dart' show cargarFuentes;
import 'glaux2_capturas_test.dart' show abrirMenu, glaux, perfilLucia, tarde;

Future<void> foto(String nombre) => expectLater(find.byType(AppEstudios), matchesGoldenFile('perfil/$nombre.png'));

ProviderContainer contenedor(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(AppEstudios)));

/// Una «foto» de prueba: un atardecer con montañas y un lago (1600×1200).
Future<Uint8List> fotoDePrueba() async {
  const w = 1600.0;
  const h = 1200.0;
  final grabadora = ui.PictureRecorder();
  final c = Canvas(grabadora);
  c.drawRect(
    const Rect.fromLTWH(0, 0, w, h * 0.62),
    Paint()..shader = ui.Gradient.linear(Offset.zero, const Offset(0, h * 0.62), [const Color(0xFF2B3A67), const Color(0xFFF4A259)]),
  );
  c.drawCircle(const Offset(w * 0.62, h * 0.5), 110, Paint()..color = const Color(0xFFFFE3A3));
  c.drawPath(
    Path()
      ..moveTo(0, h * 0.62)
      ..lineTo(w * 0.18, h * 0.36)
      ..lineTo(w * 0.36, h * 0.55)
      ..lineTo(w * 0.52, h * 0.3)
      ..lineTo(w * 0.78, h * 0.58)
      ..lineTo(w * 0.9, h * 0.44)
      ..lineTo(w, h * 0.56)
      ..lineTo(w, h * 0.62)
      ..close(),
    Paint()..color = const Color(0xFF1E2A2F),
  );
  c.drawRect(
    const Rect.fromLTWH(0, h * 0.62, w, h * 0.38),
    Paint()..shader = ui.Gradient.linear(const Offset(0, h * 0.62), const Offset(0, h), [const Color(0xFF5B6E8C), const Color(0xFF16202B)]),
  );
  final imagen = await grabadora.endRecording().toImage(w.toInt(), h.toInt());
  final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
  return datos!.buffer.asUint8List();
}

/// Deja que termine lo que pasa fuera del reloj de la prueba (leer fotos, recortar) y pinta.
Future<void> esperar(WidgetTester tester, [int veces = 4]) async {
  for (var i = 0; i < veces; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 120)));
    await tester.pump(const Duration(milliseconds: 100));
  }
  await tester.pumpAndSettle();
}

void main() {
  late Uint8List atardecer;
  late Directory carpeta;

  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
    atardecer = await fotoDePrueba();
    carpeta = Directory.systemTemp.createTempSync('glaux_perfil_');
  });
  tearDownAll(() {
    // Windows puede tener aún algún archivo abierto: si no se deja borrar, ya lo hará él.
    try {
      if (carpeta.existsSync()) carpeta.deleteSync(recursive: true);
    } on FileSystemException catch (_) {}
  });

  final mas = [
    elegirFotoProvider.overrideWithValue(() async => atardecer),
    carpetaPerfilProvider.overrideWithValue(() async => carpeta),
  ];

  group('Los círculos de abajo', () {
    testWidgets('están quietos abajo, con su nombre, y el botón de estudiar ya no está', (tester) async {
      await glaux(tester, tarde, mas: mas);
      expect(find.byType(CirculosAbajo), findsOneWidget);
      for (final pista in ['Semana', 'Apuntes', 'Tú', 'Ajustes']) {
        expect(find.descendant(of: find.byType(CirculosAbajo), matching: find.byTooltip(pista)), findsOneWidget);
        expect(find.descendant(of: find.byType(CirculosAbajo), matching: find.text(pista)), findsOneWidget);
      }
      expect(find.textContaining('Estudiar 25'), findsNothing);
      await foto('inicio_1');
      // Abajo del todo: lo último no queda tapado por los círculos.
      for (var i = 0; i < 6; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -1200));
        await tester.pumpAndSettle();
      }
      await foto('inicio_2_abajo');
    });

    testWidgets('cada círculo abre lo suyo', (tester) async {
      await glaux(tester, tarde, mas: mas);
      for (final (pista, nombre) in [('Apuntes', 'asignaturas'), ('Semana', 'semana'), ('Ajustes', 'ajustes')]) {
        await tester.tap(find.descendant(of: find.byType(CirculosAbajo), matching: find.byTooltip(pista)));
        await tester.pumpAndSettle();
        expect(find.byType(CirculosAbajo), findsNothing);
        await foto('abre_$nombre');
        tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
        await tester.pumpAndSettle();
      }
      // Estudiar sigue a mano, en el menú.
      await abrirMenu(tester, 'Estudiar');
      expect(find.byTooltip('Sonido y tiempos'), findsOneWidget);
    });

    testWidgets('móvil pequeño, tumbado y letra grande', (tester) async {
      await glaux(tester, tarde, ancho: 360, alto: 780, mas: mas);
      await foto('inicio_4_pequeno');
      await glaux(tester, tarde, ancho: 915, alto: 412, mas: mas);
      await foto('inicio_5_tumbado');
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await glaux(tester, tarde, mas: mas);
      await foto('inicio_6_letra_grande');
    });

    testWidgets('en la tablet no hay círculos (está la barra lateral)', (tester) async {
      await glaux(tester, tarde, ancho: 1280, alto: 800, mas: mas);
      expect(find.byType(CirculosAbajo), findsNothing);
    });
  });

  group('Tú', () {
    testWidgets('el banner, el lápiz, los colores y las fotos', (tester) async {
      await glaux(tester, tarde, mas: mas);
      await tester.tap(find.descendant(of: find.byType(CirculosAbajo), matching: find.byTooltip('Tú')));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Ajustes'), findsNothing); // la rueda ya no está en Tú
      expect(find.text('Logros'), findsOneWidget);
      await foto('tu_1_olivo');

      await tester.tap(find.byTooltip('Editar tu perfil'));
      await tester.pumpAndSettle();
      await foto('tu_2_hoja');

      await tester.tap(find.bySemanticsLabel('Banner Grafito'));
      await tester.pumpAndSettle();
      expect(contenedor(tester).read(imagenesPerfilProvider).color, 3);
      await foto('tu_3_grafito');

      // El icono: elegir la foto, encuadrarla (arrastrar y pellizcar) y guardarla.
      await tester.tap(find.text('Poner una foto').first);
      await tester.pump();
      await esperar(tester);
      expect(find.byType(RecortarFotoPage), findsOneWidget);
      await foto('tu_4_encuadrar_icono');
      final centro = tester.getCenter(find.byType(RecortarFotoPage));
      await tester.dragFrom(centro, const Offset(-90, 30));
      await tester.pumpAndSettle();
      final a = await tester.startGesture(centro - const Offset(40, 0));
      final b = await tester.startGesture(centro + const Offset(40, 0), pointer: 9);
      for (var i = 0; i < 6; i++) {
        await a.moveBy(const Offset(-10, 0));
        await b.moveBy(const Offset(10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await a.up();
      await b.up();
      await tester.pumpAndSettle();
      await foto('tu_5_encuadrado');
      await tester.tap(find.text('Guardar'));
      await tester.pump();
      await esperar(tester, 6);
      expect(find.byType(RecortarFotoPage), findsNothing);
      final icono = contenedor(tester).read(imagenesPerfilProvider).icono;
      expect(icono, isNotNull);
      await esperar(tester);
      await foto('tu_6_con_icono');

      // El banner con la misma foto.
      await tester.tap(find.text('Poner una foto'));
      await tester.pump();
      await esperar(tester);
      await foto('tu_7_encuadrar_banner');
      await tester.tap(find.text('Guardar'));
      await tester.pump();
      await esperar(tester, 6);
      expect(contenedor(tester).read(imagenesPerfilProvider).banner, isNotNull);
      await esperar(tester);
      await foto('tu_8_hoja_con_fotos');
      // Cierra la hoja.
      await tester.tapAt(const Offset(200, 40));
      await tester.pumpAndSettle();
      await esperar(tester);
      await foto('tu_9_con_fotos');

      // Los recortes, para verlos (y que tienen el tamaño de su marco).
      final recortes = contenedor(tester).read(imagenesPerfilProvider);
      await tester.runAsync(() async {
        await File('test_redes/perfil/recorte_icono.png').writeAsBytes(recortes.icono!);
        await File('test_redes/perfil/recorte_banner.png').writeAsBytes(recortes.banner!);
        final i = await decodeImageFromList(recortes.icono!);
        final b = await decodeImageFromList(recortes.banner!);
        expect((i.width, i.height), (512, 512));
        expect((b.width, b.height), (1500, 600));
      });

      // Se guarda: al volver a abrir la app con lo guardado, siguen ahí.
      final prefs = contenedor(tester).read(preferenciasProvider);
      await esperar(tester);
      final rutaIcono = prefs.getString(ImagenesPerfilNotifier.claveIcono);
      final rutaBanner = prefs.getString(ImagenesPerfilNotifier.claveBanner);
      expect(rutaIcono, isNotNull);
      expect(rutaBanner, isNotNull);
      expect(await tester.runAsync(() => File(rutaIcono!).exists()), isTrue);
      await glaux(tester, tarde, mas: mas, guardado: {
        ...perfilLucia,
        ImagenesPerfilNotifier.claveIcono: rutaIcono!,
        ImagenesPerfilNotifier.claveBanner: rutaBanner!,
      });
      // (En las pruebas, leer archivos solo acaba dentro de runAsync; en la app lo hace al arrancar.)
      await tester.runAsync(() => contenedor(tester).read(imagenesPerfilProvider.notifier).recargar());
      await esperar(tester);
      expect(contenedor(tester).read(imagenesPerfilProvider).icono, isNotNull);
      expect(contenedor(tester).read(imagenesPerfilProvider).banner, isNotNull);

      // «Usar tu inicial» quita la foto del icono; un color quita la del banner.
      await tester.tap(find.byTooltip('Tú'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Editar tu perfil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Usar tu inicial'));
      await tester.tap(find.bySemanticsLabel('Banner Musgo'));
      await tester.pumpAndSettle();
      expect(contenedor(tester).read(imagenesPerfilProvider).icono, isNull);
      expect(contenedor(tester).read(imagenesPerfilProvider).banner, isNull);
      await foto('tu_10_musgo');
    });

    testWidgets('nombre largo y letra grande', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await glaux(tester, tarde, ancho: 360, alto: 780, mas: mas, guardado: {...perfilLucia, 'perfil.nombre': 'María de los Ángeles'});
      await tester.tap(find.byTooltip('Tú'));
      await tester.pumpAndSettle();
      await foto('tu_11_nombre_largo');
    });
  });
}
