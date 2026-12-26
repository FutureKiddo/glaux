// El resumen de Glaux 2 (un bento): el examen más cercano en olivo, la cartera, la racha, lo
// estudiado hoy bloque a bloque, tus 3 de hoy, la rueda de la vida, las metas de la semana y la
// carta del domingo. Cada panel se toca para verlo entero.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/animaciones.dart';
import '../../comunes/dialogo_texto.dart';
import '../../comunes/glaux.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../core/sonidos_ui.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/marmol.dart';
import '../avisos/planificador.dart' show hoyProvider;
import '../ecosistema/castigos.dart' show objetivoHoyProvider;
import '../examenes/examenes_provider.dart';
import '../examenes/modelos.dart';
import '../habitos/habitos_provider.dart';
import '../horario/horario_provider.dart';
import '../planificador/planificador.dart';
import '../planificador/planificador_provider.dart';
import '../pomodoro/pomodoro_page.dart';
import '../pomodoro/pomodoro_provider.dart';
import '../progreso/bienestar.dart' show todasSesionesProvider;
import '../temario/modelos.dart';
import '../temario/temario_provider.dart';
import 'hoy_g_provider.dart';
import 'inicio_g.dart' show PanelTop3, mostrarCartera;
import 'que_toca.dart' show temasEnTexto, cuandoDia;

class ResumenPage extends ConsumerWidget {
  const ResumenPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ahora = ref.watch(ahoraProvider);
    const hueco = SizedBox(height: 10);
    return PaginaG(
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 6, 16, 28 + MediaQuery.paddingOf(context).bottom),
        children: escalonar([
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    EtiquetaG(capitalizar(fechaLarga(ahora))),
                    Text('Glaux', style: tituloG(context, 44)),
                  ],
                ),
              ),
              PildoraG(
                texto: 'Estudiar',
                icono: Symbols.play_arrow_rounded,
                expandida: false,
                alto: 48,
                sonido: SonidoUi.abrir,
                alTocar: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PomodoroPage())),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const _FilaExamenCarteraRacha(),
          hueco,
          const _PanelHoy(),
          hueco,
          const IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: PanelTop3(compacto: true)),
                SizedBox(width: 10),
                Expanded(child: _PanelRueda()),
              ],
            ),
          ),
          hueco,
          const _PanelMetas(),
          hueco,
          const _PanelCarta(),
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- examen, cartera y racha

