// Ctrl+K en el ordenador: un buscador que encuentra de todo (tareas, asignaturas, temas,
// archivos y lo que pone dentro de tus PDF) y que también hace cosas (una tarea nueva con lo
// escrito, estudiar con el Pomodoro, ir a una sección). Con las flechas y Intro, sin ratón.
import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../comunes/glaux.dart';
import '../core/formato.dart';
import '../core/reloj.dart';
import '../features/ajustes/ajustes_page.dart';
import '../features/apuntes/acciones.dart' show nombreSitio, subirArchivos;
import '../features/apuntes/apuntes_provider.dart';
import '../features/apuntes/archivos.dart';
import '../features/apuntes/buscar_texto.dart';
import '../features/apuntes/carpeta_page.dart' show TemaPage;
import '../features/apuntes/modelos.dart';
import '../features/apuntes/visores.dart';
import '../features/examenes/analizador_recordatorios.dart' show normalizar;
import '../features/examenes/editor_tarea.dart';
import '../features/examenes/examenes_provider.dart';
import '../features/horario/horario_provider.dart';
import '../features/pomodoro/pomodoro_page.dart';
import '../navegacion.dart';
import '../theme/colores_comfy.dart';
import '../theme/marmol.dart';
import 'asignaturas_pc.dart' show elegirAsignaturaPc;
import 'marco.dart' show claveNavegador;
import 'pc.dart';

/// Abre el buscador (Ctrl+K) encima de todo.
Future<void> abrirPaleta(BuildContext context) {
  final c = claveNavegador.currentContext ?? context;
  return showGeneralDialog<void>(
    context: c,
    barrierDismissible: true,
    barrierLabel: 'Cerrar el buscador',
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 160),
    pageBuilder: (_, _, _) => const _Paleta(),
    transitionBuilder: (context, a, _, hijo) {
      final curva = CurvedAnimation(parent: a, curve: Curves.easeOutCubic);
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14 * a.value, sigmaY: 14 * a.value),
        child: FadeTransition(
          opacity: curva,
          child: ScaleTransition(scale: Tween(begin: 0.97, end: 1.0).animate(curva), alignment: Alignment.topCenter, child: hijo),
        ),
      );
    },
  );
}

/// Un resultado: de qué es, lo que pone y qué hace al elegirlo.
class _Resultado {
  const _Resultado(this.tipo, this.titulo, this.accion, {this.detalle, this.tecla});

  final String tipo;
  final String titulo;
  final String? detalle;
  final String? tecla;
  final VoidCallback accion;
}

/// Lo encontrado dentro de un archivo (una página de un PDF).
typedef _Dentro = ({Archivo archivo, int pagina, String trozo});

class _Paleta extends ConsumerStatefulWidget {
  const _Paleta();

  @override
  ConsumerState<_Paleta> createState() => _PaletaState();
}

class _PaletaState extends ConsumerState<_Paleta> {
  final _texto = TextEditingController();
  final _scroll = ScrollController();
  var _elegido = 0;
  Timer? _espera;
  StreamSubscription<_Dentro>? _busqueda;
  final _dentro = <_Dentro>[];
  var _leyendo = false;

