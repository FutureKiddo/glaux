// La alarma al acabar un bloque o un descanso del Pomodoro: sale dentro de la
// app si está abierta y, con el móvil bloqueado, a pantalla completa desde el
// aviso (como un despertador). Mientras se ve, suena la alarma del móvil (en
// Android, AlarmaPomodoro.kt: también en silencio); si el móvil no la puede tocar
// (en el ordenador, o en iPhone sin permiso de avisos), suena una campana de la
// propia app.
import 'dart:async';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/avisos.dart';
import '../../core/formato.dart';
import '../../escritorio/marco.dart';
import '../../theme/colores_comfy.dart';
import 'modelos.dart';
import 'pomodoro_provider.dart';
import 'sonidos.dart';

/// Lo que dice la alarma: qué ha terminado, qué viene ahora y, si la siguiente
/// fase no ha empezado sola, cuál se empieza con el botón grande.
typedef TextosAlarma = ({String titulo, String texto, FasePomodoro? empezar});

TextosAlarma textosAlarma(EstadoPomodoro e, AjustesPomodoro a, DateTime ahora) {
  final minutos = a.duracion(e.fase).inMinutes;
  final descanso = e.fase == FasePomodoro.descansoLargo ? 'descanso largo' : 'descanso';
  final idea = ideaParaDescanso(e.ronda, ahora).$2;
  if (e.enMarcha) {
    // Ha seguido sola (empezar la siguiente fase sola, en los tiempos).
    final hasta = hora(e.fin!.hour * 60 + e.fin!.minute);
    return e.fase == FasePomodoro.concentracion
        ? (titulo: 'Se acabó el descanso', texto: 'Ya va otro bloque de $minutos min, hasta las $hasta.', empezar: null)
        : (
            titulo: 'Bloque terminado',
            texto: 'Ya va el $descanso de $minutos min, hasta las $hasta. $idea',
            empezar: null,
          );
  }
  return e.fase == FasePomodoro.concentracion
      ? (titulo: 'Se acabó el descanso', texto: 'Cuando quieras, empieza otro bloque de $minutos min.', empezar: e.fase)
      : (titulo: 'Bloque terminado', texto: 'Te toca un $descanso de $minutos min. $idea', empezar: e.fase);
}

/// Abre la alarma encima de lo que haya (si no está ya abierta: el aviso y la
/// propia app pueden pedirla a la vez). Con [sonar] = false no la hace sonar de
/// nuevo (al tocar el aviso, que ya ha sonado y se ha quitado).
void abrirAlarma(BuildContext context, {bool prueba = false, bool sonar = true}) {
  if (AlarmaPomodoroPage.abierta) return;
  AlarmaPomodoroPage.abierta = true;
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => AlarmaPomodoroPage(prueba: prueba, sonar: sonar),
    ),
  );
}

class AlarmaPomodoroPage extends ConsumerStatefulWidget {
  const AlarmaPomodoroPage({super.key, this.prueba = false, this.sonar = true});

  /// La de prueba (Ajustes › Avisos): no habla del Pomodoro.
  final bool prueba;

  /// Hacerla sonar al abrirla (si no está sonando ya).
  final bool sonar;

  /// Hay una abierta (se marca al abrirla con [abrirAlarma]).
  static bool abierta = false;

  @override
  ConsumerState<AlarmaPomodoroPage> createState() => _AlarmaPomodoroPageState();
}

