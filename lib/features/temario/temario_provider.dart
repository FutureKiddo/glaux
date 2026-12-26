import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/repositorio.dart';
import '../avisos/planificador.dart';
import 'modelos.dart';

final _temasStream = StreamProvider<List<Tema>>((ref) => ref.watch(repositorioProvider).verTemas());

/// Todos los temas de todas las asignaturas (en su orden).
final temasProvider = Provider<List<Tema>>((ref) => ref.watch(_temasStream).value ?? const []);

/// Los temas que toca repasar hoy (o que se quedaron atrasados), los más antiguos primero.
final repasosDeHoyProvider = Provider<List<Tema>>((ref) {
  final hoy = ref.watch(hoyProvider);
  return ref.watch(temasProvider).where((t) => t.tocaRepasar(hoy)).toList()
    ..sort((a, b) => a.proximoRepaso!.compareTo(b.proximoRepaso!));
});
