// Sincronizar dos aparatos (móvil, tablet, PC) por la Wi-Fi de casa, sin
// cuentas ni internet:
//  1. Uno "enseña su código": abre un pequeño servidor y muestra un QR con su
//     dirección en la Wi-Fi y una clave de 6 cifras.
//  2. El otro lo escanea (o escribe el código) y le manda todos sus datos.
//  3. El primero los junta con los suyos y le devuelve el resultado, que el
//     segundo junta también. Al final los dos tienen lo mismo.
//
// Al juntar, en cada fila gana el cambio más nuevo (por eso todas las tablas
// tienen id, fecha del último cambio y "borrado" en vez de borrar del todo).
// Después se pasan los archivos de Apuntes (PDF, fotos...) que le falten a
// cada uno, y el que escanea dice "fin".
//
// El mismo QR sirve para pasar un paquete de apuntes a otro alumno
// (lib/features/apuntes/paquetes.dart): entonces solo se descarga el paquete.
//
// Al sincronizar a mano, los dos aparatos quedan EMPAREJADOS: se guardan una
// clave secreta larga y la dirección del otro. Con eso, la sincronización
// automática (lib/datos/sinc_automatica.dart) se pasa los cambios sola cuando
// los dos tienen Lucero abierto en la misma Wi-Fi, sin enseñar ningún código.
import '../config/app_info.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'base_datos.dart';
import 'copia_seguridad.dart';

const _prefijoQr = 'LUCERO-SINC:';
const _prefijoPaquete = 'LUCERO-PAQUETE:';
const _claveBase = 'sinc.base';
const claveUltimaSinc = 'sinc.ultima';
const _claveParejas = 'sinc.parejas';
const _claveMiId = 'sinc.aparatoId';

/// El puerto en el que escucha la sincronización automática (si está ocupado, otro).
const puertoAutomatico = 47250;

/// Un aparato emparejado: se sincronizan solos con su clave secreta.
class Pareja {
  const Pareja({required this.id, required this.secreto, this.nombre, this.ip, this.puerto, this.ultima});

  /// Id del otro aparato (no cambia aunque cambie su dirección en la Wi-Fi).
  final String id;

  /// Clave larga que solo conocen los dos (se pasó al sincronizar a mano).
  final String secreto;
  final String? nombre;

  /// Su última dirección conocida en la Wi-Fi.
  final String? ip;
  final int? puerto;

  /// La última vez que se sincronizaron.
  final DateTime? ultima;

  Pareja con({String? ip, int? puerto, DateTime? ultima, String? nombre}) => Pareja(
        id: id,
        secreto: secreto,
        nombre: nombre ?? this.nombre,
        ip: ip ?? this.ip,
        puerto: puerto ?? this.puerto,
        ultima: ultima ?? this.ultima,
      );

  Map<String, Object?> toJson() => {
        'id': id,
        'secreto': secreto,
        'nombre': nombre,
        'ip': ip,
        'puerto': puerto,
        'ultima': ultima?.toIso8601String(),
      };

  static Pareja? fromJson(Object? j) {
    if (j is! Map || j['id'] is! String || j['secreto'] is! String) return null;
    return Pareja(
      id: j['id'] as String,
      secreto: j['secreto'] as String,
      nombre: j['nombre'] as String?,
      ip: j['ip'] as String?,
      puerto: j['puerto'] as int?,
      ultima: DateTime.tryParse('${j['ultima']}'),
    );
  }
}

/// Los aparatos emparejados con este (se guardan en este aparato, no se sincronizan).
abstract final class Parejas {
  static List<Pareja> leer(SharedPreferences prefs) {
    final texto = prefs.getString(_claveParejas);
    if (texto == null) return const [];
    try {
      return [for (final j in jsonDecode(texto) as List) ?Pareja.fromJson(j)];
    } on Object {
      return const [];
    }
  }

  static Future<void> _escribir(SharedPreferences prefs, List<Pareja> lista) =>
      prefs.setString(_claveParejas, jsonEncode([for (final x in lista) x.toJson()]));

