// Silencio automático (la parte nativa está en android/.../Silencio.kt):
//  - En clase: vibración de la primera a la última clase de cada día.
//  - En el Pomodoro: "No molestar" mientras te concentras.
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/horario/modelos.dart';
import 'formato.dart';
import 'preferencias.dart';

class AjustesSilencio {
  const AjustesSilencio({this.enClase = false, this.pomodoro = false});

  /// Poner el móvil en vibración durante el horario de clase.
  final bool enClase;

  /// "No molestar" mientras dura un bloque de concentración.
  final bool pomodoro;

  AjustesSilencio copyWith({bool? enClase, bool? pomodoro}) =>
      AjustesSilencio(enClase: enClase ?? this.enClase, pomodoro: pomodoro ?? this.pomodoro);
}

class AjustesSilencioNotifier extends Notifier<AjustesSilencio> {
  static const _clave = 'silencio.ajustes';

  @override
  AjustesSilencio build() {
    final texto = ref.watch(preferenciasProvider).getString(_clave);
    if (texto == null) return const AjustesSilencio();
    try {
      final j = jsonDecode(texto) as Map<String, dynamic>;
      return AjustesSilencio(enClase: j['clase'] as bool? ?? false, pomodoro: j['pomodoro'] as bool? ?? false);
    } on Object {
      return const AjustesSilencio();
    }
  }

  void cambiar(AjustesSilencio a) {
    state = a;
    ref.read(preferenciasProvider).setString(_clave, jsonEncode({'clase': a.enClase, 'pomodoro': a.pomodoro}));
  }
}

final ajustesSilencioProvider = NotifierProvider<AjustesSilencioNotifier, AjustesSilencio>(AjustesSilencioNotifier.new);

/// De la primera a la última clase de cada día de los próximos [dias] días.
List<(DateTime, DateTime)> tramosSilencio(Horario horario, DateTime hoy, {int dias = 7}) {
  final inicio = soloFecha(hoy);
  return [
    for (var i = 0; i < dias; i++)
      if (horario.clasesDelDia(DateTime(inicio.year, inicio.month, inicio.day + i)) case final clases when clases.isNotEmpty)
        (
          DateTime(inicio.year, inicio.month, inicio.day + i, clases.first.inicio ~/ 60, clases.first.inicio % 60),
          DateTime(inicio.year, inicio.month, inicio.day + i, clases.last.fin ~/ 60, clases.last.fin % 60),
        ),
  ];
}

class ServicioSilencio {
  static const _canal = MethodChannel('glaux/silencio');

  bool get _activo => !kIsWeb && defaultTargetPlatform == TargetPlatform.android && !Platform.environment.containsKey('FLUTTER_TEST');

  Future<void> _llamar(String metodo, [Map<String, Object?>? args]) async {
    if (!_activo) return;
    try {
      await _canal.invokeMethod<void>(metodo, args);
    } on Object {
      // Sin parte nativa (tests, otro sistema): no pasa nada.
    }
  }

  /// La app ha guardado tramos nuevos: que Android los aplique.
  Future<void> actualizar() => _llamar('actualizar');

  Future<void> noMolestar({required bool activar, DateTime? hasta}) =>
      _llamar('noMolestar', {'activar': activar, 'hasta': hasta?.millisecondsSinceEpoch});

  Future<bool> tienePermisoNoMolestar() async {
    if (!_activo) return false;
    try {
      return await _canal.invokeMethod<bool>('permisoNoMolestar') ?? false;
    } on Object {
      return false;
    }
  }

  Future<void> pedirPermisoNoMolestar() => _llamar('pedirPermisoNoMolestar');
}

final silencioProvider = Provider<ServicioSilencio>((ref) => ServicioSilencio());

/// ¿Ha dado permiso a Lucero para el "No molestar"? (se vuelve a preguntar al volver a la app)
final permisoNoMolestarProvider = FutureProvider<bool>((ref) => ref.watch(silencioProvider).tienePermisoNoMolestar());
