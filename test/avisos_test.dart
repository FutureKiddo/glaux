import 'package:app_estudios/core/avisos.dart';
import 'package:app_estudios/features/avisos/planificador.dart';
import 'package:app_estudios/features/examenes/modelos.dart';
import 'package:app_estudios/features/habitos/modelos.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

final hoy = DateTime(2026, 10, 14); // miércoles
const asignaturas = [Asignatura(id: 'fis', nombre: 'Física', colorId: 'tonal:melocoton')];

List<AvisoProgramado> planificar({
  List<Tarea> tareas = const [],
  List<Habito> habitos = const [],
  AjustesAvisos ajustes = const AjustesAvisos(),
}) =>
    planificarAvisos(hoy: hoy, tareas: tareas, habitos: habitos, asignaturas: asignaturas, ajustes: ajustes);

void main() {
  test('Examen: 3 días antes y el día antes, a las 19:00', () {
    final a = planificar(tareas: [
      Tarea(id: 'e', tipo: TipoTarea.examen, titulo: 'Examen de Física', asignaturaId: 'fis', detalle: 'Tema 4',
          fecha: DateTime(2026, 10, 19)),
    ]);
    expect(a.map((x) => x.cuando), [DateTime(2026, 10, 16, 19), DateTime(2026, 10, 18, 19)]);
    expect(a.first.titulo, 'En 3 días: Examen de Física');
    expect(a.last.titulo, 'Mañana: Examen de Física');
    expect(a.last.texto, 'Física · Tema 4');
    expect(a.every((x) => x.canal == CanalAviso.tareas && x.destino == 'examenes'), isTrue);
  });

  test('Entrega: solo el día antes; lo hecho y lo pasado no avisan', () {
    final a = planificar(tareas: [
      Tarea(id: '1', tipo: TipoTarea.entrega, titulo: 'Trabajo', fecha: DateTime(2026, 10, 16)),
      Tarea(id: '2', tipo: TipoTarea.examen, titulo: 'Hecho', fecha: DateTime(2026, 10, 20), hecha: true),
      Tarea(id: '3', tipo: TipoTarea.examen, titulo: 'Pasado', fecha: DateTime(2026, 10, 10)),
    ]);
    expect(a.map((x) => x.titulo), ['Mañana: Trabajo']);
    expect(a.single.cuando, DateTime(2026, 10, 15, 19));
  });

  test('Resumen de lo que hay para mañana', () {
    final a = planificar(tareas: [
      Tarea(id: '1', tipo: TipoTarea.tarea, titulo: 'Inglés tarea', fecha: DateTime(2026, 10, 15)),
      Tarea(id: '2', tipo: TipoTarea.otro, titulo: 'Traer dinero banda!', fecha: DateTime(2026, 10, 15)),
      Tarea(id: '3', tipo: TipoTarea.estudio, titulo: 'Estudiar química', asignaturaId: 'fis',
          fecha: DateTime(2026, 10, 17)),
    ], ajustes: const AjustesAvisos(horaTarde: 20 * 60 + 30));
    expect(a, hasLength(2));
    expect((a[0].titulo, a[0].texto, a[0].cuando),
        ('Para mañana: 2 cosas', 'Inglés tarea · Traer dinero banda!', DateTime(2026, 10, 14, 20, 30)));
    expect((a[1].titulo, a[1].texto), ('Para mañana: Estudiar química', 'Física'));
  });

  test('Hábitos: a su hora, solo los días que tocan y si no está hecho', () {
    final a = planificar(habitos: [
      Habito(id: 'h', nombre: 'Leer', icono: 'leer', dias: const {3, 4}, hora: 22 * 60,
          hechos: {DateTime(2026, 10, 14)}),
      const Habito(id: 'sin', nombre: 'Sin aviso', icono: 'agua', dias: {1, 2, 3, 4, 5, 6, 7}, hora: 9 * 60, aviso: false),
      const Habito(id: 'nohora', nombre: 'Sin hora', icono: 'agua', dias: {1, 2, 3, 4, 5, 6, 7}),
    ]);
    // Hoy (miércoles) ya está hecho: el primero es mañana jueves; luego cada miércoles y jueves.
    expect(a.first.cuando, DateTime(2026, 10, 15, 22));
    expect(a.first.titulo, 'Hora de: Leer');
    expect(a.first.texto, 'Llevas 1 día seguidos. No rompas la racha.');
    expect(a.every((x) => x.titulo == 'Hora de: Leer'), isTrue);
    expect(a.every((x) => x.cuando.weekday == 3 || x.cuando.weekday == 4), isTrue);
  });

  test('Si apagas un tipo de aviso, no se programa', () {
    final a = planificar(
      tareas: [Tarea(id: 'e', tipo: TipoTarea.examen, titulo: 'X', fecha: DateTime(2026, 10, 19))],
      habitos: [const Habito(id: 'h', nombre: 'Leer', icono: 'leer', dias: {1, 2, 3, 4, 5, 6, 7}, hora: 22 * 60)],
      ajustes: const AjustesAvisos(examenes: false, habitos: false),
    );
    expect(a, isEmpty);
  });

  test('Los ids son estables, distintos y no chocan con los del Pomodoro', () {
    expect(idEstable('tarea:a:1'), idEstable('tarea:a:1'));
    expect(idEstable('tarea:a:1'), isNot(idEstable('tarea:a:3')));
    expect(idEstable('cualquier cosa'), greaterThanOrEqualTo(kIdPlanificadosDesde));
  });

  test('La alarma del Pomodoro viene puesta y se guarda al quitarla', () {
    // Los ajustes guardados antes de que existiera la alarma la traen puesta.
    expect(AjustesAvisos.fromJson('{"pomodoro": true}').alarmaPomodoro, isTrue);
    final sin = AjustesAvisos.fromJson(const AjustesAvisos(alarmaPomodoro: false).toJson());
    expect((sin.alarmaPomodoro, sin.pomodoro), (false, true));
  });
}
