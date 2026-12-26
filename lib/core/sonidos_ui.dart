// Los sonidos de Glaux («madera y hoja»): cortos y suaves, hechos desde cero con
// herramientas/sonidos_glaux.py. Cada uno va con su vibración pequeña. Se quitan en
// Ajustes › Sonidos de la app (y no suenan con el móvil en silencio: lo decide Android).
import 'dart:io' show Platform;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'preferencias.dart';

enum SonidoUi {
  /// Un botón, un chip, un día.
  toque,

  /// Se abre una página o una hoja.
  abrir,
  cerrar,

  /// Algo hecho (una del Top 3, una tarea, un bloque).
  marcar,
  desmarcar,

  /// Empieza una sesión de estudio.
  empezar,
  pausa,

  /// Termina una sesión (la lechuza).
  terminar,

  /// Minutos que entran en la cartera.
  monedas,

  /// Cambiar de día deslizando.
  deslizar,

  /// No se puede (ya hay tres en el Top 3...).
  error;

  String get archivo => 'sonidos/g_$name.wav';
}

final _enTests = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

/// En los tests no suena nada: se apunta aquí lo que habría sonado (para comprobarlo).
final registroSonidos = <SonidoUi>[];

class SonidosUiNotifier extends Notifier<bool> {
  static const _clave = 'ui.sonidos';
  final _jugadores = <SonidoUi, AudioPlayer>{};
  final _ultima = <SonidoUi, DateTime>{};

  @override
  bool build() {
    ref.onDispose(() {
      for (final j in _jugadores.values) {
        j.dispose();
      }
    });
    return ref.read(preferenciasProvider).getBool(_clave) ?? true;
  }

  void activar(bool si) {
    state = si;
    ref.read(preferenciasProvider).setBool(_clave, si);
    if (si) sonar(SonidoUi.toque);
  }

  /// Suena [s] (si los sonidos están activados) y vibra un poco.
  void sonar(SonidoUi s) {
    _vibrar(s);
    if (!state) return;
    // El mismo sonido dos veces casi a la vez (un doble toque) suena una.
    final ahora = DateTime.now();
    final antes = _ultima[s];
    if (antes != null && ahora.difference(antes) < const Duration(milliseconds: 45)) return;
    _ultima[s] = ahora;
    if (_enTests) {
      registroSonidos.add(s);
      return;
    }
    _tocar(s);
  }

  Future<void> _tocar(SonidoUi s) async {
    try {
      final j = _jugadores[s] ??= AudioPlayer()..setPlayerMode(PlayerMode.lowLatency);
      await j.stop();
      await j.setVolume(0.75);
      await j.play(AssetSource(s.archivo));
    } on Object catch (e) {
      debugPrint('No se pudo tocar ${s.name}: $e');
    }
  }

  void _vibrar(SonidoUi s) {
    if (_enTests) return;
    switch (s) {
      case SonidoUi.toque || SonidoUi.deslizar:
        HapticFeedback.selectionClick();
      case SonidoUi.marcar || SonidoUi.empezar || SonidoUi.monedas:
        HapticFeedback.lightImpact();
      case SonidoUi.terminar || SonidoUi.error:
        HapticFeedback.mediumImpact();
      case SonidoUi.abrir || SonidoUi.cerrar || SonidoUi.desmarcar || SonidoUi.pausa:
        break;
    }
  }
}

/// true si los sonidos de la app están activados.
final sonidosUiProvider = NotifierProvider<SonidosUiNotifier, bool>(SonidosUiNotifier.new);

extension SonarDesdeRef on WidgetRef {
  void sonar(SonidoUi s) => read(sonidosUiProvider.notifier).sonar(s);
}
