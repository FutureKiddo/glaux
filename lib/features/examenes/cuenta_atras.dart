import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import 'examenes_provider.dart';

/// Crear, cambiar o quitar la cuenta atrás especial (por ejemplo, la EBAU).
Future<void> mostrarEditorCuentaAtras(BuildContext context, WidgetRef ref) =>
    showDialog<void>(context: context, builder: (_) => const _EditorCuentaAtras());

class _EditorCuentaAtras extends ConsumerStatefulWidget {
  const _EditorCuentaAtras();

  @override
  ConsumerState<_EditorCuentaAtras> createState() => _EditorCuentaAtrasState();
}

class _EditorCuentaAtrasState extends ConsumerState<_EditorCuentaAtras> {
  late final _actual = ref.read(cuentaAtrasProvider);
  late final _nombre = TextEditingController(text: _actual?.nombre ?? 'EBAU');
  late DateTime? _fecha = _actual?.fecha;

  @override
  void initState() {
    super.initState();
    _nombre.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final hoy = soloFecha(DateTime.now());
    final listo = _fecha != null && _nombre.text.trim().isNotEmpty;

    return AlertDialog(
      title: const Text('Cuenta atrás'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Aparece en Hoy con los días que faltan.',
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _nombre,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(hintText: 'Nombre (p. ej. EBAU)'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () async {
              final f = await showDatePicker(
                context: context,
                initialDate: _fecha ?? DateTime(hoy.month >= 7 ? hoy.year + 1 : hoy.year, 6, 2),
                firstDate: hoy,
                lastDate: DateTime(hoy.year + 3),
              );
              if (f != null) setState(() => _fecha = f);
            },
            icon: const Icon(Symbols.event_rounded),
            label: Text(_fecha == null ? 'Elegir fecha' : capitalizar(fechaLarga(_fecha!))),
          ),
        ],
      ),
      actions: [
        if (_actual != null)
          TextButton(
            onPressed: () async {
              await ref.read(repositorioProvider).borrarCuentaAtras(_actual.id);
              if (context.mounted) Navigator.pop(context);
            },
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Quitar'),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(
          onPressed: !listo
              ? null
              : () async {
                  await ref
                      .read(repositorioProvider)
                      .guardarCuentaAtras(id: _actual?.id, nombre: _nombre.text, fecha: _fecha!);
                  if (context.mounted) Navigator.pop(context);
                },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
