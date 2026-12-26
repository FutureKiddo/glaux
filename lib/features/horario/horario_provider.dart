import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferencias.dart';
import '../../datos/base_datos.dart';
import '../../datos/repositorio.dart';
import 'jornada.dart';
import 'modelos.dart';

/// Asignaturas guardadas (se actualiza sola al cambiar la base de datos).
final asignaturasProvider =
    StreamProvider<List<Asignatura>>((ref) => ref.watch(repositorioProvider).verAsignaturas());

/// Clases tal como están guardadas (día + franja + asignatura).
final filasClasesProvider = StreamProvider<List<FilaClase>>((ref) => ref.watch(repositorioProvider).verClases());

/// Días sin clase: { fecha: motivo }.
final diasSinClaseProvider =
    StreamProvider<Map<DateTime, String?>>((ref) => ref.watch(repositorioProvider).verDiasSinClase());

/// Cómo es un día de clase (entrada, duración, recreos). Se guarda en los ajustes.
class JornadaNotifier extends Notifier<Jornada> {
  static const _clave = 'horario.jornada';

  @override
  Jornada build() {
    final texto = ref.watch(preferenciasProvider).getString(_clave);
    if (texto == null) return const Jornada();
    try {
      return Jornada.fromJson(texto);
    } on Object {
      return const Jornada();
    }
  }

  void cambiar(Jornada nueva) {
    state = nueva;
    ref.read(preferenciasProvider).setString(_clave, nueva.toJson());
  }
}

final jornadaProvider = NotifierProvider<JornadaNotifier, Jornada>(JornadaNotifier.new);

/// El horario completo, ya con las horas de cada clase calculadas.
final horarioProvider = Provider<Horario>((ref) {
  final asignaturas = ref.watch(asignaturasProvider).value ?? const <Asignatura>[];
  final filas = ref.watch(filasClasesProvider).value ?? const <FilaClase>[];
  final dias = ref.watch(diasSinClaseProvider).value ?? const <DateTime, String?>{};
  final jornada = ref.watch(jornadaProvider);
  return construirHorario(asignaturas: asignaturas, filas: filas, jornada: jornada, diasSinClase: dias.keys.toSet());
});

/// Junta las asignaturas, las clases guardadas y la jornada en un [Horario].
Horario construirHorario({
  required List<Asignatura> asignaturas,
  required List<FilaClase> filas,
  required Jornada jornada,
  Set<DateTime> diasSinClase = const {},
}) {
  // Las horas de las clases dependen del día (puede tener horario especial).
  final franjasDe = {for (var d = 1; d <= 7; d++) d: jornada.horasDe(d).clases};
  final ids = {for (final a in asignaturas) a.id};
  List<Recreo> recreosDe(HorasDia h) => [
        for (final r in h.franjas())
          if (r.esRecreo) Recreo(r.inicio, r.fin),
      ];
  return Horario(
    asignaturas: asignaturas,
    clases: [
      for (final f in filas)
        if (f.franja < franjasDe[f.diaSemana]!.length &&
            ids.contains(f.asignaturaId) &&
            jornada.diasLectivos.contains(f.diaSemana))
          ClaseHorario(
            id: f.id,
            asignaturaId: f.asignaturaId,
            diaSemana: f.diaSemana,
            franja: f.franja,
            inicio: franjasDe[f.diaSemana]![f.franja].inicio,
            fin: franjasDe[f.diaSemana]![f.franja].fin,
            aula: f.aula,
          ),
    ],
    recreos: recreosDe(jornada.normal),
    recreosEspeciales: {for (final e in jornada.especiales.entries) e.key: recreosDe(e.value)},
    diasSinClase: diasSinClase,
    jornada: jornada,
  );
}
