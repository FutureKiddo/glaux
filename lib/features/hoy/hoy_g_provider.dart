// Lo que necesitan las pantallas nuevas de Glaux 2 (Inicio, Tu día, Resumen, Hoy toca y Foco).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../avisos/planificador.dart' show hoyProvider;
import '../examenes/examenes_provider.dart';
import '../habitos/habitos_provider.dart';
import '../horario/actividades.dart';
import '../horario/horario_provider.dart';
import '../planificador/planificador_provider.dart';
import '../pomodoro/pomodoro_provider.dart';
import '../progreso/bienestar.dart' show minutosPorDia, todasSesionesProvider;
import '../progreso/modelos.dart' show rachaDias;
import '../temario/temario_provider.dart';
import 'linea_dia.dart';
import 'que_toca.dart';

/// Lo que más conviene estudiar hoy (null si no hay nada que lo pida).
final queTocaProvider = Provider<QueToca?>((ref) => calcularQueToca(
  ahora: ref.watch(ahoraProvider),
  horario: ref.watch(horarioProvider),
  tareas: ref.watch(tareasProvider),
  temas: ref.watch(temasProvider),
  sesiones: ref.watch(todasSesionesProvider),
  minutosBloque: ref.watch(ajustesPomodoroProvider.select((a) => a.concentracion)),
));

/// La línea de un día (clases, bloques, extraescolares, hábitos y lo ya estudiado).
final lineaDelDiaProvider = Provider.family<LineaDelDia, DateTime>((ref, dia) => lineaDelDia(
  dia: dia,
  ahora: ref.watch(ahoraProvider),
  horario: ref.watch(horarioProvider),
  bloques: ref.watch(bloquesDelDiaProvider(soloFecha(dia))),
  actividades: ref.watch(actividadesProvider),
  habitos: ref.watch(habitosVisiblesProvider),
  sesiones: ref.watch(todasSesionesProvider),
));

/// El próximo bloque de estudio de hoy (sin hacer y que no ha acabado).
final siguienteBloqueProvider = Provider<EnLinea?>((ref) {
  final linea = ref.watch(lineaDelDiaProvider(ref.watch(hoyProvider)));
  final s = linea.siguiente;
  return s?.tipo == TipoEnLinea.bloque ? s : null;
});

/// Días seguidos estudiando.
final rachaEstudioProvider = Provider<int>(
  (ref) => rachaDias(minutosPorDia(ref.watch(todasSesionesProvider)).keys.toSet(), ref.watch(hoyProvider)),
);

/// Lo estudiado hoy, sesión a sesión (minutos), para la barra por partes.
final sesionesDeHoyProvider = Provider<List<int>>((ref) {
  final hoy = ref.watch(hoyProvider);
  return [
    for (final s in [...ref.watch(todasSesionesProvider)]..sort((a, b) => a.inicio.compareTo(b.inicio)))
      if (soloFecha(s.inicio) == hoy) s.minutos,
  ];
});
