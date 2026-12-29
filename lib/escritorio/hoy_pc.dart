// Hoy en el ordenador, en tres columnas: a la izquierda lo de ahora (el siguiente bloque, la
// cartera, tus 3 de hoy); en el centro, «Tu día» entero con la raya de ahora; a la derecha, lo
// próximo y las tareas. Con la ventana más estrecha, en dos (lo de ahora y lo próximo juntos).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../comunes/glaux.dart';
import '../core/formato.dart';
import '../features/avisos/planificador.dart' show hoyProvider;
import '../features/examenes/editor_tarea.dart';
import '../features/horario/semana_page.dart' show VistaSemana;
import '../features/hoy/hoy_g_provider.dart';
import '../features/hoy/hoy_page.dart';
import '../features/hoy/resumen_hoy.dart';
import '../features/hoy/tu_dia_page.dart';
import '../navegacion.dart';
import '../theme/colores_comfy.dart';
import '../theme/marmol.dart';
import 'paleta.dart';
import 'pc.dart';

class HoyPc extends ConsumerWidget {
  const HoyPc({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = ref.watch(resumenHoyProvider);
    // Sin la lista de lo que viene: ya está en «Tu día», en el centro.
    final partes = partesHoy(context, ref, conSiguientes: false);
    final racha = ref.watch(rachaEstudioProvider);
    final cuenta = r.cuentaAtras;
    final ahora = r.ahora;

    return LayoutBuilder(
      builder: (context, caja) {
        final tres = caja.maxWidth >= kAnchoPcTres;
        final cabecera = CabeceraPc(
          encima: '${capitalizar(fechaLarga(ahora))} · ${hora(ahora.hour * 60 + ahora.minute)}',
          titulo: r.saludo,
          debajo: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (racha > 0)
                EtiquetaPc(
                  icono: Symbols.local_fire_department_rounded,
                  texto: racha == 1 ? '1 día seguido' : '$racha días seguidos',
                  color: Marmol.olivo,
                ),
              if (cuenta != null)
                EtiquetaPc(
                  icono: Symbols.flag_rounded,
                  texto: switch (r.diasCuentaAtras!) {
                    0 => '${cuenta.nombre} es hoy',
                    1 => '${cuenta.nombre} es mañana',
                    final d => '${cuenta.nombre} en $d días',
                  },
                ),
            ],
          ),
          acciones: [
            SizedBox(width: tres ? 380 : 280, child: const BuscadorPc()),
            BotonPc(
              texto: 'Nueva tarea',
              icono: Symbols.add_rounded,
              tecla: 'Ctrl N',
              alTocar: () => mostrarEditorTarea(context),
            ),
          ],
        );
        // Lo de ahora (con los avisos de arriba) y lo próximo.
        final ahoraCol = [...partes.avisos, ...partes.arriba];
        final columnas = tres
            ? [
                Expanded(flex: 10, child: ColumnaPc(children: ahoraCol)),
                const SizedBox(width: 18),
                const Expanded(flex: 9, child: _TuDia()),
                const SizedBox(width: 18),
                Expanded(flex: 10, child: ColumnaPc(children: [...partes.abajo, const _Atajos()])),
              ]
            : [
                Expanded(child: ColumnaPc(children: [...ahoraCol, const SizedBox(height: 12), ...partes.abajo, const _Atajos()])),
                const SizedBox(width: 18),
                const Expanded(child: _TuDia()),
              ];
        return Padding(
          padding: const EdgeInsets.fromLTRB(28, 18, 28, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              cabecera,
              const SizedBox(height: 20),
              Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: columnas)),
            ],
          ),
        );
      },
    );
  }
}

/// «Tu día»: la línea de hoy (las clases, los bloques, lo libre y la raya de ahora).
class _TuDia extends ConsumerWidget {
  const _TuDia();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hoy = ref.watch(hoyProvider);
    final linea = ref.watch(lineaDelDiaProvider(hoy));
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: PanelG(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 10, 4),
              child: Row(
                children: [
                  Expanded(child: Text('Tu día', style: tituloG(context, 21))),
                  Flexible(child: EtiquetaG(linea.resumen)),
                  const SizedBox(width: 6),
                  BotonRedondoG(
                    icono: Symbols.open_in_full_rounded,
                    pista: 'Abrir Tu día (la semana, día a día)',
                    tamano: 34,
                    fondo: Marmol.panel2,
                    alTocar: () => abrirPaginaG<void>(context, ref, TuDiaPage(dia: hoy)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(child: LineaDeUnDia(dia: hoy)),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 6, 14, 0),
              child: Row(
                children: [
                  BotonPc(
                    texto: 'Añadir bloque',
                    icono: Symbols.add_rounded,
                    estilo: EstiloBotonPc.gris,
                    alto: 40,
                    alTocar: () => editarBloque(context, ref, dia: hoy),
                  ),
                  const Spacer(),
                  BotonRedondoG(
                    icono: Symbols.calendar_month_rounded,
                    pista: 'La semana',
                    tamano: 40,
                    fondo: Marmol.panel2,
                    alTocar: () => abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.horario),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Los atajos, en pequeño (para quien no los conozca).
class _Atajos extends StatelessWidget {
  const _Atajos();

  @override
  Widget build(BuildContext context) {
    Widget atajo(String tecla, String texto) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [TeclaPc(tecla), const SizedBox(width: 6), EtiquetaG(texto)],
    );
    return Padding(
      padding: const EdgeInsets.only(top: 18, left: 4),
      child: Wrap(
        spacing: 16,
        runSpacing: 8,
        children: [
          EtiquetaG('Clic derecho en una tarea: sus opciones', color: context.colores.textoSecundario),
          atajo('Ctrl K', 'buscar'),
          atajo('Ctrl N', 'nueva tarea'),
          atajo('Ctrl P', 'Pomodoro'),
          atajo('F11', 'pantalla completa'),
        ],
      ),
    );
  }
}
