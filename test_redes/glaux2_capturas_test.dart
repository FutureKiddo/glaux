// Capturas de Glaux 2 (la familia de Elysium con el Olivo de Glaux) para revisar a ojo
// cada pantalla, cada hoja y los fotogramas de cada animación. No forma parte de los
// tests normales, pero también comprueba lo que se ve y lo que suena.
//
// Uso:  flutter test test_redes/glaux2_capturas_test.dart --update-goldens
// Quedan en test_redes/glaux2/.
import 'package:app_estudios/app.dart';
import 'package:app_estudios/comunes/glaux.dart';
import 'package:app_estudios/core/datos_ejemplo.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/core/sonidos_ui.dart';
import 'dart:async' show unawaited;

import 'package:app_estudios/datos/base_datos.dart';
import 'package:app_estudios/datos/partes.dart';
import 'package:app_estudios/features/ajustes/ajustes_page.dart' show AjustesPage;
import 'package:app_estudios/features/ajustes/exportar_page.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_estudios/features/hoy/inicio_g.dart';
import 'package:app_estudios/features/pomodoro/pomodoro_provider.dart';
import 'package:flutter/widgets.dart' show PageView, Scrollable, Text;
import 'package:flutter_riverpod/flutter_riverpod.dart' show ProviderScope;
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../test_capturas/capturas_test.dart' show arrancar, cargarFuentes;

Future<void> foto(String nombre) => expectLater(find.byType(AppEstudios), matchesGoldenFile('glaux2/$nombre.png'));

/// Fotos de una animación en marcha: una por cada instante (en ms desde ahora).
Future<void> fotogramas(WidgetTester tester, String nombre, List<int> instantes) async {
  var antes = 0;
  for (final ms in instantes) {
    await tester.pump(Duration(milliseconds: ms - antes));
    antes = ms;
    await foto('${nombre}_${ms.toString().padLeft(3, '0')}ms');
  }
}

const perfilLucia = <String, Object>{'perfil.nombre': 'Lucía', 'perfil.bienvenidaCompletada': true};

// Martes 13 de octubre de 2026 (el examen de ejemplo de Física es el miércoles 14).
final manana = DateTime(2026, 10, 13, 10, 40);
final tarde = DateTime(2026, 10, 13, 17, 40);
final noche = DateTime(2026, 10, 13, 21, 30);
final sabado = DateTime(2026, 10, 17, 11);

/// Arranca la app con los datos de ejemplo y el planificador (Top 3, metas, bloques…).
Future<BaseDatos> glaux(
  WidgetTester tester,
  DateTime ahora, {
  double ancho = 412,
  double alto = 915,
  bool conEjemplo = true,
  bool plan = true,
  Map<String, Object> guardado = perfilLucia,
  List<Override> mas = const [],
}) async {
  registroSonidos.clear();
  final bd = await arrancar(
    tester,
    ahora: ahora,
    ancho: ancho,
    alto: alto,
    conEjemplo: conEjemplo,
    guardado: guardado,
    antes: conEjemplo && plan ? (repo) => DatosEjemplo.cargarPlanificador(repo, hoy: ahora) : null,
    mas: mas,
  );
  // La cuenta atrás va con el reloj falso del test: «5 minutos» son 5 minutos en todas las
  // vueltas, vaya el ordenador rápido o lento.
  ProviderScope.containerOf(tester.element(find.byType(AppEstudios))).read(pomodoroProvider.notifier).ahora =
      () => tester.binding.clock.now();
  return bd;
}

Future<void> abrirMenu(WidgetTester tester, String opcion) async {
  await tester.tap(find.byTooltip('Menú'));
  await tester.pumpAndSettle();
  await tester.tap(find.bySemanticsLabel(RegExp('^$opcion')).last);
  await tester.pumpAndSettle();
}

