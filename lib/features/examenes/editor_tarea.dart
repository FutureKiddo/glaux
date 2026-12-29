import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import '../horario/selectores.dart';
import 'modelos.dart';
import '../../comunes/editor_pasos.dart';
import '../../comunes/pasos.dart';

/// Próximo día (desde mañana) en que hay clase de esa asignatura.
DateTime? proximaClaseDe(Horario horario, String asignaturaId, DateTime hoy) {
  for (var i = 1; i <= 21; i++) {
    final d = DateTime(hoy.year, hoy.month, hoy.day + i);
    if (horario.clasesDelDia(d).any((c) => c.asignaturaId == asignaturaId)) return d;
  }
  return null;
}

/// Crea o edita una tarea (examen, entrega, deberes, estudiar o recordatorio).
Future<void> mostrarEditorTarea(
  BuildContext context, {
  Tarea? tarea,
  TipoTarea tipoInicial = TipoTarea.tarea,
  DateTime? fechaInicial,
  String? tituloInicial,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _EditorTarea(tarea: tarea, tipoInicial: tipoInicial, fechaInicial: fechaInicial, tituloInicial: tituloInicial),
  );
}

class _EditorTarea extends ConsumerStatefulWidget {
  const _EditorTarea({this.tarea, required this.tipoInicial, this.fechaInicial, this.tituloInicial});

  final Tarea? tarea;
  final TipoTarea tipoInicial;
  final DateTime? fechaInicial;

  /// Lo que ya pone (p. ej. lo escrito en el buscador del ordenador, Ctrl+K).
  final String? tituloInicial;

  @override
  ConsumerState<_EditorTarea> createState() => _EditorTareaState();
}

class _EditorTareaState extends ConsumerState<_EditorTarea> {
  late TipoTarea _tipo = widget.tarea?.tipo ?? widget.tipoInicial;
  late final _titulo = TextEditingController(text: widget.tarea?.titulo ?? widget.tituloInicial ?? '');
  late final _detalle = TextEditingController(text: widget.tarea?.detalle ?? '');
  late String? _asignaturaId = widget.tarea?.asignaturaId;
  late DateTime? _fecha = widget.tarea?.fecha ?? widget.fechaInicial;
  late List<Paso> _pasos = [...?widget.tarea?.pasos];

