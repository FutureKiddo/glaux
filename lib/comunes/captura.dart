import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Convierte en imagen PNG lo que hay dentro de un `RepaintBoundary(key: clave)`.
Future<Uint8List?> capturarImagen(GlobalKey clave, {double escala = 3}) async {
  final objeto = clave.currentContext?.findRenderObject();
  if (objeto is! RenderRepaintBoundary) return null;
  final imagen = await objeto.toImage(pixelRatio: escala);
  final datos = await imagen.toByteData(format: ui.ImageByteFormat.png);
  imagen.dispose();
  return datos?.buffer.asUint8List();
}
