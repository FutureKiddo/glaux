import 'package:app_estudios/features/examenes/analizador_recordatorios.dart';
import 'package:app_estudios/features/examenes/modelos.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:flutter_test/flutter_test.dart';

// Asignaturas de ejemplo (como las pondría alguien de Bachillerato).
const asignaturas = [
  Asignatura(id: 'mat', nombre: 'Matemáticas II', colorId: 'acento:cielo'),
  Asignatura(id: 'fyq', nombre: 'Física y Química', colorId: 'tonal:melocoton'),
  Asignatura(id: 'len', nombre: 'Lengua y Literatura', colorId: 'tonal:rosa'),
  Asignatura(id: 'his', nombre: 'Historia de España', colorId: 'tonal:arena'),
  Asignatura(id: 'ing', nombre: 'Inglés', colorId: 'tonal:lavanda'),
  Asignatura(id: 'fil', nombre: 'Filosofía', colorId: 'acento:rosa'),
  Asignatura(id: 'tec', nombre: 'Tecnología e Ingeniería II', colorId: 'tonal:agua'),
];

List<RecordatorioDetectado> analizar(String texto, DateTime fecha, {List<Asignatura> con = asignaturas}) =>
    analizarRecordatorios(texto, fechaMensaje: fecha, asignaturas: con).recordatorios;

