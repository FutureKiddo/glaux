import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../theme/ajustes_tema.dart';
import '../../theme/colores_comfy.dart';

/// Hoja para elegir el tamaño del texto, con una muestra que cambia al momento.
Future<void> mostrarTamanoTexto(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const _HojaTamano(),
    );

class _HojaTamano extends ConsumerWidget {
  const _HojaTamano();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final actual = ref.watch(ajustesTemaProvider.select((a) => a.tamanoTexto));
    final c = context.colores;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tamaño del texto', style: context.textos.titleLarge),
            const SizedBox(height: 6),
            Text(
              'Cambia el tamaño de las letras de toda la app. Se suma al que tengas en los ajustes de Android.',
              style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 16),
            Tarjeta(
              color: c.superficie2,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Matemáticas · 9:25', style: context.textos.labelLarge!.copyWith(color: c.acentoTexto)),
                  const SizedBox(height: 4),
                  Text('Examen de derivadas', style: context.textos.titleMedium),
                  const SizedBox(height: 2),
                  Text(
                    'Así se verán tus tareas, tu horario y tus notas.',
                    style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final t in TamanoTexto.values)
                  ChoiceChip(
                    avatar: t == actual ? null : Icon(Symbols.format_size_rounded, size: 14 + 4 * t.index.toDouble()),
                    label: Text(t.titulo),
                    selected: t == actual,
                    onSelected: (_) => ref.read(ajustesTemaProvider.notifier).cambiarTamanoTexto(t),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
