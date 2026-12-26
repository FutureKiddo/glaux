// Asignaturas (Glaux): todo gira alrededor de cada asignatura. La lista con su color,
// su media, sus temas y lo próximo; y la página de cada una con sus apuntes, sus notas,
// sus exámenes y tareas y el botón para ponerse a estudiarla.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../comunes/expresivo.dart';
import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../apuntes/acciones.dart' show subirArchivos;
import '../apuntes/apuntes_page.dart' show PorOrdenarPage;
import '../apuntes/apuntes_provider.dart';
import '../apuntes/carpeta_page.dart' show CarpetaPage, FilaArchivo;
import '../apuntes/compartir_apuntes.dart' show recibirApuntes;
import '../avisos/planificador.dart' show hoyProvider;
import '../estudiar/pestana_estudiar.dart' show BarraBuscarApuntes;
import '../examenes/editor_tarea.dart';
import '../examenes/examenes_provider.dart';
import '../examenes/modelos.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import '../hoy/hub_hoy.dart' show BarraMarmol, EtiquetaMarmol;
import '../notas/asignatura_notas_page.dart';
import '../notas/modelos.dart';
import '../notas/notas_page.dart';
import '../notas/notas_provider.dart';
import '../pomodoro/pomodoro_page.dart';
import '../pomodoro/pomodoro_provider.dart';
import '../temario/modelos.dart';
import 'diario_clase.dart';

/// El color de una asignatura tiñendo un panel gris (estilo Mármol).
Color panelTenido(ColoresComfy c, String colorId, {double fuerza = 0.13}) =>
    Color.alphaBlend(c.asignatura(colorId).marca.withValues(alpha: fuerza), c.superficie);

/// La sección Asignaturas.
class AsignaturasPage extends ConsumerWidget {
  const AsignaturasPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final asignaturas = ref.watch(horarioProvider).asignaturas;
    final arbol = ref.watch(arbolApuntesProvider);
    final recientes = ref.watch(recientesProvider);
    final porOrdenar = arbol.porOrdenar;
    final notas = ref.watch(notasProvider);
    final medias = mediasPorAsignatura(notas);
    final general = mediaGeneral(notas);
    final objetivo = ref.watch(mediaObjetivoProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => subirArchivos(context, ref),
        icon: const Icon(Symbols.upload_file_rounded),
        label: const Text('Subir archivos'),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 8, 20, 110 + MediaQuery.paddingOf(context).bottom),
          children: [
            Text('Asignaturas', style: textoGrande(context).copyWith(fontSize: 38)),
            const SizedBox(height: 14),
            Row(
              children: [
                const Expanded(child: BarraBuscarApuntes()),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: 'Recibir apuntes de un compañero',
                  onPressed: () => recibirApuntes(context, ref),
                  icon: const Icon(Symbols.move_to_inbox_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Las notas de todo el curso (evaluaciones, boletín, EBAU...).
            Tarjeta(
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PaginaNotas())),
              padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const EtiquetaMarmol('Media del curso'),
                        const SizedBox(height: 4),
                        Text(
                          general == null ? 'Sin notas aún' : numero(general),
                          style: textoGrande(context).copyWith(fontSize: general == null ? 24 : 34),
                        ),
                        if (objetivo != null)
                          Text(
                            'Tu objetivo: ${numero(objetivo)}',
                            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                          ),
                      ],
                    ),
                  ),
                  Text('Notas', style: context.textos.labelLarge),
                  Icon(Symbols.chevron_right_rounded, color: c.textoSecundario),
                ],
              ),
            ),
            if (porOrdenar.isNotEmpty) ...[
              const SizedBox(height: 10),
              Tarjeta(
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                onTap: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PorOrdenarPage())),
                child: Row(
                  children: [
                    Icon(Symbols.inbox_rounded, color: c.texto),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        porOrdenar.length == 1 ? '1 archivo por ordenar' : '${porOrdenar.length} archivos por ordenar',
                        style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Icon(Symbols.chevron_right_rounded, color: c.textoSecundario),
                  ],
                ),
              ),
            ],
            if (recientes.isNotEmpty) ...[
              const SizedBox(height: 22),
              const EtiquetaMarmol('Seguir leyendo'),
              const SizedBox(height: 8),
              Tarjeta(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [for (final a in recientes.take(3)) FilaArchivo(archivo: a, conSitio: true)]),
              ),
            ],
            const SizedBox(height: 22),
            const EtiquetaMarmol('Tus asignaturas'),
            const SizedBox(height: 8),
            if (asignaturas.isEmpty)
              Text(
                'Primero crea tus asignaturas en Semana › Horario. Después tendrás aquí sus apuntes, '
                'sus notas y sus exámenes.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
            LayoutBuilder(
              builder: (context, limites) {
                final columnas = limites.maxWidth >= 680 ? 2 : 1;
                final ancho = (limites.maxWidth - 10 * (columnas - 1)) / columnas;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final a in asignaturas)
                      SizedBox(
                        width: ancho,
                        child: _TarjetaAsignatura(asignatura: a, media: medias[a.id]),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Una asignatura en la lista: su color tiñe la tarjeta.
class _TarjetaAsignatura extends ConsumerWidget {
  const _TarjetaAsignatura({required this.asignatura, required this.media});

  final Asignatura asignatura;
  final double? media;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final a = asignatura;
    final arbol = ref.watch(arbolApuntesProvider);
    final p = ProgresoTemario.de(arbol.temasBajo(a.id));
    final archivos = arbol.archivosBajo(a.id);
    final hoy = ref.watch(hoyProvider);
    final examen = _proximoExamen(ref.watch(tareasProvider), a.id, hoy);
    final detalles = [
      p.total == 0 ? 'sin temas' : '${p.estudiados}/${p.total} temas',
      if (archivos > 0) archivos == 1 ? '1 archivo' : '$archivos archivos',
      if (examen != null) 'examen ${fechaRelativa(examen.fecha!, hoy)}',
    ];
    return Tarjeta(
      color: panelTenido(c, a.colorId),
      padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AsignaturaPage(asignatura: a))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        PuntoAsignatura(a.colorId, tamano: 9),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            a.nombre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textos.titleMedium!.copyWith(fontSize: 19, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(detalles.join(' · '), style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
                  ],
                ),
              ),
              if (media != null) ...[
                const SizedBox(width: 10),
                Text(numero(media!), style: textoGrande(context).copyWith(fontSize: 26)),
              ],
            ],
          ),
          if (p.total > 0) ...[
            const SizedBox(height: 12),
            BarraMarmol(valor: p.fraccion, color: c.asignatura(a.colorId).marca),
          ],
        ],
      ),
    );
  }
}

