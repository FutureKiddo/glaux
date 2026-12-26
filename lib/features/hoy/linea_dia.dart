// «Tu día» de Glaux: todo lo de un día en una sola línea de tiempo. Las clases van juntas
// en un bloque («En clase · 08:30 – 14:30»); después, los bloques de estudio que te pones,
// las extraescolares, los hábitos con hora y lo que ya estudiaste aunque no lo tuvieras puesto.
//
// Los bloques de estudio se guardan como planes (tipo «bloque», clave = el día), así no hace
// falta otra tabla. Aquí todo es lógica pura, para probarla sin base de datos.
import '../../core/formato.dart';
import '../habitos/modelos.dart';
import '../horario/modelos.dart';
import '../planificador/planificador.dart';
import '../pomodoro/modelos.dart';

/// Un rato de estudio que te pones en el día («Historia · resumen del tema 3», de 20:00 a 20:50).
class BloqueEstudio {
  const BloqueEstudio({
    required this.id,
    required this.dia,
    required this.inicio,
    required this.minutos,
    this.asignaturaId,
    this.titulo = '',
    this.hecho = false,
    this.orden = 0,
  });

  final String id;
  final DateTime dia;

  /// Minutos desde medianoche.
  final int inicio;
  final int minutos;
  final String? asignaturaId;

  /// Lo que vas a hacer («ejercicios 4 a 9»). Puede ir vacío.
  final String titulo;
  final bool hecho;
  final int orden;

  int get fin => inicio + minutos;

  static const tipo = 'bloque';

  /// Lo más largo que puede durar un bloque (luego, otro).
  static const maximo = 180;

  static BloqueEstudio? dePlan(Plan p) {
    if (p.tipo != tipo) return null;
    final dia = fechaDeClave(p.clave);
    final inicio = (p.datos['inicio'] as num?)?.toInt();
    final minutos = (p.datos['minutos'] as num?)?.toInt();
    if (dia == null || inicio == null || minutos == null) return null;
    return BloqueEstudio(
      id: p.id,
      dia: dia,
      inicio: inicio.clamp(0, 24 * 60 - 5),
      minutos: minutos.clamp(5, maximo),
      asignaturaId: p.datos['asignatura'] as String?,
      titulo: p.texto,
      hecho: p.hecho,
      orden: p.orden,
    );
  }

  Plan aPlan(DateTime creado) => Plan(
    id: id,
    tipo: tipo,
    clave: claveDia(dia),
    texto: titulo,
    datos: {'inicio': inicio, 'minutos': minutos, 'asignatura': ?asignaturaId},
    hecho: hecho,
    orden: orden,
    creado: creado,
  );

  BloqueEstudio copyWith({int? inicio, int? minutos, String? Function()? asignaturaId, String? titulo, bool? hecho}) => BloqueEstudio(
    id: id,
    dia: dia,
    inicio: inicio ?? this.inicio,
    minutos: minutos ?? this.minutos,
    asignaturaId: asignaturaId != null ? asignaturaId() : this.asignaturaId,
    titulo: titulo ?? this.titulo,
    hecho: hecho ?? this.hecho,
    orden: orden,
  );

  /// Los bloques de un día, por hora.
  static List<BloqueEstudio> delDia(List<Plan> planes, DateTime dia) {
    final c = claveDia(dia);
    return [
      for (final p in planes)
        if (p.tipo == tipo && p.clave == c) ?dePlan(p),
    ]..sort((a, b) => a.inicio != b.inicio ? a.inicio.compareTo(b.inicio) : a.orden.compareTo(b.orden));
  }

  /// La primera hora libre para un bloque nuevo de [minutos] a partir de [desde] (sin pisar clases
  /// ni otros bloques), redondeada al cuarto de hora. null si no cabe antes de medianoche.
  static int? huecoLibre(List<(int, int)> ocupado, int desde, int minutos) {
    var t = ((desde + 14) ~/ 15) * 15;
    final ordenado = [...ocupado]..sort((a, b) => a.$1.compareTo(b.$1));
    for (final (i, f) in ordenado) {
      if (t + minutos <= i) break;
      if (f > t) t = ((f + 14) ~/ 15) * 15;
    }
    return t + minutos <= 24 * 60 ? t : null;
  }
}

enum TipoEnLinea {
  /// Todas las clases del día juntas.
  clases,

  /// Un bloque de estudio que te pusiste.
  bloque,

  /// Lo que estudiaste sin tenerlo puesto (una sesión del Pomodoro).
  sesion,

  /// Una extraescolar (academia, deporte...).
  actividad,

  /// Un hábito con hora.
  habito,
}

