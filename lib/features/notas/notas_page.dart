import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import '../../comunes/grafica.dart';
import 'asignatura_notas_page.dart';
import 'boletin_page.dart';
import 'ebau_page.dart';
import 'evolucion.dart';
import 'editor_nota.dart';
import 'modelos.dart';
import 'notas_provider.dart';
import 'textos_notas.dart';

/// 0 = vista "Final" (todo el curso).
const kFinal = 0;

/// Pestaña "Notas": medias por evaluación y del curso, objetivo y nota necesaria.
class NotasPage extends ConsumerStatefulWidget {
  const NotasPage({super.key});

  @override
  ConsumerState<NotasPage> createState() => _NotasPageState();
}

class _NotasPageState extends ConsumerState<NotasPage> {
  /// Evaluación que se ve (empieza en la que toca por fecha).
  late int _vista = evaluacionPorFecha(ref.read(ahoraProvider));

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final objetivo = ref.watch(mediaObjetivoProvider);
    final asignaturas = ref.watch(horarioProvider).asignaturas;
    final esFinal = _vista == kFinal;
    final resumen = esFinal ? ref.watch(resumenCursoProvider) : ref.watch(resumenEvaluacionProvider(_vista));
    final hayNotas = ref.watch(notasProvider).isNotEmpty;
    final semanas = esFinal ? mediaPorSemanas(ref.watch(notasProvider), ref.watch(ahoraProvider)) : const <(DateTime, double)>[];

    return Stack(
      children: [
        SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 110),
            children: [
              // Dentro de la pestaña Estudiar (el título y Apuntes/Notas van encima).
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  ActionChip(
                    avatar: Icon(Symbols.flag_rounded, size: 18, color: c.acentoTexto),
                    shape: const StadiumBorder(),
                    label: Text(objetivo == null ? 'Fijar objetivo' : 'Objetivo ${numero(objetivo)}'),
                    onPressed: () => mostrarEditorObjetivo(context, ref),
                  ),
                  ActionChip(
                    avatar: Icon(Symbols.school_rounded, size: 18, color: c.acentoTexto),
                    shape: const StadiumBorder(),
                    label: const Text('Calculadora EBAU'),
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const EbauPage())),
                  ),
                  ActionChip(
                    avatar: Icon(Symbols.description_rounded, size: 18, color: c.acentoTexto),
                    shape: const StadiumBorder(),
                    label: const Text('Boletín'),
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => BoletinPage(evaluacion: _vista)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<int>(
                  showSelectedIcon: false,
                  segments: [
                    for (var ev = 1; ev <= kEvaluaciones; ev++)
                      ButtonSegment(value: ev, label: Text('$ev.ª'), tooltip: nombreEvaluacion(ev)),
                    const ButtonSegment(value: kFinal, label: Text('Final'), tooltip: 'Todo el curso'),
                  ],
                  selected: {_vista},
                  onSelectionChanged: (s) => setState(() => _vista = s.first),
                ),
              ),
              const SizedBox(height: 16),
              _TarjetaResumen(resumen: resumen, objetivo: objetivo, vista: _vista),
              if (asignaturasEnPeligro(resumen, asignaturas) case final peligro when peligro.isNotEmpty) ...[
                const SizedBox(height: 12),
                _TarjetaPeligro(peligro: peligro),
              ],
              if (semanas.length >= 2) ...[
                const SizedBox(height: 12),
                _GraficaSemanas(puntos: semanas, objetivo: objetivo),
              ],
              const SizedBox(height: 24),
              if (asignaturas.isEmpty)
                Tarjeta(
                  child: Text(
                    'Primero crea tus asignaturas en Semana › Horario.',
                    style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                  ),
                )
              else ...[
                TituloSeccion('Por asignatura', extra: esFinal ? 'media de evaluaciones' : null),
                for (final a in asignaturas) ...[
                  _FilaAsignatura(
                    asignatura: a,
                    resultado: resumen.asignaturas[a.id],
                    objetivo: objetivo,
                    esFinal: esFinal,
                    abre: () => AsignaturaNotasPage(
                      asignatura: a,
                      evaluacion: esFinal ? evaluacionPorFecha(ref.read(ahoraProvider)) : _vista,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
              if (!hayNotas && asignaturas.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  'Cada nota lleva su peso: si el examen cuenta un 60 % y los trabajos un 40 %, '
                  'la media se calcula sola. Toca + para añadir la primera.',
                  style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),
        ),
        Positioned(
          right: 20,
          bottom: 16,
          child: FloatingActionButton(
            heroTag: null, // sin animación compartida (hay varios botones +)
            tooltip: 'Nueva nota',
            onPressed: () => mostrarEditorNota(context, evaluacion: esFinal ? null : _vista),
            child: const Icon(Symbols.add_rounded),
          ),
        ),
      ],
    );
  }
}

class _TarjetaResumen extends StatelessWidget {
  const _TarjetaResumen({required this.resumen, required this.objetivo, required this.vista});

  final ResumenNotas resumen;
  final double? objetivo;
  final int vista;