class _FilaExamenCarteraRacha extends ConsumerWidget {
  const _FilaExamenCarteraRacha();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoy = ref.watch(hoyProvider);
    final horario = ref.watch(horarioProvider);
    final examen = ([
      for (final t in ref.watch(tareasProvider))
        if (!t.hecha && t.tipo == TipoTarea.examen && t.fecha != null && diasEntre(hoy, t.fecha!) >= 0) t,
    ]..sort((a, b) => a.fecha!.compareTo(b.fecha!))).firstOrNull;
    final asignatura = examen?.asignaturaId == null ? null : horario.asignaturas.where((a) => a.id == examen!.asignaturaId).firstOrNull;
    final faltan = asignatura == null
        ? const <Tema>[]
        : (ref.watch(temasProvider).where((t) => t.asignaturaId == asignatura.id && t.estado == EstadoTema.pendiente).toList()
            ..sort((a, b) => a.orden.compareTo(b.orden)));
    final dias = examen == null ? null : diasEntre(hoy, examen.fecha!);
    final cartera = ref.watch(estadoCarteraProvider);
    final racha = ref.watch(rachaEstudioProvider);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            flex: 11,
            child: PanelG(
              color: Marmol.olivo,
              padding: const EdgeInsets.fromLTRB(18, 16, 16, 18),
              etiqueta: examen == null ? 'Sin exámenes a la vista' : 'Examen de ${asignatura?.nombre ?? examen.titulo}, ${switch (dias!) { 0 => 'hoy', 1 => 'mañana', _ => 'en $dias días' }}',
              alTocar: examen == null ? null : () => abrirPaginaG<void>(context, ref, const _ExamenesPage()),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EtiquetaG(examen == null ? 'Exámenes' : 'Examen de ${asignatura?.nombre ?? examen.titulo}', color: Marmol.sobreOlivo2, maxLineas: 2),
                  const Spacer(),
                  const SizedBox(height: 8),
                  if (examen == null)
                    Text('Ninguno a la vista', style: tituloG(context, 26, color: Marmol.sobreOlivo))
                  else ...[
                    // Hoy o mañana, en palabra; si no, los días que faltan en grande.
                    // En un móvil estrecho «Mañana» a 40 no cabe: se encoge en vez de cortarse («Mañan»).
                    if (dias! <= 1)
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(dias == 0 ? 'Hoy' : 'Mañana', maxLines: 1, style: tituloG(context, 40, color: Marmol.sobreOlivo)),
                      )
                    else ...[
                      NumeroG(valor: dias, tamano: 64, color: Marmol.sobreOlivo),
                      const SizedBox(height: 2),
                      Text(
                        'días · ${cuandoDia(examen.fecha!, hoy).replaceFirst('el ', '')}',
                        style: context.textos.titleSmall!.copyWith(color: Marmol.sobreOlivo, fontWeight: FontWeight.w700),
                      ),
                    ],
                    const SizedBox(height: 2),
                    if (faltan.isNotEmpty)
                      Text(
                        '${capitalizar(temasEnTexto(faltan).replaceFirst('los ', '').replaceFirst('el ', ''))} por repasar',
                        maxLines: 2,
                        style: context.textos.bodySmall!.copyWith(color: Marmol.sobreOlivo2, fontWeight: FontWeight.w500),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PanelG(
                  etiqueta: 'Cartera: ${cartera.saldo} minutos',
                  alTocar: () => mostrarCartera(context, ref),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [const EtiquetaG('Cartera'), const SizedBox(height: 6), NumeroG(valor: cartera.saldo, unidad: 'min', tamano: 30)],
                  ),
                ),
                const SizedBox(height: 10),
                PanelG(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const EtiquetaG('Racha de estudio'),
                      const SizedBox(height: 6),
                      NumeroG(valor: racha, unidad: racha == 1 ? 'día' : 'días', tamano: 30),
                    ],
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

/// Los exámenes que vienen, con lo que llevas de temario de cada uno.
class _ExamenesPage extends ConsumerWidget {
  const _ExamenesPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoy = ref.watch(hoyProvider);
    final horario = ref.watch(horarioProvider);
    final examenes = [
      for (final t in ref.watch(tareasProvider))
        if (!t.hecha && t.tipo == TipoTarea.examen && t.fecha != null && diasEntre(hoy, t.fecha!) >= 0) t,
    ]..sort((a, b) => a.fecha!.compareTo(b.fecha!));
    final temas = ref.watch(temasProvider);
    return PaginaG(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
        children: escalonar([
          Text('Exámenes', style: tituloG(context, 44)),
          const SizedBox(height: 4),
          EtiquetaG(examenes.isEmpty ? 'Ninguno a la vista' : cuantos(examenes.length, 'examen', 'exámenes')),
          const SizedBox(height: 16),
          for (final e in examenes) ...[
            Builder(
              builder: (context) {
                final a = e.asignaturaId == null ? null : horario.asignatura(e.asignaturaId!);
                final d = diasEntre(hoy, e.fecha!);
                final faltan = a == null ? const <Tema>[] : temas.where((t) => t.asignaturaId == a.id && t.estado == EstadoTema.pendiente).toList();
                final total = a == null ? 0 : temas.where((t) => t.asignaturaId == a.id).length;
                return PanelG(
                  color: identical(e, examenes.first) ? Marmol.olivo : null,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 64,
                        child: NumeroG(valor: d, tamano: 40, color: identical(e, examenes.first) ? Marmol.sobreOlivo : null),
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a?.nombre ?? e.titulo,
                              style: context.textos.titleMedium!.copyWith(
                                fontWeight: FontWeight.w800,
                                color: identical(e, examenes.first) ? Marmol.sobreOlivo : null,
                              ),
                            ),
                            EtiquetaG(
                              [
                                capitalizar(cuandoDia(e.fecha!, hoy)),
                                if (total > 0) '${total - faltan.length} de $total temas vistos',
                                if (e.detalle != null) e.detalle!,
                              ].join(' · '),
                              color: identical(e, examenes.first) ? Marmol.sobreOlivo2 : null,
                              maxLineas: 2,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
          ],
        ]),
      ),
    );
  }
}

// ---------------------------------------------------------------- hoy

/// «Hoy, 45 de 120 min» con un trozo por bloque de estudio.
class _PanelHoy extends ConsumerWidget {
  const _PanelHoy();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sesiones = ref.watch(sesionesDeHoyProvider);
    final minutos = sesiones.fold<int>(0, (s, m) => s + m);
    final objetivo = ref.watch(objetivoHoyProvider);
    final meta = objetivo > 0 ? objetivo : 120;
    final bloque = ref.watch(ajustesPomodoroProvider.select((a) => a.concentracion)).clamp(5, 120);
    final trozos = (meta / bloque).ceil().clamp(1, 8);
    final porTrozo = meta / trozos;
    return PanelG(
      etiqueta: 'Hoy, $minutos de $meta minutos',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Hoy, $minutos de $meta min', style: context.textos.titleMedium!.copyWith(fontWeight: FontWeight.w800, fontSize: 17))),
              EtiquetaG(sesiones.isEmpty ? 'Aún nada' : cuantos(sesiones.length, 'sesión', 'sesiones')),
            ],
          ),
          const SizedBox(height: 12),
          BarraPartes(partes: [for (var i = 0; i < trozos; i++) ((minutos - i * porTrozo) / porTrozo).clamp(0.0, 1.0)]),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- rueda de la vida

class _PanelRueda extends ConsumerWidget {
  const _PanelRueda();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(ruedaProvider);
    final hay = r.notas.values.any((v) => v != null);
    return PanelG(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      etiqueta: hay ? 'Rueda de la vida. Lo más flojo: ${r.floja}' : 'Rueda de la vida, sin rellenar',
      alTocar: () => editarRueda(context, ref),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const EtiquetaG('Rueda de la vida'),
          const SizedBox(height: 10),
          Center(child: RadarG(notas: [for (final a in RuedaVida.areas) r.notas[a]], tamano: 84)),
          const SizedBox(height: 10),
          Center(
            child: Text(
              hay ? 'Flojo: ${r.floja!.toLowerCase()}' : 'Rellénala',
              style: context.textos.labelMedium!.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// La rueda de este mes: cada área de 1 a 10.
Future<void> editarRueda(BuildContext context, WidgetRef ref) {
  ref.sonar(SonidoUi.abrir);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => const _EditorRueda(),
  );
}

class _EditorRueda extends ConsumerStatefulWidget {
  const _EditorRueda();

  @override
  ConsumerState<_EditorRueda> createState() => _EditorRuedaState();
}

class _EditorRuedaState extends ConsumerState<_EditorRueda> {
  late final Map<String, int> _notas = {
    for (final a in RuedaVida.areas) a: ref.read(ruedaProvider).notas[a] ?? 5,
  };

  Future<void> _guardar() async {
    final hoy = ref.read(hoyProvider);
    final clave = claveMes(hoy);
    final ya = ref.read(planesProvider).where((p) => p.tipo == TipoPlan.rueda && p.clave == clave).firstOrNull;
    final nav = Navigator.of(context);
    await ref.read(repositorioProvider).guardarPlan(
      ya?.copyWith(datos: _notas) ?? Plan(id: nuevoId(), tipo: TipoPlan.rueda, clave: clave, datos: _notas, creado: ref.read(ahoraProvider)),
    );
    ref.sonar(SonidoUi.marcar);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final floja = RuedaVida.masFloja(_notas);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tu rueda', style: tituloG(context, 30)),
                      EtiquetaG('Lo más flojo ahora: ${floja?.toLowerCase() ?? '—'}'),
                    ],
                  ),
                ),
                RadarG(notas: [for (final a in RuedaVida.areas) _notas[a]], tamano: 72),
              ],
            ),
            const SizedBox(height: 12),
            for (final a in RuedaVida.areas)
              Row(
                children: [
                  SizedBox(width: 92, child: Text(a, style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w600))),
                  Expanded(
                    child: Slider(
                      value: _notas[a]!.toDouble(),
                      min: 1,
                      max: 10,
                      divisions: 9,
                      label: '${_notas[a]}',
                      onChanged: (v) {
                        if (v.round() != _notas[a]) ref.sonar(SonidoUi.toque);
                        setState(() => _notas[a] = v.round());
                      },
                    ),
                  ),
                  SizedBox(width: 24, child: Text('${_notas[a]}', textAlign: TextAlign.end, style: tituloG(context, 16))),
                ],
              ),
            const SizedBox(height: 14),
            PildoraG(texto: 'Guardar este mes', icono: Symbols.check_rounded, sonido: null, alTocar: _guardar),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- metas de la semana

class _PanelMetas extends ConsumerWidget {
  const _PanelMetas();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metas = ref.watch(metasSemanaProvider);
    final hechas = metas.where((m) => m.hecho).length;
    return PanelG(
      etiqueta: 'Metas de la semana: $hechas de ${metas.length}',
      alTocar: () => verMetas(context, ref),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Metas de la semana', style: context.textos.titleMedium!.copyWith(fontWeight: FontWeight.w800, fontSize: 17))),
              EtiquetaG(metas.isEmpty ? 'Ponte alguna' : '$hechas de ${metas.length}'),
            ],
          ),
          if (metas.isNotEmpty) ...[
            const SizedBox(height: 12),
            BarraPartes(partes: [for (final m in metas) m.hecho ? 1.0 : MetasSemana.progreso([m])]),
          ],
        ],
      ),
    );
  }
}

