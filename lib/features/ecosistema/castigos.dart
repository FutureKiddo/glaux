// Castigos del bloqueador: si abres Reels (o lo que sea) en horas de estudio,
// el bloqueador te saca y Lucero suma esos minutos a tu objetivo de HOY.
//
// Se guardan en las preferencias ("eco.castigos"), que son de este aparato: no
// van en la copia ni se sincronizan, porque cada Lucero conectado recibe el
// mismo castigo de la nube (con el mismo id, así que no se cuenta dos veces).
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formato.dart';
import '../../core/preferencias.dart';
import '../avisos/planificador.dart' show hoyProvider;
import '../pomodoro/pomodoro_provider.dart' show ajustesPomodoroProvider;

const _clave = 'eco.castigos';

class Castigo {
  const Castigo({required this.id, required this.fecha, required this.minutos, this.motivo});

  /// El del evento que lo trajo ("eco-123"): el mismo castigo no se suma dos veces.
  final String id;

  /// El día al que se suma (sin hora).
  final DateTime fecha;
  final int minutos;

  /// "Reels de Instagram"...
  final String? motivo;

  Map<String, Object?> toJson() =>
      {'id': id, 'fecha': diaIso(fecha), 'minutos': minutos, if (motivo != null) 'motivo': motivo};

  static Castigo? fromJson(Object? j) {
    if (j is! Map) return null;
    final fecha = DateTime.tryParse('${j['fecha']}');
    final minutos = j['minutos'];
    if (j['id'] is! String || fecha == null || minutos is! int) return null;
    return Castigo(id: j['id'] as String, fecha: soloFecha(fecha), minutos: minutos, motivo: j['motivo'] as String?);
  }
}

/// "2026-11-23".
String diaIso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

class CastigosNotifier extends Notifier<List<Castigo>> {
  @override
  List<Castigo> build() {
    final texto = ref.watch(preferenciasProvider).getString(_clave);
    if (texto == null) return const [];
    try {
      return [for (final x in jsonDecode(texto) as List) ?Castigo.fromJson(x)];
    } on Object {
      return const [];
    }
  }

  /// Apunta un castigo (si ya estaba, no hace nada). Devuelve los minutos de castigo de ese día.
  Future<int> anadir(Castigo c) async {
    if (!state.any((x) => x.id == c.id)) {
      // Solo se guardan las dos últimas semanas.
      final limite = c.fecha.subtract(const Duration(days: 14));
      state = [
        for (final x in state)
          if (!x.fecha.isBefore(limite)) x,
        c,
      ];
      await ref.read(preferenciasProvider).setString(_clave, jsonEncode([for (final x in state) x.toJson()]));
    }
    return minutosDe(state, c.fecha);
  }
}

int minutosDe(List<Castigo> castigos, DateTime dia) =>
    castigos.where((c) => c.fecha == soloFecha(dia)).fold(0, (t, c) => t + c.minutos);

final castigosProvider = NotifierProvider<CastigosNotifier, List<Castigo>>(CastigosNotifier.new);

/// Minutos de castigo de hoy.
final castigoHoyProvider = Provider<int>((ref) => minutosDe(ref.watch(castigosProvider), ref.watch(hoyProvider)));

/// El objetivo de estudio de hoy: el de siempre más los minutos de castigo.
final objetivoHoyProvider = Provider<int>(
  (ref) => ref.watch(ajustesPomodoroProvider.select((a) => a.objetivoDiario)) + ref.watch(castigoHoyProvider),
);
