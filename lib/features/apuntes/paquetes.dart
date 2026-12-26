// Compartir apuntes con otros alumnos: un tema, una carpeta o una asignatura
// entera (con sus PDF) va en un paquete .glaux (antes .lucero), que es un zip con:
//   glaux.json (antes lucero.json) → las carpetas, los temas y los datos de cada archivo
//   archivos/<id>.<ext>    → el contenido de cada archivo
// Quien lo recibe elige dónde ponerlo y le llega ya organizado. Los temas
// llegan "sin empezar": cada uno lleva su propio estudio.
import '../../config/app_info.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path_provider/path_provider.dart';

import '../../datos/repositorio.dart';
import '../horario/modelos.dart';
import '../temario/modelos.dart';
import 'archivos.dart';
import 'modelos.dart';

const extensionPaquete = 'glaux';

/// Los paquetes de antes del cambio de nombre son .lucero (con lucero.json dentro): se siguen abriendo.
const extensionPaqueteVieja = 'lucero';

/// ¿Es un paquete de apuntes de Glaux (.glaux o, de antes, .lucero)?
bool esPaquete(String ruta) {
  final r = ruta.toLowerCase();
  return r.endsWith('.$extensionPaquete') || r.endsWith('.$extensionPaqueteVieja');
}
const _formato = 1;

class PaqueteInvalido implements Exception {
  const PaqueteInvalido(this.motivo);

  final String motivo;

  @override
  String toString() => motivo;
}

/// Qué trae un paquete (para enseñarlo antes de guardarlo).
class ContenidoPaquete {
  const ContenidoPaquete({
    required this.nombre,
    required this.tipo,
    required this.carpetas,
    required this.temas,
    required this.archivos,
    required this.bytes,
    this.de,
    this.colorId,
  });

  /// "Vocabulario de playa".
  final String nombre;

  /// 'asignatura', 'carpeta' o 'tema'.
  final String tipo;
  final int carpetas;
  final int temas;
  final int archivos;

  /// Lo que ocupan los archivos.
  final int bytes;

  /// Quién lo comparte.
  final String? de;

  /// Color de la asignatura (si es una asignatura entera).
  final String? colorId;

  String get descripcion => [
        if (carpetas > 0) carpetas == 1 ? '1 carpeta' : '$carpetas carpetas',
        if (temas > 0) temas == 1 ? '1 tema' : '$temas temas',
        archivos == 1 ? '1 archivo' : '$archivos archivos',
        if (bytes > 0) tamanoLegible(bytes),
      ].join(' · ');
}

/// Lo que va en el paquete de una asignatura, carpeta o tema.
({String tipo, String nombre, List<Carpeta> carpetas, List<Tema> temas, List<Archivo> archivos}) partePara(
  ArbolApuntes arbol,
  Asignatura asignatura, {
  String? carpetaId,
  String? temaId,
}) {
  if (arbol.tema(temaId) case final t?) {
    return (tipo: 'tema', nombre: t.titulo, carpetas: const [], temas: [t], archivos: arbol.archivosDelTema(t.id));
  }
  if (arbol.carpeta(carpetaId) case final c?) {
    final todo = arbol.contenido(c.id);
    return (tipo: 'carpeta', nombre: c.nombre, carpetas: todo.carpetas, temas: todo.temas, archivos: todo.archivos);
  }
  return (
    tipo: 'asignatura',
    nombre: asignatura.nombre,
    carpetas: [for (final c in arbol.carpetas) if (c.asignaturaId == asignatura.id) c],
    temas: arbol.temasBajo(asignatura.id),
    archivos: [for (final a in arbol.archivos) if (a.asignaturaId == asignatura.id) a],
  );
}

/// Crea el paquete .lucero (en la caché) de una asignatura, carpeta o tema.
Future<File> crearPaquete({
  required ArbolApuntes arbol,
  required ServicioArchivos servicio,
  required Asignatura asignatura,
  String? carpetaId,
  String? temaId,
  String? de,
  Future<Directory> Function()? carpetaSalida,
}) async {
  final parte = partePara(arbol, asignatura, carpetaId: carpetaId, temaId: temaId);
  final ids = {for (final c in parte.carpetas) c.id};
  final zip = Archive();
  final archivos = <Map<String, Object?>>[];
  for (final a in parte.archivos) {
    final f = await servicio.fichero(a);
    if (!f.existsSync()) continue; // No está en este aparato: no se puede pasar.
    final bytes = await f.readAsBytes();
    zip.addFile(ArchiveFile('archivos/${a.archivoGuardado}', bytes.length, bytes));
    archivos.add({
      'id': a.id,
      'nombre': a.nombre,
      'extension': a.extension,
      'tamano': a.tamano,
      'huella': a.huella,
      'paginas': a.paginas,
      // Dentro del paquete solo cuentan las carpetas que van en él.
      'carpetaId': ids.contains(a.carpetaId) ? a.carpetaId : null,
      'temaId': parte.temas.any((t) => t.id == a.temaId) ? a.temaId : null,
    });
  }
  final datos = {
    'app': kFirmaApp,
    'tipo': 'paquete',
    'formato': _formato,
    'de': ?de,
    'raiz': {'tipo': parte.tipo, 'nombre': parte.nombre, if (parte.tipo == 'asignatura') 'colorId': asignatura.colorId},
    'carpetas': [
      for (final c in parte.carpetas)
        {'id': c.id, 'padreId': ids.contains(c.padreId) ? c.padreId : null, 'nombre': c.nombre, 'orden': c.orden},
    ],
    'temas': [
      for (final t in parte.temas)
        {'id': t.id, 'carpetaId': ids.contains(t.carpetaId) ? t.carpetaId : null, 'titulo': t.titulo, 'orden': t.orden},
    ],
    'archivos': archivos,
  };
  final json = utf8.encode(jsonEncode(datos));
  zip.addFile(ArchiveFile('glaux.json', json.length, json));
  final salida = await (carpetaSalida ?? getTemporaryDirectory)();
  final carpeta = Directory('${salida.path}${Platform.pathSeparator}paquetes')..createSync(recursive: true);
  final nombre = parte.nombre.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
  final f = File('${carpeta.path}${Platform.pathSeparator}$nombre.$extensionPaquete');
  await f.writeAsBytes(ZipEncoder().encode(zip));
  return f;
}

