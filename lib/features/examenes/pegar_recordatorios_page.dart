import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';


import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../navegacion.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import '../horario/selectores.dart';
import '../horario/semana_page.dart';
import 'analizador_recordatorios.dart';
import 'examenes_provider.dart';
import 'modelos.dart';
import '../../core/reloj.dart' show ahoraProvider;

/// Abre la pantalla (con [textoInicial] si viene de "Compartir") y, si se
/// guarda algo, lleva a Semana → Tareas.
Future<void> abrirPegarRecordatorios(BuildContext context, WidgetRef ref, {String? textoInicial}) async {
  final r = await Navigator.of(context).push<({int nuevas, int movidas})>(
    MaterialPageRoute(builder: (_) => PegarRecordatoriosPage(textoInicial: textoInicial)),
  );
  if (r == null || r.nuevas + r.movidas == 0 || !context.mounted) return;
  abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.tareas);
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text([
      if (r.nuevas > 0) r.nuevas == 1 ? 'Añadida 1 tarea' : 'Añadidas ${r.nuevas} tareas',
      if (r.movidas > 0) r.movidas == 1 ? '1 cambiada de fecha' : '${r.movidas} cambiadas de fecha',
    ].join(' y ')),
  ));
}

/// Pegar el mensaje de "RECORDATORIOS" del grupo de clase y convertirlo en tareas.
class PegarRecordatoriosPage extends ConsumerStatefulWidget {
  const PegarRecordatoriosPage({super.key, this.textoInicial});

  /// Texto que llega de "Compartir → Lucero" (desde WhatsApp).
  final String? textoInicial;

  @override
  ConsumerState<PegarRecordatoriosPage> createState() => _PegarRecordatoriosPageState();
}

class _PegarRecordatoriosPageState extends ConsumerState<PegarRecordatoriosPage> {
  final _texto = TextEditingController();
  late DateTime _fechaMensaje = soloFecha(ref.read(ahoraProvider));
  ResultadoAnalisis? _resultado;
  List<bool> _marcados = [];
  bool _guardando = false;

