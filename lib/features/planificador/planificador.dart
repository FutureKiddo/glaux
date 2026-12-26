// El planificador de Glaux (fase B): piezas pequeñas para organizarte sin culpa.
//
// - Vaciar la cabeza: apuntas lo que te ronda; luego cada cosa pasa a tarea, al Top 3 o se descarta.
// - Top 3 del día: como mucho tres cosas importantes; lo que no hiciste se ofrece mañana (no se arrastra solo).
// - Tu año en días: un cuadro por día con tu ánimo (del diario) y lo que estudiaste.
// - Rueda de la vida: 8 áreas de 1 a 10 cada mes; dice la más floja y qué ha cambiado.
// - Palabra del año.
// - Metas de la semana: sin rachas; al acabar la semana, lo pendiente se puede pasar a la siguiente.
// - Carta del domingo: un resumen honesto de tu semana y la carta que te dejaste el domingo anterior.
//
// Todo se guarda como «planes» (una tabla genérica: tipo, clave, texto, valor, datos) y aquí solo
// hay lógica pura, para probarla sin base de datos.
import 'dart:convert';
import 'dart:math' as math;

import '../../core/formato.dart';

/// Tipos de plan (la columna `tipo`).
abstract final class TipoPlan {
  static const idea = 'idea';
  static const top3 = 'top3';
  static const dia = 'dia';
  static const rueda = 'rueda';
  static const palabra = 'palabra';
  static const semana = 'semana';
  static const carta = 'carta';
}

/// Un plan cualquiera. [clave] agrupa: el día ('2026-12-23'), la semana ('2026-W52'), el mes
/// ('2026-12') o el año ('2027').
class Plan {
  const Plan({
    required this.id,
    required this.tipo,
    required this.clave,
    this.texto = '',
    this.valor,
    this.datos = const {},
    this.hecho = false,
    this.orden = 0,
    required this.creado,
  });

  final String id;
  final String tipo;
  final String clave;
  final String texto;
  final int? valor;
  final Map<String, Object?> datos;
  final bool hecho;
  final int orden;
  final DateTime creado;

  Plan copyWith({String? clave, String? texto, int? Function()? valor, Map<String, Object?>? datos, bool? hecho, int? orden}) => Plan(
    id: id,
    tipo: tipo,
    clave: clave ?? this.clave,
    texto: texto ?? this.texto,
    valor: valor != null ? valor() : this.valor,
    datos: datos ?? this.datos,
    hecho: hecho ?? this.hecho,
    orden: orden ?? this.orden,
    creado: creado,
  );

  String get datosJson => jsonEncode(datos);
}

// ------------------------------------------------------------------ claves

