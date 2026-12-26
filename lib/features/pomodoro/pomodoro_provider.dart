import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/avisos.dart';
import '../../core/formato.dart';
import '../../core/preferencias.dart';
import '../../datos/repositorio.dart';
import '../avisos/planificador.dart';
import '../examenes/examenes_provider.dart';
import '../examenes/modelos.dart';
import '../horario/horario_provider.dart';
import 'modelos.dart';
import '../../core/silencio.dart';

/// Tiempos del Pomodoro (se guardan en el móvil).
class AjustesPomodoroNotifier extends Notifier<AjustesPomodoro> {
  static const _clave = 'pomodoro.ajustes';

  @override
  AjustesPomodoro build() {
    final texto = ref.watch(preferenciasProvider).getString(_clave);
    if (texto == null) return const AjustesPomodoro();
    try {
      return AjustesPomodoro.fromJson(texto);
    } on Object {
      return const AjustesPomodoro();
    }
  }

  void cambiar(AjustesPomodoro nuevos) {
    state = nuevos;
    ref.read(preferenciasProvider).setString(_clave, nuevos.toJson());
  }
}

final ajustesPomodoroProvider =
    NotifierProvider<AjustesPomodoroNotifier, AjustesPomodoro>(AjustesPomodoroNotifier.new);

/// Una fase que acaba de terminar sola, con la app abierta (para enseñar la alarma).
class FinDeFase {
  const FinDeFase({required this.terminada, required this.cuando});

  final FasePomodoro terminada;
  final DateTime cuando;
}

class FinDeFaseNotifier extends Notifier<FinDeFase?> {
  @override
  FinDeFase? build() => null;

  void avisar(FinDeFase fin) => state = fin;
}

final finDeFaseProvider = NotifierProvider<FinDeFaseNotifier, FinDeFase?>(FinDeFaseNotifier.new);

/// El temporizador. Vive mientras la app esté abierta (aunque cierres la pantalla
/// del Pomodoro) y se guarda en el móvil por si Android cierra la app.
class PomodoroNotifier extends Notifier<EstadoPomodoro> {
  static const _clave = 'pomodoro.estado';
  Timer? _reloj;

  /// Hora real (se puede cambiar en los tests).
  DateTime Function() ahora = DateTime.now;

  AjustesPomodoro get _ajustes => ref.read(ajustesPomodoroProvider);

  @override
  EstadoPomodoro build() {
    ref.onDispose(() => _reloj?.cancel());
    final texto = ref.read(preferenciasProvider).getString(_clave);
    var estado = const EstadoPomodoro();
    if (texto != null) {
      try {
        estado = EstadoPomodoro.fromJson(texto);
      } on Object {
        estado = const EstadoPomodoro();
      }
    }
    if (estado.enMarcha) {
      // Al volver a abrir la app: ponerse al día con lo que haya pasado.
      Future.microtask(() {
        ponerseAlDia();
        if (state.enMarcha) _arrancarReloj();
      });
    }
    return estado;
  }

  void elegirAsignatura(String? id) => _poner(state.copyWith(asignaturaId: () => id, tareaId: () => null));

  /// Estudiar para una tarea concreta (también elige su asignatura).
  void elegirTarea(Tarea t) => _poner(state.copyWith(asignaturaId: () => t.asignaturaId, tareaId: () => t.id));

  /// Deja de estar ligado a la tarea (p. ej. al marcarla como hecha).
  void soltarTarea() => _poner(state.copyWith(tareaId: () => null));

  /// Si está sonando la alarma, tocar cualquier botón del Pomodoro la calla.
  void _callarAlarma() => ref.read(avisosProvider).pararAlarma();

  /// Empieza la fase (o sigue tras una pausa).
  void empezar() {
    _callarAlarma();
    final duracion = state.restante ?? _ajustes.duracion(state.fase);
    final t = ahora();
    _poner(state.copyWith(
      fin: () => t.add(duracion),
      restante: () => null,
      inicioFase: () => state.inicioFase ?? t,
    ));
    _arrancarReloj();
  }

  void pausar() {
    _callarAlarma();
    if (!state.enMarcha) return;
    _reloj?.cancel();
    _poner(state.copyWith(restante: () => state.queda(ahora(), _ajustes), fin: () => null));
  }

