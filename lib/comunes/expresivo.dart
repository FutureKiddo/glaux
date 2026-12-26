// Piezas del diseño de Lucero (Material 3 Expressive con toques de cristal):
// rebote al pulsar, formas onduladas que se transforman, superficies de
// cristal y el fondo de color que se ve a través del cristal.
//
// Todo respeta "Quitar animaciones" del sistema (sinAnimaciones): si está
// activado, nada se mueve.
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/colores_comfy.dart';
import '../theme/tema_app.dart';
import 'animaciones.dart';

/// Muelles de Material 3 Expressive (rigidez y amortiguación de sus "motion
/// schemes"): lo pequeño rebota rápido; lo grande, más despacio.
abstract final class Muelles {
  /// Botones, tarjetas al pulsar, interruptores.
  static final rapido = SpringDescription.withDampingRatio(mass: 1, stiffness: 800, ratio: 0.6);

  /// Lo que se mueve por la pantalla (indicadores, tarjetas que crecen).
  static final normal = SpringDescription.withDampingRatio(mass: 1, stiffness: 380, ratio: 0.8);

  /// Lo grande y lento (formas de fondo).
  static final lento = SpringDescription.withDampingRatio(mass: 1, stiffness: 200, ratio: 0.8);
}

/// Se hunde un poco al tocarlo y vuelve con un rebote de muelle.
/// No captura el toque: el hijo sigue recibiéndolo (InkWell, botones...).
class Pulsable extends StatefulWidget {
  const Pulsable({super.key, required this.child, this.escala = 0.96, this.activo = true});

  final Widget child;

  /// Tamaño mientras se pulsa (1 = igual).
  final double escala;
  final bool activo;

  @override
  State<Pulsable> createState() => _PulsableState();
}

class _PulsableState extends State<Pulsable> with SingleTickerProviderStateMixin {
  late final _control = AnimationController.unbounded(vsync: this, value: 1);

  void _ir(double destino) {
    if (!widget.activo || sinAnimaciones(context)) return;
    _control.animateWith(SpringSimulation(Muelles.rapido, _control.value, destino, _control.velocity));
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _ir(widget.escala),
      onPointerUp: (_) => _ir(1),
      onPointerCancel: (_) => _ir(1),
      child: ScaleTransition(scale: _control, child: widget.child),
    );
  }
}

/// Las formas de Material 3 Expressive: un círculo con [lobulos] ondas en el
/// borde (4 = trébol, 8 = galleta, 12 = sol). Con [onda] 0 es un círculo.
/// Entre dos galletas con los mismos lóbulos la forma se transforma suave.
class FormaGalleta extends OutlinedBorder {
  const FormaGalleta({this.lobulos = 8, this.onda = 0.06, this.giro = 0, super.side});

  final int lobulos;

  /// Lo que entran y salen las ondas (fracción del radio).
  final double onda;

  /// Giro de las ondas, en radianes.
  final double giro;

