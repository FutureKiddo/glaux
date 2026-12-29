// La semana en el ordenador: el horario entero en una cuadrícula con las fechas de esa semana (y
// sus exámenes y entregas marcados), y al lado lo de esta semana y las tareas sin fecha, que se
// arrastran a un día. Arriba, Horario · Tareas · Exámenes y las flechas para cambiar de semana.
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../comunes/glaux.dart';
import '../core/formato.dart';
import '../core/plataforma.dart';
import '../core/reloj.dart';
import '../datos/repositorio.dart';
import '../features/examenes/cuenta_atras.dart';
import '../features/examenes/editor_tarea.dart';
import '../features/examenes/examenes_provider.dart';
import '../features/examenes/modelos.dart';
import '../features/examenes/resumen_semana.dart';
import '../features/examenes/vista_examenes.dart';
import '../features/examenes/vista_tareas.dart';
import '../features/horario/asignaturas_page.dart';
import '../features/horario/compartir_horario.dart';
import '../features/horario/dias_sin_clase_page.dart';
import '../features/horario/horario_provider.dart';
import '../features/horario/jornada.dart';
import '../features/horario/jornada_page.dart';
import '../features/horario/semana_page.dart';
import '../features/horario/vista_horario.dart' show editarClase;
import '../theme/colores_comfy.dart';
import '../theme/marmol.dart';
import 'menu_tarea.dart';
import 'pc.dart';

DateTime _lunesDe(DateTime d) => DateTime(d.year, d.month, d.day - (d.weekday - 1));

class SemanaPc extends ConsumerStatefulWidget {
  const SemanaPc({super.key});

  @override
  ConsumerState<SemanaPc> createState() => _SemanaPcState();
}

class _SemanaPcState extends ConsumerState<SemanaPc> {
  /// El lunes de la semana que se ve.
  late DateTime _lunes = _lunesDe(ref.read(ahoraProvider));
  final _foco = FocusNode(debugLabel: 'semana');

  @override
  void dispose() {
    _foco.dispose();
    super.dispose();
  }

  void _mover(int semanas) => setState(() => _lunes = DateTime(_lunes.year, _lunes.month, _lunes.day + 7 * semanas));

