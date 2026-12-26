import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/animaciones.dart';
import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import 'package:flutter/services.dart';

import 'editor_habito.dart';
import 'llevar_a_kosmia.dart';
import 'habitos_provider.dart';
import 'iconos_habito.dart';
import 'modelos.dart';

const _letras = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

DateTime _lunesDe(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

/// Semana › Hábitos: la semana entera de cada hábito (toca un día para marcarlo),
/// cómo vas esta semana y tus rachas.
class VistaHabitos extends ConsumerStatefulWidget {
  const VistaHabitos({super.key});

  @override
  ConsumerState<VistaHabitos> createState() => _VistaHabitosState();
}

class _VistaHabitosState extends ConsumerState<VistaHabitos> {
  /// Semanas hacia atrás (0 = esta).
  var _atras = 0;

  @override
  Widget build(BuildContext context) {
    final habitos = ref.watch(habitosProvider);
    final hoy = soloFecha(ref.watch(ahoraProvider));
    final c = context.colores;
    final lunesHoy = _lunesDe(hoy);
    final lunes = DateTime(lunesHoy.year, lunesHoy.month, lunesHoy.day - 7 * _atras);
    final dias = [for (var i = 0; i < 7; i++) DateTime(lunes.year, lunes.month, lunes.day + i)];

    if (habitos.isEmpty) return const _SinHabitos();

    // Cuántas veces tocaba (hasta hoy) y cuántas se hicieron.
    var tocaban = 0;
    var hechos = 0;
    for (final h in habitos) {
      for (final d in dias) {
        if (d.isAfter(hoy) || !h.tocaEl(d)) continue;
        tocaban++;
        if (h.hechoEl(d)) hechos++;
      }
    }
    final domingo = dias.last;
    final titulo = _atras == 0
        ? 'Esta semana'
        : _atras == 1
            ? 'La semana pasada'
            : '${fechaCorta(lunes)} – ${fechaCorta(domingo)}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        // Cómo vas: la semana, con flechas para ver las anteriores.
        Tarjeta(
          color: c.tarjetaMedia.fondo,
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Semana anterior',
                    onPressed: () => setState(() => _atras++),
                    icon: Icon(Symbols.chevron_left_rounded, color: c.tarjetaMedia.texto),
                  ),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 220),
                      child: Text(
                        titulo,
                        key: ValueKey(titulo),
                        textAlign: TextAlign.center,
                        style: context.textos.titleMedium!.copyWith(color: c.tarjetaMedia.texto),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Semana siguiente',
                    onPressed: _atras == 0 ? null : () => setState(() => _atras--),
                    icon: Icon(Symbols.chevron_right_rounded,
                        color: c.tarjetaMedia.texto.withValues(alpha: _atras == 0 ? 0.3 : 1)),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    NumeroAnimado(
                      valor: hechos,
                      style: context.textos.displaySmall!.copyWith(color: c.tarjetaMedia.texto),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 6, left: 6),
                        child: Text(
                          tocaban == 0 ? 'nada que hacer aún' : 'de $tocaban hechos',
                          style: context.textos.bodyMedium!.copyWith(color: c.tarjetaMedia.texto),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    if (tocaban > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '${(100 * hechos / tocaban).round()} %',
                          style: context.textos.titleMedium!.copyWith(color: c.tarjetaMedia.texto),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: BarraProgreso(
                  valor: tocaban == 0 ? 0 : hechos / tocaban,
                  color: c.tarjetaMedia.texto,
                  fondo: c.tarjetaMedia.texto.withValues(alpha: 0.18),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final (i, h) in habitos.indexed) ...[
          AparecerEnLista(
            indice: i,
            child: _TarjetaHabito(habito: h, hoy: hoy, dias: dias),
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 4),
        Align(
          alignment: Alignment.center,
          child: FilledButton.tonalIcon(
            onPressed: () => mostrarEditorHabito(context),
            icon: const Icon(Symbols.add_rounded),
            label: const Text('Nuevo hábito'),
          ),
        ),
        const SizedBox(height: 6),
        // Llevarlos a Kosmia (la app de hábitos): se copian y en Kosmia › Traer y llevar › Importar.
        Align(
          alignment: Alignment.center,
          child: TextButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: textoParaKosmia(habitos)));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Copiados. En Kosmia: Traer y llevar › Importar.')),
                );
              }
            },
            icon: const Icon(Symbols.ios_share_rounded),
            label: const Text('Llevar a Kosmia'),
          ),
        ),
      ],
    );
  }
}