/// Las metas de esta semana, para marcarlas, añadir o traer las de la pasada.
Future<void> verMetas(BuildContext context, WidgetRef ref) {
  ref.sonar(SonidoUi.abrir);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.colores.superficie,
    builder: (hoja) => Consumer(
      builder: (hoja, ref, _) {
        final metas = ref.watch(metasSemanaProvider);
        final pasar = MetasSemana.paraPasar(ref.watch(planesProvider), ref.watch(hoyProvider));
        final repo = ref.read(repositorioProvider);
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Metas de la semana', style: tituloG(hoja, 30)),
                const EtiquetaG('Sin rachas ni culpa: lo que no llegue, se puede pasar a la siguiente.', maxLineas: 2),
                const SizedBox(height: 12),
                for (final m in metas)
                  Row(
                    children: [
                      CasillaG(hecho: m.hecho, etiqueta: m.texto, alCambiar: (h) => unawaited(ref.read(accionesPlanProvider).marcar(m, h))),
                      const SizedBox(width: 6),
                      Expanded(child: TextoTachable(m.texto, hecho: m.hecho)),
                      if ((m.valor ?? 0) > 0 && !m.hecho) EtiquetaG('${(m.datos['llevas'] as num?)?.toInt() ?? 0}/${m.valor}'),
                    ],
                  ),
                if (pasar.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  for (final p in pasar)
                    Row(
                      children: [
                        Expanded(child: EtiquetaG('De la semana pasada: ${p.texto}', maxLineas: 2)),
                        TextButton(
                          onPressed: () async {
                            await repo.guardarPlan(MetasSemana.pasar(p, ref.read(hoyProvider), nuevoId(), ref.read(ahoraProvider)));
                            ref.sonar(SonidoUi.marcar);
                          },
                          child: const Text('Pasar'),
                        ),
                      ],
                    ),
                ],
                const SizedBox(height: 12),
                PildoraG(
                  texto: 'Añadir una meta',
                  icono: Symbols.add_rounded,
                  principal: false,
                  alto: 52,
                  alTocar: () async {
                    final t = await pedirTexto(hoja, titulo: 'Una meta para esta semana', boton: 'Añadir');
                    if (t == null) return;
                    final hoy = ref.read(hoyProvider);
                    await repo.guardarPlan(Plan(
                      id: nuevoId(),
                      tipo: TipoPlan.semana,
                      clave: claveSemana(hoy),
                      texto: t,
                      orden: metas.length,
                      creado: ref.read(ahoraProvider),
                    ));
                    ref.sonar(SonidoUi.marcar);
                  },
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

// ---------------------------------------------------------------- carta del domingo

/// Lo que pasó en la semana (para la carta del domingo).
final datosSemanaProvider = Provider<DatosSemana>((ref) {
  final ahora = ref.watch(ahoraProvider);
  final lunes = Carta.semanaQueResume(ahora);
  final domingo = DateTime(lunes.year, lunes.month, lunes.day + 6);
  final lunesAntes = DateTime(lunes.year, lunes.month, lunes.day - 7);
  final sesiones = ref.watch(todasSesionesProvider);
  var minutos = 0;
  var antes = 0;
  final porDia = <DateTime, int>{};
  for (final s in sesiones) {
    final d = soloFecha(s.inicio);
    if (!d.isBefore(lunes) && !d.isAfter(domingo)) {
      minutos += s.minutos;
      porDia[d] = (porDia[d] ?? 0) + s.minutos;
    } else if (!d.isBefore(lunesAntes) && d.isBefore(lunes)) {
      antes += s.minutos;
    }
  }
  final tareas = ref.watch(tareasProvider);
  final horario = ref.watch(horarioProvider);
  final siguienteLunes = DateTime(lunes.year, lunes.month, lunes.day + 7);
  final examenes = [
    for (final t in tareas)
      if (!t.hecha && t.tipo == TipoTarea.examen && t.fecha != null && !t.fecha!.isBefore(siguienteLunes) && diasEntre(siguienteLunes, t.fecha!) < 7)
        (t.asignaturaId == null ? t.titulo : 'examen de ${horario.asignatura(t.asignaturaId!).nombre}', t.fecha!),
  ]..sort((a, b) => a.$2.compareTo(b.$2));
  var tocaban = 0;
  var cumplidos = 0;
  for (final h in ref.watch(habitosVisiblesProvider)) {
    for (var d = lunes; !d.isAfter(domingo) && !d.isAfter(ahora); d = DateTime(d.year, d.month, d.day + 1)) {
      if (!h.tocaEl(d)) continue;
      tocaban++;
      if (h.hechoEl(d)) cumplidos++;
    }
  }
  final planes = ref.watch(planesProvider);
  return DatosSemana(
    lunes: lunes,
    minutosEstudio: minutos,
    minutosSemanaAnterior: antes,
    minutosPorDia: porDia,
    tareasPendientes: tareas.where((t) => !t.hecha && t.fecha != null && t.tipo != TipoTarea.examen && diasEntre(siguienteLunes, t.fecha!) >= 0 && diasEntre(siguienteLunes, t.fecha!) < 7).length,
    examenesProximos: examenes,
    top3: Top3.cumplidos(planes, lunes, domingo),
    metas: MetasSemana.de(planes, lunes),
    habitosCumplidos: cumplidos,
    habitosTocaban: tocaban,
    cartaAnterior: planes.where((p) => p.tipo == TipoPlan.carta && p.clave == claveSemana(lunes)).firstOrNull?.texto,
  );
});

class _PanelCarta extends ConsumerWidget {
  const _PanelCarta();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final carta = ref.watch(cartaDeEstaSemanaProvider);
    final toca = Carta.tocaEnsenar(ref.watch(ahoraProvider));
    return PanelG(
      etiqueta: 'Tu carta del domingo',
      alTocar: () => verCarta(context, ref),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(shape: BoxShape.circle, color: c.superficie2),
            child: Icon(Symbols.mail_rounded, size: 22, color: toca ? c.acento : c.texto),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Tu carta del domingo', style: context.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700, fontSize: 16)),
                EtiquetaG(
                  toca ? 'Tu semana, contada, y lo que te dejaste escrito' : (carta != null ? 'Te la escribiste para esta semana' : 'Escríbele a tu yo del domingo'),
                  maxLineas: 2,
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

/// La carta: tu semana contada (honesta y sin «deberías»), lo que te escribiste y la de la semana que viene.
Future<void> verCarta(BuildContext context, WidgetRef ref) {
  ref.sonar(SonidoUi.abrir);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.colores.superficie,
    builder: (hoja) => Consumer(
      builder: (hoja, ref, _) {
        final c = hoja.colores;
        final carta = Carta.escribir(ref.watch(datosSemanaProvider));
        final deEsta = ref.watch(cartaDeEstaSemanaProvider);
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: escalonar([
                Text(carta.titulo, style: tituloG(hoja, 28)),
                const SizedBox(height: 12),
                for (final l in carta.lineas)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(l, style: hoja.textos.bodyLarge!.copyWith(height: 1.4)),
                  ),
                if (deEsta != null) ...[
                  const SizedBox(height: 8),
                  PanelG(
                    color: c.superficie2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const EtiquetaG('Lo que te escribiste'),
                        const SizedBox(height: 6),
                        Text('«${deEsta.texto}»', style: hoja.textos.titleMedium!.copyWith(height: 1.35, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                EtiquetaG(carta.pregunta, maxLineas: 2),
                const SizedBox(height: 10),
                PildoraG(
                  texto: 'Escribir la del domingo que viene',
                  icono: Symbols.edit_rounded,
                  principal: false,
                  alto: 52,
                  alTocar: () async {
                    final t = await pedirTexto(hoja, titulo: 'Para tu yo del domingo que viene', boton: 'Guardar');
                    if (t == null) return;
                    await ref.read(accionesPlanProvider).escribirCarta(t);
                    ref.sonar(SonidoUi.marcar);
                  },
                ),
              ]),
            ),
          ),
        );
      },
    ),
  );
}
