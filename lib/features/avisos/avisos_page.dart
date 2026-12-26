import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../habitos/habitos_provider.dart' show habitosEnGlaux;
import '../../comunes/componentes.dart';
import '../../core/avisos.dart';
import '../../core/formato.dart';
import '../../core/plataforma.dart';
import '../pomodoro/alarma_page.dart';
import '../../theme/colores_comfy.dart';
import 'planificador.dart';
import '../../comunes/selector_hora.dart';

/// ¿Tiene la app permiso para mostrar notificaciones? (Se vuelve a mirar al abrir Avisos.)
final permisoAvisosProvider = FutureProvider<bool>((ref) => ref.watch(avisosProvider).tienePermiso());

/// ¿Puede la alarma del Pomodoro salir a pantalla completa con el móvil bloqueado?
final pantallaCompletaProvider = FutureProvider<bool>((ref) => ref.watch(avisosProvider).puedePantallaCompleta());

/// Ajustes → Avisos: qué notificaciones quieres y a qué hora.
class AvisosPage extends ConsumerWidget {
  const AvisosPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(ajustesAvisosProvider);
    final notificador = ref.read(ajustesAvisosProvider.notifier);
    final permiso = ref.watch(permisoAvisosProvider).value ?? true;
    final pantallaCompleta = ref.watch(pantallaCompletaProvider).value ?? true;
    final plan = ref.watch(planAvisosProvider);
    final c = context.colores;

    Future<void> elegirHoraAvisos() async {
      final m = await elegirHora(
        context,
        inicial: a.horaTarde,
        titulo: '¿A qué hora te aviso?',
        atajos: const [18 * 60, 19 * 60, 20 * 60, 21 * 60],
      );
      if (m != null) notificador.cambiar(a.copyWith(horaTarde: m));
    }

    Future<void> probarAlarma() async {
      // Sin avisos del sistema (en el ordenador): la pantalla de la alarma con su campana.
      if (!esMovil || ref.read(avisosProvider) is ServicioAvisosNulo) return abrirAlarma(context, prueba: true);
      final mensajero = ScaffoldMessenger.of(context);
      await ref.read(avisosProvider).probarAlarma();
      mensajero
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Sonará en 10 segundos. Bloquea el móvil para ver cómo sale.')));
      // Si sigues en la app, la alarma sale aquí dentro.
      await Future<void>.delayed(const Duration(seconds: 10));
      if (context.mounted && WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
        abrirAlarma(context, prueba: true);
      }
    }

    Widget interruptor(IconData icono, String titulo, String texto, bool valor, ValueChanged<bool>? cambiar) {
      return SwitchListTile(
        secondary: Icon(icono),
        title: Text(titulo),
        subtitle: Text(texto),
        value: valor,
        onChanged: cambiar,
      );
    }

