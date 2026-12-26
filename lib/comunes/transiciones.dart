// Abrir una pantalla desde la tarjeta que se ha tocado: la tarjeta crece hasta
// ocupar la pantalla y se convierte en ella (el "container transform" de
// Material). Al volver atrás, la pantalla se encoge hasta la tarjeta.
import 'dart:ui' show lerpDouble;

import 'package:material_ui/material_ui.dart';

import '../theme/colores_comfy.dart';
import '../theme/tema_app.dart';
import 'animaciones.dart';

/// Abre [pagina] creciendo desde [origen] (el contexto de lo que se ha tocado).
/// Sin animaciones (o si no se sabe dónde está), se abre como siempre.
Future<T?> abrirDesde<T>(BuildContext origen, Widget pagina, {double radio = Radios.tarjetaGrande}) {
  final nav = Navigator.of(origen);
  final caja = origen.findRenderObject();
  final capa = nav.overlay?.context.findRenderObject();
  if (caja is! RenderBox || !caja.hasSize || capa is! RenderBox || sinAnimaciones(origen)) {
    return nav.push(MaterialPageRoute<T>(builder: (_) => pagina));
  }
  final desde = caja.localToGlobal(Offset.zero, ancestor: capa) & caja.size;
  return nav.push(_RutaDesdeTarjeta<T>(desde: desde, radio: radio, pagina: pagina, fondo: origen.colores.fondo));
}

class _RutaDesdeTarjeta<T> extends PageRoute<T> {
  _RutaDesdeTarjeta({required this.desde, required this.radio, required this.pagina, required this.fondo});

  final Rect desde;
  final double radio;
  final Widget pagina;
  final Color fondo;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 450);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 380);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) => pagina;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curva = CurvedAnimation(
      parent: animation,
      curve: Curves.easeInOutCubicEmphasized,
      reverseCurve: Curves.easeInOutCubicEmphasized.flipped,
    );
    final pantalla = MediaQuery.sizeOf(context);
    // Siempre el mismo árbol (si cambiara al acabar, la pantalla perdería su estado).
    return AnimatedBuilder(
      animation: curva,
      child: SizedBox.fromSize(size: pantalla, child: child),
      builder: (context, pagina) {
        final t = curva.value;
        final rect = Rect.lerp(desde, Offset.zero & pantalla, t)!;
        // El contenido aparece cuando la tarjeta ya ha crecido un poco.
        final opacidad = const Interval(0.15, 0.7).transform(animation.value);
        return Stack(
          children: [
            // La pantalla de debajo se oscurece un poco.
            Positioned.fill(
              child: IgnorePointer(child: ColoredBox(color: Colors.black.withValues(alpha: 0.22 * t))),
            ),
            Positioned.fromRect(
              rect: rect,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(lerpDouble(radio, 0, t)!),
                child: ColoredBox(
                  color: fondo,
                  child: Opacity(
                    opacity: opacidad,
                    // A tamaño de pantalla y encogida para caber: así no se recoloca nada.
                    child: FittedBox(
                      fit: BoxFit.fitWidth,
                      alignment: Alignment.topCenter,
                      clipBehavior: Clip.hardEdge,
                      child: pagina,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
