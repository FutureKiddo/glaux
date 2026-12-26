import 'dart:math';
import 'dart:ui';

import 'package:app_estudios/features/horario/foto_horario.dart';
import 'package:app_estudios/features/horario/jornada.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

import 'foto_simulada.dart';

void main() {
  test('Horario con las horas en una línea y un recreo', () {
    final lectura = leerHorario(foto(dias: semanaFoto, casillas: clasesFoto, horas: horasFoto))!;
    expect(lectura.dias, [1, 2, 3, 4, 5]);
    expect(lectura.filas, hasLength(7));
    expect(lectura.filas[3].esRecreo, isTrue);
    expect(lectura.clases, hasLength(6));
    expect(lectura.casillasLlenas, 30);
    expect(lectura.clases[1].celdas[1], 'Lengua Castellana');
    expect(lectura.clases[2].celdas[2], 'ING A12');
    expect(lectura.clases[5].celdas[3], 'Aula 3 Bio');
    final h = lectura.horas!;
    expect((h.entrada, h.duracionClase, h.numClases), (8 * 60 + 30, 55, 6));
    expect(h.recreos.map((r) => (r.despuesDeClase, r.duracion)), [(3, 30)]);
    expect(h.salida, 14 * 60 + 30);
  });

  test('Horas una encima de otra, días con letras y el recreo sin hora', () {
    final horas = [...horasFoto];
    final lectura = leerHorario(foto(
      dias: ['L', 'M', 'M', 'J', 'V'],
      casillas: clasesFoto,
      horas: horas,
      horasApiladas: true,
    ))!;
    expect(lectura.dias, [1, 2, 3, 4, 5]);
    expect(lectura.clases, hasLength(6));
    expect(lectura.filas[3].esRecreo, isTrue);
    expect(lectura.horas!.duracionClase, 55);
    expect(lectura.clases.first.celdas, {1: 'MAT', 2: 'LCL', 3: 'ING', 4: 'FyQ', 5: 'MAT'});
  });

  test('Sin horas: las filas salen de las casillas', () {
    final lectura = leerHorario(foto(dias: semanaFoto, casillas: clasesFoto))!;
    expect(lectura.clases, hasLength(6));
    expect(lectura.horas, isNull);
    expect(lectura.clases[1].celdas[1], 'Lengua Castellana');
    expect(lectura.clases[5].celdas[5], 'LCL');
  });

  test('Con errores de lectura en los días, rayas de la tabla y un título encima', () {
    final palabras = foto(dias: ['LUNES', 'MARTES', 'MIERC0LES', 'JUEVES', 'VIERNES'], casillas: clasesFoto, horas: horasFoto)
      ..addAll([p('|', 125, 300), p('|', 275, 420), p('Horario', 400, 30), p('2º', 470, 30), p('Bachillerato', 560, 30)]);
    final lectura = leerHorario(palabras)!;
    expect(lectura.dias, [1, 2, 3, 4, 5]);
    expect(lectura.casillasLlenas, 30);
    expect(lectura.filas.first.inicio, 8 * 60 + 30);
  });

  test('Una foto torcida (5 grados) se endereza', () {
    final angulo = 5 * pi / 180;
    final torcida = [
      for (final w in foto(horas: horasFoto))
        PalabraLeida(
          w.texto,
          Rect.fromCenter(
            center: Offset(w.cx * cos(angulo) - w.cy * sin(angulo), w.cx * sin(angulo) + w.cy * cos(angulo)),
            width: w.caja.width,
            height: w.caja.height,
          ),
        ),
    ];
    final lectura = leerHorario(torcida)!;
    expect(lectura.dias, [1, 2, 3, 4, 5]);
    expect(lectura.casillasLlenas, 30);
    expect(lectura.clases.first.celdas, {1: 'MAT', 2: 'LCL', 3: 'ING', 4: 'FyQ', 5: 'MAT'});
    expect(lectura.clases.last.celdas[5], 'LCL');
    expect(lectura.horas!.duracionClase, 55);
  });

  test('Una foto sin horario no se lee', () {
    expect(leerHorario([p('Hola', 100, 100), p('qué', 160, 100), p('tal', 200, 100)]), isNull);
    expect(leerHorario(const []), isNull);
  });

  group('Aclarar lo leído', () {
    const tuyas = [
      Asignatura(id: 'm', nombre: 'Matemáticas II', colorId: 'tonal:cielo'),
      Asignatura(id: 'b', nombre: 'Biología', colorId: 'tonal:menta'),
      Asignatura(id: 'f', nombre: 'Física', colorId: 'tonal:coral'),
    ];

    test('Abreviaturas y tus asignaturas', () {
      String? nombre(String t) => interpretar(t, tuyas).nombre;
      expect(nombre('MAT'), 'Matemáticas II');
      expect(nombre('Mates'), 'Matemáticas II');
      expect(nombre('LCL'), 'Lengua Castellana y Literatura');
      expect(nombre('FyQ'), 'Física y Química');
      expect(nombre('F. y Q.'), 'Física y Química');
      expect(nombre('FIS'), 'Física');
      expect(nombre('Ed. Física'), 'Educación Física');
      expect(nombre('EF'), 'Educación Física');
      expect(nombre('Hª España'), 'Historia de España');
      expect(nombre('HES'), 'Historia de España');
      expect(nombre('BIOLOGIA'), 'Biología');
      expect(nombre('Bio'), 'Biología');
      expect(interpretar('MAT II', const []).nombre, 'Matemáticas II');
      expect(interpretar('Lat. 1', const []).nombre, 'Latín I');
      // Con el nombre que tú le pusiste, aunque no sea igual.
      const otras = [
        Asignatura(id: 'l', nombre: 'Lengua y Literatura', colorId: 'tonal:rosa'),
        Asignatura(id: 'h', nombre: 'Historia de España', colorId: 'tonal:arena'),
        Asignatura(id: 'f', nombre: 'Física', colorId: 'tonal:coral'),
      ];
      expect(interpretar('LCL', otras).nombre, 'Lengua y Literatura');
      expect(interpretar('Lengua Castellana', otras).nombre, 'Lengua y Literatura');
      expect(interpretar('HdA', otras).nombre, isNot('Historia de España'));
      expect(interpretar('FyQ', otras).nombre, 'Física y Química');
    });

    test('El aula se separa del nombre', () {
      expect((interpretar('ING A12', tuyas).nombre, interpretar('ING A12', tuyas).aula), ('Inglés', 'A12'));
      expect(interpretar('Aula 3 Bio', tuyas).aula, 'Aula 3');
      expect(interpretar('Aula 3 Bio', tuyas).nombre, 'Biología');
      expect(interpretar('Física (Lab. 2)', tuyas).nombre, 'Física');
      expect(claveLeida('Mat. Aula 12'), claveLeida('MAT'));
    });

    test('Lo que no se entiende se marca para aclararlo', () {
      expect(interpretar('Fsica', tuyas), isA<Interpretacion>().having((i) => i.nombre, 'nombre', 'Física'));
      final raro = interpretar('Xyzzy', tuyas);
      expect((raro.nombre, raro.seguro), ('Xyzzy', false));
      expect(interpretar('MAT', tuyas).seguro, isTrue);
      expect(interpretar('12', tuyas).nombre, isNull);
    });

    test('Sugerencias para aclarar', () {
      expect(sugerencias('LCL', const []).first, 'Lengua Castellana y Literatura');
      expect(sugerencias('Matem', tuyas).first, 'Matemáticas II');
    });
  });

  test('Las horas leídas encajan con Ajustes › Horas', () {
    const h = HorasDia(entrada: 510, duracionClase: 55, numClases: 6, recreos: [RecreoJornada(despuesDeClase: 3, duracion: 30)]);
    expect(const Jornada().conNormal(h).salida, 14 * 60 + 30);
  });
}
