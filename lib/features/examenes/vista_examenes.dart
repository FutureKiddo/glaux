import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import '../pomodoro/pomodoro_page.dart';
import 'cuenta_atras.dart';
import 'editor_tarea.dart';
import '../yo/modelos.dart' show Animo;
import 'tarjetas_examen.dart';
import 'dia_examen.dart';
import 'examenes_provider.dart';
import 'modelos.dart';
import 'vista_tareas.dart';

const _letras = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

bool _esExamenOEntrega(Tarea t) => t.tipo == TipoTarea.examen || t.tipo == TipoTarea.entrega;

/// Semana → Exámenes: el calendario del mes con los exámenes y entregas,
/// la cuenta atrás especial (EBAU) y lo que viene, con los días que faltan.
class VistaExamenes extends ConsumerStatefulWidget {
  const VistaExamenes({super.key});

  @override
  ConsumerState<VistaExamenes> createState() => _VistaExamenesState();
}

class _VistaExamenesState extends ConsumerState<VistaExamenes> {
  /// Día 1 del mes que se ve en el calendario (null = el mes actual).
  DateTime? _mes;

  /// Día tocado en el calendario (null = ninguno: se ve "lo que viene").
  DateTime? _dia;

  @override
  Widget build(BuildContext context) {
    final tareas = ref.watch(tareasProvider);
    final horario = ref.watch(horarioProvider);
    final cuenta = ref.watch(cuentaAtrasProvider);
    final hoy = soloFecha(ref.watch(ahoraProvider));
    final mes = _mes ?? DateTime(hoy.year, hoy.month);
    final c = context.colores;

    final porDia = <DateTime, List<Tarea>>{};
    for (final t in tareas) {
      if (t.fecha != null) porDia.putIfAbsent(soloFecha(t.fecha!), () => []).add(t);
    }
    final proximos = tareas
        .where((t) => _esExamenOEntrega(t) && !t.hecha && t.fecha != null && diasEntre(hoy, t.fecha!) >= 0)
        .toList()
      ..sort((a, b) => a.fecha!.compareTo(b.fecha!));
    final examenes = proximos.where((t) => t.tipo == TipoTarea.examen).toList();
    final entregas = proximos.where((t) => t.tipo == TipoTarea.entrega).toList();
    final dia = _dia;
    final delDia = dia == null ? const <Tarea>[] : (porDia[dia] ?? const <Tarea>[]);

    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 110),
          children: [
            _CuentaAtras(cuenta: cuenta, hoy: hoy),
            const SizedBox(height: 12),
            const _InterruptorModoExamenes(),
            const SizedBox(height: 12),
            _Calendario(
              mes: mes,
              hoy: hoy,
              elegido: dia,
              porDia: porDia,
              horario: horario,
              alCambiarMes: (m) => setState(() {
                _mes = m;
                _dia = null;
              }),
              alElegir: (d) => setState(() => _dia = d == _dia ? null : d),
            ),
            const SizedBox(height: 20),
            if (dia != null) ...[
              TituloSeccion(capitalizar(fechaLarga(dia)), extra: capitalizar(cuandoEs(diasEntre(hoy, dia)))),
              if (delDia.isEmpty)
                Tarjeta(
                  radio: Radios.tarjetaPequena,
                  padding: const EdgeInsets.fromLTRB(20, 16, 12, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          horario.esDiaSinClase(dia) ? 'Día sin clase. ¡A descansar!' : 'Nada apuntado este día.',
                          style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                        ),
                      ),
                      if (diasEntre(hoy, dia) >= 0)
                        TextButton.icon(
                          onPressed: () => mostrarEditorTarea(context, tipoInicial: TipoTarea.examen, fechaInicial: dia),
                          icon: const Icon(Symbols.add_rounded),
                          label: const Text('Añadir'),
                        ),
                    ],
                  ),
                )
              else
                Tarjeta(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    children: [for (final t in delDia) FilaTarea(tarea: t, horario: horario, hoy: hoy)],
                  ),
                ),
            ] else if (proximos.isEmpty)
              Tarjeta(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Symbols.celebration_rounded, size: 32, color: c.acentoTexto),
                    const SizedBox(height: 10),
                    Text('Ningún examen a la vista', style: context.textos.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      'Cuando apuntes uno (o lo pegues del grupo de clase) saldrá aquí '
                      'con los días que faltan, y marcado en el calendario.',
                      style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                    ),
                  ],
                ),
              )
            else ...[
              if (examenes.isNotEmpty) ...[
                TituloSeccion('Próximos exámenes', extra: '${examenes.length}'),
                for (final t in examenes) ...[
                  FilaCuentaAtras(tarea: t, horario: horario, hoy: hoy),
                  const SizedBox(height: 8),
                ],
                const SizedBox(height: 12),
              ],
              if (entregas.isNotEmpty) ...[
                TituloSeccion('Entregas', extra: '${entregas.length}'),
                for (final t in entregas) ...[
                  FilaCuentaAtras(tarea: t, horario: horario, hoy: hoy),
                  const SizedBox(height: 8),
                ],
              ],
            ],
            if (dia == null) ...[
              const SizedBox(height: 12),
              _ExamenesHechos(tareas: tareas, horario: horario, hoy: hoy),
              const SizedBox(height: 12),
              Tarjeta(
                radio: Radios.tarjetaPequena,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                onTap: () => editarListaLlevar(context, ref),
                child: Row(
                  children: [
                    Icon(Symbols.backpack_rounded, color: c.acentoTexto),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Qué llevar a los exámenes', style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                          Text(
                            ref.watch(llevarExamenesProvider).lista.join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                          ),
                        ],
                      ),
                    ),
                    Icon(Symbols.edit_rounded, color: c.textoSecundario, size: 20),
                  ],
                ),
              ),
            ],
          ],
        ),
        Positioned(
          right: 20,
          bottom: 16,
          child: FloatingActionButton(
            heroTag: null,
            tooltip: 'Nuevo examen',
            onPressed: () => mostrarEditorTarea(
              context,
              tipoInicial: TipoTarea.examen,
              fechaInicial: dia != null && diasEntre(hoy, dia) >= 0 ? dia : null,
            ),
            backgroundColor: c.acento,
            foregroundColor: c.sobreAcento,
            child: const Icon(Symbols.add_rounded),
          ),
        ),
      ],
    );
  }
}

