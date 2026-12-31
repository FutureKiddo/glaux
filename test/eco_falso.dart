// Un servidor del ecosistema de mentira, en memoria, para probar sin internet.
// Imita lo que hace supabase/ecosistema.sql para una sola casa.
import 'dart:async';

import 'package:app_estudios/features/ecosistema/casa_elysium.dart';
import 'package:app_estudios/features/ecosistema/modelos.dart';
import 'package:app_estudios/features/ecosistema/servicio_eco.dart';

class ServicioEcoMemoria implements ServicioEco {
  ServicioEcoMemoria({DateTime Function()? reloj}) : _reloj = reloj ?? DateTime.now;

  final DateTime Function() _reloj;

  /// Como si no hubiera internet: todo falla.
  bool sinRed = false;

  /// ¿Está este aparato en la casa? ¿Es el Lucero principal?
  bool enCasa = false;
  bool principal = false;

  /// Otros aparatos de la casa (además de este).
  final otros = <AparatoEco>[];
  String nombre = '';

  final eventos = <EventoEco>[];
  final hechos = <int, String>{};
  final publicados = <String, Map<String, Object?>>{};
  var publicaciones = 0;
  var preparados = 0;
  String? codigoValido;
  final _avisos = StreamController<void>.broadcast();
  var _siguiente = 1;

  void _red() {
    if (sinRed) throw const ErrorEco('Sin conexión a internet.');
  }

  /// Con qué tipo está apuntado este aparato (los de antes del cambio de nombre, 'lucero').
  String tipo = 'glaux';
  var cambiosDeTipo = 0;

  /// Otro aparato manda un evento (como eco_enviar).
  int mandar(String tipo, Map<String, Object?> datos, {String para = 'glaux', String aparato = 'PC de casa', DateTime? en}) {
    final id = _siguiente++;
    eventos.add(EventoEco(
      id: id,
      tipo: tipo,
      datos: datos,
      creadoEn: en ?? _reloj(),
      origen: 'elysium',
      aparato: aparato,
      para: para,
    ));
    _avisos.add(null);
    return id;
  }

  @override
  Future<void> preparar() async {
    _red();
    preparados++;
  }

  @override
  Future<EstadoEco> hola({String? nombre}) async {
    _red();
    if (!enCasa) return EstadoEco.desconectado;
    if (nombre != null) this.nombre = nombre;
    return EstadoEco(conectado: true, casa: 'casa-1', yo: 'yo', tipo: tipo, soyPrincipal: principal);
  }

  @override
  Future<void> cambiarTipo(String nuevo) async {
    _red();
    if (!enCasa) throw const ErrorEco('Este aparato no está conectado');
    if (!(tipo == 'lucero' && nuevo == 'glaux') && tipo != nuevo) throw ErrorEco('Un aparato de tipo $tipo no puede pasar a $nuevo');
    tipo = nuevo;
    cambiosDeTipo++;
  }

  @override
  Future<void> crearCasa(String nombre) async {
    _red();
    enCasa = true;
    principal = true;
    this.nombre = nombre;
  }

  @override
  Future<CodigoEco> nuevoCodigo() async {
    _red();
    if (!enCasa) throw const ErrorEco('Este aparato no está conectado');
    codigoValido = 'ABCD2345';
    return CodigoEco(codigoValido!, _reloj().add(const Duration(minutes: 10)));
  }

  @override
  Future<void> unirse(String codigo, String nombre) async {
    _red();
    final limpio = codigo.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');
    if (limpio != codigoValido) throw const ErrorEco('Ese código no vale o ha caducado. Pide uno nuevo.');
    codigoValido = null;
    enCasa = true;
    this.nombre = nombre;
  }

  @override
  Future<List<AparatoEco>> aparatos() async {
    _red();
    return [AparatoEco(usuario: 'yo', tipo: tipo, nombre: nombre, vistoEn: _reloj()), ...otros];
  }

  @override
  Future<void> quitar(String usuario) async {
    _red();
    if (usuario == 'yo') {
      enCasa = false;
      principal = false;
    } else {
      otros.removeWhere((a) => a.usuario == usuario);
    }
  }

  @override
  Future<void> hacerPrincipal() async {
    _red();
    principal = true;
  }

  @override
  Future<int> ultimoEvento() async {
    _red();
    return eventos.isEmpty ? 0 : eventos.last.id;
  }

  @override
  Future<List<EventoEco>> eventosDesde(int id) async {
    _red();
    return [
      for (final e in eventos)
        if (e.id > id && (e.para == 'glaux' || e.para == 'todos'))
          EventoEco(
            id: e.id,
            tipo: e.tipo,
            datos: e.datos,
            creadoEn: e.creadoEn,
            origen: e.origen,
            aparato: e.aparato,
            para: e.para,
            hechoEn: hechos.containsKey(e.id) ? _reloj() : null,
          ),
    ].take(100).toList();
  }

  @override
  Future<void> hecho(int id, String resultado) async {
    _red();
    hechos.putIfAbsent(id, () => resultado);
  }

  @override
  Future<void> publicar(String clave, Map<String, Object?> datos) async {
    _red();
    if (!principal) throw const ErrorEco('Solo el Lucero principal publica el resumen');
    publicados[clave] = datos;
    publicaciones++;
  }

  @override
  Stream<void> avisos(String casa) => _avisos.stream;
}

/// Un Elysium Móvil de mentira (contrato CASA v1): contesta lo que diga [respuesta].
class ElysiumFalso implements EnlaceElysium {
  ElysiumFalso({this.instalado = true, this.respuesta});

  bool instalado;
  RespuestaCasa? respuesta;

  /// Una respuesta que llegó tarde (pasados los 15 s) y espera a que Glaux la recoja.
  RespuestaCasa? tarde;

  /// Si está, pedirCodigo no contesta hasta que se complete (Elysium Móvil tarda).
  Completer<void>? retener;

  /// Ha llegado un CASA_LISTA (se gasta al mirarlo, como en Casa.kt).
  bool avisado = false;
  var pedidos = 0;
  var enlazados = 0;
  final _avisos = StreamController<void>.broadcast();

  /// Elysium Móvil acaba de entrar en una casa.
  void avisar() {
    avisado = true;
    _avisos.add(null);
  }

  @override
  Future<bool> listo() async => instalado;

  @override
  Future<RespuestaCasa?> pedirCodigo() async {
    if (!instalado) return null;
    pedidos++;
    final r = respuesta;
    if (retener != null) await retener!.future;
    return r;
  }

  @override
  Future<RespuestaCasa?> guardada() async {
    final t = tarde;
    tarde = null;
    return t;
  }

  @override
  Future<bool> aviso() async {
    final a = avisado;
    avisado = false;
    return a;
  }

  @override
  Stream<void> get avisos => _avisos.stream;

  @override
  Future<String> abrirEnlazar() async {
    if (!instalado) return 'falta';
    enlazados++;
    return 'enlazar';
  }
}
