// Guardar los archivos de apuntes dentro de la app y abrirlos.
//
// Cada archivo se copia a la carpeta de la app como `archivos/<id>.<extensión>`
// (así sigue ahí aunque borres el original de Descargas o de WhatsApp). En la
// base de datos solo van sus datos: nombre, dónde está, páginas...
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../datos/repositorio.dart';
import '../../datos/sincronizacion.dart';
import 'modelos.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import '../../core/plataforma.dart';

/// Un archivo para guardar: con su ruta (si la tiene) o con su contenido.
class ArchivoNuevo {
  const ArchivoNuevo({required this.nombre, this.ruta, this.bytes});

  /// Nombre con la extensión ("vocabulario playa.pdf").
  final String nombre;
  final String? ruta;
  final Uint8List? bytes;

  Future<Uint8List> leer() async => bytes ?? await File(ruta!).readAsBytes();
}

/// Cómo ha ido al guardar varios archivos.
class ResultadoGuardar {
  const ResultadoGuardar({required this.guardados, required this.repetidos});

  final List<Archivo> guardados;

  /// Los que ya estaban (mismo contenido): no se guardan otra vez.
  final List<String> repetidos;

  String get descripcion {
    final g = guardados.length;
    final partes = [
      if (g > 0) g == 1 ? '1 archivo guardado' : '$g archivos guardados',
      if (repetidos.isNotEmpty) repetidos.length == 1 ? '1 ya lo tenías' : '${repetidos.length} ya los tenías',
    ];
    return partes.isEmpty ? 'No se ha guardado nada' : partes.join(' · ');
  }
}

/// "Vocabulario playa.pdf" → ("Vocabulario playa", "pdf").
(String, String) separarNombre(String nombre) {
  final limpio = nombre.split(RegExp(r'[/\\]')).last.trim();
  final punto = limpio.lastIndexOf('.');
  if (punto <= 0 || punto == limpio.length - 1 || limpio.length - punto > 6) return (limpio, '');
  return (limpio.substring(0, punto), limpio.substring(punto + 1).toLowerCase());
}

class ServicioArchivos {
  ServicioArchivos(this.repo, {Future<Directory> Function()? raiz}) : _raiz = raiz ?? getApplicationSupportDirectory;

  final Repositorio repo;
  final Future<Directory> Function() _raiz;

  Future<Directory> carpeta() async {
    final d = Directory('${(await _raiz()).path}${Platform.pathSeparator}archivos');
    if (!d.existsSync()) d.createSync(recursive: true);
    return d;
  }

  /// Donde está guardado el contenido de [a].
  Future<File> fichero(Archivo a) async => File('${(await carpeta()).path}${Platform.pathSeparator}${a.archivoGuardado}');

  /// Guarda archivos nuevos en [sitio]. Los que ya tenías (mismo contenido) no se repiten.
  Future<ResultadoGuardar> guardar(List<ArchivoNuevo> nuevos, Sitio sitio, {List<Archivo> existentes = const []}) async {
    final huellas = {for (final a in existentes) if (a.huella != null) a.huella!};
    final guardados = <Archivo>[];
    final repetidos = <String>[];
    for (final n in nuevos) {
      final bytes = await n.leer();
      final huella = sha1.convert(bytes).toString();
      if (!huellas.add(huella)) {
        repetidos.add(n.nombre);
        continue;
      }
      final (nombre, extension) = separarNombre(n.nombre);
      final a = Archivo(
        id: nuevoId(),
        nombre: nombre.isEmpty ? 'Archivo' : nombre,
        extension: extension,
        tamano: bytes.length,
        asignaturaId: sitio.asignaturaId,
        carpetaId: sitio.carpetaId,
        temaId: sitio.temaId,
        huella: huella,
        paginas: extension == 'pdf' ? await _paginas(bytes) : null,
      );
      await (await fichero(a)).writeAsBytes(bytes, flush: true);
      await repo.guardarArchivo(a);
      guardados.add(a);
    }
    return ResultadoGuardar(guardados: guardados, repetidos: repetidos);
  }

  /// Guarda un archivo que llega de otro aparato (sincronizar o compartir), con su id.
  Future<void> guardarContenido(Archivo a, Uint8List bytes) async =>
      (await fichero(a)).writeAsBytes(bytes, flush: true);

