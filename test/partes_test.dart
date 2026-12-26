import 'dart:convert';

import 'package:app_estudios/datos/copia_seguridad.dart';
import 'package:app_estudios/datos/partes.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/habitos/modelos.dart';
import 'package:app_estudios/features/horario/modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda.dart';

void main() {
  final ahora = DateTime(2026, 12, 24, 10);
  // Lo importado cuenta como cambiado en ese momento: tiene que ser después de lo que la
  // prueba guarda en el otro móvil (con la hora de verdad), o ganaría lo de ese móvil.
  DateTime alImportar() => DateTime.now().add(const Duration(minutes: 1));

  test('Exportar solo los hábitos y el horario e importarlos en otro móvil SIN borrar lo suyo', () async {
    // El móvil de origen: hábitos, horario, una extraescolar y un día sin clase.
    SharedPreferences.setMockInitialValues({'horario.inicio': 8 * 60 + 30, 'perfil.nombre': 'Origen'});
    final prefsA = await SharedPreferences.getInstance();
    final a = baseDatosDePrueba();
    final repoA = Repositorio(a);
    await repoA.guardarHabito(const Habito(id: 'gym-a', nombre: 'Ir al gym', icono: 'pesa', dias: {1, 3, 4, 5}, hora: 17 * 60), nuevo: true);
    await repoA.guardarHabito(const Habito(id: 'agua-a', nombre: 'Beber 1 litro de agua', icono: 'agua', dias: {1, 2, 3, 4, 5, 6, 7}, hora: 16 * 60), nuevo: true);
    await repoA.marcarHabito('gym-a', DateTime(2026, 12, 21), hecho: true);
    await repoA.marcarHabito('gym-a', DateTime(2026, 12, 23), hecho: true);
    final fisicaA = await repoA.guardarAsignatura(nombre: 'Física', colorId: 'tonal:menta');
    await repoA.ponerClase(diaSemana: 1, franja: 0, asignaturaId: fisicaA, aula: '2ºB');
    await repoA.ponerClase(diaSemana: 2, franja: 1, asignaturaId: fisicaA);
    await repoA.guardarActividad(const Actividad(id: 'ingles', nombre: 'Clases de inglés', dias: {2}, inicio: 18 * 60, fin: 19 * 60, colorId: 'tonal:cielo'));
    await repoA.anadirDiasSinClase([DateTime(2026, 12, 28)], motivo: 'Navidad');
    await repoA.guardarHabito(const Habito(id: 'viejo', nombre: 'Borrado', icono: 'check', dias: {1}), nuevo: true);
    await repoA.borrarHabito('viejo');

    final texto = await Partes.exportarTexto(a, prefsA, {Parte.habitos, Parte.horario}, ahora: ahora);
    final json = jsonDecode(texto) as Map<String, dynamic>;
    expect(json['tipo'], 'partes');
    expect(json['partes'], ['habitos', 'horario']);
    expect((json['tablas'] as Map).keys, unorderedEquals(['habitos', 'registros_habito', 'asignaturas', 'clases']));
    expect([for (final h in json['tablas']['habitos'] as List) h['nombre']], isNot(contains('Borrado')));
    expect(json['ajustes'], {'horario.inicio': 8 * 60 + 30}, reason: 'solo los ajustes del horario, no el nombre');
    expect(Partes.nombreArchivo({Parte.habitos, Parte.horario}, ahora), 'glaux-habitos-y-horario-2026-12-24.json');

    // El otro móvil ya tiene «ir al gym» (escrito distinto), «Fisica» y su propia clase el lunes a 1ª.
    SharedPreferences.setMockInitialValues({'perfil.nombre': 'Destino'});
    final prefsB = await SharedPreferences.getInstance();
    final b = baseDatosDePrueba();
    final repoB = Repositorio(b);
    await repoB.guardarHabito(const Habito(id: 'gym-b', nombre: ' ir  al GYM ', icono: 'pesa', dias: {1}), nuevo: true);
    await repoB.guardarHabito(const Habito(id: 'leer-b', nombre: 'Leer', icono: 'libro', dias: {7}), nuevo: true);
    await repoB.marcarHabito('gym-b', DateTime(2026, 12, 21), hecho: true);
    final fisicaB = await repoB.guardarAsignatura(nombre: 'Fisica', colorId: 'tonal:rosa');
    final mates = await repoB.guardarAsignatura(nombre: 'Matemáticas', colorId: 'tonal:cielo');
    await repoB.ponerClase(diaSemana: 1, franja: 0, asignaturaId: mates);

    final paquete = Partes.leer(texto);
    expect(paquete.partes, {Parte.habitos, Parte.horario});
    expect(paquete.describir(Parte.habitos), '2 hábitos');
    expect(paquete.describir(Parte.horario), '1 asignatura y 2 clases');

    final r = await Partes.importar(b, prefsB, paquete, {Parte.habitos, Parte.horario}, ahora: alImportar());
    expect(r.partes, {Parte.habitos, Parte.horario});

    // Hábitos: el gym es el MISMO (su id), con la hora y los días que traía; el agua es nuevo; «Leer» sigue.
    final habitos = {for (final h in await repoB.verHabitos().first) h.nombre: h};
    expect(habitos.keys, unorderedEquals(['Ir al gym', 'Beber 1 litro de agua', 'Leer']));
    expect(habitos['Ir al gym']!.id, 'gym-b');
    expect(habitos['Ir al gym']!.dias, {1, 3, 4, 5});
    expect(habitos['Ir al gym']!.hora, 17 * 60);
    final hechos = await repoB.verRegistrosHabito().first;
    expect(hechos['gym-b'], {DateTime(2026, 12, 21), DateTime(2026, 12, 23)}, reason: 'el 21 no sale repetido');
    expect((await b.select(b.registrosHabito).get()).where((f) => !f.borrado), hasLength(2));

    // Lo importado se puede desmarcar como lo tuyo.
    await repoB.marcarHabito('gym-b', DateTime(2026, 12, 23), hecho: false);
    expect((await repoB.verRegistrosHabito().first)['gym-b'], {DateTime(2026, 12, 21)});

    // Horario: Física es la de este móvil, la clase del lunes a 1ª sustituye a Mates (no se pone encima).
    final asignaturas = {for (final x in await repoB.verAsignaturas().first) x.id: x.nombre};
    expect(asignaturas, {fisicaB: 'Física', mates: 'Matemáticas'});
    final clases = await repoB.verClases().first;
    expect(clases, hasLength(2));
    expect(clases.every((c) => c.asignaturaId == fisicaB), isTrue);
    expect(clases.firstWhere((c) => c.diaSemana == 1).aula, '2ºB');
    expect(prefsB.getInt('horario.inicio'), 8 * 60 + 30);
    expect(prefsB.getString('perfil.nombre'), 'Destino');

    // Lo que no se ha elegido no entra.
    expect(await repoB.verActividades().first, isEmpty);
    expect(await repoB.verDiasSinClase().first, isEmpty);

    // Importar otra vez lo mismo no repite nada.
    final otra = await Partes.importar(b, prefsB, paquete, {Parte.habitos, Parte.horario}, ahora: alImportar());
    expect(otra.nuevas, 0);
    expect(await repoB.verHabitos().first, hasLength(3));
    expect(await repoB.verClases().first, hasLength(2));
    await a.close();
    await b.close();
  });

  test('Las extraescolares y los días sin clase se suman por nombre y por fecha', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final a = baseDatosDePrueba();
    await Repositorio(a).guardarActividad(const Actividad(id: 'x1', nombre: 'Clases de inglés', dias: {2}, inicio: 18 * 60, fin: 19 * 60, colorId: 'tonal:cielo'));
    await Repositorio(a).anadirDiasSinClase([DateTime(2026, 12, 28), DateTime(2026, 12, 29)], motivo: 'Navidad');
    final paquete = Partes.leer(await Partes.exportarTexto(a, prefs, {Parte.extraescolares, Parte.sinClase}, ahora: ahora));
    expect(paquete.describir(Parte.extraescolares), '1 extraescolar');
    expect(paquete.describir(Parte.sinClase), '2 días sin clase');

    final b = baseDatosDePrueba();
    final repoB = Repositorio(b);
    await repoB.guardarActividad(const Actividad(id: 'y1', nombre: 'clases de ingles', dias: {4}, inicio: 17 * 60, fin: 18 * 60, colorId: 'tonal:rosa'));
    await repoB.anadirDiasSinClase([DateTime(2026, 12, 28)], motivo: 'Fiesta');
    final r = await Partes.importar(b, prefs, paquete, {Parte.extraescolares, Parte.sinClase}, ahora: alImportar());
    expect((r.nuevas, r.actualizadas), (1, 2));
    expect(r.descripcion, '1 cosa nueva y 2 actualizadas');
    final actividades = await repoB.verActividades().first;
    expect(actividades.single.id, 'y1');
    expect(actividades.single.dias, {2});
    expect(await repoB.verDiasSinClase().first, {DateTime(2026, 12, 28): 'Navidad', DateTime(2026, 12, 29): 'Navidad'});
    await a.close();
    await b.close();
  });

  test('Lee los hábitos de Kosmia y una copia entera de Glaux; lo demás no vale', () async {
    final kosmia = jsonEncode({
      'formato': 'glaux.habitos',
      'habitos': [
        {'id': 'k1', 'nombre': 'Ir al gym', 'icono': 'pesa', 'dias': [1, 3, 5], 'hora': '17:00', 'aviso': true},
        {'id': 'k2', 'nombre': 'Leer', 'dias': []},
      ],
      'registros': [
        {'habito': 'k1', 'fecha': '2026-12-21'},
        {'habito': 'nadie', 'fecha': '2026-12-21'},
      ],
    });
    final p = Partes.leer(kosmia);
    expect(p.deKosmia, isTrue);
    expect(p.partes, {Parte.habitos});
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = baseDatosDePrueba();
    final repo = Repositorio(db);
    await Partes.importar(db, prefs, p, {Parte.habitos}, ahora: alImportar());
    final habitos = {for (final h in await repo.verHabitos().first) h.nombre: h};
    expect(habitos['Ir al gym']!.dias, {1, 3, 5});
    expect((habitos['Ir al gym']!.hora, habitos['Ir al gym']!.aviso), (17 * 60, true));
    expect(habitos['Leer']!.dias, {1, 2, 3, 4, 5, 6, 7});
    expect((await repo.verRegistrosHabito().first)['k1'], {DateTime(2026, 12, 21)});

    // Una copia entera también vale: se eligen las partes que se quieran de ella.
    final copia = Partes.leer(await CopiaSeguridad.exportarTexto(db, prefs));
    expect(copia.partes, {Parte.habitos});

    for (final malo in ['hola', '{"app": "Otra"}', '[1, 2]', '{"formato": 99, "app": "Lucero", "tablas": {}}']) {
      expect(() => Partes.leer(malo), throwsA(isA<CopiaInvalida>()), reason: malo);
    }
    await db.close();
  });
}
