// La «Ventana pequeña» del Pomodoro en el ordenador: Glaux se queda en un reloj pequeño, siempre
// encima de los demás programas (en una esquina de la pantalla), mientras estudias con otras
// cosas abiertas. Con el botón de agrandar (o al acabar el bloque) vuelve a ser la ventana de antes.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:screen_retriever/screen_retriever.dart';
import 'package:window_manager/window_manager.dart';

import '../comunes/glaux.dart';
import '../features/horario/horario_provider.dart';
import '../features/pomodoro/pomodoro_provider.dart';
import '../theme/marmol.dart';
import 'ventana.dart';

/// El tamaño del reloj pequeño.
const tamanoVentanaPequena = Size(380, 116);

abstract final class VentanaPequena {
  /// ¿Está Glaux en el reloj pequeño?
  static final activa = ValueNotifier<bool>(false);

  static Rect? _antes;
  static bool _maximizada = false;

  /// Pasa al reloj pequeño, siempre encima, abajo a la derecha de la pantalla.
  static Future<void> abrir() async {
    if (activa.value) return;
    activa.value = true;
    if (!Ventana.activa) return;
    try {
      _maximizada = await windowManager.isMaximized();
      if (_maximizada) await windowManager.unmaximize();
      _antes = await windowManager.getBounds();
      await windowManager.setMinimumSize(tamanoVentanaPequena);
      await windowManager.setAlwaysOnTop(true);
      final pantalla = await screenRetriever.getPrimaryDisplay();
      final zona = (pantalla.visiblePosition ?? Offset.zero) & (pantalla.visibleSize ?? pantalla.size);
      await windowManager.setBounds(
        Rect.fromLTWH(
          zona.right - tamanoVentanaPequena.width - 24,
          zona.bottom - tamanoVentanaPequena.height - 24,
          tamanoVentanaPequena.width,
          tamanoVentanaPequena.height,
        ),
      );
    } on Object {
      // Si Windows no deja, se queda como estaba (pero con el reloj pequeño dentro).
    }
  }

  /// Vuelve a la ventana de antes (su sitio, su tamaño y, si lo estaba, maximizada).
  static Future<void> cerrar() async {
    if (!activa.value) return;
    activa.value = false;
    if (!Ventana.activa) return;
    try {
      await windowManager.setAlwaysOnTop(false);
      await windowManager.setMinimumSize(tamanoMinimo);
      if (_antes case final r?) await windowManager.setBounds(r);
      if (_maximizada) await windowManager.maximize();
      await windowManager.focus();
    } on Object {
      // Nada: la ventana sigue funcionando aunque no vuelva a su sitio exacto.
    }
  }
}

/// El reloj pequeño: el anillo, los minutos, la asignatura, pausar y volver a la ventana grande.
class RelojPequeno extends ConsumerStatefulWidget {
  const RelojPequeno({super.key});

  @override
  ConsumerState<RelojPequeno> createState() => _RelojPequenoState();
}

class _RelojPequenoState extends ConsumerState<RelojPequeno> {
  Timer? _refresco;

  @override
  void initState() {
    super.initState();
    _refresco = Timer.periodic(const Duration(milliseconds: 500), (_) {
      if (mounted && ref.read(pomodoroProvider).enMarcha) setState(() {});
    });
  }

  @override
  void dispose() {
    _refresco?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Al acabar el bloque o el descanso, la ventana grande (con la alarma y lo que toca después).
    ref.listen(finDeFaseProvider, (_, fin) {
      if (fin != null) unawaited(VentanaPequena.cerrar());
    });
    final estado = ref.watch(pomodoroProvider);
    final ajustes = ref.watch(ajustesPomodoroProvider);
    final notificador = ref.read(pomodoroProvider.notifier);
    final total = ajustes.duracion(estado.fase);
    final queda = estado.queda(notificador.ahora(), ajustes);
    final progreso = total.inMilliseconds == 0 ? 0.0 : 1 - queda.inMilliseconds / total.inMilliseconds;
    final mm = queda.inMinutes.toString().padLeft(2, '0');
    final ss = (queda.inSeconds % 60).toString().padLeft(2, '0');
    final asignatura = estado.asignaturaId == null ? null : ref.watch(horarioProvider).asignatura(estado.asignaturaId!);
    final descanso = estado.fase.esDescanso;
    final que = descanso ? estado.fase.nombre : (asignatura?.nombre ?? 'Estudio libre');

    final contenido = Material(
      color: Marmol.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Ventana.activa ? 0 : 24),
        side: Ventana.activa ? BorderSide.none : const BorderSide(color: Marmol.panel3),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
        child: Row(
          children: [
            SizedBox.square(
              dimension: 58,
              child: CircularProgressIndicator(
                value: progreso.clamp(0.0, 1.0),
                strokeWidth: 6,
                strokeCap: StrokeCap.round,
                color: descanso ? Marmol.texto : Marmol.olivo,
                backgroundColor: Marmol.panel3,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$mm:$ss',
                    style: tituloG(context, 34).copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
                  ),
                  EtiquetaG(estado.enPausa ? '$que · en pausa' : '$que · siempre encima'),
                ],
              ),
            ),
            BotonRedondoG(
              icono: estado.enMarcha ? Symbols.pause_rounded : Symbols.play_arrow_rounded,
              pista: estado.enMarcha ? 'Pausar' : (estado.enPausa ? 'Seguir' : 'Empezar'),
              fondo: Marmol.olivo,
              color: Marmol.sobreOlivo,
              tamano: 46,
              alTocar: () => estado.enMarcha ? notificador.pausar() : notificador.empezar(),
            ),
            const SizedBox(width: 8),
            BotonRedondoG(
              icono: Symbols.open_in_full_rounded,
              pista: 'Volver a la ventana grande',
              fondo: Marmol.panel2,
              tamano: 40,
              alTocar: () => unawaited(VentanaPequena.cerrar()),
            ),
          ],
        ),
      ),
    );
    // En Windows se mueve arrastrándolo (no tiene barra de título).
    return Ventana.activa ? DragToMoveArea(child: contenido) : Center(child: SizedBox.fromSize(size: tamanoVentanaPequena, child: contenido));
  }
}