class _AlarmaPomodoroPageState extends ConsumerState<AlarmaPomodoroPage> with SingleTickerProviderStateMixin {
  late final _pulso = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));
  late final ServicioAvisos _avisos;
  AudioPlayer? _campana;
  Timer? _callarSola;
  Timer? _reloj;

  bool get _enTests => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  void initState() {
    super.initState();
    AlarmaPomodoroPage.abierta = true;
    PantallaCompleta.pedir();
    _avisos = ref.read(avisosProvider);
    HapticFeedback.heavyImpact();
    if (widget.sonar) unawaited(_sonar());
    // Si nadie la para, se calla y se va sola (como el aviso).
    _callarSola = Timer(kDuracionAlarma, () {
      final ruta = mounted ? ModalRoute.of(context) : null;
      if (ruta != null && ruta.isActive) Navigator.of(context).removeRoute(ruta);
    });
    // La hora de arriba, al día.
    _reloj = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Sin ondas si se han quitado las animaciones en el móvil.
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulso.stop();
    } else if (!_pulso.isAnimating) {
      _pulso.repeat();
    }
  }

  TextosAlarma _textos() => widget.prueba
      ? (
          titulo: 'Así suena la alarma',
          texto: 'Al acabar cada bloque o descanso sonará así hasta que la pares.',
          empezar: null,
        )
      : textosAlarma(ref.read(pomodoroProvider), ref.read(ajustesPomodoroProvider), DateTime.now());

  Future<void> _sonar() async {
    final t = _textos();
    final suena = await _avisos.sonarAlarma(titulo: t.titulo, texto: t.texto);
    if (!mounted) {
      // La han parado mientras empezaba a sonar.
      if (suena) await _avisos.pararAlarma();
      return;
    }
    if (suena || _enTests) return;
    try {
      final r = _campana = AudioPlayer();
      await r.setReleaseMode(ReleaseMode.loop);
      await r.play(BytesSource(generarCampana(), mimeType: 'audio/wav'));
    } on Object catch (e) {
      debugPrint('No se pudo tocar la campana: $e');
    }
  }

  @override
  void dispose() {
    AlarmaPomodoroPage.abierta = false;
    PantallaCompleta.soltar();
    _callarSola?.cancel();
    _reloj?.cancel();
    _pulso.dispose();
    _campana?.dispose();
    // Salir de aquí (con «Parar», hacia atrás o sola) calla la alarma.
    unawaited(_avisos.pararAlarma());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final t = widget.prueba
        ? _textos()
        : textosAlarma(ref.watch(pomodoroProvider), ref.watch(ajustesPomodoroProvider), DateTime.now());
    final ahora = DateTime.now();

    void parar() => Navigator.of(context).pop();

    final textos = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          hora(ahora.hour * 60 + ahora.minute),
          style: context.textos.displayMedium!.copyWith(
            color: c.textoSecundario,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const SizedBox(height: 8),
        Text(
          t.titulo,
          textAlign: TextAlign.center,
          style: context.textos.headlineMedium!.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Text(
          t.texto,
          textAlign: TextAlign.center,
          style: context.textos.bodyLarge!.copyWith(color: c.textoSecundario),
        ),
      ],
    );

    const alto = Size.fromHeight(56);
    final botones = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (t.empezar case final fase?) ...[
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: alto),
            onPressed: () {
              ref.read(pomodoroProvider.notifier).empezar();
              parar();
            },
            icon: Icon(
              fase == FasePomodoro.concentracion ? Symbols.play_arrow_rounded : Symbols.self_improvement_rounded,
              fill: 1,
            ),
            label: Text(fase == FasePomodoro.concentracion ? 'Empezar otro bloque' : 'Empezar el descanso'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(minimumSize: alto),
            onPressed: parar,
            icon: const Icon(Symbols.alarm_off_rounded),
            label: const Text('Parar'),
          ),
        ] else
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: alto),
            onPressed: parar,
            icon: const Icon(Symbols.alarm_off_rounded),
            label: const Text('Parar la alarma'),
          ),
      ],
    );

    return Scaffold(
      backgroundColor: c.fondo,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, caja) {
            // Móvil tumbado: las ondas a un lado y el texto con los botones al otro.
            final tumbado = caja.maxWidth > caja.maxHeight && caja.maxHeight < 560;
            final lado = math.min(tumbado ? caja.maxHeight * 0.8 : caja.maxHeight * 0.36, 260.0);
            final ondas = _Ondas(pulso: _pulso, color: c.acento, colorIcono: c.sobreAcento, lado: lado);
            if (tumbado) {
              return Row(
                children: [
                  Expanded(child: Center(child: ondas)),
                  Expanded(
                    child: Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(8, 16, 24, 16),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [textos, const SizedBox(height: 20), botones],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                  child: Column(
                    children: [
                      Expanded(
                        child: Center(
                          child: SingleChildScrollView(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [ondas, const SizedBox(height: 24), textos],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      botones,
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// El icono de la alarma con ondas que salen de él (y se mueve un poco, como si sonara).
class _Ondas extends StatelessWidget {
  const _Ondas({required this.pulso, required this.color, required this.colorIcono, required this.lado});

  final Animation<double> pulso;
  final Color color;
  final Color colorIcono;
  final double lado;

  @override
  Widget build(BuildContext context) {
    final circulo = lado * 0.42;
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: lado,
        child: AnimatedBuilder(
          animation: pulso,
          builder: (context, hijo) {
            final v = pulso.value;
            // Tiembla al principio de cada onda y luego se queda quieto.
            final giro = v < 0.3 ? math.sin(v / 0.3 * math.pi * 6) * 0.14 * (1 - v / 0.3) : 0.0;
            return CustomPaint(
              painter: _PintaOndas(v, color),
              child: Center(
                child: Transform.rotate(angle: giro, child: hijo),
              ),
            );
          },
          child: Container(
            width: circulo,
            height: circulo,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 32)],
            ),
            child: Icon(Symbols.alarm_rounded, fill: 1, size: circulo * 0.5, color: colorIcono),
          ),
        ),
      ),
    );
  }
}

class _PintaOndas extends CustomPainter {
  _PintaOndas(this.t, this.color);

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final desde = size.shortestSide * 0.21;
    final hasta = size.shortestSide / 2;
    for (var k = 0; k < 3; k++) {
      final f = (t + k / 3) % 1.0;
      final r = desde + (hasta - desde) * Curves.easeOut.transform(f);
      canvas.drawCircle(centro, r, Paint()..color = color.withValues(alpha: 0.32 * (1 - f)));
    }
  }

  @override
  bool shouldRepaint(_PintaOndas o) => o.t != t || o.color != color;
}
