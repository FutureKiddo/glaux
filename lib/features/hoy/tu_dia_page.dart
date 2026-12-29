// «Tu día»: el día entero en una línea de tiempo. Arriba el día muy grande y lo que tiene («6 clases
// y 3 bloques de estudio») y los días de la semana para saltar (o deslizando); debajo, cada cosa en
// su fila con su hora: las clases una a una con sus recreos, los bloques de estudio, extraescolares
// y hábitos, los ratos libres largos (al tocarlos, un bloque a esa hora) y la raya de ahora.
// El próximo bloque sale en olivo con su botón para empezar.
import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/animaciones.dart';
import '../../comunes/glaux.dart';
import '../../comunes/selector_hora.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../core/sonidos_ui.dart';
import '../../datos/repositorio.dart';
import '../../navegacion.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/marmol.dart';
import '../avisos/planificador.dart' show hoyProvider;
import '../ajustes/widgets/rueda_horario.dart' show duracion;
import '../examenes/examenes_provider.dart';
import '../examenes/modelos.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart' show ClaseHorario;
import '../horario/semana_page.dart' show VistaSemana;
import '../planificador/planificador_provider.dart';
import '../pomodoro/pomodoro_page.dart';
import 'hoy_g_provider.dart';
import 'linea_dia.dart';

class TuDiaPage extends ConsumerStatefulWidget {
  const TuDiaPage({super.key, this.dia});

  /// El día con el que se abre (si no, hoy).
  final DateTime? dia;

  @override
  ConsumerState<TuDiaPage> createState() => _TuDiaPageState();
}

class _TuDiaPageState extends ConsumerState<TuDiaPage> {
  late DateTime _lunes;
  late final PageController _paginas;
  late int _indice;

  @override
  void initState() {
    super.initState();
    final dia = soloFecha(widget.dia ?? ref.read(hoyProvider));
    _lunes = DateTime(dia.year, dia.month, dia.day - (dia.weekday - 1));
    _indice = dia.weekday - 1;
    _paginas = PageController(initialPage: _indice);
  }

  @override
  void dispose() {
    _paginas.dispose();
    super.dispose();
  }

  DateTime _diaDe(int i) => DateTime(_lunes.year, _lunes.month, _lunes.day + i);