    final proximo = plan.where((x) => x.cuando.isAfter(DateTime.now())).firstOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Avisos')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (!permiso) ...[
            Tarjeta(
              color: c.tarjetaClases.fondo,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Los avisos están desactivados',
                    style: context.textos.titleMedium!.copyWith(color: c.tarjetaClases.texto),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Dale permiso a Glaux para mostrar notificaciones.',
                    style: context.textos.bodyMedium!.copyWith(color: c.tarjetaClases.texto),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    // En oscuro sobre el olivo de la tarjeta.
                    style: FilledButton.styleFrom(backgroundColor: c.tarjetaClases.texto, foregroundColor: c.tarjetaClases.fondo),
                    onPressed: () async {
                      await ref.read(avisosProvider).pedirPermiso();
                      ref.invalidate(permisoAvisosProvider);
                    },
                    child: const Text('Activar avisos'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          Tarjeta(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                interruptor(Symbols.quiz_rounded, 'Exámenes y entregas',
                    'Exámenes 3 días antes y el día antes; entregas el día antes', a.examenes,
                    (v) => notificador.cambiar(a.copyWith(examenes: v))),
                interruptor(Symbols.checklist_rounded, 'Lo que tienes para mañana',
                    'Deberes, estudiar y cosas que llevar', a.manana, (v) => notificador.cambiar(a.copyWith(manana: v))),
                ListTile(
                  leading: const Icon(Symbols.schedule_rounded),
                  title: const Text('Hora de estos avisos'),
                  subtitle: const Text('La tarde de antes'),
                  trailing: Text(hora(a.horaTarde), style: context.textos.titleMedium),
                  onTap: elegirHoraAvisos,
                ),
                interruptor(Symbols.cached_rounded, 'Repasos del temario',
                    'Los temas que toca repasar, a la misma hora', a.repasos,
                    (v) => notificador.cambiar(a.copyWith(repasos: v))),
                interruptor(Symbols.warning_rounded, 'Asignaturas en peligro',
                    'Los domingos, si alguna va por debajo de 5', a.peligro,
                    (v) => notificador.cambiar(a.copyWith(peligro: v))),
                // Los avisos de los hábitos los da Kosmia.
                if (habitosEnGlaux)
                  interruptor(Symbols.local_fire_department_rounded, 'Hábitos',
                      'A su hora, si les has puesto hora y aviso', a.habitos, (v) => notificador.cambiar(a.copyWith(habitos: v))),
                interruptor(Symbols.timer_rounded, 'Pomodoro', 'Cuenta atrás y aviso al acabar cada fase', a.pomodoro,
                    (v) => notificador.cambiar(a.copyWith(pomodoro: v))),
                interruptor(
                  Symbols.alarm_rounded,
                  'Alarma al acabar cada fase',
                  'Suena como un despertador hasta que la paras, aunque el móvil esté en silencio o bloqueado',
                  a.pomodoro && a.alarmaPomodoro,
                  a.pomodoro ? (v) => notificador.cambiar(a.copyWith(alarmaPomodoro: v)) : null,
                ),
                interruptor(Symbols.push_pin_rounded, 'Clase de ahora en la barra',
                    'Una notificación fija con la clase de ahora y la siguiente, solo en horario de clase', a.claseFija,
                    (v) => notificador.cambiar(a.copyWith(claseFija: v))),
              ],
            ),
          ),
          if (permiso && !pantallaCompleta && a.pomodoro && a.alarmaPomodoro) ...[
            const SizedBox(height: 16),
            Tarjeta(
              color: c.tarjetaClases.fondo,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'La alarma no puede salir con el móvil bloqueado',
                    style: context.textos.titleMedium!.copyWith(color: c.tarjetaClases.texto),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Sonará igual, pero para que se encienda la pantalla con los botones de pararla, '
                    'Android pide un permiso más.',
                    style: context.textos.bodyMedium!.copyWith(color: c.tarjetaClases.texto),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    // En oscuro sobre el olivo de la tarjeta.
                    style: FilledButton.styleFrom(backgroundColor: c.tarjetaClases.texto, foregroundColor: c.tarjetaClases.fondo),
                    onPressed: () async {
                      await ref.read(avisosProvider).pedirPantallaCompleta();
                      ref.invalidate(pantallaCompletaProvider);
                    },
                    child: const Text('Dar permiso'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 16),
          Text(
            proximo == null
                ? 'Ahora mismo no hay ningún aviso programado.'
                : 'Próximo aviso: ${proximo.titulo} (${fechaRelativa(soloFecha(proximo.cuando), soloFecha(DateTime.now()))} '
                    'a las ${hora(proximo.cuando.hour * 60 + proximo.cuando.minute)}). '
                    'Hay ${plan.length} programados para las próximas semanas.',
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: () => ref.read(avisosProvider).probar(),
                icon: const Icon(Symbols.notifications_active_rounded),
                label: const Text('Probar un aviso'),
              ),
              if (a.pomodoro && a.alarmaPomodoro)
                OutlinedButton.icon(
                  onPressed: probarAlarma,
                  icon: const Icon(Symbols.alarm_rounded),
                  label: const Text('Probar la alarma'),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
