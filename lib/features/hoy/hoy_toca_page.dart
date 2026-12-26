// «Hoy toca»: una página como de revista. El titular enorme («Hoy toca Física.») entra palabra a
// palabra; debajo, por qué (con los temas que faltan y cuántas sesiones hacen falta), tres
// números grandes (cartera, lo estudiado, las metas) y lo que te escribiste el domingo.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/animaciones.dart';
import '../../comunes/glaux.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../core/sonidos_ui.dart';
import '../../theme/colores_comfy.dart';
import '../ecosistema/castigos.dart' show objetivoHoyProvider;
import '../examenes/examenes_provider.dart';
import '../planificador/planificador_provider.dart';
import '../pomodoro/pomodoro_page.dart';
import '../pomodoro/pomodoro_provider.dart';
import 'hoy_g_provider.dart';
import 'tu_dia_page.dart';

class HoyTocaPage extends ConsumerWidget {
  const HoyTocaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final toca = ref.watch(queTocaProvider);
    final ahora = ref.watch(ahoraProvider);
    final cartera = ref.watch(estadoCarteraProvider);
    final minutos = ref.watch(sesionesDeHoyProvider).fold<int>(0, (s, m) => s + m);
    final objetivo = ref.watch(objetivoHoyProvider);
    final meta = objetivo > 0 ? objetivo : 120;
    final metas = ref.watch(metasSemanaProvider);
    final carta = ref.watch(cartaDeEstaSemanaProvider);
    final bloque = ref.watch(ajustesPomodoroProvider.select((a) => a.concentracion));
    final ancho = MediaQuery.sizeOf(context).width.clamp(0, kAnchoContenido);
    // El titular, tan grande como quepa (64 en un móvil normal).
    final tamano = (ancho / 6.2).clamp(46.0, 84.0);
    final palabras = toca == null ? ['Hoy', 'no', 'toca', 'nada', 'en', 'especial.'] : ['Hoy', 'toca', '${toca.asignatura.nombre}.'];
    final tarea = toca?.tarea == null ? null : ref.watch(tareasProvider).where((t) => t.id == toca!.tarea!.id).firstOrNull;
    return PaginaG(
      abajo: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PildoraG(
            texto: toca == null ? 'Estudiar $bloque min' : 'Empezar con ${toca.asignatura.nombre}',
            icono: Symbols.play_arrow_rounded,
            alto: 60,
            sonido: SonidoUi.empezar,
            alTocar: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => PomodoroPage(asignatura: toca?.asignatura, tarea: tarea),
            )),
          ),
          const SizedBox(height: 4),
          TextButton(
            onPressed: () => abrirPaginaG<void>(context, ref, const TuDiaPage()),
            child: Text('Ver el resto del día', style: context.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700, color: c.texto)),
          ),
        ],
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
        children: [
          EtiquetaG(capitalizar(fechaLarga(ahora))),
          const SizedBox(height: 10),
          _Titular(palabras: palabras, tamano: tamano),
          const SizedBox(height: 18),
          ...escalonar([
            Text(
              toca?.explicacion ??
                  'No tienes exámenes ni entregas cerca y vas al día con los repasos. Si te apetece, un repaso corto de lo de mañana; si no, descansa.',
              style: context.textos.bodyLarge!.copyWith(fontSize: 19, height: 1.45, color: c.texto),
            ),
            if (toca?.tema != null) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Symbols.bookmark_rounded, size: 18, fill: 1, color: c.acento),
                  const SizedBox(width: 8),
                  Expanded(child: EtiquetaG('Empieza por ${toca!.tema!.titulo}', color: c.texto)),
                ],
              ),
            ],
            const SizedBox(height: 28),
            _Dato(numero: NumeroG(valor: cartera.saldo, unidad: 'min', tamano: 40), texto: 'libres para redes'),
            _Dato(numero: NumeroG(valor: minutos, de: meta, tamano: 40), texto: 'estudiados hoy'),
            if (metas.isNotEmpty)
              _Dato(
                numero: Text('${metas.where((m) => m.hecho).length} de ${metas.length}', style: tituloG(context, 40)),
                texto: 'metas de la semana',
              ),
            if (carta != null) ...[
              const SizedBox(height: 22),
              PanelG(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const EtiquetaG('Lo que te escribiste el domingo'),
                    const SizedBox(height: 8),
                    Text('«${carta.texto}»', style: context.textos.titleLarge!.copyWith(height: 1.3, fontWeight: FontWeight.w500, fontSize: 19)),
                  ],
                ),
              ),
            ],
          ]),
        ],
      ),
    );
  }
}

/// El titular, palabra a palabra: cada una sube y aparece un poco después de la anterior.
class _Titular extends StatelessWidget {
  const _Titular({required this.palabras, required this.tamano});
  final List<String> palabras;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final estilo = tituloG(context, tamano).copyWith(height: 0.98, letterSpacing: -tamano * 0.045);
    return Semantics(
      header: true,
      label: palabras.join(' '),
      child: ExcludeSemantics(
        child: Wrap(
          spacing: tamano * 0.22,
          runSpacing: 0,
          children: [
            for (final (i, p) in palabras.indexed) _Palabra(indice: i, child: Text(p, style: estilo)),
          ],
        ),
      ),
    );
  }
}

class _Palabra extends StatefulWidget {
  const _Palabra({required this.indice, required this.child});
  final int indice;
  final Widget child;

  @override
  State<_Palabra> createState() => _PalabraState();
}

class _PalabraState extends State<_Palabra> with SingleTickerProviderStateMixin {
  static const _dura = 520;
  late final _retraso = 110 * widget.indice;
  late final _control = AnimationController(vsync: this, duration: Duration(milliseconds: _dura + _retraso));
  late final _curva = CurvedAnimation(parent: _control, curve: Interval(_retraso / (_dura + _retraso), 1, curve: Curves.easeOutCubic));
  var _empezado = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_empezado) return;
    _empezado = true;
    sinAnimaciones(context) ? _control.value = 1 : _control.forward();
  }

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _curva,
    child: SlideTransition(position: Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(_curva), child: widget.child),
  );
}

class _Dato extends StatelessWidget {
  const _Dato({required this.numero, required this.texto});
  final Widget numero;
  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(flex: 11, child: Align(alignment: Alignment.centerLeft, child: FittedBox(fit: BoxFit.scaleDown, child: numero))),
        const SizedBox(width: 12),
        Expanded(flex: 10, child: Text(texto, style: context.textos.bodyLarge!.copyWith(color: context.colores.textoSecundario))),
      ],
    ),
  );
}
