import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../comunes/glaux.dart';
import '../../core/sonidos_ui.dart';
import '../hoy/hoy_g_provider.dart';
import '../hoy/inicio_g.dart' show mostrarCartera;
import '../planificador/planificador_provider.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/marmol.dart';
import '../../datos/repositorio.dart';
import '../examenes/examenes_provider.dart';
import '../examenes/modelos.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import '../horario/selectores.dart';
import 'modelos.dart';
import 'pomodoro_provider.dart';
import 'sonidos.dart';
import '../../core/silencio.dart';
import '../../core/formato.dart';
import '../../core/plataforma.dart';
import '../ecosistema/castigos.dart';
import '../apuntes/apuntes_provider.dart';
import '../apuntes/carpeta_page.dart';
import '../apuntes/modelos.dart' show Archivo;
import '../apuntes/visores.dart';
import '../../escritorio/ancho_paginas.dart' show PaginaAncha;
import '../../escritorio/pc.dart' show TeclaPc, usarPc;
import '../../escritorio/ventana_pequena.dart' show VentanaPequena;

/// "1 h 15 min", "45 min".
String minutosTexto(int minutos) {
  final h = minutos ~/ 60;
  final m = minutos % 60;
  if (h == 0) return '$m min';
  return m == 0 ? '$h h' : '$h h $m min';
}

/// Concentración (Pomodoro): bloques de estudio con descansos.
/// En el ordenador va a todo lo ancho (el reloj en grande y, al lado, lo de la sesión).
class PomodoroPage extends ConsumerStatefulWidget implements PaginaAncha {
  const PomodoroPage({super.key, this.asignatura, this.tarea});

  /// Asignatura con la que abrirlo (si el temporizador no está en marcha).
  final Asignatura? asignatura;

  /// Tarea para la que estudiar (al acabar cada bloque pregunta si ya está).
  final Tarea? tarea;

  @override
  ConsumerState<PomodoroPage> createState() => _PomodoroPageState();
}

class _PomodoroPageState extends ConsumerState<PomodoroPage> {
  Timer? _refresco;

  /// Para pedir "otra idea" en el descanso.
  int _saltoIdea = 0;

