import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/preferencias.dart';
import '../../datos/repositorio.dart';
import '../avisos/planificador.dart';
import '../habitos/habitos_provider.dart';
import '../habitos/modelos.dart';
import '../notas/notas_provider.dart';
import '../pomodoro/modelos.dart';
import '../pomodoro/pomodoro_provider.dart';
import '../temario/modelos.dart';
import '../temario/temario_provider.dart';
import 'modelos.dart';

// =================== Datos ===================

final _suenosStream = StreamProvider<List<Sueno>>((ref) => ref.watch(repositorioProvider).verSuenos());

/// Noches apuntadas, de la más reciente a la más antigua.
final suenosProvider = Provider<List<Sueno>>((ref) => ref.watch(_suenosStream).value ?? const []);

final _todasSesiones =
    StreamProvider<List<SesionEstudio>>((ref) => ref.watch(repositorioProvider).verSesiones(desde: DateTime(2000)));

/// Todo lo estudiado desde siempre (para el mapa del año y los logros).
final todasSesionesProvider = Provider<List<SesionEstudio>>((ref) => ref.watch(_todasSesiones).value ?? const []);

/// Minutos estudiados cada día.
Map<DateTime, int> minutosPorDia(List<SesionEstudio> sesiones) {
  final m = <DateTime, int>{};
  for (final s in sesiones) {
    final d = soloFecha(s.inicio);
    m[d] = (m[d] ?? 0) + s.minutos;
  }
  return m;
}

// =================== Agua ===================

class AjustesAgua {
  const AjustesAgua({this.activo = false, this.objetivo = 8, this.cadaMinutos = 120, this.desde = 9 * 60, this.hasta = 21 * 60});

  /// Recordatorios activados.
  final bool activo;

  /// Vasos al día.
  final int objetivo;
  final int cadaMinutos;
  final int desde;
  final int hasta;

  AjustesAgua copyWith({bool? activo, int? objetivo, int? cadaMinutos, int? desde, int? hasta}) => AjustesAgua(
        activo: activo ?? this.activo,
        objetivo: objetivo ?? this.objetivo,
        cadaMinutos: cadaMinutos ?? this.cadaMinutos,
        desde: desde ?? this.desde,
        hasta: hasta ?? this.hasta,
      );

  Map<String, Object> toJson() =>
      {'activo': activo, 'objetivo': objetivo, 'cada': cadaMinutos, 'desde': desde, 'hasta': hasta};

  static AjustesAgua fromJson(Map<String, dynamic> j) => AjustesAgua(
        activo: j['activo'] as bool? ?? false,
        objetivo: j['objetivo'] as int? ?? 8,
        cadaMinutos: j['cada'] as int? ?? 120,
        desde: j['desde'] as int? ?? 9 * 60,
        hasta: j['hasta'] as int? ?? 21 * 60,
      );
}

class Agua {
  const Agua({required this.ajustes, required this.vasos});

  final AjustesAgua ajustes;

  /// { día: vasos bebidos }.
  final Map<DateTime, int> vasos;

  int vasosDe(DateTime dia) => vasos[soloFecha(dia)] ?? 0;
}

class AguaNotifier extends Notifier<Agua> {
  static const _clave = 'bienestar.agua';

  @override
  Agua build() {
    final texto = ref.watch(preferenciasProvider).getString(_clave);
    if (texto == null) return const Agua(ajustes: AjustesAgua(), vasos: {});
    try {
      final j = jsonDecode(texto) as Map<String, dynamic>;
      return Agua(
        ajustes: AjustesAgua.fromJson(j['ajustes'] as Map<String, dynamic>? ?? const {}),
        vasos: {
          for (final e in (j['vasos'] as Map? ?? const {}).entries)
            ?DateTime.tryParse('${e.key}'): e.value as int,
        },
      );
    } on Object {
      return const Agua(ajustes: AjustesAgua(), vasos: {});
    }
  }

  void _guardar(Agua a) {
    // Solo los últimos 90 días.
    final limite = ref.read(hoyProvider).subtract(const Duration(days: 90));
    final vasos = {
      for (final e in a.vasos.entries)
        if (e.key.isAfter(limite)) e.key: e.value,
    };
    state = Agua(ajustes: a.ajustes, vasos: vasos);
    ref.read(preferenciasProvider).setString(
          _clave,
          jsonEncode({
            'ajustes': a.ajustes.toJson(),
            'vasos': {for (final e in vasos.entries) Sueno.idDe(e.key): e.value},
          }),
        );
  }

  void cambiarAjustes(AjustesAgua ajustes) => _guardar(Agua(ajustes: ajustes, vasos: state.vasos));

