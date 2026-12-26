// Los datos del planificador y de la cartera, para las pantallas: el Top 3 de hoy, las metas de
// la semana, la rueda de la vida del mes, la carta del domingo, los bloques de estudio y los
// minutos libres. La lógica está en planificador.dart, cartera.dart y hoy/linea_dia.dart.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferencias.dart';
import '../../core/reloj.dart';
import '../../datos/repositorio.dart';
import '../avisos/planificador.dart' show hoyProvider;
import '../cartera/cartera.dart';
import '../hoy/linea_dia.dart';
import 'planificador.dart';

final _planesStream = StreamProvider<List<Plan>>((ref) => ref.watch(repositorioProvider).verPlanes());

/// Todas las piezas del planificador (sin las borradas).
final planesProvider = Provider<List<Plan>>((ref) => ref.watch(_planesStream).value ?? const []);

/// El Top 3 de hoy, en su orden.
final top3HoyProvider = Provider<List<Plan>>((ref) => Top3.del(ref.watch(planesProvider), ref.watch(hoyProvider)));

/// Las metas de esta semana.
final metasSemanaProvider = Provider<List<Plan>>((ref) => MetasSemana.de(ref.watch(planesProvider), ref.watch(hoyProvider)));

/// La rueda de la vida de este mes (o la del último mes que la rellenaste).
final ruedaProvider = Provider<({Map<String, int?> notas, String? floja, bool deEsteMes})>((ref) {
  final hoy = ref.watch(hoyProvider);
  final ruedas = ref.watch(planesProvider).where((p) => p.tipo == TipoPlan.rueda).toList()
    ..sort((a, b) => b.clave.compareTo(a.clave));
  final p = ruedas.firstOrNull;
  final notas = RuedaVida.notas(p);
  return (notas: notas, floja: RuedaVida.masFloja(notas), deEsteMes: p?.clave == claveMes(hoy));
});

/// Lo que te escribiste el domingo para esta semana (si te escribiste algo).
final cartaDeEstaSemanaProvider = Provider<Plan?>((ref) {
  final clave = claveSemana(ref.watch(hoyProvider));
  return ref.watch(planesProvider).where((p) => p.tipo == TipoPlan.carta && p.clave == clave && p.texto.trim().isNotEmpty).firstOrNull;
});

/// Los bloques de estudio de todos los días.
final bloquesProvider = Provider<List<Plan>>((ref) => [
  for (final p in ref.watch(planesProvider))
    if (p.tipo == BloqueEstudio.tipo) p,
]);

/// Los bloques de estudio de un día.
final bloquesDelDiaProvider = Provider.family<List<BloqueEstudio>, DateTime>(
  (ref, dia) => BloqueEstudio.delDia(ref.watch(bloquesProvider), dia),
);

/// Lo que se puede hacer con el planificador desde las pantallas.
class AccionesPlan {
  AccionesPlan(this.ref);
  final Ref ref;

  Repositorio get _repo => ref.read(repositorioProvider);
  DateTime get _ahora => ref.read(ahoraProvider);

  /// Añade una cosa al Top 3 de hoy (si cabe). Devuelve false si ya hay tres.
  Future<bool> anadirTop3(String texto) async {
    final hoy = ref.read(hoyProvider);
    final lista = Top3.del(ref.read(planesProvider), hoy);
    if (texto.trim().isEmpty || lista.length >= Top3.maximo) return false;
    await _repo.guardarPlan(Plan(
      id: nuevoId(),
      tipo: TipoPlan.top3,
      clave: claveDia(hoy),
      texto: texto.trim(),
      orden: lista.length,
      creado: _ahora,
    ));
    return true;
  }

  Future<void> marcar(Plan p, bool hecho) => _repo.guardarPlan(p.copyWith(hecho: hecho));

  Future<void> borrar(Plan p) => _repo.borrarPlan(p.id);

  /// Pone un bloque de estudio (o lo cambia, si ya existe con ese id).
  Future<void> guardarBloque(BloqueEstudio b) => _repo.guardarPlan(b.aPlan(_ahora));

