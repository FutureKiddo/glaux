// Pestaña Apuntes: todas las asignaturas con sus bloques, temas y archivos,
// lo que toca repasar hoy, lo que estabas leyendo y lo que falta por ordenar.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../examenes/analizador_recordatorios.dart' show normalizar;
import '../horario/horario_provider.dart';
import '../temario/modelos.dart';
import '../temario/temario_page.dart';
import '../temario/temario_provider.dart';
import 'acciones.dart';
import 'apuntes_provider.dart';
import 'carpeta_page.dart';
import 'modelos.dart';
import 'compartir_apuntes.dart';

import 'dart:async';

import 'buscar_texto.dart';
import 'archivos.dart';
import 'visores.dart';
import '../estudiar/pestana_estudiar.dart' show AccesosEstudiar, BarraBuscarApuntes;

class ApuntesPage extends ConsumerWidget {
  const ApuntesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final asignaturas = ref.watch(horarioProvider).asignaturas;
    final arbol = ref.watch(arbolApuntesProvider);
    final repasos = ref.watch(repasosDeHoyProvider);
    final recientes = ref.watch(recientesProvider);
    final porOrdenar = arbol.porOrdenar;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => subirArchivos(context, ref),
        icon: const Icon(Symbols.upload_file_rounded),
        label: const Text('Subir archivos'),
      ),
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
          children: [
            // Dentro de la pestaña Estudiar (el título y Apuntes/Notas van encima).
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
            const SizedBox(height: 12),
            const AccesosEstudiar(),
            const SizedBox(height: 16),
            if (repasos.isNotEmpty) ...[const TarjetaRepasos(), const SizedBox(height: 16)],
            if (porOrdenar.isNotEmpty) ...[
              Tarjeta(
                radio: Radios.tarjetaPequena,
                color: c.superficie2,
                padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                onTap: () =>
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PorOrdenarPage())),
                child: Row(
                  children: [
                    Icon(Symbols.inbox_rounded, color: c.acentoTexto),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            porOrdenar.length == 1
                                ? '1 archivo por ordenar'
                                : '${porOrdenar.length} archivos por ordenar',
                            style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            'Colócalos en su asignatura y su tema',
                            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                          ),
                        ],
                      ),
                    ),
                    Icon(Symbols.chevron_right_rounded, color: c.textoSecundario),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (recientes.isNotEmpty) ...[
              const TituloSeccion('Seguir leyendo'),
              Tarjeta(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [for (final a in recientes.take(3)) FilaArchivo(archivo: a, conSitio: true)]),
              ),
              const SizedBox(height: 16),
            ],
            const TituloSeccion('Tus asignaturas'),
            if (asignaturas.isEmpty)
              Text(
                'Primero crea tus asignaturas en Semana › Horario. Después podrás organizarlas en bloques '
                'y temas, y guardar en cada uno los PDF del profesorado.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
            LayoutBuilder(
              builder: (context, limites) {
                // En tablet y ordenador, dos columnas.
                final columnas = limites.maxWidth >= 680 ? 2 : 1;
                final ancho = (limites.maxWidth - 10 * (columnas - 1)) / columnas;
                return Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    for (final a in asignaturas)
                      SizedBox(
                        width: ancho,
                        child: Builder(
                          builder: (context) {
                            final p = ProgresoTemario.de(arbol.temasBajo(a.id));
                            final bloques = arbol.carpetasEn(a.id, null).length;
                            final archivos = arbol.archivosBajo(a.id);
                            return Tarjeta(
                              radio: Radios.tarjetaPequena,
                              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
                              onTap: () =>
                                  Navigator.of(context)
                                      .push(MaterialPageRoute<void>(builder: (_) => CarpetaPage(asignatura: a))),
                              child: Row(
                                children: [
                                  Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: c.asignatura(a.colorId).fondo,
                                      borderRadius: BorderRadius.circular(13),
                                    ),
                                    child: Icon(Symbols.folder_rounded, fill: 1, color: c.asignatura(a.colorId).texto),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          a.nombre,
                                          style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          [
                                            if (bloques > 0) bloques == 1 ? '1 bloque' : '$bloques bloques',
                                            p.total == 0 ? 'sin temas' : '${p.estudiados}/${p.total} temas',
                                            if (archivos > 0) archivos == 1 ? '1 archivo' : '$archivos archivos',
                                          ].join(' · '),
                                          style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                                        ),
                                        if (p.total > 0) ...[
                                          const SizedBox(height: 6),
                                          BarraProgreso(
                                            valor: p.fraccion,
                                            color: c.asignatura(a.colorId).marca,
                                            fondo: c.superficie2,
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  Icon(Symbols.chevron_right_rounded, color: c.textoSecundario),
                                ],
                              ),
                            );
                          },
                        ),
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

/// Los archivos que se guardaron sin decir dónde.
class PorOrdenarPage extends ConsumerWidget {
  const PorOrdenarPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final archivos = ref.watch(arbolApuntesProvider).porOrdenar;
    return Scaffold(
      appBar: AppBar(title: const Text('Por ordenar')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 12),
            child: Text(
              archivos.isEmpty
                  ? '¡Todo ordenado!'
                  : 'Toca los tres puntos de cada archivo › «Mover a...» para colocarlo en su asignatura y su tema.',
              style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
            ),
          ),
          if (archivos.isNotEmpty)
            Tarjeta(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [for (final a in archivos) FilaArchivo(archivo: a)]),
            ),
        ],
      ),
    );
  }
}

