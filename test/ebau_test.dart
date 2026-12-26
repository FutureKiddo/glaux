import 'package:app_estudios/features/avisos/planificador.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:app_estudios/features/notas/ebau.dart';
import 'package:app_estudios/features/notas/evolucion.dart';
import 'package:app_estudios/features/notas/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const acceso = {
    MateriaAcceso.lengua: 7.0,
    MateriaAcceso.historia: 6.0,
    MateriaAcceso.idioma: 8.0,
    MateriaAcceso.modalidad: 9.0,
  };

  group('EBAU', () {
    test('Nota de acceso: 60 % Bachillerato + 40 % fase de acceso', () {
      final a = calcularAcceso(mediaBachillerato: 8, acceso: acceso)!;
      expect(a.mediaFase, 7.5);
      expect(a.nota, closeTo(7.8, 1e-9));
      expect(a.apta, isTrue);
      expect(calcularAcceso(mediaBachillerato: 8, acceso: {MateriaAcceso.lengua: 7}), isNull);
      // Menos de un 4 en la fase de acceso: no aprueba aunque la media sea alta.
      final suspensa = calcularAcceso(mediaBachillerato: 9, acceso: {for (final m in MateriaAcceso.values) m: 3.5})!;
      expect(suspensa.apta, isFalse);
    });

    test('Nota de admisión: las dos mejores ponderadas, solo aprobadas', () {
      const carrera = Carrera(
        id: 'med',
        nombre: 'Medicina',
        corte: 13.2,
        ponderaciones: {'Matemáticas II': 0.2, 'Química': 0.2, 'Biología': 0.2, 'Física': 0.1},
      );
      final notas = {'Matemáticas II': 9.0, 'Química': 8.0, 'Biología': 9.5, 'Física': 4.0};
      final (nota, ponderan) = calcularAdmision(7.8, notas, carrera);
      expect(nota, closeTo(7.8 + 1.9 + 1.8, 1e-9)); // Biología 9,5×0,2 y Matemáticas 9×0,2
      expect(ponderan.map((p) => p.$1), ['Biología', 'Matemáticas II']);
      // Nunca pasa de 14.
      expect(calcularAdmision(10, {'A': 10, 'B': 10}, const Carrera(id: 'x', nombre: 'X', ponderaciones: {'A': 0.2, 'B': 0.2})).$1, 14);
    });

    test('Se guarda y se lee', () {
      const d = DatosEbau(
        mediaBachillerato: 8.1,
        acceso: acceso,
        nombreModalidad: 'Matemáticas II',
        especificas: {'Química': 7.5},
        carreras: [Carrera(id: 'c', nombre: 'Física', universidad: 'UCM', corte: 12.5, ponderaciones: {'Química': 0.1})],
      );
      final leida = DatosEbau.fromJson(d.toJson());
      expect(leida.mediaBachillerato, 8.1);
      expect(leida.acceso[MateriaAcceso.modalidad], 9.0);
      expect(leida.materiasPonderables, {'Matemáticas II': 9.0, 'Química': 7.5});
      expect(leida.carreras.single.ponderaciones, {'Química': 0.1});
      expect(leida.carreras.single.corte, 12.5);
    });
  });

  group('Evolución de las notas', () {
    final notas = [
      Nota(id: '1', asignaturaId: 'fis', descripcion: 'Examen 1', valor: 4, peso: 50, fecha: DateTime(2026, 9, 22)),
      Nota(id: '2', asignaturaId: 'fis', descripcion: 'Trabajo', valor: 8, peso: 50, fecha: DateTime(2026, 10, 1)),
      Nota(id: '3', asignaturaId: 'mat', descripcion: 'Examen', valor: 3, peso: 100, fecha: DateTime(2026, 10, 6)),
    ];

    test('Media del curso semana a semana', () {
      final semanas = mediaPorSemanas(notas, DateTime(2026, 10, 7));
      expect(semanas.map((p) => p.$1), [DateTime(2026, 9, 27), DateTime(2026, 10, 4), DateTime(2026, 10, 11)]);
      expect(semanas.map((p) => p.$2), [4.0, 6.0, 4.5]); // (6 + 3) / 2 la última
    });

    test('Evolución de una asignatura: cada nota y la media tras ella', () {
      final e = evolucionAsignatura(notas, 'fis');
      expect(e.map((p) => (p.nota.valor, p.mediaTras)), [(4.0, 4.0), (8.0, 6.0)]);
    });

    test('Asignaturas en peligro y su aviso de los domingos', () {
      const asignaturas = [
        Asignatura(id: 'fis', nombre: 'Física', colorId: 'tonal:menta'),
        Asignatura(id: 'mat', nombre: 'Matemáticas II', colorId: 'tonal:cielo'),
      ];
      final peligro = asignaturasEnPeligro(resumirCurso(notas), asignaturas);
      expect(peligro.map((p) => p.$1.nombre), ['Matemáticas II']);

      final avisos = planificarAvisos(
        hoy: DateTime(2026, 10, 14),
        tareas: const [],
        habitos: const [],
        asignaturas: asignaturas,
        ajustes: const AjustesAvisos(),
        notas: notas,
      ).where((a) => a.destino == 'notas').toList();
      expect(avisos.map((a) => a.cuando), [
        DateTime(2026, 10, 18, 19),
        DateTime(2026, 10, 25, 19),
        DateTime(2026, 11, 1, 19),
      ]);
      expect(avisos.first.titulo, 'Ojo con Matemáticas II (3,0)');
    });
  });
}
