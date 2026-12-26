import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../notas/notas_provider.dart';
import 'horario_provider.dart';
import 'modelos.dart';
import 'selectores.dart';

/// Semana → ⋮ → Asignaturas: crear, cambiar nombre o color, y borrar.
class AsignaturasPage extends ConsumerWidget {
  const AsignaturasPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asignaturas = ref.watch(asignaturasProvider).value ?? const <Asignatura>[];
    final horario = ref.watch(horarioProvider);
    final notas = ref.watch(notasProvider);
    final c = context.colores;

    return Scaffold(
      appBar: AppBar(title: const Text('Asignaturas')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null, // sin animación compartida (hay varios botones +)
        onPressed: () => mostrarEditorAsignatura(context, ref),
        backgroundColor: c.acento,
        foregroundColor: c.sobreAcento,
        icon: const Icon(Symbols.add_rounded),
        label: const Text('Nueva asignatura'),
      ),
      body: asignaturas.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text(
                  'Aún no tienes asignaturas.\nCrea la primera con el botón de abajo.',
                  textAlign: TextAlign.center,
                  style: context.textos.bodyLarge!.copyWith(color: c.textoSecundario),
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
                  child: Text(
                    'Toca una asignatura para cambiar su nombre o su color, o para borrarla.',
                    style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                  ),
                ),
                for (final a in asignaturas) ...[
                  Builder(builder: (context) {
                    final colores = c.asignatura(a.colorId);
                    final clases = horario.clases.where((x) => x.asignaturaId == a.id).length;
                    final suyas = notas.where((n) => n.asignaturaId == a.id).length;
                    return Tarjeta(
                      color: colores.fondo,
                      radio: Radios.tarjetaPequena,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                      onTap: () => mostrarEditorAsignatura(context, ref, asignatura: a),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(a.nombre, style: context.textos.titleMedium!.copyWith(color: colores.texto)),
                                Text(
                                  [
                                    switch (clases) {
                                      0 => 'Sin clases en el horario',
                                      1 => '1 clase a la semana',
                                      final n => '$n clases a la semana',
                                    },
                                    if (suyas > 0) suyas == 1 ? '1 nota' : '$suyas notas',
                                  ].join(' · '),
                                  style: context.textos.bodySmall!.copyWith(color: colores.texto),
                                ),
                              ],
                            ),
                          ),
                          Icon(Symbols.edit_rounded, color: colores.texto, size: 20),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 8),
                ],
              ],
            ),
    );
  }
}
