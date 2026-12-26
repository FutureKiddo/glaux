// Glaux 2: lo que toca hoy, la línea del día y los bloques de estudio (lógica pura).
import 'package:app_estudios/comunes/pasos.dart';
import 'package:app_estudios/core/datos_ejemplo.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/features/examenes/modelos.dart';
import 'package:app_estudios/features/habitos/modelos.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:app_estudios/features/hoy/linea_dia.dart';
import 'package:app_estudios/features/hoy/que_toca.dart';
import 'package:app_estudios/features/hoy/tu_dia_page.dart';
import 'package:app_estudios/features/planificador/planificador.dart';
import 'package:app_estudios/features/pomodoro/modelos.dart';
import 'package:app_estudios/features/temario/modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() => initializeDateFormatting(kLocale));

  final horario = DatosEjemplo.horario();
  // Lunes 12 de octubre de 2026, por la tarde.
  final lunes = DateTime(2026, 10, 12, 17, 40);
  final hoy = soloFecha(lunes);
  DateTime dia(int mas) => DateTime(hoy.year, hoy.month, hoy.day + mas);
  Tema tema(String id, String titulo, EstadoTema e, {String asignatura = 'fis', int orden = 0, DateTime? repaso, DateTime? estudiado}) =>
      Tema(id: id, asignaturaId: asignatura, titulo: titulo, estado: e, orden: orden, proximoRepaso: repaso, estudiadoEn: estudiado);
  Tarea examen(String id, String asignatura, DateTime fecha, {bool hecha = false}) =>
      Tarea(id: id, tipo: TipoTarea.examen, titulo: 'Examen', asignaturaId: asignatura, fecha: fecha, hecha: hecha);

  group('hoy toca', () {
    test('un examen cerca manda: con los temas que faltan y las sesiones hasta el día', () {
      final temas = [
        tema('1', 'Tema 1 · Cinemática', EstadoTema.repasado),
        tema('4', 'Tema 4 · Campo eléctrico', EstadoTema.pendiente, orden: 3),
        tema('5', 'Tema 5 · Campo magnético', EstadoTema.pendiente, orden: 4),
      ];
      final t = calcularQueToca(ahora: lunes, horario: horario, tareas: [examen('e', 'fis', dia(4))], temas: temas, sesiones: const [])!;
      expect(t.motivo, MotivoToca.examen);
      expect(t.asignatura.id, 'fis');
      expect(t.titular, 'Hoy toca Física.');
      expect(t.explicacion, 'El examen es el viernes y te faltan los temas 4 y 5. '
          'Con dos sesiones de 50 minutos, hoy y mañana, llegas de sobra.');
      expect(t.tema!.id, '4');
      expect(t.dias, 4);
    });

    test('examen mañana con tres temas: va justo', () {
      final temas = [for (var i = 1; i <= 3; i++) tema('$i', 'Tema $i', EstadoTema.pendiente, orden: i)];
      final t = calcularQueToca(ahora: lunes, horario: horario, tareas: [examen('e', 'fis', dia(1))], temas: temas, sesiones: const [])!;
      expect(t.explicacion, contains('mañana'));
      expect(t.explicacion, contains('Va justo'));
      expect(t.sesionesHoy, 3);
    });

    test('examen hoy, sin temario, y examen con todo visto', () {
      final hoyMismo = calcularQueToca(ahora: lunes, horario: horario, tareas: [examen('e', 'mat', dia(0))], temas: const [], sesiones: const [])!;
      expect(hoyMismo.explicacion, startsWith('El examen es hoy.'));
      expect(hoyMismo.minutosSesion, 25);
      final visto = calcularQueToca(
        ahora: lunes,
        horario: horario,
        tareas: [examen('e', 'fis', dia(9))],
        temas: [tema('1', 'Tema 1', EstadoTema.repasado)],
        sesiones: const [],
      )!;
      expect(visto.explicacion, contains('ya has visto todos los temas'));
      // A más de una semana se dice el día del mes.
      expect(visto.explicacion, contains('el miércoles 21'));
    });

    test('los exámenes hechos, sin asignatura o a más de 14 días no cuentan', () {
      final t = calcularQueToca(
        ahora: lunes,
        horario: horario,
        tareas: [examen('a', 'fis', dia(2), hecha: true), examen('b', 'zzz', dia(2)), examen('c', 'his', dia(20))],
        temas: const [],
        sesiones: const [],
      )!;
      expect(t.motivo, MotivoToca.menosTocada);
    });

    test('sin exámenes: los repasos de hoy, luego las entregas, luego la menos tocada', () {
      final repaso = calcularQueToca(
        ahora: lunes,
        horario: horario,
        tareas: const [],
        temas: [tema('q', 'Formulación', EstadoTema.estudiado, asignatura: 'qui', repaso: hoy, estudiado: dia(-3))],
        sesiones: const [],
      )!;
      expect(repaso.motivo, MotivoToca.repaso);
      expect(repaso.explicacion, 'Toca repasar «Formulación» (lo estudiaste hace 3 días). Un repaso de 25 minutos ahora vale más que releerlo todo la víspera.');
      final entrega = calcularQueToca(
        ahora: lunes,
        horario: horario,
        tareas: [
          Tarea(id: 'x', tipo: TipoTarea.entrega, titulo: 'Ejercicios de integrales', asignaturaId: 'mat', fecha: dia(2), pasos: const [Paso('a'), Paso('b', hecho: true), Paso('c')]),
        ],
        temas: const [],
        sesiones: const [],
      )!;
      expect(entrega.motivo, MotivoToca.entrega);
      expect(entrega.explicacion, 'Entregas «Ejercicios de integrales» el miércoles. Te quedan dos pasos. Una sesión de 50 minutos hoy y te lo quitas de encima.');
      // Mañana (martes): lo que menos has tocado esta semana.
      final menos = calcularQueToca(
        ahora: lunes,
        horario: horario,
        tareas: const [],
        temas: const [],
        sesiones: [
          for (final a in ['mat', 'fis', 'qui', 'len', 'his']) SesionEstudio(id: a, asignaturaId: a, inicio: lunes.subtract(const Duration(hours: 2)), minutos: 25),
        ],
      )!;
      expect(menos.motivo, MotivoToca.menosTocada);
      expect(menos.asignatura.id, 'fil'); // la única de mañana sin estudiar
      expect(menos.explicacion, 'Mañana tienes Filosofía y es la que menos has tocado esta semana. Con una sesión de 25 minutos vas al día.');
    });

    test('sin horario ni nada: no toca nada', () {
      expect(calcularQueToca(ahora: lunes, horario: const Horario(asignaturas: [], clases: []), tareas: const [], temas: const [], sesiones: const []), isNull);
    });

    test('los temas en texto', () {
      Tema t(String titulo) => tema(titulo, titulo, EstadoTema.pendiente);
      expect(temasEnTexto([t('Tema 4 · Campo')]), 'el tema 4');
      expect(temasEnTexto([t('Tema 4'), t('Tema 5'), t('Tema 6')]), 'los temas 4, 5 y 6');
      expect(temasEnTexto([t('Dinámica'), t('Energía')]), 'Dinámica y Energía');
      expect(temasEnTexto([for (var i = 0; i < 5; i++) t('Unidad $i')]), 'cinco temas');
      expect(temasEnTexto([for (var i = 0; i < 4; i++) t('Parte $i')]), 'cuatro temas');
      expect(enLetra(2), 'dos');
      expect(enLetra(12), '12');
    });

    test('cinco veces lo mismo da lo mismo (es puro)', () {
      final temas = [tema('4', 'Tema 4', EstadoTema.pendiente)];
      final primero = calcularQueToca(ahora: lunes, horario: horario, tareas: [examen('e', 'fis', dia(3))], temas: temas, sesiones: const [])!.explicacion;
      for (var i = 0; i < 5; i++) {
        expect(calcularQueToca(ahora: lunes, horario: horario, tareas: [examen('e', 'fis', dia(3))], temas: temas, sesiones: const [])!.explicacion, primero);
      }
    });
  });

  group('bloques de estudio', () {
    test('van y vuelven de un plan', () {
      final b = BloqueEstudio(id: 'b', dia: hoy, inicio: 20 * 60, minutos: 50, asignaturaId: 'his', titulo: 'resumen del tema 3');
      final p = b.aPlan(lunes);
      expect(p.tipo, 'bloque');
      expect(p.clave, '2026-10-12');
      final vuelta = BloqueEstudio.dePlan(p)!;
      expect((vuelta.inicio, vuelta.minutos, vuelta.asignaturaId, vuelta.titulo, vuelta.fin), (1200, 50, 'his', 'resumen del tema 3', 1250));
      // Datos raros: se corrigen o se ignoran.
      expect(BloqueEstudio.dePlan(Plan(id: 'x', tipo: 'bloque', clave: 'mal', creado: lunes)), isNull);
      final largo = BloqueEstudio.dePlan(Plan(id: 'y', tipo: 'bloque', clave: '2026-10-12', datos: {'inicio': 1500, 'minutos': 999}, creado: lunes))!;
      expect((largo.inicio, largo.minutos), (24 * 60 - 5, BloqueEstudio.maximo));
      expect(BloqueEstudio.dePlan(Plan(id: 'z', tipo: 'top3', clave: '2026-10-12', creado: lunes)), isNull);
    });

    test('el primer hueco libre', () {
      final ocupado = [(510, 870), (1020, 1070)]; // clases hasta 14:30, un bloque de 17:00 a 17:50
      expect(BloqueEstudio.huecoLibre(ocupado, 870, 50), 870); // 14:30
      expect(BloqueEstudio.huecoLibre(ocupado, 1000, 50), 1080); // no cabe antes de las 17: a las 18:00
      expect(BloqueEstudio.huecoLibre(ocupado, 1061, 25), 1080);
      expect(BloqueEstudio.huecoLibre(ocupado, 23 * 60 + 30, 50), isNull);
    });
  });

  group('la línea del día', () {
    final bloques = [
      BloqueEstudio(id: 'b1', dia: hoy, inicio: 17 * 60, minutos: 50, asignaturaId: 'fis', titulo: 'ejercicios'),
      BloqueEstudio(id: 'b2', dia: hoy, inicio: 20 * 60, minutos: 50, asignaturaId: 'his', titulo: 'resumen'),
      BloqueEstudio(id: 'b3', dia: hoy, inicio: 21 * 60, minutos: 20, asignaturaId: 'ing'),
    ];
    final habitos = [Habito(id: 'h', nombre: 'Leer 20 minutos', icono: 'leer', dias: const {1, 2, 3, 4, 5, 6, 7}, hora: 22 * 60 + 30)];
    const gimnasio = Actividad(id: 'g', nombre: 'Gimnasio', dias: {1, 3, 5}, inicio: 18 * 60, fin: 19 * 60, colorId: 'tonal:menta', lugar: 'Nemeus');

    LineaDelDia linea({DateTime? ahora, List<SesionEstudio> sesiones = const [], DateTime? de}) => lineaDelDia(
      dia: de ?? hoy,
      ahora: ahora ?? lunes,
      horario: horario,
      bloques: bloques,
      actividades: const [gimnasio],
      habitos: habitos,
      sesiones: sesiones,
    );

    test('la línea en filas: cada clase con su hora, recreos, ratos libres y la raya de ahora', () {
      final l = linea(de: hoy, ahora: DateTime(hoy.year, hoy.month, hoy.day + 1, 9));
      final filas = filasDelDia(l, horario.clasesDelDia(hoy));
      expect(filas.whereType<FilaClase>().length, 6);
      expect(filas.whereType<FilaAhora>(), isEmpty); // no es hoy
      // Todo en orden de hora.
      for (var i = 1; i < filas.length; i++) {
        expect(filas[i].inicio >= filas[i - 1].inicio, isTrue, reason: 'fila $i fuera de orden');
      }
      // De 14:30 (fin de clase) a 17:00 (Física): libre; de 18:00 a 19:00 el gimnasio pegado (10 min: no).
      final libres = [for (final f in filas.whereType<FilaLibre>()) (f.inicio, f.fin)];
      expect(libres, containsAll([(870, 1020), (19 * 60, 20 * 60), (21 * 60 + 20, 22 * 60 + 30)]));
      expect(libres.any((r) => r.$1 == 17 * 60 + 50), isFalse);
      // Los recreos: cada hueco de 10 min o más entre dos clases.
      final clases = horario.clasesDelDia(hoy);
      final recreos = [for (var i = 1; i < clases.length; i++) if (clases[i].inicio - clases[i - 1].fin >= 10) i].length;
      expect(filas.whereType<FilaRecreo>().length, recreos);
    });

    test('si ahora cae en un rato libre, lo libre cuenta desde ahora', () {
      final l = linea(de: hoy, ahora: DateTime(hoy.year, hoy.month, hoy.day, 15));
      final filas = filasDelDia(l, horario.clasesDelDia(hoy));
      final i = filas.indexWhere((f) => f is FilaAhora);
      expect(filas[i].inicio, 900);
      final siguiente = filas[i + 1];
      expect(siguiente, isA<FilaLibre>());
      expect(((siguiente as FilaLibre).inicio, siguiente.fin), (900, 1020));
      expect(filas.whereType<FilaLibre>().any((f) => f.inicio == 870), isFalse);
      // Y si queda poco (menos de 45 min), no sale.
      final casi = filasDelDia(linea(de: hoy, ahora: DateTime(hoy.year, hoy.month, hoy.day, 16, 30)), horario.clasesDelDia(hoy));
      final j = casi.indexWhere((f) => f is FilaAhora);
      expect(casi[j + 1], isA<FilaCosa>());
    });

    test('las clases juntas, luego todo por hora, y el resumen', () {
      final l = linea();
      expect(l.clases, 6);
      expect(l.bloques, 3);
      expect(l.resumen, '6 clases y 3 bloques de estudio');
      final c = l.bloqueClases!;
      expect((c.inicio, c.fin, c.detalle), (510, 870, '8:30 – 14:30'));
      expect(c.asignaturas.map((a) => a.id), ['mat', 'fis', 'len', 'ing', 'his', 'qui']);
      expect(c.hecho, isTrue);
      expect([for (final e in l.despues) e.titulo], ['Física', 'Gimnasio', 'Historia de España', 'Inglés', 'Leer 20 minutos']);
      expect(l.despues.first.detalle, 'ejercicios'); // lo que vas a hacer, aparte
      // Las clases acaban a las 14:30: la línea empieza a las 15:00.
      expect((l.desde, l.hasta), (15 * 60, 23 * 60));
    });

    test('el bloque estudiado se da por hecho y lo siguiente es lo primero que queda', () {
      final l = linea(sesiones: [SesionEstudio(id: 's', asignaturaId: 'fis', inicio: DateTime(2026, 10, 12, 17, 5), minutos: 25)]);
      final fisica = l.despues.first;
      expect(fisica.hecho, isTrue);
      // A las 17:40 lo siguiente es el gimnasio (de 18 a 19).
      expect(l.siguiente!.titulo, 'Gimnasio');
      final tarde = linea(ahora: DateTime(2026, 10, 12, 19, 30));
      expect((tarde.siguiente!.titulo, tarde.siguiente!.detalle), ('Historia de España', 'resumen'));
      expect(tarde.minutoAhora, 19 * 60 + 30);
      // En otro día no hay «ahora» ni «siguiente».
      final otro = linea(de: dia(1));
      expect(otro.minutoAhora, isNull);
      expect(otro.siguiente, isNull);
      expect(otro.bloques, 0);
      expect(otro.resumen, '6 clases');
    });

    test('lo estudiado sin bloque sale como hecho, salvo si fue en horas de clase', () {
      final l = linea(sesiones: [
        SesionEstudio(id: 'tarde', asignaturaId: 'qui', inicio: DateTime(2026, 10, 12, 16, 0), minutos: 30),
        SesionEstudio(id: 'clase', asignaturaId: 'mat', inicio: DateTime(2026, 10, 12, 10, 0), minutos: 25),
      ]);
      final sueltas = l.despues.where((e) => e.tipo == TipoEnLinea.sesion).toList();
      expect(sueltas.map((e) => e.id), ['tarde']);
      expect(sueltas.single.detalle, '30 min estudiados');
      expect(l.desde, 15 * 60);
    });

    test('un sábado sin nada', () {
      final sabado = lineaDelDia(dia: dia(5), ahora: lunes, horario: horario, bloques: const [], actividades: const [], habitos: const [], sesiones: const []);
      expect(sabado.elementos, isEmpty);
      expect(sabado.resumen, 'Nada apuntado');
      expect((sabado.desde, sabado.hasta), (16 * 60, 20 * 60));
    });

    test('un día sin clase con un bloque', () {
      final b = [BloqueEstudio(id: 'x', dia: dia(5), inicio: 11 * 60, minutos: 50)];
      final l = lineaDelDia(dia: dia(5), ahora: lunes, horario: horario, bloques: b, actividades: const [], habitos: const [], sesiones: const []);
      expect(l.resumen, 'Sin clase · 1 bloque de estudio');
      expect(l.despues.single.titulo, 'Estudiar');
      expect((l.desde, l.hasta), (11 * 60, 15 * 60));
    });
  });
}
