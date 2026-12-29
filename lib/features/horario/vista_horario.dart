import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../habitos/editor_habito.dart';
import '../habitos/habitos_provider.dart';
import '../habitos/iconos_habito.dart';
import 'asignaturas_page.dart';
import 'horario_provider.dart';
import 'jornada.dart';
import 'jornada_page.dart';
import 'modelos.dart';
import 'selectores.dart';
import 'actividades.dart';
import 'foto_horario_page.dart';
import '../../core/plataforma.dart';

const nombresDias = ['Lunes', 'Martes', 'Miércoles', 'Jueves', 'Viernes', 'Sábado', 'Domingo'];
const letrasDias = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];

/// El horario de un día (o de la semana entera): toca un hueco para poner o cambiar la clase.
class VistaHorario extends ConsumerStatefulWidget {
  const VistaHorario({super.key});

  @override
  ConsumerState<VistaHorario> createState() => _VistaHorarioState();
}

class _VistaHorarioState extends ConsumerState<VistaHorario> {
  int? _dia;

  /// Valor del selector para "la semana entera".
  static const _semana = 0;

  @override
  Widget build(BuildContext context) {
    final horario = ref.watch(horarioProvider);
    final jornada = horario.jornada;
    final dias = jornada.diasLectivos.toList()..sort();
    final hoy = ref.watch(ahoraProvider).weekday;
    final semana = _dia == _semana && dias.length > 1;
    final dia = _dia != null && dias.contains(_dia) ? _dia! : (dias.contains(hoy) ? hoy : dias.firstOrNull ?? 1);
    final c = context.colores;

    if (horario.asignaturas.isEmpty) return const _PrimerosPasos();

    final selector = SegmentedButton<int>(
      showSelectedIcon: false,
      segments: [
        for (final d in dias) ButtonSegment(value: d, label: Text(letrasDias[d - 1]), tooltip: nombresDias[d - 1]),
        const ButtonSegment(value: _semana, icon: Icon(Symbols.calendar_view_week_rounded), tooltip: 'Toda la semana'),
      ],
      selected: {semana ? _semana : dia},
      onSelectionChanged: (s) => setState(() => _dia = s.first),
    );

    if (semana) {
      final ahora = ref.watch(ahoraProvider);
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: selector),
          const SizedBox(height: 16),
          _HorarioSemana(
            horario: horario,
            dias: dias,
            ahora: ahora,
            alTocar: (d, franja, actual) => _editarClase(context, d, franja, actual),
          ),
          const SizedBox(height: 12),
          Text(
            'Toca una clase para cambiarla, o un hueco para poner una.',
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        if (dias.length > 1) selector,
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: Text(nombresDias[dia - 1], style: context.textos.titleMedium)),
            if (dias.length > 1)
              TextButton.icon(
                onPressed: () => _copiarDia(context, dia, dias),
                icon: const Icon(Symbols.content_copy_rounded, size: 18),
                label: const Text('Copiar a…'),
              ),
          ],
        ),
        if (jornada.esEspecial(dia))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => JornadaDiaPage(dia: dia)),
                ),
                child: Pildora(
                  icono: Symbols.edit_calendar_rounded,
                  texto: 'Horario especial · ${hora(jornada.horasDe(dia).entrada)}–'
                      '${hora(jornada.horasDe(dia).salida)} · ${jornada.horasDe(dia).duracionClase} min',
                ),
              ),
            ),
          ),
        const SizedBox(height: 6),
        for (final franja in jornada.franjas(dia))
          if (franja.esRecreo)
            _FilaRecreo(franja)
          else
            _FilaClase(
              franja: franja,
              clase: horario.clases.where((x) => x.diaSemana == dia && x.franja == franja.clase).firstOrNull,
              horario: horario,
              alTocar: (actual) => _editarClase(context, dia, franja, actual),
            ),
        // Hábitos con hora de ese día (también forman parte del horario).
        for (final h in (ref.watch(habitosVisiblesProvider).where((h) => h.dias.contains(dia) && h.hora != null).toList()
          ..sort((a, b) => a.hora!.compareTo(b.hora!))))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(width: 52, child: Text(hora(h.hora!), style: context.textos.labelLarge)),
                Expanded(
                  child: Tarjeta(
                    color: c.superficie,
                    radio: Radios.tarjetaPequena,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    onTap: () => mostrarEditorHabito(context, habito: h),
                    child: Row(
                      children: [
                        Icon(iconoHabito(h.icono), size: 20, color: c.acentoTexto),
                        const SizedBox(width: 10),
                        Expanded(child: Text(h.nombre, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700))),
                        Text('Hábito', style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        // Extraescolares de ese día.
        for (final a in ref.watch(actividadesProvider).where((a) => a.dias.contains(dia)))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                SizedBox(width: 52, child: Text(hora(a.inicio), style: context.textos.labelLarge)),
                Expanded(
                  child: Tarjeta(
                    color: c.asignatura(a.colorId).fondo,
                    radio: Radios.tarjetaPequena,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    onTap: () => mostrarEditorActividad(context, actividad: a),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.nombre, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700, color: c.asignatura(a.colorId).texto)),
                              Text(
                                ['${hora(a.inicio)} – ${hora(a.fin)}', ?a.lugar].join(' · '),
                                style: context.textos.bodySmall!.copyWith(color: c.asignatura(a.colorId).texto),
                              ),
                            ],
                          ),
                        ),
                        Text('Extraescolar', style: context.textos.labelSmall!.copyWith(color: c.asignatura(a.colorId).texto)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => mostrarEditorActividad(context, diaInicial: dia),
            icon: const Icon(Symbols.add_rounded),
            label: const Text('Añadir extraescolar (academia, deporte...)'),
          ),
        ),
        const SizedBox(height: 12),
        Tarjeta(
          radio: Radios.tarjetaPequena,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const AsignaturasPage()),
          ),
          child: Row(
            children: [
              Icon(Symbols.palette_rounded, color: c.acentoTexto),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Tus asignaturas', style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700)),
                    Text(
                      'Cambia su nombre o su color, o bórralas',
                      style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                    ),
                  ],
                ),
              ),
              Icon(Symbols.chevron_right_rounded, color: c.textoSecundario),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Toca una hora para poner o cambiar la clase. Las horas y los recreos se cambian en el menú de arriba a la derecha.',
          style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Future<void> _editarClase(BuildContext context, int dia, Franja franja, ClaseHorario? actual) =>
      editarClase(context, dia, franja, actual);

  Future<void> _copiarDia(BuildContext context, int desde, List<int> dias) async {
    final elegidos = await showDialog<Set<int>>(
      context: context,
      builder: (_) => _DialogoCopiar(desde: desde, dias: dias),
    );
    if (elegidos == null || elegidos.isEmpty) return;
    final repo = ref.read(repositorioProvider);
    for (final d in elegidos) {
      await repo.copiarDia(desde: desde, hasta: d);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Copiado el ${nombresDias[desde - 1].toLowerCase()} a ${elegidos.length} día(s)'),
      ));
    }
  }
}

