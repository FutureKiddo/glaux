// El explorador de apuntes: una asignatura (o una de sus carpetas) con sus
// bloques y carpetas, sus temas y sus archivos. Y la página de un tema.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/animaciones.dart';
import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/plataforma.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../avisos/planificador.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import '../pomodoro/pomodoro_page.dart';
import '../temario/modelos.dart';
import '../temario/temario_page.dart';
import 'acciones.dart';
import 'apuntes_provider.dart';
import 'modelos.dart';
import 'visores.dart';
import 'compartir_apuntes.dart';

/// "hoy", "mañana", "el viernes"... para el próximo repaso.
String _cuandoRepaso(DateTime dia, DateTime hoy) => diasEntre(hoy, dia) < 0 ? 'atrasado' : fechaRelativa(dia, hoy);

/// Una asignatura o una de sus carpetas, con todo lo que tiene dentro.
/// Con "Ordenar" se cambian de sitio los bloques y los temas arrastrándolos.
class CarpetaPage extends ConsumerStatefulWidget {
  const CarpetaPage({super.key, required this.asignatura, this.carpetaId});

  final Asignatura asignatura;

  /// null = la asignatura entera.
  final String? carpetaId;

  @override
  ConsumerState<CarpetaPage> createState() => _CarpetaPageState();
}

class _CarpetaPageState extends ConsumerState<CarpetaPage> {
  var _ordenando = false;

  Asignatura get asignatura => widget.asignatura;
  String? get carpetaId => widget.carpetaId;

