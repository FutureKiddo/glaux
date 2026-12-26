import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/examenes/modelos.dart';
import 'package:app_estudios/features/notas/modelos.dart';
import 'package:app_estudios/features/pomodoro/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda.dart';

void main() {
  test('Borrar una asignatura quita sus clases y notas, y Deshacer lo deja todo como estaba', () async {
    final db = baseDatosDePrueba();
    final repo = Repositorio(db);
    final fis = await repo.guardarAsignatura(nombre: 'Física', colorId: 'tonal:menta');
    final mat = await repo.guardarAsignatura(nombre: 'Matemáticas', colorId: 'tonal:cielo');
    await repo.ponerClase(diaSemana: 1, franja: 1, asignaturaId: fis, aula: 'Lab');
    await repo.ponerClase(diaSemana: 3, franja: 2, asignaturaId: fis);
    await repo.ponerClase(diaSemana: 1, franja: 2, asignaturaId: mat);
    await repo.guardarNota(const Nota(id: 'n1', asignaturaId: 'x', descripcion: 'Examen', valor: 3, peso: 100));
    await repo.guardarNota(Nota(id: 'n2', asignaturaId: fis, descripcion: 'Examen tema 1', valor: 4, peso: 60));
    await repo.guardarNota(Nota(id: 'n3', asignaturaId: mat, descripcion: 'Examen', valor: 9, peso: 100));
    await repo.guardarTarea(Tarea(id: 't1', tipo: TipoTarea.examen, titulo: 'Examen de Física', asignaturaId: fis));
    await repo.anadirSesion(SesionEstudio(id: 's1', asignaturaId: fis, inicio: DateTime(2026, 10, 14), minutos: 25));

    final uso = await repo.usoAsignatura(fis);
    expect((uso.clases, uso.notas, uso.tareas), (2, 1, 1));

    final borrado = await repo.borrarAsignatura(fis);
    expect((await repo.verAsignaturas().first).map((a) => a.nombre), ['Matemáticas']);
    expect((await repo.verClases().first).map((c) => c.asignaturaId), [mat]);
    // Sus notas ya no cuentan (la de Matemáticas, sí).
    expect((await repo.verNotas().first).map((n) => n.id), unorderedEquals(['n1', 'n3']));
    expect((await repo.verTareas().first).single.asignaturaId, isNull);
    expect((await repo.verSesiones(desde: DateTime(2026)).first).single.asignaturaId, isNull);

    // Mientras tanto se pone otra clase en uno de sus huecos: esa no se pisa.
    await repo.ponerClase(diaSemana: 3, franja: 2, asignaturaId: mat);

    await repo.deshacerBorradoAsignatura(borrado);
    expect((await repo.verAsignaturas().first).map((a) => a.nombre), unorderedEquals(['Física', 'Matemáticas']));
    final clases = await repo.verClases().first;
    expect(
      {for (final c in clases) (c.diaSemana, c.franja): c.asignaturaId},
      {(1, 1): fis, (3, 2): mat, (1, 2): mat},
    );
    expect(clases.firstWhere((c) => c.diaSemana == 1 && c.franja == 1).aula, 'Lab');
    expect((await repo.verNotas().first).map((n) => n.id), unorderedEquals(['n1', 'n2', 'n3']));
    expect((await repo.verTareas().first).single.asignaturaId, fis);
    expect((await repo.verSesiones(desde: DateTime(2026)).first).single.asignaturaId, fis);
    await db.close();
  });
}
