// Entrar en la casa del ecosistema con Elysium Móvil, sin escribir el código de 8 letras (contrato
// CASA v1, casa-contrato.md en la carpeta de coordinación). Solo en Android: la parte nativa, con
// las comprobaciones de firma y de quién contesta, es android/.../Casa.kt (canal "glaux/casa").
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/plataforma.dart';

/// El servidor falso de las pruebas en el AVD (coordinacion/supabase-falso), solo en una APK compilada
/// con `--dart-define=ECO_PRUEBA=http://10.0.2.2:<puerto>`. En la de verdad va vacío y solo valen los
/// `https://<proyecto>.supabase.co`. Kotlin lo recibe del mismo --dart-define (BuildConfig.ECO_PRUEBA).
const kEcoPrueba = String.fromEnvironment('ECO_PRUEBA');

/// Lo que contesta Elysium Móvil al pedirle un código.
enum EstadoCasa {
  /// Va el código (vale 10 minutos y una sola vez).
  ok,

  /// Elysium Móvil todavía no está en ninguna casa: se puede ofrecer «Enlaza tu PC».
  sinCasa,

  /// Elysium Móvil no ha podido hablar con el servidor.
  sinRed,

  /// Se ha pedido demasiadas veces: probar dentro de [RespuestaCasa.reintentar].
  espera,

  /// No: la respuesta no cuadra o Elysium Móvil no reconoce a Glaux.
  no,
}

class RespuestaCasa {
  const RespuestaCasa(this.estado, {this.codigo, this.casa, this.caduca, this.srv, this.k, this.reintentar});

  /// Como la da Casa.kt (ya comprobada allí; aquí se vuelve a mirar lo importante).
  factory RespuestaCasa.deMapa(Map<Object?, Object?> m) {
    final estado = switch (m['estado']) {
      'ok' => EstadoCasa.ok,
      'sin_casa' => EstadoCasa.sinCasa,
      'sin_red' => EstadoCasa.sinRed,
      'espera' => EstadoCasa.espera,
      _ => EstadoCasa.no,
    };
    final codigo = m['codigo'] is String ? m['codigo'] as String : null;
    final casa = m['casa'] is String ? m['casa'] as String : null;
    final srvTexto = m['srv'] is String ? m['srv'] as String : null;
    final srv = servidorValido(srvTexto);
    final k = m['k'] is String && (m['k'] as String).isNotEmpty ? m['k'] as String : null;
    final caduca = m['caduca'] is int && (m['caduca'] as int) > 0
        ? DateTime.fromMillisecondsSinceEpoch(m['caduca'] as int)
        : null;
    final reintentar = m['reintentar'] is int ? Duration(milliseconds: m['reintentar'] as int) : null;
    // srv y k van juntos o ninguno (casa-contrato.md §2).
    if (estado == EstadoCasa.ok &&
        (codigo == null || casa == null || (srvTexto != null && (srv == null || k == null)) || (srvTexto == null && k != null))) {
      return const RespuestaCasa(EstadoCasa.no);
    }
    return RespuestaCasa(
      estado,
      codigo: estado == EstadoCasa.ok ? codigo : null,
      casa: estado == EstadoCasa.ok ? casa : null,
      caduca: estado == EstadoCasa.ok ? caduca : null,
      srv: estado == EstadoCasa.ok ? srv : null,
      k: estado == EstadoCasa.ok && srv != null ? k : null,
      reintentar: estado == EstadoCasa.espera ? reintentar : null,
    );
  }

  final EstadoCasa estado;
  final String? codigo;

  /// El id de la casa de Elysium Móvil (no es secreto).
  final String? casa;
  final DateTime? caduca;

  /// El servidor de la casa y su clave pública, o null para usar el de dentro.
  final String? srv;
  final String? k;
  final Duration? reintentar;
}

/// `https://<proyecto>.supabase.co`, sin barra al final, si [srv] es un servidor que se acepta:
/// solo https y un host que acabe en .supabase.co, sin usuario, puerto, ruta, consulta ni ancla.
/// Si no, null. (La misma regla que CasaReglas.servidor en Kotlin.) En una APK de pruebas vale
/// también [prueba] ([kEcoPrueba]), tal cual.
String? servidorValido(String? srv, {String prueba = kEcoPrueba}) {
  if (srv == null || srv.trim().isEmpty) return null;
  if (prueba.isNotEmpty && srv.trim() == prueba) return prueba;
  final Uri u;
  try {
    u = Uri.parse(srv.trim());
  } on FormatException {
    return null;
  }
  if (u.scheme != 'https' || u.userInfo.isNotEmpty || u.hasQuery || u.hasFragment) return null;
  if (u.hasPort && u.port != 443) return null;
  if (!(u.path.isEmpty || u.path == '/')) return null;
  final host = u.host.toLowerCase();
  const dominio = '.supabase.co';
  if (!RegExp(r'^[a-z0-9-]+(\.[a-z0-9-]+)*$').hasMatch(host)) return null;
  if (!host.endsWith(dominio) || host.length <= dominio.length) return null;
  return 'https://$host';
}

