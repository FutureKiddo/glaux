import 'dart:convert';

/// Un paso de una lista (pasos de una meta, subtareas de una tarea...).
class Paso {
  const Paso(this.texto, {this.hecho = false});

  final String texto;
  final bool hecho;

  Paso conHecho(bool hecho) => Paso(texto, hecho: hecho);

  Map<String, Object> toJson() => {'texto': texto, 'hecho': hecho};

  /// Lista → texto JSON (para guardarla en una columna de la base de datos).
  static String listaAJson(List<Paso> pasos) => jsonEncode([for (final p in pasos) p.toJson()]);

  /// Texto JSON → lista (vacía si el texto no vale).
  static List<Paso> listaDesde(String? json) {
    if (json == null || json.isEmpty) return const [];
    try {
      return [
        for (final p in jsonDecode(json) as List)
          Paso((p as Map)['texto'] as String, hecho: p['hecho'] as bool? ?? false),
      ];
    } on Object {
      return const [];
    }
  }
}

/// "2/4" pasos hechos.
extension ProgresoPasos on List<Paso> {
  int get hechos => where((p) => p.hecho).length;
}
