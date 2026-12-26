// Genera capturas PNG de las pantallas (con la fuente y los iconos reales)
// para revisar el diseño sin móvil. No forma parte de los tests normales.
//
// Uso:  flutter test test_capturas --update-goldens
// Las imágenes quedan en test_capturas/capturas/.
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'dart:async';

import 'package:app_estudios/escritorio/barras.dart';
import 'package:app_estudios/features/hoy/inicio_g.dart' show CirculosAbajo;
import 'package:app_estudios/app.dart';
import 'package:app_estudios/features/apuntes/modelos.dart';
import 'package:app_estudios/features/ajustes/sinc_page.dart';
import 'package:app_estudios/datos/sincronizacion.dart';
import 'package:app_estudios/core/datos_ejemplo.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/pomodoro/modelos.dart';
import 'package:app_estudios/core/preferencias.dart';
import 'package:app_estudios/core/reloj.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:app_estudios/features/horario/foto_horario_page.dart';
import 'package:app_estudios/features/avisos/avisos_page.dart';
import 'package:app_estudios/features/examenes/modelos.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:app_estudios/features/notas/modelos.dart';
import 'package:app_estudios/features/progreso/modelos.dart';
import 'package:app_estudios/features/temario/modelos.dart';
import 'package:app_estudios/features/yo/modelos.dart';
import 'package:app_estudios/datos/base_datos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/ayuda.dart';
import '../test/foto_simulada.dart';

Future<void> cargarFuentes() async {
  // Estilo Mármol: Inter para el texto e Inter Tight para los títulos.
  final inter = FontLoader('Inter');
  for (final peso in [400, 500, 600, 700]) {
    inter.addFont(rootBundle.load('assets/fonts/Inter-$peso.ttf'));
  }
  await inter.load();
  final tight = FontLoader('InterTight');
  for (final peso in [600, 700, 800]) {
    tight.addFont(rootBundle.load('assets/fonts/InterTight-$peso.ttf'));
  }
  await tight.load();
  final iconos = FontLoader('packages/material_symbols_icons/MaterialSymbolsRounded');
  iconos.addFont(rootBundle.load('packages/material_symbols_icons/lib/fonts/MaterialSymbolsRounded.ttf'));
  await iconos.load();
}

const _conPerfil = {'perfil.nombre': 'Lucía', 'perfil.bienvenidaCompletada': true};

Future<BaseDatos> arrancar(WidgetTester tester, {required DateTime ahora, Map<String, Object> guardado = _conPerfil, double alto = 780, double ancho = 360, bool conEjemplo = true, bool sinPermisoAvisos = false, Future<void> Function(Repositorio repo)? antes, List<Override> mas = const []}) async {
  // Desmonta la app anterior (si la hay) para empezar de cero, con proveedores nuevos.
  await tester.pumpWidget(const SizedBox());
  tester.view.physicalSize = Size(ancho * 2, alto * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues(guardado);
  final prefs = await SharedPreferences.getInstance();
  final db = baseDatosDePrueba();
  if (conEjemplo) {
    await tester.runAsync(() async {
      final repo = Repositorio(db);
      await DatosEjemplo.cargarEnBaseDatos(repo, hoy: ahora);
      for (final (i, (id, min)) in [('fis', 25), ('fis', 25), ('mat', 50), ('qui', 25), (null, 25)].indexed) {
        await repo.anadirSesion(SesionEstudio(id: 's$i', asignaturaId: id, inicio: DateTime.now().subtract(Duration(hours: i)), minutos: min));
      }
    });
  }
  // Datos extra antes de abrir la app (con la app abierta, varias escrituras
  // seguidas dentro de runAsync se quedan esperando a la pantalla).
  if (antes != null) await tester.runAsync(() => antes(Repositorio(db)));
  await tester.pumpWidget(ProviderScope(
    overrides: [
      preferenciasProvider.overrideWithValue(prefs),
      baseDatosProvider.overrideWithValue(db),
      ahoraProvider.overrideWithValue(ahora),
      if (sinPermisoAvisos) permisoAvisosProvider.overrideWith((ref) async => false),
      ...mas,
    ],
    child: const AppEstudios(),
  ));
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle();
  return db;
}

/// Va a una pestaña por su nombre. "Apuntes" y "Notas" están dentro de Estudiar,
/// y "Yo" es ahora "Tú".
/// Va a una sección: en la barra lateral (tablet, PC) o desde los accesos de Hoy (móvil).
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
    return;
  }
  tester.state<NavigatorState>(find.byType(Navigator).first).popUntil((r) => r.isFirst);
  await tester.pumpAndSettle();
  if (seccion == 'Hoy') return;
  // Los botones fijos de abajo (Semana, Apuntes, Tú, Ajustes); «Apuntes» abre Asignaturas.
  await tester.tap(find.descendant(of: find.byType(CirculosAbajo), matching: find.byTooltip(seccion == 'Asignaturas' ? 'Apuntes' : seccion)));
  await tester.pumpAndSettle();
}