  /// "+ Tema": un tema nuevo con su nombre, y la opción de meterle ya un PDF.
  Future<void> _nuevoTema() async {
    final mensajero = ScaffoldMessenger.of(context);
    final repo = ref.read(repositorioProvider);
    final nombre = await pedirNombre(context, titulo: 'Nuevo tema', pista: 'Tema 4: campo eléctrico');
    if (nombre == null || nombre.trim().isEmpty) return;
    final ids = await repo.anadirTemas(asignatura.id, [nombre.trim()], carpetaId: carpetaId);
    if (!mounted || ids.isEmpty) return;
    final sitio = Sitio(asignaturaId: asignatura.id, carpetaId: carpetaId, temaId: ids.first);
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text('Tema «${nombre.trim()}» creado'),
        action: SnackBarAction(label: 'Añadir PDF', onPressed: () => subirArchivos(context, ref, sitio: sitio)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final arbol = ref.watch(arbolApuntesProvider);
    final hoy = ref.watch(hoyProvider);
    final orden = ref.watch(ordenArchivosProvider);
    final c = context.colores;
    final color = c.asignatura(asignatura.colorId);
    final carpeta = arbol.carpeta(carpetaId);
    final ruta = arbol.ruta(carpetaId);
    final carpetas = arbol.carpetasEn(asignatura.id, carpetaId);
    final temas = arbol.temasEn(asignatura.id, carpetaId);
    final archivos = ordenarArchivos(arbol.archivosEn(asignatura.id, carpetaId), orden);
    final progreso = ProgresoTemario.de(arbol.temasBajo(asignatura.id, carpetaId));
    final totalArchivos = arbol.archivosBajo(asignatura.id, carpetaId);
    final aqui = Sitio(asignaturaId: asignatura.id, carpetaId: carpetaId);
    final vacio = carpetas.isEmpty && temas.isEmpty && archivos.isEmpty;
    final sePuedeOrdenar = carpetas.length > 1 || temas.length > 1;
    final ordenando = _ordenando && sePuedeOrdenar;
    final repo = ref.read(repositorioProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          ordenando ? 'Ordenar' : carpeta?.nombre ?? asignatura.nombre,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (ordenando)
            TextButton.icon(
              onPressed: () => setState(() => _ordenando = false),
              icon: const Icon(Symbols.check_rounded),
              label: const Text('Listo'),
            )
          else ...[
            if (sePuedeOrdenar)
              IconButton(
                tooltip: 'Ordenar bloques y temas',
                onPressed: () => setState(() => _ordenando = true),
                icon: const Icon(Symbols.swap_vert_rounded),
              ),
            if (!vacio)
              IconButton(
                tooltip: 'Compartir con otros alumnos',
                onPressed: () => compartirApuntes(context, ref, asignatura: asignatura, carpetaId: carpetaId),
                icon: const Icon(Symbols.share_rounded),
              ),
            IconButton(
              tooltip: 'Estudiar con Pomodoro',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => PomodoroPage(asignatura: asignatura)),
              ),
              icon: const Icon(Symbols.timer_rounded),
            ),
            if (carpeta != null)
              IconButton(
                tooltip: 'Opciones de la carpeta',
                onPressed: () => opcionesCarpeta(context, ref, carpeta, desdeSuPagina: true),
                icon: const Icon(Symbols.more_vert_rounded),
              ),
          ],
        ],
      ),
      floatingActionButton: ordenando
          ? null
          : FloatingActionButton.extended(
              heroTag: null,
              onPressed: () => _menuAnadir(context, ref, aqui),
              icon: const Icon(Symbols.add_rounded),
              label: const Text('Añadir'),
            ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
        children: [
          if (ordenando)
            Padding(
              padding: const EdgeInsets.only(bottom: 12, left: 4),
              child: Text(
                'Mantén pulsado y arrastra para cambiar el orden.',
                style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
              ),
            )
          else ...[
            if (ruta.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 4),
                child: Text(
                  [asignatura.nombre, for (final x in ruta) x.nombre].join(' › '),
                  style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                ),
              ),
            Tarjeta(
              color: color.fondo,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(carpeta == null ? 'Temario' : 'En esta carpeta',
                      style: context.textos.labelLarge!.copyWith(color: color.texto)),
                  const SizedBox(height: 4),
                  Text(
                    progreso.total == 0
                        ? 'Sin temas'
                        : '${progreso.estudiados} de ${cuantos(progreso.total, 'tema estudiado', 'temas estudiados')}',
                    style: context.textos.headlineSmall!.copyWith(color: color.texto),
                  ),
                  if (progreso.total > 0) ...[
                    const SizedBox(height: 10),
                    BarraProgreso(valor: progreso.fraccion, color: color.texto, fondo: color.texto.withValues(alpha: 0.2)),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    [
                      if (progreso.repasados > 0) '${progreso.repasados} ${progreso.repasados == 1 ? 'dominado' : 'dominados'}',
                      totalArchivos == 1 ? '1 archivo' : '$totalArchivos archivos',
                    ].join(' · '),
                    style: context.textos.bodySmall!.copyWith(color: color.texto),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (vacio)
            _Vacio(
              texto: carpeta == null
                  ? 'Organiza ${asignatura.nombre} en temas (o en bloques: Bloque 1, Unit 3...) '
                      'y guarda en cada tema los PDF y las fotos que os da el profesorado.'
                  : 'Esta carpeta está vacía. Añade temas, archivos u otra carpeta dentro.',
              alAnadir: () => _menuAnadir(context, ref, aqui),
              alNuevoTema: _nuevoTema,
              alSubir: () => subirArchivos(context, ref, sitio: aqui),
            ),
          if (carpetas.isNotEmpty) ...[
            TituloSeccion(carpeta == null ? 'Bloques y carpetas' : 'Carpetas'),
            Tarjeta(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: ordenando && carpetas.length > 1
                  ? _ListaOrdenable(
                      elementos: [
                        for (final x in carpetas)
                          (x.id, Symbols.folder_rounded, x.nombre, cuantos(arbol.temasBajo(asignatura.id, x.id).length, 'tema')),
                      ],
                      alMover: (desde, hasta) async {
                        final lista = [...carpetas];
                        lista.insert(hasta, lista.removeAt(desde));
                        for (final (i, x) in lista.indexed) {
                          if (x.orden != i) await repo.guardarCarpeta(x.copyWith(orden: i));
                        }
                      },
                    )
                  : Column(
                      children: [
                        for (final (i, x) in carpetas.indexed)
                          AparecerEnLista(
                            indice: i,
                            child: FilaCarpeta(
                              carpeta: x,
                              colorId: asignatura.colorId,
                              temas: arbol.temasBajo(asignatura.id, x.id).length,
                              archivos: arbol.archivosBajo(asignatura.id, x.id),
                              alTocar: () => Navigator.of(context).push(MaterialPageRoute<void>(
                                builder: (_) => CarpetaPage(asignatura: asignatura, carpetaId: x.id),
                              )),
                              alPulsarLargo: () => opcionesCarpeta(context, ref, x),
                            ),
                          ),
                      ],
                    ),
            ),
            const SizedBox(height: 16),
          ],
          if (temas.isNotEmpty || (!vacio && !ordenando)) ...[
            Row(
              children: [
                const Expanded(child: TituloSeccion('Temas')),
                if (!ordenando)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TextButton.icon(
                      onPressed: _nuevoTema,
                      icon: const Icon(Symbols.add_rounded, size: 18),
                      label: const Text('Tema'),
                    ),
                  ),
              ],
            ),
            if (temas.isEmpty)
              Tarjeta(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Text(
                  'Aún no hay temas aquí. Crea uno y guarda dentro sus PDF y fotos.',
                  style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                ),
              )
            else
              Tarjeta(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: ordenando && temas.length > 1
                    ? _ListaOrdenable(
                        elementos: [
                          for (final t in temas)
                            (t.id, Symbols.article_rounded, t.titulo, cuantos(arbol.archivosDelTema(t.id).length, 'archivo')),
                        ],
                        alMover: (desde, hasta) async {
                          final lista = [...temas];
                          lista.insert(hasta, lista.removeAt(desde));
                          for (final (i, t) in lista.indexed) {
                            if (t.orden != i) await repo.guardarTema(t.conOrden(i));
                          }
                        },
                      )
                    : Column(
                        children: [
                          for (final (i, t) in temas.indexed)
                            AparecerEnLista(
                              indice: i,
                              child: FilaTema(
                                tema: t,
                                hoy: hoy,
                                archivos: arbol.archivosDelTema(t.id).length,
                                alTocar: () => Navigator.of(context)
                                    .push(MaterialPageRoute<void>(builder: (_) => TemaPage(temaId: t.id))),
                                alPulsarLargo: () => opcionesTema(context, ref, t, hoy: hoy),
                                alAnadirArchivos: () => subirArchivos(
                                  context,
                                  ref,
                                  sitio: Sitio(asignaturaId: t.asignaturaId, carpetaId: t.carpetaId, temaId: t.id),
                                ),
                              ),
                            ),
                        ],
                      ),
              ),
            const SizedBox(height: 16),
          ],
          if (archivos.isNotEmpty && !ordenando) ...[
            CabeceraArchivos(cuantos: archivos.length),
            Tarjeta(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final (i, a) in archivos.indexed) AparecerEnLista(indice: i, child: FilaArchivo(archivo: a)),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Archivos" con el orden elegido (nombre, recientes o tipo), que se recuerda para todas las carpetas.
class CabeceraArchivos extends ConsumerWidget {
  const CabeceraArchivos({super.key, required this.cuantos});

  final int cuantos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orden = ref.watch(ordenArchivosProvider);
    return Row(
      children: [
        Expanded(child: TituloSeccion('Archivos', extra: '$cuantos')),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: PopupMenuButton<OrdenArchivos>(
            tooltip: 'Ordenar archivos',
            initialValue: orden,
            onSelected: (o) => ref.read(ordenArchivosProvider.notifier).cambiar(o),
            itemBuilder: (_) => [
              for (final o in OrdenArchivos.values) PopupMenuItem(value: o, child: Text(o.etiqueta)),
            ],
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Symbols.sort_rounded, size: 18, color: context.colores.acentoTexto),
                  const SizedBox(width: 6),
                  Text(orden.etiqueta, style: context.textos.labelLarge!.copyWith(color: context.colores.acentoTexto)),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Una lista que se ordena arrastrando (para "Ordenar"): (id, icono, título, detalle).
class _ListaOrdenable extends StatelessWidget {
  const _ListaOrdenable({required this.elementos, required this.alMover});

  final List<(String, IconData, String, String)> elementos;
  final Future<void> Function(int desde, int hasta) alMover;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return ReorderableListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      buildDefaultDragHandles: false,
      itemCount: elementos.length,
      proxyDecorator: (child, _, animacion) => AnimatedBuilder(
        animation: animacion,
        builder: (context, child) => Material(
          elevation: 6 * animacion.value,
          color: c.superficie2,
          borderRadius: BorderRadius.circular(16),
          child: child,
        ),
        child: child,
      ),
      onReorderItem: alMover,
      itemBuilder: (context, i) {
        final (id, icono, titulo, detalle) = elementos[i];
        return ReorderableDelayedDragStartListener(
          key: ValueKey(id),
          index: i,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              children: [
                Icon(icono, color: c.textoSecundario),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(titulo, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                      Text(detalle, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
                    ],
                  ),
                ),
                ReorderableDragStartListener(
                  index: i,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(Symbols.drag_indicator_rounded, color: c.textoSecundario, semanticLabel: 'Arrastrar $titulo'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// "Añadir": bloque o carpeta, temas, archivos o una foto.
Future<void> _menuAnadir(BuildContext context, WidgetRef ref, Sitio aqui) => menuOpciones(
      context,
      titulo: 'Añadir',
      opciones: [
        if (aqui.temaId == null)
          OpcionMenu(
            Symbols.create_new_folder_rounded,
            aqui.carpetaId == null ? 'Bloque o carpeta' : 'Carpeta dentro de esta',
            () => crearCarpeta(context, ref, asignaturaId: aqui.asignaturaId!, padreId: aqui.carpetaId),
          ),
        if (aqui.temaId == null)
          OpcionMenu(Symbols.playlist_add_rounded, 'Temas', subtitulo: 'Puedes pegarlos todos de golpe, uno por línea', () {
            final asignatura = ref.read(horarioProvider).asignatura(aqui.asignaturaId!);
            mostrarAnadirTemas(context, asignatura, carpetaId: aqui.carpetaId);
          }),
        OpcionMenu(Symbols.upload_file_rounded, 'Archivos', subtitulo: 'PDF, fotos, documentos, presentaciones...',
            () => subirArchivos(context, ref, sitio: aqui)),
        if (tieneCamara) OpcionMenu(Symbols.photo_camera_rounded, 'Hacer una foto', () => hacerFoto(context, ref, sitio: aqui)),
      ],
    );

class _Vacio extends StatelessWidget {
  const _Vacio({required this.texto, required this.alAnadir, this.alNuevoTema, this.alSubir});

  final String texto;
  final VoidCallback alAnadir;
  final VoidCallback? alNuevoTema;
  final VoidCallback? alSubir;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          Icon(Symbols.folder_open_rounded, size: 48, color: c.textoSecundario.withValues(alpha: 0.6)),
          const SizedBox(height: 10),
          Text(texto, textAlign: TextAlign.center, style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario)),
          const SizedBox(height: 12),
          if (alNuevoTema != null || alSubir != null)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (alNuevoTema != null)
                  FilledButton.icon(onPressed: alNuevoTema, icon: const Icon(Symbols.add_rounded), label: const Text('Nuevo tema')),
                if (alSubir != null)
                  OutlinedButton.icon(onPressed: alSubir, icon: const Icon(Symbols.upload_file_rounded), label: const Text('Subir archivos')),
              ],
            )
          else
            OutlinedButton.icon(onPressed: alAnadir, icon: const Icon(Symbols.add_rounded), label: const Text('Añadir')),
        ],
      ),
    );
  }
}

/// Un bloque o carpeta en la lista.
class FilaCarpeta extends StatelessWidget {
  const FilaCarpeta({
    super.key,
    required this.carpeta,
    required this.colorId,
    required this.temas,
    required this.archivos,
    required this.alTocar,
    required this.alPulsarLargo,
  });

  final Carpeta carpeta;
  final String colorId;
  final int temas;
  final int archivos;
  final VoidCallback alTocar;
  final VoidCallback alPulsarLargo;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final color = c.asignatura(colorId);
    return InkWell(
      onTap: alTocar,
      onLongPress: alPulsarLargo,
      onSecondaryTap: alPulsarLargo,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(color: color.fondo, borderRadius: BorderRadius.circular(12)),
              child: Icon(Symbols.folder_rounded, fill: 1, color: color.texto, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(carpeta.nombre, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                  Text(
                    [
                      temas == 1 ? '1 tema' : '$temas temas',
                      archivos == 1 ? '1 archivo' : '$archivos archivos',
                    ].join(' · '),
                    style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Opciones',
              onPressed: alPulsarLargo,
              icon: Icon(Symbols.more_vert_rounded, color: c.textoSecundario),
            ),
          ],
        ),
      ),
    );
  }
}

/// Un tema en la lista: su estado de estudio y cuántos archivos tiene.
class FilaTema extends ConsumerWidget {
  const FilaTema({
    super.key,
    required this.tema,
    required this.hoy,
    required this.alTocar,
    required this.alPulsarLargo,
    this.archivos = 0,
    this.alAnadirArchivos,
  });

  final Tema tema;
  final DateTime hoy;
  final int archivos;
  final VoidCallback alTocar;
  final VoidCallback alPulsarLargo;

  /// Si no es null, un botón para subir archivos a este tema.
  final VoidCallback? alAnadirArchivos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final t = tema;
    final repo = ref.read(repositorioProvider);
    final toca = t.tocaRepasar(hoy);
    final (icono, colorIcono, relleno) = switch (t.estado) {
      EstadoTema.pendiente => (Symbols.radio_button_unchecked_rounded, c.textoSecundario, 0.0),
      EstadoTema.estudiado => (Symbols.check_circle_rounded, c.acentoTexto, 0.0),
      EstadoTema.repasado => (Symbols.verified_rounded, c.acentoTexto, 1.0),
    };
    final estado = switch (t.estado) {
      EstadoTema.pendiente => 'Sin empezar',
      EstadoTema.estudiado when toca => 'Toca el ${t.siguienteRepaso} (${_cuandoRepaso(t.proximoRepaso!, hoy)})',
      EstadoTema.estudiado => '${t.siguienteRepaso} ${_cuandoRepaso(t.proximoRepaso!, hoy)}',
      EstadoTema.repasado => 'Dominado',
    };

    return InkWell(
      onTap: alTocar,
      onLongPress: alPulsarLargo,
      onSecondaryTap: alPulsarLargo,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(
          children: [
            Icon(icono, color: colorIcono, fill: relleno),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(t.titulo, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                  Text(
                    [estado, if (archivos > 0) archivos == 1 ? '1 archivo' : '$archivos archivos'].join(' · '),
                    style: context.textos.bodySmall!.copyWith(
                      color: toca ? c.acentoTexto : c.textoSecundario,
                      fontWeight: toca ? FontWeight.w700 : null,
                    ),
                  ),
                ],
              ),
            ),
            if (alAnadirArchivos != null)
              IconButton(
                tooltip: 'Añadir archivos a «${t.titulo}»',
                visualDensity: VisualDensity.compact,
                onPressed: alAnadirArchivos,
                icon: Icon(Symbols.upload_file_rounded, size: 20, color: c.textoSecundario),
              ),
            if (t.estado == EstadoTema.pendiente)
              TextButton(onPressed: () => repo.guardarTema(t.marcarEstudiado(hoy)), child: const Text('Estudiado'))
            else if (toca)
              FilledButton.tonal(onPressed: () => registrarRepaso(context, ref, t), child: const Text('Repasado')),
          ],
        ),
      ),
    );
  }
}

