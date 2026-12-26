// Capturas de Hoy (por la mañana, con la clase de "Ahora") con cada combinación de
// colores ya preparada, en tema oscuro y claro (para las publicaciones de redes).
// No forma parte de los tests normales.
//
// Uso:  flutter test test_redes --update-goldens
// Las imágenes quedan en test_redes/capturas/.
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/theme/palettes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../test_capturas/capturas_test.dart' show arrancar, capturar, cargarFuentes;

void main() {
  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
  });

  final martesManana = DateTime(2026, 10, 13, 10, 40);

  for (final (i, comb) in Paletas.combinaciones.indexed) {
    testWidgets('combinación ${comb.nombre}', (tester) async {
      final colores = <String, Object>{
        'perfil.nombre': 'Lucía',
        'perfil.bienvenidaCompletada': true,
        'colores.acento': comb.acento,
        'colores.fondo': comb.fondo,
        'colores.clases': comb.clases,
        'colores.media': comb.media,
        'colores.examenes': comb.examenes,
      };
      for (final (momento, modo) in [('noche', 'oscuro'), ('dia', 'claro')]) {
        await arrancar(tester, ahora: martesManana, guardado: {...colores, 'tema.modo': modo}, alto: 1000);
        await capturar('${(i + 1).toString().padLeft(2, '0')}_${comb.acento}_${comb.fondo}_$momento');
      }
    });
  }
}
