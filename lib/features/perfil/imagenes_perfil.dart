// Tu icono y tu banner (los de «Tú»): una foto tuya recortada o, si no hay, tu inicial y un
// color de Glaux con la lechuza. Las fotos se guardan ya recortadas, en PNG, dentro de la app
// (solo en este aparato), y su ruta en las preferencias.
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/preferencias.dart';
import '../../theme/marmol.dart';

/// Un color de banner: el fondo y el de la lechuza que lleva encima.
typedef ColorBanner = ({String nombre, Color fondo, Color lechuza});

/// Los colores de banner (el primero, el olivo de Glaux, es el de siempre).
const coloresBanner = <ColorBanner>[
  (nombre: 'Olivo', fondo: Marmol.olivo, lechuza: Color(0x2E0B1006)),
  (nombre: 'Musgo', fondo: Color(0xFF4A6332), lechuza: Color(0x33B5D98A)),
  (nombre: 'Mármol', fondo: Color(0xFFE9E7E2), lechuza: Color(0x1F000000)),
  (nombre: 'Grafito', fondo: Color(0xFF2A2A2F), lechuza: Color(0x2EFFFFFF)),
  (nombre: 'Noche', fondo: Marmol.panel, lechuza: Color(0x3DB5D98A)),
];

/// Ancho entre alto del banner (y de su recorte).
const proporcionBanner = 2.5;

@immutable
class ImagenesPerfil {
  const ImagenesPerfil({this.icono, this.banner, this.color = 0});

  /// La foto del icono (PNG cuadrado) o null: tu inicial.
  final Uint8List? icono;

  /// La foto del banner (PNG 2,5:1) o null: el [color].
  final Uint8List? banner;

  /// Cuál de [coloresBanner].
  final int color;

  ColorBanner get colorBanner => coloresBanner[color.clamp(0, coloresBanner.length - 1)];

  ImagenesPerfil copiar({Uint8List? icono, Uint8List? banner, int? color, bool sinIcono = false, bool sinBanner = false}) =>
      ImagenesPerfil(
        icono: sinIcono ? null : icono ?? this.icono,
        banner: sinBanner ? null : banner ?? this.banner,
        color: color ?? this.color,
      );
}

/// Dónde se guardan las fotos del perfil (en los tests, una carpeta temporal).
final carpetaPerfilProvider = Provider<Future<Directory> Function()>(
  (ref) => () async => Directory('${(await getApplicationSupportDirectory()).path}${Platform.pathSeparator}perfil'),
);

class ImagenesPerfilNotifier extends Notifier<ImagenesPerfil> {
  static const claveIcono = 'perfil.icono';
  static const claveBanner = 'perfil.banner';
  static const claveColor = 'perfil.colorBanner';

  @override
  ImagenesPerfil build() {
    final prefs = ref.watch(preferenciasProvider);
    final icono = prefs.getString(claveIcono);
    final banner = prefs.getString(claveBanner);
    // Las fotos se leen después (son archivos); mientras, el color y la inicial.
    if (icono != null || banner != null) unawaited(_leer(icono, banner));
    return ImagenesPerfil(color: prefs.getInt(claveColor) ?? 0);
  }

  /// Vuelve a leer las fotos guardadas (las rutas de las preferencias).
  Future<void> recargar() {
    final prefs = ref.read(preferenciasProvider);
    return _leer(prefs.getString(claveIcono), prefs.getString(claveBanner));
  }

  Future<void> _leer(String? icono, String? banner) async {
    Future<Uint8List?> leer(String? ruta) async {
      if (ruta == null) return null;
      try {
        final f = File(ruta);
        return await f.exists() ? await f.readAsBytes() : null;
      } catch (_) {
        return null;
      }
    }

    final (i, b) = (await leer(icono), await leer(banner));
    if (i == null && b == null) return;
    state = state.copiar(icono: i, banner: b);
  }

  Future<String> _guardarArchivo(String nombre, Uint8List png, String? anterior) async {
    final carpeta = await ref.read(carpetaPerfilProvider)();
    await carpeta.create(recursive: true);
    // Un nombre nuevo cada vez: así nunca se ve la foto vieja desde la caché.
    final archivo = File('${carpeta.path}${Platform.pathSeparator}${nombre}_${DateTime.now().millisecondsSinceEpoch}.png');
    await archivo.writeAsBytes(png, flush: true);
    await _borrar(anterior);
    return archivo.path;
  }

  Future<void> _borrar(String? ruta) async {
    if (ruta == null) return;
    try {
      final f = File(ruta);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }

  Future<void> ponerIcono(Uint8List png) async {
    state = state.copiar(icono: png);
    final prefs = ref.read(preferenciasProvider);
    await prefs.setString(claveIcono, await _guardarArchivo('icono', png, prefs.getString(claveIcono)));
  }

  Future<void> ponerBanner(Uint8List png) async {
    state = state.copiar(banner: png);
    final prefs = ref.read(preferenciasProvider);
    await prefs.setString(claveBanner, await _guardarArchivo('banner', png, prefs.getString(claveBanner)));
  }

  Future<void> quitarIcono() async {
    state = state.copiar(sinIcono: true);
    final prefs = ref.read(preferenciasProvider);
    await _borrar(prefs.getString(claveIcono));
    await prefs.remove(claveIcono);
  }

  /// Elegir un color quita la foto del banner.
  Future<void> ponerColor(int i) async {
    state = state.copiar(color: i, sinBanner: true);
    final prefs = ref.read(preferenciasProvider);
    await _borrar(prefs.getString(claveBanner));
    await prefs.remove(claveBanner);
    await prefs.setInt(claveColor, i);
  }

  /// Al borrar todo: fuera las fotos (las preferencias ya las ha vaciado quien llama).
  Future<void> borrarFotos() async {
    try {
      final carpeta = await ref.read(carpetaPerfilProvider)();
      if (await carpeta.exists()) await carpeta.delete(recursive: true);
    } catch (_) {}
    state = const ImagenesPerfil();
  }

  /// Para las capturas: pone las fotos sin escribir archivos.
  @visibleForTesting
  void ponerEnMemoria({Uint8List? icono, Uint8List? banner}) => state = state.copiar(icono: icono, banner: banner);
}

final imagenesPerfilProvider = NotifierProvider<ImagenesPerfilNotifier, ImagenesPerfil>(ImagenesPerfilNotifier.new);