Tarea? _proximoExamen(List<Tarea> tareas, String asignaturaId, DateTime hoy) {
  final lista = [
    for (final t in tareas)
      if (!t.hecha &&
          t.tipo == TipoTarea.examen &&
          t.asignaturaId == asignaturaId &&
          t.fecha != null &&
          diasEntre(hoy, t.fecha!) >= 0)
        t,
  ]..sort((a, b) => a.fecha!.compareTo(b.fecha!));
  return lista.firstOrNull;
}

/// Las notas de todo el curso en su propia página (antes era la pestaña Estudiar › Notas).
class PaginaNotas extends StatelessWidget {
  const PaginaNotas({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Notas')),
    body: const NotasPage(),
  );
}

// ---------------------------------------------------------------- una asignatura

/// Todo lo de una asignatura: estudiarla, sus apuntes, sus notas y lo que tiene pendiente.
class AsignaturaPage extends ConsumerWidget {
  const AsignaturaPage({super.key, required this.asignatura});

  final Asignatura asignatura;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    // Por si se cambia el nombre o el color mientras está abierta.
    final a = ref.watch(horarioProvider).asignaturas.where((x) => x.id == asignatura.id).firstOrNull ?? asignatura;
    final colores = c.asignatura(a.colorId);
    final hoy = ref.watch(hoyProvider);
    final notas = [
      for (final n in ref.watch(notasProvider))
        if (n.asignaturaId == a.id) n,
    ];
    final media = mediaPonderada(notas);
    final arbol = ref.watch(arbolApuntesProvider);
    final p = ProgresoTemario.de(arbol.temasBajo(a.id));
    final bloques = arbol.carpetasEn(a.id, null).length;
    final archivos = arbol.archivosBajo(a.id);
    final minutos = ref.watch(estadisticasProvider).porAsignatura.where((e) => e.$1 == a.id).firstOrNull?.$2 ?? 0;
    final pendientes = [
      for (final t in ref.watch(tareasProvider))
        if (!t.hecha && t.asignaturaId == a.id) t,
    ]..sort((x, y) => (x.fecha ?? DateTime(9999)).compareTo(y.fecha ?? DateTime(9999)));
    // La evaluación en la que va: la última con notas (si no hay, la primera).
    final evaluacion = notas.fold(1, (m, n) => n.evaluacion > m ? n.evaluacion : m);