  /// Añade o actualiza una pareja (por su id).
  static Future<void> guardar(SharedPreferences prefs, Pareja pareja) =>
      _escribir(prefs, [for (final x in leer(prefs)) if (x.id != pareja.id) x, pareja]);

  static Future<void> olvidar(SharedPreferences prefs, String id) =>
      _escribir(prefs, [for (final x in leer(prefs)) if (x.id != id) x]);

  /// El id de este aparato (se crea la primera vez).
  static String miId(SharedPreferences prefs) {
    final guardado = prefs.getString(_claveMiId);
    if (guardado != null) return guardado;
    final nuevo = nuevoSecreto(8);
    prefs.setString(_claveMiId, nuevo);
    return nuevo;
  }

  /// Una clave al azar de [bytes] bytes, en hexadecimal.
  static String nuevoSecreto([int bytes = 24]) {
    final azar = Random.secure();
    return [for (var i = 0; i < bytes; i++) azar.nextInt(256).toRadixString(16).padLeft(2, '0')].join();
  }
}

/// Ajustes que son de cada aparato y no se pasan al otro.
bool _esDelAparato(String clave) =>
    clave == 'tema.tamanoTexto' ||
    clave == 'colores.widgetsFondo' ||
    clave == 'colores.widgetsCromo' ||
    clave.startsWith('silencio.');

bool _seSincroniza(String clave) => seGuardaEnCopia(clave) && !_esDelAparato(clave);

class ErrorSinc implements Exception {
  const ErrorSinc(this.motivo);

  final String motivo;

  @override
  String toString() => motivo;
}

/// Cómo llegar al otro aparato (lo que va en el QR).
class ConexionSinc {
  const ConexionSinc({required this.ips, required this.puerto, required this.clave, this.nombre, this.paquete});

  /// Sus direcciones en la Wi-Fi (se prueban en orden).
  final List<String> ips;
  final int puerto;

  /// 6 cifras: sin ella el servidor no acepta nada.
  final String clave;
  final String? nombre;

  /// Si es para pasar un paquete de apuntes: su nombre ("Vocabulario de playa").
  final String? paquete;

  bool get esPaquete => paquete != null;

  String get qr =>
      (esPaquete ? _prefijoPaquete : _prefijoQr) +
      jsonEncode({'ips': ips, 'p': puerto, 'c': clave, 'n': ?nombre, 'q': ?paquete});

  /// Para escribirlo a mano: "192.168.1.20:53123 · 482193".
  String get codigo => '${ips.first}:$puerto · $clave';

  /// Lee un QR o un código escrito a mano. null si no lo es.
  static ConexionSinc? leer(String texto) {
    texto = texto.trim();
    for (final prefijo in [_prefijoQr, _prefijoPaquete]) {
      if (!texto.startsWith(prefijo)) continue;
      try {
        final j = jsonDecode(texto.substring(prefijo.length)) as Map<String, dynamic>;
        return ConexionSinc(
          ips: [for (final ip in j['ips'] as List) '$ip'],
          puerto: j['p'] as int,
          clave: j['c'] as String,
          nombre: j['n'] as String?,
          paquete: prefijo == _prefijoPaquete ? (j['q'] as String? ?? 'Apuntes') : null,
        );
      } on Object {
        return null;
      }
    }
    final m = RegExp(r'(\d{1,3}(?:\.\d{1,3}){3})\s*:\s*(\d{2,5})\D+(\d{6})').firstMatch(texto);
    if (m == null) return null;
    return ConexionSinc(ips: [m[1]!], puerto: int.parse(m[2]!), clave: m[3]!);
  }
}

/// Lo que ha cambiado en este aparato al sincronizar.
class ResultadoSinc {
  const ResultadoSinc({required this.filas, required this.ajustes, this.otro, this.archivos = 0});

  /// Filas nuevas o cambiadas aquí.
  final int filas;

  /// Ajustes que han cambiado aquí.
  final int ajustes;

  /// Nombre del otro aparato ("el PC", "la tablet"...).
  final String? otro;

  /// Archivos de Apuntes que han llegado a este aparato.
  final int archivos;