Future<void> cerrarArriba(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Volver').last);
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
  });

  group('Inicio', () {
    testWidgets('los momentos del día, enteros', (tester) async {
      for (final (nombre, cuando) in [('1_manana', manana), ('2_tarde', tarde), ('3_noche', noche), ('4_sabado', sabado)]) {
        await glaux(tester, cuando, alto: 2000);
        expect(find.byType(HeroAhora), findsOneWidget);
        expect(find.text('Tus 3 de hoy'), findsOneWidget);
        await foto('inicio_$nombre');
      }
    });

    testWidgets('lo que dice lo grande de arriba en cada momento', (tester) async {
      await glaux(tester, manana);
      expect(find.bySemanticsLabel(RegExp(r'^Ahora · quedan \d+ min\. Filosofía')), findsOneWidget);
      await glaux(tester, tarde);
      expect(find.bySemanticsLabel(RegExp(r'^Siguiente bloque · 20:00 · 50 min\. Historia de España')), findsOneWidget);
      await glaux(tester, noche);
      expect(find.bySemanticsLabel(RegExp(r'^Hoy toca\. Física')), findsOneWidget);
    });

    testWidgets('en el tamaño de un móvil, sin nada y en modo exámenes', (tester) async {
      await glaux(tester, tarde, ancho: 360, alto: 780);
      await foto('inicio_5_movil_pequeno');
      await glaux(tester, tarde);
      await foto('inicio_6_movil');
      await glaux(tester, tarde, conEjemplo: false);
      expect(find.text('Pon tu horario'), findsOneWidget);
      await foto('inicio_7_vacio');
      await glaux(tester, tarde, alto: 1600, guardado: {...perfilLucia, 'examenes.modoHasta': DateTime(2026, 10, 20).toIso8601String()});
      await foto('inicio_8_modo_examenes');
    });

    testWidgets('tablet, móvil tumbado y letra grande', (tester) async {
      await glaux(tester, tarde, ancho: 1280, alto: 800);
      await foto('inicio_9_tablet');
      await glaux(tester, tarde, ancho: 915, alto: 412);
      await foto('inicio_10_tumbado');
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await glaux(tester, tarde, alto: 1800);
      await foto('inicio_11_letra_grande');
    });

    testWidgets('Tus 3 de hoy: marcar rebota, suena y con las tres hay confeti', (tester) async {
      await glaux(tester, tarde, alto: 1300);
      final casillas = find.descendant(of: find.byType(PanelTop3), matching: find.byType(CasillaG));
      expect(casillas, findsNWidgets(3));
      await tester.tap(casillas.at(1));
      await fotogramas(tester, 'top3_1_marcar', [0, 40, 90, 160, 320]);
      await tester.pumpAndSettle();
      expect(registroSonidos, contains(SonidoUi.marcar));
      expect(find.text('2 de 3'), findsOneWidget);
      await tester.tap(casillas.at(2));
      await fotogramas(tester, 'top3_2_las_tres', [0, 120, 400]);
      await tester.pumpAndSettle();
      expect(registroSonidos, contains(SonidoUi.terminar));
      expect(find.text('3 de 3'), findsOneWidget);
      // Desmarcar también suena (otro sonido).
      await tester.tap(casillas.at(2));
      await tester.pumpAndSettle();
      expect(registroSonidos.last, SonidoUi.desmarcar);
      expect(find.text('2 de 3'), findsOneWidget);
    });

    testWidgets('el menú sube con sus opciones', (tester) async {
      await glaux(tester, tarde);
      await tester.tap(find.byTooltip('Menú'));
      await fotogramas(tester, 'menu_1_sube', [0, 80, 160, 260]);
      await tester.pumpAndSettle();
      await foto('menu_2_abierto');
      expect(registroSonidos, contains(SonidoUi.abrir));
      for (final o in ['Tu día', 'Hoy toca', 'Resumen', 'Asignaturas', 'Semana', 'Tú', 'Ajustes']) {
        expect(find.bySemanticsLabel(RegExp('^$o')), findsWidgets, reason: o);
      }
    });

    testWidgets('al pulsar lo grande se hunde y se pasa a Tu día por el eje', (tester) async {
      await glaux(tester, tarde);
      final gesto = await tester.startGesture(tester.getCenter(find.byType(HeroAhora)));
      await fotogramas(tester, 'heroe_1_pulsar', [60, 140]);
      await gesto.up();
      await fotogramas(tester, 'heroe_2_transicion', [0, 70, 140, 210, 300, 420]);
      await tester.pumpAndSettle();
      expect(find.text('Martes 13'), findsOneWidget); // Tu día
      expect(registroSonidos, contains(SonidoUi.toque));
      // Y de vuelta.
      await tester.tap(find.byTooltip('Volver'));
      await fotogramas(tester, 'heroe_3_volver', [0, 90, 180, 340]);
      await tester.pumpAndSettle();
      expect(find.byType(HeroAhora), findsOneWidget);
    });
  });

  group('Tu día', () {
    testWidgets('la tarde: el día entero en una línea, clase a clase', (tester) async {
      await glaux(tester, tarde, alto: 1500);
      await abrirMenu(tester, 'Tu día');
      expect(find.textContaining('6 clases'), findsWidgets);
      // Ya no hay bloque de clases que abrir: cada clase va en su fila con su hora.
      expect(find.textContaining('En clase'), findsNothing);
      await foto('tudia_1_tarde');
      await tester.drag(find.byType(PageView), const Offset(0, -700));
      await tester.pumpAndSettle();
      await foto('tudia_3_tarde_abajo');
    });

    testWidgets('un rato libre abre un bloque a esa hora', (tester) async {
      await glaux(tester, tarde, alto: 1500);
      await abrirMenu(tester, 'Tu día');
      final libre = find.textContaining('Libre ·');
      if (libre.evaluate().isNotEmpty) {
        await tester.ensureVisible(libre.first);
        await tester.pumpAndSettle();
        await tester.tap(libre.first);
        await tester.pumpAndSettle();
        expect(find.text('Nuevo bloque'), findsOneWidget);
        await foto('tudia_2_libre_bloque');
      }
    });

    testWidgets('con la letra grande las horas no se descuadran', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await glaux(tester, tarde, alto: 1500);
      await abrirMenu(tester, 'Tu día');
      await foto('tudia_14_letra_grande');
    });

    testWidgets('se pasa de día deslizando y con los chips', (tester) async {
      await glaux(tester, tarde);
      await abrirMenu(tester, 'Tu día');
      final gesto = await tester.startGesture(tester.getCenter(find.byType(PageView)));
      for (var i = 0; i < 3; i++) {
        await gesto.moveBy(const Offset(-80, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      await foto('tudia_4_deslizando');
      await gesto.moveBy(const Offset(-80, 0));
      await gesto.up();
      await fotogramas(tester, 'tudia_5_suelta', [0, 120, 240]);
      await tester.pumpAndSettle();
      await foto('tudia_6_miercoles');
      expect(registroSonidos, contains(SonidoUi.deslizar));
      await tester.tap(find.text('Vie').first);
      await tester.pumpAndSettle();
      await foto('tudia_7_viernes');
    });

    testWidgets('el editor de un bloque y uno nuevo', (tester) async {
      await glaux(tester, tarde, alto: 1200);
      await abrirMenu(tester, 'Tu día');
      await tester.tap(find.textContaining('resumen del tema 3').first);
      await tester.pumpAndSettle();
      await foto('tudia_8_editar_bloque');
      await tester.tap(find.text('75 min'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar'));
      await tester.pumpAndSettle();
      expect(find.textContaining('75 min'), findsWidgets);
      await tester.tap(find.text('Añadir bloque'));
      await tester.pumpAndSettle();
      await foto('tudia_9_bloque_nuevo');
      await tester.tap(find.text('Poner el bloque'));
      await tester.pumpAndSettle();
      await foto('tudia_10_con_el_nuevo');
    });

    testWidgets('copiar la semana pasa los bloques a la siguiente', (tester) async {
      final bd = await glaux(tester, tarde, alto: 1200);
      Future<int> filas() async => (await tester.runAsync(() => bd.select(bd.planes).get()))!.where((p) => !p.borrado).length;
      final antes = await filas();
      await abrirMenu(tester, 'Tu día');
      await tester.tap(find.byTooltip('Copiar la semana'));
      await tester.pumpAndSettle();
      expect(find.textContaining('en la del lunes 19'), findsOneWidget);
      final n = int.parse(RegExp(r'Los (\d+) bloques').firstMatch(tester.widgetList<Text>(find.textContaining('Los ')).map((t) => t.data ?? '').join())!.group(1)!);
      await foto('tudia_15_copiar_semana');
      await tester.tap(find.text('Copiar a la semana que viene'));
      await tester.pumpAndSettle();
      expect(find.text('$n bloques copiados a la semana que viene.'), findsOneWidget);
      await foto('tudia_16_copiada');
      expect(await filas(), antes + n);
      // Copiarla otra vez no repite nada.
      await tester.tap(find.byTooltip('Copiar la semana'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Copiar a la semana que viene'));
      await tester.pumpAndSettle();
      expect(find.text('La semana que viene ya los tenía todos.'), findsOneWidget);
      expect(await filas(), antes + n);
    });

    testWidgets('por la mañana, en clase, y un sábado', (tester) async {
      await glaux(tester, manana, alto: 1400);
      await abrirMenu(tester, 'Tu día');
      await foto('tudia_11_manana');
      await glaux(tester, sabado, alto: 1100);
      await abrirMenu(tester, 'Tu día');
      await foto('tudia_12_sabado');
      await glaux(tester, tarde, conEjemplo: false);
      await abrirMenu(tester, 'Tu día');
      await foto('tudia_13_vacio');
    });
  });

  group('Exportar e importar', () {
    testWidgets('elegir qué sacar y la hoja de qué traer', (tester) async {
      final bd = await glaux(tester, tarde, alto: 1100);
      await abrirMenu(tester, 'Ajustes');
      final fila = find.text('Exportar e importar');
      await tester.scrollUntilVisible(fila, 300, scrollable: find.descendant(of: find.byType(AjustesPage), matching: find.byType(Scrollable)).first);
      await tester.pumpAndSettle();
      await tester.tap(fila);
      await tester.pumpAndSettle();
      expect(find.text('Exportar hábitos'), findsOneWidget);
      await foto('exportar_1');
      await tester.tap(find.text('Horario'));
      await tester.tap(find.text('Extraescolares'));
      await tester.pumpAndSettle();
      expect(find.text('Exportar 3 partes'), findsOneWidget);
      await foto('exportar_2_elegidas');

      // La hoja de importar con lo que trae un archivo de verdad (los datos de ejemplo).
      final texto = await tester.runAsync(
        () async => Partes.exportarTexto(bd, await SharedPreferences.getInstance(), {...Parte.values}, ahora: tarde),
      );
      final paquete = Partes.leer(texto!);
      unawaited(elegirPartesAImportar(tester.element(find.byType(ExportarPage)), paquete));
      await tester.pumpAndSettle();
      expect(find.text('Qué traer'), findsOneWidget);
      await foto('exportar_3_que_traer');
    });
  });

  group('Hoy toca', () {
    testWidgets('el titular entra palabra a palabra y lleva al foco', (tester) async {
      await glaux(tester, tarde);
      await tester.tap(find.byTooltip('Menú'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(RegExp('^Hoy toca')).last);
      await fotogramas(tester, 'toca_1_entra', [0, 140, 280, 420, 560, 760]);
      await tester.pumpAndSettle();
      await foto('toca_2_entera');
      expect(find.text('Empezar con Física'), findsOneWidget);
      await tester.tap(find.text('Empezar con Física'));
      await tester.pumpAndSettle();
      expect(registroSonidos, contains(SonidoUi.empezar));
      expect(find.textContaining('Sesión 1 de'), findsOneWidget);
      expect(find.text('Física'), findsWidgets);
      await foto('toca_3_foco_fisica');
    });

    testWidgets('sin nada que toque', (tester) async {
      await glaux(tester, tarde, conEjemplo: false);
      await abrirMenu(tester, 'Hoy toca');
      expect(find.text('Hoy no toca nada en especial.'), findsNothing); // va palabra a palabra
      await foto('toca_4_nada');
    });
  });

  group('Foco', () {
    testWidgets('empezar, pausar y seguir, con su sonido', (tester) async {
      await glaux(tester, tarde, alto: 1300);
      await abrirMenu(tester, 'Estudiar');
      await foto('foco_1_listo');
      await tester.tap(find.bySemanticsLabel(RegExp('^Empezar')).last);
      await fotogramas(tester, 'foco_2_empieza', [0, 120, 300]);
      expect(registroSonidos.last, SonidoUi.empezar);
      await tester.pump(const Duration(minutes: 5));
      await foto('foco_3_cinco_minutos');
      expect(find.textContaining('Puedes salir de la app'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(RegExp('^Pausar')).last);
      await tester.pump(const Duration(milliseconds: 400));
      expect(registroSonidos.last, SonidoUi.pausa);
      await foto('foco_4_pausa');
      await tester.tap(find.bySemanticsLabel(RegExp('^Seguir')).last);
      await tester.pump(const Duration(milliseconds: 400));
      // De vuelta al inicio, la tarjeta de «Estudio hoy» cuenta lo que queda.
      await tester.tap(find.byTooltip('Cerrar'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(seconds: 1));
      await foto('foco_5_inicio_estudiando');
      expect(find.bySemanticsLabel(RegExp(r'^Estudiando: quedan \d\d:\d\d')), findsOneWidget);
    });

    testWidgets('la hoja de sonido y tiempos, y el móvil tumbado', (tester) async {
      await glaux(tester, tarde, alto: 1100);
      await abrirMenu(tester, 'Estudiar');
      await tester.tap(find.byTooltip('Sonido y tiempos'));
      await tester.pumpAndSettle();
      await foto('foco_6_ajustes');
      await glaux(tester, tarde, ancho: 915, alto: 412);
      await abrirMenu(tester, 'Estudiar');
      await foto('foco_7_tumbado');
    });
  });

  group('Resumen', () {
    testWidgets('el bento y sus hojas', (tester) async {
      await glaux(tester, tarde, alto: 1500);
      await abrirMenu(tester, 'Resumen');
      expect(find.text('Metas de la semana'), findsOneWidget);
      await foto('resumen_1_entero');
      await tester.tap(find.text('Cartera').first);
      await tester.pumpAndSettle();
      await foto('resumen_2_cartera');
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Metas de la semana'));
      await tester.pumpAndSettle();
      await foto('resumen_3_metas');
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Rueda de la vida'));
      await tester.pumpAndSettle();
      await foto('resumen_4_rueda');
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Tu carta del domingo'), 200, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Tu carta del domingo'));
      await tester.pumpAndSettle();
      expect(find.textContaining('nada de dejar Historia'), findsOneWidget);
      await foto('resumen_5_carta');
    });

    testWidgets('los exámenes, la tablet y sin nada', (tester) async {
      await glaux(tester, tarde, alto: 1100);
      await abrirMenu(tester, 'Resumen');
      await tester.tap(find.bySemanticsLabel(RegExp('^Examen|^Próximo examen')).first);
      await tester.pumpAndSettle();
      await foto('resumen_6_examenes');
      await glaux(tester, tarde, ancho: 1280, alto: 800);
      await abrirMenu(tester, 'Resumen');
      await foto('resumen_7_tablet');
      await glaux(tester, tarde, conEjemplo: false);
      await abrirMenu(tester, 'Resumen');
      await foto('resumen_8_vacio');
    });
  });
}
