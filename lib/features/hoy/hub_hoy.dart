// Hoy en Glaux (estilo Mármol): un hub sin barra de abajo. Arriba la fecha, «Hoy» y la
// racha de estudio; después lo de ahora, el próximo examen y la próxima entrega, las
// tareas, el botón grande para estudiar y los accesos a Asignaturas, Semana y Tú.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../comunes/expresivo.dart';
import '../../comunes/glaux.dart';
import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../navegacion.dart';
import '../../theme/colores_comfy.dart';
import '../ajustes/ajustes_page.dart';
import '../avisos/planificador.dart' show hoyProvider;
import '../ecosistema/castigos.dart' show objetivoHoyProvider;
import '../examenes/cuenta_atras.dart';
import '../examenes/editor_tarea.dart';
import '../examenes/examenes_provider.dart';
import '../examenes/modelos.dart';
import '../examenes/pegar_recordatorios_page.dart';
import '../horario/horario_provider.dart';
import '../horario/semana_page.dart' show VistaSemana;
import '../pomodoro/pomodoro_page.dart';
import '../pomodoro/pomodoro_provider.dart';
import '../progreso/bienestar.dart' show minutosPorDia, todasSesionesProvider;
import '../progreso/modelos.dart' show rachaDias;
import '../progreso/progreso_page.dart';
import 'resumen_hoy.dart';
import '../../escritorio/menu_tarea.dart' show mostrarMenuTarea;
import '../../escritorio/pc.dart' show clicDerechoPc;

/// Texto pequeño en mayúsculas que encabeza las tarjetas («AHORA · 10:20 – 11:15»).
class EtiquetaMarmol extends StatelessWidget {
  const EtiquetaMarmol(this.texto, {super.key, this.color});

  final String texto;
  final Color? color;

  @override
  Widget build(BuildContext context) => Text(
    texto.toUpperCase(),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: context.textos.labelSmall!.copyWith(
      color: color ?? context.colores.textoSecundario,
      letterSpacing: 1.1,
      fontWeight: FontWeight.w600,
    ),
  );
}

/// Barra de progreso recta y fina (blanca sobre gris), como en la maqueta.
class BarraMarmol extends StatelessWidget {
  const BarraMarmol({super.key, required this.valor, this.color});

  final double valor;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.colores.acento;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: valor.clamp(0.0, 1.0)),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => ClipRRect(
        borderRadius: BorderRadius.circular(3),
        child: LinearProgressIndicator(value: v, minHeight: 5, color: c, backgroundColor: c.withValues(alpha: 0.12)),
      ),
    );
  }
}

// ---------------------------------------------------------------- cabecera

/// La fecha pequeña, «Hoy» muy grande y, a la derecha, la racha y los ajustes.
class CabeceraHub extends ConsumerWidget {
  const CabeceraHub({super.key, required this.resumen});