/// La cuenta atrás especial (EBAU...) en grande, o la invitación a crearla.
class _CuentaAtras extends ConsumerWidget {
  const _CuentaAtras({required this.cuenta, required this.hoy});

  final CuentaAtras? cuenta;
  final DateTime hoy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final cuenta = this.cuenta;
    final dias = cuenta == null ? null : diasEntre(hoy, cuenta.fecha);

    if (cuenta == null || dias! < 0) {
      return Tarjeta(
        radio: Radios.tarjetaPequena,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        onTap: () => mostrarEditorCuentaAtras(context, ref),
        child: Row(
          children: [
            Icon(Symbols.flag_rounded, color: c.acentoTexto),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                'Añade una cuenta atrás (la EBAU, el fin de curso…)',
                style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            Icon(Symbols.add_rounded, color: c.textoSecundario),
          ],
        ),
      );
    }

    final par = c.tarjetaExamenes;
    return Tarjeta(
      color: par.fondo,
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      onTap: () => mostrarEditorCuentaAtras(context, ref),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EtiquetaTarjeta(icono: Symbols.flag_rounded, texto: cuenta.nombre, color: par.texto),
                const SizedBox(height: 6),
                Text(
                  capitalizar(DateFormat("EEEE d 'de' MMMM 'de' y", kLocale).format(cuenta.fecha)),
                  style: context.textos.bodySmall!.copyWith(color: par.texto),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                switch (dias) {
                  0 => '¡Hoy!',
                  1 => 'Mañana',
                  _ => '$dias',
                },
                style: context.textos.displaySmall!.copyWith(color: par.texto, height: 1),
              ),
              if (dias > 1) Text('días', style: context.textos.labelLarge!.copyWith(color: par.texto)),
            ],
          ),
        ],
      ),
    );
  }
}

