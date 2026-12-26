// Buscar dentro del texto de los PDF de Apuntes (lib/features/apuntes/buscar_texto.dart).
import 'package:app_estudios/features/apuntes/buscar_texto.dart';
import 'package:flutter_test/flutter_test.dart';

const apuntes = '''
Tema 4. La fotosíntesis

La fotosíntesis es el proceso por el que las plantas transforman la energía de la luz en energía química.
Ocurre en los cloroplastos, que contienen clorofila. La clorofila es un pigmento verde que absorbe la luz
del sol. Durante la fase luminosa, la energía de la luz rompe moléculas de agua y se libera oxígeno.
Durante la fase oscura, también llamada ciclo de Calvin, el dióxido de carbono se transforma en glucosa.
Los estomas son pequeños poros de las hojas por los que entra el dióxido de carbono y sale el oxígeno.
La glucosa es la fuente de energía de la planta y sirve para fabricar almidón y celulosa.
Respiración celular: proceso por el que las células obtienen energía a partir de la glu-
cosa y el oxígeno. La fotosíntesis y la respiración celular son procesos complementarios.
Sin la fotosíntesis no habría oxígeno en la atmósfera ni alimento para los animales herbívoros.
''';

void main() {
  test('Buscar dentro de las páginas (sin tildes ni mayúsculas)', () {
    final r = buscarEnPaginas([apuntes, 'Nada por aquí', 'Más sobre la FOTOSINTESIS'], 'fotosintesis');
    expect(r.map((x) => x.$1).toSet(), {1, 3});
    expect(r.first.$2, contains('fotosíntesis'));
  });
}
