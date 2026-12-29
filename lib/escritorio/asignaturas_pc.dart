// Asignaturas en el ordenador, en tres paneles: tus asignaturas a la izquierda; en el centro, la
// elegida con sus temas y sus archivos; y a la derecha, el archivo abierto (el PDF se lee ahí
// mismo, sin tapar la lista). Con la ventana más estrecha, el archivo se abre encima.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../comunes/componentes.dart' show PuntoAsignatura;
import '../comunes/glaux.dart';
import '../core/formato.dart';
import '../features/apuntes/acciones.dart';
import '../features/apuntes/apuntes_page.dart' show PorOrdenarPage;
import '../features/apuntes/apuntes_provider.dart';
import '../features/apuntes/archivos.dart';
import '../features/apuntes/carpeta_page.dart' show CarpetaPage, FilaArchivo, FilaTema;
import '../features/apuntes/compartir_apuntes.dart' show recibirApuntes;
import '../features/apuntes/modelos.dart';
import '../features/apuntes/visores.dart';
import '../features/asignaturas/asignaturas_page.dart' show AsignaturaPage, PaginaNotas, panelTenido;
import '../features/avisos/planificador.dart' show hoyProvider;
import '../features/examenes/examenes_provider.dart';
import '../features/examenes/modelos.dart';
import '../features/horario/horario_provider.dart';
import '../features/horario/modelos.dart';
import '../features/hoy/hub_hoy.dart' show BarraMarmol, EtiquetaMarmol;
import '../features/notas/asignatura_notas_page.dart';
import '../features/notas/modelos.dart';
import '../features/notas/notas_provider.dart';
import '../features/pomodoro/pomodoro_page.dart';
import '../features/temario/modelos.dart';
import '../navegacion.dart';
import '../theme/colores_comfy.dart';
import '../theme/marmol.dart';
import 'paleta.dart' show BuscadorPc;
import 'pc.dart';

/// Lo elegido en Asignaturas (en el ordenador): la asignatura, el tema y el archivo abierto.
typedef EleccionPc = ({String? asignatura, String? tema, ({Archivo archivo, int? pagina, String? buscar})? abierto});

class EleccionPcNotifier extends Notifier<EleccionPc> {
  @override
  EleccionPc build() => (asignatura: null, tema: null, abierto: null);

  void asignatura(String id) => state = (asignatura: id, tema: null, abierto: state.abierto);

  void tema(String? id) => state = (asignatura: state.asignatura, tema: id, abierto: state.abierto);

  void abrir(Archivo a, {int? pagina, String? buscar}) =>
      state = (asignatura: state.asignatura, tema: state.tema, abierto: (archivo: a, pagina: pagina, buscar: buscar));

  void cerrar() => state = (asignatura: state.asignatura, tema: state.tema, abierto: null);
}

final eleccionPcProvider = NotifierProvider<EleccionPcNotifier, EleccionPc>(EleccionPcNotifier.new);

/// Va a Asignaturas con [asignaturaId] elegida (desde el buscador, Ctrl+K).
void elegirAsignaturaPc(BuildContext context, WidgetRef ref, String asignaturaId) {
  ref.read(eleccionPcProvider.notifier).asignatura(asignaturaId);
  abrirSeccion(context, ref, Seccion.asignaturas);
}

