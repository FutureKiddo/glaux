import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/expresivo.dart';

import '../../comunes/componentes.dart';
import '../../comunes/grafica.dart';
import '../../comunes/selector_hora.dart';
import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../avisos/planificador.dart';
import '../horario/horario_provider.dart';
import '../pomodoro/pomodoro_page.dart' show minutosTexto;
import '../yo/modelos.dart' show Animo;
import 'bienestar.dart';
import 'logros_page.dart';
import 'modelos.dart';

/// Tú › Tu progreso (o el acceso de Hoy): estudio, sueño, ánimo, agua, reto de la semana y logros.
class ProgresoPage extends ConsumerStatefulWidget {
  const ProgresoPage({super.key});

  @override
  ConsumerState<ProgresoPage> createState() => _ProgresoPageState();
}

class _ProgresoPageState extends ConsumerState<ProgresoPage> {
  /// 0 = esta semana, -1 = la anterior...
  int _semana = 0;

  @override
  Widget build(BuildContext context) {
    final hoy = ref.watch(hoyProvider);
    final minutos = minutosPorDia(ref.watch(todasSesionesProvider));
    final c = context.colores;
    final lunes = DateTime(lunesDe(hoy).year, lunesDe(hoy).month, lunesDe(hoy).day + 7 * _semana);
    final racha = rachaDias(minutos.keys.toSet(), hoy);
    final semanaMin = [for (var i = 0; i < 7; i++) minutos[DateTime(lunes.year, lunes.month, lunes.day + i)] ?? 0]
        .fold(0, (a, b) => a + b);

    return ConAurora(child: Scaffold(
      appBar: AppBar(title: const Text('Tu progreso')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Row(
            children: [
              Expanded(child: _Dato(valor: minutosTexto(semanaMin), texto: _semana == 0 ? 'esta semana' : 'esa semana')),
              const SizedBox(width: 10),
              Expanded(child: _Dato(valor: racha == 1 ? '1 día' : '$racha días', texto: 'estudiando seguidos')),
            ],
          ),
          const SizedBox(height: 16),
          _EstudioSemana(
            lunes: lunes,
            alCambiar: (d) => setState(() => _semana = math.min(0, _semana + d)),
            esActual: _semana == 0,
          ),
          const SizedBox(height: 16),
          _MapaAno(minutos: minutos, hoy: hoy),
          const SizedBox(height: 24),
          const TituloSeccion('Reto de la semana'),
          const TarjetaReto(),
          const SizedBox(height: 24),
          const TituloSeccion('Bienestar'),
          const _Sueno(),
          const SizedBox(height: 12),
          const TarjetaAgua(completa: true),
          const SizedBox(height: 24),
          const TituloSeccion('Logros'),
          const _ResumenLogros(),
          const SizedBox(height: 12),
          Text(
            'Todo se calcula con lo que apuntas en la app y se queda en tu móvil.',
            textAlign: TextAlign.center,
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
        ],
      ),
    ));
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.valor, required this.texto});

  final String valor;
  final String texto;

  @override
  Widget build(BuildContext context) {
    final par = context.colores.tarjetaMedia;
    return Tarjeta(
      color: par.fondo,
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(valor, style: context.textos.titleLarge!.copyWith(color: par.texto)),
          Text(texto, style: context.textos.bodySmall!.copyWith(color: par.texto)),
        ],
      ),
    );
  }
}

// =================== Estudio por día (barras apiladas por asignatura) ===================

class _EstudioSemana extends ConsumerWidget {
  const _EstudioSemana({required this.lunes, required this.alCambiar, required this.esActual});

  final DateTime lunes;
  final ValueChanged<int> alCambiar;
  final bool esActual;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final horario = ref.watch(horarioProvider);
    final sesiones = ref.watch(todasSesionesProvider);
    final dias = [for (var i = 0; i < 7; i++) DateTime(lunes.year, lunes.month, lunes.day + i)];
    // { día: { asignatura: minutos } }
    final porDia = {for (final d in dias) d: <String?, int>{}};
    final porAsignatura = <String?, int>{};
    for (final s in sesiones) {
      final d = soloFecha(s.inicio);
      final m = porDia[d];
      if (m == null) continue;
      m[s.asignaturaId] = (m[s.asignaturaId] ?? 0) + s.minutos;
      porAsignatura[s.asignaturaId] = (porAsignatura[s.asignaturaId] ?? 0) + s.minutos;
    }
    final maximo = math.max(60, porDia.values.map((m) => m.values.fold(0, (a, b) => a + b)).fold(0, math.max));
    Color colorDe(String? id) {
      final a = horario.asignaturas.where((x) => x.id == id).firstOrNull;
      return a == null ? c.textoSecundario.withValues(alpha: 0.5) : c.asignatura(a.colorId).marca;
    }

