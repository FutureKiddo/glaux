import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../horario/modelos.dart';
import '../../comunes/grafica.dart';
import 'editor_nota.dart';
import 'evolucion.dart';
import 'modelos.dart';
import 'notas_provider.dart';
import 'textos_notas.dart';
import '../apuntes/carpeta_page.dart';

/// Las notas de una asignatura en una evaluación, con el simulador "¿y si saco…?".
class AsignaturaNotasPage extends ConsumerStatefulWidget {
  const AsignaturaNotasPage({super.key, required this.asignatura, required this.evaluacion});

  final Asignatura asignatura;
  final int evaluacion;

  @override
  ConsumerState<AsignaturaNotasPage> createState() => _AsignaturaNotasPageState();
}

class _AsignaturaNotasPageState extends ConsumerState<AsignaturaNotasPage> {
  late int _ev = widget.evaluacion;
  double _notaSimulada = 7;

  /// Peso del examen simulado; null = "todo lo que queda".
  double? _pesoSimulado;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final color = c.asignatura(widget.asignatura.colorId);
    final objetivo = ref.watch(mediaObjetivoProvider);
    final notas = ref
        .watch(notasProvider)
        .where((n) => n.asignaturaId == widget.asignatura.id && n.evaluacion == _ev)
        .toList();
    final r = resumirEvaluacion(notas, objetivo: objetivo).asignaturas[widget.asignatura.id];
    final evaluado = r?.pesoEvaluado ?? 0;
    final queda = (100 - evaluado).clamp(0.0, 100.0);
    final hoy = soloFecha(ref.watch(ahoraProvider));

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.asignatura.nombre),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => CarpetaPage(asignatura: widget.asignatura)),
            ),
            icon: const Icon(Symbols.menu_book_rounded),
            label: const Text('Temario'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: null, // sin animación compartida (hay varios botones +)
        tooltip: 'Nueva nota',
        onPressed: () => mostrarEditorNota(context, asignaturaId: widget.asignatura.id, evaluacion: _ev, fecha: hoy),
        child: const Icon(Symbols.add_rounded),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                for (var ev = 1; ev <= kEvaluaciones; ev++) ButtonSegment(value: ev, label: Text('$ev.ª ev.'), tooltip: nombreEvaluacion(ev)),
              ],
              selected: {_ev},
              onSelectionChanged: (s) => setState(() {
                _ev = s.first;
                _pesoSimulado = null;
              }),
            ),
          ),
          const SizedBox(height: 16),
          // ---------- Resumen ----------
          Tarjeta(
            color: color.fondo,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Media de la ${nombreEvaluacion(_ev)}', style: context.textos.labelLarge!.copyWith(color: color.texto)),
                const SizedBox(height: 6),
                Text(
                  r?.media == null ? '—' : numero(r!.media!),
                  style: context.textos.displayMedium!.copyWith(color: color.texto, height: 1),
                ),
                const SizedBox(height: 12),
                if (r == null || !r.abierta) ...[
                  BarraProgreso(valor: evaluado / 100, color: color.texto, fondo: color.texto.withValues(alpha: 0.2)),
                  const SizedBox(height: 6),
                ],
                Text(
                  r == null
                      ? 'Aún no hay notas en esta evaluación.'
                      : r.abierta
                          ? textoAbierta(r.desglose!)
                          : 'Evaluado ${numero(evaluado, decimales: 0)} %'
                              '${queda > 0 ? ' · queda ${numero(queda, decimales: 0)} %' : ''}',
                  style: context.textos.bodySmall!.copyWith(color: color.texto),
                ),
                if (r != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    mensajeObjetivo(
                      media: r.media,
                      necesaria: r.necesaria,
                      maxima: r.maxima,
                      objetivo: objetivo,
                      proximoExamen: r.abierta,
                    )!,
                    style: context.textos.bodyMedium!.copyWith(color: color.texto, fontWeight: FontWeight.w700),
                  ),
                ],
              ],
            ),
          ),
          if (evolucionAsignatura(ref.watch(notasProvider), widget.asignatura.id) case final puntos
              when puntos.length >= 2) ...[
            const SizedBox(height: 16),
            Tarjeta(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EtiquetaTarjeta(icono: Symbols.show_chart_rounded, texto: 'Evolución en el curso', color: c.textoSecundario),
                  const SizedBox(height: 4),
                  Text(
                    'Puntos: cada nota · línea: cómo queda la media',
                    style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                  ),
                  const SizedBox(height: 12),
                  GraficaLineas(
                    series: [
                      SerieGrafica(
                        puntos: [for (final (i, p) in puntos.indexed) (i.toDouble(), p.nota.valor)],
                        color: color.marca.withValues(alpha: 0.55),
                        soloPuntos: true,
                      ),
                      SerieGrafica(
                        puntos: [for (final (i, p) in puntos.indexed) (i.toDouble(), p.mediaTras)],
                        color: color.marca,
                      ),
                    ],
                    referencia: objetivo,
                    etiquetasX: [
                      for (var ev = 1; ev <= kEvaluaciones; ev++)
                        if (puntos.indexWhere((p) => p.nota.evaluacion == ev) case final i when i >= 0)
                          (i.toDouble(), '$ev.ª ev.'),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          // ---------- Simulador ----------
          _Simulador(
            resultado: r,
            queda: queda,
            objetivo: objetivo,
            nota: _notaSimulada,
            peso: _pesoSimulado,
            alCambiarNota: (v) => setState(() => _notaSimulada = v),
            alCambiarPeso: (p) => setState(() => _pesoSimulado = p),
          ),
          const SizedBox(height: 24),
          // ---------- Notas ----------
          TituloSeccion('Notas', extra: '${notas.length}'),
          if (notas.isEmpty)
            Tarjeta(
              child: Text(
                'Toca + para añadir una nota de la ${nombreEvaluacion(_ev)}.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
            )
          else
            Tarjeta(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  for (final n in notas) _FilaNota(nota: n, hoy: hoy),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _Simulador extends StatelessWidget {
  const _Simulador({
    required this.resultado,
    required this.queda,
    required this.objetivo,
    required this.nota,
    required this.peso,
    required this.alCambiarNota,
    required this.alCambiarPeso,
  });

  final ResultadoAsignatura? resultado;
  final double queda;
  final double? objetivo;
  final double nota;
  final double? peso;
  final ValueChanged<double> alCambiarNota;
  final ValueChanged<double?> alCambiarPeso;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final r = resultado;
    // Sin "lo que queda" (ya está todo evaluado), el examen simulado vale un 20 % por defecto.
    final pesoUsado = peso ?? (queda > 0 ? queda : 20);
    // Opción marcada: la elegida, o "lo que queda" (o el 20 % si ya no queda nada).
    final marcada = peso ?? (queda > 0 ? null : 20.0);
    final media = r?.media;
    final abierta = r?.abierta ?? false;
    final simulada = abierta
        ? r!.desglose!.conOtra(nota)
        : mediaSiSaco(
            sumaPonderada: r?.sumaPonderada ?? 0,
            pesoEvaluado: r?.pesoEvaluado ?? 0,
            nota: nota,
            peso: pesoUsado,
          );
    final diferencia = media == null ? null : simulada - media;
    final opciones = <(String, double?)>[
      if (queda > 0) ('Lo que queda (${numero(queda, decimales: 0)} %)', null),
      for (final p in [10.0, 20.0, 30.0, 50.0])
        if (p != queda) ('${numero(p, decimales: 0)} %', p),
    ];

    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EtiquetaTarjeta(icono: Symbols.science_rounded, texto: '¿Y si saco…?', color: c.acentoTexto),
          const SizedBox(height: 6),
          Row(
            children: [
              Text(numero(nota), style: context.textos.displaySmall),
              Expanded(
                child: Slider(
                  value: nota,
                  min: 0,
                  max: 10,
                  divisions: 40,
                  label: numero(nota, decimales: nota * 4 % 2 == 0 ? 1 : 2),
                  onChanged: (v) => alCambiarNota((v * 4).roundToDouble() / 4),
                ),
              ),
            ],
          ),
          if (abierta)
            Text(
              'en el próximo examen (cuenta igual que los demás)',
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            )
          else ...[
            Text('en algo que vale…', style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (texto, valor) in opciones)
                  ChoiceChip(
                    label: Text(texto),
                    selected: marcada == valor,
                    showCheckmark: false,
                    shape: const StadiumBorder(),
                    selectedColor: c.acento,
                    labelStyle: context.textos.labelMedium!.copyWith(
                      color: marcada == valor ? c.sobreAcento : c.texto,
                    ),
                    onSelected: (_) => alCambiarPeso(valor),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: c.superficie2, borderRadius: BorderRadius.circular(Radios.boton)),
            child: Row(
              children: [
                if (diferencia != null && diferencia.abs() >= 0.05)
                  Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: Icon(
                      diferencia > 0 ? Symbols.arrow_upward_rounded : Symbols.arrow_downward_rounded,
                      color: diferencia > 0 ? c.acentoTexto : Theme.of(context).colorScheme.error,
                    ),
                  ),
                Expanded(
                  child: Text.rich(
                    TextSpan(children: [
                      const TextSpan(text: 'Tu media quedaría en '),
                      TextSpan(text: numero(simulada), style: const TextStyle(fontWeight: FontWeight.w800)),
                      if (objetivo != null && (abierta || (peso == null && queda > 0)))
                        TextSpan(
                          text: simulada >= objetivo! - 1e-9
                              ? ' y llegarías a tu objetivo.'
                              : '; te faltaría ${numero(objetivo! - simulada)} para tu objetivo.',
                        )
                      else
                        const TextSpan(text: '.'),
                    ]),
                    style: context.textos.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaNota extends ConsumerWidget {
  const _FilaNota({required this.nota, required this.hoy});

  final Nota nota;
  final DateTime hoy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final repo = ref.read(repositorioProvider);
    final suspenso = nota.valor < 5;
    final decimales = nota.valor == nota.valor.roundToDouble() ? 0 : (nota.valor * 10 % 1 == 0 ? 1 : 2);

    return Dismissible(
      key: ValueKey(nota.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: Theme.of(context).colorScheme.error.withValues(alpha: 0.15),
        child: Icon(Symbols.delete_rounded, color: Theme.of(context).colorScheme.error),
      ),
      onDismissed: (_) {
        repo.borrarNota(nota.id);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            persist: false,
            content: Text('Nota borrada: ${nota.descripcion}'),
            action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.borrarNota(nota.id, borrar: false)),
          ));
      },
      child: InkWell(
        onTap: () => mostrarEditorNota(context, nota: nota),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 52,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: c.superficie2, borderRadius: BorderRadius.circular(14)),
                child: Text(
                  numero(nota.valor, decimales: decimales),
                  style: context.textos.titleMedium!.copyWith(
                    color: suspenso ? Theme.of(context).colorScheme.error : c.texto,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(nota.descripcion, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      [
                        if (nota.sinPeso)
                          'Cuenta igual que las demás'
                        else
                          'Cuenta un ${numero(nota.peso, decimales: nota.peso == nota.peso.roundToDouble() ? 0 : 1)} %',
                        if (nota.fecha != null) fechaRelativa(nota.fecha!, hoy),
                      ].join(' · '),
                      style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                    ),
                  ],
                ),
              ),
              Icon(Symbols.chevron_right_rounded, color: c.textoSecundario),
            ],
          ),
        ),
      ),
    );
  }
}