  String get descripcion {
    final partes = [
      if (filas > 0) filas == 1 ? '1 cosa nueva o cambiada' : '$filas cosas nuevas o cambiadas',
      if (ajustes > 0) ajustes == 1 ? '1 ajuste' : '$ajustes ajustes',
      if (archivos > 0) archivos == 1 ? '1 archivo' : '$archivos archivos',
    ];
    if (partes.isEmpty) return 'Ya estabais iguales: no había nada nuevo.';
    final texto = partes.length == 1 ? partes.single : '${partes.sublist(0, partes.length - 1).join(', ')} y ${partes.last}';
    return '${texto[0].toUpperCase()}${texto.substring(1)}.';
  }
}

/// El contenido de los archivos de Apuntes (en la base de datos solo están sus datos).
abstract class AlmacenArchivos {
  /// Ids de los archivos (no borrados) cuyo contenido no está en este aparato.
  Future<List<String>> faltan();

  /// El contenido de un archivo (null si no está aquí).
  Future<List<int>?> leer(String id);

  Future<void> guardar(String id, List<int> bytes);
}

abstract final class Sincronizacion {
  /// Todos los datos de este aparato, listos para mandar.
  static Future<Map<String, Object?>> paquete(BaseDatos db, SharedPreferences prefs, {String? nombre}) async {
    final todo = await CopiaSeguridad.exportar(db, prefs);
    return {
      ...todo,
      'ajustes': {
        for (final MapEntry(:key, :value) in (todo['ajustes']! as Map<String, Object?>).entries)
          if (_seSincroniza(key)) key: value,
      },
      'aparato': ?nombre,
      'aparatoId': Parejas.miId(prefs),
    };
  }

  /// Junta las filas del otro aparato con las de este: en cada fila gana la
  /// que se cambió más tarde. Devuelve cuántas filas han cambiado aquí.
  static Future<int> fusionarTablas(BaseDatos db, Map<dynamic, dynamic> tablas) async {
    var cambiadas = 0;
    await db.transaction(() async {
      for (final t in db.allTables) {
        final lista = tablas[t.actualTableName];
        if (lista is! List) continue;
        final columnas = {for (final c in t.$columns) c.name};
        if (!columnas.containsAll(const ['id', 'actualizado_en'])) continue;
        final locales = {
          for (final f in await db.customSelect('SELECT id, actualizado_en FROM "${t.actualTableName}"').get())
            f.data['id']: _numero(f.data['actualizado_en']),
        };
        for (final fila in lista.whereType<Map>()) {
          final id = fila['id'];
          if (id == null) continue;
          final suya = _numero(fila['actualizado_en']);
          final mia = locales[id];
          if (mia != null && suya <= mia) continue;
          final datos = {
            for (final e in fila.entries)
              if (columnas.contains(e.key)) e.key as String: e.value,
          };
          await db.customInsert(
            'INSERT OR REPLACE INTO "${t.actualTableName}" (${datos.keys.map((n) => '"$n"').join(', ')}) '
            'VALUES (${List.filled(datos.length, '?').join(', ')})',
            variables: [for (final v in datos.values) _variable(v)],
            updates: {t},
          );
          cambiadas++;
        }
      }
      await _quitarClasesRepetidas(db);
    });
    return cambiadas;
  }

  /// Si en los dos aparatos se puso una clase en la misma hora, se queda la más nueva.
  static Future<void> _quitarClasesRepetidas(BaseDatos db) async {
    final filas = await (db.select(db.clases)..where((c) => c.borrado.equals(false))).get();
    final porHueco = <(int, int), List<FilaClase>>{};
    for (final f in filas) {
      porHueco.putIfAbsent((f.diaSemana, f.franja), () => []).add(f);
    }
    for (final repetidas in porHueco.values.where((l) => l.length > 1)) {
      repetidas.sort((a, b) {
        final c = b.actualizadoEn.compareTo(a.actualizadoEn);
        return c != 0 ? c : a.id.compareTo(b.id);
      });
      for (final vieja in repetidas.skip(1)) {
        // Misma fecha que la que se queda: así el otro aparato llega a lo mismo.
        await (db.update(db.clases)..where((c) => c.id.equals(vieja.id)))
            .write(ClasesCompanion(borrado: const Value(true), actualizadoEn: Value(repetidas.first.actualizadoEn)));
      }
    }
  }

