import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import 'bienestar.dart';

/// Tu progreso › Logros: medallas que se ganan usando la app.
class LogrosPage extends ConsumerStatefulWidget {
  const LogrosPage({super.key});

  @override
  ConsumerState<LogrosPage> createState() => _LogrosPageState();
}

class _LogrosPageState extends ConsumerState<LogrosPage> {
  @override
  void initState() {
    super.initState();
    // Al verlos, los nuevos ya no salen en Hoy.
    Future.microtask(() {
      final nuevos = ref.read(logrosNuevosProvider);
      if (nuevos.isNotEmpty) ref.read(logrosVistosProvider.notifier).marcarVistos(nuevos.map((l) => l.id));
    });
  }

  @override
  Widget build(BuildContext context) {
    final logros = ref.watch(logrosProvider);
    final conseguidos = logros.where((l) => l.conseguido).length;
    final c = context.colores;

    return Scaffold(
      appBar: AppBar(title: const Text('Logros')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            '$conseguidos de ${logros.length} medallas. Se ganan solas al usar la app: estudiar, '
            'mantener rachas, repasar, escribir...',
            style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 16),
          // De dos en dos; cada fila tan alta como la medalla con más texto.
          for (var i = 0; i < logros.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: _Medalla(logros[i])),
                    const SizedBox(width: 10),
                    Expanded(child: i + 1 < logros.length ? _Medalla(logros[i + 1]) : const SizedBox()),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Una medalla: icono, nombre, qué hay que hacer y cuánto falta.
class _Medalla extends StatelessWidget {
  const _Medalla(this.l);

  final Logro l;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Tarjeta(
      radio: Radios.tarjetaPequena,
      color: l.conseguido ? c.tarjetaMedia.fondo : c.superficie,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(color: l.conseguido ? c.acento : c.superficie2, shape: BoxShape.circle),
            child: Icon(l.icono, fill: l.conseguido ? 1 : 0, color: l.conseguido ? c.sobreAcento : c.textoSecundario),
          ),
          const SizedBox(height: 10),
          Text(
            l.titulo,
            style: context.textos.bodyLarge!.copyWith(
              fontWeight: FontWeight.w800,
              color: l.conseguido ? c.tarjetaMedia.texto : c.texto,
            ),
          ),
          Text(
            l.descripcion,
            style: context.textos.bodySmall!.copyWith(color: l.conseguido ? c.tarjetaMedia.texto : c.textoSecundario),
          ),
          // Lo de abajo (barra o «¡Conseguido!»), siempre al final de la tarjeta.
          const Spacer(),
          const SizedBox(height: 8),
          if (!l.conseguido) ...[
            BarraProgreso(valor: l.progreso, color: c.acento, fondo: c.superficie2, alto: 5),
            const SizedBox(height: 4),
            Text('${l.actual} / ${l.meta}', style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
          ] else
            Text('¡Conseguido!', style: context.textos.labelLarge!.copyWith(color: c.tarjetaMedia.texto)),
        ],
      ),
    );
  }
}
