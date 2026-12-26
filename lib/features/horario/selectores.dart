// Ventanas que se usan desde varias pantallas: crear/editar una asignatura
// y elegir una asignatura de la lista.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import 'horario_provider.dart';
import 'modelos.dart';

/// Primer color que no usa ninguna asignatura (para que cada una tenga el suyo).
String colorLibre(List<Asignatura> asignaturas) {
  final usados = {for (final a in asignaturas) a.colorId};
  return Paletas.coloresAsignatura.map((c) => c.id).firstWhere(
        (id) => !usados.contains(id),
        orElse: () => Paletas.coloresAsignatura[asignaturas.length % Paletas.coloresAsignatura.length].id,
      );
}

/// Crea o edita una asignatura. Devuelve su id (o null si se cancela).
Future<String?> mostrarEditorAsignatura(
  BuildContext context,
  WidgetRef ref, {
  Asignatura? asignatura,
  String? nombreInicial,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _EditorAsignatura(asignatura: asignatura, nombreInicial: nombreInicial),
  );
}

class _EditorAsignatura extends ConsumerStatefulWidget {
  const _EditorAsignatura({this.asignatura, this.nombreInicial});

  final Asignatura? asignatura;
  final String? nombreInicial;

  @override
  ConsumerState<_EditorAsignatura> createState() => _EditorAsignaturaState();
}

class _EditorAsignaturaState extends ConsumerState<_EditorAsignatura> {
  late final _nombre = TextEditingController(text: widget.asignatura?.nombre ?? widget.nombreInicial ?? '');
  late String _color = widget.asignatura?.colorId ?? colorLibre(ref.read(asignaturasProvider).value ?? const []);

  @override
  void initState() {
    super.initState();
    _nombre.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nombre.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final id = await ref
        .read(repositorioProvider)
        .guardarAsignatura(id: widget.asignatura?.id, nombre: _nombre.text, colorId: _color);
    if (mounted) Navigator.of(context).pop(id);
  }

  Future<void> _borrar() async {
    final a = widget.asignatura!;
    final repo = ref.read(repositorioProvider);
    final uso = await repo.usoAsignatura(a.id);
    if (!mounted) return;
    String cuantas(int n, String una, String varias) => n == 1 ? '1 $una' : '$n $varias';
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Symbols.delete_rounded),
        title: Text('¿Borrar ${a.nombre}?'),
        content: Text([
          if (uso.clases > 0) '• Se quitará del horario (${cuantas(uso.clases, 'clase', 'clases')}).',
          if (uso.notas > 0) '• Se borrarán sus notas (${cuantas(uso.notas, 'nota', 'notas')}) y dejarán de contar en tu media.',
          if (uso.tareas > 0) '• Sus tareas (${uso.tareas}) se quedan, pero sin asignatura.',
          if (uso.clases + uso.notas + uso.tareas == 0) 'No está en el horario ni tiene notas ni tareas.',
          '',
          'Si te equivocas, podrás deshacerlo justo después.',
        ].join('\n')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
            child: const Text('Borrar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final mensajero = ScaffoldMessenger.of(context);
    final borrado = await repo.borrarAsignatura(a.id);
    if (mounted) Navigator.of(context).pop();
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        persist: false,
        content: Text('Borrada: ${a.nombre}'),
        duration: const Duration(seconds: 6),
        action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.deshacerBorradoAsignatura(borrado)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final muestra = c.asignatura(_color);
    final nombre = _nombre.text.trim();

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.asignatura == null ? 'Nueva asignatura' : 'Editar asignatura',
                style: context.textos.titleLarge),
            const SizedBox(height: 16),
            // Vista previa de cómo queda en el horario.
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(color: muestra.fondo, borderRadius: BorderRadius.circular(Radios.tarjetaPequena)),
              child: Text(
                nombre.isEmpty ? 'Asignatura' : nombre,
                style: context.textos.titleMedium!.copyWith(color: muestra.texto),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _nombre,
              autofocus: widget.asignatura == null && widget.nombreInicial == null,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 40,
              decoration: const InputDecoration(hintText: 'Nombre (p. ej. Matemáticas II)'),
            ),
            const SizedBox(height: 4),
            Text('Color', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
            const SizedBox(height: 10),
            SelectorColorAsignatura(elegido: _color, alElegir: (id) => setState(() => _color = id)),
            const SizedBox(height: 20),
            Row(
              children: [
                if (widget.asignatura != null)
                  TextButton.icon(
                    onPressed: _borrar,
                    style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                    icon: const Icon(Symbols.delete_rounded),
                    label: const Text('Borrar'),
                  ),
                const Spacer(),
                FilledButton(onPressed: nombre.isEmpty ? null : _guardar, child: const Text('Guardar')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Las 22 opciones de color de asignatura (10 tonales + 12 acentos).
class SelectorColorAsignatura extends StatelessWidget {
  const SelectorColorAsignatura({super.key, required this.elegido, required this.alElegir});

  final String elegido;
  final ValueChanged<String> alElegir;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final o in Paletas.coloresAsignatura)
          Semantics(
            label: 'Color ${o.nombre}',
            selected: o.id == elegido,
            button: true,
            excludeSemantics: true,
            child: InkResponse(
              onTap: () => alElegir(o.id),
              radius: 26,
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.asignatura(o.id).fondo,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: o.id == elegido ? c.texto : c.textoSecundario.withValues(alpha: 0.25),
                    width: o.id == elegido ? 2.5 : 1,
                  ),
                ),
                child: o.id == elegido
                    ? Icon(Symbols.check_rounded, size: 20, color: c.asignatura(o.id).texto)
                    : null,
              ),
            ),
          ),
      ],
    );
  }
}

