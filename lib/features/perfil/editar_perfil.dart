// «Tú» por fuera: el banner (una foto o un color de Glaux con la lechuza), tu icono (una foto o tu
// inicial), la hoja del lápiz para cambiarlos y la pantalla donde se encuadra la foto.
import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/gestures.dart' show PointerScrollEvent;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/animaciones.dart';
import '../../comunes/dialogo_texto.dart';
import '../../comunes/expresivo.dart' show Pulsable;
import '../../comunes/glaux.dart';
import '../../core/plataforma.dart';
import '../../core/sonidos_ui.dart';
import '../../theme/colores_comfy.dart';
import 'imagenes_perfil.dart';
import 'perfil_provider.dart';

// ---------------------------------------------------------------- lo que se ve

/// El banner de «Tú»: tu foto o el color elegido con una lechuza grande asomando.
class BannerPerfil extends ConsumerWidget {
  const BannerPerfil({super.key, this.alto = 150, this.radio = kRadioPanel});

  final double alto;
  final double radio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final im = ref.watch(imagenesPerfilProvider);
    final foto = im.banner;
    final color = im.colorBanner;
    return ClipRRect(
      borderRadius: BorderRadius.circular(radio),
      child: SizedBox(
        height: alto,
        width: double.infinity,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          child: foto != null
              ? Image.memory(foto, key: ValueKey(foto.hashCode), fit: BoxFit.cover, gaplessPlayback: true, width: double.infinity, height: alto)
              : ColoredBox(
                  key: ValueKey(color.nombre),
                  color: color.fondo,
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      // A la izquierda del lápiz (que va arriba a la derecha).
                      Positioned(
                        right: alto * 0.62,
                        top: -alto * 0.16,
                        child: LechuzaG(tamano: alto * 1.2, color: color.lechuza, ojos: color.fondo),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

/// Tu icono: tu foto en un círculo o tu inicial sobre el olivo. [aro]: un borde del color del fondo,
/// para que se despegue del banner cuando va montado encima.
class IconoPerfil extends ConsumerWidget {
  const IconoPerfil({super.key, this.tamano = 88, this.aro = 0});

  final double tamano;
  final double aro;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final nombre = ref.watch(perfilProvider.select((p) => p.nombre));
    final foto = ref.watch(imagenesPerfilProvider.select((i) => i.icono));
    final inicial = nombre.isEmpty ? '?' : nombre.characters.first.toUpperCase();
    final dentro = tamano - aro * 2;
    return Container(
      width: tamano,
      height: tamano,
      padding: EdgeInsets.all(aro),
      decoration: BoxDecoration(shape: BoxShape.circle, color: c.fondo),
      child: ClipOval(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          child: foto != null
              ? Image.memory(foto, key: ValueKey(foto.hashCode), width: dentro, height: dentro, fit: BoxFit.cover, gaplessPlayback: true)
              : Container(
                  key: const ValueKey('inicial'),
                  width: dentro,
                  height: dentro,
                  alignment: Alignment.center,
                  color: c.acento,
                  child: Text(inicial, style: tituloG(context, dentro * 0.46, color: c.sobreAcento)),
                ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- el lápiz

/// Cómo se elige una foto (en los tests se cambia por una ya hecha).
final elegirFotoProvider = Provider<Future<Uint8List?> Function()>((ref) => () async {
  if (esEscritorio) {
    final r = await FilePicker.pickFiles(dialogTitle: 'Elige una foto', type: FileType.image);
    return r.isEmpty ? null : r.first.readAsBytes();
  }
  final foto = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 2400, imageQuality: 92);
  return foto?.readAsBytes();
});

/// La hoja del lápiz: tu icono, tu banner y tu nombre, con la vista previa arriba.
Future<void> abrirEditarPerfil(BuildContext context, WidgetRef ref) {
  ref.sonar(SonidoUi.abrir);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => const _HojaPerfil(),
  );
}

class _HojaPerfil extends ConsumerWidget {
  const _HojaPerfil();

  Future<void> _foto(BuildContext context, WidgetRef ref, {required bool circulo}) async {
    final Uint8List? bytes;
    try {
      bytes = await ref.read(elegirFotoProvider)();
    } catch (_) {
      if (context.mounted) _aviso(context, 'No se ha podido abrir la galería');
      return;
    }
    if (bytes == null || !context.mounted) return;
    final recorte = await abrirPaginaG<Uint8List>(context, ref, RecortarFotoPage(bytes: bytes, circulo: circulo));
    if (recorte == null) return;
    final n = ref.read(imagenesPerfilProvider.notifier);
    try {
      await (circulo ? n.ponerIcono(recorte) : n.ponerBanner(recorte));
      ref.sonar(SonidoUi.marcar);
    } catch (_) {
      if (context.mounted) _aviso(context, 'No se ha podido guardar la foto');
    }
  }

  void _aviso(BuildContext context, String texto) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  Future<void> _nombre(BuildContext context, WidgetRef ref) async {
    final nuevo = await pedirTexto(context, titulo: 'Tu nombre', inicial: ref.read(perfilProvider).nombre);
    if (nuevo == null) return;
    await ref.read(perfilProvider.notifier).cambiarNombre(nuevo);
    ref.sonar(SonidoUi.marcar);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final im = ref.watch(imagenesPerfilProvider);
    final nombre = ref.watch(perfilProvider.select((p) => p.nombre));
    final n = ref.read(imagenesPerfilProvider.notifier);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: escalonar([
            Text('Tu perfil', style: tituloG(context, 28)),
            const SizedBox(height: 14),
            // La vista previa: cambia al momento con lo que elijas.
            const _VistaPrevia(),
            const SizedBox(height: 22),
            const EtiquetaG('Tu icono'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                PildoraG(
                  texto: im.icono == null ? 'Poner una foto' : 'Cambiar la foto',
                  icono: Symbols.photo_library_rounded,
                  principal: false,
                  expandida: false,
                  alto: 48,
                  alTocar: () => _foto(context, ref, circulo: true),
                ),
                if (im.icono != null)
                  PildoraG(
                    texto: 'Usar tu inicial',
                    icono: Symbols.match_case_rounded,
                    principal: false,
                    expandida: false,
                    alto: 48,
                    alTocar: () => n.quitarIcono(),
                  ),
              ],
            ),
            const SizedBox(height: 22),
            const EtiquetaG('Tu banner'),
            const SizedBox(height: 8),
            Row(
              children: [
                PildoraG(
                  texto: im.banner == null ? 'Poner una foto' : 'Cambiar la foto',
                  icono: Symbols.photo_library_rounded,
                  principal: false,
                  expandida: false,
                  alto: 48,
                  alTocar: () => _foto(context, ref, circulo: false),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Los colores: el elegido lleva un aro de olivo (sin foto de banner).
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final (i, color) in coloresBanner.indexed)
                  _MuestraColor(
                    color: color,
                    elegido: im.banner == null && im.color == i,
                    alTocar: () {
                      ref.sonar(SonidoUi.toque);
                      n.ponerColor(i);
                    },
                  ),
              ],
            ),
            const SizedBox(height: 22),
            const EtiquetaG('Tu nombre'),
            const SizedBox(height: 8),
            PanelG(
              color: c.superficie2,
              radio: 20,
              padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
              etiqueta: 'Cambiar tu nombre',
              alTocar: () => _nombre(context, ref),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      nombre.isEmpty ? 'Sin nombre' : nombre,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.textos.titleMedium!.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Icon(Symbols.edit_rounded, size: 20, color: c.textoSecundario),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _VistaPrevia extends StatelessWidget {
  const _VistaPrevia();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 150,
    child: Stack(
      children: [
        Positioned(left: 0, right: 0, top: 0, child: BannerPerfil(alto: 112, radio: 20)),
        Positioned(left: 14, bottom: 0, child: IconoPerfil(tamano: 72, aro: 4)),
      ],
    ),
  );
}

class _MuestraColor extends ConsumerWidget {
  const _MuestraColor({required this.color, required this.elegido, required this.alTocar});

  final ColorBanner color;
  final bool elegido;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    return Semantics(
      button: true,
      selected: elegido,
      label: 'Banner ${color.nombre}',
      child: Pulsable(
        escala: 0.88,
        child: GestureDetector(
          onTap: alTocar,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            width: 48,
            height: 48,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: elegido ? c.acento : Colors.transparent, width: 2.5),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.fondo,
                // El negro de «Noche» se perdería en la hoja: un filo para verlo.
                border: color.fondo.computeLuminance() < 0.02
                    ? Border.all(color: c.textoSecundario.withValues(alpha: 0.45), width: 1.5)
                    : null,
              ),
              child: elegido
                  ? Icon(Symbols.check_rounded, size: 20, color: color.fondo.computeLuminance() > 0.4 ? Colors.black : Colors.white)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- encuadrar la foto

/// Encuadra una foto: se arrastra y se pellizca (o la rueda del ratón) dentro del marco, que es
/// redondo para el icono y alargado para el banner. Devuelve el recorte en PNG.
class RecortarFotoPage extends ConsumerStatefulWidget {
  const RecortarFotoPage({super.key, required this.bytes, required this.circulo});

  final Uint8List bytes;
  final bool circulo;

  @override
  ConsumerState<RecortarFotoPage> createState() => _RecortarFotoPageState();
}

class _RecortarFotoPageState extends ConsumerState<RecortarFotoPage> {
  ui.Image? _imagen;
  bool _error = false;
  bool _guardando = false;

  /// 1 = la foto justo cubre el marco.
  double _zoom = 1;

  /// Dónde está el centro de la foto respecto al centro del marco (en puntos de pantalla).
  Offset _centro = Offset.zero;
  Size _marco = Size.zero;

  double _zoomInicio = 1;
  Offset _centroInicio = Offset.zero;
  Offset _focoInicio = Offset.zero;

  @override
  void initState() {
    super.initState();
    unawaited(_leer());
  }

  Future<void> _leer() async {
    try {
      final codec = await ui.instantiateImageCodec(widget.bytes);
      final cuadro = await codec.getNextFrame();
      codec.dispose();
      if (!mounted) {
        cuadro.image.dispose();
        return;
      }
      setState(() => _imagen = cuadro.image);
    } catch (_) {
      if (mounted) setState(() => _error = true);
    }
  }

  @override
  void dispose() {
    _imagen?.dispose();
    super.dispose();
  }

  double _base(ui.Image img) => math.max(_marco.width / img.width, _marco.height / img.height);

  Offset _limitar(Offset c, ui.Image img, double zoom) {
    final k = _base(img) * zoom;
    final mx = math.max(0.0, (img.width * k - _marco.width) / 2);
    final my = math.max(0.0, (img.height * k - _marco.height) / 2);
    return Offset(c.dx.clamp(-mx, mx), c.dy.clamp(-my, my));
  }

  void _zoomA(double zoom, Offset foco, {required Offset desdeFoco, required Offset desdeCentro, required double desdeZoom}) {
    final img = _imagen;
    if (img == null) return;
    final z = zoom.clamp(1.0, 5.0);
    // El punto de la foto que estaba bajo los dedos sigue bajo los dedos.
    final centro = foco - (desdeFoco - desdeCentro) * (z / desdeZoom);
    setState(() {
      _zoom = z;
      _centro = _limitar(centro, img, z);
    });
  }

  Future<void> _guardar() async {
    final img = _imagen;
    if (img == null || _guardando) return;
    setState(() => _guardando = true);
    final k = _base(img) * _zoom;
    final origen = Rect.fromLTWH(
      img.width / 2 - (_centro.dx + _marco.width / 2) / k,
      img.height / 2 - (_centro.dy + _marco.height / 2) / k,
      _marco.width / k,
      _marco.height / k,
    );
    final (ancho, alto) = widget.circulo ? (512, 512) : (1500, (1500 / proporcionBanner).round());
    final grabadora = ui.PictureRecorder();
    Canvas(grabadora).drawImageRect(
      img,
      origen,
      Rect.fromLTWH(0, 0, ancho.toDouble(), alto.toDouble()),
      Paint()..filterQuality = FilterQuality.high,
    );
    final recorte = await grabadora.endRecording().toImage(ancho, alto);
    final datos = await recorte.toByteData(format: ui.ImageByteFormat.png);
    recorte.dispose();
    if (!mounted) return;
    Navigator.of(context).pop(datos?.buffer.asUint8List());
  }

  @override
  Widget build(BuildContext context) {
    final img = _imagen;
    return PaginaG(
      cerrar: true,
      titulo: widget.circulo ? 'Encuadra tu icono' : 'Encuadra tu banner',
      abajo: PildoraG(
        texto: _guardando ? 'Guardando…' : 'Guardar',
        icono: Symbols.check_rounded,
        sonido: null,
        alTocar: img == null || _guardando ? null : _guardar,
      ),
      child: _error
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Text('No se ha podido abrir esta foto. Prueba con otra.', textAlign: TextAlign.center, style: context.textos.bodyLarge),
              ),
            )
          : LayoutBuilder(
              builder: (context, caja) {
                final ancho = math.min(caja.maxWidth - 48, 520.0);
                final lado = widget.circulo ? math.min(ancho, caja.maxHeight - 120) : ancho;
                _marco = Size(lado, widget.circulo ? lado : lado / proporcionBanner);
                final centroCaja = Offset(caja.maxWidth / 2, caja.maxHeight / 2 - 20);
                final marco = Rect.fromCenter(center: centroCaja, width: _marco.width, height: _marco.height);
                if (img == null) return const Center(child: CircularProgressIndicator());
                final k = _base(img) * _zoom;
                final (w, h) = (img.width * k, img.height * k);
                return Listener(
                  // La rueda del ratón acerca y aleja (en el PC no hay pellizco).
                  onPointerSignal: (e) {
                    if (e is PointerScrollEvent) {
                      final foco = e.localPosition - centroCaja;
                      _zoomA(_zoom * (e.scrollDelta.dy > 0 ? 0.9 : 1.1), foco, desdeFoco: foco, desdeCentro: _centro, desdeZoom: _zoom);
                    }
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onScaleStart: (d) {
                      _zoomInicio = _zoom;
                      _centroInicio = _centro;
                      _focoInicio = d.localFocalPoint - centroCaja;
                    },
                    onScaleUpdate: (d) => _zoomA(
                      _zoomInicio * d.scale,
                      d.localFocalPoint - centroCaja,
                      desdeFoco: _focoInicio,
                      desdeCentro: _centroInicio,
                      desdeZoom: _zoomInicio,
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          left: centroCaja.dx + _centro.dx - w / 2,
                          top: centroCaja.dy + _centro.dy - h / 2,
                          width: w,
                          height: h,
                          child: RawImage(image: img, fit: BoxFit.fill, filterQuality: FilterQuality.medium),
                        ),
                        Positioned.fill(
                          child: IgnorePointer(child: CustomPaint(painter: _Mascara(marco, circulo: widget.circulo, fondo: context.colores.fondo))),
                        ),
                        Positioned(
                          left: 24,
                          right: 24,
                          top: marco.bottom + 18,
                          child: Text(
                            'Arrastra para mover · pellizca para acercar',
                            textAlign: TextAlign.center,
                            style: context.textos.bodyMedium!.copyWith(color: context.colores.textoSecundario),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}

/// Oscurece todo menos el marco y le pone un filo blanco fino.
class _Mascara extends CustomPainter {
  _Mascara(this.marco, {required this.circulo, required this.fondo});

  final Rect marco;
  final bool circulo;
  final Color fondo;

  @override
  void paint(Canvas canvas, Size size) {
    final hueco = circulo ? (Path()..addOval(marco)) : (Path()..addRRect(RRect.fromRectAndRadius(marco, const Radius.circular(kRadioPanel))));
    final fuera = Path.combine(PathOperation.difference, Path()..addRect(Offset.zero & size), hueco);
    canvas.drawPath(fuera, Paint()..color = fondo.withValues(alpha: 0.72));
    canvas.drawPath(
      hueco,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  @override
  bool shouldRepaint(_Mascara a) => a.marco != marco || a.circulo != circulo;
}
