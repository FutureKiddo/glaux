import 'package:app_estudios/core/datos_ejemplo.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/features/examenes/modelos.dart';
import 'package:app_estudios/features/habitos/modelos.dart';
import 'package:app_estudios/features/hoy/resumen_hoy.dart';
import 'package:app_estudios/features/notas/modelos.dart';
import 'package:app_estudios/theme/ajustes_tema.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

// El 13 de octubre de 2026 es martes.
DateTime martes(int h, [int m = 0]) => DateTime(2026, 10, 13, h, m);

ResumenHoy resumen(DateTime ahora, {List<Tarea> tareas = const []}) => calcularResumen(
      ahora: ahora,
      horario: DatosEjemplo.horario(),
      tareas: tareas,
      cuentaAtras: null,
      notas: DatosEjemplo.notas,
      mediaObjetivo: 8.5,
      habitos: const [],
    );

void main() {
  setUpAll(() => initializeDateFormatting(kLocale));

  test('Por defecto, modo noche de 20:00 a 7:00', () {
    expect(modoPara(martes(19, 59)), ModoHoy.dia);
    expect(modoPara(martes(20)), ModoHoy.noche);
    expect(modoPara(martes(2)), ModoHoy.noche);
    expect(modoPara(martes(6, 59)), ModoHoy.noche);
    expect(modoPara(martes(7)), ModoHoy.dia);
    expect(saludoPara(martes(9)), 'Buenos días');
    expect(saludoPara(martes(16)), 'Buenas tardes');
    expect(saludoPara(martes(22)), 'Buenas noches');
  });

  test('Horario personalizado, también con la noche después de medianoche', () {
    const buho = AjustesTema(inicioDia: 9 * 60, inicioNoche: 23 * 60 + 30);
    expect(modoPara(martes(22), buho), ModoHoy.dia);
    expect(modoPara(martes(23, 30), buho), ModoHoy.noche);
    expect(modoPara(martes(8, 59), buho), ModoHoy.noche);

    // La noche empieza a la 1:00 y el día a las 10:00.
    const tarde = AjustesTema(inicioDia: 10 * 60, inicioNoche: 60);
    expect(tarde.esDeNoche(martes(23, 59)), isFalse);
    expect(tarde.esDeNoche(martes(1)), isTrue);
    expect(tarde.esDeNoche(martes(9, 59)), isTrue);
    expect(tarde.esDeNoche(martes(10)), isFalse);

    // Minutos hasta el próximo cambio.
    const normal = AjustesTema();
    expect(normal.minutosHastaCambio(martes(19)), 60);
    expect(normal.minutosHastaCambio(martes(21)), 10 * 60);
    expect(normal.minutosHastaCambio(martes(6, 30)), 30);
  });

  test('Tema según el modo elegido', () {
    final noche = martes(22);
    final dia = martes(12);
    expect(const AjustesTema().temaPara(noche), ThemeMode.dark);
    expect(const AjustesTema().temaPara(dia), ThemeMode.light);
    expect(const AjustesTema(modo: ModoTema.oscuro).temaPara(dia), ThemeMode.dark);
    expect(const AjustesTema(modo: ModoTema.claro).temaPara(noche), ThemeMode.light);
    expect(const AjustesTema(modo: ModoTema.sistema).temaPara(noche), ThemeMode.system);
    expect(distanciaEnReloj(23 * 60 + 30, 30), 60);
  });

  test('En clase: asignatura actual, progreso y las siguientes', () {
    final r = resumen(martes(10, 40));
    final estado = r.estado as EnClase;
    expect(estado.actual.asignatura.nombre, 'Filosofía'); // martes 10:20–11:15
    expect(estado.progreso, closeTo(20 / 55, 0.001));
    expect(r.siguientes.map((c) => c.asignatura.id), ['len', 'fis', 'his']);
  });

  test('Recreo, antes de clase, clases terminadas y fin de semana', () {
    expect(resumen(martes(11, 20)).estado, isA<EnRecreo>());
    final antes = resumen(martes(8)).estado as AntesDeClase;
    expect(antes.primeraDelDia, isTrue);
    expect(antes.siguiente.asignatura.id, 'qui');
    expect(resumen(martes(16)).estado, isA<ClasesTerminadas>());
    expect(resumen(DateTime(2026, 10, 17, 11)).estado, isA<SinClaseHoy>()); // sábado
  });

  test('Noche: con qué empieza el próximo día de clase', () {
    final lunesNoche = resumen(DateTime(2026, 10, 12, 21, 30));
    expect(lunesNoche.proximoInicio!.titulo, 'Mañana empieza con…');
    expect(lunesNoche.proximoInicio!.primera.asignatura.id, 'qui');

    final viernesNoche = resumen(DateTime(2026, 10, 16, 21, 30));
    expect(viernesNoche.proximoInicio!.titulo, 'El lunes empieza con…');
    expect(viernesNoche.proximoInicio!.primera.asignatura.id, 'mat');

    // De madrugada, "mañana" ya es el propio día.
    final madrugada = resumen(martes(1));
    expect(madrugada.proximoInicio!.titulo, 'Mañana empieza con…');
    expect(madrugada.proximoInicio!.primera.asignatura.id, 'qui');
  });

  test('Noche: primero los exámenes cercanos; si no hay, lo que toca mañana', () {
    final conExamen = resumen(martes(21), tareas: [
      Tarea(id: 'a', asignaturaId: 'his', tipo: TipoTarea.examen, titulo: 'Examen de Historia',
          detalle: 'Tema 1', fecha: DateTime(2026, 10, 19)),
      Tarea(id: 'b', asignaturaId: 'fis', tipo: TipoTarea.examen, titulo: 'Examen de Física',
          detalle: 'Tema 4', fecha: DateTime(2026, 10, 14)),
      Tarea(id: 'c', asignaturaId: 'ing', tipo: TipoTarea.examen, titulo: 'Examen de Inglés',
          fecha: DateTime(2026, 11, 30)),
      // Deberes para mañana sin asignatura, y una tarea ya hecha (no sale).
      Tarea(id: 'd', tipo: TipoTarea.otro, titulo: 'Traer dinero para la orla', fecha: DateTime(2026, 10, 14)),
      Tarea(id: 'e', asignaturaId: 'len', tipo: TipoTarea.tarea, titulo: 'Comentario',
          fecha: DateTime(2026, 10, 14), hecha: true),
    ]);
    expect(conExamen.repasos.map((e) => e.titulo),
        ['Examen de Física', 'Traer dinero para la orla', 'Examen de Historia']);
    expect(conExamen.repasos.first.detalle, 'Mañana · Tema 4');
    expect(conExamen.repasos[1].asignatura, isNull);
    expect(conExamen.repasos[1].detalle, 'Mañana · Recordatorio');
    expect(conExamen.proximoExamen!.examen.id, 'b');
    final sinExamen = resumen(martes(21));
    expect(sinExamen.repasos.first.titulo, 'Repasa Historia de España'); // miércoles 8:30
  });

  test('Media general con coma decimal', () {
    expect(numero(mediaGeneral(DatosEjemplo.notas)!), '7,8');
    expect(mediaPonderada(const [
      Nota(id: '1', asignaturaId: 'x', descripcion: '', valor: 6, peso: 60),
      Nota(id: '2', asignaturaId: 'x', descripcion: '', valor: 9, peso: 40),
    ]), closeTo(7.2, 0.0001));
  });

  test('Racha de hábitos', () {
    final hoy = martes(12);
    final h = Habito(id: 'h', nombre: 'Leer', icono: 'leer', dias: const {1, 2, 3, 4, 5, 6, 7}, hechos: {
      DateTime(2026, 10, 10),
      DateTime(2026, 10, 11),
      DateTime(2026, 10, 12),
    });
    expect(h.racha(hoy), 3); // hoy aún sin hacer: no rompe la racha
    expect(h.copyWith(hechos: {...h.hechos, DateTime(2026, 10, 13)}).racha(hoy), 4);
    // Solo lunes: los demás días no cuentan ni rompen la racha.
    final soloLunes = Habito(id: 'l', nombre: 'Correr', icono: 'deporte', dias: const {1}, hechos: {
      DateTime(2026, 10, 5),
      DateTime(2026, 10, 12),
    });
    expect(soloLunes.racha(hoy), 2);
  });

  test('Días entre fechas aunque haya cambio de hora (25 de octubre)', () {
    expect(diasEntre(DateTime(2026, 10, 24), DateTime(2026, 10, 26)), 2);
    expect(cuandoEs(1), 'mañana');
  });
}
