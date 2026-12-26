import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import 'horario_provider.dart';

/// Semana → ⋮ → Días sin clase: festivos, puentes y vacaciones.
class DiasSinClasePage extends ConsumerWidget {
  const DiasSinClasePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dias = ref.watch(diasSinClaseProvider).value ?? const <DateTime, String?>{};
    final hoy = soloFecha(ref.watch(ahoraProvider));
    final proximos = dias.keys.where((d) => !d.isBefore(hoy)).toList()..sort();
    final c = context.colores;

    Future<void> anadir() async {
      final rango = await showDateRangePicker(
        context: context,
        firstDate: DateTime(hoy.year - 1),
        lastDate: DateTime(hoy.year + 2),
        helpText: 'DÍAS SIN CLASE',
        saveText: 'Siguiente',
      );
      if (rango == null || !context.mounted) return;
      final motivo = await showDialog<String>(context: context, builder: (_) => const _DialogoMotivo());
      if (motivo == null) return;
      final lista = [
        for (var d = rango.start; !d.isAfter(rango.end); d = DateTime(d.year, d.month, d.day + 1)) d,
      ];
      await ref.read(repositorioProvider).anadirDiasSinClase(lista, motivo: motivo);
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Días sin clase')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null, // sin animación compartida (hay varios botones +)
        onPressed: anadir,
        backgroundColor: c.acento,
        foregroundColor: c.sobreAcento,
        icon: const Icon(Symbols.event_busy_rounded),
        label: const Text('Añadir'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          Text(
            'Festivos, puentes y vacaciones. Esos días Hoy no te enseñará clases y '
            'las tareas sin fecha irán al siguiente día de clase.',
            style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 16),
          if (proximos.isEmpty)
            Tarjeta(
              child: Text(
                'No tienes ningún día sin clase apuntado.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
            )
          else
            Tarjeta(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final d in proximos)
                    ListTile(
                      leading: Icon(Symbols.beach_access_rounded, color: c.acentoTexto),
                      title: Text(capitalizar(fechaLarga(d))),
                      subtitle: Text(dias[d] ?? cuandoEs(diasEntre(hoy, d))),
                      trailing: IconButton(
                        tooltip: 'Quitar',
                        icon: const Icon(Symbols.close_rounded),
                        onPressed: () => ref.read(repositorioProvider).quitarDiaSinClase(d),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _DialogoMotivo extends StatefulWidget {
  const _DialogoMotivo();

  @override
  State<_DialogoMotivo> createState() => _DialogoMotivoState();
}

class _DialogoMotivoState extends State<_DialogoMotivo> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('¿Por qué no hay clase?'),
      content: TextField(
        controller: _texto,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'Opcional (p. ej. Puente de noviembre)'),
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(onPressed: () => Navigator.pop(context, _texto.text), child: const Text('Guardar')),
      ],
    );
  }
}
