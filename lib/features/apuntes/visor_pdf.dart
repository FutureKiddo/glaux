// El lector de PDF de Apuntes: buscar, ir a una página, seguir por donde ibas,
// leer a pantalla completa y marcar: subrayar texto (mantén pulsado, ajusta la
// selección y elige «Subrayar») y pintar a mano con boli o rotulador. Las marcas
// se guardan en la base de datos (y pasan a tus otros aparatos al sincronizar);
// el PDF en sí no se toca.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../comunes/dialogo_texto.dart';
import '../../core/plataforma.dart';
import '../../datos/repositorio.dart';
import '../../escritorio/marco.dart';
import '../../theme/colores_comfy.dart';
import 'archivos.dart';
import 'modelos.dart';
import 'visores.dart';

/// Colores para marcar: los de los subrayadores de siempre, y rojo y negro para el boli.
const coloresMarca = [
  ('Amarillo', Color(0xFFFFD43B)),
  ('Verde', Color(0xFF69DB7C)),
  ('Azul', Color(0xFF4DABF7)),
  ('Rosa', Color(0xFFF783AC)),
  ('Naranja', Color(0xFFFFA94D)),
  ('Rojo', Color(0xFFE03131)),
  ('Negro', Color(0xFF212529)),
];

/// Con qué se pinta a mano.
enum _Herramienta {
  rotulador('Rotulador', Symbols.ink_highlighter_rounded, 14),
  boli('Boli', Symbols.stylus_rounded, 1.6),
  borrador('Borrador', Symbols.ink_eraser_rounded, 0);

  const _Herramienta(this.nombre, this.icono, this.grosor);
  final String nombre;
  final IconData icono;

  /// Grosor del trazo, en puntos de la página.
  final double grosor;
}

/// El lector de PDF.
class VisorPdfPage extends ConsumerStatefulWidget {
  const VisorPdfPage({super.key, required this.archivo, required this.ruta, this.pagina, this.buscar, this.enPanel = false, this.alCerrar});

  final Archivo archivo;
  final String ruta;

  /// Abrir en esta página (si no, por donde ibas).
  final int? pagina;

  /// Abrir buscando esto (desde el buscador de Apuntes).
  final String? buscar;

  /// Dentro de un panel (en el ordenador, al lado de la lista de Asignaturas): no pide toda la
  /// pantalla, y «Pantalla completa» lo abre en grande encima.
  final bool enPanel;

  /// En el panel: la X para cerrarlo.
  final VoidCallback? alCerrar;

  @override
  ConsumerState<VisorPdfPage> createState() => _VisorPdfPageState();
}

class _VisorPdfPageState extends ConsumerState<VisorPdfPage> {
  final _control = PdfViewerController();

  /// Ajusta la página al ancho (también al girar el móvil). En el ordenador no se
  /// agranda tanto, que una página a lo ancho de un monitor se lee mal.
  late final _tamano = PdfViewerSizeDelegateProviderSmart(smartMaxScale: esEscritorio ? 1.6 : 4);

  /// El buscador solo se puede crear cuando el lector ya tiene el PDF abierto
  /// (si no, la pantalla se queda en blanco): se crea en onViewerReady.
  PdfTextSearcher? _buscador;
  late final _texto = TextEditingController(text: widget.buscar ?? '');
  late var _buscando = widget.buscar != null;
  int? _pagina;
  int? _total;
  Timer? _guardar;
  bool _completa = false;
  bool _ajusteAncho = true;

  /// Se coge al abrir: al cerrar el lector ya no se puede usar ref (y hay que guardar la página).
  late final _repo = ref.read(repositorioProvider);

  // ---------- Marcas ----------
  StreamSubscription<List<Anotacion>>? _subMarcas;
  List<Anotacion> _marcas = const [];
  Map<int, List<Anotacion>> _porPagina = const {};

  /// Pintando a mano (null: leyendo).
  _Herramienta? _herramienta;
  Color _colorRotulador = coloresMarca[0].$2;
  Color _colorBoli = coloresMarca[6].$2;

  /// Lo que se puede deshacer en esta visita: marcas creadas o borradas.
  final _deshacer = <({List<String> ids, bool creadas})>[];

  /// Dedos en la pantalla (posición en el lector).
  final _dedos = <int, Offset>{};

  /// Con dos dedos se mueve y se acerca la página (en vez de pintar).
  bool _gestoDosDedos = false;
  ({Matrix4 matriz, Offset centro, double distancia})? _gestoInicio;

  /// El trazo que se está pintando: en el lector (para dibujarlo) y en el documento (para guardarlo).
  final _trazoPantalla = <Offset>[];
  final _trazoDocumento = <Offset>[];
  double _escalaTrazo = 1;
  final _borradasAhora = <String>[];

