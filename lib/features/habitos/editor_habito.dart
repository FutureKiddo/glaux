import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import 'iconos_habito.dart';
import 'modelos.dart';
import '../../comunes/selector_hora.dart';

const _letras = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

/// "Todos los días", "Entre semana", "Fin de semana" o "L, X, V".
String diasTexto(Set<int> dias) {
  if (dias.length == 7) return 'Todos los días';
  if (dias.length == 5 && dias.containsAll({1, 2, 3, 4, 5})) return 'Entre semana';
  if (dias.length == 2 && dias.containsAll({6, 7})) return 'Fin de semana';
  return (dias.toList()..sort()).map((d) => _letras[d - 1]).join(', ');
}

/// Ideas para empezar (nombre, icono, días, hora).
const sugerenciasHabito = [
  ('Beber agua', 'agua', {1, 2, 3, 4, 5, 6, 7}, null),
  ('Repasar apuntes', 'estudiar', {1, 2, 3, 4, 5}, 18 * 60),
  ('Leer 20 minutos', 'leer', {1, 2, 3, 4, 5, 6, 7}, 22 * 60),
  ('Hacer deporte', 'deporte', {1, 3, 5}, 18 * 60 + 30),
  ('Dejar el móvil antes de dormir', 'desconectar', {1, 2, 3, 4, 5, 6, 7}, 23 * 60),
];

/// Crea o edita un hábito.
Future<void> mostrarEditorHabito(BuildContext context, {Habito? habito, Habito? plantilla}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _EditorHabito(habito: habito, plantilla: plantilla),
  );
}

class _EditorHabito extends ConsumerStatefulWidget {
  const _EditorHabito({this.habito, this.plantilla});

  final Habito? habito;
  final Habito? plantilla;

  @override
  ConsumerState<_EditorHabito> createState() => _EditorHabitoState();
}

class _EditorHabitoState extends ConsumerState<_EditorHabito> {
  late final Habito? _base = widget.habito ?? widget.plantilla;
  late final _nombre = TextEditingController(text: _base?.nombre ?? '');
  late String _icono = _base?.icono ?? 'estudiar';
  late Set<int> _dias = (_base?.dias.isNotEmpty ?? false) ? {..._base!.dias} : {1, 2, 3, 4, 5, 6, 7};
  late int? _hora = _base?.hora;
  late bool _aviso = _base?.aviso ?? true;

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

  Future<void> _elegirHora() async {
    final m = await elegirHora(context, inicial: _hora ?? 18 * 60, titulo: '¿A qué hora?');
    if (m != null) setState(() => _hora = m);
  }

  Future<void> _guardar() async {
    final nuevo = widget.habito == null;
    await ref.read(repositorioProvider).guardarHabito(
          Habito(
            id: widget.habito?.id ?? nuevoId(),
            nombre: _nombre.text,
            icono: _icono,
            dias: _dias,
            hora: _hora,
            aviso: _aviso,
          ),
          nuevo: nuevo,
        );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _borrar() async {
    await ref.read(repositorioProvider).borrarHabito(widget.habito!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final listo = _nombre.text.trim().isNotEmpty && _dias.isNotEmpty;

    Widget atajo(String texto, Set<int> dias) => ChoiceChip(
          label: Text(texto),
          selected: _dias.length == dias.length && _dias.containsAll(dias),
          showCheckmark: false,
          shape: const StadiumBorder(),
          selectedColor: c.acento,
          labelStyle: context.textos.labelMedium!.copyWith(
            color: _dias.length == dias.length && _dias.containsAll(dias) ? c.sobreAcento : c.texto,
          ),
          onSelected: (_) => setState(() => _dias = {...dias}),
        );

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.habito == null ? 'Nuevo hábito' : 'Editar hábito', style: context.textos.titleLarge),
            const SizedBox(height: 14),
            TextField(
              controller: _nombre,
              autofocus: widget.habito == null && widget.plantilla == null,
              textCapitalization: TextCapitalization.sentences,
              maxLength: 40,
              decoration: InputDecoration(
                hintText: 'Qué quieres hacer (p. ej. Leer 20 minutos)',
                prefixIcon: Icon(iconoHabito(_icono)),
              ),
            ),
            Text('Icono', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final e in iconosHabito.entries)
                  Semantics(
                    label: 'Icono ${e.key}',
                    selected: e.key == _icono,
                    button: true,
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: () => setState(() => _icono = e.key),
                      radius: 26,
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: e.key == _icono ? c.acento : c.superficie2,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(e.value, color: e.key == _icono ? c.sobreAcento : c.texto, size: 22),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Qué días', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<int>(
                multiSelectionEnabled: true,
                emptySelectionAllowed: true,
                showSelectedIcon: false,
                segments: [for (var d = 1; d <= 7; d++) ButtonSegment(value: d, label: Text(_letras[d - 1]))],
                selected: _dias,
                onSelectionChanged: (s) => setState(() => _dias = s),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              children: [
                atajo('Todos los días', {1, 2, 3, 4, 5, 6, 7}),
                atajo('Entre semana', {1, 2, 3, 4, 5}),
                atajo('Fin de semana', {6, 7}),
              ],
            ),
            const SizedBox(height: 14),
            // Hora opcional (si la tiene, sale en el horario del día).
            Row(
              children: [
                Icon(Symbols.schedule_rounded, color: c.textoSecundario),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _hora == null ? 'Sin hora fija' : 'A las ${hora(_hora!)}',
                    style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                if (_hora != null)
                  TextButton(onPressed: () => setState(() => _hora = null), child: const Text('Quitar')),
                TextButton(onPressed: _elegirHora, child: Text(_hora == null ? 'Poner hora' : 'Cambiar')),
              ],
            ),
            if (_hora != null)
              Row(
                children: [
                  Icon(Symbols.notifications_rounded, color: c.textoSecundario),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text('Avisarme a esa hora', style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  Switch(value: _aviso, onChanged: (v) => setState(() => _aviso = v)),
                ],
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (widget.habito != null)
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