  /// Junta los ajustes. [base] son los que quedaron en la última sincronización:
  /// lo que no ha cambiado aquí desde entonces se coge del otro; si han
  /// cambiado en los dos, gana el remoto (el aparato que escanea, que es el que
  /// se está usando) salvo que [ganaRemoto] sea false.
  static Map<String, Object?> fusionarAjustes({
    required Map<String, Object?> local,
    required Map<String, Object?> remoto,
    required Map<String, Object?>? base,
    bool ganaRemoto = true,
  }) {
    String c(Object? v) => jsonEncode(v);
    final resultado = <String, Object?>{};
    for (final clave in {...local.keys, ...remoto.keys}) {
      if (!_seSincroniza(clave)) continue;
      final l = local[clave];
      final r = remoto[clave];
      if (l == null || r == null) {
        resultado[clave] = l ?? r; // si solo lo tiene uno, se queda
      } else if (c(l) == c(r)) {
        resultado[clave] = l;
      } else if (base != null && c(l) == c(base[clave])) {
        resultado[clave] = r; // aquí no ha cambiado
      } else if (base != null && c(r) == c(base[clave])) {
        resultado[clave] = l; // allí no ha cambiado
      } else {
        resultado[clave] = ganaRemoto ? r : l;
      }
    }
    return resultado;
  }

  static Map<String, Object?>? _base(SharedPreferences prefs) {
    final texto = prefs.getString(_claveBase);
    if (texto == null) return null;
    try {
      return (jsonDecode(texto) as Map).cast<String, Object?>();
    } on Object {
      return null;
    }
  }

  /// Pone los ajustes ya juntados y los guarda como base para la próxima vez.
  static Future<int> aplicarAjustes(SharedPreferences prefs, Map<String, Object?> ajustes) async {
    var cambiados = 0;
    for (final MapEntry(key: clave, value: valor) in ajustes.entries) {
      if (!_seSincroniza(clave) || jsonEncode(prefs.get(clave)) == jsonEncode(valor)) continue;
      cambiados++;
      switch (valor) {
        case final bool v:
          await prefs.setBool(clave, v);
        case final int v:
          await prefs.setInt(clave, v);
        case final double v:
          await prefs.setDouble(clave, v);
        case final String v:
          await prefs.setString(clave, v);
        case final List v:
          await prefs.setStringList(clave, v.map((x) => '$x').toList());
        case null:
          await prefs.remove(clave);
      }
    }
    await prefs.setString(_claveBase, jsonEncode(ajustes));
    await prefs.setString(claveUltimaSinc, DateTime.now().toIso8601String());
    return cambiados;
  }

  /// Comprueba que lo recibido es de Lucero y de la misma versión de datos.
  static Map<dynamic, dynamic> _validar(BaseDatos db, Object? json) {
    if (json is! Map || !esFirmaGlaux(json['app']) || json['tablas'] is! Map) {
      throw const ErrorSinc('Lo que ha llegado no son datos de Glaux.');
    }
    final esquema = json['esquema'];
    if (esquema is int && esquema != db.schemaVersion) {
      throw ErrorSinc(esquema > db.schemaVersion
          ? 'El otro aparato tiene una versión más nueva de Glaux. Actualiza Glaux en este.'
          : 'Este aparato tiene una versión más nueva de Glaux. Actualiza Glaux en el otro.');
    }
    return json;
  }

  // ---------------- Por la red ----------------