Future<void> abrir(WidgetTester tester, String texto) async {
  await tester.tap(find.text(texto));
  await tester.pumpAndSettle();
}

void volver(WidgetTester tester) => tester.state<NavigatorState>(find.byType(Navigator).first).pop();

Future<void> capturar(String nombre) =>
    expectLater(find.byType(AppEstudios), matchesGoldenFile('capturas/$nombre.png'));

void main() {
  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
  });

  final martesManana = DateTime(2026, 10, 13, 10, 40);
  final martesNoche = DateTime(2026, 10, 13, 21, 30);

  testWidgets('bienvenida', (tester) async {
    await arrancar(tester, ahora: martesManana, guardado: const {});
    await capturar('01_bienvenida');
    await tester.tap(find.text('Siguiente'));
    await tester.pumpAndSettle();
    await capturar('02_bienvenida_hoy');
    await tester.tap(find.text('Saltar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Lucía');
    await tester.pumpAndSettle();
    await capturar('03_bienvenida_nombre');
  });

  testWidgets('hoy de día', (tester) async {
    await arrancar(tester, ahora: martesManana, alto: 1500);
    await capturar('04_hoy_dia');
  });

  testWidgets('hoy de noche', (tester) async {
    await arrancar(tester, ahora: martesNoche, alto: 1200);
    await capturar('05_hoy_noche');
  });

  testWidgets('pestañas', (tester) async {
    await arrancar(tester, ahora: martesManana, alto: 1100);
    for (final (pestana, archivo) in [
      ('Semana', '06_semana'),
      ('Apuntes', '06b_estudiar_apuntes'),
      ('Notas', '07_notas'),
      ('Yo', '08_yo'),
    ]) {
      await irAPestana(tester, pestana);
      await capturar(archivo);
    }
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await capturar('09_ajustes');
  });

  for (final (nombre, ahora) in [('dia', martesManana), ('noche', martesNoche)]) {
    testWidgets('colores y tema ($nombre)', (tester) async {
      await arrancar(tester, ahora: ahora, alto: 1900);
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      await capturar('11_ajustes_$nombre');
      await tester.tap(find.text('Colores'));
      await tester.pumpAndSettle();
      await capturar('12_colores_$nombre');
      await abrir(tester, 'A mano');
      await capturar('12b_colores_a_mano_$nombre');
      tester.state<NavigatorState>(find.byType(Navigator).first).pop();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tema y horario'));
      await tester.pumpAndSettle();
      await capturar('13_tema_$nombre');
    });
  }

  testWidgets('fase 2: horario, tareas y pegar', (tester) async {
    await arrancar(tester, ahora: martesManana, alto: 1500);
    await irAPestana(tester, 'Semana');
    await capturar('14_semana_horario');
    await tester.tap(find.text('Tareas'));
    await tester.pumpAndSettle();
    await capturar('15_semana_tareas');
    await tester.tap(find.text('Pegar recordatorios'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField),
      'RECORDATORIOS: 1. Examen de física 19 de octubre  2. trabajo de química ( parejas)  '
      '3. Traer para el lunes el dinero de la banda para la orla 7 euros  4. Estudiar biología',
    );
    await tester.pumpAndSettle();
    await capturar('16_pegar');
  });

  testWidgets('fase 2: primeros pasos y jornada', (tester) async {
    await arrancar(tester, ahora: martesManana, conEjemplo: false, alto: 1100);
    await capturar('17_hoy_vacio');
    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Cambiar horas'));
    await tester.pumpAndSettle();
    await capturar('18_jornada');
  });

  testWidgets('fase 3: notas', (tester) async {
    await arrancar(tester, ahora: martesManana, alto: 1700, guardado: const {..._conPerfil, 'notas.objetivo': 8.5});
    await irAPestana(tester, 'Notas');
    await capturar('19_notas');
    await tester.tap(find.text('Física'));
    await tester.pumpAndSettle();
    await capturar('20_notas_asignatura');
    await tester.tap(find.byTooltip('Nueva nota'));
    await tester.pumpAndSettle();
    await capturar('21_nueva_nota');
  });

  testWidgets('fase 4: hábitos, pomodoro y avisos', (tester) async {
    // Por la tarde: ya no quedan clases, pero sí hábitos con hora.
    await arrancar(tester, ahora: DateTime(2026, 10, 13, 16, 30), alto: 1500);
    await capturar('22_hoy_tarde');
    await irAPestana(tester, 'Semana');
    await tester.tap(find.text('Hábitos'));
    await tester.pumpAndSettle();
    await capturar('23_habitos');
    await irAPestana(tester, 'Hoy');
    await tester.tap(find.text('Pomodoro').first);
    await tester.pumpAndSettle();
    await capturar('24_pomodoro');
    tester.state<NavigatorState>(find.byType(Navigator).first).pop();
    await tester.pumpAndSettle();
    await irAPestana(tester, 'Yo');
    await tester.tap(find.text('Ajustes').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Notificaciones'));
    await tester.pumpAndSettle();
    await capturar('25_avisos');
  });

  testWidgets('fase 7: Tú y la copia de seguridad', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 22), alto: 1000);
    await irAPestana(tester, 'Yo');
    await capturar('26_yo');
    await tester.tap(find.text('Ajustes').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Copia de seguridad'), 300);
    await abrir(tester, 'Copia de seguridad');
    await capturar('34_copia');
  });

  testWidgets('avisos y exámenes', (tester) async {
    for (final (nombre, ahora) in [('noche', DateTime(2026, 10, 14, 22)), ('dia', DateTime(2026, 10, 14, 11))]) {
      await arrancar(tester, ahora: ahora, alto: 1500, sinPermisoAvisos: true);
      await capturar('35_activar_avisos_$nombre');
      await irAPestana(tester, 'Semana');
      await tester.tap(find.text('Exámenes'));
      await tester.pumpAndSettle();
      await capturar('36_examenes_$nombre');
    }
    await tester.tap(find.bySemanticsLabel(RegExp('^Lunes, 19 de octubre')));
    await tester.pumpAndSettle();
    await capturar('37_examenes_dia');
  });

  testWidgets('asignaturas: editar y borrar', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 22), alto: 1500);
    await irAPestana(tester, 'Semana');
    await capturar('38_horario_asignaturas');
    // Hoja de una clase (con "Editar" y la ayuda de mantener pulsado).
    await tester.tap(find.text('Física').first);
    await tester.pumpAndSettle();
    await capturar('39_hoja_clase');
    await abrir(tester, 'Editar');
    await capturar('40_asignaturas');
    await abrir(tester, 'Física');
    await abrir(tester, 'Borrar');
    await capturar('41_borrar_asignatura');
  });

  testWidgets('horas: un día con otro horario', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 13, 10, 40), alto: 1700); // martes, de día
    await irAPestana(tester, 'Semana');
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Horas y recreos').last);
    await tester.pumpAndSettle();
    await abrir(tester, 'Martes');
    await abrir(tester, 'Los martes tienen otro horario');
    await tester.tap(find.byTooltip('Menos').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Menos').first);
    await tester.pumpAndSettle();
    await capturar('42_martes_especial');
    volver(tester);
    await tester.pumpAndSettle();
    await capturar('43_horas_y_recreos');
    volver(tester);
    await tester.pumpAndSettle();
    await capturar('44_horario_martes');
  });

  testWidgets('selector de hora', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 13, 21, 30), alto: 900);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Horas y recreos').last);
    await tester.pumpAndSettle();
    await abrir(tester, 'Hora de entrada');
    await capturar('45_selector_hora');
  });

  testWidgets('fase 8: temario, repasos, objetivo y Pomodoro con tarea', (tester) async {
    final hoy = DateTime(2026, 10, 14, 17, 30);
    await arrancar(tester, ahora: hoy, alto: 1700, guardado: {
      ..._conPerfil,
      'pomodoro.estado': '{"fase":"descansoCorto","ronda":2,"fin":null,"restante":null,'
          '"asignatura":"fis","inicio":null,"tarea":"e1"}',
    }, antes: (repo) async {
      final d = DateTime(2026, 10, 14);
      DateTime antes(int n) => DateTime(d.year, d.month, d.day - n);
      final temas = [
        const Tema(id: 'f1', asignaturaId: 'fis', titulo: 'Tema 1: Interacción gravitatoria', orden: 0).marcarRepasado(antes(20)),
        const Tema(id: 'f2', asignaturaId: 'fis', titulo: 'Tema 2: Campo eléctrico', orden: 1).marcarEstudiado(antes(1)),
        const Tema(id: 'f3', asignaturaId: 'fis', titulo: 'Tema 3: Campo magnético', orden: 2)
            .marcarEstudiado(antes(3))
            .registrarRepaso(antes(2)),
        const Tema(id: 'f4', asignaturaId: 'fis', titulo: 'Tema 4: Inducción', orden: 3).marcarEstudiado(d),
        const Tema(id: 'f5', asignaturaId: 'fis', titulo: 'Tema 5: Ondas', orden: 4),
        const Tema(id: 'f6', asignaturaId: 'fis', titulo: 'Tema 6: Óptica', orden: 5),
        const Tema(id: 'q1', asignaturaId: 'qui', titulo: 'Formulación inorgánica', orden: 0).marcarEstudiado(antes(1)),
        const Tema(id: 'm1', asignaturaId: 'mat', titulo: 'Límites', orden: 0).marcarRepasado(antes(9)),
        const Tema(id: 'm2', asignaturaId: 'mat', titulo: 'Derivadas', orden: 1),
      ];
      for (final t in temas) {
        await repo.guardarTema(t);
      }
    });
    await capturar('46_hoy_repasos');
    // El temario y los repasos están en Estudiar › Repasos (y el Pomodoro, al lado).
    await irAPestana(tester, 'Estudiar');
    await abrir(tester, 'Repasos');
    await capturar('47_temario');
    await abrir(tester, 'Física');
    await capturar('48_temario_fisica');
    volver(tester);
    await tester.pumpAndSettle();
    volver(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pomodoro').first);
    await tester.pumpAndSettle();
    await capturar('49_pomodoro_tarea_descanso');
  });

  testWidgets('fase 8: subtareas', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 11), alto: 1400);
    await irAPestana(tester, 'Semana');
    await abrir(tester, 'Tareas');
    await tester.tap(find.byTooltip('Nueva tarea'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Trabajo de Física: energías renovables');
    for (final paso in ['Buscar información', 'Hacer el esquema', 'Redactarlo', 'Imprimirlo']) {
      await tester.enterText(find.byType(TextField).last, paso);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    await capturar('50_tarea_pasos');
  });

  testWidgets('fase 9: días de examen', (tester) async {
    // Miércoles 18:00: examen de Física mañana; uno de Química hecho el lunes.
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 18), alto: 2200, antes: (repo) async {
      await repo.guardarTarea(Tarea(
        id: 'q',
        tipo: TipoTarea.examen,
        titulo: 'Examen de Química',
        asignaturaId: 'qui',
        fecha: DateTime(2026, 10, 12),
      ));
      await repo.guardarTarea(Tarea(
        id: 'h1',
        tipo: TipoTarea.examen,
        titulo: 'Examen de Historia (tema 2)',
        asignaturaId: 'his',
        fecha: DateTime(2026, 10, 2),
        hecha: true,
        sensacion: 3,
        notaEsperada: 6,
        notaReal: 7.25,
      ));
      await repo.guardarTarea(Tarea(
        id: 'i1',
        tipo: TipoTarea.examen,
        titulo: 'Examen de Inglés (unit 1)',
        asignaturaId: 'ing',
        fecha: DateTime(2026, 9, 29),
        hecha: true,
        sensacion: 5,
        notaEsperada: 8,
        notaReal: 8.5,
      ));
    });
    await capturar('51_hoy_dia_examen');
    await abrir(tester, 'Activar');
    await capturar('52_hoy_modo_examenes');
    await irAPestana(tester, 'Semana');
    await abrir(tester, 'Exámenes');
    await tester.drag(find.byType(ListView).last, const Offset(0, -900));
    await tester.pumpAndSettle();
    await capturar('53_examenes_hechos');
    await abrir(tester, 'Examen de Química');
    await capturar('54_que_tal_examen');
  });

  testWidgets('fase 9: pegar un cambio y resumen', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 10), alto: 1300);
    await irAPestana(tester, 'Semana');
    await abrir(tester, 'Tareas');
    await abrir(tester, 'Pegar recordatorios');
    await tester.enterText(find.byType(TextField), 'RECORDATORIOS: 1. El examen de física se pasa al viernes 2. Traer el libro de inglés');
    await tester.pumpAndSettle();
    await capturar('55_pegar_cambio');
    volver(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await abrir(tester, 'Resumen para el grupo');
    await capturar('56_resumen_grupo');
  });

  testWidgets('fase 10: notas, EBAU y boletín', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 11, 20, 18), alto: 2000, guardado: {
      ..._conPerfil,
      'notas.objetivo': 8.0,
      'ebau.datos': '{"mediaBachillerato":8.2,"acceso":{"lengua":7.5,"historia":7,"idioma":8.5,"modalidad":8},'
          '"nombreModalidad":"Matemáticas II","especificas":{"Física":7.5,"Química":8.25},'
          '"carreras":[{"id":"a","nombre":"Ingeniería Aeroespacial","universidad":"UPM","corte":12.9,'
          '"ponderaciones":{"Matemáticas II":0.2,"Física":0.2,"Química":0.1}},'
          '{"id":"b","nombre":"Física","universidad":"UCM","corte":12.1,'
          '"ponderaciones":{"Matemáticas II":0.2,"Física":0.2,"Química":0.2}}]}',
    }, antes: (repo) async {
      final semanas = [DateTime(2026, 9, 25), DateTime(2026, 10, 2), DateTime(2026, 10, 9), DateTime(2026, 10, 20),
        DateTime(2026, 10, 30), DateTime(2026, 11, 6), DateTime(2026, 11, 13)];
      const valores = [6.0, 7.5, 8.0, 7.0, 8.5, 9.0, 8.0];
      for (var i = 0; i < semanas.length; i++) {
        await repo.guardarNota(Nota(id: 'f$i', asignaturaId: 'fis', descripcion: 'Prueba ${i + 1}', valor: valores[i],
            peso: 100 / semanas.length, fecha: semanas[i]));
      }
      await repo.guardarNota(Nota(id: 'q1', asignaturaId: 'qui', descripcion: 'Examen formulación', valor: 4.2,
          peso: 60, fecha: DateTime(2026, 10, 27)));
    });
    await irAPestana(tester, 'Notas');
    await abrir(tester, 'Final');
    await capturar('57_notas_final');
    await abrir(tester, 'Física');
    await capturar('58_notas_fisica_evolucion');
    volver(tester);
    await tester.pumpAndSettle();
    await abrir(tester, 'Calculadora EBAU');
    await capturar('59_ebau');
    volver(tester);
    await tester.pumpAndSettle();
    await abrir(tester, 'Boletín');
    await capturar('60_boletin');
  });

  testWidgets('fase 11: progreso, bienestar y logros', (tester) async {
    final hoy = DateTime(2026, 10, 14, 8, 30);
    await arrancar(tester, ahora: hoy, alto: 3300, conEjemplo: true, guardado: {
      ..._conPerfil,
      'bienestar.agua': '{"ajustes":{"activo":true,"objetivo":8,"cada":120,"desde":540,"hasta":1260},"vasos":{"2026-10-14":3}}',
      'bienestar.retos': '{"actual":{"lunes":"2026-10-12","id":"estudio","marcas":[]},"completados":2}',
    }, antes: (repo) async {
      // Seis meses de estudio con días sueltos.
      final ids = ['fis', 'mat', 'qui', 'his', 'ing', null];
      var n = 0;
      for (var i = 1; i < 180; i++) {
        final d = DateTime(2026, 10, 14 - i);
        if ((i * 7) % 5 == 0 || (i % 11 == 3)) continue;
        final bloques = 1 + (i * 13) % 4;
        for (var b = 0; b < bloques; b++) {
          await repo.anadirSesion(SesionEstudio(
            id: 'h${n++}',
            asignaturaId: ids[(i + b) % ids.length],
            inicio: DateTime(d.year, d.month, d.day, 17 + b),
            minutos: 25,
          ));
        }
      }
      for (var i = 1; i < 14; i++) {
        final d = DateTime(2026, 10, 14 - i);
        await repo.guardarSueno(Sueno(
          id: Sueno.idDe(d),
          fecha: d,
          acostarse: 23 * 60 + (i % 3) * 30,
          levantarse: 7 * 60 + (i % 2) * 30,
        ));
        await repo.guardarEntrada(EntradaDiario(id: 'a$i', fecha: d, texto: 'Día $i', animo: Animo.desde(2 + (i * 7) % 4)));
      }
    });
    await capturar('61_hoy_bienestar');
    await irAPestana(tester, 'Yo');
    await abrir(tester, 'Tu progreso');
    await capturar('62_progreso');
    await tester.scrollUntilVisible(find.text('Logros').last, 300);
    await abrir(tester, 'Logros');
    await capturar('63_logros');
  });

  testWidgets('fase 12: horario, imagen, QR y sonidos', (tester) async {
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 16), alto: 1800, guardado: {
      ..._conPerfil,
      'pomodoro.sonido': '{"tipo":"lluvia","volumen":0.6}',
    }, antes: (repo) async {
      await repo.guardarActividad(const Actividad(
        id: 'ing',
        nombre: 'Academia de inglés',
        dias: {1, 3},
        inicio: 17 * 60,
        fin: 18 * 60 + 30,
        colorId: 'tonal:salvia',
        lugar: 'Calle Mayor 3',
      ));
    });
    await irAPestana(tester, 'Semana');
    await capturar('64_horario_extraescolar');
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await abrir(tester, 'Horario como imagen');
    await capturar('65_horario_imagen');
    volver(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await abrir(tester, 'Pasar mi horario (QR)');
    await capturar('66_horario_qr');
    volver(tester);
    await tester.pumpAndSettle();
    await irAPestana(tester, 'Hoy');
    await tester.tap(find.text('Pomodoro').first);
    await tester.pumpAndSettle();
    await capturar('67_pomodoro_sonidos');
  });

  // Tu color: azul, pastel de día y vivo de noche.
  for (final (nombre, ahora, estilo) in [('dia', martesManana, 'Pastel'), ('noche', martesNoche, 'Vivo')]) {
    testWidgets('tu color ($nombre)', (tester) async {
      await arrancar(tester, ahora: ahora, alto: 1900);
      await tester.tap(find.byTooltip('Ajustes'));
      await tester.pumpAndSettle();
      await abrir(tester, 'Colores');
      await abrir(tester, 'Tu color');
      await tester.scrollUntilVisible(find.bySemanticsLabel('Color de 210 grados'), 300,
          scrollable: find.byType(Scrollable).first);
      await tester.tap(find.bySemanticsLabel('Color de 210 grados'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(estilo).last);
      await tester.pumpAndSettle();
      await capturar('15_tu_color_$nombre');
      final nav = tester.state<NavigatorState>(find.byType(Navigator).first);
      nav.pop();
      await tester.pumpAndSettle();
      nav.pop();
      await tester.pumpAndSettle();
      await capturar('15b_hoy_tu_color_$nombre');
    });
  }

  // La barra lateral de la tablet: ancha (tumbada) y estrecha (de pie), de día y de noche.
  for (final (nombre, ancho, alto, ahora) in [
    ('tablet_dia', 1152.0, 720.0, martesManana),
    ('tablet_noche', 1152.0, 720.0, martesNoche),
    ('tablet_vertical', 720.0, 1152.0, martesManana),
  ]) {
    testWidgets('barra lateral ($nombre)', (tester) async {
      await arrancar(tester, ahora: ahora, ancho: ancho, alto: alto);
      await capturar('16_barra_$nombre');
      await irAPestana(tester, 'Semana');
      await capturar('16b_barra_${nombre}_semana');
    });
  }

  testWidgets('fase 14: temas, iconos, texto y copia automática', (tester) async {
    await arrancar(tester, ahora: martesNoche, alto: 1500);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await abrir(tester, 'Colores');
    await tester.scrollUntilVisible(find.bySemanticsLabel('Combinación Sakura'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Combinación Sakura'));
    await tester.pumpAndSettle();
    await capturar('68_colores_sakura');
    await tester.scrollUntilVisible(find.text('Día'), -300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Día'));
    await tester.pumpAndSettle();
    await capturar('69_colores_sakura_dia');
    volver(tester);
    await tester.pumpAndSettle();
    await abrir(tester, 'Tema y horario');
    await tester.scrollUntilVisible(find.bySemanticsLabel('Icono: Planeta'), 300);
    await tester.tap(find.bySemanticsLabel('Icono: Planeta'));
    await tester.pumpAndSettle();
    await capturar('70_tema_icono');
    await tester.pump(const Duration(seconds: 1)); // aviso pendiente al icono
    volver(tester);
    await tester.pumpAndSettle();
    await abrir(tester, 'Tamaño del texto');
    await abrir(tester, 'Grande');
    await capturar('71_tamano_texto');
    volver(tester);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Copia de seguridad'), 300);
    await abrir(tester, 'Copia de seguridad');
    await capturar('72_copia_automatica');
  });

  testWidgets('fase 15: horario desde una foto', (tester) async {
    final casillas = [for (final f in clasesFoto) f == null ? null : [...f]];
    casillas[4]![4] = 'PROY';
    casillas[2]![0] = 'Fsica';
    casillas[6]![1] = 'Valores';
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 17), alto: 2000, mas: [
      lectorFotosProvider.overrideWithValue(LectorFalso(foto(casillas: casillas, horas: horasFoto))),
    ]);
    await irAPestana(tester, 'Semana');
    await tester.tap(find.byTooltip('Más opciones'));
    await tester.pumpAndSettle();
    await abrir(tester, 'Horario desde una foto');
    await capturar('73_foto_elegir');
    await abrir(tester, 'Elegir de la galería');
    await capturar('74_foto_revisar');
    await tester.tap(find.bySemanticsLabel(RegExp('^Leído PROY')));
    await tester.pumpAndSettle();
    await capturar('75_foto_aclarar');
    await tester.enterText(find.byType(TextField), 'Proyecto de investigación');
    await tester.tap(find.byTooltip('Usar este nombre'));
    await tester.pumpAndSettle();
    await abrir(tester, 'Poner este horario');
    await abrir(tester, 'Cambiar');
    await capturar('76_foto_semana');
  });

  testWidgets('fase 16: tablet', (tester) async {
    await arrancar(tester, ahora: martesManana, ancho: 1280, alto: 800);
    await capturar('77_tablet_hoy');
    await irAPestana(tester, 'Semana');
    await capturar('78_tablet_semana');
    await irAPestana(tester, 'Apuntes');
    await capturar('95_pc_apuntes');
    await arrancar(tester, ahora: martesNoche, ancho: 800, alto: 1280);
    await irAPestana(tester, 'Notas');
    await capturar('79_tablet_vertical_notas');
  });

  testWidgets('fase 16: sincronizar aparatos', (tester) async {
    final db = await arrancar(tester, ahora: martesNoche, alto: 1100, mas: [
      servidorSincProvider.overrideWithValue((nombre) => _ServidorFalso(nombre)),
    ]);
    await tester.tap(find.byTooltip('Ajustes'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Sincronizar aparatos'), 300);
    await abrir(tester, 'Sincronizar aparatos');
    await capturar('80_sinc_inicio');
    // "Esperando al otro aparato…" gira sin parar: se avanza el reloj a mano.
    await tester.tap(find.text('Enseñar mi código'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await capturar('81_sinc_codigo');
    _ServidorFalso.ultimo!.terminar(const ResultadoSinc(filas: 14, ajustes: 2, otro: 'el móvil'));
    await tester.pumpAndSettle();
    await capturar('82_sinc_hecho');
    expect(db, isNotNull);
  });

  testWidgets('fase 17: apuntes con bloques, temas y archivos', (tester) async {
    await arrancar(tester, ahora: martesNoche, alto: 1500, antes: (repo) async {
      await repo.crearCarpeta(asignaturaId: 'ing', nombre: 'Bloque 1 · School life');
      final b2 = await repo.crearCarpeta(asignaturaId: 'ing', nombre: 'Bloque 2 · Holidays');
      await repo.crearCarpeta(asignaturaId: 'ing', padreId: b2, nombre: 'Listening');
      await repo.anadirTemas('ing', ['Beach vocabulary', 'Weather and seasons', 'Past simple'], carpetaId: b2);
      final temas = await repo.verTemas().first;
      final playa = temas.firstWhere((t) => t.titulo == 'Beach vocabulary');
      await repo.guardarTema(playa.marcarEstudiado(DateTime(2026, 10, 12)));
      final tiempo = temas.firstWhere((t) => t.titulo == 'Weather and seasons');
      await repo.guardarTema(tiempo.marcarEstudiado(DateTime(2026, 10, 13)));
      for (final a in [
        Archivo(id: 'a1', nombre: 'Beach vocabulary - worksheet', extension: 'pdf', tamano: 2400000, asignaturaId: 'ing',
            carpetaId: b2, temaId: playa.id, paginas: 6, ultimaPagina: 3, abiertoEn: DateTime(2026, 10, 13, 20)),
        Archivo(id: 'a2', nombre: 'Pizarra 13-10', extension: 'jpg', tamano: 1300000, asignaturaId: 'ing', carpetaId: b2, temaId: playa.id),
        Archivo(id: 'a3', nombre: 'Song - Summer holidays', extension: 'mp3', tamano: 4100000, asignaturaId: 'ing', carpetaId: b2, temaId: playa.id),
        Archivo(id: 'a4', nombre: 'Holidays reading', extension: 'docx', tamano: 380000, asignaturaId: 'ing', carpetaId: b2),
        Archivo(id: 'a5', nombre: 'Unit 4 presentation', extension: 'pptx', tamano: 5200000, asignaturaId: 'ing', carpetaId: b2),
        Archivo(id: 'a6', nombre: 'Tema 3 - Campo eléctrico', extension: 'pdf', tamano: 3100000, asignaturaId: 'fis',
            paginas: 24, ultimaPagina: 12, abiertoEn: DateTime(2026, 10, 13, 19)),
        const Archivo(id: 'a7', nombre: 'Circular excursión Granada', extension: 'pdf', tamano: 210000, paginas: 2),
      ]) {
        await repo.guardarArchivo(a);
      }
    });
    await irAPestana(tester, 'Apuntes');
    await capturar('83_apuntes');
    await abrir(tester, 'Inglés');
    await capturar('84_apuntes_asignatura');
    await abrir(tester, 'Bloque 2 · Holidays');
    await capturar('85_apuntes_bloque');
    await abrir(tester, 'Beach vocabulary');
    await capturar('86_apuntes_tema');
    volver(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await capturar('87_apuntes_anadir');
  });

  testWidgets('1.13.1: notas que cuentan igual', (tester) async {
    await arrancar(tester, ahora: martesManana, alto: 1700, guardado: const {..._conPerfil, 'notas.objetivo': 8.0}, antes: (repo) async {
      await repo.borrarNota('n11');
      await repo.borrarNota('n12');
      for (final (id, desc, valor) in [('i1', 'Reading', 7.0), ('i2', 'Listening', 6.5), ('i3', 'Speaking', 8.0)]) {
        await repo.guardarNota(Nota(id: id, asignaturaId: 'ing', descripcion: desc, valor: valor, peso: 0));
      }
    });
    await irAPestana(tester, 'Notas');
    await capturar('99_notas_iguales');
    await tester.tap(find.text('Inglés'));
    await tester.pumpAndSettle();
    await capturar('100_notas_iguales_asignatura');
    await tester.tap(find.byTooltip('Nueva nota'));
    await tester.pumpAndSettle();
    await capturar('101_nueva_nota_igual');
    await tester.tap(find.text('Con su peso (%)'));
    await tester.pumpAndSettle();
    await capturar('102_nueva_nota_con_peso');
  });

  testWidgets('pomodoro y carga', (tester) async {
    await arrancar(tester, ahora: martesNoche);
    await tester.tap(find.text('Empezar Pomodoro'));
    await tester.pumpAndSettle();
    await capturar('10_pomodoro');
  });
}

/// Servidor de mentira: enseña un código fijo y "termina" cuando se le dice.
class _ServidorFalso extends ServidorSinc {
  _ServidorFalso(String nombre) : super(baseDatosDePrueba(), _PrefsVacias(), nombre: nombre) {
    ultimo = this;
  }

  static _ServidorFalso? ultimo;
  final _hecho = StreamController<ResultadoSinc>.broadcast();

  @override
  Stream<ResultadoSinc> get resultados => _hecho.stream;

  @override
  Future<ConexionSinc> abrir({bool soloEsteAparato = false, int puerto = 0}) async =>
      const ConexionSinc(ips: ['192.168.1.37'], puerto: 53123, clave: '482193', nombre: 'el PC');

  void terminar(ResultadoSinc r) => _hecho.add(r);

  @override
  Future<void> dispose() async {}
}

class _PrefsVacias implements SharedPreferences {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
