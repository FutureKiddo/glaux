import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/features/apuntes/apuntes_provider.dart';
import 'package:app_estudios/features/apuntes/modelos.dart';
import 'package:app_estudios/features/horario/vista_horario.dart' show nombreCorto;
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('compararNatural: los números por su valor y sin fijarse en tildes ni mayúsculas', () {
    final nombres = ['Tema 10', 'tema 2', 'Tema 1', 'Ánimo', 'apuntes', 'Tema 2b'];
    nombres.sort(compararNatural);
    expect(nombres, ['Ánimo', 'apuntes', 'Tema 1', 'tema 2', 'Tema 2b', 'Tema 10']);
    expect(sinTildes('Física y Química, ¿qué tal?'), 'Fisica y Quimica, ¿que tal?');
  });

  test('ordenarArchivos: por nombre, por los más recientes y por tipo', () {
    Archivo a(String id, String nombre, String ext, {DateTime? abierto, DateTime? anadido}) =>
        Archivo(id: id, nombre: nombre, extension: ext, abiertoEn: abierto, anadidoEn: anadido);
    final lista = [
      a('1', 'Ejercicios 10', 'pdf', anadido: DateTime(2026, 10, 1)),
      a('2', 'Ejercicios 2', 'jpg', abierto: DateTime(2026, 10, 12)),
      a('3', 'Apuntes', 'pdf', anadido: DateTime(2026, 10, 5)),
    ];
    expect([for (final x in ordenarArchivos(lista, OrdenArchivos.porNombre)) x.id], ['3', '2', '1']);
    expect([for (final x in ordenarArchivos(lista, OrdenArchivos.recientes)) x.id], ['2', '3', '1']);
    final porTipo = ordenarArchivos(lista, OrdenArchivos.porTipo);
    expect(porTipo.first.tipo, porTipo[1].tipo); // los dos PDF juntos
  });

  test('nombreCorto: nombres que caben en la cuadrícula sin partir palabras', () {
    expect(nombreCorto('Matemáticas II'), 'Mates II');
    expect(nombreCorto('Historia de España'), 'Historia');
    expect(nombreCorto('Lengua y Literatura'), 'Lengua');
    expect(nombreCorto('Física y Química'), 'FyQ');
    expect(nombreCorto('Educación Física'), 'E. Física');
    expect(nombreCorto('Inglés'), 'Inglés');
    expect(nombreCorto('Electrotecnia'), 'Electro.');
  });
}
