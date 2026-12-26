// Animaciones pequeñas que se usan en toda la app: números que cuentan, listas que
// aparecen poco a poco y pestañas que entran con un fundido. (Las barras de progreso
// que se rellenan son BarraProgreso, en componentes.dart.)
//
// Todas respetan "Quitar animaciones" del sistema (MediaQuery.disableAnimations):
// si está activado, se ven ya en su sitio, sin moverse.
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';

bool sinAnimaciones(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

final _enTests = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

/// Para las animaciones que no acaban nunca (ondas, formas que giran): tampoco
/// en los tests, que esperan a que todo se quede quieto (pumpAndSettle).
bool sinAnimacionesSinFin(BuildContext context) => sinAnimaciones(context) || _enTests;

/// Un número entero que cuenta hasta su valor cuando cambia.
class NumeroAnimado extends StatelessWidget {
  const NumeroAnimado({super.key, required this.valor, required this.style, this.sufijo = ''});

  final int valor;
  final TextStyle style;
  final String sufijo;

  @override
  Widget build(BuildContext context) {
    if (sinAnimaciones(context)) return Text('$valor$sufijo', style: style);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: valor.toDouble()),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('${v.round()}$sufijo', style: style),
    );
  }
}

/// Un elemento de una lista que aparece subiendo un poco y con un fundido,
/// un instante después del anterior (según su [indice]). Solo la primera vez que se dibuja.
class AparecerEnLista extends StatefulWidget {
  const AparecerEnLista({super.key, required this.indice, required this.child});

  final int indice;
  final Widget child;

  @override
  State<AparecerEnLista> createState() => _AparecerEnListaState();
}

class _AparecerEnListaState extends State<AparecerEnLista> with SingleTickerProviderStateMixin {
  static const _dura = 380;

  // El retraso va dentro de la propia animación (sin temporizadores aparte).
  // Como mucho 8 escalones: en listas largas, los de abajo no esperan tanto.
  late final _retraso = 45 * widget.indice.clamp(0, 8);
  late final _control = AnimationController(vsync: this, duration: Duration(milliseconds: _dura + _retraso));
  late final _curva = CurvedAnimation(
    parent: _control,
    curve: Interval(_retraso / (_dura + _retraso), 1, curve: Curves.easeOutCubic),
  );
  bool _empezado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_empezado) return;
    _empezado = true;
    if (sinAnimaciones(context)) {
      _control.value = 1;
    } else {
      _control.forward();
    }
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _curva,
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.08), end: Offset.zero).animate(_curva),
        child: widget.child,
      ),
    );
  }
}

/// Una pestaña que, al volver a ella, entra con un fundido y subiendo un poco
/// (para el IndexedStack de la barra de abajo: las demás siguen vivas, sin moverse).
class PestanaAnimada extends StatefulWidget {
  const PestanaAnimada({super.key, required this.activa, required this.child});

  final bool activa;
  final Widget child;

  @override
  State<PestanaAnimada> createState() => _PestanaAnimadaState();
}

class _PestanaAnimadaState extends State<PestanaAnimada> with SingleTickerProviderStateMixin {
  late final _control = AnimationController(vsync: this, duration: const Duration(milliseconds: 260), value: 1);
  late final _curva = CurvedAnimation(parent: _control, curve: Curves.easeOutCubic);

  @override
  void didUpdateWidget(PestanaAnimada antes) {
    super.didUpdateWidget(antes);
    if (widget.activa && !antes.activa && !sinAnimaciones(context)) _control.forward(from: 0);
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: Tween<double>(begin: 0.35, end: 1).animate(_curva),
      child: SlideTransition(
        position: Tween(begin: const Offset(0, 0.015), end: Offset.zero).animate(_curva),
        child: widget.child,
      ),
    );
  }
}

/// Envuelve cada elemento de una lista en [AparecerEnLista] (los huecos no cuentan para el escalón).
List<Widget> escalonar(List<Widget> elementos) {
  var i = 0;
  return [
    for (final e in elementos) e is SizedBox ? e : AparecerEnLista(indice: i++, child: e),
  ];
}