  @override
  void dispose() {
    _espera?.cancel();
    _busqueda?.cancel();
    _texto.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _cambio(String _) {
    setState(() => _elegido = 0);
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 350), _buscarDentro);
  }

  /// Lo que pone dentro de tus PDF, fotos y .txt (se va añadiendo según se lee).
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
        for (final (pagina, trozo) in buscarEnPaginas(paginas, q, maximo: 2)) {
          yield (archivo: a, pagina: pagina, trozo: trozo);
        }
      }
    }

    _busqueda = buscar().listen(
      (r) {
        if (mounted && _dentro.length < 8) setState(() => _dentro.add(r));
      },
      onDone: () {
        if (mounted) setState(() => _leyendo = false);
      },
    );
  }

  /// Cierra el buscador y hace [accion] con el contexto de la app (no el del buscador).
  void Function() _hacer(void Function(BuildContext app) accion) => () {
    Navigator.of(context).pop();
    final app = claveNavegador.currentContext;
    if (app != null) accion(app);
  };

  void _abrir(Widget pagina) => _hacer((app) => Navigator.of(app).push(MaterialPageRoute<void>(builder: (_) => pagina)))();

  List<_Resultado> _resultados() {
    final q = normalizar(_texto.text).replaceAll(RegExp(r'\s+'), ' ').trim();
    final horario = ref.read(horarioProvider);
    final hoy = ref.read(ahoraProvider);
    String asignatura(String? id) => id == null ? '' : horario.asignaturas.where((a) => a.id == id).firstOrNull?.nombre ?? '';

    if (q.isEmpty) {
      return [
        _Resultado('HACER', 'Nueva tarea', _hacer((app) => mostrarEditorTarea(app)), tecla: 'Ctrl N'),
        _Resultado('HACER', 'Estudiar con Pomodoro', () => _abrir(const PomodoroPage()), tecla: 'Ctrl P'),
        _Resultado('HACER', 'Subir archivos a tus apuntes', _hacer((app) => subirArchivos(app, ref)), tecla: 'Ctrl O'),
        for (final (i, s) in Seccion.values.indexed)
          _Resultado('IR', switch (s) {
            Seccion.hoy => 'Hoy',
            Seccion.semana => 'Semana',
            Seccion.asignaturas => 'Asignaturas',
            Seccion.tu => 'Tú',
          }, _hacer((app) => abrirSeccion(app, ref, s)), tecla: 'Ctrl ${i + 1}'),
        _Resultado('IR', 'Ajustes', () => _abrir(const AjustesPage()), tecla: 'Ctrl ,'),
      ];
    }

    bool coincide(String s) => normalizar(s).contains(q);
    final tareas = [
      for (final t in ref.read(tareasProvider))
        if (!t.hecha && (coincide(t.titulo) || coincide(t.detalle ?? ''))) t,
    ]..sort((a, b) => (a.fecha ?? DateTime(9999)).compareTo(b.fecha ?? DateTime(9999)));
    final asignaturas = [for (final a in horario.asignaturas) if (coincide(a.nombre)) a];
    final arbol = ref.read(arbolApuntesProvider);
    final temas = [for (final t in arbol.temas) if (coincide(t.titulo)) t];
    final archivos = [for (final a in arbol.archivos) if (coincide(a.nombreCompleto)) a];
    final escrito = _texto.text.trim();

    return [
      for (final t in tareas.take(5))
        _Resultado(
          t.tipo.nombre.toUpperCase(),
          t.titulo,
          _hacer((app) => mostrarEditorTarea(app, tarea: t)),
          detalle: [asignatura(t.asignaturaId), if (t.fecha != null) fechaRelativa(t.fecha!, hoy)].where((x) => x.isNotEmpty).join(' · '),
        ),
      for (final a in asignaturas.take(3))
        _Resultado('ASIGNATURA', a.nombre, _hacer((app) => elegirAsignaturaPc(app, ref, a.id)), detalle: 'Sus temas, apuntes y notas'),
      for (final t in temas.take(4))
        _Resultado(
          'TEMA',
          t.titulo,
          () => _abrir(TemaPage(temaId: t.id)),
          detalle: nombreSitio(ref, Sitio(asignaturaId: t.asignaturaId, carpetaId: t.carpetaId)),
        ),
      for (final a in archivos.take(4))
        _Resultado(a.extension.toUpperCase(), a.nombreCompleto, _hacer((app) => abrirArchivo(app, ref, a)), detalle: a.detalle),
      for (final d in _dentro)
        _Resultado(
          'PDF',
          d.archivo.tipo == TipoArchivo.pdf ? '${d.archivo.nombre}, página ${d.pagina}' : d.archivo.nombre,
          _hacer((app) => abrirArchivo(app, ref, d.archivo, pagina: d.pagina, buscar: escrito)),
          detalle: d.trozo,
        ),
      _Resultado('HACER', 'Nueva tarea «$escrito»', _hacer((app) => mostrarEditorTarea(app, tituloInicial: escrito)), tecla: 'Ctrl N'),
      for (final a in asignaturas.take(1))
        _Resultado('HACER', 'Estudiar ${a.nombre} con Pomodoro', () => _abrir(PomodoroPage(asignatura: a)), tecla: 'Ctrl P'),
    ];
  }

  void _mover(int paso, int total) {
    if (total == 0) return;
    setState(() => _elegido = (_elegido + paso) % total);
    // Que el elegido se vea (cada fila mide unos 58 puntos).
    if (_scroll.hasClients) {
      final y = _elegido * 58.0;
      final vista = _scroll.position.viewportDimension;
      if (y < _scroll.offset) _scroll.jumpTo(y);
      if (y + 58 > _scroll.offset + vista) _scroll.jumpTo((y + 58 - vista).clamp(0, _scroll.position.maxScrollExtent));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    // Se vigilan para que los resultados cambien si cambian los datos.
    ref.watch(tareasProvider);
    ref.watch(arbolApuntesProvider);
    final resultados = _resultados();
    final elegido = resultados.isEmpty ? 0 : _elegido.clamp(0, resultados.length - 1);
    final buscado = normalizar(_texto.text).replaceAll(RegExp(r'\s+'), ' ').trim();

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _mover(1, resultados.length),
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _mover(-1, resultados.length),
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (resultados.isNotEmpty) resultados[elegido].accion();
        },
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).pop(),
      },
      child: Align(
        alignment: const Alignment(0, -0.62),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680, maxHeight: 560),
            child: Material(
              color: Marmol.panel,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: Marmol.panel3),
              ),
              clipBehavior: Clip.antiAlias,
              // Sin sombra: con el fondo oscuro y desenfocado se veía como otra caja alrededor.
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
                    child: Row(
                      children: [
                        Icon(Symbols.search_rounded, color: c.textoSecundario),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _texto,
                            autofocus: true,
                            onChanged: _cambio,
                            style: context.textos.titleMedium!.copyWith(fontSize: 19, fontWeight: FontWeight.w600),
                            decoration: const InputDecoration(
                              hintText: 'Busca una tarea, un tema o algo de tus PDF',
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              filled: false,
                            ),
                          ),
                        ),
                        const TeclaPc('Esc'),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Marmol.panel3),
                  Flexible(
                    child: ListView.builder(
                      controller: _scroll,
                      shrinkWrap: true,
                      padding: const EdgeInsets.all(8),
                      itemCount: resultados.length,
                      itemBuilder: (context, i) => _Fila(
                        resultado: resultados[i],
                        elegido: i == elegido,
                        buscado: buscado,
                        alPasar: () => setState(() => _elegido = i),
                      ),
                    ),
                  ),
                  const Divider(height: 1, color: Marmol.panel3),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Row(
                      children: [
                        const TeclaPc('↑'),
                        const SizedBox(width: 4),
                        const TeclaPc('↓'),
                        const SizedBox(width: 6),
                        EtiquetaG('moverte'),
                        const SizedBox(width: 14),
                        const TeclaPc('Intro'),
                        const SizedBox(width: 6),
                        EtiquetaG('abrir'),
                        const Spacer(),
                        EtiquetaG(_leyendo ? 'Buscando dentro de tus PDF…' : 'Busca también dentro de tus PDF'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Fila extends StatelessWidget {
  const _Fila({required this.resultado, required this.elegido, required this.buscado, required this.alPasar});

  final _Resultado resultado;
  final bool elegido;
  final String buscado;
  final VoidCallback alPasar;

  /// [texto] con lo buscado en olivo.
  InlineSpan _resaltado(String texto, TextStyle estilo) {
    final i = buscado.isEmpty ? -1 : normalizar(texto).indexOf(buscado);
    if (i < 0 || normalizar(texto).length != texto.length) return TextSpan(text: texto, style: estilo);
    return TextSpan(
      style: estilo,
      children: [
        TextSpan(text: texto.substring(0, i)),
        TextSpan(text: texto.substring(i, i + buscado.length), style: const TextStyle(color: Marmol.olivo)),
        TextSpan(text: texto.substring(i + buscado.length)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final r = resultado;
    return MouseRegion(
      onEnter: (_) => alPasar(),
      child: Material(
        color: elegido ? Marmol.panel3 : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: r.accion,
          child: SizedBox(
            height: 58,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      r.tipo,
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                      style: context.textos.labelSmall!.copyWith(color: c.textoSecundario, fontWeight: FontWeight.w800, letterSpacing: 0.6),
                    ),
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text.rich(
                          _resaltado(r.titulo, context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (r.detalle != null && r.detalle!.isNotEmpty)
                          Text.rich(
                            _resaltado(r.detalle!, context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  ),
                  if (r.tecla != null) ...[const SizedBox(width: 10), TeclaPc(r.tecla!)],
                  if (elegido && r.tecla == null) ...[const SizedBox(width: 10), const TeclaPc('Intro')],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// La caja de buscar de Hoy (al tocarla, el buscador de Ctrl+K).
class BuscadorPc extends StatelessWidget {
  const BuscadorPc({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Material(
      color: Marmol.panel,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => abrirPaleta(context),
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 12, 0),
            child: Row(
              children: [
                Icon(Symbols.search_rounded, size: 20, color: c.textoSecundario),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Busca una tarea, un tema o un PDF',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                  ),
                ),
                const TeclaPc('Ctrl K'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