String claveDia(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

String claveMes(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}';

/// Semana ISO: '2026-W52' (empieza en lunes; la semana 1 es la del primer jueves).
String claveSemana(DateTime d) {
  final dia = soloFecha(d);
  final jueves = dia.add(Duration(days: 4 - dia.weekday));
  final primeroDeEnero = DateTime(jueves.year, 1, 1);
  final semana = (jueves.difference(primeroDeEnero).inDays ~/ 7) + 1;
  return '${jueves.year}-W${semana.toString().padLeft(2, '0')}';
}

/// El lunes de una semana.
DateTime lunesDe(DateTime d) {
  final dia = soloFecha(d);
  return DateTime(dia.year, dia.month, dia.day - (dia.weekday - 1));
}

DateTime? fechaDeClave(String clave) {
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(clave);
  if (m == null) return null;
  return DateTime(int.parse(m[1]!), int.parse(m[2]!), int.parse(m[3]!));
}

// ------------------------------------------------------------------ Top 3

abstract final class Top3 {
  static const maximo = 3;

  static List<Plan> del(List<Plan> planes, DateTime dia) {
    final c = claveDia(dia);
    return planes.where((p) => p.tipo == TipoPlan.top3 && p.clave == c).toList()..sort((a, b) => a.orden.compareTo(b.orden));
  }

  static bool cabe(List<Plan> planes, DateTime dia) => del(planes, dia).length < maximo;

  /// Lo que quedó sin hacer en el último día con Top 3 (como mucho 7 días atrás) y no está ya hoy.
  static List<Plan> pendientes(List<Plan> planes, DateTime hoy) {
    final deHoy = del(planes, hoy).map((p) => _limpio(p.texto)).toSet();
    for (var i = 1; i <= 7; i++) {
      final dia = DateTime(hoy.year, hoy.month, hoy.day - i);
      final lista = del(planes, dia);
      if (lista.isEmpty) continue;
      return lista.where((p) => !p.hecho && !deHoy.contains(_limpio(p.texto))).toList();
    }
    return const [];
  }

  /// Cuántos Top 3 cumpliste en un rango (hechos, total).
  static (int, int) cumplidos(List<Plan> planes, DateTime desde, DateTime hasta) {
    var hechos = 0;
    var total = 0;
    for (final p in planes.where((p) => p.tipo == TipoPlan.top3)) {
      final f = fechaDeClave(p.clave);
      if (f == null || f.isBefore(soloFecha(desde)) || f.isAfter(soloFecha(hasta))) continue;
      total++;
      if (p.hecho) hechos++;
    }
    return (hechos, total);
  }
}

// ------------------------------------------------------------------ vaciar la cabeza

enum DestinoIdea { tarea, top3, semana, descartar }

abstract final class Vaciado {
  /// Separa un texto pegado o dictado en ideas sueltas (por líneas, viñetas, «;» o « y luego »).
  static List<String> trocear(String texto) => texto
      .split(RegExp(r'\n|;|•|·|(?:^|\s)-\s|\s+y luego\s+', caseSensitive: false))
      .map((s) => s.trim().replaceFirst(RegExp(r'^(?:[-*]|\d{1,2}[.)])\s*'), '').trim())
      .where((s) => s.length >= 2)
      .map((s) => s.length > 140 ? s.substring(0, 140) : s)
      .toList();

  /// Las ideas sin decidir, de la más vieja a la más nueva.
  static List<Plan> pendientes(List<Plan> planes) =>
      planes.where((p) => p.tipo == TipoPlan.idea && !p.hecho).toList()..sort((a, b) => a.creado.compareTo(b.creado));

  /// Una pista de a dónde va una idea (la persona decide): fechas o «examen/entregar» → tarea.
  static DestinoIdea sugerencia(String idea) {
    final t = _limpio(idea);
    if (RegExp(r'\b(examen|entregar|entrega|deberes|trabajo de|ejercicios|leer el tema|estudiar)\b').hasMatch(t)) return DestinoIdea.tarea;
    if (RegExp(r'\b(hoy|ya|urgente|antes de cenar|esta tarde)\b').hasMatch(t)) return DestinoIdea.top3;
    if (RegExp(r'\b(esta semana|el finde|antes del domingo)\b').hasMatch(t)) return DestinoIdea.semana;
    return DestinoIdea.tarea;
  }
}

// ------------------------------------------------------------------ tu año en días

class CeldaDia {
  const CeldaDia(this.fecha, this.animo, this.minutos, this.nivel);
  final DateTime fecha;

  /// 1..5 o null si no lo apuntaste.
  final int? animo;
  final int minutos;

  /// 0..4 de intensidad de estudio (como un mapa de calor), -1 = futuro.
  final int nivel;
}

abstract final class AnoEnDias {
  /// Un cuadro por día del año. [animos] (del diario o del plan «dia») y [minutos] de estudio por día.
  static List<CeldaDia> celdas(int ano, Map<DateTime, int> animos, Map<DateTime, int> minutos, DateTime hoy) {
    final r = <CeldaDia>[];
    final maxMin = minutos.values.fold<int>(0, math.max);
    for (var d = DateTime(ano, 1, 1); d.year == ano; d = DateTime(d.year, d.month, d.day + 1)) {
      final m = minutos[d] ?? 0;
      final nivel = d.isAfter(soloFecha(hoy))
          ? -1
          : m == 0
          ? 0
          : maxMin == 0
          ? 0
          : (1 + (3 * m / maxMin).floor()).clamp(1, 4);
      r.add(CeldaDia(d, animos[d], m, nivel));
    }
    return r;
  }

  /// Ánimo medio por mes (1..5) de los días apuntados; null si ninguno.
  static List<double?> animoPorMes(Map<DateTime, int> animos, int ano) => [
    for (var mes = 1; mes <= 12; mes++)
      () {
        final v = animos.entries.where((e) => e.key.year == ano && e.key.month == mes).map((e) => e.value).toList();
        return v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
      }(),
  ];
}

// ------------------------------------------------------------------ rueda de la vida

abstract final class RuedaVida {
  static const areas = ['Estudios', 'Salud', 'Deporte', 'Amigos', 'Familia', 'Ocio', 'Descanso', 'Proyectos'];

  /// Las notas (1..10) de un plan «rueda»; las que falten, null.
  static Map<String, int?> notas(Plan? p) => {
    for (final a in areas) a: (p?.datos[a] as num?)?.toInt().clamp(1, 10),
  };

  static double? media(Map<String, int?> n) {
    final v = n.values.whereType<int>().toList();
    return v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
  }

  /// El área más floja (si hay empate, la primera de la lista).
  static String? masFloja(Map<String, int?> n) {
    String? peor;
    for (final a in areas) {
      final v = n[a];
      if (v == null) continue;
      if (peor == null || v < n[peor]!) peor = a;
    }
    return peor;
  }

  /// Lo que ha cambiado respecto al mes anterior: área → diferencia (solo las que cambian).
  static Map<String, int> cambios(Map<String, int?> antes, Map<String, int?> ahora) => {
    for (final a in areas)
      if (antes[a] != null && ahora[a] != null && antes[a] != ahora[a]) a: ahora[a]! - antes[a]!,
  };
}

// ------------------------------------------------------------------ metas de la semana

abstract final class MetasSemana {
  static List<Plan> de(List<Plan> planes, DateTime dia) {
    final c = claveSemana(dia);
    return planes.where((p) => p.tipo == TipoPlan.semana && p.clave == c).toList()..sort((a, b) => a.orden.compareTo(b.orden));
  }

  /// Progreso 0..1 (las metas con [Plan.valor] cuentan por partes: datos['llevas'] de valor).
  static double progreso(List<Plan> metas) {
    if (metas.isEmpty) return 0;
    var suma = 0.0;
    for (final m in metas) {
      if (m.hecho) {
        suma += 1;
      } else if ((m.valor ?? 0) > 0) {
        suma += (((m.datos['llevas'] as num?) ?? 0) / m.valor!).clamp(0, 1);
      }
    }
    return suma / metas.length;
  }

  /// Lo que quedó pendiente la semana pasada (para ofrecer pasarlo a esta, nunca solo).
  static List<Plan> paraPasar(List<Plan> planes, DateTime hoy) {
    final pasada = de(planes, lunesDe(hoy).subtract(const Duration(days: 7)));
    final esta = de(planes, hoy).map((p) => _limpio(p.texto)).toSet();
    return pasada.where((p) => !p.hecho && !esta.contains(_limpio(p.texto))).toList();
  }

  /// Copia una meta a otra semana (con lo que llevabas a cero).
  static Plan pasar(Plan p, DateTime aSemana, String nuevoId, DateTime ahora) => Plan(
    id: nuevoId,
    tipo: TipoPlan.semana,
    clave: claveSemana(aSemana),
    texto: p.texto,
    valor: p.valor,
    datos: {...p.datos, 'llevas': 0, 'viene': p.clave},
    orden: p.orden,
    creado: ahora,
  );
}

// ------------------------------------------------------------------ carta del domingo

/// Lo que pasó en una semana (lo recoge el repositorio de todas las tablas).
class DatosSemana {
  const DatosSemana({
    required this.lunes,
    this.minutosEstudio = 0,
    this.minutosSemanaAnterior = 0,
    this.minutosPorDia = const {},
    this.tareasHechas = 0,
    this.tareasPendientes = 0,
    this.examenesProximos = const [],
    this.top3 = (0, 0),
    this.metas = const [],
    this.habitosCumplidos = 0,
    this.habitosTocaban = 0,
    this.animos = const [],
    this.gimnasio = 0,
    this.cartaAnterior,
  });

  final DateTime lunes;
  final int minutosEstudio;
  final int minutosSemanaAnterior;
  final Map<DateTime, int> minutosPorDia;
  final int tareasHechas;
  final int tareasPendientes;

  /// (título, fecha) de los exámenes de la semana que viene.
  final List<(String, DateTime)> examenesProximos;
  final (int, int) top3;
  final List<Plan> metas;
  final int habitosCumplidos;
  final int habitosTocaban;
  final List<int> animos;

  /// Días de gimnasio (de Nemeus o del hábito).
  final int gimnasio;

  /// La carta que te escribiste el domingo pasado para esta semana.
  final String? cartaAnterior;
}

class CartaDomingo {
  const CartaDomingo({required this.titulo, required this.lineas, this.deTiMismo, required this.pregunta});
  final String titulo;

  /// Frases cortas, de lo bueno a lo que viene (nada de «deberías»).
  final List<String> lineas;
  final String? deTiMismo;

  /// Lo que se te pregunta para la carta de la semana que viene.
  final String pregunta;

  String get texto => [titulo, '', ...lineas, if (deTiMismo != null) ...['', 'Te escribiste: «$deTiMismo»'], '', pregunta].join('\n');
}

abstract final class Carta {
  static const _dias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];

  static String _horas(int min) {
    if (min < 60) return '$min min';
    final h = min ~/ 60;
    final m = min % 60;
    return m == 0 ? '$h h' : '$h h $m min';
  }

  static CartaDomingo escribir(DatosSemana d) {
    final l = <String>[];
    final domingo = d.lunes.add(const Duration(days: 6));
    // estudio
    if (d.minutosEstudio > 0) {
      var s = 'Estudiaste ${_horas(d.minutosEstudio)}';
      if (d.minutosSemanaAnterior > 0) {
        final dif = d.minutosEstudio - d.minutosSemanaAnterior;
        if (dif.abs() >= 15) s += dif > 0 ? ', ${_horas(dif)} más que la semana pasada' : ', ${_horas(-dif)} menos que la semana pasada';
      }
      l.add('$s.');
      if (d.minutosPorDia.isNotEmpty) {
        final mejor = d.minutosPorDia.entries.reduce((a, b) => b.value > a.value ? b : a);
        if (mejor.value > 0) l.add('Tu mejor día fue el ${_dias[mejor.key.weekday - 1]} (${_horas(mejor.value)}).');
      }
    } else {
      l.add('Esta semana no apuntaste estudio. Pasa; la que viene es nueva.');
    }
    // tareas y top 3
    if (d.tareasHechas > 0) l.add('Terminaste ${d.tareasHechas} ${d.tareasHechas == 1 ? 'tarea' : 'tareas'}.');
    final (t3h, t3t) = d.top3;
    if (t3t > 0) l.add('Cumpliste $t3h de $t3t cosas de tus Top 3.');
    // metas de la semana
    if (d.metas.isNotEmpty) {
      final hechas = d.metas.where((m) => m.hecho).length;
      l.add(hechas == d.metas.length ? 'Lograste todas tus metas de la semana.' : 'Lograste $hechas de ${d.metas.length} metas de la semana.');
    }
    if (d.habitosTocaban > 0) l.add('Hábitos: ${(100 * d.habitosCumplidos / d.habitosTocaban).round()} % de los que tocaban.');
    if (d.gimnasio > 0) l.add('Fuiste ${d.gimnasio} ${d.gimnasio == 1 ? 'día' : 'días'} al gimnasio.');
    if (d.animos.isNotEmpty) {
      final media = d.animos.reduce((a, b) => a + b) / d.animos.length;
      l.add(media >= 4 ? 'Fue una buena semana de ánimo.' : media >= 3 ? 'Ánimo normal, ni fu ni fa.' : 'Ha sido una semana dura de ánimo. Cuídate.');
    }
    // lo que viene
    for (final (titulo, fecha) in d.examenesProximos.take(3)) {
      l.add('El ${_dias[fecha.weekday - 1]} ${fecha.day} tienes $titulo.');
    }
    if (d.tareasPendientes > 0) l.add('Quedan ${d.tareasPendientes} ${d.tareasPendientes == 1 ? 'tarea' : 'tareas'} pendientes.');
    return CartaDomingo(
      titulo: 'Tu semana del ${d.lunes.day} al ${domingo.day}',
      lineas: l,
      deTiMismo: (d.cartaAnterior?.trim().isEmpty ?? true) ? null : d.cartaAnterior!.trim(),
      pregunta: '¿Qué le dirías a tu yo del domingo que viene?',
    );
  }

  /// La carta se enseña el domingo desde las 17:00 y el lunes por la mañana.
  static bool tocaEnsenar(DateTime ahora) =>
      (ahora.weekday == DateTime.sunday && ahora.hour >= 17) || (ahora.weekday == DateTime.monday && ahora.hour < 12);

  /// El lunes de la semana que resume (la que acaba el domingo más reciente).
  static DateTime semanaQueResume(DateTime ahora) {
    final l = lunesDe(ahora);
    return ahora.weekday == DateTime.sunday ? l : l.subtract(const Duration(days: 7));
  }
}

String _limpio(String s) => s
    .toLowerCase()
    .replaceAll(RegExp('[áàä]'), 'a')
    .replaceAll(RegExp('[éèë]'), 'e')
    .replaceAll(RegExp('[íìï]'), 'i')
    .replaceAll(RegExp('[óòö]'), 'o')
    .replaceAll(RegExp('[úùü]'), 'u')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();
