// Lucero ahora se llama Glaux también por dentro (25-12-2026). Al arrancar, lo de antes se COPIA
// (nunca se mueve ni se borra) a los sitios nuevos, una sola vez:
//  - la base de datos: lucero.sqlite → glaux.sqlite (con sus -wal y -shm), en la carpeta de
//    Documentos de la app (en Windows y Mac, tu carpeta Documentos);
//  - Windows: %APPDATA%\Noche comfy\Lucero → ...\Glaux (ajustes, apuntes, fotos del perfil). La
//    carpeta sale del ProductName de windows/runner/Runner.rc, que ahora es «Glaux»;
//  - Mac: Application Support/com.nocheconfy.appEstudios → .../com.nocheconfy.glaux (el
//    identificador del paquete cambió; la app de Mac no va en sandbox).
// En Android el cambio de paquete lo hace la mudanza nativa (MudanzaGlaux.kt) antes que esto.
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// El nombre de la base de datos (antes, «lucero»).
const nombreBaseDatos = 'glaux';
const nombreBaseDatosVieja = 'lucero';

/// Copia lucero.sqlite (y sus -wal y -shm) a glaux.sqlite dentro de [carpeta] si la nueva aún no
/// existe y la vieja sí. Devuelve true si ha copiado. Primero va a un archivo temporal y luego se
/// renombra, así que un corte a medias no deja una base nueva rota.
Future<bool> copiarBaseVieja(Directory carpeta) async {
  String ruta(String nombre, [String extra = '']) => '${carpeta.path}${Platform.pathSeparator}$nombre.sqlite$extra';
  final nueva = File(ruta(nombreBaseDatos));
  final vieja = File(ruta(nombreBaseDatosVieja));
  if (await nueva.exists() || !await vieja.exists()) return false;
  // Primero el diario (-wal, -shm) y la base al final: la base nueva solo aparece cuando está todo.
  for (final extra in ['-wal', '-shm']) {
    final f = File(ruta(nombreBaseDatosVieja, extra));
    final destino = File(ruta(nombreBaseDatos, extra));
    if (await destino.exists()) await destino.delete();
    if (await f.exists()) await f.copy(destino.path);
  }
  final temporal = File(ruta(nombreBaseDatos, '.copiando'));
  await vieja.copy(temporal.path);
  await temporal.rename(nueva.path);
  return true;
}

/// Copia (sin mover) todo lo de [vieja] dentro de [nueva] si [nueva] no existe o está vacía.
/// Devuelve true si ha copiado. Lo copia en una carpeta temporal al lado y la renombra al final.
Future<bool> copiarCarpetaVieja(Directory vieja, Directory nueva) async {
  if (!await vieja.exists()) return false;
  if (await nueva.exists() && !await nueva.list().isEmpty) return false;
  final temporal = Directory('${nueva.path}.copiando');
  if (await temporal.exists()) await temporal.delete(recursive: true);
  await _copiarDentro(vieja, temporal);
  if (await nueva.exists()) await nueva.delete();
  await temporal.rename(nueva.path);
  return true;
}

Future<void> _copiarDentro(Directory de, Directory a) async {
  await a.create(recursive: true);
  await for (final e in de.list(followLinks: false)) {
    final nombre = e.uri.pathSegments.lastWhere((s) => s.isNotEmpty);
    final destino = '${a.path}${Platform.pathSeparator}$nombre';
    if (e is Directory) {
      await _copiarDentro(e, Directory(destino));
    } else if (e is File) {
      await e.copy(destino);
    }
  }
}

/// La carpeta vieja que corresponde a la carpeta de datos nueva [soporte] en este sistema:
/// Windows ...\Noche comfy\Glaux → ...\Noche comfy\Lucero; Mac .../com.nocheconfy.glaux →
/// .../com.nocheconfy.appEstudios. Null si no aplica (Android, iPhone o una carpeta que no cuadra).
Directory? carpetaViejaDe(Directory soporte, {required bool windows, required bool mac}) {
  final partes = soporte.path.split(RegExp(r'[\\/]'));
  if (partes.isEmpty) return null;
  final ultima = partes.last;
  final String? anterior = switch ((windows, mac, ultima)) {
    (true, _, 'Glaux') => 'Lucero',
    (_, true, 'com.nocheconfy.glaux') => 'com.nocheconfy.appEstudios',
    _ => null,
  };
  if (anterior == null) return null;
  return Directory('${soporte.parent.path}${Platform.pathSeparator}$anterior');
}

/// Lo de arriba, en el arranque (antes de leer los ajustes y de abrir la base). Si algo falla, la
/// app arranca igual (con lo nuevo, o vacía) y lo viejo sigue intacto en su sitio.
Future<void> mudarDatosDeLucero() async {
  try {
    if (Platform.isWindows || Platform.isMacOS) {
      final soporte = await getApplicationSupportDirectory();
      final vieja = carpetaViejaDe(soporte, windows: Platform.isWindows, mac: Platform.isMacOS);
      if (vieja != null) await copiarCarpetaVieja(vieja, soporte);
    }
    await copiarBaseVieja(await getApplicationDocumentsDirectory());
  } on Object {
    // Sin copia: lo viejo sigue donde estaba (se puede traer con una copia de seguridad).
  }
}
