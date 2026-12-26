import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/animaciones.dart';
import '../../comunes/componentes.dart';
import '../../comunes/expresivo.dart';
import '../../escritorio/barras.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/seleccion_colores.dart';
import '../../theme/tema_app.dart';
import '../horario/horario_provider.dart';
import '../horario/semana_page.dart';
import '../hoy/hoy_page.dart';
import '../notas/notas_page.dart';
import '../pomodoro/pomodoro_page.dart';
import 'rueda_color.dart';

/// Ajustes → Colores: tu color (cualquiera, con una rueda) o las paletas
/// preparadas, viendo la app de verdad.
class ColoresPage extends ConsumerStatefulWidget {
  const ColoresPage({super.key});

  @override
  ConsumerState<ColoresPage> createState() => _ColoresPageState();
}

/// Las tres maneras de elegir los colores.
enum _Modo { paletas, propio, aMano }

class _ColoresPageState extends ConsumerState<ColoresPage> {
  /// Tema en el que se ven la vista previa y las muestras (empieza en el actual).
  late Brightness _brillo = Theme.of(context).brightness;

  /// Empieza en el modo de lo que tienes puesto.
  late _Modo _modo = () {
    final sel = ref.read(seleccionColoresProvider);
    if (sel.propio) return _Modo.propio;
    return Paletas.combinaciones.any(sel.esIgualA) ? _Modo.paletas : _Modo.aMano;
  }();

  void _cambiar(SeleccionColores nueva) => ref.read(seleccionColoresProvider.notifier).cambiar(nueva);

