// Una "foto" de horario hecha a mano (las palabras que daría el lector de
// texto, con su sitio), para probar el horario desde una foto sin cámara.
import 'dart:ui';

import 'package:app_estudios/features/horario/foto_horario.dart';
import 'package:app_estudios/features/horario/foto_horario_page.dart';

/// Una palabra de 20 px de alto centrada en (x, y), como la daría el lector.
PalabraLeida p(String texto, double x, double y) =>
    PalabraLeida(texto, Rect.fromCenter(center: Offset(x, y), width: texto.length * 11.0, height: 20));

/// Un horario "fotografiado": cabecera de días y filas con casillas.
/// [casillas] va por filas; null en la fila = recreo.
List<PalabraLeida> foto({
  List<String> dias = semanaFoto,
  List<List<String>?> casillas = clasesFoto,
  List<String>? horas,
  bool horasApiladas = false,
  double y0 = 100,
}) {
  final palabras = <PalabraLeida>[p('HORA', 40, y0)];
  for (final (i, d) in dias.indexed) {
    palabras.add(p(d, 200 + i * 150, y0));
  }
  for (final (fila, celdas) in casillas.indexed) {
    final y = y0 + 70 + fila * 70;
    if (horas != null) {
      final (inicio, fin) = (horas[fila].split('-')[0], horas[fila].split('-')[1]);
      if (horasApiladas) {
        palabras
          ..add(p(inicio, 40, y - 12))
          ..add(p(fin, 40, y + 12));
      } else {
        palabras
          ..add(p(inicio, 25, y))
          ..add(p('-', 52, y))
          ..add(p(fin, 80, y));
      }
    }
    if (celdas == null) {
      palabras.add(p('RECREO', 500, y));
      continue;
    }
    for (final (col, texto) in celdas.indexed) {
      final lineas = texto.split('\n');
      for (final (l, linea) in lineas.indexed) {
        final yl = y + (l - (lineas.length - 1) / 2) * 22;
        final trozos = linea.split(' ');
        for (final (t, trozo) in trozos.indexed) {
          palabras.add(p(trozo, 200 + col * 150 + (t - (trozos.length - 1) / 2) * 45, yl));
        }
      }
    }
  }
  // El lector no da las palabras en orden.
  return palabras.reversed.toList();
}

const semanaFoto = ['LUNES', 'MARTES', 'MIÉRCOLES', 'JUEVES', 'VIERNES'];
const horasFoto = ['8:30-9:25', '9:25-10:20', '10:20-11:15', '11:15-11:45', '11:45-12:40', '12:40-13:35', '13:35-14:30'];
const clasesFoto = <List<String>?>[
  ['MAT', 'LCL', 'ING', 'FyQ', 'MAT'],
  ['Lengua\nCastellana', 'MAT', 'EF', 'ING', 'FIL'],
  ['FyQ', 'ING A12', 'MAT', 'HES', 'EF'],
  null,
  ['FIL', 'FyQ', 'LCL', 'MAT', 'TUT'],
  ['ING', 'HES', 'FyQ', 'LCL', 'HES'],
  ['HES', 'FIL', 'Aula 3 Bio', 'EF', 'LCL'],
];

/// Lector que "hace la foto" y devuelve siempre las mismas palabras.
class LectorFalso implements LectorFotos {
  LectorFalso(this.palabras);

  final List<PalabraLeida> palabras;

  @override
  Future<String?> elegir({required bool camara}) async => 'horario.jpg';

  @override
  Future<List<PalabraLeida>> leer(String ruta) async => palabras;
}
