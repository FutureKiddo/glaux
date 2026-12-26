import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../avisos/planificador.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import 'modelos.dart';
import 'temario_provider.dart';
import '../apuntes/carpeta_page.dart';

/// "hoy", "mañana", "el viernes"... para el próximo repaso.
String _cuandoRepaso(DateTime dia, DateTime hoy) {
  final d = diasEntre(hoy, dia);
  if (d < 0) return 'atrasado';
  return fechaRelativa(dia, hoy);
}

/// Yo → Temario y repasos: los repasos de hoy y el temario de cada asignatura.
class TemarioPage extends ConsumerWidget {
  const TemarioPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asignaturas = ref.watch(horarioProvider).asignaturas;
    final temas = ref.watch(temasProvider);
    final repasos = ref.watch(repasosDeHoyProvider);
    final hoy = ref.watch(hoyProvider);
    final c = context.colores;

    return Scaffold(
      appBar: AppBar(title: const Text('Temario y repasos')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (repasos.isNotEmpty) ...[
            const TarjetaRepasos(),
            const SizedBox(height: 20),
          ] else
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
              child: Text(
                'Apunta los temas de cada asignatura. Cuando estudies uno, márcalo: te recordaré '
                'repasarlo al día siguiente, a los 3 días y a la semana, que es cuando más se olvida.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
            ),
          const TituloSeccion('Tus asignaturas'),
          if (asignaturas.isEmpty)
            Text(
              'Primero crea tus asignaturas en Semana › Horario.',
              style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
            ),
          for (final a in asignaturas) ...[
            Builder(builder: (context) {
              final suyos = temas.where((t) => t.asignaturaId == a.id).toList();
              final p = ProgresoTemario.de(suyos);
              final porRepasar = suyos.where((t) => t.tocaRepasar(hoy)).length;
              return Tarjeta(
                radio: Radios.tarjetaPequena,
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => CarpetaPage(asignatura: a)),
                ),
                child: Row(
                  children: [
                    PuntoAsignatura(a.colorId, tamano: 14),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(a.nombre, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          if (p.total > 0) ...[
                            BarraProgreso(valor: p.fraccion, color: c.asignatura(a.colorId).marca, fondo: c.superficie2),
                            const SizedBox(height: 4),
                          ],
                          Text(
                            [
                              p.total == 0 ? 'Sin temas todavía' : '${p.estudiados} de ${cuantos(p.total, 'tema estudiado', 'temas estudiados')}',
                              if (porRepasar > 0) porRepasar == 1 ? '1 por repasar hoy' : '$porRepasar por repasar hoy',
                            ].join(' · '),
                            style: context.textos.bodySmall!.copyWith(
                              color: porRepasar > 0 ? c.acentoTexto : c.textoSecundario,
                              fontWeight: porRepasar > 0 ? FontWeight.w700 : null,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Symbols.chevron_right_rounded, color: c.textoSecundario),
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

/// "Repasos de hoy": los temas que toca repasar, con un botón para marcarlos.
/// Sale en Hoy y en Temario y repasos.
class TarjetaRepasos extends ConsumerWidget {
  const TarjetaRepasos({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repasos = ref.watch(repasosDeHoyProvider);
    final horario = ref.watch(horarioProvider);
    final hoy = ref.watch(hoyProvider);
    final c = context.colores;
    if (repasos.isEmpty) return const SizedBox.shrink();

    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: EtiquetaTarjeta(
              icono: Symbols.cached_rounded,
              texto: repasos.length == 1 ? 'Toca repasar 1 tema' : 'Toca repasar ${repasos.length} temas',
              color: c.acentoTexto,
            ),
          ),
          const SizedBox(height: 6),
          for (final t in repasos.take(5))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  PuntoAsignatura(horario.asignatura(t.asignaturaId).colorId, tamano: 10),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.titulo,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700),
                        ),
                        Text(
                          [
                            horario.asignatura(t.asignaturaId).nombre,
                            t.siguienteRepaso,
                            if (t.proximoRepaso!.isBefore(hoy)) 'atrasado',
                          ].join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: 'Ya lo he repasado',
                    onPressed: () => registrarRepaso(context, ref, t),
                    icon: const Icon(Symbols.check_rounded),
                  ),
                ],
              ),
            ),
          if (repasos.length > 5)
            TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TemarioPage())),
              child: Text('Ver los ${repasos.length}'),
            ),
        ],
      ),
    );
  }
}