  Path _camino(Rect r) {
    final centro = r.center;
    // El radio base se encoge para que las ondas no se salgan del rectángulo.
    // Estilo Mármol: sin ondas (las galletas de Material Expressive pasan a ser círculos).
    const onda = 0.0;
    final base = r.shortestSide / 2 / (1 + onda.abs());
    final camino = Path();
    const pasos = 96;
    for (var i = 0; i <= pasos; i++) {
      final t = i / pasos * 2 * math.pi;
      final radio = base * (1 + onda * math.cos(lobulos * (t - giro)));
      final x = centro.dx + math.cos(t) * radio;
      final y = centro.dy + math.sin(t) * radio;
      if (i == 0) {
        camino.moveTo(x, y);
      } else {
        camino.lineTo(x, y);
      }
    }
    return camino..close();
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.strokeInset);

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => _camino(rect.deflate(side.strokeInset));

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => _camino(rect);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(_camino(rect.deflate(side.strokeInset / 2)), side.toPaint());
  }

  @override
  FormaGalleta scale(double t) => FormaGalleta(lobulos: lobulos, onda: onda, giro: giro, side: side.scale(t));

  @override
  FormaGalleta copyWith({BorderSide? side, int? lobulos, double? onda, double? giro}) => FormaGalleta(
    lobulos: lobulos ?? this.lobulos,
    onda: onda ?? this.onda,
    giro: giro ?? this.giro,
    side: side ?? this.side,
  );

  FormaGalleta? _mezcla(ShapeBorder? otra, double t, {required bool desde}) {
    final o = switch (otra) {
      FormaGalleta g when g.lobulos == lobulos => g,
      // Un círculo es una galleta sin ondas.
      CircleBorder c => FormaGalleta(lobulos: lobulos, onda: 0, giro: giro, side: c.side),
      _ => null,
    };
    if (o == null) return null;
    final (a, b) = desde ? (o, this) : (this, o);
    return FormaGalleta(
      lobulos: lobulos,
      onda: ui.lerpDouble(a.onda, b.onda, t)!,
      giro: ui.lerpDouble(a.giro, b.giro, t)!,
      side: BorderSide.lerp(a.side, b.side, t),
    );
  }

  @override
  ShapeBorder? lerpFrom(ShapeBorder? a, double t) => _mezcla(a, t, desde: true) ?? super.lerpFrom(a, t);

  @override
  ShapeBorder? lerpTo(ShapeBorder? b, double t) => _mezcla(b, t, desde: false) ?? super.lerpTo(b, t);

  @override
  bool operator ==(Object other) =>
      other is FormaGalleta &&
      other.lobulos == lobulos &&
      other.onda == onda &&
      other.giro == giro &&
      other.side == side;

  @override
  int get hashCode => Object.hash(lobulos, onda, giro, side);
}

/// Colores del cristal en el tema actual ([tinte]: cristal de color, p. ej. el
/// de una tarjeta de clases; si no, el de las superficies).
({Color relleno, Color brillo, Color borde}) coloresCristal(ColoresComfy c, {Color? tinte}) => (
  // Estilo Mármol: ya no hay cristal; es un panel gris liso, sin borde ni brillo.
  relleno: tinte ?? c.superficie,
  brillo: Colors.transparent,
  borde: Colors.transparent,
);

/// Superficie de cristal: tiñe lo que hay detrás con el color de las superficies
/// (o con [tinte]) y lleva un borde fino que brilla arriba.
///
/// Con [desenfoque] además desenfoca lo de detrás, pero es caro de dibujar: solo
/// para lo que flota encima del contenido (la barra de abajo, los botones de
/// arriba). Sobre el FondoAurora (degradados suaves) no hace falta: se ve igual.
class Cristal extends StatelessWidget {
  const Cristal({super.key, required this.child, this.radio = Radios.tarjetaGrande, this.desenfoque = 22, this.tinte});

  final Widget child;
  final double radio;
  final double desenfoque;
  final Color? tinte;

  @override
  Widget build(BuildContext context) {
    final cc = coloresCristal(context.colores, tinte: tinte);
    final bordes = BorderRadius.circular(radio);
    // El tinte y, encima, el brillo de arriba (la luz que da en el borde del
    // cristal). Van aparte: con gradient, BoxDecoration ya no pinta el color.
    final tenido = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: bordes,
        color: cc.relleno,
        border: Border.all(color: cc.borde),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: bordes,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: const Alignment(0, -0.2),
            colors: [
              cc.brillo.withValues(alpha: cc.brillo.a * 0.35),
              cc.brillo.withValues(alpha: 0),
            ],
          ),
        ),
        child: child,
      ),
    );
    // Mármol: el panel es opaco, así que desenfocar lo de detrás no se vería (y gasta batería).
    return ClipRRect(
      borderRadius: bordes,
      child: cc.relleno.a < 1 && desenfoque > 0
          ? BackdropFilter(
              filter: ui.ImageFilter.blur(sigmaX: desenfoque, sigmaY: desenfoque),
              child: tenido,
            )
          : tenido,
    );
  }
}

/// Manchas de color suaves (del acento y de las tarjetas) detrás del contenido.
/// Es lo que se ve a través del cristal. No se mueven (no gasta batería).
class FondoAurora extends StatelessWidget {
  const FondoAurora({
    super.key,
    required this.child,
    this.intensidad = 1,
    this.principal,
    this.conFondo = false,
    this.marcar = true,
  });

  final Widget child;