/// Calendario de un mes con puntos en los días de examen o entrega.
class _Calendario extends StatelessWidget {
  const _Calendario({
    required this.mes,
    required this.hoy,
    required this.elegido,
    required this.porDia,
    required this.horario,
    required this.alCambiarMes,
    required this.alElegir,
  });

  final DateTime mes;
  final DateTime hoy;
  final DateTime? elegido;
  final Map<DateTime, List<Tarea>> porDia;
  final Horario horario;
  final ValueChanged<DateTime> alCambiarMes;
  final ValueChanged<DateTime> alElegir;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final hueco = DateTime(mes.year, mes.month).weekday - 1; // días del mes anterior en la 1.ª fila
    final diasMes = DateTime(mes.year, mes.month + 1, 0).day;
    final filas = ((hueco + diasMes) / 7).ceil();
    final esteMes = mes.year == hoy.year && mes.month == hoy.month;

    return Tarjeta(
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 14),
      child: Column(
        children: [
          Row(
            children: [
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  capitalizar(DateFormat("MMMM 'de' y", kLocale).format(mes)),
                  style: context.textos.titleMedium,
                ),
              ),
              if (!esteMes)
                TextButton(
                  onPressed: () => alCambiarMes(DateTime(hoy.year, hoy.month)),
                  child: const Text('Hoy'),
                ),
              IconButton(
                tooltip: 'Mes anterior',
                onPressed: () => alCambiarMes(DateTime(mes.year, mes.month - 1)),
                icon: const Icon(Symbols.chevron_left_rounded),
              ),
              IconButton(
                tooltip: 'Mes siguiente',
                onPressed: () => alCambiarMes(DateTime(mes.year, mes.month + 1)),
                icon: const Icon(Symbols.chevron_right_rounded),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              for (final l in _letras)
                Expanded(
                  child: Center(
                    child: Text(l, style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          for (var f = 0; f < filas; f++)
            Row(
              children: [
                for (var col = 0; col < 7; col++)
                  Expanded(
                    child: switch (f * 7 + col - hueco + 1) {
                      final n when n < 1 || n > diasMes => const SizedBox(height: 50),
                      final n => _DiaCalendario(
                          dia: DateTime(mes.year, mes.month, n),
                          hoy: hoy,
                          elegido: elegido,
                          cosas: porDia[DateTime(mes.year, mes.month, n)] ?? const [],
                          horario: horario,
                          alTocar: alElegir,
                        ),
                    },
                  ),
              ],
            ),
          const SizedBox(height: 8),
          // Leyenda
          Wrap(
            spacing: 14,
            runSpacing: 4,
            alignment: WrapAlignment.center,
            children: [
              _Leyenda(punto: _Punto(color: c.acentoTexto), texto: 'Examen'),
              _Leyenda(punto: _Punto(color: c.acentoTexto, hueco: true), texto: 'Entrega'),
              _Leyenda(punto: _Punto(color: c.textoSecundario.withValues(alpha: 0.5), cuadrado: true), texto: 'Otras tareas'),
            ],
          ),
        ],
      ),
    );
  }
}

class _DiaCalendario extends StatelessWidget {
  const _DiaCalendario({
    required this.dia,
    required this.hoy,
    required this.elegido,
    required this.cosas,
    required this.horario,
    required this.alTocar,
  });

  final DateTime dia;
  final DateTime hoy;
  final DateTime? elegido;
  final List<Tarea> cosas;
  final Horario horario;
  final ValueChanged<DateTime> alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final esHoy = dia == hoy;
    final esElegido = dia == elegido;
    final pasado = dia.isBefore(hoy);
    final libre = dia.weekday >= 6 || horario.esDiaSinClase(dia);
    final importantes = cosas.where(_esExamenOEntrega).toList();
    final otras = cosas.length - importantes.length;
    final colorNumero = esElegido
        ? c.sobreAcento
        : (pasado || libre)
            ? c.textoSecundario
            : c.texto;

    final etiqueta = [
      capitalizar(fechaLarga(dia)),
      for (final t in importantes) '${t.tipo.nombre}: ${t.titulo}',
      if (otras > 0) otras == 1 ? '1 tarea más' : '$otras tareas más',
    ].join('. ');

    return Semantics(
      label: etiqueta,
      button: true,
      selected: esElegido,
      excludeSemantics: true,
      child: InkResponse(
        onTap: () => alTocar(dia),
        radius: 24,
        child: SizedBox(
          height: 50,
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 34,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: esElegido ? c.acento : Colors.transparent,
                  border: esHoy && !esElegido ? Border.all(color: c.acentoTexto, width: 2) : null,
                ),
                child: Text(
                  '${dia.day}',
                  style: context.textos.bodyMedium!.copyWith(
                    color: colorNumero,
                    fontWeight: esHoy || esElegido || importantes.isNotEmpty ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final t in importantes.take(3))
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 1.5),
                      child: _Punto(
                        color: switch (horario.asignaturas.where((a) => a.id == t.asignaturaId).firstOrNull) {
                          null => c.acentoTexto,
                          final a => c.asignatura(a.colorId).marca,
                        },
                        hueco: t.tipo == TipoTarea.entrega,
                        apagado: t.hecha,
                      ),
                    ),
                  if (importantes.isEmpty && otras > 0)
                    _Punto(color: c.textoSecundario.withValues(alpha: 0.5), cuadrado: true),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Puntito del calendario: relleno (examen), con hueco (entrega) o cuadrado (otras).
class _Punto extends StatelessWidget {
  const _Punto({required this.color, this.hueco = false, this.cuadrado = false, this.apagado = false});

  final Color color;
  final bool hueco;
  final bool cuadrado;
  final bool apagado;

  @override
  Widget build(BuildContext context) {
    final cc = apagado ? color.withValues(alpha: 0.35) : color;
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        color: hueco ? Colors.transparent : cc,
        shape: cuadrado ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: cuadrado ? BorderRadius.circular(1.5) : null,
        border: hueco ? Border.all(color: cc, width: 1.6) : null,
      ),
    );
  }
}

class _Leyenda extends StatelessWidget {
  const _Leyenda({required this.punto, required this.texto});

  final Widget punto;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        punto,
        const SizedBox(width: 6),
        Text(texto, style: context.textos.labelSmall!.copyWith(color: context.colores.textoSecundario)),
      ],
    );
  }
}