  @override
  void initState() {
    super.initState();
    _texto.addListener(_analizar);
    final inicial = widget.textoInicial;
    if (inicial != null && inicial.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _texto.text = inicial.trim();
      });
    }
  }

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _analizar() {
    final horario = ref.read(horarioProvider);
    final r = analizarRecordatorios(
      _texto.text,
      fechaMensaje: _fechaMensaje,
      asignaturas: horario.asignaturas,
      esDiaLectivo: (d) => horario.jornada.diasLectivos.contains(d.weekday) && !horario.esDiaSinClase(d),
    );
    // Los cambios de fecha ("se pasa al jueves") mueven la tarea que ya tienes.
    final tareas = ref.read(tareasProvider);
    for (final x in r.recordatorios) {
      x.tareaQueCambia = buscarTareaQueCambia(x, tareas, _fechaMensaje)?.id;
    }
    setState(() {
      _resultado = r;
      _marcados = List.filled(r.recordatorios.length, true);
    });
  }

  Future<void> _pegar() async {
    final datos = await Clipboard.getData(Clipboard.kTextPlain);
    final texto = datos?.text?.trim();
    if (texto == null || texto.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No hay texto copiado. En WhatsApp, mantén pulsado el mensaje y toca Copiar.'),
        ));
      }
      return;
    }
    _texto.text = texto;
  }

  Future<void> _elegirFechaMensaje() async {
    final hoy = soloFecha(ref.read(ahoraProvider));
    final f = await showDatePicker(
      context: context,
      initialDate: _fechaMensaje,
      firstDate: DateTime(hoy.year - 1),
      lastDate: hoy,
      helpText: '¿DE QUÉ DÍA ES EL MENSAJE?',
    );
    if (f == null) return;
    _fechaMensaje = f;
    _analizar();
  }

  Future<void> _guardar() async {
    final elegidos = [
      for (final (i, r) in (_resultado?.recordatorios ?? const <RecordatorioDetectado>[]).indexed)
        if (_marcados[i]) r,
    ];
    if (elegidos.isEmpty) return;
    setState(() => _guardando = true);
    try {
      await _guardarElegidos(elegidos);
    } on Object catch (e) {
      if (!mounted) return;
      setState(() => _guardando = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('No se han podido guardar ($e)')));
    }
  }

  Future<void> _guardarElegidos(List<RecordatorioDetectado> elegidos) async {
    final repo = ref.read(repositorioProvider);

    // Crea las asignaturas que el mensaje nombra y aún no tenías.
    final asignaturas = [...ref.read(horarioProvider).asignaturas];
    final creadas = <String, String>{};
    for (final r in elegidos) {
      final nombre = r.asignaturaSugerida;
      if (r.asignaturaId != null || nombre == null || creadas.containsKey(nombre)) continue;
      final color = colorLibre(asignaturas);
      final id = await repo.guardarAsignatura(nombre: nombre, colorId: color);
      creadas[nombre] = id;
      asignaturas.add(Asignatura(id: id, nombre: nombre, colorId: color));
    }

    // Las que cambian de fecha: se mueve la que ya tenías.
    final tareas = ref.read(tareasProvider);
    var movidas = 0;
    for (final r in elegidos.where((r) => r.tareaQueCambia != null)) {
      final t = tareas.where((t) => t.id == r.tareaQueCambia).firstOrNull;
      if (t == null) continue;
      await repo.guardarTarea(t.copyWith(fecha: () => r.fecha));
      movidas++;
    }
    final nuevas = elegidos.where((r) => r.tareaQueCambia == null).toList();
    await repo.anadirTareas([
      for (final r in nuevas)
        Tarea(
          id: nuevoId(),
          tipo: r.tipo,
          titulo: r.titulo,
          asignaturaId: r.asignaturaId ?? creadas[r.asignaturaSugerida],
          detalle: r.detalle,
          fecha: r.fecha,
          origen: 'whatsapp',
        ),
    ]);
    if (mounted) Navigator.of(context).pop((nuevas: nuevas.length, movidas: movidas));
  }

  /// "Añadir 3 tareas", "Cambiar 1 fecha", "Añadir 2 y cambiar 1 fecha"...
  String _textoBoton() {
    final elegidos = [
      for (final (i, r) in (_resultado?.recordatorios ?? const <RecordatorioDetectado>[]).indexed)
        if (_marcados[i]) r,
    ];
    final movidas = elegidos.where((r) => r.tareaQueCambia != null).length;
    final nuevas = elegidos.length - movidas;
    if (movidas == 0) return nuevas == 1 ? 'Añadir 1 tarea' : 'Añadir $nuevas tareas';
    final cambiar = movidas == 1 ? '1 fecha' : '$movidas fechas';
    return nuevas == 0 ? 'Cambiar $cambiar' : 'Añadir $nuevas y cambiar $cambiar';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final hoy = soloFecha(ref.read(ahoraProvider));
    final recordatorios = _resultado?.recordatorios ?? const <RecordatorioDetectado>[];
    final n = _marcados.where((m) => m).length;
    final fechaWhatsApp = _resultado?.fechaMensaje;

    return Scaffold(
      appBar: AppBar(title: const Text('Pegar recordatorios')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          Text(
            'En WhatsApp, mantén pulsado el mensaje de recordatorios, toca Copiar y vuelve aquí.',
            style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _texto,
            minLines: 3,
            maxLines: 8,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'RECORDATORIOS: 1. Examen de física el jueves 2. …',
              suffixIcon: _texto.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Borrar texto',
                      icon: const Icon(Symbols.close_rounded),
                      onPressed: _texto.clear,
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: _pegar,
                icon: const Icon(Symbols.content_paste_rounded),
                label: const Text('Pegar'),
              ),
              ActionChip(
                avatar: Icon(Symbols.event_rounded, size: 18, color: c.textoSecundario),
                shape: const StadiumBorder(),
                label: Text(
                  fechaWhatsApp != null
                      ? 'Fechas de WhatsApp'
                      : 'Mensaje de ${_fechaMensaje == hoy ? 'hoy' : fechaRelativa(_fechaMensaje, hoy)}',
                ),
                onPressed: fechaWhatsApp != null ? null : _elegirFechaMensaje,
              ),
            ],
          ),
          const SizedBox(height: 20),
          if (_texto.text.trim().isNotEmpty && recordatorios.isEmpty)
            Tarjeta(
              child: Text(
                'No he encontrado recordatorios. Comprueba que el mensaje tenga puntos (1. 2. 3.) o una cosa por línea.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
            ),
          if (recordatorios.isNotEmpty) ...[
            TituloSeccion(
              recordatorios.length == 1 ? 'He encontrado 1 cosa' : 'He encontrado ${recordatorios.length} cosas',
              extra: 'revísalas',
            ),
            for (final (i, r) in recordatorios.indexed) ...[
              _TarjetaDetectado(
                r: r,
                marcado: _marcados[i],
                hoy: hoy,
                alMarcar: (v) => setState(() => _marcados[i] = v),
                alCambiar: () => setState(() {}),
              ),
              const SizedBox(height: 10),
            ],
          ],
        ],
      ),
      bottomNavigationBar: recordatorios.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: FilledButton.icon(
                  onPressed: n == 0 || _guardando ? null : _guardar,
                  icon: const Icon(Symbols.playlist_add_check_rounded),
                  label: Text(_textoBoton()),
                ),
              ),
            ),
    );
  }
}

