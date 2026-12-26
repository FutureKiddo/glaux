import 'dart:convert';
import 'dart:io';

import 'package:app_estudios/core/avisos.dart';
import 'package:app_estudios/core/preferencias.dart';
import 'package:app_estudios/datos/base_datos.dart';
import 'package:app_estudios/datos/puente_navegador.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/habitos/modelos.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda.dart';

/// El puente con la extensión del navegador, con peticiones HTTP de verdad (127.0.0.1).
void main() {
  late ProviderContainer contenedor;
  late PuenteNavegador puente;
  final db = baseDatosDePrueba();
  final cliente = HttpClient();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await db.delete(db.sesionesEstudio).go();
    await db.delete(db.tareas).go();
    await db.delete(db.habitos).go();
    await db.delete(db.registrosHabito).go();
    contenedor = ProviderContainer(overrides: [
      preferenciasProvider.overrideWithValue(prefs),
      baseDatosProvider.overrideWithValue(db),
      avisosProvider.overrideWithValue(ServicioAvisosNulo()),
    ]);
    puente = contenedor.read(puenteNavegadorProvider);
    await puente.arrancar(puerto: 0);
  });

  tearDown(() async {
    await puente.parar();
    contenedor.dispose();
  });

  Future<(int, Map<String, Object?>)> pedir(String metodo, String ruta, {Object? cuerpo, String? clave}) async {
    final r = await cliente.openUrl(metodo, Uri.parse('http://127.0.0.1:${puente.puerto}$ruta'));
    if (clave != null) r.headers.set('x-lucero-clave', clave);
    if (cuerpo != null) {
      r.headers.contentType = ContentType.json;
      r.write(jsonEncode(cuerpo));
    }
    final res = await r.close();
    final texto = await utf8.decodeStream(res);
    return (res.statusCode, texto.isEmpty ? <String, Object?>{} : (jsonDecode(texto) as Map).cast<String, Object?>());
  }

  test('Solo se ve desde este aparato y pide emparejar con el código', () async {
    expect(puente.abierto, isTrue);
    final (hola, datos) = await pedir('GET', '/hola');
    expect(hola, 200);
    expect(datos['app'], 'Glaux');

    // Sin clave, nada.
    expect((await pedir('GET', '/estado')).$1, 401);
    expect((await pedir('POST', '/accion', cuerpo: {'accion': 'empezar'})).$1, 401);
    // Código malo: no.
    expect((await pedir('POST', '/emparejar', cuerpo: {'codigo': '000000'})).$1, 403);
    expect(puente.emparejado, isFalse);

    // Código bueno: da una clave (y el código cambia).
    final codigo = puente.codigo.value;
    final (ok, emparejado) = await pedir('POST', '/emparejar', cuerpo: {'codigo': codigo});
    expect(ok, 200);
    final clave = emparejado['clave'] as String;
    expect(clave.length, greaterThan(20));
    expect(puente.codigo.value, isNot(codigo));
    expect(puente.emparejado, isTrue);
    expect((await pedir('GET', '/estado', clave: 'otra')).$1, 401);
    expect((await pedir('GET', '/estado', clave: clave)).$1, 200);
  });

  test('Con 5 códigos malos seguidos el código cambia', () async {
    final codigo = puente.codigo.value;
    for (var i = 0; i < 5; i++) {
      await pedir('POST', '/emparejar', cuerpo: {'codigo': '12345$i'});
    }
    expect(puente.codigo.value, isNot(codigo));
    expect((await pedir('POST', '/emparejar', cuerpo: {'codigo': codigo})).$1, 403);
  });

  test('La extensión ve y maneja el Pomodoro de Lucero, y le pasa sus sesiones', () async {
    final clave = (await pedir('POST', '/emparejar', cuerpo: {'codigo': puente.codigo.value})).$2['clave'] as String;

    var (_, e) = await pedir('GET', '/estado', clave: clave);
    expect(e['fase'], 'concentracion');
    expect(e['enMarcha'], isFalse);
    expect((e['minutos'] as Map)['concentracion'], 25);
    expect((e['colores'] as Map)['acento'], startsWith('#'));

    (_, e) = await pedir('POST', '/accion', cuerpo: {'accion': 'empezar'}, clave: clave);
    expect(e['enMarcha'], isTrue);
    final fin = e['fin'] as int;
    expect(fin - DateTime.now().millisecondsSinceEpoch, closeTo(25 * 60000, 5000));

    // Los 5 minutos de castigo por intentar entrar en una web bloqueada.
    (_, e) = await pedir('POST', '/accion', cuerpo: {'accion': 'alargar', 'minutos': 5}, clave: clave);
    expect(e['fin'], fin + 5 * 60000);

    (_, e) = await pedir('POST', '/accion', cuerpo: {'accion': 'pausar'}, clave: clave);
    expect(e['enPausa'], isTrue);
    expect((await pedir('POST', '/accion', cuerpo: {'accion': 'volar'}, clave: clave)).$1, 400);

    // Sesiones hechas sin Lucero abierto: reenviarlas no las duplica.
    final sesiones = [
      {'id': 'abc-1', 'inicio': DateTime(2026, 11, 12, 18).millisecondsSinceEpoch, 'minutos': 25},
      {'id': 'abc-2', 'inicio': DateTime(2026, 11, 12, 19).millisecondsSinceEpoch, 'minutos': 30},
      {'id': 'mala', 'inicio': 0, 'minutos': 9999},
    ];
    expect((await pedir('POST', '/sesiones', cuerpo: {'sesiones': sesiones}, clave: clave)).$2['guardadas'], 2);
    await pedir('POST', '/sesiones', cuerpo: {'sesiones': sesiones}, clave: clave);
    final guardadas = await db.select(db.sesionesEstudio).get();
    expect(guardadas, hasLength(2));
    expect(guardadas.map((s) => s.minutos), unorderedEquals([25, 30]));
  });

  test('Cristal añade tareas desde su calendario, las marca como hechas y las borra', () async {
    final clave = (await pedir('POST', '/emparejar', cuerpo: {'codigo': puente.codigo.value})).$2['clave'] as String;
    final dia = DateTime(2026, 11, 20);
    final (ok, respuesta) = await pedir('POST', '/tarea',
        cuerpo: {'titulo': ' Examen de Física ', 'tipo': 'examen', 'fecha': dia.millisecondsSinceEpoch, 'detalle': 'Tema 3'}, clave: clave);
    expect(ok, 200);
    final id = respuesta['id'] as String;
    Future<FilaTarea> fila() => (db.select(db.tareas)..where((t) => t.id.equals(id))).getSingle();
    var t = await fila();
    expect(t.titulo, 'Examen de Física');
    expect(t.tipo, 'examen');
    expect(t.detalle, 'Tema 3');
    expect(t.fecha, dia);
    expect(t.hecha, isFalse);

    expect((await pedir('POST', '/tarea/hecha', cuerpo: {'id': id, 'hecha': true}, clave: clave)).$1, 200);
    expect((await fila()).hecha, isTrue);
    expect((await pedir('POST', '/tarea/borrar', cuerpo: {'id': id}, clave: clave)).$1, 200);
    expect((await fila()).borrado, isTrue);

    // Sin título, con un id raro o sin clave: nada.
    expect((await pedir('POST', '/tarea', cuerpo: {'titulo': '   '}, clave: clave)).$1, 400);
    expect((await pedir('POST', '/tarea/hecha', cuerpo: {'id': "x' or 1=1", 'hecha': true}, clave: clave)).$1, 400);
    expect((await pedir('POST', '/tarea', cuerpo: {'titulo': 'Colada'})).$1, 401);
    // Un tipo desconocido se guarda como tarea normal.
    final (_, otra) = await pedir('POST', '/tarea', cuerpo: {'titulo': 'Algo', 'tipo': 'rarísimo'}, clave: clave);
    expect((await (db.select(db.tareas)..where((x) => x.id.equals(otra['id'] as String))).getSingle()).tipo, 'tarea');
  });

  test('Cristal marca hecho el hábito del gimnasio cuando Gym Tracker le cuenta un entreno', () async {
    final clave = (await pedir('POST', '/emparejar', cuerpo: {'codigo': puente.codigo.value})).$2['clave'] as String;
    final repo = contenedor.read(repositorioProvider);
    await repo.guardarHabito(const Habito(id: 'agua', nombre: 'Beber agua', icono: 'agua', dias: {1, 2, 3, 4, 5}), nuevo: true);
    await repo.guardarHabito(const Habito(id: 'gym', nombre: 'Ir al gym', icono: 'gimnasio', dias: {1, 2, 3, 4, 5}, hora: 1020), nuevo: true);
    final dia = DateTime(2026, 11, 17);

    final (ok, respuesta) = await pedir('POST', '/habito/hecho',
        cuerpo: {'buscar': 'gym', 'icono': 'gimnasio', 'fecha': dia.millisecondsSinceEpoch}, clave: clave);
    expect(ok, 200);
    expect(respuesta['habito'], 'Ir al gym');
    final registros = await (db.select(db.registrosHabito)..where((r) => r.borrado.equals(false))).get();
    expect(registros.map((r) => r.habitoId), ['gym']);
    expect(registros.single.fecha, dia);

    // Repetirlo no lo duplica; sin fecha, sin un hábito así o sin clave: nada.
    expect((await pedir('POST', '/habito/hecho', cuerpo: {'icono': 'gimnasio', 'fecha': dia.millisecondsSinceEpoch}, clave: clave)).$1, 200);
    expect((await db.select(db.registrosHabito).get()).length, 1);
    expect((await pedir('POST', '/habito/hecho', cuerpo: {'icono': 'gimnasio'}, clave: clave)).$1, 400);
    expect((await pedir('POST', '/habito/hecho', cuerpo: {'buscar': 'natación', 'fecha': dia.millisecondsSinceEpoch}, clave: clave)).$1, 400);
    expect((await pedir('POST', '/habito/hecho', cuerpo: {'icono': 'gimnasio', 'fecha': dia.millisecondsSinceEpoch})).$1, 401);
  });
}