/// Marca un repaso hecho y avisa de cuándo toca el siguiente (con "Deshacer").
Future<void> registrarRepaso(BuildContext context, WidgetRef ref, Tema t) async {
  final repo = ref.read(repositorioProvider);
  final hoy = ref.read(hoyProvider);
  final nuevo = t.registrarRepaso(hoy);
  final mensajero = ScaffoldMessenger.of(context);
  await repo.guardarTema(nuevo);
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      persist: false,
      content: Text(
        nuevo.estado == EstadoTema.repasado
            ? '¡«${t.titulo}» dominado! Ya no hacen falta más repasos.'
            : '¡Bien! El ${nuevo.siguienteRepaso}, ${_cuandoRepaso(nuevo.proximoRepaso!, hoy)}.',
      ),
      action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.guardarTema(t)),
    ));
}

/// Hoja para añadir temas (a la asignatura o a una de sus carpetas): escritos
/// (uno por línea) o numerados de golpe.
Future<void> mostrarAnadirTemas(BuildContext context, Asignatura asignatura, {String? carpetaId}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _AnadirTemas(asignatura: asignatura, carpetaId: carpetaId),
  );
}

class _AnadirTemas extends ConsumerStatefulWidget {
  const _AnadirTemas({required this.asignatura, this.carpetaId});

  final Asignatura asignatura;
  final String? carpetaId;

  @override
  ConsumerState<_AnadirTemas> createState() => _AnadirTemasState();
}

class _AnadirTemasState extends ConsumerState<_AnadirTemas> {
  final _texto = TextEditingController();
  int _numerados = 10;

  @override
  void initState() {
    super.initState();
    _texto.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _guardar(List<String> titulos) async {
    if (titulos.isEmpty) return;
    await ref.read(repositorioProvider).anadirTemas(widget.asignatura.id, titulos, carpetaId: widget.carpetaId);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final titulos = titulosDesdeTexto(_texto.text);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Añadir temas a ${widget.asignatura.nombre}', style: context.textos.titleLarge),
            const SizedBox(height: 14),
            TextField(
              controller: _texto,
              autofocus: true,
              minLines: 4,
              maxLines: 10,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Un tema por línea, por ejemplo:\nTema 1: Campo eléctrico\nTema 2: Campo magnético',
              ),
            ),
            const SizedBox(height: 10),
            FilledButton(
              onPressed: titulos.isEmpty ? null : () => _guardar(titulos),
              child: Text(switch (titulos.length) {
                0 => 'Añadir',
                1 => 'Añadir 1 tema',
                final n => 'Añadir $n temas',
              }),
            ),
            const SizedBox(height: 20),
            Text('O créalos numerados', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
            const SizedBox(height: 8),
            Row(
              children: [
                IconButton.filledTonal(
                  tooltip: 'Menos',
                  onPressed: _numerados > 1 ? () => setState(() => _numerados--) : null,
                  icon: const Icon(Symbols.remove_rounded),
                ),
                SizedBox(
                  width: 56,
                  child: Text('$_numerados', textAlign: TextAlign.center, style: context.textos.titleMedium),
                ),
                IconButton.filledTonal(
                  tooltip: 'Más',
                  onPressed: _numerados < 40 ? () => setState(() => _numerados++) : null,
                  icon: const Icon(Symbols.add_rounded),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _guardar([for (var i = 1; i <= _numerados; i++) 'Tema $i']),
                    child: Text('Tema 1 a Tema $_numerados'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
