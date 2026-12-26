import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/captura.dart';
import '../../comunes/componentes.dart';
import '../../config/app_info.dart';
import '../../core/compartir.dart';
import '../../core/formato.dart';
import '../../theme/colores_comfy.dart';
import '../avisos/planificador.dart';
import '../horario/horario_provider.dart';
import '../perfil/perfil_provider.dart';
import 'editor_nota.dart' show nombreEvaluacion;
import 'modelos.dart';
import 'notas_provider.dart';
import '../../core/plataforma.dart';

/// El boletín de una evaluación (o del curso, con [evaluacion] = 0), listo
/// para enseñar en casa: como imagen o como texto.
class BoletinPage extends ConsumerStatefulWidget {
  const BoletinPage({super.key, required this.evaluacion});

  /// 1, 2, 3 o 0 = todo el curso.
  final int evaluacion;

  @override
  ConsumerState<BoletinPage> createState() => _BoletinPageState();
}

class _BoletinPageState extends ConsumerState<BoletinPage> {
  final _clave = GlobalKey();
  late int _ev = widget.evaluacion;
  var _ocupado = false;

  String get _titulo => _ev == 0 ? 'Curso completo' : nombreEvaluacion(_ev);

  ResumenNotas _resumen() =>
      _ev == 0 ? ref.read(resumenCursoProvider) : ref.read(resumenEvaluacionProvider(_ev));

  String _texto() {
    final r = _resumen();
    final nombre = ref.read(perfilProvider).nombre;
    final b = StringBuffer('*📒 Boletín · $_titulo*${nombre.isEmpty ? '' : '\n$nombre'}\n\n');
    for (final a in ref.read(horarioProvider).asignaturas) {
      final m = r.asignaturas[a.id]?.media;
      if (m == null) continue;
      b.write('${m < 5 ? '🔸' : '▫️'} ${a.nombre}: *${numero(m)}*\n');
    }
    if (r.media != null) b.write('\n*Media: ${numero(r.media!)}*');
    return b.toString();
  }

  Future<void> _imagen({required bool guardar}) async {
    setState(() => _ocupado = true);
    final mensajero = ScaffoldMessenger.of(context);
    // Antes de esperar: si se sale de la pantalla mientras se hace la imagen, ref ya no vale.
    final compartir = ref.read(compartirProvider);
    try {
      final png = await capturarImagen(_clave);
      if (png == null) return;
      final nombre = 'boletin-${_ev == 0 ? 'curso' : '${_ev}a-evaluacion'}.png';
      if (guardar) {
        final ok = await compartir.guardarImagen(png, nombre: nombre);
        mensajero.showSnackBar(SnackBar(
          content: Text(ok ? 'Guardado en tu galería (Imágenes › Glaux)' : 'No se ha podido guardar. Prueba con Compartir.'),
        ));
      } else {
        await compartir.compartirImagen(png, nombre: nombre, titulo: 'Mandar el boletín');
      }
    } finally {
      if (mounted) setState(() => _ocupado = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final r = _ev == 0 ? ref.watch(resumenCursoProvider) : ref.watch(resumenEvaluacionProvider(_ev));
    final asignaturas = ref.watch(horarioProvider).asignaturas.where((a) => r.asignaturas[a.id]?.media != null).toList();
    final nombre = ref.watch(perfilProvider.select((p) => p.nombre));
    final objetivo = ref.watch(mediaObjetivoProvider);
    final hoy = ref.watch(hoyProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Boletín')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (var ev = 1; ev <= kEvaluaciones; ev++) ButtonSegment(value: ev, label: Text('$ev.ª')),
                const ButtonSegment(value: 0, label: Text('Curso')),
              ],
              selected: {_ev},
              onSelectionChanged: (s) => setState(() => _ev = s.first),
            ),
          ),
          const SizedBox(height: 16),
          // Lo que sale en la imagen.
          RepaintBoundary(
            key: _clave,
            child: Container(
              decoration: BoxDecoration(color: c.fondo, borderRadius: BorderRadius.circular(28)),
              padding: const EdgeInsets.all(6),
              child: Tarjeta(
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Boletín · $_titulo', style: context.textos.titleLarge),
                              if (nombre.isNotEmpty)
                                Text(nombre, style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario)),
                            ],
                          ),
                        ),
                        Icon(Symbols.auto_stories_rounded, color: c.acentoTexto, size: 30),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (asignaturas.isEmpty)
                      Text(
                        'Aún no hay notas en esta evaluación.',
                        style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                      ),
                    for (final a in asignaturas)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            PuntoAsignatura(a.colorId, tamano: 12),
                            const SizedBox(width: 12),
                            Expanded(child: Text(a.nombre, style: context.textos.bodyLarge)),
                            Text(
                              numero(r.asignaturas[a.id]!.media!),
                              style: context.textos.titleMedium!.copyWith(
                                color: r.asignaturas[a.id]!.media! < 5 ? Theme.of(context).colorScheme.error : c.texto,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (r.media != null) ...[
                      Divider(height: 24, color: c.superficie2),
                      Row(
                        children: [
                          Expanded(child: Text('Media', style: context.textos.titleMedium)),
                          Text(numero(r.media!), style: context.textos.headlineSmall!.copyWith(color: c.acentoTexto)),
                        ],
                      ),
                      if (objetivo != null)
                        Text(
                          'Objetivo: ${numero(objetivo)}',
                          style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                        ),
                    ],
                    const SizedBox(height: 12),
                    Text(
                      '$kNombreApp · ${capitalizar(fechaLarga(hoy))}',
                      style: context.textos.labelSmall!.copyWith(color: c.textoSecundario),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _ocupado || asignaturas.isEmpty ? null : () => _imagen(guardar: true),
                  icon: const Icon(Symbols.download_rounded),
                  label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Guardar imagen')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: _ocupado || asignaturas.isEmpty ? null : () => _imagen(guardar: false),
                  icon: const Icon(Symbols.share_rounded),
                  label: const FittedBox(fit: BoxFit.scaleDown, child: Text('Compartir')),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Center(
            child: TextButton.icon(
              onPressed: asignaturas.isEmpty
                  ? null
                  : () async {
                    await ref.read(compartirProvider).compartirTexto(_texto(), titulo: 'Mandar el boletín');
                    if (esEscritorio && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Copiado: pégalo en WhatsApp Web o donde quieras.')),
                      );
                    }
                  },
              icon: const Icon(Symbols.notes_rounded),
              label: const Text('Mandarlo como texto'),
            ),
          ),
        ],
      ),
    );
  }
}
