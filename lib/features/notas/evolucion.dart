// Cómo van las notas a lo largo del curso (para las gráficas y los avisos).
import '../../core/formato.dart';
import '../horario/modelos.dart';
import 'modelos.dart';

/// Media del curso al final de cada semana (de lunes a domingo), desde la
/// semana de la primera nota hasta la de [hoy]. Las notas sin fecha no cuentan.
List<(DateTime, double)> mediaPorSemanas(List<Nota> notas, DateTime hoy) {
  final conFecha = notas.where((n) => n.fecha != null).toList();
  if (conFecha.isEmpty) return const [];
  final primera = conFecha.map((n) => soloFecha(n.fecha!)).reduce((a, b) => a.isBefore(b) ? a : b);
  var domingo = DateTime(primera.year, primera.month, primera.day + (7 - primera.weekday));
  final ultimo = DateTime(hoy.year, hoy.month, hoy.day + (7 - hoy.weekday));
  final puntos = <(DateTime, double)>[];
  while (!domingo.isAfter(ultimo)) {
    final hasta = domingo;
    final media = resumirCurso(conFecha.where((n) => !soloFecha(n.fecha!).isAfter(hasta))).media;
    if (media != null) puntos.add((hasta, media));
    domingo = DateTime(domingo.year, domingo.month, domingo.day + 7);
  }
  return puntos;
}

/// Una nota de una asignatura y cómo quedó la media de la asignatura tras ella.
class PuntoEvolucion {
  const PuntoEvolucion(this.nota, this.mediaTras);

  final Nota nota;
  final double mediaTras;
}

/// Las notas de una asignatura en orden (evaluación y fecha) con su media acumulada.
List<PuntoEvolucion> evolucionAsignatura(List<Nota> notas, String asignaturaId) {
  final suyas = notas.where((n) => n.asignaturaId == asignaturaId).toList()
    ..sort((a, b) {
      final ev = a.evaluacion.compareTo(b.evaluacion);
      if (ev != 0) return ev;
      return (a.fecha ?? DateTime(2000)).compareTo(b.fecha ?? DateTime(2000));
    });
  final puntos = <PuntoEvolucion>[];
  for (var i = 0; i < suyas.length; i++) {
    final media = resumirCurso(suyas.take(i + 1)).asignaturas[asignaturaId]?.media;
    if (media != null) puntos.add(PuntoEvolucion(suyas[i], media));
  }
  return puntos;
}

/// Asignaturas con media por debajo de 5 (de peor a mejor).
List<(Asignatura, double)> asignaturasEnPeligro(ResumenNotas resumen, List<Asignatura> asignaturas) => [
      for (final a in asignaturas)
        if (resumen.asignaturas[a.id]?.media case final m? when m < 5) (a, m),
    ]..sort((x, y) => x.$2.compareTo(y.$2));