/// Un examen o entrega con los días que faltan en grande, del color de su asignatura.
class FilaCuentaAtras extends StatelessWidget {
  const FilaCuentaAtras({super.key, required this.tarea, required this.horario, required this.hoy});

  final Tarea tarea;
  final Horario horario;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final t = tarea;
    final asignatura = horario.asignaturas.where((a) => a.id == t.asignaturaId).firstOrNull;
    final color = asignatura == null
        ? ColoresAsignatura(fondo: c.superficie2, texto: c.texto, marca: c.acentoTexto)
        : c.asignatura(asignatura.colorId);
    final dias = diasEntre(hoy, t.fecha!);
    final grande = context.textos.headlineSmall!.copyWith(color: color.texto, height: 1);

    return Tarjeta(
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(12, 12, 8, 12),
      onTap: () => mostrarEditorTarea(context, tarea: t),
      child: Row(
        children: [
          Container(
            width: 62,
            height: 62,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: color.fondo, borderRadius: BorderRadius.circular(18)),
            child: switch (dias) {
              0 => Text('Hoy', style: context.textos.titleMedium!.copyWith(color: color.texto)),
              1 => Text('Mañana', style: context.textos.labelLarge!.copyWith(color: color.texto)),
              _ => Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('$dias', style: grande),
                    Text('días', style: context.textos.labelSmall!.copyWith(color: color.texto)),
                  ],
                ),
            },
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 2),
                if (asignatura != null)
                  Text(
                    asignatura.nombre,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textos.bodySmall!.copyWith(color: c.textoSecundario, fontWeight: FontWeight.w700),
                  ),
                // "Mié 21 oct · La Restauración"
                Text(
                  [
                    capitalizar(DateFormat('EEE d MMM', kLocale).format(t.fecha!).replaceAll('.', '')),
                    ?t.detalle,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                ),
              ],
            ),
          ),
          if (t.tipo.conPomodoro)
            IconButton(
              tooltip: 'Estudiar con Pomodoro',
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => PomodoroPage(asignatura: asignatura, tarea: t)),
              ),
              icon: Icon(Symbols.play_circle_rounded, fill: 1, color: c.acentoTexto, size: 30),
            ),
        ],
      ),
    );
  }
}

