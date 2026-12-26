import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Pide un texto en un diálogo. Devuelve null si se cancela o se deja vacío.
///
/// El diálogo tiene su propio controlador y lo libera al desaparecer del todo
/// (si se liberase al cerrarlo, la animación de cierre aún lo estaría usando).
Future<String?> pedirTexto(
  BuildContext context, {
  required String titulo,
  String inicial = '',
  String? pista,
  String boton = 'Guardar',
  bool numerico = false,
  bool permitirVacio = false,
}) =>
    showDialog<String>(
      context: context,
      builder: (_) => _DialogoTexto(titulo: titulo, inicial: inicial, pista: pista, boton: boton, numerico: numerico),
    ).then((v) => v == null || (v.trim().isEmpty && !permitirVacio) ? null : v.trim());

class _DialogoTexto extends StatefulWidget {
  const _DialogoTexto({
    required this.titulo,
    required this.inicial,
    required this.pista,
    required this.boton,
    required this.numerico,
  });

  final String titulo;
  final String inicial;
  final String? pista;
  final String boton;
  final bool numerico;

  @override
  State<_DialogoTexto> createState() => _DialogoTextoState();
}

class _DialogoTextoState extends State<_DialogoTexto> {
  late final _control = TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.titulo),
      content: TextField(
        controller: _control,
        autofocus: true,
        textCapitalization: widget.numerico ? TextCapitalization.none : TextCapitalization.sentences,
        keyboardType: widget.numerico ? TextInputType.number : null,
        inputFormatters: widget.numerico ? [FilteringTextInputFormatter.digitsOnly] : null,
        decoration: InputDecoration(hintText: widget.pista),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(onPressed: () => Navigator.pop(context, _control.text), child: Text(widget.boton)),
      ],
    );
  }
}
