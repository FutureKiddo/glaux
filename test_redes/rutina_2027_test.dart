// Genera los dos archivos de la rutina de vuelta al insti (lunes 11 de enero de 2027) con el
// propio «Exportar» de Glaux, y comprueba que al importarlos en un móvil que ya tiene sus
// hábitos no sale nada repetido.
//
// Uso:  flutter test test_redes/rutina_2027_test.dart
// Quedan en la carpeta RUTINA_SALIDA (o en test_redes/rutina/).
import 'dart:convert';
import 'dart:io';

import 'package:app_estudios/datos/partes.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/habitos/modelos.dart';
import 'package:app_estudios/features/hoy/linea_dia.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/ayuda.dart';

int h(int horas, [int minutos = 0]) => horas * 60 + minutos;

const lunes = 1, martes = 2, miercoles = 3, jueves = 4, viernes = 5, sabado = 6, domingo = 7;

/// Los hábitos (con aviso a su hora). Los que se llaman igual que los tuyos los actualizan.
const habitos = [
  Habito(id: 'rutina-comer', nombre: 'Comer', icono: 'comer', dias: {lunes, miercoles, jueves, viernes}, hora: 15 * 60 + 30),
  Habito(id: 'rutina-comer-martes', nombre: 'Comer (martes)', icono: 'comer', dias: {martes}, hora: 14 * 60 + 15),
  Habito(id: 'rutina-agua', nombre: 'Beber 1 litro de agua', icono: 'agua', dias: {1, 2, 3, 4, 5, 6, 7}, hora: 16 * 60),
  Habito(id: 'rutina-fregar', nombre: 'Fregar y preparar la mochila', icono: 'ordenar', dias: {domingo, lunes, martes, miercoles, jueves}, hora: 16 * 60),
  Habito(id: 'rutina-gym', nombre: 'Ir al gym', icono: 'gimnasio', dias: {lunes, miercoles, jueves, viernes}, hora: 17 * 60),
  Habito(id: 'rutina-gym-sabado', nombre: 'Gym del sábado', icono: 'gimnasio', dias: {sabado}, hora: 12 * 60 + 15),
  Habito(id: 'rutina-lavadora', nombre: 'Poner una lavadora', icono: 'ordenar', dias: {miercoles, sabado}, hora: 18 * 60 + 15),
  Habito(id: 'rutina-ropa', nombre: 'Doblar y guardar la ropa', icono: 'ordenar', dias: {jueves, domingo}, hora: 18 * 60 + 20),
  Habito(id: 'rutina-planificar', nombre: 'Planificar la semana', icono: 'diario', dias: {domingo}, hora: 20 * 60),
  Habito(id: 'rutina-dormir', nombre: 'Móvil fuera y a dormir', icono: 'dormir', dias: {domingo, lunes, martes, miercoles, jueves}, hora: 21 * 60 + 45),
];

/// Los bloques de estudio de la primera semana (de 35 min). Luego, «Copiar la semana».
final bloques = <(int dia, int inicio, String titulo)>[
  for (final d in [lunes, miercoles, jueves]) ...[
    (d, h(16, 15), 'Repaso del día'),
    (d, h(18, 40), 'Física'),
    (d, h(19, 25), 'Deberes de mañana'),
    (d, h(20, 10), 'La que peor llevas'),
  ],
  (martes, h(16, 15), 'Repaso del día'),
  (martes, h(17), 'Física'),
  (martes, h(17, 45), 'Deberes de mañana'),
  (martes, h(19, 15), 'Ponerte al día'),
  (viernes, h(16, 15), 'Repaso del día'),
  (viernes, h(18, 40), 'Física'),
  (viernes, h(19, 25), 'Deberes y entregas'),
  (sabado, h(10), 'Física: ejercicios'),
  (sabado, h(10, 45), 'Repaso de la semana'),
];

