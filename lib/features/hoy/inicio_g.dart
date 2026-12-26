// El inicio de Glaux 2: arriba la lechuza con la fecha y el menú; «Buenos días» muy grande;
// la tarjeta de olivo con lo de ahora (la clase, el siguiente bloque o lo que toca hoy); la
// cartera y el anillo de lo estudiado (o la sesión en marcha); tus 3 de hoy; el examen y la
// entrega; y, fijos abajo, los cuatro botones: Semana, Apuntes, Tú y Ajustes.
import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/animaciones.dart';
import '../../comunes/celebracion.dart';
import '../../comunes/dialogo_texto.dart';
import '../../comunes/glaux.dart';
import '../../core/formato.dart';
import '../../core/sonidos_ui.dart';
import '../../navegacion.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/marmol.dart';
import '../ajustes/ajustes_page.dart';
import '../avisos/planificador.dart' show hoyProvider;
import '../cartera/cartera.dart';
import '../ecosistema/castigos.dart' show objetivoHoyProvider;
import '../examenes/examenes_provider.dart';
import '../examenes/modelos.dart';
import '../horario/horario_provider.dart';
import '../horario/semana_page.dart' show VistaSemana;
import '../planificador/planificador.dart';
import '../planificador/planificador_provider.dart';
import '../pomodoro/pomodoro_page.dart';
import '../pomodoro/pomodoro_provider.dart';
import 'hoy_g_provider.dart';
import 'hoy_toca_page.dart';
import 'resumen_hoy.dart';
import 'resumen_page.dart';
import 'tu_dia_page.dart';

// ---------------------------------------------------------------- cabecera

/// La lechuza y la fecha a la izquierda; «Tu día» y el menú a la derecha.
class CabeceraInicio extends ConsumerWidget {
  const CabeceraInicio({super.key, required this.resumen});

  final ResumenHoy resumen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    return Row(
      children: [
        const LechuzaG(tamano: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            capitalizar(fechaLarga(resumen.ahora)),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textos.labelLarge!.copyWith(color: c.textoSecundario, fontSize: 15, fontWeight: FontWeight.w500),
          ),
        ),
        BotonRedondoG(
          icono: Symbols.view_timeline_rounded,
          pista: 'Tu día',
          alTocar: () => abrirPaginaG<void>(context, ref, const TuDiaPage()),
        ),
        const SizedBox(width: 8),
        BotonRedondoG(icono: Symbols.menu_rounded, pista: 'Menú', alTocar: () => abrirMenuGlaux(context, ref)),
      ],
    );
  }
}

/// «Buenos días», muy grande, y la racha y la cuenta atrás (EBAU) debajo.
class SaludoInicio extends ConsumerWidget {
  const SaludoInicio({super.key, required this.resumen});