  void _restablecer() {
    final anterior = ref.read(seleccionColoresProvider);
    ref.read(seleccionColoresProvider.notifier).restablecer();
    setState(() => _modo = _Modo.paletas);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        persist: false,
        content: const Text('Colores restablecidos'),
        action: SnackBarAction(label: 'Deshacer', onPressed: () => _cambiar(anterior)),
      ));
  }

  @override
  Widget build(BuildContext context) {
    final sel = ref.watch(seleccionColoresProvider);
    final c = context.colores;
    final b = _brillo;

    final contenido = switch (_modo) {
      _Modo.paletas => _Paletas(seleccion: sel, brillo: b, alElegir: _cambiar),
      _Modo.propio => Column(
          key: const ValueKey('propio'),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
              child: Text(
                'Elige cualquier color: Glaux crea toda la paleta a juego (fondos, tarjetas y botones, '
                'de día y de noche), siempre fácil de leer.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Tarjeta(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                child: RuedaColor(
                  seleccion: sel,
                  brillo: b,
                  alElegir: (semilla, estilo) => _cambiar(sel.conSemilla(semilla, estilo)),
                ),
              ),
            ),
          ],
        ),
      _Modo.aMano => _AMano(seleccion: sel, brillo: b, alElegir: _cambiar),
    };

    return ConAurora(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Colores'),
          actions: [
            TextButton.icon(
              onPressed: _restablecer,
              icon: const Icon(Symbols.restart_alt_rounded),
              label: const Text('Restablecer'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            // ---------- Vista previa ----------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(child: Text('Así se ve', style: context.textos.titleMedium)),
                  SegmentedButton<Brightness>(
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(value: Brightness.light, icon: Icon(Symbols.light_mode_rounded), label: Text('Día')),
                      ButtonSegment(value: Brightness.dark, icon: Icon(Symbols.bedtime_rounded), label: Text('Noche')),
                    ],
                    selected: {b},
                    onSelectionChanged: (s) => setState(() => _brillo = s.first),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _VistaPrevia(seleccion: sel, brillo: b),
            const SizedBox(height: 22),

            // ---------- Cómo elegir ----------
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SegmentedButton<_Modo>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: _Modo.paletas, icon: Icon(Symbols.palette_rounded), label: Text('Paletas')),
                  ButtonSegment(value: _Modo.propio, icon: Icon(Symbols.colorize_rounded), label: Text('Tu color')),
                  ButtonSegment(value: _Modo.aMano, icon: Icon(Symbols.tune_rounded), label: Text('A mano')),
                ],
                selected: {_modo},
                onSelectionChanged: (s) => setState(() => _modo = s.first),
              ),
            ),
            const SizedBox(height: 18),
            AnimatedSwitcher(
              duration: sinAnimaciones(context) ? Duration.zero : const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (hijo, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween(begin: const Offset(0, 0.03), end: Offset.zero).animate(anim),
                  child: hijo,
                ),
              ),
              layoutBuilder: (actual, anteriores) => Stack(
                alignment: Alignment.topCenter,
                children: [...anteriores, ?actual],
              ),
              child: contenido,
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Text(
                'Todos los colores están pensados para leerse bien de día y de noche.',
                style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Las combinaciones preparadas, como pequeñas apps en una cuadrícula.
class _Paletas extends StatelessWidget {
  const _Paletas({required this.seleccion, required this.brillo, required this.alElegir});

  final SeleccionColores seleccion;
  final Brightness brillo;
  final ValueChanged<SeleccionColores> alElegir;

  @override
  Widget build(BuildContext context) {
    return Padding(
      key: const ValueKey('paletas'),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: LayoutBuilder(builder: (context, limites) {
        final columnas = limites.maxWidth >= 600 ? 4 : 2;
        const hueco = 12.0;
        final ancho = (limites.maxWidth - hueco * (columnas - 1)) / columnas;
        return Wrap(
          spacing: hueco,
          runSpacing: hueco,
          children: [
            for (final comb in Paletas.combinaciones)
              SizedBox(
                width: ancho,
                child: _TarjetaCombinacion(
                  combinacion: comb,
                  brillo: brillo,
                  elegida: seleccion.esIgualA(comb),
                  alTocar: () => alElegir(SeleccionColores.de(comb)),
                ),
              ),
          ],
        );
      }),
    );
  }
}

/// Cada parte por separado: el acento, el fondo y las tres tarjetas.
class _AMano extends StatelessWidget {
  const _AMano({required this.seleccion, required this.brillo, required this.alElegir});

  final SeleccionColores seleccion;
  final Brightness brillo;
  final ValueChanged<SeleccionColores> alElegir;

  @override
  Widget build(BuildContext context) {
    final sel = seleccion;
    final b = brillo;
    // Con tu color puesto, aquí no hay nada elegido (las paletas no se usan).
    final aMano = !sel.propio;
    return Column(
      key: const ValueKey('aMano'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Titulo('Acento', valor: aMano ? Paletas.acento(sel.acentoId).nombre : null),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          // Dos filas de 6 que ocupan todo el ancho.
          child: LayoutBuilder(builder: (context, limites) {
            const porFila = 6;
            const hueco = 8.0;
            final lado = ((limites.maxWidth - hueco * (porFila - 1)) / porFila).clamp(44.0, 56.0);
            return Wrap(
              spacing: hueco,
              runSpacing: hueco,
              children: [
                for (final a in Paletas.acentos)
                  _Circulo(
                    color: a.relleno(b),
                    lado: lado,
                    etiqueta: 'Acento ${a.nombre}',
                    elegido: aMano && a.id == sel.acentoId,
                    alTocar: () => alElegir(sel.copyWith(acentoId: a.id)),
                  ),
              ],
            );
          }),
        ),
        const SizedBox(height: 24),
        _Titulo(
          'Fondo',
          valor: !aMano
              ? null
              : b == Brightness.dark
                  ? Paletas.fondo(sel.fondoId).nombre
                  : Paletas.fondo(sel.fondoId).nombreDia,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: LayoutBuilder(builder: (context, limites) {
            const porFila = 4;
            final ancho = (limites.maxWidth - 10 * (porFila - 1)) / porFila;
            return Wrap(
              spacing: 10,
              runSpacing: 12,
              children: [
                for (final f in Paletas.fondos)
                  SizedBox(
                    width: ancho,
                    child: _MuestraFondo(
                      fondo: f,
                      brillo: b,
                      acento: Paletas.acento(sel.acentoId).relleno(b),
                      elegido: aMano && f.id == sel.fondoId,
                      alTocar: () => alElegir(sel.copyWith(fondoId: f.id)),
                    ),
                  ),
              ],
            );
          }),
        ),
        const SizedBox(height: 24),
        for (final (titulo, actual, aplicar) in [
          ('Tarjeta de clases', sel.tarjetaClasesId, (String id) => sel.copyWith(tarjetaClasesId: id)),
          ('Tarjeta de media', sel.tarjetaMediaId, (String id) => sel.copyWith(tarjetaMediaId: id)),
          ('Tarjeta de exámenes', sel.tarjetaExamenesId, (String id) => sel.copyWith(tarjetaExamenesId: id)),
        ]) ...[
          _Titulo(titulo, valor: aMano ? Paletas.tonal(actual).nombre : null),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in Paletas.tonales)
                  _MuestraTonal(
                    par: t.par(b),
                    etiqueta: '$titulo ${t.nombre}',
                    elegido: aMano && t.id == actual,
                    alTocar: () => alElegir(aplicar(t.id)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ],
    );
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto, {this.valor});

  final String texto;
  final String? valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
      child: Row(
        children: [
          Expanded(child: Text(texto, style: context.textos.titleMedium)),
          if (valor != null)
            Text(valor!, style: context.textos.labelLarge!.copyWith(color: context.colores.textoSecundario)),
        ],
      ),
    );
  }
}