  void _abrir(Widget pagina) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => pagina));

  @override
  Widget build(BuildContext context) {
    final vista = ref.watch(vistaSemanaProvider);
    final hoy = soloFecha(ref.watch(ahoraProvider));
    final dias = (ref.watch(horarioProvider).jornada.diasLectivos.toList()..sort());
    final ultimo = DateTime(_lunes.year, _lunes.month, _lunes.day + ((dias.lastOrNull ?? 5) - 1));
    final rango = _lunes.month == ultimo.month
        ? '${_lunes.day} – ${ultimo.day} de ${mesLargo(ultimo)}'
        : '${_lunes.day} de ${mesLargo(_lunes)} – ${ultimo.day} de ${mesLargo(ultimo)}';
    final estaSemana = _lunes == _lunesDe(hoy);

    final cabecera = CabeceraPc(
      titulo: 'Semana',
      acciones: [
        _Pestanas(
          elegida: vista,
          alElegir: (v) => ref.read(vistaSemanaProvider.notifier).ir(v),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BotonRedondoG(icono: Symbols.chevron_left_rounded, pista: 'La semana anterior (←)', alTocar: () => _mover(-1)),
            const SizedBox(width: 8),
            Tooltip(
              message: estaSemana ? '' : 'Volver a esta semana',
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: estaSemana ? null : () => setState(() => _lunes = _lunesDe(hoy)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                  child: Text(rango, style: context.textos.titleMedium!.copyWith(fontWeight: FontWeight.w800)),
                ),
              ),
            ),
            const SizedBox(width: 8),
            BotonRedondoG(icono: Symbols.chevron_right_rounded, pista: 'La semana siguiente (→)', alTocar: () => _mover(1)),
          ],
        ),
        _MenuSemana(abrir: _abrir),
      ],
    );

    final principal = switch (vista) {
      VistaSemana.tareas => const PanelG(padding: EdgeInsets.fromLTRB(4, 12, 4, 4), child: VistaTareas()),
      VistaSemana.examenes => const PanelG(padding: EdgeInsets.fromLTRB(4, 12, 4, 4), child: VistaExamenes()),
      _ => _Rejilla(lunes: _lunes, dias: dias),
    };

    return Focus(
      focusNode: _foco,
      // ← y → cambian de semana (después de hacer clic en la semana).
      onKeyEvent: (_, e) {
        if (e is! KeyDownEvent) return KeyEventResult.ignored;
        if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
          _mover(-1);
          return KeyEventResult.handled;
        }
        if (e.logicalKey == LogicalKeyboardKey.arrowRight) {
          _mover(1);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: Listener(
        onPointerDown: (_) {
          if (!_foco.hasFocus && FocusManager.instance.primaryFocus?.context?.widget is! EditableText) _foco.requestFocus();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(28, 18, 28, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cabecera,
              const SizedBox(height: 18),
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: principal),
                    const SizedBox(width: 16),
                    SizedBox(width: 320, child: _Lateral(lunes: _lunes, dias: dias)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// «octubre».
String mesLargo(DateTime d) => fechaLarga(d).split(' de ').last;

/// Horario · Tareas · Exámenes, en píldoras.
class _Pestanas extends StatelessWidget {
  const _Pestanas({required this.elegida, required this.alElegir});

  final VistaSemana elegida;
  final ValueChanged<VistaSemana> alElegir;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(4),
    decoration: const ShapeDecoration(shape: StadiumBorder(), color: Marmol.panel),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final (v, texto) in const [
          (VistaSemana.horario, 'Horario'),
          (VistaSemana.tareas, 'Tareas'),
          (VistaSemana.examenes, 'Exámenes'),
        ])
          Material(
            color: v == elegida ? Marmol.olivo : Colors.transparent,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => alElegir(v),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                child: Text(
                  texto,
                  style: context.textos.labelLarge!.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: v == elegida ? Marmol.sobreOlivo : Marmol.texto,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// El menú ⋯ de Semana (lo mismo que en el móvil, sin lo de la cámara).
class _MenuSemana extends ConsumerWidget {
  const _MenuSemana({required this.abrir});

  final void Function(Widget pagina) abrir;

  @override
  Widget build(BuildContext context, WidgetRef ref) => PopupMenuButton<String>(
    tooltip: 'Más opciones',
    color: Marmol.panel2,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    icon: const Icon(Symbols.more_horiz_rounded),
    onSelected: (o) => switch (o) {
      'asignaturas' => abrir(const AsignaturasPage()),
      'jornada' => abrir(const JornadaPage()),
      'dias' => abrir(const DiasSinClasePage()),
      'cuenta' => mostrarEditorCuentaAtras(context, ref),
      'resumen' => abrir(const ResumenSemanaPage()),
      'imagen' => abrir(const ImagenHorarioPage()),
      'qr' => abrir(const QrHorarioPage()),
      _ => null,
    },
    itemBuilder: (_) => const [
      PopupMenuItem(value: 'asignaturas', child: Text('Asignaturas (nombre y color)')),
      PopupMenuItem(value: 'jornada', child: Text('Horas y recreos')),
      PopupMenuItem(value: 'dias', child: Text('Días sin clase')),
      PopupMenuItem(value: 'cuenta', child: Text('Cuenta atrás (EBAU)')),
      PopupMenuItem(value: 'resumen', child: Text('Resumen para el grupo')),
      PopupMenuItem(value: 'imagen', child: Text('Horario como imagen')),
      PopupMenuItem(value: 'qr', child: Text('Pasar mi horario (QR)')),
    ],
  );
}

// ---------------------------------------------------------------- la cuadrícula

class _Rejilla extends ConsumerWidget {
  const _Rejilla({required this.lunes, required this.dias});

  final DateTime lunes;
  final List<int> dias;

  static const _anchoHoras = 56.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final horario = ref.watch(horarioProvider);
    final ahora = ref.watch(ahoraProvider);
    final hoy = soloFecha(ahora);
    final minuto = ahora.hour * 60 + ahora.minute;
    final tareas = ref.watch(tareasProvider);
    final jornada = horario.jornada;
    final franjas = jornada.franjas();
    final clases = franjas.where((f) => !f.esRecreo).length;
    DateTime fecha(int d) => DateTime(lunes.year, lunes.month, lunes.day + d - 1);

    if (horario.asignaturas.isEmpty) {
      return PanelG(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Tu horario va aquí', style: tituloG(context, 26)),
              const SizedBox(height: 8),
              EtiquetaG('Crea tus asignaturas y ponlas en su hora: haz clic en un hueco de la semana.'),
              const SizedBox(height: 16),
              BotonPc(
                texto: 'Crear las asignaturas',
                estilo: EstiloBotonPc.olivo,
                alTocar: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AsignaturasPage())),
              ),
            ],
          ),
        ),
      );
    }

    // Lo que hay que entregar o examinar cada día de esta semana, por asignatura.
    final marcas = <(DateTime, String), TipoTarea>{};
    for (final t in tareas) {
      if (t.hecha || t.fecha == null || t.asignaturaId == null) continue;
      if (t.tipo != TipoTarea.examen && t.tipo != TipoTarea.entrega) continue;
      final clave = (soloFecha(t.fecha!), t.asignaturaId!);
      if (marcas[clave] != TipoTarea.examen) marcas[clave] = t.tipo;
    }

    Widget celda(int d, Franja f, double alto, Set<String> yaMarcadas) {
      final dia = fecha(d);
      final franjaDia = jornada.franjas(d).where((k) => k.clase == f.clase).firstOrNull ?? f;
      final x = horario.clases.where((k) => k.diaSemana == d && k.franja == f.clase).firstOrNull;
      final asignatura = x == null ? null : horario.asignaturas.where((a) => a.id == x.asignaturaId).firstOrNull;
      final sinClase = horario.esDiaSinClase(dia);
      final ahoraMismo = dia == hoy && minuto >= franjaDia.inicio && minuto < franjaDia.fin;
      final colores = asignatura == null ? null : c.asignatura(asignatura.colorId);
      // La marca va en la primera clase de esa asignatura ese día.
      final marca = asignatura == null || yaMarcadas.contains(asignatura.id) ? null : marcas[(dia, asignatura.id)];
      if (marca != null) yaMarcadas.add(asignatura!.id);
      return DragTarget<Tarea>(
        onWillAcceptWithDetails: (_) => !sinClase,
        onAcceptWithDetails: (d) async {
          final t = d.data;
          final repo = ref.read(repositorioProvider);
          // Soltada en una clase y sin asignatura: también se queda con esa asignatura.
          await repo.guardarTarea(t.copyWith(
            fecha: () => dia,
            asignaturaId: t.asignaturaId == null && asignatura != null ? () => asignatura.id : null,
          ));
        },
        builder: (context, encima, _) => Padding(
          padding: const EdgeInsets.all(3),
          child: Material(
            color: sinClase
                ? Marmol.panel2.withValues(alpha: 0.4)
                : encima.isNotEmpty
                ? Marmol.olivoApagado
                : colores?.fondo ?? Marmol.panel2.withValues(alpha: 0.55),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: ahoraMismo || encima.isNotEmpty ? const BorderSide(color: Marmol.olivo, width: 2) : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => editarClase(context, d, franjaDia, x),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(11, 8, 8, 7),
                child: asignatura == null
                    ? Center(child: Icon(Symbols.add_rounded, size: 18, color: c.textoSecundario.withValues(alpha: sinClase ? 0 : 0.5)))
                    : Stack(
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                asignatura.nombre,
                                maxLines: alto > 76 ? 2 : 1,
                                overflow: TextOverflow.ellipsis,
                                style: context.textos.labelLarge!.copyWith(
                                  color: colores!.texto,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                  height: 1.15,
                                ),
                              ),
                              if (x!.aula != null && x.aula!.isNotEmpty)
                                Text(
                                  x.aula!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.textos.labelSmall!.copyWith(color: colores.texto.withValues(alpha: 0.75)),
                                ),
                            ],
                          ),
                          if (marca != null)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: marca == TipoTarea.examen ? Marmol.olivo : Marmol.fondo,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  marca == TipoTarea.examen ? 'EXAMEN' : 'ENTREGA',
                                  style: TextStyle(
                                    fontFamily: Marmol.cuerpo,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.5,
                                    color: marca == TipoTarea.examen ? Marmol.sobreOlivo : Marmol.texto,
                                  ),
                                ),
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

    return PanelG(
      padding: const EdgeInsets.fromLTRB(12, 14, 14, 12),
      child: LayoutBuilder(
        builder: (context, caja) {
          const cabeza = 44.0;
          const recreo = 30.0;
          final recreos = franjas.length - clases;
          final alto = clases == 0 ? 70.0 : ((caja.maxHeight - cabeza - recreos * recreo) / clases).clamp(62.0, 120.0);
          final yaMarcadas = {for (final d in dias) d: <String>{}};
          final filas = Column(
            children: [
              SizedBox(
                height: cabeza,
                child: Row(
                  children: [
                    const SizedBox(width: _anchoHoras),
                    for (final d in dias)
                      Expanded(
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                            decoration: ShapeDecoration(
                              shape: const StadiumBorder(),
                              color: fecha(d) == hoy ? Marmol.olivo : Colors.transparent,
                            ),
                            child: Text(
                              '${capitalizar(nombreDia(fecha(d)))} ${fecha(d).day}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: context.textos.labelLarge!.copyWith(
                                fontWeight: FontWeight.w800,
                                fontSize: 14.5,
                                color: fecha(d) == hoy ? Marmol.sobreOlivo : (horario.esDiaSinClase(fecha(d)) ? c.textoSecundario : Marmol.plata),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              for (final f in franjas)
                if (f.esRecreo)
                  SizedBox(
                    height: recreo,
                    child: Row(
                      children: [
                        SizedBox(
                          width: _anchoHoras,
                          child: Text(hora(f.inicio), style: context.textos.labelMedium!.copyWith(color: c.textoSecundario)),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              'Recreo · ${hora(f.inicio)} – ${hora(f.fin)}',
                              style: context.textos.labelMedium!.copyWith(color: c.textoSecundario),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    height: alto,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          width: _anchoHoras,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Text(hora(f.inicio), style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
                          ),
                        ),
                        for (final d in dias) Expanded(child: celda(d, f, alto, yaMarcadas[d]!)),
                      ],
                    ),
                  ),
            ],
          );
          // Si no cabe (una ventana baja), se desplaza.
          return SingleChildScrollView(child: filas);
        },
      ),
    );
  }
}

// ---------------------------------------------------------------- al lado

class _Lateral extends ConsumerWidget {
  const _Lateral({required this.lunes, required this.dias});

  final DateTime lunes;
  final List<int> dias;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tareas = ref.watch(tareasProvider);
    final horario = ref.watch(horarioProvider);
    final domingo = DateTime(lunes.year, lunes.month, lunes.day + 6);
    String asignatura(String? id) => id == null ? '' : horario.asignaturas.where((a) => a.id == id).firstOrNull?.nombre ?? '';
    final semana = [
      for (final t in tareas)
        if (!t.hecha &&
            t.fecha != null &&
            (t.tipo == TipoTarea.examen || t.tipo == TipoTarea.entrega) &&
            !soloFecha(t.fecha!).isBefore(lunes) &&
            !soloFecha(t.fecha!).isAfter(domingo))
          t,
    ]..sort((a, b) => a.fecha!.compareTo(b.fecha!));
    final sinFecha = [for (final t in tareas) if (!t.hecha && t.fecha == null) t];
    const letras = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

    return ListView(
      children: [
        PanelPc(
          titulo: 'Esta semana',
          child: semana.isEmpty
              ? EtiquetaG('Ni exámenes ni entregas. ¡Semana tranquila!')
              : Column(
                  children: [
                    for (final t in semana)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => mostrarEditorTarea(context, tarea: t),
                        onSecondaryTapUp: clicDerechoPc((p) => mostrarMenuTarea(context, ref, t, p)),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 46,
                                child: Text(
                                  '${letras[t.fecha!.weekday - 1]} ${t.fecha!.day}',
                                  style: context.textos.labelLarge!.copyWith(
                                    color: t.tipo == TipoTarea.examen ? Marmol.olivo : Marmol.plata,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      [t.tipo.nombre, asignatura(t.asignaturaId)].where((s) => s.isNotEmpty).join(' de '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w700),
                                    ),
                                    EtiquetaG(t.titulo),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 14),
        PanelPc(
          titulo: 'Sin fecha',
          extra: IconButton(
            tooltip: 'Nueva tarea (Ctrl+N)',
            visualDensity: VisualDensity.compact,
            onPressed: () => mostrarEditorTarea(context),
            icon: const Icon(Symbols.add_rounded),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              EtiquetaG(sinFecha.isEmpty ? 'Todo tiene su día.' : 'Arrástralas a un día del horario', maxLineas: 2),
              const SizedBox(height: 8),
              for (final t in sinFecha) _TareaArrastrable(tarea: t),
            ],
          ),
        ),
        if (esEscritorio)
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Row(mainAxisSize: MainAxisSize.min, children: [const TeclaPc('←'), const SizedBox(width: 4), const TeclaPc('→'), const SizedBox(width: 6), EtiquetaG('cambiar de semana')]),
                Row(mainAxisSize: MainAxisSize.min, children: [const TeclaPc('Ctrl N'), const SizedBox(width: 6), EtiquetaG('nueva tarea')]),
              ],
            ),
          ),
      ],
    );
  }
}

/// Una tarea sin fecha, que se puede arrastrar a un día.
class _TareaArrastrable extends ConsumerWidget {
  const _TareaArrastrable({required this.tarea});

  final Tarea tarea;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    Widget fila({bool flotando = false}) => Material(
      color: flotando ? Marmol.panel3 : Marmol.panel2,
      borderRadius: BorderRadius.circular(14),
      elevation: flotando ? 8 : 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: flotando ? null : () => mostrarEditorTarea(context, tarea: tarea),
        onSecondaryTapUp: flotando ? null : clicDerechoPc((p) => mostrarMenuTarea(context, ref, tarea, p)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 11),
          child: Row(
            children: [
              Icon(Symbols.drag_indicator_rounded, size: 18, color: context.colores.textoSecundario),
              const SizedBox(width: 8),
              Expanded(
                child: Text(tarea.titulo, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w600)),
              ),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Draggable<Tarea>(
        data: tarea,
        feedback: SizedBox(width: 280, child: fila(flotando: true)),
        childWhenDragging: Opacity(opacity: 0.35, child: fila()),
        child: MouseRegion(cursor: SystemMouseCursors.grab, child: fila()),
      ),
    );
  }
}
