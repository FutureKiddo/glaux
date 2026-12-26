// La única puerta a la base de datos: las pantallas piden y guardan datos
// aquí, sin saber nada de SQL. Si algún día se sincroniza con la nube,
// solo habrá que tocar este archivo.
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/formato.dart';
import '../features/examenes/modelos.dart';
import '../features/habitos/modelos.dart';
import '../features/horario/modelos.dart';
import '../features/notas/modelos.dart';
import '../features/pomodoro/modelos.dart';
import '../features/progreso/modelos.dart';
import '../features/temario/modelos.dart';
import '../features/yo/modelos.dart';
import 'base_datos.dart';
import '../features/apuntes/modelos.dart';
import '../features/asignaturas/modelos.dart';
import '../features/cartera/cartera.dart';
import '../features/planificador/planificador.dart';

/// La base de datos (se abre una vez y se cierra al salir).
final baseDatosProvider = Provider<BaseDatos>((ref) {
  final db = BaseDatos();
  ref.onDispose(db.close);
  return db;
});

final repositorioProvider = Provider<Repositorio>((ref) => Repositorio(ref.watch(baseDatosProvider)));

const _uuid = Uuid();

/// Un identificador único nuevo (p. ej. "3f1c9a2e-...").
String nuevoId() => _uuid.v4();

class Repositorio {
  Repositorio(this.db);

  final BaseDatos db;

  DateTime get _ahora => DateTime.now();

  // =================== Asignaturas ===================

  Stream<List<Asignatura>> verAsignaturas() {
    final consulta = db.select(db.asignaturas)
      ..where((a) => a.borrado.equals(false))
      ..orderBy([(a) => OrderingTerm(expression: a.orden), (a) => OrderingTerm(expression: a.nombre)]);
    return consulta.watch().map(
      (filas) => [for (final f in filas) Asignatura(id: f.id, nombre: f.nombre, colorId: f.colorId)],
    );
  }

  /// Crea o cambia una asignatura. Devuelve su id.
  Future<String> guardarAsignatura({String? id, required String nombre, required String colorId}) async {
    final idFinal = id ?? nuevoId();
    final orden = id == null
        ? Value((await (db.select(db.asignaturas)..where((a) => a.borrado.equals(false))).get()).length)
        : const Value<int>.absent();
    await db
        .into(db.asignaturas)
        .insertOnConflictUpdate(
          AsignaturasCompanion(
            id: Value(idFinal),
            nombre: Value(nombre.trim()),
            colorId: Value(colorId),
            orden: orden,
            actualizadoEn: Value(_ahora),
            borrado: const Value(false),
          ),
        );
    return idFinal;
  }

  /// Cuántas cosas dependen de una asignatura (para avisar antes de borrarla).
  Future<UsoAsignatura> usoAsignatura(String id) async {
    final clases = await (db.select(
      db.clases,
    )..where((c) => c.asignaturaId.equals(id) & c.borrado.equals(false))).get();
    final notas = await (db.select(db.notas)..where((n) => n.asignaturaId.equals(id) & n.borrado.equals(false))).get();
    final tareas = await (db.select(
      db.tareas,
    )..where((t) => t.asignaturaId.equals(id) & t.borrado.equals(false))).get();
    return UsoAsignatura(clases: clases.length, notas: notas.length, tareas: tareas.length);
  }

  /// Borra una asignatura, sus clases del horario y sus notas. Sus tareas y lo
  /// estudiado se quedan, pero sin asignatura. Devuelve lo que ha cambiado,
  /// para poder deshacerlo con [deshacerBorradoAsignatura].
  Future<BorradoAsignatura> borrarAsignatura(String id) => db.transaction(() async {
    final clases = await (db.select(
      db.clases,
    )..where((c) => c.asignaturaId.equals(id) & c.borrado.equals(false))).map((c) => c.id).get();
    final notas = await (db.select(
      db.notas,
    )..where((n) => n.asignaturaId.equals(id) & n.borrado.equals(false))).map((n) => n.id).get();
    final tareas = await (db.select(db.tareas)..where((t) => t.asignaturaId.equals(id))).map((t) => t.id).get();
    final sesiones = await (db.select(
      db.sesionesEstudio,
    )..where((s) => s.asignaturaId.equals(id))).map((s) => s.id).get();
    final temas = await (db.select(
      db.temas,
    )..where((t) => t.asignaturaId.equals(id) & t.borrado.equals(false))).map((t) => t.id).get();
    await (db.update(
      db.temas,
    )..where((t) => t.id.isIn(temas))).write(TemasCompanion(borrado: const Value(true), actualizadoEn: Value(_ahora)));

    await (db.update(db.asignaturas)..where((a) => a.id.equals(id))).write(
      AsignaturasCompanion(borrado: const Value(true), actualizadoEn: Value(_ahora)),
    );
    await (db.update(db.clases)..where((c) => c.id.isIn(clases))).write(
      ClasesCompanion(borrado: const Value(true), actualizadoEn: Value(_ahora)),
    );
    // Sus notas también: si no, seguirían contando en la media sin verse.
    await (db.update(
      db.notas,
    )..where((n) => n.id.isIn(notas))).write(NotasCompanion(borrado: const Value(true), actualizadoEn: Value(_ahora)));
    await (db.update(db.tareas)..where((t) => t.id.isIn(tareas))).write(
      TareasCompanion(asignaturaId: const Value(null), actualizadoEn: Value(_ahora)),
    );
    await (db.update(db.sesionesEstudio)..where((s) => s.id.isIn(sesiones))).write(
      SesionesEstudioCompanion(asignaturaId: const Value(null), actualizadoEn: Value(_ahora)),
    );
    return BorradoAsignatura(id: id, clases: clases, notas: notas, tareas: tareas, sesiones: sesiones, temas: temas);
  });

