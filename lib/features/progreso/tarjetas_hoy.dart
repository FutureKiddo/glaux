import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/reloj.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../../theme/ajustes_tema.dart';
import '../avisos/planificador.dart';
import 'bienestar.dart';
import 'logros_page.dart';
import 'progreso_page.dart';

/// ¿Sale en Hoy la pregunta del sueño? Por la mañana, si aún no la has contestado.
bool tocaPreguntarSueno(WidgetRef ref) {
  final ahora = ref.watch(ahoraProvider);
  final hoy = ref.watch(hoyProvider);
  final inicioDia = ref.watch(ajustesTemaProvider).inicioDia;
  final minuto = ahora.hour * 60 + ahora.minute;
  return minuto >= inicioDia && minuto < 13 * 60 && !ref.watch(suenosProvider).any((s) => s.fecha == hoy);
}

/// "¿Qué tal has dormido?" (por la mañana).
class TarjetaSuenoHoy extends ConsumerWidget {
  const TarjetaSuenoHoy({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    return Tarjeta(
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(18, 12, 10, 12),
      onTap: () => apuntarSueno(context, ref),
      child: Row(
        children: [
          Icon(Symbols.bedtime_rounded, color: c.acentoTexto),
          const SizedBox(width: 12),
          Expanded(
            child: Text('¿Qué tal has dormido?', style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
          ),
          TextButton(onPressed: () => apuntarSueno(context, ref), child: const Text('Apuntar')),
        ],
      ),
    );
  }
}

/// ¿Hay algo de bienestar que enseñar en Hoy? (agua con avisos o reto de la semana).
bool hayBienestarHoy(WidgetRef ref) {
  final hoy = ref.watch(hoyProvider);
  final reto = ref.watch(retosProvider).actual;
  return ref.watch(aguaProvider).ajustes.activo || (reto != null && reto.lunes == DateTime(hoy.year, hoy.month, hoy.day - (hoy.weekday - 1)));
}

/// El agua (si tienes los avisos puestos) y el reto de la semana, en pequeño.
class TarjetasBienestarHoy extends ConsumerWidget {
  const TarjetasBienestarHoy({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agua = ref.watch(aguaProvider).ajustes.activo;
    return Column(
      children: [
        if (agua) const TarjetaAgua(),
        if (agua) const SizedBox(height: 12),
        const TarjetaReto(compacta: true),
      ],
    );
  }
}

/// "¡Nueva medalla!" cuando consigues un logro.
class TarjetaLogroNuevo extends ConsumerWidget {
  const TarjetaLogroNuevo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nuevos = ref.watch(logrosNuevosProvider);
    if (nuevos.isEmpty) return const SizedBox.shrink();
    final l = nuevos.first;
    final par = context.colores.tarjetaMedia;
    return Tarjeta(
      color: par.fondo,
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      abre: () => const LogrosPage(),
      child: Row(
        children: [
          Icon(l.icono, color: par.texto, fill: 1, size: 30),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  nuevos.length == 1 ? '¡Nueva medalla: ${l.titulo}!' : '¡${nuevos.length} medallas nuevas!',
                  style: context.textos.bodyLarge!.copyWith(color: par.texto, fontWeight: FontWeight.w800),
                ),
                Text(l.descripcion, style: context.textos.bodySmall!.copyWith(color: par.texto)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Vale',
            onPressed: () => ref.read(logrosVistosProvider.notifier).marcarVistos(nuevos.map((x) => x.id)),
            icon: Icon(Symbols.close_rounded, color: par.texto),
          ),
        ],
      ),
    );
  }
}
