import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../horario/horario_provider.dart';
import '../horario/selectores.dart';
import 'modelos.dart';
import 'notas_provider.dart';

/// "7,5" o "7.5" → 7.5 (null si no es un número).
double? leerNumero(String texto) => double.tryParse(texto.trim().replaceAll(',', '.'));

/// Nombre de la evaluación: 1 → "1.ª evaluación".
String nombreEvaluacion(int ev) => '$ev.ª evaluación';

/// Crea o edita una nota.
Future<void> mostrarEditorNota(
  BuildContext context, {
  Nota? nota,
  String? asignaturaId,
  int? evaluacion,
  String? descripcion,
  double? valor,
  DateTime? fecha,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _EditorNota(
      nota: nota,
      asignaturaInicial: asignaturaId,
      evaluacionInicial: evaluacion ?? evaluacionPorFecha(fecha ?? DateTime.now()),
      descripcionInicial: descripcion,
      valorInicial: valor,
      fechaInicial: fecha,
    ),
  );
}

class _EditorNota extends ConsumerStatefulWidget {
  const _EditorNota({
    this.nota,
    this.asignaturaInicial,
    required this.evaluacionInicial,
    this.descripcionInicial,
    this.valorInicial,
    this.fechaInicial,
  });

  final Nota? nota;
  final String? asignaturaInicial;
  final int evaluacionInicial;
  final String? descripcionInicial;
  final double? valorInicial;
  final DateTime? fechaInicial;

  @override
  ConsumerState<_EditorNota> createState() => _EditorNotaState();
}

class _EditorNotaState extends ConsumerState<_EditorNota> {
  late String? _asignaturaId = widget.nota?.asignaturaId ?? widget.asignaturaInicial;
  late final _descripcion = TextEditingController(text: widget.nota?.descripcion ?? widget.descripcionInicial ?? '');
  late final _valor = TextEditingController(
    text: switch (widget.nota?.valor ?? widget.valorInicial) {
      null => '',
      final v => numero(v, decimales: _decimales(v)),
    },
  );
  late final _peso = TextEditingController(
    text: widget.nota == null || widget.nota!.sinPeso ? '' : numero(widget.nota!.peso, decimales: _decimales(widget.nota!.peso)),
  );

  /// ¿Esta nota tiene su peso (%) o vale lo mismo que las demás? null = aún no se ha elegido
  /// (se sigue lo que tengan las otras notas de la asignatura en esa evaluación).
  late bool? _conPeso = widget.nota == null ? null : !widget.nota!.sinPeso;
  late int _evaluacion = widget.nota?.evaluacion ?? widget.evaluacionInicial;
  late DateTime _fecha = widget.nota?.fecha ?? widget.fechaInicial ?? soloFecha(DateTime.now());

  static int _decimales(double v) => v == v.roundToDouble() ? 0 : (v * 10 == (v * 10).roundToDouble() ? 1 : 2);

  @override
  void initState() {
    super.initState();
    for (final c in [_descripcion, _valor]) {
      c.addListener(() => setState(() {}));
    }
    // Si se ha escrito un peso, la nota queda "con peso" aunque luego se cambie de evaluación.
    _peso.addListener(() => setState(() => _conPeso ??= _peso.text.trim().isNotEmpty ? true : null));
  }

  @override
  void dispose() {
    _descripcion.dispose();
    _valor.dispose();
    _peso.dispose();
    super.dispose();
  }

  double? get _valorLeido {
    final v = leerNumero(_valor.text);
    return v != null && v >= 0 && v <= 10 ? v : null;
  }

  double? get _pesoLeido {
    final p = leerNumero(_peso.text);
    return p != null && p > 0 && p <= 100 ? p : null;
  }

  /// Con peso o "vale lo mismo", según lo elegido (o lo que usen las otras notas).
  bool _usaPeso(List<Nota> otras) => _conPeso ?? otras.any((n) => !n.sinPeso);

  bool _listo(List<Nota> otras) =>
      _asignaturaId != null &&
      _valorLeido != null &&
      (!_usaPeso(otras) || _pesoLeido != null) &&
      _descripcion.text.trim().isNotEmpty;

