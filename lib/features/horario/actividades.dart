import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/selector_hora.dart';
import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import 'modelos.dart';
import 'selectores.dart';

final _actividadesStream = StreamProvider<List<Actividad>>((ref) => ref.watch(repositorioProvider).verActividades());

/// Extraescolares, academia, deporte... (ordenadas por hora).
final actividadesProvider = Provider<List<Actividad>>((ref) => ref.watch(_actividadesStream).value ?? const []);

const _letras = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

/// Crea o edita una extraescolar.
Future<void> mostrarEditorActividad(BuildContext context, {Actividad? actividad, int? diaInicial}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _EditorActividad(actividad: actividad, diaInicial: diaInicial),
  );
}

class _EditorActividad extends ConsumerStatefulWidget {
  const _EditorActividad({this.actividad, this.diaInicial});

  final Actividad? actividad;
  final int? diaInicial;

  @override
  ConsumerState<_EditorActividad> createState() => _EditorActividadState();
}

class _EditorActividadState extends ConsumerState<_EditorActividad> {
  late final _nombre = TextEditingController(text: widget.actividad?.nombre ?? '');
  late final _lugar = TextEditingController(text: widget.actividad?.lugar ?? '');
  late Set<int> _dias = {...?widget.actividad?.dias, if (widget.actividad == null) widget.diaInicial ?? 1};
  late int _inicio = widget.actividad?.inicio ?? 17 * 60;
  late int _fin = widget.actividad?.fin ?? 18 * 60 + 30;
  late String _color = widget.actividad?.colorId ?? 'tonal:salvia';
  late bool _aviso = widget.actividad?.aviso ?? false;

  @override
  void initState() {
    super.initState();
    _nombre.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nombre.dispose();
    _lugar.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    await ref.read(repositorioProvider).guardarActividad(Actividad(
          id: widget.actividad?.id ?? nuevoId(),
          nombre: _nombre.text,
          dias: _dias,
          inicio: _inicio,
          fin: _fin > _inicio ? _fin : _inicio + 60,
          lugar: _lugar.text,
          colorId: _color,
          aviso: _aviso,
        ));
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _borrar() async {
    final a = widget.actividad!;
    final repo = ref.read(repositorioProvider);
    await repo.borrarActividad(a.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        persist: false,
        content: Text('Borrada: ${a.nombre}'),
        action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.borrarActividad(a.id, borrar: false)),
      ));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final listo = _nombre.text.trim().isNotEmpty && _dias.isNotEmpty;

    Widget hora_(String titulo, int valor, ValueChanged<int> alCambiar) => Expanded(
          child: OutlinedButton(
            onPressed: () async {
              final m = await elegirHora(context, inicial: valor, titulo: titulo);
              if (m != null) setState(() => alCambiar(m));
            },
            child: Column(
              children: [
                Text(titulo, style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                Text(hora(valor), style: context.textos.titleMedium),
              ],
            ),
          ),
        );

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.actividad == null ? 'Nueva extraescolar' : 'Editar extraescolar', style: context.textos.titleLarge),
            const SizedBox(height: 14),
            TextField(
              controller: _nombre,
              autofocus: widget.actividad == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Qué es (academia de inglés, fútbol...)', prefixIcon: Icon(Symbols.sports_soccer_rounded)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _lugar,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Dónde (opcional)', prefixIcon: Icon(Symbols.location_on_rounded)),
            ),
            const SizedBox(height: 14),
            SegmentedButton<int>(
              multiSelectionEnabled: true,
              emptySelectionAllowed: true,
              showSelectedIcon: false,
              segments: [for (var d = 1; d <= 7; d++) ButtonSegment(value: d, label: Text(_letras[d - 1]))],
              selected: _dias,
              onSelectionChanged: (s) => setState(() => _dias = s),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                hora_('Empieza', _inicio, (m) => _inicio = m),
                const SizedBox(width: 10),
                hora_('Acaba', _fin, (m) => _fin = m),
              ],
            ),
            const SizedBox(height: 14),
            Text('Color', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
            const SizedBox(height: 8),
            SelectorColorAsignatura(elegido: _color, alElegir: (id) => setState(() => _color = id)),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _aviso,
              onChanged: (v) => setState(() => _aviso = v),
              title: const Text('Avisarme 15 minutos antes'),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                if (widget.actividad != null)
                  TextButton.icon(
                    onPressed: _borrar,
                    style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                    icon: const Icon(Symbols.delete_rounded),
                    label: const Text('Borrar'),
                  ),
                const Spacer(),
                FilledButton(onPressed: listo ? _guardar : null, child: const Text('Guardar')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