  /// El aparato que escanea: manda sus datos y junta lo que le devuelven.
  static Future<ResultadoSinc> conectar(
    ConexionSinc conexion,
    BaseDatos db,
    SharedPreferences prefs, {
    String? nombre,
    AlmacenArchivos? archivos,
    void Function(int hechos, int total)? alProgreso,
    Duration espera = const Duration(seconds: 25),
    bool emparejar = false,
  }) async {
    // Al sincronizar a mano se manda una clave nueva para quedar emparejados.
    final secreto = emparejar ? Parejas.nuevoSecreto() : null;
    final cuerpo = gzip.encode(utf8.encode(jsonEncode({
      ...await paquete(db, prefs, nombre: nombre),
      'emparejar': ?secreto,
      'puertoAuto': puertoAutomatico,
    })));
    final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 4);
    try {
      Object? ultimoError;
      for (final ip in conexion.ips) {
        try {
          final peticion = await cliente.post(ip, conexion.puerto, '/sinc');
          peticion.headers
            ..set(kCabeceraClave, conexion.clave)
            ..set(kCabeceraClaveVieja, conexion.clave)
            ..contentType = ContentType.binary;
          peticion.add(cuerpo);
          final respuesta = await peticion.close().timeout(espera);
          final bytes = await respuesta.fold<List<int>>([], (a, b) => a..addAll(b)).timeout(espera);
          if (respuesta.statusCode == HttpStatus.forbidden) {
            throw const ErrorSinc('La clave no es la buena. Mira el código del otro aparato.');
          }
          if (respuesta.statusCode != HttpStatus.ok) {
            throw ErrorSinc(utf8.decode(bytes, allowMalformed: true));
          }
          final json = _validar(db, jsonDecode(utf8.decode(gzip.decode(bytes))));
          final filas = await fusionarTablas(db, json['tablas'] as Map);
          final ajustes = await aplicarAjustes(prefs, (json['ajustes'] as Map).cast<String, Object?>());
          // La pareja: nueva (al emparejar) o la de siempre, con su dirección de ahora.
          final suId = json['aparatoId'];
          if (suId is String) {
            final conocida = Parejas.leer(prefs).where((x) => x.id == suId).firstOrNull;
            final clave = secreto ?? conocida?.secreto;
            if (clave != null) {
              await Parejas.guardar(
                prefs,
                Pareja(
                  id: suId,
                  secreto: clave,
                  nombre: json['aparato'] as String? ?? conexion.nombre ?? conocida?.nombre,
                  ip: ip,
                  puerto: json['puertoAuto'] as int? ?? conocida?.puerto,
                  ultima: DateTime.now(),
                ),
              );
            }
          }
          // Los archivos: se suben los que le faltan al otro y se bajan los que faltan aquí.
          var recibidos = 0;
          if (archivos != null) {
            final subir = [for (final id in (json['faltan'] as List? ?? const [])) '$id'];
            final bajar = await archivos.faltan();
            final total = subir.length + bajar.length;
            var hechos = 0;
            for (final id in subir) {
              final contenido = await archivos.leer(id);
              if (contenido != null) {
                final p = await cliente.put(ip, conexion.puerto, '/archivo/$id');
                p.headers
                  ..set(kCabeceraClave, conexion.clave)
                  ..set(kCabeceraClaveVieja, conexion.clave)
                  ..contentType = ContentType.binary;
                p.add(contenido);
                await (await p.close().timeout(const Duration(minutes: 2))).drain<void>();
              }
              alProgreso?.call(++hechos, total);
            }
            for (final id in bajar) {
              final p = await cliente.get(ip, conexion.puerto, '/archivo/$id');
              p.headers
                ..set(kCabeceraClave, conexion.clave)
                ..set(kCabeceraClaveVieja, conexion.clave);
              final r = await p.close().timeout(const Duration(minutes: 2));
              final contenido = await r.fold<List<int>>([], (a, b) => a..addAll(b));
              if (r.statusCode == HttpStatus.ok) {
                await archivos.guardar(id, contenido);
                recibidos++;
              }
              alProgreso?.call(++hechos, total);
            }
          }
          final fin = await cliente.post(ip, conexion.puerto, '/fin');
          fin.headers
            ..set(kCabeceraClave, conexion.clave)
            ..set(kCabeceraClaveVieja, conexion.clave);
          await (await fin.close().timeout(espera)).drain<void>();
          return ResultadoSinc(
            filas: filas,
            ajustes: ajustes,
            archivos: recibidos,
            otro: json['aparato'] as String? ?? conexion.nombre,
          );
        } on ErrorSinc {
          rethrow;
        } on Object catch (e) {
          ultimoError = e; // Se prueba la siguiente dirección.
        }
      }
      throw ErrorSinc(
        'No encuentro el otro aparato. ¿Estáis los dos en la misma Wi-Fi y tiene el código en pantalla?'
        '${ultimoError == null ? '' : '\n($ultimoError)'}',
      );
    } finally {
      cliente.close(force: true);
    }
  }
}

