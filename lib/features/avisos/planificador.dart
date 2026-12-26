// Decide QUÉ avisos programar (sin tocar el móvil): así se puede probar con tests.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/avisos.dart';
import '../../core/formato.dart';
import '../../core/preferencias.dart';
import '../../core/reloj.dart';
import '../examenes/examenes_provider.dart';
import '../examenes/modelos.dart';
import '../habitos/habitos_provider.dart';
import '../habitos/modelos.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import '../temario/modelos.dart';
import '../temario/temario_provider.dart';
import '../notas/modelos.dart';
import '../notas/notas_provider.dart';
import '../progreso/bienestar.dart';
import '../horario/actividades.dart';

/// Qué avisos quiere la persona (Ajustes → Avisos).
class AjustesAvisos {
  const AjustesAvisos({
    this.examenes = true,
    this.manana = true,
    this.habitos = true,
    this.pomodoro = true,
    this.alarmaPomodoro = true,
    this.repasos = true,
    this.peligro = true,
    this.claseFija = false,
    this.horaTarde = 19 * 60,
  });

  /// Exámenes (3 días antes y el día antes) y entregas (el día antes).
  final bool examenes;

  /// Resumen de deberes y recordatorios para mañana.
  final bool manana;
  final bool habitos;
  final bool pomodoro;

  /// Al acabar cada fase del Pomodoro suena una alarma (hasta que la paras) en vez de un aviso normal.
  final bool alarmaPomodoro;

  /// Temas que toca repasar (repaso espaciado).
  final bool repasos;

  /// Los domingos, si alguna asignatura va por debajo de 5.
  final bool peligro;

  /// Notificación fija con la clase de ahora y la siguiente (en horario de clase).
  final bool claseFija;

  /// Hora de los avisos de "mañana tienes…" (minutos desde medianoche).
  final int horaTarde;

  AjustesAvisos copyWith({
    bool? examenes,
    bool? manana,
    bool? habitos,
    bool? pomodoro,
    bool? alarmaPomodoro,
    bool? repasos,
    bool? peligro,
    bool? claseFija,
    int? horaTarde,
  }) =>
      AjustesAvisos(
        examenes: examenes ?? this.examenes,
        manana: manana ?? this.manana,
        habitos: habitos ?? this.habitos,
        pomodoro: pomodoro ?? this.pomodoro,
        alarmaPomodoro: alarmaPomodoro ?? this.alarmaPomodoro,
        repasos: repasos ?? this.repasos,
        peligro: peligro ?? this.peligro,
        claseFija: claseFija ?? this.claseFija,
        horaTarde: horaTarde ?? this.horaTarde,
      );

  String toJson() => jsonEncode({
        'examenes': examenes,
        'manana': manana,
        'habitos': habitos,
        'pomodoro': pomodoro,
        'alarmaPomodoro': alarmaPomodoro,
        'repasos': repasos,
        'peligro': peligro,
        'claseFija': claseFija,
        'horaTarde': horaTarde,
      });

  static AjustesAvisos fromJson(String texto) {
    final j = jsonDecode(texto) as Map<String, dynamic>;
    return AjustesAvisos(
      examenes: j['examenes'] as bool? ?? true,
      manana: j['manana'] as bool? ?? true,
      habitos: j['habitos'] as bool? ?? true,
      pomodoro: j['pomodoro'] as bool? ?? true,
      alarmaPomodoro: j['alarmaPomodoro'] as bool? ?? true,
      repasos: j['repasos'] as bool? ?? true,
      peligro: j['peligro'] as bool? ?? true,
      claseFija: j['claseFija'] as bool? ?? false,
      horaTarde: j['horaTarde'] as int? ?? 19 * 60,
    );
  }
}

class AjustesAvisosNotifier extends Notifier<AjustesAvisos> {
  static const _clave = 'avisos.ajustes';

  @override
  AjustesAvisos build() {
    final texto = ref.watch(preferenciasProvider).getString(_clave);
    if (texto == null) return const AjustesAvisos();
    try {
      return AjustesAvisos.fromJson(texto);
    } on Object {
      return const AjustesAvisos();
    }
  }

  void cambiar(AjustesAvisos nuevos) {
    state = nuevos;
    ref.read(preferenciasProvider).setString(_clave, nuevos.toJson());
  }
}

final ajustesAvisosProvider = NotifierProvider<AjustesAvisosNotifier, AjustesAvisos>(AjustesAvisosNotifier.new);

DateTime _a(DateTime dia, int minutos) => DateTime(dia.year, dia.month, dia.day, minutos ~/ 60, minutos % 60);