/// Pone o cambia la clase del día [dia] a la hora [franja] (la hoja de abajo). También la usa
/// la semana del ordenador (escritorio/semana_pc.dart).
Future<void> editarClase(BuildContext context, int dia, Franja franja, ClaseHorario? actual) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _HojaClase(dia: dia, franja: franja, actual: actual),
  );
}

/// Nombre corto de una asignatura para la cuadrícula de la semana (sin partir palabras):
/// «Matemáticas II» → «Mates II», «Historia de España» → «Historia», «Física y Química» → «FyQ».
String nombreCorto(String nombre) {
  const conocidos = {
    'física y química': 'FyQ',
    'educación física': 'E. Física',
    'dibujo técnico': 'Dibujo',
    'lengua castellana y literatura': 'Lengua',
  };
  final limpio = nombre.trim();
  final conocido = conocidos[limpio.toLowerCase()];
  if (conocido != null) return conocido;
  const cortos = {
    'matemáticas': 'Mates', 'tecnología': 'Tecno', 'informática': 'Info', 'literatura': 'Lit.', 'educación': 'Educ.',
    'biología': 'Bio', 'geografía': 'Geo', 'economía': 'Econ.', 'filosofía': 'Filosofía', 'psicología': 'Psico',
    'programación': 'Progr.', 'investigación': 'Invest.',
  };
  final palabras = limpio.split(RegExp(r'\s+'));
  // Los números romanos o el nivel del final se quedan («Matemáticas II»).
  final nivel = palabras.length > 1 && RegExp(r'^(I{1,3}|IV|V|[0-9]+)$').hasMatch(palabras.last) ? ' ${palabras.last}' : '';
  final primera = palabras.first;
  final corta = cortos[primera.toLowerCase()] ?? (primera.length > 10 ? '${primera.substring(0, 7)}.' : primera);
  return '$corta$nivel';
}

/// La semana entera en cuadrícula, como el horario de papel: una columna por día y una fila por hora.
class _HorarioSemana extends StatelessWidget {
  const _HorarioSemana({required this.horario, required this.dias, required this.ahora, required this.alTocar});

