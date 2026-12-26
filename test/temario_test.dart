import 'package:app_estudios/comunes/pasos.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/avisos/planificador.dart';
import 'package:app_estudios/features/examenes/modelos.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:app_estudios/features/temario/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda.dart';

void main() {
  final lunes = DateTime(2026, 10, 12);
  DateTime dia(int d) => DateTime(2026, 10, d);
  const tema = Tema(id: 't', asignaturaId: 'fis', titulo: 'Tema 4: campo eléctrico');

  group('Repaso espaciado', () {
    test('Estudiado el lunes: repasos el martes, el jueves y el lunes siguiente', () {
      var t = tema.marcarEstudiado(lunes);
      expect((t.estado, t.proximoRepaso, t.siguienteRepaso), (EstadoTema.estudiado, dia(13), '1.er repaso'));
      expect(t.tocaRepasar(dia(12)), isFalse);
      expect(t.tocaRepasar(dia(13)), isTrue);

      t = t.registrarRepaso(dia(13));
      expect((t.repasosHechos, t.proximoRepaso, t.siguienteRepaso), (1, dia(15), '2.º repaso'));

      t = t.registrarRepaso(dia(15));
      expect((t.repasosHechos, t.proximoRepaso, t.siguienteRepaso), (2, dia(19), '3.er repaso'));

      t = t.registrarRepaso(dia(19));
      expect((t.estado, t.proximoRepaso), (EstadoTema.repasado, null));
    });

    test('Si un repaso se hace tarde, el siguiente nunca cae en el pasado', () {
      final t = tema.marcarEstudiado(lunes).registrarRepaso(dia(18)); // tocaba el 13; el 2.º era el 15
      expect(t.proximoRepaso, dia(19));
      expect(t.tocaRepasar(dia(25)), isTrue); // atrasado: sigue tocando
    });

    test('Reiniciar y "ya lo domino"', () {
      final t = tema.marcarEstudiado(lunes);
      expect(t.reiniciar().estado, EstadoTema.pendiente);
      expect(t.reiniciar().proximoRepaso, isNull);
      expect(tema.marcarRepasado(lunes).estado, EstadoTema.repasado);
    });
  });

  test('Añadir temas: uno por línea, sin viñetas ni líneas vacías', () {
    expect(titulosDesdeTexto('- Tema 1: Cinemática\n\n• Tema 2: Dinámica\n  * Tema 3  \n'), [
      'Tema 1: Cinemática',
      'Tema 2: Dinámica',
      'Tema 3',
    ]);
  });

  test('Progreso del temario', () {
    final temas = [
      tema,
      tema.marcarEstudiado(lunes),
      tema.marcarRepasado(lunes),
    ];
    final p = ProgresoTemario.de(temas);
    expect((p.total, p.estudiados, p.repasados), (3, 2, 1));
  });

  test('Aviso de repasos: hoy (con los atrasados) y los días que toca', () {
    final avisos = planificarAvisos(
      hoy: dia(15),
      tareas: const [],
      habitos: const [],
      asignaturas: const [Asignatura(id: 'fis', nombre: 'Física', colorId: 'tonal:menta')],
      ajustes: const AjustesAvisos(),
      temas: [
        tema.marcarEstudiado(dia(13)), // 1.er repaso el 14: atrasado
        const Tema(id: 'b', asignaturaId: 'fis', titulo: 'Tema 5').marcarEstudiado(dia(14)), // el 15
        const Tema(id: 'c', asignaturaId: 'fis', titulo: 'Tema 6').marcarEstudiado(dia(16)), // el 17
      ],
    );
    final repasos = avisos.where((a) => a.destino == 'temario').toList();
    expect(repasos.map((a) => a.cuando), [DateTime(2026, 10, 15, 19), DateTime(2026, 10, 17, 19)]);
    expect(repasos.first.titulo, 'Hoy toca repasar 2 temas');
    expect(repasos.last.titulo, 'Toca repasar: Tema 6');
    expect(repasos.last.texto, 'Física · 1.er repaso · Son 10 minutos.');

    final sinAviso = planificarAvisos(
      hoy: dia(15),
      tareas: const [],
      habitos: const [],
      asignaturas: const [],
      ajustes: const AjustesAvisos(repasos: false),
      temas: [tema.marcarEstudiado(dia(14))],
    );
    expect(sinAviso.where((a) => a.destino == 'temario'), isEmpty);
  });

  test('Se guardan los temas (en orden) y las subtareas', () async {
    final db = baseDatosDePrueba();
    final repo = Repositorio(db);
    await repo.anadirTemas('fis', ['Tema 1', 'Tema 2']);
    await repo.anadirTemas('fis', ['Tema 3']);
    var temas = await repo.verTemas().first;
    expect(temas.map((t) => (t.titulo, t.orden)), [('Tema 1', 0), ('Tema 2', 1), ('Tema 3', 2)]);

    await repo.guardarTema(temas.first.marcarEstudiado(lunes));
    temas = await repo.verTemas().first;
    expect((temas.first.estado, temas.first.proximoRepaso), (EstadoTema.estudiado, dia(13)));

    await repo.guardarTarea(const Tarea(
      id: 'x',
      tipo: TipoTarea.entrega,
      titulo: 'Trabajo de Física',
      pasos: [Paso('Buscar información', hecho: true), Paso('Redactar'), Paso('Imprimir')],
    ));
    final tarea = (await repo.verTareas().first).single;
    expect(tarea.pasos.map((p) => (p.texto, p.hecho)), [
      ('Buscar información', true),
      ('Redactar', false),
      ('Imprimir', false),
    ]);
    expect(tarea.pasos.hechos, 1);
    await db.close();
  });
}