(Map<String, dynamic>, Archive) _abrir(Uint8List bytes) {
  final Archive zip;
  try {
    zip = ZipDecoder().decodeBytes(bytes);
  } on Object {
    throw const PaqueteInvalido('Ese archivo no es un paquete de apuntes de Glaux.');
  }
  final json = zip.findFile('glaux.json') ?? zip.findFile('lucero.json');
  if (json == null) throw const PaqueteInvalido('Ese archivo no es un paquete de apuntes de Glaux.');
  final datos = jsonDecode(utf8.decode(json.content)) as Map<String, dynamic>;
  if (!esFirmaGlaux(datos['app']) || datos['tipo'] != 'paquete') {
    throw const PaqueteInvalido('Ese archivo no es un paquete de apuntes de Glaux.');
  }
  if ((datos['formato'] as int? ?? 1) > _formato) {
    throw const PaqueteInvalido('El paquete es de una versión más nueva de Glaux. Actualiza la app primero.');
  }
  return (datos, zip);
}

/// Mira qué trae un paquete sin guardar nada. Lanza [PaqueteInvalido] si no vale.
ContenidoPaquete revisarPaquete(Uint8List bytes) {
  final (d, _) = _abrir(bytes);
  final raiz = d['raiz'] as Map<String, dynamic>;
  final archivos = (d['archivos'] as List).cast<Map<String, dynamic>>();
  return ContenidoPaquete(
    nombre: raiz['nombre'] as String,
    tipo: raiz['tipo'] as String,
    colorId: raiz['colorId'] as String?,
    de: d['de'] as String?,
    carpetas: (d['carpetas'] as List).length,
    temas: (d['temas'] as List).length,
    archivos: archivos.length,
    bytes: archivos.fold(0, (s, a) => s + (a['tamano'] as int? ?? 0)),
  );
}

/// Guarda el paquete en [destino] (una asignatura y, si se quiere, una carpeta suya).
/// Todo lleva ids nuevos, así se puede recibir varias veces sin pisar nada.
Future<ContenidoPaquete> importarPaquete(
  Uint8List bytes,
  Sitio destino, {
  required Repositorio repo,
  required ServicioArchivos servicio,
}) async {
  final asignaturaId = destino.asignaturaId;
  if (asignaturaId == null) throw const PaqueteInvalido('Elige una asignatura para guardar los apuntes.');
  final contenido = revisarPaquete(bytes);
  final (d, zip) = _abrir(bytes);
  final nuevos = <String, String>{};
  String nuevo(String? id) => nuevos.putIfAbsent(id ?? '', nuevoId);
  String? dentro(String? id) => id == null ? destino.carpetaId : nuevo(id);

  for (final c in (d['carpetas'] as List).cast<Map<String, dynamic>>()) {
    await repo.guardarCarpeta(Carpeta(
      id: nuevo(c['id'] as String),
      asignaturaId: asignaturaId,
      padreId: dentro(c['padreId'] as String?),
      nombre: c['nombre'] as String,
      orden: c['orden'] as int? ?? 0,
    ));
  }
  for (final t in (d['temas'] as List).cast<Map<String, dynamic>>()) {
    await repo.guardarTema(Tema(
      id: nuevo(t['id'] as String),
      asignaturaId: asignaturaId,
      carpetaId: dentro(t['carpetaId'] as String?),
      titulo: t['titulo'] as String,
      orden: t['orden'] as int? ?? 0,
    ));
  }
  for (final x in (d['archivos'] as List).cast<Map<String, dynamic>>()) {
    final viejo = x['id'] as String;
    final extension = x['extension'] as String? ?? '';
    final datos = zip.findFile('archivos/$viejo${extension.isEmpty ? '' : '.$extension'}');
    if (datos == null) continue;
    final temaId = x['temaId'] as String?;
    final a = Archivo(
      id: nuevo(viejo),
      nombre: x['nombre'] as String,
      extension: extension,
      tamano: x['tamano'] as int? ?? datos.size,
      asignaturaId: asignaturaId,
      // Si es un paquete de un tema, sus archivos van al tema (y a la carpeta donde se pone).
      carpetaId: dentro(x['carpetaId'] as String?),
      temaId: temaId == null ? destino.temaId : nuevo(temaId),
      huella: x['huella'] as String?,
      paginas: x['paginas'] as int?,
    );
    await servicio.guardarContenido(a, Uint8List.fromList(datos.content));
    await repo.guardarArchivo(a);
  }
  return contenido;
}
