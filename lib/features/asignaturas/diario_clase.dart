// Diario de clase: lo que se dio en cada clase de una asignatura.
//
// En la página de la asignatura se ven las últimas entradas; "Escribir"
// abre una hoja para apuntar lo de hoy (o de otro día).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../avisos/planificador.dart' show hoyProvider;
import '../horario/modelos.dart';
import '../hoy/hub_hoy.dart' show EtiquetaMarmol;
import 'modelos.dart';

final _diarioClaseStream = StreamProvider<List<EntradaClase>>((ref) => ref.watch(repositorioProvider).verDiarioClase());

/// Todo el diario de clase, lo más nuevo primero.
final diarioClaseProvider = Provider<List<EntradaClase>>((ref) => ref.watch(_diarioClaseStream).value ?? const []);

/// Abre la hoja para escribir (o cambiar) una entrada del diario de [asignatura].
/// Si ya hay una entrada de ese día, se edita esa en vez de crear otra.
Future<void> escribirEnDiario(BuildContext context, WidgetRef ref, Asignatura asignatura, {EntradaClase? entrada}) {
  final hoy = ref.read(hoyProvider);
  final existente =
      entrada ??
      ref
          .read(diarioClaseProvider)
          .where((e) => e.asignaturaId == asignatura.id && soloFecha(e.fecha) == hoy)
          .firstOrNull;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _EditorEntrada(asignatura: asignatura, entrada: existente),
  );
}

class _EditorEntrada extends ConsumerStatefulWidget {
  const _EditorEntrada({required this.asignatura, this.entrada});

  final Asignatura asignatura;
  final EntradaClase? entrada;

  @override
  ConsumerState<_EditorEntrada> createState() => _EditorEntradaState();
}

class _EditorEntradaState extends ConsumerState<_EditorEntrada> {
  late final _texto = TextEditingController(text: widget.entrada?.texto ?? '');
  late DateTime _fecha = widget.entrada?.fecha ?? ref.read(hoyProvider);

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final texto = _texto.text.trim();
    if (texto.isEmpty) return;
    final e = widget.entrada;
    await ref
        .read(repositorioProvider)
        .guardarEntradaClase(
          e?.copyWith(fecha: _fecha, texto: texto) ??
              EntradaClase(id: nuevoId(), asignaturaId: widget.asignatura.id, fecha: _fecha, texto: texto),
        );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _borrar() async {
    final e = widget.entrada!;
    final repo = ref.read(repositorioProvider);
    final mensajero = ScaffoldMessenger.of(context);
    await repo.borrarEntradaClase(e.id);
    if (mounted) Navigator.pop(context);
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: const Text('Entrada borrada'),
          persist: false,
          action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.borrarEntradaClase(e.id, borrar: false)),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final hoy = ref.watch(hoyProvider);
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PuntoAsignatura(widget.asignatura.colorId, tamano: 10),
              const SizedBox(width: 8),
              Expanded(child: Text('Clase de ${widget.asignatura.nombre}', style: context.textos.titleLarge)),
            ],
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: ActionChip(
              avatar: Icon(Symbols.event_rounded, size: 18, color: c.textoSecundario),
              shape: const StadiumBorder(),
              label: Text(capitalizar(fechaRelativa(_fecha, hoy))),
              onPressed: () async {
                final f = await showDatePicker(
                  context: context,
                  initialDate: _fecha,
                  firstDate: DateTime(hoy.year - 1),
                  lastDate: hoy,
                );
                if (f != null) setState(() => _fecha = f);
              },
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _texto,
            autofocus: widget.entrada == null,
            textCapitalization: TextCapitalization.sentences,
            minLines: 3,
            maxLines: 8,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(hintText: 'Qué se dio en clase: tema, ejercicios, lo que entra…'),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              if (widget.entrada != null)
                TextButton.icon(
                  onPressed: _borrar,
                  icon: const Icon(Symbols.delete_rounded),
                  label: const Text('Borrar'),
                ),
              const Spacer(),
              FilledButton(onPressed: _texto.text.trim().isEmpty ? null : _guardar, child: const Text('Guardar')),
            ],
          ),
        ],
      ),
    );
  }
}

/// El bloque "Diario de clase" de la página de una asignatura: las últimas entradas.
class BloqueDiarioClase extends ConsumerWidget {
  const BloqueDiarioClase({super.key, required this.asignatura});

  final Asignatura asignatura;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final entradas = [
      for (final e in ref.watch(diarioClaseProvider))
        if (e.asignaturaId == asignatura.id) e,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const Expanded(child: EtiquetaMarmol('Diario de clase')),
            TextButton.icon(
              onPressed: () => escribirEnDiario(context, ref, asignatura),
              icon: const Icon(Symbols.edit_rounded, size: 20),
              label: const Text('Escribir'),
            ),
          ],
        ),
        if (entradas.isEmpty)
          Text(
            'Apunta qué se dio en cada clase: así sabrás qué repasar y qué entra en el examen.',
            style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
          )
        else
          Tarjeta(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final e in entradas.take(3)) _FilaEntrada(asignatura: asignatura, entrada: e),
                if (entradas.length > 3)
                  ListTile(
                    title: Text('Ver todo el diario (${entradas.length})'),
                    trailing: const Icon(Symbols.chevron_right_rounded),
                    onTap: () =>
                        Navigator.of(context)
                            .push(MaterialPageRoute<void>(builder: (_) => DiarioClasePage(asignatura: asignatura))),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Todo el diario de clase de una asignatura.
class DiarioClasePage extends ConsumerWidget {
  const DiarioClasePage({super.key, required this.asignatura});

  final Asignatura asignatura;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final entradas = [
      for (final e in ref.watch(diarioClaseProvider))
        if (e.asignaturaId == asignatura.id) e,
    ];
    return Scaffold(
      appBar: AppBar(title: Text('Diario de ${asignatura.nombre}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => escribirEnDiario(context, ref, asignatura),
        icon: const Icon(Symbols.edit_rounded),
        label: const Text('Escribir'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
        children: [
          Tarjeta(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [for (final e in entradas) _FilaEntrada(asignatura: asignatura, entrada: e, completa: true)],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaEntrada extends ConsumerWidget {
  const _FilaEntrada({required this.asignatura, required this.entrada, this.completa = false});

  final Asignatura asignatura;
  final EntradaClase entrada;

  /// En la página del diario se ve el texto entero.
  final bool completa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final hoy = ref.watch(hoyProvider);
    return ListTile(
      title: Text(
        capitalizar(fechaRelativa(entrada.fecha, hoy)),
        style: context.textos.labelLarge!.copyWith(color: c.textoSecundario),
      ),
      subtitle: Text(
        entrada.texto,
        maxLines: completa ? null : 3,
        overflow: completa ? null : TextOverflow.ellipsis,
        style: context.textos.bodyMedium!.copyWith(color: c.texto),
      ),
      onTap: () => escribirEnDiario(context, ref, asignatura, entrada: entrada),
    );
  }
}
