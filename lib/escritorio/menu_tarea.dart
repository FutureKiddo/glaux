// El clic derecho en una tarea (en el ordenador): hecha, Pomodoro, otra fecha, editar, borrar.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/reloj.dart';
import '../datos/repositorio.dart';
import '../features/examenes/editor_tarea.dart';
import '../features/examenes/modelos.dart';
import '../features/horario/horario_provider.dart';
import '../features/pomodoro/pomodoro_page.dart';
import 'pc.dart';

/// Abre el Pomodoro para estudiar [tarea] (con su asignatura, si tiene).
void estudiarTarea(BuildContext context, WidgetRef ref, Tarea tarea) {
  final horario = ref.read(horarioProvider);
  final asignatura = tarea.asignaturaId == null
      ? null
      : horario.asignaturas.where((a) => a.id == tarea.asignaturaId).firstOrNull;
  Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PomodoroPage(asignatura: asignatura, tarea: tarea)));
}

/// Marca [tarea] (o la desmarca), con «Deshacer».
Future<void> marcarTareaPc(BuildContext context, WidgetRef ref, Tarea tarea) async {
  final repo = ref.read(repositorioProvider);
  final mensajero = ScaffoldMessenger.of(context);
  final hecha = !tarea.hecha;
  await repo.marcarHecha(tarea.id, hecha);
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(hecha ? 'Hecha: ${tarea.titulo}' : 'Pendiente otra vez: ${tarea.titulo}'),
        persist: false,
        action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.marcarHecha(tarea.id, !hecha)),
      ),
    );
}

/// Borra [tarea], con «Deshacer».
Future<void> borrarTareaPc(BuildContext context, WidgetRef ref, Tarea tarea) async {
  final repo = ref.read(repositorioProvider);
  final mensajero = ScaffoldMessenger.of(context);
  await repo.borrarTarea(tarea.id);
  mensajero
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text('Borrada: ${tarea.titulo}'),
        persist: false,
        action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.borrarTarea(tarea.id, borrar: false)),
      ),
    );
}

/// Le pone otro día a [tarea] (o [dia] directamente, al soltarla en la semana).
Future<void> cambiarFechaTarea(BuildContext context, WidgetRef ref, Tarea tarea, {DateTime? dia}) async {
  final repo = ref.read(repositorioProvider);
  final hoy = ref.read(ahoraProvider);
  final f = dia ??
      await showDatePicker(
        context: context,
        initialDate: tarea.fecha ?? hoy,
        firstDate: DateTime(hoy.year - 1),
        lastDate: DateTime(hoy.year + 2),
      );
  if (f == null) return;
  await repo.guardarTarea(tarea.copyWith(fecha: () => DateTime(f.year, f.month, f.day)));
}

/// El menú del clic derecho de una tarea, en [posicion].
Future<void> mostrarMenuTarea(BuildContext context, WidgetRef ref, Tarea tarea, Offset posicion) => mostrarMenuPc(context, posicion, [
  OpcionPc(tarea.hecha ? 'Marcar como pendiente' : 'Marcar como hecha', () => marcarTareaPc(context, ref, tarea)),
  if (tarea.tipo.conPomodoro && !tarea.hecha) OpcionPc('Estudiar con Pomodoro', () => estudiarTarea(context, ref, tarea)),
  OpcionPc(tarea.fecha == null ? 'Ponerle fecha' : 'Cambiar la fecha', () => cambiarFechaTarea(context, ref, tarea)),
  OpcionPc('Editar', () => mostrarEditorTarea(context, tarea: tarea)),
  OpcionPc('Borrar', () => borrarTareaPc(context, ref, tarea), peligro: true, separarAntes: true),
]);