  /// 0 = sin manchas, 1 = normal.
  final double intensidad;

  /// El color de la mancha grande (si no, el acento).
  final Color? principal;

  /// Pinta también el color de fondo (para pantallas con el Scaffold transparente).
  final bool conFondo;

  /// Si las tarjetas de encima se vuelven de cristal (FondoAurora.detras).
  final bool marcar;

  /// ¿Hay un FondoAurora detrás? (Las tarjetas de encima se vuelven de cristal.)
  static bool detras(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_HayAurora>() != null;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    // Mármol: negro de verdad con una veta gris muy suave arriba a la derecha (como en la
    // maqueta). Las tarjetas de encima ya no son de cristal: son paneles grises (no se marca).
    // Si se pide un color [principal] (una asignatura), la veta toma un poco de ese color.
    final veta = principal == null ? const Color(0xFF1A1A1D) : Color.lerp(const Color(0xFF1A1A1D), principal, 0.35)!;
    final aurora = CustomPaint(
      painter: _PintaAurora(manchas: [(veta, const Alignment(0.75, -1.05), 1.25)], fuerza: intensidad <= 0 ? 0 : 1),
      child: child,
    );
    return conFondo ? ColoredBox(color: c.fondo, child: aurora) : aurora;
  }
}

class _HayAurora extends InheritedWidget {
  const _HayAurora({required super.child});

  @override
  bool updateShouldNotify(_HayAurora antes) => false;
}

class _PintaAurora extends CustomPainter {
  _PintaAurora({required this.manchas, required this.fuerza});

  /// (color, dónde, tamaño en anchos de pantalla)
  final List<(Color, Alignment, double)> manchas;
  final double fuerza;

  @override
  void paint(Canvas canvas, Size size) {
    if (fuerza <= 0) return;
    for (final (color, donde, tamano) in manchas) {
      final centro = donde.alongSize(size);
      final radio = size.width * tamano;
      final pintura = Paint()
        ..shader = RadialGradient(
          colors: [
            color.withValues(alpha: fuerza),
            color.withValues(alpha: fuerza * 0.5),
            color.withValues(alpha: 0),
          ],
          stops: const [0, 0.35, 0.7],
        ).createShader(Rect.fromCircle(center: centro, radius: radio));
      canvas.drawCircle(centro, radio, pintura);
    }
  }

  @override
  bool shouldRepaint(_PintaAurora antes) => antes.fuerza != fuerza || !listEquals(antes.manchas, manchas);
}

/// Barra de progreso ondulada (Material 3 Expressive): lo hecho es una onda que
/// se mueve despacio; lo que falta, una raya fina después de un hueco.
/// Para lo que está en marcha (la clase de ahora, el estudio de hoy).
class BarraOndulada extends StatefulWidget {
  const BarraOndulada({super.key, required this.valor, required this.color, this.fondo, this.alto = 12});

  final double valor;
  final Color color;
  final Color? fondo;
  final double alto;

  @override
  State<BarraOndulada> createState() => _BarraOnduladaState();
}

class _BarraOnduladaState extends State<BarraOndulada> with SingleTickerProviderStateMixin {
  late final _fase = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (sinAnimacionesSinFin(context)) {
      _fase.stop();
    } else if (!_fase.isAnimating) {
      _fase.repeat();
    }
  }

  @override
  void dispose() {
    _fase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fondo = widget.fondo ?? widget.color.withValues(alpha: 0.22);
    return Semantics(
      value: '${(widget.valor.clamp(0.0, 1.0) * 100).round()} %',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: widget.valor.clamp(0.0, 1.0)),
        duration: sinAnimaciones(context) ? Duration.zero : const Duration(milliseconds: 900),
        curve: Curves.easeOutCubic,
        builder: (context, valor, _) => SizedBox(
          height: widget.alto,
          width: double.infinity,
          child: CustomPaint(
            painter: _PintaOnda(valor: valor, fase: _fase, color: widget.color, fondo: fondo),
          ),
        ),
      ),
    );
  }
}

class _PintaOnda extends CustomPainter {
  _PintaOnda({required this.valor, required this.fase, required this.color, required this.fondo})
    : super(repaint: fase);

  final double valor;
  final Animation<double> fase;
  final Color color;
  final Color fondo;

