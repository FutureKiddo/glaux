// Compartir texto con otras apps, en los dos sentidos:
//  - Recibir: "Compartir → Lucero" desde WhatsApp abre "Pegar recordatorios".
//  - Enviar: el resumen de la semana se manda al grupo de clase.
// La parte nativa está en android/.../MainActivity.kt y CompartirActivity.kt.
import '../config/app_info.dart';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'plataforma.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

class ServicioCompartir {
  static const _canal = MethodChannel('glaux/compartir');

  /// Lleva los hábitos ([json] en el formato glaux.habitos) a Ethia o, si no está, a la Kosmia de antes
  /// (la misma app con su nombre viejo). Devuelve 'traer' (los recibe), 'abrir' (es una Kosmia de antes
  /// de eso: hay que pasárselos por el portapapeles) o 'falta' (no está ninguna).
  Future<String> llevarAEthia(String json) async {
    try {
      return await _canal.invokeMethod<String>('llevarAEthia', {'json': json}) ?? 'falta';
    } on Object {
      return 'falta';
    }
  }

  /// Abre Ethia, o la Kosmia de antes (false si no está ninguna).
  Future<bool> abrirEthia() async {
    try {
      return await _canal.invokeMethod<bool>('abrirEthia') ?? false;
    } on Object {
      return false;
    }
  }

  /// El texto con el que se abrió la app (si se abrió desde "Compartir").
  Future<String?> textoInicial() async {
    try {
      return await _canal.invokeMethod<String>('textoInicial');
    } on Object {
      return null; // En los tests o si la parte nativa no está.
    }
  }

  /// Archivos con los que se abrió la app (por "Compartir" o "Abrir con").
  Future<List<String>> archivosIniciales() async {
    try {
      return [...?(await _canal.invokeMethod<List<Object?>>('archivosIniciales'))?.whereType<String>()];
    } on Object {
      return const [];
    }
  }

  /// Texto o archivos compartidos mientras la app ya estaba abierta.
  void alRecibir(void Function(String texto) alLlegar, {void Function(List<String> rutas)? alLlegarArchivos}) {
    _canal.setMethodCallHandler((llamada) async {
      if (llamada.method == 'compartido' && llamada.arguments is String) alLlegar(llamada.arguments as String);
      if (llamada.method == 'archivos' && llamada.arguments is List) {
        alLlegarArchivos?.call([...(llamada.arguments as List).whereType<String>()]);
      }
    });
  }

  /// Comparte una imagen PNG (boletín, horario...) con otra app.
  Future<bool> compartirImagen(Uint8List png, {required String nombre, String titulo = 'Compartir'}) async {
    try {
      return await _canal.invokeMethod<bool>('compartirImagen', {'bytes': png, 'nombre': nombre, 'titulo': titulo}) ?? false;
    } on Object {
      return false;
    }
  }

  /// Guarda una imagen PNG en la galería (Imágenes/Lucero).
  Future<bool> guardarImagen(Uint8List png, {required String nombre}) async {
    try {
      return await _canal.invokeMethod<bool>('guardarImagen', {'bytes': png, 'nombre': nombre}) ?? false;
    } on Object {
      return false;
    }
  }

  /// ¿Se pueden guardar copias en Descargas? (Android 10 o más nuevo; en los tests, no).
  Future<bool> copiaDisponible() async {
    try {
      return await _canal.invokeMethod<bool>('copiaDisponible') ?? false;
    } on Object {
      return false;
    }
  }

  /// Guarda una copia de seguridad en Descargas/Glaux y deja solo las [guardar]
  /// copias automáticas más nuevas.
  Future<bool> guardarCopia(String texto, {required String nombre, int guardar = 4}) async {
    try {
      return await _canal.invokeMethod<bool>('guardarCopia', {'texto': texto, 'nombre': nombre, 'guardar': guardar}) ??
          false;
    } on Object {
      return false;
    }
  }

  /// Manda un archivo guardado en el aparato a otra app, con el nombre [nombre].
  Future<bool> compartirArchivo(String ruta, {required String nombre, required String mime, String titulo = 'Compartir'}) async {
    try {
      return await _canal.invokeMethod<bool>(
            'compartirArchivo',
            {'ruta': ruta, 'nombre': nombre, 'mime': mime, 'titulo': titulo},
          ) ??
          false;
    } on Object {
      return false;
    }
  }

  /// Abre el menú de Android para mandar [texto] a otra app (WhatsApp...).
  Future<bool> compartirTexto(String texto, {String titulo = 'Compartir'}) async {
    try {
      await _canal.invokeMethod<void>('compartirTexto', {'texto': texto, 'titulo': titulo});
      return true;
    } on Object {
      return false;
    }
  }
}

/// En el PC: compartir = copiar al portapapeles, y las imágenes y copias van a
/// las carpetas Imágenes\Lucero y Descargas\Lucero.
class ServicioCompartirEscritorio extends ServicioCompartir {
  Directory _carpeta(String nombre) =>
      Directory('${carpetaPersonal()}${Platform.pathSeparator}$nombre${Platform.pathSeparator}Glaux')
        ..createSync(recursive: true);