    final orden = porAsignatura.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    const letras = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  esActual ? 'Estudio de esta semana' : 'Semana del ${fechaCorta(lunes)}',
                  style: context.textos.titleMedium,
                ),
              ),
              IconButton(tooltip: 'Semana anterior', onPressed: () => alCambiar(-1), icon: const Icon(Symbols.chevron_left_rounded)),
              IconButton(
                tooltip: 'Semana siguiente',
                onPressed: esActual ? null : () => alCambiar(1),
                icon: const Icon(Symbols.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SizedBox(
            // 110 de barras y lo demás para los números y las letras (más con letra grande).
            height: 110 + MediaQuery.textScalerOf(context).scale(40),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (i, d) in dias.indexed)
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if ((porDia[d]!.values.fold(0, (a, b) => a + b)) > 0)
                          Text(
                            '${porDia[d]!.values.fold(0, (a, b) => a + b)}',
                            style: context.textos.labelSmall!.copyWith(color: c.textoSecundario),
                          ),
                        const SizedBox(height: 2),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: SizedBox(
                            width: 22,
                            child: Column(
                              children: [
                                for (final e in porDia[d]!.entries)
                                  Container(height: 110 * e.value / maximo, color: colorDe(e.key)),
                              ],
                            ),
                          ),
                        ),
                        if (porDia[d]!.isEmpty)
                          Container(
                            width: 22,
                            height: 4,
                            decoration: BoxDecoration(color: c.superficie2, borderRadius: BorderRadius.circular(2)),
                          ),
                        const SizedBox(height: 6),
                        Text(letras[i], style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          if (orden.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                for (final e in orden)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: colorDe(e.key), shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                      Text(
                        '${horario.asignaturas.where((x) => x.id == e.key).firstOrNull?.nombre ?? 'Sin asignatura'} · ${minutosTexto(e.value)}',
                        style: context.textos.labelSmall,
                      ),
                    ],
                  ),
              ],
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text(
                'Cada bloque de Pomodoro que termines sale aquí, con el color de su asignatura.',
                style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
              ),
            ),
        ],
      ),
    );
  }
}

// =================== Mapa del año ===================

class _MapaAno extends StatelessWidget {
  const _MapaAno({required this.minutos, required this.hoy});

