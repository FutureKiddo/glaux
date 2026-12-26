// Calculadora de la EBAU (PAU) y notas de corte de las carreras que te interesan.
//
// Cómo se calcula (sistema general en España):
//  - Nota de ACCESO (sobre 10) = 60 % media de Bachillerato + 40 % media de la
//    fase de acceso (las 4 materias obligatorias). Hace falta un 4 en la fase
//    de acceso y un 5 de nota de acceso.
//  - Nota de ADMISIÓN (sobre 14) = nota de acceso + las DOS mejores notas
//    ponderadas: nota × ponderación (0,1 o 0,2, según la carrera), de materias
//    aprobadas (≥ 5). La materia de modalidad de la fase de acceso también vale.
// Las ponderaciones y las notas de corte cambian según la universidad y el año:
// las apuntas tú (vienen en la web de cada universidad).
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferencias.dart';

/// Las cuatro materias de la fase de acceso.
enum MateriaAcceso {
  lengua('Lengua Castellana y Literatura'),
  historia('Historia de España o Filosofía'),
  idioma('Lengua extranjera'),
  modalidad('Materia de modalidad');

  const MateriaAcceso(this.nombre);
  final String nombre;
}

class Carrera {
  const Carrera({required this.id, required this.nombre, this.universidad, this.corte, this.ponderaciones = const {}});

  final String id;
  final String nombre;
  final String? universidad;

  /// Nota de corte del último año (sobre 14).
  final double? corte;

  /// { materia: 0.1 o 0.2 }.
  final Map<String, double> ponderaciones;

  Carrera copyWith({String? nombre, String? Function()? universidad, double? Function()? corte, Map<String, double>? ponderaciones}) =>
      Carrera(
        id: id,
        nombre: nombre ?? this.nombre,
        universidad: universidad != null ? universidad() : this.universidad,
        corte: corte != null ? corte() : this.corte,
        ponderaciones: ponderaciones ?? this.ponderaciones,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'nombre': nombre,
        'universidad': universidad,
        'corte': corte,
        'ponderaciones': ponderaciones,
      };

  static Carrera fromJson(Map<String, dynamic> j) => Carrera(
        id: j['id'] as String,
        nombre: j['nombre'] as String,
        universidad: j['universidad'] as String?,
        corte: (j['corte'] as num?)?.toDouble(),
        ponderaciones: {
          for (final e in (j['ponderaciones'] as Map? ?? const {}).entries) '${e.key}': (e.value as num).toDouble(),
        },
      );
}

class DatosEbau {
  const DatosEbau({
    this.mediaBachillerato,
    this.acceso = const {},
    this.nombreModalidad,
    this.especificas = const {},
    this.carreras = const [],
  });

  /// Media de Bachillerato (si la escribes tú; si no, se usa la del curso).
  final double? mediaBachillerato;

  /// Notas (o previsiones) de la fase de acceso.
  final Map<MateriaAcceso, double> acceso;

  /// Qué materia de modalidad es (p. ej. "Matemáticas II").
  final String? nombreModalidad;

  /// Fase de admisión: { materia: nota }.
  final Map<String, double> especificas;
  final List<Carrera> carreras;

  /// Todas las materias que pueden ponderar (la de modalidad y las de admisión).
  Map<String, double> get materiasPonderables => {
        if (nombreModalidad != null && acceso[MateriaAcceso.modalidad] != null)
          nombreModalidad!: acceso[MateriaAcceso.modalidad]!,
        ...especificas,
      };

  DatosEbau copyWith({
    double? Function()? mediaBachillerato,
    Map<MateriaAcceso, double>? acceso,
    String? Function()? nombreModalidad,
    Map<String, double>? especificas,
    List<Carrera>? carreras,
  }) =>
      DatosEbau(
        mediaBachillerato: mediaBachillerato != null ? mediaBachillerato() : this.mediaBachillerato,
        acceso: acceso ?? this.acceso,
        nombreModalidad: nombreModalidad != null ? nombreModalidad() : this.nombreModalidad,
        especificas: especificas ?? this.especificas,
        carreras: carreras ?? this.carreras,
      );

  String toJson() => jsonEncode({
        'mediaBachillerato': mediaBachillerato,
        'acceso': {for (final e in acceso.entries) e.key.name: e.value},
        'nombreModalidad': nombreModalidad,
        'especificas': especificas,
        'carreras': [for (final c in carreras) c.toJson()],
      });

  static DatosEbau fromJson(String texto) {
    final j = jsonDecode(texto) as Map<String, dynamic>;
    return DatosEbau(
      mediaBachillerato: (j['mediaBachillerato'] as num?)?.toDouble(),
      acceso: {
        for (final e in (j['acceso'] as Map? ?? const {}).entries)
          if (MateriaAcceso.values.any((m) => m.name == e.key))
            MateriaAcceso.values.byName('${e.key}'): (e.value as num).toDouble(),
      },
      nombreModalidad: j['nombreModalidad'] as String?,
      especificas: {for (final e in (j['especificas'] as Map? ?? const {}).entries) '${e.key}': (e.value as num).toDouble()},
      carreras: [for (final c in j['carreras'] as List? ?? const []) Carrera.fromJson(c as Map<String, dynamic>)],
    );
  }
}

/// Resultado de la fase de acceso.
class NotaAcceso {
  const NotaAcceso({required this.mediaFase, required this.nota, required this.apta});

  /// Media de las 4 materias de la fase de acceso.
  final double mediaFase;

  /// Nota de acceso (sobre 10).
  final double nota;

  /// Hace falta un 4 en la fase y un 5 de nota de acceso.
  final bool apta;
}

/// Nota de acceso, o null si faltan notas.
NotaAcceso? calcularAcceso({required double? mediaBachillerato, required Map<MateriaAcceso, double> acceso}) {
  if (mediaBachillerato == null || MateriaAcceso.values.any((m) => acceso[m] == null)) return null;
  final fase = MateriaAcceso.values.map((m) => acceso[m]!).reduce((a, b) => a + b) / MateriaAcceso.values.length;
  final nota = 0.6 * mediaBachillerato + 0.4 * fase;
  return NotaAcceso(mediaFase: fase, nota: nota, apta: fase >= 4 && nota >= 5);
}

/// Nota de admisión para una carrera (sobre 14): acceso + las dos mejores ponderadas.
/// Devuelve también qué materias ponderan.
(double, List<(String, double)>) calcularAdmision(double notaAcceso, Map<String, double> notas, Carrera c) {
  final ponderadas = [
    for (final e in notas.entries)
      if (e.value >= 5 && (c.ponderaciones[e.key] ?? 0) > 0) (e.key, e.value * c.ponderaciones[e.key]!),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
  final mejores = ponderadas.take(2).toList();
  return (math.min(14, notaAcceso + mejores.fold(0.0, (s, p) => s + p.$2)), mejores);
}

class EbauNotifier extends Notifier<DatosEbau> {
  static const _clave = 'ebau.datos';

  @override
  DatosEbau build() {
    final texto = ref.watch(preferenciasProvider).getString(_clave);
    if (texto == null) return const DatosEbau();
    try {
      return DatosEbau.fromJson(texto);
    } on Object {
      return const DatosEbau();
    }
  }

  void cambiar(DatosEbau nuevos) {
    state = nuevos;
    ref.read(preferenciasProvider).setString(_clave, nuevos.toJson());
  }
}

final ebauProvider = NotifierProvider<EbauNotifier, DatosEbau>(EbauNotifier.new);