/// Un archivo en la lista: su icono, nombre, páginas y por dónde vas.
class FilaArchivo extends ConsumerWidget {
  const FilaArchivo({super.key, required this.archivo, this.conSitio = false});

  final Archivo archivo;

  /// Enseñar dónde está (en "Seguir leyendo" o al buscar).
  final bool conSitio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final a = archivo;
    final leyendo = a.tipo == TipoArchivo.pdf && a.abiertoEn != null && (a.paginas ?? 0) > 1;
    final detalle = [
      if (leyendo) 'pág. ${a.ultimaPagina} de ${a.paginas}' else a.detalle,
      if (conSitio) nombreSitio(ref, Sitio(asignaturaId: a.asignaturaId, carpetaId: a.carpetaId, temaId: a.temaId)),
    ].join(' · ');
    return InkWell(
      onTap: () => abrirArchivo(context, ref, a),
      onLongPress: () => opcionesArchivo(context, ref, a),
      onSecondaryTap: () => opcionesArchivo(context, ref, a),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 8, 4, 8),
        child: Row(
          children: [
            IconoArchivo(tipo: a.tipo),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
                  ),
                  Text(
                    detalle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                  ),
                  if (leyendo) ...[
                    const SizedBox(height: 4),
                    BarraProgreso(valor: a.ultimaPagina / a.paginas!, color: c.acentoTexto, fondo: c.superficie2),
                  ],
                ],
              ),
            ),
            IconButton(
              tooltip: 'Opciones',
              onPressed: () => opcionesArchivo(context, ref, a),
              icon: Icon(Symbols.more_vert_rounded, color: c.textoSecundario),
            ),
          ],
        ),
      ),
    );
  }
}