  @override
  void initState() {
    super.initState();
    final a = widget.asignatura;
    final t = widget.tarea;
    if (a != null || t != null) {
      Future.microtask(() {
        if (ref.read(pomodoroProvider).enMarcha) return;
        final notificador = ref.read(pomodoroProvider.notifier);
        t != null ? notificador.elegirTarea(t) : notificador.elegirAsignatura(a!.id);
      });
    }
    // Redibuja la cuenta atrás varias veces por segundo.
    _refresco = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted && ref.read(pomodoroProvider).enMarcha) setState(() {});
    });
  }

  @override
  void dispose() {
    _refresco?.cancel();
    super.dispose();
  }

  /// Al acabar un bloque estudiando para una tarea: ¿ya está?
  Future<void> _preguntarPorTarea(String tareaId) async {
    final tarea = ref.read(tareasProvider).where((t) => t.id == tareaId).firstOrNull;
    if (tarea == null || tarea.hecha || !mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    final hecha = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Symbols.task_alt_rounded),
        title: const Text('Bloque terminado'),
        content: Text('¿Has terminado «${tarea.titulo}»?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Aún no')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('¡Sí, hecha!')),
        ],
      ),
    );
    if (hecha == true) await _marcarHecha(tarea);
  }

  Future<void> _marcarHecha(Tarea tarea) async {
    final mensajero = ScaffoldMessenger.of(context);
    await ref.read(repositorioProvider).marcarHecha(tarea.id, true);
    ref.read(pomodoroProvider.notifier).soltarTarea();
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('¡Hecho! «${tarea.titulo}» tachada.')));
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final estado = ref.watch(pomodoroProvider);
    // Al pasar de concentración a descanso: suena la lechuza, entran los minutos en la cartera y,
    // si estabas con una tarea, pregunta si ya está.
    ref.listen(pomodoroProvider, (antes, ahora) {
      if (antes != null && antes.fase == FasePomodoro.concentracion && ahora.fase.esDescanso) {
        ref.sonar(SonidoUi.terminar);
        if (ahora.tareaId != null) _preguntarPorTarea(ahora.tareaId!);
      }
    });
    final tarea = estado.tareaId == null
        ? null
        : ref.watch(tareasProvider).where((t) => t.id == estado.tareaId && !t.hecha).firstOrNull;
    final ajustes = ref.watch(ajustesPomodoroProvider);
    final notificador = ref.read(pomodoroProvider.notifier);
    final horario = ref.watch(horarioProvider);
    final asignatura = estado.asignaturaId == null ? null : horario.asignatura(estado.asignaturaId!);
    final total = ajustes.duracion(estado.fase);
    final queda = estado.queda(notificador.ahora(), ajustes);
    final progreso = total.inMilliseconds == 0 ? 0.0 : 1 - queda.inMilliseconds / total.inMilliseconds;
    final mm = queda.inMinutes.toString().padLeft(2, '0');
    final ss = (queda.inSeconds % 60).toString().padLeft(2, '0');
    final descanso = estado.fase.esDescanso;
    // Lo de hoy (el anillo de dentro): lo estudiado más lo que llevas de este bloque.
    final objetivo = ref.watch(objetivoHoyProvider);
    final meta = objetivo > 0 ? objetivo : 120;
    final minutosHoy = ref.watch(estadisticasProvider.select((e) => e.minutosHoy));
    final enCurso = descanso || estado.sinEmpezar ? 0 : (total - queda).inMinutes;
    final cartera = ref.watch(estadoCarteraProvider);
    final gana = ref.watch(ganaCarteraProvider(ajustes.concentracion));
    // El tema por el que vas (de lo que toca hoy, si es la misma asignatura).
    final toca = ref.watch(queTocaProvider);
    // (La tarea va en su propia tarjeta: aquí no se repite.)
    final subtitulo =
        (toca != null && toca.asignatura.id == asignatura?.id ? toca.tema?.titulo : null) ??
        (asignatura == null ? 'Toca para elegir asignatura' : 'Cambiar de asignatura');
    final (siguiente, _) = siguienteFase(estado.fase, estado.ronda, ajustes);
    final despues = siguiente == FasePomodoro.concentracion
        ? 'Después, otro bloque de ${ajustes.concentracion} minutos'
        : 'Después, ${ajustes.duracion(siguiente).inMinutes} minutos de descanso';

    Future<void> cambiarAsignatura() async {
      ref.sonar(SonidoUi.toque);
      final e = await elegirAsignatura(context, ref, actual: estado.asignaturaId, permitirNinguna: true, titulo: '¿Qué vas a estudiar?');
      if (e != null) notificador.elegirAsignatura(e.id);
    }

    // ---------- La asignatura, grande ----------
    final cabecera = Semantics(
      button: true,
      label: '${asignatura?.nombre ?? 'Estudio libre'}. $subtitulo',
      child: GestureDetector(
        onTap: cambiarAsignatura,
        child: Column(
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Text(
                descanso ? 'Descanso' : (asignatura?.nombre ?? 'Estudio libre'),
                key: ValueKey(descanso ? '-' : asignatura?.id),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: tituloG(context, 40),
              ),
            ),
            const SizedBox(height: 4),
            EtiquetaG(descanso ? ideaParaDescanso(estado.ronda, ref.read(pomodoroProvider.notifier).ahora(), salto: _saltoIdea).$2 : subtitulo, maxLineas: 2),
          ],
        ),
      ),
    );

    // ---------- El anillo doble ----------
    final pantalla = MediaQuery.sizeOf(context);
    // En el ordenador con sitio: el reloj en grande en el centro y lo de la sesión a la derecha.
    final pc = usarPc(pantalla.width);
    final tumbado = !pc && pantalla.width > pantalla.height && pantalla.height < 560;
    final lado = pc
        ? (pantalla.height - 400).clamp(240.0, 440.0)
        : (tumbado ? pantalla.height - 120 : pantalla.width - 80).clamp(200.0, 320.0);
    final anillo = Center(
      child: Semantics(
        label: '${estado.fase.nombre}. Quedan $mm minutos y $ss segundos',
        child: AnilloDobleG(
          tamano: lado,
          sesion: progreso.clamp(0.0, 1.0),
          dia: (minutosHoy + enCurso) / meta,
          colorSesion: descanso ? c.texto : c.acento,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$mm:$ss',
                style: tituloG(context, lado * 0.26).copyWith(fontFeatures: const [FontFeature.tabularFigures()], height: 1),
              ),
              const SizedBox(height: 6),
              EtiquetaG(estado.sinEmpezar ? '${total.inMinutes} min' : 'de ${total.inMinutes} min'),
            ],
          ),
        ),
      ),
    );
    // Los bloques de la vuelta (los hechos, rellenos).
    final puntos = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 1; i <= ajustes.rondas; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: i == estado.ronda ? 22 : 10,
            height: 10,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              color: i < estado.ronda || (i == estado.ronda && descanso) ? c.acento : (i == estado.ronda ? c.texto : c.superficie2),
            ),
          ),
      ],
    );

    // ---------- Lo que se gana y lo de alrededor ----------
    final tarjetas = <Widget>[
      if (!descanso)
        PanelG(
          padding: const EdgeInsets.fromLTRB(14, 12, 16, 12),
          etiqueta: '+$gana minutos libres al terminar',
          alTocar: () => mostrarCartera(context, ref),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(shape: BoxShape.circle, color: c.acento),
                child: Icon(Symbols.account_balance_wallet_rounded, size: 20, color: c.sobreAcento),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      gana > 0 ? '+$gana min libres al terminar' : 'Hoy ya has ganado el máximo',
                      style: context.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700),
                    ),
                    EtiquetaG('Llevas ${cartera.saldo} en la cartera'),
                  ],
                ),
              ),
            ],
          ),
        ),
      if (tarea != null) _TareaEnCurso(tarea: tarea, alHecha: () => _marcarHecha(tarea), alSoltar: notificador.soltarTarea),
      if (descanso)
        _IdeaDescanso(
          idea: ideaParaDescanso(estado.ronda, ref.read(pomodoroProvider.notifier).ahora(), salto: _saltoIdea),
          alOtra: () => setState(() => _saltoIdea++),
        ),
      if (esAndroid) PanelG(padding: const EdgeInsets.fromLTRB(16, 8, 8, 8), child: const _InterruptorNoMolestar()),
      if (asignatura != null) _ApuntesDeSesion(asignatura: asignatura),
      const _Estadisticas(),
    ];

    // ---------- Los botones ----------
    final botones = Row(
      children: [
        BotonRedondoG(
          icono: Symbols.restart_alt_rounded,
          pista: 'Reiniciar',
          tamano: 58,
          alTocar: () {
            if (estado.sinEmpezar && estado.ronda == 1 && estado.fase == FasePomodoro.concentracion) return;
            notificador.reiniciar();
          },
        ),
        const SizedBox(width: 10),
        Expanded(
          child: PildoraG(
            texto: estado.enMarcha ? 'Pausar' : (estado.enPausa ? 'Seguir' : 'Empezar'),
            icono: estado.enMarcha ? Symbols.pause_rounded : Symbols.play_arrow_rounded,
            alto: 62,
            sonido: estado.enMarcha ? SonidoUi.pausa : SonidoUi.empezar,
            alTocar: () {
              HapticFeedback.lightImpact();
              estado.enMarcha ? notificador.pausar() : notificador.empezar();
            },
          ),
        ),
        const SizedBox(width: 10),
        PildoraG(
          texto: '+5 min',
          principal: false,
          expandida: false,
          alto: 62,
          alTocar: estado.sinEmpezar ? null : () => notificador.alargar(const Duration(minutes: 5)),
        ),
      ],
    );
    final pie = Column(
      children: [
        const SizedBox(height: 8),
        EtiquetaG(
          estado.enMarcha
              ? (esEscritorio
                    ? 'Puedes usar otros programas: la cuenta atrás sigue y te aviso al terminar.'
                    : 'Puedes salir de la app: la cuenta atrás sigue y te aviso al terminar.')
              : despues,
          maxLineas: 2,
        ),
        TextButton(
          onPressed: () {
            ref.sonar(SonidoUi.toque);
            notificador.saltar();
          },
          child: Text(descanso ? 'Saltar el descanso' : 'Pasar al descanso', style: TextStyle(color: c.textoSecundario)),
        ),
      ],
    );

    final barra = Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          BotonRedondoG(
            icono: Symbols.close_rounded,
            pista: 'Cerrar',
            alTocar: () {
              ref.sonar(SonidoUi.cerrar);
              Navigator.of(context).maybePop();
            },
          ),
          Expanded(
            child: Text(
              descanso ? estado.fase.nombre : 'Sesión ${estado.ronda} de ${ajustes.rondas}',
              textAlign: TextAlign.center,
              style: context.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700, fontSize: 16),
            ),
          ),
          BotonRedondoG(
            icono: Symbols.tune_rounded,
            pista: 'Sonido y tiempos',
            alTocar: () {
              ref.sonar(SonidoUi.abrir);
              showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                showDragHandle: true,
                backgroundColor: c.superficie,
                builder: (_) => const SingleChildScrollView(
                  padding: EdgeInsets.only(bottom: 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(padding: EdgeInsets.fromLTRB(20, 0, 20, 8), child: _TituloHoja('Sonido de fondo')),
                      Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: _SonidosFondo()),
                      SizedBox(height: 12),
                      _AjustesTiempos(),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );

    final abajo = MediaQuery.paddingOf(context).bottom;
    if (pc) {
      void alternar() => estado.enMarcha ? notificador.pausar() : notificador.empezar();
      return Scaffold(
        backgroundColor: c.fondo,
        body: CallbackShortcuts(
          // Espacio: empezar o pausar (como un reproductor).
          bindings: {const SingleActivator(LogicalKeyboardKey.space): alternar},
          child: Focus(
            autofocus: true,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 28, 20),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        barra,
                        Expanded(
                          child: Center(
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 600),
                                child: Column(
                                  children: [
                                    cabecera,
                                    const SizedBox(height: 26),
                                    anillo,
                                    const SizedBox(height: 18),
                                    puntos,
                                    const SizedBox(height: 26),
                                    botones,
                                    pie,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 20),
                  SizedBox(
                    width: (pantalla.width * 0.3).clamp(320.0, 440.0),
                    child: ListView(
                      padding: const EdgeInsets.only(top: 12),
                      children: [
                        // Toda la tarjeta lleva a la ventana pequeña (como «Apuntes de…»).
                        PanelG(
                          etiqueta: 'Ventana pequeña',
                          padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                          alTocar: () {
                            if (estado.sinEmpezar) notificador.empezar();
                            unawaited(VentanaPequena.abrir());
                          },
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: const BoxDecoration(color: Marmol.olivo, shape: BoxShape.circle),
                                child: const Icon(Symbols.picture_in_picture_alt_rounded, size: 20, color: Marmol.sobreOlivo),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Ventana pequeña', style: tituloG(context, 15)),
                                    const SizedBox(height: 2),
                                    EtiquetaG('Solo el reloj, siempre encima, mientras usas otros programas.', maxLineas: 2),
                                  ],
                                ),
                              ),
                              Icon(Symbols.chevron_right_rounded, color: c.textoSecundario),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        for (final t in tarjetas) ...[t, const SizedBox(height: 10)],
                        Padding(
                          padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                          child: Row(
                            children: [
                              const TeclaPc('Espacio'),
                              const SizedBox(width: 6),
                              EtiquetaG(estado.enMarcha ? 'pausar' : 'empezar'),
                              const SizedBox(width: 14),
                              const TeclaPc('Esc'),
                              const SizedBox(width: 6),
                              EtiquetaG('cerrar'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return Scaffold(
      backgroundColor: c.fondo,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: tumbado ? double.infinity : kAnchoContenido),
            child: Column(
              children: [
                barra,
                Expanded(
                  child: tumbado
                      ? Row(
                          children: [
                            SizedBox(
                              width: lado + 48,
                              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [anillo, const SizedBox(height: 10), puntos]),
                            ),
                            Expanded(
                              child: ListView(
                                padding: EdgeInsets.fromLTRB(8, 12, 20, 24 + abajo),
                                children: [cabecera, const SizedBox(height: 14), botones, pie, for (final t in tarjetas) ...[t, const SizedBox(height: 10)]],
                              ),
                            ),
                          ],
                        )
                      : ListView(
                          padding: EdgeInsets.fromLTRB(20, 12, 20, 24 + abajo),
                          children: [
                            cabecera,
                            const SizedBox(height: 22),
                            anillo,
                            const SizedBox(height: 16),
                            puntos,
                            const SizedBox(height: 22),
                            botones,
                            pie,
                            const SizedBox(height: 6),
                            for (final t in tarjetas) ...[t, const SizedBox(height: 10)],
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TituloHoja extends StatelessWidget {
  const _TituloHoja(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) => Text(texto, style: tituloG(context, 26));
}

/// Lo estudiado hoy y esta semana.
class _Estadisticas extends ConsumerWidget {
  const _Estadisticas();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final e = ref.watch(estadisticasProvider);
    final horario = ref.watch(horarioProvider);
    // Con los minutos de castigo del bloqueador, si hoy hay.
    final objetivo = ref.watch(objetivoHoyProvider);
    final castigo = ref.watch(castigoHoyProvider);
    final maximo = e.porAsignatura.isEmpty ? 1 : e.porAsignatura.first.$2;

    return PanelG(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Lo que has estudiado', style: context.textos.titleMedium!.copyWith(fontWeight: FontWeight.w800, fontSize: 18)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Dato(valor: minutosTexto(e.minutosHoy), texto: 'hoy · ${cuantos(e.bloquesHoy, 'bloque')}'),
              ),
              Expanded(
                child: _Dato(valor: minutosTexto(e.minutosSemana), texto: 'esta semana'),
              ),
            ],
          ),
          if (objetivo > 0) ...[
            const SizedBox(height: 14),
            BarraPartes(partes: [e.minutosHoy / objetivo], alto: 10),
            const SizedBox(height: 6),
            Text(
              e.minutosHoy >= objetivo
                  ? '¡Objetivo de hoy cumplido! (${minutosTexto(objetivo)})'
                  : 'Objetivo de hoy: ${minutosTexto(e.minutosHoy)} de ${minutosTexto(objetivo)}'
                        '${castigo > 0 ? ' (+$castigo de castigo)' : ''}',
              style: context.textos.bodySmall!.copyWith(
                color: e.minutosHoy >= objetivo ? c.acentoTexto : c.textoSecundario,
                fontWeight: e.minutosHoy >= objetivo ? FontWeight.w700 : null,
              ),
            ),
          ],
          if (e.porAsignatura.isNotEmpty) ...[
            const SizedBox(height: 16),
            for (final (id, minutos) in e.porAsignatura.take(6)) ...[
              Row(
                children: [
                  SizedBox(
                    width: 110,
                    child: Text(
                      id == null ? 'Sin asignatura' : horario.asignatura(id).nombre,
                      style: context.textos.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: BarraProgreso(
                      valor: minutos / maximo,
                      color: id == null ? c.textoSecundario : c.asignatura(horario.asignatura(id).colorId).marca,
                      fondo: c.superficie2,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Ancho fijo para que las barras empiecen y acaben igual; «1 h 35 min» cabe en una línea.
                  SizedBox(
                    width: 74,
                    child: Text(
                      minutosTexto(minutos),
                      textAlign: TextAlign.end,
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: context.textos.labelSmall!.copyWith(color: c.textoSecundario, fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ] else ...[
            const SizedBox(height: 8),
            Text(
              'Cada bloque que termines se apunta aquí, por asignatura.',
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
          ],
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.valor, required this.texto});

  final String valor;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(valor, maxLines: 1, style: tituloG(context, 26)),
        Text(texto, style: context.textos.bodySmall!.copyWith(color: context.colores.textoSecundario)),
      ],
    );
  }
}

/// Ajustes de los tiempos del Pomodoro.
class _AjustesTiempos extends ConsumerWidget {
  const _AjustesTiempos();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(ajustesPomodoroProvider);
    final notificador = ref.read(ajustesPomodoroProvider.notifier);
    final c = context.colores;

    Widget fila(
      String titulo,
      int valor,
      int minimo,
      int maximo,
      int paso,
      AjustesPomodoro Function(int) aplicar, {
      String sufijo = ' min',
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Text(titulo, style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w700)),
            ),
            IconButton.filledTonal(
              tooltip: 'Menos',
              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
              padding: EdgeInsets.zero,
              onPressed: valor - paso >= minimo ? () => notificador.cambiar(aplicar(valor - paso)) : null,
              icon: const Icon(Symbols.remove_rounded, size: 20),
            ),
            SizedBox(
              width: 70,
              child: Text('$valor$sufijo', textAlign: TextAlign.center, style: context.textos.titleSmall),
            ),
            IconButton.filledTonal(
              tooltip: 'Más',
              constraints: const BoxConstraints.tightFor(width: 44, height: 44),
              padding: EdgeInsets.zero,
              onPressed: valor + paso <= maximo ? () => notificador.cambiar(aplicar(valor + paso)) : null,
              icon: const Icon(Symbols.add_rounded, size: 20),
            ),
          ],
        ),
      );
    }

    // Se desplaza si no cabe (móvil tumbado con la letra grande).
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Tiempos', style: context.textos.titleLarge),
          const SizedBox(height: 12),
          fila('Concentración', a.concentracion, 5, 90, 5, (v) => a.copyWith(concentracion: v)),
          fila('Descanso corto', a.descansoCorto, 1, 30, 1, (v) => a.copyWith(descansoCorto: v)),
          fila('Descanso largo', a.descansoLargo, 5, 60, 5, (v) => a.copyWith(descansoLargo: v)),
          fila('Bloques por vuelta', a.rondas, 2, 8, 1, (v) => a.copyWith(rondas: v), sufijo: ''),
          fila('Objetivo de estudio al día', a.objetivoDiario, 0, 480, 15, (v) => a.copyWith(objetivoDiario: v)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Seguir solo', style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      'Al acabar una fase empieza la siguiente sin tocar nada.',
                      style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                    ),
                  ],
                ),
              ),
              Switch(
                value: a.autoContinuar,
                onChanged: (v) => notificador.cambiar(a.copyWith(autoContinuar: v)),
              ),
            ],
          ),
          // "No molestar" solo lo puede poner la app en Android.
          if (esAndroid) const _InterruptorNoMolestar(),
          const SizedBox(height: 8),
          Text(
            'Los cambios se aplican a partir de la siguiente fase.',
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
        ],
      ),
    );
  }
}

/// La tarea para la que estás estudiando, con un botón para darla por hecha.
class _TareaEnCurso extends StatelessWidget {
  const _TareaEnCurso({required this.tarea, required this.alHecha, required this.alSoltar});

  final Tarea tarea;
  final VoidCallback alHecha;
  final VoidCallback alSoltar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Tarjeta(
      radio: 22,
      padding: const EdgeInsets.fromLTRB(16, 12, 6, 12),
      child: Row(
        children: [
          Icon(tarea.tipo.icono, color: c.acentoTexto),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Estudiando para', style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                Text(
                  tarea.titulo,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          FilledButton.tonal(onPressed: alHecha, child: const Text('¡Hecha!')),
          IconButton(
            tooltip: 'Dejar de estudiar para esta tarea',
            onPressed: alSoltar,
            icon: Icon(Symbols.close_rounded, color: c.textoSecundario),
          ),
        ],
      ),
    );
  }
}

const _iconosIdea = {
  'agua': Symbols.water_drop_rounded,
  'estirar': Symbols.accessibility_new_rounded,
  'vista': Symbols.visibility_rounded,
  'caminar': Symbols.directions_walk_rounded,
  'respirar': Symbols.air_rounded,
  'cuello': Symbols.self_improvement_rounded,
  'ventana': Symbols.window_rounded,
  'fruta': Symbols.nutrition_rounded,
  'manos': Symbols.back_hand_rounded,
  'sentadillas': Symbols.fitness_center_rounded,
  'ordenar': Symbols.cleaning_services_rounded,
  'repasar': Symbols.psychology_rounded,
};

/// Una idea para el descanso (con "Otra idea").
class _IdeaDescanso extends StatelessWidget {
  const _IdeaDescanso({required this.idea, required this.alOtra});

  final (String, String) idea;
  final VoidCallback alOtra;

  @override
  Widget build(BuildContext context) {
    final par = context.colores.tarjetaMedia;
    return Tarjeta(
      color: par.fondo,
      radio: 22,
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(_iconosIdea[idea.$1] ?? Symbols.lightbulb_rounded, color: par.texto),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Idea para el descanso', style: context.textos.labelSmall!.copyWith(color: par.texto)),
                    const SizedBox(height: 2),
                    Text(
                      idea.$2,
                      style: context.textos.bodyMedium!.copyWith(color: par.texto, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: alOtra,
              style: TextButton.styleFrom(foregroundColor: par.texto),
              child: const Text('Otra idea'),
            ),
          ),
        ],
      ),
    );
  }
}

/// "No molestar mientras te concentras" (con el permiso de Android si falta).
class _InterruptorNoMolestar extends ConsumerWidget {
  const _InterruptorNoMolestar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final ajustes = ref.watch(ajustesSilencioProvider);
    final permiso = ref.watch(permisoNoMolestarProvider).value ?? false;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No molestar mientras te concentras',
                    style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Text(
                    permiso
                        ? 'Se quita sola al acabar cada bloque.'
                        : 'Sin permiso, el móvil solo se pone en vibración.',
                    style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                  ),
                ],
              ),
            ),
            Switch(
              value: ajustes.pomodoro,
              onChanged: (v) => ref.read(ajustesSilencioProvider.notifier).cambiar(ajustes.copyWith(pomodoro: v)),
            ),
          ],
        ),
        if (ajustes.pomodoro && !permiso)
          TextButton.icon(
            onPressed: () async {
              await ref.read(silencioProvider).pedirPermisoNoMolestar();
              ref.invalidate(permisoNoMolestarProvider);
            },
            icon: const Icon(Symbols.do_not_disturb_on_rounded),
            label: const Text('Dar permiso para «No molestar»'),
          ),
      ],
    );
  }
}