  void sumar(DateTime dia, int cuantos) {
    final d = soloFecha(dia);
    final n = (state.vasosDe(d) + cuantos).clamp(0, 30);
    _guardar(Agua(ajustes: state.ajustes, vasos: {...state.vasos, d: n}));
  }
}

final aguaProvider = NotifierProvider<AguaNotifier, Agua>(AguaNotifier.new);

// =================== Retos semanales ===================

/// Un reto: cumplir algo [objetivo] días de la semana. Si es [manual], lo marcas tú.
class Reto {
  const Reto(this.id, this.titulo, this.icono, this.objetivo, {this.manual = false});

  final String id;
  final String titulo;
  final IconData icono;
  final int objetivo;
  final bool manual;
}

const retos = [
  Reto('estudio', 'Estudia al menos 25 minutos 5 días', Symbols.timer_rounded, 5),
  Reto('sinMovil', '5 noches sin móvil antes de dormir', Symbols.phonelink_off_rounded, 5, manual: true),
  // Los hábitos viven en Kosmia: su reto solo sale si vuelven a Glaux.
  if (habitosEnGlaux) Reto('habitos', 'Cumple todos tus hábitos 4 días', Symbols.local_fire_department_rounded, 4),
  Reto('dormir', 'Duerme 8 horas 4 noches', Symbols.bedtime_rounded, 4),
  Reto('agua', 'Bebe tus vasos de agua 5 días', Symbols.water_drop_rounded, 5),
  Reto('deporte', 'Haz deporte 3 días', Symbols.directions_run_rounded, 3, manual: true),
  Reto('leer', 'Lee 20 minutos 5 días', Symbols.auto_stories_rounded, 5, manual: true),
  Reto('temario', 'Estudia un tema nuevo del temario 3 días', Symbols.menu_book_rounded, 3),
];

Reto? retoPorId(String? id) => retos.where((r) => r.id == id).firstOrNull;

class RetoSemana {
  const RetoSemana({required this.lunes, required this.id, this.marcas = const {}});

  final DateTime lunes;
  final String id;

  /// Días marcados a mano (en los retos manuales).
  final Set<DateTime> marcas;

  Reto get reto => retoPorId(id)!;

  Map<String, Object> toJson() => {
        'lunes': Sueno.idDe(lunes),
        'id': id,
        'marcas': [for (final m in marcas) Sueno.idDe(m)],
      };

  static RetoSemana? fromJson(Map<String, dynamic> j) {
    final lunes = DateTime.tryParse('${j['lunes']}');
    final id = j['id'] as String?;
    if (lunes == null || retoPorId(id) == null) return null;
    return RetoSemana(
      lunes: lunes,
      id: id!,
      marcas: {for (final m in j['marcas'] as List? ?? const []) ?DateTime.tryParse('$m')},
    );
  }
}

class EstadoRetos {
  const EstadoRetos({this.actual, this.completados = 0});

  final RetoSemana? actual;

  /// Retos completados en semanas anteriores.
  final int completados;
}

class RetosNotifier extends Notifier<EstadoRetos> {
  static const _clave = 'bienestar.retos';

  @override
  EstadoRetos build() {
    final texto = ref.watch(preferenciasProvider).getString(_clave);
    if (texto == null) return const EstadoRetos();
    try {
      final j = jsonDecode(texto) as Map<String, dynamic>;
      return EstadoRetos(
        actual: j['actual'] == null ? null : RetoSemana.fromJson(j['actual'] as Map<String, dynamic>),
        completados: j['completados'] as int? ?? 0,
      );
    } on Object {
      return const EstadoRetos();
    }
  }

  void _guardar(EstadoRetos e) {
    state = e;
    ref.read(preferenciasProvider).setString(
          _clave,
          jsonEncode({'actual': e.actual?.toJson(), 'completados': e.completados}),
        );
  }

  /// Elige el reto de esta semana. Si el de la semana pasada se completó, cuenta.
  void elegir(String id, {required bool anteriorCompletado}) {
    final lunes = lunesDe(ref.read(hoyProvider));
    final anterior = state.actual;
    final suma = anterior != null && anterior.lunes.isBefore(lunes) && anteriorCompletado ? 1 : 0;
    _guardar(EstadoRetos(actual: RetoSemana(lunes: lunes, id: id), completados: state.completados + suma));
  }

  void marcar(DateTime dia, bool hecho) {
    final a = state.actual;
    if (a == null) return;
    final d = soloFecha(dia);
    final marcas = {...a.marcas};
    hecho ? marcas.add(d) : marcas.remove(d);
    _guardar(EstadoRetos(actual: RetoSemana(lunes: a.lunes, id: a.id, marcas: marcas), completados: state.completados));
  }

