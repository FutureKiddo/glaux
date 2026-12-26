import 'dart:async';

import 'package:flutter/services.dart';

/// El icono de la app (luna/sol en tu color) lo cambia la parte nativa
/// (android/.../IconoApp.kt) leyendo los ajustes que guarda la app.
abstract final class ServicioIcono {
  static const _canal = MethodChannel('glaux/icono');
  static Timer? _espera;

  /// false en la versión de pruebas (`flutter run`), donde el icono es fijo.
  static Future<bool> disponible() async {
    try {
      return await _canal.invokeMethod<bool>('disponible') ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Pide poner el icono que toca. Espera un momento por si llegan más
  /// cambios seguidos (p. ej. al arrastrar el sol por la rueda) y así
  /// el icono no cambia veinte veces.
  static void actualizarPronto() {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 800), () async {
      try {
        await _canal.invokeMethod<void>('actualizar');
      } on MissingPluginException {
        // En los tests no hay parte nativa.
      } on PlatformException {
        // Si falla, se corregirá al salir de la app.
      }
    });
  }
}
