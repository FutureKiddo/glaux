// La ventana de Lucero en Windows: sin la barra de título de Windows (Lucero
// dibuja la suya, con sus colores), con el fondo translúcido "Mica" de
// Windows 11 y recordando su tamaño y su sitio en la pantalla.
import 'dart:async';
import 'dart:io';

import 'package:flutter_acrylic/flutter_acrylic.dart' as acrilico;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

import '../core/preferencias.dart';

const _claveSitio = 'ventana.sitio';
const _claveMaximizada = 'ventana.maximizada';
const _claveMica = 'ventana.mica';

const tamanoInicial = Size(1180, 800);
const tamanoMinimo = Size(400, 560);

abstract final class Ventana {
  /// Solo en Windows (y no en los tests).
  static bool get activa => !Platform.environment.containsKey('FLUTTER_TEST') && Platform.isWindows;

  /// Antes de abrir la app: la ventana, su tamaño y su sitio.
  static Future<void> preparar(SharedPreferences prefs) async {
    if (!activa) return;
    await windowManager.ensureInitialized();
    await acrilico.Window.initialize();
    final sitio = await _sitioGuardado(prefs);
    final opciones = WindowOptions(
      size: sitio?.size ?? tamanoInicial,
      minimumSize: tamanoMinimo,
      center: sitio == null,
      title: 'Glaux',
      titleBarStyle: TitleBarStyle.hidden,
      backgroundColor: Colors.transparent,
    );
    await windowManager.waitUntilReadyToShow(opciones, () async {
      if (sitio != null) await windowManager.setBounds(sitio);
      if (prefs.getBool(_claveMaximizada) ?? false) await windowManager.maximize();
      await windowManager.show();
      await windowManager.focus();
    });
  }

  /// El sitio guardado, si sigue cabiendo en alguna pantalla (por si se desenchufó un monitor).
  static Future<Rect?> _sitioGuardado(SharedPreferences prefs) async {
    final partes = prefs.getString(_claveSitio)?.split(',').map(double.tryParse).toList();
    if (partes == null || partes.length != 4 || partes.contains(null)) return null;
    final r = Rect.fromLTWH(partes[0]!, partes[1]!, partes[2]!, partes[3]!);
    if (r.width < tamanoMinimo.width || r.height < tamanoMinimo.height) return null;
    try {
      for (final d in await screenRetriever.getAllDisplays()) {
        final zona = (d.visiblePosition ?? Offset.zero) & (d.visibleSize ?? d.size);
        // Que se vea al menos un buen trozo de la barra de arriba.
        if (zona.overlaps(Rect.fromLTWH(r.left + 40, r.top, r.width - 80, 40))) return r;
      }
    } on Object {
      return null;
    }
    return null;
  }

  static Timer? _espera;

  /// Guarda el sitio de la ventana (esperando a que se deje de mover).
  static void guardarSitio(SharedPreferences prefs) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 600), () async {
      final maximizada = await windowManager.isMaximized();
      await prefs.setBool(_claveMaximizada, maximizada);
      if (maximizada || await windowManager.isMinimized()) return;
      final r = await windowManager.getBounds();
      await prefs.setString(_claveSitio, [r.left, r.top, r.width, r.height].map((v) => v.round()).join(','));
    });
  }

  /// Fondo translúcido "Mica" (Windows 11) o normal.
  static Future<void> ponerEfecto({required bool mica, required bool oscuro}) async {
    if (!activa) return;
    try {
      await acrilico.Window.setEffect(
        effect: mica ? acrilico.WindowEffect.mica : acrilico.WindowEffect.disabled,
        dark: oscuro,
      );
    } on Object {
      // Windows 10 no tiene Mica: se queda el fondo normal.
    }
  }
}

/// ¿Fondo translúcido (Mica)? Es de cada ordenador: no se sincroniza.
class MicaNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(preferenciasProvider).getBool(_claveMica) ?? true;

  void cambiar(bool v) {
    state = v;
    ref.read(preferenciasProvider).setBool(_claveMica, v);
  }
}

final micaProvider = NotifierProvider<MicaNotifier, bool>(MicaNotifier.new);

/// ¿Se usa el fondo translúcido ahora? (solo en Windows, si está activado).
final usarMicaProvider = Provider<bool>((ref) => Ventana.activa && ref.watch(micaProvider));
