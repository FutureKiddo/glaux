import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../theme/ajustes_tema.dart';
import '../examenes/examenes_provider.dart';
import '../examenes/modelos.dart';
import '../habitos/habitos_provider.dart';
import '../habitos/modelos.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import '../notas/modelos.dart';
import '../notas/notas_provider.dart';


enum ModoHoy { dia, noche }

/// Una clase con su asignatura ya buscada.
class ClaseDelDia {
  const ClaseDelDia(this.clase, this.asignatura);

  final ClaseHorario clase;
  final Asignatura asignatura;
}

/// Qué está pasando ahora mismo en el insti (modo día).
sealed class EstadoClases {
  const EstadoClases();
}

class EnClase extends EstadoClases {
  const EnClase(this.actual, this.progreso);

  final ClaseDelDia actual;

  /// De 0 (acaba de empezar) a 1 (está a punto de terminar).
  final double progreso;
}

class EnRecreo extends EstadoClases {
  const EnRecreo(this.recreo);

  final Recreo recreo;
}

class AntesDeClase extends EstadoClases {
  const AntesDeClase(this.siguiente, {required this.primeraDelDia});

  final ClaseDelDia siguiente;
  final bool primeraDelDia;
}

class ClasesTerminadas extends EstadoClases {
  const ClasesTerminadas();
}

class SinClaseHoy extends EstadoClases {
  const SinClaseHoy();
}

/// Algo que repasar esta noche.
class ItemRepaso {
  const ItemRepaso({required this.asignatura, required this.titulo, required this.detalle, this.tarea});

  /// Puede no tener asignatura (p. ej. "traer dinero para la orla").
  final Asignatura? asignatura;
  final String titulo;
  final String detalle;

  /// La tarea de la que sale (null si es una sugerencia de repaso).
  final Tarea? tarea;
}

/// Con qué clase empieza el próximo día lectivo.
class InicioDia {
  const InicioDia({required this.dia, required this.esManana, required this.primera});

  final DateTime dia;
  final bool esManana;
  final ClaseDelDia primera;

  /// "mañana" o "el lunes".
  String get cuando => esManana ? 'mañana' : 'el ${nombreDia(dia)}';

  /// "Mañana empieza con…" o "El lunes empieza con…".
  String get titulo => '${capitalizar(cuando)} empieza con…';
}

class ProximoExamen {
  const ProximoExamen(this.examen, this.asignatura, this.dias);

  final Tarea examen;
  final Asignatura? asignatura;
  final int dias;
}

class HabitoDeHoy {
  const HabitoDeHoy(this.habito, {required this.hecho, required this.racha});

  final Habito habito;
  final bool hecho;
  final int racha;
}

/// Todo lo que muestra la pantalla Hoy.
class ResumenHoy {
  const ResumenHoy({
    required this.ahora,
    required this.modo,
    required this.saludo,
    required this.estado,
    required this.siguientes,
    required this.repasos,
    required this.proximoInicio,
    required this.proximoExamen,
    required this.cuentaAtras,
    required this.diasCuentaAtras,
    required this.media,
    required this.mediaObjetivo,
    required this.habitos,
    this.habitosConHora = const [],
    this.sinHorario = false,
  });

  /// Hábitos de hoy con hora que aún no han llegado ni están hechos
  /// (salen en "Después", mezclados con las clases).
  final List<HabitoDeHoy> habitosConHora;

  /// Aún no hay ninguna clase en el horario (recién instalada).
  final bool sinHorario;
  final DateTime ahora;
  final ModoHoy modo;
  final String saludo;
  final EstadoClases estado;

  /// Clases que quedan hoy después de la que se muestra arriba.
  final List<ClaseDelDia> siguientes;
  final List<ItemRepaso> repasos;
  final InicioDia? proximoInicio;
  final ProximoExamen? proximoExamen;
  final CuentaAtras? cuentaAtras;
  final int? diasCuentaAtras;
  final double? media;
  /// Media que quieres conseguir (null si aún no la has puesto).
  final double? mediaObjetivo;
  final List<HabitoDeHoy> habitos;

  /// Progreso hacia la media objetivo (0 a 1).
  /// Progreso hacia el objetivo (0 a 1). Sin objetivo, sobre 10.
  double get progresoMedia => media == null ? 0 : (media! / (mediaObjetivo ?? 10)).clamp(0.0, 1.0);
}