  final Map<DateTime, int> minutos;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    // 26 semanas hacia atrás (medio año) terminando en esta.
    const semanas = 26;
    final inicio = DateTime(lunesDe(hoy).year, lunesDe(hoy).month, lunesDe(hoy).day - 7 * (semanas - 1));
    final estudiados = minutos.entries.where((e) => !e.key.isBefore(inicio) && e.value > 0).length;
    final mejor = mejorRachaDias(minutos.keys.toSet());
    Color color(int m) => switch (m) {
          0 => c.superficie2,
          < 30 => c.acento.withValues(alpha: 0.35),
          < 60 => c.acento.withValues(alpha: 0.6),
          < 120 => c.acento.withValues(alpha: 0.85),
          _ => c.acentoTexto,
        };
    const lado = 10.0;
    const hueco = 2.5;

    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tus últimos 6 meses', style: context.textos.titleMedium),
          Text(
            '$estudiados ${estudiados == 1 ? 'día' : 'días'} estudiando · mejor racha: $mejor ${mejor == 1 ? 'día' : 'días'}',
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (var s = 0; s < semanas; s++)
                  Padding(
                    padding: const EdgeInsets.only(right: hueco),
                    child: Column(
                      children: [
                        for (var d = 0; d < 7; d++)
                          Builder(builder: (context) {
                            final dia = DateTime(inicio.year, inicio.month, inicio.day + s * 7 + d);
                            final futuro = dia.isAfter(hoy);
                            return Container(
                              width: lado,
                              height: lado,
                              margin: const EdgeInsets.only(bottom: hueco),
                              decoration: BoxDecoration(
                                color: futuro ? Colors.transparent : color(minutos[dia] ?? 0),
                                borderRadius: BorderRadius.circular(2.5),
                                border: dia == hoy ? Border.all(color: c.texto, width: 1.2) : null,
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Menos', style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
              const SizedBox(width: 4),
              for (final m in [0, 20, 45, 90, 150])
                Container(
                  width: lado,
                  height: lado,
                  margin: const EdgeInsets.symmetric(horizontal: 1.5),
                  decoration: BoxDecoration(color: color(m), borderRadius: BorderRadius.circular(2.5)),
                ),
              const SizedBox(width: 4),
              Text('Más', style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
            ],
          ),
        ],
      ),
    );
  }
}

// =================== Sueño ===================

class _Sueno extends ConsumerWidget {
  const _Sueno();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final hoy = ref.watch(hoyProvider);
    final suenos = ref.watch(suenosProvider);
    final minutos = minutosPorDia(ref.watch(todasSesionesProvider));
    final dias = [for (var i = 13; i >= 0; i--) DateTime(hoy.year, hoy.month, hoy.day - i)];
    final porDia = {for (final s in suenos) s.fecha: s};
    final ultimas = suenos.where((s) => diasEntre(s.fecha, hoy) < 7).toList();
    final media = ultimas.isEmpty ? null : ultimas.map((s) => s.minutos).reduce((a, b) => a + b) ~/ ultimas.length;

    // ¿Estudias más los días que duermes bien?
    final bien = [for (final s in suenos) if (s.minutos >= 8 * 60) minutos[s.fecha] ?? 0];
    final mal = [for (final s in suenos) if (s.minutos < 7 * 60) minutos[s.fecha] ?? 0];
    String? conclusion;
    if (bien.length >= 3 && mal.length >= 3) {
      final mb = bien.reduce((a, b) => a + b) ~/ bien.length;
      final mm = mal.reduce((a, b) => a + b) ~/ mal.length;
      conclusion = mb > mm
          ? 'Los días que duermes 8 horas o más estudias ${minutosTexto(mb - mm)} más de media.'
          : 'Por ahora, dormir más no cambia cuánto estudias. ¡Sigue apuntando!';
    }

    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Symbols.bedtime_rounded, color: c.acentoTexto),
              const SizedBox(width: 10),
              Expanded(child: Text('Sueño', style: context.textos.titleMedium)),
              TextButton(onPressed: () => apuntarSueno(context, ref), child: const Text('Apuntar noche')),
            ],
          ),
          Text(
            media == null ? 'Apunta a qué hora te acuestas y te levantas.' : 'Esta semana duermes ${horasTexto(media)} de media.',
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
          if (suenos.isNotEmpty) ...[
            const SizedBox(height: 12),
            GraficaLineas(
              alto: 140,
              minY: 4,
              maxY: 11,
              marcasY: const [4, 8, 11],
              referencia: 8,
              formatoY: (v) => '${v.round()} h',
              series: [
                SerieGrafica(
                  puntos: [
                    for (final (i, d) in dias.indexed)
                      if (porDia[d] case final s?) (i.toDouble(), s.horas),
                  ],
                  color: c.acentoTexto,
                ),
              ],
              etiquetasX: [(0, fechaCorta(dias.first)), (13, 'hoy')],
            ),
          ],
          if (conclusion != null) ...[
            const SizedBox(height: 8),
            Text(conclusion, style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w700)),
          ],
        ],
      ),
    );
  }
}

/// Apuntar la noche de hoy (o cambiarla).
Future<void> apuntarSueno(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => const _EditorSueno(),
  );
}

class _EditorSueno extends ConsumerStatefulWidget {
  const _EditorSueno();

  @override
  ConsumerState<_EditorSueno> createState() => _EditorSuenoState();
}

class _EditorSuenoState extends ConsumerState<_EditorSueno> {
  late final DateTime _hoy = ref.read(hoyProvider);
  late final Sueno? _antes = ref.read(suenosProvider).where((s) => s.fecha == _hoy).firstOrNull;
  late final List<Sueno> _ultimas = ref.read(suenosProvider);
  // Por defecto, lo de la última noche apuntada (o 23:30 → 7:30).
  late int _acostarse = _antes?.acostarse ?? _ultimas.firstOrNull?.acostarse ?? 23 * 60 + 30;
  late int _levantarse = _antes?.levantarse ?? _ultimas.firstOrNull?.levantarse ?? 7 * 60 + 30;
  late int? _calidad = _antes?.calidad;

