import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../avisos/planificador.dart';
import '../horario/horario_provider.dart';
import '../notas/editor_nota.dart';
import '../temario/modelos.dart' show titulosDesdeTexto;
import '../yo/modelos.dart' show Animo;
import 'dia_examen.dart';
import 'examenes_provider.dart';
import 'modelos.dart';

// =================== Qué llevar ===================

/// "Para el examen de mañana, lleva:" con casillas.
class TarjetaLlevarExamen extends ConsumerWidget {
  const TarjetaLlevarExamen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final examen = examenParaPreparar(ref.watch(tareasProvider), ref.watch(ahoraProvider));
    if (examen == null) return const SizedBox.shrink();
    final llevar = ref.watch(llevarExamenesProvider);
    final hechos = llevar.hechosDe(examen.id);
    final horario = ref.watch(horarioProvider);
    final asignatura = examen.asignaturaId == null ? null : horario.asignatura(examen.asignaturaId!);
    final c = context.colores;
    final cuando = diasEntre(ref.watch(hoyProvider), examen.fecha!) == 0 ? 'de hoy' : 'de mañana';
    final listo = llevar.todoListo(examen.id);

    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EtiquetaTarjeta(
            icono: listo ? Symbols.task_alt_rounded : Symbols.backpack_rounded,
            texto: listo
                ? '¡Lo tienes todo listo para el examen $cuando!'
                : 'Para el examen $cuando${asignatura == null ? '' : ' de ${asignatura.nombre}'}, lleva:',
            color: c.acentoTexto,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final cosa in llevar.lista)
                FilterChip(
                  label: Text(cosa),
                  selected: hechos.contains(cosa),
                  shape: const StadiumBorder(),
                  selectedColor: c.acento,
                  checkmarkColor: c.sobreAcento,
                  labelStyle: context.textos.labelLarge!.copyWith(
                    color: hechos.contains(cosa) ? c.sobreAcento : c.texto,
                  ),
                  onSelected: (v) => ref.read(llevarExamenesProvider.notifier).marcar(examen.id, cosa, v),
                ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: () => editarListaLlevar(context, ref), child: const Text('Cambiar la lista')),
          ),
        ],
      ),
    );
  }
}

/// Cambiar lo que hay que llevar a los exámenes (una cosa por línea).
Future<void> editarListaLlevar(BuildContext context, WidgetRef ref) async {
  final control = TextEditingController(text: ref.read(llevarExamenesProvider).lista.join('\n'));
  final nueva = await showDialog<List<String>>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Qué llevar a los exámenes'),
      content: TextField(
        controller: control,
        autofocus: true,
        minLines: 4,
        maxLines: 10,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(hintText: 'Una cosa por línea'),
      ),
      actions: [
        TextButton(
          onPressed: () => control.text = listaLlevarPorDefecto.join('\n'),
          child: const Text('Restablecer'),
        ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(onPressed: () => Navigator.pop(context, titulosDesdeTexto(control.text)), child: const Text('Guardar')),
      ],
    ),
  );
  control.dispose();
  if (nueva != null && nueva.isNotEmpty) ref.read(llevarExamenesProvider.notifier).cambiarLista(nueva);
}

// =================== Qué tal te ha salido ===================

