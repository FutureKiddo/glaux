// Los hábitos se van a Ethia, la app de hábitos (antes Kosmia; lo decidió el usuario el 25-12-2026).
// En Hoy sale una vez la tarjeta «Tus hábitos ahora viven en Ethia» con «Llevar a Ethia»; no se
// borra nada de Glaux.
//
// Cómo llegan (lo acordado con Ethia): el intent com.nocheconfy.ethia.TRAER (o, si solo está la
// Kosmia de antes, com.nocheconfy.kosmia.TRAER; lo elige MainActivity.kt) con el JSON glaux.habitos
// en EXTRA_TEXT, y la app abre su hoja «Traer N hábitos de Glaux» (junta sin borrar y conserva los
// ids: repetirlo no duplica). Con una Kosmia de antes de eso, el JSON va al portapapeles y se abre
// la app (Traer y llevar › Importar).
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/compartir.dart';
import '../../core/preferencias.dart';
import '../../theme/colores_comfy.dart';
import 'habitos_provider.dart';
import 'llevar_a_ethia.dart';

/// Ya se llevaron a Ethia o el usuario dijo «Ya los tengo»: la tarjeta no vuelve. La clave guarda
/// el nombre de antes para que a quien ya la cerró no le vuelva a salir.
const claveAvisoEthia = 'habitos.kosmia.avisado';

/// ¿Sale la tarjeta? Solo si los hábitos ya no se ven en Glaux, hay alguno guardado y no se ha cerrado.
final tarjetaEthiaProvider = NotifierProvider<TarjetaEthia, bool>(TarjetaEthia.new);

class TarjetaEthia extends Notifier<bool> {
  @override
  bool build() {
    if (habitosEnGlaux) return false;
    if (ref.watch(habitosProvider).isEmpty) return false;
    return !(ref.read(preferenciasProvider).getBool(claveAvisoEthia) ?? false);
  }

  /// Ya están en Ethia (o el usuario dice que ya los tiene): no vuelve a salir.
  Future<void> cerrar() async {
    await ref.read(preferenciasProvider).setBool(claveAvisoEthia, true);
    state = false;
  }
}

/// Lleva todos los hábitos guardados (con lo que llevas hecho) a Ethia y cuenta qué ha pasado.
/// Devuelve true si llegaron o quedaron listos para pegar.
Future<bool> llevarHabitosAEthia(BuildContext context, WidgetRef ref) async {
  final habitos = ref.read(habitosProvider);
  final json = textoParaEthia(habitos);
  final compartir = ref.read(compartirProvider);
  final mensajero = ScaffoldMessenger.of(context);
  void decir(String texto) => mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto)));

  switch (await compartir.llevarAEthia(json)) {
    case 'traer':
      return true;
    case 'abrir':
      await Clipboard.setData(ClipboardData(text: json));
      decir('Copiados. En Ethia: Traer y llevar › Importar.');
      await compartir.abrirEthia();
      return true;
    default:
      await Clipboard.setData(ClipboardData(text: json));
      decir('No encuentro Ethia en este aparato. Tus hábitos están copiados: pégalos en Ethia › Traer y llevar › Importar.');
      return false;
  }
}

/// La tarjeta de Hoy: una vez, mientras queden hábitos en Glaux sin llevar.
class TarjetaHabitosAEthia extends ConsumerWidget {
  const TarjetaHabitosAEthia({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(tarjetaEthiaProvider)) return const SizedBox.shrink();
    final c = context.colores;
    final n = ref.watch(habitosProvider).length;
    Future<void> cerrar() => ref.read(tarjetaEthiaProvider.notifier).cerrar();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Tarjeta(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: c.superficie2, shape: BoxShape.circle),
                  child: Icon(Symbols.event_repeat_rounded, color: c.texto, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tus hábitos ahora viven en Ethia', style: context.textos.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        n == 1
                            ? 'Glaux se queda con los estudios. Lleva tu hábito a Ethia con lo que llevas hecho.'
                            : 'Glaux se queda con los estudios. Lleva tus $n hábitos a Ethia con lo que llevas hecho.',
                        style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  if (await llevarHabitosAEthia(context, ref)) await cerrar();
                },
                icon: const Icon(Symbols.ios_share_rounded),
                label: const Text('Llevar a Ethia'),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'No se borra nada de Glaux.',
                    style: context.textos.labelSmall!.copyWith(color: c.textoSecundario),
                  ),
                ),
                TextButton(onPressed: cerrar, child: const Text('Ya los tengo')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
