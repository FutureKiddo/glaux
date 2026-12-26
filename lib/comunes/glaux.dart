// Las piezas de Glaux 2 (la familia de Elysium con el Olivo de Glaux): paneles sin borde,
// píldoras, números grandes, el anillo doble del foco, barras por partes, la casilla que
// rebota, la rueda de la vida en pequeño y la lechuza. Todo suena (core/sonidos_ui.dart),
// se mueve con muelles (Muelles) y se queda quieto con «Quitar animaciones».
import 'dart:math' as math;

import 'package:flutter/physics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../core/sonidos_ui.dart';
import '../theme/colores_comfy.dart';
import '../theme/marmol.dart';
import 'animaciones.dart';
import 'expresivo.dart';

/// Radio de los paneles de Glaux 2.
const kRadioPanel = 24.0;

/// Ancho máximo del contenido en tablet y ordenador (las páginas no se estiran sin fin).
const kAnchoContenido = 640.0;

// ------------------------------------------------------------------ texto

/// Etiqueta pequeña en minúsculas («Cartera», «Racha de estudio»), gris o del color que se diga.
class EtiquetaG extends StatelessWidget {
  const EtiquetaG(this.texto, {super.key, this.color, this.maxLineas = 1});

  final String texto;
  final Color? color;
  final int maxLineas;

  @override
  Widget build(BuildContext context) => Text(
    texto,
    maxLines: maxLineas,
    overflow: TextOverflow.ellipsis,
    style: context.textos.labelLarge!.copyWith(
      color: color ?? context.colores.textoSecundario,
      fontWeight: FontWeight.w500,
      fontSize: 13.5,
      height: 1.25,
    ),
  );
}

/// Títulos de Glaux: Inter Tight muy negra y apretada.
TextStyle tituloG(BuildContext context, double tamano, {Color? color}) => TextStyle(
  fontFamily: Marmol.titulos,
  fontWeight: FontWeight.w800,
  fontSize: tamano,
  height: 1.02,
  letterSpacing: -tamano * 0.035,
  color: color ?? context.colores.texto,
);

/// Un número grande que cuenta hasta su valor (con su unidad pequeña al lado: «26 min»).
class NumeroG extends StatelessWidget {
  const NumeroG({super.key, required this.valor, this.unidad, this.tamano = 34, this.color, this.de});

  final int valor;
  final String? unidad;
  final double tamano;
  final Color? color;

  /// «45/120»: el total, después de la barra.
  final int? de;

  @override
  Widget build(BuildContext context) {
    final estilo = tituloG(context, tamano, color: color);
    String texto(int v) => [de == null ? '$v' : '$v/$de', ?unidad].join(' ');
    if (sinAnimaciones(context)) return Text(texto(valor), style: estilo, maxLines: 1);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: valor.toDouble()),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(texto(v.round()), style: estilo, maxLines: 1, softWrap: false),
    );
  }
}

// ------------------------------------------------------------------ paneles y botones

/// Panel gris sin borde. Si se puede tocar, se hunde un poco, suena y rebota.
/// Con [abre], la pantalla crece desde el panel.
class PanelG extends ConsumerWidget {
  const PanelG({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 18),
    this.alTocar,
    this.radio = kRadioPanel,
    this.etiqueta,
  });

  final Widget child;
  final Color? color;
  final EdgeInsetsGeometry padding;
  final VoidCallback? alTocar;
  final double radio;

  /// Para el lector de pantalla (si se puede tocar).
  final String? etiqueta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toque = alTocar;
    final panel = Material(
      color: color ?? context.colores.superficie,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(radio)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: toque == null
            ? null
            : () {
                ref.sonar(SonidoUi.toque);
                toque();
              },
        child: Padding(padding: padding, child: child),
      ),
    );
    if (toque == null) return panel;
    return Semantics(button: true, label: etiqueta, child: Pulsable(escala: 0.975, child: panel));
  }
}

/// La píldora grande: [principal] en olivo (la acción de la pantalla); si no, gris.
class PildoraG extends ConsumerWidget {
  const PildoraG({
    super.key,
    required this.texto,
    this.icono,
    required this.alTocar,
    this.principal = true,
    this.alto = 58,
    this.sonido = SonidoUi.toque,
    this.expandida = true,
  });

  final String texto;
  final IconData? icono;
  final VoidCallback? alTocar;
  final bool principal;
  final double alto;
  final SonidoUi? sonido;

