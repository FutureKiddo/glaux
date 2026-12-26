// Base de datos local (SQLite) con drift.
//
// Cada tabla describe un tipo de dato. drift genera el código para leer y
// escribir (base_datos.g.dart) con:  dart run build_runner build
//
// Preparado para sincronizar en el futuro: cada fila tiene un id único (uuid),
// la fecha de su último cambio y una marca de "borrado" (en vez de borrarla
// del todo), que es lo que necesita un sistema de sincronización.
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import 'mudanza_nombre.dart' show nombreBaseDatos;

part 'base_datos.g.dart';

/// Columnas comunes a todas las tablas.
mixin Sincronizable on Table {
  TextColumn get id => text()();
  DateTimeColumn get actualizadoEn => dateTime().withDefault(currentDateAndTime)();
  BoolColumn get borrado => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('FilaAsignatura')
class Asignaturas extends Table with Sincronizable {
  TextColumn get nombre => text()();

  /// Id de un color de las paletas (p. ej. `tonal:menta`).
  TextColumn get colorId => text()();
  IntColumn get orden => integer().withDefault(const Constant(0))();
}

/// Una clase del horario: qué asignatura hay en un día y una franja.
/// Las horas salen de la jornada (hora de entrada, duración, recreos).
@DataClassName('FilaClase')
class Clases extends Table with Sincronizable {
  TextColumn get asignaturaId => text()();

  /// 1 = lunes … 7 = domingo.
  IntColumn get diaSemana => integer()();

  /// 0 = primera clase del día.
  IntColumn get franja => integer()();
  TextColumn get aula => text().nullable()();
}

@DataClassName('FilaTarea')
class Tareas extends Table with Sincronizable {
  TextColumn get asignaturaId => text().nullable()();

  /// examen, entrega, tarea, estudio u otro.
  TextColumn get tipo => text()();
  TextColumn get titulo => text()();
  TextColumn get detalle => text().nullable()();
  DateTimeColumn get fecha => dateTime().nullable()();
  BoolColumn get hecha => boolean().withDefault(const Constant(false))();

  /// manual o whatsapp.
  TextColumn get origen => text().withDefault(const Constant('manual'))();
  DateTimeColumn get creadoEn => dateTime().withDefault(currentDateAndTime)();

  /// Subtareas en JSON: [{"texto": "Buscar información", "hecho": true}, …].
  TextColumn get pasos => text().withDefault(const Constant('[]'))();

  /// Tras un examen: qué tal te ha salido (1 = fatal … 5 = genial).
  IntColumn get sensacion => integer().nullable()();

  /// La nota que crees que vas a sacar, y la que has sacado de verdad.
  RealColumn get notaEsperada => real().nullable()();
  RealColumn get notaReal => real().nullable()();
}

/// Una actividad fuera de clase (academia, deporte, música...) con sus días y horas.
@DataClassName('FilaActividad')
class Actividades extends Table with Sincronizable {
  TextColumn get nombre => text()();

  /// Días de la semana: "1,3" = lunes y miércoles.
  TextColumn get dias => text()();
  IntColumn get inicio => integer()();
  IntColumn get fin => integer()();
  TextColumn get lugar => text().nullable()();
  TextColumn get colorId => text()();

  /// Avisar un rato antes.
  BoolColumn get aviso => boolean().withDefault(const Constant(false))();
}

/// Una noche de sueño (la fecha es la del día en que te levantas).
@DataClassName('FilaSueno')
class Suenos extends Table with Sincronizable {
  DateTimeColumn get fecha => dateTime()();

  /// Hora de acostarte y de levantarte, en minutos desde medianoche (23:30 → 1410).
  IntColumn get acostarse => integer()();
  IntColumn get levantarse => integer()();

  /// Qué tal has dormido (1 = fatal … 5 = genial).
  IntColumn get calidad => integer().nullable()();
}

/// Un tema del temario de una asignatura, con su repaso espaciado.
@DataClassName('FilaTema')
class Temas extends Table with Sincronizable {
  TextColumn get asignaturaId => text()();

  /// Bloque o carpeta donde está (null = suelto en la asignatura).
  TextColumn get carpetaId => text().nullable()();
  TextColumn get titulo => text()();
  IntColumn get orden => integer().withDefault(const Constant(0))();

  /// pendiente, estudiado o repasado.
  TextColumn get estado => text().withDefault(const Constant('pendiente'))();

  /// Día en que se estudió (de él salen los repasos: +1, +3 y +7 días).
  DateTimeColumn get estudiadoEn => dateTime().nullable()();
  IntColumn get repasosHechos => integer().withDefault(const Constant(0))();

  /// Día del próximo repaso (null si no toca ninguno).
  DateTimeColumn get proximoRepaso => dateTime().nullable()();
}

/// Un bloque o una carpeta de una asignatura (Inglés › Bloque 2 › Vocabulario...).
/// Puede estar dentro de otra carpeta.
@DataClassName('FilaCarpeta')
class Carpetas extends Table with Sincronizable {
  TextColumn get asignaturaId => text()();

  /// Carpeta de la que cuelga (null = directamente en la asignatura).
  TextColumn get padreId => text().nullable()();
  TextColumn get nombre => text()();
  IntColumn get orden => integer().withDefault(const Constant(0))();
}

/// Un archivo de apuntes (PDF, foto, documento...). El archivo en sí se guarda
/// en la carpeta de la app como `archivos/<id>.<extensión>`.
@DataClassName('FilaArchivo')
class Archivos extends Table with Sincronizable {
  TextColumn get nombre => text()();
  TextColumn get extension => text()();
  IntColumn get tamano => integer().withDefault(const Constant(0))();

  /// Dónde está. Sin asignatura = "Por ordenar".
  TextColumn get asignaturaId => text().nullable()();
  TextColumn get carpetaId => text().nullable()();
  TextColumn get temaId => text().nullable()();

  /// Huella del contenido (para no guardarlo dos veces y para pasarlo a otro aparato).
  TextColumn get huella => text().nullable()();
  IntColumn get paginas => integer().nullable()();

  /// Página por la que ibas (PDF), empezando en 1.
  IntColumn get ultimaPagina => integer().withDefault(const Constant(1))();
  DateTimeColumn get abiertoEn => dateTime().nullable()();
  DateTimeColumn get anadidoEn => dateTime().withDefault(currentDateAndTime)();
}

/// Lo que marcas en un PDF de Apuntes: subrayados de texto y trazos a mano
/// (boli y rotulador). Las posiciones van en puntos de la página del PDF, así
/// que no dependen del zoom ni del aparato.
@DataClassName('FilaAnotacion')
class Anotaciones extends Table with Sincronizable {
  TextColumn get archivoId => text()();

  /// Página, empezando en 1.
  IntColumn get pagina => integer()();

  /// 'subrayado' (texto marcado), 'boli' o 'rotulador' (a mano).
  TextColumn get tipo => text()();

  /// Color (ARGB).
  IntColumn get color => integer()();

  /// Grosor del trazo, en puntos de la página.
  RealColumn get grosor => real().withDefault(const Constant(0))();

  /// JSON con los rectángulos del subrayado o los puntos del trazo (ver Anotacion).
  TextColumn get datos => text()();

  /// El texto subrayado (para la lista de subrayados y para copiarlo).
  TextColumn get texto => text().nullable()();
  DateTimeColumn get creadaEn => dateTime().withDefault(currentDateAndTime)();
}

@DataClassName('FilaDiaSinClase')
class DiasSinClase extends Table with Sincronizable {
  DateTimeColumn get fecha => dateTime()();
  TextColumn get motivo => text().nullable()();
}

@DataClassName('FilaCuentaAtras')
class CuentasAtras extends Table with Sincronizable {
  TextColumn get nombre => text()();
  DateTimeColumn get fecha => dateTime()();
}

/// Una nota con su peso (%) dentro de su evaluación (1.ª, 2.ª o 3.ª).
@DataClassName('FilaNota')
class Notas extends Table with Sincronizable {
  TextColumn get asignaturaId => text()();
  TextColumn get descripcion => text()();
  RealColumn get valor => real()();
  RealColumn get peso => real()();
  IntColumn get evaluacion => integer()();
  DateTimeColumn get fecha => dateTime().nullable()();
}

/// Un hábito: días de la semana en que toca y hora opcional.
@DataClassName('FilaHabito')
class Habitos extends Table with Sincronizable {
  TextColumn get nombre => text()();

  /// Clave del icono (ver iconos_habito.dart).
  TextColumn get icono => text()();

  /// Días en que toca, separados por comas: "1,3,5" = lunes, miércoles y viernes.
  TextColumn get dias => text()();

  /// Minutos desde medianoche (opcional).
  IntColumn get hora => integer().nullable()();

  /// Si avisa con una notificación a su hora.
  BoolColumn get aviso => boolean().withDefault(const Constant(true))();
  IntColumn get orden => integer().withDefault(const Constant(0))();
}

/// Un día en que se hizo un hábito (borrado = se desmarcó).
@DataClassName('FilaRegistroHabito')
class RegistrosHabito extends Table with Sincronizable {
  TextColumn get habitoId => text()();
  DateTimeColumn get fecha => dateTime()();
}

/// Un bloque de concentración del Pomodoro terminado.
@DataClassName('FilaSesion')
class SesionesEstudio extends Table with Sincronizable {
  TextColumn get asignaturaId => text().nullable()();
  DateTimeColumn get inicio => dateTime()();
  IntColumn get minutos => integer()();
}

/// Una entrada del diario personal.
@DataClassName('FilaDiario')
class EntradasDiario extends Table with Sincronizable {
  DateTimeColumn get fecha => dateTime()();

  /// Cómo te sentiste: 1 (muy mal) … 5 (genial). Opcional.
  IntColumn get animo => integer().nullable()();
  TextColumn get texto => text()();
}

/// Lo que se dio en una clase (el diario de clase de cada asignatura).
@DataClassName('FilaDiarioClase')
class DiarioClase extends Table with Sincronizable {
  TextColumn get asignaturaId => text()();

  /// El día de la clase (sin hora).
  DateTimeColumn get fecha => dateTime()();
  TextColumn get texto => text()();
}

/// Un libro: leyendo, terminado o pendiente de leer.
@DataClassName('FilaLibro')
class Libros extends Table with Sincronizable {
  TextColumn get titulo => text()();
  TextColumn get autor => text().nullable()();

  /// leyendo, terminado o pendiente.
  TextColumn get estado => text()();
  IntColumn get paginas => integer().nullable()();
  IntColumn get pagina => integer().withDefault(const Constant(0))();

  /// 1 … 5 estrellas (al terminarlo).
  IntColumn get valoracion => integer().nullable()();
  TextColumn get notas => text().nullable()();
  DateTimeColumn get inicio => dateTime().nullable()();
  DateTimeColumn get fin => dateTime().nullable()();
}

/// Una meta o proyecto, con sus pasos.
@DataClassName('FilaMeta')
class Metas extends Table with Sincronizable {
  TextColumn get titulo => text()();
  TextColumn get descripcion => text().nullable()();
  DateTimeColumn get fechaLimite => dateTime().nullable()();
  BoolColumn get conseguida => boolean().withDefault(const Constant(false))();

  /// Pasos en JSON: [{"texto": "...", "hecho": false}, ...].
  TextColumn get pasos => text().withDefault(const Constant('[]'))();
  DateTimeColumn get creadaEn => dateTime().withDefault(currentDateAndTime)();
}

/// Una pieza del planificador (fase B): idea suelta, Top 3, ánimo del día, rueda de la vida,
/// palabra del año, meta de la semana o carta del domingo (ver features/planificador).
@DataClassName('FilaPlan')
class Planes extends Table with Sincronizable {
  /// idea, top3, dia, rueda, palabra, semana o carta.
  TextColumn get tipo => text()();

  /// El día ('2026-12-23'), la semana ('2026-W52'), el mes ('2026-12') o el año ('2027').
  TextColumn get clave => text()();
  TextColumn get texto => text().withDefault(const Constant(''))();
  IntColumn get valor => integer().nullable()();

  /// Lo que no cabe en lo demás, en JSON (las notas de la rueda, lo que llevas de una meta...).
  TextColumn get datos => text().withDefault(const Constant('{}'))();
  BoolColumn get hecho => boolean().withDefault(const Constant(false))();
  IntColumn get orden => integer().withDefault(const Constant(0))();
  DateTimeColumn get creado => dateTime().withDefault(currentDateAndTime)();
}

/// Un gasto, castigo o extra de la cartera de minutos (lo ganado sale de las sesiones).
@DataClassName('FilaMovimiento')
class MovimientosCartera extends Table with Sincronizable {
  DateTimeColumn get fecha => dateTime()();

  /// gastado, castigo o extra.
  TextColumn get tipo => text()();
  IntColumn get minutos => integer()();
  TextColumn get app => text().nullable()();
  TextColumn get motivo => text().withDefault(const Constant(''))();
}

@DriftDatabase(
  tables: [
    Asignaturas,
    Clases,
    Tareas,
    DiasSinClase,
    CuentasAtras,
    Notas,
    Habitos,
    RegistrosHabito,
    SesionesEstudio,
    EntradasDiario,
    Libros,
    Metas,
    Temas,
    Suenos,
    Actividades,
    Carpetas,
    Archivos,
    Anotaciones,
    DiarioClase,
    Planes,
    MovimientosCartera,
  ],
)
class BaseDatos extends _$BaseDatos {
  /// En la app se usa el archivo «glaux» (antes «lucero»: ver mudanza_nombre.dart); en los tests,
  /// una base en memoria.
  BaseDatos([QueryExecutor? ejecutor]) : super(ejecutor ?? driftDatabase(name: nombreBaseDatos));

  /// Súbelo (y añade una migración) cada vez que cambies las tablas.
  /// 1: fase 2 (horario y tareas) · 2: fase 3 (notas) · 3: fase 4 (hábitos y Pomodoro)
  /// · 4: fase 7 (diario, libros y metas) · 5: fase 8 (temario y subtareas)
  /// · 6: fase 9 (cómo te ha salido un examen) · 7: fase 11 (sueño)
  /// · 8: fase 12 (extraescolares) · 9: fase 17 (bloques, carpetas y archivos)
  /// · 10: subrayados y trazos en los PDF · 11: diario de clase (Glaux)
  /// · 12: planificador y cartera de minutos (Glaux, fase B).
  @override
  int get schemaVersion => 12;

  /// Cómo pasar de una versión a otra sin perder lo que ya tienes guardado.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, desde, hasta) async {
      if (desde < 2) await m.createTable(notas);
      if (desde < 3) {
        await m.createTable(habitos);
        await m.createTable(registrosHabito);
        await m.createTable(sesionesEstudio);
      }
      if (desde < 4) {
        await m.createTable(entradasDiario);
        await m.createTable(libros);
        await m.createTable(metas);
      }
      if (desde < 5) {
        await m.createTable(temas);
        await m.addColumn(tareas, tareas.pasos);
      }
      if (desde < 6) {
        await m.addColumn(tareas, tareas.sensacion);
        await m.addColumn(tareas, tareas.notaEsperada);
        await m.addColumn(tareas, tareas.notaReal);
      }
      if (desde < 7) await m.createTable(suenos);
      if (desde < 8) await m.createTable(actividades);
      if (desde < 9) {
        await m.addColumn(temas, temas.carpetaId);
        await m.createTable(carpetas);
        await m.createTable(archivos);
      }
      if (desde < 10) await m.createTable(anotaciones);
      if (desde < 11) await m.createTable(diarioClase);
      if (desde < 12) {
        await m.createTable(planes);
        await m.createTable(movimientosCartera);
      }
    },
  );
}
