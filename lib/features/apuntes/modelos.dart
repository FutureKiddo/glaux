// Apuntes: cada asignatura se organiza en bloques y carpetas (que pueden tener
// más carpetas dentro), con sus temas y los archivos que da el profesorado.
//
//   Inglés
//   ├── Bloque 2
//   │   ├── Vocabulario de playa      ← tema (con su repaso espaciado)
//   │   │   └── beach-vocabulary.pdf  ← archivo del tema
//   │   └── Listening (carpeta)
//   └── Temas sueltos y archivos sueltos
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../temario/modelos.dart';

/// Un bloque o una carpeta dentro de una asignatura.
class Carpeta {
  const Carpeta({
    required this.id,
    required this.asignaturaId,
    required this.nombre,
    this.padreId,
    this.orden = 0,
  });

  final String id;
  final String asignaturaId;

  /// Carpeta de la que cuelga (null = directamente en la asignatura).
  final String? padreId;
  final String nombre;
  final int orden;

  Carpeta copyWith({String? nombre, Object? padreId = _igual, String? asignaturaId, int? orden}) => Carpeta(
        id: id,
        asignaturaId: asignaturaId ?? this.asignaturaId,
        nombre: nombre ?? this.nombre,
        padreId: identical(padreId, _igual) ? this.padreId : padreId as String?,
        orden: orden ?? this.orden,
      );
}

const _igual = Object();

/// Qué clase de archivo es (por su extensión): cambia el icono y cómo se abre.
enum TipoArchivo {
  pdf('PDF', Symbols.picture_as_pdf_rounded),
  imagen('Imagen', Symbols.image_rounded),
  documento('Documento', Symbols.description_rounded),
  presentacion('Presentación', Symbols.slideshow_rounded),
  hoja('Hoja de cálculo', Symbols.table_chart_rounded),
  audio('Audio', Symbols.music_note_rounded),
  video('Vídeo', Symbols.movie_rounded),
  texto('Texto', Symbols.article_rounded),
  otro('Archivo', Symbols.draft_rounded);

  const TipoArchivo(this.nombre, this.icono);
  final String nombre;
  final IconData icono;

  static TipoArchivo de(String extension) => switch (extension.toLowerCase()) {
        'pdf' => pdf,
        'jpg' || 'jpeg' || 'png' || 'webp' || 'gif' || 'heic' || 'bmp' => imagen,
        'doc' || 'docx' || 'odt' || 'rtf' || 'pages' => documento,
        'ppt' || 'pptx' || 'odp' || 'key' => presentacion,
        'xls' || 'xlsx' || 'ods' || 'csv' || 'numbers' => hoja,
        'mp3' || 'm4a' || 'wav' || 'ogg' || 'aac' || 'opus' => audio,
        'mp4' || 'mov' || 'webm' || 'mkv' || 'avi' => video,
        'txt' || 'md' => texto,
        _ => otro,
      };
}

/// Un archivo de apuntes. El contenido está en la carpeta de la app
/// (`archivos/<id>.<extensión>`); aquí solo están sus datos.
class Archivo {
  const Archivo({
    required this.id,
    required this.nombre,
    required this.extension,
    this.tamano = 0,
    this.asignaturaId,
    this.carpetaId,
    this.temaId,
    this.huella,
    this.paginas,
    this.ultimaPagina = 1,
    this.abiertoEn,
    this.anadidoEn,
  });

  final String id;

  /// Nombre sin la extensión ("Vocabulario de playa").
  final String nombre;

  /// En minúsculas y sin punto ("pdf").
  final String extension;
  final int tamano;
  final String? asignaturaId;
  final String? carpetaId;
  final String? temaId;
  final String? huella;
  final int? paginas;
  final int ultimaPagina;
  final DateTime? abiertoEn;
  final DateTime? anadidoEn;

  TipoArchivo get tipo => TipoArchivo.de(extension);

  /// Sin asignatura: está en "Por ordenar".
  bool get porOrdenar => asignaturaId == null;

  /// Nombre del archivo guardado en la carpeta de la app.
  String get archivoGuardado => '$id.$extension';

  String get nombreCompleto => extension.isEmpty ? nombre : '$nombre.$extension';

  /// "PDF · 12 páginas · 2,4 MB".
  String get detalle => [
        tipo.nombre,
        if (paginas != null) paginas == 1 ? '1 página' : '$paginas páginas',
        if (tamano > 0) tamanoLegible(tamano),
      ].join(' · ');

