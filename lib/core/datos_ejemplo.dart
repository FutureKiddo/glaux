// Datos inventados para la fase 1, para ver la app "llena".
// En la fase 2 se sustituyen por los datos reales guardados en la base de datos.
import '../features/cartera/cartera.dart';
import '../features/examenes/modelos.dart';
import '../features/habitos/modelos.dart';
import '../features/hoy/linea_dia.dart';
import '../features/planificador/planificador.dart';
import '../features/pomodoro/modelos.dart';
import '../features/temario/modelos.dart';
import '../features/horario/modelos.dart';
import '../features/notas/modelos.dart';
import '../datos/repositorio.dart';
import 'formato.dart';

abstract final class DatosEjemplo {
  static const asignaturas = [
    Asignatura(id: 'mat', nombre: 'Matemáticas II', colorId: 'acento:cielo'),
    Asignatura(id: 'fis', nombre: 'Física', colorId: 'tonal:melocoton'),
    Asignatura(id: 'qui', nombre: 'Química', colorId: 'tonal:menta'),
    Asignatura(id: 'len', nombre: 'Lengua y Literatura', colorId: 'tonal:rosa'),
    Asignatura(id: 'his', nombre: 'Historia de España', colorId: 'tonal:arena'),
    Asignatura(id: 'ing', nombre: 'Inglés', colorId: 'tonal:lavanda'),
    Asignatura(id: 'fil', nombre: 'Filosofía', colorId: 'acento:rosa'),
  ];

  static const _aulas = {
    'mat': 'Aula 12',
    'fis': 'Lab. de Física',
    'qui': 'Lab. de Química',
    'len': 'Aula 12',
    'his': 'Aula 14',
    'ing': 'Aula 8',
    'fil': 'Aula 14',
  };

  /// Franjas: 3 clases, recreo de 11:15 a 11:45 y otras 3 clases.
  static const _franjas = [
    (510, 565), // 8:30 – 9:25
    (565, 620), // 9:25 – 10:20
    (620, 675), // 10:20 – 11:15
    (705, 760), // 11:45 – 12:40
    (760, 815), // 12:40 – 13:35
    (815, 870), // 13:35 – 14:30
  ];

  /// Qué asignatura hay en cada franja, de lunes a viernes.
  static const _semana = [
    ['mat', 'fis', 'len', 'ing', 'his', 'qui'], // lunes
    ['qui', 'mat', 'fil', 'len', 'fis', 'his'], // martes
    ['his', 'ing', 'mat', 'fis', 'qui', 'len'], // miércoles
    ['fis', 'len', 'qui', 'mat', 'fil', 'ing'], // jueves
    ['ing', 'his', 'mat', 'qui', 'len', 'fis'], // viernes
  ];

  static Horario horario() {
    final clases = <ClaseHorario>[];
    for (var d = 0; d < _semana.length; d++) {
      for (var f = 0; f < _franjas.length; f++) {
        final asignatura = _semana[d][f];
        clases.add(ClaseHorario(
          id: 'c$d$f',
          asignaturaId: asignatura,
          diaSemana: d + 1,
          inicio: _franjas[f].$1,
          fin: _franjas[f].$2,
          aula: _aulas[asignatura],
          franja: f,
        ));
      }
    }
    return Horario(
      asignaturas: asignaturas,
      clases: clases,
      recreos: const [Recreo(675, 705)],
    );
  }

  /// Tareas repartidas en los próximos días de clase (siempre "en el futuro").
  static List<Tarea> tareas(DateTime hoy) => [
        Tarea(id: 'e1', asignaturaId: 'fis', tipo: TipoTarea.examen,
            titulo: 'Examen de Física', detalle: 'Tema 4: campo eléctrico', fecha: _diaLectivo(hoy, 1)),
        Tarea(id: 'e2', asignaturaId: 'mat', tipo: TipoTarea.entrega,
            titulo: 'Ejercicios de integrales', fecha: _diaLectivo(hoy, 3)),
        Tarea(id: 'e3', asignaturaId: 'his', tipo: TipoTarea.examen,
            titulo: 'Examen de Historia', detalle: 'La Restauración', fecha: _diaLectivo(hoy, 5)),
        Tarea(id: 'e4', asignaturaId: 'ing', tipo: TipoTarea.examen,
            titulo: 'Examen de Inglés', detalle: 'Unit 2: writing', fecha: _diaLectivo(hoy, 9)),
        Tarea(id: 'e5', asignaturaId: 'len', tipo: TipoTarea.tarea,
            titulo: 'Comentario de texto', fecha: _diaLectivo(hoy, 1)),
        Tarea(id: 'e6', asignaturaId: 'qui', tipo: TipoTarea.estudio,
            titulo: 'Estudiar formulación', fecha: _diaLectivo(hoy, 2)),
      ];
  /// EBAU: principios de junio (de este curso).
  static CuentaAtras ebau(DateTime hoy) {
    final anio = hoy.month >= 7 ? hoy.year + 1 : hoy.year;
    return CuentaAtras(id: 'ebau', nombre: 'EBAU', fecha: DateTime(anio, 6, 2));
  }

