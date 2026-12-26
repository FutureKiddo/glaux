import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../comunes/dialogo_texto.dart';
import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import 'ebau.dart';
import 'editor_nota.dart' show leerNumero;
import 'notas_provider.dart';

/// Estudiar › Notas › EBAU: calculadora de la nota de acceso y de admisión, y tus carreras.
class EbauPage extends ConsumerWidget {
  const EbauPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(ebauProvider);
    final n = ref.read(ebauProvider.notifier);
    final mediaCurso = ref.watch(resumenCursoProvider).media;
    final media = d.mediaBachillerato ?? mediaCurso;
    final acceso = calcularAcceso(mediaBachillerato: media, acceso: d.acceso);
    final c = context.colores;
    final par = c.tarjetaMedia;

    return Scaffold(
      appBar: AppBar(title: const Text('Calculadora EBAU')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: null,
        onPressed: () => _editarCarrera(context, ref),
        icon: const Icon(Symbols.add_rounded),
        label: const Text('Añadir carrera'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
        children: [
          // ---------- Resultado ----------
          Tarjeta(
            color: par.fondo,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                EtiquetaTarjeta(icono: Symbols.school_rounded, texto: 'Nota de acceso (sobre 10)', color: par.texto),
                const SizedBox(height: 8),
                Text(
                  acceso == null ? '—' : numero(acceso.nota, decimales: 3),
                  style: context.textos.displayMedium!.copyWith(color: par.texto, height: 1),
                ),
                const SizedBox(height: 8),
                Text(
                  acceso == null
                      ? 'Escribe tu media y las cuatro notas de la fase de acceso (o las que crees que sacarás).'
                      : acceso.apta
                          ? '60 % media de Bachillerato (${numero(media!)}) + 40 % fase de acceso (${numero(acceso.mediaFase)}).'
                          : 'Necesitas al menos un 4 de media en la fase de acceso y un 5 de nota de acceso.',
                  style: context.textos.bodySmall!.copyWith(color: par.texto),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // ---------- Media de Bachillerato ----------
          const TituloSeccion('1. Media de Bachillerato'),
          Tarjeta(
            radio: Radios.tarjetaPequena,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _FilaNota(
                  clave: 'media',
                  titulo: 'Media de 1.º y 2.º',
                  valor: d.mediaBachillerato,
                  pista: mediaCurso == null ? 'Nota' : numero(mediaCurso),
                  alCambiar: (v) => n.cambiar(d.copyWith(mediaBachillerato: () => v)),
                ),
                Text(
                  d.mediaBachillerato == null && mediaCurso != null
                      ? 'Si no la escribes, uso la media de tus notas de este curso (${numero(mediaCurso)}).'
                      : 'Es la media de todas las asignaturas de 1.º y 2.º.',
                  style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // ---------- Fase de acceso ----------
          const TituloSeccion('2. Fase de acceso', extra: 'obligatoria'),
          Tarjeta(
            radio: Radios.tarjetaPequena,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              children: [
                for (final m in MateriaAcceso.values)
                  _FilaNota(
                    clave: 'acceso.${m.name}',
                    titulo: m == MateriaAcceso.modalidad && d.nombreModalidad != null ? d.nombreModalidad! : m.nombre,
                    valor: d.acceso[m],
                    alCambiar: (v) => n.cambiar(d.copyWith(acceso: {
                      for (final e in d.acceso.entries)
                        if (e.key != m) e.key: e.value,
                      m: ?v,
                    })),
                    alTocarTitulo: m == MateriaAcceso.modalidad
                        ? () async {
                            // Vacío = quitar el nombre.
                            final nombre = await pedirTexto(
                              context,
                              titulo: 'Materia de modalidad',
                              inicial: d.nombreModalidad ?? '',
                              permitirVacio: true,
                            );
                            if (nombre != null) {
                              n.cambiar(d.copyWith(nombreModalidad: () => nombre.trim().isEmpty ? null : nombre.trim()));
                            }
                          }
                        : null,
                  ),
                if (d.nombreModalidad == null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Toca «Materia de modalidad» para decir cuál es (cuenta también para ponderar).',
                      style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // ---------- Fase de admisión ----------
          const TituloSeccion('3. Fase de admisión', extra: 'voluntaria'),
          Tarjeta(
            radio: Radios.tarjetaPequena,
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
            child: Column(
              children: [
                for (final e in d.especificas.entries)
                  Row(
                    children: [
                      Expanded(
                        child: _FilaNota(
                          clave: 'esp.${e.key}',
                          titulo: e.key,
                          valor: e.value,
                          alCambiar: (v) => n.cambiar(d.copyWith(especificas: {
                            for (final x in d.especificas.entries) x.key: x.key == e.key ? (v ?? 0) : x.value,
                          })),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Quitar ${e.key}',
                        onPressed: () => n.cambiar(d.copyWith(especificas: {
                          for (final x in d.especificas.entries)
                            if (x.key != e.key) x.key: x.value,
                        })),
                        icon: Icon(Symbols.close_rounded, color: c.textoSecundario),
                      ),
                    ],
                  ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Symbols.add_circle_rounded, color: c.acentoTexto),
                  title: Text('Añadir materia', style: TextStyle(color: c.acentoTexto)),
                  subtitle: const Text('Las que harás para subir nota (Biología, Química...)'),
                  onTap: () async {
                    final nombre = await pedirTexto(context, titulo: 'Materia de la fase de admisión', boton: 'Añadir');
                    if (nombre != null && nombre.trim().isNotEmpty) {
                      n.cambiar(d.copyWith(especificas: {...d.especificas, nombre.trim(): 5}));
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          // ---------- Carreras ----------
          TituloSeccion('4. Tus carreras', extra: d.carreras.isEmpty ? null : '${d.carreras.length}'),
          if (d.carreras.isEmpty)
            Text(
              'Añade las carreras que te interesan con su nota de corte y las ponderaciones '
              '(vienen en la web de cada universidad) y verás si te llega la nota.',
              style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
            ),
          for (final carrera in d.carreras) ...[
            _TarjetaCarrera(carrera: carrera, acceso: acceso, materias: d.materiasPonderables),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}

/// Una nota que se escribe (0 a 10).
class _FilaNota extends StatefulWidget {
  const _FilaNota({
    required this.clave,
    required this.titulo,
    required this.valor,
    required this.alCambiar,
    this.pista = 'Nota',
    this.alTocarTitulo,
  });

  final String clave;
  final String titulo;
  final double? valor;
  final ValueChanged<double?> alCambiar;
  final String pista;
  final VoidCallback? alTocarTitulo;

  @override
  State<_FilaNota> createState() => _FilaNotaState();
}

class _FilaNotaState extends State<_FilaNota> {
  late final _control = TextEditingController(text: widget.valor == null ? '' : numero(widget.valor!, decimales: 2).replaceAll(RegExp(r',?0+$'), ''));

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: widget.alTocarTitulo,
              child: Row(
                children: [
                  Flexible(
                    child: Text(widget.titulo, style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w700)),
                  ),
                  if (widget.alTocarTitulo != null) ...[
                    const SizedBox(width: 4),
                    Icon(Symbols.edit_rounded, size: 16, color: c.textoSecundario),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 84,
            child: TextField(
              key: ValueKey(widget.clave),
              controller: _control,
              textAlign: TextAlign.center,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              style: context.textos.titleMedium,
              decoration: InputDecoration(
                hintText: widget.pista,
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              ),
              onChanged: (t) {
                final v = leerNumero(t);
                if (t.trim().isEmpty) {
                  widget.alCambiar(null);
                } else if (v != null && v >= 0 && v <= 10) {
                  widget.alCambiar(v);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TarjetaCarrera extends ConsumerWidget {
  const _TarjetaCarrera({required this.carrera, required this.acceso, required this.materias});

  final Carrera carrera;
  final NotaAcceso? acceso;
  final Map<String, double> materias;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final a = acceso;
    final resultado = a == null || !a.apta ? null : calcularAdmision(a.nota, materias, carrera);
    final corte = carrera.corte;
    final diferencia = resultado == null || corte == null ? null : resultado.$1 - corte;
    final llega = diferencia != null && diferencia >= 0;

    return Tarjeta(
      radio: Radios.tarjetaPequena,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      onTap: () => _editarCarrera(context, ref, carrera: carrera),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(carrera.nombre, style: context.textos.titleMedium),
                    Text(
                      [?carrera.universidad, if (corte != null) 'corte ${numero(corte, decimales: 3)}'].join(' · '),
                      style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    resultado == null ? '—' : numero(resultado.$1, decimales: 3),
                    style: context.textos.headlineSmall,
                  ),
                  Text('sobre 14', style: context.textos.labelSmall!.copyWith(color: c.textoSecundario)),
                ],
              ),
            ],
          ),
          if (diferencia != null) ...[
            const SizedBox(height: 10),
            Pildora(
              icono: llega ? Symbols.check_circle_rounded : Symbols.trending_up_rounded,
              texto: llega
                  ? '¡Te llega! Te sobran ${numero(diferencia, decimales: 2)}'
                  : 'Te faltan ${numero(-diferencia, decimales: 2)} para el corte',
              fondo: llega ? c.acento : c.tarjetaExamenes.fondo,
              colorTexto: llega ? c.sobreAcento : c.tarjetaExamenes.texto,
            ),
          ],
          if (resultado != null && resultado.$2.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Ponderan: ${resultado.$2.map((p) => '${p.$1} (+${numero(p.$2, decimales: 2)})').join(' y ')}',
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
          ] else if (carrera.ponderaciones.isEmpty) ...[
            const SizedBox(height: 8),
            Text(
              'Toca para poner las ponderaciones de cada materia.',
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
          ],
        ],
      ),
    );
  }
}

/// Crear o editar una carrera: nombre, universidad, nota de corte y ponderaciones.
Future<void> _editarCarrera(BuildContext context, WidgetRef ref, {Carrera? carrera}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colores.superficie,
    builder: (_) => _EditorCarrera(carrera: carrera),
  );
}

class _EditorCarrera extends ConsumerStatefulWidget {
  const _EditorCarrera({this.carrera});

  final Carrera? carrera;

  @override
  ConsumerState<_EditorCarrera> createState() => _EditorCarreraState();
}

class _EditorCarreraState extends ConsumerState<_EditorCarrera> {
  late final _nombre = TextEditingController(text: widget.carrera?.nombre ?? '');
  late final _universidad = TextEditingController(text: widget.carrera?.universidad ?? '');
  late final _corte = TextEditingController(
    text: widget.carrera?.corte == null ? '' : numero(widget.carrera!.corte!, decimales: 3).replaceAll(RegExp(r',?0+$'), ''),
  );
  late final Map<String, double> _ponderaciones = {...?widget.carrera?.ponderaciones};

  @override
  void initState() {
    super.initState();
    _nombre.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _nombre.dispose();
    _universidad.dispose();
    _corte.dispose();
    super.dispose();
  }

  void _guardar() {
    final d = ref.read(ebauProvider);
    final corte = leerNumero(_corte.text);
    final nueva = Carrera(
      id: widget.carrera?.id ?? nuevoId(),
      nombre: _nombre.text.trim(),
      universidad: _universidad.text.trim().isEmpty ? null : _universidad.text.trim(),
      corte: corte != null && corte >= 5 && corte <= 14 ? corte : null,
      ponderaciones: _ponderaciones,
    );
    ref.read(ebauProvider.notifier).cambiar(d.copyWith(carreras: [
      for (final x in d.carreras)
        if (x.id != nueva.id) x,
      nueva,
    ]..sort((a, b) => a.nombre.compareTo(b.nombre))));
    Navigator.of(context).pop();
  }

  void _borrar() {
    final d = ref.read(ebauProvider);
    ref.read(ebauProvider.notifier).cambiar(d.copyWith(carreras: [
      for (final x in d.carreras)
        if (x.id != widget.carrera!.id) x,
    ]));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final materias = ref.watch(ebauProvider).materiasPonderables.keys.toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.carrera == null ? 'Nueva carrera' : 'Editar carrera', style: context.textos.titleLarge),
            const SizedBox(height: 14),
            TextField(
              controller: _nombre,
              autofocus: widget.carrera == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(hintText: 'Carrera (p. ej. Medicina)', prefixIcon: Icon(Symbols.school_rounded)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _universidad,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Universidad (opcional)', prefixIcon: Icon(Symbols.account_balance_rounded)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _corte,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(hintText: 'Nota de corte (sobre 14)', prefixIcon: Icon(Symbols.flag_rounded)),
            ),
            const SizedBox(height: 16),
            Text('Ponderaciones', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
            const SizedBox(height: 4),
            if (materias.isEmpty)
              Text(
                'Primero añade tu materia de modalidad y las de la fase de admisión.',
                style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
              ),
            for (final m in materias)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(child: Text(m, style: context.textos.bodyMedium!.copyWith(fontWeight: FontWeight.w700))),
                    SegmentedButton<double>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(value: 0, label: Text('0')),
                        ButtonSegment(value: 0.1, label: Text('0,1')),
                        ButtonSegment(value: 0.2, label: Text('0,2')),
                      ],
                      selected: {_ponderaciones[m] ?? 0},
                      onSelectionChanged: (s) => setState(() {
                        if (s.first == 0) {
                          _ponderaciones.remove(m);
                        } else {
                          _ponderaciones[m] = s.first;
                        }
                      }),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),
            Row(
              children: [
                if (widget.carrera != null)
                  TextButton.icon(
                    onPressed: _borrar,
                    style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                    icon: const Icon(Symbols.delete_rounded),
                    label: const Text('Borrar'),
                  ),
                const Spacer(),
                FilledButton(onPressed: _nombre.text.trim().isEmpty ? null : _guardar, child: const Text('Guardar')),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