    return Scaffold(
      body: FondoAurora(
        principal: colores.marca,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(pinned: true, backgroundColor: fondoBarraArriba(c)),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(20, 0, 20, 32 + MediaQuery.paddingOf(context).bottom),
              sliver: SliverList.list(
                children: [
                  Row(
                    children: [
                      PuntoAsignatura(a.colorId, tamano: 10),
                      const SizedBox(width: 8),
                      const EtiquetaMarmol('Asignatura'),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(a.nombre, style: textoGrande(context).copyWith(fontSize: 40, height: 1.05)),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (media != null)
                        Pildora(icono: Symbols.school_rounded, texto: 'Media ${numero(media)}', fondo: c.superficie),
                      Pildora(
                        icono: Symbols.timer_rounded,
                        texto: minutos == 0 ? 'Nada esta semana' : '$minutos min esta semana',
                        fondo: c.superficie,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(58)),
                    onPressed: () =>
                        Navigator.of(context)
                            .push(MaterialPageRoute<void>(builder: (_) => PomodoroPage(asignatura: a))),
                    icon: const Icon(Symbols.play_arrow_rounded, fill: 1),
                    label: Text('Estudiar ${a.nombre}', maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  const SizedBox(height: 18),
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _Bloque(
                            icono: Symbols.folder_open_rounded,
                            titulo: 'Apuntes',
                            detalle: [
                              if (bloques > 0) bloques == 1 ? '1 bloque' : '$bloques bloques',
                              p.total == 0 ? 'sin temas' : '${p.estudiados}/${p.total} temas',
                              if (archivos > 0) archivos == 1 ? '1 archivo' : '$archivos archivos',
                            ].join(' · '),
                            progreso: p.total == 0 ? null : p.fraccion,
                            color: colores.marca,
                            alTocar: () =>
                                Navigator.of(context)
                                    .push(MaterialPageRoute<void>(builder: (_) => CarpetaPage(asignatura: a))),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _Bloque(
                            icono: Symbols.school_rounded,
                            titulo: 'Notas',
                            detalle: notas.isEmpty
                                ? 'Sin notas aún'
                                : '${notas.length} ${notas.length == 1 ? 'nota' : 'notas'}${media == null ? '' : ' · media ${numero(media)}'}',
                            alTocar: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => AsignaturaNotasPage(asignatura: a, evaluacion: evaluacion),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  BloqueDiarioClase(asignatura: a),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(child: EtiquetaMarmol('Exámenes y tareas')),
                      TextButton.icon(
                        onPressed: () => mostrarEditorTarea(context),
                        icon: const Icon(Symbols.add_rounded, size: 20),
                        label: const Text('Añadir'),
                      ),
                    ],
                  ),
                  if (pendientes.isEmpty)
                    Text(
                      'Nada pendiente de ${a.nombre}.',
                      style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                    ),
                  if (pendientes.isNotEmpty)
                    Tarjeta(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Column(
                        children: [for (final t in pendientes) _FilaPendiente(tarea: t, hoy: hoy)],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Un bloque de la página de la asignatura (Apuntes, Notas).
class _Bloque extends StatelessWidget {
  const _Bloque({
    required this.icono,
    required this.titulo,
    required this.detalle,
    required this.alTocar,
    this.progreso,
    this.color,
  });

  final IconData icono;
  final String titulo;
  final String detalle;
  final VoidCallback alTocar;
  final double? progreso;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Tarjeta(
      onTap: alTocar,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icono, color: c.texto, size: 24),
          const SizedBox(height: 14),
          Text(titulo, style: context.textos.titleMedium!.copyWith(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text(detalle, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
          if (progreso != null) ...[
            const Spacer(),
            const SizedBox(height: 12),
            BarraMarmol(valor: progreso!, color: color),
          ],
        ],
      ),
    );
  }
}

/// Un examen o tarea de la asignatura (al tocarlo se edita; la casilla lo marca como hecho).
class _FilaPendiente extends ConsumerWidget {
  const _FilaPendiente({required this.tarea, required this.hoy});

  final Tarea tarea;
  final DateTime hoy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final t = tarea;
    return ListTile(
      contentPadding: const EdgeInsets.only(left: 6, right: 16),
      leading: Checkbox(
        value: false,
        onChanged: (_) async {
          final repo = ref.read(repositorioProvider);
          final mensajero = ScaffoldMessenger.of(context);
          await repo.marcarHecha(t.id, true);
          mensajero
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text('Hecha: ${t.titulo}'),
                persist: false,
                action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.marcarHecha(t.id, false)),
              ),
            );
        },
      ),
      title: Text(t.titulo, maxLines: 2, overflow: TextOverflow.ellipsis),
      subtitle: Text([t.tipo.nombre, if (t.fecha != null) fechaRelativa(t.fecha!, hoy)].join(' · ')),
      trailing: Icon(t.tipo.icono, color: c.textoSecundario, size: 20),
      onTap: () => mostrarEditorTarea(context, tarea: t),
    );
  }
}