/// Sonido de fondo mientras te concentras (y su volumen).
class _SonidosFondo extends ConsumerWidget {
  const _SonidosFondo();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final estado = ref.watch(sonidoProvider);
    final n = ref.read(sonidoProvider.notifier);
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final s in [null, ...SonidoFondo.values])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(
                      s?.icono ?? Symbols.volume_off_rounded,
                      size: 18,
                      color: estado.tipo == s ? c.sobreAcento : c.textoSecundario,
                    ),
                    label: Text(s?.nombre ?? 'Sin sonido'),
                    selected: estado.tipo == s,
                    showCheckmark: false,
                    shape: const StadiumBorder(),
                    selectedColor: c.acento,
                    labelStyle: context.textos.labelLarge!.copyWith(color: estado.tipo == s ? c.sobreAcento : c.texto),
                    onSelected: (_) => n.elegir(s),
                  ),
                ),
            ],
          ),
        ),
        if (estado.tipo != null)
          Row(
            children: [
              Icon(Symbols.volume_down_rounded, color: c.textoSecundario),
              Expanded(
                child: Slider(value: estado.volumen, onChanged: n.volumen, onChangeEnd: (_) => n.guardarVolumen()),
              ),
              Icon(Symbols.volume_up_rounded, color: c.textoSecundario),
            ],
          ),
      ],
    );
  }
}