  final ResumenHoy resumen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final racha = ref.watch(rachaEstudioProvider);
    final cuenta = resumen.cuentaAtras;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(resumen.saludo, style: tituloG(context, 44)),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (racha > 0)
              _Etiquetita(icono: Symbols.local_fire_department_rounded, texto: racha == 1 ? '1 día seguido' : '$racha días seguidos', color: c.acento),
            if (cuenta != null)
              _Etiquetita(
                icono: Symbols.flag_rounded,
                texto: switch (resumen.diasCuentaAtras!) {
                  0 => '${cuenta.nombre} es hoy',
                  1 => '${cuenta.nombre} es mañana',
                  final d => '${cuenta.nombre} en $d días',
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _Etiquetita extends StatelessWidget {
  const _Etiquetita({required this.icono, required this.texto, this.color});
  final IconData icono;
  final String texto;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
      decoration: ShapeDecoration(shape: const StadiumBorder(), color: c.superficie),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 16, fill: 1, color: color ?? c.textoSecundario),
          const SizedBox(width: 6),
          Text(texto, style: context.textos.labelMedium!.copyWith(color: c.texto, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- la tarjeta de olivo

/// Lo de ahora, en olivo: la clase (con lo que queda), la siguiente, el próximo bloque de estudio o,
/// sin clases, lo que toca hoy. La flecha lleva a Tu día (o a Hoy toca).
class HeroAhora extends ConsumerWidget {
  const HeroAhora({super.key, required this.resumen});

  final ResumenHoy resumen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final minuto = resumen.ahora.hour * 60 + resumen.ahora.minute;
    final bloque = ref.watch(siguienteBloqueProvider);
    final toca = ref.watch(queTocaProvider);
    final gana = ref.watch(ganaCarteraProvider(bloque?.minutos ?? 0));
    String juntar(List<String?> p) => p.whereType<String>().where((x) => x.isNotEmpty).join(' · ');

    // (etiqueta, título, detalle, progreso, a dónde lleva)
    final (String etiqueta, String titulo, String? detalle, double? progreso, Widget Function() destino) = switch (resumen.estado) {
      EnClase(:final actual, :final progreso) => (
        'Ahora · quedan ${actual.clase.fin - minuto} min',
        actual.asignatura.nombre,
        juntar(['${hora(actual.clase.inicio)} – ${hora(actual.clase.fin)}', actual.clase.aula]),
        progreso,
        () => const TuDiaPage(),
      ),
      EnRecreo(:final recreo) => (
        'Recreo · hasta las ${hora(recreo.fin)}',
        'Toca descansar',
        resumen.siguientes.isEmpty ? null : 'Vuelves con ${resumen.siguientes.first.asignatura.nombre}',
        null,
        () => const TuDiaPage(),
      ),
      AntesDeClase(:final siguiente, :final primeraDelDia) => (
        siguiente.clase.inicio - minuto <= 90
            ? '${primeraDelDia ? 'Primera clase' : 'Próxima clase'} · en ${siguiente.clase.inicio - minuto} min'
            : '${primeraDelDia ? 'Hoy empiezas' : 'Siguiente'} a las ${hora(siguiente.clase.inicio)}',
        siguiente.asignatura.nombre,
        juntar(['${hora(siguiente.clase.inicio)} – ${hora(siguiente.clase.fin)}', siguiente.clase.aula]),
        null,
        () => const TuDiaPage(),
      ),
      _ when bloque != null => (
        // La hora y lo que dura arriba; lo que vas a hacer y lo que ganas, abajo.
        bloque.ahora
            ? 'Ahora · bloque de estudio hasta las ${hora(bloque.fin)}'
            : 'Siguiente bloque · ${hora(bloque.inicio)} · ${bloque.minutos} min',
        bloque.titulo,
        juntar([if (bloque.detalle case final d?) capitalizar(d), if (gana > 0) '+$gana min libres']),
        bloque.ahora ? (minuto - bloque.inicio) / bloque.minutos : null,
        () => const TuDiaPage(),
      ),
      _ when toca != null => (
        'Hoy toca',
        toca.asignatura.nombre,
        toca.explicacion.split('. ').first.replaceAll(RegExp(r'\.$'), ''),
        null,
        () => const HoyTocaPage(),
      ),
      ClasesTerminadas() => ('Clases terminadas', 'Has terminado por hoy', _manana(resumen), null, () => const TuDiaPage()),
      _ => ('Hoy no hay clase', 'Día libre', _manana(resumen), null, () => const TuDiaPage()),
    };

    return Semantics(
      container: true,
      label: '$etiqueta. $titulo',
      child: PanelG(
        color: Marmol.olivo,
        padding: const EdgeInsets.fromLTRB(20, 18, 16, 20),
        alTocar: () => abrirPaginaG<void>(context, ref, destino()),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  EtiquetaG(etiqueta, color: Marmol.sobreOlivo2),
                  const SizedBox(height: 4),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    transitionBuilder: (hijo, a) => FadeTransition(
                      opacity: a,
                      child: SlideTransition(position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a), child: hijo),
                    ),
                    child: Text(
                      titulo,
                      key: ValueKey(titulo),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: tituloG(context, 34, color: Marmol.sobreOlivo),
                    ),
                  ),
                  if (detalle != null && detalle.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      detalle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: context.textos.bodyMedium!.copyWith(color: Marmol.sobreOlivo2, fontWeight: FontWeight.w500),
                    ),
                  ],
                  if (progreso != null) ...[
                    const SizedBox(height: 14),
                    BarraPartes(partes: [progreso], alto: 6, color: Marmol.sobreOlivo),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 50,
              height: 50,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Marmol.sobreOlivo),
              child: const Icon(Symbols.arrow_forward_rounded, color: Marmol.olivo, size: 24),
            ),
          ],
        ),
      ),
    );
  }

  static String? _manana(ResumenHoy r) {
    final i = r.proximoInicio;
    if (i == null) return null;
    return '${capitalizar(i.cuando)} empiezas con ${i.primera.asignatura.nombre} a las ${hora(i.primera.clase.inicio)}';
  }
}

