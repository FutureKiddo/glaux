import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formato.dart';
import '../../../theme/colores_comfy.dart';

/// Color del tramo de noche de la rueda (oscuro en los dos temas, como el cielo).
Color colorNocheRueda(ColoresComfy c) => c.esOscuro ? const Color(0xFF3A3552) : const Color(0xFF2C2836);

/// "6 h 20 min", "45 min", "2 h". Con espacios que no se cortan ( ),
/// para que nunca quede "min" solo en otra línea.
String duracion(int minutos) {
  final h = minutos ~/ 60;
  final m = minutos % 60;
  if (h == 0) return '$m min';
  if (m == 0) return '$h h';
  return '$h h $m min';
}

/// Rueda de 24 horas: el arco claro es el día y el oscuro la noche.
/// El sol y la luna se arrastran para cambiar cuándo empieza cada uno.
///
/// Las 0:00 están abajo y las 12:00 arriba, como el sol a mediodía.
class RuedaHorario extends StatefulWidget {
  const RuedaHorario({
    super.key,
    required this.inicioDia,
    required this.inicioNoche,
    required this.ahora,
    required this.alCambiar,
  });

  final int inicioDia;
  final int inicioNoche;
  final DateTime ahora;

  /// Devuelve false si el cambio no es válido (las dos horas demasiado juntas).
  final bool Function({int? inicioDia, int? inicioNoche}) alCambiar;

  @override
  State<RuedaHorario> createState() => _RuedaHorarioState();
}

enum _Asa { dia, noche }

class _RuedaHorarioState extends State<RuedaHorario> {
  static const _paso = 15; // minutos: la rueda va de cuarto en cuarto de hora
  static const _radioAsa = 24.0;
  final _clave = GlobalKey();
  _Asa? _arrastrando;

  static double _angulo(int minutos) => math.pi / 2 + minutos / 1440 * 2 * math.pi;

  static Offset _punto(Offset centro, double radio, int minutos) {
    final a = _angulo(minutos);
    return centro + Offset(math.cos(a), math.sin(a)) * radio;
  }

  /// Posición del dedo → minutos del día (redondeados a 15).
  static int _minutosEn(Offset centro, Offset p) {
    final a = math.atan2(p.dy - centro.dy, p.dx - centro.dx);
    final m = ((a - math.pi / 2) / (2 * math.pi) * 1440) % 1440;
    return ((m / _paso).round() * _paso) % 1440;
  }

  void _mover(_Asa asa, Offset global) {
    final caja = _clave.currentContext?.findRenderObject() as RenderBox?;
    if (caja == null) return;
    final m = _minutosEn(caja.size.center(Offset.zero), caja.globalToLocal(global));
    final actual = asa == _Asa.dia ? widget.inicioDia : widget.inicioNoche;
    if (m == actual) return;
    final ok = asa == _Asa.dia ? widget.alCambiar(inicioDia: m) : widget.alCambiar(inicioNoche: m);
    if (ok) HapticFeedback.selectionClick();
  }