  final ResumenHoy resumen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final cuenta = resumen.cuentaAtras;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                capitalizar(fechaLarga(resumen.ahora)),
                style: context.textos.labelLarge!.copyWith(color: c.textoSecundario),
              ),
              Text('Hoy', style: textoGrande(context).copyWith(fontSize: 46, height: 1.1, letterSpacing: -1.6)),
              if (cuenta != null) ...[
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () => mostrarEditorCuentaAtras(context, ref),
                  child: Pildora(
                    icono: Symbols.flag_rounded,
                    fondo: c.superficie,
                    texto: switch (resumen.diasCuentaAtras!) {
                      0 => '${cuenta.nombre} es hoy',
                      1 => '${cuenta.nombre} es mañana',
                      final d => '${cuenta.nombre} · faltan $d días',
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _Racha(),
              const SizedBox(width: 8),
              _BotonRedondo(
                icono: Symbols.settings_rounded,
                pista: 'Ajustes',
                alTocar: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const AjustesPage())),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Días seguidos estudiando (la llama). Al tocarla, tu progreso.
class _Racha extends ConsumerWidget {
  const _Racha();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final dias = rachaDias(minutosPorDia(ref.watch(todasSesionesProvider)).keys.toSet(), ref.watch(hoyProvider));
    return Tooltip(
      message: dias == 1 ? '1 día seguido estudiando' : '$dias días seguidos estudiando',
      child: Pulsable(
        escala: 0.92,
        child: Material(
          color: c.superficie,
          shape: const StadiumBorder(),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ProgresoPage())),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Symbols.local_fire_department_rounded, size: 18, fill: dias > 0 ? 1 : 0, color: c.texto),
                  const SizedBox(width: 4),
                  Text('$dias', style: context.textos.titleSmall),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Círculo gris con un icono (los ajustes, en la cabecera).
class _BotonRedondo extends StatelessWidget {
  const _BotonRedondo({required this.icono, required this.pista, required this.alTocar});

  final IconData icono;
  final String pista;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: pista,
    child: Pulsable(
      escala: 0.9,
      child: Material(
        color: context.colores.superficie,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: SizedBox(width: 42, height: 42, child: Icon(icono, size: 21, color: context.colores.texto)),
        ),
      ),
    ),
  );
}

// ---------------------------------------------------------------- ahora

/// Lo que pasa ahora en el insti: la clase (con lo que queda), el recreo, la siguiente...
class TarjetaAhora extends StatelessWidget {
  const TarjetaAhora({super.key, required this.resumen});

  final ResumenHoy resumen;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final par = c.tarjetaClases;
    final minutoAhora = resumen.ahora.hour * 60 + resumen.ahora.minute;
    final inicio = resumen.proximoInicio;
    final proximoDia = inicio == null
        ? null
        : '${capitalizar(inicio.cuando)} empiezas con ${inicio.primera.asignatura.nombre} '
              'a las ${hora(inicio.primera.clase.inicio)}.';
    String juntar(List<String?> partes) => partes.whereType<String>().where((p) => p.isNotEmpty).join(' · ');

    final (
      String etiqueta,
      String titulo,
      String? detalle,
      double? progreso,
      String? colorId,
    ) = switch (resumen.estado) {
      EnClase(:final actual, :final progreso) => (
        'Ahora · ${hora(actual.clase.inicio)} – ${hora(actual.clase.fin)}',
        actual.asignatura.nombre,
        juntar([actual.clase.aula, 'quedan ${actual.clase.fin - minutoAhora} min']),
        progreso,
        actual.asignatura.colorId,
      ),
      EnRecreo(:final recreo) => (
        'Recreo · hasta las ${hora(recreo.fin)}',
        'Toca descansar',
        'Vuelves a clase a las ${hora(recreo.fin)}.',
        null,
        null,
      ),
      AntesDeClase(:final siguiente, :final primeraDelDia) => (
        '${primeraDelDia ? 'Hoy empiezas' : 'Siguiente'} · ${hora(siguiente.clase.inicio)}',
        siguiente.asignatura.nombre,
        juntar([
          siguiente.clase.aula,
          if (siguiente.clase.inicio - minutoAhora <= 120) 'empieza en ${siguiente.clase.inicio - minutoAhora} min',
        ]),
        null,
        siguiente.asignatura.colorId,
      ),
      ClasesTerminadas() => ('Clases terminadas', 'Has terminado por hoy', proximoDia, null, null),
      SinClaseHoy() => ('Hoy no hay clase', 'Día libre', proximoDia, null, null),
    };

    return SizedBox(
      width: double.infinity,
      child: Tarjeta(
        color: par.fondo,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (colorId != null) ...[PuntoAsignatura(colorId, tamano: 8), const SizedBox(width: 8)],
                Flexible(child: EtiquetaMarmol(etiqueta, color: par.texto.withValues(alpha: 0.8))),
              ],
            ),
            const SizedBox(height: 6),
            Text(titulo, style: textoGrande(context).copyWith(fontSize: 32, color: par.texto)),
            if (detalle != null && detalle.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(detalle, style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario)),
            ],
            if (progreso != null) ...[const SizedBox(height: 16), BarraMarmol(valor: progreso)],
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- examen y entrega

/// Tarjeta pequeña: etiqueta, título y cuándo.
class MiniTarjeta extends StatelessWidget {
  const MiniTarjeta({
    super.key,
    required this.etiqueta,
    required this.titulo,
    this.detalle,
    this.colorId,
    this.alTocar,
  });

  final String etiqueta;
  final String titulo;
  final String? detalle;
  final String? colorId;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      onTap: alTocar,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (colorId != null) ...[PuntoAsignatura(colorId!, tamano: 7), const SizedBox(width: 6)],
              Flexible(child: EtiquetaMarmol(etiqueta)),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            titulo,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: context.textos.titleMedium!.copyWith(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          if (detalle != null) ...[
            const SizedBox(height: 2),
            Text(
              detalle!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
          ],
        ],
      ),
    );
  }
}