/// Buscar carpetas, temas y archivos por su nombre.
class BuscarApuntesPage extends ConsumerStatefulWidget {
  const BuscarApuntesPage({super.key});

  @override
  ConsumerState<BuscarApuntesPage> createState() => _BuscarApuntesPageState();
}

class _BuscarApuntesPageState extends ConsumerState<BuscarApuntesPage> {
  final _texto = TextEditingController();
  Timer? _espera;
  StreamSubscription<_Dentro>? _busqueda;

  /// Lo encontrado dentro de los archivos (PDF, fotos, .txt).
  final _dentro = <_Dentro>[];
  var _leyendo = false;

  @override
  void dispose() {
    _espera?.cancel();
    _busqueda?.cancel();
    _texto.dispose();
    super.dispose();
  }

  void _cambio(String _) {
    setState(() {});
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 450), _buscarDentro);
  }

  /// Busca en el texto de todos los archivos (la primera vez los lee, después va al momento).
  void _buscarDentro() {
    _busqueda?.cancel();
    final q = _texto.text.trim();
    setState(() {
      _dentro.clear();
      _leyendo = q.length >= 3;
    });
    if (q.length < 3) return;
    final servicio = ref.read(servicioArchivosProvider);
    final archivos = ref.read(archivosProvider).where(ServicioArchivos.tieneTexto).toList();
    Stream<_Dentro> buscar() async* {
      for (final a in archivos) {
        final paginas = await servicio.texto(a);
        for (final (pagina, trozo) in buscarEnPaginas(paginas, q, maximo: 3)) {
          yield _Dentro(a, pagina, trozo);
        }
      }
    }

    _busqueda = buscar().listen(
      (r) => setState(() => _dentro.add(r)),
      onDone: () {
        if (mounted) setState(() => _leyendo = false);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final arbol = ref.watch(arbolApuntesProvider);
    final horario = ref.watch(horarioProvider);
    final q = normalizar(_texto.text).replaceAll(RegExp(r'\s+'), ' ').trim();
    bool coincide(String s) => q.isNotEmpty && normalizar(s).contains(q);
    final carpetas = [
      for (final x in arbol.carpetas)
        if (coincide(x.nombre)) x,
    ];
    final temas = [
      for (final t in arbol.temas)
        if (coincide(t.titulo)) t,
    ];
    final archivos = [
      for (final a in arbol.archivos)
        if (coincide(a.nombreCompleto)) a,
    ];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        // Una píldora que cabe en la barra (con el relleno de los demás campos se cortaba arriba y abajo).
        title: Padding(
          padding: const EdgeInsets.only(right: 12),
          child: TextField(
            controller: _texto,
            autofocus: true,
            textInputAction: TextInputAction.search,
            onChanged: _cambio,
            decoration: InputDecoration(
              hintText: 'Buscar en tus apuntes',
              isDense: true,
              filled: true,
              fillColor: c.superficie,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
              prefixIcon: const Icon(Symbols.search_rounded),
              suffixIcon: _texto.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Borrar',
                      icon: const Icon(Symbols.close_rounded),
                      onPressed: () {
                        _texto.clear();
                        _cambio('');
                      },
                    ),
              border: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(28)), borderSide: BorderSide.none),
              enabledBorder: const OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(28)), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(
                borderRadius: const BorderRadius.all(Radius.circular(28)),
                borderSide: BorderSide(color: c.acentoTexto, width: 1.5),
              ),
            ),
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (q.isNotEmpty && carpetas.isEmpty && temas.isEmpty && archivos.isEmpty && _dentro.isEmpty && !_leyendo)
            Text('No hay nada que se llame así.', style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario)),
          if (carpetas.isNotEmpty) ...[
            const TituloSeccion('Carpetas'),
            Tarjeta(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final x in carpetas)
                    FilaCarpeta(
                      carpeta: x,
                      colorId: horario.asignatura(x.asignaturaId).colorId,
                      temas: arbol.temasBajo(x.asignaturaId, x.id).length,
                      archivos: arbol.archivosBajo(x.asignaturaId, x.id),
                      alTocar: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CarpetaPage(asignatura: horario.asignatura(x.asignaturaId), carpetaId: x.id),
                        ),
                      ),
                      alPulsarLargo: () => opcionesCarpeta(context, ref, x),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (temas.isNotEmpty) ...[
            const TituloSeccion('Temas'),
            Tarjeta(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  for (final t in temas)
                    ListTile(
                      leading: PuntoAsignatura(horario.asignatura(t.asignaturaId).colorId, tamano: 12),
                      title: Text(t.titulo, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                      subtitle: Text(nombreSitio(ref, Sitio(asignaturaId: t.asignaturaId, carpetaId: t.carpetaId))),
                      onTap: () =>
                          Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => TemaPage(temaId: t.id))),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          if (archivos.isNotEmpty) ...[
            const TituloSeccion('Archivos'),
            Tarjeta(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(children: [for (final a in archivos) FilaArchivo(archivo: a, conSitio: true)]),
            ),
          ],
          if (_dentro.isNotEmpty || _leyendo) ...[
            const SizedBox(height: 16),
            TituloSeccion('Dentro de tus archivos', extra: _leyendo ? 'buscando…' : '${_dentro.length}'),
            if (_dentro.isNotEmpty)
              Tarjeta(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    for (final r in _dentro)
                      ListTile(
                        leading: IconoArchivo(tipo: r.archivo.tipo, lado: 34),
                        title: Text(
                          r.archivo.tipo == TipoArchivo.pdf
                              ? '${r.archivo.nombre} · pág. ${r.pagina}'
                              : r.archivo.nombre,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(r.trozo, maxLines: 3, overflow: TextOverflow.ellipsis),
                        onTap: () =>
                            abrirArchivo(context, ref, r.archivo, pagina: r.pagina, buscar: _texto.text.trim()),
                      ),
                  ],
                ),
              ),
          ],
          if (q.isEmpty)
            Text(
              'Escribe el nombre de una carpeta, un tema o un archivo, o algo que ponga dentro de tus PDF.',
              style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
            ),
        ],
      ),
    );
  }
}

/// Un sitio de un archivo donde sale lo buscado.
class _Dentro {
  const _Dentro(this.archivo, this.pagina, this.trozo);

  final Archivo archivo;
  final int pagina;
  final String trozo;
}