  void quitar() => _guardar(EstadoRetos(completados: state.completados));
}

final retosProvider = NotifierProvider<RetosNotifier, EstadoRetos>(RetosNotifier.new);

/// Qué días de la semana del reto se ha cumplido (a mano o con los datos de la app).
Set<DateTime> diasCumplidos(
  RetoSemana r, {
  required Map<DateTime, int> minutos,
  required List<Habito> habitos,
  required List<Sueno> suenos,
  required Agua agua,
  required List<Tema> temas,
}) {
  final dias = [for (var i = 0; i < 7; i++) DateTime(r.lunes.year, r.lunes.month, r.lunes.day + i)];
  bool cumple(DateTime d) => switch (r.id) {
        'estudio' => (minutos[d] ?? 0) >= 25,
        'habitos' => habitos.any((h) => h.tocaEl(d)) && habitos.where((h) => h.tocaEl(d)).every((h) => h.hechoEl(d)),
        'dormir' => suenos.any((s) => s.fecha == d && s.minutos >= 8 * 60),
        'agua' => agua.vasosDe(d) >= agua.ajustes.objetivo,
        'temario' => temas.any((t) => t.estudiadoEn == d),
        _ => r.marcas.contains(d),
      };
  return {for (final d in dias) if (cumple(d)) d};
}

/// Días cumplidos del reto de esta semana (null si no hay reto).
final progresoRetoProvider = Provider<Set<DateTime>?>((ref) {
  final r = ref.watch(retosProvider).actual;
  if (r == null) return null;
  return diasCumplidos(
    r,
    minutos: minutosPorDia(ref.watch(todasSesionesProvider)),
    habitos: ref.watch(habitosVisiblesProvider),
    suenos: ref.watch(suenosProvider),
    agua: ref.watch(aguaProvider),
    temas: ref.watch(temasProvider),
  );
});

// =================== Logros ===================

class Logro {
  const Logro({
    required this.id,
    required this.titulo,
    required this.descripcion,
    required this.icono,
    required this.actual,
    required this.meta,
  });

  final String id;
  final String titulo;
  final String descripcion;
  final IconData icono;
  final int actual;
  final int meta;

  bool get conseguido => actual >= meta;
  double get progreso => (actual / meta).clamp(0.0, 1.0);
}

class DatosLogros {
  const DatosLogros({
    required this.minutosPorDia,
    required this.sesiones,
    required this.objetivoDiario,
    required this.mejorRachaHabito,
    required this.temasDominados,
    required this.mejorNota,
    required this.retosCompletados,
    required this.nochesDeOcho,
    required this.diasAgua,
  });

  final Map<DateTime, int> minutosPorDia;
  final int sesiones;
  final int objetivoDiario;
  final int mejorRachaHabito;
  final int temasDominados;
  final double? mejorNota;
  final int retosCompletados;

  /// Mejor racha de noches seguidas durmiendo 8 h o más.
  final int nochesDeOcho;

  /// Días que has llegado a tus vasos de agua.
  final int diasAgua;
}

