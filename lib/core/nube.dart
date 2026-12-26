// La conexión con Supabase del ecosistema (tus apps conectadas: Elysium, Kosmia...). Cada aparato
// entra de forma anónima (sin correo ni contraseña) y guarda su sesión en "grupos.sesion", que no va
// en la copia de seguridad (la mudanza de Android sí la lleva, para no volver a emparejar).
// La clave se sigue llamando así aunque los grupos de estudio se quitaron (26-12-2026): cambiarla
// perdería la sesión y habría que emparejar otra vez.
import 'package:supabase_flutter/supabase_flutter.dart';

/// El servidor (Supabase, plan gratis). La clave «publicable» está hecha para ir dentro de la app:
/// sola no deja hacer nada; lo que cada uno puede ver o cambiar lo deciden las reglas del servidor
/// (supabase/ecosistema.sql). Las claves secretas NUNCA van aquí.
const kUrlNube = 'https://qrovmrhjojparnhbgwdd.supabase.co';
const kClaveNube = 'sb_publishable_XK_8SYiMvRRIospfKUCR-Q_mRwuh4JW';

Future<void>? _iniciando;

/// ¿Se ha abierto ya la conexión en esta ejecución?
bool get nubeIniciada => _iniciando != null;

/// Abre la conexión y la sesión anónima si aún no las hay.
Future<void> prepararNube() async {
  final inicio = _iniciando ??= Supabase.initialize(
    url: kUrlNube,
    publishableKey: kClaveNube,
    authOptions: FlutterAuthClientOptions(
      localStorage: SharedPreferencesLocalStorage(persistSessionKey: 'grupos.sesion'),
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