  @override
  void initState() {
    super.initState();
    // Para leer, todo el sitio: sin la barra lateral de la tablet y el ordenador.
    if (!widget.enPanel) PantallaCompleta.pedir();
    _subMarcas = _repo.verAnotaciones(widget.archivo.id).listen(_ponerMarcas);
  }

  void _cambio() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _guardar?.cancel();
    if (_pagina != null) {
      _repo.guardarLectura(widget.archivo.id, pagina: _pagina!, paginas: _total);
    }
    _subMarcas?.cancel();
    _buscador
      ?..removeListener(_cambio)
      ..dispose();
    _texto.dispose();
    if (!widget.enPanel) PantallaCompleta.soltar();
    if (_completa && !esEscritorio) SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  void _ponerMarcas(List<Anotacion> marcas) {
    final por = <int, List<Anotacion>>{};
    for (final m in marcas) {
      (por[m.pagina] ??= []).add(m);
    }
    _marcas = marcas;
    _porPagina = por;
    if (_control.isReady) _control.invalidate();
    _cambio();
  }

  void _paginaCambiada(int? n) {
    if (n == null) return;
    setState(() => _pagina = n);
    // Se guarda por dónde vas (sin escribir en cada página que pasa).
    _guardar?.cancel();
    _guardar = Timer(const Duration(seconds: 2), () {
      _repo.guardarLectura(widget.archivo.id, pagina: n, paginas: _total);
    });
  }

  Future<void> _irAPagina() async {
    final total = _total;
    if (total == null) return;
    final texto = await pedirTexto(
      context,
      titulo: 'Ir a la página',
      pista: 'De 1 a $total',
      boton: 'Ir',
      numerico: true,
    );
    final n = texto == null ? null : int.tryParse(texto);
    if (n != null && n >= 1 && n <= total) await _control.goToPage(pageNumber: n);
  }

  void _cerrarBusqueda() => setState(() {
        _buscando = false;
        _texto.clear();
        _buscador?.resetTextSearch();
      });

