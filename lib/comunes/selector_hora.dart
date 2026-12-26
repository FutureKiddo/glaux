// Selector de hora propio: dos ruedas (horas y minutos) que se giran con el dedo.
// Sustituye al reloj de Android, que en formato 24 h enseña dos círculos de
// números uno dentro de otro y queda muy confuso.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/formato.dart';
import '../theme/colores_comfy.dart';
import '../theme/tema_app.dart';

/// Abre el selector y devuelve la hora elegida en minutos desde medianoche
/// (8:30 → 510), o null si se cancela.
///
/// [paso] es de cuántos en cuántos minutos va la rueda de los minutos.
/// [atajos] son horas que se ponen con un toque (en minutos desde medianoche).
Future<int?> elegirHora(
  BuildContext context, {
  required int inicial,
  required String titulo,
  int paso = 5,
  List<int> atajos = const [],
}) {
  return showModalBottomSheet<int>(
    context: context,
    useSafeArea: true,
    // Que ocupe lo que necesite (en móviles bajos no cabe en media pantalla).
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _SelectorHora(inicial: inicial, titulo: titulo, paso: paso, atajos: atajos),
  );
}

class _SelectorHora extends StatefulWidget {
  const _SelectorHora({required this.inicial, required this.titulo, required this.paso, required this.atajos});

  final int inicial;
  final String titulo;
  final int paso;
  final List<int> atajos;

  @override
  State<_SelectorHora> createState() => _SelectorHoraState();
}

class _SelectorHoraState extends State<_SelectorHora> {
  static const _alto = 52.0;

  late final List<int> _minutos = {
    for (var m = 0; m < 60; m += widget.paso) m,
    widget.inicial % 60, // por si la hora guardada no cae justo en el paso (18:32)
  }.toList()
    ..sort();

  late int _hora = widget.inicial ~/ 60;
  late int _minuto = widget.inicial % 60;
  late final _ruedaHoras = FixedExtentScrollController(initialItem: _hora);
  late final _ruedaMinutos = FixedExtentScrollController(initialItem: _minutos.indexOf(_minuto));

  @override
  void dispose() {
    _ruedaHoras.dispose();
    _ruedaMinutos.dispose();
    super.dispose();
  }

  /// Mueve una rueda (que da vueltas) hasta el valor más cercano.
  void _ir(FixedExtentScrollController rueda, int indice, int total) {
    final actual = rueda.selectedItem;
    var destino = actual - (actual % total) + indice;
    if (destino - actual > total / 2) destino -= total;
    if (actual - destino > total / 2) destino += total;
    rueda.animateToItem(destino, duration: const Duration(milliseconds: 300), curve: Curves.easeOutCubic);
  }

  void _ponerAtajo(int minutos) {
    final m = minutos % 60;
    _ir(_ruedaHoras, minutos ~/ 60, 24);
    final i = _minutos.indexOf(m);
    if (i >= 0) _ir(_ruedaMinutos, i, _minutos.length);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final elegida = _hora * 60 + _minuto;

    Widget rueda({
      required Key key,
      required FixedExtentScrollController control,
      required int total,
      required String Function(int) texto,
      required bool Function(int) esElegido,
      required ValueChanged<int> alCambiar,
      required String etiqueta,
    }) {
      return Semantics(
        label: etiqueta,
        child: SizedBox(
          height: _alto * 4.2,
          child: ListWheelScrollView.useDelegate(
            key: key,
            controller: control,
            itemExtent: _alto,
            diameterRatio: 1.5,
            perspective: 0.004,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (i) {
              HapticFeedback.selectionClick();
              alCambiar(i % total);
            },
            childDelegate: ListWheelChildLoopingListDelegate(
              children: [
                for (var i = 0; i < total; i++)
                  Center(
                    child: Text(
                      texto(i),
                      style: esElegido(i)
                          ? context.textos.headlineMedium!.copyWith(
                              fontWeight: FontWeight.w800,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            )
                          : context.textos.titleLarge!.copyWith(
                              color: c.textoSecundario,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.titulo, style: context.textos.titleLarge),
          const SizedBox(height: 12),
          Stack(
            alignment: Alignment.center,
            children: [
              // Banda que marca la hora elegida.
              Container(
                height: _alto + 4,
                decoration: BoxDecoration(
                  color: c.superficie2,
                  borderRadius: BorderRadius.circular(Radios.boton),
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: rueda(
                      key: const ValueKey('rueda-horas'),
                      control: _ruedaHoras,
                      total: 24,
                      texto: (i) => '$i',
                      esElegido: (i) => i == _hora,
                      alCambiar: (h) => setState(() => _hora = h),
                      etiqueta: 'Horas',
                    ),
                  ),
                  Text(':', style: context.textos.headlineMedium!.copyWith(fontWeight: FontWeight.w800)),
                  Expanded(
                    child: rueda(
                      key: const ValueKey('rueda-minutos'),
                      control: _ruedaMinutos,
                      total: _minutos.length,
                      texto: (i) => _minutos[i].toString().padLeft(2, '0'),
                      esElegido: (i) => _minutos[i] == _minuto,
                      alCambiar: (i) => setState(() => _minuto = _minutos[i]),
                      etiqueta: 'Minutos',
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (widget.atajos.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final a in widget.atajos)
                  ChoiceChip(
                    label: Text(hora(a)),
                    selected: a == elegida,
                    showCheckmark: false,
                    shape: const StadiumBorder(),
                    selectedColor: c.acento,
                    labelStyle: context.textos.labelLarge!.copyWith(color: a == elegida ? c.sobreAcento : c.texto),
                    onSelected: (_) => _ponerAtajo(a),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, elegida),
                  child: Text('Poner a las ${hora(elegida)}', textAlign: TextAlign.center),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