List<Logro> calcularLogros(DatosLogros d) {
  final horas = d.minutosPorDia.values.fold(0, (a, b) => a + b) ~/ 60;
  final rachaEstudio = mejorRachaDias(d.minutosPorDia.keys.toSet());
  final diasObjetivo = d.objetivoDiario <= 0 ? 0 : d.minutosPorDia.values.where((m) => m >= d.objetivoDiario).length;
  return [
    Logro(id: 'primerBloque', titulo: 'Primer bloque', descripcion: 'Termina tu primer Pomodoro', icono: Symbols.timer_rounded, actual: d.sesiones, meta: 1),
    Logro(id: 'horas10', titulo: '10 horas', descripcion: 'Estudia 10 horas en total', icono: Symbols.hourglass_bottom_rounded, actual: horas, meta: 10),
    Logro(id: 'horas50', titulo: '50 horas', descripcion: 'Estudia 50 horas en total', icono: Symbols.hourglass_top_rounded, actual: horas, meta: 50),
    Logro(id: 'horas100', titulo: '100 horas', descripcion: 'Estudia 100 horas en total', icono: Symbols.workspace_premium_rounded, actual: horas, meta: 100),
    Logro(id: 'rachaEstudio7', titulo: 'Una semana sin parar', descripcion: 'Estudia 7 días seguidos', icono: Symbols.calendar_month_rounded, actual: rachaEstudio, meta: 7),
    Logro(id: 'rachaEstudio30', titulo: 'Un mes sin parar', descripcion: 'Estudia 30 días seguidos', icono: Symbols.event_available_rounded, actual: rachaEstudio, meta: 30),
    Logro(id: 'objetivo5', titulo: 'Cumplidor', descripcion: 'Cumple tu objetivo de estudio 5 días', icono: Symbols.flag_rounded, actual: diasObjetivo, meta: 5),
    if (habitosEnGlaux) ...[
      Logro(id: 'habito7', titulo: 'Buena costumbre', descripcion: 'Racha de 7 días en un hábito', icono: Symbols.local_fire_department_rounded, actual: d.mejorRachaHabito, meta: 7),
      Logro(id: 'habito30', titulo: 'Imparable', descripcion: 'Racha de 30 días en un hábito', icono: Symbols.bolt_rounded, actual: d.mejorRachaHabito, meta: 30),
    ],
    Logro(id: 'temas10', titulo: 'Temario dominado', descripcion: 'Domina 10 temas (con sus 3 repasos)', icono: Symbols.verified_rounded, actual: d.temasDominados, meta: 10),
    Logro(id: 'nota10', titulo: '¡Un 10!', descripcion: 'Saca un 10 en algo', icono: Symbols.star_rounded, actual: (d.mejorNota ?? 0) >= 10 ? 1 : 0, meta: 1),
    Logro(id: 'reto1', titulo: 'Retador', descripcion: 'Completa un reto semanal', icono: Symbols.emoji_events_rounded, actual: d.retosCompletados, meta: 1),
    Logro(id: 'reto5', titulo: 'Campeón', descripcion: 'Completa 5 retos semanales', icono: Symbols.military_tech_rounded, actual: d.retosCompletados, meta: 5),
    Logro(id: 'dormir7', titulo: 'Bella durmiente', descripcion: '7 noches seguidas de 8 horas', icono: Symbols.bedtime_rounded, actual: d.nochesDeOcho, meta: 7),
    Logro(id: 'agua7', titulo: 'Hidratado', descripcion: 'Bebe tus vasos de agua 7 días', icono: Symbols.water_drop_rounded, actual: d.diasAgua, meta: 7),
  ];
}

final logrosProvider = Provider<List<Logro>>((ref) {
  final minutos = minutosPorDia(ref.watch(todasSesionesProvider));
  final habitos = ref.watch(habitosVisiblesProvider);
  final retos = ref.watch(retosProvider);
  final agua = ref.watch(aguaProvider);
  final actual = ref.watch(progresoRetoProvider);
  final retoActualHecho = retos.actual != null && actual != null && actual.length >= retos.actual!.reto.objetivo ? 1 : 0;
  final notas = ref.watch(notasProvider);
  return calcularLogros(DatosLogros(
    minutosPorDia: minutos,
    sesiones: ref.watch(todasSesionesProvider).length,
    objetivoDiario: ref.watch(ajustesPomodoroProvider).objetivoDiario,
    mejorRachaHabito: habitos.fold(0, (m, h) => h.mejorRacha() > m ? h.mejorRacha() : m),
    temasDominados: ref.watch(temasProvider).where((t) => t.estado == EstadoTema.repasado).length,
    mejorNota: notas.isEmpty ? null : notas.map((n) => n.valor).reduce((a, b) => a > b ? a : b),
    retosCompletados: retos.completados + retoActualHecho,
    nochesDeOcho: mejorRachaDias({for (final s in ref.watch(suenosProvider)) if (s.minutos >= 8 * 60) s.fecha}),
    diasAgua: agua.vasos.entries.where((e) => e.value >= agua.ajustes.objetivo).length,
  ));
});

/// Logros conseguidos que aún no has visto (para felicitarte en Hoy).
class LogrosVistosNotifier extends Notifier<Set<String>> {
  static const _clave = 'bienestar.logrosVistos';

  @override
  Set<String> build() => {...?ref.watch(preferenciasProvider).getStringList(_clave)};

  void marcarVistos(Iterable<String> ids) {
    state = {...state, ...ids};
    ref.read(preferenciasProvider).setStringList(_clave, state.toList());
  }
}

final logrosVistosProvider = NotifierProvider<LogrosVistosNotifier, Set<String>>(LogrosVistosNotifier.new);

final logrosNuevosProvider = Provider<List<Logro>>((ref) {
  final vistos = ref.watch(logrosVistosProvider);
  return ref.watch(logrosProvider).where((l) => l.conseguido && !vistos.contains(l.id)).toList();
});
