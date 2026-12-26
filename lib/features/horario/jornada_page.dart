import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import 'horario_provider.dart';
import 'jornada.dart';
import '../../comunes/selector_hora.dart';

const _letras = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
const _nombresDias = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];

/// "8:30 – 14:30 · clases de 55 min"
String resumenHoras(HorasDia h) => '${hora(h.entrada)} – ${hora(h.salida)} · clases de ${h.duracionClase} min';

/// Semana → ⋮ → Horas y recreos: cómo es un día de clase normal, qué días hay
/// clase y qué días tienen otro horario.
class JornadaPage extends ConsumerWidget {
  const JornadaPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final j = ref.watch(jornadaProvider);
    final notificador = ref.read(jornadaProvider.notifier);
    final c = context.colores;
    final dias = j.diasLectivos.toList()..sort();

    return Scaffold(
      appBar: AppBar(title: const Text('Horas y recreos')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Text(
            'Tu horario normal. Si algún día es distinto (por ejemplo, los martes '
            'las clases son más cortas), ponle su propio horario más abajo.',
            style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 16),
          EditorHoras(
            horas: j.normal,
            titulo: 'Un día normal',
            alCambiar: (h) => notificador.cambiar(j.conNormal(h)),
          ),
          const SizedBox(height: 24),
          const TituloSeccion('Días de clase'),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              multiSelectionEnabled: true,
              showSelectedIcon: false,
              segments: [
                for (var d = 1; d <= 7; d++) ButtonSegment(value: d, label: Text(_letras[d - 1])),
              ],
              selected: j.diasLectivos,
              onSelectionChanged: (dias) {
                if (dias.isNotEmpty) notificador.cambiar(j.copyWith(diasLectivos: dias));
              },
            ),
          ),
          const SizedBox(height: 24),
          const TituloSeccion('Días con otro horario'),
          Tarjeta(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              children: [
                for (final d in dias)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: j.esEspecial(d) ? c.acento : c.superficie2,
                      foregroundColor: j.esEspecial(d) ? c.sobreAcento : c.texto,
                      child: Text(_letras[d - 1], style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    title: Text(_nombresDias[d - 1]),
                    subtitle: Text(
                      j.esEspecial(d) ? resumenHoras(j.horasDe(d)) : 'Como siempre',
                      style: j.esEspecial(d) ? TextStyle(color: c.acentoTexto, fontWeight: FontWeight.w700) : null,
                    ),
                    trailing: const Icon(Symbols.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => JornadaDiaPage(dia: d)),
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

/// El horario de un día concreto: el normal o uno especial solo para ese día.
class JornadaDiaPage extends ConsumerWidget {
  const JornadaDiaPage({super.key, required this.dia});

  /// 1 = lunes … 7 = domingo.
  final int dia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final j = ref.watch(jornadaProvider);
    final notificador = ref.read(jornadaProvider.notifier);
    final c = context.colores;
    final especial = j.esEspecial(dia);
    final nombre = _nombresDias[dia - 1].toLowerCase();

    return Scaffold(
      appBar: AppBar(title: Text(_nombresDias[dia - 1])),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Tarjeta(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SwitchListTile(
              value: especial,
              // Al activarlo empieza con una copia del horario normal: solo hay que cambiar lo distinto.
              onChanged: (v) => notificador.cambiar(j.conEspecial(dia, v ? j.normal : null)),
              secondary: Icon(Symbols.edit_calendar_rounded, color: especial ? c.acentoTexto : c.textoSecundario),
              title: Text('Los $nombre${nombre.endsWith('s') ? '' : 's'} tienen otro horario'),
              subtitle: Text(especial ? 'Cambia abajo lo que sea distinto' : 'Ahora usa el horario normal'),
            ),
          ),
          const SizedBox(height: 16),
          if (especial) ...[
            EditorHoras(
              horas: j.horasDe(dia),
              titulo: 'Los $nombre${nombre.endsWith('s') ? '' : 's'}',
              alCambiar: (h) => notificador.cambiar(j.conEspecial(dia, h)),
            ),
            const SizedBox(height: 12),
            Text(
              'Las clases que pusiste se quedan en su sitio (1.ª, 2.ª…): solo cambian sus horas. '
              'Si pones menos clases, las últimas no saldrán este día.',
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
          ] else ...[
            TituloSeccion('Horario normal', extra: '${hora(j.normal.entrada)} – ${hora(j.normal.salida)}'),
            _VistaPrevia(horas: j.normal),
          ],
        ],
      ),
    );
  }
}

/// Entrada, duración, número de clases, recreos y cómo queda el día.
/// Sirve para el horario normal y para el de un día especial.
class EditorHoras extends StatelessWidget {
  const EditorHoras({super.key, required this.horas, required this.titulo, required this.alCambiar});

  final HorasDia horas;
  final String titulo;
  final ValueChanged<HorasDia> alCambiar;

  @override
  Widget build(BuildContext context) {
    final h = horas;
    final c = context.colores;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TituloSeccion(titulo),
        Tarjeta(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Symbols.login_rounded),
                title: const Text('Hora de entrada'),
                trailing: Text(hora(h.entrada), style: context.textos.titleMedium),
                onTap: () async {
                  final m = await elegirHora(
                    context,
                    inicial: h.entrada,
                    titulo: '¿A qué hora entras?',
                    atajos: const [8 * 60, 8 * 60 + 15, 8 * 60 + 30, 9 * 60],
                  );
                  if (m != null) alCambiar(h.copyWith(entrada: m));
                },
              ),
              _FilaContador(
                icono: Symbols.timer_rounded,
                titulo: 'Duración de cada clase',
                valor: h.duracionClase,
                texto: '${h.duracionClase} min',
                minimo: 20,
                maximo: 120,
                paso: 5,
                alCambiar: (v) => alCambiar(h.copyWith(duracionClase: v)),
              ),
              _FilaContador(
                icono: Symbols.view_agenda_rounded,
                titulo: 'Clases al día',
                valor: h.numClases,
                texto: '${h.numClases}',
                minimo: 1,
                maximo: 10,
                alCambiar: (v) => alCambiar(h.copyWith(
                  numClases: v,
                  // Quita los recreos que se quedarían después de la última clase.
                  recreos: h.recreos.where((r) => r.despuesDeClase < v).toList(),
                )),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const TituloSeccion('Recreos'),
        Tarjeta(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              for (final (i, r) in h.recreos.indexed) ...[
                if (i > 0) const Divider(indent: 20, endIndent: 20),
                _FilaContador(
                  icono: Symbols.coffee_rounded,
                  titulo: 'Tras la clase',
                  valor: r.despuesDeClase,
                  texto: '${r.despuesDeClase}.ª',
                  minimo: 1,
                  maximo: h.numClases - 1,
                  alCambiar: (v) => alCambiar(h.copyWith(recreos: [
                    for (final (k, x) in h.recreos.indexed)
                      k == i ? RecreoJornada(despuesDeClase: v, duracion: x.duracion) : x,
                  ])),
                ),
                _FilaContador(
                  icono: Symbols.hourglass_rounded,
                  titulo: 'Duración',
                  valor: r.duracion,
                  texto: '${r.duracion} min',
                  minimo: 5,
                  maximo: 60,
                  paso: 5,
                  alCambiar: (v) => alCambiar(h.copyWith(recreos: [
                    for (final (k, x) in h.recreos.indexed)
                      k == i ? RecreoJornada(despuesDeClase: x.despuesDeClase, duracion: v) : x,
                  ])),
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => alCambiar(h.copyWith(recreos: [...h.recreos]..removeAt(i))),
                    style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                    icon: const Icon(Symbols.delete_rounded, size: 18),
                    label: const Text('Quitar recreo'),
                  ),
                ),
              ],
              if (h.numClases > 1)
                ListTile(
                  leading: Icon(Symbols.add_circle_rounded, color: c.acentoTexto),
                  title: Text('Añadir recreo', style: TextStyle(color: c.acentoTexto)),
                  onTap: () => alCambiar(h.copyWith(recreos: [
                    ...h.recreos,
                    RecreoJornada(despuesDeClase: (h.numClases ~/ 2).clamp(1, h.numClases - 1), duracion: 20),
                  ])),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        TituloSeccion('Así queda', extra: 'de ${hora(h.entrada)} a ${hora(h.salida)}'),
        _VistaPrevia(horas: h),
      ],
    );
  }
}

/// Lista de las clases y recreos de un día con sus horas.
class _VistaPrevia extends StatelessWidget {
  const _VistaPrevia({required this.horas});