/// Lo que Glaux le puede pedir a Elysium Móvil.
abstract class EnlaceElysium {
  /// ¿Está Elysium Móvil instalado, con su firma de publicación? Se mira cada vez.
  Future<bool> listo();

  /// Le pide un código para entrar en su casa. null si Elysium Móvil no está o no contesta a tiempo.
  Future<RespuestaCasa?> pedirCodigo();

  /// Una respuesta «ok» que llegó cuando Glaux ya no la esperaba (Elysium Móvil tardó más de 15 s),
  /// si el código aún vale. Se gasta al mirarla.
  Future<RespuestaCasa?> guardada();

  /// ¿Ha avisado Elysium Móvil de que acaba de entrar en una casa? Se gasta al mirarlo.
  Future<bool> aviso();

  /// Los avisos que llegan con Glaux abierta: Elysium Móvil ha entrado en una casa (CASA_LISTA), o
  /// ha llegado tarde una respuesta (se recoge con [guardada]).
  Stream<void> get avisos;

  /// Abre «Enlaza tu PC» en Elysium Móvil: 'enlazar'; uno sin esa pantalla se abre sin más:
  /// 'abrir'; 'falta' si no está.
  Future<String> abrirEnlazar();
}

/// Fuera de Android (o en las pruebas): no hay Elysium Móvil.
class SinElysium implements EnlaceElysium {
  const SinElysium();

  @override
  Future<bool> listo() async => false;

  @override
  Future<RespuestaCasa?> pedirCodigo() async => null;

  @override
  Future<RespuestaCasa?> guardada() async => null;

  @override
  Future<bool> aviso() async => false;

  @override
  Stream<void> get avisos => const Stream.empty();

  @override
  Future<String> abrirEnlazar() async => 'falta';
}

/// Con Elysium Móvil, por el canal "glaux/casa" (Casa.kt).
class EnlaceElysiumAndroid implements EnlaceElysium {
  EnlaceElysiumAndroid({
    MethodChannel? canal,
    this.espera = const Duration(seconds: 15),
    this.cadaCuanto = const Duration(milliseconds: 500),
  }) : _canal = canal ?? const MethodChannel('glaux/casa') {
    _canal.setMethodCallHandler((llamada) async {
      switch (llamada.method) {
        case 'lista':
          _avisos.add(null);
        case 'llegada':
          // Si se está esperando, ya la recoge pedirCodigo; si no, que se recoja con «guardada».
          if (!_esperando) _avisos.add(null);
      }
    });
  }

  final MethodChannel _canal;

  /// Cuánto se espera la respuesta de Elysium Móvil, y cada cuánto se mira si ha llegado.
  final Duration espera;
  final Duration cadaCuanto;

  final _avisos = StreamController<void>.broadcast();
  var _esperando = false;

  @override
  Future<bool> listo() async {
    try {
      return await _canal.invokeMethod<bool>('listo') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Future<RespuestaCasa?> pedirCodigo() async {
    final String? id;
    try {
      id = await _canal.invokeMethod<String>('pedir');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
    if (id == null) return null;
    // La respuesta llega a ReceptorCasa (aunque Glaux no esté escuchando) y se recoge aquí.
    final veces = espera.inMilliseconds ~/ cadaCuanto.inMilliseconds;
    _esperando = true;
    try {
      for (var i = 0; i < veces; i++) {
        await Future<void>.delayed(cadaCuanto);
        try {
          final m = await _canal.invokeMethod<Map<Object?, Object?>>('respuesta', {'id': id});
          if (m != null) return RespuestaCasa.deMapa(m);
        } on PlatformException {
          return null;
        }
      }
      return null;
    } finally {
      _esperando = false;
    }
  }

  @override
  Future<RespuestaCasa?> guardada() async {
    try {
      final m = await _canal.invokeMethod<Map<Object?, Object?>>('guardada');
      if (m == null) return null;
      final r = RespuestaCasa.deMapa(m);
      return r.estado == EstadoCasa.ok ? r : null;
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<bool> aviso() async {
    try {
      return await _canal.invokeMethod<bool>('aviso') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  @override
  Stream<void> get avisos => _avisos.stream;

  @override
  Future<String> abrirEnlazar() async {
    try {
      return await _canal.invokeMethod<String>('enlazar') ?? 'falta';
    } on PlatformException {
      return 'falta';
    } on MissingPluginException {
      return 'falta';
    }
  }
}

final enlaceElysiumProvider = Provider<EnlaceElysium>(
  (ref) => Platform.isAndroid && !Platform.environment.containsKey('FLUTTER_TEST')
      ? EnlaceElysiumAndroid()
      : const SinElysium(),
);

/// En Android la casa se enlaza con Elysium Móvil: sin «Empezar aquí», con «Tengo un código» siempre a
/// mano por si Elysium Móvil no contesta, y sin Elysium Móvil no sale nada de la casa. En el PC, el Mac
/// y el iPhone, como siempre.
final casaPorElysiumProvider = Provider<bool>((ref) => esAndroid);

/// ¿Está Elysium Móvil, con su firma? Se vuelve a mirar al volver a la app (navegacion.dart).
final elysiumListoProvider = FutureProvider<bool>((ref) => ref.watch(enlaceElysiumProvider).listo());