  static const notas = [
    Nota(id: 'n1', asignaturaId: 'mat', descripcion: 'Examen tema 1', valor: 7.5, peso: 40),
    Nota(id: 'n2', asignaturaId: 'mat', descripcion: 'Examen tema 2', valor: 8.2, peso: 40),
    Nota(id: 'n3', asignaturaId: 'mat', descripcion: 'Trabajo', valor: 9, peso: 20),
    Nota(id: 'n4', asignaturaId: 'fis', descripcion: 'Examen cinemática', valor: 6.8, peso: 60),
    Nota(id: 'n5', asignaturaId: 'fis', descripcion: 'Prácticas', valor: 7.5, peso: 40),
    Nota(id: 'n6', asignaturaId: 'qui', descripcion: 'Formulación', valor: 8.5, peso: 50),
    Nota(id: 'n7', asignaturaId: 'qui', descripcion: 'Estequiometría', valor: 7.9, peso: 50),
    Nota(id: 'n8', asignaturaId: 'len', descripcion: 'Comentario de texto', valor: 7.2, peso: 70),
    Nota(id: 'n9', asignaturaId: 'len', descripcion: 'Lectura obligatoria', valor: 8, peso: 30),
    Nota(id: 'n10', asignaturaId: 'his', descripcion: 'Examen siglo XIX', valor: 8.8, peso: 100),
    Nota(id: 'n11', asignaturaId: 'ing', descripcion: 'Reading', valor: 7, peso: 50),
    Nota(id: 'n12', asignaturaId: 'ing', descripcion: 'Speaking', valor: 7.6, peso: 50),
    Nota(id: 'n13', asignaturaId: 'fil', descripcion: 'Disertación', valor: 8, peso: 100),
  ];

  static const double mediaObjetivo = 8.5;

  static List<Habito> habitos(DateTime hoy) {
    Set<DateTime> ultimosDias(int cuantos, {bool hoyIncluido = false}) => {
          for (var i = hoyIncluido ? 0 : 1; i <= cuantos; i++)
            soloFecha(DateTime(hoy.year, hoy.month, hoy.day - i)),
        };
    return [
      Habito(id: 'h1', nombre: 'Repasar apuntes', icono: 'estudiar',
          dias: {1, 2, 3, 4, 5}, hora: 20 * 60 + 30, hechos: ultimosDias(8, hoyIncluido: true)),
      Habito(id: 'h2', nombre: 'Beber agua', icono: 'agua',
          dias: {1, 2, 3, 4, 5, 6, 7}, hechos: ultimosDias(6)),
      Habito(id: 'h3', nombre: 'Leer 20 minutos', icono: 'leer',
          dias: {1, 2, 3, 4, 5, 6, 7}, hora: 22 * 60 + 30, hechos: ultimosDias(3)),
      Habito(id: 'h4', nombre: 'Salir a correr', icono: 'deporte',
          dias: {1, 3, 5, 6}, hora: 18 * 60, hechos: ultimosDias(14)),
    ];
  }

  /// Mete el horario, las tareas, las notas, los hábitos y la cuenta atrás de ejemplo en la base de datos.
  /// (Ajustes → Pruebas, y los tests.) La jornada por defecto coincide con estas horas.
  static Future<void> cargarEnBaseDatos(Repositorio repo, {DateTime? hoy}) async {
    final dia = hoy ?? DateTime.now();
    for (final a in asignaturas) {
      await repo.guardarAsignatura(id: a.id, nombre: a.nombre, colorId: a.colorId);
    }
    for (final c in horario().clases) {
      await repo.ponerClase(diaSemana: c.diaSemana, franja: c.franja, asignaturaId: c.asignaturaId, aula: c.aula);
    }
    await repo.anadirTareas(tareas(dia));
    for (final n in notas) {
      await repo.guardarNota(n);
    }
    for (final h in habitos(dia)) {
      await repo.guardarHabito(h, nuevo: true);
      for (final d in h.hechos) {
        await repo.marcarHabito(h.id, d, hecho: true);
      }
    }
    final e = ebau(dia);
    await repo.guardarCuentaAtras(id: e.id, nombre: e.nombre, fecha: e.fecha);
  }
  /// El día de clase número [n] después de [hoy] (salta sábados y domingos).
  static DateTime _diaLectivo(DateTime hoy, int n) {
    var dia = soloFecha(hoy);
    var contados = 0;
    while (contados < n) {
      dia = DateTime(dia.year, dia.month, dia.day + 1);
      if (dia.weekday <= DateTime.friday) contados++;
    }
    return dia;
  }

