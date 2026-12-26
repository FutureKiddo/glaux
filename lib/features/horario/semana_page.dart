import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/expresivo.dart';

import '../../theme/colores_comfy.dart';
import '../examenes/cuenta_atras.dart';
import '../examenes/resumen_semana.dart';
import '../examenes/vista_examenes.dart';
import '../examenes/vista_tareas.dart';
import '../habitos/habitos_provider.dart' show habitosEnGlaux;
import '../habitos/vista_habitos.dart';
import 'asignaturas_page.dart';
import 'compartir_horario.dart';
import 'dias_sin_clase_page.dart';
import 'jornada_page.dart';
import 'vista_horario.dart';
import 'foto_horario_page.dart';
import '../../core/plataforma.dart';

enum VistaSemana { horario, tareas, examenes, habitos }

class VistaSemanaNotifier extends Notifier<VistaSemana> {
  @override
  VistaSemana build() => VistaSemana.horario;

  // Los hábitos viven en Kosmia: quien pida esa vista (un atajo, un aviso viejo) ve el horario.
  void ir(VistaSemana vista) => state = vista == VistaSemana.habitos && !habitosEnGlaux ? VistaSemana.horario : vista;
}

/// Qué se ve en la pestaña Semana (Hoy, los avisos y los widgets pueden pedir
/// que se abra en Tareas, Exámenes o Hábitos).
final vistaSemanaProvider = NotifierProvider<VistaSemanaNotifier, VistaSemana>(VistaSemanaNotifier.new);

/// Pestaña "Semana": el horario, las tareas, el calendario de exámenes y los hábitos.
class SemanaPage extends ConsumerWidget {
  const SemanaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final vista = ref.watch(vistaSemanaProvider);

    void abrir(Widget pagina) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => pagina));

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 8, 12),
            child: Row(
              children: [
                Expanded(child: Text('Semana', style: textoGrande(context).copyWith(fontSize: 30))),
                PopupMenuButton<String>(
                  tooltip: 'Más opciones',
                  icon: const Icon(Symbols.more_vert_rounded),
                  onSelected: (opcion) => switch (opcion) {
                    'asignaturas' => abrir(const AsignaturasPage()),
                    'jornada' => abrir(const JornadaPage()),
                    'dias' => abrir(const DiasSinClasePage()),
                    'cuenta' => mostrarEditorCuentaAtras(context, ref),
                    'resumen' => abrir(const ResumenSemanaPage()),
                    'imagen' => abrir(const ImagenHorarioPage()),
                    'qr' => abrir(const QrHorarioPage()),
                    'escanear' => abrir(const EscanearHorarioPage()),
                    'foto' => abrir(const FotoHorarioPage()),
                    _ => null,
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(value: 'asignaturas', child: _Opcion(Symbols.palette_rounded, 'Asignaturas')),
                    PopupMenuItem(value: 'jornada', child: _Opcion(Symbols.schedule_rounded, 'Horas y recreos')),
                    PopupMenuItem(value: 'dias', child: _Opcion(Symbols.event_busy_rounded, 'Días sin clase')),
                    PopupMenuItem(value: 'cuenta', child: _Opcion(Symbols.flag_rounded, 'Cuenta atrás (EBAU)')),
                    PopupMenuItem(value: 'resumen', child: _Opcion(Symbols.forum_rounded, 'Resumen para el grupo')),
                    PopupMenuItem(value: 'imagen', child: _Opcion(Symbols.wallpaper_rounded, 'Horario como imagen')),
                    PopupMenuItem(value: 'qr', child: _Opcion(Symbols.qr_code_2_rounded, 'Pasar mi horario (QR)')),
                    // En el ordenador no hay cámara.
                    if (tieneCamara) ...const [
                      PopupMenuItem(value: 'escanear', child: _Opcion(Symbols.qr_code_scanner_rounded, 'Recibir un horario')),
                      PopupMenuItem(value: 'foto', child: _Opcion(Symbols.document_scanner_rounded, 'Horario desde una foto')),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<VistaSemana>(
                showSelectedIcon: false,
                // Sin iconos y con la letra un poco más pequeña: así caben los cuatro en un móvil estrecho.
                style: SegmentedButton.styleFrom(
                  textStyle: context.textos.labelLarge!.copyWith(fontSize: 13),
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                ),
                segments: const [
                  ButtonSegment(value: VistaSemana.horario, label: Text('Horario')),
                  ButtonSegment(value: VistaSemana.tareas, label: Text('Tareas')),
                  ButtonSegment(value: VistaSemana.examenes, label: Text('Exámenes')),
                  if (habitosEnGlaux) ButtonSegment(value: VistaSemana.habitos, label: Text('Hábitos')),
                ],
                selected: {vista},
                onSelectionChanged: (s) => ref.read(vistaSemanaProvider.notifier).ir(s.first),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: switch (vista) {
                VistaSemana.horario => const VistaHorario(key: ValueKey('horario')),
                VistaSemana.tareas => const VistaTareas(key: ValueKey('tareas')),
                VistaSemana.examenes => const VistaExamenes(key: ValueKey('examenes')),
                VistaSemana.habitos => const VistaHabitos(key: ValueKey('habitos')),
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _Opcion extends StatelessWidget {
  const _Opcion(this.icono, this.texto);

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icono, size: 20, color: context.colores.textoSecundario),
        const SizedBox(width: 12),
        Flexible(child: Text(texto, overflow: TextOverflow.ellipsis)),
      ],
    );
  }
}