/// Icono de un tipo de archivo en un cuadradito de color.
class IconoArchivo extends StatelessWidget {
  const IconoArchivo({super.key, required this.tipo, this.lado = 40});

  final TipoArchivo tipo;
  final double lado;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    // Cada tipo con su tarjeta tonal (los PDF en coral, las fotos en cielo...).
    final tonal = switch (tipo) {
      TipoArchivo.pdf => 'coral',
      TipoArchivo.imagen => 'cielo',
      TipoArchivo.documento => 'lavanda',
      TipoArchivo.presentacion => 'melocoton',
      TipoArchivo.hoja => 'menta',
      TipoArchivo.audio || TipoArchivo.video => 'orquidea',
      _ => 'arena',
    };
    final par = c.asignatura('tonal:$tonal');
    return Container(
      width: lado,
      height: lado,
      decoration: BoxDecoration(color: par.fondo, borderRadius: BorderRadius.circular(lado * 0.3)),
      child: Icon(tipo.icono, color: par.texto, size: lado * 0.55, fill: 1),
    );
  }
}

/// Un tema: su estado de estudio, sus archivos y sus acciones.
class TemaPage extends ConsumerWidget {
  const TemaPage({super.key, required this.temaId});

  final String temaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arbol = ref.watch(arbolApuntesProvider);
    final tema = arbol.tema(temaId);
    final hoy = ref.watch(hoyProvider);
    final c = context.colores;
    if (tema == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Este tema ya no existe.')));
    }
    final asignatura = ref.watch(horarioProvider).asignatura(tema.asignaturaId);
    final color = c.asignatura(asignatura.colorId);
    final archivos = ordenarArchivos(arbol.archivosDelTema(tema.id), ref.watch(ordenArchivosProvider));
    final repo = ref.read(repositorioProvider);
    final aqui = Sitio(asignaturaId: tema.asignaturaId, carpetaId: tema.carpetaId, temaId: tema.id);
    final toca = tema.tocaRepasar(hoy);

