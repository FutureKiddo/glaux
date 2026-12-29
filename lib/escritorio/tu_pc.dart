// «Tú» en el ordenador, en un bento: tu semana (comparada con la anterior), tus logros, el tiempo
// por asignatura este mes y tu curso día a día (cuánto estudiaste cada día).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../comunes/glaux.dart';
import '../core/compartir.dart' show compartirProvider;
import '../core/formato.dart';
import '../features/ajustes/ajustes_page.dart';
import '../features/asignaturas/asignaturas_page.dart' show PaginaNotas;
import '../features/avisos/planificador.dart' show hoyProvider;
import '../features/horario/horario_provider.dart';
import '../features/hoy/hoy_g_provider.dart' show rachaEstudioProvider;
import '../features/notas/modelos.dart' show mediaGeneral;
import '../features/notas/notas_provider.dart';
import '../features/perfil/editar_perfil.dart';
import '../features/perfil/imagenes_perfil.dart';
import '../features/perfil/perfil_provider.dart';
import '../features/pomodoro/pomodoro_page.dart' show minutosTexto;
import '../features/progreso/bienestar.dart';
import '../features/progreso/logros_page.dart';
import '../features/progreso/modelos.dart' show lunesDe;
import '../features/progreso/progreso_page.dart';
import '../theme/colores_comfy.dart';
import '../theme/marmol.dart';
import 'pc.dart';

class TuPc extends ConsumerWidget {
  const TuPc({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final nombre = ref.watch(perfilProvider.select((p) => p.nombre));
    final conFoto = ref.watch(imagenesPerfilProvider.select((i) => i.icono != null));
    final inicial = nombre.isEmpty ? '?' : nombre.characters.first.toUpperCase();
    final media = mediaGeneral(ref.watch(notasProvider));
    final avatar = GestureDetector(
      onTap: () => abrirEditarPerfil(context, ref),
      child: conFoto
          ? const IconoPerfil(tamano: 76)
          : Container(
              width: 76,
              height: 76,
              alignment: Alignment.center,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: Marmol.olivoApagado),
              child: Text(inicial, style: tituloG(context, 34, color: Marmol.olivo)),
            ),
    );

    return LayoutBuilder(
      builder: (context, caja) {
        final ancho = caja.maxWidth >= kAnchoPcTres;
        final semana = const _Semana();
        final logros = const _Logros();
        final asignaturas = const _PorAsignatura();
        final curso = const _CursoEnDias();
        return ListView(
          padding: const EdgeInsets.fromLTRB(28, 18, 28, 28),
          children: [
            Row(
              children: [
                MouseRegion(cursor: SystemMouseCursors.click, child: avatar),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nombre.isEmpty ? 'Tú' : nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: tituloG(context, 48)),
                      const SizedBox(height: 4),
                      EtiquetaG(media == null ? 'Tu espacio' : 'Tu espacio · media del curso ${numero(media)}'),
                    ],
                  ),
                ),
                BotonPc(texto: 'Editar el perfil', estilo: EstiloBotonPc.gris, alTocar: () => abrirEditarPerfil(context, ref)),
                const SizedBox(width: 10),
                BotonPc(texto: 'Tus notas', estilo: EstiloBotonPc.gris, alTocar: () => _abrir(context, const PaginaNotas())),
                const SizedBox(width: 10),
                BotonPc(
                  texto: 'Ajustes',
                  icono: Symbols.settings_rounded,
                  tecla: 'Ctrl ,',
                  estilo: EstiloBotonPc.gris,
                  alTocar: () => _abrir(context, const AjustesPage()),
                ),
              ],
            ),
            const SizedBox(height: 22),
            if (ancho) ...[
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [Expanded(flex: 5, child: semana), const SizedBox(width: 16), Expanded(flex: 3, child: logros)],
                ),
              ),
              const SizedBox(height: 16),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [Expanded(flex: 5, child: asignaturas), const SizedBox(width: 16), Expanded(flex: 3, child: curso)],
                ),
              ),
            ] else ...[
              semana,
              const SizedBox(height: 16),
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [Expanded(child: logros), const SizedBox(width: 16), Expanded(child: curso)],
                ),
              ),
              const SizedBox(height: 16),
              asignaturas,
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                BotonPc(
                  texto: 'Hábitos en Kosmia',
                  icono: Symbols.event_repeat_rounded,
                  estilo: EstiloBotonPc.gris,
                  alTocar: () async {
                    final mensajero = ScaffoldMessenger.of(context);
                    if (!await ref.read(compartirProvider).abrirKosmia()) {
                      mensajero.showSnackBar(const SnackBar(content: Text('Tus hábitos viven ahora en Kosmia, y no está en este aparato.')));
                    }
                  },
                ),
                BotonPc(
                  texto: 'Todo tu progreso',
                  icono: Symbols.insights_rounded,
                  estilo: EstiloBotonPc.gris,
                  alTocar: () => _abrir(context, const ProgresoPage()),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

void _abrir(BuildContext context, Widget pagina) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => pagina));

