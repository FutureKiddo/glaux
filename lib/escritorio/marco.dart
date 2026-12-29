// Lo que rodea la app en tablet y ordenador:
//  - En Windows, la barra de título de Lucero (arrastrar, minimizar, maximizar, cerrar).
//  - La barra lateral con las pestañas, que se queda aunque abras otra pantalla.
//  - Atajos de teclado (Ctrl+1…4, Ctrl+K, Ctrl+F, Ctrl+N, Ctrl+O, Ctrl+P, Ctrl+coma, Esc, F11).
//  - En el ordenador, las secciones a lo ancho (sus pantallas de PC) y la «Ventana pequeña».
//  - Soltar archivos encima de la ventana para guardarlos en Apuntes.
import 'dart:async';

import 'package:desktop_drop/desktop_drop.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import '../core/plataforma.dart';
import '../core/preferencias.dart';
import '../comunes/expresivo.dart';
import '../features/ajustes/ajustes_page.dart';
import '../features/apuntes/acciones.dart';
import '../features/apuntes/apuntes_page.dart';
import '../features/apuntes/archivos.dart';
import '../features/examenes/editor_tarea.dart';
import '../features/perfil/perfil_provider.dart';
import '../features/pomodoro/pomodoro_page.dart';
import '../navegacion.dart';
import '../theme/colores_comfy.dart';
import 'ventana.dart';
import 'barras.dart';
import 'paleta.dart' show abrirPaleta;
import 'pc.dart' show UltimoClicDerecho;
import 'ventana_pequena.dart';
import 'package:flutter/gestures.dart' show kBackMouseButton;

/// El navegador de la app (para la barra lateral y los atajos, que están fuera de él).
final claveNavegador = GlobalKey<NavigatorState>();

/// Ancho máximo del contenido en la tablet (más ancho, las tarjetas se estiran).
const double kAnchoContenido = 920;

/// En el ordenador, las portadas de las secciones van a lo ancho (en varias columnas) hasta
/// esto; las páginas que se abren encima se quedan en kAnchoPagina (ancho_paginas.dart).
const double kAnchoContenidoPc = 1760;

/// Desde este ancho, las pestañas van en una barra a la izquierda (en tablet y ordenador).
const double kAnchoBarraLateral = 600;

/// En el móvil y la tablet, la barra lateral solo si el lado corto llega a esto:
/// un móvil, aunque esté tumbado, sigue con la barra de abajo.
const double kLadoCortoTablet = 600;

/// Desde este ancho, la barra lateral enseña los nombres al lado de los iconos.
const double kAnchoBarraAncha = 1100;

/// Por debajo de esta altura (una ventana baja en el ordenador) la barra lateral va compacta.
const double kAltoBarraCompleta = 560;

/// Las secciones (en el mismo orden que Seccion, navegacion.dart): (icono, nombre).
const destinosApp = [
  (Symbols.today_rounded, 'Hoy'),
  (Symbols.calendar_month_rounded, 'Semana'),
  // Cada asignatura con sus apuntes, sus notas y sus exámenes.
  (Symbols.folder_open_rounded, 'Asignaturas'),
  // Tu progreso y los ajustes.
  (Symbols.person_rounded, 'Tú'),
];

/// Si existe, la barra lateral la pone el marco (Navegacion no pone la suya ni la de abajo).
class ConBarraLateral extends InheritedWidget {
  const ConBarraLateral({super.key, required super.child});

  static bool en(BuildContext context) => context.dependOnInheritedWidgetOfExactType<ConBarraLateral>() != null;

  @override
  bool updateShouldNotify(ConBarraLateral oldWidget) => false;
}

/// Pantallas que ocupan todo, sin la barra lateral ni el ancho máximo: la
/// alarma del Pomodoro y el lector de PDF.
abstract final class PantallaCompleta {
  static final _pedidas = ValueNotifier<int>(0);

  static bool get activa => _pedidas.value > 0;

  /// Avisa cuando se pide o se suelta (para quien tenga que colocarse otra vez).
  static Listenable get cambios => _pedidas;

  // Se avisa al marco después de este fotograma: se puede llamar desde
  // initState o dispose (cambiar el marco en medio de un build da error).
  static void pedir() => scheduleMicrotask(() => _pedidas.value++);

  static void soltar() => scheduleMicrotask(() => _pedidas.value = _pedidas.value > 0 ? _pedidas.value - 1 : 0);
}

class MarcoApp extends ConsumerStatefulWidget {
  const MarcoApp({super.key, required this.child});

  /// El navegador de la app (con sus pantallas).
  final Widget child;

  @override
  ConsumerState<MarcoApp> createState() => _MarcoAppState();
}

class _MarcoAppState extends ConsumerState<MarcoApp> with WindowListener {
  var _maximizada = false;
  var _soltando = false;
  Brightness? _brilloEfecto;
  bool? _micaEfecto;

