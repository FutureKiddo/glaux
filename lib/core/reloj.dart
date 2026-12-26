import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// La hora actual. Se actualiza sola cada 20 segundos, así la pantalla Hoy
/// cambia de clase (o pasa a modo noche) sin tener que tocar nada.
class RelojNotifier extends Notifier<DateTime> {
  @override
  DateTime build() {
    final temporizador = Timer.periodic(const Duration(seconds: 20), (_) => actualizar());
    ref.onDispose(temporizador.cancel);
    return DateTime.now();
  }

  /// Fuerza una actualización (por ejemplo, al volver a abrir la app).
  void actualizar() => state = DateTime.now();
}

final relojProvider = NotifierProvider<RelojNotifier, DateTime>(RelojNotifier.new);

/// Horas de prueba para ver cómo queda la pantalla Hoy en cada momento.
/// Solo aparecen en Ajustes cuando la app se ejecuta en modo depuración.
enum HoraSimulada {
  real('Real'),
  manana('Clase 10:40'),
  noche('Noche 21:30'),
  finde('Finde');

  const HoraSimulada(this.etiqueta);
  final String etiqueta;
}

class HoraSimuladaNotifier extends Notifier<HoraSimulada> {
  @override
  HoraSimulada build() => HoraSimulada.real;

  void elegir(HoraSimulada valor) => state = valor;
}

final horaSimuladaProvider =
    NotifierProvider<HoraSimuladaNotifier, HoraSimulada>(HoraSimuladaNotifier.new);

/// La hora que usa toda la app: la real o, en pruebas, la simulada.
final ahoraProvider = Provider<DateTime>((ref) {
  final real = ref.watch(relojProvider);
  final simulada = kDebugMode ? ref.watch(horaSimuladaProvider) : HoraSimulada.real;
  return switch (simulada) {
    HoraSimulada.real => real,
    // Hoy si es día de diario; si es finde, el próximo lunes.
    HoraSimulada.manana => _conHora(_diaLectivo(real), 10, 40),
    HoraSimulada.noche => _conHora(real, 21, 30),
    HoraSimulada.finde => _conHora(_proximoSabado(real), 11, 0),
  };
});

DateTime _conHora(DateTime dia, int h, int m) => DateTime(dia.year, dia.month, dia.day, h, m);

DateTime _diaLectivo(DateTime d) {
  var dia = DateTime(d.year, d.month, d.day);
  while (dia.weekday > DateTime.friday) {
    dia = DateTime(dia.year, dia.month, dia.day + 1);
  }
  return dia;
}

DateTime _proximoSabado(DateTime d) {
  var dia = DateTime(d.year, d.month, d.day);
  while (dia.weekday != DateTime.saturday) {
    dia = DateTime(dia.year, dia.month, dia.day + 1);
  }
  return dia;
}