  /// Vuelve a dejarlo todo como antes de [borrarAsignatura] ("Deshacer").
  Future<void> deshacerBorradoAsignatura(BorradoAsignatura b) => db.transaction(() async {
    await (db.update(db.asignaturas)..where((a) => a.id.equals(b.id))).write(
      AsignaturasCompanion(borrado: const Value(false), actualizadoEn: Value(_ahora)),
    );
    // Las clases vuelven a su sitio, salvo que mientras tanto se haya puesto otra ahí.
    for (final fila in await (db.select(db.clases)..where((c) => c.id.isIn(b.clases))).get()) {
      final ocupado =
          await (db.select(db.clases)..where(
                (c) => c.diaSemana.equals(fila.diaSemana) & c.franja.equals(fila.franja) & c.borrado.equals(false),
              ))
              .get();
      if (ocupado.isNotEmpty) continue;
      await (db.update(db.clases)..where((c) => c.id.equals(fila.id))).write(
        ClasesCompanion(borrado: const Value(false), actualizadoEn: Value(_ahora)),
      );
    }
    await (db.update(db.notas)..where((n) => n.id.isIn(b.notas))).write(
      NotasCompanion(borrado: const Value(false), actualizadoEn: Value(_ahora)),
    );
    await (db.update(db.tareas)..where((t) => t.id.isIn(b.tareas))).write(
      TareasCompanion(asignaturaId: Value(b.id), actualizadoEn: Value(_ahora)),
    );
    await (db.update(db.sesionesEstudio)..where((s) => s.id.isIn(b.sesiones))).write(
      SesionesEstudioCompanion(asignaturaId: Value(b.id), actualizadoEn: Value(_ahora)),
    );
    await (db.update(db.temas)..where((t) => t.id.isIn(b.temas))).write(
      TemasCompanion(borrado: const Value(false), actualizadoEn: Value(_ahora)),
    );
  });

  // =================== Clases del horario ===================

  Stream<List<FilaClase>> verClases() => (db.select(db.clases)..where((c) => c.borrado.equals(false))).watch();

  /// Pone una asignatura en un día y una franja (sustituye la que hubiera).
  Future<void> ponerClase({required int diaSemana, required int franja, required String asignaturaId, String? aula}) =>
      db.transaction(() async {
        await quitarClase(diaSemana: diaSemana, franja: franja);
        await db
            .into(db.clases)
            .insert(
              ClasesCompanion.insert(
                id: nuevoId(),
                asignaturaId: asignaturaId,
                diaSemana: diaSemana,
                franja: franja,
                aula: Value(aula == null || aula.trim().isEmpty ? null : aula.trim()),
              ),
            );
      });

  Future<void> quitarClase({required int diaSemana, required int franja}) =>
      (db.update(db.clases)
            ..where((c) => c.diaSemana.equals(diaSemana) & c.franja.equals(franja) & c.borrado.equals(false)))
          .write(ClasesCompanion(borrado: const Value(true), actualizadoEn: Value(_ahora)));

  /// Copia las clases de un día en otro (para no repetir el trabajo).
  Future<void> copiarDia({required int desde, required int hasta}) => db.transaction(() async {
    final origen = await (db.select(
      db.clases,
    )..where((c) => c.diaSemana.equals(desde) & c.borrado.equals(false))).get();
    await (db.update(db.clases)..where((c) => c.diaSemana.equals(hasta) & c.borrado.equals(false))).write(
      ClasesCompanion(borrado: const Value(true), actualizadoEn: Value(_ahora)),
    );
    for (final c in origen) {
      await db
          .into(db.clases)
          .insert(
            ClasesCompanion.insert(
              id: nuevoId(),
              asignaturaId: c.asignaturaId,
              diaSemana: hasta,
              franja: c.franja,
              aula: Value(c.aula),
            ),
          );
    }
  });

  // =================== Tareas (exámenes, entregas, deberes...) ===================

  Stream<List<Tarea>> verTareas() {
    final consulta = db.select(db.tareas)
      ..where((t) => t.borrado.equals(false))
      ..orderBy([(t) => OrderingTerm(expression: t.fecha), (t) => OrderingTerm(expression: t.creadoEn)]);
    return consulta.watch().map((filas) => [for (final f in filas) _tarea(f)]);
  }

  Tarea _tarea(FilaTarea f) => Tarea(
    id: f.id,
    tipo: TipoTarea.desde(f.tipo),
    titulo: f.titulo,
    asignaturaId: f.asignaturaId,
    detalle: f.detalle,
    fecha: f.fecha == null ? null : soloFecha(f.fecha!),
    hecha: f.hecha,
    origen: f.origen,
    pasos: Paso.listaDesde(f.pasos),
    sensacion: f.sensacion,
    notaEsperada: f.notaEsperada,
    notaReal: f.notaReal,
  );