/// Los apuntes de la asignatura que estudias, para abrirlos sin salir de la sesión
/// (los últimos que abriste primero).
class _ApuntesDeSesion extends ConsumerWidget {
  const _ApuntesDeSesion({required this.asignatura});

  final Asignatura asignatura;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    DateTime cuando(Archivo a) => a.abiertoEn ?? a.anadidoEn ?? DateTime(2000);
    final archivos = ref.watch(archivosProvider).where((a) => a.asignaturaId == asignatura.id).toList()
      ..sort((a, b) => cuando(b).compareTo(cuando(a)));
    void verTodos() =>
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => CarpetaPage(asignatura: asignatura)));
    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Symbols.folder_open_rounded, size: 20, color: c.asignatura(asignatura.colorId).marca),
                const SizedBox(width: 8),
                Expanded(child: Text('Apuntes de ${asignatura.nombre}', style: context.textos.titleSmall)),
                if (archivos.length > 4) TextButton(onPressed: verTodos, child: Text('Ver los ${archivos.length}')),
              ],
            ),
          ),
          if (archivos.isEmpty)
            ListTile(
              title: Text('Aún no hay apuntes', style: context.textos.bodyMedium),
              subtitle: const Text('Sube aquí los PDF y las fotos de clase para tenerlos a mano al estudiar.'),
              trailing: const Icon(Symbols.chevron_right_rounded),
              onTap: verTodos,
            )
          else
            for (final a in archivos.take(4))
              ListTile(
                leading: IconoArchivo(tipo: a.tipo, lado: 36),
                title: Text(a.nombre, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(
                  a.ultimaPagina > 1 && a.paginas != null
                      ? 'Ibas por la página ${a.ultimaPagina} de ${a.paginas}'
                      : a.detalle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                onTap: () => abrirArchivo(context, ref, a),
              ),
        ],
      ),
    );
  }
}
