import 'package:app_estudios/features/avisos/planificador.dart';
import 'package:app_estudios/features/habitos/modelos.dart';
import 'package:app_estudios/features/habitos/habitos_provider.dart' show habitosEnGlaux;
import 'package:app_estudios/features/progreso/bienestar.dart';
import 'package:app_estudios/features/progreso/modelos.dart';
import 'package:app_estudios/features/yo/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

DateTime dia(int d) => DateTime(2026, 10, d);

void main() {
  test('Sueño: las horas cruzan la medianoche', () {
    final noche = Sueno(id: 'x', fecha: dia(14), acostarse: 23 * 60 + 30, levantarse: 7 * 60 + 15);
    expect(noche.minutos, 7 * 60 + 45);
    expect(horasTexto(noche.minutos), '7 h 45 min');
    final tarde = Sueno(id: 'y', fecha: dia(15), acostarse: 30, levantarse: 8 * 60 + 30);
    expect(tarde.horas, 8);
  });

  test('Rachas de días seguidos', () {
    final dias = {dia(1), dia(2), dia(3), dia(7), dia(8)};
    expect(mejorRachaDias(dias), 3);
    expect(rachaDias(dias, dia(8)), 2);
    expect(rachaDias(dias, dia(9)), 2); // hoy aún no: cuenta hasta ayer
    expect(rachaDias(dias, dia(10)), 0);
    expect(lunesDe(dia(15)), dia(12));
  });

  test('Retos: días cumplidos con los datos de la app', () {
    final lunes = dia(12);
    const agua = Agua(ajustes: AjustesAgua(objetivo: 6), vasos: {});
    Set<DateTime> cumplidos(String id, {Map<DateTime, int> minutos = const {}, List<Sueno> suenos = const [], Agua a = agua, Set<DateTime> marcas = const {}}) =>
        diasCumplidos(
          RetoSemana(lunes: lunes, id: id, marcas: marcas),
          minutos: minutos,
          habitos: const [],
          suenos: suenos,
          agua: a,
          temas: const [],
        );
    expect(cumplidos('estudio', minutos: {dia(12): 30, dia(13): 20, dia(14): 50, dia(20): 90}), {dia(12), dia(14)});
    expect(
      cumplidos('dormir', suenos: [
        Sueno(id: '1', fecha: dia(13), acostarse: 23 * 60, levantarse: 7 * 60 + 30),
        Sueno(id: '2', fecha: dia(14), acostarse: 0, levantarse: 7 * 60),
      ]),
      {dia(13)},
    );
    expect(cumplidos('agua', a: Agua(ajustes: const AjustesAgua(objetivo: 6), vasos: {dia(15): 6, dia(16): 5})), {dia(15)});
    expect(cumplidos('sinMovil', marcas: {dia(12), dia(13)}), {dia(12), dia(13)});
  });

  test('Logros: horas, rachas y notas', () {
    final minutos = {for (var d = 1; d <= 8; d++) dia(d): 90}; // 12 h en 8 días seguidos
    final logros = calcularLogros(DatosLogros(
      minutosPorDia: minutos,
      sesiones: 20,
      objetivoDiario: 60,
      mejorRachaHabito: 3,
      temasDominados: 0,
      mejorNota: 10,
      retosCompletados: 0,
      nochesDeOcho: 0,
      diasAgua: 0,
    ));
    bool tiene(String id) => logros.firstWhere((l) => l.id == id).conseguido;
    expect(tiene('primerBloque'), isTrue);
    expect(tiene('horas10'), isTrue);
    expect(tiene('horas50'), isFalse);
    expect(tiene('rachaEstudio7'), isTrue);
    expect(tiene('objetivo5'), isTrue);
    expect(tiene('nota10'), isTrue);
    // Los logros de hábitos solo salen con los hábitos en Glaux (ahora viven en Kosmia).
    expect(logros.any((l) => l.id.startsWith('habito')), habitosEnGlaux);
    expect(logros.any((l) => l.id.startsWith('diario') || l.id.startsWith('libros')), isFalse);
  });

  test('Avisos para beber agua: cada 2 h de 9 a 21, sin los que ya pasaron', () {
    final avisos = planificarAvisos(
      hoy: dia(14),
      ahora: DateTime(2026, 10, 14, 16, 30),
      tareas: const [],
      habitos: const <Habito>[],
      asignaturas: const [],
      ajustes: const AjustesAvisos(),
      agua: const AjustesAgua(activo: true),
    ).where((a) => a.titulo.startsWith('Un vaso')).toList();
    // Hoy quedan 17, 19 y 21; los 6 días siguientes, 7 cada uno.
    expect(avisos.length, 3 + 6 * 7);
    expect(avisos.first.cuando, DateTime(2026, 10, 14, 17));
    expect(
      planificarAvisos(
        hoy: dia(14),
        tareas: const [],
        habitos: const <Habito>[],
        asignaturas: const [],
        ajustes: const AjustesAvisos(),
        agua: const AjustesAgua(),
      ).where((a) => a.titulo.startsWith('Un vaso')),
      isEmpty,
    );
  });

  test('Ánimo: los valores van de 1 a 5', () {
    expect(Animo.desde(4), Animo.bien);
  });
}