  TareasCompanion _fila(Tarea t) => TareasCompanion(
    id: Value(t.id),
    asignaturaId: Value(t.asignaturaId),
    tipo: Value(t.tipo.name),
    titulo: Value(t.titulo.trim()),
    detalle: Value(t.detalle?.trim().isEmpty ?? true ? null : t.detalle!.trim()),
    fecha: Value(t.fecha == null ? null : soloFecha(t.fecha!)),
    hecha: Value(t.hecha),
    origen: Value(t.origen),
    pasos: Value(Paso.listaAJson(t.pasos)),
    sensacion: Value(t.sensacion),
    notaEsperada: Value(t.notaEsperada),
    notaReal: Value(t.notaReal),
    actualizadoEn: Value(_ahora),
    borrado: const Value(false),
  );

  Future<void> guardarTarea(Tarea t) => db.into(db.tareas).insertOnConflictUpdate(_fila(t));

  Future<void> anadirTareas(List<Tarea> tareas) => db.batch((b) {
    for (final t in tareas) {
      b.insert(db.tareas, _fila(t), mode: InsertMode.insertOrReplace);
    }
  });

  Future<void> marcarHecha(String id, bool hecha) => (db.update(
    db.tareas,
  )..where((t) => t.id.equals(id))).write(TareasCompanion(hecha: Value(hecha), actualizadoEn: Value(_ahora)));

  Future<void> borrarTarea(String id, {bool borrar = true}) => (db.update(
    db.tareas,
  )..where((t) => t.id.equals(id))).write(TareasCompanion(borrado: Value(borrar), actualizadoEn: Value(_ahora)));

  // =================== Días sin clase ===================

  Stream<Map<DateTime, String?>> verDiasSinClase() =>
      (db.select(db.diasSinClase)..where((d) => d.borrado.equals(false))).watch().map(
        (filas) => {for (final f in filas) soloFecha(f.fecha): f.motivo},
      );

  /// El id es la propia fecha, así no se repite un día.
  String _idDia(DateTime d) => 'dia-${d.year}-${d.month}-${d.day}';

  Future<void> anadirDiasSinClase(Iterable<DateTime> dias, {String? motivo}) => db.batch((b) {
    for (final d in dias) {
      b.insert(
        db.diasSinClase,
        DiasSinClaseCompanion.insert(
          id: _idDia(d),
          fecha: soloFecha(d),
          motivo: Value(motivo?.trim().isEmpty ?? true ? null : motivo!.trim()),
          actualizadoEn: Value(_ahora),
        ),
        mode: InsertMode.insertOrReplace,
      );
    }
  });

  Future<void> quitarDiaSinClase(DateTime d) => (db.update(db.diasSinClase)..where((x) => x.id.equals(_idDia(d))))
      .write(DiasSinClaseCompanion(borrado: const Value(true), actualizadoEn: Value(_ahora)));

  // =================== Cuenta atrás especial ===================

  Stream<CuentaAtras?> verCuentaAtras() =>
      (db.select(db.cuentasAtras)
            ..where((c) => c.borrado.equals(false))
            ..limit(1))
          .watchSingleOrNull()
          .map((f) => f == null ? null : CuentaAtras(id: f.id, nombre: f.nombre, fecha: soloFecha(f.fecha)));

