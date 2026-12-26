import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/compartir.dart' show compartirProvider;
import '../../core/formato.dart' show numero;
import '../asignaturas/asignaturas_page.dart' show PaginaNotas;
import '../notas/modelos.dart' show mediaGeneral;
import '../notas/notas_provider.dart' show notasProvider;

import '../../comunes/animaciones.dart';
import '../../comunes/componentes.dart';
import '../../comunes/expresivo.dart';
import '../../theme/colores_comfy.dart';
import '../perfil/editar_perfil.dart';
import '../perfil/imagenes_perfil.dart' show proporcionBanner;
import '../perfil/perfil_provider.dart';
import '../progreso/logros_page.dart';
import '../../comunes/glaux.dart' show BotonRedondoG;
import '../avisos/planificador.dart' show hoyProvider;
import '../pomodoro/pomodoro_page.dart' show minutosTexto;
import '../progreso/bienestar.dart' show minutosPorDia, todasSesionesProvider;
import '../progreso/modelos.dart' show lunesDe, rachaDias;
import '../progreso/progreso_page.dart';

/// Pestaña "Tú": tu banner y tu icono (el lápiz los cambia) y tu progreso en un bento.
/// Los ajustes están en los círculos de abajo de Hoy.
/// (Apuntes y notas están en Asignaturas; los hábitos, en Semana y Hoy.)
class YoPage extends ConsumerWidget {
  const YoPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nombre = ref.watch(perfilProvider.select((p) => p.nombre));
    final c = context.colores;

    final hoy = ref.watch(hoyProvider);
    final minutos = minutosPorDia(ref.watch(todasSesionesProvider));
    final racha = rachaDias(minutos.keys.toSet(), hoy);
    final media = mediaGeneral(ref.watch(notasProvider));

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: EdgeInsets.fromLTRB(20, 16, 20, 32 + MediaQuery.paddingOf(context).bottom),
        children: escalonar([
          _CabeceraTu(nombre: nombre),
          const SizedBox(height: 22),
          _ResumenSemana(minutos: minutos),
          const SizedBox(height: 12),
          FilaBento(children: [
            Baldosa(
              icono: Symbols.local_fire_department_rounded,
              valor: racha == 1 ? '1 día' : '$racha días',
              texto: 'seguidos estudiando',
              par: c.tarjetaClases,
              lobulos: 12,
              abre: () => const ProgresoPage(),
            ),
            Baldosa(
              icono: Symbols.school_rounded,
              valor: media == null ? '–' : numero(media),
              texto: 'de media en el curso',
              par: c.tarjetaExamenes,
              lobulos: 4,
              abre: () => const PaginaNotas(),
            ),
          ]),
          const SizedBox(height: 12),
          FilaBento(children: [
            // Los hábitos viven en Kosmia: esto la abre (o, si no está, lo dice).
            Baldosa(
              icono: Symbols.event_repeat_rounded,
              texto: 'Hábitos en Kosmia',
              lobulos: 6,
              onTap: () async {
                final mensajero = ScaffoldMessenger.of(context);
                if (!await ref.read(compartirProvider).abrirKosmia()) {
                  mensajero.showSnackBar(const SnackBar(content: Text('Tus hábitos viven ahora en Kosmia, y no está en este aparato.')));
                }
              },
            ),
            Baldosa(
              icono: Symbols.emoji_events_rounded,
              texto: 'Logros',
              lobulos: 8,
              abre: () => const LogrosPage(),
            ),
          ]),
        ]),
      ),
    );
  }
}

/// El banner (tu foto o un color con la lechuza), tu icono montado en su borde, tu nombre y,
/// arriba a la derecha, el lápiz para cambiarlos. Tocar el icono también abre el lápiz.
class _CabeceraTu extends ConsumerWidget {
  const _CabeceraTu({required this.nombre});