/// De día o de noche según el horario elegido en Ajustes (por defecto, noche de 20:00 a 7:00).
ModoHoy modoPara(DateTime ahora, [AjustesTema horarioDia = const AjustesTema()]) =>
    horarioDia.esDeNoche(ahora) ? ModoHoy.noche : ModoHoy.dia;

String saludoPara(DateTime ahora, [AjustesTema horarioDia = const AjustesTema()]) {
  if (horarioDia.esDeNoche(ahora)) return 'Buenas noches';
  if (ahora.hour < 14) return 'Buenos días';
  return 'Buenas tardes';
}

/// Calcula el resumen. Es una función "pura" (mismos datos → mismo resultado),
/// así se puede comprobar con tests sin abrir la app.
ResumenHoy calcularResumen({
  required DateTime ahora,
  required Horario horario,
  required List<Tarea> tareas,
  required CuentaAtras? cuentaAtras,
  required List<Nota> notas,
  required double? mediaObjetivo,
  required List<Habito> habitos,
  AjustesTema horarioDia = const AjustesTema(),
}) {
  final hoy = soloFecha(ahora);
  final modo = modoPara(ahora, horarioDia);
  ClaseDelDia conAsignatura(ClaseHorario c) => ClaseDelDia(c, horario.asignatura(c.asignaturaId));

  // ---------- Modo día: qué pasa ahora en clase ----------
  final clasesHoy = horario.clasesDelDia(hoy).map(conAsignatura).toList();
  final minuto = ahora.hour * 60 + ahora.minute + ahora.second / 60;
  EstadoClases estado;
  List<ClaseDelDia> siguientes;

  if (clasesHoy.isEmpty) {
    estado = const SinClaseHoy();
    siguientes = const [];
  } else {
    final actual = clasesHoy.where((c) => c.clase.inicio <= minuto && minuto < c.clase.fin);
    final recreo = horario.recreosDe(hoy.weekday).where((r) => r.inicio <= minuto && minuto < r.fin);
    final pendientes = clasesHoy.where((c) => c.clase.inicio > minuto).toList();

    if (actual.isNotEmpty) {
      final c = actual.first;
      estado = EnClase(c, (minuto - c.clase.inicio) / (c.clase.fin - c.clase.inicio));
      siguientes = clasesHoy.where((x) => x.clase.inicio >= c.clase.fin).toList();
    } else if (recreo.isNotEmpty && pendientes.isNotEmpty && minuto > clasesHoy.first.clase.inicio) {
      estado = EnRecreo(recreo.first);
      siguientes = pendientes;
    } else if (pendientes.isNotEmpty) {
      estado = AntesDeClase(pendientes.first, primeraDelDia: identical(pendientes.first, clasesHoy.first));
      siguientes = pendientes.skip(1).toList();
    } else {
      estado = const ClasesTerminadas();
      siguientes = const [];
    }
  }

  // ---------- Próximo día lectivo ----------
  // De noche, "mañana" es el día siguiente... salvo de madrugada (de 0:00 a la
  // hora en que empieza el día), que la noche aún "pertenece" al día anterior
  // y mañana ya es hoy.
  final deMadrugada = horarioDia.esDeNoche(ahora) && ahora.hour * 60 + ahora.minute < horarioDia.inicioDia;
  final diaSiguiente = deMadrugada ? hoy : DateTime(hoy.year, hoy.month, hoy.day + 1);
  InicioDia? proximoInicio;
  for (var i = 0; i < 21 && proximoInicio == null; i++) {
    final dia = DateTime(diaSiguiente.year, diaSiguiente.month, diaSiguiente.day + i);
    final clases = horario.clasesDelDia(dia);
    if (clases.isNotEmpty) {
      proximoInicio = InicioDia(dia: dia, esManana: i == 0, primera: conAsignatura(clases.first));
    }
  }

  // ---------- Para esta noche: lo pendiente de la próxima semana ----------
  Asignatura? asignaturaDe(String? id) =>
      id == null ? null : horario.asignaturas.where((a) => a.id == id).firstOrNull;
  const prioridad = [TipoTarea.examen, TipoTarea.entrega, TipoTarea.estudio, TipoTarea.tarea, TipoTarea.otro];
  final pendientes = tareas.where((t) => !t.hecha && t.fecha != null).toList();
  final proximas = pendientes.where((t) {
    final d = diasEntre(diaSiguiente, t.fecha!);
    return d >= 0 && d < 7;
  }).toList()
    ..sort((a, b) {
      final porFecha = a.fecha!.compareTo(b.fecha!);
      return porFecha != 0 ? porFecha : prioridad.indexOf(a.tipo).compareTo(prioridad.indexOf(b.tipo));
    });
  final repasos = <ItemRepaso>[
    for (final t in proximas.take(4))
      ItemRepaso(
        asignatura: asignaturaDe(t.asignaturaId),
        titulo: t.titulo,
        detalle: [
          capitalizar(cuandoEs(diasEntre(hoy, t.fecha!))),
          t.detalle ?? asignaturaDe(t.asignaturaId)?.nombre ?? t.tipo.nombre,
        ].join(' · '),
        tarea: t,
      ),
  ];
  // Si no hay nada pendiente cerca, propone repasar lo que toca el próximo día de clase.
  if (repasos.isEmpty && proximoInicio != null) {
    final yaVistas = <String>{};
    for (final c in horario.clasesDelDia(proximoInicio.dia)) {
      if (yaVistas.length < 3 && yaVistas.add(c.asignaturaId)) {
        repasos.add(ItemRepaso(
          asignatura: horario.asignatura(c.asignaturaId),
          titulo: 'Repasa ${horario.asignatura(c.asignaturaId).nombre}',
          detalle: 'Tienes clase ${proximoInicio.cuando} a las ${hora(c.inicio)}',
        ));
      }
    }
  }

  // ---------- Próximo examen o entrega (modo día) ----------
  final futuros = pendientes
      .where((t) => (t.tipo == TipoTarea.examen || t.tipo == TipoTarea.entrega) && diasEntre(hoy, t.fecha!) >= 0)
      .toList()
    ..sort((a, b) => a.fecha!.compareTo(b.fecha!));
  final proximoExamen = futuros.isEmpty
      ? null
      : ProximoExamen(futuros.first, asignaturaDe(futuros.first.asignaturaId), diasEntre(hoy, futuros.first.fecha!));
  // ---------- Hábitos de hoy (los que tienen hora, primero y en orden) ----------
  final habitosHoy = habitos.where((h) => h.tocaEl(hoy)).toList()
    ..sort((a, b) => (a.hora ?? 9999).compareTo(b.hora ?? 9999));

  final diasCuenta = cuentaAtras == null ? null : diasEntre(hoy, cuentaAtras.fecha);

  return ResumenHoy(
    ahora: ahora,
    modo: modo,
    saludo: saludoPara(ahora, horarioDia),
    estado: estado,
    siguientes: siguientes,
    repasos: repasos,
    proximoInicio: proximoInicio,
    proximoExamen: proximoExamen,
    sinHorario: horario.clases.isEmpty,
    cuentaAtras: (diasCuenta != null && diasCuenta >= 0) ? cuentaAtras : null,
    diasCuentaAtras: (diasCuenta != null && diasCuenta >= 0) ? diasCuenta : null,
    // La media del curso: cada asignatura es la media de sus evaluaciones.
    media: resumirCurso(notas).media,
    mediaObjetivo: mediaObjetivo,
    habitos: [
      for (final h in habitosHoy) HabitoDeHoy(h, hecho: h.hechoEl(hoy), racha: h.racha(hoy)),
    ],
    habitosConHora: [
      for (final h in habitosHoy)
        if (h.hora != null && h.hora! >= ahora.hour * 60 + ahora.minute && !h.hechoEl(hoy))
          HabitoDeHoy(h, hecho: false, racha: h.racha(hoy)),
    ],
  );
}

/// El resumen se recalcula solo cuando cambia la hora o cualquier dato.
final resumenHoyProvider = Provider<ResumenHoy>((ref) => _resumen(ref, ref.watch(ahoraProvider)));

/// El resumen a una hora concreta (lo usa la vista previa de Ajustes → Colores).
/// autoDispose: se libera cuando ya no se muestra.
final resumenParaProvider =
    Provider.autoDispose.family<ResumenHoy, DateTime>((ref, ahora) => _resumen(ref, ahora));

ResumenHoy _resumen(Ref ref, DateTime ahora) => calcularResumen(
      ahora: ahora,
      horario: ref.watch(horarioProvider),
      tareas: ref.watch(tareasProvider),
      cuentaAtras: ref.watch(cuentaAtrasProvider),
      notas: ref.watch(notasProvider),
      mediaObjetivo: ref.watch(mediaObjetivoProvider),
      habitos: ref.watch(habitosVisiblesProvider),
      horarioDia: ref.watch(ajustesTemaProvider),
    );