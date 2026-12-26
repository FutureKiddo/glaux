// «Hoy toca»: la asignatura que más te conviene estudiar hoy y por qué, dicho como lo diría
// alguien que te ayuda (nada de «deberías»). Lógica pura: se le pasan los datos y responde.
//
// Por orden:
// 1. Un examen en los próximos 14 días: esa asignatura, con los temas que te faltan y cuántas
//    sesiones necesitas hasta el día del examen.
// 2. Temas que toca repasar hoy (el repaso espaciado del temario).
// 3. Una entrega en los próximos 3 días.
// 4. La asignatura de mañana que menos has tocado esta semana.
import 'dart:math' as math;

import '../../core/formato.dart';
import '../examenes/modelos.dart';
import '../horario/modelos.dart';
import '../pomodoro/modelos.dart';
import '../temario/modelos.dart';

enum MotivoToca { examen, repaso, entrega, menosTocada }

class QueToca {
  const QueToca({
    required this.asignatura,
    required this.motivo,
    required this.explicacion,
    required this.minutosSesion,
    required this.sesionesHoy,
    this.tarea,
    this.tema,
    this.temasQueFaltan = const [],
    this.dias,
  });

  final Asignatura asignatura;
  final MotivoToca motivo;

  /// El párrafo que lo explica («El examen es el viernes y te faltan los temas 4 y 5…»).
  final String explicacion;

  /// Cuánto dura cada sesión que propone.
  final int minutosSesion;

  /// Cuántas sesiones propone para hoy.
  final int sesionesHoy;

  /// El examen o la entrega de la que sale (si sale de una).
  final Tarea? tarea;

  /// El tema por el que empezar («Tema 4 · Campo eléctrico»).
  final Tema? tema;
  final List<Tema> temasQueFaltan;

  /// Días que faltan para el examen o la entrega.
  final int? dias;

  /// «Hoy toca Física.»
  String get titular => 'Hoy toca ${asignatura.nombre}.';
}

const _numeros = ['cero', 'una', 'dos', 'tres', 'cuatro', 'cinco', 'seis', 'siete', 'ocho', 'nueve', 'diez'];

/// «dos», «tres»… (en femenino: sesiones). A partir de 11, en cifra.
String enLetra(int n) => n >= 0 && n < _numeros.length ? _numeros[n] : '$n';

/// «el viernes», «mañana», «hoy», «el viernes 16» (si es la semana que viene o más).
String cuandoDia(DateTime fecha, DateTime hoy) {
  final d = diasEntre(soloFecha(hoy), soloFecha(fecha));
  if (d == 0) return 'hoy';
  if (d == 1) return 'mañana';
  if (d < 7) return 'el ${nombreDia(fecha)}';
  return 'el ${nombreDia(fecha)} ${fecha.day}';
}

/// «los temas 4 y 5», «el tema 4», «Dinámica y Energía», «tres temas».
String temasEnTexto(List<Tema> temas) {
  if (temas.isEmpty) return '';
  final numeros = [
    for (final t in temas) RegExp(r'^\s*(?:tema|unidad|unit|bloque)\s+(\d+)', caseSensitive: false).firstMatch(t.titulo)?.group(1),
  ];
  String lista(List<String> l) => l.length == 1 ? l.single : '${l.sublist(0, l.length - 1).join(', ')} y ${l.last}';
  if (numeros.every((n) => n != null)) {
    if (temas.length == 1) return 'el tema ${numeros.single}';
    if (temas.length > 4) return '${enLetra(temas.length).replaceFirst('una', 'un')} temas';
    return 'los temas ${lista(numeros.cast<String>())}';
  }
  if (temas.length > 3) return '${enLetra(temas.length).replaceFirst('una', 'un')} temas';
  return lista([for (final t in temas) t.titulo.trim()]);
}

