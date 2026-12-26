import 'package:app_estudios/core/datos_ejemplo.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/features/examenes/modelos.dart';
import 'package:app_estudios/features/habitos/modelos.dart';
import 'package:app_estudios/features/pomodoro/modelos.dart';
import 'package:app_estudios/theme/ajustes_tema.dart';
import 'package:app_estudios/theme/seleccion_colores.dart';
import 'package:app_estudios/widgets_android/widgets_android.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

final martes = DateTime(2026, 10, 13);

Map<String, Object?> tramoA(Map<String, Object> plan, String dia, int minuto) {
  final tramos = ((plan[dia]! as Map)['tramos'] as List).cast<Map<String, Object?>>();
  return tramos.firstWhere((t) => (t['desde']! as int) <= minuto && minuto < (t['hasta']! as int));
}

void main() {
  late Map<String, Object> plan;

  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    plan = planParaWidgets(
    hoy: martes,
    horario: DatosEjemplo.horario(),
    tareas: [
      Tarea(id: 'e', tipo: TipoTarea.examen, titulo: 'Examen de Física', asignaturaId: 'fis',
          detalle: 'Tema 4', fecha: DateTime(2026, 10, 14)),
    ],
    notas: const [],
    objetivo: null,
    habitos: [
      Habito(id: 'h', nombre: 'Leer', icono: 'leer', dias: const {1, 2, 3, 4, 5, 6, 7}, hechos: {martes}),
    ],
    horarioDia: const AjustesTema(),
  );
  });

  test('Plan de 7 días, con tramos que cubren todo el día sin huecos', () {
    expect(plan.keys, hasLength(7));
    final tramos = ((plan['2026-10-13']! as Map)['tramos'] as List).cast<Map<String, Object?>>();
    expect(tramos.first['desde'], 0);
    expect(tramos.last['hasta'], 1440);
    for (var i = 1; i < tramos.length; i++) {
      expect(tramos[i]['desde'], tramos[i - 1]['hasta']);
    }
  });

  test('En clase, en el recreo y de noche enseña lo que toca', () {
    final clase = tramoA(plan, '2026-10-13', 10 * 60 + 40);
    expect((clase['etiqueta'], clase['titulo']), ('Ahora', 'Filosofía'));
    expect(clase['detalle'], 'Aula 14 · hasta las 11:15');
    expect(clase['siguiente'], 'Después: Lengua y Literatura · 11:45');
    expect(clase['colorClaro'], isA<String>());

    final recreo = tramoA(plan, '2026-10-13', 11 * 60 + 20);
    expect((recreo['etiqueta'], recreo['detalle']), ('Recreo', 'Vuelves a clase a las 11:45'));

    final noche = tramoA(plan, '2026-10-13', 21 * 60);
    expect(noche['noche'], isTrue);
    expect((noche['etiqueta'], noche['titulo']), ('Para esta noche', 'Examen de Física'));
    expect(noche['siguiente'], 'Mañana empieza con Historia de España · 8:30');
  });

  test('Hábitos de cada día con su estado', () {
    final martesHabitos = (plan['2026-10-13']! as Map)['habitos'] as List;
    final miercoles = (plan['2026-10-14']! as Map)['habitos'] as List;
    expect(martesHabitos.single, {'id': 'h', 'nombre': 'Leer', 'hecho': true});
    expect(miercoles.single, {'id': 'h', 'nombre': 'Leer', 'hecho': false});
  });

  test('Próximos exámenes y entregas, sin lo hecho ni lo pasado', () {
    final lista = examenesParaWidgets([
      Tarea(id: '1', tipo: TipoTarea.examen, titulo: 'Pasado', fecha: DateTime(2026, 10, 1)),
      Tarea(id: '2', tipo: TipoTarea.entrega, titulo: 'Trabajo', fecha: DateTime(2026, 10, 20)),
      Tarea(id: '3', tipo: TipoTarea.examen, titulo: 'Examen', asignaturaId: 'fis', fecha: DateTime(2026, 10, 15)),
      Tarea(id: '4', tipo: TipoTarea.tarea, titulo: 'Deberes', fecha: DateTime(2026, 10, 14)),
      Tarea(id: '5', tipo: TipoTarea.examen, titulo: 'Hecho', fecha: DateTime(2026, 10, 16), hecha: true),
    ], DatosEjemplo.horario(), martes);
    expect(lista.map((e) => e['titulo']), ['Examen', 'Trabajo']);
    expect(lista.first, {'titulo': 'Examen', 'asignatura': 'Física', 'fecha': '2026-10-15', 'tipo': 'Examen'});
  });

  test('Colores en los dos temas, en formato #AARRGGBB', () {
    final c = coloresParaWidgets(const SeleccionColores());
    expect((c['oscuro']! as Map)['fondo'], '#FF17151C');
    expect((c['claro']! as Map)['fondo'], '#FFF4EFE7');
    expect((c['oscuro']! as Map)['acento'], '#FFD6F27C');
  });

  test('Pomodoro en marcha: hora de fin y asignatura', () {
    final fin = DateTime(2026, 10, 13, 17, 25);
    final p = pomodoroParaWidgets(
      EstadoPomodoro(fin: fin, asignaturaId: 'fis'),
      const AjustesPomodoro(),
      DatosEjemplo.horario(),
    );
    expect(p, {
      'estado': 'marcha',
      'fase': 'Concentración',
      'fin': fin.millisecondsSinceEpoch,
      'minutos': 25,
      'asignatura': 'Física',
    });
  });

  test('Widget del horario: las clases de cada día, con su nombre, aula y color', () {
    final dia = plan['2026-10-13']! as Map;
    expect(dia['nombre'], 'Martes, 13 de octubre');
    final clases = (dia['clases'] as List).cast<Map<String, Object?>>();
    expect(clases.map((c) => c['nombre']), [
      'Química', 'Matemáticas II', 'Filosofía', 'Lengua y Literatura', 'Física', 'Historia de España',
    ]);
    expect((clases.first['inicio'], clases.first['fin'], clases.first['aula']), (510, 565, 'Lab. de Química'));
    expect(clases.first['colorClaro'], startsWith('#'));
    expect((dia['recreos'] as List).single, {'inicio': 675, 'fin': 705});
    // El sábado no hay clases ni recreos.
    final sabado = plan['2026-10-17']! as Map;
    expect(sabado['clases'], isEmpty);
    expect(sabado['recreos'], isEmpty);
  });

  test('Widgets de hábitos y de mañana: ids de los hábitos y tareas de cada día', () {
    final miercoles = plan['2026-10-14']! as Map;
    expect((miercoles['tareas'] as List).single, {'titulo': 'Examen de Física', 'tipo': 'Examen', 'asignatura': 'Física'});
    expect(((plan['2026-10-13']! as Map)['habitos'] as List).single, {'id': 'h', 'nombre': 'Leer', 'hecho': true});
  });
}