  @override
  void paint(Canvas canvas, Size size) {
    const grosor = 4.0;
    const largoOnda = 26.0;
    // Estilo Mármol: la barra es recta (sin onda).
    const amplitud = 0.0;
    final medio = size.height / 2;
    final fin = (size.width * valor).clamp(0.0, size.width);
    final pintura = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = grosor
      ..strokeCap = StrokeCap.round;

    // Lo que falta: raya fina tras un hueco, con un punto al final.
    const hueco = 8.0;
    if (fin + hueco < size.width - grosor) {
      canvas.drawLine(Offset(fin + hueco, medio), Offset(size.width - grosor / 2, medio), pintura..color = fondo);
    }
    canvas.drawCircle(Offset(size.width - grosor / 2, medio), grosor / 2, Paint()..color = color);

    // Lo hecho: la onda (se aplana al empezar y al acabar para no cortar de golpe).
    if (fin <= grosor / 2) return;
    final desfase = fase.value * largoOnda;
    final onda = Path()..moveTo(grosor / 2, medio);
    for (var x = grosor / 2; x <= fin; x += 1.5) {
      final suave = math.min(1.0, math.min(x, fin - x) / 10 + 0.15);
      final y = medio + math.sin((x - desfase) / largoOnda * 2 * math.pi) * amplitud * suave.clamp(0.0, 1.0);
      onda.lineTo(x, y);
    }
    canvas.drawPath(onda, pintura..color = color);
  }

  @override
  bool shouldRepaint(_PintaOnda antes) => antes.valor != valor || antes.color != color || antes.fondo != fondo;
}

/// Títulos con énfasis (lo más importante de una tarjeta): grandes, gruesos y
/// con las letras un poco más juntas, como en Material 3 Expressive.
TextStyle textoGrande(BuildContext context) => context.textos.headlineLarge!.copyWith(
  fontSize: 34,
  height: 1.08,
  letterSpacing: -0.8,
  fontWeight: FontWeight.w800,
);

/// Números grandes (notas, minutos...): aún más grandes y apretados.
TextStyle numeroGrande(BuildContext context) =>
    context.textos.displaySmall!.copyWith(fontSize: 44, height: 1, letterSpacing: -1.5, fontWeight: FontWeight.w800);

/// Una forma ondulada de adorno que entra girando y creciendo con un muelle (una
/// sola vez; después se queda quieta).
class FormaQueGira extends StatefulWidget {
  const FormaQueGira({
    super.key,
    required this.tamano,
    required this.color,
    this.lobulos = 12,
    this.onda = 0.05,
    this.child,
  });

  final double tamano;
  final Color color;
  final int lobulos;
  final double onda;

  /// Lo de dentro (no gira: solo crece con la forma).
  final Widget? child;

  @override
  State<FormaQueGira> createState() => _FormaQueGiraState();
}

class _FormaQueGiraState extends State<FormaQueGira> with SingleTickerProviderStateMixin {
  late final _control = AnimationController.unbounded(vsync: this, value: 0);
  bool _empezado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_empezado) return;
    _empezado = true;
    if (sinAnimaciones(context)) {
      _control.value = 1;
    } else {
      _control.animateWith(SpringSimulation(Muelles.lento, 0, 1, 0));
    }
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Estilo Mármol: sin formas de adorno (solo se ve si lleva algo dentro, como un logo).
    if (widget.child == null) return const SizedBox.shrink();
    final forma = AnimatedBuilder(
      animation: _control,
      builder: (context, hijo) => Transform.rotate(angle: (1 - _control.value) * -0.6, child: hijo),
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: widget.color,
          shape: FormaGalleta(lobulos: widget.lobulos, onda: widget.onda),
        ),
        child: SizedBox.square(dimension: widget.tamano),
      ),
    );
    return ScaleTransition(
      scale: _control.drive(Tween(begin: 0.8, end: 1.0)),
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.child == null) ExcludeSemantics(child: forma) else forma,
          ?widget.child,
        ],
      ),
    );
  }
}