/// Una cosa en la línea del día.
class EnLinea {
  const EnLinea({
    required this.tipo,
    required this.inicio,
    required this.fin,
    required this.titulo,
    this.detalle,
    this.colorId,
    this.asignaturaId,
    this.id,
    this.hecho = false,
    this.siguiente = false,
    this.ahora = false,
    this.asignaturas = const [],
  });

  final TipoEnLinea tipo;
  final int inicio;
  final int fin;
  final String titulo;
  final String? detalle;
  final String? colorId;
  final String? asignaturaId;

  /// El id del bloque, la actividad o el hábito.
  final String? id;
  final bool hecho;

  /// Lo próximo que toca (sale en olivo, con su botón para empezar).
  final bool siguiente;

  /// Está pasando ahora mismo.
  final bool ahora;

  /// En el bloque de clases: las asignaturas del día, en orden y sin repetir.
  final List<Asignatura> asignaturas;

  int get minutos => fin - inicio;
}

class LineaDelDia {
  const LineaDelDia({required this.dia, required this.elementos, required this.clases, required this.bloques, required this.minutoAhora});

  final DateTime dia;
  final List<EnLinea> elementos;
  final int clases;
  final int bloques;

  /// Minuto de ahora si [dia] es hoy (para la raya de «ahora»); null si es otro día.
  final int? minutoAhora;

  /// Lo de después de clase (lo que va en la línea de horas).
  List<EnLinea> get despues => elementos.where((e) => e.tipo != TipoEnLinea.clases).toList();
  EnLinea? get bloqueClases => elementos.where((e) => e.tipo == TipoEnLinea.clases).firstOrNull;
  EnLinea? get siguiente => elementos.where((e) => e.siguiente).firstOrNull;

  /// «6 clases y 3 bloques de estudio», «Sin clase · 1 bloque de estudio», «Nada apuntado».
  String get resumen {
    String n(int k, String uno, String varios) => k == 1 ? '1 $uno' : '$k $varios';
    final partes = [
      if (clases > 0) n(clases, 'clase', 'clases'),
      if (bloques > 0) n(bloques, 'bloque de estudio', 'bloques de estudio'),
    ];
    if (partes.isEmpty) return 'Nada apuntado';
    if (clases == 0) return 'Sin clase · ${partes.single}';
    return partes.join(' y ');
  }

  /// Primera hora de la línea (en punto): la de después de clase o lo primero que haya.
  int get desde {
    final d = despues;
    final finClases = bloqueClases?.fin;
    final primero = d.isEmpty ? null : d.map((e) => e.inicio).reduce((a, b) => a < b ? a : b);
    final base = switch ((finClases, primero)) {
      (null, null) => 16 * 60,
      // Tras las clases, desde la hora en punto siguiente (lo de antes ya está en la tarjeta de clases).
      (final f?, null) => ((f + 59) ~/ 60) * 60,
      (null, final p?) => p,
      (final f?, final p?) => p < f ? p : ((f + 59) ~/ 60) * 60,
    };
    return (base ~/ 60) * 60;
  }

  /// Última hora de la línea (en punto): al menos 4 horas después de [desde] y nunca más de medianoche.
  int get hasta {
    final d = despues;
    final ultimo = d.isEmpty ? desde : d.map((e) => e.fin).reduce((a, b) => a > b ? a : b);
    final h = (((ultimo + 59) ~/ 60) * 60).clamp(desde + 4 * 60, 24 * 60);
    return h < desde + 60 ? desde + 60 : h;
  }
}