    return Scaffold(
      appBar: AppBar(
        title: Text(tema.titulo, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            tooltip: 'Compartir con otros alumnos',
            onPressed: () => compartirApuntes(context, ref, asignatura: asignatura, temaId: tema.id),
            icon: const Icon(Symbols.share_rounded),
          ),
          IconButton(
            tooltip: 'Estudiar con Pomodoro',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => PomodoroPage(asignatura: asignatura)),
            ),
            icon: const Icon(Symbols.timer_rounded),
          ),
          IconButton(
            tooltip: 'Opciones del tema',
            onPressed: () => opcionesTema(context, ref, tema, hoy: hoy, desdeSuPagina: true),
            icon: const Icon(Symbols.more_vert_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _menuAnadir(context, ref, aqui),
        icon: const Icon(Symbols.upload_file_rounded),
        label: const Text('Añadir archivos'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 10, left: 4),
            child: Text(
              nombreSitio(ref, Sitio(asignaturaId: tema.asignaturaId, carpetaId: tema.carpetaId)),
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
          ),
          Tarjeta(
            color: color.fondo,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tema.estado.nombre, style: context.textos.labelLarge!.copyWith(color: color.texto)),
                const SizedBox(height: 4),
                Text(
                  switch (tema.estado) {
                    EstadoTema.pendiente => 'Cuando lo estudies, márcalo y te recordaré repasarlo.',
                    EstadoTema.estudiado when toca => 'Hoy toca el ${tema.siguienteRepaso}.',
                    EstadoTema.estudiado =>
                      'El ${tema.siguienteRepaso}, ${_cuandoRepaso(tema.proximoRepaso!, hoy)}.',
                    EstadoTema.repasado => '¡Dominado! Ya has hecho sus tres repasos.',
                  },
                  style: context.textos.titleMedium!.copyWith(color: color.texto),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (tema.estado == EstadoTema.pendiente)
                      FilledButton.icon(
                        onPressed: () => repo.guardarTema(tema.marcarEstudiado(hoy)),
                        icon: const Icon(Symbols.check_rounded),
                        label: const Text('Lo he estudiado'),
                      )
                    else if (toca)
                      FilledButton.icon(
                        onPressed: () => registrarRepaso(context, ref, tema),
                        icon: const Icon(Symbols.check_rounded),
                        label: const Text('Ya lo he repasado'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (archivos.isEmpty) const TituloSeccion('Archivos') else CabeceraArchivos(cuantos: archivos.length),
          if (archivos.isEmpty)
            _Vacio(
              texto: 'Guarda aquí los PDF, fotos de la pizarra o presentaciones de este tema.',
              alAnadir: () => _menuAnadir(context, ref, aqui),
            )
          else
            Tarjeta(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final (i, a) in archivos.indexed) AparecerEnLista(indice: i, child: FilaArchivo(archivo: a)),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