  void _ir(int i) {
    if (i == _indice) return;
    ref.sonar(SonidoUi.deslizar);
    setState(() => _indice = i);
    if (sinAnimaciones(context)) {
      _paginas.jumpToPage(i);
    } else {
      _paginas.animateToPage(i, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    }
  }

  /// Repite los bloques de estudio de esta semana en la siguiente (tu rutina, semana a semana).
  Future<void> _copiarSemana(BuildContext context) async {
    final lunes = _lunes;
    final cuantos = [for (var i = 0; i < 7; i++) ...ref.read(bloquesDelDiaProvider(_diaDe(i)))].length;
    final mensajero = ScaffoldMessenger.of(context);
    if (cuantos == 0) {
      mensajero
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Esta semana no tiene bloques de estudio que copiar.')));
      return;
    }
    final siguiente = DateTime(lunes.year, lunes.month, lunes.day + 7);
    ref.sonar(SonidoUi.abrir);
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      backgroundColor: context.colores.superficie,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Copiar la semana', style: tituloG(context, 30)),
            const SizedBox(height: 6),
            Text(
              'Los $cuantos bloques de estudio de esta semana se ponen igual en la del lunes ${siguiente.day}. '
              'Lo que ya tengas a esa hora no se repite.',
              style: context.textos.bodyMedium!.copyWith(color: context.colores.textoSecundario),
            ),
            const SizedBox(height: 18),
            PildoraG(texto: 'Copiar a la semana que viene', icono: Symbols.content_copy_rounded, sonido: null, alTocar: () => Navigator.of(context).pop(true)),
          ],
        ),
      ),
    );
    if (ok != true) return;
    final n = await ref.read(accionesPlanProvider).copiarSemana(lunes);
    ref.sonar(SonidoUi.marcar);
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(n == 0 ? 'La semana que viene ya los tenía todos.' : n == 1 ? '1 bloque copiado a la semana que viene.' : '$n bloques copiados a la semana que viene.')));
  }

  @override
  Widget build(BuildContext context) {
    final dia = _diaDe(_indice);
    final linea = ref.watch(lineaDelDiaProvider(dia));
    final hoy = ref.watch(hoyProvider);
    // El sábado y el domingo solo salen si tienen algo (o si es finde).
    final finde = [5, 6].where((i) {
      final d = _diaDe(i);
      return d == hoy || ref.watch(lineaDelDiaProvider(d)).elementos.isNotEmpty;
    }).toList();
    final dias = [0, 1, 2, 3, 4, ...finde];
    return PaginaG(
      acciones: [
        BotonRedondoG(
          icono: Symbols.content_copy_rounded,
          pista: 'Copiar la semana',
          alTocar: () => _copiarSemana(context),
        ),
        const SizedBox(width: 8),
        BotonRedondoG(
          icono: Symbols.today_rounded,
          pista: 'Volver a hoy',
          alTocar: () {
            final h = soloFecha(ref.read(hoyProvider));
            final lunes = DateTime(h.year, h.month, h.day - (h.weekday - 1));
            if (lunes != _lunes) {
              setState(() => _lunes = lunes);
            }
            _ir(h.weekday - 1);
          },
        ),
      ],
      abajo: Row(
        children: [
          Expanded(
            child: PildoraG(
              texto: 'Añadir bloque',
              icono: Symbols.add_rounded,
              alTocar: () => editarBloque(context, ref, dia: dia),
            ),
          ),
          const SizedBox(width: 10),
          // La semana entera, en redondo (así «Añadir bloque» cabe siempre entero).
          BotonRedondoG(
            icono: Symbols.calendar_month_rounded,
            pista: 'Ver la semana',
            tamano: 58,
            alTocar: () => abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.horario),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            // El día viejo sale (sube y se apaga) en la primera mitad y el nuevo entra en la segunda:
            // nunca se ven los dos nombres montados.
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              switchInCurve: const Interval(0.45, 1, curve: Curves.easeOutCubic),
              switchOutCurve: const Interval(0.45, 1, curve: Curves.easeInCubic),
              layoutBuilder: (actual, anteriores) => Stack(alignment: Alignment.topLeft, children: [...anteriores, ?actual]),
              transitionBuilder: (hijo, a) => FadeTransition(
                opacity: a,
                child: SlideTransition(position: Tween(begin: const Offset(0, 0.18), end: Offset.zero).animate(a), child: hijo),
              ),
              child: Column(
                key: ValueKey(dia),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${capitalizar(nombreDia(dia))} ${dia.day}', maxLines: 1, overflow: TextOverflow.ellipsis, style: tituloG(context, 44)),
                  const SizedBox(height: 4),
                  EtiquetaG(linea.resumen),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: _SelectorDias(lunes: _lunes, dias: dias, elegido: _indice, alElegir: _ir),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: PageView.builder(
              controller: _paginas,
              itemCount: 7,
              onPageChanged: (i) {
                if (i != _indice) {
                  ref.sonar(SonidoUi.deslizar);
                  setState(() => _indice = i);
                }
              },
              itemBuilder: (context, i) => _Dia(dia: _diaDe(i)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Los días de la semana: el elegido en olivo; debajo, el examen que haya ese día.
class _SelectorDias extends ConsumerWidget {
  const _SelectorDias({required this.lunes, required this.dias, required this.elegido, required this.alElegir});

  final DateTime lunes;
  final List<int> dias;
  final int elegido;
  final ValueChanged<int> alElegir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final hoy = ref.watch(hoyProvider);
    final tareas = ref.watch(tareasProvider);
    const nombres = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
    return Row(
      children: [
        for (final (k, i) in dias.indexed) ...[
          if (k > 0) const SizedBox(width: 6),
          Expanded(
            child: Builder(
              builder: (context) {
                final d = DateTime(lunes.year, lunes.month, lunes.day + i);
                final examen = tareas.where((t) => !t.hecha && t.tipo == TipoTarea.examen && t.fecha != null && soloFecha(t.fecha!) == d).firstOrNull;
                final si = i == elegido;
                final esHoy = d == hoy;
                return Semantics(
                  button: true,
                  selected: si,
                  label: '${capitalizar(nombreDia(d))} ${d.day}${examen == null ? '' : ', examen'}',
                  child: GestureDetector(
                    onTap: () => alElegir(i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutCubic,
                      height: 64,
                      decoration: BoxDecoration(color: si ? c.acento : c.superficie, borderRadius: BorderRadius.circular(20)),
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                nombres[i],
                                style: context.textos.labelMedium!.copyWith(
                                  color: si ? Marmol.sobreOlivo2 : (esHoy ? c.acento : c.textoSecundario),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text('${d.day}', style: tituloG(context, 22, color: si ? Marmol.sobreOlivo : c.texto)),
                            ],
                          ),
                          if (examen != null)
                            Positioned(
                              bottom: 5,
                              child: Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: si ? Marmol.sobreOlivo : c.acento),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}

/// La línea de un día (sus clases, bloques y la raya de ahora), para ponerla dentro de otra
/// pantalla: en el ordenador va en la columna del centro de Hoy (escritorio/hoy_pc.dart).
class LineaDeUnDia extends StatelessWidget {
  const LineaDeUnDia({super.key, required this.dia});

  final DateTime dia;

  @override
  Widget build(BuildContext context) => _Dia(dia: dia);
}

/// Un día: el bloque de las clases y la línea de horas.
class _Dia extends ConsumerWidget {
  const _Dia({required this.dia});

  final DateTime dia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final linea = ref.watch(lineaDelDiaProvider(dia));
    final tareas = ref.watch(tareasProvider);
    final examenes = tareas.where((t) => !t.hecha && t.tipo == TipoTarea.examen && t.fecha != null && soloFecha(t.fecha!) == dia).toList();
    final horario = ref.watch(horarioProvider);
    final hoy = soloFecha(ref.watch(hoyProvider));
    final filas = filasDelDia(linea, horario.clasesDelDia(dia));
    final motivo = ref.watch(diasSinClaseProvider).value?[dia];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: escalonar([
        for (final e in examenes)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PanelG(
              color: Marmol.olivoApagado,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  const Icon(Symbols.edit_note_rounded, color: Marmol.olivo),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Examen de ${e.asignaturaId == null ? e.titulo : horario.asignatura(e.asignaturaId!).nombre}',
                      style: context.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700, color: Marmol.olivo),
                    ),
                  ),
                ],
              ),
            ),
          ),
        // Festivos y vacaciones: se dice por qué no hay clase.
        if (horario.esDiaSinClase(dia))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: PanelG(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              child: Row(
                children: [
                  Icon(Symbols.beach_access_rounded, color: context.colores.textoSecundario),
                  const SizedBox(width: 10),
                  Expanded(child: Text(motivo == null || motivo.isEmpty ? 'Día sin clase' : 'Sin clase · $motivo', style: context.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700))),
                ],
              ),
            ),
          ),
        if (filas.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 40),
            child: Column(
              children: [
                Icon(Symbols.wb_sunny_rounded, size: 40, color: context.colores.textoSecundario),
                const SizedBox(height: 10),
                Text('Nada apuntado este día', style: context.textos.titleMedium),
                const SizedBox(height: 4),
                EtiquetaG('Ponte un bloque de estudio con «Añadir bloque».'),
              ],
            ),
          )
        else
          for (final (i, f) in filas.indexed)
            _FilaLinea(
              fila: f,
              dia: dia,
              pasadoElDia: dia.isBefore(hoy),
              primera: i == 0,
              ultima: i == filas.length - 1,
              // Lo que empieza justo ahora no repite la hora (ya la dice la píldora de «ahora»).
              sinHora: i > 0 && filas[i - 1] is FilaAhora && filas[i - 1].inicio == f.inicio,
            ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- la línea de tiempo

/// Una fila de la línea del día. Cada una lleva su propia hora a la izquierda, así nada se
/// descuadra aunque haya cosas pegadas o la letra sea grande.
sealed class FilaDia {
  const FilaDia(this.inicio);
  final int inicio;
}

/// Una clase, con su hora y su aula.
class FilaClase extends FilaDia {
  FilaClase(this.clase) : super(clase.inicio);
  final ClaseHorario clase;
}

/// El hueco entre dos clases.
class FilaRecreo extends FilaDia {
  const FilaRecreo(super.inicio, this.fin);
  final int fin;
}

/// Un rato libre de la tarde (de 45 minutos o más): al tocarlo, un bloque a esa hora.
class FilaLibre extends FilaDia {
  const FilaLibre(super.inicio, this.fin);
  final int fin;
}

/// Un bloque de estudio, una extraescolar, un hábito o lo que estudiaste.
class FilaCosa extends FilaDia {
  FilaCosa(this.e) : super(e.inicio);
  final EnLinea e;
}

/// La raya de ahora (solo hoy).
class FilaAhora extends FilaDia {
  const FilaAhora(super.inicio);
}

/// Lo de [linea] puesto en filas: las clases una a una con sus recreos, lo demás en su hora, los
/// ratos libres largos entre medias y la raya de ahora en su sitio.
List<FilaDia> filasDelDia(LineaDelDia linea, List<ClaseHorario> clases) {
  final base = <FilaDia>[];
  for (final (i, c) in clases.indexed) {
    if (i > 0 && c.inicio - clases[i - 1].fin >= 10) base.add(FilaRecreo(clases[i - 1].fin, c.inicio));
    base.add(FilaClase(c));
  }
  for (final e in linea.despues) {
    base.add(FilaCosa(e));
  }
  int orden(FilaDia f) => switch (f) {
    FilaClase() => 0,
    FilaRecreo() => 1,
    _ => 2,
  };
  base.sort((a, b) => a.inicio != b.inicio ? a.inicio.compareTo(b.inicio) : orden(a).compareTo(orden(b)));
  // Los ratos libres: entre lo que acaba y lo siguiente que empieza (fuera de las clases).
  final filas = <FilaDia>[];
  int? finHasta;
  for (final f in base) {
    final fin = switch (f) {
      FilaClase(:final clase) => clase.fin,
      FilaRecreo(:final fin) => fin,
      FilaCosa(:final e) => e.fin,
      _ => f.inicio,
    };
    if (finHasta != null && f is! FilaRecreo && f.inicio - finHasta >= 45) filas.add(FilaLibre(finHasta, f.inicio));
    filas.add(f);
    finHasta = finHasta == null || fin > finHasta ? fin : finHasta;
  }
  final ahora = linea.minutoAhora;
  if (ahora != null && filas.isNotEmpty) {
    var i = filas.indexWhere((f) => f.inicio > ahora);
    if (i < 0) i = filas.length;
    // Si ahora cae en un rato libre, lo libre cuenta desde ahora (y va después de la raya).
    final antes = i > 0 ? filas[i - 1] : null;
    if (antes is FilaLibre && antes.fin > ahora) {
      filas.removeAt(i - 1);
      i--;
      final queda = antes.fin - ahora;
      filas.insert(i, FilaAhora(ahora));
      if (queda >= 45) filas.insert(i + 1, FilaLibre(ahora, antes.fin));
    } else {
      filas.insert(i, FilaAhora(ahora));
    }
  }
  return filas;
}

/// Ancho de la columna de las horas: crece con la letra (con la letra grande no se parte «16:30»).
double _anchoHoras(BuildContext context) => 44 * MediaQuery.textScalerOf(context).scale(14) / 14 + 6;

/// Una fila: la hora, el raíl con su punto y, a la derecha, la tarjeta.
class _FilaLinea extends ConsumerWidget {
  const _FilaLinea({required this.fila, required this.dia, required this.pasadoElDia, required this.primera, required this.ultima, this.sinHora = false});
  final bool sinHora;
  final FilaDia fila;
  final DateTime dia;
  final bool pasadoElDia;
  final bool primera;
  final bool ultima;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final k = MediaQuery.textScalerOf(context).scale(16) / 16;
    final horario = ref.watch(horarioProvider);
    final linea = ref.watch(lineaDelDiaProvider(dia));
    final minuto = linea.minutoAhora;
    final estiloHora = context.textos.labelSmall!.copyWith(color: c.textoSecundario, fontFeatures: const [FontFeature.tabularFigures()]);
    // El punto va a la altura de la primera línea de la tarjeta.
    final yPunto = 10 + 10 * k;

    Widget montar({required Widget horaW, required _Punto punto, required Widget contenido, double abajo = 8, double? y}) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: _anchoHoras(context),
            child: Align(alignment: Alignment.topLeft, child: Padding(padding: EdgeInsets.only(top: (y ?? yPunto) - 8 * k), child: horaW)),
          ),
          SizedBox(
            width: 20,
            child: CustomPaint(painter: _Rail(color: c.superficie2, fondo: c.fondo, punto: punto, y: y ?? yPunto, primera: primera, ultima: ultima)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Padding(padding: EdgeInsets.only(bottom: abajo), child: contenido)),
        ],
      ),
    );

    Widget horaTexto(int m, {Color? color}) =>
        sinHora ? const SizedBox.shrink() : Text(hora(m).padLeft(5, '0'), maxLines: 1, softWrap: false, style: estiloHora.copyWith(color: color));

    switch (fila) {
      case FilaClase(:final clase):
        final a = horario.asignatura(clase.asignaturaId);
        final ahora = minuto != null && minuto >= clase.inicio && minuto < clase.fin;
        final pasada = pasadoElDia || (minuto != null && minuto >= clase.fin);
        final marca = c.asignatura(a.colorId).marca;
        return montar(
          horaW: horaTexto(clase.inicio),
          punto: _Punto(color: pasada ? marca.withValues(alpha: 0.4) : marca, grande: ahora),
          contenido: PanelG(
            color: ahora ? c.superficie2 : c.superficie,
            radio: 18,
            padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
            etiqueta: '${a.nombre}, de ${hora(clase.inicio)} a ${hora(clase.fin)}${clase.aula == null ? '' : ', ${clase.aula}'}${ahora ? ', ahora' : ''}',
            child: Row(
              children: [
                Container(width: 4, height: 28, decoration: BoxDecoration(color: marca, borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        a.nombre,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700, fontSize: 15.5, color: pasada ? c.textoSecundario : c.texto),
                      ),
                      Text(
                        [
                          '${hora(clase.inicio)} – ${hora(clase.fin)}',
                          ?clase.aula,
                          if (ahora) 'ahora',
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: context.textos.bodySmall!.copyWith(color: ahora ? c.acento : c.textoSecundario, fontWeight: ahora ? FontWeight.w700 : null),
                      ),
                    ],
                  ),
                ),
                if (pasada) Icon(Symbols.check_rounded, size: 20, color: c.textoSecundario),
              ],
            ),
          ),
        );
      case FilaRecreo(:final inicio, :final fin):
        return montar(
          horaW: horaTexto(inicio, color: c.textoSecundario.withValues(alpha: 0.7)),
          punto: _Punto(color: c.textoSecundario, hueco: true),
          y: 6 + 8 * k,
          abajo: 6,
          contenido: Padding(
            padding: const EdgeInsets.fromLTRB(4, 2, 0, 4),
            child: Text('Recreo · ${duracion(fin - inicio)}', style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
          ),
        );
      case FilaLibre(:final inicio, :final fin):
        final desde = ((inicio + 14) ~/ 15) * 15;
        return montar(
          horaW: horaTexto(inicio, color: c.textoSecundario.withValues(alpha: 0.7)),
          punto: _Punto(color: c.textoSecundario, hueco: true),
          y: 8 + 10 * k,
          contenido: PanelG(
            color: c.fondo,
            radio: 18,
            padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
            etiqueta: 'Libre ${duracion(fin - inicio)}. Poner un bloque a las ${hora(desde)}',
            alTocar: () => editarBloque(context, ref, dia: dia, inicio: desde),
            child: Row(
              children: [
                Expanded(child: Text('Libre · ${duracion(fin - inicio)}', style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario))),
                Icon(Symbols.add_rounded, size: 20, color: c.textoSecundario),
              ],
            ),
          ),
        );
      case FilaCosa(:final e):
        final color = e.colorId == null ? (e.tipo == TipoEnLinea.habito ? c.textoSecundario : Marmol.olivo) : c.asignatura(e.colorId!).marca;
        return montar(
          horaW: horaTexto(e.inicio, color: e.siguiente ? c.texto : null),
          punto: _Punto(
            color: e.siguiente ? Marmol.olivo : (e.hecho ? color.withValues(alpha: 0.4) : color),
            grande: e.siguiente || e.ahora,
            hueco: e.tipo == TipoEnLinea.habito && !e.hecho,
          ),
          y: e.tipo == TipoEnLinea.habito ? 8 + 10 * k : null,
          contenido: _Elemento(e: e, dia: dia),
        );
      case FilaAhora(:final inicio):
        return montar(
          horaW: Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
            decoration: ShapeDecoration(shape: const StadiumBorder(), color: c.acento),
            child: Text(
              hora(inicio).padLeft(5, '0'),
              maxLines: 1,
              softWrap: false,
              style: estiloHora.copyWith(color: c.sobreAcento, fontWeight: FontWeight.w800),
            ),
          ),
          punto: _Punto(color: c.acento, grande: true),
          y: 11 * k,
          abajo: 8,
          contenido: Padding(
            padding: EdgeInsets.only(top: 11 * k - 1),
            child: Align(alignment: Alignment.topLeft, child: Container(height: 2, color: c.acento)),
          ),
        );
    }
  }
}

/// El punto de una fila en el raíl.
class _Punto {
  const _Punto({required this.color, this.grande = false, this.hueco = false});
  final Color color;
  final bool grande;

  /// Solo el aro (hábitos sin hacer, recreos y ratos libres).
  final bool hueco;
}

/// El raíl vertical que une las filas, con el punto de cada una.
class _Rail extends CustomPainter {
  _Rail({required this.color, required this.fondo, required this.punto, required this.y, required this.primera, required this.ultima});
  final Color color;
  final Color fondo;
  final _Punto punto;
  final double y;
  final bool primera;
  final bool ultima;

  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2;
    final raya = Paint()
      ..color = color
      ..strokeWidth = 2;
    canvas.drawLine(Offset(x, primera ? y : 0), Offset(x, ultima ? y : size.height), raya);
    final r = punto.grande ? 6.0 : 4.5;
    // Un cerco del color del fondo para que la raya no atraviese el punto.
    canvas.drawCircle(Offset(x, y), r + 2.5, Paint()..color = fondo);
    if (punto.hueco) {
      canvas.drawCircle(
        Offset(x, y),
        r - 0.75,
        Paint()
          ..color = punto.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    } else {
      canvas.drawCircle(Offset(x, y), r, Paint()..color = punto.color);
    }
  }

  @override
  bool shouldRepaint(_Rail old) => old.color != color || old.punto.color != punto.color || old.y != y || old.primera != primera || old.ultima != ultima;
}

/// Una cosa de la línea: un bloque (el siguiente, en olivo y con su botón), una extraescolar, un hábito...
class _Elemento extends ConsumerWidget {
  const _Elemento({required this.e, required this.dia});
  final EnLinea e;
  final DateTime dia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final gana = ref.watch(ganaCarteraProvider(e.minutos));
    final siguiente = e.siguiente;
    final tinta = siguiente ? Marmol.sobreOlivo : c.texto;
    final tinta2 = siguiente ? Marmol.sobreOlivo2 : c.textoSecundario;
    final detalle = switch (e.tipo) {
      TipoEnLinea.bloque => [
        ?e.detalle,
        '${e.minutos} min',
        // Lo de la cartera, solo si cabe (sin lo que vas a hacer).
        if (!e.hecho && gana > 0 && e.detalle == null) '+$gana min a la cartera',
        if (e.hecho) 'hecho',
        if (siguiente && !e.ahora) 'lo siguiente',
      ].join(' · '),
      TipoEnLinea.sesion => e.detalle ?? '',
      TipoEnLinea.actividad => [hora(e.inicio), '– ${hora(e.fin)}', ?e.detalle].join(' '),
      TipoEnLinea.habito => 'Hábito · ${hora(e.inicio)}',
      TipoEnLinea.clases => '',
    };
    final compacto = e.tipo == TipoEnLinea.habito;
    return PanelG(
      color: siguiente ? Marmol.olivo : (e.tipo == TipoEnLinea.sesion ? c.superficie2 : c.superficie),
      radio: 18,
      padding: EdgeInsets.fromLTRB(14, compacto ? 8 : 10, 10, compacto ? 8 : 10),
      etiqueta: '${e.titulo}. $detalle',
      alTocar: e.tipo == TipoEnLinea.bloque ? () => editarBloque(context, ref, dia: dia, id: e.id) : null,
      child: Row(
        children: [
          if (e.colorId != null && !siguiente) ...[
            Container(
              width: 4,
              height: 28,
              decoration: BoxDecoration(color: c.asignatura(e.colorId!).marca, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  e.titulo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.textos.titleSmall!.copyWith(
                    fontWeight: FontWeight.w700,
                    color: e.hecho && !siguiente ? c.textoSecundario : tinta,
                    fontSize: compacto ? 14.5 : 15.5,
                  ),
                ),
                if (detalle.isNotEmpty)
                  Text(
                    detalle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.textos.bodySmall!.copyWith(color: tinta2),
                  ),
              ],
            ),
          ),
          if (e.hecho) Icon(Symbols.check_rounded, size: 20, color: tinta2),
          if (siguiente && e.tipo == TipoEnLinea.bloque)
            BotonRedondoG(
              icono: Symbols.play_arrow_rounded,
              pista: 'Empezar',
              fondo: Marmol.sobreOlivo,
              color: Marmol.olivo,
              tamano: 40,
              alTocar: () {
                ref.sonar(SonidoUi.empezar);
                final horario = ref.read(horarioProvider);
                Navigator.of(
                  context,
                ).push(MaterialPageRoute<void>(builder: (_) => PomodoroPage(asignatura: e.asignaturaId == null ? null : horario.asignatura(e.asignaturaId!))));
              },
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- añadir o cambiar un bloque

/// La hoja para poner un bloque de estudio (o cambiar el que tiene [id]).
Future<void> editarBloque(BuildContext context, WidgetRef ref, {required DateTime dia, String? id, int? inicio}) {
  ref.sonar(SonidoUi.abrir);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _EditorBloque(dia: soloFecha(dia), id: id, inicio: inicio),
  );
}

class _EditorBloque extends ConsumerStatefulWidget {
  const _EditorBloque({required this.dia, this.id, this.inicio});
  final DateTime dia;
  final String? id;

  /// La hora a la que empieza un bloque nuevo (la de un rato libre que tocaste).
  final int? inicio;

  @override
  ConsumerState<_EditorBloque> createState() => _EditorBloqueState();
}

class _EditorBloqueState extends ConsumerState<_EditorBloque> {
  late BloqueEstudio _b;
  late final TextEditingController _que;
  late final bool _nuevo;

  @override
  void initState() {
    super.initState();
    final ya = widget.id == null ? null : ref.read(bloquesDelDiaProvider(widget.dia)).where((b) => b.id == widget.id).firstOrNull;
    _nuevo = ya == null;
    if (ya != null) {
      _b = ya;
    } else {
      // A la primera hora libre después de ahora (o de las clases), de 50 minutos.
      final linea = ref.read(lineaDelDiaProvider(widget.dia));
      final ahora = ref.read(ahoraProvider);
      final esHoy = soloFecha(ahora) == widget.dia;
      final ocupado = [for (final e in linea.elementos) (e.inicio, e.fin)];
      final desde = math.max(esHoy ? ahora.hour * 60 + ahora.minute : 16 * 60, linea.bloqueClases?.fin ?? 0);
      final inicio = widget.inicio ?? BloqueEstudio.huecoLibre(ocupado, desde, 50) ?? 18 * 60;
      _b = BloqueEstudio(id: nuevoId(), dia: widget.dia, inicio: inicio, minutos: 50);
    }
    _que = TextEditingController(text: _b.titulo);
  }

  @override
  void dispose() {
    _que.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final b = _b.copyWith(titulo: _que.text.trim());
    final nav = Navigator.of(context);
    await ref.read(accionesPlanProvider).guardarBloque(b);
    ref.sonar(SonidoUi.marcar);
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final horario = ref.watch(horarioProvider);
    final gana = ref.watch(ganaCarteraProvider(_b.minutos));
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_nuevo ? 'Nuevo bloque' : 'Tu bloque', style: tituloG(context, 30)),
            const SizedBox(height: 4),
            EtiquetaG(
              '${capitalizar(nombreDia(widget.dia))} ${widget.dia.day} · ${hora(_b.inicio)} – ${hora(_b.fin)}'
              '${gana > 0 ? ' · +$gana min a la cartera' : ''}',
            ),
            const SizedBox(height: 18),
            const EtiquetaG('Asignatura'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ChipG(
                  texto: 'Ninguna',
                  elegido: _b.asignaturaId == null,
                  alTocar: () => setState(() => _b = _b.copyWith(asignaturaId: () => null)),
                ),
                for (final a in horario.asignaturas)
                  ChipG(
                    texto: a.nombre,
                    elegido: _b.asignaturaId == a.id,
                    alTocar: () => setState(() => _b = _b.copyWith(asignaturaId: () => a.id)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const EtiquetaG('Cuánto'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final m in const [20, 25, 50, 75, 100])
                  ChipG(
                    texto: '$m min',
                    elegido: _b.minutos == m,
                    alTocar: () => setState(() => _b = _b.copyWith(minutos: m)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(child: EtiquetaG('Empieza')),
                TextButton.icon(
                  onPressed: () async {
                    final h = await elegirHora(
                      context,
                      inicial: _b.inicio,
                      titulo: 'Empieza a las',
                      paso: 5,
                      atajos: const [16 * 60, 17 * 60, 18 * 60, 19 * 60, 20 * 60],
                    );
                    if (h != null) setState(() => _b = _b.copyWith(inicio: h));
                  },
                  icon: const Icon(Symbols.schedule_rounded, size: 20),
                  label: Text(hora(_b.inicio), style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ],
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _que,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Qué vas a hacer (ejercicios 4 a 9...)'),
            ),
            const SizedBox(height: 20),
            PildoraG(texto: _nuevo ? 'Poner el bloque' : 'Guardar', icono: Symbols.check_rounded, sonido: null, alTocar: _guardar),
            if (!_nuevo) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: PildoraG(
                      texto: _b.hecho ? 'No está hecho' : 'Ya está hecho',
                      principal: false,
                      alto: 52,
                      sonido: _b.hecho ? SonidoUi.desmarcar : SonidoUi.marcar,
                      alTocar: () async {
                        final nav = Navigator.of(context);
                        await ref.read(accionesPlanProvider).guardarBloque(_b.copyWith(hecho: !_b.hecho, titulo: _que.text.trim()));
                        nav.pop();
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: PildoraG(
                      texto: 'Quitar',
                      icono: Symbols.delete_rounded,
                      principal: false,
                      alto: 52,
                      sonido: SonidoUi.cerrar,
                      alTocar: () async {
                        final nav = Navigator.of(context);
                        final mensajero = ScaffoldMessenger.of(context);
                        final quitado = _b;
                        await ref.read(accionesPlanProvider).borrarBloque(_b.id);
                        nav.pop();
                        mensajero.showSnackBar(
                          SnackBar(
                            content: const Text('Bloque quitado'),
                            persist: false,
                            action: SnackBarAction(label: 'Deshacer', onPressed: () => unawaited(ref.read(accionesPlanProvider).guardarBloque(quitado))),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
