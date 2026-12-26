import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';


import '../../../core/avisos.dart';
import '../../../core/preferencias.dart';
import '../../../navegacion.dart';
import '../../avisos/avisos_page.dart';
import '../../avisos/planificador.dart';
import '../../examenes/pegar_recordatorios_page.dart';
import '../../horario/semana_page.dart';

import '../../../comunes/componentes.dart';
import '../../../comunes/expresivo.dart';
import '../../../core/formato.dart';
import '../../../theme/colores_comfy.dart';
import '../../../theme/tema_app.dart';
import '../../examenes/modelos.dart';
import '../../pomodoro/pomodoro_page.dart';
import '../../pomodoro/pomodoro_provider.dart';
import '../resumen_hoy.dart';
import '../../ecosistema/castigos.dart';

/// Modo noche: qué repasar esta noche + botón para empezar el Pomodoro.
class TarjetaParaEstaNoche extends StatelessWidget {
  const TarjetaParaEstaNoche({super.key, required this.repasos});

  final List<ItemRepaso> repasos;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final principal = repasos.isEmpty ? null : repasos.first;

    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EtiquetaTarjeta(icono: Symbols.nights_stay_rounded, texto: 'Para esta noche', color: c.acentoTexto),
          const SizedBox(height: 14),
          if (principal == null) ...[
            Text('Noche libre', style: context.textos.titleLarge),
            const SizedBox(height: 4),
            Text(
              'No tienes exámenes cerca. Aprovecha para descansar o leer un rato.',
              style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
            ),
          ] else ...[
            Row(
              children: [
                MarcaRepaso(principal, tamano: 12),
                const SizedBox(width: 10),
                Expanded(child: Text(principal.titulo, style: context.textos.titleLarge)),
              ],
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.only(left: 22),
              child: Text(
                principal.detalle,
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
            ),
            for (final item in repasos.skip(1)) ...[
              const SizedBox(height: 14),
              _FilaRepaso(item),
            ],
          ],
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => PomodoroPage(asignatura: principal?.asignatura, tarea: principal?.tarea),
                ),
              ),
              icon: const Icon(Symbols.play_arrow_rounded, fill: 1),
              label: const Text('Empezar Pomodoro'),
            ),
          ),
        ],
      ),
    );
  }
}

/// Pide permiso para los avisos (si falta y no la has cerrado).
class TarjetaActivarAvisos extends ConsumerWidget {
  const TarjetaActivarAvisos({super.key});

