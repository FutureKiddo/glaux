// Lo de estudiar a un toque (arriba de Apuntes) y la barra de buscar en tus apuntes. Era la pestaña
// «Estudiar» de Lucero; en Glaux 2 no hay pestañas y la IA se quitó (26-12-2026).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/accesos.dart';
import '../../theme/colores_comfy.dart';
import '../apuntes/apuntes_page.dart';
import '../pomodoro/pomodoro_page.dart';
import '../temario/temario_page.dart';
import '../temario/temario_provider.dart' show repasosDeHoyProvider;

/// Pomodoro y repasos: lo de estudiar, a un toque (arriba de Apuntes).
class AccesosEstudiar extends ConsumerWidget {
  const AccesosEstudiar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repasos = ref.watch(repasosDeHoyProvider).length;
    return FilaAccesos(accesos: [
      AccesoRapido(icono: Symbols.timer_rounded, texto: 'Pomodoro', abre: () => const PomodoroPage()),
      AccesoRapido(icono: Symbols.event_repeat_rounded, texto: 'Repasos', aviso: repasos, abre: () => const TemarioPage()),
    ]);
  }
}

/// Barra de búsqueda (abre el buscador de Apuntes).
class BarraBuscarApuntes extends StatelessWidget {
  const BarraBuscarApuntes({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Material(
      color: c.superficie,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BuscarApuntesPage())),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: Row(
            children: [
              Icon(Symbols.search_rounded, color: c.textoSecundario),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Buscar en tus apuntes',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textos.bodyLarge!.copyWith(color: c.textoSecundario),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
