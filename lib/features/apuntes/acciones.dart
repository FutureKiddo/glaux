// Lo que se puede hacer con los apuntes: subir archivos, hacer una foto,
// crear carpetas, cambiar nombres, mover y borrar (con "Deshacer").
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/formato.dart';
import '../../core/plataforma.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../horario/horario_provider.dart';
import '../temario/modelos.dart';
import 'apuntes_provider.dart';
import 'archivos.dart';
import 'elegir_sitio.dart';
import 'modelos.dart';
import 'visores.dart';
import '../../comunes/dialogo_texto.dart';
import '../../escritorio/pc.dart' show OpcionPc, UltimoClicDerecho, mostrarMenuPc;

void _aviso(ScaffoldMessengerState m, String texto, {SnackBarAction? accion}) => m
  ..hideCurrentSnackBar()
  ..showSnackBar(SnackBar(persist: false, content: Text(texto), action: accion));

/// Nombre bonito de un sitio ("Inglés › Bloque 2").
String nombreSitio(WidgetRef ref, Sitio s) =>
    ref.read(arbolApuntesProvider).nombreDeSitio(s, (id) => ref.read(horarioProvider).asignatura(id).nombre);

/// Pide un nombre (para una carpeta, un tema o un archivo).
Future<String?> pedirNombre(BuildContext context, {required String titulo, String inicial = '', String? pista}) =>
    pedirTexto(context, titulo: titulo, inicial: inicial, pista: pista);

/// Elige archivos del aparato y los guarda en [sitio] (si no se dice, pregunta dónde).
Future<void> subirArchivos(BuildContext context, WidgetRef ref, {Sitio? sitio}) async {
  final mensajero = ScaffoldMessenger.of(context);
  final List<PlatformFile> elegidos;
  try {
    elegidos = await FilePicker.pickFiles(dialogTitle: 'Elige los archivos (PDF, fotos, documentos...)');
  } on Object catch (e) {
    _aviso(mensajero, 'No se ha podido abrir el selector de archivos ($e)');
    return;
  }
  if (elegidos.isEmpty || !context.mounted) return;
  final nuevos = [
    for (final f in elegidos) ArchivoNuevo(nombre: f.name, ruta: f.path, bytes: f.path == null ? await f.readAsBytes() : null),
  ];
  if (!context.mounted) return;
  await guardarEn(context, ref, nuevos, sitio: sitio);
}

/// Hace una foto (pizarra, apuntes en papel...) y la guarda en [sitio].
Future<void> hacerFoto(BuildContext context, WidgetRef ref, {Sitio? sitio}) async {
  final mensajero = ScaffoldMessenger.of(context);
  final XFile? foto;
  try {
    foto = await ImagePicker().pickImage(source: ImageSource.camera, maxWidth: 2600, imageQuality: 88);
  } on Object {
    _aviso(mensajero, 'No se ha podido abrir la cámara.');
    return;
  }
  if (foto == null || !context.mounted) return;
  final nombre = 'Foto ${DateFormat('d-M-yyyy HH.mm', 'es').format(DateTime.now())}.jpg';
  await guardarEn(context, ref, [ArchivoNuevo(nombre: nombre, ruta: foto.path)], sitio: sitio);
}

/// Guarda archivos nuevos: en [sitio] o donde elija la persona.
Future<ResultadoGuardar?> guardarEn(BuildContext context, WidgetRef ref, List<ArchivoNuevo> nuevos, {Sitio? sitio}) async {
  final mensajero = ScaffoldMessenger.of(context);
  final destino = sitio ??
      await elegirSitio(
        context,
        titulo: nuevos.length == 1 ? '¿Dónde guardo «${nuevos.single.nombre}»?' : '¿Dónde guardo los ${nuevos.length} archivos?',
        permitirPorOrdenar: true,
      );
  if (destino == null) return null;
  try {
    final r = await ref.read(servicioArchivosProvider).guardar(nuevos, destino, existentes: ref.read(archivosProvider));
    _aviso(mensajero, '${r.descripcion} · ${nombreSitio(ref, destino)}');
    return r;
  } on Object catch (e) {
    _aviso(mensajero, 'No se han podido guardar ($e)');
    return null;
  }
}

/// Crea un bloque o una carpeta en una asignatura (o dentro de otra carpeta).
Future<void> crearCarpeta(BuildContext context, WidgetRef ref, {required String asignaturaId, String? padreId}) async {
  final nombre = await pedirNombre(
    context,
    titulo: padreId == null ? 'Nuevo bloque o carpeta' : 'Nueva carpeta',
    pista: padreId == null ? 'Por ejemplo: Bloque 2, Unit 3, Gramática...' : 'Por ejemplo: Ejercicios, Exámenes...',
  );
  if (nombre == null) return;
  await ref.read(repositorioProvider).crearCarpeta(asignaturaId: asignaturaId, padreId: padreId, nombre: nombre);
}

