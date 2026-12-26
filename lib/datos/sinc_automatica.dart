// Sincronización automática por la Wi-Fi: los aparatos EMPAREJADOS (los que ya se
// sincronizaron una vez a mano, ver sincronizacion.dart) se pasan los cambios solos
// mientras los dos tienen Lucero abierto en la misma Wi-Fi.
//
//  - Cada aparato escucha en un puerto fijo (puertoAutomatico) y solo acepta a sus
//    parejas, con la clave secreta que se dieron al emparejarse.
//  - Cada pocos segundos dice "estoy aquí" por la Wi-Fi (un mensaje UDP a todos), así
//    se encuentran aunque haya cambiado su dirección.
//  - Cuando cambia algo aquí, a los pocos segundos se lo manda a la pareja; y cada
//    poco tiempo, por si acaso, se sincronizan aunque no haya cambios.
//
// Nada sale de casa: va de un aparato al otro, como al sincronizar a mano.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'base_datos.dart';
import 'sincronizacion.dart';

/// El puerto de los mensajes de "estoy aquí".
const puertoAnuncios = 47251;
const _claveActiva = 'sinc.auto';
const _prefijoAnuncio = 'LUCERO1';

enum FaseAuto { apagada, buscando, sincronizando, alDia }

/// Cómo va la sincronización automática (para enseñarlo en Ajustes).
@immutable
class EstadoAuto {
  const EstadoAuto(this.fase, {this.ultima, this.con});

  final FaseAuto fase;

  /// La última vez que se sincronizó sola.
  final DateTime? ultima;

  /// Con qué aparato ("el PC").
  final String? con;
}

class SincAutomatica {
  SincAutomatica({
    required this.db,
    required this.prefs,
    required this.nombre,
    this.archivos,
    this.alCambiarAjustes,
    this.anunciar = true,
    this.puerto = puertoAutomatico,
    this.cadaCuanto = const Duration(seconds: 45),
    this.esperaCambios = const Duration(seconds: 3),
    this.soloEsteAparato = false,
  });

  final BaseDatos db;
  final SharedPreferences prefs;

  /// Cómo se llama este aparato para el otro ("el móvil", "el PC"...).
  String nombre;
  final AlmacenArchivos? archivos;

  /// Si han llegado ajustes del otro aparato (colores, horario...): hay que volver a leerlos.
  VoidCallback? alCambiarAjustes;

  /// Decir "estoy aquí" por la Wi-Fi (en los tests no hace falta).
  final bool anunciar;
  final int puerto;
  final Duration cadaCuanto;
  final Duration esperaCambios;

  /// Escuchar solo dentro del propio aparato (para los tests: así no se abre nada hacia la red).
  final bool soloEsteAparato;

  /// El puerto en el que escucha ahora (null si está parada).
  int? get puertoEscucha => _servidor?.puerto;

  final estado = ValueNotifier(const EstadoAuto(FaseAuto.apagada));

  ServidorSinc? _servidor;
  RawDatagramSocket? _udp;
  Timer? _anuncios;
  Timer? _sondeo;
  Timer? _espera;
  final _escuchas = <StreamSubscription<Object?>>[];
  var _empezada = false;
  var _ocupado = false;
  var _otraVez = false;

  /// Hasta cuándo no cuentan los cambios de la base de datos (los que trae la propia sincronización).
  var _ignorarHasta = DateTime(2000);

  static const _red = MethodChannel('glaux/red');

  /// ¿Está activada? (Sí por defecto en cuanto hay una pareja.)
  bool get activada => prefs.getBool(_claveActiva) ?? true;

  Future<void> activar(bool si) async {
    await prefs.setBool(_claveActiva, si);
    if (si) {
      await empezar();
    } else {
      await parar();
    }
  }

  List<Pareja> get parejas => Parejas.leer(prefs);

  /// Empieza si hay alguna pareja (si no, no abre nada).
  Future<void> empezar() async {
    if (_empezada || !activada || parejas.isEmpty) return;
    _empezada = true;
    final servidor = ServidorSinc(
      db,
      prefs,
      nombre: nombre,
      archivos: archivos,
      aceptaClave: (clave) {
        final valida = clave != null && parejas.any((p) => p.secreto == clave);
        // Lo que va a llegar no son cambios de aquí: no hay que devolverlos.
        if (valida) _ignorar(const Duration(seconds: 8));
        return valida;
      },
    );
    try {
      await servidor.abrir(puerto: puerto, soloEsteAparato: soloEsteAparato);
    } on Object {
      // El puerto de siempre está ocupado: otro cualquiera (se dice en los anuncios).
      try {
        await servidor.abrir(soloEsteAparato: soloEsteAparato);
      } on Object {
        await servidor.dispose();
        _empezada = false;
        return;
      }
    }
    _servidor = servidor;
    _escuchas.add(servidor.resultados.listen((r) {
      _ignorar(const Duration(seconds: 4));
      _alDia(r.otro);
      if (r.ajustes > 0) alCambiarAjustes?.call();
    }));
    if (anunciar) await _abrirAnuncios();
    // Cuando cambia algo aquí (hecho por la persona, no por la sincronización), se manda.
    _escuchas.add(db.tableUpdates().listen((_) {
      if (DateTime.now().isBefore(_ignorarHasta)) return;
      _espera?.cancel();
      _espera = Timer(esperaCambios, sincronizarAhora);
    }));
    _sondeo = Timer.periodic(cadaCuanto, (_) => sincronizarAhora());
    estado.value = const EstadoAuto(FaseAuto.buscando);
    unawaited(sincronizarAhora());
  }