/// Los avisos de los próximos [dias] días.
List<AvisoProgramado> planificarAvisos({
  required DateTime hoy,
  required List<Tarea> tareas,
  required List<Habito> habitos,
  required List<Asignatura> asignaturas,
  required AjustesAvisos ajustes,
  List<Tema> temas = const [],
  List<Nota> notas = const [],
  AjustesAgua? agua,
  DateTime? ahora,
  List<Actividad> actividades = const [],
  int dias = 21,
}) {
  final avisos = <AvisoProgramado>[];
  final inicio = soloFecha(hoy);
  final limite = DateTime(inicio.year, inicio.month, inicio.day + dias);
  String? nombreAsignatura(String? id) =>
      id == null ? null : asignaturas.where((a) => a.id == id).firstOrNull?.nombre;
  bool dentro(DateTime d) => !d.isBefore(inicio) && d.isBefore(limite);

  final pendientes = tareas.where((t) => !t.hecha && t.fecha != null).toList();

  // ---- Exámenes y entregas ----
  if (ajustes.examenes) {
    for (final t in pendientes.where((t) => t.tipo == TipoTarea.examen || t.tipo == TipoTarea.entrega)) {
      final detalle = [?nombreAsignatura(t.asignaturaId), ?t.detalle].join(' · ');
      final antes = t.tipo == TipoTarea.examen ? const [3, 1] : const [1];
      for (final n in antes) {
        final dia = DateTime(t.fecha!.year, t.fecha!.month, t.fecha!.day - n);
        if (!dentro(dia)) continue;
        avisos.add(AvisoProgramado(
          id: idEstable('tarea:${t.id}:$n'),
          cuando: _a(dia, ajustes.horaTarde),
          titulo: n == 1 ? 'Mañana: ${t.titulo}' : 'En $n días: ${t.titulo}',
          texto: detalle.isEmpty ? (n == 1 ? 'Échale un último repaso.' : 'Aún tienes tiempo de prepararlo.') : detalle,
          canal: CanalAviso.tareas,
          destino: 'examenes',
        ));
      }
    }
  }

  // ---- Para mañana: deberes, estudiar y recordatorios ----
  if (ajustes.manana) {
    for (var i = 0; i < dias; i++) {
      final dia = DateTime(inicio.year, inicio.month, inicio.day + i);
      final manana = DateTime(dia.year, dia.month, dia.day + 1);
      final cosas = pendientes
          .where((t) => t.tipo != TipoTarea.examen && t.tipo != TipoTarea.entrega && t.fecha == manana)
          .toList();
      if (cosas.isEmpty) continue;
      avisos.add(AvisoProgramado(
        id: idEstable('manana:${manana.year}-${manana.month}-${manana.day}'),
        cuando: _a(dia, ajustes.horaTarde),
        titulo: cosas.length == 1 ? 'Para mañana: ${cosas.single.titulo}' : 'Para mañana: ${cosas.length} cosas',
        texto: cosas.length == 1
            ? (nombreAsignatura(cosas.single.asignaturaId) ?? cosas.single.tipo.nombre)
            : cosas.map((t) => t.titulo).join(' · '),
        canal: CanalAviso.tareas,
        destino: 'tareas',
      ));
    }
  }

  // ---- Hábitos a su hora ----
  if (ajustes.habitos) {
    for (final h in habitos.where((h) => h.hora != null && h.aviso)) {
      for (var i = 0; i < dias; i++) {
        final dia = DateTime(inicio.year, inicio.month, inicio.day + i);
        if (!h.tocaEl(dia) || h.hechoEl(dia)) continue;
        final racha = h.racha(dia);
        avisos.add(AvisoProgramado(
          id: idEstable('habito:${h.id}:${dia.year}-${dia.month}-${dia.day}'),
          cuando: _a(dia, h.hora!),
          titulo: 'Hora de: ${h.nombre}',
          texto: racha > 0 ? 'Llevas $racha ${racha == 1 ? 'día' : 'días'} seguidos. No rompas la racha.' : 'Empieza tu racha hoy.',
          canal: CanalAviso.habitos,
          destino: 'habitos',
        ));
      }
    }
  }

  // ---- Temas que toca repasar (repaso espaciado) ----
  if (ajustes.repasos) {
    for (var i = 0; i < dias; i++) {
      final dia = DateTime(inicio.year, inicio.month, inicio.day + i);
      // Hoy cuentan también los atrasados; los demás días, solo los de ese día.
      final toca = [
        for (final t in temas)
          if (t.proximoRepaso != null && (i == 0 ? !t.proximoRepaso!.isAfter(dia) : t.proximoRepaso == dia)) t,
      ];
      if (toca.isEmpty) continue;
      avisos.add(AvisoProgramado(
        id: idEstable('repasos:${dia.year}-${dia.month}-${dia.day}'),
        cuando: _a(dia, ajustes.horaTarde),
        titulo: toca.length == 1 ? 'Toca repasar: ${toca.single.titulo}' : 'Hoy toca repasar ${toca.length} temas',
        texto: toca.length == 1
            ? [?nombreAsignatura(toca.single.asignaturaId), toca.single.siguienteRepaso, 'Son 10 minutos.'].join(' · ')
            : toca.take(4).map((t) => t.titulo).join(' · '),
        canal: CanalAviso.tareas,
        destino: 'temario',
      ));
    }
  }

  // ---- Asignaturas en peligro (los domingos) ----
  if (ajustes.peligro && notas.isNotEmpty) {
    final resumen = resumirCurso(notas);
    final peligro = [
      for (final e in resumen.asignaturas.entries)
        if (e.value.media != null && e.value.media! < 5 && nombreAsignatura(e.key) != null) (nombreAsignatura(e.key)!, e.value.media!),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    if (peligro.isNotEmpty) {
      for (var i = 0; i < dias; i++) {
        final dia = DateTime(inicio.year, inicio.month, inicio.day + i);
        if (dia.weekday != DateTime.sunday) continue;
        avisos.add(AvisoProgramado(
          id: idEstable('peligro:${dia.year}-${dia.month}-${dia.day}'),
          cuando: _a(dia, ajustes.horaTarde),
          titulo: peligro.length == 1
              ? 'Ojo con ${peligro.single.$1} (${numero(peligro.single.$2)})'
              : 'Ojo con ${peligro.length} asignaturas',
          texto: peligro.length == 1
              ? 'Va por debajo de 5. Mira en Notas qué necesitas para aprobar y dale un repaso esta semana.'
              : peligro.map((p) => '${p.$1} (${numero(p.$2)})').join(' · '),
          canal: CanalAviso.tareas,
          destino: 'notas',
        ));
      }
    }
  }

  // ---- Extraescolares: 15 minutos antes ----
  for (final a in actividades.where((a) => a.aviso)) {
    for (var i = 0; i < dias; i++) {
      final dia = DateTime(inicio.year, inicio.month, inicio.day + i);
      if (!a.tocaEl(dia)) continue;
      avisos.add(AvisoProgramado(
        id: idEstable('actividad:${a.id}:${dia.year}-${dia.month}-${dia.day}'),
        cuando: _a(dia, a.inicio - 15),
        titulo: 'En 15 minutos: ${a.nombre}',
        texto: [hora(a.inicio), ?a.lugar].join(' · '),
        canal: CanalAviso.habitos,
        destino: 'hoy',
      ));
    }
  }

  // ---- Beber agua (solo la próxima semana: son muchos avisos) ----
  if (agua != null && agua.activo && agua.cadaMinutos > 0) {
    for (var i = 0; i < 7 && i < dias; i++) {
      final dia = DateTime(inicio.year, inicio.month, inicio.day + i);
      for (var m = agua.desde; m <= agua.hasta; m += agua.cadaMinutos) {
        final cuando = _a(dia, m);
        if (ahora != null && !cuando.isAfter(ahora)) continue;
        avisos.add(AvisoProgramado(
          id: idEstable('agua:${dia.year}-${dia.month}-${dia.day}:$m'),
          cuando: cuando,
          titulo: 'Un vaso de agua 💧',
          texto: 'Bebe un poco y apúntalo en Glaux.',
          canal: CanalAviso.habitos,
          destino: 'hoy',
        ));
      }
    }
  }

  avisos.sort((a, b) => a.cuando.compareTo(b.cuando));
  // Android admite unos 500 avisos programados por app: nos quedamos lejos.
  return avisos.take(300).toList();
}

/// Solo la fecha de hoy: cambia una vez al día (no cada vez que avanza el reloj).
final hoyProvider = Provider<DateTime>((ref) => soloFecha(ref.watch(ahoraProvider)));

/// Los avisos que deberían estar programados ahora mismo.
final planAvisosProvider = Provider<List<AvisoProgramado>>((ref) => planificarAvisos(
      hoy: ref.watch(hoyProvider),
      tareas: ref.watch(tareasProvider),
      habitos: ref.watch(habitosVisiblesProvider),
      asignaturas: ref.watch(horarioProvider).asignaturas,
      ajustes: ref.watch(ajustesAvisosProvider),
      temas: ref.watch(temasProvider),
      notas: ref.watch(notasProvider),
      agua: ref.watch(aguaProvider.select((a) => a.ajustes)),
      actividades: ref.watch(actividadesProvider),
      ahora: ref.read(ahoraProvider),
    ));