  /// Lo de Glaux 2: temas de Física, el Top 3 de hoy, las metas de la semana, la rueda de la vida,
  /// la carta del domingo, tres bloques de estudio esta tarde, lo estudiado hoy y un gasto de la cartera.
  /// (Ajustes → Pruebas y las capturas.) [conSesiones]: también lo estudiado hoy.
  static Future<void> cargarPlanificador(Repositorio repo, {DateTime? hoy, bool conSesiones = true}) async {
    final ahora = hoy ?? DateTime.now();
    final dia = soloFecha(ahora);
    final ayer = DateTime(dia.year, dia.month, dia.day - 1);
    final temas = [
      ('Tema 1 · Cinemática', EstadoTema.repasado),
      ('Tema 2 · Dinámica', EstadoTema.repasado),
      ('Tema 3 · Energía', EstadoTema.estudiado),
      ('Tema 4 · Campo eléctrico', EstadoTema.pendiente),
      ('Tema 5 · Campo magnético', EstadoTema.pendiente),
    ];
    for (final (i, (titulo, estado)) in temas.indexed) {
      await repo.guardarTema(Tema(
        id: 'tf$i',
        asignaturaId: 'fis',
        titulo: titulo,
        orden: i,
        estado: estado,
        estudiadoEn: estado == EstadoTema.pendiente ? null : DateTime(dia.year, dia.month, dia.day - 9 + i),
        repasosHechos: estado == EstadoTema.repasado ? 3 : 1,
        proximoRepaso: estado == EstadoTema.estudiado ? DateTime(dia.year, dia.month, dia.day + 2) : null,
      ));
    }
    Plan plan(String id, String tipo, String clave, String texto, {bool hecho = false, int orden = 0, int? valor, Map<String, Object?> datos = const {}}) =>
        Plan(id: id, tipo: tipo, clave: clave, texto: texto, hecho: hecho, orden: orden, valor: valor, datos: datos, creado: ayer);
    final hoyClave = claveDia(dia);
    for (final p in [
      plan('t1', TipoPlan.top3, hoyClave, 'Ejercicios 4 a 9 de Física', hecho: true),
      plan('t2', TipoPlan.top3, hoyClave, 'Resumen del tema 3 de Historia', orden: 1),
      plan('t3', TipoPlan.top3, hoyClave, 'Vocabulario de Inglés, unidad 5', orden: 2),
      plan('m1', TipoPlan.semana, claveSemana(dia), 'Terminar el temario de Física', hecho: true),
      plan('m2', TipoPlan.semana, claveSemana(dia), 'Dos resúmenes de Historia', hecho: true, orden: 1),
      plan('m3', TipoPlan.semana, claveSemana(dia), 'Ir al gimnasio 4 días', hecho: true, orden: 2),
      plan('m4', TipoPlan.semana, claveSemana(dia), 'Leer 100 páginas', orden: 3, valor: 100, datos: {'llevas': 40}),
      plan('m5', TipoPlan.semana, claveSemana(dia), 'Acostarme antes de las once', orden: 4),
      plan('r1', TipoPlan.rueda, claveMes(dia), '', datos: {
        'Estudios': 7, 'Salud': 6, 'Deporte': 8, 'Amigos': 7, 'Familia': 8, 'Ocio': 6, 'Descanso': 4, 'Proyectos': 6,
      }),
      plan('c1', TipoPlan.carta, claveSemana(dia), 'Esta semana nada de dejar Historia para el jueves. Y acuéstate antes de las once.'),
    ]) {
      await repo.guardarPlan(p);
    }
    for (final b in [
      BloqueEstudio(id: 'b1', dia: dia, inicio: 17 * 60, minutos: 50, asignaturaId: 'fis', titulo: 'ejercicios 4 a 9', hecho: true),
      BloqueEstudio(id: 'b2', dia: dia, inicio: 20 * 60, minutos: 50, asignaturaId: 'his', titulo: 'resumen del tema 3'),
      BloqueEstudio(id: 'b3', dia: dia, inicio: 21 * 60, minutos: 20, asignaturaId: 'ing', titulo: 'vocabulario', orden: 1),
    ]) {
      await repo.guardarPlan(b.aPlan(ayer));
    }
    if (conSesiones) {
      // Lo estudiado hoy (antes de [ahora]) y los días de atrás (para la racha).
      var n = 0;
      Future<void> sesion(DateTime inicio, String? asignatura, int minutos) =>
          repo.anadirSesion(SesionEstudio(id: 'sp${n++}', asignaturaId: asignatura, inicio: inicio, minutos: minutos));
      final antes = ahora.subtract(const Duration(minutes: 90));
      if (antes.day == dia.day) {
        await sesion(antes, 'fis', 25);
        await sesion(antes.add(const Duration(minutes: 30)), 'fis', 20);
      }
      for (var i = 1; i <= 8; i++) {
        await sesion(DateTime(dia.year, dia.month, dia.day - i, 18), i.isEven ? 'mat' : 'his', 25 + 5 * (i % 3));
      }
    }
    await repo.guardarMovimiento(MovimientoCartera(
      id: 'g1',
      fecha: DateTime(dia.year, dia.month, dia.day, 0, 5),
      tipo: TipoMovimiento.gastado,
      minutos: 4,
      app: 'com.instagram.android',
      motivo: 'Instagram',
    ));
  }
}
