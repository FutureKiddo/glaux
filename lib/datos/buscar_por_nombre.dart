// Buscar un hábito o una asignatura por cómo lo dice otro programa (Cristal,
// el bloqueador, Jarvis...): "agua" encuentra "Beber agua", "fisica" encuentra
// "Física y Química". Sin importar mayúsculas ni tildes.
import '../core/formato.dart';
import '../features/habitos/modelos.dart';
import '../features/horario/modelos.dart';

String _limpio(String s) => sinTildes(s.toLowerCase()).replaceAll(RegExp(r'\s+'), ' ').trim();

/// El hábito con ese icono o, si no hay, el primero cuyo nombre contenga [buscar].
/// Si encajan varios (Estudiar, Estudiar el martes...), el que toca ese [dia].
Habito? buscarHabito(List<Habito> habitos, {String? icono, String? buscar, DateTime? dia}) {
  final i = (icono ?? '').trim();
  final b = _limpio(buscar ?? '');
  Habito? elegir(Iterable<Habito> encajan) =>
      (dia == null ? null : encajan.where((h) => h.tocaEl(dia)).firstOrNull) ?? encajan.firstOrNull;
  return elegir(habitos.where((h) => i.isNotEmpty && h.icono == i)) ??
      elegir(habitos.where((h) => b.isNotEmpty && _limpio(h.nombre).contains(b)));
}

/// La asignatura que mejor encaja con [texto]: el nombre igual, luego que
/// empiece así, luego que lo contenga (o que el texto contenga el nombre).
Asignatura? buscarAsignatura(List<Asignatura> asignaturas, String? texto) {
  final t = _limpio(texto ?? '');
  if (t.isEmpty) return null;
  final conNombre = [for (final a in asignaturas) (a, _limpio(a.nombre))];
  return conNombre.where((x) => x.$2 == t).firstOrNull?.$1 ??
      conNombre.where((x) => x.$2.startsWith(t)).firstOrNull?.$1 ??
      conNombre.where((x) => x.$2.contains(t) || (x.$2.length >= 3 && t.contains(x.$2))).firstOrNull?.$1;
}