  Future<void> borrarBloque(String id) => _repo.borrarPlan(id);

  /// Copia los bloques de la semana que empieza en [lunes] a la siguiente (sin hacer y con ids
  /// nuevos). Los que ya estén puestos allí a la misma hora no se repiten. Devuelve cuántos copia.
  Future<int> copiarSemana(DateTime lunes) async {
    var copiados = 0;
    for (var i = 0; i < 7; i++) {
      final dia = DateTime(lunes.year, lunes.month, lunes.day + i);
      final destino = DateTime(lunes.year, lunes.month, lunes.day + i + 7);
      final ya = {for (final b in ref.read(bloquesDelDiaProvider(destino))) b.inicio};
      for (final b in ref.read(bloquesDelDiaProvider(dia))) {
        if (ya.contains(b.inicio)) continue;
        await guardarBloque(
          BloqueEstudio(id: nuevoId(), dia: destino, inicio: b.inicio, minutos: b.minutos, asignaturaId: b.asignaturaId, titulo: b.titulo, orden: b.orden),
        );
        copiados++;
      }
    }
    return copiados;
  }

  /// La carta para el domingo que viene (la semana siguiente a [hoy]).
  Future<void> escribirCarta(String texto) async {
    final hoy = ref.read(hoyProvider);
    final clave = claveSemana(DateTime(hoy.year, hoy.month, hoy.day + 7));
    final ya = ref.read(planesProvider).where((p) => p.tipo == TipoPlan.carta && p.clave == clave).firstOrNull;
    await _repo.guardarPlan(
      ya?.copyWith(texto: texto) ?? Plan(id: nuevoId(), tipo: TipoPlan.carta, clave: clave, texto: texto, creado: _ahora),
    );
  }
}

final accionesPlanProvider = Provider<AccionesPlan>(AccionesPlan.new);

// ------------------------------------------------------------------ cartera

final _movimientosStream = StreamProvider<List<MovimientoCartera>>((ref) => ref.watch(repositorioProvider).verMovimientos());
final _sesionesCarteraStream = StreamProvider<List<SesionGanada>>((ref) => ref.watch(repositorioProvider).verSesionesParaCartera());

const _claveReglas = 'cartera.reglas';

/// Las reglas de la cartera (cuánto estudio por minuto libre, el tope del día...).
class ReglasCarteraNotifier extends Notifier<ReglasCartera> {
  @override
  ReglasCartera build() {
    final texto = ref.read(preferenciasProvider).getString(_claveReglas);
    if (texto == null) return const ReglasCartera();
    try {
      return ReglasCartera.deJson((jsonDecode(texto) as Map).cast<String, Object?>());
    } on Object {
      return const ReglasCartera();
    }
  }

  void poner(ReglasCartera r) {
    state = r;
    ref.read(preferenciasProvider).setString(_claveReglas, jsonEncode(r.aJson()));
  }
}

final reglasCarteraProvider = NotifierProvider<ReglasCarteraNotifier, ReglasCartera>(ReglasCarteraNotifier.new);

/// Los minutos libres que tienes ahora (lo estudiado → minutos para las redes).
final estadoCarteraProvider = Provider<EstadoCartera>((ref) {
  return Cartera.estado(
    ref.watch(_sesionesCarteraStream).value ?? const [],
    ref.watch(_movimientosStream).value ?? const [],
    ref.watch(reglasCarteraProvider),
    ref.watch(ahoraProvider),
  );
});

/// Lo que da un bloque de [minutos] (teniendo en cuenta lo que queda por ganar hoy).
final ganaCarteraProvider = Provider.family<int, int>((ref, minutos) {
  final e = ref.watch(estadoCarteraProvider);
  final r = ref.watch(reglasCarteraProvider);
  final g = Cartera.creditos(minutos, r);
  return g > e.puedeGanarHoy ? e.puedeGanarHoy : g;
});