// =====================================================================
// Vista previa: las pantallas reales de la app, en miniatura
// =====================================================================

class _VistaPrevia extends ConsumerStatefulWidget {
  const _VistaPrevia({required this.seleccion, required this.brillo});

  final SeleccionColores seleccion;
  final Brightness brillo;

  @override
  ConsumerState<_VistaPrevia> createState() => _VistaPreviaState();
}

class _VistaPreviaState extends ConsumerState<_VistaPrevia> {
  static const _anchoReal = 360.0;
  static const _altoReal = 760.0;
  static const _escala = 0.5;
  final _paginas = PageController(viewportFraction: 0.52);
  int _actual = 0;

  /// Un día de clase a las 10:40 y a las 21:30, para que Hoy salga "lleno".
  static DateTime _diaLectivo(int h, int m) {
    var d = DateTime.now();
    while (d.weekday > DateTime.friday) {
      d = DateTime(d.year, d.month, d.day + 1);
    }
    return DateTime(d.year, d.month, d.day, h, m);
  }

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tema = construirTema(widget.seleccion.resolver(widget.brillo));
    final esNoche = widget.brillo == Brightness.dark;
    // Una asignatura para el Pomodoro de ejemplo (sin horario puesto, ninguna: antes
    // esto fallaba y la vista previa salía como un recuadro gris).
    final asignaturas = ref.watch(horarioProvider).asignaturas;
    final asignatura = asignaturas.length > 1 ? asignaturas[1] : asignaturas.firstOrNull;

    final pantallas = <(String, Widget)>[
      ('Hoy', _ConBarra(indice: 0, child: HoyPage(ahoraFijo: esNoche ? _diaLectivo(21, 30) : _diaLectivo(10, 40)))),
      ('Semana', const _ConBarra(indice: 1, child: SemanaPage())),
      ('Notas', const _ConBarra(indice: 2, child: NotasPage())),
      ('Concentración', PomodoroPage(asignatura: asignatura)),
    ];