// ---------------------------------------------------------------- cartera y estudio

/// La cartera (minutos libres para las redes) y el anillo con lo estudiado hoy.
class FilaCarteraEstudio extends ConsumerWidget {
  const FilaCarteraEstudio({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final cartera = ref.watch(estadoCarteraProvider);
    final objetivo = ref.watch(objetivoHoyProvider);
    final minutos = ref.watch(sesionesDeHoyProvider).fold<int>(0, (s, m) => s + m);
    final meta = objetivo > 0 ? objetivo : 120;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: PanelG(
              etiqueta: 'Cartera: ${cartera.saldo} minutos libres',
              alTocar: () => mostrarCartera(context, ref),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Expanded(child: EtiquetaG('Cartera')),
                      Icon(Symbols.account_balance_wallet_rounded, size: 18, color: c.textoSecundario),
                    ],
                  ),
                  const Spacer(),
                  const SizedBox(height: 14),
                  NumeroG(valor: cartera.saldo, unidad: 'min', tamano: 32),
                  const SizedBox(height: 2),
                  EtiquetaG(cartera.deuda > 0 ? 'Debes ${cartera.deuda} min' : 'libres para redes', maxLineas: 2),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: _PanelEstudioHoy(minutos: minutos, meta: meta)),
        ],
      ),
    );
  }
}

/// Lo estudiado hoy con su anillo; con una sesión en marcha (o en pausa), lo que le queda, y lleva al foco.
class _PanelEstudioHoy extends ConsumerStatefulWidget {
  const _PanelEstudioHoy({required this.minutos, required this.meta});

  final int minutos;
  final int meta;

  @override
  ConsumerState<_PanelEstudioHoy> createState() => _PanelEstudioHoyState();
}

class _PanelEstudioHoyState extends ConsumerState<_PanelEstudioHoy> {
  Timer? _reloj;

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final estado = ref.watch(pomodoroProvider);
    final ajustes = ref.watch(ajustesPomodoroProvider);
    final (minutos, meta) = (widget.minutos, widget.meta);
    // Con la sesión en marcha, el tiempo que queda se mueve cada segundo.
    if (estado.enMarcha && _reloj == null) {
      _reloj = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    } else if (!estado.enMarcha) {
      _reloj?.cancel();
      _reloj = null;
    }
    if (estado.enMarcha || estado.enPausa) {
      final queda = estado.queda(ref.read(pomodoroProvider.notifier).ahora(), ajustes);
      final mmss = '${queda.inMinutes.toString().padLeft(2, '0')}:${(queda.inSeconds % 60).toString().padLeft(2, '0')}';
      final que = !estado.enMarcha ? 'En pausa' : (estado.fase.esDescanso ? 'Descanso' : 'Estudiando');
      return PanelG(
        color: Marmol.olivoApagado,
        etiqueta: '$que: quedan $mmss. Abrir el foco',
        alTocar: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PomodoroPage())),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: EtiquetaG(que, color: c.acento)),
                Icon(estado.enMarcha ? Symbols.timer_rounded : Symbols.pause_rounded, size: 18, color: c.acento),
              ],
            ),
            const Spacer(),
            const SizedBox(height: 8),
            Text(mmss, style: tituloG(context, 32).copyWith(fontFeatures: const [FontFeature.tabularFigures()])),
            const SizedBox(height: 2),
            EtiquetaG('Hoy llevas $minutos min', maxLineas: 2),
          ],
        ),
      );
    }
    return PanelG(
      etiqueta: 'Estudio: $minutos de $meta minutos hoy',
      alTocar: () => abrirPaginaG<void>(context, ref, const ResumenPage()),
      // Igual que la cartera: etiqueta arriba (con el anillo) y el número grande abajo.
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(child: EtiquetaG('Estudio hoy')),
              AnilloG(valor: minutos / meta, tamano: 30, grosor: 5),
            ],
          ),
          const Spacer(),
          const SizedBox(height: 8),
          NumeroG(valor: minutos, unidad: 'min', tamano: 32),
          const SizedBox(height: 2),
          EtiquetaG(minutos >= meta ? 'Objetivo cumplido' : 'de $meta min', maxLineas: 2),
        ],
      ),
    );
  }
}