/// Arma la línea de [dia] con todo lo que hay.
LineaDelDia lineaDelDia({
  required DateTime dia,
  required DateTime ahora,
  required Horario horario,
  required List<BloqueEstudio> bloques,
  required List<Actividad> actividades,
  required List<Habito> habitos,
  required List<SesionEstudio> sesiones,
}) {
  final fecha = soloFecha(dia);
  final esHoy = fecha == soloFecha(ahora);
  final minuto = ahora.hour * 60 + ahora.minute;
  final elementos = <EnLinea>[];

  // ---------- Las clases, en un solo bloque ----------
  final clases = horario.esDiaSinClase(fecha) ? const <ClaseHorario>[] : horario.clasesDelDia(fecha);
  if (clases.isNotEmpty) {
    final vistas = <String>{};
    final asignaturas = [
      for (final c in clases)
        if (vistas.add(c.asignaturaId)) horario.asignatura(c.asignaturaId),
    ];
    final i = clases.first.inicio;
    final f = clases.last.fin;
    elementos.add(EnLinea(
      tipo: TipoEnLinea.clases,
      inicio: i,
      fin: f,
      titulo: 'En clase',
      detalle: '${hora(i)} – ${hora(f)}',
      asignaturas: asignaturas,
      hecho: esHoy ? minuto >= f : fecha.isBefore(soloFecha(ahora)),
      ahora: esHoy && minuto >= i && minuto < f,
    ));
  }

  // ---------- Los bloques de estudio ----------
  final sesionesDelDia = [for (final s in sesiones) if (soloFecha(s.inicio) == fecha) s];
  final usadas = <SesionEstudio>{};
  for (final b in bloques.where((b) => soloFecha(b.dia) == fecha)) {
    // Un bloque se da por hecho si lo marcaste o si estudiaste esa asignatura en su rato.
    final cubre = sesionesDelDia.where((s) {
      final si = s.inicio.hour * 60 + s.inicio.minute;
      final sf = si + s.minutos;
      final misma = b.asignaturaId == null || s.asignaturaId == b.asignaturaId;
      return misma && si < b.fin + 10 && sf > b.inicio - 10;
    }).toList();
    usadas.addAll(cubre);
    final nombre = b.asignaturaId == null ? null : horario.asignatura(b.asignaturaId!).nombre;
    elementos.add(EnLinea(
      tipo: TipoEnLinea.bloque,
      inicio: b.inicio,
      fin: b.fin,
      // La asignatura de título y lo que vas a hacer de detalle (o eso de título, si no hay asignatura).
      titulo: nombre ?? b.titulo.ifEmpty('Estudiar'),
      detalle: nombre != null && b.titulo.isNotEmpty ? b.titulo : null,
      colorId: b.asignaturaId == null ? null : horario.asignatura(b.asignaturaId!).colorId,
      asignaturaId: b.asignaturaId,
      id: b.id,
      hecho: b.hecho || cubre.isNotEmpty,
      ahora: esHoy && minuto >= b.inicio && minuto < b.fin,
    ));
  }

  // ---------- Lo que estudiaste sin tenerlo puesto ----------
  for (final s in sesionesDelDia.where((s) => !usadas.contains(s))) {
    final si = s.inicio.hour * 60 + s.inicio.minute;
    // Las de clase (p. ej. un examen corregido en el insti) no se ponen encima de las clases.
    if (clases.isNotEmpty && si >= clases.first.inicio && si < clases.last.fin) continue;
    final a = s.asignaturaId == null ? null : horario.asignatura(s.asignaturaId!);
    elementos.add(EnLinea(
      tipo: TipoEnLinea.sesion,
      inicio: si,
      fin: si + s.minutos,
      titulo: a?.nombre ?? 'Estudio',
      detalle: '${s.minutos} min estudiados',
      colorId: a?.colorId,
      asignaturaId: s.asignaturaId,
      id: s.id,
      hecho: true,
    ));
  }

  // ---------- Extraescolares y hábitos con hora ----------
  for (final a in actividades.where((a) => a.tocaEl(fecha))) {
    elementos.add(EnLinea(
      tipo: TipoEnLinea.actividad,
      inicio: a.inicio,
      fin: a.fin,
      titulo: a.nombre,
      detalle: a.lugar,
      colorId: a.colorId,
      id: a.id,
      hecho: esHoy ? minuto >= a.fin : fecha.isBefore(soloFecha(ahora)),
      ahora: esHoy && minuto >= a.inicio && minuto < a.fin,
    ));
  }
  for (final h in habitos.where((h) => h.hora != null && h.tocaEl(fecha))) {
    elementos.add(EnLinea(
      tipo: TipoEnLinea.habito,
      inicio: h.hora!,
      fin: h.hora! + 20,
      titulo: h.nombre,
      detalle: 'Hábito',
      id: h.id,
      hecho: h.hechoEl(fecha),
    ));
  }

  elementos.sort((a, b) => a.inicio != b.inicio ? a.inicio.compareTo(b.inicio) : a.tipo.index.compareTo(b.tipo.index));

  // ---------- Lo siguiente (solo hoy): el primer bloque o actividad sin hacer que no ha acabado ----------
  if (esHoy) {
    final i = elementos.indexWhere(
      (e) => !e.hecho && e.fin > minuto && (e.tipo == TipoEnLinea.bloque || e.tipo == TipoEnLinea.actividad),
    );
    if (i >= 0) elementos[i] = _conSiguiente(elementos[i]);
  }

  return LineaDelDia(
    dia: fecha,
    elementos: elementos,
    clases: clases.length,
    bloques: elementos.where((e) => e.tipo == TipoEnLinea.bloque).length,
    minutoAhora: esHoy ? minuto : null,
  );
}

EnLinea _conSiguiente(EnLinea e) => EnLinea(
  tipo: e.tipo,
  inicio: e.inicio,
  fin: e.fin,
  titulo: e.titulo,
  detalle: e.detalle,
  colorId: e.colorId,
  asignaturaId: e.asignaturaId,
  id: e.id,
  hecho: e.hecho,
  siguiente: true,
  ahora: e.ahora,
  asignaturas: e.asignaturas,
);

extension on String {
  String ifEmpty(String otro) => isEmpty ? otro : this;
}