  /// Ocupa todo el ancho que tenga.
  final bool expandida;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final fondo = principal ? c.acento : c.superficie2;
    final tinta = principal ? c.sobreAcento : c.texto;
    final toque = alTocar;
    final contenido = Row(
      mainAxisSize: expandida ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icono != null) ...[Icon(icono, size: 22, fill: 1, color: tinta), const SizedBox(width: 8)],
        Flexible(
          child: Text(
            texto,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontFamily: Marmol.cuerpo, fontWeight: FontWeight.w700, fontSize: 17, color: tinta, letterSpacing: -0.2),
          ),
        ),
      ],
    );
    return Pulsable(
      escala: 0.96,
      activo: toque != null,
      child: Opacity(
        opacity: toque == null ? 0.45 : 1,
        child: Material(
          color: fondo,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: toque == null
                ? null
                : () {
                    if (sonido != null) ref.sonar(sonido!);
                    toque();
                  },
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: alto),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 22), child: contenido),
            ),
          ),
        ),
      ),
    );
  }
}

/// Botón redondo con un icono (los de arriba: buscar, menú, cerrar, sonido).
class BotonRedondoG extends ConsumerWidget {
  const BotonRedondoG({super.key, required this.icono, required this.pista, required this.alTocar, this.fondo, this.color, this.tamano = 44});

  final IconData icono;
  final String pista;
  final VoidCallback alTocar;
  final Color? fondo;
  final Color? color;
  final double tamano;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Tooltip(
    message: pista,
    child: Pulsable(
      escala: 0.88,
      child: Material(
        color: fondo ?? context.colores.superficie,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            ref.sonar(SonidoUi.toque);
            alTocar();
          },
          child: SizedBox(
            width: tamano,
            height: tamano,
            child: Icon(icono, size: tamano * 0.48, color: color ?? context.colores.texto, semanticLabel: pista),
          ),
        ),
      ),
    ),
  );
}

/// Chip de una asignatura o un filtro: gris, o en olivo si está elegido.
class ChipG extends ConsumerWidget {
  const ChipG({super.key, required this.texto, this.elegido = false, this.alTocar, this.fondo});