/// "¿Qué tal el examen de Física?" con las cinco caras.
class TarjetaQueTalExamen extends ConsumerWidget {
  const TarjetaQueTalExamen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pendientes = examenesSinValorar(ref.watch(tareasProvider), ref.watch(ahoraProvider));
    if (pendientes.isEmpty) return const SizedBox.shrink();
    final examen = pendientes.first;
    final horario = ref.watch(horarioProvider);
    final nombre = examen.asignaturaId == null ? examen.titulo : 'el examen de ${horario.asignatura(examen.asignaturaId!).nombre}';
    final c = context.colores;

    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EtiquetaTarjeta(icono: Symbols.rate_review_rounded, texto: '¿Qué tal $nombre?', color: c.acentoTexto),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final a in Animo.values)
                Expanded(
                  child: Semantics(
                    label: a.nombre,
                    button: true,
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: () => mostrarResultadoExamen(context, examen, sensacion: a.valor),
                      radius: 28,
                      child: Column(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(color: c.superficie2, shape: BoxShape.circle),
                            child: Icon(a.icono, size: 28, color: c.textoSecundario),
                          ),
                          const SizedBox(height: 4),
                          Text(a.nombre, style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Hoja para apuntar qué tal te ha salido, qué crees que sacarás y la nota real.
Future<void> mostrarResultadoExamen(BuildContext context, Tarea examen, {int? sensacion}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _ResultadoExamen(examen: examen, sensacionInicial: sensacion),
  );
}

class _ResultadoExamen extends ConsumerStatefulWidget {
  const _ResultadoExamen({required this.examen, this.sensacionInicial});

  final Tarea examen;
  final int? sensacionInicial;

  @override
  ConsumerState<_ResultadoExamen> createState() => _ResultadoExamenState();
}

class _ResultadoExamenState extends ConsumerState<_ResultadoExamen> {
  late int? _sensacion = widget.sensacionInicial ?? widget.examen.sensacion;
  late double? _esperada = widget.examen.notaEsperada;
  late final _real = TextEditingController(
    text: widget.examen.notaReal == null ? '' : numero(widget.examen.notaReal!, decimales: 2).replaceAll(RegExp(r',?0+$'), ''),
  );

  @override
  void initState() {
    super.initState();
    _real.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _real.dispose();
    super.dispose();
  }

  double? get _realLeida {
    final v = double.tryParse(_real.text.trim().replaceAll(',', '.'));
    return v != null && v >= 0 && v <= 10 ? v : null;
  }

  Future<void> _guardar({bool aNotas = false}) async {
    final t = widget.examen.copyWith(
      sensacion: () => _sensacion,
      notaEsperada: () => _esperada,
      notaReal: () => _realLeida,
      hecha: true,
    );
    final navegador = Navigator.of(context);
    final real = _realLeida;
    await ref.read(repositorioProvider).guardarTarea(t);
    if (!navegador.mounted) return;
    navegador.pop();
    if (aNotas && real != null) {
      await mostrarEditorNota(
        navegador.context,
        asignaturaId: t.asignaturaId,
        descripcion: t.titulo,
        valor: real,
        fecha: t.fecha,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final real = _realLeida;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.examen.titulo, style: context.textos.titleLarge),
            const SizedBox(height: 14),
            Text('¿Qué tal te ha salido?', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
            const SizedBox(height: 8),
            Row(
              children: [
                for (final a in Animo.values)
                  Expanded(
                    child: Semantics(
                      label: a.nombre,
                      selected: a.valor == _sensacion,
                      button: true,
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: () => setState(() => _sensacion = a.valor),
                        radius: 28,
                        child: Column(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: a.valor == _sensacion ? c.acento : c.superficie2,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                a.icono,
                                size: 28,
                                fill: a.valor == _sensacion ? 1 : 0,
                                color: a.valor == _sensacion ? c.sobreAcento : c.textoSecundario,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(a.nombre, style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: Text('¿Qué nota crees que sacarás?', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
                ),
                Text(
                  _esperada == null ? 'Ni idea' : numero(_esperada!, decimales: _esperada! % 1 == 0 ? 0 : 1),
                  style: context.textos.titleMedium,
                ),
              ],
            ),
            Slider(
              value: _esperada ?? 5,
              min: 0,
              max: 10,
              divisions: 20,
              label: numero(_esperada ?? 5, decimales: 1),
              onChanged: (v) => setState(() => _esperada = v),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _real,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(
                hintText: 'Nota real (cuando la sepas)',
                prefixIcon: Icon(Symbols.grade_rounded),
              ),
            ),
            if (real != null && _esperada != null) ...[
              const SizedBox(height: 8),
              Text(
                switch (real - _esperada!) {
                  final d when d.abs() < 0.25 => '¡Clavado! Sabes muy bien cómo te salen los exámenes.',
                  final d when d > 0 => 'Has sacado ${numero(d, decimales: 1)} más de lo que creías. ¡Bien!',
                  final d => 'Has sacado ${numero(-d, decimales: 1)} menos de lo que creías.',
                },
                style: context.textos.bodyMedium!.copyWith(color: c.acentoTexto, fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                if (real != null)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _guardar(aNotas: true),
                      child: const Text('Guardar y pasar a Notas', textAlign: TextAlign.center),
                    ),
                  ),
                if (real != null) const SizedBox(width: 10),
                Expanded(child: FilledButton(onPressed: _guardar, child: const Text('Guardar'))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// =================== Modo exámenes ===================

/// "Tienes 3 exámenes esta semana. ¿Activo el modo exámenes?"
class TarjetaSugerirModoExamenes extends ConsumerWidget {
  const TarjetaSugerirModoExamenes({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoy = ref.watch(hoyProvider);
    final activo = ref.watch(modoExamenesProvider);
    ref.watch(modoExamenesHastaProvider);
    final proximos = examenesProximos(ref.watch(tareasProvider), hoy);
    final notificador = ref.read(modoExamenesHastaProvider.notifier);
    ref.watch(sugerenciaCerradaProvider);
    if (activo || proximos.length < 2 || notificador.sugerenciaCerrada(hoy)) return const SizedBox.shrink();
    final c = context.colores;
    final par = c.tarjetaExamenes;

    return Tarjeta(
      color: par.fondo,
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EtiquetaTarjeta(
            icono: Symbols.school_rounded,
            texto: 'Tienes ${proximos.length} exámenes en los próximos 7 días',
            color: par.texto,
          ),
          const SizedBox(height: 6),
          Text(
            '¿Activo el modo exámenes? Hoy te enseñará solo lo que toca estudiar.',
            style: context.textos.bodyMedium!.copyWith(color: par.texto),
          ),
          const SizedBox(height: 6),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton(
                onPressed: notificador.cerrarSugerencia,
                style: TextButton.styleFrom(foregroundColor: par.texto),
                child: const Text('No, gracias'),
              ),
              FilledButton(onPressed: notificador.activar, child: const Text('Activar')),
            ],
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

/// Cabecera del modo exámenes en Hoy.
class BannerModoExamenes extends ConsumerWidget {
  const BannerModoExamenes({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasta = ref.watch(modoExamenesHastaProvider);
    final hoy = ref.watch(hoyProvider);
    final proximos = examenesProximos(ref.watch(tareasProvider), hoy, dias: 15);
    final par = context.colores.tarjetaExamenes;
    return Tarjeta(
      color: par.fondo,
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(18, 12, 8, 12),
      child: Row(
        children: [
          Icon(Symbols.school_rounded, color: par.texto),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Modo exámenes', style: context.textos.titleMedium!.copyWith(color: par.texto)),
                Text(
                  [
                    switch (proximos.length) {
                      0 => 'No te quedan exámenes',
                      1 => 'Te queda 1 examen',
                      final n => 'Te quedan $n exámenes',
                    },
                    if (hasta != null) 'hasta ${fechaRelativa(hasta, hoy)}',
                  ].join(' · '),
                  style: context.textos.bodySmall!.copyWith(color: par.texto),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: ref.read(modoExamenesHastaProvider.notifier).desactivar,
            style: TextButton.styleFrom(foregroundColor: par.texto),
            child: const Text('Salir'),
          ),
        ],
      ),
    );
  }
}