/// Sin hábitos: qué son y unas ideas para empezar con un toque.
class _SinHabitos extends StatelessWidget {
  const _SinHabitos();

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Text(
          'Pequeñas rutinas que suman. Elige los días, ponles hora si quieres '
          '(saldrán en tu horario y te avisaré) y mantén la racha.',
          style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
        ),
        const SizedBox(height: 16),
        const TituloSeccion('Ideas para empezar'),
        for (final (i, (nombre, icono, dias, horaSugerida)) in sugerenciasHabito.indexed) ...[
          AparecerEnLista(
            indice: i,
            child: Tarjeta(
              radio: Radios.tarjetaPequena,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              onTap: () => mostrarEditorHabito(
                context,
                plantilla: Habito(id: '', nombre: nombre, icono: icono, dias: dias, hora: horaSugerida),
              ),
              child: Row(
                children: [
                  Icon(iconoHabito(icono), color: c.acentoTexto),
                  const SizedBox(width: 14),
                  Expanded(child: Text(nombre, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700))),
                  Icon(Symbols.add_rounded, color: c.textoSecundario),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        Align(
          child: FilledButton.icon(
            onPressed: () => mostrarEditorHabito(context),
            icon: const Icon(Symbols.add_rounded),
            label: const Text('Crear un hábito'),
          ),
        ),
      ],
    );
  }
}

class _TarjetaHabito extends ConsumerWidget {
  const _TarjetaHabito({required this.habito, required this.hoy, required this.dias});

  final Habito habito;
  final DateTime hoy;
  final List<DateTime> dias;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final h = habito;
    final racha = h.racha(hoy);

    return Tarjeta(
      radio: Radios.tarjetaPequena,
      // Poco margen a los lados para que quepan los 7 días.
      padding: const EdgeInsets.fromLTRB(6, 12, 6, 10),
      onTap: () => mostrarEditorHabito(context, habito: h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c.superficie2, borderRadius: BorderRadius.circular(13)),
                  child: Icon(iconoHabito(h.icono), color: c.texto, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(h.nombre,
                          style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w800),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      Text(
                        [diasTexto(h.dias), if (h.hora != null) 'a las ${hora(h.hora!)}'].join(' · '),
                        style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Semantics(
                  label: 'Racha de ${cuantos(racha, 'día', 'días')}',
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Symbols.local_fire_department_rounded,
                          fill: racha > 0 ? 1 : 0, size: 20, color: racha > 0 ? c.acentoTexto : c.textoSecundario),
                      const SizedBox(width: 2),
                      NumeroAnimado(valor: racha, style: context.textos.titleLarge!),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final d in dias)
                Expanded(
                  child: DiaHabito(
                    letra: _letras[d.weekday - 1],
                    numero: d.day,
                    toca: h.tocaEl(d),
                    hecho: h.hechoEl(d),
                    esHoy: d == hoy,
                    futuro: d.isAfter(hoy),
                    alTocar: () => ref.read(repositorioProvider).marcarHabito(h.id, d, hecho: !h.hechoEl(d)),
                    etiqueta: '${capitalizar(nombreDia(d))} ${d.day}: ${h.hechoEl(d) ? 'hecho' : 'sin hacer'}',
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Un día de un hábito: un círculo que se rellena (con un pequeño rebote) al marcarlo.
class DiaHabito extends StatelessWidget {
  const DiaHabito({
    super.key,
    required this.letra,
    required this.numero,
    required this.toca,
    required this.hecho,
    required this.esHoy,
    required this.futuro,
    required this.alTocar,
    required this.etiqueta,
  });

  final String letra;
  final int numero;
  final bool toca;
  final bool hecho;
  final bool esHoy;
  final bool futuro;
  final VoidCallback alTocar;
  final String etiqueta;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final borde = hecho
        ? c.acento
        : (toca && !futuro ? c.textoSecundario : c.textoSecundario.withValues(alpha: 0.25));
    return Semantics(
      label: etiqueta,
      button: !futuro,
      checked: hecho,
      excludeSemantics: true,
      // Un día que aún no ha llegado no hace nada (y el toque no llega a la tarjeta, que abriría el editor).
      child: InkResponse(
        onTap: futuro ? () {} : alTocar,
        splashColor: futuro ? Colors.transparent : null,
        highlightColor: futuro ? Colors.transparent : null,
        radius: 24,
        child: SizedBox(
          height: 54,
          child: Column(
            children: [
              Text(
                letra,
                style: context.textos.labelSmall!.copyWith(
                  color: esHoy ? c.acentoTexto : c.textoSecundario,
                  fontWeight: esHoy ? FontWeight.w900 : null,
                ),
              ),
              const SizedBox(height: 4),
              TweenAnimationBuilder<double>(
                tween: Tween(end: hecho ? 1 : 0),
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOutBack,
                builder: (context, t, _) => Transform.scale(
                  scale: 1 + 0.12 * (t > 0 && t < 1 ? (1 - (2 * t - 1).abs()) : 0),
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color.lerp(Colors.transparent, c.acento, t.clamp(0, 1)),
                      border: Border.all(color: hecho ? c.acento : borde, width: esHoy ? 2.5 : 1.5),
                    ),
                    alignment: Alignment.center,
                    child: hecho
                        ? Icon(Symbols.check_rounded, size: 17, color: c.sobreAcento)
                        : Text(
                            '$numero',
                            style: context.textos.labelSmall!.copyWith(
                              color: futuro || !toca ? c.textoSecundario.withValues(alpha: 0.45) : c.textoSecundario,
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