  void _cambiarPantallaCompleta() {
    // En el panel, en grande encima (por la página en la que vas).
    if (widget.enPanel) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VisorPdfPage(archivo: widget.archivo, ruta: widget.ruta, pagina: _pagina),
        ),
      );
      return;
    }
    setState(() => _completa = !_completa);
    // En el móvil también se esconden las barras de arriba y de abajo.
    if (!esEscritorio) {
      SystemChrome.setEnabledSystemUIMode(_completa ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge);
    }
  }

  /// Página a lo ancho de la pantalla o la página entera.
  void _cambiarAjuste() {
    final n = _pagina ?? 1;
    final matriz =
        _ajusteAncho ? _control.calcMatrixForFit(pageNumber: n) : _control.calcMatrixFitWidthForPage(pageNumber: n);
    setState(() => _ajusteAncho = !_ajusteAncho);
    _control.goTo(matriz);
  }

  // ---------------------------------------------------------------- marcas

  /// La página del documento en esa posición (del documento): su número y su sitio.
  (int, Rect)? _paginaEn(Offset documento) {
    final paginas = _control.layout.pageLayouts;
    for (var i = 0; i < paginas.length; i++) {
      if (paginas[i].contains(documento)) return (i + 1, paginas[i]);
    }
    return null;
  }

  /// De posición en el documento a posición en la página (en puntos del PDF).
  Offset _enPagina(Offset documento, int numero, Rect sitio) {
    final pagina = _control.document.pages[numero - 1];
    return (documento - sitio.topLeft) * (pagina.width / sitio.width);
  }

  void _pintarMarcas(Canvas lienzo, Rect zona, PdfPage pagina) {
    final marcas = _porPagina[pagina.pageNumber];
    if (marcas == null) return;
    final s = zona.width / pagina.width;
    Offset enZona(Offset p) => zona.topLeft + p * s;
    for (final m in marcas) {
      final color = Color(m.color);
      if (m.tipo == TipoAnotacion.subrayado) {
        // Transparente, para que el texto de debajo se siga leyendo. (Con «multiplicar»
        // quedaría más real, pero algunos móviles no lo pintan.)
        final pintura = Paint()..color = color.withValues(alpha: kAlfaMarcador);
        for (final r in m.rects) {
          lienzo.drawRect(Rect.fromPoints(enZona(r.topLeft), enZona(r.bottomRight)), pintura);
        }
      } else if (m.puntos.isNotEmpty) {
        lienzo.drawPath(
          caminoSuave([for (final p in m.puntos) enZona(p)]),
          pinturaTrazo(m.tipo == TipoAnotacion.rotulador, color, m.grosor * s),
        );
      }
    }
  }

  /// Guarda marcas nuevas (y se ven al momento, sin esperar a la base de datos).
  void _anadir(List<Anotacion> nuevas) {
    if (nuevas.isEmpty) return;
    _ponerMarcas([..._marcas, ...nuevas]);
    _deshacer.add((ids: [for (final m in nuevas) m.id], creadas: true));
    for (final m in nuevas) {
      _repo.guardarAnotacion(m);
    }
  }

  void _deshacerUltimo() {
    if (_deshacer.isEmpty) return;
    final ultimo = _deshacer.removeLast();
    if (ultimo.creadas) _ponerMarcas([for (final m in _marcas) if (!ultimo.ids.contains(m.id)) m]);
    _repo.borrarAnotaciones(ultimo.ids, borrar: ultimo.creadas);
    setState(() {});
  }

  void _borrar(Iterable<Anotacion> marcas, {bool deshacible = true}) {
    final ids = [for (final m in marcas) m.id];
    if (ids.isEmpty) return;
    _ponerMarcas([for (final m in _marcas) if (!ids.contains(m.id)) m]);
    if (deshacible) _deshacer.add((ids: ids, creadas: false));
    _repo.borrarAnotaciones(ids);
  }

  /// «Subrayar» en el menú del texto seleccionado.
  Future<void> _subrayarSeleccion() async {
    final rangos = await _control.textSelectionDelegate.getSelectedTextRanges();
    final nuevas = <Anotacion>[];
    for (final rango in rangos) {
      final pagina = _control.document.pages[rango.pageNumber - 1];
      final tamano = Size(pagina.width, pagina.height);
      // Una caja por cada línea de texto.
      final lineas = <Rect>[];
      Rect? linea;
      for (var i = rango.start; i < rango.end && i < rango.pageText.charRects.length; i++) {
        final r = rango.pageText.charRects[i].toRect(page: pagina, scaledPageSize: tamano);
        if (r.width <= 0 || r.height <= 0) continue;
        final mismaLinea = linea != null && (r.center.dy - linea.center.dy).abs() < math.max(r.height, linea.height) * 0.6;
        if (mismaLinea) {
          linea = linea.expandToInclude(r);
        } else {
          if (linea != null) lineas.add(linea);
          linea = r;
        }
      }
      if (linea != null) lineas.add(linea);
      if (lineas.isEmpty) continue;
      nuevas.add(Anotacion(
        id: nuevoId(),
        archivoId: widget.archivo.id,
        pagina: rango.pageNumber,
        tipo: TipoAnotacion.subrayado,
        color: _colorRotulador.toARGB32(),
        rects: lineas,
        texto: rango.text.replaceAll(RegExp(r'\s+'), ' ').trim(),
      ));
    }
    await _control.textSelectionDelegate.clearTextSelection();
    _anadir(nuevas);
  }

  /// Al tocar el PDF: si es encima de una marca, sus opciones.
  bool _alTocar(BuildContext context, PdfViewerController control, PdfViewerGeneralTapHandlerDetails d) {
    // Pintando, los toques son para pintar.
    if (_herramienta != null) return true;
    if (d.type != PdfViewerGeneralTapType.tap) return false;
    final donde = _paginaEn(d.documentPosition);
    if (donde == null) return false;
    final (numero, sitio) = donde;
    final p = _enPagina(d.documentPosition, numero, sitio);
    final marca = _porPagina[numero]?.reversed.where((m) => m.toca(p, margen: 3)).firstOrNull;
    if (marca == null) return false;
    _opcionesMarca(marca);
    return true;
  }

  Future<void> _opcionesMarca(Anotacion m) {
    final c = context.colores;
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: c.superficie,
      builder: (hoja) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                m.tipo == TipoAnotacion.subrayado ? 'Subrayado · página ${m.pagina}' : 'Trazo a mano · página ${m.pagina}',
                style: context.textos.titleMedium,
              ),
              if (m.texto case final t? when t.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('«$t»', maxLines: 6, overflow: TextOverflow.ellipsis, style: context.textos.bodyMedium),
              ],
              const SizedBox(height: 16),
              _MuestrasColor(
                elegido: Color(m.color),
                alElegir: (color) {
                  Navigator.pop(hoja);
                  final nueva = m.conColor(color.toARGB32());
                  _ponerMarcas([for (final x in _marcas) x.id == m.id ? nueva : x]);
                  _repo.guardarAnotacion(nueva);
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (m.texto case final t? when t.isNotEmpty)
                    OutlinedButton.icon(
                      onPressed: () {
                        Navigator.pop(hoja);
                        Clipboard.setData(ClipboardData(text: t));
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(const SnackBar(content: Text('Texto copiado.')));
                      },
                      icon: const Icon(Symbols.content_copy_rounded),
                      label: const Text('Copiar el texto'),
                    ),
                  OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(hoja);
                      _borrar([m]);
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(SnackBar(
                          content: const Text('Marca borrada.'),
                          action: SnackBarAction(label: 'Deshacer', onPressed: _deshacerUltimo),
                        ));
                    },
                    icon: const Icon(Symbols.delete_rounded),
                    label: const Text('Borrar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Lista de lo marcado en este PDF, por páginas.
  Future<void> _verMarcas() {
    final c = context.colores;
    final subrayados = _marcas.where((m) => m.tipo == TipoAnotacion.subrayado).toList();
    final aMano = <int, int>{};
    for (final m in _marcas.where((m) => m.tipo != TipoAnotacion.subrayado)) {
      aMano[m.pagina] = (aMano[m.pagina] ?? 0) + 1;
    }
    final paginas = {...subrayados.map((m) => m.pagina), ...aMano.keys}.toList()..sort();
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: c.superficie,
      builder: (hoja) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(hoja).height * 0.75),
          child: paginas.isEmpty
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                  child: Text(
                    'Aún no has marcado nada. Mantén pulsado el texto, ajusta lo que quieras y elige «Subrayar», '
                    'o toca el lápiz para pintar con boli o rotulador.',
                    style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                  ),
                )
              : ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.only(bottom: 16),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                      child: Text('Lo que has marcado', style: context.textos.titleMedium),
                    ),
                    for (final n in paginas) ...[
                      for (final m in subrayados.where((m) => m.pagina == n))
                        ListTile(
                          leading: Icon(Symbols.ink_highlighter_rounded, fill: 1, color: Color(m.color)),
                          title: Text(
                            (m.texto ?? '').isEmpty ? 'Subrayado' : m.texto!,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text('Página $n'),
                          onTap: () {
                            Navigator.pop(hoja);
                            _control.goToPage(pageNumber: n);
                          },
                        ),
                      if (aMano[n] case final cuantos?)
                        ListTile(
                          leading: const Icon(Symbols.stylus_rounded),
                          title: Text(cuantos == 1 ? '1 trazo a mano' : '$cuantos trazos a mano'),
                          subtitle: Text('Página $n'),
                          onTap: () {
                            Navigator.pop(hoja);
                            _control.goToPage(pageNumber: n);
                          },
                        ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------- pintar a mano

  void _dedoAbajo(PointerDownEvent e) {
    _dedos[e.pointer] = e.localPosition;
    if (_dedos.length >= 2) {
      // Con dos dedos se mueve la página: lo que se estaba pintando no cuenta.
      _gestoDosDedos = true;
      _trazoPantalla.clear();
      _trazoDocumento.clear();
      _empezarGesto();
      setState(() {});
      return;
    }
    if (_gestoDosDedos) return;
    _seguirTrazo(e);
  }

  void _dedoMueve(PointerMoveEvent e) {
    if (!_dedos.containsKey(e.pointer)) return;
    _dedos[e.pointer] = e.localPosition;
    if (_gestoDosDedos) {
      if (_dedos.length >= 2) _moverConDosDedos();
      return;
    }
    _seguirTrazo(e);
  }

  void _dedoArriba(PointerEvent e) {
    _dedos.remove(e.pointer);
    if (_gestoDosDedos) {
      if (_dedos.length >= 2) {
        _empezarGesto();
      } else if (_dedos.isEmpty) {
        _gestoDosDedos = false;
      }
      return;
    }
    if (_dedos.isEmpty) _acabarTrazo();
  }

  void _empezarGesto() {
    final (a, b) = (_dedos.values.first, _dedos.values.elementAt(1));
    _gestoInicio = (matriz: _control.value.clone(), centro: (a + b) / 2, distancia: math.max((a - b).distance, 1));
  }

  void _moverConDosDedos() {
    final inicio = _gestoInicio;
    if (inicio == null) return;
    final (a, b) = (_dedos.values.first, _dedos.values.elementAt(1));
    final centro = (a + b) / 2;
    final zoomInicio = inicio.matriz.getMaxScaleOnAxis();
    final escala = ((a - b).distance / inicio.distancia).clamp(_control.minScale / zoomInicio, 8 / zoomInicio);
    final matriz = Matrix4.translationValues(centro.dx, centro.dy, 0)
      ..multiply(Matrix4.diagonal3Values(escala, escala, 1))
      ..multiply(Matrix4.translationValues(-inicio.centro.dx, -inicio.centro.dy, 0))
      ..multiply(inicio.matriz);
    _control.goTo(matriz, duration: Duration.zero);
  }

  void _seguirTrazo(PointerEvent e) {
    final herramienta = _herramienta;
    final documento = _control.globalToDocument(e.position);
    if (herramienta == null || documento == null) return;
    if (herramienta == _Herramienta.borrador) {
      _borrarEn(documento);
      return;
    }
    if (_trazoDocumento.isEmpty) {
      final donde = _paginaEn(documento);
      if (donde == null) return;
      final (numero, sitio) = donde;
      _escalaTrazo = _control.currentZoom * sitio.width / _control.document.pages[numero - 1].width;
    } else if ((e.localPosition - _trazoPantalla.last).distance < 1.5) {
      return;
    }
    setState(() {
      _trazoPantalla.add(e.localPosition);
      _trazoDocumento.add(documento);
    });
  }

  void _acabarTrazo() {
    final herramienta = _herramienta;
    if (herramienta == _Herramienta.borrador) {
      if (_borradasAhora.isNotEmpty) _deshacer.add((ids: [..._borradasAhora], creadas: false));
      _borradasAhora.clear();
      setState(() {});
      return;
    }
    if (herramienta == null || _trazoDocumento.isEmpty) return;
    final donde = _paginaEn(_trazoDocumento.first);
    if (donde != null) {
      final (numero, sitio) = donde;
      final rotulador = herramienta == _Herramienta.rotulador;
      _anadir([
        Anotacion(
          id: nuevoId(),
          archivoId: widget.archivo.id,
          pagina: numero,
          tipo: rotulador ? TipoAnotacion.rotulador : TipoAnotacion.boli,
          color: (rotulador ? _colorRotulador : _colorBoli).toARGB32(),
          grosor: herramienta.grosor,
          puntos: [for (final d in _trazoDocumento) _enPagina(d, numero, sitio)],
        ),
      ]);
    }
    setState(() {
      _trazoPantalla.clear();
      _trazoDocumento.clear();
    });
  }

  /// El borrador quita lo que toque (subrayados y trazos).
  void _borrarEn(Offset documento) {
    final donde = _paginaEn(documento);
    if (donde == null) return;
    final (numero, sitio) = donde;
    final p = _enPagina(documento, numero, sitio);
    // Unos 10 píxeles de la pantalla, en puntos de la página.
    final margen = 10 / (_control.currentZoom * sitio.width / _control.document.pages[numero - 1].width);
    final tocadas = [for (final m in _porPagina[numero] ?? const <Anotacion>[]) if (m.toca(p, margen: margen)) m];
    if (tocadas.isEmpty) return;
    _borradasAhora.addAll(tocadas.map((m) => m.id));
    _borrar(tocadas, deshacible: false);
  }

  void _elegirHerramienta(_Herramienta? h) {
    setState(() {
      _herramienta = h;
      _trazoPantalla.clear();
      _trazoDocumento.clear();
      _dedos.clear();
      _gestoDosDedos = false;
    });
    // (Si el PDF aún se está abriendo no hay nada seleccionado, y el visor aún no está.)
    if (h != null && _control.isReady) unawaited(_control.textSelectionDelegate.clearTextSelection());
  }

  // ---------------------------------------------------------------- pantalla

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final a = widget.archivo;
    final buscador = _buscador;
    final coincidencias = buscador?.matches.length ?? 0;
    final pintando = _herramienta != null;
    // Atrás: primero cierra el buscador, el lápiz o la pantalla completa; luego, el lector.
    return PopScope(
      canPop: !_buscando && !pintando && !_completa,
      onPopInvokedWithResult: (salido, _) {
        if (salido) return;
        if (_buscando) {
          _cerrarBusqueda();
        } else if (pintando) {
          _elegirHerramienta(null);
        } else if (_completa) {
          _cambiarPantallaCompleta();
        }
      },
      child: Scaffold(
        appBar: _completa
            ? null
            : AppBar(
                automaticallyImplyLeading: !widget.enPanel,
                leading: widget.alCerrar == null
                    ? null
                    : IconButton(tooltip: 'Cerrar', icon: const Icon(Symbols.close_rounded), onPressed: widget.alCerrar),
                title: _buscando
                    ? TextField(
                        controller: _texto,
                        autofocus: true,
                        textInputAction: TextInputAction.search,
                        decoration: const InputDecoration(
                          hintText: 'Buscar en el PDF',
                          border: InputBorder.none,
                          filled: false,
                        ),
                        onChanged: (t) =>
                            t.trim().length < 2 ? buscador?.resetTextSearch() : buscador?.startTextSearch(t.trim()),
                      )
                    : Text(a.nombre, maxLines: 1, overflow: TextOverflow.ellipsis),
                actions: _buscando
                    ? [
                        if (_texto.text.trim().length >= 2)
                          Center(
                            child: Text(
                              buscador?.isSearching ?? true
                                  ? '…'
                                  : coincidencias == 0
                                      ? '0'
                                      : '${(buscador?.currentIndex ?? 0) + 1}/$coincidencias',
                              style: context.textos.labelLarge!.copyWith(color: c.textoSecundario),
                            ),
                          ),
                        IconButton(
                          tooltip: 'Anterior',
                          icon: const Icon(Symbols.keyboard_arrow_up_rounded),
                          onPressed: coincidencias == 0 ? null : buscador?.goToPrevMatch,
                        ),
                        IconButton(
                          tooltip: 'Siguiente',
                          icon: const Icon(Symbols.keyboard_arrow_down_rounded),
                          onPressed: coincidencias == 0 ? null : buscador?.goToNextMatch,
                        ),
                        IconButton(
                          tooltip: 'Cerrar la búsqueda',
                          icon: const Icon(Symbols.close_rounded),
                          onPressed: _cerrarBusqueda,
                        ),
                      ]
                    : [
                        IconButton(
                          tooltip: 'Buscar',
                          icon: const Icon(Symbols.search_rounded),
                          onPressed: () => setState(() => _buscando = true),
                        ),
                        IconButton(
                          tooltip: pintando ? 'Dejar de pintar' : 'Pintar y subrayar',
                          isSelected: pintando,
                          icon: const Icon(Symbols.draw_rounded),
                          selectedIcon: const Icon(Symbols.draw_rounded, fill: 1),
                          onPressed: () => _elegirHerramienta(pintando ? null : _Herramienta.rotulador),
                        ),
                        IconButton(
                          tooltip: 'Pantalla completa',
                          icon: const Icon(Symbols.fullscreen_rounded),
                          onPressed: _cambiarPantallaCompleta,
                        ),
                        _MenuVisor(
                          ajusteAncho: _ajusteAncho,
                          marcas: _marcas.length,
                          alElegir: (opcion) => switch (opcion) {
                            'pagina' => _irAPagina(),
                            'ajuste' => _cambiarAjuste(),
                            'marcas' => _verMarcas(),
                            'compartir' => compartirArchivo(ref, a),
                            'fuera' => ref.read(servicioArchivosProvider).abrirFuera(a),
                            _ => null,
                          },
                        ),
                      ],
              ),
        body: Stack(
          children: [
            PdfViewer.file(
              widget.ruta,
              controller: _control,
              initialPageNumber: widget.pagina ?? a.ultimaPagina,
              params: PdfViewerParams(
                backgroundColor: c.fondo,
                margin: 8,
                sizeDelegateProvider: _tamano,
                // Pintando, un dedo pinta y dos mueven la página (lo hace la capa de encima).
                panEnabled: !pintando,
                scaleEnabled: !pintando,
                textSelectionParams: PdfTextSelectionParams(enabled: !pintando),
                customizeContextMenuItems: (params, items) => items.insert(
                  0,
                  ContextMenuButtonItem(
                    label: 'Subrayar',
                    onPressed: () {
                      params.dismissContextMenu();
                      _subrayarSeleccion();
                    },
                  ),
                ),
                pagePaintCallbacks: [
                  _pintarMarcas,
                  (lienzo, zona, pagina) => _buscador?.pageTextMatchPaintCallback(lienzo, zona, pagina),
                ],
                onGeneralTap: _alTocar,
                onViewerReady: (doc, _) {
                  final nuevo = _buscador ??= PdfTextSearcher(_control)..addListener(_cambio);
                  // La página en la que se abre (onPageChanged solo avisa al cambiar).
                  setState(() {
                    _total = doc.pages.length;
                    _pagina ??= _control.pageNumber ?? widget.pagina ?? a.ultimaPagina;
                  });
                  // Lo que se esté buscando (desde el buscador de Apuntes o escrito antes de cargar).
                  final q = _texto.text.trim();
                  if (q.length >= 2) nuevo.startTextSearch(q, goToFirstMatch: widget.pagina == null);
                  if (a.paginas != doc.pages.length) {
                    ref.read(repositorioProvider).guardarLectura(a.id, pagina: a.ultimaPagina, paginas: doc.pages.length);
                  }
                },
                onPageChanged: _paginaCambiada,
                errorBannerBuilder: (context, error, stack, ref) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text('No se ha podido abrir este PDF.\n($error)', textAlign: TextAlign.center),
                  ),
                ),
              ),
            ),
            // Pintando: recoge los dedos (sin quitárselos al lector, para la rueda del ratón).
            if (pintando)
              Positioned.fill(
                child: Listener(
                  behavior: HitTestBehavior.translucent,
                  onPointerDown: _dedoAbajo,
                  onPointerMove: _dedoMueve,
                  onPointerUp: _dedoArriba,
                  onPointerCancel: _dedoArriba,
                  child: CustomPaint(
                    painter: _TrazoEnCurso(
                      puntos: List.of(_trazoPantalla),
                      rotulador: _herramienta == _Herramienta.rotulador,
                      color: _herramienta == _Herramienta.rotulador ? _colorRotulador : _colorBoli,
                      grosor: (_herramienta?.grosor ?? 0) * _escalaTrazo,
                    ),
                  ),
                ),
              ),
            if (_completa)
              Positioned(
                top: 0,
                right: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Material(
                      color: c.superficie2.withValues(alpha: 0.85),
                      shape: const StadiumBorder(),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: pintando ? 'Dejar de pintar' : 'Pintar y subrayar',
                            isSelected: pintando,
                            icon: const Icon(Symbols.draw_rounded),
                            selectedIcon: const Icon(Symbols.draw_rounded, fill: 1),
                            onPressed: () => _elegirHerramienta(pintando ? null : _Herramienta.rotulador),
                          ),
                          IconButton(
                            tooltip: 'Salir de la pantalla completa',
                            icon: const Icon(Symbols.fullscreen_exit_rounded),
                            onPressed: _cambiarPantallaCompleta,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (_pagina != null && _total != null)
              Positioned(
                bottom: pintando ? 84 : 16,
                left: 0,
                right: 0,
                child: SafeArea(
                  child: Center(
                    child: Material(
                      color: c.superficie2.withValues(alpha: 0.92),
                      shape: const StadiumBorder(),
                      child: InkWell(
                        customBorder: const StadiumBorder(),
                        onTap: _irAPagina,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          child: Text('$_pagina / $_total', style: context.textos.labelLarge),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (pintando)
              Positioned(
                bottom: 12,
                left: 12,
                right: 12,
                child: SafeArea(
                  child: Center(
                    child: _BarraLapiz(
                      herramienta: _herramienta!,
                      color: _herramienta == _Herramienta.boli ? _colorBoli : _colorRotulador,
                      puedeDeshacer: _deshacer.isNotEmpty,
                      alElegir: _elegirHerramienta,
                      alCambiarColor: (color) => setState(() {
                        _herramienta == _Herramienta.boli ? _colorBoli = color : _colorRotulador = color;
                      }),
                      alDeshacer: _deshacerUltimo,
                      alAcabar: () => _elegirHerramienta(null),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Camino suave por los puntos de un trazo.
Path caminoSuave(List<Offset> p) {
  final camino = Path()..moveTo(p.first.dx, p.first.dy);
  // Un toque suelto: un punto.
  if (p.length == 1) return camino..lineTo(p.first.dx + 0.01, p.first.dy);
  for (var i = 1; i < p.length - 1; i++) {
    final medio = (p[i] + p[i + 1]) / 2;
    camino.quadraticBezierTo(p[i].dx, p[i].dy, medio.dx, medio.dy);
  }
  return camino..lineTo(p.last.dx, p.last.dy);
}

/// Lo transparentes que son el subrayado y el rotulador.
const kAlfaMarcador = 0.38;

/// El rotulador es transparente (deja leer lo de debajo); el boli, opaco.
Paint pinturaTrazo(bool rotulador, Color color, double grosor) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = grosor
  ..strokeCap = rotulador ? StrokeCap.square : StrokeCap.round
  ..strokeJoin = StrokeJoin.round
  ..color = rotulador ? color.withValues(alpha: kAlfaMarcador) : color;

/// El trazo que se está pintando ahora mismo (en la capa de encima del lector).
class _TrazoEnCurso extends CustomPainter {
  _TrazoEnCurso({required this.puntos, required this.rotulador, required this.color, required this.grosor});

  final List<Offset> puntos;
  final bool rotulador;
  final Color color;
  final double grosor;

  @override
  void paint(Canvas canvas, Size size) {
    if (puntos.isEmpty) return;
    canvas.drawPath(caminoSuave(puntos), pinturaTrazo(rotulador, color, grosor));
  }

  /// Los toques siguen llegando al lector (la rueda del ratón, por ejemplo).
  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_TrazoEnCurso o) => o.puntos.length != puntos.length || o.color != color || o.grosor != grosor;
}

/// El menú «Más» de la barra de arriba.
class _MenuVisor extends StatelessWidget {
  const _MenuVisor({required this.ajusteAncho, required this.marcas, required this.alElegir});

  final bool ajusteAncho;
  final int marcas;
  final ValueChanged<String> alElegir;

  @override
  Widget build(BuildContext context) {
    PopupMenuItem<String> opcion(String valor, IconData icono, String texto) =>
        PopupMenuItem(value: valor, child: ListTile(leading: Icon(icono), title: Text(texto)));
    return PopupMenuButton<String>(
      tooltip: 'Más opciones',
      icon: const Icon(Symbols.more_vert_rounded),
      onSelected: alElegir,
      itemBuilder: (_) => [
        opcion('pagina', Symbols.format_list_numbered_rounded, 'Ir a la página'),
        ajusteAncho
            ? opcion('ajuste', Symbols.fit_page_rounded, 'Ver la página entera')
            : opcion('ajuste', Symbols.fit_width_rounded, 'Ajustar al ancho'),
        opcion('marcas', Symbols.ink_highlighter_rounded, marcas == 0 ? 'Lo que has marcado' : 'Lo que has marcado ($marcas)'),
        opcion('compartir', Symbols.share_rounded, 'Compartir'),
        opcion('fuera', Symbols.open_in_new_rounded, 'Abrir con otra app'),
      ],
    );
  }
}

/// Los colores para marcar, en fila.
class _MuestrasColor extends StatelessWidget {
  const _MuestrasColor({required this.elegido, required this.alElegir});

  final Color elegido;
  final ValueChanged<Color> alElegir;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (nombre, color) in coloresMarca)
          Semantics(
            button: true,
            selected: color.toARGB32() == elegido.toARGB32(),
            label: nombre,
            child: Tooltip(
              message: nombre,
              child: InkResponse(
                onTap: () => alElegir(color),
                radius: 24,
                child: Container(
                  width: 40,
                  height: 40,
                  alignment: Alignment.center,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: color.toARGB32() == elegido.toARGB32() ? c.texto : c.superficie2,
                        width: color.toARGB32() == elegido.toARGB32() ? 3 : 1,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// La barra de abajo mientras se pinta: herramienta, color, deshacer y listo.
class _BarraLapiz extends StatelessWidget {
  const _BarraLapiz({
    required this.herramienta,
    required this.color,
    required this.puedeDeshacer,
    required this.alElegir,
    required this.alCambiarColor,
    required this.alDeshacer,
    required this.alAcabar,
  });

  final _Herramienta herramienta;
  final Color color;
  final bool puedeDeshacer;
  final ValueChanged<_Herramienta?> alElegir;
  final ValueChanged<Color> alCambiarColor;
  final VoidCallback alDeshacer;
  final VoidCallback alAcabar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Material(
      color: c.superficie,
      elevation: 4,
      shadowColor: Colors.black38,
      borderRadius: BorderRadius.circular(28),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final h in _Herramienta.values)
              IconButton(
                tooltip: h.nombre,
                isSelected: h == herramienta,
                style: IconButton.styleFrom(
                  backgroundColor: h == herramienta ? c.acento : null,
                  foregroundColor: h == herramienta ? c.sobreAcento : null,
                ),
                icon: Icon(h.icono, fill: h == herramienta ? 1 : 0),
                onPressed: () => alElegir(h),
              ),
            const SizedBox(width: 4),
            // El color (no hay para el borrador).
            IconButton(
              tooltip: 'Color',
              onPressed: herramienta == _Herramienta.borrador
                  ? null
                  : () => showModalBottomSheet<void>(
                        context: context,
                        showDragHandle: true,
                        backgroundColor: c.superficie,
                        builder: (hoja) => SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Color del ${herramienta.nombre.toLowerCase()}', style: context.textos.titleMedium),
                                const SizedBox(height: 12),
                                _MuestrasColor(
                                  elegido: color,
                                  alElegir: (nuevo) {
                                    Navigator.pop(hoja);
                                    alCambiarColor(nuevo);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              icon: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: herramienta == _Herramienta.borrador ? c.superficie2 : color,
                  shape: BoxShape.circle,
                  border: Border.all(color: c.textoSecundario.withValues(alpha: 0.5)),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Deshacer',
              onPressed: puedeDeshacer ? alDeshacer : null,
              icon: const Icon(Symbols.undo_rounded),
            ),
            const SizedBox(width: 4),
            IconButton.filledTonal(
              tooltip: 'Listo',
              onPressed: alAcabar,
              icon: const Icon(Symbols.check_rounded),
            ),
          ],
        ),
      ),
    );
  }
}
