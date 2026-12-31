import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:app_estudios/escritorio/barras.dart';
import 'package:app_estudios/features/hoy/inicio_g.dart' show CirculosAbajo, PanelTop3;
import 'package:app_estudios/features/habitos/habitos_provider.dart' show habitosEnGlaux;
import 'package:app_estudios/features/habitos/tarjeta_ethia.dart' show claveAvisoEthia;
import 'package:app_estudios/features/horario/semana_page.dart' show VistaSemana;
import 'package:app_estudios/navegacion.dart' show Navegacion;
import 'package:app_estudios/features/pomodoro/pomodoro_page.dart' show PomodoroPage;
import 'package:app_estudios/features/pomodoro/pomodoro_provider.dart' show pomodoroProvider;
import 'package:app_estudios/app.dart';
import 'package:app_estudios/features/apuntes/archivos.dart';
import 'package:app_estudios/features/apuntes/modelos.dart';
import 'package:app_estudios/features/avisos/avisos_page.dart' show permisoAvisosProvider;
import 'package:app_estudios/core/datos_ejemplo.dart';
import 'package:app_estudios/features/horario/horario_provider.dart';
import 'package:app_estudios/features/horario/foto_horario_page.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/core/preferencias.dart';
import 'package:app_estudios/core/reloj.dart';
import 'package:app_estudios/datos/base_datos.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/examenes/dia_examen.dart';
import 'package:app_estudios/features/examenes/modelos.dart';
import 'package:app_estudios/widgets_android/widgets_android.dart';
import 'package:flutter/services.dart' show MethodChannel, SystemChannels;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda.dart';
import 'foto_simulada.dart';

// El aviso de «Llevar a Ethia» sale una sola vez: aquí ya se ha visto (su test lo quita).
const _conPerfil = {'perfil.nombre': 'Lucía', 'perfil.bienvenidaCompletada': true, claveAvisoEthia: true};