  @override
  Widget build(BuildContext context) {
    final par = context.colores.tarjetaMedia;
    final media = resumen.media;
    final esFinal = vista == kFinal;
    final mensaje = mensajeObjetivo(
      media: media,
      necesaria: resumen.necesaria,
      maxima: resumen.maxima,
      objetivo: objetivo,
      curso: esFinal,
    );

    return Tarjeta(
      color: par.fondo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EtiquetaTarjeta(
            icono: Symbols.trending_up_rounded,
            texto: esFinal ? 'Media del curso' : 'Media de la ${nombreEvaluacion(vista)}',
            color: par.texto,
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                media == null ? '—' : numero(media),
                style: context.textos.displayMedium!.copyWith(color: par.texto, height: 1),
              ),
              if (objetivo != null) ...[
                const SizedBox(width: 10),
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('/ ${numero(objetivo!)}', style: context.textos.titleMedium!.copyWith(color: par.texto)),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          BarraProgreso(
            valor: media == null ? 0 : media / (objetivo ?? 10),
            color: par.texto,
            fondo: par.texto.withValues(alpha: 0.18),
          ),
          const SizedBox(height: 10),
          Text(
            mensaje ?? (esFinal ? 'Aún no tienes notas este curso.' : 'Aún no tienes notas en esta evaluación.'),
            style: context.textos.bodyMedium!.copyWith(color: par.texto, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _FilaAsignatura extends StatelessWidget {
  const _FilaAsignatura({
    required this.asignatura,
    required this.resultado,
    required this.objetivo,
    required this.esFinal,
    required this.abre,
  });

  final Asignatura asignatura;
  final ResultadoAsignatura? resultado;
  final double? objetivo;
  final bool esFinal;
  final Widget Function() abre;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final r = resultado;
    final color = c.asignatura(asignatura.colorId);
    final media = r?.media;
    final estado = estadoObjetivo(media: media, necesaria: r?.necesaria, objetivo: objetivo);
    final progreso = r == null
        ? 'Sin notas'
        : esFinal
            ? '${(r.progreso * kEvaluaciones).round()} de $kEvaluaciones evaluaciones'
            : r.abierta
                ? textoAbierta(r.desglose!)
                : '${numero(r.pesoEvaluado, decimales: 0)} % evaluado · ${r.numNotas} ${r.numNotas == 1 ? 'nota' : 'notas'}';
    final necesita = switch (estado) {
      EstadoObjetivo.posible => 'Necesitas ${numero(redondearArriba(r!.necesaria!))}',
      EstadoObjetivo.asegurado || EstadoObjetivo.conseguido => 'Objetivo logrado',
      EstadoObjetivo.imposible =>
        r!.abierta ? 'Te faltan ${numero(objetivo! - media!)}' : 'Máximo ${numero(r.maxima!)}',
      _ => null,
    };

    return Tarjeta(
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(16, 14, 18, 14),
      abre: abre,
      child: Row(
        children: [
          Container(
            width: 5,
            height: 44,
            decoration: BoxDecoration(color: color.marca, borderRadius: BorderRadius.circular(4)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(asignatura.nombre, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w800)),
                Text(progreso, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
                if (r != null && !r.abierta) ...[
                  const SizedBox(height: 6),
                  BarraProgreso(valor: r.progreso, color: color.marca, fondo: c.superficie2, alto: 5),
                ],
              ],
            ),
          ),
          const SizedBox(width: 14),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                media == null ? '—' : numero(media),
                style: context.textos.headlineSmall!.copyWith(
                  color: media != null && media < 5 ? Theme.of(context).colorScheme.error : c.texto,
                ),
              ),
              if (necesita != null)
                Text(
                  necesita,
                  style: context.textos.labelSmall!.copyWith(
                    color: estado == EstadoObjetivo.imposible ? Theme.of(context).colorScheme.error : c.acentoTexto,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// "Ojo con…": asignaturas por debajo de 5.
class _TarjetaPeligro extends StatelessWidget {
  const _TarjetaPeligro({required this.peligro});

  final List<(Asignatura, double)> peligro;

  @override
  Widget build(BuildContext context) {
    final par = context.colores.tarjetaExamenes;
    return Tarjeta(
      color: par.fondo,
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Symbols.warning_rounded, color: par.texto),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ojo con ${peligro.map((p) => '${p.$1.nombre} (${numero(p.$2)})').join(', ')}',
                  style: context.textos.bodyLarge!.copyWith(color: par.texto, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                Text(
                  'Está${peligro.length == 1 ? '' : 'n'} por debajo de 5. Entra para ver qué nota necesitas para aprobar.',
                  style: context.textos.bodySmall!.copyWith(color: par.texto),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Media del curso semana a semana, con la línea del objetivo.
class _GraficaSemanas extends StatelessWidget {
  const _GraficaSemanas({required this.puntos, required this.objetivo});

  final List<(DateTime, double)> puntos;
  final double? objetivo;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final inicio = puntos.first.$1;
    double x(DateTime d) => diasEntre(inicio, d) / 7;
    final ultima = puntos.last.$2;
    final primera = puntos.first.$2;
    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EtiquetaTarjeta(icono: Symbols.show_chart_rounded, texto: 'Tu media, semana a semana', color: c.textoSecundario),
          const SizedBox(height: 4),
          Text(
            [
              if (ultima - primera >= 0.1)
                'Has subido ${numero(ultima - primera)} desde el principio'
              else if (primera - ultima >= 0.1)
                'Has bajado ${numero(primera - ultima)} desde el principio'
              else
                'Te mantienes estable',
              if (objetivo != null) 'la línea es tu objetivo (${numero(objetivo!)})',
            ].join(' · '),
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 12),
          GraficaLineas(
            series: [SerieGrafica(puntos: [for (final p in puntos) (x(p.$1), p.$2)], color: c.acentoTexto)],
            referencia: objetivo,
            minY: 0,
            maxY: 10,
            etiquetasX: [
              (x(puntos.first.$1), fechaCorta(puntos.first.$1)),
              (x(puntos.last.$1), fechaCorta(puntos.last.$1)),
            ],
          ),
        ],
      ),
    );
  }
}

