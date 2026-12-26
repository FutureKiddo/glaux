import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/icono_app.dart';
import '../../core/reloj.dart';
import '../../theme/ajustes_tema.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/seleccion_colores.dart';
import '../../theme/tema_app.dart';
import 'widgets/rueda_horario.dart';
import '../../comunes/selector_hora.dart';
import '../../core/plataforma.dart';

/// Ajustes → Tema y horario: cuándo es de día y de noche, y qué tema usar.
class TemaPage extends ConsumerWidget {
  const TemaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ajustes = ref.watch(ajustesTemaProvider);
    final notificador = ref.read(ajustesTemaProvider.notifier);
    final ahora = ref.watch(ahoraProvider);
    final c = context.colores;

    bool cambiar({int? inicioDia, int? inicioNoche}) =>
        notificador.cambiarHorario(inicioDia: inicioDia, inicioNoche: inicioNoche);

    Future<void> elegirHoraTema({required bool esDia}) async {
      final actual = esDia ? ajustes.inicioDia : ajustes.inicioNoche;
      final m = await elegirHora(
        context,
        inicial: actual,
        titulo: esDia ? '¿A qué hora empieza el día?' : '¿A qué hora empieza la noche?',
        atajos: esDia ? const [6 * 60, 7 * 60, 8 * 60] : const [19 * 60, 20 * 60, 21 * 60],
      );
      if (m == null) return;
      final ok = esDia ? cambiar(inicioDia: m) : cambiar(inicioNoche: m);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Deja al menos 1 hora entre el inicio del día y el de la noche.'),
        ));
      }
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Tema y horario')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const TituloSeccion('Cuándo es de día y de noche'),
          Tarjeta(
            padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
            child: Column(
              children: [
                Center(
                  child: RuedaHorario(
                    inicioDia: ajustes.inicioDia,
                    inicioNoche: ajustes.inicioNoche,
                    ahora: ahora,
                    alCambiar: cambiar,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Arrastra el sol o la luna, o toca una hora para escribirla.',
                  style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _HoraTocable(
                          icono: Symbols.light_mode_rounded,
                          etiqueta: 'Amanece',
                          minutos: ajustes.inicioDia,
                          fondoIcono: c.acento,
                          colorIcono: c.sobreAcento,
                          alTocar: () => elegirHoraTema(esDia: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _HoraTocable(
                          icono: Symbols.bedtime_rounded,
                          etiqueta: 'Anochece',
                          minutos: ajustes.inicioNoche,
                          fondoIcono: colorNocheRueda(c),
                          colorIcono: const Color(0xFFF3EFE8),
                          alTocar: () => elegirHoraTema(esDia: false),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: [
                    for (final p in AjustesTema.horariosPreparados)
                      _ChipHorario(
                        preparado: p,
                        elegido: p.inicioDia == ajustes.inicioDia && p.inicioNoche == ajustes.inicioNoche,
                        alTocar: () => cambiar(inicioDia: p.inicioDia, inicioNoche: p.inicioNoche),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              'Este horario también decide cuándo Hoy te enseña el plan de la noche '
              'y cuándo el icono pasa a su versión de noche.',
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
          ),
          const SizedBox(height: 24),
          const TituloSeccion('Tema'),
          for (final fila in [
            [ModoTema.automatico, ModoTema.sistema],
            [ModoTema.claro, ModoTema.oscuro],
          ]) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, modo) in fila.indexed) ...[
                    if (i > 0) const SizedBox(width: 10),
                    Expanded(
                      child: _TarjetaModo(
                        modo: modo,
                        elegido: ajustes.modo == modo,
                        alTocar: () => notificador.cambiarModo(modo),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
          // El icono que cambia solo existe en Android.
          if (esAndroid) ...[
          const SizedBox(height: 14),
          const TituloSeccion('Icono de la app'),
          _TarjetaIcono(
            cambia: ajustes.iconoCambia,
            estilo: ajustes.estiloIcono,
            acento: Paletas.acento(ref.watch(seleccionColoresProvider).acentoId).noche,
            alCambiar: notificador.cambiarIcono,
            alElegirEstilo: notificador.cambiarEstiloIcono,
          ),
          ],
        ],
      ),
    );
  }
}

/// Dibujo de cada estilo de icono: (de día, de noche).
(IconData, IconData) _simbolos(EstiloIcono e) => switch (e) {
      EstiloIcono.luna => (Symbols.light_mode_rounded, Symbols.bedtime_rounded),
      EstiloIcono.estrella => (Symbols.star_rounded, Symbols.star_rounded),
      EstiloIcono.planeta => (Symbols.planet_rounded, Symbols.planet_rounded),
    };

/// El icono del móvil: su dibujo (luna y sol, estrella o planeta), en tu color,
/// con la versión de día para el tema claro y la de noche para el oscuro.
class _TarjetaIcono extends StatefulWidget {
  const _TarjetaIcono({
    required this.cambia,
    required this.estilo,
    required this.acento,
    required this.alCambiar,
    required this.alElegirEstilo,
  });

  final bool cambia;
  final EstiloIcono estilo;

  /// Color "de noche" del acento, el mismo que usa el icono de verdad.
  final Color acento;
  final ValueChanged<bool> alCambiar;
  final ValueChanged<EstiloIcono> alElegirEstilo;

  @override
  State<_TarjetaIcono> createState() => _TarjetaIconoState();
}

class _TarjetaIconoState extends State<_TarjetaIcono> {
  bool _disponible = true;

  @override
  void initState() {
    super.initState();
    ServicioIcono.disponible().then((d) {
      if (mounted) setState(() => _disponible = d);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    const oscuro = Color(0xFF17151C);
    final acento = widget.acento;

    Widget icono({required bool sol, EstiloIcono? estilo, double lado = 52}) {
      final (deDia, deNoche) = _simbolos(estilo ?? widget.estilo);
      return Container(
        width: lado,
        height: lado,
        decoration: BoxDecoration(
          color: sol ? acento : oscuro,
          borderRadius: BorderRadius.circular(lado * 0.31),
        ),
        child: Icon(sol ? deDia : deNoche, fill: 1, size: lado * 0.54, color: sol ? oscuro : acento),
      );
    }

    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Los tres dibujos para elegir.
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Row(
              children: [
                for (final (i, e) in EstiloIcono.values.indexed) ...[
                  if (i > 0) const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      selected: e == widget.estilo,
                      button: true,
                      label: 'Icono: ${e.titulo}',
                      excludeSemantics: true,
                      child: Material(
                        color: c.superficie2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(Radios.tarjetaPequena),
                          side: BorderSide(
                            color: e == widget.estilo ? c.acentoTexto : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => widget.alElegirEstilo(e),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                            child: Column(
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    icono(sol: false, estilo: e, lado: 34),
                                    const SizedBox(width: 4),
                                    icono(sol: true, estilo: e, lado: 34),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  e.titulo,
                                  style: context.textos.labelMedium!.copyWith(fontWeight: FontWeight.w800),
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
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ExcludeSemantics(
                child: Row(
                  children: [
                    AnimatedOpacity(
                      opacity: widget.cambia ? 1 : 0.35,
                      duration: const Duration(milliseconds: 200),
                      child: icono(sol: true),
                    ),
                    const SizedBox(width: 8),
                    icono(sol: false),
                  ],
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Cambia con el tema',
                  style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Switch(value: widget.cambia, onChanged: widget.alCambiar),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            _disponible
                ? (widget.cambia
                    ? 'La versión de día con el tema claro y la de noche con el oscuro, en tu color de acento. '
                        'Android cierra la app al cambiar el icono, así que el cambio se hace '
                        'cuando sales de ella o con la app cerrada, nunca mientras la usas.'
                    : 'El icono se queda siempre con la versión de noche, en tu color de acento.')
                : 'En la versión de pruebas (flutter run) el icono es fijo. Instala la APK para verlo cambiar.',
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
        ],
      ),
    );
  }
}

/// Una de las dos horas (día / noche) que se puede tocar para cambiarla.
class _HoraTocable extends StatelessWidget {
  const _HoraTocable({
    required this.icono,
    required this.etiqueta,
    required this.minutos,
    required this.fondoIcono,
    required this.colorIcono,
    required this.alTocar,
  });

  final IconData icono;
  final String etiqueta;
  final int minutos;
  final Color fondoIcono;
  final Color colorIcono;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Semantics(
      button: true,
      label: '$etiqueta a las ${hora(minutos)}. Toca para cambiarla',
      excludeSemantics: true,
      child: Tarjeta(
        color: c.superficie2,
        radio: Radios.tarjetaPequena,
        padding: const EdgeInsets.all(12),
        onTap: alTocar,
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(color: fondoIcono, shape: BoxShape.circle),
              child: Icon(icono, fill: 1, size: 20, color: colorIcono),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                // Con letra muy grande no cabe: se encoge un poco antes que partir "20:00" en dos.
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(etiqueta, style: context.textos.labelMedium!.copyWith(color: c.textoSecundario)),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(hora(minutos), style: context.textos.titleLarge),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Horario preparado ("Madrugador · 6:00 – 21:00").
class _ChipHorario extends StatelessWidget {
  const _ChipHorario({required this.preparado, required this.elegido, required this.alTocar});

  final HorarioPreparado preparado;
  final bool elegido;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final colorTexto = elegido ? c.sobreAcento : c.texto;
    return Semantics(
      selected: elegido,
      button: true,
      child: Material(
        color: elegido ? c.acento : c.superficie2,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(preparado.nombre, style: context.textos.labelLarge!.copyWith(color: colorTexto)),
                  Text(
                    '${hora(preparado.inicioDia)} – ${hora(preparado.inicioNoche)}',
                    style: context.textos.labelSmall!.copyWith(
                      color: elegido ? c.sobreAcento : c.textoSecundario,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Tarjeta para elegir el modo del tema, con una muestra de cómo se ve.
class _TarjetaModo extends StatelessWidget {
  const _TarjetaModo({required this.modo, required this.elegido, required this.alTocar});

  final ModoTema modo;
  final bool elegido;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Semantics(
      selected: elegido,
      button: true,
      child: Material(
        color: c.superficie,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radios.tarjetaPequena),
          side: BorderSide(color: elegido ? c.acentoTexto : Colors.transparent, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _Muestra(modo),
                    const Spacer(),
                    AnimatedOpacity(
                      opacity: elegido ? 1 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: Icon(Symbols.check_circle_rounded, fill: 1, color: c.acentoTexto),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(modo.titulo, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 2),
                Text(modo.descripcion, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Circulito que muestra el tema: crema, oscuro, mitad y mitad o un móvil.
class _Muestra extends StatelessWidget {
  const _Muestra(this.modo);

  final ModoTema modo;

  @override
  Widget build(BuildContext context) {
    const claro = Color(0xFFF4EFE7);
    const oscuro = Color(0xFF2C2836);
    final c = context.colores;
    Widget circulo(Widget hijo) => Container(
          width: 40,
          height: 40,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: c.textoSecundario.withValues(alpha: 0.35)),
          ),
          child: hijo,
        );
    return switch (modo) {
      ModoTema.claro => circulo(const ColoredBox(
          color: claro,
          child: Icon(Symbols.light_mode_rounded, size: 20, color: Color(0xFF5C5566)),
        )),
      ModoTema.oscuro => circulo(const ColoredBox(
          color: oscuro,
          child: Icon(Symbols.bedtime_rounded, size: 20, color: Color(0xFFF3EFE8)),
        )),
      ModoTema.automatico => circulo(const Row(
          children: [
            Expanded(child: ColoredBox(color: claro, child: SizedBox.expand())),
            Expanded(child: ColoredBox(color: oscuro, child: SizedBox.expand())),
          ],
        )),
      ModoTema.sistema => circulo(ColoredBox(
          color: c.superficie2,
          child: Icon(Symbols.smartphone_rounded, size: 20, color: c.texto),
        )),
    };
  }
}
