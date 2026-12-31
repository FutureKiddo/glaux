// La conexión con Supabase del ecosistema (tus apps conectadas: Elysium, Ethia...). Cada aparato
// entra de forma anónima (sin correo ni contraseña) y guarda su sesión en las preferencias, que no
// van en la copia de seguridad (la mudanza de Android sí la lleva, para no volver a emparejar).
//
// El servidor puede ser el de dentro de la app o el de tu casa, que pasa Elysium Móvil con el código
// (sale del QR del PC: cada uno puede tener su propio Supabase). Cada servidor guarda su sesión
// aparte, porque una sesión de un servidor no vale en otro.
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// El servidor de dentro (Supabase, plan gratis). La clave «publicable» está hecha para ir dentro de
/// la app: sola no deja hacer nada; lo que cada uno puede ver o cambiar lo deciden las reglas del
/// servidor (supabase/ecosistema.sql). Las claves secretas NUNCA van aquí.
const kUrlNube = 'https://qrovmrhjojparnhbgwdd.supabase.co';
const kClaveNube = 'sb_publishable_XK_8SYiMvRRIospfKUCR-Q_mRwuh4JW';

/// Un servidor de Supabase: la dirección del proyecto y su clave pública.
@immutable
class ServidorNube {
  const ServidorNube(this.url, this.clave);

  /// `https://<proyecto>.supabase.co`, sin barra al final.
  final String url;
  final String clave;

  bool get deDentro => url == kUrlNube;

  /// Dónde se guarda la sesión anónima. La del servidor de dentro sigue en "grupos.sesion", como
  /// siempre (aunque los grupos de estudio se quitaron el 26-12-2026: cambiarla obligaría a
  /// emparejar otra vez). Los demás, cada uno la suya.
  String get claveSesion => deDentro ? 'grupos.sesion' : 'eco.sesion.${Uri.parse(url).host}';

  @override
  bool operator ==(Object other) => other is ServidorNube && other.url == url && other.clave == clave;

  @override
  int get hashCode => Object.hash(url, clave);

  @override
  String toString() => url;
}

const servidorDeDentro = ServidorNube(kUrlNube, kClaveNube);

Future<void>? _iniciando;
ServidorNube? _abierto;

/// ¿Se ha abierto ya la conexión en esta ejecución?
bool get nubeIniciada => _iniciando != null;

/// Abre la conexión con [servidor] y la sesión anónima si aún no las hay. Si estaba abierta con otro
/// servidor, cierra aquella y abre esta (con su propia sesión).
Future<void> prepararNube([ServidorNube servidor = servidorDeDentro]) async {
  final antes = _iniciando;
  if (antes != null && _abierto != servidor) {
    _iniciando = null;
    try {
      await antes;
      await Supabase.instance.dispose();
    } on Object catch (e) {
      debugPrint('Nube: no se ha podido cerrar el servidor de antes: $e');
    }
  }
  _abierto = servidor;
  final inicio = _iniciando ??= Supabase.initialize(
    url: servidor.url,
    publishableKey: servidor.clave,
    authOptions: FlutterAuthClientOptions(
      localStorage: SharedPreferencesLocalStorage(persistSessionKey: servidor.claveSesion),
      detectSessionInUri: false,
    ),
  ).then((_) {});
  try {
    await inicio;
  } on Object {
    // Que el siguiente intento vuelva a probar desde el principio.
    if (identical(_iniciando, inicio)) _iniciando = null;
    rethrow;
  }
  final auth = Supabase.instance.client.auth;
  if (auth.currentSession == null) await auth.signInAnonymously();
}
