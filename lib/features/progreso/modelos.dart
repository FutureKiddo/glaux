// Tu progreso y bienestar: sueño, agua, retos semanales y logros.
import '../../core/formato.dart';

/// Una noche de sueño. [fecha] es el día en que te levantas.
class Sueno {
  const Sueno({required this.id, required this.fecha, required this.acostarse, required this.levantarse, this.calidad});

  /// El id es la fecha ("2026-10-14"): así hay una noche por día.
  static String idDe(DateTime fecha) =>
      '${fecha.year}-${fecha.month.toString().padLeft(2, '0')}-${fecha.day.toString().padLeft(2, '0')}';

  final String id;
  final DateTime fecha;

  /// Minutos desde medianoche (23:30 → 1410; 0:30 → 30).
  final int acostarse;
  final int levantarse;

  /// 1 = fatal … 5 = genial.
  final int? calidad;

  /// Minutos dormidos (cruzando la medianoche si hace falta).
  int get minutos => (levantarse - acostarse + 1440) % 1440;

  double get horas => minutos / 60;
}

/// "7 h 30 min"
String horasTexto(int minutos) {
  final h = minutos ~/ 60;
  final m = minutos % 60;
  return m == 0 ? '$h h' : '$h h $m min';
}

/// Días seguidos (hasta [hoy] o ayer) en los que se cumple [cumple].
int rachaDias(Set<DateTime> dias, DateTime hoy) {
  var d = soloFecha(hoy);
  if (!dias.contains(d)) d = DateTime(d.year, d.month, d.day - 1);
  var n = 0;
  while (dias.contains(d)) {
    n++;
    d = DateTime(d.year, d.month, d.day - 1);
  }
  return n;
}

/// La racha más larga de días seguidos.
int mejorRachaDias(Set<DateTime> dias) {
  final ordenados = dias.map(soloFecha).toSet().toList()..sort();
  var mejor = 0;
  var actual = 0;
  DateTime? anterior;
  for (final d in ordenados) {
    actual = anterior != null && diasEntre(anterior, d) == 1 ? actual + 1 : 1;
    if (actual > mejor) mejor = actual;
    anterior = d;
  }
  return mejor;
}

/// Lunes de la semana de [dia].
DateTime lunesDe(DateTime dia) => DateTime(dia.year, dia.month, dia.day - (dia.weekday - 1));