/// La cartera por dentro: lo que tienes, cómo se gana y lo que caduca.
Future<void> mostrarCartera(BuildContext context, WidgetRef ref) {
  ref.sonar(SonidoUi.abrir);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.colores.superficie,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final c = context.colores;
        final e = ref.watch(estadoCarteraProvider);
        final r = ref.watch(reglasCarteraProvider);
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: escalonar([
              const EtiquetaG('Tu cartera'),
              NumeroG(valor: e.saldo, unidad: 'min libres', tamano: 40),
              const SizedBox(height: 8),
              Text(Cartera.frase(e, r), style: context.textos.bodyLarge),
              const SizedBox(height: 18),
              _FilaDato('Ganados hoy', '${e.ganadoHoy} de ${r.topeDiario} min'),
              _FilaDato('Regalo de hoy', '${e.regaloQueda} de ${r.regaloDiario} min'),
              _FilaDato('Gastados hoy', '${e.gastadoHoy} min'),
              if (e.caducaPronto > 0) _FilaDato('Caducan mañana', '${e.caducaPronto} min'),
              const SizedBox(height: 12),
              Text(
                'Cada ${r.minutosPorCredito} minutos de estudio te dan 1 minuto libre para las redes. '
                'Lo ganado dura ${r.caducaDias} días.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
            ]),
          ),
        );
      },
    ),
  );
}

class _FilaDato extends StatelessWidget {
  const _FilaDato(this.que, this.cuanto);
  final String que;
  final String cuanto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      children: [
        Expanded(child: Text(que, style: context.textos.bodyLarge!.copyWith(color: context.colores.textoSecundario))),
        Text(cuanto, style: context.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700)),
      ],
    ),
  );
}

// ---------------------------------------------------------------- tus 3 de hoy

/// Tus 3 de hoy: como mucho tres cosas importantes, con su casilla. Lo que quedó de ayer se ofrece.
class PanelTop3 extends ConsumerWidget {
  const PanelTop3({super.key, this.compacto = false});

  /// En el resumen (bento): sin añadir ni lo de ayer.
  final bool compacto;