/// Anillo de progreso ondulado (Material 3 Expressive) con una forma ondulada
/// grande detrás. Mientras [enMarcha], la onda corre y la forma gira despacio;
/// en pausa la onda se aplana (con un muelle) y todo se queda quieto.
/// [valor] es lo que se dibuja en color (p. ej. lo que queda del Pomodoro).
class AnilloOndulado extends StatefulWidget {
  const AnilloOndulado({
    super.key,
    required this.valor,
    required this.color,
    required this.fondo,
    required this.enMarcha,
    required this.child,
    this.colorForma,
  });

  final double valor;
  final Color color;
  final Color fondo;
  final bool enMarcha;
  final Color? colorForma;
  final Widget child;

  @override
  State<AnilloOndulado> createState() => _AnilloOnduladoState();
}

class _AnilloOnduladoState extends State<AnilloOndulado> with TickerProviderStateMixin {
  late final _fase = AnimationController(vsync: this, duration: const Duration(milliseconds: 2600));
  late final _giro = AnimationController(vsync: this, duration: const Duration(seconds: 60));
  late final _amplitud = AnimationController.unbounded(vsync: this, value: widget.enMarcha ? 1 : 0);

  void _ponerAlDia() {
    final mover = widget.enMarcha && !sinAnimacionesSinFin(context);
    if (mover) {
      if (!_fase.isAnimating) _fase.repeat();
      if (!_giro.isAnimating) _giro.repeat();
    } else {
      _fase.stop();
      _giro.stop();
    }
    final destino = widget.enMarcha ? 1.0 : 0.0;
    if (sinAnimaciones(context)) {
      _amplitud.value = destino;
    } else if (_amplitud.value != destino) {
      _amplitud.animateWith(SpringSimulation(Muelles.normal, _amplitud.value, destino, _amplitud.velocity));
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ponerAlDia();
  }

  @override
  void didUpdateWidget(AnilloOndulado antes) {
    super.didUpdateWidget(antes);
    if (antes.enMarcha != widget.enMarcha) _ponerAlDia();
  }

  @override
  void dispose() {
    _fase.dispose();
    _giro.dispose();
    _amplitud.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // La forma de detrás, girando despacio (en Mármol no hay: color transparente).
        if (widget.colorForma == null || widget.colorForma!.a > 0)
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: RotationTransition(
                turns: _giro,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: widget.colorForma ?? widget.color.withValues(alpha: 0.14),
                    shape: const FormaGalleta(lobulos: 12, onda: 0.045),
                  ),
                ),
              ),
            ),
          ),
        Positioned.fill(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: widget.valor.clamp(0.0, 1.0)),
            duration: sinAnimaciones(context) ? Duration.zero : const Duration(milliseconds: 500),
            curve: Curves.easeOutCubic,
            builder: (context, valor, _) => CustomPaint(
              painter: _PintaAnillo(
                valor: valor,
                fase: _fase,
                amplitud: _amplitud,
                color: widget.color,
                fondo: widget.fondo,
              ),
            ),
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _PintaAnillo extends CustomPainter {
  _PintaAnillo({
    required this.valor,
    required this.fase,
    required this.amplitud,
    required this.color,
    required this.fondo,
  }) : super(repaint: Listenable.merge([fase, amplitud]));

  final double valor;
  final Animation<double> fase;
  final Animation<double> amplitud;
  final Color color;
  final Color fondo;

  @override
  void paint(Canvas canvas, Size size) {
    const grosor = 9.0;
    const ondas = 16;
    // Estilo Mármol: el anillo es liso (sin onda).
    const altura = 0.0;
    final centro = size.center(Offset.zero);
    final radio = size.shortestSide / 2 - grosor / 2 - 6;
    final pintura = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    // Lo vacío: un aro fino, con un hueco a cada lado de la onda.
    const hueco = 0.09;
    final barrido = 2 * math.pi * valor;
    if (valor < 1) {
      final empieza = -math.pi / 2 + barrido + (valor > 0 ? hueco : 0);
      final largo = 2 * math.pi - barrido - (valor > 0 ? 2 * hueco : 0);
      if (largo > 0) {
        canvas.drawArc(
          Rect.fromCircle(center: centro, radius: radio),
          empieza,
          largo,
          false,
          pintura
            ..strokeWidth = 5
            ..color = fondo,
        );
      }
    }
    if (valor <= 0) return;

    // Lo lleno: la onda, que corre con la fase.
    final camino = Path();
    final pasos = math.max(8, (barrido * radio / 2).round());
    for (var i = 0; i <= pasos; i++) {
      final t = -math.pi / 2 + barrido * i / pasos;
      // Se aplana en los extremos para que empiece y acabe en el aro.
      final suave = math.min(1.0, math.min(i, pasos - i) / 6);
      final r = radio + math.sin(ondas * t - fase.value * 2 * math.pi) * altura * suave;
      final p = centro + Offset(math.cos(t), math.sin(t)) * r;
      if (i == 0) {
        camino.moveTo(p.dx, p.dy);
      } else {
        camino.lineTo(p.dx, p.dy);
      }
    }
    canvas.drawPath(
      camino,
      pintura
        ..strokeWidth = grosor
        ..color = color,
    );
  }

  @override
  bool shouldRepaint(_PintaAnillo antes) => antes.valor != valor || antes.color != color || antes.fondo != fondo;
}