  final String texto;
  final bool elegido;
  final VoidCallback? alTocar;
  final Color? fondo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final toque = alTocar;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: ShapeDecoration(shape: const StadiumBorder(), color: elegido ? c.acento : (fondo ?? c.superficie2)),
      child: Material(
        type: MaterialType.transparency,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: toque == null
              ? null
              : () {
                  ref.sonar(SonidoUi.toque);
                  toque();
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            child: Text(
              texto,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textos.labelLarge!.copyWith(
                color: elegido ? c.sobreAcento : c.texto,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ casilla

/// La casilla redonda de Glaux: al marcarla se llena de olivo con un rebote, suena y el texto se tacha.
class CasillaG extends ConsumerStatefulWidget {
  const CasillaG({super.key, required this.hecho, required this.alCambiar, this.tamano = 26, this.etiqueta});

  final bool hecho;
  final ValueChanged<bool>? alCambiar;
  final double tamano;
  final String? etiqueta;

  @override
  ConsumerState<CasillaG> createState() => _CasillaGState();
}

class _CasillaGState extends ConsumerState<CasillaG> with SingleTickerProviderStateMixin {
  late final _control = AnimationController.unbounded(vsync: this, value: widget.hecho ? 1 : 0);

  @override
  void didUpdateWidget(CasillaG antes) {
    super.didUpdateWidget(antes);
    if (antes.hecho != widget.hecho) _ir(widget.hecho ? 1 : 0);
  }

  void _ir(double destino) {
    if (sinAnimaciones(context)) {
      _control.value = destino;
      return;
    }
    _control.animateWith(SpringSimulation(Muelles.rapido, _control.value, destino, _control.velocity));
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final cambiar = widget.alCambiar;
    return Semantics(
      checked: widget.hecho,
      label: widget.etiqueta,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: cambiar == null
            ? null
            : () {
                ref.sonar(widget.hecho ? SonidoUi.desmarcar : SonidoUi.marcar);
                cambiar(!widget.hecho);
              },
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: AnimatedBuilder(
            animation: _control,
            builder: (context, _) {
              final v = _control.value;
              final lleno = v.clamp(0.0, 1.0);
              // Al marcar, crece un poco por encima de su tamaño y vuelve (el muelle rebota).
              final escala = 1 + 0.18 * math.sin(math.pi * lleno) + (v - lleno) * 0.6;
              return Transform.scale(
                scale: escala.clamp(0.7, 1.35),
                child: SizedBox.square(
                  dimension: widget.tamano,
                  child: CustomPaint(painter: _PintaCasilla(lleno, c.acento, c.superficie2, c.sobreAcento)),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _PintaCasilla extends CustomPainter {
  _PintaCasilla(this.v, this.color, this.vacia, this.tinta);
  final double v;
  final Color color;
  final Color vacia;
  final Color tinta;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final r = size.width / 2;
    canvas.drawCircle(centro, r, Paint()..color = Color.lerp(vacia, color, v)!);
    if (v <= 0.02) return;
    // La marca se dibuja de izquierda a derecha.
    final camino = Path()
      ..moveTo(size.width * 0.28, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.67)
      ..lineTo(size.width * 0.73, size.height * 0.36);
    final medida = camino.computeMetrics().first;
    final trozo = medida.extractPath(0, medida.length * Curves.easeOut.transform(v.clamp(0.0, 1.0)));
    canvas.drawPath(
      trozo,
      Paint()
        ..color = tinta
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.11
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_PintaCasilla a) => a.v != v || a.color != color;
}

/// Texto que se tacha (y se apaga) cuando algo está hecho, con una raya que lo cruza.
class TextoTachable extends StatelessWidget {
  const TextoTachable(this.texto, {super.key, required this.hecho, this.estilo, this.maxLineas = 2});

  final String texto;
  final bool hecho;
  final TextStyle? estilo;
  final int maxLineas;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final base = (estilo ?? context.textos.bodyLarge!).copyWith(fontWeight: FontWeight.w500);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: hecho ? 1 : 0),
      duration: sinAnimaciones(context) ? Duration.zero : const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
      builder: (context, t, _) => Text(
        texto,
        maxLines: maxLineas,
        overflow: TextOverflow.ellipsis,
        style: base.copyWith(
          color: Color.lerp(base.color ?? c.texto, c.textoSecundario, t),
          decoration: t > 0.5 ? TextDecoration.lineThrough : null,
          decorationColor: c.textoSecundario,
          decorationThickness: 1.6,
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ progreso

/// Barra por partes (las sesiones de hoy, las metas de la semana): cada parte se llena después de la anterior.
class BarraPartes extends StatelessWidget {
  const BarraPartes({super.key, required this.partes, this.alto = 10, this.hueco = 5, this.color});

  /// Lo lleno de cada parte, de 0 a 1.
  final List<double> partes;
  final double alto;
  final double hueco;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final col = color ?? c.acento;
    final quieto = sinAnimaciones(context);
    return SizedBox(
      height: alto,
      child: Row(
        children: [
          for (final (i, p) in partes.indexed) ...[
            if (i > 0) SizedBox(width: hueco),
            Expanded(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: p.clamp(0.0, 1.0)),
                duration: quieto ? Duration.zero : Duration(milliseconds: 520 + 90 * i),
                curve: Interval(math.min(0.6, i * 0.12), 1, curve: Curves.easeOutCubic),
                builder: (context, v, _) => CustomPaint(painter: _PintaParte(v, col, c.superficie2), child: const SizedBox.expand()),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PintaParte extends CustomPainter {
  _PintaParte(this.v, this.color, this.fondo);
  final double v;
  final Color color;
  final Color fondo;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, r), Paint()..color = fondo);
    if (v <= 0) return;
    final w = math.max(size.height, size.width * v);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, 0, w, size.height), r), Paint()..color = color.withValues(alpha: v < 1 ? 0.92 : 1));
  }

  @override
  bool shouldRepaint(_PintaParte a) => a.v != v || a.color != color;
}

/// Un anillo de progreso que se rellena con un muelle (el «Estudio 45′» del inicio).
class AnilloG extends StatelessWidget {
  const AnilloG({super.key, required this.valor, this.tamano = 68, this.grosor = 7, this.child, this.color});

  final double valor;
  final double tamano;
  final double grosor;
  final Widget? child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return SizedBox.square(
      dimension: tamano,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: valor.clamp(0.0, 1.0)),
        duration: sinAnimaciones(context) ? Duration.zero : const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, v, hijo) => CustomPaint(
          painter: _PintaAnillos([(v, color ?? c.acento, c.superficie2, grosor)]),
          child: Center(child: hijo),
        ),
        child: child,
      ),
    );
  }
}

/// El anillo doble del foco: por fuera lo que llevas de esta sesión; por dentro, lo de hoy.
class AnilloDobleG extends StatelessWidget {
  const AnilloDobleG({super.key, required this.sesion, required this.dia, this.tamano = 280, this.child, this.colorSesion});

  final double sesion;
  final double dia;
  final double tamano;
  final Widget? child;
  final Color? colorSesion;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final col = colorSesion ?? c.acento;
    final g = tamano * 0.04;
    return SizedBox.square(
      dimension: tamano,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: dia.clamp(0.0, 1.0)),
        duration: sinAnimaciones(context) ? Duration.zero : const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (context, vDia, hijo) => CustomPaint(
          painter: _PintaAnillos([
            (sesion.clamp(0.0, 1.0), col, c.superficie2, g),
            (vDia, Color.lerp(col, c.fondo, 0.45)!, c.superficie, g * 0.55),
          ], separacion: g * 1.4),
          child: Center(child: hijo),
        ),
        child: child,
      ),
    );
  }
}

class _PintaAnillos extends CustomPainter {
  _PintaAnillos(this.anillos, {this.separacion = 0});

  /// (lleno, color, fondo, grosor), de fuera a dentro.
  final List<(double, Color, Color, double)> anillos;
  final double separacion;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    var r = size.shortestSide / 2;
    for (final (v, color, fondo, grosor) in anillos) {
      r -= grosor / 2;
      final pincel = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = grosor
        ..strokeCap = StrokeCap.round;
      canvas.drawCircle(centro, r, pincel..color = fondo);
      if (v > 0) {
        canvas.drawArc(Rect.fromCircle(center: centro, radius: r), -math.pi / 2, 2 * math.pi * v, false, pincel..color = color);
      }
      r -= grosor / 2 + separacion;
    }
  }

  @override
  bool shouldRepaint(_PintaAnillos a) =>
      a.anillos.length != anillos.length || [for (var i = 0; i < anillos.length; i++) a.anillos[i] != anillos[i]].any((x) => x);
}

// ------------------------------------------------------------------ rueda de la vida

/// La rueda de la vida en pequeño: un polígono con las 8 notas (1–10) que crece al aparecer.
class RadarG extends StatelessWidget {
  const RadarG({super.key, required this.notas, this.tamano = 96});

  final List<int?> notas;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return SizedBox.square(
      dimension: tamano,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: sinAnimaciones(context) ? Duration.zero : const Duration(milliseconds: 900),
        curve: Curves.easeOutBack,
        builder: (context, t, _) => CustomPaint(painter: _PintaRadar(notas, t, c.acento, c.superficie2)),
      ),
    );
  }
}

class _PintaRadar extends CustomPainter {
  _PintaRadar(this.notas, this.t, this.color, this.fondo);
  final List<int?> notas;
  final double t;
  final Color color;
  final Color fondo;

  @override
  void paint(Canvas canvas, Size size) {
    final n = notas.length;
    if (n < 3) return;
    final centro = size.center(Offset.zero);
    final r = size.shortestSide / 2;
    Offset punto(int i, double radio) {
      final a = -math.pi / 2 + 2 * math.pi * i / n;
      return centro + Offset(math.cos(a), math.sin(a)) * radio;
    }

    final base = Path()..addPolygon([for (var i = 0; i < n; i++) punto(i, r)], true);
    canvas.drawPath(base, Paint()..color = fondo);
    final forma = Path()..addPolygon([for (var i = 0; i < n; i++) punto(i, r * t * ((notas[i] ?? 0) / 10).clamp(0.08, 1.0))], true);
    canvas.drawPath(forma, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PintaRadar a) => a.t != t || a.color != color || a.notas.join() != notas.join();
}

// ------------------------------------------------------------------ la lechuza

/// La lechuza de Glaux, dibujada (no es un emoji): la cara con las orejas, los ojos grandes y el pico.
class LechuzaG extends StatelessWidget {
  const LechuzaG({super.key, this.tamano = 20, this.color, this.ojos});

  final double tamano;
  final Color? color;

  /// El color de los ojos (y el pico): el del fondo que tenga detrás, para que sean huecos.
  final Color? ojos;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox.square(
      dimension: tamano,
      child: CustomPaint(painter: _PintaLechuza(color ?? context.colores.acento, ojos ?? context.colores.fondo)),
    ),
  );
}

class _PintaLechuza extends CustomPainter {
  _PintaLechuza(this.color, this.fondo);
  final Color color;
  final Color fondo;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cara = Path()
      ..moveTo(w * 0.12, h * 0.1)
      ..quadraticBezierTo(w * 0.32, h * 0.22, w * 0.5, h * 0.22)
      ..quadraticBezierTo(w * 0.68, h * 0.22, w * 0.88, h * 0.1)
      ..quadraticBezierTo(w * 0.98, h * 0.62, w * 0.5, h * 0.95)
      ..quadraticBezierTo(w * 0.02, h * 0.62, w * 0.12, h * 0.1)
      ..close();
    canvas.drawPath(cara, Paint()..color = color);
    final ojo = Paint()..color = fondo;
    canvas.drawCircle(Offset(w * 0.33, h * 0.46), w * 0.15, ojo);
    canvas.drawCircle(Offset(w * 0.67, h * 0.46), w * 0.15, ojo);
    final pupila = Paint()..color = color;
    canvas.drawCircle(Offset(w * 0.35, h * 0.47), w * 0.055, pupila);
    canvas.drawCircle(Offset(w * 0.65, h * 0.47), w * 0.055, pupila);
    final pico = Path()
      ..moveTo(w * 0.44, h * 0.62)
      ..lineTo(w * 0.56, h * 0.62)
      ..lineTo(w * 0.5, h * 0.76)
      ..close();
    canvas.drawPath(pico, ojo);
  }

  @override
  bool shouldRepaint(_PintaLechuza a) => a.color != color || a.fondo != fondo;
}

// ------------------------------------------------------------------ páginas

/// Abre [pagina] deslizándose de lado (el eje compartido de Material) y suena.
Future<T?> abrirPaginaG<T>(BuildContext context, WidgetRef ref, Widget pagina) {
  ref.sonar(SonidoUi.abrir);
  return Navigator.of(context).push<T>(_RutaEjeG<T>(pagina));
}

class _RutaEjeG<T> extends PageRoute<T> {
  _RutaEjeG(this.pagina);
  final Widget pagina;

  @override
  Color? get barrierColor => null;
  @override
  String? get barrierLabel => null;
  @override
  bool get maintainState => true;
  @override
  Duration get transitionDuration => const Duration(milliseconds: 420);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 340);

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) => pagina;

