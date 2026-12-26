import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferencias.dart';
import '../../datos/repositorio.dart';
import 'modelos.dart';

final _notasStreamProvider = StreamProvider<List<Nota>>((ref) => ref.watch(repositorioProvider).verNotas());

/// Todas las notas guardadas.
final notasProvider = Provider<List<Nota>>((ref) => ref.watch(_notasStreamProvider).value ?? const []);

/// Media que quieres conseguir (null si aún no la has puesto).
class ObjetivoNotifier extends Notifier<double?> {
  static const _clave = 'notas.objetivo';

  @override
  double? build() => ref.watch(preferenciasProvider).getDouble(_clave);

  void fijar(double? objetivo) {
    state = objetivo;
    final p = ref.read(preferenciasProvider);
    objetivo == null ? p.remove(_clave) : p.setDouble(_clave, objetivo);
  }
}

final mediaObjetivoProvider = NotifierProvider<ObjetivoNotifier, double?>(ObjetivoNotifier.new);

/// Cómo vas en todo el curso (cada asignatura = media de sus evaluaciones).
final resumenCursoProvider = Provider<ResumenNotas>(
  (ref) => resumirCurso(ref.watch(notasProvider), objetivo: ref.watch(mediaObjetivoProvider)),
);

/// Cómo vas en una evaluación (1, 2 o 3).
final resumenEvaluacionProvider = Provider.family<ResumenNotas, int>(
  (ref, evaluacion) => resumirEvaluacion(
    ref.watch(notasProvider).where((n) => n.evaluacion == evaluacion),
    objetivo: ref.watch(mediaObjetivoProvider),
  ),
);