  void _ignorar(Duration cuanto) {
    final hasta = DateTime.now().add(cuanto);
    if (hasta.isAfter(_ignorarHasta)) _ignorarHasta = hasta;
  }

  void _alDia(String? con) => estado.value = EstadoAuto(FaseAuto.alDia, ultima: DateTime.now(), con: con);

  /// Se sincroniza ya con las parejas que se sepa dónde están.
  Future<void> sincronizarAhora() async {
    if (!_empezada) return;
    if (_ocupado) {
      _otraVez = true;
      return;
    }
    _ocupado = true;
    try {
      var alguna = false;
      for (final p in parejas) {
        final ip = p.ip;
        if (ip == null) continue;
        if (estado.value.fase != FaseAuto.alDia) estado.value = EstadoAuto(FaseAuto.sincronizando, con: p.nombre);
        try {
          _ignorar(const Duration(seconds: 30));
          final r = await Sincronizacion.conectar(
            ConexionSinc(ips: [ip], puerto: p.puerto ?? puertoAutomatico, clave: p.secreto, nombre: p.nombre),
            db,
            prefs,
            nombre: nombre,
            archivos: archivos,
            espera: const Duration(seconds: 10),
          );
          alguna = true;
          _alDia(r.otro ?? p.nombre);
          if (r.ajustes > 0) alCambiarAjustes?.call();
        } on Object {
          // No está (o no tiene Lucero abierto): ya llegará su "estoy aquí".
        } finally {
          _ignorarHasta = DateTime.now().add(const Duration(seconds: 2));
        }
      }
      if (!alguna && estado.value.fase != FaseAuto.alDia) estado.value = const EstadoAuto(FaseAuto.buscando);
    } finally {
      _ocupado = false;
      if (_otraVez && _empezada) {
        _otraVez = false;
        _espera?.cancel();
        _espera = Timer(esperaCambios, sincronizarAhora);
      }
    }
  }

  // ---------------- "Estoy aquí" por la Wi-Fi ----------------

  Future<void> _abrirAnuncios() async {
    try {
      // En Android, sin este permiso la Wi-Fi tira los mensajes a todos para ahorrar batería.
      if (Platform.isAndroid) await _red.invokeMethod<void>('bloquearMulticast');
    } on Object {
      // Sin él a veces no llegan: se sigue con la última dirección conocida.
    }
    try {
      final udp = await RawDatagramSocket.bind(InternetAddress.anyIPv4, puertoAnuncios, reuseAddress: true);
      udp.broadcastEnabled = true;
      _udp = udp;
      _escuchas.add(udp.listen((evento) {
        if (evento != RawSocketEvent.read) return;
        final d = udp.receive();
        if (d != null) _anuncioRecibido(utf8.decode(d.data, allowMalformed: true), d.address.address);
      }));
      void decir() {
        final p = _servidor?.puerto;
        if (p == null) return;
        try {
          udp.send(utf8.encode('$_prefijoAnuncio|${Parejas.miId(prefs)}|$p'), InternetAddress('255.255.255.255'), puertoAnuncios);
        } on Object {
          // Sin red en este momento.
        }
      }

      decir();
      _anuncios = Timer.periodic(const Duration(seconds: 10), (_) => decir());
    } on Object {
      // No se puede escuchar (otro programa usa el puerto...): solo la última dirección conocida.
    }
  }

  void _anuncioRecibido(String texto, String ip) {
    final partes = texto.split('|');
    if (partes.length != 3 || partes[0] != _prefijoAnuncio || partes[1] == Parejas.miId(prefs)) return;
    final pareja = parejas.where((p) => p.id == partes[1]).firstOrNull;
    final suPuerto = int.tryParse(partes[2]);
    if (pareja == null || suPuerto == null) return;
    if (pareja.ip == ip && pareja.puerto == suPuerto && estado.value.fase == FaseAuto.alDia) return;
    // Está aquí (quizá con otra dirección): se apunta y se sincroniza ya.
    unawaited(Parejas.guardar(prefs, pareja.con(ip: ip, puerto: suPuerto)).then((_) => sincronizarAhora()));
  }

  Future<void> parar() async {
    _empezada = false;
    _espera?.cancel();
    _sondeo?.cancel();
    _anuncios?.cancel();
    for (final e in _escuchas) {
      await e.cancel();
    }
    _escuchas.clear();
    _udp?.close();
    _udp = null;
    await _servidor?.dispose();
    _servidor = null;
    try {
      if (Platform.isAndroid && anunciar) await _red.invokeMethod<void>('soltarMulticast');
    } on Object {
      // Nada que soltar.
    }
    estado.value = const EstadoAuto(FaseAuto.apagada);
  }

  /// Deja de sincronizarse con un aparato.
  Future<void> olvidar(String id) async {
    await Parejas.olvidar(prefs, id);
    if (parejas.isEmpty) await parar();
  }
}