  final String nombre;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    return LayoutBuilder(
      builder: (context, caja) {
        final alto = (caja.maxWidth / proporcionBanner).clamp(120.0, 190.0);
        const icono = 96.0;
        // Lo de debajo del banner: «Tu espacio» y tu nombre (con la letra grande, más alto).
        final escala = MediaQuery.textScalerOf(context);
        final debajo = math.max(66.0, 12 + escala.scale(18) * 1.3 + escala.scale(28) * 1.25);
        return SizedBox(
          height: alto + debajo,
          child: Stack(
            children: [
              Positioned(left: 0, right: 0, top: 0, child: BannerPerfil(alto: alto)),
              Positioned(
                top: 12,
                right: 12,
                child: BotonRedondoG(
                  icono: Symbols.edit_rounded,
                  pista: 'Editar tu perfil',
                  fondo: c.fondo.withValues(alpha: 0.55),
                  color: Colors.white,
                  alTocar: () => abrirEditarPerfil(context, ref),
                ),
              ),
              Positioned(
                left: 14,
                top: alto - icono / 2,
                child: Semantics(
                  button: true,
                  label: 'Tu icono. Cambiarlo',
                  child: GestureDetector(
                    onTap: () => abrirEditarPerfil(context, ref),
                    child: const IconoPerfil(tamano: icono, aro: 5),
                  ),
                ),
              ),
              Positioned(
                left: 14 + icono + 12,
                right: 4,
                top: alto + 8,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tu espacio', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
                    Text(
                      nombre.isEmpty ? 'Tú' : nombre,
                      style: textoGrande(context).copyWith(fontSize: 28),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Lo estudiado esta semana: el total en grande y la semana en barritas (toca para verlo entero).
class _ResumenSemana extends ConsumerWidget {
  const _ResumenSemana({required this.minutos});

  final Map<DateTime, int> minutos;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final par = context.colores.tarjetaMedia;
    final hoy = ref.watch(hoyProvider);
    final lunes = lunesDe(hoy);
    final semana = [for (var i = 0; i < 7; i++) minutos[DateTime(lunes.year, lunes.month, lunes.day + i)] ?? 0];
    final maximo = semana.fold(1, (a, b) => b > a ? b : a);
    const letras = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

    return Tarjeta(
      color: par.fondo,
      padding: EdgeInsets.zero,
      abre: () => const ProgresoPage(),
      child: Stack(
        children: [
          Positioned(
            right: -40,
            top: -44,
            child: FormaQueGira(tamano: 160, lobulos: 8, color: par.texto.withValues(alpha: 0.07)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: EtiquetaTarjeta(icono: Symbols.insights_rounded, texto: 'Tu progreso', color: par.texto),
                    ),
                    Icon(Symbols.chevron_right_rounded, color: par.texto),
                  ],
                ),
                const SizedBox(height: 8),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    minutosTexto(semana.fold(0, (a, b) => a + b)),
                    style: numeroGrande(context).copyWith(color: par.texto),
                  ),
                ),
                Text('de estudio esta semana', style: context.textos.labelLarge!.copyWith(color: par.texto)),
                const SizedBox(height: 16),
                // La semana en barritas (hoy, más marcada); con sitio para las letras aunque sean grandes.
                SizedBox(
                  height: 52 + MediaQuery.textScalerOf(context).scale(18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0, end: semana[i] / maximo),
                                duration: sinAnimaciones(context)
                                    ? Duration.zero
                                    : Duration(milliseconds: 500 + 60 * i),
                                curve: Curves.easeOutBack,
                                builder: (context, v, _) => Container(
                                  width: 22,
                                  height: 6 + 40 * v.clamp(0.0, 1.2),
                                  decoration: BoxDecoration(
                                    color: par.texto.withValues(alpha: lunes.add(Duration(days: i)) == hoy ? 1 : 0.4),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(letras[i], style: context.textos.labelSmall!.copyWith(color: par.texto)),
                            ],
                          ),
                        ),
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
