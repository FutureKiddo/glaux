import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/compartir.dart';
import '../../core/formato.dart';
import '../../theme/colores_comfy.dart';
import '../avisos/planificador.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import 'examenes_provider.dart';
import 'modelos.dart';
import '../../core/plataforma.dart';

const _emojis = {
  TipoTarea.examen: '📝',
  TipoTarea.entrega: '📤',
  TipoTarea.tarea: '✏️',
  TipoTarea.estudio: '📖',
  TipoTarea.otro: '📌',
};

/// El mensaje de la semana para el grupo de clase (con el formato de WhatsApp:
/// *negrita*). Incluye todo lo que tiene fecha entre el lunes y el domingo.
String resumenSemana({required List<Tarea> tareas, required Horario horario, required DateTime lunes}) {
  final domingo = DateTime(lunes.year, lunes.month, lunes.day + 6);
  final viernes = DateTime(lunes.year, lunes.month, lunes.day + 4);
  final deLaSemana = tareas
      .where((t) => t.fecha != null && !t.fecha!.isBefore(lunes) && !t.fecha!.isAfter(domingo))
      .toList()
    ..sort((a, b) {
      final f = a.fecha!.compareTo(b.fecha!);
      return f != 0 ? f : a.tipo.index.compareTo(b.tipo.index);
    });
  final mismoMes = lunes.month == viernes.month;
  final titulo = mismoMes
      ? 'Semana del ${lunes.day} al ${viernes.day} de ${DateFormat('MMMM', kLocale).format(lunes)}'
      : 'Semana del ${lunes.day} de ${DateFormat('MMMM', kLocale).format(lunes)} '
          'al ${viernes.day} de ${DateFormat('MMMM', kLocale).format(viernes)}';
  final b = StringBuffer('*📚 $titulo*\n');
  if (deLaSemana.isEmpty) {
    b.write('\nNada apuntado esta semana. 🎉');
    return b.toString();
  }
  DateTime? diaActual;
  for (final t in deLaSemana) {
    if (t.fecha != diaActual) {
      diaActual = t.fecha;
      b.write('\n*${capitalizar(DateFormat("EEEE d", kLocale).format(t.fecha!))}*\n');
    }
    final asignatura = horario.asignaturas.where((a) => a.id == t.asignaturaId).firstOrNull?.nombre;
    final extra = [?asignatura, ?t.detalle].join(' · ');
    b.write('${_emojis[t.tipo]} ${t.titulo}${extra.isEmpty ? '' : ' ($extra)'}\n');
  }
  return b.toString().trimRight();
}

/// Semana › ⋮ › Resumen para el grupo.
class ResumenSemanaPage extends ConsumerStatefulWidget {
  const ResumenSemanaPage({super.key});

  @override
  ConsumerState<ResumenSemanaPage> createState() => _ResumenSemanaPageState();
}

class _ResumenSemanaPageState extends ConsumerState<ResumenSemanaPage> {
  /// 0 = esta semana, 1 = la que viene.
  int _semana = 0;

  @override
  Widget build(BuildContext context) {
    final hoy = ref.watch(hoyProvider);
    final c = context.colores;
    // El fin de semana, "esta semana" ya es la que empieza el lunes.
    final base = hoy.weekday >= 6 ? DateTime(hoy.year, hoy.month, hoy.day + 7) : hoy;
    final lunes = DateTime(base.year, base.month, base.day - (base.weekday - 1) + 7 * _semana);
    final texto = resumenSemana(tareas: ref.watch(tareasProvider), horario: ref.watch(horarioProvider), lunes: lunes);

    return Scaffold(
      appBar: AppBar(title: const Text('Resumen para el grupo')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Lo que tienes apuntado, listo para mandar al grupo de clase.',
            style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(value: 0, label: Text(hoy.weekday >= 6 ? 'La que empieza' : 'Esta semana')),
                const ButtonSegment(value: 1, label: Text('La siguiente')),
              ],
              selected: {_semana},
              onSelectionChanged: (s) => setState(() => _semana = s.first),
            ),
          ),
          const SizedBox(height: 14),
          Tarjeta(
            child: SelectableText(texto, style: context.textos.bodyMedium!.copyWith(height: 1.5)),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    await Clipboard.setData(ClipboardData(text: texto));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Copiado. Pégalo en el grupo de WhatsApp.')),
                      );
                    }
                  },
                  icon: const Icon(Symbols.content_copy_rounded),
                  label: const Text('Copiar'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () async {
                    await ref.read(compartirProvider).compartirTexto(texto, titulo: 'Mandar el resumen');
                    if (esEscritorio && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Copiado: pégalo en WhatsApp Web o donde quieras.')),
                      );
                    }
                  },
                  icon: const Icon(Symbols.share_rounded),
                  label: const Text('Compartir'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