void main() {
  final ahora = DateTime(2026, 12, 24, 12);
  final primerLunes = DateTime(2027, 1, 11);
  final salida = Directory(Platform.environment['RUTINA_SALIDA'] ?? 'test_redes/rutina');

  test('la rutina de vuelta al insti, en dos archivos que se importan sin repetir nada', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = baseDatosDePrueba();
    final repo = Repositorio(db);
    for (final x in habitos) {
      await repo.guardarHabito(x, nuevo: true);
    }
    for (final (i, (dia, inicio, titulo)) in bloques.indexed) {
      final fecha = DateTime(primerLunes.year, primerLunes.month, primerLunes.day + dia - 1);
      await repo.guardarPlan(BloqueEstudio(id: 'rutina-bloque-$i', dia: fecha, inicio: inicio, minutos: 35, titulo: titulo, orden: i).aPlan(ahora));
    }
    // Vacaciones: del martes 22 de diciembre al domingo 10 de enero.
    final vacaciones = [for (var d = DateTime(2026, 12, 22); !d.isAfter(DateTime(2027, 1, 10)); d = DateTime(d.year, d.month, d.day + 1)) d];
    await repo.anadirDiasSinClase(vacaciones, motivo: 'Vacaciones de Navidad');

    salida.createSync(recursive: true);
    final archivoVacaciones = File('${salida.path}/glaux-vacaciones-de-navidad.json')
      ..writeAsStringSync(await Partes.exportarTexto(db, prefs, {Parte.sinClase}, ahora: ahora));
    final archivoRutina = File('${salida.path}/glaux-rutina-vuelta-al-insti.json')
      ..writeAsStringSync(await Partes.exportarTexto(db, prefs, {Parte.habitos, Parte.plan}, ahora: ahora));

    final rutina = Partes.leer(archivoRutina.readAsStringSync());
    expect(rutina.describir(Parte.habitos), '10 hábitos');
    expect(rutina.cuantos[Parte.plan], bloques.length);
    expect(Partes.leer(archivoVacaciones.readAsStringSync()).describir(Parte.sinClase), '20 días sin clase');
    expect((jsonDecode(archivoRutina.readAsStringSync())['tablas'] as Map)['asignaturas'], isEmpty, reason: 'no mete asignaturas nuevas');

    // Un móvil como el suyo: ya tiene «Comer», «Ir al gym»… con otros ids, otras horas y días hechos.
    SharedPreferences.setMockInitialValues({});
    final prefsMovil = await SharedPreferences.getInstance();
    final movil = baseDatosDePrueba();
    final repoMovil = Repositorio(movil);
    for (final (id, nombre, hora) in [('m1', 'Comer', h(15, 30)), ('m2', 'Beber 1 litro de agua', h(16)), ('m3', 'Fregar y preparar la mochila', h(16)), ('m4', 'Ir al gym', h(17)), ('m5', 'Doblar y guardar la ropa', h(18))]) {
      await repoMovil.guardarHabito(Habito(id: id, nombre: nombre, icono: 'check', dias: const {1, 2, 3, 4, 5}, hora: hora), nuevo: true);
    }
    await repoMovil.marcarHabito('m4', DateTime(2026, 12, 21), hecho: true);
    final r1 = await Partes.importar(movil, prefsMovil, Partes.leer(archivoVacaciones.readAsStringSync()), {Parte.sinClase}, ahora: ahora);
    final r2 = await Partes.importar(movil, prefsMovil, rutina, {Parte.habitos, Parte.plan}, ahora: ahora);
    expect((r1.nuevas, r2.nuevas, r2.actualizadas), (20, 5 + bloques.length, 5));

    final suyos = {for (final x in await repoMovil.verHabitos().first) x.nombre: x};
    expect(suyos, hasLength(10));
    expect(suyos['Ir al gym']!.id, 'm4', reason: 'el mismo hábito, con su racha');
    expect(suyos['Ir al gym']!.dias, {1, 3, 4, 5});
    expect(suyos['Doblar y guardar la ropa']!.hora, h(18, 20));
    expect((await repoMovil.verRegistrosHabito().first)['m4'], {DateTime(2026, 12, 21)});
    final sinClase = await repoMovil.verDiasSinClase().first;
    expect(sinClase.keys, containsAll([DateTime(2026, 12, 24), DateTime(2027, 1, 6), DateTime(2027, 1, 10)]));
    expect(sinClase.containsKey(DateTime(2027, 1, 11)), isFalse);
    final planes = (await repoMovil.verPlanes(tipo: BloqueEstudio.tipo).first).map(BloqueEstudio.dePlan).nonNulls.toList();
    expect(planes, hasLength(bloques.length));
    expect(planes.every((b) => !b.hecho && b.minutos == 35 && !b.dia.isBefore(primerLunes)), isTrue);

    // Importarlo dos veces no repite nada.
    final r3 = await Partes.importar(movil, prefsMovil, rutina, {Parte.habitos, Parte.plan}, ahora: ahora);
    expect(r3.nuevas, 0);
    expect(await repoMovil.verHabitos().first, hasLength(10));
    await db.close();
    await movil.close();
  });
}