  /// Vuelve al principio (primer bloque de concentración).
  void reiniciar() {
    _callarAlarma();
    _reloj?.cancel();
    _poner(EstadoPomodoro(asignaturaId: state.asignaturaId, tareaId: state.tareaId));
  }

  /// Suma tiempo a la fase: los minutos de castigo de la extensión del navegador
  /// por intentar entrar en una web bloqueada (datos/puente_navegador.dart).
  void alargar(Duration d) {
    if (d <= Duration.zero) return;
    if (state.enMarcha) {
      _poner(state.copyWith(fin: () => state.fin!.add(d)));
    } else if (state.enPausa) {
      _poner(state.copyWith(restante: () => state.restante! + d));
    }
  }

  /// Pasa a la siguiente fase sin terminar esta (no cuenta como estudiado).
  void saltar() {
    _callarAlarma();
    _completarFase(registrar: false);
  }

  /// Completa las fases que ya hayan acabado (útil al volver a la app).
  void ponerseAlDia() {
    var vueltas = 0;
    while (state.enMarcha && !ahora().isBefore(state.fin!) && vueltas++ < 50) {
      _completarFase(registrar: true);
    }
    if (!state.enMarcha) _reloj?.cancel();
  }

  void _arrancarReloj() {
    _reloj?.cancel();
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) => ponerseAlDia());
  }

  void _completarFase({required bool registrar}) {
    final e = state;
    final a = _ajustes;
    // Un bloque de concentración terminado se guarda como sesión de estudio.
    if (registrar && e.fase == FasePomodoro.concentracion) {
      final fin = e.fin ?? ahora();
      ref.read(repositorioProvider).anadirSesion(SesionEstudio(
            id: nuevoId(),
            asignaturaId: e.asignaturaId,
            inicio: e.inicioFase ?? fin.subtract(a.duracion(e.fase)),
            minutos: a.concentracion,
          ));
    }
    final (fase, ronda) = siguienteFase(e.fase, e.ronda, a);
    if (a.autoContinuar && e.enMarcha) {
      // La siguiente empieza justo cuando acabó esta (aunque la app estuviera cerrada).
      final inicio = registrar ? e.fin! : ahora();
      _poner(EstadoPomodoro(
        fase: fase,
        ronda: ronda,
        fin: inicio.add(a.duracion(fase)),
        asignaturaId: e.asignaturaId,
        inicioFase: inicio,
        tareaId: e.tareaId,
      ));
    } else {
      _reloj?.cancel();
      _poner(EstadoPomodoro(fase: fase, ronda: ronda, asignaturaId: e.asignaturaId, tareaId: e.tareaId));
    }
    // Acaba de terminar con la app delante (no al volver a ella un rato después):
    // la app enseña la alarma. Si no, ya la ha dado el aviso.
    if (registrar && e.fin != null && ahora().difference(e.fin!) < const Duration(seconds: 10)) {
      ref.read(finDeFaseProvider.notifier).avisar(FinDeFase(terminada: e.fase, cuando: e.fin!));
    }
  }

  void _poner(EstadoPomodoro e) {
    state = e;
    ref.read(preferenciasProvider).setString(_clave, e.toJson());
    _actualizarAvisos();
  }

  /// Cuenta atrás en la barra de notificaciones y aviso(s) al acabar.
  void _actualizarAvisos() {
    // "No molestar" mientras dura un bloque de concentración (si lo has activado).
    final silencio = ref.read(silencioProvider);
    if (ref.read(ajustesSilencioProvider).pomodoro && state.enMarcha && state.fase == FasePomodoro.concentracion) {
      silencio.noMolestar(activar: true, hasta: state.fin);
    } else {
      silencio.noMolestar(activar: false);
    }
    final avisos = ref.read(avisosProvider);
    final ajustesAvisos = ref.read(ajustesAvisosProvider);
    if (!state.enMarcha || !ajustesAvisos.pomodoro) {
      avisos.cancelarPomodoro();
      return;
    }
    final a = _ajustes;
    final asignatura = state.asignaturaId == null
        ? null
        : ref.read(horarioProvider).asignaturas.where((x) => x.id == state.asignaturaId).firstOrNull?.nombre;
    final tarea = state.tareaId == null
        ? null
        : ref.read(tareasProvider).where((t) => t.id == state.tareaId).firstOrNull?.titulo;
    avisos.mostrarCuentaAtras(
      fin: state.fin!,
      titulo: [state.fase.nombre, if (state.fase == FasePomodoro.concentracion) ?(tarea ?? asignatura)].join(' · '),
      texto: 'Bloque ${state.ronda} de ${a.rondas} · acaba a las ${hora(state.fin!.hour * 60 + state.fin!.minute)}',
    );
    // Aviso al acabar esta fase (y las siguientes si siguen solas).
    final lista = <AvisoProgramado>[];
    var fase = state.fase;
    var ronda = state.ronda;
    var fin = state.fin!;
    for (var i = 0; i < (a.autoContinuar ? 12 : 1); i++) {
      final (siguiente, rondaSiguiente) = siguienteFase(fase, ronda, a);
      final minutos = a.duracion(siguiente).inMinutes;
      lista.add(AvisoProgramado(
        id: kIdPomodoroFinPrimero + i,
        cuando: fin,
        titulo: fase == FasePomodoro.concentracion ? 'Bloque terminado' : 'Se acabó el descanso',
        texto: switch ((siguiente, a.autoContinuar)) {
          (FasePomodoro.concentracion, true) => 'Empieza otro bloque de $minutos min.',
          (FasePomodoro.concentracion, false) => 'Abre Glaux para empezar otro bloque de $minutos min.',
          (_, true) => 'Descansa $minutos min. ${ideaParaDescanso(rondaSiguiente, fin).$2}',
          (_, false) => 'Te toca descansar $minutos min. ${ideaParaDescanso(rondaSiguiente, fin).$2}',
        },
        canal: ajustesAvisos.alarmaPomodoro ? CanalAviso.pomodoroAlarma : CanalAviso.pomodoroFin,
        destino: ajustesAvisos.alarmaPomodoro ? kDestinoAlarma : 'pomodoro',
      ));
      fase = siguiente;
      ronda = rondaSiguiente;
      fin = fin.add(a.duracion(siguiente));
    }
    avisos.programarPomodoro(lista);
  }
}

