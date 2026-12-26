// Ayudas para los días de examen:
//  - Qué llevar (checklist): la lista es tuya y se marca para cada examen.
//  - Modo "semana de exámenes": Hoy solo enseña lo que toca estudiar.
//  - Qué tal te ha salido: lo que crees que sacarás frente a la nota real.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formato.dart';
import '../../core/preferencias.dart';
import '../avisos/planificador.dart';
import 'examenes_provider.dart';
import 'modelos.dart';

// =================== Qué llevar ===================

const listaLlevarPorDefecto = ['Bolígrafos (azul y negro)', 'Lápiz y goma', 'Calculadora', 'DNI', 'Agua'];

class LlevarExamenes {
  const LlevarExamenes({required this.lista, required this.hechos});

  /// Lo que hay que llevar (igual para todos los exámenes).
  final List<String> lista;

  /// { id del examen: cosas ya preparadas }.
  final Map<String, Set<String>> hechos;

  Set<String> hechosDe(String examenId) => hechos[examenId] ?? const {};

  bool todoListo(String examenId) => lista.every(hechosDe(examenId).contains);
}

class LlevarExamenesNotifier extends Notifier<LlevarExamenes> {
  static const _claveLista = 'examenes.llevar';
  static const _claveHechos = 'examenes.llevarHechos';

  @override
  LlevarExamenes build() {
    final prefs = ref.watch(preferenciasProvider);
    List<String> lista = listaLlevarPorDefecto;
    final hechos = <String, Set<String>>{};
    try {
      final l = prefs.getString(_claveLista);
      if (l != null) lista = [for (final x in jsonDecode(l) as List) '$x'];
      final h = prefs.getString(_claveHechos);
      if (h != null) {
        for (final e in (jsonDecode(h) as Map).entries) {
          hechos['${e.key}'] = {for (final x in e.value as List) '$x'};
        }
      }
    } on Object {
      // Si algo está mal guardado, se empieza de cero.
    }
    return LlevarExamenes(lista: lista, hechos: hechos);
  }

  void cambiarLista(List<String> lista) {
    state = LlevarExamenes(lista: lista, hechos: state.hechos);
    ref.read(preferenciasProvider).setString(_claveLista, jsonEncode(lista));
  }

  void marcar(String examenId, String cosa, bool hecho) {
    final suyas = {...state.hechosDe(examenId)};
    hecho ? suyas.add(cosa) : suyas.remove(cosa);
    // Solo se guardan los exámenes recientes (los viejos no hacen falta).
    final vivos = {for (final t in ref.read(tareasProvider)) t.id};
    final hechos = {
      for (final e in state.hechos.entries)
        if (vivos.contains(e.key)) e.key: e.value,
      examenId: suyas,
    };
    state = LlevarExamenes(lista: state.lista, hechos: hechos);
    ref.read(preferenciasProvider).setString(
          _claveHechos,
          jsonEncode({for (final e in hechos.entries) e.key: e.value.toList()}),
        );
  }
}

final llevarExamenesProvider = NotifierProvider<LlevarExamenesNotifier, LlevarExamenes>(LlevarExamenesNotifier.new);

/// El examen para el que toca preparar las cosas: el de hoy o el de mañana.
Tarea? examenParaPreparar(List<Tarea> tareas, DateTime ahora) {
  final hoy = soloFecha(ahora);
  final examenes = tareas
      .where((t) => t.tipo == TipoTarea.examen && !t.hecha && t.fecha != null)
      .where((t) {
        final d = diasEntre(hoy, t.fecha!);
        // Mañana, a partir de las 15:00 (la tarde de antes); hoy, hasta las 15:00.
        return (d == 1 && ahora.hour >= 15) || (d == 0 && ahora.hour < 15);
      })
      .toList()
    ..sort((a, b) => a.fecha!.compareTo(b.fecha!));
  return examenes.firstOrNull;
}

// =================== Modo semana de exámenes ===================

class ModoExamenesNotifier extends Notifier<DateTime?> {
  static const _clave = 'examenes.modoHasta';

  @override
  DateTime? build() => DateTime.tryParse(ref.watch(preferenciasProvider).getString(_clave) ?? '');

