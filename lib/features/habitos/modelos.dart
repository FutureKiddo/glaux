import '../../core/formato.dart';

/// Un hábito (beber agua, leer, hacer deporte...).
class Habito {
  const Habito({
    required this.id,
    required this.nombre,
    required this.icono,
    required this.dias,
    this.hora,
    this.aviso = true,
    this.hechos = const {},
  });

  final String id;
  final String nombre;

  /// Clave del icono (ver `iconos_habito.dart`).
  final String icono;

  /// Días de la semana en que toca: 1 = lunes … 7 = domingo.
  final Set<int> dias;

  /// Hora opcional en minutos desde medianoche.
  final int? hora;

  /// Si avisa con una notificación a su hora (solo si tiene hora).
  final bool aviso;

  /// Días en que se completó (solo la fecha).
  final Set<DateTime> hechos;

  bool tocaEl(DateTime dia) => dias.contains(dia.weekday);

  bool hechoEl(DateTime dia) => hechos.contains(soloFecha(dia));

  /// Días seguidos completados (solo cuentan los días que toca).
  /// Si hoy aún no está hecho, la racha no se rompe hasta mañana.
  int racha(DateTime hoy) {
    var dia = soloFecha(hoy);
    if (!hechoEl(dia)) dia = DateTime(dia.year, dia.month, dia.day - 1);
    var racha = 0;
    // Límite de seguridad por si un hábito no tiene días marcados.
    for (var i = 0; i < 400; i++) {
      if (tocaEl(dia)) {
        if (!hechoEl(dia)) break;
        racha++;
      }
      dia = DateTime(dia.year, dia.month, dia.day - 1);
    }
    return racha;
  }

  Habito copyWith({
    String? nombre,
    String? icono,
    Set<int>? dias,
    int? Function()? hora,
    bool? aviso,
    Set<DateTime>? hechos,
  }) =>
      Habito(
        id: id,
        nombre: nombre ?? this.nombre,
        icono: icono ?? this.icono,
        dias: dias ?? this.dias,
        hora: hora != null ? hora() : this.hora,
        aviso: aviso ?? this.aviso,
        hechos: hechos ?? this.hechos,
      );

  /// La racha más larga que has tenido (solo cuentan los días que toca).
  int mejorRacha() {
    if (hechos.isEmpty) return 0;
    final ordenados = hechos.toList()..sort();
    var mejor = 0;
    var actual = 0;
    DateTime? anterior;
    for (final d in ordenados) {
      if (!tocaEl(d)) continue;
      // ¿El día que tocaba antes de este también se hizo?
      if (anterior != null) {
        var previo = DateTime(d.year, d.month, d.day - 1);
        for (var i = 0; i < 7 && !tocaEl(previo); i++) {
          previo = DateTime(previo.year, previo.month, previo.day - 1);
        }
        actual = previo == anterior ? actual + 1 : 1;
      } else {
        actual = 1;
      }
      if (actual > mejor) mejor = actual;
      anterior = d;
    }
    return mejor;
  }
}