  @override
  Future<String?> textoInicial() async => null;

  @override
  Future<bool> guardarImagen(Uint8List png, {required String nombre}) async {
    try {
      await File('${_carpeta('Pictures').path}${Platform.pathSeparator}$nombre').writeAsBytes(png);
      return true;
    } on Object {
      return false;
    }
  }

  /// La guarda y abre la carpeta con la imagen marcada, para arrastrarla a donde quieras.
  @override
  Future<bool> compartirImagen(Uint8List png, {required String nombre, String titulo = 'Compartir'}) async {
    if (!await guardarImagen(png, nombre: nombre)) return false;
    final ruta = '${_carpeta('Pictures').path}${Platform.pathSeparator}$nombre';
    if (Platform.isWindows) {
      await Process.run('explorer.exe', ['/select,', ruta]);
    } else if (Platform.isMacOS) {
      await Process.run('open', ['-R', ruta]);
    }
    return true;
  }

  @override
  Future<bool> copiaDisponible() async => true;

  @override
  Future<bool> guardarCopia(String texto, {required String nombre, int guardar = 4}) async {
    try {
      final carpeta = _carpeta('Downloads');
      await File('${carpeta.path}${Platform.pathSeparator}$nombre').writeAsString(texto);
      final viejas = carpeta
          .listSync()
          .whereType<File>()
          .where((f) => esCopiaAutomatica(f.uri.pathSegments.last))
          .toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      for (final f in viejas.skip(guardar)) {
        f.deleteSync();
      }
      return true;
    } on Object {
      return false;
    }
  }

  /// Lo copia a Descargas\Lucero y abre la carpeta con el archivo marcado.
  @override
  Future<bool> compartirArchivo(String ruta, {required String nombre, required String mime, String titulo = 'Compartir'}) async {
    try {
      final destino = '${_carpeta('Downloads').path}${Platform.pathSeparator}$nombre';
      await File(ruta).copy(destino);
      if (Platform.isWindows) {
        await Process.run('explorer.exe', ['/select,', destino]);
      } else if (Platform.isMacOS) {
        await Process.run('open', ['-R', destino]);
      }
      return true;
    } on Object {
      return false;
    }
  }

  /// Lo copia al portapapeles (para pegarlo en WhatsApp Web, por ejemplo).
  @override
  Future<bool> compartirTexto(String texto, {String titulo = 'Compartir'}) async {
    await Clipboard.setData(ClipboardData(text: texto));
    return true;
  }
}

/// En iPhone/iPad: el menú de compartir de iOS (que también tiene "Guardar imagen"),
/// y las copias automáticas en Archivos › En mi iPhone › Lucero.
class ServicioCompartirIOS extends ServicioCompartir {
  /// En iPad el menú sale como globo y necesita un sitio al que apuntar.
  static const _origen = Rect.fromLTWH(40, 80, 1, 1);

  @override
  Future<String?> textoInicial() async => null;

  @override
  Future<bool> compartirTexto(String texto, {String titulo = 'Compartir'}) async {
    try {
      await SharePlus.instance.share(ShareParams(text: texto, subject: titulo, sharePositionOrigin: _origen));
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> compartirImagen(Uint8List png, {required String nombre, String titulo = 'Compartir'}) async {
    try {
      final archivo = File('${(await getTemporaryDirectory()).path}/$nombre');
      await archivo.writeAsBytes(png);
      await SharePlus.instance.share(ShareParams(files: [XFile(archivo.path)], subject: titulo, sharePositionOrigin: _origen));
      return true;
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> compartirArchivo(String ruta, {required String nombre, required String mime, String titulo = 'Compartir'}) async {
    try {
      await SharePlus.instance.share(ShareParams(
        files: [XFile(ruta, name: nombre, mimeType: mime)],
        fileNameOverrides: [nombre],
        subject: titulo,
        sharePositionOrigin: _origen,
      ));
      return true;
    } on Object {
      return false;
    }
  }

  /// En el menú de compartir está "Guardar imagen" (va a Fotos).
  @override
  Future<bool> guardarImagen(Uint8List png, {required String nombre}) =>
      compartirImagen(png, nombre: nombre, titulo: 'Guardar la imagen');

  @override
  Future<bool> copiaDisponible() async => true;

  @override
  Future<bool> guardarCopia(String texto, {required String nombre, int guardar = 4}) async {
    try {
      final carpeta = await getApplicationDocumentsDirectory();
      await File('${carpeta.path}/$nombre').writeAsString(texto);
      final viejas = carpeta
          .listSync()
          .whereType<File>()
          .where((f) => esCopiaAutomatica(f.uri.pathSegments.last))
          .toList()
        ..sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      for (final f in viejas.skip(guardar)) {
        f.deleteSync();
      }
      return true;
    } on Object {
      return false;
    }
  }
}

final compartirProvider = Provider<ServicioCompartir>(
  (ref) => esIOS
      ? ServicioCompartirIOS()
      : esEscritorio
          ? ServicioCompartirEscritorio()
          : ServicioCompartir(),
);
