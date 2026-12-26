// Ajustes › Colores › Tu color: elegir cualquier color con una rueda.
// Del color sale toda la paleta (theme/paleta_propia.dart).
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/animaciones.dart';
import '../../comunes/expresivo.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/paleta_propia.dart';
import '../../theme/seleccion_colores.dart';

/// Matices de los colores rápidos (debajo de la rueda).
const _rapidos = [8.0, 35.0, 62.0, 100.0, 140.0, 175.0, 210.0, 250.0, 285.0, 325.0];

class RuedaColor extends StatefulWidget {
  const RuedaColor({super.key, required this.seleccion, required this.brillo, required this.alElegir});

  final SeleccionColores seleccion;

  /// Tema en el que se ve la muestra del centro.
  final Brightness brillo;
  final void Function(int semilla, EstiloColor estilo) alElegir;

  @override
  State<RuedaColor> createState() => _RuedaColorState();
}

class _RuedaColorState extends State<RuedaColor> {
  late double _matiz;
  late double _croma;
  late EstiloColor _estilo = widget.seleccion.estilo;

  @override
  void initState() {
    super.initState();
    // Empieza en tu color o, si no tienes, en el acento que llevas.
    final m = matizDe(Color(widget.seleccion.semilla ?? Paletas.acento(widget.seleccion.acentoId).noche.toARGB32()));
    _matiz = m.matiz;
    _croma = m.croma.clamp(4.0, 100.0);
  }

  int get _semilla => colorDeRueda(_matiz, _croma, tono: 50).toARGB32();

  void _aplicar() => widget.alElegir(_semilla, _estilo);

  static const _lado = 230.0;

  /// ¿Está el punto sobre el aro de colores? (El centro y fuera, para la página.)
  static bool _enElAro(Offset punto) {
    final d = (punto - const Offset(_lado / 2, _lado / 2)).distance;
    return d > _lado / 2 - 52 && d < _lado / 2 + 6;
  }

  /// Del punto tocado al matiz (0° arriba, en el sentido de las agujas del reloj).
  void _mover(Offset punto) {
    final d = punto - const Offset(_lado / 2, _lado / 2);
    if (d.distance < 20) return;
    setState(() => _matiz = (math.atan2(d.dy, d.dx) * 180 / math.pi + 90 + 360) % 360);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final muestra = coloresDeSemilla(_semilla, _estilo, widget.brillo);
    const lado = _lado;

    return Column(
      children: [
        Semantics(
          container: true,
          label: 'Rueda de color. Matiz ${_matiz.round()} grados',
          child: SizedBox.square(
            dimension: lado,
            // Al tocar el aro, la rueda se queda el dedo al momento (si no, arrastrar
            // en vertical movía la página); fuera del aro, la página sigue bajando.
            child: RawGestureDetector(
              gestures: {
                _ArrastreRueda: GestureRecognizerFactoryWithHandlers<_ArrastreRueda>(
                  () => _ArrastreRueda(dentro: _enElAro),
                  (r) => r
                    ..onStart = ((d) => _mover(d.localPosition))
                    ..onUpdate = ((d) => _mover(d.localPosition))
                    ..onEnd = ((_) => _aplicar()),
                ),
              },
              child: CustomPaint(
                painter: _PintaRueda(matiz: _matiz, croma: _croma),
                child: Center(
                  // La muestra: tu acento con su texto, y debajo las tres tarjetas.
                  child: AnimatedContainer(
                    duration: sinAnimaciones(context) ? Duration.zero : const Duration(milliseconds: 300),
                    curve: Curves.easeOutBack,
                    width: 118,
                    height: 118,
                    decoration: ShapeDecoration(
                      color: muestra.acento,
                      shape: FormaGalleta(lobulos: 12, onda: 0.05, giro: _matiz / 180 * math.pi / 6),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Aa', style: textoGrande(context).copyWith(color: muestra.sobreAcento)),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (final par in [muestra.tarjetaClases, muestra.tarjetaMedia, muestra.tarjetaExamenes])
                              Container(
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                width: 16,
                                height: 16,
                                decoration: BoxDecoration(
                                  color: par.fondo,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: muestra.sobreAcento.withValues(alpha: 0.3)),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Colores rápidos.
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final m in _rapidos)
              Semantics(
                button: true,
                label: 'Color de ${m.round()} grados',
                child: Pulsable(
                  escala: 0.85,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _matiz = m;
                        _croma = 52;
                      });
                      _aplicar();
                    },
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(color: colorDeRueda(m, 52, tono: 72), shape: BoxShape.circle),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(Symbols.contrast_rounded, color: c.textoSecundario),
            const SizedBox(width: 8),
            Text('Intensidad', style: context.textos.labelLarge),
            Expanded(
              child: Slider(
                value: _croma,
                min: 4,
                max: 100,
                onChanged: (v) => setState(() => _croma = v),
                onChangeEnd: (_) => _aplicar(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<EstiloColor>(
            showSelectedIcon: false,
            segments: [for (final e in EstiloColor.values) ButtonSegment(value: e, label: Text(e.nombre))],
            selected: {_estilo},
            onSelectionChanged: (s) {
              setState(() => _estilo = s.first);
              _aplicar();
            },
          ),
        ),
        if (!widget.seleccion.propio) ...[
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _aplicar,
              icon: const Icon(Symbols.colorize_rounded),
              label: const Text('Usar este color'),
            ),
          ),
        ],
      ],
    );
  }
}

/// Arrastre de la rueda: si el dedo empieza sobre el aro, gana enseguida (antes
/// que el scroll de la página); si no, ni lo intenta.
class _ArrastreRueda extends PanGestureRecognizer {
  _ArrastreRueda({required this.dentro});

  final bool Function(Offset local) dentro;

  @override
  bool isPointerAllowed(PointerEvent event) => dentro(event.localPosition) && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
  }
}

class _PintaRueda extends CustomPainter {
  _PintaRueda({required this.matiz, required this.croma});

  final double matiz;
  final double croma;

  static const _trozos = 120;

  // El aro se calcula una vez (pasar de HCT a RGB cuesta un poco).
  static final List<Color> _aro = [
    for (var i = 0; i < _trozos; i++) colorDeRueda(i * 360 / _trozos, 52, tono: 72),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    const grosor = 26.0;
    final centro = size.center(Offset.zero);
    final radio = size.shortestSide / 2 - grosor / 2 - 4;
    final rect = Rect.fromCircle(center: centro, radius: radio);
    final barrido = 2 * math.pi / _trozos;
    final pintura = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor;
    for (var i = 0; i < _trozos; i++) {
      // Un pelín más largo que su trozo para que no se vean rayas entre trozos.
      canvas.drawArc(rect, -math.pi / 2 + i * barrido, barrido * 1.15, false, pintura..color = _aro[i]);
    }
    // El tirador, en el matiz elegido, con su color de verdad.
    final angulo = matiz / 180 * math.pi - math.pi / 2;
    final punto = centro + Offset(math.cos(angulo), math.sin(angulo)) * radio;
    canvas.drawCircle(punto, 18, Paint()..color = const Color(0x33000000));
    canvas.drawCircle(punto, 16, Paint()..color = const Color(0xFFFAFAF7));
    canvas.drawCircle(punto, 12, Paint()..color = colorDeRueda(matiz, croma, tono: 62));
  }

  @override
  bool shouldRepaint(_PintaRueda antes) => antes.matiz != matiz || antes.croma != croma;
}
