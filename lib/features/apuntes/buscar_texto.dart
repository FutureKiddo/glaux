// Buscar una palabra dentro del texto de las páginas de un PDF (Apuntes › Buscar), sin tildes ni
// mayúsculas. Antes vivía con las herramientas de la IA, que se quitó el 26-12-2026.
import 'dart:math';

import '../examenes/analizador_recordatorios.dart' show normalizar;

/// Dónde sale [buscado] en cada página: (página, trozo de alrededor).
List<(int, String)> buscarEnPaginas(List<String> paginas, String buscado, {int maximo = 20}) {
  final q = normalizar(buscado).replaceAll(RegExp(r'\s+'), ' ').trim();
  if (q.length < 2) return const [];
  final resultados = <(int, String)>[];
  for (final (i, p) in paginas.indexed) {
    final plano = p.replaceAll(RegExp(r'\s+'), ' ');
    final n = normalizar(plano);
    var desde = 0;
    while (resultados.length < maximo) {
      final pos = n.indexOf(q, desde);
      if (pos < 0) break;
      final ini = max(0, pos - 60);
      final fin = min(plano.length, pos + q.length + 80);
      resultados.add((i + 1, '${ini > 0 ? '…' : ''}${plano.substring(ini, fin).trim()}${fin < plano.length ? '…' : ''}'));
      desde = pos + q.length;
    }
  }
  return resultados;
}
