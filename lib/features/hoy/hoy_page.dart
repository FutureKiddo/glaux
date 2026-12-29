import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../escritorio/marco.dart' show ConBarraLateral;
import '../../comunes/animaciones.dart';
import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../theme/colores_comfy.dart';
import '../examenes/dia_examen.dart';
import '../examenes/examenes_provider.dart';
import '../examenes/modelos.dart';
import '../examenes/tarjetas_examen.dart';
import '../examenes/vista_examenes.dart';
import '../horario/horario_provider.dart';
import 'hub_hoy.dart';
import 'hoy_g_provider.dart';
import 'inicio_g.dart';
import 'resumen_hoy.dart';
import '../progreso/tarjetas_hoy.dart';
import 'widgets/seccion_habitos.dart';
import '../habitos/habitos_provider.dart' show habitosEnGlaux;
import '../habitos/tarjeta_kosmia.dart';
import 'widgets/tarjetas_dia.dart';
import 'widgets/tarjetas_hoy.dart';
import '../horario/actividades.dart';

/// Lo que sale en Hoy, por partes: los avisos de arriba (activar los avisos, llevar los hábitos
/// a Kosmia), lo de ahora (la tarjeta de olivo, la cartera, tus 3) y lo de después (el examen,
/// las tareas...). La portada del móvil y la del ordenador (escritorio/hoy_pc.dart) los colocan
/// cada una a su manera. [conSiguientes]: con la lista de lo que viene (el PC ya tiene «Tu día»).
typedef PartesHoy = ({List<Widget> avisos, List<Widget> arriba, List<Widget> abajo});

PartesHoy partesHoy(BuildContext context, WidgetRef ref, {DateTime? ahoraFijo, bool conSiguientes = true}) {
  final fijo = ahoraFijo;
  final r = fijo == null ? ref.watch(resumenHoyProvider) : ref.watch(resumenParaProvider(fijo));
  const hueco = SizedBox(height: 12);
  final real = ahoraFijo == null; // false en las vistas previas de Ajustes › Colores
  final tareas = ref.watch(tareasProvider);
  final ahora = ref.watch(ahoraProvider);
  final hoy = soloFecha(ahora);
  ref.watch(modoExamenesHastaProvider);
  final modoExamenes = real && ref.watch(modoExamenesProvider);
  final llevar = real && examenParaPreparar(tareas, ahora) != null;
  final queTal = real && examenesSinValorar(tareas, ahora).isNotEmpty;
  // Se vigila para que «No, gracias» quite la tarjeta al momento (y no vuelve en una semana).
  final cerrada = ref.watch(sugerenciaCerradaProvider);
  final sugerir = real &&
      !modoExamenes &&
      examenesProximos(tareas, hoy).length >= 2 &&
      (cerrada == null || diasEntre(cerrada, hoy) >= 7);

  // Extraescolares de hoy que aún no han terminado.
  final minutoAhora = ahora.hour * 60 + ahora.minute;
  final actividadesHoy = [
    for (final a in ref.watch(actividadesProvider))
      if (a.tocaEl(hoy) && a.fin > minutoAhora) a,
  ];
  final sueno = real && tocaPreguntarSueno(ref);
  final bienestar = real && hayBienestarHoy(ref);

  // Lo que ayuda a estudiar (sale en los dos modos).
  final ayudas = [
    if (sueno) ...[hueco, const TarjetaSuenoHoy()],
    if (llevar) ...[hueco, const TarjetaLlevarExamen()],
    if (queTal) ...[hueco, const TarjetaQueTalExamen()],
    if (bienestar) ...[hueco, const TarjetasBienestarHoy()],
  ];
  // Lo grande de arriba (sin horario y sin nada puesto, «Pon tu horario» hace de grande, no un «Día libre» que no es).
  final conHeroe = !r.sinHorario || ref.watch(siguienteBloqueProvider) != null || ref.watch(queTocaProvider) != null;
  final avisos = <Widget>[
    if (real) const TarjetaActivarAvisos(),
    // Los hábitos se fueron a Kosmia: una vez, para llevarlos.
    if (real) const TarjetaHabitosAKosmia(),
  ];

  final List<Widget> arriba;
  final List<Widget> abajo;
  if (modoExamenes) {
    // ---------- Modo exámenes: la misma cabeza y, debajo, solo lo que toca estudiar ----------
    final horario = ref.watch(horarioProvider);
    final estudiar = tareas
        .where((t) =>
            !t.hecha &&
            t.fecha != null &&
            t.tipo != TipoTarea.otro &&
            diasEntre(hoy, t.fecha!) >= 0 &&
            diasEntre(hoy, t.fecha!) <= 14)
        .toList()
      ..sort((a, b) => a.fecha!.compareTo(b.fecha!));
    arriba = [
      const BannerModoExamenes(),
      hueco,
      if (conHeroe) ...[HeroAhora(resumen: r), hueco],
      const FilaCarteraEstudio(),
      ...ayudas,
    ];
    abajo = [
      TituloSeccion('Toca estudiar', extra: estudiar.isEmpty ? null : '${estudiar.length}'),
      if (estudiar.isEmpty)
        Text(
          'Nada pendiente en las próximas dos semanas. ¡A descansar!',
          style: context.textos.bodyMedium!.copyWith(color: context.colores.textoSecundario),
        ),
      for (final t in estudiar) ...[
        FilaCuentaAtras(tarea: t, horario: horario, hoy: hoy),
        const SizedBox(height: 8),
      ],
    ];
  } else {
    // ---------- El inicio de Glaux 2 ----------
    arriba = [
      if (sugerir) ...[const TarjetaSugerirModoExamenes(), hueco],
      if (r.sinHorario) ...[const TarjetaPrimerosPasos(), hueco],
      if (conHeroe) ...[HeroAhora(resumen: r), hueco],
      const FilaCarteraEstudio(),
      hueco,
      if (r.modo == ModoHoy.noche) ...[TarjetaParaEstaNoche(repasos: r.repasos), hueco],
      const PanelTop3(),
    ];
    abajo = [
      const FilaExamenEntregaG(),
      hueco,
      if (r.modo != ModoHoy.noche) ...[const TarjetaTareasHoy(), hueco],
      if (conSiguientes && r.modo != ModoHoy.noche && (r.siguientes.isNotEmpty || r.habitosConHora.isNotEmpty || actividadesHoy.isNotEmpty)) ...[
        const SizedBox(height: 10),
        ListaSiguientes(clases: r.siguientes, habitos: r.habitosConHora, actividades: actividadesHoy),
      ],
      ...ayudas,
      // Los hábitos ya no van aquí: viven en Kosmia (ver habitosEnGlaux).
      if (habitosEnGlaux) ...[const SizedBox(height: 24), SeccionHabitos(resumen: r)],
    ];
  }
  return (avisos: avisos, arriba: arriba, abajo: abajo);
}

