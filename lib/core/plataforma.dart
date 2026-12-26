// En qué aparato está Lucero: móvil o tablet (Android o iPhone/iPad) u
// ordenador (Windows o Mac). Cada uno tiene cosas que los otros no.
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';

/// Móvil o tablet Android (en los tests también, como el móvil).
bool get esAndroid => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// iPhone o iPad.
bool get esIOS => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

/// Móvil o tablet (Android o iPhone/iPad): tiene avisos y cámara.
bool get esMovil => esAndroid || esIOS;

/// Con cámara para escanear QR y hacer la foto del horario.
bool get tieneCamara => esMovil;

/// Windows, Mac (o Linux).
bool get esEscritorio =>
    !kIsWeb &&
    (defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.linux ||
        defaultTargetPlatform == TargetPlatform.macOS);

/// Carpeta personal del ordenador (C:\Users\nombre o /Users/nombre).
String carpetaPersonal() => Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'] ?? '.';

/// "el PC", "el Mac", "la tablet", "el iPad", "el iPhone" o "el móvil"
/// (para decir con qué aparato se ha sincronizado).
String nombreAparato({required double ladoCorto}) {
  final grande = ladoCorto >= 600;
  return switch (defaultTargetPlatform) {
    TargetPlatform.macOS => 'el Mac',
    _ when esEscritorio => 'el PC',
    TargetPlatform.iOS => grande ? 'el iPad' : 'el iPhone',
    _ => grande ? 'la tablet' : 'el móvil',
  };
}