/// Un icono dentro de una forma ondulada (las baldosas del bento, los botones de
/// la cabecera de Tú...).
class IconoEnForma extends StatelessWidget {
  const IconoEnForma({
    super.key,
    required this.icono,
    required this.color,
    required this.fondo,
    this.tamano = 46,
    this.lobulos = 8,
  });

  final IconData icono;
  final Color color;
  final Color fondo;
  final double tamano;
  final int lobulos;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: fondo,
        shape: FormaGalleta(lobulos: lobulos, onda: lobulos == 4 ? 0.11 : 0.07),
      ),
      child: SizedBox.square(
        dimension: tamano,
        child: Icon(icono, color: color, size: tamano * 0.5, fill: 1),
      ),
    );
  }
}

/// Aparece dando un saltito (crece con un muelle que rebota). Para lo que se
/// acaba de elegir: el icono de la pestaña, un check...
class SaltaAlAparecer extends StatefulWidget {
  const SaltaAlAparecer({super.key, required this.child, this.desde = 0.6});

  final Widget child;

  /// Tamaño con el que empieza (1 = el suyo).
  final double desde;

  @override
  State<SaltaAlAparecer> createState() => _SaltaAlAparecerState();
}

class _SaltaAlAparecerState extends State<SaltaAlAparecer> with SingleTickerProviderStateMixin {
  late final _control = AnimationController.unbounded(vsync: this, value: 1);
  bool _empezado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_empezado) return;
    _empezado = true;
    if (!sinAnimaciones(context)) {
      _control.animateWith(SpringSimulation(Muelles.rapido, widget.desde, 1, 0));
    }
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ScaleTransition(scale: _control, child: widget.child);
}

/// La barra de arriba sobre el fondo de color: transparente y, cuando el
/// contenido pasa por debajo al bajar, casi opaca (si no, el título se mezcla).
Color fondoBarraArriba(ColoresComfy c) => WidgetStateColor.resolveWith(
  (estados) => estados.contains(WidgetState.scrolledUnder) ? c.fondo.withValues(alpha: 0.94) : Colors.transparent,
);

/// Una pantalla entera con el fondo de color detrás: su Scaffold y su barra de
/// arriba se vuelven transparentes y sus tarjetas, de cristal.
class ConAurora extends StatelessWidget {
  const ConAurora({super.key, required this.child, this.principal});

  final Widget child;
  final Color? principal;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return FondoAurora(
      conFondo: true,
      principal: principal,
      child: Theme(
        data: tema.copyWith(
          scaffoldBackgroundColor: Colors.transparent,
          appBarTheme: tema.appBarTheme.copyWith(backgroundColor: fondoBarraArriba(context.colores)),
        ),
        child: child,
      ),
    );
  }
}

/// La barra de abajo: una píldora de cristal que flota sobre el contenido
/// (navegacion.dart; también en la vista previa de Ajustes › Colores).
class BarraCristal extends StatelessWidget {
  const BarraCristal({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        child: Cristal(
          radio: 30,
          // La NavigationBar ya no tiene que dejar sitio a la barra del sistema (lo deja el SafeArea).
          child: MediaQuery.removePadding(context: context, removeBottom: true, child: child),
        ),
      ),
    );
  }
}