void main() {
  // Mensajes reales del grupo de clase (fechas de 2026).
  test('Estudiar, trabajo en parejas y lengua', () {
    final r = analizar(
      'Dorina: RECORDATORIOS: 1. Estudiar tecnología  2. trabajo de física y química ( parejas)  3. lengua organizador',
      DateTime(2026, 10, 12), // lunes
    );
    expect(r, hasLength(3));
    expect((r[0].tipo, r[0].asignaturaId, r[0].titulo), (TipoTarea.estudio, 'tec', 'Estudiar tecnología'));
    expect((r[1].tipo, r[1].asignaturaId, r[1].detalle), (TipoTarea.tarea, 'fyq', 'Parejas'));
    expect(r[1].titulo, 'Trabajo de física y química');
    expect((r[2].tipo, r[2].asignaturaId), (TipoTarea.tarea, 'len'));
    // Sin fecha en el mensaje: para el próximo día de clase (martes).
    expect(r[0].fecha, DateTime(2026, 10, 13));
    expect(r[0].fechaSupuesta, isTrue);
  });

  test('MAYÚSCULAS y cosas que traer', () {
    final r = analizar('RECORDATORIOS: 1. Inglés tarea 2. lengua texto (tarea) 3. TRAER DINERO BANDA!', DateTime(2026, 10, 11));
    expect(r.map((x) => x.tipo), [TipoTarea.tarea, TipoTarea.tarea, TipoTarea.otro]);
    expect(r[0].asignaturaId, 'ing');
    expect(r[1].detalle, 'Tarea');
    expect(r[2].titulo, 'Traer dinero banda!');
    expect(r[2].asignaturaId, isNull);
  });

  test('Vídeo con nota entre paréntesis y palabras sin tilde', () {
    final r = analizar(
      'RECORDATORIOS: 1. Video Filosofia ( 3 min MÍNIMO) en parejas o individualmente  2. el ejercicio de mates',
      DateTime(2026, 10, 8),
    );
    expect((r[0].tipo, r[0].asignaturaId, r[0].detalle), (TipoTarea.tarea, 'fil', '3 min MÍNIMO'));
    expect((r[1].tipo, r[1].asignaturaId), (TipoTarea.tarea, 'mat'));
  });

  test('Números dentro de los puntos no los parten', () {
    final r = analizar(
      'RECORDATORIOS: 1. Tecnología 8,9 y10 2. matemáticas 4 y 5 ( mandárselo por correo porque no hay clase',
      DateTime(2026, 10, 1),
    );
    expect(r, hasLength(2));
    expect(r[0].titulo, 'Tecnología 8,9 y10');
    expect(r[0].asignaturaId, 'tec');
    expect(r[1].titulo, 'Matemáticas 4 y 5');
    expect(r[1].detalle, 'Mandárselo por correo porque no hay clase');
  });

  test('Elegir tema y ejercicio con n13', () {
    final r = analizar(
      'RECORDATORIOS  1. Elegir tema para el Debate 2. hacer ejercicio matemáticas ( derivar ) n13 3. Estudiar historia',
      DateTime(2026, 10, 7),
    );
    expect(r, hasLength(3));
    expect(r[0].tipo, TipoTarea.otro);
    expect((r[1].tipo, r[1].asignaturaId, r[1].detalle), (TipoTarea.tarea, 'mat', 'Derivar'));
    expect(r[1].titulo, 'Hacer ejercicio matemáticas n13');
    expect((r[2].tipo, r[2].asignaturaId), (TipoTarea.estudio, 'his'));
  });

  test('"Traer para el lunes" pone la fecha del lunes', () {
    // 2/10/2026 es viernes → el lunes es el 5.
    final r = analizar(
      'RECORDATORIOS: 1. Traer para el lunes el dinero de la banda para la orla 7 euros  2. hacer el test de inglés',
      DateTime(2026, 10, 2),
    );
    expect(r[0].fecha, DateTime(2026, 10, 5));
    expect(r[0].fechaSupuesta, isFalse);
    expect(r[0].titulo, 'Traer el dinero de la banda para la orla 7 euros');
    expect(r[0].tipo, TipoTarea.otro);
  });

  test('Exámenes con fecha y con errata ("exmane")', () {
    final r = analizar(
      'RECORDATORIOS: 1. Examen de física 19 de octubre  2. exmane historia de España 8 de octubre',
      DateTime(2026, 9, 28),
    );
    expect((r[0].tipo, r[0].asignaturaId, r[0].fecha), (TipoTarea.examen, 'fyq', DateTime(2026, 10, 19)));
    expect(r[0].titulo, 'Examen de física');
    expect((r[1].tipo, r[1].asignaturaId, r[1].fecha), (TipoTarea.examen, 'his', DateTime(2026, 10, 8)));
    expect(r[1].titulo, 'Examen historia de España');
  });

  test('Correo al profesor y un solo punto con punto y coma', () {
    final a = analizar(
      'RECORDATORIOS 1. Mandar correo electrónico al profesor de mates quienes tengan matemáticas',
      DateTime(2026, 9, 30),
    );
    expect((a.single.tipo, a.single.asignaturaId), (TipoTarea.otro, 'mat'));
    final b = analizar('RECORDATORIOS; 1. Ejercicio de tecnología', DateTime(2026, 9, 29));
    expect((b.single.tipo, b.single.asignaturaId), (TipoTarea.tarea, 'tec'));
  });

  test('Mensaje vacío o sin puntos', () {
    expect(analizar('Dorina: RECORDATORIOS:', DateTime(2026, 10, 12)), isEmpty);
    expect(analizar('   ', DateTime(2026, 10, 12)), isEmpty);
  });

  test('Varios mensajes copiados de WhatsApp a la vez, cada uno con su fecha', () {
    final res = analizarRecordatorios(
      '[28/9/26, 21:03] Dorina: RECORDATORIOS: 1. Examen de física el jueves\n'
      '[1/10/26, 20:15] Dorina: RECORDATORIOS: 1. Inglés tarea para mañana',
      fechaMensaje: DateTime(2026, 10, 14),
      asignaturas: asignaturas,
    );
    final r = res.recordatorios;
    expect(r, hasLength(2));
    expect(r[0].fecha, DateTime(2026, 10, 1)); // jueves después del lunes 28/9
    expect(r[1].fecha, DateTime(2026, 10, 2)); // mañana del 1/10
    expect(res.fechaMensaje, DateTime(2026, 9, 28));
  });

  test('Asignatura que aún no tienes: la sugiere', () {
    final r = analizar('RECORDATORIOS: 1. Estudiar biología', DateTime(2026, 10, 12), con: const []);
    expect(r.single.asignaturaId, isNull);
    expect(r.single.asignaturaSugerida, 'Biología');
  });

  test('"Por la mañana" no es una fecha y "mañana" sí', () {
    final a = analizar('RECORDATORIOS: 1. Traer la autorización por la mañana', DateTime(2026, 10, 12));
    expect(a.single.fechaSupuesta, isTrue);
    final b = analizar('RECORDATORIOS PARA MAÑANA: 1. Ejercicios de inglés 2. Traer calculadora', DateTime(2026, 10, 12));
    expect(b.map((x) => x.fecha), [DateTime(2026, 10, 13), DateTime(2026, 10, 13)]);
    expect(b.first.fechaSupuesta, isFalse);
  });

  group('Cambios de fecha', () {
    final lunes = DateTime(2026, 10, 12);

    test('"se pasa al jueves"', () {
      final r = analizar('RECORDATORIOS: 1. El examen de física y química se pasa al jueves', lunes).single;
      expect((r.esCambio, r.tipo, r.asignaturaId, r.fecha, r.fechaAnterior),
          (true, TipoTarea.examen, 'fyq', DateTime(2026, 10, 15), null));
      expect(r.titulo, 'Examen de física y química');
    });

    test('"el del martes se aplaza al 22 de octubre"', () {
      final r = analizar('El examen de historia del martes se aplaza al 22 de octubre', lunes).single;
      expect((r.esCambio, r.asignaturaId, r.fecha, r.fechaAnterior),
          (true, 'his', DateTime(2026, 10, 22), DateTime(2026, 10, 13)));
    });

    test('"ya no es el martes, es el viernes"', () {
      final r = analizar('La entrega de mates ya no es el martes, es el viernes', lunes).single;
      expect((r.esCambio, r.tipo, r.asignaturaId, r.fecha, r.fechaAnterior),
          (true, TipoTarea.entrega, 'mat', DateTime(2026, 10, 16), DateTime(2026, 10, 13)));
    });

    test('"el jueves en vez del miércoles"', () {
      final r = analizar('Examen de inglés el jueves en vez del miércoles', lunes).single;
      expect((r.esCambio, r.fecha, r.fechaAnterior), (true, DateTime(2026, 10, 15), DateTime(2026, 10, 14)));
    });

    test('Un recordatorio normal no es un cambio', () {
      final r = analizar('Examen de inglés el jueves', lunes).single;
      expect(r.esCambio, isFalse);
    });
  });
}