class AsignaturasPc extends ConsumerWidget {
  const AsignaturasPc({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asignaturas = ref.watch(horarioProvider).asignaturas;
    final eleccion = ref.watch(eleccionPcProvider);
    // La elegida (si no hay ninguna, o ya no existe, la primera).
    final elegida = asignaturas.where((a) => a.id == eleccion.asignatura).firstOrNull ?? asignaturas.firstOrNull;
    return LayoutBuilder(
      builder: (context, caja) {
        final tres = caja.maxWidth >= kAnchoPcTres;
        final centro = elegida == null
            ? const _SinAsignaturas()
            : AbrirEnPanel(
                // Con tres paneles, los archivos se leen en el de la derecha; si no, encima.
                abrir: tres ? ref.read(eleccionPcProvider.notifier).abrir : _abrirEncima(context),
                child: _Asignatura(asignatura: elegida, temaId: eleccion.tema),
              );
        return Padding(
          padding: const EdgeInsets.fromLTRB(28, 18, 28, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CabeceraPc(
                titulo: 'Asignaturas',
                acciones: [
                  SizedBox(width: tres ? 380 : 300, child: const BuscadorPc()),
                  BotonPc(
                    texto: 'Subir archivos',
                    icono: Symbols.upload_file_rounded,
                    tecla: 'Ctrl O',
                    estilo: EstiloBotonPc.olivo,
                    alTocar: () => subirArchivos(
                      context,
                      ref,
                      sitio: elegida == null ? null : Sitio(asignaturaId: elegida.id, temaId: eleccion.tema),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: 260, child: _ListaAsignaturas(elegida: elegida?.id)),
                    const SizedBox(width: 14),
                    if (tres) SizedBox(width: (caja.maxWidth * 0.37).clamp(424.0, 480.0), child: centro) else Expanded(child: centro),
                    if (tres) ...[const SizedBox(width: 14), Expanded(child: _Lector(abierto: eleccion.abierto))],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Sin panel a la derecha: el archivo se abre encima, como siempre.
  void Function(Archivo a, {int? pagina, String? buscar}) _abrirEncima(BuildContext context) =>
      (a, {pagina, buscar}) => _abrirLector(context, a, pagina: pagina, buscar: buscar);
}

/// Abre [a] encima (en grande).
Future<void> _abrirLector(BuildContext context, Archivo a, {int? pagina, String? buscar}) async {
  final container = ProviderScope.containerOf(context);
  final f = await container.read(servicioArchivosProvider).fichero(a);
  if (!context.mounted) return;
  final pagina0 = switch (a.tipo) {
    TipoArchivo.pdf => VisorPdfPage(archivo: a, ruta: f.path, pagina: pagina, buscar: buscar),
    TipoArchivo.imagen => VisorImagenPage(archivo: a, ruta: f.path),
    _ => VisorTextoPage(archivo: a, ruta: f.path),
  };
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => pagina0));
}

// ---------------------------------------------------------------- izquierda

class _ListaAsignaturas extends ConsumerWidget {
  const _ListaAsignaturas({required this.elegida});

  final String? elegida;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final asignaturas = ref.watch(horarioProvider).asignaturas;
    final notas = ref.watch(notasProvider);
    final medias = mediasPorAsignatura(notas);
    final general = mediaGeneral(notas);
    final porOrdenar = ref.watch(arbolApuntesProvider).porOrdenar;
    return PanelG(
      padding: const EdgeInsets.fromLTRB(10, 14, 10, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PaginaNotas())),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
              child: EtiquetaMarmol(general == null ? 'Tus asignaturas' : 'Media del curso · ${numero(general)}'),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                for (final a in asignaturas)
                  _FilaAsignatura(
                    asignatura: a,
                    media: medias[a.id],
                    elegida: a.id == elegida,
                    alTocar: () => ref.read(eleccionPcProvider.notifier).asignatura(a.id),
                  ),
              ],
            ),
          ),
          if (porOrdenar.isNotEmpty)
            _FilaBoton(
              icono: Symbols.inbox_rounded,
              texto: porOrdenar.length == 1 ? '1 archivo por ordenar' : '${porOrdenar.length} por ordenar',
              alTocar: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PorOrdenarPage())),
            ),
          _FilaBoton(icono: Symbols.move_to_inbox_rounded, texto: 'Recibir apuntes', alTocar: () => recibirApuntes(context, ref)),
          if (asignaturas.isEmpty)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                'Crea tus asignaturas en Semana › Horario.',
                style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilaAsignatura extends StatelessWidget {
  const _FilaAsignatura({required this.asignatura, required this.media, required this.elegida, required this.alTocar});

  final Asignatura asignatura;
  final double? media;
  final bool elegida;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: elegida ? Marmol.panel3 : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
            child: Row(
              children: [
                PuntoAsignatura(asignatura.colorId, tamano: 9),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    asignatura.nombre,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textos.bodyLarge!.copyWith(fontWeight: elegida ? FontWeight.w800 : FontWeight.w600),
                  ),
                ),
                if (media != null)
                  Text(
                    numero(media!),
                    style: context.textos.labelLarge!.copyWith(
                      color: elegida ? c.asignatura(asignatura.colorId).marca : c.textoSecundario,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FilaBoton extends StatelessWidget {
  const _FilaBoton({required this.icono, required this.texto, required this.alTocar});

  final IconData icono;
  final String texto;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: alTocar,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(icono, size: 20, color: c.textoSecundario),
            const SizedBox(width: 10),
            Expanded(child: Text(texto, style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario))),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- centro

class _SinAsignaturas extends StatelessWidget {
  const _SinAsignaturas();

  @override
  Widget build(BuildContext context) => PanelG(
    child: Center(
      child: Text(
        'Primero crea tus asignaturas en Semana › Horario. Después tendrás aquí sus temas y sus apuntes.',
        textAlign: TextAlign.center,
        style: context.textos.bodyLarge!.copyWith(color: context.colores.textoSecundario),
      ),
    ),
  );
}

/// La asignatura elegida: su media, lo que ha avanzado, estudiarla, sus temas y los archivos.
class _Asignatura extends ConsumerWidget {
  const _Asignatura({required this.asignatura, required this.temaId});

  final Asignatura asignatura;
  final String? temaId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final a = asignatura;
    final hoy = ref.watch(hoyProvider);
    final arbol = ref.watch(arbolApuntesProvider);
    final temas = arbol.temasBajo(a.id);
    final p = ProgresoTemario.de(temas);
    final tema = temas.where((t) => t.id == temaId).firstOrNull;
    final notas = [for (final n in ref.watch(notasProvider)) if (n.asignaturaId == a.id) n];
    final media = mediaPonderada(notas);
    final examen = [
      for (final t in ref.watch(tareasProvider))
        if (!t.hecha && t.tipo == TipoTarea.examen && t.asignaturaId == a.id && t.fecha != null && diasEntre(hoy, t.fecha!) >= 0) t,
    ]..sort((x, y) => x.fecha!.compareTo(y.fecha!));
    final detalle = [
      if (media != null) 'Media ${numero(media)}',
      if (examen.isNotEmpty) 'examen ${fechaRelativa(examen.first.fecha!, hoy)}',
      p.total == 0 ? 'sin temas' : '${p.estudiados} de ${p.total} temas',
    ].join(' · ');
    // Los archivos: los del tema elegido o, sin tema, los que están sueltos en la asignatura.
    final archivos = tema == null ? arbol.archivosEn(a.id, null) : arbol.archivosDelTema(tema.id);
    final carpetas = arbol.carpetasEn(a.id, null);
    final evaluacion = notas.fold(1, (m, n) => n.evaluacion > m ? n.evaluacion : m);

    return PanelG(
      color: panelTenido(c, a.colorId, fuerza: 0.07),
      padding: EdgeInsets.zero,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        children: [
          Text(a.nombre, maxLines: 2, overflow: TextOverflow.ellipsis, style: tituloG(context, 34, color: c.asignatura(a.colorId).marca)),
          const SizedBox(height: 4),
          EtiquetaG(detalle),
          if (p.total > 0) ...[const SizedBox(height: 12), BarraMarmol(valor: p.fraccion, color: c.asignatura(a.colorId).marca)],
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              BotonPc(
                texto: 'Estudiar',
                icono: Symbols.play_arrow_rounded,
                estilo: EstiloBotonPc.olivo,
                alto: 42,
                alTocar: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => PomodoroPage(asignatura: a))),
              ),
              BotonPc(
                texto: 'Notas',
                estilo: EstiloBotonPc.gris,
                alto: 42,
                alTocar: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => AsignaturaNotasPage(asignatura: a, evaluacion: evaluacion)),
                ),
              ),
              BotonPc(
                texto: 'Diario y tareas',
                estilo: EstiloBotonPc.gris,
                alto: 42,
                alTocar: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => AsignaturaPage(asignatura: a))),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              const Expanded(child: EtiquetaMarmol('Temas')),
              if (carpetas.isNotEmpty)
                TextButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CarpetaPage(asignatura: a))),
                  child: Text(carpetas.length == 1 ? 'Ver el bloque' : 'Ver los ${carpetas.length} bloques'),
                ),
            ],
          ),
          const SizedBox(height: 6),
          if (temas.isEmpty)
            EtiquetaG('Sin temas todavía. Añádelos desde «Diario y tareas» o en sus apuntes.', maxLineas: 2),
          for (final t in temas)
            Container(
              margin: const EdgeInsets.only(bottom: 2),
              decoration: BoxDecoration(
                color: t.id == tema?.id ? Marmol.panel3 : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              clipBehavior: Clip.antiAlias,
              child: FilaTema(
                tema: t,
                hoy: hoy,
                archivos: arbol.archivosDelTema(t.id).length,
                // Otra vez en el mismo: se vuelve a los archivos sueltos de la asignatura.
                alTocar: () => ref.read(eleccionPcProvider.notifier).tema(t.id == tema?.id ? null : t.id),
                alPulsarLargo: () => opcionesTema(context, ref, t, hoy: hoy),
              ),
            ),
          const SizedBox(height: 18),
          EtiquetaMarmol(tema == null ? 'Archivos de ${a.nombre}' : 'Archivos de «${tema.titulo}»'),
          const SizedBox(height: 6),
          for (final x in archivos) FilaArchivo(archivo: x),
          const SizedBox(height: 8),
          _ZonaSoltar(sitio: Sitio(asignaturaId: a.id, temaId: tema?.id)),
        ],
      ),
    );
  }
}

