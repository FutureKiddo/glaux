// La mudanza de Android (lib/datos/mudanza_android.dart y lib/features/mudanza/): qué pantalla toca
// y qué hace cada botón, con una mudanza falsa (lo nativo se prueba en android/app/src/test).
import 'dart:async';

import 'package:app_estudios/datos/mudanza_android.dart';
import 'package:app_estudios/features/mudanza/pantallas_mudanza.dart';
import 'package:app_estudios/widgets_android/widgets_android.dart' show juntarPendientes;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

class MudanzaFalsa implements Mudanza {
  MudanzaFalsa({this.siguiente, this.resultado = const ResultadoMudanza(ok: true, archivos: 812, bytes: 10 * 1024 * 1024)});

  /// Lo que contesta estado() (al comprobar otra vez).
  EstadoMudanza? siguiente;
  ResultadoMudanza resultado;
  final llamadas = <String>[];

  /// Si no es null, traer() espera a que se complete (para ver el progreso).
  Completer<void>? esperar;

  @override
  Future<EstadoMudanza?> estado() async {
    llamadas.add('estado');
    return siguiente;
  }

  @override
  Future<ResultadoMudanza> traer({void Function(int bytes, int total)? alAvanzar}) async {
    llamadas.add('traer');
    alAvanzar?.call(5 * 1024 * 1024, 10 * 1024 * 1024);
    await esperar?.future;
    return resultado;
  }

  @override
  Future<void> descartar() async => llamadas.add('descartar');

  @override
  Future<void> guiaVista() async => llamadas.add('guiaVista');

  @override
  Future<void> reiniciar() async => llamadas.add('reiniciar');

  @override
  Future<bool> desinstalar() async {
    llamadas.add('desinstalar');
    return true;
  }

  @override
  Future<bool> abrirGlauxNueva() async {
    llamadas.add('abrirGlauxNueva');
    return true;
  }
}