/// El próximo examen y la próxima entrega, uno al lado del otro.
class FilaExamenEntrega extends ConsumerWidget {
  const FilaExamenEntrega({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tareas = ref.watch(tareasProvider);
    final hoy = ref.watch(hoyProvider);
    final horario = ref.watch(horarioProvider);
    Tarea? proxima(TipoTarea tipo) {
      final lista = [
        for (final t in tareas)
          if (!t.hecha && t.tipo == tipo && t.fecha != null && diasEntre(hoy, t.fecha!) >= 0) t,
      ]..sort((a, b) => a.fecha!.compareTo(b.fecha!));
      return lista.firstOrNull;
    }

    Widget mini(TipoTarea tipo, VistaSemana vista, String vacio) {
      final t = proxima(tipo);
      final asignatura = t?.asignaturaId == null
          ? null
          : horario.asignaturas.where((a) => a.id == t!.asignaturaId).firstOrNull;
      return MiniTarjeta(
        etiqueta: tipo.nombre,
        titulo: t == null ? vacio : (asignatura?.nombre ?? t.titulo),
        detalle: t == null ? 'Nada a la vista' : fechaRelativa(t.fecha!, hoy),
        colorId: asignatura?.colorId,
        alTocar: () => abrirSeccion(context, ref, Seccion.semana, vista: vista),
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

// ---------------------------------------------------------------- tareas

/// Lo pendiente de estos días (hasta pasado mañana), con su casilla para marcarlo.
class TarjetaTareasHoy extends ConsumerWidget {
  const TarjetaTareasHoy({super.key});

  static const _maximo = 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final hoy = ref.watch(hoyProvider);
    final todas = [
      for (final t in ref.watch(tareasProvider))
        if (!t.hecha && t.tipo != TipoTarea.examen && t.fecha != null && diasEntre(hoy, t.fecha!) <= 2) t,
    ]..sort((a, b) => a.fecha!.compareTo(b.fecha!));
    final lista = todas.take(_maximo).toList();
    // Como «Tus 3 de hoy»: panel sin borde, título en negrita y casillas redondas.
    return PanelG(
      padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('Tareas', style: context.textos.titleMedium!.copyWith(fontWeight: FontWeight.w800, fontSize: 18))),
              if (todas.length > _maximo) EtiquetaG('${todas.length}'),
              IconButton(
                tooltip: 'Pegar recordatorios',
                visualDensity: VisualDensity.compact,
                icon: Icon(Symbols.content_paste_go_rounded, size: 20, color: c.textoSecundario),
                onPressed: () => abrirPegarRecordatorios(context, ref),
              ),
              IconButton(
                tooltip: 'Nueva tarea',
                visualDensity: VisualDensity.compact,
                icon: Icon(Symbols.add_rounded, size: 22, color: c.textoSecundario),
                onPressed: () => mostrarEditorTarea(context),
              ),
            ],
          ),
          if (lista.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 2, 8, 8),
              child: Text(
                'Nada pendiente para estos días.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
            ),
          for (final t in lista) _FilaTarea(tarea: t, hoy: hoy),
          if (todas.length > _maximo)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () => abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.tareas),
                child: const Text('Ver todas'),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilaTarea extends ConsumerWidget {
  const _FilaTarea({required this.tarea, required this.hoy});

  final Tarea tarea;
  final DateTime hoy;

  Future<void> _hecha(BuildContext context, WidgetRef ref) async {
    final repo = ref.read(repositorioProvider);
    final mensajero = ScaffoldMessenger.of(context);
    await repo.marcarHecha(tarea.id, true);
    mensajero
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Hecha: ${tarea.titulo}'),
          persist: false,
          action: SnackBarAction(label: 'Deshacer', onPressed: () => repo.marcarHecha(tarea.id, false)),
        ),
      );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final dias = diasEntre(hoy, tarea.fecha!);
    final cuando = fechaRelativa(tarea.fecha!, hoy);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => mostrarEditorTarea(context, tarea: tarea),
      // En el ordenador, el clic derecho: hecha, Pomodoro, otra fecha, editar, borrar.
      onSecondaryTapUp: clicDerechoPc((p) => mostrarMenuTarea(context, ref, tarea, p)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            CasillaG(hecho: false, etiqueta: tarea.titulo, alCambiar: (_) => _hecha(context, ref)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                tarea.titulo,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.textos.bodyLarge,
              ),
            ),
            const SizedBox(width: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                capitalizar(cuando),
                style: context.textos.labelMedium!.copyWith(
                  color: dias < 0 ? c.texto : c.textoSecundario,
                  fontWeight: dias < 0 ? FontWeight.w700 : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- estudiar y accesos

/// La píldora blanca grande: empezar una sesión de estudio.
class BotonEstudiar extends ConsumerWidget {
  const BotonEstudiar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final objetivo = ref.watch(objetivoHoyProvider);
    final minutos = ref.watch(estadisticasProvider.select((e) => e.minutosHoy));
    final enMarcha = ref.watch(pomodoroProvider.select((p) => p.enMarcha));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Pulsable(
          escala: 0.97,
          child: FilledButton.icon(
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(62),
              textStyle: context.textos.titleLarge!.copyWith(fontSize: 20, letterSpacing: -0.3),
            ),
            onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const PomodoroPage())),
            icon: const Icon(Symbols.play_arrow_rounded, fill: 1, size: 26),
            label: Text(enMarcha ? 'Seguir estudiando' : 'Estudiar'),
          ),
        ),
        if (objetivo > 0) ...[
          const SizedBox(height: 8),
          Text(
            minutos >= objetivo ? 'Objetivo de hoy cumplido: $minutos min' : 'Hoy llevas $minutos de $objetivo min',
            textAlign: TextAlign.center,
            style: context.textos.labelMedium!.copyWith(color: c.textoSecundario),
          ),
        ],
      ],
    );
  }
}