/// Resultado de elegir asignatura: `null` si se cancela; si no, el id (o null = "sin asignatura").
typedef EleccionAsignatura = ({String? id});

/// Lista para elegir una asignatura (con opción de crear una nueva).
Future<EleccionAsignatura?> elegirAsignatura(
  BuildContext context,
  WidgetRef ref, {
  String? actual,
  bool permitirNinguna = false,
  String titulo = 'Asignatura',
}) {
  return showModalBottomSheet<EleccionAsignatura>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (context) => Consumer(builder: (context, ref, _) {
      final asignaturas = ref.watch(asignaturasProvider).value ?? const <Asignatura>[];
      final c = context.colores;
      return ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Text(titulo, style: context.textos.titleLarge),
          ),
          for (final a in asignaturas)
            ListTile(
              leading: PuntoAsignatura(a.colorId, tamano: 16),
              title: Text(a.nombre),
              contentPadding: const EdgeInsets.only(left: 16, right: 4),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (a.id == actual) Icon(Symbols.check_rounded, color: c.acentoTexto),
                  IconButton(
                    tooltip: 'Editar ${a.nombre}',
                    onPressed: () => mostrarEditorAsignatura(context, ref, asignatura: a),
                    icon: Icon(Symbols.edit_rounded, size: 20, color: c.textoSecundario),
                  ),
                ],
              ),
              onTap: () => Navigator.pop(context, (id: a.id)),
            ),
          if (permitirNinguna)
            ListTile(
              leading: Icon(Symbols.block_rounded, color: c.textoSecundario),
              title: const Text('Sin asignatura'),
              trailing: actual == null ? Icon(Symbols.check_rounded, color: c.acentoTexto) : null,
              onTap: () => Navigator.pop(context, (id: null)),
            ),
          ListTile(
            leading: Icon(Symbols.add_circle_rounded, color: c.acentoTexto),
            title: Text('Nueva asignatura', style: TextStyle(color: c.acentoTexto)),
            onTap: () async {
              final id = await mostrarEditorAsignatura(context, ref);
              if (id != null && context.mounted) Navigator.pop(context, (id: id));
            },
          ),
        ],
      );
    }),
  );
}