/// Hoy: la portada de Glaux (un hub). Cambia según la hora (día o noche).
class HoyPage extends ConsumerWidget {
  const HoyPage({super.key, this.ahoraFijo});

  /// Para las vistas previas: muestra Hoy como si fuera esta hora.
  final DateTime? ahoraFijo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fijo = ahoraFijo;
    final r = fijo == null ? ref.watch(resumenHoyProvider) : ref.watch(resumenParaProvider(fijo));
    const hueco = SizedBox(height: 12);
    final real = ahoraFijo == null; // false en las vistas previas de Ajustes › Colores
    final partes = partesHoy(context, ref, ahoraFijo: ahoraFijo);
    final arriba = [
      CabeceraInicio(resumen: r),
      const SizedBox(height: 22),
      SaludoInicio(resumen: r),
      const SizedBox(height: 18),
      ...partes.avisos,
      ...partes.arriba,
    ];
    final abajo = partes.abajo;
    final relleno = MediaQuery.paddingOf(context).bottom;
    return SafeArea(
      bottom: false,
      child: LayoutBuilder(
        builder: (context, caja) {
          // Tablet u ordenador con sitio: dos columnas (lo de ahora a la izquierda; lo demás, a la derecha).
          final dos = caja.maxWidth >= 820;
          final lista = dos
              ? ListView(
                  padding: EdgeInsets.fromLTRB(28, 20, 28, 28 + relleno),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: escalonar(arriba))),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 66),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: escalonar(abajo)),
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : ListView(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + relleno),
                  children: escalonar([...arriba, hueco, ...abajo]),
                );
          // Con la barra lateral (tablet, PC) las secciones ya están en ella: sin botones abajo.
          if (!real || ConBarraLateral.en(context)) return lista;
          // Móvil tumbado: los botones en columna a la derecha, para no comerse media pantalla.
          if (caja.maxHeight < 560) {
            return Row(
              children: [
                Expanded(child: lista),
                Padding(
                  padding: EdgeInsets.fromLTRB(4, 8, 12 + MediaQuery.paddingOf(context).right, 8 + relleno),
                  child: const Center(child: CirculosAbajo(tamano: 40, vertical: true)),
                ),
              ],
            );
          }
          // Fijos abajo, en su propio sitio: la lista acaba encima de ellos (nada pasa por debajo).
          return Column(
            children: [
              Expanded(child: lista),
              Padding(
                padding: EdgeInsets.fromLTRB(dos ? 120 : 12, 10, dos ? 120 : 12, 10 + relleno),
                child: const CirculosAbajo(),
              ),
            ],
          );
        },
      ),
    );
  }
}
