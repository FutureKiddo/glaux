import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/colores_comfy.dart';
import 'pasos.dart';

/// Lista de pasos (subtareas) con casillas, para quitar y añadir.
class EditorPasos extends StatefulWidget {
  const EditorPasos({
    super.key,
    required this.pasos,
    required this.alCambiar,
    this.pista = 'Añadir un paso',
  });

  final List<Paso> pasos;
  final ValueChanged<List<Paso>> alCambiar;
  final String pista;

  @override
  State<EditorPasos> createState() => _EditorPasosState();
}

class _EditorPasosState extends State<EditorPasos> {
  final _nuevo = TextEditingController();
  final _foco = FocusNode();

  @override
  void dispose() {
    _nuevo.dispose();
    _foco.dispose();
    super.dispose();
  }

  void _anadir() {
    final texto = _nuevo.text.trim();
    if (texto.isEmpty) return;
    widget.alCambiar([...widget.pasos, Paso(texto)]);
    _nuevo.clear();
    _foco.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final pasos = widget.pasos;
    return Column(
      children: [
        for (var i = 0; i < pasos.length; i++)
          Row(
            children: [
              Checkbox(
                value: pasos[i].hecho,
                onChanged: (v) => widget.alCambiar([
                  for (var k = 0; k < pasos.length; k++) k == i ? pasos[k].conHecho(v ?? false) : pasos[k],
                ]),
              ),
              Expanded(
                child: Text(
                  pasos[i].texto,
                  style: pasos[i].hecho
                      ? context.textos.bodyLarge!.copyWith(
                          color: c.textoSecundario,
                          decoration: TextDecoration.lineThrough,
                          decorationColor: c.textoSecundario,
                        )
                      : context.textos.bodyLarge,
                ),
              ),
              IconButton(
                tooltip: 'Quitar paso',
                onPressed: () => widget.alCambiar([...pasos]..removeAt(i)),
                icon: Icon(Symbols.close_rounded, color: c.textoSecundario),
              ),
            ],
          ),
        TextField(
          controller: _nuevo,
          focusNode: _foco,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _anadir(),
          decoration: InputDecoration(
            hintText: widget.pista,
            prefixIcon: const Icon(Symbols.add_rounded),
            suffixIcon: IconButton(
              tooltip: 'Añadir paso',
              onPressed: _anadir,
              icon: const Icon(Symbols.keyboard_return_rounded),
            ),
          ),
        ),
      ],
    );
  }
}