  static const _claveCerrada = 'avisos.tarjetaCerrada';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final permiso = ref.watch(permisoAvisosProvider).value ?? true;
    final cerrada = ref.watch(preferenciasProvider).getBool(_claveCerrada) ?? false;
    if (permiso || cerrada) return const SizedBox.shrink();
    final c = context.colores;
    final horaTarde = ref.watch(ajustesAvisosProvider.select((a) => a.horaTarde));

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Tarjeta(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(color: c.acento, shape: BoxShape.circle),
                  child: Icon(Symbols.notifications_active_rounded, fill: 1, color: c.sobreAcento, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Que no se te pase nada', style: context.textos.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        'Activa los avisos y yo me acuerdo por ti.',
                        style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(color: c.superficie2, borderRadius: BorderRadius.circular(Radios.boton)),
              child: Column(
                children: [
                  const _Ventaja(
                    icono: Symbols.quiz_rounded,
                    titulo: 'Exámenes y entregas',
                    texto: 'Unos días antes, para que te dé tiempo',
                  ),
                  _Ventaja(
                    icono: Symbols.checklist_rounded,
                    titulo: 'Lo de mañana',
                    texto: 'Deberes y recordatorios, a las ${hora(horaTarde)}',
                  ),
                  const _Ventaja(
                    icono: Symbols.timer_rounded,
                    titulo: 'Pomodoro',
                    texto: 'Cuando toque descansar o volver al lío',
                    ultima: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () async {
                  await ref.read(avisosProvider).pedirPermiso();
                  ref.invalidate(permisoAvisosProvider);
                },
                icon: const Icon(Symbols.notifications_rounded),
                label: const Text('Activar avisos'),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Elige cuáles en Ajustes › Notificaciones',
                    style: context.textos.labelSmall!.copyWith(color: c.textoSecundario),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    ref.read(preferenciasProvider).setBool(_claveCerrada, true);
                    ref.invalidate(permisoAvisosProvider);
                  },
                  child: const Text('Ahora no'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Una de las cosas que avisa la app (en la tarjeta de activar avisos).
class _Ventaja extends StatelessWidget {
  const _Ventaja({required this.icono, required this.titulo, required this.texto, this.ultima = false});

  final IconData icono;
  final String titulo;
  final String texto;
  final bool ultima;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Padding(
      padding: EdgeInsets.only(bottom: ultima ? 0 : 10),
      child: Row(
        children: [
          Icon(icono, size: 22, color: c.acentoTexto),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w800)),
                Text(texto, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Recién instalada: invita a poner el horario.
class TarjetaPrimerosPasos extends ConsumerWidget {
  const TarjetaPrimerosPasos({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final par = context.colores.tarjetaClases;
    return Tarjeta(
      color: par.fondo,
      padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Symbols.calendar_add_on_rounded, color: par.texto, size: 32),
          const SizedBox(height: 10),
          Text('Pon tu horario', style: context.textos.headlineSmall!.copyWith(color: par.texto)),
          const SizedBox(height: 4),
          Text(
            'Así Hoy te dirá en qué clase estás, hasta qué hora y con qué empiezas mañana.',
            style: context.textos.bodyMedium!.copyWith(color: par.texto),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                // Sobre el olivo, el botón va en oscuro (si no, no se ve).
                style: FilledButton.styleFrom(backgroundColor: par.texto, foregroundColor: par.fondo),
                onPressed: () => abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.horario),
                icon: const Icon(Symbols.arrow_forward_rounded),
                label: const Text('Ir a mi horario'),
              ),
              TextButton.icon(
                onPressed: () => abrirPegarRecordatorios(context, ref),
                style: TextButton.styleFrom(foregroundColor: par.texto),
                icon: const Icon(Symbols.content_paste_go_rounded),
                label: const Text('Pegar recordatorios'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Punto del color de la asignatura o, si no tiene, el icono del tipo de tarea.
class MarcaRepaso extends StatelessWidget {
  const MarcaRepaso(this.item, {super.key, this.tamano = 10});

  final ItemRepaso item;
  final double tamano;

  @override
  Widget build(BuildContext context) {
    final asignatura = item.asignatura;
    if (asignatura != null) return PuntoAsignatura(asignatura.colorId, tamano: tamano);
    return Icon(
      item.tarea?.tipo.icono ?? Symbols.push_pin_rounded,
      size: tamano + 4,
      color: context.colores.textoSecundario,
    );
  }
}

class _FilaRepaso extends StatelessWidget {
  const _FilaRepaso(this.item);

  final ItemRepaso item;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: MarcaRepaso(item),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.titulo, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
              Text(
                item.detalle,
                style: context.textos.bodySmall!.copyWith(color: context.colores.textoSecundario),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Tarjeta tonal pequeña (para ponerlas de dos en dos).
class TarjetaTonal extends StatelessWidget {
  const TarjetaTonal({
    super.key,
    required this.par,
    required this.icono,
    required this.etiqueta,
    required this.child,
    this.onTap,
    this.adorno,
  });

  final ParTonal par;
  final IconData icono;
  final String etiqueta;
  final Widget child;
  final VoidCallback? onTap;

  /// Lóbulos de una forma ondulada de adorno abajo a la derecha (en el bento,
  /// llena el hueco de las tarjetas altas).
  final int? adorno;

  @override
  Widget build(BuildContext context) {
    final contenido = Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          EtiquetaTarjeta(icono: icono, texto: etiqueta, color: par.texto),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
    return Tarjeta(
      color: par.fondo,
      radio: Radios.tarjetaPequena,
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: adorno == null
          ? contenido
          : Stack(
              children: [
                Positioned(
                  right: -34,
                  bottom: -34,
                  child: FormaQueGira(tamano: 120, lobulos: adorno!, color: par.texto.withValues(alpha: 0.08)),
                ),
                contenido,
              ],
            ),
    );
  }
}

/// "Mañana empieza con…" (color de la tarjeta de clases).
class TarjetaMananaEmpieza extends StatelessWidget {
  const TarjetaMananaEmpieza({super.key, required this.inicio});

  final InicioDia? inicio;

  @override
  Widget build(BuildContext context) {
    final par = context.colores.tarjetaClases;
    final i = inicio;
    return TarjetaTonal(
      adorno: 6,
      par: par,
      icono: Symbols.wb_twilight_rounded,
      etiqueta: i?.titulo ?? 'Próxima clase',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            i?.primera.asignatura.nombre ?? 'Sin clases a la vista',
            style: context.textos.titleLarge!.copyWith(color: par.texto, height: 1.15),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          if (i != null) ...[
            const SizedBox(height: 6),
            Text(
              [hora(i.primera.clase.inicio), ?i.primera.clase.aula].join(' · '),
              style: context.textos.bodyMedium!.copyWith(color: par.texto),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Tu media" con barra hacia el objetivo (color de la tarjeta de media).
class TarjetaMedia extends StatelessWidget {
  const TarjetaMedia({super.key, required this.resumen});

  final ResumenHoy resumen;

  @override
  Widget build(BuildContext context) {
    final par = context.colores.tarjetaMedia;
    final media = resumen.media;
    return TarjetaTonal(
      par: par,
      icono: Symbols.trending_up_rounded,
      etiqueta: 'Tu media',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            media == null ? '—' : numero(media),
            style: numeroGrande(context).copyWith(color: par.texto),
          ),
          const SizedBox(height: 12),
          BarraProgreso(
            valor: resumen.progresoMedia,
            color: par.texto,
            fondo: par.texto.withValues(alpha: 0.18),
          ),
          const SizedBox(height: 8),
          Text(
            media == null
                ? 'Añade tus notas'
                : resumen.mediaObjetivo == null
                    ? 'Media del curso'
                    : 'Objetivo ${numero(resumen.mediaObjetivo!)}',
            style: context.textos.bodySmall!.copyWith(color: par.texto),
          ),
        ],
      ),
    );
  }
}

/// Cuenta atrás del próximo examen (color de la tarjeta de exámenes).
/// Al tocarla se abre el calendario de exámenes (Semana → Exámenes).
class TarjetaProximoExamen extends ConsumerWidget {
  const TarjetaProximoExamen({super.key, required this.proximo});

  final ProximoExamen? proximo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final par = context.colores.tarjetaExamenes;
    final p = proximo;
    final grande = context.textos.displaySmall!.copyWith(color: par.texto, height: 1);
    return TarjetaTonal(
      par: par,
      adorno: 4,
      icono: Symbols.event_upcoming_rounded,
      etiqueta: p?.examen.tipo == TipoTarea.entrega ? 'Próxima entrega' : 'Próximo examen',
      onTap: () => abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.examenes),
      child: p == null
          ? Text('Nada a la vista', style: context.textos.titleMedium!.copyWith(color: par.texto))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // En media tarjeta y con letra grande, "Mañana" se partía en dos: se encoge un poco.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: switch (p.dias) {
                    0 => Text('Hoy', style: grande),
                    1 => Text('Mañana', style: grande.copyWith(fontSize: 30)),
                    final d => Text.rich(TextSpan(children: [
                        TextSpan(text: '$d', style: grande),
                        TextSpan(
                          text: ' días',
                          style: context.textos.titleMedium!.copyWith(color: par.texto),
                        ),
                      ])),
                  },
                ),
                const SizedBox(height: 10),
                Text(
                  p.asignatura?.nombre ?? p.examen.titulo,
                  style: context.textos.bodyLarge!.copyWith(color: par.texto, fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  p.examen.detalle ?? (p.asignatura == null ? p.examen.tipo.nombre : p.examen.titulo),
                  style: context.textos.bodySmall!.copyWith(color: par.texto),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
    );
  }
}

/// "Estudio de hoy": minutos estudiados frente al objetivo del día, con un
/// botón para empezar un Pomodoro.
class TarjetaObjetivoEstudio extends ConsumerWidget {
  const TarjetaObjetivoEstudio({super.key, this.compacta = false});

  /// En baldosa, para el bento de Hoy (dentro de una FilaBento).
  final bool compacta;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // El de siempre más los minutos de castigo del bloqueador (si hoy hay).
    final objetivo = ref.watch(objetivoHoyProvider);
    if (objetivo <= 0) return const SizedBox.shrink();
    final castigo = ref.watch(castigoHoyProvider);
    final minutos = ref.watch(estadisticasProvider).minutosHoy;
    final c = context.colores;
    final cumplido = minutos >= objetivo;

    if (compacta) {
      return Tarjeta(
        radio: Radios.tarjetaPequena,
        padding: const EdgeInsets.all(16),
        abre: () => const PomodoroPage(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: EtiquetaTarjeta(
                    icono: cumplido ? Symbols.emoji_events_rounded : Symbols.timer_rounded,
                    texto: cumplido ? '¡Cumplido!' : 'Estudio',
                    color: cumplido ? c.acentoTexto : c.textoSecundario,
                  ),
                ),
                Semantics(
                  label: 'Empezar Pomodoro',
                  child: IconoEnForma(
                    icono: Symbols.play_arrow_rounded,
                    color: c.sobreAcento,
                    fondo: c.acento,
                    tamano: 40,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(minutosTexto(minutos), style: numeroGrande(context).copyWith(fontSize: 30)),
            ),
            Text(
              castigo > 0 ? 'de ${minutosTexto(objetivo)} (+$castigo de castigo)' : 'de ${minutosTexto(objetivo)} hoy',
              style: context.textos.labelLarge!.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 10),
            BarraProgreso(valor: minutos / objetivo, color: c.acento, fondo: c.superficie2),
          ],
        ),
      );
    }

    return Tarjeta(
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 14),
      abre: () => const PomodoroPage(),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EtiquetaTarjeta(
                  icono: cumplido ? Symbols.emoji_events_rounded : Symbols.timer_rounded,
                  texto: cumplido ? '¡Objetivo de estudio cumplido!' : 'Estudio de hoy',
                  color: cumplido ? c.acentoTexto : c.textoSecundario,
                ),
                const SizedBox(height: 8),
                Text(
                  '${minutosTexto(minutos)} de ${minutosTexto(objetivo)}${castigo > 0 ? ' · +$castigo de castigo' : ''}',
                  style: context.textos.titleMedium,
                ),
                const SizedBox(height: 8),
                BarraProgreso(valor: minutos / objetivo, color: c.acento, fondo: c.superficie2),
              ],
            ),
          ),
          const SizedBox(width: 14),
          IconButton.filled(
            tooltip: 'Empezar Pomodoro',
            iconSize: 28,
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PomodoroPage())),
            icon: const Icon(Symbols.play_arrow_rounded, fill: 1),
          ),
        ],
      ),
    );
  }
}

