import 'package:app_estudios/core/silencio.dart';
import 'package:app_estudios/datos/base_datos.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/avisos/planificador.dart';
import 'package:app_estudios/features/horario/compartir_horario.dart';
import 'package:app_estudios/features/horario/horario_provider.dart';
import 'package:app_estudios/features/horario/jornada.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:app_estudios/features/pomodoro/sonidos.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda.dart';

void main() {
  const asignaturas = [
    Asignatura(id: 'fis', nombre: 'Física', colorId: 'tonal:menta'),
    Asignatura(id: 'mat', nombre: 'Matemáticas II', colorId: 'tonal:cielo'),
  ];
  final jornada = const Jornada().conEspecial(2, const Jornada().normal.copyWith(duracionClase: 45));
  final filas = [
    FilaClase(id: 'a', asignaturaId: 'fis', diaSemana: 1, franja: 0, aula: 'Lab', actualizadoEn: DateTime(2026), borrado: false),
    FilaClase(id: 'b', asignaturaId: 'mat', diaSemana: 2, franja: 3, actualizadoEn: DateTime(2026), borrado: false),
  ];

  test('Horario por QR: ida y vuelta', () {
    final horario = construirHorario(asignaturas: asignaturas, filas: filas, jornada: jornada);
    final texto = codificarHorario(horario: horario, filas: filas, nombre: 'Lucía');
    expect(texto.length, lessThan(1200)); // cabe de sobra en un QR
    final h = decodificarHorario(texto)!;
    expect(h.de, 'Lucía');
    expect(h.asignaturas.map((a) => (a.nombre, a.colorId)), [('Física', 'tonal:menta'), ('Matemáticas II', 'tonal:cielo')]);
    expect(h.clases, [(1, 0, '0', 'Lab'), (2, 3, '1', null)]);
    expect(h.jornada.horasDe(2).duracionClase, 45);
    expect(decodificarHorario('hola'), isNull);
    expect(decodificarHorario('LUCERO-HORARIO:roto'), isNull);
  });

  test('Copiar un horario reutiliza tus asignaturas con el mismo nombre', () async {
    final db = baseDatosDePrueba();
    final repo = Repositorio(db);
    final miFisica = await repo.guardarAsignatura(nombre: 'física', colorId: 'tonal:rosa');
    await repo.ponerClase(diaSemana: 5, franja: 5, asignaturaId: miFisica);

    final horario = construirHorario(asignaturas: asignaturas, filas: filas, jornada: jornada);
    await importarHorario(db, decodificarHorario(codificarHorario(horario: horario, filas: filas))!);

    final mias = await repo.verAsignaturas().first;
    expect(mias.map((a) => a.nombre), unorderedEquals(['física', 'Matemáticas II']));
    final clases = await repo.verClases().first;
    expect(clases.map((c) => (c.diaSemana, c.franja)), unorderedEquals([(1, 0), (2, 3)])); // la del viernes ya no está
    expect(clases.firstWhere((c) => c.diaSemana == 1).asignaturaId, miFisica);
    await db.close();
  });

  test('Silencio en clase: de la primera a la última clase de cada día', () {
    final horario = construirHorario(asignaturas: asignaturas, filas: filas, jornada: jornada);
    final tramos = tramosSilencio(horario, DateTime(2026, 10, 12)); // lunes
    expect(tramos, [
      (DateTime(2026, 10, 12, 8, 30), DateTime(2026, 10, 12, 9, 25)), // lunes: solo la 1.ª
      (DateTime(2026, 10, 13, 11, 15), DateTime(2026, 10, 13, 12, 0)), // martes (horario de 45 min): la 4.ª
    ]); // 7 días: del lunes 12 al domingo 18
  });

  test('Sonidos de fondo: un WAV válido que se repite', () {
    final wav = generarSonido(SonidoFondo.lluvia, frecuencia: 8000, segundos: 2);
    expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
    expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    expect(wav.length, 44 + (8000 * 2 - 4000) * 2); // 2 s menos el fundido de medio segundo
    for (final s in SonidoFondo.values) {
      expect(generarSonido(s, frecuencia: 4000, segundos: 1).length, greaterThan(44));
    }
  });

  test('Extraescolares: aviso 15 minutos antes, solo sus días', () {
    final avisos = planificarAvisos(
      hoy: DateTime(2026, 10, 12),
      tareas: const [],
      habitos: const [],
      asignaturas: const [],
      ajustes: const AjustesAvisos(),
      dias: 7,
      actividades: const [
        Actividad(id: 'x', nombre: 'Academia de inglés', dias: {1, 3}, inicio: 17 * 60, fin: 18 * 60, colorId: 'tonal:salvia', lugar: 'Calle Mayor', aviso: true),
        Actividad(id: 'y', nombre: 'Fútbol', dias: {2}, inicio: 18 * 60, fin: 19 * 60, colorId: 'tonal:cielo'),
      ],
    ).where((a) => a.titulo.startsWith('En 15 minutos')).toList();
    expect(avisos.map((a) => a.cuando), [DateTime(2026, 10, 12, 16, 45), DateTime(2026, 10, 14, 16, 45)]);
    expect(avisos.first.texto, '17:00 · Calle Mayor');
  });

  test('Nombres cortos para la imagen', () {
    expect(nombreCorto('Matemáticas II'), 'Mates II');
    expect(nombreCorto('Lengua y Literatura'), 'Lengua');
    expect(nombreCorto('Historia de España'), 'Historia');
    expect(nombreCorto('Física'), 'Física');
    expect(nombreCorto('Tecnología e Ingeniería II'), 'Tecno II');
    expect(nombreCorto('Psicología social'), 'Psicología');
  });
}
