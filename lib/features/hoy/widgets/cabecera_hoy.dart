import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../../comunes/componentes.dart';
import '../../../comunes/expresivo.dart';
import '../../../core/formato.dart';
import '../../../theme/colores_comfy.dart';
import '../../ajustes/ajustes_page.dart';
import '../../examenes/cuenta_atras.dart';
import '../../examenes/pegar_recordatorios_page.dart';
import '../../perfil/perfil_provider.dart';
import '../resumen_hoy.dart';

/// "Buenas noches, Lucía" + la fecha + la cuenta atrás especial.
class CabeceraHoy extends ConsumerWidget {
  const CabeceraHoy({super.key, required this.resumen});

  final ResumenHoy resumen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nombre = ref.watch(perfilProvider.select((p) => p.nombre));
    final c = context.colores;
    final cuenta = resumen.cuentaAtras;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // La fecha pequeña arriba y el saludo grande (Material 3 Expressive).
              Text(
                capitalizar(fechaLarga(resumen.ahora)),
                style: context.textos.labelLarge!.copyWith(color: c.textoSecundario, letterSpacing: 0.2),
              ),
              const SizedBox(height: 4),
              Text(
                nombre.isEmpty ? resumen.saludo : '${resumen.saludo}, $nombre',
                style: textoGrande(context).copyWith(fontSize: 30),
              ),
              if (cuenta != null) ...[
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () => mostrarEditorCuentaAtras(context, ref),
                  child: Pildora(
                  icono: Symbols.flag_rounded,
                  texto: switch (resumen.diasCuentaAtras!) {
                    0 => '${cuenta.nombre} es hoy',
                    1 => '${cuenta.nombre} es mañana',
                    final d => '${cuenta.nombre} · faltan $d días',
                  },
                ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Los dos botones juntos, en una píldora de cristal.
        Cristal(
          radio: 26,
          desenfoque: 16,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Pegar recordatorios',
                icon: const Icon(Symbols.content_paste_go_rounded),
                onPressed: () => abrirPegarRecordatorios(context, ref),
              ),
              IconButton(
                tooltip: 'Ajustes',
                icon: const Icon(Symbols.settings_rounded),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AjustesPage()),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
