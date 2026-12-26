import 'dart:convert';

import 'package:app_estudios/datos/base_datos.dart';
import 'package:app_estudios/datos/sinc_automatica.dart';
import 'package:app_estudios/datos/sincronizacion.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda.dart';

/// Ajustes de un aparato (SharedPreferences es único en los tests y aquí hacen falta dos).
class PrefsFalsas implements SharedPreferences {
  PrefsFalsas([Map<String, Object>? iniciales]) : datos = {...?iniciales};

  final Map<String, Object> datos;

  @override
  Set<String> getKeys() => datos.keys.toSet();
  @override
  Object? get(String key) => datos[key];
  @override
  String? getString(String key) => datos[key] as String?;
  @override
  bool? getBool(String key) => datos[key] as bool?;
  @override
  int? getInt(String key) => datos[key] as int?;
  @override
  double? getDouble(String key) => datos[key] as double?;
  @override
  List<String>? getStringList(String key) => (datos[key] as List?)?.cast<String>();
  @override
  bool containsKey(String key) => datos.containsKey(key);
  Future<bool> _poner(String k, Object v) async {
    datos[k] = v;
    return true;
  }

  @override
  Future<bool> setString(String key, String value) => _poner(key, value);
  @override
  Future<bool> setBool(String key, bool value) => _poner(key, value);
  @override
  Future<bool> setInt(String key, int value) => _poner(key, value);
  @override
  Future<bool> setDouble(String key, double value) => _poner(key, value);
  @override
  Future<bool> setStringList(String key, List<String> value) => _poner(key, value);
  @override
  Future<bool> remove(String key) async => datos.remove(key) != null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _antes = DateTime(2026, 10, 1, 10);
final _despues = DateTime(2026, 10, 10, 18);

Future<void> asignatura(BaseDatos db, String id, String nombre, DateTime cuando, {bool borrada = false}) =>
    db.into(db.asignaturas).insertOnConflictUpdate(AsignaturasCompanion.insert(
          id: id,
          nombre: nombre,
          colorId: 'tonal:menta',
          actualizadoEn: Value(cuando),
          borrado: Value(borrada),
        ));

Future<Map<String, (String, bool)>> asignaturas(BaseDatos db) async => {
      for (final a in await db.select(db.asignaturas).get()) a.id: (a.nombre, a.borrado),
    };

void main() {
  test('El código del QR y el escrito a mano', () {
    const c = ConexionSinc(ips: ['192.168.1.20', '10.0.0.5'], puerto: 53123, clave: '482193', nombre: 'el PC');
    final leida = ConexionSinc.leer(c.qr)!;
    expect(leida.ips, ['192.168.1.20', '10.0.0.5']);
    expect((leida.puerto, leida.clave, leida.nombre), (53123, '482193', 'el PC'));
    expect(c.codigo, '192.168.1.20:53123 · 482193');
    final escrita = ConexionSinc.leer(' 192.168.1.20 : 53123 - 482193 ')!;
    expect(escrita.ips, ['192.168.1.20']);
    expect((escrita.puerto, escrita.clave), (53123, '482193'));
    expect(ConexionSinc.leer('hola'), isNull);
    expect(ConexionSinc.leer('LUCERO-SINC:roto'), isNull);
  });

  test('Ajustes: lo que solo ha cambiado en uno pasa al otro', () {
    final base = {'colores.acento': 'lima', 'tema.modo': 'automatico', 'perfil.nombre': 'Lucía'};
    final juntos = Sincronizacion.fusionarAjustes(
      local: {...base, 'colores.acento': 'agua', 'notas.objetivo': 8.5},
      remoto: {...base, 'tema.modo': 'oscuro', 'tema.tamanoTexto': 'grande'},
      base: base,
    );
    expect(juntos['colores.acento'], 'agua'); // cambiado aquí
    expect(juntos['tema.modo'], 'oscuro'); // cambiado allí
    expect(juntos['notas.objetivo'], 8.5); // solo lo tiene uno
    expect(juntos.containsKey('tema.tamanoTexto'), isFalse); // es de cada aparato
    // Cambiado en los dos: gana el que escanea.
    final choque = Sincronizacion.fusionarAjustes(
      local: {'colores.acento': 'agua'},
      remoto: {'colores.acento': 'rosa'},
      base: {'colores.acento': 'lima'},
    );
    expect(choque['colores.acento'], 'rosa');
  });

  test('Quitar tu color en un aparato también lo quita en el otro', () {
    // Sin color propio se guarda 0 (si se borrara la clave, volvería el del otro aparato).
    const azul = 0xFF3366CC;
    final juntos = Sincronizacion.fusionarAjustes(
      local: {'colores.semilla': 0, 'colores.acento': 'lima'},
      remoto: {'colores.semilla': azul, 'colores.acento': 'cielo'},
      base: {'colores.semilla': azul, 'colores.acento': 'cielo'},
    );
    expect(juntos['colores.semilla'], 0);
    expect(juntos['colores.acento'], 'lima');
  });

  test('Dos aparatos por la red: los dos acaban con lo mismo', () async {
    final pc = baseDatosDePrueba();
    final movil = baseDatosDePrueba();
    // Los dos tenían Matemáticas; en el móvil se le cambió el nombre más tarde.
    await asignatura(pc, 'm', 'Matemáticas', _antes);
    await asignatura(movil, 'm', 'Matemáticas II', _despues);
    // En el PC se borró Física después de la última vez que se tocó en el móvil.
    await asignatura(pc, 'f', 'Física', _despues, borrada: true);
    await asignatura(movil, 'f', 'Física', _antes);
    // Cada uno tiene una nueva.
    await asignatura(pc, 'q', 'Química', _antes);
    await asignatura(movil, 'i', 'Inglés', _antes);
    // Los dos pusieron una clase el lunes a primera: se queda la más nueva.
    await pc.into(pc.clases).insert(ClasesCompanion.insert(
          id: 'c-pc', asignaturaId: 'q', diaSemana: 1, franja: 0, actualizadoEn: Value(_antes)));
    await movil.into(movil.clases).insert(ClasesCompanion.insert(
          id: 'c-movil', asignaturaId: 'i', diaSemana: 1, franja: 0, actualizadoEn: Value(_despues)));

    final prefsPc = PrefsFalsas({'perfil.nombre': 'Lucía', 'colores.acento': 'agua', 'tema.tamanoTexto': 'grande'});
    final prefsMovil = PrefsFalsas({'perfil.nombre': 'Lucía', 'colores.acento': 'rosa', 'notas.objetivo': 8.5});

    final servidor = ServidorSinc(pc, prefsPc, nombre: 'el PC');
    final conexion = await servidor.abrir(soloEsteAparato: true);
    final enElPc = servidor.resultados.first;
    final enElMovil = await Sincronizacion.conectar(conexion, movil, prefsMovil, nombre: 'el móvil');
    final r = await enElPc;

    final esperadas = {
      'm': ('Matemáticas II', false),
      'f': ('Física', true),
      'q': ('Química', false),
      'i': ('Inglés', false),
    };
    expect(await asignaturas(pc), esperadas);
    expect(await asignaturas(movil), esperadas);
    for (final db in [pc, movil]) {
      final clases = await (db.select(db.clases)..where((c) => c.borrado.equals(false))).get();
      expect(clases.map((c) => c.id), ['c-movil']);
    }
    expect((r.filas, r.otro), (3, 'el móvil')); // m, i y la clase del móvil
    expect(enElMovil.otro, 'el PC');
    expect(enElMovil.filas, greaterThanOrEqualTo(2)); // f y q (y la clase del PC, ya borrada)

    // Ajustes: sin base, en el choque gana el móvil (el que escanea); el tamaño del texto no viaja.
    expect(prefsPc.getString('colores.acento'), 'rosa');
    expect(prefsMovil.getString('colores.acento'), 'rosa');
    expect(prefsPc.getDouble('notas.objetivo'), 8.5);
    expect(prefsMovil.getString('tema.tamanoTexto'), isNull);
    expect(prefsPc.getString('tema.tamanoTexto'), 'grande');
    expect(jsonDecode(prefsPc.getString('sinc.base')!), jsonDecode(prefsMovil.getString('sinc.base')!));

    // Otra vez seguida: ya no hay nada nuevo.
    final otra = await servidor.abrir(soloEsteAparato: true);
    final segunda = await Sincronizacion.conectar(otra, movil, prefsMovil);
    expect((segunda.filas, segunda.ajustes), (0, 0));

    // Con la clave mala no entra.
    final mala = ConexionSinc(ips: otra.ips, puerto: otra.puerto, clave: '000000');
    await expectLater(Sincronizacion.conectar(mala, movil, prefsMovil), throwsA(isA<ErrorSinc>()));

    await servidor.dispose();
    await pc.close();
    await movil.close();
  });

  test('Sincronizar a mano deja los dos aparatos emparejados con la misma clave', () async {
    final pc = baseDatosDePrueba();
    final movil = baseDatosDePrueba();
    final prefsPc = PrefsFalsas();
    final prefsMovil = PrefsFalsas();
    final servidor = ServidorSinc(pc, prefsPc, nombre: 'el PC');
    final conexion = await servidor.abrir(soloEsteAparato: true);
    final fin = servidor.resultados.first;
    await Sincronizacion.conectar(conexion, movil, prefsMovil, nombre: 'el móvil', emparejar: true);
    await fin;
    await servidor.dispose();

    final enElPc = Parejas.leer(prefsPc).single;
    final enElMovil = Parejas.leer(prefsMovil).single;
    expect(enElPc.secreto, enElMovil.secreto);
    expect(enElPc.secreto.length, 48); // 24 bytes en hexadecimal: imposible de adivinar
    expect((enElPc.id, enElPc.nombre, enElPc.ip), (Parejas.miId(prefsMovil), 'el móvil', '127.0.0.1'));
    expect((enElMovil.id, enElMovil.nombre, enElMovil.ip), (Parejas.miId(prefsPc), 'el PC', '127.0.0.1'));
    // Sin emparejar (una sincronización normal) no se crea ninguna pareja nueva.
    final otro = PrefsFalsas();
    final servidor2 = ServidorSinc(baseDatosDePrueba(), otro, nombre: 'la tablet');
    final conexion2 = await servidor2.abrir(soloEsteAparato: true);
    await Sincronizacion.conectar(conexion2, baseDatosDePrueba(), PrefsFalsas(), nombre: 'el móvil');
    await servidor2.dispose();
    expect(Parejas.leer(otro), isEmpty);
  });

  test('Automática: lo que cambia en un aparato llega solo al otro, y una clave mala no entra', () async {
    final pc = baseDatosDePrueba();
    final movil = baseDatosDePrueba();
    final prefsPc = PrefsFalsas();
    final prefsMovil = PrefsFalsas();
    const secreto = 'clave-de-los-dos';
    await Parejas.guardar(prefsPc, Pareja(id: Parejas.miId(prefsMovil), secreto: secreto, nombre: 'el móvil'));
    await Parejas.guardar(prefsMovil, Pareja(id: Parejas.miId(prefsPc), secreto: secreto, nombre: 'el PC'));
    SincAutomatica motor(BaseDatos db, PrefsFalsas prefs, String nombre) => SincAutomatica(
          db: db,
          prefs: prefs,
          nombre: nombre,
          anunciar: false,
          puerto: 0,
          soloEsteAparato: true,
          esperaCambios: const Duration(milliseconds: 100),
          cadaCuanto: const Duration(minutes: 10),
        );
    final enElPc = motor(pc, prefsPc, 'el PC');
    final enElMovil = motor(movil, prefsMovil, 'el móvil');
    await enElPc.empezar();
    await enElMovil.empezar();
    // Cada uno sabe dónde escucha el otro (en la Wi-Fi lo sabrían por los "estoy aquí").
    Future<void> apuntar(PrefsFalsas prefs, SincAutomatica del) async {
      final p = Parejas.leer(prefs).single;
      await Parejas.guardar(prefs, p.con(ip: '127.0.0.1', puerto: del.puertoEscucha));
    }

    await apuntar(prefsPc, enElMovil);
    await apuntar(prefsMovil, enElPc);

    // En el móvil se apunta una asignatura: al poco, ya está en el PC (sin tocar nada).
    await asignatura(movil, 'h', 'Historia', DateTime.now());
    for (var i = 0; i < 50 && !(await asignaturas(pc)).containsKey('h'); i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    expect(await asignaturas(pc), {'h': ('Historia', false)});
    expect(enElMovil.estado.value.fase, FaseAuto.alDia);
    expect(enElMovil.estado.value.con, 'el PC');

    // Alguien sin la clave (aunque sepa la dirección) no entra.
    await expectLater(
      Sincronizacion.conectar(
        ConexionSinc(ips: ['127.0.0.1'], puerto: enElPc.puertoEscucha!, clave: 'otra-clave'),
        baseDatosDePrueba(),
        PrefsFalsas(),
      ),
      throwsA(isA<ErrorSinc>()),
    );

    // Apagada: deja de escuchar.
    await enElPc.activar(false);
    expect(enElPc.puertoEscucha, isNull);
    expect(enElPc.estado.value.fase, FaseAuto.apagada);
    await enElMovil.parar();
  });
}