  Future<void> guardarCuentaAtras({String? id, required String nombre, required DateTime fecha}) => db
      .into(db.cuentasAtras)
      .insertOnConflictUpdate(
        CuentasAtrasCompanion(
          id: Value(id ?? nuevoId()),
          nombre: Value(nombre.trim()),
          fecha: Value(soloFecha(fecha)),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  Future<void> borrarCuentaAtras(String id) => (db.update(db.cuentasAtras)..where((c) => c.id.equals(id))).write(
    CuentasAtrasCompanion(borrado: const Value(true), actualizadoEn: Value(_ahora)),
  );

  // =================== Notas ===================

  Stream<List<Nota>> verNotas() {
    final consulta = db.select(db.notas)
      ..where((n) => n.borrado.equals(false))
      ..orderBy([(n) => OrderingTerm(expression: n.fecha), (n) => OrderingTerm(expression: n.actualizadoEn)]);
    return consulta.watch().map(
      (filas) => [
        for (final f in filas)
          Nota(
            id: f.id,
            asignaturaId: f.asignaturaId,
            descripcion: f.descripcion,
            valor: f.valor,
            peso: f.peso,
            evaluacion: f.evaluacion,
            fecha: f.fecha == null ? null : soloFecha(f.fecha!),
          ),
      ],
    );
  }

  Future<void> guardarNota(Nota n) => db
      .into(db.notas)
      .insertOnConflictUpdate(
        NotasCompanion(
          id: Value(n.id),
          asignaturaId: Value(n.asignaturaId),
          descripcion: Value(n.descripcion.trim()),
          valor: Value(n.valor),
          peso: Value(n.peso),
          evaluacion: Value(n.evaluacion),
          fecha: Value(n.fecha == null ? null : soloFecha(n.fecha!)),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  Future<void> borrarNota(String id, {bool borrar = true}) => (db.update(
    db.notas,
  )..where((n) => n.id.equals(id))).write(NotasCompanion(borrado: Value(borrar), actualizadoEn: Value(_ahora)));

  // =================== Hábitos ===================

  /// Hábitos sin sus días hechos (se juntan con [verRegistrosHabito]).
  Stream<List<Habito>> verHabitos() {
    final consulta = db.select(db.habitos)
      ..where((h) => h.borrado.equals(false))
      ..orderBy([(h) => OrderingTerm(expression: h.orden), (h) => OrderingTerm(expression: h.nombre)]);
    return consulta.watch().map(
      (filas) => [
        for (final f in filas)
          Habito(
            id: f.id,
            nombre: f.nombre,
            icono: f.icono,
            dias: {for (final d in f.dias.split(',')) ?int.tryParse(d)},
            hora: f.hora,
            aviso: f.aviso,
          ),
      ],
    );
  }

  /// Días hechos de cada hábito: { habitoId: {fechas} }.
  Stream<Map<String, Set<DateTime>>> verRegistrosHabito() =>
      (db.select(db.registrosHabito)..where((r) => r.borrado.equals(false))).watch().map((filas) {
        final mapa = <String, Set<DateTime>>{};
        for (final f in filas) {
          mapa.putIfAbsent(f.habitoId, () => {}).add(soloFecha(f.fecha));
        }
        return mapa;
      });

  Future<String> guardarHabito(Habito h, {bool nuevo = false}) async {
    final orden = nuevo
        ? Value((await (db.select(db.habitos)..where((x) => x.borrado.equals(false))).get()).length)
        : const Value<int>.absent();
    await db
        .into(db.habitos)
        .insertOnConflictUpdate(
          HabitosCompanion(
            id: Value(h.id),
            nombre: Value(h.nombre.trim()),
            icono: Value(h.icono),
            dias: Value((h.dias.toList()..sort()).join(',')),
            hora: Value(h.hora),
            aviso: Value(h.aviso),
            orden: orden,
            actualizadoEn: Value(_ahora),
            borrado: const Value(false),
          ),
        );
    return h.id;
  }

  Future<void> borrarHabito(String id) => (db.update(
    db.habitos,
  )..where((h) => h.id.equals(id))).write(HabitosCompanion(borrado: const Value(true), actualizadoEn: Value(_ahora)));

  /// Marca (o desmarca) un hábito como hecho ese día.
  Future<void> marcarHabito(String habitoId, DateTime dia, {required bool hecho}) {
    final d = soloFecha(dia);
    return db
        .into(db.registrosHabito)
        .insert(
          RegistrosHabitoCompanion.insert(
            id: 'r-$habitoId-${d.year}-${d.month}-${d.day}',
            habitoId: habitoId,
            fecha: d,
            actualizadoEn: Value(_ahora),
            borrado: Value(!hecho),
          ),
          mode: InsertMode.insertOrReplace,
        );
  }

  // =================== Sesiones de estudio (Pomodoro) ===================

  Stream<List<SesionEstudio>> verSesiones({required DateTime desde}) =>
      (db.select(db.sesionesEstudio)
            ..where((s) => s.borrado.equals(false) & s.inicio.isBiggerOrEqualValue(desde))
            ..orderBy([(s) => OrderingTerm(expression: s.inicio)]))
          .watch()
          .map(
            (filas) => [
              for (final f in filas)
                SesionEstudio(id: f.id, asignaturaId: f.asignaturaId, inicio: f.inicio, minutos: f.minutos),
            ],
          );

  Future<void> anadirSesion(SesionEstudio s) => db
      .into(db.sesionesEstudio)
      .insert(
        SesionesEstudioCompanion.insert(
          id: s.id,
          asignaturaId: Value(s.asignaturaId),
          inicio: s.inicio,
          minutos: s.minutos,
        ),
        mode: InsertMode.insertOrReplace,
      );

  // =================== Temario ===================

  Stream<List<Tema>> verTemas() =>
      (db.select(db.temas)
            ..where((t) => t.borrado.equals(false))
            ..orderBy([(t) => OrderingTerm(expression: t.orden), (t) => OrderingTerm(expression: t.titulo)]))
          .watch()
          .map(
            (filas) => [
              for (final f in filas)
                Tema(
                  id: f.id,
                  asignaturaId: f.asignaturaId,
                  carpetaId: f.carpetaId,
                  titulo: f.titulo,
                  orden: f.orden,
                  estado: EstadoTema.desde(f.estado),
                  estudiadoEn: f.estudiadoEn == null ? null : soloFecha(f.estudiadoEn!),
                  repasosHechos: f.repasosHechos,
                  proximoRepaso: f.proximoRepaso == null ? null : soloFecha(f.proximoRepaso!),
                ),
            ],
          );

  Future<void> guardarTema(Tema t) => db
      .into(db.temas)
      .insertOnConflictUpdate(
        TemasCompanion(
          id: Value(t.id),
          asignaturaId: Value(t.asignaturaId),
          carpetaId: Value(t.carpetaId),
          titulo: Value(t.titulo.trim()),
          orden: Value(t.orden),
          estado: Value(t.estado.name),
          estudiadoEn: Value(t.estudiadoEn),
          repasosHechos: Value(t.repasosHechos),
          proximoRepaso: Value(t.proximoRepaso),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  /// Añade varios temas al final del temario de una asignatura (o de una de sus carpetas).
  Future<List<String>> anadirTemas(String asignaturaId, List<String> titulos, {String? carpetaId}) =>
      db.transaction(() async {
        final existentes = await (db.select(
          db.temas,
        )..where((t) => t.asignaturaId.equals(asignaturaId) & t.borrado.equals(false))).get();
        var orden = existentes.fold<int>(-1, (m, t) => t.orden > m ? t.orden : m) + 1;
        final ids = <String>[];
        for (final titulo in titulos) {
          final id = nuevoId();
          ids.add(id);
          await guardarTema(
            Tema(id: id, asignaturaId: asignaturaId, carpetaId: carpetaId, titulo: titulo, orden: orden++),
          );
        }
        return ids;
      });

  Future<void> borrarTema(String id, {bool borrar = true}) => (db.update(
    db.temas,
  )..where((t) => t.id.equals(id))).write(TemasCompanion(borrado: Value(borrar), actualizadoEn: Value(_ahora)));

  // =================== Apuntes: carpetas y archivos ===================

  Stream<List<Carpeta>> verCarpetas() =>
      (db.select(db.carpetas)
            ..where((c) => c.borrado.equals(false))
            ..orderBy([(c) => OrderingTerm(expression: c.orden), (c) => OrderingTerm(expression: c.nombre)]))
          .watch()
          .map(
            (filas) => [
              for (final f in filas)
                Carpeta(id: f.id, asignaturaId: f.asignaturaId, padreId: f.padreId, nombre: f.nombre, orden: f.orden),
            ],
          );

  Future<void> guardarCarpeta(Carpeta c) => db
      .into(db.carpetas)
      .insertOnConflictUpdate(
        CarpetasCompanion(
          id: Value(c.id),
          asignaturaId: Value(c.asignaturaId),
          padreId: Value(c.padreId),
          nombre: Value(c.nombre.trim()),
          orden: Value(c.orden),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  /// Crea una carpeta al final de las que hay en ese sitio. Devuelve su id.
  Future<String> crearCarpeta({required String asignaturaId, String? padreId, required String nombre}) async {
    final hermanas = await (db.select(
      db.carpetas,
    )..where((c) => c.asignaturaId.equals(asignaturaId) & c.borrado.equals(false))).get();
    final orden = hermanas.where((c) => c.padreId == padreId).fold<int>(-1, (m, c) => c.orden > m ? c.orden : m) + 1;
    final id = nuevoId();
    await guardarCarpeta(Carpeta(id: id, asignaturaId: asignaturaId, padreId: padreId, nombre: nombre, orden: orden));
    return id;
  }

  Stream<List<Archivo>> verArchivos() =>
      (db.select(db.archivos)
            ..where((a) => a.borrado.equals(false))
            ..orderBy([(a) => OrderingTerm(expression: a.nombre)]))
          .watch()
          .map((filas) => [for (final f in filas) _archivo(f)]);

  Future<Archivo?> archivo(String id) async {
    final f = await (db.select(db.archivos)..where((a) => a.id.equals(id))).getSingleOrNull();
    return f == null ? null : _archivo(f);
  }

  Archivo _archivo(FilaArchivo f) => Archivo(
    id: f.id,
    nombre: f.nombre,
    extension: f.extension,
    tamano: f.tamano,
    asignaturaId: f.asignaturaId,
    carpetaId: f.carpetaId,
    temaId: f.temaId,
    huella: f.huella,
    paginas: f.paginas,
    ultimaPagina: f.ultimaPagina,
    abiertoEn: f.abiertoEn,
    anadidoEn: f.anadidoEn,
  );

  Future<void> guardarArchivo(Archivo a) => db
      .into(db.archivos)
      .insertOnConflictUpdate(
        ArchivosCompanion(
          id: Value(a.id),
          nombre: Value(a.nombre.trim()),
          extension: Value(a.extension),
          tamano: Value(a.tamano),
          asignaturaId: Value(a.asignaturaId),
          carpetaId: Value(a.carpetaId),
          temaId: Value(a.temaId),
          huella: Value(a.huella),
          paginas: Value(a.paginas),
          ultimaPagina: Value(a.ultimaPagina),
          abiertoEn: Value(a.abiertoEn),
          anadidoEn: Value(a.anadidoEn ?? _ahora),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  /// Por dónde ibas leyendo (no cuenta como un cambio para sincronizar... salvo la página).
  Future<void> guardarLectura(String archivoId, {required int pagina, int? paginas}) =>
      (db.update(db.archivos)..where((a) => a.id.equals(archivoId))).write(
        ArchivosCompanion(
          ultimaPagina: Value(pagina),
          paginas: paginas == null ? const Value.absent() : Value(paginas),
          abiertoEn: Value(_ahora),
          actualizadoEn: Value(_ahora),
        ),
      );

  // =================== Subrayados y trazos de los PDF ===================

  Stream<List<Anotacion>> verAnotaciones(String archivoId) =>
      (db.select(db.anotaciones)
            ..where((a) => a.archivoId.equals(archivoId) & a.borrado.equals(false))
            ..orderBy([(a) => OrderingTerm(expression: a.pagina), (a) => OrderingTerm(expression: a.creadaEn)]))
          .watch()
          .map((filas) => [for (final f in filas) ?_anotacion(f)]);

  Anotacion? _anotacion(FilaAnotacion f) {
    final tipo = TipoAnotacion.values.where((t) => t.name == f.tipo).firstOrNull;
    if (tipo == null) return null;
    Map<String, dynamic> datos;
    try {
      datos = jsonDecode(f.datos) as Map<String, dynamic>;
    } on Object {
      return null;
    }
    return Anotacion(
      id: f.id,
      archivoId: f.archivoId,
      pagina: f.pagina,
      tipo: tipo,
      color: f.color,
      grosor: f.grosor,
      rects: Anotacion.rectsDe(datos),
      puntos: Anotacion.puntosDe(datos),
      texto: f.texto,
      creadaEn: f.creadaEn,
    );
  }

  Future<void> guardarAnotacion(Anotacion a) => db
      .into(db.anotaciones)
      .insertOnConflictUpdate(
        AnotacionesCompanion(
          id: Value(a.id),
          archivoId: Value(a.archivoId),
          pagina: Value(a.pagina),
          tipo: Value(a.tipo.name),
          color: Value(a.color),
          grosor: Value(a.grosor),
          datos: Value(jsonEncode(a.datos)),
          texto: Value(a.texto),
          creadaEn: Value(a.creadaEn ?? _ahora),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  /// Borra (o recupera, con [borrar] = false) marcas de un PDF.
  Future<void> borrarAnotaciones(Iterable<String> ids, {bool borrar = true}) => (db.update(
    db.anotaciones,
  )..where((a) => a.id.isIn(ids))).write(AnotacionesCompanion(borrado: Value(borrar), actualizadoEn: Value(_ahora)));

  /// Borra (o recupera, con [borrar] = false) varias cosas de golpe: una carpeta con todo lo que tiene dentro.
  Future<void> borrarApuntes({
    Iterable<String> carpetas = const [],
    Iterable<String> temas = const [],
    Iterable<String> archivos = const [],
    bool borrar = true,
  }) => db.transaction(() async {
    final cambio = (borrado: Value(borrar), actualizadoEn: Value(_ahora));
    if (carpetas.isNotEmpty) {
      await (db.update(db.carpetas)..where((c) => c.id.isIn(carpetas))).write(
        CarpetasCompanion(borrado: cambio.borrado, actualizadoEn: cambio.actualizadoEn),
      );
    }
    if (temas.isNotEmpty) {
      await (db.update(db.temas)..where((t) => t.id.isIn(temas))).write(
        TemasCompanion(borrado: cambio.borrado, actualizadoEn: cambio.actualizadoEn),
      );
    }
    if (archivos.isNotEmpty) {
      await (db.update(db.archivos)..where((a) => a.id.isIn(archivos))).write(
        ArchivosCompanion(borrado: cambio.borrado, actualizadoEn: cambio.actualizadoEn),
      );
    }
  });

  // =================== Extraescolares ===================

  Stream<List<Actividad>> verActividades() =>
      (db.select(db.actividades)
            ..where((a) => a.borrado.equals(false))
            ..orderBy([(a) => OrderingTerm(expression: a.inicio)]))
          .watch()
          .map(
            (filas) => [
              for (final f in filas)
                Actividad(
                  id: f.id,
                  nombre: f.nombre,
                  dias: {for (final d in f.dias.split(',')) ?int.tryParse(d)},
                  inicio: f.inicio,
                  fin: f.fin,
                  lugar: f.lugar,
                  colorId: f.colorId,
                  aviso: f.aviso,
                ),
            ],
          );

  Future<void> guardarActividad(Actividad a) => db
      .into(db.actividades)
      .insertOnConflictUpdate(
        ActividadesCompanion(
          id: Value(a.id),
          nombre: Value(a.nombre.trim()),
          dias: Value((a.dias.toList()..sort()).join(',')),
          inicio: Value(a.inicio),
          fin: Value(a.fin),
          lugar: Value(a.lugar?.trim().isEmpty ?? true ? null : a.lugar!.trim()),
          colorId: Value(a.colorId),
          aviso: Value(a.aviso),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  Future<void> borrarActividad(String id, {bool borrar = true}) => (db.update(
    db.actividades,
  )..where((a) => a.id.equals(id))).write(ActividadesCompanion(borrado: Value(borrar), actualizadoEn: Value(_ahora)));

  // =================== Sueño ===================

  Stream<List<Sueno>> verSuenos() =>
      (db.select(db.suenos)
            ..where((s) => s.borrado.equals(false))
            ..orderBy([(s) => OrderingTerm(expression: s.fecha, mode: OrderingMode.desc)]))
          .watch()
          .map(
            (filas) => [
              for (final f in filas)
                Sueno(
                  id: f.id,
                  fecha: soloFecha(f.fecha),
                  acostarse: f.acostarse,
                  levantarse: f.levantarse,
                  calidad: f.calidad,
                ),
            ],
          );

  /// Guarda la noche (una por día: si ya había una ese día, la cambia).
  Future<void> guardarSueno(Sueno s) => db
      .into(db.suenos)
      .insertOnConflictUpdate(
        SuenosCompanion(
          id: Value(s.id),
          fecha: Value(soloFecha(s.fecha)),
          acostarse: Value(s.acostarse),
          levantarse: Value(s.levantarse),
          calidad: Value(s.calidad),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  Future<void> borrarSueno(String id) => (db.update(
    db.suenos,
  )..where((s) => s.id.equals(id))).write(SuenosCompanion(borrado: const Value(true), actualizadoEn: Value(_ahora)));

  // =================== Diario ===================

  Stream<List<EntradaDiario>> verDiario() =>
      (db.select(db.entradasDiario)
            ..where((e) => e.borrado.equals(false))
            ..orderBy([(e) => OrderingTerm(expression: e.fecha, mode: OrderingMode.desc)]))
          .watch()
          .map(
            (filas) => [
              for (final f in filas)
                EntradaDiario(id: f.id, fecha: f.fecha, texto: f.texto, animo: Animo.desde(f.animo)),
            ],
          );

  Future<void> guardarEntrada(EntradaDiario e) => db
      .into(db.entradasDiario)
      .insertOnConflictUpdate(
        EntradasDiarioCompanion(
          id: Value(e.id),
          fecha: Value(e.fecha),
          animo: Value(e.animo?.valor),
          texto: Value(e.texto.trim()),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  Future<void> borrarEntrada(String id, {bool borrar = true}) =>
      (db.update(db.entradasDiario)..where((e) => e.id.equals(id))).write(
        EntradasDiarioCompanion(borrado: Value(borrar), actualizadoEn: Value(_ahora)),
      );

  // =================== Diario de clase ===================

  /// Lo que se dio en clase, lo más nuevo primero.
  Stream<List<EntradaClase>> verDiarioClase() =>
      (db.select(db.diarioClase)
            ..where((e) => e.borrado.equals(false))
            ..orderBy([(e) => OrderingTerm(expression: e.fecha, mode: OrderingMode.desc)]))
          .watch()
          .map(
            (filas) => [
              for (final f in filas)
                EntradaClase(id: f.id, asignaturaId: f.asignaturaId, fecha: f.fecha, texto: f.texto),
            ],
          );

  Future<void> guardarEntradaClase(EntradaClase e) => db
      .into(db.diarioClase)
      .insertOnConflictUpdate(
        DiarioClaseCompanion(
          id: Value(e.id),
          asignaturaId: Value(e.asignaturaId),
          fecha: Value(soloFecha(e.fecha)),
          texto: Value(e.texto.trim()),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  Future<void> borrarEntradaClase(String id, {bool borrar = true}) => (db.update(
    db.diarioClase,
  )..where((e) => e.id.equals(id))).write(DiarioClaseCompanion(borrado: Value(borrar), actualizadoEn: Value(_ahora)));

  // =================== Planificador (fase B) ===================

  /// Las piezas del planificador (todas o de un tipo), en su orden.
  Stream<List<Plan>> verPlanes({String? tipo}) =>
      (db.select(db.planes)
            ..where((p) => tipo == null ? p.borrado.equals(false) : p.borrado.equals(false) & p.tipo.equals(tipo))
            ..orderBy([(p) => OrderingTerm(expression: p.orden), (p) => OrderingTerm(expression: p.creado)]))
          .watch()
          .map((filas) => [for (final f in filas) _plan(f)]);

  Plan _plan(FilaPlan f) {
    Map<String, Object?> datos;
    try {
      datos = (jsonDecode(f.datos) as Map).cast<String, Object?>();
    } catch (_) {
      datos = const {};
    }
    return Plan(
      id: f.id,
      tipo: f.tipo,
      clave: f.clave,
      texto: f.texto,
      valor: f.valor,
      datos: datos,
      hecho: f.hecho,
      orden: f.orden,
      creado: f.creado,
    );
  }

  Future<void> guardarPlan(Plan p) => db
      .into(db.planes)
      .insertOnConflictUpdate(
        PlanesCompanion(
          id: Value(p.id),
          tipo: Value(p.tipo),
          clave: Value(p.clave),
          texto: Value(p.texto.trim()),
          valor: Value(p.valor),
          datos: Value(p.datosJson),
          hecho: Value(p.hecho),
          orden: Value(p.orden),
          creado: Value(p.creado),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  Future<void> borrarPlan(String id, {bool borrar = true}) => (db.update(
    db.planes,
  )..where((p) => p.id.equals(id))).write(PlanesCompanion(borrado: Value(borrar), actualizadoEn: Value(_ahora)));

  // =================== Cartera de minutos (fase B) ===================

  Stream<List<MovimientoCartera>> verMovimientos() =>
      (db.select(db.movimientosCartera)
            ..where((m) => m.borrado.equals(false))
            ..orderBy([(m) => OrderingTerm(expression: m.fecha)]))
          .watch()
          .map(
            (filas) => [
              for (final f in filas)
                MovimientoCartera(
                  id: f.id,
                  fecha: f.fecha,
                  tipo: TipoMovimiento.values.firstWhere((t) => t.name == f.tipo, orElse: () => TipoMovimiento.gastado),
                  minutos: f.minutos,
                  app: f.app,
                  motivo: f.motivo,
                ),
            ],
          );

  Future<void> guardarMovimiento(MovimientoCartera m) => db
      .into(db.movimientosCartera)
      .insertOnConflictUpdate(
        MovimientosCarteraCompanion(
          id: Value(m.id),
          fecha: Value(m.fecha),
          tipo: Value(m.tipo.name),
          minutos: Value(m.minutos),
          app: Value(m.app),
          motivo: Value(m.motivo),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  Future<void> borrarMovimiento(String id) => (db.update(
    db.movimientosCartera,
  )..where((m) => m.id.equals(id))).write(MovimientosCarteraCompanion(borrado: const Value(true), actualizadoEn: Value(_ahora)));

  /// Las sesiones de estudio vistas por la cartera (cuándo acabaron y cuánto duraron).
  Stream<List<SesionGanada>> verSesionesParaCartera() =>
      (db.select(db.sesionesEstudio)..where((s) => s.borrado.equals(false))).watch().map(
        (filas) => [for (final f in filas) SesionGanada(fin: f.inicio.add(Duration(minutes: f.minutos)), minutos: f.minutos)],
      );

  // =================== Libros ===================

  Stream<List<Libro>> verLibros() =>
      (db.select(db.libros)
            ..where((l) => l.borrado.equals(false))
            ..orderBy([(l) => OrderingTerm(expression: l.actualizadoEn, mode: OrderingMode.desc)]))
          .watch()
          .map(
            (filas) => [
              for (final f in filas)
                Libro(
                  id: f.id,
                  titulo: f.titulo,
                  autor: f.autor,
                  estado: EstadoLibro.desde(f.estado),
                  paginas: f.paginas,
                  pagina: f.pagina,
                  valoracion: f.valoracion,
                  notas: f.notas,
                  inicio: f.inicio,
                  fin: f.fin,
                ),
            ],
          );

  Future<void> guardarLibro(Libro l) => db
      .into(db.libros)
      .insertOnConflictUpdate(
        LibrosCompanion(
          id: Value(l.id),
          titulo: Value(l.titulo.trim()),
          autor: Value(l.autor?.trim().isEmpty ?? true ? null : l.autor!.trim()),
          estado: Value(l.estado.name),
          paginas: Value(l.paginas),
          pagina: Value(l.pagina),
          valoracion: Value(l.valoracion),
          notas: Value(l.notas?.trim().isEmpty ?? true ? null : l.notas!.trim()),
          inicio: Value(l.inicio),
          fin: Value(l.fin),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  Future<void> borrarLibro(String id, {bool borrar = true}) => (db.update(
    db.libros,
  )..where((l) => l.id.equals(id))).write(LibrosCompanion(borrado: Value(borrar), actualizadoEn: Value(_ahora)));

  // =================== Metas ===================

  Stream<List<Meta>> verMetas() =>
      (db.select(db.metas)
            ..where((m) => m.borrado.equals(false))
            ..orderBy([
              (m) => OrderingTerm(expression: m.conseguida),
              (m) => OrderingTerm(expression: m.creadaEn, mode: OrderingMode.desc),
            ]))
          .watch()
          .map(
            (filas) => [
              for (final f in filas)
                Meta(
                  id: f.id,
                  titulo: f.titulo,
                  descripcion: f.descripcion,
                  fechaLimite: f.fechaLimite,
                  conseguida: f.conseguida,
                  pasos: Meta.pasosDesde(f.pasos),
                ),
            ],
          );

  Future<void> guardarMeta(Meta m) => db
      .into(db.metas)
      .insertOnConflictUpdate(
        MetasCompanion(
          id: Value(m.id),
          titulo: Value(m.titulo.trim()),
          descripcion: Value(m.descripcion?.trim().isEmpty ?? true ? null : m.descripcion!.trim()),
          fechaLimite: Value(m.fechaLimite),
          conseguida: Value(m.conseguida),
          pasos: Value(m.pasosJson()),
          actualizadoEn: Value(_ahora),
          borrado: const Value(false),
        ),
      );

  Future<void> borrarMeta(String id, {bool borrar = true}) => (db.update(
    db.metas,
  )..where((m) => m.id.equals(id))).write(MetasCompanion(borrado: Value(borrar), actualizadoEn: Value(_ahora)));

  // =================== Todo ===================

  /// Vacía la base de datos (Ajustes → Borrar todos los datos).
  Future<void> borrarTodo() => db.transaction(() async {
    for (final tabla in db.allTables) {
      await db.delete(tabla).go();
    }
  });
}

/// Lo que depende de una asignatura.
class UsoAsignatura {
  const UsoAsignatura({required this.clases, required this.notas, required this.tareas});

  final int clases;
  final int notas;
  final int tareas;
}

/// Lo que cambió al borrar una asignatura (para poder deshacerlo).
class BorradoAsignatura {
  const BorradoAsignatura({
    required this.id,
    required this.clases,
    required this.notas,
    required this.tareas,
    required this.sesiones,
    this.temas = const [],
  });

  final String id;
  final List<String> clases;
  final List<String> notas;
  final List<String> tareas;
  final List<String> sesiones;
  final List<String> temas;
}