QueToca? calcularQueToca({
  required DateTime ahora,
  required Horario horario,
  required List<Tarea> tareas,
  required List<Tema> temas,
  required List<SesionEstudio> sesiones,
  int minutosBloque = 25,
}) {
  final hoy = soloFecha(ahora);
  final sesion = minutosBloque * 2;
  Asignatura? asignaturaDe(String? id) => id == null ? null : horario.asignaturas.where((a) => a.id == id).firstOrNull;
  List<Tema> faltanDe(String asignaturaId) => temas.where((t) => t.asignaturaId == asignaturaId && t.estado == EstadoTema.pendiente).toList()
    ..sort((a, b) => a.orden.compareTo(b.orden));

  // ---------- 1. Un examen cerca ----------
  final examenes = [
    for (final t in tareas)
      if (!t.hecha && t.tipo == TipoTarea.examen && t.fecha != null && asignaturaDe(t.asignaturaId) != null)
        if (diasEntre(hoy, t.fecha!) case final d when d >= 0 && d <= 14) (t, d),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  if (examenes.isNotEmpty) {
    final (examen, dias) = examenes.first;
    final a = asignaturaDe(examen.asignaturaId)!;
    final faltan = faltanDe(a.id);
    final cuando = cuandoDia(examen.fecha!, hoy);
    final frases = <String>[];
    // Lo que falta.
    if (dias == 0) {
      frases.add('El examen es hoy.');
    } else if (faltan.isEmpty) {
      final hay = temas.any((t) => t.asignaturaId == a.id);
      frases.add(hay ? 'El examen es $cuando y ya has visto todos los temas.' : 'El examen es $cuando.');
    } else {
      frases.add('El examen es $cuando y te ${faltan.length == 1 ? 'falta' : 'faltan'} ${temasEnTexto(faltan)}.');
    }
    // Cómo llegar.
    var sesionesHoy = 1;
    if (dias == 0) {
      frases.add('Repasa lo que más te cueste, un rato corto, y descansa antes de entrar.');
    } else {
      final necesarias = math.max(1, faltan.isEmpty ? 1 : faltan.length);
      // Días para estudiar: de hoy a la víspera.
      final porDia = (necesarias / dias).ceil();
      sesionesHoy = porDia.clamp(1, 4);
      if (faltan.isEmpty) {
        frases.add('Con una sesión de $sesion minutos para repasar, vas tranquilo.');
      } else if (porDia <= 1) {
        final reparto = switch ((necesarias, dias)) {
          (1, _) => 'hoy',
          (2, >= 2) => 'hoy y mañana',
          _ => 'una al día desde hoy',
        };
        frases.add('Con ${enLetra(necesarias)} ${necesarias == 1 ? 'sesión' : 'sesiones'} de $sesion minutos, $reparto, llegas de sobra.');
      } else if (porDia == 2) {
        frases.add('Con dos sesiones de $sesion minutos al día hasta el examen, llegas bien.');
      } else {
        frases.add('Va justo: hoy toca darle fuerte, ${enLetra(sesionesHoy)} sesiones de $sesion minutos con sus descansos.');
      }
    }
    return QueToca(
      asignatura: a,
      motivo: MotivoToca.examen,
      explicacion: frases.join(' '),
      minutosSesion: dias == 0 ? minutosBloque : sesion,
      sesionesHoy: sesionesHoy,
      tarea: examen,
      tema: faltan.firstOrNull,
      temasQueFaltan: faltan,
      dias: dias,
    );
  }

  // ---------- 2. Repasos de hoy ----------
  final repasos = temas.where((t) => t.tocaRepasar(hoy) && asignaturaDe(t.asignaturaId) != null).toList()
    ..sort((a, b) => a.proximoRepaso!.compareTo(b.proximoRepaso!));
  if (repasos.isNotEmpty) {
    final t = repasos.first;
    final a = asignaturaDe(t.asignaturaId)!;
    final hace = t.estudiadoEn == null ? null : diasEntre(t.estudiadoEn!, hoy);
    final deEsta = repasos.where((r) => r.asignaturaId == a.id).length;
    final que = deEsta == 1 ? '«${t.titulo.trim()}»' : '${enLetra(deEsta).replaceFirst('una', 'un')} temas, empezando por «${t.titulo.trim()}»';
    return QueToca(
      asignatura: a,
      motivo: MotivoToca.repaso,
      explicacion: [
        'Toca repasar $que${hace != null && hace > 0 ? ' (lo estudiaste hace ${cuantos(hace, 'día')})' : ''}.',
        'Un repaso de $minutosBloque minutos ahora vale más que releerlo todo la víspera.',
      ].join(' '),
      minutosSesion: minutosBloque,
      sesionesHoy: deEsta.clamp(1, 3),
      tema: t,
      temasQueFaltan: [for (final r in repasos) if (r.asignaturaId == a.id) r],
    );
  }

  // ---------- 3. Una entrega cerca ----------
  final entregas = [
    for (final t in tareas)
      if (!t.hecha && t.tipo == TipoTarea.entrega && t.fecha != null && asignaturaDe(t.asignaturaId) != null)
        if (diasEntre(hoy, t.fecha!) case final d when d >= 0 && d <= 3) (t, d),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  if (entregas.isNotEmpty) {
    final (t, dias) = entregas.first;
    final a = asignaturaDe(t.asignaturaId)!;
    final pasos = t.pasos.where((p) => !p.hecho).length;
    return QueToca(
      asignatura: a,
      motivo: MotivoToca.entrega,
      explicacion: [
        dias == 0 ? 'Hoy entregas «${t.titulo}».' : 'Entregas «${t.titulo}» ${cuandoDia(t.fecha!, hoy)}.',
        if (pasos > 0) 'Te ${pasos == 1 ? 'queda un paso' : 'quedan ${enLetra(pasos).replaceFirst('una', 'un')} pasos'}.',
        'Una sesión de $sesion minutos hoy y te lo quitas de encima.',
      ].join(' '),
      minutosSesion: sesion,
      sesionesHoy: 1,
      tarea: t,
      dias: dias,
    );
  }

  // ---------- 4. La de mañana que menos has tocado ----------
  DateTime? manana;
  for (var i = 1; i <= 7 && manana == null; i++) {
    final d = DateTime(hoy.year, hoy.month, hoy.day + i);
    if (horario.clasesDelDia(d).isNotEmpty && !horario.esDiaSinClase(d)) manana = d;
  }
  if (manana == null) return null;
  final lunes = DateTime(hoy.year, hoy.month, hoy.day - (hoy.weekday - 1));
  final minutos = <String, int>{};
  for (final s in sesiones) {
    if (s.asignaturaId == null || soloFecha(s.inicio).isBefore(lunes)) continue;
    minutos[s.asignaturaId!] = (minutos[s.asignaturaId!] ?? 0) + s.minutos;
  }
  final candidatas = <String>{for (final c in horario.clasesDelDia(manana)) c.asignaturaId}.toList()
    ..sort((x, y) {
      final p = (minutos[x] ?? 0).compareTo(minutos[y] ?? 0);
      return p != 0 ? p : horario.asignatura(x).nombre.compareTo(horario.asignatura(y).nombre);
    });
  final a = asignaturaDe(candidatas.first);
  if (a == null) return null;
  final llevas = minutos[a.id] ?? 0;
  return QueToca(
    asignatura: a,
    motivo: MotivoToca.menosTocada,
    explicacion: [
      '${capitalizar(cuandoDia(manana, hoy))} tienes ${a.nombre} y es la que menos has tocado esta semana'
          '${llevas == 0 ? '' : ' (${cuantos(llevas, 'minuto')})'}.',
      'Con una sesión de $minutosBloque minutos vas al día.',
    ].join(' '),
    minutosSesion: minutosBloque,
    sesionesHoy: 1,
  );
}