/// Una cosa encontrada en el mensaje, con todo editable.
class _TarjetaDetectado extends ConsumerWidget {
  const _TarjetaDetectado({
    required this.r,
    required this.marcado,
    required this.hoy,
    required this.alMarcar,
    required this.alCambiar,
  });

  final RecordatorioDetectado r;
  final bool marcado;
  final DateTime hoy;
  final ValueChanged<bool> alMarcar;
  final VoidCallback alCambiar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final horario = ref.watch(horarioProvider);
    final asignatura = r.asignaturaId == null ? null : horario.asignatura(r.asignaturaId!);
    final vieja = r.tareaQueCambia == null
        ? null
        : ref.watch(tareasProvider).where((t) => t.id == r.tareaQueCambia).firstOrNull;

    Future<void> editarTitulo() async {
      final nuevo = await showDialog<String>(context: context, builder: (_) => _DialogoTexto(inicial: r.titulo));
      if (nuevo != null && nuevo.trim().isNotEmpty) {
        r.titulo = nuevo.trim();
        alCambiar();
      }
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: marcado ? 1 : 0.5,
      child: Tarjeta(
        radio: Radios.tarjetaPequena,
        padding: const EdgeInsets.fromLTRB(4, 8, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (r.esCambio)
              Container(
                margin: const EdgeInsets.fromLTRB(10, 2, 0, 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: c.tarjetaExamenes.fondo, borderRadius: BorderRadius.circular(14)),
                child: Row(
                  children: [
                    Icon(Symbols.event_repeat_rounded, size: 20, color: c.tarjetaExamenes.texto),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        vieja == null
                            ? 'Es un cambio de fecha, pero no encuentro esa tarea: se añadirá como nueva.'
                            : 'Cambio de fecha: «${vieja.titulo}» pasa ${_de(fechaRelativa(vieja.fecha!, hoy))} '
                                '${r.fecha == null ? 'a otro día' : _a(fechaRelativa(r.fecha!, hoy))}.',
                        style: context.textos.bodySmall!.copyWith(color: c.tarjetaExamenes.texto, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            Row(
              children: [
                Checkbox(value: marcado, onChanged: (v) => alMarcar(v ?? false)),
                Expanded(
                  child: InkWell(
                    onTap: editarTitulo,
                    borderRadius: BorderRadius.circular(8),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(r.titulo, style: context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  // Tipo
                  PopupMenuButton<TipoTarea>(
                    tooltip: 'Cambiar tipo',
                    onSelected: (t) {
                      r.tipo = t;
                      alCambiar();
                    },
                    itemBuilder: (_) => [
                      for (final t in TipoTarea.values)
                        PopupMenuItem(
                          value: t,
                          child: Row(children: [Icon(t.icono, size: 20), const SizedBox(width: 10), Text(t.nombre)]),
                        ),
                    ],
                    child: _Etiqueta(icono: r.tipo.icono, texto: r.tipo.nombre),
                  ),
                  // Asignatura
                  _Etiqueta(
                    icono: asignatura != null ? null : (r.asignaturaSugerida != null ? Symbols.add_rounded : Symbols.school_rounded),
                    punto: asignatura?.colorId,
                    texto: asignatura?.nombre ??
                        (r.asignaturaSugerida != null ? 'Crear «${r.asignaturaSugerida}»' : 'Sin asignatura'),
                    alTocar: () async {
                      final e = await elegirAsignatura(context, ref, actual: r.asignaturaId, permitirNinguna: true);
                      if (e == null) return;
                      r.asignaturaId = e.id;
                      r.asignaturaSugerida = null;
                      alCambiar();
                    },
                  ),
                  // Fecha
                  _Etiqueta(
                    icono: Symbols.event_rounded,
                    texto: r.fecha == null
                        ? 'Sin fecha'
                        : capitalizar(fechaRelativa(r.fecha!, hoy)) + (r.fechaSupuesta ? ' (supuesta)' : ''),
                    suave: r.fecha == null || r.fechaSupuesta,
                    alTocar: () async {
                      final f = await showDatePicker(
                        context: context,
                        initialDate: r.fecha ?? DateTime(hoy.year, hoy.month, hoy.day + 1),
                        firstDate: DateTime(hoy.year - 1),
                        lastDate: DateTime(hoy.year + 2),
                      );
                      if (f == null) return;
                      r.fecha = f;
                      r.fechaSupuesta = false;
                      alCambiar();
                    },
                  ),
                ],
              ),
            ),
            if (r.detalle != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 0, 0),
                child: Row(
                  children: [
                    Icon(Symbols.notes_rounded, size: 16, color: c.textoSecundario),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(r.detalle!, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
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

/// Pastilla tocable (tipo, asignatura o fecha).
class _Etiqueta extends StatelessWidget {
  const _Etiqueta({required this.texto, this.icono, this.punto, this.alTocar, this.suave = false});

  final String texto;
  final IconData? icono;
  final String? punto;
  final VoidCallback? alTocar;
  final bool suave;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final contenido = Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: suave ? Colors.transparent : c.superficie2,
        shape: StadiumBorder(
          side: BorderSide(color: suave ? c.textoSecundario.withValues(alpha: 0.5) : Colors.transparent),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (punto != null) ...[PuntoAsignatura(punto!, tamano: 10), const SizedBox(width: 6)],
          if (icono != null) ...[Icon(icono, size: 16, color: c.textoSecundario), const SizedBox(width: 6)],
          Flexible(
            child: Text(
              texto,
              style: context.textos.labelLarge!.copyWith(color: suave ? c.textoSecundario : c.texto),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
    if (alTocar == null) return contenido;
    return InkWell(onTap: alTocar, customBorder: const StadiumBorder(), child: contenido);
  }
}

class _DialogoTexto extends StatefulWidget {
  const _DialogoTexto({required this.inicial});

  final String inicial;

  @override
  State<_DialogoTexto> createState() => _DialogoTextoState();
}

class _DialogoTextoState extends State<_DialogoTexto> {
  late final _control = TextEditingController(text: widget.inicial);

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Título'),
      content: TextField(
        controller: _control,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        onSubmitted: (v) => Navigator.pop(context, v),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(onPressed: () => Navigator.pop(context, _control.text), child: const Text('Guardar')),
      ],
    );
  }
}

/// "de mañana", "del viernes".
String _de(String cuando) => cuando.startsWith('el ') ? 'del ${cuando.substring(3)}' : 'de $cuando';

/// "a mañana", "al viernes".
String _a(String cuando) => cuando.startsWith('el ') ? 'al ${cuando.substring(3)}' : 'a $cuando';