/// «Suelta aquí tus archivos» (o tócala para elegirlos).
class _ZonaSoltar extends ConsumerWidget {
  const _ZonaSoltar({required this.sitio});

  final Sitio sitio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => subirArchivos(context, ref, sitio: sitio),
      child: Container(
        height: 56,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Marmol.panel3, width: 1.5),
        ),
        child: Text(
          'Arrastra aquí tus archivos o haz clic para elegirlos',
          style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- derecha

/// El archivo abierto (o, si no hay, lo que estabas leyendo).
class _Lector extends ConsumerWidget {
  const _Lector({required this.abierto});

  final ({Archivo archivo, int? pagina, String? buscar})? abierto;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final ab = abierto;
    if (ab == null) {
      final recientes = ref.watch(recientesProvider);
      return PanelG(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Symbols.menu_book_rounded, size: 40, color: c.textoSecundario),
            const SizedBox(height: 12),
            Text('Abre un archivo para leerlo aquí', style: tituloG(context, 22)),
            const SizedBox(height: 6),
            EtiquetaG('Los PDF se leen al lado de tus temas, con su buscador y para subrayar.', maxLineas: 2),
            if (recientes.isNotEmpty) ...[
              const SizedBox(height: 22),
              const EtiquetaMarmol('Seguir leyendo'),
              const SizedBox(height: 6),
              AbrirEnPanel(
                abrir: ref.read(eleccionPcProvider.notifier).abrir,
                child: Column(children: [for (final a in recientes.take(4)) FilaArchivo(archivo: a, conSitio: true)]),
              ),
            ],
          ],
        ),
      );
    }
    final a = ab.archivo;
    return ClipRRect(
      borderRadius: BorderRadius.circular(kRadioPanel),
      child: FutureBuilder<File>(
        key: ValueKey((a.id, ab.pagina, ab.buscar)),
        future: ref.read(servicioArchivosProvider).fichero(a),
        builder: (context, s) {
          final f = s.data;
          if (f == null) return const ColoredBox(color: Marmol.panel, child: Center(child: CircularProgressIndicator()));
          final cerrar = ref.read(eleccionPcProvider.notifier).cerrar;
          return switch (a.tipo) {
            TipoArchivo.pdf => VisorPdfPage(
              archivo: a,
              ruta: f.path,
              pagina: ab.pagina,
              buscar: ab.buscar,
              enPanel: true,
              alCerrar: cerrar,
            ),
            TipoArchivo.imagen => VisorImagenPage(archivo: a, ruta: f.path, alCerrar: cerrar),
            _ => VisorTextoPage(archivo: a, ruta: f.path, alCerrar: cerrar),
          };
        },
      ),
    );
  }
}