  Archivo copyWith({
    String? nombre,
    Object? asignaturaId = _igual,
    Object? carpetaId = _igual,
    Object? temaId = _igual,
    int? paginas,
    int? ultimaPagina,
    DateTime? abiertoEn,
  }) =>
      Archivo(
        id: id,
        nombre: nombre ?? this.nombre,
        extension: extension,
        tamano: tamano,
        asignaturaId: identical(asignaturaId, _igual) ? this.asignaturaId : asignaturaId as String?,
        carpetaId: identical(carpetaId, _igual) ? this.carpetaId : carpetaId as String?,
        temaId: identical(temaId, _igual) ? this.temaId : temaId as String?,
        huella: huella,
        paginas: paginas ?? this.paginas,
        ultimaPagina: ultimaPagina ?? this.ultimaPagina,
        abiertoEn: abiertoEn ?? this.abiertoEn,
        anadidoEn: anadidoEn,
      );

  /// Lo mismo, en otro sitio.
  Archivo en(Sitio s) => copyWith(asignaturaId: s.asignaturaId, carpetaId: s.carpetaId, temaId: s.temaId);
}

/// Qué es una marca en un PDF.
enum TipoAnotacion {
  /// Texto seleccionado y marcado (como con un subrayador).
  subrayado,

  /// A mano, fino y opaco.
  boli,

  /// A mano, gordo y transparente.
  rotulador,
}

/// Una marca en una página de un PDF de Apuntes. Las posiciones van en puntos
/// de la página (arriba a la izquierda es 0, 0), sin zoom.
class Anotacion {
  const Anotacion({
    required this.id,
    required this.archivoId,
    required this.pagina,
    required this.tipo,
    required this.color,
    this.grosor = 0,
    this.rects = const [],
    this.puntos = const [],
    this.texto,
    this.creadaEn,
  });

  final String id;
  final String archivoId;
  final int pagina;
  final TipoAnotacion tipo;

  /// ARGB.
  final int color;
  final double grosor;

  /// Las líneas de texto subrayadas.
  final List<Rect> rects;

  /// El recorrido del trazo.
  final List<Offset> puntos;
  final String? texto;
  final DateTime? creadaEn;

  /// Para la base de datos: {"r": [[izq, arriba, der, abajo], ...]} o {"p": [x, y, x, y, ...]}.
  Map<String, Object> get datos {
    double r(double v) => (v * 10).roundToDouble() / 10;
    return tipo == TipoAnotacion.subrayado
        ? {
            'r': [
              for (final x in rects) [r(x.left), r(x.top), r(x.right), r(x.bottom)],
            ],
          }
        : {
            'p': [for (final p in puntos) ...[r(p.dx), r(p.dy)]],
          };
  }

  static List<Rect> rectsDe(Map<String, dynamic> datos) => [
        for (final x in (datos['r'] as List? ?? const []).whereType<List>())
          if (x.length == 4)
            Rect.fromLTRB(
              (x[0] as num).toDouble(),
              (x[1] as num).toDouble(),
              (x[2] as num).toDouble(),
              (x[3] as num).toDouble(),
            ),
      ];

  static List<Offset> puntosDe(Map<String, dynamic> datos) {
    final p = [for (final v in (datos['p'] as List? ?? const []).whereType<num>()) v.toDouble()];
    return [for (var i = 0; i + 1 < p.length; i += 2) Offset(p[i], p[i + 1])];
  }

  Anotacion conColor(int nuevo) => Anotacion(
        id: id,
        archivoId: archivoId,
        pagina: pagina,
        tipo: tipo,
        color: nuevo,
        grosor: grosor,
        rects: rects,
        puntos: puntos,
        texto: texto,
        creadaEn: creadaEn,
      );

  /// ¿Toca este punto (de la página) la marca? [margen] en puntos de la página.
  bool toca(Offset p, {double margen = 6}) {
    if (tipo == TipoAnotacion.subrayado) return rects.any((r) => r.inflate(margen).contains(p));
    final alcance = margen + grosor / 2;
    if (puntos.length == 1) return (puntos.first - p).distance <= alcance;
    for (var i = 0; i + 1 < puntos.length; i++) {
      if (_distanciaASegmento(p, puntos[i], puntos[i + 1]) <= alcance) return true;
    }
    return false;
  }
}

double _distanciaASegmento(Offset p, Offset a, Offset b) {
  final ab = b - a;
  final largo2 = ab.dx * ab.dx + ab.dy * ab.dy;
  if (largo2 == 0) return (p - a).distance;
  final t = (((p - a).dx * ab.dx + (p - a).dy * ab.dy) / largo2).clamp(0.0, 1.0);
  return (p - (a + ab * t)).distance;
}

/// "820 KB", "2,4 MB".
String tamanoLegible(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
  final mb = bytes / (1024 * 1024);
  return '${mb.toStringAsFixed(mb < 10 ? 1 : 0).replaceAll('.', ',')} MB';
}

/// Dónde va algo: una asignatura, y dentro una carpeta y/o un tema.
/// Sin asignatura = "Por ordenar".
class Sitio {
  const Sitio({this.asignaturaId, this.carpetaId, this.temaId});