  @override
  Widget buildTransitions(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (sinAnimaciones(context)) return child;
    // «Fundido a través» con eje X: primero el suelo negro tapa la página de debajo (nunca se ven
    // las dos a la vez) y luego entra el contenido desde la derecha. Al volver, al revés.
    final suelo = CurvedAnimation(parent: animation, curve: const Interval(0, 0.35, curve: Curves.easeOut));
    final contenido = CurvedAnimation(parent: animation, curve: const Interval(0.3, 1, curve: Curves.easeOutCubic));
    final sale = CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
    return FadeTransition(
      opacity: suelo,
      child: ColoredBox(
        color: context.colores.fondo,
        child: SlideTransition(
          // Si otra página de Glaux se pone encima, esta se va un poco a la izquierda.
          position: Tween(begin: Offset.zero, end: const Offset(-0.06, 0)).animate(sale),
          child: FadeTransition(
            opacity: contenido,
            child: SlideTransition(
              position: Tween(begin: const Offset(0.08, 0), end: Offset.zero).animate(contenido),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// La página de Glaux 2 encima de Hoy: fondo negro, el contenido centrado (en tablet no se estira)
/// y arriba la flecha para volver.
class PaginaG extends ConsumerWidget {
  const PaginaG({super.key, required this.child, this.acciones = const [], this.titulo, this.abajo, this.cerrar = false});

  final Widget child;
  final List<Widget> acciones;

  /// Texto pequeño en el centro de la barra («Sesión 2 de 3»).
  final String? titulo;

  /// Lo que va fijo abajo (los botones).
  final Widget? abajo;

  /// Una X en vez de la flecha.
  final bool cerrar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final abajoPadding = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      backgroundColor: c.fondo,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kAnchoContenido),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      BotonRedondoG(
                        icono: cerrar ? Symbols.close_rounded : Symbols.arrow_back_rounded,
                        pista: cerrar ? 'Cerrar' : 'Volver',
                        alTocar: () {
                          ref.sonar(SonidoUi.cerrar);
                          Navigator.of(context).maybePop();
                        },
                      ),
                      Expanded(
                        child: titulo == null
                            ? const SizedBox()
                            : Text(
                                titulo!,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700),
                              ),
                      ),
                      if (acciones.isEmpty) const SizedBox(width: 44) else ...acciones,
                    ],
                  ),
                ),
                Expanded(child: child),
                if (abajo != null)
                  ColoredBox(
                    color: c.fondo,
                    child: Padding(padding: EdgeInsets.fromLTRB(16, 8, 16, 12 + abajoPadding), child: abajo),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