  Future<bool> tieneContenido(Archivo a) async => (await fichero(a)).exists();

  Future<int?> _paginas(Uint8List bytes) async {
    // En los tests no está el motor de PDF (se sabrá al abrirlo).
    if (Platform.environment.containsKey('FLUTTER_TEST')) return null;
    try {
      final doc = await PdfDocument.openData(bytes);
      final n = doc.pages.length;
      await doc.dispose();
      return n;
    } on Object {
      return null; // Sin el lector de PDF (tests) o PDF raro: ya se sabrá al abrirlo.
    }
  }

  /// El texto de un PDF (para buscar dentro). Vacío si no tiene texto (escaneado).
  Future<List<String>> textoPorPaginas(Archivo a) async {
    final doc = await PdfDocument.openFile((await fichero(a)).path);
    try {
      return [
        for (final p in doc.pages) (await p.loadText())?.fullText ?? '',
      ];
    } finally {
      await doc.dispose();
    }
  }

  /// Tipos de archivo de los que se puede sacar el texto (para buscar y estudiar).
  static bool tieneTexto(Archivo a) =>
      a.tipo == TipoArchivo.pdf || a.tipo == TipoArchivo.texto || (a.tipo == TipoArchivo.imagen && tieneCamara);

  /// El texto de un archivo, por páginas: el de los PDF, el de los .txt y, en el
  /// móvil, el de las fotos (con el lector de texto de ML Kit). Se guarda para
  /// no tener que leerlo otra vez. Vacío si no tiene texto (un PDF escaneado).
  Future<List<String>> texto(Archivo a) async {
    final cache = File('${(await carpeta()).path}${Platform.pathSeparator}${a.id}.texto.json');
    if (cache.existsSync()) {
      try {
        return (jsonDecode(await cache.readAsString()) as List).cast<String>();
      } on Object {
        // Estropeado: se vuelve a leer.
      }
    }
    final f = await fichero(a);
    if (!f.existsSync() || !tieneTexto(a)) return const [];
    final List<String> paginas;
    try {
      paginas = switch (a.tipo) {
        TipoArchivo.pdf => await textoPorPaginas(a),
        TipoArchivo.texto => [await f.readAsString()],
        TipoArchivo.imagen => [await _leerFoto(f.path)],
        _ => const <String>[],
      };
    } on Object {
      return const [];
    }
    await cache.writeAsString(jsonEncode(paginas));
    return paginas;
  }

  Future<String> _leerFoto(String ruta) async {
    final lector = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      return (await lector.processImage(InputImage.fromFilePath(ruta))).text;
    } finally {
      await lector.close();
    }
  }

  /// Abre el archivo con la app del aparato (Word, PowerPoint, reproductor...).
  Future<bool> abrirFuera(Archivo a) async {
    final f = await fichero(a);
    if (!f.existsSync()) return false;
    final r = await OpenFilex.open(f.path);
    return r.type == ResultType.done;
  }
}

final servicioArchivosProvider = Provider<ServicioArchivos>((ref) => ServicioArchivos(ref.watch(repositorioProvider)));

/// Para "Sincronizar aparatos": qué archivos faltan aquí, leerlos y guardarlos.
class AlmacenArchivosApuntes implements AlmacenArchivos {
  AlmacenArchivosApuntes(this.repo, this.servicio);

  final Repositorio repo;
  final ServicioArchivos servicio;

  @override
  Future<List<String>> faltan() async => [
        for (final a in await repo.verArchivos().first)
          if (!await servicio.tieneContenido(a)) a.id,
      ];

  @override
  Future<List<int>?> leer(String id) async {
    final a = await repo.archivo(id);
    if (a == null) return null;
    final f = await servicio.fichero(a);
    return f.existsSync() ? f.readAsBytes() : null;
  }

  @override
  Future<void> guardar(String id, List<int> bytes) async {
    final a = await repo.archivo(id);
    if (a != null) await servicio.guardarContenido(a, Uint8List.fromList(bytes));
  }
}

final almacenArchivosProvider = Provider<AlmacenArchivos>(
  (ref) => AlmacenArchivosApuntes(ref.watch(repositorioProvider), ref.watch(servicioArchivosProvider)),
);