  @override
  void initState() {
    super.initState();
    _titulo.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _titulo.dispose();
    _detalle.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final t = Tarea(
      id: widget.tarea?.id ?? nuevoId(),
      tipo: _tipo,
      titulo: _titulo.text,
      asignaturaId: _asignaturaId,
      detalle: _detalle.text,
      fecha: _fecha,
      hecha: widget.tarea?.hecha ?? false,
      origen: widget.tarea?.origen ?? 'manual',
      pasos: _pasos,
    );
    await ref.read(repositorioProvider).guardarTarea(t);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _borrar() async {
    await ref.read(repositorioProvider).borrarTarea(widget.tarea!.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final horario = ref.watch(horarioProvider);
    final hoy = soloFecha(DateTime.now());
    final asignatura = _asignaturaId == null ? null : horario.asignatura(_asignaturaId!);
    final proxima = _asignaturaId == null ? null : proximaClaseDe(horario, _asignaturaId!, hoy);
    final manana = DateTime(hoy.year, hoy.month, hoy.day + 1);

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.tarea == null ? 'Nueva' : 'Editar', style: context.textos.titleLarge),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in TipoTarea.values)
                  ChoiceChip(
                    avatar: Icon(t.icono, size: 18, color: t == _tipo ? c.sobreAcento : c.textoSecundario),
                    label: Text(t.nombre),
                    selected: t == _tipo,
                    showCheckmark: false,
                    shape: const StadiumBorder(),
                    selectedColor: c.acento,
                    labelStyle: context.textos.labelLarge!.copyWith(color: t == _tipo ? c.sobreAcento : c.texto),
                    onSelected: (_) => setState(() => _tipo = t),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titulo,
              autofocus: widget.tarea == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                hintText: switch (_tipo) {
                  TipoTarea.examen => 'Examen de… (p. ej. Tema 4)',
                  TipoTarea.entrega => 'Qué hay que entregar',
                  TipoTarea.tarea => 'Deberes (p. ej. ejercicios 4 y 5)',
                  TipoTarea.estudio => 'Qué estudiar',
                  TipoTarea.otro => 'Recordatorio (p. ej. traer dinero)',
                },
              ),
            ),
            const SizedBox(height: 12),
            // Asignatura
            Tarjeta(
              color: c.superficie2,
              radio: Radios.boton,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              onTap: () async {
                final e = await elegirAsignatura(context, ref, actual: _asignaturaId, permitirNinguna: true);
                if (e != null) setState(() => _asignaturaId = e.id);
              },
              child: Row(
                children: [
                  if (asignatura != null)
                    PuntoAsignatura(asignatura.colorId, tamano: 14)
                  else
                    Icon(Symbols.school_rounded, size: 20, color: c.textoSecundario),
                  const SizedBox(width: 12),
                  Expanded(child: Text(asignatura?.nombre ?? 'Sin asignatura')),
                  Icon(Symbols.expand_more_rounded, color: c.textoSecundario),
                ],
              ),
            ),
            const SizedBox(height: 12),
            // Fecha (con atajos)
            Text('Para cuándo', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _ChipFecha(texto: 'Mañana', elegido: _fecha == manana, alTocar: () => setState(() => _fecha = manana)),
                if (proxima != null && proxima != manana)
                  _ChipFecha(
                    texto: 'Próxima clase · ${fechaRelativa(proxima, hoy)}',
                    elegido: _fecha == proxima,
                    alTocar: () => setState(() => _fecha = proxima),
                  ),
                _ChipFecha(
                  texto: _fecha == null || _fecha == manana || _fecha == proxima
                      ? 'Otro día…'
                      : capitalizar(fechaRelativa(_fecha!, hoy)),
                  icono: Symbols.event_rounded,
                  elegido: _fecha != null && _fecha != manana && _fecha != proxima,
                  alTocar: () async {
                    final f = await showDatePicker(
                      context: context,
                      initialDate: _fecha ?? manana,
                      firstDate: DateTime(hoy.year - 1),
                      lastDate: DateTime(hoy.year + 2),
                    );
                    if (f != null) setState(() => _fecha = f);
                  },
                ),
                _ChipFecha(texto: 'Sin fecha', elegido: _fecha == null, alTocar: () => setState(() => _fecha = null)),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _detalle,
              textCapitalization: TextCapitalization.sentences,
              minLines: 1,
              maxLines: 4,
              decoration: const InputDecoration(hintText: 'Notas (opcional)', prefixIcon: Icon(Symbols.notes_rounded)),
            ),
            const SizedBox(height: 14),
            Text(
              _pasos.isEmpty ? 'Pasos (opcional)' : 'Pasos · ${_pasos.hechos} de ${_pasos.length}',
              style: context.textos.labelLarge!.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 4),
            EditorPasos(
              pasos: _pasos,
              alCambiar: (p) => setState(() => _pasos = p),
              pista: _pasos.isEmpty ? 'Divídela en pasos (p. ej. Buscar información)' : 'Añadir otro paso',
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (widget.tarea != null)
                  TextButton.icon(
                    onPressed: _borrar,
                    style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                    icon: const Icon(Symbols.delete_rounded),
                    label: const Text('Borrar'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: _titulo.text.trim().isEmpty ? null : _guardar,
                  child: const Text('Guardar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ChipFecha extends StatelessWidget {
  const _ChipFecha({required this.texto, required this.elegido, required this.alTocar, this.icono});

  final String texto;
  final bool elegido;
  final VoidCallback alTocar;
  final IconData? icono;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return ChoiceChip(
      avatar: icono == null ? null : Icon(icono, size: 18, color: elegido ? c.sobreAcento : c.textoSecundario),
      label: Text(texto),
      selected: elegido,
      showCheckmark: false,
      shape: const StadiumBorder(),
      selectedColor: c.acento,
      labelStyle: context.textos.labelLarge!.copyWith(color: elegido ? c.sobreAcento : c.texto),
      onSelected: (_) => alTocar(),
    );
  }
}