/// Lo estudiado esta semana (en olivo) al lado de la anterior (en gris), día a día.
class _Semana extends ConsumerWidget {
  const _Semana();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final minutos = minutosPorDia(ref.watch(todasSesionesProvider));
    final hoy = ref.watch(hoyProvider);
    final lunes = lunesDe(hoy);
    int del(int dias) => minutos[DateTime(lunes.year, lunes.month, lunes.day + dias)] ?? 0;
    final esta = [for (var i = 0; i < 7; i++) del(i)];
    final antes = [for (var i = 0; i < 7; i++) del(i - 7)];
    final total = esta.fold(0, (a, b) => a + b);
    final totalAntes = antes.fold(0, (a, b) => a + b);
    final maximo = [...esta, ...antes].fold(1, (a, b) => b > a ? b : a);
    final racha = ref.watch(rachaEstudioProvider);
    final dias = esta.where((m) => m > 0).length;
    const letras = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

    Widget dato(String valor, String texto, {Color? color}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(valor, style: tituloG(context, 40, color: color)),
        const SizedBox(height: 2),
        EtiquetaG(texto),
      ],
    );

    return PanelPc(
      titulo: 'Esta semana',
      extra: EtiquetaG('olivo: esta semana · gris: la anterior'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 36,
            runSpacing: 12,
            children: [
              dato(total == 0 ? '0 min' : minutosTexto(total), 'estudiadas'),
              dato('$dias de 7', 'días con estudio', color: Marmol.olivo),
              dato('$racha', racha == 1 ? 'día seguido' : 'días seguidos'),
              if (totalAntes > 0)
                dato(
                  '${total >= totalAntes ? '+' : '−'}${minutosTexto((total - totalAntes).abs())}',
                  'que la semana pasada',
                  color: total >= totalAntes ? Marmol.olivo : c.textoSecundario,
                ),
            ],
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < 7; i++)
                  Expanded(
                    child: Tooltip(
                      message: '${letras[i]}: ${minutosTexto(esta[i])} (la semana pasada, ${minutosTexto(antes[i])})',
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _Barra(valor: antes[i] / maximo, color: Marmol.panel3),
                              const SizedBox(width: 5),
                              _Barra(valor: esta[i] / maximo, color: Marmol.olivo),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            letras[i],
                            style: context.textos.labelLarge!.copyWith(
                              color: DateTime(lunes.year, lunes.month, lunes.day + i) == hoy ? Marmol.olivo : c.textoSecundario,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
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

class _Barra extends StatelessWidget {
  const _Barra({required this.valor, required this.color});

  final double valor;
  final Color color;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: valor.clamp(0.0, 1.0)),
    duration: const Duration(milliseconds: 600),
    curve: Curves.easeOutCubic,
    builder: (context, v, _) => Container(
      width: 16,
      height: 4 + 110 * v,
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(6)),
    ),
  );
}

/// Los logros: los conseguidos primero y, si quedan huecos, los que estás a punto de conseguir.
class _Logros extends ConsumerWidget {
  const _Logros();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logros = [...ref.watch(logrosProvider)]
      ..sort((a, b) {
        if (a.conseguido != b.conseguido) return a.conseguido ? -1 : 1;
        return b.progreso.compareTo(a.progreso);
      });
    return PanelG(
      alTocar: () => _abrir(context, const LogrosPage()),
      etiqueta: 'Tus logros',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Logros', style: tituloG(context, 21)),
          const SizedBox(height: 12),
          for (final l in logros.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: l.conseguido ? Marmol.olivoApagado : Marmol.panel2),
                    child: Icon(l.icono, size: 20, color: l.conseguido ? Marmol.olivo : context.colores.textoSecundario),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.titulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                        EtiquetaG(l.conseguido ? l.descripcion : '${l.actual} de ${l.meta} · ${l.descripcion}'),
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

/// El tiempo de cada asignatura este mes, en barras de su color.
class _PorAsignatura extends ConsumerWidget {
  const _PorAsignatura();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final hoy = ref.watch(hoyProvider);
    final mes = DateTime(hoy.year, hoy.month);
    final horario = ref.watch(horarioProvider);
    final por = <String, int>{};
    for (final s in ref.watch(todasSesionesProvider)) {
      if (s.asignaturaId == null || s.inicio.isBefore(mes)) continue;
      por[s.asignaturaId!] = (por[s.asignaturaId!] ?? 0) + s.minutos;
    }
    final lista = [
      for (final MapEntry(:key, :value) in por.entries)
        if (horario.asignaturas.where((a) => a.id == key).firstOrNull case final a?) (a, value),
    ]..sort((x, y) => y.$2.compareTo(x.$2));
    final maximo = lista.fold(1, (m, e) => e.$2 > m ? e.$2 : m);
    return PanelPc(
      titulo: 'Por asignatura, este mes',
      child: lista.isEmpty
          ? EtiquetaG('Cuando estudies con el Pomodoro, aquí verás a qué le dedicas el tiempo.', maxLineas: 2)
          : Column(
              children: [
                for (final (a, m) in lista.take(7))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 170,
                          child: Text(a.nombre, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w700)),
                        ),
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: m / maximo,
                              minHeight: 10,
                              color: c.asignatura(a.colorId).marca,
                              backgroundColor: Marmol.panel2,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 76,
                          child: Text(minutosTexto(m), textAlign: TextAlign.right, style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

/// Las últimas semanas, día a día: cada cuadrado es un día (más verde, más estudio).
class _CursoEnDias extends ConsumerWidget {
  const _CursoEnDias();

  static const _semanas = 14;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final minutos = minutosPorDia(ref.watch(todasSesionesProvider));
    final hoy = ref.watch(hoyProvider);
    final primerLunes = DateTime(lunesDe(hoy).year, lunesDe(hoy).month, lunesDe(hoy).day - 7 * (_semanas - 1));
    Color color(int m) => switch (m) {
      0 => Marmol.panel2,
      < 30 => Marmol.olivoApagado,
      < 60 => Color.lerp(Marmol.olivoApagado, Marmol.olivo, 0.5)!,
      _ => Marmol.olivo,
    };
    return PanelPc(
      titulo: 'Tu curso en días',
      extra: EtiquetaG('las últimas $_semanas semanas'),
      // Sin LayoutBuilder: el bento mide su alto (IntrinsicHeight). Casillas cuadradas de hasta 22.
      child: Align(
        alignment: Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _semanas * 22 + (_semanas - 1) * 3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var d = 0; d < 7; d++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 3),
                  child: Row(
                    children: [
                      for (var s = 0; s < _semanas; s++)
                        Expanded(
                          child: Padding(
                            padding: EdgeInsets.only(right: s == _semanas - 1 ? 0 : 3),
                            child: AspectRatio(
                              aspectRatio: 1,
                              child: Builder(
                                builder: (context) {
                                  final dia = DateTime(primerLunes.year, primerLunes.month, primerLunes.day + 7 * s + d);
                                  final futuro = dia.isAfter(hoy);
                                  final m = minutos[dia] ?? 0;
                                  return Tooltip(
                                    message: futuro ? '' : '${capitalizar(fechaLarga(dia))}: ${m == 0 ? 'nada' : minutosTexto(m)}',
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: futuro ? Colors.transparent : color(m),
                                        borderRadius: BorderRadius.circular(5),
                                        border: dia == hoy ? Border.all(color: Marmol.texto, width: 1.5) : null,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
