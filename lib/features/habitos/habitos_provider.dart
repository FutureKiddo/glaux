import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/repositorio.dart';
import 'modelos.dart';

final _habitosStreamProvider = StreamProvider<List<Habito>>((ref) => ref.watch(repositorioProvider).verHabitos());

final _registrosStreamProvider =
    StreamProvider<Map<String, Set<DateTime>>>((ref) => ref.watch(repositorioProvider).verRegistrosHabito());

/// Hábitos guardados, cada uno con los días en que se hizo.
final habitosProvider = Provider<List<Habito>>((ref) {
  final habitos = ref.watch(_habitosStreamProvider).value ?? const <Habito>[];
  final registros = ref.watch(_registrosStreamProvider).value ?? const <String, Set<DateTime>>{};
  return [for (final h in habitos) h.copyWith(hechos: registros[h.id] ?? const {})];
});

/// Los hábitos viven ahora en Kosmia (lo decidió el usuario el 25-12-2026): Glaux los sigue guardando
/// (no se borra nada, y se pueden llevar a Kosmia desde Hoy o Ajustes › Exportar e importar), pero ya
/// no los enseña, no avisa de ellos ni los pone en los widgets. Para que vuelvan: `true`.
const habitosEnGlaux = false;

/// Los hábitos que se ven en Glaux (en Hoy, Tu día, el horario, los avisos, los widgets...):
/// ninguno mientras vivan en Kosmia. Lo que exporta o comparte datos usa [habitosProvider].
final habitosVisiblesProvider = Provider<List<Habito>>(
  (ref) => habitosEnGlaux ? ref.watch(habitosProvider) : const <Habito>[],
);
