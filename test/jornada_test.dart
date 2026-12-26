import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/datos/base_datos.dart';
import 'package:app_estudios/features/horario/horario_provider.dart';
import 'package:app_estudios/features/horario/jornada.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // 8:30, 6 clases de 55 min y recreo de 30 min tras la 3.ª: se sale a las 14:30.
  const normal = Jornada();
  // Los martes, clases de 45 min: se sale a las 13:30.
  final conMartes = normal.conEspecial(2, normal.normal.copyWith(duracionClase: 45));

  test('Un día con horario especial tiene sus propias horas', () {
    expect(hora(conMartes.horasDe(1).salida), '14:30');
    expect(hora(conMartes.horasDe(2).salida), '13:30');
    expect(conMartes.esEspecial(2), isTrue);
    expect(conMartes.esEspecial(3), isFalse);
    expect([for (final f in conMartes.franjas(2)) '${hora(f.inicio)}-${hora(f.fin)}'], [
      '8:30-9:15', '9:15-10:00', '10:00-10:45', '10:45-11:15', // recreo
      '11:15-12:00', '12:00-12:45', '12:45-13:30',
    ]);
    // Quitarlo deja el día como los demás.
    expect(conMartes.conEspecial(2, null).esEspecial(2), isFalse);
  });

  test('Se guarda y se lee (y lo guardado antes, sin días especiales, sigue valiendo)', () {
    final leida = Jornada.fromJson(conMartes.toJson());
    expect(leida.horasDe(2).duracionClase, 45);
    expect(leida.horasDe(2).recreos.single.duracion, 30);
    expect(leida.normal.duracionClase, 55);

    const antigua = '{"entrada":510,"duracionClase":55,"numClases":6,'
        '"recreos":[{"despues":3,"duracion":30}],"dias":[1,2,3,4,5]}';
    expect(Jornada.fromJson(antigua).especiales, isEmpty);
  });

  test('El horario pone a cada clase las horas de su día', () {
    const asignaturas = [Asignatura(id: 'fis', nombre: 'Física', colorId: 'tonal:menta')];
    final filas = [
      for (final dia in [1, 2])
        FilaClase(
          id: 'c$dia',
          asignaturaId: 'fis',
          diaSemana: dia,
          franja: 3,
          actualizadoEn: DateTime(2026),
          borrado: false,
        ),
    ];
    final h = construirHorario(asignaturas: asignaturas, filas: filas, jornada: conMartes);
    String horas(int dia) {
      final c = h.clases.firstWhere((c) => c.diaSemana == dia);
      return '${hora(c.inicio)}-${hora(c.fin)}';
    }

    expect(horas(1), '11:45-12:40'); // lunes: 4.ª clase normal
    expect(horas(2), '11:15-12:00'); // martes: 4.ª clase corta
    expect(h.recreosDe(1).map((r) => '${hora(r.inicio)}-${hora(r.fin)}'), ['11:15-11:45']);
    expect(h.recreosDe(2).map((r) => '${hora(r.inicio)}-${hora(r.fin)}'), ['10:45-11:15']);
  });
}
