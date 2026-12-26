import '../../core/formato.dart';
import 'jornada.dart';

/// Una asignatura (Matemáticas II, Física...).
class Asignatura {
  const Asignatura({required this.id, required this.nombre, required this.colorId});

  final String id;
  final String nombre;

  /// Id de un color de `Paletas.coloresAsignatura` (p. ej. `tonal:menta`).
  final String colorId;
}

/// Una clase del horario semanal.
class ClaseHorario {
  const ClaseHorario({
    required this.id,
    required this.asignaturaId,
    required this.diaSemana,
    required this.inicio,
    required this.fin,
    this.aula,
    this.franja = 0,
  });

  final String id;
  final String asignaturaId;

  /// 1 = lunes … 7 = domingo (igual que `DateTime.weekday`).
  final int diaSemana;

  /// 0 = primera clase del día.
  final int franja;

  /// Minutos desde medianoche: 8:30 → 510.
  final int inicio;
  final int fin;
  final String? aula;
}

/// Una actividad fuera de clase: academia, deporte, música...
class Actividad {
  const Actividad({
    required this.id,
    required this.nombre,
    required this.dias,
    required this.inicio,
    required this.fin,
    required this.colorId,
    this.lugar,
    this.aviso = false,
  });

  final String id;
  final String nombre;

  /// 1 = lunes … 7 = domingo.
  final Set<int> dias;

  /// Minutos desde medianoche.
  final int inicio;
  final int fin;
  final String colorId;
  final String? lugar;

  /// Avisar 15 minutos antes.
  final bool aviso;

  bool tocaEl(DateTime dia) => dias.contains(dia.weekday);
}

/// Un recreo (con su hora de inicio y de fin).
class Recreo {
  const Recreo(this.inicio, this.fin);

  final int inicio;
  final int fin;
}

/// El horario completo.
class Horario {
  const Horario({
    required this.asignaturas,
    required this.clases,
    this.recreos = const [],
    this.recreosEspeciales = const {},
    this.diasSinClase = const {},
    this.jornada = const Jornada(),
  });

  /// Sin asignaturas ni clases (al instalar la app).
  static const vacio = Horario(asignaturas: [], clases: []);

  final Jornada jornada;
  final List<Asignatura> asignaturas;
  final List<ClaseHorario> clases;
  /// Recreos de un día normal.
  final List<Recreo> recreos;

  /// Recreos de los días con horario especial: { día de la semana: recreos }.
  final Map<int, List<Recreo>> recreosEspeciales;

  /// Recreos de ese día de la semana (1 = lunes).
  List<Recreo> recreosDe(int dia) => recreosEspeciales[dia] ?? recreos;

  /// Festivos, puentes y vacaciones (solo la fecha, sin hora).
  final Set<DateTime> diasSinClase;

  /// Busca una asignatura por id. Si se borró, devuelve una genérica.
  Asignatura asignatura(String id) => asignaturas.firstWhere(
        (a) => a.id == id,
        orElse: () => Asignatura(id: id, nombre: 'Asignatura', colorId: 'tonal:lavanda'),
      );

  bool esDiaSinClase(DateTime dia) => diasSinClase.contains(soloFecha(dia));

  /// Clases de ese día, ordenadas por hora.
  List<ClaseHorario> clasesDelDia(DateTime dia) {
    if (esDiaSinClase(dia)) return const [];
    return clases.where((c) => c.diaSemana == dia.weekday).toList()
      ..sort((a, b) => a.inicio.compareTo(b.inicio));
  }
}
