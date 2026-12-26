// La cartera de minutos (fase B de Glaux): lo que estudias se convierte en minutos
// libres para las apps que bloquea Glaux (Instagram, TikTok, juegos...).
//
// - Ganas: por cada [ReglasCartera.minutosPorCredito] minutos de estudio, 1 minuto libre
//   (como mucho [ReglasCartera.topeDiario] al día). Sale solo de las sesiones de estudio,
//   así que no hay dos sitios que puedan no cuadrar.
// - Regalo: cada día empiezas con [ReglasCartera.regaloDiario] minutos que caducan a medianoche
//   (sin culpa: un rato libre no hay que ganárselo).
// - Gastas: al desbloquear una app eliges cuántos minutos; se gastan primero los más viejos.
// - Lo ganado caduca a los [ReglasCartera.caducaDias] días (para no acumular una semana entera de
//   Instagram).
// - Un castigo (de Enfoque: abrir una app bloqueada) quita minutos; si no hay, queda una deuda que
//   se paga con lo siguiente que ganes.
//
// Todo es puro (sin base de datos): se le pasan las sesiones y los movimientos y calcula.
import 'dart:math' as math;

import '../../core/formato.dart';

/// Reglas de la cartera (se cambian en Ajustes).
class ReglasCartera {
  const ReglasCartera({
    this.minutosPorCredito = 3,
    this.topeDiario = 60,
    this.caducaDias = 7,
    this.regaloDiario = 10,
  });

  /// Minutos de estudio por cada minuto libre.
  final int minutosPorCredito;

  /// Lo máximo que se gana en un día.
  final int topeDiario;
  final int caducaDias;
  final int regaloDiario;

  Map<String, Object?> aJson() => {
    'minutosPorCredito': minutosPorCredito,
    'topeDiario': topeDiario,
    'caducaDias': caducaDias,
    'regaloDiario': regaloDiario,
  };

  factory ReglasCartera.deJson(Map<String, Object?> j) {
    int n(String k, int d, int min, int max) => ((j[k] as num?)?.toInt() ?? d).clamp(min, max);
    return ReglasCartera(
      minutosPorCredito: n('minutosPorCredito', 3, 1, 10),
      topeDiario: n('topeDiario', 60, 0, 600),
      caducaDias: n('caducaDias', 7, 1, 60),
      regaloDiario: n('regaloDiario', 10, 0, 120),
    );
  }
}

enum TipoMovimiento {
  /// Desbloquear una app un rato.
  gastado,

  /// Abrir una app bloqueada sin permiso (lo manda Enfoque).
  castigo,

  /// Un regalo puntual (cumpleaños, un examen aprobado...).
  extra,
}

/// Un gasto, un castigo o un extra (lo ganado sale de las sesiones).
class MovimientoCartera {
  const MovimientoCartera({
    required this.id,
    required this.fecha,
    required this.tipo,
    required this.minutos,
    this.app,
    this.motivo = '',
  });

  final String id;
  final DateTime fecha;
  final TipoMovimiento tipo;

  /// Siempre positivo.
  final int minutos;

  /// El paquete de la app desbloqueada (o el nombre, en el PC).
  final String? app;
  final String motivo;
}

/// Una sesión de estudio vista por la cartera.
class SesionGanada {
  const SesionGanada({required this.fin, required this.minutos});
  final DateTime fin;
  final int minutos;
}

/// Una app desbloqueada ahora mismo.
class Desbloqueo {
  const Desbloqueo({required this.app, required this.hasta});
  final String app;
  final DateTime hasta;
}

class EstadoCartera {
  const EstadoCartera({
    required this.saldo,
    required this.regaloQueda,
    required this.ganadoHoy,
    required this.gastadoHoy,
    required this.deuda,
    required this.caducaPronto,
    required this.puedeGanarHoy,
  });

  /// Minutos que puedes gastar ahora (regalo incluido).
  final int saldo;

  /// Lo que queda del regalo de hoy (va dentro de [saldo]).
  final int regaloQueda;
  final int ganadoHoy;
  final int gastadoHoy;

  /// Castigos sin pagar (se pagan con lo siguiente que ganes).
  final int deuda;

  /// Minutos ganados que caducan en las próximas 24 h.
  final int caducaPronto;

  /// Cuánto puedes ganar todavía hoy.
  final int puedeGanarHoy;
}

class _Lote {
  _Lote(this.queda, this.caduca);
  int queda;
  final DateTime caduca;
}

abstract final class Cartera {
  /// Minutos libres que da una sesión (sin contar el tope del día).
  static int creditos(int minutosEstudio, ReglasCartera r) =>
      minutosEstudio <= 0 ? 0 : minutosEstudio ~/ r.minutosPorCredito;