  Future<void> _guardar(List<Nota> otras) async {
    await ref.read(repositorioProvider).guardarNota(Nota(
          id: widget.nota?.id ?? nuevoId(),
          asignaturaId: _asignaturaId!,
          descripcion: _descripcion.text,
          valor: _valorLeido!,
          // 0 = vale lo mismo que las demás.
          peso: _usaPeso(otras) ? _pesoLeido! : 0,
          evaluacion: _evaluacion,
          fecha: _fecha,
        ));
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _borrar() async {
    await ref.read(repositorioProvider).borrarNota(widget.nota!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final horario = ref.watch(horarioProvider);
    final asignatura = _asignaturaId == null ? null : horario.asignatura(_asignaturaId!);

    // Las otras notas de esa asignatura en esa evaluación (y el peso que ya usan).
    final otras = ref
        .watch(notasProvider)
        .where((n) => n.asignaturaId == _asignaturaId && n.evaluacion == _evaluacion && n.id != widget.nota?.id)
        .toList();
    final usaPeso = _usaPeso(otras);
    final pesoOtras = otras.fold(0.0, (s, n) => s + math.max(0, n.peso));
    final pesoTotal = pesoOtras + (usaPeso ? (_pesoLeido ?? 0) : 0);
    final valorMal = _valor.text.trim().isNotEmpty && _valorLeido == null;
    final pesoMal = _peso.text.trim().isNotEmpty && _pesoLeido == null;
    final formato = [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))];

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.nota == null ? 'Nueva nota' : 'Editar nota', style: context.textos.titleLarge),
            const SizedBox(height: 14),
            Tarjeta(
              color: c.superficie2,
              radio: Radios.boton,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              onTap: () async {
                final e = await elegirAsignatura(context, ref, actual: _asignaturaId);
                if (e?.id != null) setState(() => _asignaturaId = e!.id);
              },
              child: Row(
                children: [
                  if (asignatura != null)
                    PuntoAsignatura(asignatura.colorId, tamano: 14)
                  else
                    Icon(Symbols.school_rounded, size: 20, color: c.textoSecundario),
                  const SizedBox(width: 12),
                  Expanded(child: Text(asignatura?.nombre ?? 'Elige la asignatura')),
                  Icon(Symbols.expand_more_rounded, color: c.textoSecundario),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descripcion,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Qué es (p. ej. Examen tema 3)'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _valor,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: formato,
              style: context.textos.titleLarge,
              decoration: InputDecoration(
                hintText: 'Nota',
                helperText: 'De 0 a 10',
                errorText: valorMal ? 'De 0 a 10' : null,
              ),
            ),
            const SizedBox(height: 14),
            Text('¿Cuánto cuenta?', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Igual que las demás')),
                  ButtonSegment(value: true, label: Text('Con su peso (%)')),
                ],
                selected: {usaPeso},
                onSelectionChanged: (s) => setState(() => _conPeso = s.first),
              ),
            ),
            if (!usaPeso)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Lo normal: todos los exámenes cuentan igual. Si alguna nota tiene un % (un trabajo del 20 %), '
                  'las que cuentan igual se reparten el resto.',
                  style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                ),
              )
            else ...[
              const SizedBox(height: 10),
              TextField(
                controller: _peso,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: formato,
                style: context.textos.titleLarge,
                decoration: InputDecoration(
                  hintText: 'Peso',
                  suffixText: '%',
                  helperText: 'Lo que cuenta en la evaluación',
                  errorText: pesoMal ? 'De 1 a 100' : null,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final p in [10, 20, 25, 30, 40, 50, 60, 100])
                    ChoiceChip(
                      label: Text('$p %'),
                      selected: _pesoLeido == p,
                      showCheckmark: false,
                      shape: const StadiumBorder(),
                      selectedColor: c.acento,
                      labelStyle: context.textos.labelMedium!.copyWith(color: _pesoLeido == p ? c.sobreAcento : c.texto),
                      onSelected: (_) => _peso.text = '$p',
                    ),
                ],
              ),
            ],
            if (_asignaturaId != null && pesoTotal > 100)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    Icon(Symbols.warning_rounded, size: 18, color: Theme.of(context).colorScheme.error),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Con esta nota, los pesos de ${asignatura?.nombre ?? 'la asignatura'} en la '
                        '${nombreEvaluacion(_evaluacion)} suman ${numero(pesoTotal, decimales: 0)} %.',
                        style: context.textos.bodySmall!.copyWith(color: Theme.of(context).colorScheme.error),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (var ev = 1; ev <= kEvaluaciones; ev++) ButtonSegment(value: ev, label: Text('$ev.ª ev.')),
                ],
                selected: {_evaluacion},
                onSelectionChanged: (s) => setState(() => _evaluacion = s.first),
              ),
            ),
            const SizedBox(height: 10),
            ActionChip(
              avatar: Icon(Symbols.event_rounded, size: 18, color: c.textoSecundario),
              shape: const StadiumBorder(),
              label: Text(capitalizar(fechaLarga(_fecha))),
              onPressed: () async {
                final f = await showDatePicker(
                  context: context,
                  initialDate: _fecha,
                  firstDate: DateTime(_fecha.year - 1),
                  lastDate: DateTime(_fecha.year + 1),
                );
                if (f != null) setState(() => _fecha = f);
              },
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (widget.nota != null)
                  TextButton.icon(
                    onPressed: _borrar,
                    style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                    icon: const Icon(Symbols.delete_rounded),
                    label: const Text('Borrar'),
                  ),
                const Spacer(),
                FilledButton(onPressed: _listo(otras) ? () => _guardar(otras) : null, child: const Text('Guardar')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Fijar (o quitar) la media que quieres conseguir.
Future<void> mostrarEditorObjetivo(BuildContext context, WidgetRef ref) =>
    showDialog<void>(context: context, builder: (_) => const _DialogoObjetivo());

class _DialogoObjetivo extends ConsumerStatefulWidget {
  const _DialogoObjetivo();

  @override
  ConsumerState<_DialogoObjetivo> createState() => _DialogoObjetivoState();
}

class _DialogoObjetivoState extends ConsumerState<_DialogoObjetivo> {
  late double _valor = ref.read(mediaObjetivoProvider) ?? 8;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final hay = ref.read(mediaObjetivoProvider) != null;
    return AlertDialog(
      title: const Text('Tu objetivo'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'La media que quieres conseguir. Te diré qué nota necesitas en lo que queda.',
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 16),
          Text(numero(_valor), style: context.textos.displaySmall!.copyWith(color: c.acentoTexto)),
          Slider(
            value: _valor,
            min: 5,
            max: 10,
            divisions: 50,
            label: numero(_valor),
            onChanged: (v) => setState(() => _valor = (v * 10).roundToDouble() / 10),
          ),
        ],
      ),
      actions: [
        if (hay)
          TextButton(
            onPressed: () {
              ref.read(mediaObjetivoProvider.notifier).fijar(null);
              Navigator.pop(context);
            },
            child: const Text('Quitar'),
          ),
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(
          onPressed: () {
            ref.read(mediaObjetivoProvider.notifier).fijar(_valor);
            Navigator.pop(context);
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
