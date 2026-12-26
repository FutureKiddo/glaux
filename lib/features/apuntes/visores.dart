// Abrir un archivo de apuntes: los PDF con el lector de Lucero (visor_pdf.dart),
// las fotos con zoom, el texto tal cual, y lo demás (Word, PowerPoint...) con la
// app del aparato.
import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/compartir.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import 'archivos.dart';
import 'modelos.dart';
import 'visor_pdf.dart';

export 'visor_pdf.dart' show VisorPdfPage;

/// Tipo MIME para compartir o abrir fuera.
String tipoMime(String extension) => switch (extension.toLowerCase()) {
  'pdf' => 'application/pdf',
  'jpg' || 'jpeg' => 'image/jpeg',
  'png' => 'image/png',
  'webp' => 'image/webp',
  'gif' => 'image/gif',
  'txt' || 'md' => 'text/plain',
  'doc' => 'application/msword',
  'docx' => 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
  'ppt' => 'application/vnd.ms-powerpoint',
  'pptx' => 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
  'xls' => 'application/vnd.ms-excel',
  'xlsx' => 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  'mp3' => 'audio/mpeg',
  'm4a' => 'audio/mp4',
  'mp4' => 'video/mp4',
  _ => 'application/octet-stream',
};

/// Abre un archivo: en Lucero si se puede, si no con otra app.
Future<void> abrirArchivo(BuildContext context, WidgetRef ref, Archivo a, {int? pagina, String? buscar}) async {
  final servicio = ref.read(servicioArchivosProvider);
  final repo = ref.read(repositorioProvider);
  final mensajero = ScaffoldMessenger.of(context);
  final f = await servicio.fichero(a);
  if (!f.existsSync()) {
    mensajero.showSnackBar(
      const SnackBar(
        content: Text('Este archivo no está en este aparato. Sincroniza con el aparato donde lo guardaste.'),
      ),
    );
    return;
  }
  if (!context.mounted) return;
  switch (a.tipo) {
    case TipoArchivo.pdf:
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VisorPdfPage(archivo: a, ruta: f.path, pagina: pagina, buscar: buscar),
        ),
      );
    case TipoArchivo.imagen:
      unawaited(repo.guardarLectura(a.id, pagina: 1));
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VisorImagenPage(archivo: a, ruta: f.path),
        ),
      );
    case TipoArchivo.texto:
      unawaited(repo.guardarLectura(a.id, pagina: 1));
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VisorTextoPage(archivo: a, ruta: f.path),
        ),
      );
    default:
      unawaited(repo.guardarLectura(a.id, pagina: 1));
      if (!await servicio.abrirFuera(a)) {
        mensajero.showSnackBar(
          SnackBar(content: Text('No hay ninguna app para abrir archivos ${a.extension.toUpperCase()}.')),
        );
      }
  }
}

/// Manda el archivo a otra app (WhatsApp, Drive, correo...) con su nombre.
Future<void> compartirArchivo(WidgetRef ref, Archivo a) async {
  final f = await ref.read(servicioArchivosProvider).fichero(a);
  await ref
      .read(compartirProvider)
      .compartirArchivo(f.path, nombre: a.nombreCompleto, mime: tipoMime(a.extension), titulo: 'Mandar «${a.nombre}»');
}

/// Acciones comunes de la barra de arriba de los visores.
List<Widget> _accionesVisor(BuildContext context, WidgetRef ref, Archivo a) => [
  IconButton(tooltip: 'Compartir', icon: const Icon(Symbols.share_rounded), onPressed: () => compartirArchivo(ref, a)),
  IconButton(
    tooltip: 'Abrir con otra app',
    icon: const Icon(Symbols.open_in_new_rounded),
    onPressed: () => ref.read(servicioArchivosProvider).abrirFuera(a),
  ),
];

/// Una foto o imagen, con zoom.
class VisorImagenPage extends ConsumerWidget {
  const VisorImagenPage({super.key, required this.archivo, required this.ruta});

  final Archivo archivo;
  final String ruta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(archivo.nombre, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: _accionesVisor(context, ref, archivo),
      ),
      body: InteractiveViewer(
        maxScale: 8,
        child: Center(
          child: Image.file(File(ruta), errorBuilder: (_, _, _) => const Text('No se puede ver la imagen.')),
        ),
      ),
    );
  }
}

/// Un archivo de texto (.txt, .md).
class VisorTextoPage extends ConsumerWidget {
  const VisorTextoPage({super.key, required this.archivo, required this.ruta});

  final Archivo archivo;
  final String ruta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(archivo.nombre, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: _accionesVisor(context, ref, archivo),
      ),
      body: FutureBuilder<String>(
        future: File(ruta).readAsString().catchError((_) => 'No se puede leer este archivo.'),
        builder: (context, s) => s.hasData
            ? SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: SelectableText(s.data!, style: context.textos.bodyLarge),
              )
            : const Center(child: CircularProgressIndicator()),
      ),
    );
  }
}