  /// Calcula todo a partir de las sesiones y los movimientos.
  static EstadoCartera estado(
    List<SesionGanada> sesiones,
    List<MovimientoCartera> movimientos,
    ReglasCartera r,
    DateTime ahora,
  ) {
    final hoy = soloFecha(ahora);
    // Todo en orden: lo ganado (con el tope de cada día) y los gastos.
    final eventos = <(DateTime, int, MovimientoCartera?)>[];
    final ganadoPorDia = <DateTime, int>{};
    final ordenadas = [...sesiones]..sort((a, b) => a.fin.compareTo(b.fin));
    for (final s in ordenadas) {
      if (s.fin.isAfter(ahora)) continue;
      final dia = soloFecha(s.fin);
      final ya = ganadoPorDia[dia] ?? 0;
      final g = math.min(creditos(s.minutos, r), math.max(0, r.topeDiario - ya));
      if (g <= 0) continue;
      ganadoPorDia[dia] = ya + g;
      eventos.add((s.fin, g, null));
    }
    for (final m in movimientos) {
      if (m.fecha.isAfter(ahora)) continue;
      eventos.add((m.fecha, m.tipo == TipoMovimiento.extra ? m.minutos : -m.minutos, m));
    }
    eventos.sort((a, b) => a.$1.compareTo(b.$1));

    final lotes = <_Lote>[];
    var deuda = 0;
    var regalo = r.regaloDiario;
    var gastadoHoy = 0;
    for (final (cuando, cantidad, mov) in eventos) {
      lotes.removeWhere((l) => !l.caduca.isAfter(cuando) || l.queda <= 0);
      if (cantidad > 0) {
        // primero se paga la deuda
        final paga = math.min(deuda, cantidad);
        deuda -= paga;
        final resto = cantidad - paga;
        if (resto > 0) lotes.add(_Lote(resto, cuando.add(Duration(days: r.caducaDias))));
        continue;
      }
      var falta = -cantidad;
      final esHoy = soloFecha(cuando) == hoy;
      if (esHoy && mov?.tipo == TipoMovimiento.gastado) gastadoHoy += falta;
      // el regalo de hoy se gasta antes que lo ganado (lo ganado aguanta más días)
      if (esHoy) {
        final usa = math.min(regalo, falta);
        regalo -= usa;
        falta -= usa;
      }
      lotes.sort((a, b) => a.caduca.compareTo(b.caduca));
      for (final l in lotes) {
        if (falta == 0) break;
        final usa = math.min(l.queda, falta);
        l.queda -= usa;
        falta -= usa;
      }
      if (falta > 0 && mov?.tipo == TipoMovimiento.castigo) deuda += falta;
    }
    lotes.removeWhere((l) => !l.caduca.isAfter(ahora) || l.queda <= 0);
    final ganado = lotes.fold<int>(0, (s, l) => s + l.queda);
    final pronto = lotes.where((l) => l.caduca.isBefore(ahora.add(const Duration(hours: 24)))).fold<int>(0, (s, l) => s + l.queda);
    final ganadoHoy = ganadoPorDia[hoy] ?? 0;
    return EstadoCartera(
      saldo: ganado + regalo,
      regaloQueda: regalo,
      ganadoHoy: ganadoHoy,
      gastadoHoy: gastadoHoy,
      deuda: deuda,
      caducaPronto: pronto,
      puedeGanarHoy: math.max(0, r.topeDiario - ganadoHoy),
    );
  }

  /// Si se pueden gastar [minutos] ahora.
  static bool puedeGastar(EstadoCartera e, int minutos) => minutos > 0 && e.deuda == 0 && e.saldo >= minutos;

  /// Las apps desbloqueadas en este momento (el último desbloqueo de cada app manda).
  static List<Desbloqueo> desbloqueadas(List<MovimientoCartera> movimientos, DateTime ahora) {
    final hasta = <String, DateTime>{};
    for (final m in movimientos) {
      if (m.tipo != TipoMovimiento.gastado || m.app == null) continue;
      final fin = m.fecha.add(Duration(minutes: m.minutos));
      if (m.fecha.isAfter(ahora) || !fin.isAfter(ahora)) continue;
      final ya = hasta[m.app!];
      if (ya == null || fin.isAfter(ya)) hasta[m.app!] = fin;
    }
    return [for (final e in hasta.entries) Desbloqueo(app: e.key, hasta: e.value)]..sort((a, b) => a.hasta.compareTo(b.hasta));
  }

  /// Cuánto te falta estudiar para tener [minutos] libres (0 si ya los tienes).
  static int faltaEstudiar(EstadoCartera e, int minutos, ReglasCartera r) {
    final falta = minutos - e.saldo + e.deuda;
    if (falta <= 0) return 0;
    if (falta > e.puedeGanarHoy) return -1; // hoy ya no da
    return falta * r.minutosPorCredito;
  }

  /// Frase corta para la pantalla de bloqueo.
  static String frase(EstadoCartera e, ReglasCartera r) {
    if (e.deuda > 0) return 'Debes ${e.deuda} min. Estudia ${e.deuda * r.minutosPorCredito} min para saldarlo.';
    if (e.saldo == 0) {
      return e.puedeGanarHoy > 0
          ? 'Sin minutos. Cada ${r.minutosPorCredito} min de estudio te dan 1.'
          : 'Hoy ya has ganado todo lo posible. Mañana más.';
    }
    final caduca = e.caducaPronto > 0 ? ' (${e.caducaPronto} caducan mañana)' : '';
    return 'Tienes ${e.saldo} min libres$caduca.';
  }
}
