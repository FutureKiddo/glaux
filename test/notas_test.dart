import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/features/notas/modelos.dart';
import 'package:app_estudios/features/notas/textos_notas.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

Nota nota(String asignatura, double valor, double peso, {int ev = 1}) =>
    Nota(id: '$asignatura$valor$peso$ev', asignaturaId: asignatura, descripcion: '', valor: valor, peso: peso, evaluacion: ev);

void main() {
  setUpAll(() => initializeDateFormatting(kLocale));

  test('Nota necesaria en lo que queda', () {
    // Llevo un 6 en el 60 %: para acabar con un 7 necesito un 8,5 en el 40 % que queda.
    expect(notaNecesaria(sumaPonderada: 6 * 60, pesoEvaluado: 60, objetivo: 7), closeTo(8.5, 1e-9));
    // Ya está todo evaluado: no queda nada que sacar.
    expect(notaNecesaria(sumaPonderada: 700, pesoEvaluado: 100, objetivo: 7), isNull);
  });

  test('Simulador: media si saco una nota en algo que vale X %', () {
    // Llevo un 6 en el 60 % y saco un 9 en un examen del 40 % → 7,2.
    expect(mediaSiSaco(sumaPonderada: 360, pesoEvaluado: 60, nota: 9, peso: 40), closeTo(7.2, 1e-9));
    // Sin notas todavía, la media es la propia nota.
    expect(mediaSiSaco(sumaPonderada: 0, pesoEvaluado: 0, nota: 6.5, peso: 30), 6.5);
  });

  test('Resumen de una evaluación', () {
    final r = resumirEvaluacion([
      nota('mat', 7.5, 40),
      nota('mat', 8.2, 40),
      nota('fis', 6, 60),
    ], objetivo: 8.5);
    final mat = r.asignaturas['mat']!;
    expect(mat.media, closeTo(7.85, 1e-9));
    expect(mat.progreso, closeTo(0.8, 1e-9));
    expect(mat.necesaria, closeTo(11.1, 1e-9)); // ni con un 10 llega
    expect(mat.maxima, closeTo(8.28, 1e-9));
    expect(r.media, closeTo((7.85 + 6) / 2, 1e-9));
    // Misma nota en todo lo que queda (20 % de mates + 40 % de física) para una media general de 8,5:
    // (2 × 850 − 628 − 360) / 60
    expect(r.necesaria, closeTo((2 * 850 - 628 - 360) / 60, 1e-9));
  });

  test('Resumen del curso: media de las evaluaciones', () {
    final r = resumirCurso([
      nota('his', 6, 100, ev: 1),
      nota('his', 7, 50, ev: 2),
      nota('his', 9, 50, ev: 2),
    ], objetivo: 7.5);
    final his = r.asignaturas['his']!;
    expect(his.media, closeTo(7, 1e-9)); // (6 + 8) / 2
    expect(his.progreso, closeTo(2 / 3, 1e-9));
    expect(his.necesaria, closeTo(8.5, 1e-9)); // (3 × 7,5 − 14) / 1
    expect(his.maxima, closeTo(8, 1e-9)); // (14 + 10) / 3
  });

  test('Mensajes del objetivo', () {
    expect(redondearArriba(7.43), 7.5);
    expect(redondearArriba(7.4), 7.4);
    expect(mensajeObjetivo(media: 6, necesaria: 8.5, objetivo: 7), 'Necesitas un 8,5 de media en lo que queda.');
    expect(mensajeObjetivo(media: 9, necesaria: -1, objetivo: 5), 'Objetivo asegurado: lo tienes pase lo que pase.');
    expect(mensajeObjetivo(media: 7.85, necesaria: 11.1, maxima: 8.28, objetivo: 8.5),
        'Ni con dieces llegas a tu objetivo: como mucho, un 8,3.');
    expect(mensajeObjetivo(media: 8, objetivo: 7.5), 'Objetivo conseguido.');
    expect(mensajeObjetivo(media: 7, objetivo: 7.5), 'Te has quedado a 0,5 de tu objetivo.');
    expect(mensajeObjetivo(media: 7), 'Fija tu objetivo para saber qué nota necesitas.');
    expect(mensajeObjetivo(media: null, objetivo: 7), isNull);
  });

  test('Evaluación según la fecha', () {
    expect(evaluacionPorFecha(DateTime(2026, 10, 14)), 1);
    expect(evaluacionPorFecha(DateTime(2027, 2, 1)), 2);
    expect(evaluacionPorFecha(DateTime(2027, 5, 20)), 3);
  });

  group('Notas que cuentan igual (sin peso)', () {
    Nota igual(double v, {String id = ''}) =>
        Nota(id: 'i$v$id', asignaturaId: 'mat', descripcion: 'Examen', valor: v, peso: 0);

    test('Todas igual: media de toda la vida y nota para el próximo examen', () {
      final r = resumirEvaluacion([igual(6), igual(8), igual(7)], objetivo: 7.5).asignaturas['mat']!;
      expect(r.media, closeTo(7, 1e-9));
      expect(r.abierta, isTrue);
      // (6 + 8 + 7 + x) / 4 = 7,5  →  x = 9
      expect(r.necesaria, closeTo(9, 1e-9));
      expect(r.maxima, closeTo(7.75, 1e-9)); // con un 10 en el próximo
      expect(mediaPonderada([igual(5), igual(9)]), closeTo(7, 1e-9));
    });

    test('Mezcladas: un trabajo del 20 % y exámenes que se reparten el resto', () {
      final trabajo = const Nota(id: 't', asignaturaId: 'mat', descripcion: 'Trabajo', valor: 9, peso: 20);
      final r = resumirEvaluacion([trabajo, igual(6), igual(8)], objetivo: 8).asignaturas['mat']!;
      // (9·20 + 7·80) / 100 = 7,4
      expect(r.media, closeTo(7.4, 1e-9));
      // Próximo examen x: (180 + 80·(14 + x)/3) / 100 = 8  →  x = 9,25
      expect(r.necesaria, closeTo(9.25, 1e-9));
      final d = r.desglose!;
      expect((d.fijas, d.iguales, d.pesoFijas, d.bloque), (1, 2, 20.0, 80.0));
    });

    test('Sin notas sin peso, todo sigue como antes', () {
      final r = resumirEvaluacion(
        [const Nota(id: 'a', asignaturaId: 'mat', descripcion: 'Examen', valor: 6, peso: 40)],
        objetivo: 7,
      ).asignaturas['mat']!;
      expect(r.abierta, isFalse);
      expect(r.pesoEvaluado, 40);
      // 6·40 + x·60 = 700  →  x = 7,67
      expect(r.necesaria, closeTo(460 / 60, 1e-9));
    });
  });
}
