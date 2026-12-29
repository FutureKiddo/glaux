import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../comunes/pasos.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import '../pomodoro/pomodoro_page.dart';
import 'editor_tarea.dart';
import 'examenes_provider.dart';
import 'modelos.dart';
import 'pegar_recordatorios_page.dart';
import '../../escritorio/menu_tarea.dart' show mostrarMenuTarea;
import '../../escritorio/pc.dart' show clicDerechoPc;

/// Lista de tareas pendientes agrupadas por cuándo tocan.
class VistaTareas extends ConsumerStatefulWidget {
  const VistaTareas({super.key});

  @override
  ConsumerState<VistaTareas> createState() => _VistaTareasState();
}

class _VistaTareasState extends ConsumerState<VistaTareas> {
  bool _verHechas = false;

  @override
  Widget build(BuildContext context) {
    final tareas = ref.watch(tareasProvider);
    final horario = ref.watch(horarioProvider);
    final hoy = soloFecha(ref.watch(ahoraProvider));
    final c = context.colores;

    final pendientes = tareas.where((t) => !t.hecha).toList();
    final hechas = tareas.where((t) => t.hecha).toList()
      ..sort((a, b) => (b.fecha ?? hoy).compareTo(a.fecha ?? hoy));

    int? dias(Tarea t) => t.fecha == null ? null : diasEntre(hoy, t.fecha!);
    final grupos = <(String, List<Tarea>)>[
      ('Atrasadas', pendientes.where((t) => (dias(t) ?? 0) < 0).toList()),
      ('Hoy', pendientes.where((t) => dias(t) == 0).toList()),
      ('Mañana', pendientes.where((t) => dias(t) == 1).toList()),
      ('Esta semana', pendientes.where((t) => (dias(t) ?? -1) >= 2 && dias(t)! <= 7).toList()),
      ('Más adelante', pendientes.where((t) => (dias(t) ?? -1) > 7).toList()),
      ('Sin fecha', pendientes.where((t) => t.fecha == null).toList()),
    ];

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
          children: [
            _BotonPegar(alTocar: () => abrirPegarRecordatorios(context, ref)),
            const SizedBox(height: 20),
            if (pendientes.isEmpty)
              Tarjeta(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Symbols.task_alt_rounded, size: 32, color: c.acentoTexto),
                    const SizedBox(height: 10),
                    Text('Nada pendiente', style: context.textos.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      'Pega los recordatorios de clase o añade un examen con el botón +.',
                      style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                    ),
                  ],
                ),
              ),
            for (final (titulo, lista) in grupos)
              if (lista.isNotEmpty) ...[
                TituloSeccion(titulo, extra: '${lista.length}'),
                Tarjeta(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [for (final t in lista) FilaTarea(tarea: t, horario: horario, hoy: hoy)],
                  ),
                ),
                const SizedBox(height: 18),
              ],
            if (hechas.isNotEmpty) ...[
              Center(
                child: TextButton.icon(
                  onPressed: () => setState(() => _verHechas = !_verHechas),
                  icon: Icon(_verHechas ? Symbols.expand_less_rounded : Symbols.expand_more_rounded),
                  label: Text(_verHechas ? 'Ocultar hechas' : 'Ver hechas (${hechas.length})'),
                ),
              ),
              if (_verHechas)
                Tarjeta(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [for (final t in hechas.take(30)) FilaTarea(tarea: t, horario: horario, hoy: hoy)],
                  ),
                ),
            ],
          ],
        ),
        Positioned(
          right: 20,
          bottom: 16,
          child: FloatingActionButton(
            heroTag: null, // sin animación compartida (hay varios botones +)
            tooltip: 'Nueva tarea',
            onPressed: () => mostrarEditorTarea(context),
            backgroundColor: c.acento,
            foregroundColor: c.sobreAcento,
            child: const Icon(Symbols.add_rounded),
          ),
        ),
      ],
    );
  }
}