  /// Lo activa hasta el último examen de los próximos 14 días (como mínimo, una semana).
  void activar() {
    final hoy = ref.read(hoyProvider);
    var hasta = DateTime(hoy.year, hoy.month, hoy.day + 6);
    for (final t in ref.read(tareasProvider)) {
      if (t.tipo != TipoTarea.examen || t.hecha || t.fecha == null) continue;
      final d = diasEntre(hoy, t.fecha!);
      if (d >= 0 && d <= 14 && t.fecha!.isAfter(hasta)) hasta = t.fecha!;
    }
    state = hasta;
    ref.read(preferenciasProvider).setString(_clave, hasta.toIso8601String());
  }

  void desactivar() {
    state = null;
    ref.read(preferenciasProvider).remove(_clave);
  }

  /// "No, gracias" a la sugerencia: no vuelve a salir en una semana.
  void cerrarSugerencia() => ref.read(sugerenciaCerradaProvider.notifier).cerrar();

  bool sugerenciaCerrada(DateTime hoy) {
    final cerrada = ref.read(sugerenciaCerradaProvider);
    return cerrada != null && diasEntre(cerrada, hoy) < 7;
  }
}

/// El día en que se dijo «No, gracias» a la sugerencia del modo exámenes.
/// Va aparte para que Hoy se entere al momento (y quite la tarjeta).
class SugerenciaCerradaNotifier extends Notifier<DateTime?> {
  static const _clave = 'examenes.sugerenciaCerrada';

  @override
  DateTime? build() => DateTime.tryParse(ref.watch(preferenciasProvider).getString(_clave) ?? '');

  void cerrar() {
    final hoy = ref.read(hoyProvider);
    state = hoy;
    ref.read(preferenciasProvider).setString(_clave, hoy.toIso8601String());
  }
}

final sugerenciaCerradaProvider = NotifierProvider<SugerenciaCerradaNotifier, DateTime?>(SugerenciaCerradaNotifier.new);

final modoExamenesHastaProvider = NotifierProvider<ModoExamenesNotifier, DateTime?>(ModoExamenesNotifier.new);

/// ¿Está activo el modo exámenes hoy?
final modoExamenesProvider = Provider<bool>((ref) {
  final hasta = ref.watch(modoExamenesHastaProvider);
  return hasta != null && !ref.watch(hoyProvider).isAfter(hasta);
});

/// Exámenes de los próximos 7 días (para sugerir el modo exámenes).
List<Tarea> examenesProximos(List<Tarea> tareas, DateTime hoy, {int dias = 7}) => tareas
    .where((t) => t.tipo == TipoTarea.examen && !t.hecha && t.fecha != null)
    .where((t) {
      final d = diasEntre(hoy, t.fecha!);
      return d >= 0 && d <= dias;
    })
    .toList()
  ..sort((a, b) => a.fecha!.compareTo(b.fecha!));

// =================== Qué tal te ha salido ===================

/// Exámenes ya hechos (en los últimos [dias]) a los que aún no has dicho qué tal te salieron.
List<Tarea> examenesSinValorar(List<Tarea> tareas, DateTime ahora, {int dias = 4}) {
  final hoy = soloFecha(ahora);
  return tareas.where((t) {
    if (t.tipo != TipoTarea.examen || t.fecha == null || t.sensacion != null) return false;
    final d = diasEntre(t.fecha!, hoy);
    // El mismo día, a partir de las 14:00 (ya lo habrás hecho).
    return (d == 0 && ahora.hour >= 14) || (d > 0 && d <= dias);
  }).toList()
    ..sort((a, b) => b.fecha!.compareTo(a.fecha!));
}

/// Cómo de bien aciertas lo que vas a sacar.
class Predicciones {
  const Predicciones({required this.cuantas, required this.desvioMedio, required this.diferenciaMedia});

  final int cuantas;

  /// De media, cuánto te equivocas (en puntos, sin signo).
  final double desvioMedio;

  /// Real − esperada, de media: positivo = sacas más de lo que crees.
  final double diferenciaMedia;

  static Predicciones? de(List<Tarea> tareas) {
    final con = [
      for (final t in tareas)
        if (t.notaEsperada != null && t.notaReal != null) t.notaReal! - t.notaEsperada!,
    ];
    if (con.length < 2) return null;
    return Predicciones(
      cuantas: con.length,
      desvioMedio: con.map((d) => d.abs()).reduce((a, b) => a + b) / con.length,
      diferenciaMedia: con.reduce((a, b) => a + b) / con.length,
    );
  }
}