    return Column(
      children: [
        SizedBox(
          height: _altoReal * _escala + 4,
          child: PageView.builder(
            controller: _paginas,
            itemCount: pantallas.length,
            padEnds: true,
            onPageChanged: (i) => setState(() => _actual = i),
            itemBuilder: (context, i) => Center(
              child: _Miniatura(
                tema: tema,
                titulo: pantallas[i].$1,
                child: pantallas[i].$2,
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Text(pantallas[_actual].$1, style: context.textos.labelLarge),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < pantallas.length; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == _actual ? 18 : 6,
                height: 6,
                decoration: ShapeDecoration(
                  color: i == _actual
                      ? context.colores.acentoTexto
                      : context.colores.textoSecundario.withValues(alpha: 0.35),
                  shape: const StadiumBorder(),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Una pantalla real dibujada en pequeño, dentro de un marco de móvil.
class _Miniatura extends StatelessWidget {
  const _Miniatura({required this.tema, required this.titulo, required this.child});

  final ThemeData tema;
  final String titulo;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    const ancho = _VistaPreviaState._anchoReal;
    const alto = _VistaPreviaState._altoReal;
    const escala = _VistaPreviaState._escala;
    final marco = context.colores.textoSecundario.withValues(alpha: 0.3);

    return Semantics(
      label: 'Vista previa de $titulo',
      image: true,
      child: Container(
        width: ancho * escala,
        height: alto * escala,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: marco, width: 2),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: FittedBox(
            fit: BoxFit.cover,
            alignment: Alignment.topCenter,
            child: SizedBox(
              width: ancho,
              height: alto,
              child: ExcludeSemantics(
                child: IgnorePointer(
                  child: MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      size: const Size(ancho, alto),
                      padding: const EdgeInsets.only(top: 12),
                      viewPadding: const EdgeInsets.only(top: 12),
                      viewInsets: EdgeInsets.zero,
                      textScaler: TextScaler.noScaling,
                      // Todo ya en su sitio: con TickerMode apagado, lo que entra
                      // animado (Hoy aparece poco a poco) se quedaba invisible.
                      disableAnimations: true,
                    ),
                    child: Theme(
                      data: tema,
                      // TickerMode false: las animaciones de dentro no gastan batería.
                      child: TickerMode(enabled: false, child: child),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pantalla con la barra de abajo de la app (solo para la vista previa): con el
/// fondo de color, las tarjetas de cristal y la barra flotante, como de verdad.
class _ConBarra extends StatelessWidget {
  const _ConBarra({required this.indice, required this.child});

  final int indice;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // La barra de verdad (escritorio/barras.dart), para que la vista previa sea como la app.
    return Scaffold(
      extendBody: true,
      body: FondoAurora(child: child),
      bottomNavigationBar: BarraCristal(child: BarraNavegacion(seleccionada: indice, alElegir: (_) {})),
    );
  }
}

// =====================================================================
// Muestras para elegir
// =====================================================================

class _Circulo extends StatelessWidget {
  const _Circulo({
    required this.color,
    required this.lado,
    required this.etiqueta,
    required this.elegido,
    required this.alTocar,
  });

  final Color color;
  final double lado;
  final String etiqueta;
  final bool elegido;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Semantics(
      label: etiqueta,
      selected: elegido,
      button: true,
      child: InkResponse(
        onTap: alTocar,
        radius: 28,
        // El elegido se vuelve una galleta (y gira un poco), con un aro alrededor.
        child: AnimatedContainer(
          duration: sinAnimaciones(context) ? Duration.zero : const Duration(milliseconds: 320),
          curve: Curves.easeOutBack,
          width: lado,
          height: lado,
          padding: const EdgeInsets.all(3),
          decoration: ShapeDecoration(
            shape: FormaGalleta(
              lobulos: 8,
              onda: elegido ? 0.07 : 0,
              giro: elegido ? 0.4 : 0,
              side: BorderSide(color: elegido ? c.texto : Colors.transparent, width: 2.5),
            ),
          ),
          child: AnimatedContainer(
            duration: sinAnimaciones(context) ? Duration.zero : const Duration(milliseconds: 320),
            curve: Curves.easeOutBack,
            decoration: ShapeDecoration(
              color: color,
              shape: FormaGalleta(lobulos: 8, onda: elegido ? 0.07 : 0, giro: elegido ? 0.4 : 0),
            ),
            child: elegido ? const Icon(Symbols.check_rounded, size: 22, color: Paletas.sobreAcento) : null,
          ),
        ),
      ),
    );
  }
}

class _MuestraFondo extends StatelessWidget {
  const _MuestraFondo({
    required this.fondo,
    required this.brillo,
    required this.acento,
    required this.elegido,
    required this.alTocar,
  });

  final OpcionFondo fondo;
  final Brightness brillo;
  final Color acento;
  final bool elegido;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final nombre = brillo == Brightness.dark ? fondo.nombre : fondo.nombreDia;
    return Semantics(
      label: 'Fondo $nombre',
      selected: elegido,
      button: true,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: alTocar,
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: 64,
              decoration: BoxDecoration(
                color: fondo.fondo(brillo),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: elegido ? c.acentoTexto : c.textoSecundario.withValues(alpha: 0.25),
                  width: elegido ? 2.5 : 1,
                ),
              ),
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
              alignment: Alignment.bottomCenter,
              // Una "tarjeta" de superficie con una línea de texto y un punto de acento.
              child: Container(
                height: 34,
                decoration: BoxDecoration(
                  color: fondo.superficie(brillo),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                ),
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Container(width: 8, height: 8, decoration: BoxDecoration(color: acento, shape: BoxShape.circle)),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Container(
                        height: 5,
                        decoration: BoxDecoration(
                          color: Paletas.texto(brillo).withValues(alpha: 0.7),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              nombre,
              style: context.textos.labelSmall!.copyWith(color: elegido ? c.texto : c.textoSecundario),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _MuestraTonal extends StatelessWidget {
  const _MuestraTonal({required this.par, required this.etiqueta, required this.elegido, required this.alTocar});

  final ParTonal par;
  final String etiqueta;
  final bool elegido;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Semantics(
      label: etiqueta,
      selected: elegido,
      button: true,
      excludeSemantics: true,
      child: Material(
        color: par.fondo,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: elegido ? c.texto : c.textoSecundario.withValues(alpha: 0.2),
            width: elegido ? 2.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Center(
              child: elegido
                  ? Icon(Symbols.check_rounded, color: par.texto, size: 24, weight: 700)
                  : Text('Aa', style: context.textos.titleMedium!.copyWith(color: par.texto)),
            ),
          ),
        ),
      ),
    );
  }
}

class _TarjetaCombinacion extends StatelessWidget {
  const _TarjetaCombinacion({
    required this.combinacion,
    required this.brillo,
    required this.elegida,
    required this.alTocar,
  });

  final Combinacion combinacion;
  final Brightness brillo;
  final bool elegida;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final k = SeleccionColores.de(combinacion).resolver(brillo);
    Widget tarjeta(ParTonal par, double alto) => Container(
          height: alto,
          padding: const EdgeInsets.all(7),
          alignment: Alignment.topLeft,
          decoration: BoxDecoration(color: par.fondo, borderRadius: BorderRadius.circular(10)),
          // Una "línea de texto" del color de la tarjeta.
          child: Container(
            width: 22,
            height: 4,
            decoration: BoxDecoration(color: par.texto.withValues(alpha: 0.8), borderRadius: BorderRadius.circular(2)),
          ),
        );

    return Semantics(
      label: 'Combinación ${combinacion.nombre}',
      selected: elegida,
      button: true,
      excludeSemantics: true,
      child: Pulsable(
        escala: 0.96,
        child: Material(
          color: k.fondo,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radios.tarjetaPequena),
            side: BorderSide(
              color: elegida ? c.acentoTexto : c.textoSecundario.withValues(alpha: 0.25),
              width: elegida ? 2.5 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: alTocar,
            // Sus colores en el tema de dentro: así el fondo de color es el suyo.
            child: Theme(
              data: Theme.of(context).copyWith(extensions: [k]),
              child: FondoAurora(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // La mini-app: el botón de acento y las tres tarjetas en bento.
                      Row(
                        children: [
                          Container(
                            width: 40,
                            height: 14,
                            decoration: ShapeDecoration(color: k.acento, shape: const StadiumBorder()),
                          ),
                          const Spacer(),
                          DecoratedBox(
                            decoration: ShapeDecoration(color: k.acento, shape: const FormaGalleta(lobulos: 8, onda: 0.08)),
                            child: const SizedBox.square(dimension: 16),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(child: tarjeta(k.tarjetaClases, 36)),
                          const SizedBox(width: 6),
                          Expanded(child: tarjeta(k.tarjetaMedia, 36)),
                        ],
                      ),
                      const SizedBox(height: 6),
                      tarjeta(k.tarjetaExamenes, 22),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              combinacion.nombre,
                              style: context.textos.labelLarge!.copyWith(color: k.texto),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (elegida)
                            SaltaAlAparecer(
                              child: IconoEnForma(icono: Symbols.check_rounded, color: k.sobreAcento, fondo: k.acento, tamano: 24),
                            ),
                        ],
                      ),
                      Text(
                        brillo == Brightness.dark
                            ? Paletas.fondo(combinacion.fondo).nombre
                            : Paletas.fondo(combinacion.fondo).nombreDia,
                        style: context.textos.labelSmall!.copyWith(color: k.textoSecundario),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
