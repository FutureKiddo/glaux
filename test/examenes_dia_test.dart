import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/features/examenes/analizador_recordatorios.dart';
import 'package:app_estudios/features/examenes/dia_examen.dart';
import 'package:app_estudios/features/examenes/modelos.dart';
import 'package:app_estudios/features/examenes/resumen_semana.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

const asignaturas = [
  Asignatura(id: 'fis', nombre: 'Física', colorId: 'tonal:menta'),
  Asignatura(id: 'mat', nombre: 'Matemáticas II', colorId: 'tonal:cielo'),
];
const horario = Horario(asignaturas: asignaturas, clases: []);

DateTime dia(int d) => DateTime(2026, 10, d);

void main() {
  setUpAll(() => initializeDateFormatting(kLocale));

  final tareas = [
    Tarea(id: 'e1', tipo: TipoTarea.examen, titulo: 'Examen de Física', asignaturaId: 'fis', fecha: dia(15)),
    Tarea(id: 'e2', tipo: TipoTarea.examen, titulo: 'Examen de Física (tema 5)', asignaturaId: 'fis', fecha: dia(22)),
    Tarea(id: 'm1', tipo: TipoTarea.entrega, titulo: 'Integrales', asignaturaId: 'mat', fecha: dia(16), detalle: 'Hoja 3'),
  ];

  group('Cambio de fecha: qué tarea se mueve', () {
    RecordatorioDetectado cambio(String texto) =>
        analizarRecordatorios(texto, fechaMensaje: dia(14), asignaturas: asignaturas).recordatorios.single;

    test('Sin fecha de antes: la próxima de esa asignatura y tipo', () {
      expect(buscarTareaQueCambia(cambio('El examen de física se pasa al viernes'), tareas, dia(14))?.id, 'e1');
    });

    test('Con la fecha de antes: justo esa', () {
      final r = cambio('El examen de física del 22 de octubre se aplaza al 29 de octubre');
      expect(buscarTareaQueCambia(r, tareas, dia(14))?.id, 'e2');
    });

    test('Si no hay ninguna parecida, no mueve nada', () {
      expect(buscarTareaQueCambia(cambio('El examen de mates se pasa al viernes'), tareas, dia(14)), isNull);
    });
  });

  test('Resumen de la semana para el grupo', () {
    final texto = resumenSemana(tareas: tareas, horario: horario, lunes: dia(12));
    expect(texto, '*📚 Semana del 12 al 16 de octubre*\n'
        '\n*Jueves 15*\n'
        '📝 Examen de Física (Física)\n'
        '\n*Viernes 16*\n'
        '📤 Integrales (Matemáticas II · Hoja 3)');
    expect(resumenSemana(tareas: const [], horario: horario, lunes: dia(26)), contains('Nada apuntado'));
  });

  test('Qué llevar: el examen de mañana por la tarde, o el de hoy por la mañana', () {
    expect(examenParaPreparar(tareas, DateTime(2026, 10, 14, 10)), isNull); // mañana, pero aún es por la mañana
    expect(examenParaPreparar(tareas, DateTime(2026, 10, 14, 18))?.id, 'e1');
    expect(examenParaPreparar(tareas, DateTime(2026, 10, 15, 8))?.id, 'e1');
    expect(examenParaPreparar(tareas, DateTime(2026, 10, 15, 16)), isNull); // ya pasó
  });

  test('Qué tal te ha salido: el mismo día por la tarde y los días siguientes', () {
    expect(examenesSinValorar(tareas, DateTime(2026, 10, 15, 10)), isEmpty);
    expect(examenesSinValorar(tareas, DateTime(2026, 10, 15, 16)).map((t) => t.id), ['e1']);
    expect(examenesSinValorar(tareas, DateTime(2026, 10, 17, 9)).map((t) => t.id), ['e1']);
    final valorado = [tareas.first.copyWith(sensacion: () => 4)];
    expect(examenesSinValorar(valorado, DateTime(2026, 10, 16, 9)), isEmpty);
  });

  test('Predicciones: cuánto aciertas con tu nota', () {
    Tarea con(double esperada, double real) =>
        tareas.first.copyWith(notaEsperada: () => esperada, notaReal: () => real);
    expect(Predicciones.de([con(6, 7)]), isNull); // hacen falta al menos 2
    final p = Predicciones.de([con(6, 7), con(8, 7.5), con(5, 6)])!;
    expect(p.cuantas, 3);
    expect(p.desvioMedio, closeTo(0.833, 0.01));
    expect(p.diferenciaMedia, closeTo(0.5, 0.01));
  });

  test('Exámenes de los próximos 7 días', () {
    expect(examenesProximos(tareas, dia(14)).map((t) => t.id), ['e1']);
    expect(examenesProximos(tareas, dia(16)).map((t) => t.id), ['e2']);
  });
}