  void _cambioPantallaCompleta() {
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    PantallaCompleta._pedidas.addListener(_cambioPantallaCompleta);
    VentanaPequena.activa.addListener(_cambioPantallaCompleta);
    if (Ventana.activa) {
      windowManager.addListener(this);
      windowManager.isMaximized().then((m) {
        if (mounted) setState(() => _maximizada = m);
      });
    }
  }

  @override
  void dispose() {
    PantallaCompleta._pedidas.removeListener(_cambioPantallaCompleta);
    VentanaPequena.activa.removeListener(_cambioPantallaCompleta);
    if (Ventana.activa) windowManager.removeListener(this);
    super.dispose();
  }

  void _guardar() {
    // El reloj pequeño no se guarda como sitio de la ventana.
    if (VentanaPequena.activa.value) return;
    Ventana.guardarSitio(ref.read(preferenciasProvider));
  }

  @override
  void onWindowResized() => _guardar();

  @override
  void onWindowMoved() => _guardar();

  @override
  void onWindowMaximize() {
    setState(() => _maximizada = true);
    _guardar();
  }

  @override
  void onWindowUnmaximize() {
    setState(() => _maximizada = false);
    _guardar();
  }

  BuildContext? get _contexto => claveNavegador.currentContext;

  void _irAPestana(int i) {
    claveNavegador.currentState?.popUntil((r) => r.isFirst);
    ref.read(pestanaProvider.notifier).ir(i);
  }

  void _abrir(Widget pagina) =>
      claveNavegador.currentState?.push(MaterialPageRoute<void>(builder: (_) => pagina));

  Map<ShortcutActivator, VoidCallback> get _atajos => {
        for (final (i, tecla) in [
          LogicalKeyboardKey.digit1,
          LogicalKeyboardKey.digit2,
          LogicalKeyboardKey.digit3,
          LogicalKeyboardKey.digit4,
        ].indexed)
          SingleActivator(tecla, control: true): () => _irAPestana(i),
        const SingleActivator(LogicalKeyboardKey.keyF, control: true): () => _abrir(const BuscarApuntesPage()),
        // En el ordenador: el buscador de todo (Ctrl+K) y el Pomodoro (Ctrl+P).
        if (esEscritorio) ...{
          const SingleActivator(LogicalKeyboardKey.keyK, control: true): () {
            if (_contexto case final c?) abrirPaleta(c);
          },
          const SingleActivator(LogicalKeyboardKey.keyP, control: true): () => _abrir(const PomodoroPage()),
        },
        const SingleActivator(LogicalKeyboardKey.keyN, control: true): () {
          if (_contexto case final c?) mostrarEditorTarea(c);
        },
        const SingleActivator(LogicalKeyboardKey.keyO, control: true): () {
          if (_contexto case final c?) subirArchivos(c, ref);
        },
        const SingleActivator(LogicalKeyboardKey.comma, control: true): () => _abrir(const AjustesPage()),
        const SingleActivator(LogicalKeyboardKey.escape): () => claveNavegador.currentState?.maybePop(),
        if (Ventana.activa)
          const SingleActivator(LogicalKeyboardKey.f11): () async =>
              windowManager.setFullScreen(!await windowManager.isFullScreen()),
      };