/// El aparato que enseña su código: espera a que el otro le mande sus datos.
class ServidorSinc {
  ServidorSinc(this.db, this.prefs, {this.nombre, this.archivos, this.aceptaClave, Random? azar}) : _azar = azar ?? Random.secure();

  final BaseDatos db;
  final SharedPreferences prefs;
  final String? nombre;

  /// Para la sincronización automática: acepta las claves de las parejas (en vez del código de 6 cifras).
  final bool Function(String? clave)? aceptaClave;

  /// Los archivos de Apuntes (null: solo se juntan los datos).
  final AlmacenArchivos? archivos;

  /// Lo que ha cambiado en el último /sinc (se avisa al llegar /fin).
  ResultadoSinc? _pendiente;
  var _recibidos = 0;
  final Random _azar;
  HttpServer? _servidor;
  late String _clave;
  final _resultados = StreamController<ResultadoSinc>.broadcast();
  final _errores = StreamController<String>.broadcast();

  /// Cada vez que otro aparato se sincroniza con este.
  Stream<ResultadoSinc> get resultados => _resultados.stream;

  /// Si algo sale mal con el otro aparato (clave mala, otra versión...).
  Stream<String> get errores => _errores.stream;

  /// Abre el servidor y devuelve lo que hay que poner en el QR.
  Future<ConexionSinc> abrir({bool soloEsteAparato = false, int puerto = 0}) async {
    await cerrar(); // si ya estaba abierto, se empieza de nuevo (con otra clave)
    _clave = List.generate(6, (_) => _azar.nextInt(10)).join();
    final servidor = await HttpServer.bind(soloEsteAparato ? InternetAddress.loopbackIPv4 : InternetAddress.anyIPv4, puerto);
    _servidor = servidor;
    servidor.listen(_atender, onError: (_) {});
    final ips = soloEsteAparato ? ['127.0.0.1'] : await direccionesWifi();
    if (ips.isEmpty) {
      await cerrar();
      throw const ErrorSinc('Este aparato no está conectado a ninguna Wi-Fi.');
    }
    return ConexionSinc(ips: ips, puerto: servidor.port, clave: _clave, nombre: nombre);
  }

  /// El puerto en el que escucha (null si está cerrado).
  int? get puerto => _servidor?.port;

