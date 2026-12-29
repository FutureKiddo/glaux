// En el ordenador, la portada de cada sección va a lo ancho (Hoy en tres columnas, la semana
// entera...), pero las páginas que se abren encima (Ajustes, un editor, una lista) se quedan
// centradas y como mucho de kAnchoPagina: a lo ancho de un monitor, una lista se lee mal.
// Las que sí aprovechan el sitio (el Pomodoro en grande) llevan PaginaAncha.
import 'package:material_ui/material_ui.dart';

import 'marco.dart' show PantallaCompleta;

/// El ancho máximo de una página abierta encima, en el ordenador.
const double kAnchoPagina = 920;

/// Una página que en el ordenador va a todo lo ancho (no se centra).
abstract interface class PaginaAncha {}

/// Las transiciones de las páginas en el ordenador: las de [base], con la página centrada.
class TransicionesEscritorio extends PageTransitionsBuilder {
  const TransicionesEscritorio(this.base);

  final PageTransitionsBuilder base;

  /// Si la página de cada ruta va a lo ancho (se mira una vez por ruta).
  static final _anchas = Expando<bool>('anchas');

  static bool _ancha(PageRoute<dynamic> ruta, BuildContext context) => _anchas[ruta] ??=
      ruta.isFirst || (ruta is MaterialPageRoute && ruta.builder(context) is PaginaAncha);

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => base.buildTransitions<T>(
    route,
    context,
    animation,
    secondaryAnimation,
    _ancha(route, context) ? child : _Centrada(child: child),
  );
}

/// La página en el centro, como mucho de kAnchoPagina, con el fondo detrás a lo ancho.
class _Centrada extends StatelessWidget {
  const _Centrada({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    // El lector de PDF y la alarma piden toda la pantalla: entonces, a lo ancho.
    listenable: PantallaCompleta.cambios,
    builder: (context, _) {
      final mq = MediaQuery.of(context);
      if (PantallaCompleta.activa || mq.size.width <= kAnchoPagina) return child;
      return ColoredBox(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: Center(
          child: SizedBox(
            width: kAnchoPagina,
            child: MediaQuery(data: mq.copyWith(size: Size(kAnchoPagina, mq.size.height)), child: child),
          ),
        ),
      );
    },
  );
}