  int get _minutos => (_levantarse - _acostarse + 1440) % 1440;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    Widget fila(IconData icono, String titulo, int valor, ValueChanged<int> alCambiar) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(icono),
          title: Text(titulo),
          trailing: Text(hora(valor), style: context.textos.titleLarge),
          onTap: () async {
            final m = await elegirHora(context, inicial: valor, titulo: titulo);
            if (m != null) setState(() => alCambiar(m));
          },
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('¿Qué tal has dormido?', style: context.textos.titleLarge),
          const SizedBox(height: 8),
          fila(Symbols.bedtime_rounded, 'Me acosté a las', _acostarse, (m) => _acostarse = m),
          fila(Symbols.wb_sunny_rounded, 'Me levanté a las', _levantarse, (m) => _levantarse = m),
          Text(
            'Has dormido ${horasTexto(_minutos)}',
            style: context.textos.titleMedium!.copyWith(color: _minutos >= 8 * 60 ? c.acentoTexto : c.texto),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final a in Animo.values)
                Expanded(
                  child: Semantics(
                    label: a.nombre,
                    selected: a.valor == _calidad,
                    button: true,
                    excludeSemantics: true,
                    child: InkResponse(
                      onTap: () => setState(() => _calidad = a.valor == _calidad ? null : a.valor),
                      radius: 26,
                      child: Column(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(color: a.valor == _calidad ? c.acento : c.superficie2, shape: BoxShape.circle),
                            child: Icon(a.icono, size: 26, color: a.valor == _calidad ? c.sobreAcento : c.textoSecundario),
                          ),
                          const SizedBox(height: 2),
                          Text(a.nombre, style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () async {
              await ref.read(repositorioProvider).guardarSueno(Sueno(
                    id: Sueno.idDe(_hoy),
                    fecha: _hoy,
                    acostarse: _acostarse,
                    levantarse: _levantarse,
                    calidad: _calidad,
                  ));
              if (context.mounted) Navigator.pop(context);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }
}

// =================== Agua ===================

/// Vasos de agua de hoy (con + y −). [completa] enseña también los avisos.
class TarjetaAgua extends ConsumerWidget {
  const TarjetaAgua({super.key, this.completa = false});

  final bool completa;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final hoy = ref.watch(hoyProvider);
    final agua = ref.watch(aguaProvider);
    final n = ref.read(aguaProvider.notifier);
    final vasos = agua.vasosDe(hoy);
    final objetivo = agua.ajustes.objetivo;

    return Tarjeta(
      radio: completa ? Radios.tarjetaGrande : Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Symbols.water_drop_rounded, color: c.acentoTexto, fill: vasos >= objetivo ? 1 : 0),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vasos >= objetivo ? '¡$vasos vasos de agua!' : 'Agua: $vasos de $objetivo vasos',
                      style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    BarraProgreso(valor: vasos / objetivo, color: c.acento, fondo: c.superficie2, alto: 6),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Un vaso menos',
                onPressed: vasos == 0 ? null : () => n.sumar(hoy, -1),
                icon: const Icon(Symbols.remove_rounded),
              ),
              IconButton.filledTonal(
                tooltip: 'Un vaso más',
                onPressed: () => n.sumar(hoy, 1),
                icon: const Icon(Symbols.add_rounded),
              ),
            ],
          ),
          if (completa) ...[
            const SizedBox(height: 4),
            SwitchListTile(
              contentPadding: const EdgeInsets.only(left: 4, right: 8),
              value: agua.ajustes.activo,
              onChanged: (v) => n.cambiarAjustes(agua.ajustes.copyWith(activo: v)),
              title: const Text('Recordarme beber agua'),
              subtitle: Text(
                'Cada ${agua.ajustes.cadaMinutos ~/ 60} h, de ${hora(agua.ajustes.desde)} a ${hora(agua.ajustes.hasta)}',
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4, right: 8),
              child: Row(
                children: [
                  Expanded(child: Text('Vasos al día', style: context.textos.bodyMedium)),
                  IconButton(
                    tooltip: 'Menos vasos',
                    onPressed: objetivo > 4 ? () => n.cambiarAjustes(agua.ajustes.copyWith(objetivo: objetivo - 1)) : null,
                    icon: const Icon(Symbols.remove_rounded),
                  ),
                  Text('$objetivo', style: context.textos.titleMedium),
                  IconButton(
                    tooltip: 'Más vasos',
                    onPressed: objetivo < 14 ? () => n.cambiarAjustes(agua.ajustes.copyWith(objetivo: objetivo + 1)) : null,
                    icon: const Icon(Symbols.add_rounded),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

// =================== Reto de la semana ===================

/// El reto de esta semana (o elegir uno).
class TarjetaReto extends ConsumerWidget {
  const TarjetaReto({super.key, this.compacta = false});

  final bool compacta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final hoy = ref.watch(hoyProvider);
    final estado = ref.watch(retosProvider);
    final cumplidos = ref.watch(progresoRetoProvider);
    final actual = estado.actual;
    final lunes = lunesDe(hoy);
    final deEstaSemana = actual != null && actual.lunes == lunes;

    if (!deEstaSemana) {
      if (compacta) return const SizedBox.shrink();
      final anteriorCompletado = actual != null && cumplidos != null && cumplidos.length >= actual.reto.objetivo;
      // Tres propuestas que cambian cada semana.
      final semana = diasEntre(DateTime(2026), lunes) ~/ 7;
      final propuestas = [for (var i = 0; i < 3; i++) retos[(semana * 3 + i) % retos.length]];
      return Tarjeta(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (anteriorCompletado)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '¡Completaste el reto de la semana pasada!',
                  style: context.textos.bodyMedium!.copyWith(color: c.acentoTexto, fontWeight: FontWeight.w800),
                ),
              ),
            Text('Elige un reto para esta semana:', style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario)),
            const SizedBox(height: 6),
            for (final r in [...propuestas, ...retos.where((r) => !propuestas.contains(r))].take(compacta ? 3 : retos.length))
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(r.icono, color: c.acentoTexto),
                title: Text(r.titulo),
                trailing: Icon(Symbols.add_circle_rounded, color: c.textoSecundario),
                onTap: () => ref.read(retosProvider.notifier).elegir(r.id, anteriorCompletado: anteriorCompletado),
              ),
          ],
        ),
      );
    }

    final reto = actual.reto;
    final hechos = cumplidos ?? const <DateTime>{};
    final completado = hechos.length >= reto.objetivo;
    const letras = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
    return Tarjeta(
      radio: compacta ? Radios.tarjetaPequena : Radios.tarjetaGrande,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(completado ? Symbols.emoji_events_rounded : reto.icono, color: c.acentoTexto, fill: completado ? 1 : 0),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  completado ? '¡Reto conseguido!' : reto.titulo,
                  style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              Text('${hechos.length}/${reto.objetivo}', style: context.textos.titleMedium!.copyWith(color: c.acentoTexto)),
            ],
          ),
          if (completado)
            Text(reto.titulo, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Builder(builder: (context) {
                    final d = DateTime(lunes.year, lunes.month, lunes.day + i);
                    final hecho = hechos.contains(d);
                    final puedeMarcar = reto.manual && !d.isAfter(hoy);
                    return Semantics(
                      label: '${capitalizar(nombreDia(d))}: ${hecho ? 'hecho' : 'sin hacer'}',
                      button: puedeMarcar,
                      excludeSemantics: true,
                      child: InkResponse(
                        onTap: puedeMarcar ? () => ref.read(retosProvider.notifier).marcar(d, !hecho) : null,
                        radius: 22,
                        child: Column(
                          children: [
                            Text(letras[i], style: context.textos.labelSmall!.copyWith(color: d == hoy ? c.texto : c.textoSecundario)),
                            const SizedBox(height: 4),
                            Container(
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: hecho ? c.acento : Colors.transparent,
                                border: Border.all(color: hecho ? c.acento : c.textoSecundario.withValues(alpha: 0.4), width: d == hoy ? 2.5 : 1.5),
                              ),
                              child: hecho ? Icon(Symbols.check_rounded, size: 16, color: c.sobreAcento) : null,
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ),
            ],
          ),
          if (!compacta) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    reto.manual ? 'Toca cada día cuando lo cumplas.' : 'Se marca solo con lo que apuntas en la app.',
                    style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                  ),
                ),
                TextButton(onPressed: ref.read(retosProvider.notifier).quitar, child: const Text('Cambiar')),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

// =================== Logros ===================

class _ResumenLogros extends ConsumerWidget {
  const _ResumenLogros();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final logros = ref.watch(logrosProvider);
    final conseguidos = logros.where((l) => l.conseguido).toList();
    final siguiente = (logros.where((l) => !l.conseguido).toList()..sort((a, b) => b.progreso.compareTo(a.progreso))).firstOrNull;
    return Tarjeta(
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
      abre: () => const LogrosPage(),
      child: Row(
        children: [
          Icon(Symbols.military_tech_rounded, color: c.acentoTexto, size: 32),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${conseguidos.length} de ${logros.length} medallas',
                    style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                if (siguiente != null)
                  Text(
                    'La siguiente: ${siguiente.titulo} (${siguiente.actual}/${siguiente.meta})',
                    style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                  ),
              ],
            ),
          ),
          Icon(Symbols.chevron_right_rounded, color: c.textoSecundario),
        ],
      ),
    );
  }
}