class _BotonPegar extends StatelessWidget {
  const _BotonPegar({required this.alTocar});

  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final par = context.colores.tarjetaExamenes;
    return Tarjeta(
      color: par.fondo,
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.all(16),
      onTap: alTocar,
      child: Row(
        children: [
          Icon(Symbols.content_paste_go_rounded, color: par.texto, size: 28),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pegar recordatorios', style: context.textos.titleMedium!.copyWith(color: par.texto)),
                Text(
                  'Copia el mensaje del grupo de clase y conviértelo en tareas',
                  style: context.textos.bodySmall!.copyWith(color: par.texto),
                ),
              ],
            ),
          ),
          Icon(Symbols.chevron_right_rounded, color: par.texto),
        ],
      ),
    );
  }
}

/// Una tarea en la lista: marcar como hecha, deslizar para borrar, ▶ para estudiar.
class FilaTarea extends ConsumerWidget {
  const FilaTarea({super.key, required this.tarea, required this.horario, required this.hoy});

  final Tarea tarea;
  final Horario horario;
  final DateTime hoy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final t = tarea;
    final asignatura = t.asignaturaId == null
        ? null
        : horario.asignaturas.where((a) => a.id == t.asignaturaId).firstOrNull;
    final repo = ref.read(repositorioProvider);
    final pronto = t.fecha != null && !t.hecha && diasEntre(hoy, t.fecha!) <= 1;
    final partes = [
      t.tipo.nombre,
      ?asignatura?.nombre,
      if (t.fecha != null) fechaRelativa(t.fecha!, hoy),
      if (t.pasos.isNotEmpty) '${t.pasos.hechos}/${t.pasos.length} pasos',
    ];

    return Dismissible(
      key: ValueKey(t.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: Theme.of(context).colorScheme.error.withValues(alpha: 0.15),
        child: Icon(Symbols.delete_rounded, color: Theme.of(context).colorScheme.error),
      ),
      onDismissed: (_) {
        repo.borrarTarea(t.id);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            persist: false,
            content: Text('Borrada: ${t.titulo}'),
            action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.borrarTarea(t.id, borrar: false)),
          ));
      },
      child: InkWell(
        onTap: () => mostrarEditorTarea(context, tarea: t),
        // En el ordenador, el clic derecho: hecha, Pomodoro, otra fecha, editar, borrar.
        onSecondaryTapUp: clicDerechoPc((p) => mostrarMenuTarea(context, ref, t, p)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(4, 6, 8, 6),
          child: Row(
            children: [
              IconButton(
                tooltip: t.hecha ? 'Marcar como pendiente' : 'Marcar como hecha',
                onPressed: () => repo.marcarHecha(t.id, !t.hecha),
                icon: Icon(
                  t.hecha ? Symbols.check_circle_rounded : Symbols.radio_button_unchecked_rounded,
                  fill: t.hecha ? 1 : 0,
                  color: t.hecha ? c.acentoTexto : c.textoSecundario,
                  size: 26,
                ),
              ),
              Container(
                width: 4,
                height: 34,
                decoration: BoxDecoration(
                  color: asignatura == null
                      ? c.textoSecundario.withValues(alpha: 0.3)
                      : c.asignatura(asignatura.colorId).marca,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.titulo,
                      style: context.textos.bodyLarge!.copyWith(
                        fontWeight: FontWeight.w700,
                        decoration: t.hecha ? TextDecoration.lineThrough : null,
                        color: t.hecha ? c.textoSecundario : c.texto,
                      ),
                    ),
                    Row(
                      children: [
                        Icon(t.tipo.icono, size: 14, color: pronto ? c.acentoTexto : c.textoSecundario),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            partes.join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textos.bodySmall!.copyWith(
                              color: pronto ? c.acentoTexto : c.textoSecundario,
                              fontWeight: pronto ? FontWeight.w700 : null,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (t.detalle != null)
                      Text(
                        t.detalle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                      ),
                  ],
                ),
              ),
              if (t.tipo.conPomodoro && !t.hecha)
                IconButton(
                  tooltip: 'Estudiar con Pomodoro',
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => PomodoroPage(asignatura: asignatura, tarea: t)),
                  ),
                  icon: Icon(Symbols.play_circle_rounded, fill: 1, color: c.acentoTexto, size: 30),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