/// Una opción de un menú de abajo.
class OpcionMenu {
  const OpcionMenu(this.icono, this.texto, this.alTocar, {this.peligro = false, this.subtitulo});

  final IconData icono;
  final String texto;
  final String? subtitulo;
  final VoidCallback alTocar;
  final bool peligro;
}

/// Menú de abajo con un título y opciones.
Future<void> menuOpciones(BuildContext context, {required String titulo, String? subtitulo, required List<OpcionMenu> opciones}) {
  // En el ordenador, con el clic derecho: un menú donde está el ratón (escritorio/pc.dart).
  if (UltimoClicDerecho.reciente case final donde?) {
    UltimoClicDerecho.olvidar();
    return mostrarMenuPc(context, donde, [
      for (final o in opciones) OpcionPc(o.texto, o.alTocar, peligro: o.peligro, separarAntes: o.peligro),
    ]);
  }
  final error = Theme.of(context).colorScheme.error;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    backgroundColor: context.colores.superficie,
    builder: (hoja) => SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 4),
              child: Text(titulo, style: context.textos.titleLarge, maxLines: 2, overflow: TextOverflow.ellipsis),
            ),
            if (subtitulo != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text(subtitulo, style: context.textos.bodySmall!.copyWith(color: context.colores.textoSecundario)),
              ),
            for (final o in opciones)
              ListTile(
                leading: Icon(o.icono, color: o.peligro ? error : null),
                title: Text(o.texto, style: o.peligro ? TextStyle(color: error) : null),
                subtitle: o.subtitulo == null ? null : Text(o.subtitulo!),
                onTap: () {
                  Navigator.pop(hoja);
                  o.alTocar();
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}

/// Opciones de un archivo: abrir, compartir, cambiar nombre, mover, borrar.
Future<void> opcionesArchivo(BuildContext context, WidgetRef ref, Archivo a) {
  final repo = ref.read(repositorioProvider);
  final mensajero = ScaffoldMessenger.of(context);
  return menuOpciones(
    context,
    titulo: a.nombre,
    subtitulo: '${a.detalle} · ${nombreSitio(ref, Sitio(asignaturaId: a.asignaturaId, carpetaId: a.carpetaId, temaId: a.temaId))}',
    opciones: [
      OpcionMenu(Symbols.open_in_full_rounded, 'Abrir', () => abrirArchivo(context, ref, a)),
      OpcionMenu(Symbols.share_rounded, esEscritorio ? 'Guardar una copia en Descargas' : 'Compartir',
          () => compartirArchivo(ref, a)),
      OpcionMenu(Symbols.edit_rounded, 'Cambiar el nombre', () async {
        final nombre = await pedirNombre(context, titulo: 'Nombre del archivo', inicial: a.nombre);
        if (nombre != null) await repo.guardarArchivo(a.copyWith(nombre: nombre));
      }),
      OpcionMenu(Symbols.drive_file_move_rounded, 'Mover a...', () async {
        final s = await elegirSitio(context, titulo: '¿A dónde muevo «${a.nombre}»?', permitirPorOrdenar: true);
        if (s == null) return;
        await repo.guardarArchivo(a.en(s));
        _aviso(mensajero, 'Movido a ${nombreSitio(ref, s)}',
            accion: SnackBarAction(label: 'Deshacer', onPressed: () => repo.guardarArchivo(a)));
      }),
      OpcionMenu(Symbols.delete_rounded, 'Borrar', peligro: true, () async {
        await repo.borrarApuntes(archivos: [a.id]);
        _aviso(mensajero, 'Borrado: ${a.nombreCompleto}',
            accion: SnackBarAction(label: 'Deshacer', onPressed: () => repo.borrarApuntes(archivos: [a.id], borrar: false)));
      }),
    ],
  );
}

/// Opciones de una carpeta: cambiar nombre, mover, borrar (con todo lo de dentro).
/// [desdeSuPagina]: al borrarla se cierra su pantalla (si no, se quedaría vacía).
Future<void> opcionesCarpeta(BuildContext context, WidgetRef ref, Carpeta c, {bool desdeSuPagina = false}) {
  final repo = ref.read(repositorioProvider);
  final mensajero = ScaffoldMessenger.of(context);
  final navegador = Navigator.of(context);
  return menuOpciones(
    context,
    titulo: c.nombre,
    opciones: [
      OpcionMenu(Symbols.edit_rounded, 'Cambiar el nombre', () async {
        final nombre = await pedirNombre(context, titulo: 'Nombre de la carpeta', inicial: c.nombre);
        if (nombre != null) await repo.guardarCarpeta(c.copyWith(nombre: nombre));
      }),
      OpcionMenu(Symbols.drive_file_move_rounded, 'Mover a...', () async {
        final arbol = ref.read(arbolApuntesProvider);
        final s = await elegirSitio(
          context,
          titulo: '¿A dónde muevo «${c.nombre}»?',
          soloCarpetas: true,
          asignaturaFija: c.asignaturaId,
          excluir: arbol.conDescendientes(c.id),
        );
        if (s == null || s.asignaturaId == null) return;
        await repo.guardarCarpeta(c.copyWith(padreId: s.carpetaId));
        _aviso(mensajero, 'Movida a ${nombreSitio(ref, s)}',
            accion: SnackBarAction(label: 'Deshacer', onPressed: () => repo.guardarCarpeta(c)));
      }),
      OpcionMenu(Symbols.delete_rounded, 'Borrar', subtitulo: 'Con sus temas y archivos', peligro: true, () async {
        final todo = ref.read(arbolApuntesProvider).contenido(c.id);
        final ids = (
          carpetas: [for (final x in todo.carpetas) x.id],
          temas: [for (final x in todo.temas) x.id],
          archivos: [for (final x in todo.archivos) x.id],
        );
        await repo.borrarApuntes(carpetas: ids.carpetas, temas: ids.temas, archivos: ids.archivos);
        if (desdeSuPagina) navegador.pop();
        _aviso(
          mensajero,
          'Borrada «${c.nombre}» (${cuantos(ids.temas.length, 'tema')} y ${cuantos(ids.archivos.length, 'archivo')})',
          accion: SnackBarAction(
            label: 'Deshacer',
            onPressed: () =>
                repo.borrarApuntes(carpetas: ids.carpetas, temas: ids.temas, archivos: ids.archivos, borrar: false),
          ),
        );
      }),
    ],
  );
}

/// Opciones de un tema: cambiar nombre, estado, mover, borrar.
/// [desdeSuPagina]: al borrarlo se cierra su pantalla.
Future<void> opcionesTema(BuildContext context, WidgetRef ref, Tema t, {required DateTime hoy, bool desdeSuPagina = false}) {
  final repo = ref.read(repositorioProvider);
  final mensajero = ScaffoldMessenger.of(context);
  final navegador = Navigator.of(context);
  return menuOpciones(
    context,
    titulo: t.titulo,
    opciones: [
      OpcionMenu(Symbols.edit_rounded, 'Cambiar el nombre', () async {
        final nombre = await pedirNombre(context, titulo: 'Nombre del tema', inicial: t.titulo);
        if (nombre != null) await repo.guardarTema(t.conTitulo(nombre));
      }),
      if (t.estado == EstadoTema.pendiente)
        OpcionMenu(Symbols.check_circle_rounded, 'Lo he estudiado hoy', () => repo.guardarTema(t.marcarEstudiado(hoy)),
            subtitulo: 'Empiezan los repasos: mañana, a los 3 días y a la semana'),
      if (t.estado != EstadoTema.repasado)
        OpcionMenu(Symbols.verified_rounded, 'Ya lo domino', () => repo.guardarTema(t.marcarRepasado(hoy)),
            subtitulo: 'Sin más repasos'),
      if (t.estado != EstadoTema.pendiente)
        OpcionMenu(Symbols.restart_alt_rounded, 'Volver a «sin empezar»', () => repo.guardarTema(t.reiniciar())),
      OpcionMenu(Symbols.drive_file_move_rounded, 'Mover a...', () async {
        final s = await elegirSitio(context, titulo: '¿A dónde muevo «${t.titulo}»?', soloCarpetas: true);
        if (s == null || s.asignaturaId == null) return;
        await repo.guardarTema(t.movidoA(asignaturaId: s.asignaturaId!, carpetaId: s.carpetaId));
        // Sus archivos van con él.
        for (final a in ref.read(arbolApuntesProvider).archivosDelTema(t.id)) {
          await repo.guardarArchivo(a.copyWith(asignaturaId: s.asignaturaId, carpetaId: s.carpetaId));
        }
        _aviso(mensajero, 'Movido a ${nombreSitio(ref, s)}');
      }),
      OpcionMenu(Symbols.delete_rounded, 'Borrar', peligro: true, () async {
        final archivos = [for (final a in ref.read(arbolApuntesProvider).archivosDelTema(t.id)) a.id];
        await repo.borrarApuntes(temas: [t.id], archivos: archivos);
        if (desdeSuPagina) navegador.pop();
        _aviso(mensajero, 'Borrado: ${t.titulo}',
            accion: SnackBarAction(
              label: 'Deshacer',
              onPressed: () => repo.borrarApuntes(temas: [t.id], archivos: archivos, borrar: false),
            ));
      }),
    ],
  );
}
