// Lo común de las pantallas de Glaux para el ordenador (Windows, Mac): cuándo se usan, la
// tecla dibujada («Ctrl N»), el menú del clic derecho y el panel con título.
import 'package:flutter/gestures.dart' show kSecondaryMouseButton;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../comunes/animaciones.dart' show escalonar;
import '../comunes/glaux.dart';
import '../core/plataforma.dart';
import '../theme/colores_comfy.dart';
import '../theme/marmol.dart';

/// Desde este ancho de contenido (sin la barra lateral) salen las pantallas de PC; por
/// debajo, en una ventana estrecha, las de siempre (las del móvil y la tablet).
const double kAnchoPc = 900;

/// Desde este ancho, Hoy y Asignaturas van en tres columnas (si no, en dos).
const double kAnchoPcTres = 1120;

/// ¿Pantallas de PC? En el ordenador y con sitio. En Android y en el iPhone nunca.
bool usarPc(double ancho) => esEscritorio && ancho >= kAnchoPc;

/// Una tecla dibujada, como en los atajos: «Ctrl K», «Esc», «F11».
class TeclaPc extends StatelessWidget {
  const TeclaPc(this.texto, {super.key, this.oscura = false});

  final String texto;

  /// Encima del olivo (la sección elegida, el botón grande).
  final bool oscura;

  @override
  Widget build(BuildContext context) => Container(
    height: 22,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: oscura ? Marmol.sobreOlivo.withValues(alpha: 0.14) : Marmol.panel3,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Text(
      texto,
      maxLines: 1,
      softWrap: false,
      style: TextStyle(
        fontFamily: Marmol.cuerpo,
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: oscura ? Marmol.sobreOlivo2 : Marmol.plata,
      ),
    ),
  );
}

/// Un panel de PC con su título grande, algo a la derecha del título y el contenido.
class PanelPc extends StatelessWidget {
  const PanelPc({super.key, required this.titulo, required this.child, this.extra, this.expandir = false, this.padding});

  final String titulo;
  final Widget child;

  /// A la derecha del título (un número, un botón...).
  final Widget? extra;

  /// El contenido ocupa el alto que quede (p. ej. una lista que se desplaza dentro).
  final bool expandir;

  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => PanelG(
    padding: padding ?? const EdgeInsets.fromLTRB(20, 16, 20, 18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: expandir ? MainAxisSize.max : MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(child: Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: tituloG(context, 21))),
            ?extra,
          ],
        ),
        const SizedBox(height: 12),
        if (expandir) Expanded(child: child) else child,
      ],
    ),
  );
}

/// Una opción del menú del clic derecho.
class OpcionPc {
  const OpcionPc(this.texto, this.alElegir, {this.tecla, this.peligro = false, this.separarAntes = false});

  final String texto;
  final VoidCallback alElegir;

  /// La tecla que hace lo mismo («Espacio», «Supr»...).
  final String? tecla;

  /// Rojo (borrar).
  final bool peligro;

  /// Con una raya encima (para apartar «Borrar»).
  final bool separarAntes;
}

/// El menú del clic derecho, donde está el ratón.
Future<void> mostrarMenuPc(BuildContext context, Offset posicion, List<OpcionPc> opciones) async {
  final c = context.colores;
  final rojo = Theme.of(context).colorScheme.error;
  final caja = Overlay.of(context).context.findRenderObject()! as RenderBox;
  final elegida = await showMenu<int>(
    context: context,
    position: RelativeRect.fromRect(posicion & const Size(1, 1), Offset.zero & caja.size),
    color: Marmol.panel2,
    elevation: 12,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    menuPadding: const EdgeInsets.symmetric(vertical: 6),
    constraints: const BoxConstraints(minWidth: 240, maxWidth: 320),
    items: [
      for (final (i, o) in opciones.indexed) ...[
        if (o.separarAntes) const PopupMenuDivider(height: 9),
        PopupMenuItem<int>(
          value: i,
          height: 40,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  o.texto,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textos.bodyMedium!.copyWith(color: o.peligro ? rojo : c.texto, fontWeight: FontWeight.w500),
                ),
              ),
              if (o.tecla != null) ...[
                const SizedBox(width: 16),
                Text(o.tecla!, style: context.textos.labelMedium!.copyWith(color: o.peligro ? rojo : c.textoSecundario)),
              ],
            ],
          ),
        ),
      ],
    ],
  );
  if (elegida != null) opciones[elegida].alElegir();
}

/// Dónde se hizo el último clic derecho (y cuándo): los menús de siempre (las hojas de abajo
/// del móvil) salen en el ordenador como menú del ratón, en ese sitio.
abstract final class UltimoClicDerecho {
  static Offset? _posicion;
  static DateTime? _cuando;