  Future<void> _atender(HttpRequest peticion) async {
    final r = peticion.response;
    try {
      final clave = claveDe(peticion.headers.value);
      if (aceptaClave != null ? !aceptaClave!(clave) : clave != _clave) {
        r.statusCode = HttpStatus.forbidden;
        _errores.add('Otro aparato lo ha intentado con una clave equivocada.');
        return;
      }
      final ruta = peticion.uri.pathSegments;
      // Archivos de Apuntes: /archivo/<id> (GET para darlo, PUT para recibirlo).
      if (ruta.length == 2 && ruta.first == 'archivo' && archivos != null) {
        if (peticion.method == 'GET') {
          final contenido = await archivos!.leer(ruta[1]);
          if (contenido == null) {
            r.statusCode = HttpStatus.notFound;
          } else {
            r
              ..headers.contentType = ContentType.binary
              ..add(contenido);
          }
        } else if (peticion.method == 'PUT') {
          await archivos!.guardar(ruta[1], await peticion.fold<List<int>>([], (a, b) => a..addAll(b)));
          _recibidos++;
        }
        return;
      }
      if (peticion.method == 'POST' && peticion.uri.path == '/fin') {
        final p = _pendiente;
        if (p != null) {
          _resultados.add(ResultadoSinc(filas: p.filas, ajustes: p.ajustes, otro: p.otro, archivos: _recibidos));
        }
        _pendiente = null;
        return;
      }
      if (peticion.method != 'POST' || peticion.uri.path != '/sinc') {
        r.statusCode = HttpStatus.notFound;
        return;
      }
      final bytes = await peticion.fold<List<int>>([], (a, b) => a..addAll(b));
      final json = Sincronizacion._validar(db, jsonDecode(utf8.decode(gzip.decode(bytes))));
      final filas = await Sincronizacion.fusionarTablas(db, json['tablas'] as Map);
      final mios = (await Sincronizacion.paquete(db, prefs))['ajustes']! as Map<String, Object?>;
      final juntos = Sincronizacion.fusionarAjustes(
        local: mios,
        remoto: (json['ajustes'] as Map).cast<String, Object?>(),
        base: Sincronizacion._base(prefs),
      );
      final ajustes = await Sincronizacion.aplicarAjustes(prefs, juntos);
      // La pareja: nueva (si ha mandado una clave para emparejar) o la de siempre, con su dirección de ahora.
      final suId = json['aparatoId'];
      if (suId is String) {
        final conocida = Parejas.leer(prefs).where((x) => x.id == suId).firstOrNull;
        final secreto = json['emparejar'] as String? ?? (aceptaClave != null ? clave : null) ?? conocida?.secreto;
        if (secreto != null) {
          await Parejas.guardar(
            prefs,
            Pareja(
              id: suId,
              secreto: secreto,
              nombre: json['aparato'] as String? ?? conocida?.nombre,
              ip: peticion.connectionInfo?.remoteAddress.address,
              puerto: json['puertoAuto'] as int? ?? conocida?.puerto,
              ultima: DateTime.now(),
            ),
          );
        }
      }
      final respuesta = {
        ...await Sincronizacion.paquete(db, prefs, nombre: nombre),
        'puertoAuto': puertoAutomatico,
        // Los archivos que no están aquí: el otro los sube si los tiene.
        'faltan': await archivos?.faltan() ?? const <String>[],
      };
      r
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.binary
        ..add(gzip.encode(utf8.encode(jsonEncode(respuesta))));
      _pendiente = ResultadoSinc(filas: filas, ajustes: ajustes, otro: json['aparato'] as String?);
      _recibidos = 0;
    } on ErrorSinc catch (e) {
      r
        ..statusCode = HttpStatus.conflict
        ..write(e.motivo);
      _errores.add(e.motivo);
    } on Object catch (e) {
      r
        ..statusCode = HttpStatus.badRequest
        ..write('No se ha podido sincronizar ($e)');
      _errores.add('No se ha podido sincronizar ($e)');
    } finally {
      await r.close();
    }
  }

  Future<void> cerrar() async {
    await _servidor?.close(force: true);
    _servidor = null;
  }

  Future<void> dispose() async {
    await cerrar();
    await _resultados.close();
    await _errores.close();
  }
}

/// Las direcciones de este aparato en la red de casa (192.168..., 10..., 172.16-31...).
Future<List<String>> direccionesWifi() async {
  final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
  // Las de máquinas virtuales (WSL, Hyper-V, VirtualBox...) van al final.
  bool virtual(String nombre) =>
      RegExp(r'vEthernet|VirtualBox|VMware|docker|WSL|Hyper-V|tun|tap', caseSensitive: false).hasMatch(nombre);
  final ordenadas = [...interfaces]..sort((a, b) => (virtual(a.name) ? 1 : 0) - (virtual(b.name) ? 1 : 0));
  return [
    for (final i in ordenadas)
      for (final d in i.addresses)
        if (_esPrivada(d.address)) d.address,
  ];
}

bool _esPrivada(String ip) {
  final p = ip.split('.').map(int.tryParse).toList();
  if (p.length != 4 || p.contains(null)) return false;
  return p[0] == 10 || (p[0] == 192 && p[1] == 168) || (p[0] == 172 && p[1]! >= 16 && p[1]! <= 31);
}

int _numero(Object? v) => switch (v) {
      final int n => n,
      final double n => n.round(),
      final String s => int.tryParse(s) ?? DateTime.tryParse(s)?.millisecondsSinceEpoch ?? 0,
      _ => 0,
    };

Variable<Object> _variable(Object? v) => switch (v) {
      null => const Variable(null),
      final bool b => Variable(b ? 1 : 0),
      final int i => Variable(i),
      final double d => Variable(d),
      final String s => Variable(s),
      final Object o => Variable(jsonEncode(o)),
    };