/// "Modo exámenes" con su interruptor.
class _InterruptorModoExamenes extends ConsumerWidget {
  const _InterruptorModoExamenes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activo = ref.watch(modoExamenesProvider);
    final notificador = ref.read(modoExamenesHastaProvider.notifier);
    return Tarjeta(
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: SwitchListTile(
        value: activo,
        onChanged: (v) => v ? notificador.activar() : notificador.desactivar(),
        secondary: Icon(Symbols.school_rounded, color: activo ? context.colores.acentoTexto : null),
        title: const Text('Modo exámenes'),
        subtitle: const Text('Hoy solo enseña lo que toca estudiar'),
      ),
    );
  }
}

/// Exámenes ya hechos: qué tal salieron, la nota que esperabas y la real.
class _ExamenesHechos extends StatelessWidget {
  const _ExamenesHechos({required this.tareas, required this.horario, required this.hoy});

  final List<Tarea> tareas;
  final Horario horario;
  final DateTime hoy;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final hechos = tareas
        .where((t) =>
            t.tipo == TipoTarea.examen &&
            t.fecha != null &&
            diasEntre(t.fecha!, hoy) >= 0 &&
            diasEntre(t.fecha!, hoy) <= 90 &&
            (t.fecha!.isBefore(hoy) || t.hecha || t.sensacion != null))
        .toList()
      ..sort((a, b) => b.fecha!.compareTo(a.fecha!));
    if (hechos.isEmpty) return const SizedBox.shrink();
    final p = Predicciones.de(hechos);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloSeccion('Exámenes hechos', extra: '${hechos.length}'),
        if (p != null) ...[
          Tarjeta(
            color: c.tarjetaMedia.fondo,
            radio: Radios.tarjetaPequena,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Text(
              'Te equivocas ${numero(p.desvioMedio, decimales: 1)} puntos de media al calcular tu nota, ${switch (p.diferenciaMedia) {
                >= 0.3 => 'sueles sacar más de lo que crees: ¡confía más en ti!',
                <= -0.3 => 'sueles sacar algo menos de lo que esperas.',
                _ => 'lo calculas muy bien.',
              }}',
              style: context.textos.bodyMedium!.copyWith(color: c.tarjetaMedia.texto, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 8),
        ],
        Tarjeta(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (final t in hechos.take(12))
                InkWell(
                  onTap: () => mostrarResultadoExamen(context, t),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
                    child: Row(
                      children: [
                        Icon(
                          Animo.desde(t.sensacion)?.icono ?? Symbols.help_rounded,
                          color: t.sensacion == null ? c.textoSecundario : c.acentoTexto,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(t.titulo, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                              Text(
                                [
                                  ?horario.asignaturas.where((a) => a.id == t.asignaturaId).firstOrNull?.nombre,
                                  capitalizar(fechaRelativa(t.fecha!, hoy)),
                                  if (t.notaEsperada != null) 'esperabas un ${numero(t.notaEsperada!)}',
                                ].join(' · '),
                                style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                              ),
                            ],
                          ),
                        ),
                        if (t.notaReal != null)
                          Text(numero(t.notaReal!), style: context.textos.titleLarge)
                        else
                          Text('Poner nota', style: context.textos.labelLarge!.copyWith(color: c.acentoTexto)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