void main() {
  group('Qué pantalla toca', () {
    test('en la Glaux nueva', () {
      expect(const EstadoMudanza().que, QueMudanza.nada); // no está la de antes
      expect(const EstadoMudanza(vieja: 'puente').que, QueMudanza.traer);
      expect(const EstadoMudanza(vieja: 'sinPuente').que, QueMudanza.actualizarVieja);
      expect(const EstadoMudanza(vieja: 'puente', descartada: true).que, QueMudanza.nada);
      expect(const EstadoMudanza(vieja: 'puente', hecha: true, guia: true).que, QueMudanza.guia);
      expect(const EstadoMudanza(vieja: 'puente', hecha: true).que, QueMudanza.nada); // guía vista
      expect(const EstadoMudanza(hecha: true, guia: true).que, QueMudanza.guia); // la de antes ya desinstalada
    });

    test('en la de antes (versión puente)', () {
      expect(const EstadoMudanza(puente: true).que, QueMudanza.nada); // aún no se ha mudado: normal
      expect(const EstadoMudanza(puente: true, mudado: true).que, QueMudanza.yaMudada);
      // La de antes nunca ofrece traer nada, aunque diga que hay otra.
      expect(const EstadoMudanza(puente: true, vieja: 'puente').que, QueMudanza.nada);
    });

    test('lo marcado en los widgets con la clave de antes (lucero.*) también se apunta', () {
      final juntos = juntarPendientes(
        {'2026-12-24': {'a': true, 'b': true}},
        {'2026-12-24': {'b': false}, '2026-12-25': {'c': true}},
      );
      expect(juntos, {'2026-12-24': {'a': true, 'b': false}, '2026-12-25': {'c': true}});
    });

    test('lo que llega por el canal', () {
      final e = EstadoMudanza.de({'puente': false, 'vieja': 'puente', 'tieneDatos': true, 'raro': 3});
      expect((e.que, e.tieneDatos, e.hecha), (QueMudanza.traer, true, false));
      final r = ResultadoMudanza.de({'ok': false, 'motivo': 'No hay sitio'});
      expect((r.ok, r.motivo, r.archivos), (false, 'No hay sitio', 0));
      expect(megas(5 * 1024 * 1024), '5,0 MB');
      expect(megas(120 * 1024 * 1024), '120 MB');
      expect(megas(3 * 1024 * 1024 * 1024 ~/ 2), '1,5 GB');
    });
  });

  Future<List<String>> abrir(WidgetTester tester, EstadoMudanza estado, MudanzaFalsa m) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final seguido = <String>[];
    await tester.pumpWidget(MudanzaApp(estado: estado, mudanza: m, alSeguir: () async => seguido.add('app')));
    await tester.pumpAndSettle();
    return seguido;
  }

  testWidgets('Traer: progreso, «¡Ya está!» y se reinicia sola', (tester) async {
    final m = MudanzaFalsa()..esperar = Completer<void>();
    final seguido = await abrir(tester, const EstadoMudanza(vieja: 'puente'), m);
    expect(find.text('Trae tus datos'), findsOneWidget);
    expect(find.textContaining('se sustituyen'), findsNothing); // la nueva está vacía

    await tester.tap(find.text('Traer mis datos'));
    await tester.pump();
    expect(find.text('Trayendo tus datos…'), findsOneWidget);
    expect(find.text('5,0 MB de 10 MB'), findsOneWidget);
    expect(find.text('Traer mis datos'), findsNothing); // sin botones mientras trae

    m.esperar!.complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('¡Ya está!'), findsOneWidget);
    expect(find.textContaining('812 archivos (10 MB)'), findsOneWidget);
    expect(m.llamadas, isNot(contains('reiniciar')));
    await tester.pump(const Duration(seconds: 2));
    expect(m.llamadas, ['traer', 'reiniciar']);
    expect(seguido, isEmpty); // no arranca la app de antes de reiniciar
  });

  testWidgets('Traer: si falla, lo dice y se puede volver a probar', (tester) async {
    final m = MudanzaFalsa(resultado: const ResultadoMudanza(ok: false, motivo: 'No hay sitio en el móvil.'));
    await abrir(tester, const EstadoMudanza(vieja: 'puente', tieneDatos: true), m);
    expect(find.textContaining('se sustituyen'), findsOneWidget); // la nueva ya tenía cosas

    await tester.tap(find.text('Traer mis datos'));
    await tester.pumpAndSettle();
    expect(find.text('No ha salido'), findsOneWidget);
    expect(find.text('No hay sitio en el móvil.'), findsOneWidget);
    expect(find.text('Tu Glaux de antes sigue como estaba.'), findsOneWidget);

    m.resultado = const ResultadoMudanza(ok: true, archivos: 3, bytes: 2048);
    await tester.tap(find.text('Volver a probar'));
    await tester.pump();
    await tester.pump();
    expect(find.text('¡Ya está!'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(m.llamadas.where((l) => l == 'traer'), hasLength(2));
  });

  testWidgets('Empezar de cero pregunta antes y luego abre la app normal', (tester) async {
    final m = MudanzaFalsa();
    final seguido = await abrir(tester, const EstadoMudanza(vieja: 'puente'), m);
    await tester.tap(find.text('Empezar de cero'));
    await tester.pumpAndSettle();
    expect(find.text('¿Empezar de cero?'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(m.llamadas, isEmpty);
    expect(seguido, isEmpty);

    await tester.tap(find.text('Empezar de cero'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(AlertDialog), matching: find.text('Empezar de cero')));
    await tester.pumpAndSettle();
    expect(m.llamadas, ['descartar']);
    expect(seguido, ['app']);
  });

  testWidgets('Sin puente: pide actualizar la de antes y lo vuelve a mirar', (tester) async {
    final m = MudanzaFalsa(siguiente: const EstadoMudanza(vieja: 'sinPuente'));
    await abrir(tester, const EstadoMudanza(vieja: 'sinPuente'), m);
    expect(find.text('Primero, actualiza la Glaux de antes'), findsOneWidget);
    expect(find.textContaining('2.2.1'), findsOneWidget);

    await tester.tap(find.text('Ya la he actualizado'));
    await tester.pumpAndSettle();
    expect(find.textContaining('aún no es la 2.2.1'), findsOneWidget); // sigue igual

    m.siguiente = const EstadoMudanza(vieja: 'puente'); // ya la ha actualizado
    await tester.tap(find.text('Ya la he actualizado'));
    await tester.pumpAndSettle();
    expect(find.text('Trae tus datos'), findsOneWidget);
  });

  testWidgets('La guía de después: cinco pasos, desinstalar la de antes e ir a Glaux', (tester) async {
    final m = MudanzaFalsa();
    final seguido = await abrir(tester, const EstadoMudanza(vieja: 'puente', hecha: true, guia: true), m);
    expect(find.text('Tus datos ya están aquí'), findsOneWidget);
    // La lista se dibuja según se baja: se va hasta cada paso.
    for (final paso in ['Los avisos', '«No molestar» del Foco', 'Los widgets', 'Tus otros aparatos', 'La Glaux de antes']) {
      await tester.scrollUntilVisible(find.text(paso), 200, scrollable: find.byType(Scrollable).first);
      expect(find.text(paso), findsOneWidget, reason: paso);
    }
    await tester.scrollUntilVisible(find.text('Desinstalar la de antes'), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('Desinstalar la de antes')); // entero a la vista, no en el borde
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desinstalar la de antes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ir a Glaux'));
    await tester.pumpAndSettle();
    expect(m.llamadas, ['desinstalar', 'guiaVista']);
    expect(seguido, ['app']);
  });

  testWidgets('La guía sin la de antes ya instalada no ofrece desinstalarla', (tester) async {
    await abrir(tester, const EstadoMudanza(hecha: true, guia: true), MudanzaFalsa());
    await tester.scrollUntilVisible(find.text('La Glaux de antes'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.text('Desinstalar la de antes', skipOffstage: false), findsNothing);
  });

  testWidgets('La de antes, ya mudada: solo desinstalarla o abrir la nueva', (tester) async {
    final m = MudanzaFalsa();
    final seguido = await abrir(tester, const EstadoMudanza(puente: true, mudado: true, nuevaInstalada: true), m);
    expect(find.text('Ya usas Glaux nueva'), findsOneWidget);
    expect(find.text('Ir a Glaux'), findsNothing);
    expect(find.text('Empezar de cero'), findsNothing);
    await tester.tap(find.text('Desinstalar esta'));
    await tester.tap(find.text('Abrir Glaux nueva'));
    await tester.pumpAndSettle();
    expect(m.llamadas, ['desinstalar', 'abrirGlauxNueva']);
    expect(seguido, isEmpty); // nunca arranca la app (ni Supabase ni la Wi-Fi)
  });

  testWidgets('La de antes, ya mudada y sin la nueva: dice cómo recuperarla', (tester) async {
    await abrir(tester, const EstadoMudanza(puente: true, mudado: true), MudanzaFalsa());
    expect(find.textContaining('vuelve a instalarla'), findsOneWidget);
    expect(find.text('Abrir Glaux nueva'), findsNothing);
  });
}