  final HorasDia horas;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Tarjeta(
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Column(
        children: [
          for (final f in horas.franjas())
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Icon(
                    f.esRecreo ? Symbols.coffee_rounded : Symbols.school_rounded,
                    size: 18,
                    color: f.esRecreo ? c.textoSecundario : c.acentoTexto,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      f.esRecreo ? 'Recreo' : '${f.clase! + 1}.ª clase',
                      style: context.textos.bodyMedium!.copyWith(
                        color: f.esRecreo ? c.textoSecundario : c.texto,
                      ),
                    ),
                  ),
                  Text(
                    '${hora(f.inicio)} – ${hora(f.fin)}',
                    style: context.textos.labelLarge!.copyWith(
                      color: f.esRecreo ? c.textoSecundario : c.texto,
                      fontFeatures: const [FontFeature.tabularFigures()],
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

/// Fila con un número que se sube y baja con − y +.
class _FilaContador extends StatelessWidget {
  const _FilaContador({
    required this.icono,
    required this.titulo,
    required this.valor,
    required this.texto,
    required this.minimo,
    required this.maximo,
    required this.alCambiar,
    this.paso = 1,
  });

  final IconData icono;
  final String titulo;
  final int valor;
  final String texto;
  final int minimo;
  final int maximo;
  final int paso;
  final ValueChanged<int> alCambiar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Row(
        children: [
          Icon(icono, color: c.textoSecundario),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              titulo,
              style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w700),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton.filledTonal(
            tooltip: 'Menos',
            constraints: const BoxConstraints.tightFor(width: 44, height: 44),
            padding: EdgeInsets.zero,
            onPressed: valor - paso >= minimo ? () => alCambiar(valor - paso) : null,
            icon: const Icon(Symbols.remove_rounded, size: 20),
          ),
          SizedBox(
            width: 60,
            child: Text(texto, textAlign: TextAlign.center, style: context.textos.titleSmall),
          ),
          IconButton.filledTonal(
            tooltip: 'Más',
            constraints: const BoxConstraints.tightFor(width: 44, height: 44),
            padding: EdgeInsets.zero,
            onPressed: valor + paso <= maximo ? () => alCambiar(valor + paso) : null,
            icon: const Icon(Symbols.add_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}