  Future<void> _anadir(BuildContext context, WidgetRef ref) async {
    final texto = await pedirTexto(context, titulo: 'Una de tus 3 de hoy', pista: 'Lo que haría que hoy valiera la pena', boton: 'Añadir');
    if (texto == null) return;
    final ok = await ref.read(accionesPlanProvider).anadirTop3(texto);
    ref.sonar(ok ? SonidoUi.marcar : SonidoUi.error);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final lista = ref.watch(top3HoyProvider);
    final hechas = lista.where((p) => p.hecho).length;
    final ayer = compacto ? const <Plan>[] : Top3.pendientes(ref.watch(planesProvider), ref.watch(hoyProvider));
    final acciones = ref.read(accionesPlanProvider);
    return PanelG(
      padding: EdgeInsets.fromLTRB(compacto ? 14 : 18, 16, compacto ? 12 : 14, compacto ? 14 : 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: compacto
                    ? const EtiquetaG('Tus 3 de hoy')
                    : Text('Tus 3 de hoy', style: context.textos.titleMedium!.copyWith(fontWeight: FontWeight.w800, fontSize: 18)),
              ),
              if (lista.isNotEmpty && !compacto) EtiquetaG('$hechas de ${lista.length}'),
            ],
          ),
          SizedBox(height: compacto ? 6 : 4),
          if (lista.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 4, 0, 6),
              child: Text(
                compacto ? 'Aún no has elegido nada.' : '¿Qué tres cosas harían que hoy valiera la pena?',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
            ),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: Column(
              children: [
                for (final p in lista)
                  Row(
                    key: ValueKey(p.id),
                    children: [
                      CasillaG(
                        hecho: p.hecho,
                        tamano: compacto ? 20 : 24,
                        etiqueta: p.texto,
                        alCambiar: (h) {
                          unawaited(acciones.marcar(p, h));
                          // Las tres hechas: confeti.
                          if (h && hechas == lista.length - 1 && lista.length == Top3.maximo) {
                            lanzarConfeti(context);
                            ref.sonar(SonidoUi.terminar);
                          }
                        },
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: TextoTachable(
                          p.texto,
                          hecho: p.hecho,
                          maxLineas: compacto ? 1 : 2,
                          estilo: compacto ? context.textos.bodyMedium : context.textos.bodyLarge,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (!compacto && ayer.isNotEmpty && lista.length < Top3.maximo)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Row(
                children: [
                  Icon(Symbols.history_rounded, size: 18, color: c.textoSecundario),
                  const SizedBox(width: 8),
                  Expanded(child: EtiquetaG('Quedó de ayer: ${ayer.first.texto}', maxLineas: 2)),
                  TextButton(
                    onPressed: () async {
                      final ok = await acciones.anadirTop3(ayer.first.texto);
                      ref.sonar(ok ? SonidoUi.marcar : SonidoUi.error);
                    },
                    child: const Text('Pasar a hoy'),
                  ),
                ],
              ),
            ),
          if (!compacto && lista.length < Top3.maximo)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  ref.sonar(SonidoUi.toque);
                  _anadir(context, ref);
                },
                icon: const Icon(Symbols.add_rounded, size: 20),
                label: Text(lista.isEmpty ? 'Elegir la primera' : 'Añadir otra'),
              ),
            ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- examen y entrega

/// El próximo examen y la próxima entrega, uno al lado del otro.
class FilaExamenEntregaG extends ConsumerWidget {
  const FilaExamenEntregaG({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tareas = ref.watch(tareasProvider);
    final hoy = ref.watch(hoyProvider);
    final horario = ref.watch(horarioProvider);
    Widget mini(TipoTarea tipo, VistaSemana vista, String vacio) {
      final t = ([
        for (final t in tareas)
          if (!t.hecha && t.tipo == tipo && t.fecha != null && diasEntre(hoy, t.fecha!) >= 0) t,
      ]..sort((a, b) => a.fecha!.compareTo(b.fecha!))).firstOrNull;
      final a = t?.asignaturaId == null ? null : horario.asignaturas.where((x) => x.id == t!.asignaturaId).firstOrNull;
      final dias = t == null ? null : diasEntre(hoy, t.fecha!);
      return PanelG(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        etiqueta: t == null ? '${tipo.nombre}: $vacio' : '${tipo.nombre} de ${a?.nombre ?? t.titulo}, ${fechaRelativa(t.fecha!, hoy)}',
        alTocar: () => abrirSeccion(context, ref, Seccion.semana, vista: vista),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            EtiquetaG(tipo.nombre),
            const SizedBox(height: 2),
            Text(
              t == null ? vacio : (a?.nombre ?? t.titulo),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textos.titleMedium!.copyWith(fontWeight: FontWeight.w800, fontSize: 18),
            ),
            Text(
              t == null
                  ? 'Nada a la vista'
                  : switch (dias!) {
                      0 => 'Hoy',
                      1 => 'Mañana',
                      < 7 => 'En $dias días',
                      _ => capitalizar(fechaRelativa(t.fecha!, hoy)),
                    },
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textos.bodySmall!.copyWith(
                color: dias != null && dias <= 1 ? context.colores.acento : context.colores.textoSecundario,
                fontWeight: dias != null && dias <= 1 ? FontWeight.w700 : null,
              ),
            ),
          ],
        ),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: mini(TipoTarea.examen, VistaSemana.examenes, 'Ninguno')),
          const SizedBox(width: 10),
          Expanded(child: mini(TipoTarea.entrega, VistaSemana.tareas, 'Ninguna')),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------- los botones de abajo

/// Los cuatro botones fijos de abajo de Hoy: Semana, Apuntes (abre Asignaturas), Tú y Ajustes.
/// Siempre quietos en su sitio (sin animación de entrada) y con su nombre debajo. Con
/// [vertical] (móvil tumbado) van en columna, a la derecha.
class CirculosAbajo extends ConsumerWidget {
  const CirculosAbajo({super.key, this.tamano = 52, this.vertical = false});

  final double tamano;
  final bool vertical;

  /// Lo que lleva cada botón, en su orden.
  static List<(IconData, String, void Function(BuildContext, WidgetRef))> get botones => [
    (Symbols.calendar_month_rounded, 'Semana', (c, r) => abrirSeccion(c, r, Seccion.semana)),
    (Symbols.folder_open_rounded, 'Apuntes', (c, r) => abrirSeccion(c, r, Seccion.asignaturas)),
    (Symbols.person_rounded, 'Tú', (c, r) => abrirSeccion(c, r, Seccion.tu)),
    (
      Symbols.settings_rounded,
      'Ajustes',
      (c, r) => Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => const AjustesPage())),
    ),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estilo = context.textos.labelMedium!.copyWith(color: context.colores.textoSecundario, fontWeight: FontWeight.w600);
    final hijos = [
      for (final (icono, nombre, ir) in botones)
        _BotonAbajo(icono: icono, nombre: nombre, tamano: tamano, estilo: estilo, alTocar: () => ir(context, ref)),
    ];
    return vertical
        ? Column(mainAxisSize: MainAxisSize.min, children: [for (final h in hijos) Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: h)])
        : Row(children: [for (final h in hijos) Expanded(child: h)]);
  }
}

class _BotonAbajo extends StatelessWidget {
  const _BotonAbajo({required this.icono, required this.nombre, required this.tamano, required this.estilo, required this.alTocar});

  final IconData icono;
  final String nombre;
  final double tamano;
  final TextStyle estilo;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      BotonRedondoG(icono: icono, pista: nombre, tamano: tamano, fondo: Marmol.panel3, alTocar: alTocar),
      const SizedBox(height: 5),
      // El nombre ya lo lee el botón (su pista): aquí solo se ve.
      ExcludeSemantics(child: Text(nombre, style: estilo, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center)),
    ],
  );
}

// ---------------------------------------------------------------- menú

/// El menú de Glaux: las pantallas y las secciones, en una hoja.
Future<void> abrirMenuGlaux(BuildContext context, WidgetRef ref) {
  ref.sonar(SonidoUi.abrir);
  final concentracion = ref.read(ajustesPomodoroProvider).concentracion;
  final opciones = <(IconData, String, String, void Function(BuildContext))>[
    (
      Symbols.timer_rounded,
      'Estudiar',
      'Una sesión de $concentracion min, con sus descansos',
      (ctx) => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => const PomodoroPage())),
    ),
    (Symbols.view_timeline_rounded, 'Tu día', 'Clases, bloques de estudio y lo demás', (ctx) => abrirPaginaG<void>(ctx, ref, const TuDiaPage())),
    (Symbols.auto_awesome_rounded, 'Hoy toca', 'Lo que más te conviene estudiar hoy', (ctx) => abrirPaginaG<void>(ctx, ref, const HoyTocaPage())),
    (Symbols.dashboard_rounded, 'Resumen', 'Tu día y tu semana de un vistazo', (ctx) => abrirPaginaG<void>(ctx, ref, const ResumenPage())),
    (Symbols.folder_open_rounded, 'Asignaturas', 'Apuntes, temario y notas', (ctx) => abrirSeccion(ctx, ref, Seccion.asignaturas)),
    (Symbols.calendar_month_rounded, 'Semana', 'Horario, tareas y exámenes', (ctx) => abrirSeccion(ctx, ref, Seccion.semana)),
    (Symbols.person_rounded, 'Tú', 'Tu progreso, tu diario y tus logros', (ctx) => abrirSeccion(ctx, ref, Seccion.tu)),
    (Symbols.settings_rounded, 'Ajustes', 'Avisos, sonidos, copia y más', (ctx) => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => const AjustesPage()))),
  ];
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    useSafeArea: true,
    isScrollControlled: true,
    backgroundColor: context.colores.superficie,
    builder: (hoja) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: escalonar([
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: Row(
                children: [
                  const LechuzaG(tamano: 22),
                  const SizedBox(width: 10),
                  Text('Glaux', style: tituloG(hoja, 28)),
                ],
              ),
            ),
            for (final (icono, titulo, sub, ir) in opciones)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: PanelG(
                  color: hoja.colores.superficie2,
                  radio: 20,
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  etiqueta: titulo,
                  alTocar: () {
                    Navigator.of(hoja).pop();
                    ir(context);
                  },
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: hoja.colores.superficie, borderRadius: BorderRadius.circular(14)),
                        child: Icon(icono, size: 21, color: hoja.colores.acento),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(titulo, style: hoja.textos.titleSmall!.copyWith(fontWeight: FontWeight.w700, fontSize: 16)),
                            EtiquetaG(sub),
                          ],
                        ),
                      ),
                      Icon(Symbols.chevron_right_rounded, color: hoja.colores.textoSecundario),
                    ],
                  ),
                ),
              ),
          ]),
        ),
      ),
    ),
  );
}