  static void anotar(PointerDownEvent e) {
    if (e.buttons & kSecondaryMouseButton == 0) return;
    _posicion = e.position;
    _cuando = DateTime.now();
  }

  /// La posición, si el clic fue hace nada (si no, el menú viene de un botón o del teclado).
  static Offset? get reciente {
    final cuando = _cuando;
    if (!esEscritorio || cuando == null || DateTime.now().difference(cuando) > const Duration(milliseconds: 800)) return null;
    return _posicion;
  }

  /// Para que un menú abierto con un botón después no salga en el sitio viejo.
  static void olvidar() => _cuando = null;
}

/// Si estás en el PC, el clic derecho hace [alClicDerecho] (con la posición del ratón).
GestureTapUpCallback? clicDerechoPc(void Function(Offset posicion) alClicDerecho) =>
    esEscritorio ? (d) => alClicDerecho(d.globalPosition) : null;

/// La cabecera de una sección de PC: el título enorme a la izquierda y lo demás a la derecha.
class CabeceraPc extends ConsumerWidget {
  const CabeceraPc({super.key, required this.titulo, this.encima, this.debajo, this.acciones = const []});

  final String titulo;

  /// Encima del título, pequeño (la fecha).
  final String? encima;

  /// Debajo del título (las etiquetas de la racha y la cuenta atrás).
  final Widget? debajo;

  final List<Widget> acciones;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (encima != null) ...[
                Text(
                  encima!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textos.labelLarge!.copyWith(color: c.textoSecundario, fontSize: 15, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 2),
              ],
              Text(titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: tituloG(context, 52)),
              if (debajo != null) ...[const SizedBox(height: 12), debajo!],
            ],
          ),
        ),
        for (final (i, a) in acciones.indexed) ...[if (i > 0) const SizedBox(width: 12), a],
      ],
    );
  }
}

/// Cómo es un botón de PC: olivo (lo principal), blanco o gris.
enum EstiloBotonPc { olivo, blanco, gris }

/// Un botón en píldora con su icono, su texto y, si tiene, su atajo dibujado.
class BotonPc extends StatelessWidget {
  const BotonPc({
    super.key,
    required this.texto,
    required this.alTocar,
    this.icono,
    this.tecla,
    this.estilo = EstiloBotonPc.blanco,
    this.alto = 48,
  });

  final String texto;
  final VoidCallback? alTocar;
  final IconData? icono;
  final String? tecla;
  final EstiloBotonPc estilo;
  final double alto;

  @override
  Widget build(BuildContext context) {
    final (fondo, tinta) = switch (estilo) {
      EstiloBotonPc.olivo => (Marmol.olivo, Marmol.sobreOlivo),
      EstiloBotonPc.blanco => (Marmol.texto, Marmol.fondo),
      EstiloBotonPc.gris => (Marmol.panel2, Marmol.texto),
    };
    return Opacity(
      opacity: alTocar == null ? 0.45 : 1,
      child: Material(
        color: fondo,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: SizedBox(
            height: alto,
            child: Padding(
              padding: EdgeInsets.only(left: icono == null ? 20 : 16, right: tecla == null ? 20 : 12),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icono != null) ...[Icon(icono, size: 20, color: tinta), const SizedBox(width: 8)],
                  Flexible(
                    child: Text(
                      texto,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontFamily: Marmol.cuerpo, fontWeight: FontWeight.w700, fontSize: 15.5, color: tinta),
                    ),
                  ),
                  if (tecla != null) ...[const SizedBox(width: 10), TeclaPc(tecla!, oscura: estilo != EstiloBotonPc.gris)],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Una etiqueta en píldora con su icono («9 días seguidos», «EBAU en 232 días»).
class EtiquetaPc extends StatelessWidget {
  const EtiquetaPc({super.key, required this.icono, required this.texto, this.color});

  final IconData icono;
  final String texto;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 7, 14, 7),
      decoration: const ShapeDecoration(shape: StadiumBorder(), color: Marmol.panel),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, fill: 1, color: color ?? c.textoSecundario),
          const SizedBox(width: 6),
          Text(texto, style: context.textos.labelLarge!.copyWith(color: c.texto, fontWeight: FontWeight.w600, fontSize: 14)),
        ],
      ),
    );
  }
}

/// Una columna de PC que se desplaza sola si no cabe (con lo de dentro uno debajo de otro).
class ColumnaPc extends StatelessWidget {
  const ColumnaPc({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.only(bottom: 28),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: escalonar(children)),
  );
}