/// Arranca la app como en un móvil de 360 × 780 px, con una base de datos en memoria.
Future<BaseDatos> arrancar(
  WidgetTester tester, {
  Map<String, Object> guardado = _conPerfil,
  DateTime? ahora,
  bool conEjemplo = true,
  double alto = 780,
  ServicioWidgets? widgets,
  List<Override> mas = const [],
  Future<void> Function(BaseDatos db)? antes,
}) async {
  tester.view.physicalSize = Size(1080, alto * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(guardado);
  final prefs = await SharedPreferences.getInstance();
  // Base en memoria: no hace falta cerrarla (desaparece al acabar el test).
  final db = baseDatosDePrueba();
  if (conEjemplo) {
    await tester.runAsync(() => DatosEjemplo.cargarEnBaseDatos(Repositorio(db), hoy: ahora));
  }
  // Datos extra antes de abrir la app (con la app abierta, las escrituras
  // dentro de runAsync se quedan esperando).
  if (antes != null) await tester.runAsync(() => antes(db));
  await tester.pumpWidget(ProviderScope(
    overrides: [
      preferenciasProvider.overrideWithValue(prefs),
      if (widgets != null) widgetsProvider.overrideWithValue(widgets),
      baseDatosProvider.overrideWithValue(db),
      if (ahora != null) ahoraProvider.overrideWithValue(ahora),
      ...mas,
    ],
    child: const AppEstudios(),
  ));
  await tester.pump(const Duration(seconds: 1)); // pantalla de carga
  await tester.pumpAndSettle();
  return db;
}

/// Va a una sección por su nombre: en la barra lateral (tablet, PC) o desde los accesos de
/// Hoy (móvil). "Apuntes" y "Notas" están en Asignaturas (Notas en su propia página) y
/// "Yo" es "Tú".
Future<void> irAPestana(WidgetTester tester, String nombre) async {
  final seccion = switch (nombre) {
    'Apuntes' || 'Notas' || 'Estudiar' => 'Asignaturas',
    'Yo' => 'Tú',
    _ => nombre,
  };
  final lateral = find.byType(BarraLateral);
  if (lateral.evaluate().isNotEmpty) {
    await tester.tap(find.descendant(of: lateral, matching: find.text(seccion)).first);
    await tester.pumpAndSettle();
  } else {
    tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
    await tester.pumpAndSettle();
    if (seccion != 'Hoy') {
      // Los botones fijos de abajo (Semana, Apuntes, Tú, Ajustes); «Apuntes» abre Asignaturas.
      final pista = seccion == 'Asignaturas' ? 'Apuntes' : seccion;
      await tester.tap(find.descendant(of: find.byType(CirculosAbajo), matching: find.byTooltip(pista)));
      await tester.pumpAndSettle();
    }
  }
  if (nombre == 'Notas') {
    await tester.tap(find.text('Notas').last);
    await tester.pumpAndSettle();
  }
}

void main() {
  setUpAll(() => initializeDateFormatting(kLocale));

  testWidgets('Primera vez: bienvenida → nombre → Hoy invita a poner el horario', (tester) async {
    await arrancar(tester, guardado: const {}, ahora: DateTime(2026, 10, 13, 10, 40), conEjemplo: false);

    expect(find.textContaining('Te doy la bienvenida'), findsOneWidget);
    // Recorre todos los pasos con "Siguiente" para comprobar que ninguno se desborda.
    while (find.text('Siguiente').evaluate().isNotEmpty) {
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
    }
    expect(find.text('¿Cómo te llamas?'), findsOneWidget);

    // Sin nombre, "Empezar" está desactivado.
    final empezar = find.widgetWithText(FilledButton, 'Empezar');
    expect(tester.widget<FilledButton>(empezar).onPressed, isNull);

    await tester.enterText(find.byType(TextField), 'Lucía');
    await tester.pump();
    await tester.tap(empezar);
    await tester.pumpAndSettle();

    expect(find.byTooltip('Tu día'), findsOneWidget); // el inicio
    expect(find.text('Pon tu horario'), findsOneWidget);
  });

  testWidgets('Con horario: la clase de ahora (y sin hábitos: viven en Ethia)', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 13, 10, 40));
    expect(find.text('Filosofía'), findsOneWidget); // clase de las 10:40 del martes
    if (habitosEnGlaux) {
      await tester.scrollUntilVisible(find.text('Hábitos de hoy'), 300, scrollable: find.byType(Scrollable).first);
      expect(find.text('Hábitos de hoy'), findsOneWidget);
    } else {
      expect(find.text('Hábitos de hoy', skipOffstage: false), findsNothing);
    }
  });

  testWidgets('De noche: plan de esta noche, mañana y media; abre el Pomodoro', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 13, 21, 30), alto: 2000);

    expect(find.text('Para esta noche'), findsOneWidget);
    expect(find.text('Examen de Física'), findsWidgets); // examen de ejemplo de mañana
    // Con el examen mañana, lo grande de arriba es lo que toca estudiar.
    expect(find.bySemanticsLabel(RegExp(r'^Hoy toca\. Física')), findsOneWidget);

    await tester.tap(find.text('Empezar Pomodoro'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Sesión 1 de'), findsOneWidget); // el Foco
    expect(find.bySemanticsLabel(RegExp('^Concentración')), findsOneWidget);
  });

  testWidgets('Pegar el mensaje de la delegada y verlo en Tareas', (tester) async {
    // Pantalla alta para ver las tres tarjetas a la vez.
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 12, 18), alto: 1500); // lunes por la tarde
    await tester.tap(find.byTooltip('Pegar recordatorios'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byType(TextField),
      'Dorina: RECORDATORIOS: 1. Estudiar química  2. trabajo de física ( parejas)  3. TRAER DINERO BANDA!',
    );
    await tester.pumpAndSettle();
    expect(find.text('He encontrado 3 cosas'), findsOneWidget);
    expect(find.text('Parejas'), findsOneWidget);
    expect(find.text('Traer dinero banda!'), findsOneWidget);

    await tester.tap(find.text('Añadir 3 tareas'));
    await tester.pumpAndSettle();

    // Lleva a Semana → Tareas con las tres tareas nuevas.
    expect(find.text('Añadidas 3 tareas'), findsOneWidget);
    expect(find.text('Estudiar química'), findsOneWidget);
    final guardadas = await tester.runAsync(() => db.select(db.tareas).get());
    expect(guardadas!.where((t) => t.origen == 'whatsapp'), hasLength(3));
  });

  testWidgets('Desde cero: crear asignatura y ponerla en el horario', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 13, 12), conEjemplo: false);
    await irAPestana(tester, 'Semana');
    expect(find.text('Pon tu horario'), findsOneWidget);

    await tester.tap(find.text('Añadir asignatura'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Biología');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    // Ya hay asignaturas: aparece el horario del martes con huecos libres.
    expect(find.text('Martes'), findsOneWidget);
    await tester.tap(find.text('Añadir clase').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Biología').last);
    await tester.enterText(find.byType(TextField), 'Aula 3');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Aula 3'), findsOneWidget);
  });

  testWidgets('Notas: fijar objetivo, añadir una nota y ver la media del curso', (tester) async {
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 13, 12), alto: 1600);
    await irAPestana(tester, 'Notas');
    expect(find.text('Media de la 1.ª evaluación'), findsOneWidget);
    expect(find.text('7,8'), findsOneWidget); // media general de ejemplo

    await tester.tap(find.text('Fijar objetivo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Objetivo 8,0'), findsOneWidget);

    // Nueva nota de Física en la 2.ª evaluación, escrita con coma.
    await tester.tap(find.byTooltip('Nueva nota'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elige la asignatura'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Física').last);
    await tester.pumpAndSettle();
    final campos = find.byType(TextField);
    await tester.enterText(campos.at(0), 'Examen de dinámica');
    await tester.enterText(campos.at(1), '9,5');
    await tester.tap(find.text('2.ª ev.'));
    await tester.pumpAndSettle();
    // En la 2.ª evaluación no hay notas con peso: se propone "Igual que las demás".
    expect(find.textContaining('todos los exámenes cuentan igual'), findsOneWidget);
    await tester.tap(find.text('Con su peso (%)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(2), '100');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final guardadas = await tester.runAsync(() => db.select(db.notas).get());
    final nueva = guardadas!.singleWhere((n) => n.descripcion == 'Examen de dinámica');
    expect((nueva.valor, nueva.peso, nueva.evaluacion), (9.5, 100.0, 2));

    // En "Final", Física es la media de sus dos evaluaciones: (7,08 + 9,5) / 2 = 8,29.
    await tester.tap(find.text('Final'));
    await tester.pumpAndSettle();
    expect(find.text('Media del curso'), findsOneWidget);
    expect(find.text('8,3'), findsOneWidget);
  });

  testWidgets('Notas: una nota sin peso se guarda y cuenta igual que las demás', (tester) async {
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 13, 12), alto: 1600);
    await irAPestana(tester, 'Notas');
    await tester.tap(find.byTooltip('Nueva nota'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elige la asignatura'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Física').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('3.ª ev.'));
    await tester.pumpAndSettle();
    final campos = find.byType(TextField);
    expect(campos, findsNWidgets(2)); // sin campo de peso
    await tester.enterText(campos.at(0), 'Control 1');
    await tester.enterText(campos.at(1), '6');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();

    final guardadas = await tester.runAsync(() => db.select(db.notas).get());
    final nueva = guardadas!.singleWhere((n) => n.descripcion == 'Control 1');
    expect((nueva.valor, nueva.peso, nueva.evaluacion), (6.0, 0.0, 3));
  });

  testWidgets('Hábitos: ahora viven en Ethia (una tarjeta en Hoy para llevarlos, sin pestaña en Semana)', (tester) async {
    await arrancar(
      tester,
      ahora: DateTime(2026, 10, 14, 12),
      alto: 2400,
      guardado: const {'perfil.nombre': 'Lucía', 'perfil.bienvenidaCompletada': true},
    );
    expect(find.text('Tus hábitos ahora viven en Ethia'), findsOneWidget);
    expect(find.text('Llevar a Ethia'), findsOneWidget);
    await tester.tap(find.text('Ya los tengo'));
    await tester.pumpAndSettle();
    expect(find.text('Tus hábitos ahora viven en Ethia'), findsNothing);
    final p = ProviderScope.containerOf(tester.element(find.byType(Navegacion, skipOffstage: false))).read(preferenciasProvider);
    expect(p.getBool(claveAvisoEthia), isTrue);

    await irAPestana(tester, 'Semana');
    expect(find.descendant(of: find.byType(SegmentedButton<VistaSemana>), matching: find.text('Hábitos')), findsNothing);
    expect(find.descendant(of: find.byType(SegmentedButton<VistaSemana>), matching: find.text('Exámenes')), findsOneWidget);
  }, skip: habitosEnGlaux);

  testWidgets('Llevar a Ethia: se lo pide a Android (Ethia o la Kosmia de antes) y, si no hay ninguna, los deja copiados', (tester) async {
    // Lo que contesta MainActivity.kt: 'falta' (no hay ninguna), 'abrir' (una Kosmia de antes del intent).
    final llamadas = <String>[];
    var respuesta = 'falta';
    const canalCompartir = MethodChannel('glaux/compartir');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(canalCompartir, (llamada) async {
      llamadas.add(llamada.method);
      return switch (llamada.method) {
        'llevarAEthia' => respuesta,
        'abrirEthia' => true,
        _ => null,
      };
    });
    String? copiado;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (llamada) async {
      if (llamada.method == 'Clipboard.setData') copiado = (llamada.arguments as Map)['text'] as String?;
      return null;
    });
    addTearDown(() {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(canalCompartir, null);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
    await arrancar(
      tester,
      ahora: DateTime(2026, 10, 14, 12),
      alto: 2400,
      guardado: const {'perfil.nombre': 'Lucía', 'perfil.bienvenidaCompletada': true},
    );

    await tester.tap(find.text('Llevar a Ethia'));
    await tester.pumpAndSettle();
    expect(llamadas, contains('llevarAEthia'));
    expect(llamadas, isNot(contains('abrirEthia')));
    expect(find.textContaining('No encuentro Ethia en este aparato'), findsOneWidget);
    expect((jsonDecode(copiado!) as Map)['formato'], 'glaux.habitos');
    expect(find.text('Tus hábitos ahora viven en Ethia'), findsOneWidget); // no llegaron: la tarjeta sigue

    respuesta = 'abrir';
    copiado = null;
    await tester.tap(find.text('Llevar a Ethia'));
    await tester.pumpAndSettle();
    expect(llamadas.where((m) => m == 'llevarAEthia'), hasLength(2));
    expect(llamadas.last, 'abrirEthia');
    expect(find.text('Copiados. En Ethia: Traer y llevar › Importar.'), findsOneWidget);
    expect(copiado, isNotNull);
    expect(find.text('Tus hábitos ahora viven en Ethia'), findsNothing);
  }, skip: habitosEnGlaux);

  testWidgets('Hábitos: crear uno desde Semana y marcarlo en Hoy', skip: !habitosEnGlaux, (tester) async {
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 14, 12), conEjemplo: false, alto: 1500);
    expect(find.text('Aún no tienes hábitos.'), findsOneWidget);

    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Hábitos'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Beber agua')); // una de las ideas para empezar
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Todos los días'), findsOneWidget);
    expect(find.text('Esta semana'), findsOneWidget);

    await irAPestana(tester, 'Hoy');
    expect(find.text('Beber agua'), findsOneWidget);
    expect(find.text('0 de 1'), findsOneWidget);

    await tester.tap(find.text('Beber agua'));
    await tester.pumpAndSettle();
    expect(find.text('1 de 1'), findsOneWidget);
    final registros = await tester.runAsync(() => db.select(db.registrosHabito).get());
    expect(registros!.single.borrado, isFalse);
  });

  testWidgets('Pomodoro: empezar y pausar', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 13, 21, 30), alto: 2000);
    await tester.tap(find.text('Empezar Pomodoro'));
    await tester.pumpAndSettle();
    expect(find.text('25:00'), findsOneWidget);
    // Ya estamos en el Pomodoro, estudiando para el examen del plan de esta noche.
    expect(find.text('Estudiando para'), findsOneWidget);
    expect(find.text('Examen de Física'), findsOneWidget);
    expect(find.text('Física'), findsOneWidget); // asignatura del plan de esta noche

    await tester.tap(find.bySemanticsLabel('Empezar'));
    await tester.pump();
    expect(find.textContaining('Puedes salir de la app'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Pausar'));
    await tester.pump();
    expect(find.bySemanticsLabel('Seguir'), findsOneWidget);
  });

  testWidgets('Las pestañas y las pantallas de Semana se abren sin errores', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 17, 11)); // sábado
    // Sábado: sin clase, lo grande de arriba es lo que toca (el examen del lunes).
    expect(find.bySemanticsLabel(RegExp(r'^Hoy toca\. ')), findsOneWidget);

    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Tareas'));
    await tester.pumpAndSettle();
    expect(find.text('Pegar recordatorios'), findsOneWidget);

    for (final opcion in ['Asignaturas', 'Horas y recreos', 'Días sin clase']) {
      await tester.tap(find.byTooltip('Más opciones'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(opcion).last);
      await tester.pumpAndSettle();
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
    }

    for (final pestana in ['Notas', 'Yo']) {
      await irAPestana(tester, pestana);
    }
    await tester.scrollUntilVisible(find.text('Logros'), 200);
    expect(find.text('Logros'), findsOneWidget);
    // Ajustes ya no está en Tú: es el último de los círculos de abajo de Hoy.
    await irAPestana(tester, 'Hoy');
    await tester.tap(find.descendant(of: find.byType(CirculosAbajo), matching: find.byTooltip('Ajustes')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Borrar todos los datos'), 200);
    expect(find.text('Borrar todos los datos'), findsOneWidget);
  });

  testWidgets('Ajustes: se abre la copia de seguridad', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 18));
    // Ajustes es el último de los círculos fijos de abajo de Hoy.
    await tester.tap(find.descendant(of: find.byType(CirculosAbajo), matching: find.byTooltip('Ajustes')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Copia de seguridad'), 200);
    await tester.ensureVisible(find.text('Copia de seguridad'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copia de seguridad'));
    await tester.pumpAndSettle();
    expect(find.text('Guardar una copia'), findsOneWidget);
    expect(find.text('Todavía no has guardado ninguna copia'), findsOneWidget);
  });

  testWidgets('Exámenes: desde Hoy se abre el calendario y se ve un día', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 1500);
    await tester.tap(find.bySemanticsLabel(RegExp('^Examen de ')));
    await tester.pumpAndSettle();
    expect(find.text('Próximos exámenes'), findsOneWidget);
    expect(find.text('Octubre de 2026'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel(RegExp('^Lunes, 19 de octubre')));
    await tester.pumpAndSettle();
    expect(find.text('Ejercicios de integrales'), findsOneWidget);
    expect(find.text('Próximos exámenes'), findsNothing);

    await tester.tap(find.byTooltip('Mes siguiente'));
    await tester.pumpAndSettle();
    expect(find.text('Noviembre de 2026'), findsOneWidget);
    expect(find.text('Próximos exámenes'), findsOneWidget); // al cambiar de mes se quita el día elegido
  });

  testWidgets('Asignaturas: desde el horario se borra una y se deshace', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 2600);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Tus asignaturas'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Toca una asignatura para cambiar'), findsOneWidget);

    await tester.tap(find.text('Física'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Borrar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Borrar Física?'), findsOneWidget);
    expect(find.textContaining('Se quitará del horario'), findsOneWidget);
    await tester.tap(find.text('Borrar').last);
    await tester.pumpAndSettle();
    expect(find.text('Física'), findsNothing);
    expect(find.text('Borrada: Física'), findsOneWidget);

    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(find.text('Física'), findsOneWidget);
  });

  testWidgets('Horas: los martes con clases de 45 minutos', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 13, 9), alto: 2600); // martes
    await irAPestana(tester, 'Semana');
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Horas y recreos').last);
    await tester.pumpAndSettle();
    expect(find.text('Como siempre'), findsNWidgets(5));

    await tester.tap(find.text('Martes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menos').first); // 55 → 50
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menos').first); // 50 → 45
    await tester.pumpAndSettle();
    expect(find.text('45 min'), findsOneWidget);
    expect(find.text('de 8:30 a 13:30'), findsOneWidget);

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    expect(find.text('8:30 – 13:30 · clases de 45 min'), findsOneWidget);
    expect(find.text('Como siempre'), findsNWidgets(4));

    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    // En el horario del martes: el aviso de horario especial y la 2.ª clase a las 9:15.
    expect(find.textContaining('Horario especial'), findsOneWidget);
    expect(find.text('9:15'), findsWidgets);
  });

  testWidgets('Hora de entrada: se elige girando la rueda o con un atajo', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 13, 9), alto: 2600);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Horas y recreos').last);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Hora de entrada'));
    await tester.pumpAndSettle();
    expect(find.text('¿A qué hora entras?'), findsOneWidget);
    // Una hora más: la rueda de las horas sube un número.
    await tester.drag(find.byKey(const ValueKey('rueda-horas')), const Offset(0, -52));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Poner a las 9:30'));
    await tester.pumpAndSettle();
    expect(find.text('de 9:30 a 15:30'), findsOneWidget);

    await tester.tap(find.text('Hora de entrada'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('8:15'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Poner a las 8:15'));
    await tester.pumpAndSettle();
    expect(find.text('de 8:15 a 14:15'), findsOneWidget);
  });

  testWidgets('Diario de clase: escribir lo de hoy, cambiarlo y borrarlo', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 2600);
    await irAPestana(tester, 'Apuntes');
    await tester.tap(find.text('Física'));
    await tester.pumpAndSettle();
    expect(find.text('DIARIO DE CLASE'), findsOneWidget);
    await tester.tap(find.text('Escribir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tema 4: leyes de Newton');
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Tema 4: leyes de Newton'), findsOneWidget);
    expect(find.text('Hoy'), findsWidgets);
    // Escribir otra vez el mismo día cambia la de hoy (no hace otra).
    await tester.tap(find.text('Escribir'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tema 4: leyes de Newton y ejercicios 3 a 7');
    await tester.pump();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Tema 4: leyes de Newton'), findsNothing);
    expect(find.text('Tema 4: leyes de Newton y ejercicios 3 a 7'), findsOneWidget);
    // Se borra desde la propia entrada.
    await tester.tap(find.text('Tema 4: leyes de Newton y ejercicios 3 a 7'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Borrar'));
    await tester.pumpAndSettle();
    expect(find.text('Tema 4: leyes de Newton y ejercicios 3 a 7'), findsNothing);
    expect(find.textContaining('Apunta qué se dio en cada clase'), findsOneWidget);
  });

  testWidgets('Apuntes: un bloque con temas dentro y marcar uno como estudiado', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 2600);
    await irAPestana(tester, 'Apuntes');
    await tester.tap(find.text('Física'));
    await tester.pumpAndSettle();
    // En Glaux, la asignatura tiene su página: sus apuntes están en «Apuntes».
    await tester.tap(find.text('Apuntes'));
    await tester.pumpAndSettle();
    // Un bloque...
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bloque o carpeta'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Bloque 1');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bloque 1'));
    await tester.pumpAndSettle();
    // ...con dos temas dentro.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Temas'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Cinemática\nDinámica');
    await tester.pump();
    await tester.tap(find.text('Añadir 2 temas'));
    await tester.pumpAndSettle();
    expect(find.text('0 de 2 temas estudiados'), findsOneWidget);

    await tester.tap(find.text('Estudiado').first);
    await tester.pumpAndSettle();
    expect(find.text('1 de 2 temas estudiados'), findsOneWidget);
    expect(find.textContaining('1.er repaso mañana'), findsOneWidget);

    // En la asignatura se ve el bloque con sus temas.
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('2 temas · 0 archivos'), findsOneWidget);

    // Borrar el bloque desde su propia pantalla: se cierra y se puede deshacer.
    await tester.tap(find.text('Bloque 1'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Opciones de la carpeta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Borrar'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Opciones de la carpeta'), findsNothing); // ya no está en el bloque borrado
    expect(find.text('Bloque 1'), findsNothing);
    expect(find.textContaining('Borrada «Bloque 1»'), findsOneWidget);
    await tester.tap(find.text('Deshacer'));
    await tester.pumpAndSettle();
    expect(find.text('Bloque 1'), findsOneWidget);
  });

  testWidgets('Apuntes: un PDF guardado en un tema se ve en el tema y en «Seguir leyendo»', (tester) async {
    final raiz = Directory.systemTemp.createTempSync('lucero_apuntes');
    addTearDown(() => raiz.deleteSync(recursive: true));
    ResultadoGuardar? r;
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 2000, antes: (db) async {
      final repo = Repositorio(db);
      await repo.anadirTemas('ing', ['Vocabulario de playa']);
      final temaId = (await db.select(db.temas).get()).firstWhere((t) => t.titulo == 'Vocabulario de playa').id;
      r = await ServicioArchivos(repo, raiz: () async => raiz).guardar(
        [ArchivoNuevo(nombre: 'beach vocabulary.pdf', bytes: Uint8List.fromList(utf8.encode('%PDF-1.4 falso')))],
        Sitio(asignaturaId: 'ing', temaId: temaId),
      );
      await repo.guardarLectura(r!.guardados.single.id, pagina: 3, paginas: 10);
    });
    expect(r!.guardados.single.nombre, 'beach vocabulary');
    await irAPestana(tester, 'Apuntes');
    expect(find.text('SEGUIR LEYENDO'), findsOneWidget);
    expect(find.text('beach vocabulary'), findsOneWidget);
    expect(find.textContaining('pág. 3 de 10'), findsOneWidget);

    await tester.tap(find.text('Inglés'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apuntes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vocabulario de playa'));
    await tester.pumpAndSettle();
    expect(find.text('beach vocabulary'), findsOneWidget);
  });

  testWidgets('Pomodoro con una tarea: se tacha desde el temporizador', (tester) async {
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 2600);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Tareas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Estudiar con Pomodoro').first);
    await tester.pumpAndSettle();
    expect(find.text('Estudiando para'), findsOneWidget);
    expect(find.text('Examen de Física'), findsOneWidget);

    await tester.tap(find.text('¡Hecha!'));
    await tester.pumpAndSettle();
    expect(find.textContaining('tachada'), findsOneWidget);
    expect(find.text('Estudiando para'), findsNothing);
    final tarea = await tester.runAsync(() => (db.select(db.tareas)..where((t) => t.id.equals('e1'))).getSingle());
    expect(tarea!.hecha, isTrue);
  });

  testWidgets('Subtareas: una tarea dividida en pasos', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 2600);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Tareas'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Nueva tarea'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Trabajo de Física');
    await tester.enterText(find.widgetWithText(TextField, 'Divídela en pasos (p. ej. Buscar información)'), 'Buscar información');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Añadir otro paso'), 'Redactar');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Pasos · 0 de 2'), findsOneWidget);
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('0/2 pasos'), findsOneWidget);
  });

  testWidgets('Modo exámenes: Hoy lo sugiere y, activado, solo enseña lo que toca estudiar', (tester) async {
    // Miércoles por la mañana: el ejemplo tiene exámenes el jueves y el martes siguiente.
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 10), alto: 2600);
    expect(find.text('Tienes 2 exámenes en los próximos 7 días'), findsOneWidget);
    await tester.tap(find.text('Activar'));
    await tester.pumpAndSettle();
    expect(find.text('Modo exámenes'), findsOneWidget);
    expect(find.text('Toca estudiar'), findsOneWidget);
    expect(find.byType(PanelTop3), findsNothing); // lo del día normal no sale

    await tester.tap(find.text('Salir'));
    await tester.pumpAndSettle();
    expect(find.text('Toca estudiar'), findsNothing);
    expect(find.byType(PanelTop3), findsOneWidget);
  });

  testWidgets('Hoy: la tarjeta de activar los avisos se va al usarla', (tester) async {
    await arrancar(
      tester,
      ahora: DateTime(2026, 10, 13, 10, 40),
      alto: 3000,
      mas: [permisoAvisosProvider.overrideWith((ref) async => false)],
    );
    expect(find.text('Ahora no'), findsOneWidget); // activar los avisos
    await tester.tap(find.text('Ahora no'));
    await tester.pumpAndSettle();
    expect(find.text('Ahora no'), findsNothing);
  });

  testWidgets('Deslizar para borrar una tarea y una nota: se van al momento y se pueden recuperar', (tester) async {
    Future<void> esperarBase() async {
      for (var i = 0; i < 5; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
    }

    await arrancar(tester, ahora: DateTime(2026, 10, 13, 10, 40), alto: 2600);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Tareas'));
    await tester.pumpAndSettle();
    expect(find.text('Estudiar formulación'), findsOneWidget);
    await tester.drag(find.text('Estudiar formulación'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await esperarBase();
    expect(tester.takeException(), isNull);
    expect(find.text('Estudiar formulación'), findsNothing);
    expect(find.text('Borrada: Estudiar formulación'), findsOneWidget);
    await tester.tap(find.text('Deshacer'));
    await esperarBase();
    expect(find.text('Estudiar formulación'), findsOneWidget);

    await irAPestana(tester, 'Notas');
    await tester.tap(find.text('Física'));
    await tester.pumpAndSettle();
    await tester.drag(find.text('Prácticas'), const Offset(-600, 0));
    await tester.pumpAndSettle();
    await esperarBase();
    expect(tester.takeException(), isNull);
    expect(find.text('Prácticas'), findsNothing);
    expect(find.text('Nota borrada: Prácticas'), findsOneWidget);
    await tester.tap(find.text('Deshacer'));
    await esperarBase();
    expect(find.text('Prácticas'), findsOneWidget);
  });

  testWidgets('Modo exámenes: «No, gracias» quita la sugerencia en el momento', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 10), alto: 2600);
    expect(find.text('Tienes 2 exámenes en los próximos 7 días'), findsOneWidget);
    await tester.tap(find.text('No, gracias'));
    await tester.pumpAndSettle();
    expect(find.text('Tienes 2 exámenes en los próximos 7 días'), findsNothing);
  });

  testWidgets('Qué llevar al examen de mañana: se marca con un toque', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 18), alto: 2600);
    expect(find.textContaining('Para el examen de mañana de Física, lleva:'), findsOneWidget);
    for (final cosa in listaLlevarPorDefecto) {
      await tester.tap(find.text(cosa));
      await tester.pumpAndSettle();
    }
    expect(find.text('¡Lo tienes todo listo para el examen de mañana!'), findsOneWidget);
  });

  testWidgets('Qué tal te ha salido: cara, nota esperada y se tacha el examen', (tester) async {
    // Jueves por la tarde: el examen de Física de esta mañana ya está hecho.
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 15, 17), alto: 2600);
    await tester.runAsync(() => Repositorio(db).guardarTarea(Tarea(
          id: 'hoy',
          tipo: TipoTarea.examen,
          titulo: 'Examen de Física',
          asignaturaId: 'fis',
          fecha: DateTime(2026, 10, 15),
        )));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué tal el examen de Física?'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Bien').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué tal el examen de Física?'), findsNothing);
    final hecho = await tester.runAsync(() => (db.select(db.tareas)..where((t) => t.id.equals('hoy'))).getSingle());
    expect((hecho!.sensacion, hecho.hecha), (4, true));
  });

  testWidgets('Pegar un cambio de fecha mueve el examen que ya tienes', (tester) async {
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 14, 10), alto: 2600);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Tareas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pegar recordatorios'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'El examen de física se pasa al viernes');
    await tester.pumpAndSettle();
    expect(find.textContaining('Cambio de fecha: «Examen de Física»'), findsOneWidget);
    await tester.tap(find.text('Cambiar 1 fecha'));
    await tester.pumpAndSettle();
    expect(find.text('1 cambiada de fecha'), findsOneWidget);
    final e1 = await tester.runAsync(() => (db.select(db.tareas)..where((t) => t.id.equals('e1'))).getSingle());
    expect(e1!.fecha, DateTime(2026, 10, 16));
    final todas = await tester.runAsync(() => db.select(db.tareas).get());
    expect(todas!.where((t) => t.titulo.contains('física')), isEmpty); // no se ha duplicado
  });

  testWidgets('Resumen para el grupo: se abre desde Semana', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 10), alto: 2600);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resumen para el grupo'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Semana del 12 al 16 de octubre'), findsOneWidget);
    expect(find.textContaining('📝 Examen de Física'), findsOneWidget);
  });

  testWidgets('EBAU: nota de acceso y una carrera con su nota de corte', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 2600);
    await irAPestana(tester, 'Notas');
    await tester.tap(find.text('Calculadora EBAU'));
    await tester.pumpAndSettle();
    final campos = find.byType(TextField);
    for (final (i, nota) in ['8', '7', '6', '8', '9'].indexed) {
      await tester.enterText(campos.at(i), nota);
    }
    await tester.pumpAndSettle();
    expect(find.text('7,800'), findsOneWidget);

    await tester.tap(find.text('Añadir carrera'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Carrera (p. ej. Medicina)'), 'Biotecnología');
    await tester.enterText(find.widgetWithText(TextField, 'Nota de corte (sobre 14)'), '7,5');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Biotecnología'), findsOneWidget);
    expect(find.text('¡Te llega! Te sobran 0,30'), findsOneWidget);
  });

  testWidgets('Boletín de la evaluación', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 2600);
    await irAPestana(tester, 'Notas');
    await tester.tap(find.text('Boletín'));
    await tester.pumpAndSettle();
    expect(find.text('Boletín · 1.ª evaluación'), findsOneWidget);
    expect(find.text('Media'), findsOneWidget);
    expect(find.text('Lucía'), findsOneWidget);
  });

  testWidgets('Sueño: Hoy pregunta por la mañana y se apunta en un momento', (tester) async {
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 14, 8, 15), alto: 2600);
    expect(find.text('¿Qué tal has dormido?'), findsOneWidget);
    await tester.tap(find.text('Apuntar'));
    await tester.pumpAndSettle();
    expect(find.text('Has dormido 8 h'), findsOneWidget); // 23:30 → 7:30 por defecto
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué tal has dormido?'), findsNothing);
    final noches = await tester.runAsync(() => db.select(db.suenos).get());
    expect(noches!.single.levantarse, 7 * 60 + 30);
  });

  testWidgets('Tu progreso: elegir el reto de la semana y beber agua', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 18), alto: 3200);
    await irAPestana(tester, 'Yo');
    await tester.tap(find.text('Tu progreso'));
    await tester.pumpAndSettle();
    expect(find.text('Elige un reto para esta semana:'), findsOneWidget);
    await tester.tap(find.text('5 noches sin móvil antes de dormir'));
    await tester.pumpAndSettle();
    expect(find.text('0/5'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Miércoles: sin hacer'));
    await tester.pumpAndSettle();
    expect(find.text('1/5'), findsOneWidget);

    expect(find.text('Agua: 0 de 8 vasos'), findsOneWidget);
    await tester.tap(find.byTooltip('Un vaso más'));
    await tester.pumpAndSettle();
    expect(find.text('Agua: 1 de 8 vasos'), findsOneWidget);
  });

  testWidgets('Extraescolares: se añaden desde el horario y salen en Hoy', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 3000); // miércoles
    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Añadir extraescolar (academia, deporte...)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Qué es (academia de inglés, fútbol...)'), 'Academia de inglés');
    await tester.ensureVisible(find.text('Guardar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Academia de inglés'), findsOneWidget);
    expect(find.text('17:00 – 18:30'), findsOneWidget);

    await irAPestana(tester, 'Hoy');
    expect(find.text('Academia de inglés'), findsOneWidget);

    // Al borrarla, el aviso con "Deshacer" se va solo a los pocos segundos.
    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Academia de inglés'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Borrar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Borrar'));
    await tester.pumpAndSettle();
    expect(find.text('Borrada: Academia de inglés'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('Pasar el horario por QR y como imagen', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 2600);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pasar mi horario (QR)'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Código QR con tu horario'), findsOneWidget);
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Horario como imagen'));
    await tester.pumpAndSettle();
    expect(find.text('Horario de Lucía'), findsOneWidget);
  });

  testWidgets('Hábitos marcados en el widget pasan a la app al abrirla', (tester) async {
    final widgets = ServicioWidgetsNulo()..pendientes = '{"2026-10-14": {"h2": true}}';
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 2600, widgets: widgets);
    final registros = await tester.runAsync(() => db.select(db.registrosHabito).get());
    expect(
      registros!.where((r) => r.habitoId == 'h2' && !r.borrado).map((r) => r.fecha),
      contains(DateTime(2026, 10, 14)),
    );
    expect(widgets.pendientes, isNull); // la cola se vacía
  });

  testWidgets('Enlaces de los widgets y de Elysium: abren su pantalla y el Pomodoro obedece', (tester) async {
    // Llegan con la app abierta (el enlace de arranque solo cuenta en el primer test del archivo).
    final widgets = ServicioWidgetsNulo();
    // Al arrancar, «Compartir» pregunta a Android antes de escuchar los enlaces: aquí contesta esto.
    const canalCompartir = MethodChannel('glaux/compartir');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(canalCompartir, (_) async => null);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(canalCompartir, null));
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), widgets: widgets);
    // Con el Pomodoro en marcha la pantalla no para de moverse: se avanza a mano.
    Future<void> llegar(String enlace) async {
      widgets.enlacesPrueba.add(Uri.parse(enlace));
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
    }

    // Uri pasa la ruta a minúsculas: «glaux://nuevaTarea» llega como «nuevatarea».
    await llegar('glaux://nuevaTarea');
    expect(find.text('Deberes (p. ej. ejercicios 4 y 5)'), findsOneWidget);

    final pomodoro = ProviderScope.containerOf(tester.element(find.byType(Navegacion, skipOffstage: false)));
    await llegar('glaux://pomodoro?accion=empezar');
    expect(find.byType(PomodoroPage), findsOneWidget);
    expect(pomodoro.read(pomodoroProvider).enMarcha, isTrue);
    await llegar('glaux://pomodoro?accion=pausar');
    expect(pomodoro.read(pomodoroProvider).enPausa, isTrue);
    await llegar('glaux://pomodoro?accion=parar');
    expect(pomodoro.read(pomodoroProvider).enMarcha || pomodoro.read(pomodoroProvider).enPausa, isFalse);
  });

  testWidgets('Horario desde una foto: aclarar lo leído y ponerlo', (tester) async {
    final casillas = [for (final f in clasesFoto) f == null ? null : [...f]];
    casillas[4]![4] = 'PROY';
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 14, 18), alto: 2600, mas: [
      lectorFotosProvider.overrideWithValue(LectorFalso(foto(casillas: casillas, horas: horasFoto))),
    ]);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Horario desde una foto'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Elegir de la galería'));
    await tester.pumpAndSettle();
    expect(find.text('He leído 30 clases'), findsOneWidget);
    expect(find.textContaining('6 clases de 55 min'), findsOneWidget);

    // "PROY" no lo entiende: se aclara escribiendo el nombre.
    await tester.tap(find.bySemanticsLabel(RegExp('^Leído PROY')));
    await tester.pumpAndSettle();
    expect(find.text('¿Qué pone en «PROY»?'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Proyecto de investigación');
    await tester.tap(find.byTooltip('Usar este nombre'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel('Leído PROY: Proyecto de investigación'), findsOneWidget);

    await tester.tap(find.text('Poner este horario'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cambiar')); // ya tenía horario
    await tester.pumpAndSettle();

    final (clases, asignaturas) = (await tester.runAsync(() async => (
          await (db.select(db.clases)..where((c) => c.borrado.equals(false))).get(),
          await (db.select(db.asignaturas)..where((a) => a.borrado.equals(false))).get(),
        )))!;
    expect(clases, hasLength(30));
    final nombres = {for (final a in asignaturas) a.id: a.nombre};
    // "LCL" es tu "Lengua y Literatura" (la de los datos de ejemplo), no una nueva.
    expect(nombres.values, containsAll(['Proyecto de investigación', 'Lengua y Literatura', 'Física y Química']));
    expect(nombres.values, isNot(contains('Lengua Castellana y Literatura')));
    final viernes4 = clases.singleWhere((c) => c.diaSemana == 5 && c.franja == 3);
    expect(nombres[viernes4.asignaturaId], 'Proyecto de investigación');
    final miercolesUltima = clases.singleWhere((c) => c.diaSemana == 3 && c.franja == 5);
    expect(miercolesUltima.aula, 'Aula 3');
    final jornada = ProviderScope.containerOf(tester.element(find.byType(Navegacion, skipOffstage: false))).read(jornadaProvider);
    expect((jornada.entrada, jornada.duracionClase, jornada.numClases), (8 * 60 + 30, 55, 6));
  });

  testWidgets('Semana › Hábitos: marcar un día de la semana y ver la anterior', skip: !habitosEnGlaux, (tester) async {
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 14, 12), alto: 1500);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Hábitos'));
    await tester.pumpAndSettle();
    expect(find.text('Esta semana'), findsOneWidget);
    // Cuántos días marcados hay (los desmarcados se quedan como borrados).
    Future<int> marcados() async =>
        (await tester.runAsync(() => (db.select(db.registrosHabito)..where((r) => r.borrado.equals(false))).get()))!.length;
    final antes = await marcados();
    // Un lunes 12 de un hábito: se marca (o se desmarca si ya lo estaba).
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Lunes 12: ')).first);
    await tester.pumpAndSettle();
    final despues = await marcados();
    expect(despues, isNot(antes));
    // Los días que aún no han llegado no se pueden marcar.
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Viernes 16: ')).first);
    await tester.pumpAndSettle();
    expect(await marcados(), despues);
    expect(find.text('Guardar'), findsNothing); // y no abre el editor del hábito
    await tester.tap(find.byTooltip('Semana anterior'));
    await tester.pumpAndSettle();
    expect(find.text('La semana pasada'), findsOneWidget);
  });

  testWidgets('Semana › Horario: la semana entera en cuadrícula', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 13, 10, 40), alto: 1500);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.byTooltip('Toda la semana'));
    await tester.pumpAndSettle();
    expect(find.text('Mates II'), findsWidgets);
    expect(find.text('Recreo'), findsWidgets);
    // Tocar una clase abre la hoja para cambiarla.
    await tester.tap(find.bySemanticsLabel(RegExp(r'^Martes, 10:20: ')));
    await tester.pumpAndSettle();
    expect(find.text('Filosofía'), findsWidgets);
  });

  testWidgets('Apuntes: crear un tema con «+ Tema» y ordenar los temas', (tester) async {
    final db = await arrancar(tester, ahora: DateTime(2026, 10, 13, 21, 30), alto: 1500, antes: (db) async {
      await Repositorio(db).anadirTemas('fis', ['Tema 1: Carga', 'Tema 2: Campo']);
    });
    await irAPestana(tester, 'Apuntes');
    await tester.tap(find.text('Física'));
    await tester.pumpAndSettle();
    // En Glaux, la asignatura tiene su página: sus apuntes están en «Apuntes».
    await tester.tap(find.text('Apuntes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tema').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Tema 3: Potencial');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(find.text('Tema 3: Potencial'), findsOneWidget);
    expect(find.text('Añadir PDF'), findsOneWidget); // en el aviso de abajo
    // Ordenar: el tercero pasa a ser el primero.
    await tester.tap(find.byTooltip('Ordenar bloques y temas'));
    await tester.pumpAndSettle();
    // Se arrastra el asa del tercero hasta arriba, poco a poco (como un dedo).
    final gesto = await tester.startGesture(tester.getCenter(find.byIcon(Symbols.drag_indicator_rounded).at(2)));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 12; i++) {
      await gesto.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesto.up();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();
    final temas = await tester.runAsync(() => (db.select(db.temas)..where((t) => t.asignaturaId.equals('fis'))).get());
    temas!.sort((a, b) => a.orden.compareTo(b.orden));
    expect(temas.first.titulo, 'Tema 3: Potencial');
  });
}