  final Horario horario;
  final List<int> dias;
  final DateTime ahora;
  final void Function(int dia, Franja franja, ClaseHorario? actual) alTocar;

  static const _ancho = 40.0;
  static const _abrev = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final jornada = horario.jornada;
    final hoy = ahora.weekday;
    final minuto = ahora.hour * 60 + ahora.minute;

    Widget celda(int d, Franja f) {
      final x = horario.clases.where((k) => k.diaSemana == d && k.franja == f.clase).firstOrNull;
      final asignatura = x == null ? null : horario.asignatura(x.asignaturaId);
      // La hora de ese día (los días con horario especial tienen otras horas).
      final franjaDia = jornada.franjas(d).where((k) => k.clase == f.clase).firstOrNull ?? f;
      final ahoraMismo = d == hoy && minuto >= franjaDia.inicio && minuto < franjaDia.fin;
      final colores = asignatura == null ? null : c.asignatura(asignatura.colorId);
      return Padding(
        padding: const EdgeInsets.all(2),
        child: Semantics(
          button: true,
          label: asignatura == null
              ? '${nombresDias[d - 1]}, ${hora(franjaDia.inicio)}: hueco libre'
              : '${nombresDias[d - 1]}, ${hora(franjaDia.inicio)}: ${asignatura.nombre}',
          excludeSemantics: true,
          child: Material(
            color: colores?.fondo ?? c.superficie2.withValues(alpha: 0.55),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: ahoraMismo ? BorderSide(color: c.acentoTexto, width: 2.5) : BorderSide.none,
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => alTocar(d, franjaDia, x),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                child: Center(
                  child: asignatura == null
                      ? Icon(Symbols.add_rounded, size: 16, color: c.textoSecundario.withValues(alpha: 0.6))
                      : Text(
                          nombreCorto(asignatura.nombre),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.textos.labelSmall!.copyWith(
                            color: colores!.texto,
                            fontWeight: FontWeight.w800,
                            fontSize: 10.5,
                            height: 1.15,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Column(
      children: [
        // Cabecera con los días (hoy resaltado).
        Row(
          children: [
            const SizedBox(width: _ancho),
            for (final d in dias)
              Expanded(
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: d == hoy ? c.acento : Colors.transparent,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _abrev[d - 1],
                      style: context.textos.labelMedium!.copyWith(
                        color: d == hoy ? c.sobreAcento : c.textoSecundario,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (final f in jornada.franjas())
          if (f.esRecreo)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  SizedBox(
                    width: _ancho,
                    child: Text(hora(f.inicio), style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                  ),
                  Expanded(
                    child: Container(
                      height: 22,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(color: c.superficie, borderRadius: BorderRadius.circular(11)),
                      alignment: Alignment.center,
                      child: Text('Recreo', style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                    ),
                  ),
                ],
              ),
            )
          else
            SizedBox(
              height: 62,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: _ancho,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(hora(f.inicio), style: context.textos.labelSmall!.copyWith(fontWeight: FontWeight.w800)),
                        Text(hora(f.fin), style: context.textos.labelSmall!.copyWith(color: c.textoSecundario, fontSize: 10)),
                      ],
                    ),
                  ),
                  for (final d in dias) Expanded(child: celda(d, f)),
                ],
              ),
            ),
      ],
    );
  }
}

class _FilaClase extends StatelessWidget {
  const _FilaClase({required this.franja, required this.clase, required this.horario, required this.alTocar});

  final Franja franja;
  final ClaseHorario? clase;
  final Horario horario;
  final void Function(ClaseHorario? actual) alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final x = clase;
    final asignatura = x == null ? null : horario.asignatura(x.asignaturaId);
    final colores = asignatura == null ? null : c.asignatura(asignatura.colorId);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 52,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(hora(franja.inicio), style: context.textos.labelLarge),
                  Text(hora(franja.fin), style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                ],
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: asignatura == null
                  ? 'Hueco libre de ${hora(franja.inicio)} a ${hora(franja.fin)}. Toca para poner una clase'
                  : '${asignatura.nombre}, de ${hora(franja.inicio)} a ${hora(franja.fin)}',
              excludeSemantics: true,
              child: asignatura == null
                  ? Tarjeta(
                      color: c.superficie2,
                      radio: Radios.tarjetaPequena,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
                      onTap: () => alTocar(null),
                      child: Row(
                        children: [
                          Icon(Symbols.add_rounded, size: 20, color: c.textoSecundario),
                          const SizedBox(width: 8),
                          Text('Añadir clase', style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario)),
                        ],
                      ),
                    )
                  : Tarjeta(
                      color: colores!.fondo,
                      radio: Radios.tarjetaPequena,
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                      onTap: () => alTocar(x),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(asignatura.nombre, style: context.textos.titleMedium!.copyWith(color: colores.texto)),
                          if (x!.aula != null)
                            Text(x.aula!, style: context.textos.bodySmall!.copyWith(color: colores.texto)),
                        ],
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FilaRecreo extends StatelessWidget {
  const _FilaRecreo(this.franja);

  final Franja franja;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Padding(
      padding: const EdgeInsets.fromLTRB(52, 2, 0, 10),
      child: Row(
        children: [
          Icon(Symbols.coffee_rounded, size: 18, color: c.textoSecundario),
          const SizedBox(width: 8),
          Flexible(
            flex: 5,
            child: Text(
              'Recreo · ${hora(franja.inicio)} – ${hora(franja.fin)}',
              style: context.textos.labelLarge!.copyWith(color: c.textoSecundario),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: Divider(color: c.textoSecundario.withValues(alpha: 0.25))),
        ],
      ),
    );
  }
}

/// Elegir asignatura y aula para un hueco del horario.
class _HojaClase extends ConsumerStatefulWidget {
  const _HojaClase({required this.dia, required this.franja, required this.actual});

  final int dia;
  final Franja franja;
  final ClaseHorario? actual;

  @override
  ConsumerState<_HojaClase> createState() => _HojaClaseState();
}

class _HojaClaseState extends ConsumerState<_HojaClase> {
  late String? _asignaturaId = widget.actual?.asignaturaId;
  late final _aula = TextEditingController(text: widget.actual?.aula ?? '');

  @override
  void dispose() {
    _aula.dispose();
    super.dispose();
  }

  void _elegir(String id) {
    setState(() => _asignaturaId = id);
    // Si el aula está vacía, propone la que usaste otra vez para esa asignatura.
    if (_aula.text.trim().isEmpty) {
      final anterior = ref.read(horarioProvider).clases.where((c) => c.asignaturaId == id && c.aula != null).firstOrNull;
      if (anterior != null) _aula.text = anterior.aula!;
    }
  }

  Future<void> _guardar() async {
    await ref.read(repositorioProvider).ponerClase(
          diaSemana: widget.dia,
          franja: widget.franja.clase!,
          asignaturaId: _asignaturaId!,
          aula: _aula.text,
        );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _quitar() async {
    await ref.read(repositorioProvider).quitarClase(diaSemana: widget.dia, franja: widget.franja.clase!);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final asignaturas = ref.watch(asignaturasProvider).value ?? const <Asignatura>[];
    // Si la elegida se acaba de borrar, ya no cuenta como elegida.
    final elegida = asignaturas.any((a) => a.id == _asignaturaId) ? _asignaturaId : null;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(nombresDias[widget.dia - 1], style: context.textos.titleLarge),
            Text(
              '${hora(widget.franja.inicio)} – ${hora(widget.franja.fin)}',
              style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in asignaturas)
                  _PildoraAsignatura(
                    asignatura: a,
                    elegida: a.id == elegida,
                    alTocar: () => _elegir(a.id),
                    alMantener: () => mostrarEditorAsignatura(context, ref, asignatura: a),
                  ),
                ActionChip(
                  avatar: Icon(Symbols.add_rounded, color: c.acentoTexto),
                  label: const Text('Nueva'),
                  shape: const StadiumBorder(),
                  onPressed: () async {
                    final id = await mostrarEditorAsignatura(context, ref);
                    if (id != null) _elegir(id);
                  },
                ),
                ActionChip(
                  avatar: Icon(Symbols.edit_rounded, color: c.acentoTexto),
                  label: const Text('Editar'),
                  shape: const StadiumBorder(),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const AsignaturasPage()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Mantén pulsada una asignatura para cambiarla o borrarla.',
              style: context.textos.labelSmall!.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _aula,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                hintText: 'Aula (opcional)',
                prefixIcon: Icon(Symbols.location_on_rounded),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                // Con letra grande o un móvil estrecho, "Quitar clase" se encoge antes que "Guardar".
                if (widget.actual != null)
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _quitar,
                        style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                        icon: const Icon(Symbols.remove_circle_rounded),
                        label: const Text('Quitar clase', overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  )
                else
                  const Spacer(),
                const SizedBox(width: 8),
                FilledButton(onPressed: elegida == null ? null : _guardar, child: const Text('Guardar')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PildoraAsignatura extends StatelessWidget {
  const _PildoraAsignatura({
    required this.asignatura,
    required this.elegida,
    required this.alTocar,
    required this.alMantener,
  });

  final Asignatura asignatura;
  final bool elegida;
  final VoidCallback alTocar;
  final VoidCallback alMantener;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final colores = c.asignatura(asignatura.colorId);
    return Semantics(
      selected: elegida,
      button: true,
      child: Material(
        color: colores.fondo,
        shape: StadiumBorder(
          side: BorderSide(color: elegida ? c.texto : Colors.transparent, width: 2.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          onLongPress: alMantener,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (elegida) ...[
                    Icon(Symbols.check_rounded, size: 18, color: colores.texto),
                    const SizedBox(width: 4),
                  ],
                  Text(asignatura.nombre, style: context.textos.labelLarge!.copyWith(color: colores.texto)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DialogoCopiar extends StatefulWidget {
  const _DialogoCopiar({required this.desde, required this.dias});

  final int desde;
  final List<int> dias;

  @override
  State<_DialogoCopiar> createState() => _DialogoCopiarState();
}

class _DialogoCopiarState extends State<_DialogoCopiar> {
  final _elegidos = <int>{};

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Copiar el ${nombresDias[widget.desde - 1].toLowerCase()} a…'),
      // Se desplaza si no cabe (móvil tumbado).
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final d in widget.dias.where((d) => d != widget.desde))
              CheckboxListTile(
                value: _elegidos.contains(d),
                title: Text(nombresDias[d - 1]),
                contentPadding: EdgeInsets.zero,
                onChanged: (v) => setState(() => v! ? _elegidos.add(d) : _elegidos.remove(d)),
              ),
            const SizedBox(height: 4),
            Text(
              'Las clases de esos días se sustituyen.',
              style: context.textos.bodySmall!.copyWith(color: context.colores.textoSecundario),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(
          onPressed: _elegidos.isEmpty ? null : () => Navigator.pop(context, _elegidos),
          child: const Text('Copiar'),
        ),
      ],
    );
  }
}

/// Recién instalada: primero las asignaturas y la hora de entrada.
class _PrimerosPasos extends ConsumerWidget {
  const _PrimerosPasos();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final jornada = ref.watch(jornadaProvider);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Tarjeta(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Symbols.calendar_add_on_rounded, size: 36, color: c.acentoTexto),
              const SizedBox(height: 12),
              Text('Pon tu horario', style: context.textos.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Son dos pasos y solo hay que hacerlo una vez.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
              const SizedBox(height: 18),
              _Paso(
                numero: 1,
                titulo: 'Revisa las horas',
                texto: 'Entras a las ${hora(jornada.entrada)}, clases de ${jornada.duracionClase} min, '
                    '${cuantos(jornada.numClases, 'clase')} y ${cuantos(jornada.recreos.length, 'recreo')}.',
                boton: 'Cambiar horas',
                alTocar: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const JornadaPage())),
              ),
              const SizedBox(height: 14),
              _Paso(
                numero: 2,
                titulo: 'Crea tus asignaturas',
                texto: 'Con su color. Después tocas cada hora del horario para ponerlas.',
                boton: 'Añadir asignatura',
                principal: true,
                alTocar: () => mostrarEditorAsignatura(context, ref),
              ),
            ],
          ),
        ),
        if (tieneCamara) ...[
        const SizedBox(height: 12),
        Tarjeta(
          padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const FotoHorarioPage())),
          child: Row(
            children: [
              Icon(Symbols.document_scanner_rounded, size: 28, color: c.acentoTexto),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('¿Lo tienes en papel?', style: context.textos.titleMedium),
                    Text(
                      'Hazle una foto y lo pongo yo. Tú solo aclaras lo que no entienda.',
                      style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                    ),
                  ],
                ),
              ),
              Icon(Symbols.chevron_right_rounded, color: c.textoSecundario),
            ],
          ),
        ),
        ],
      ],
    );
  }
}

class _Paso extends StatelessWidget {
  const _Paso({
    required this.numero,
    required this.titulo,
    required this.texto,
    required this.boton,
    required this.alTocar,
    this.principal = false,
  });

  final int numero;
  final String titulo;
  final String texto;
  final String boton;
  final VoidCallback alTocar;
  final bool principal;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 28,
          height: 28,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: c.acento, shape: BoxShape.circle),
          child: Text('$numero', style: context.textos.labelLarge!.copyWith(color: c.sobreAcento)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(titulo, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w800)),
              Text(texto, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
              const SizedBox(height: 8),
              principal
                  ? FilledButton(onPressed: alTocar, child: Text(boton))
                  : OutlinedButton(onPressed: alTocar, child: Text(boton)),
            ],
          ),
        ),
      ],
    );
  }
}