  Future<void> _soltar(DropDoneDetails d) async {
    setState(() => _soltando = false);
    final c = _contexto;
    if (c == null || d.files.isEmpty) return;
    ref.read(pestanaProvider.notifier).ir(2);
    await guardarEn(c, ref, [for (final f in d.files) ArchivoNuevo(nombre: f.name, ruta: f.path)]);
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final c = context.colores;
    final brillo = Theme.of(context).brightness;
    final mica = ref.watch(usarMicaProvider);
    final enApp = ref.watch(perfilProvider.select((p) => p.bienvenidaCompletada));

    // El fondo de Windows (Mica) cambia con el tema.
    if (Ventana.activa && (_brilloEfecto != brillo || _micaEfecto != mica)) {
      _brilloEfecto = brillo;
      _micaEfecto = mica;
      unawaited(Ventana.ponerEfecto(mica: mica, oscuro: brillo == Brightness.dark));
    }

    final barraTitulo = Ventana.activa ? 38.0 : 0.0;
    final lateral = enApp &&
        mq.size.width >= kAnchoBarraLateral &&
        (esEscritorio || mq.size.shortestSide >= kLadoCortoTablet);
    // A pantalla completa la barra se esconde (pero las pestañas siguen sin la barra de abajo).
    final completa = PantallaCompleta.activa;
    final conBarra = lateral && !completa;
    final ancha = mq.size.width >= kAnchoBarraAncha;
    final anchoBarra = conBarra ? (ancha ? 264.0 : 104.0) : 0.0;
    final anchoContenido = completa
        ? mq.size.width
        : (mq.size.width - anchoBarra).clamp(0.0, esEscritorio ? kAnchoContenidoPc : kAnchoContenido);

    // El contenido (las pantallas), centrado y como mucho de kAnchoContenido.
    Widget contenido = MediaQuery(
      data: mq.copyWith(
        size: Size(anchoContenido, mq.size.height - barraTitulo),
        padding: mq.padding.copyWith(top: Ventana.activa ? 0 : mq.padding.top),
      ),
      child: lateral ? ConBarraLateral(child: widget.child) : widget.child,
    );
    contenido = Center(child: SizedBox(width: anchoContenido, child: ClipRect(child: contenido)));
    if (conBarra) {
      // El fondo de color detrás de la barra (de cristal) y de las pestañas, todo
      // seguido (las pestañas son transparentes, navegacion.dart).
      contenido = FondoAurora(
        marcar: false,
        child: Row(
        children: [
          SizedBox(
            width: anchoBarra,
            // Fuera del navegador: su propio Overlay para las pistas al pasar el ratón.
            child: Overlay.wrap(
              child: BarraLateral(
                ancha: ancha,
                // Poca altura: sin logo ni Pomodoro, para que quepan las pestañas.
                baja: mq.size.height < kAltoBarraCompleta,
                alElegir: _irAPestana,
                alAjustes: () => _abrir(const AjustesPage()),
                alPomodoro: () => _abrir(const PomodoroPage()),
              ),
            ),
          ),
          Expanded(child: contenido),
        ],
        ),
      );
    }

    Widget marco = ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        children: [
          if (Ventana.activa) Overlay.wrap(child: _BarraTitulo(maximizada: _maximizada, brillo: brillo)),
          Expanded(child: contenido),
        ],
      ),
    );

    if (esEscritorio) {
      marco = DropTarget(
        onDragEntered: (_) => setState(() => _soltando = true),
        onDragExited: (_) => setState(() => _soltando = false),
        onDragDone: _soltar,
        child: Stack(
          children: [
            marco,
            if (_soltando)
              Positioned.fill(
                child: IgnorePointer(
                  child: Container(
                    margin: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: c.fondo.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: c.acentoTexto, width: 2),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Symbols.upload_file_rounded, size: 56, color: c.acentoTexto),
                          const SizedBox(height: 12),
                          Text('Suéltalo para guardarlo en Apuntes', style: context.textos.titleLarge),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    // La «Ventana pequeña» del Pomodoro: solo el reloj (la app sigue viva debajo, sin verse).
    // Siempre la misma forma del árbol en el ordenador, para no perder nada al entrar y salir.
    if (esEscritorio) {
      final pequena = VentanaPequena.activa.value;
      marco = Stack(
        children: [
          Offstage(offstage: pequena, child: TickerMode(enabled: !pequena, child: marco)),
          // Con su Overlay, para las pistas de los botones (está fuera del navegador).
          if (pequena) Positioned.fill(child: Overlay.wrap(child: const RelojPequeno())),
        ],
      );
    }

    return CallbackShortcuts(
      bindings: _atajos,
      child: Focus(
        autofocus: true,
        // El botón "atrás" del ratón vuelve a la pantalla anterior, como en el navegador.
        child: Listener(
          onPointerDown: (e) {
            if (e.buttons & kBackMouseButton != 0) claveNavegador.currentState?.maybePop();
            // Los menús de siempre salen donde se hizo el clic derecho (pc.dart).
            UltimoClicDerecho.anotar(e);
          },
          child: marco,
        ),
      ),
    );
  }
}

/// La barra de título de Lucero (en Windows, en vez de la de Windows).
class _BarraTitulo extends StatelessWidget {
  const _BarraTitulo({required this.maximizada, required this.brillo});

  final bool maximizada;
  final Brightness brillo;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return SizedBox(
      height: 38,
      child: Row(
        children: [
          Expanded(
            child: DragToMoveArea(
              child: Row(
                children: [
                  const SizedBox(width: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: Image.asset('assets/glaux.png', width: 18, height: 18, filterQuality: FilterQuality.medium),
                  ),
                  const SizedBox(width: 8),
                  Text('Glaux', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
                  const Spacer(),
                ],
              ),
            ),
          ),
          WindowCaptionButton.minimize(brightness: brillo, onPressed: windowManager.minimize),
          if (maximizada)
            WindowCaptionButton.unmaximize(brightness: brillo, onPressed: windowManager.unmaximize)
          else
            WindowCaptionButton.maximize(brightness: brillo, onPressed: windowManager.maximize),
          WindowCaptionButton.close(brightness: brillo, onPressed: windowManager.close),
        ],
      ),
    );
  }
}