final pomodoroProvider = NotifierProvider<PomodoroNotifier, EstadoPomodoro>(PomodoroNotifier.new);

// =================== Estadísticas de estudio ===================

final _sesionesProvider = StreamProvider<List<SesionEstudio>>((ref) {
  // El día de la app (no el del reloj del ordenador): así coincide con las
  // estadísticas, y las pruebas con una fecha fija no dependen del día en que se pasan.
  final hoy = ref.watch(hoyProvider);
  return ref.watch(repositorioProvider).verSesiones(desde: DateTime(hoy.year, hoy.month, hoy.day - 30));
});

/// Sesiones de estudio del último mes.
final sesionesProvider = Provider<List<SesionEstudio>>((ref) => ref.watch(_sesionesProvider).value ?? const []);

/// Lo estudiado hoy y esta semana (minutos), en total y por asignatura.
class Estadisticas {
  const Estadisticas({
    required this.minutosHoy,
    required this.bloquesHoy,
    required this.minutosSemana,
    required this.porAsignatura,
  });

  final int minutosHoy;
  final int bloquesHoy;
  final int minutosSemana;

  /// { asignaturaId (o null): minutos esta semana }, de más a menos.
  final List<(String?, int)> porAsignatura;
}

Estadisticas calcularEstadisticas(List<SesionEstudio> sesiones, DateTime ahora) {
  final hoy = soloFecha(ahora);
  final lunes = DateTime(hoy.year, hoy.month, hoy.day - (hoy.weekday - 1));
  final deHoy = sesiones.where((s) => soloFecha(s.inicio) == hoy);
  final deSemana = sesiones.where((s) => !soloFecha(s.inicio).isBefore(lunes));
  final por = <String?, int>{};
  for (final s in deSemana) {
    por[s.asignaturaId] = (por[s.asignaturaId] ?? 0) + s.minutos;
  }
  return Estadisticas(
    minutosHoy: deHoy.fold(0, (t, s) => t + s.minutos),
    bloquesHoy: deHoy.length,
    minutosSemana: deSemana.fold(0, (t, s) => t + s.minutos),
    porAsignatura: por.entries.map((e) => (e.key, e.value)).toList()..sort((a, b) => b.$2.compareTo(a.$2)),
  );
}

final estadisticasProvider = Provider<Estadisticas>(
  (ref) => calcularEstadisticas(ref.watch(sesionesProvider), ref.watch(hoyProvider)),
);
