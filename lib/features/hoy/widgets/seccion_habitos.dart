import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../comunes/animaciones.dart';
import '../../../comunes/celebracion.dart';
import '../../../comunes/componentes.dart';
import '../../../comunes/expresivo.dart';
import '../../../core/formato.dart';
import '../../../theme/colores_comfy.dart';
import '../../../datos/repositorio.dart';
import '../../habitos/editor_habito.dart';
import '../../habitos/habitos_provider.dart';
import '../../habitos/iconos_habito.dart';
import '../../../navegacion.dart' show Seccion, abrirSeccion;
import '../../horario/semana_page.dart' show VistaSemana;
import '../resumen_hoy.dart';

/// Hábitos de hoy con su estado. Tocar uno lo marca o desmarca.
class SeccionHabitos extends ConsumerWidget {
  const SeccionHabitos({super.key, required this.resumen});

  final ResumenHoy resumen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitos = resumen.habitos;
    final hechos = habitos.where((h) => h.hecho).length;

    final hayHabitos = ref.watch(habitosVisiblesProvider).isNotEmpty;
    // Todos los hábitos y su semana están en Semana › Hábitos.
    void verTodos() => abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.habitos);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: TituloSeccion(
                'Hábitos de hoy',
                extra: habitos.isEmpty ? null : '$hechos de ${habitos.length}',
              ),
            ),
            if (hayHabitos)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextButton(onPressed: verTodos, child: const Text('Ver todos')),
              ),
          ],
        ),
        Tarjeta(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: habitos.isEmpty
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          hayHabitos ? 'Hoy no te toca ningún hábito.' : 'Aún no tienes hábitos.',
                          style: context.textos.bodyMedium!.copyWith(color: context.colores.textoSecundario),
                        ),
                      ),
                      TextButton(
                        onPressed: hayHabitos ? verTodos : () => mostrarEditorHabito(context),
                        child: Text(hayHabitos ? 'Ver todos' : 'Crear uno'),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: [
                    for (final h in habitos)
                      _FilaHabito(
                        h,
                        onTap: (donde) {
                          // El último que faltaba hoy: ¡confeti desde el check!
                          final ultimo = !h.hecho && habitos.where((x) => !x.hecho).length == 1;
                          ref.read(repositorioProvider).marcarHabito(h.habito.id, resumen.ahora, hecho: !h.hecho);
                          if (ultimo) lanzarConfeti(context, desde: donde);
                        },
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _FilaHabito extends StatelessWidget {
  const _FilaHabito(this.h, {required this.onTap});

  final HabitoDeHoy h;

  /// Recibe dónde está el check en la pantalla (para que el confeti salga de ahí).
  final void Function(Offset? donde) onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final secundario = context.textos.bodySmall!.copyWith(color: c.textoSecundario);
    final horaHabito = h.habito.hora;

    return Semantics(
      button: true,
      checked: h.hecho,
      child: InkWell(
        onTap: () {
          final caja = context.findRenderObject();
          onTap(caja is RenderBox ? caja.localToGlobal(Offset(caja.size.width - 30, caja.size.height / 2)) : null);
        },
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            children: [
              // Hecho: el círculo se vuelve una galleta del color de acento.
              AnimatedContainer(
                duration: sinAnimaciones(context) ? Duration.zero : const Duration(milliseconds: 380),
                curve: Curves.easeOutBack,
                width: 44,
                height: 44,
                decoration: ShapeDecoration(
                  color: h.hecho ? Color.alphaBlend(c.acento.withValues(alpha: c.esOscuro ? 0.22 : 0.45), c.superficie) : c.superficie2,
                  shape: FormaGalleta(lobulos: 8, onda: h.hecho ? 0.08 : 0, giro: h.hecho ? 0.4 : 0),
                ),
                child: Icon(iconoHabito(h.habito.icono), color: h.hecho ? c.acentoTexto : c.texto, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      h.habito.nombre,
                      style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        if (horaHabito != null) Text('${hora(horaHabito)} · ', style: secundario),
                        Icon(Symbols.local_fire_department_rounded, size: 14, color: c.textoSecundario),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            switch (h.racha) {
                              0 => 'Empieza tu racha',
                              1 => '1 día',
                              final n => '$n días',
                            },
                            style: secundario,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                switchInCurve: Curves.elasticOut,
                switchOutCurve: Curves.easeIn,
                // El check entra con un rebote y un giro pequeño.
                transitionBuilder: (child, anim) => ScaleTransition(
                  scale: anim,
                  child: RotationTransition(turns: Tween(begin: -0.12, end: 0.0).animate(anim), child: child),
                ),
                child: h.hecho
                    ? Icon(Symbols.check_circle_rounded,
                        key: const ValueKey('hecho'), fill: 1, size: 30, color: c.acentoTexto)
                    : Icon(Symbols.radio_button_unchecked_rounded,
                        key: const ValueKey('pendiente'), size: 30, color: c.textoSecundario),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
