// Gráfica de líneas sencilla (sin librerías): notas, medias por semana...
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/colores_comfy.dart';

/// Una línea de la gráfica: puntos (x, y) de izquierda a derecha.
class SerieGrafica {
  const SerieGrafica({required this.puntos, required this.color, this.grosor = 3, this.soloPuntos = false});

  final List<(double, double)> puntos;
  final Color color;
  final double grosor;

  /// Solo puntos, sin unirlos (p. ej. cada nota suelta).
  final bool soloPuntos;
}

class GraficaLineas extends StatelessWidget {
  const GraficaLineas({
    super.key,
    required this.series,
    this.minY = 0,
    this.maxY = 10,
    this.referencia,
    this.etiquetasX = const [],
    this.alto = 180,
    this.marcasY = const [0, 5, 10],
    this.formatoY,
  });

  final List<SerieGrafica> series;
  final double minY;
  final double maxY;

  /// Línea horizontal discontinua (p. ej. tu objetivo).
  final double? referencia;

  /// Textos bajo el eje X: (x, texto).
  final List<(double, String)> etiquetasX;
  final double alto;
  final List<double> marcasY;
  final String Function(double)? formatoY;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return SizedBox(
      height: alto,
      width: double.infinity,
      child: CustomPaint(
        painter: _Pintor(
          series: series,
          minY: minY,
          maxY: maxY,
          referencia: referencia,
          etiquetasX: etiquetasX,
          marcasY: marcasY,
          formatoY: formatoY ?? (v) => v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1),
          rejilla: c.superficie2,
          texto: c.textoSecundario,
          colorReferencia: c.acentoTexto,
          estiloTexto: context.textos.labelSmall!,
        ),
      ),
    );
  }
}

class _Pintor extends CustomPainter {
  _Pintor({
    required this.series,
    required this.minY,
    required this.maxY,
    required this.referencia,
    required this.etiquetasX,
    required this.marcasY,
    required this.formatoY,
    required this.rejilla,
    required this.texto,
    required this.colorReferencia,
    required this.estiloTexto,
  });

  final List<SerieGrafica> series;
  final double minY;
  final double maxY;
  final double? referencia;
  final List<(double, String)> etiquetasX;
  final List<double> marcasY;
  final String Function(double) formatoY;
  final Color rejilla;
  final Color texto;
  final Color colorReferencia;
  final TextStyle estiloTexto;

  @override
  void paint(Canvas canvas, Size size) {
    const izquierda = 26.0;
    const abajo = 20.0;
    final ancho = size.width - izquierda - 6;
    final alto = size.height - abajo - 6;
    final todos = [for (final s in series) ...s.puntos];
    if (todos.isEmpty) return;
    var minX = todos.map((p) => p.$1).reduce(math.min);
    var maxX = todos.map((p) => p.$1).reduce(math.max);
    if (maxX == minX) {
      minX -= 1;
      maxX += 1;
    }
    Offset aPantalla(double x, double y) => Offset(
          izquierda + (x - minX) / (maxX - minX) * ancho,
          6 + alto - (y.clamp(minY, maxY) - minY) / (maxY - minY) * alto,
        );

    void escribir(String t, Offset centro, {bool derecha = false}) {
      final p = TextPainter(text: TextSpan(text: t, style: estiloTexto.copyWith(color: texto)), textDirection: TextDirection.ltr)
        ..layout();
      final dx = derecha ? centro.dx - p.width : centro.dx - p.width / 2;
      p.paint(canvas, Offset(dx, centro.dy - p.height / 2));
    }

    // Rejilla y números del eje Y.
    final lineaRejilla = Paint()
      ..color = rejilla
      ..strokeWidth = 1.5;
    for (final y in marcasY) {
      final o = aPantalla(minX, y);
      canvas.drawLine(Offset(izquierda, o.dy), Offset(izquierda + ancho, o.dy), lineaRejilla);
      escribir(formatoY(y), Offset(izquierda - 6, o.dy), derecha: true);
    }

    // Línea de referencia (objetivo), discontinua.
    final ref = referencia;
    if (ref != null && ref >= minY && ref <= maxY) {
      final y = aPantalla(minX, ref).dy;
      final pintura = Paint()
        ..color = colorReferencia
        ..strokeWidth = 1.5;
      for (var x = izquierda; x < izquierda + ancho; x += 10) {
        canvas.drawLine(Offset(x, y), Offset(math.min(x + 5, izquierda + ancho), y), pintura);
      }
    }

    // Series.
    for (final s in series) {
      if (s.puntos.isEmpty) continue;
      final puntos = [for (final p in s.puntos) aPantalla(p.$1, p.$2)];
      if (!s.soloPuntos && puntos.length > 1) {
        final camino = Path()..moveTo(puntos.first.dx, puntos.first.dy);
        for (final p in puntos.skip(1)) {
          camino.lineTo(p.dx, p.dy);
        }
        canvas.drawPath(
          camino,
          Paint()
            ..color = s.color
            ..strokeWidth = s.grosor
            ..style = PaintingStyle.stroke
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }
      final punto = Paint()..color = s.color;
      for (final p in puntos) {
        canvas.drawCircle(p, s.soloPuntos ? 4.5 : s.grosor + 1, punto);
      }
    }

    // Etiquetas del eje X.
    for (final (x, t) in etiquetasX) {
      final o = aPantalla(x, minY);
      escribir(t, Offset(o.dx.clamp(izquierda + 14, izquierda + ancho - 14), size.height - abajo / 2));
    }
  }

  @override
  bool shouldRepaint(covariant _Pintor viejo) => true;
}