  void _pasoTeclado(_Asa asa, int delta) {
    final actual = asa == _Asa.dia ? widget.inicioDia : widget.inicioNoche;
    final m = (actual + delta) % 1440;
    if (asa == _Asa.dia) {
      widget.alCambiar(inicioDia: m);
    } else {
      widget.alCambiar(inicioNoche: m);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return LayoutBuilder(builder: (context, limites) {
      final lado = math.min(limites.maxWidth, 300.0);
      final centro = Offset(lado / 2, lado / 2);
      final radio = lado / 2 - _radioAsa - 10;

      return SizedBox(
        key: _clave,
        width: lado,
        height: lado,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _PintorRueda(
                  inicioDia: widget.inicioDia,
                  inicioNoche: widget.inicioNoche,
                  minutoAhora: widget.ahora.hour * 60 + widget.ahora.minute,
                  radio: radio,
                  colorDia: c.acento,
                  colorNoche: colorNocheRueda(c),
                  colorMarcas: c.textoSecundario,
                  colorAhora: c.texto,
                  estiloEtiquetas: context.textos.labelSmall!.copyWith(color: c.textoSecundario),
                ),
              ),
            ),
            // El texto del centro cabe dentro de los números 6 y 18.
            Center(child: SizedBox(width: (radio - 46) * 2, child: _centro(context))),
            for (final asa in _Asa.values) _asa(context, asa, centro, radio),
          ],
        ),
      );
    });
  }

  /// Texto del centro: qué es ahora o la hora que estás arrastrando.
  Widget _centro(BuildContext context) {
    final c = context.colores;
    final arrastrando = _arrastrando;
    if (arrastrando != null) {
      final esDia = arrastrando == _Asa.dia;
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            esDia ? 'Amanece' : 'Anochece',
            style: context.textos.labelLarge!.copyWith(color: c.textoSecundario),
          ),
          Text(
            hora(esDia ? widget.inicioDia : widget.inicioNoche),
            style: context.textos.displaySmall!.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
          ),
        ],
      );
    }
    final ajustesNoche = _esDeNoche(widget.ahora);
    final m = widget.ahora.hour * 60 + widget.ahora.minute;
    final falta = ((ajustesNoche ? widget.inicioDia : widget.inicioNoche) - m) % 1440;
    return Semantics(
      liveRegion: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            ajustesNoche ? Symbols.bedtime_rounded : Symbols.light_mode_rounded,
            fill: 1,
            size: 30,
            color: c.acentoTexto,
          ),
          const SizedBox(height: 6),
          Text(
            ajustesNoche ? 'Es de noche' : 'Es de día',
            style: context.textos.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 2),
          Text(
            ajustesNoche ? 'Amanece en ${duracion(falta)}' : 'Anochece en ${duracion(falta)}',
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            textAlign: TextAlign.center,
            maxLines: 2,
          ),
        ],
      ),
    );
  }

  bool _esDeNoche(DateTime t) {
    final m = t.hour * 60 + t.minute;
    final d = widget.inicioDia;
    final n = widget.inicioNoche;
    return d < n ? (m >= n || m < d) : (m >= n && m < d);
  }

  /// El sol o la luna que se arrastran.
  Widget _asa(BuildContext context, _Asa asa, Offset centro, double radio) {
    final c = context.colores;
    final esDia = asa == _Asa.dia;
    final valor = esDia ? widget.inicioDia : widget.inicioNoche;
    final pos = _punto(centro, radio, valor);
    final activa = _arrastrando == asa;

    return Positioned(
      left: pos.dx - _radioAsa,
      top: pos.dy - _radioAsa,
      child: Semantics(
        slider: true,
        label: esDia ? 'Empieza el día' : 'Empieza la noche',
        value: hora(valor),
        increasedValue: hora((valor + _paso) % 1440),
        decreasedValue: hora((valor - _paso) % 1440),
        onIncrease: () => _pasoTeclado(asa, _paso),
        onDecrease: () => _pasoTeclado(asa, -_paso),
        // RawGestureDetector con un arrastre "inmediato": en cuanto el dedo toca
        // el sol o la luna, el gesto es suyo y la página no se desplaza.
        child: RawGestureDetector(
          behavior: HitTestBehavior.opaque,
          gestures: {
            _ArrastreInmediato: GestureRecognizerFactoryWithHandlers<_ArrastreInmediato>(
              _ArrastreInmediato.new,
              (r) => r
                ..onStart = (_) {
                  HapticFeedback.lightImpact();
                  setState(() => _arrastrando = asa);
                }
                ..onUpdate = (d) {
                  _mover(asa, d.globalPosition);
                }
                ..onEnd = (_) {
                  setState(() => _arrastrando = null);
                }
                ..onCancel = () {
                  setState(() => _arrastrando = null);
                },
            ),
          },
          child: AnimatedScale(
            scale: activa ? 1.18 : 1,
            duration: const Duration(milliseconds: 150),
            child: Container(
              width: _radioAsa * 2,
              height: _radioAsa * 2,
              decoration: BoxDecoration(
                color: esDia ? c.acento : colorNocheRueda(c),
                shape: BoxShape.circle,
                border: Border.all(color: c.superficie, width: 3),
              ),
              child: Icon(
                esDia ? Symbols.light_mode_rounded : Symbols.bedtime_rounded,
                fill: 1,
                size: 22,
                color: esDia ? c.sobreAcento : const Color(0xFFF3EFE8),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Arrastre que gana nada más tocar (sin esperar a que el dedo se mueva),
/// para que el desplazamiento de la página no se lo quite.
class _ArrastreInmediato extends PanGestureRecognizer {
  _ArrastreInmediato() {
    dragStartBehavior = DragStartBehavior.down;
  }

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _PintorRueda extends CustomPainter {
  _PintorRueda({
    required this.inicioDia,
    required this.inicioNoche,
    required this.minutoAhora,
    required this.radio,
    required this.colorDia,
    required this.colorNoche,
    required this.colorMarcas,
    required this.colorAhora,
    required this.estiloEtiquetas,
  });

  final int inicioDia;
  final int inicioNoche;
  final int minutoAhora;
  final double radio;
  final Color colorDia;
  final Color colorNoche;
  final Color colorMarcas;
  final Color colorAhora;
  final TextStyle estiloEtiquetas;

  static const _grosor = 22.0;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final rect = Rect.fromCircle(center: centro, radius: radio);
    final barridoDia = ((inicioNoche - inicioDia) % 1440) / 1440 * 2 * math.pi;
    final inicioNocheAng = _RuedaHorarioState._angulo(inicioNoche);

    Paint arco(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _grosor;

    // Arcos de día y de noche.
    canvas.drawArc(rect, _RuedaHorarioState._angulo(inicioDia), barridoDia, false, arco(colorDia));
    canvas.drawArc(rect, inicioNocheAng, 2 * math.pi - barridoDia, false, arco(colorNoche));

    // Unas estrellitas en el tramo de noche.
    final estrella = Paint()..color = const Color(0xFFF3EFE8).withValues(alpha: 0.75);
    const posiciones = [(0.18, -5.0, 1.6), (0.36, 4.0, 1.2), (0.55, -3.0, 1.8), (0.74, 5.0, 1.3), (0.88, -1.0, 1.1)];
    for (final (fraccion, desvio, tam) in posiciones) {
      final a = inicioNocheAng + (2 * math.pi - barridoDia) * fraccion;
      canvas.drawCircle(centro + Offset(math.cos(a), math.sin(a)) * (radio + desvio), tam, estrella);
    }

    // Marcas de las horas (más largas cada 6 h) y etiquetas 0, 6, 12, 18.
    final marca = Paint()
      ..color = colorMarcas.withValues(alpha: 0.6)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    final interior = radio - _grosor / 2 - 6;
    for (var h = 0; h < 24; h++) {
      final a = _RuedaHorarioState._angulo(h * 60);
      final dir = Offset(math.cos(a), math.sin(a));
      final largo = h % 6 == 0 ? 8.0 : 4.0;
      canvas.drawLine(centro + dir * interior, centro + dir * (interior - largo), marca);
      if (h % 6 == 0) {
        final tp = TextPainter(
          text: TextSpan(text: '$h', style: estiloEtiquetas),
          textDirection: TextDirection.ltr,
        )..layout();
        final p = centro + dir * (interior - largo - 12);
        tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
      }
    }

    // Punto de "ahora", por fuera del anillo.
    final a = _RuedaHorarioState._angulo(minutoAhora);
    canvas.drawCircle(
      centro + Offset(math.cos(a), math.sin(a)) * (radio + _grosor / 2 + 7),
      4,
      Paint()..color = colorAhora,
    );
  }

  @override
  bool shouldRepaint(_PintorRueda old) =>
      old.inicioDia != inicioDia ||
      old.inicioNoche != inicioNoche ||
      old.minutoAhora != minutoAhora ||
      old.radio != radio ||
      old.colorDia != colorDia ||
      old.colorNoche != colorNoche ||
      old.colorMarcas != colorMarcas ||
      old.colorAhora != colorAhora;
}