  static const porOrdenar = Sitio();

  final String? asignaturaId;
  final String? carpetaId;
  final String? temaId;

  @override
  bool operator ==(Object other) =>
      other is Sitio && other.asignaturaId == asignaturaId && other.carpetaId == carpetaId && other.temaId == temaId;

  @override
  int get hashCode => Object.hash(asignaturaId, carpetaId, temaId);
}

/// Todas las carpetas, temas y archivos, con búsquedas para recorrerlos.
class ArbolApuntes {
  ArbolApuntes({required this.carpetas, required this.temas, required this.archivos});

  final List<Carpeta> carpetas;
  final List<Tema> temas;
  final List<Archivo> archivos;

  late final _porId = {for (final c in carpetas) c.id: c};

  Carpeta? carpeta(String? id) => id == null ? null : _porId[id];

  Tema? tema(String? id) => id == null ? null : temas.where((t) => t.id == id).firstOrNull;

  /// Carpetas que cuelgan de [carpetaId] (o de la asignatura, si es null).
  List<Carpeta> carpetasEn(String asignaturaId, String? carpetaId) =>
      [for (final c in carpetas) if (c.asignaturaId == asignaturaId && c.padreId == carpetaId) c];

  List<Tema> temasEn(String asignaturaId, String? carpetaId) =>
      [for (final t in temas) if (t.asignaturaId == asignaturaId && _carpetaValida(t.carpetaId) == carpetaId) t];

  /// Archivos sueltos en esa carpeta (no los que están dentro de un tema).
  List<Archivo> archivosEn(String asignaturaId, String? carpetaId) => [
        for (final a in archivos)
          if (a.asignaturaId == asignaturaId && a.temaId == null && _carpetaValida(a.carpetaId) == carpetaId) a,
      ];

  List<Archivo> archivosDelTema(String temaId) => [for (final a in archivos) if (a.temaId == temaId) a];

  List<Archivo> get porOrdenar => [for (final a in archivos) if (a.porOrdenar) a];

  /// Si la carpeta se borró, lo que tenía se ve en la asignatura.
  String? _carpetaValida(String? id) => id != null && _porId.containsKey(id) ? id : null;

  /// De la asignatura hasta la carpeta: [Bloque 2, Listening].
  List<Carpeta> ruta(String? carpetaId) {
    final ruta = <Carpeta>[];
    var c = carpeta(carpetaId);
    while (c != null && ruta.length < 50) {
      ruta.insert(0, c);
      c = carpeta(c.padreId);
    }
    return ruta;
  }

  /// La carpeta y todas las que tiene dentro (a cualquier profundidad).
  Set<String> conDescendientes(String carpetaId) {
    final ids = {carpetaId};
    var cambio = true;
    while (cambio) {
      cambio = false;
      for (final c in carpetas) {
        if (c.padreId != null && ids.contains(c.padreId) && ids.add(c.id)) cambio = true;
      }
    }
    return ids;
  }

  /// Todo lo que hay dentro de una carpeta (para borrarla o compartirla entera).
  ({List<Carpeta> carpetas, List<Tema> temas, List<Archivo> archivos}) contenido(String carpetaId) {
    final ids = conDescendientes(carpetaId);
    final temas = [for (final t in this.temas) if (t.carpetaId != null && ids.contains(t.carpetaId)) t];
    final idsTemas = {for (final t in temas) t.id};
    return (
      carpetas: [for (final c in carpetas) if (ids.contains(c.id)) c],
      temas: temas,
      archivos: [
        for (final a in archivos)
          if ((a.carpetaId != null && ids.contains(a.carpetaId)) || (a.temaId != null && idsTemas.contains(a.temaId))) a,
      ],
    );
  }

  /// Temas de una asignatura o de una carpeta (con las de dentro), para el progreso.
  List<Tema> temasBajo(String asignaturaId, [String? carpetaId]) {
    if (carpetaId == null) return [for (final t in temas) if (t.asignaturaId == asignaturaId) t];
    return contenido(carpetaId).temas;
  }

  int archivosBajo(String asignaturaId, [String? carpetaId]) {
    if (carpetaId == null) return archivos.where((a) => a.asignaturaId == asignaturaId).length;
    return contenido(carpetaId).archivos.length;
  }

  /// "Inglés › Bloque 2 › Vocabulario de playa".
  String nombreDeSitio(Sitio s, String Function(String asignaturaId) nombreAsignatura) {
    if (s.asignaturaId == null) return 'Por ordenar';
    return [
      nombreAsignatura(s.asignaturaId!),
      for (final c in ruta(s.carpetaId)) c.nombre,
      if (tema(s.temaId) case final t?) t.titulo,
    ].join(' › ');
  }
}
