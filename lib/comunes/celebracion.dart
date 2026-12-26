// Confeti para los momentos buenos (todos los hábitos del día hechos, una
// medalla nueva...). Sale de un punto, sube, se abre y cae girando, con los
// colores del tema y las formas onduladas de la app. Dura menos de 2 segundos.
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/colores_comfy.dart';
import 'animaciones.dart';

/// Lanza confeti desde [desde] (en coordenadas de la pantalla; si no, desde
/// arriba en el centro). No hace nada si se han quitado las animaciones.
void lanzarConfeti(BuildContext context, {Offset? desde}) {
  if (sinAnimacionesSinFin(context)) return;
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  final c = context.colores;
  final colores = [
    c.acento,
    c.tarjetaClases.fondo,
    c.tarjetaMedia.fondo,
    c.tarjetaExamenes.fondo,
    c.tarjetaClases.texto,
    c.tarjetaExamenes.texto,
  ];
  HapticFeedback.mediumImpact();
  late final OverlayEntry entrada;
  entrada = OverlayEntry(
    builder: (_) => IgnorePointer(
      child: _Confeti(desde: desde, colores: colores, alAcabar: () => entrada.remove()),
    ),
  );
  overlay.insert(entrada);
}

class _Confeti extends StatefulWidget {
  const _Confeti({required this.desde, required this.colores, required this.alAcabar});

  final Offset? desde;
  final List<Color> colores;
  final VoidCallback alAcabar;

  @override
  State<_Confeti> createState() => _ConfetiState();
}

class _Trozo {
  _Trozo(math.Random r, this.color)
      : angulo = -math.pi / 2 + (r.nextDouble() - 0.5) * math.pi * 0.9,
        velocidad = 620 + r.nextDouble() * 700,
        giro = (r.nextDouble() - 0.5) * 18,
        tamano = 7 + r.nextDouble() * 7,
        forma = r.nextInt(3),
        balanceo = r.nextDouble() * math.pi * 2;

  final double angulo;
  final double velocidad;
  final double giro;
  final double tamano;

  /// 0 = tira, 1 = círculo, 2 = galleta pequeña.
  final int forma;
  final double balanceo;
  final Color color;
}

class _ConfetiState extends State<_Confeti> with SingleTickerProviderStateMixin {
  late final _control = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.alAcabar();
    })
    ..forward();
  late final List<_Trozo> _trozos = () {
    final r = math.Random();
    return [for (var i = 0; i < 90; i++) _Trozo(r, widget.colores[i % widget.colores.length])];
  }();

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tamano = MediaQuery.sizeOf(context);
    final origen = widget.desde ?? Offset(tamano.width / 2, tamano.height * 0.35);
    return CustomPaint(
      size: tamano,
      painter: _PintaConfeti(trozos: _trozos, origen: origen, tiempo: _control),
    );
  }
}

class _PintaConfeti extends CustomPainter {
  _PintaConfeti({required this.trozos, required this.origen, required this.tiempo}) : super(repaint: tiempo);

  final List<_Trozo> trozos;
  final Offset origen;
  final Animation<double> tiempo;

  @override
  void paint(Canvas canvas, Size size) {
    final t = tiempo.value * 1.9; // segundos
    const gravedad = 1500.0;
    // Se frenan con el aire: la velocidad cae como e^(-2t).
    final avance = (1 - math.exp(-2.2 * t)) / 2.2;
    final desvanecer = (1 - ((t - 1.3) / 0.6)).clamp(0.0, 1.0);
    for (final p in trozos) {
      final x = origen.dx + math.cos(p.angulo) * p.velocidad * avance + math.sin(t * 5 + p.balanceo) * 14;
      final y = origen.dy + math.sin(p.angulo) * p.velocidad * avance + 0.5 * gravedad * t * t * 0.55;
      final pintura = Paint()..color = p.color.withValues(alpha: p.color.a * desvanecer);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(p.giro * t);
      switch (p.forma) {
        case 0:
          // Tira que da vueltas (se estrecha al girar, como un papel).
          final ancho = p.tamano * (0.35 + 0.65 * math.cos(t * 9 + p.balanceo).abs());
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: ancho, height: p.tamano * 1.6), const Radius.circular(2)),
            pintura,
          );
        case 1:
          canvas.drawCircle(Offset.zero, p.tamano / 2, pintura);
        default:
          final camino = Path();
          for (var i = 0; i <= 24; i++) {
            final a = i / 24 * 2 * math.pi;
            final r = p.tamano / 2 * (1 + 0.18 * math.cos(6 * a));
            final q = Offset(math.cos(a) * r, math.sin(a) * r);
            i == 0 ? camino.moveTo(q.dx, q.dy) : camino.lineTo(q.dx, q.dy);
          }
          canvas.drawPath(camino..close(), pintura);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_PintaConfeti antes) => false;
}
