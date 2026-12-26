// Semana › ⋮ › Horario desde una foto: hacer (o elegir) una foto del horario,
// leerla en el móvil y aclarar lo que no se haya entendido antes de ponerlo.
import 'dart:io' show File;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../datos/repositorio.dart';
import '../../theme/colores_comfy.dart';
import '../examenes/analizador_recordatorios.dart' show normalizar;
import 'compartir_horario.dart';
import 'foto_horario.dart';
import 'horario_provider.dart';
import 'jornada.dart';
import 'modelos.dart';
import 'selectores.dart';

/// Hace o elige la foto y lee su texto. Se cambia en los tests.
abstract class LectorFotos {
  /// Ruta de la foto (null si se cancela).
  Future<String?> elegir({required bool camara});

  /// Las palabras de la foto con su sitio.
  Future<List<PalabraLeida>> leer(String ruta);
}

/// Con la cámara o la galería de Android y ML Kit (lee el texto en el móvil, sin internet).
class LectorFotosMlKit implements LectorFotos {
  @override
  Future<String?> elegir({required bool camara}) async =>
      (await ImagePicker().pickImage(source: camara ? ImageSource.camera : ImageSource.gallery, maxWidth: 3000))?.path;

  @override
  Future<List<PalabraLeida>> leer(String ruta) async {
    final lector = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final leido = await lector.processImage(InputImage.fromFilePath(ruta));
      return [
        for (final bloque in leido.blocks)
          for (final linea in bloque.lines)
            for (final palabra in linea.elements) PalabraLeida(palabra.text, palabra.boundingBox),
      ];
    } finally {
      await lector.close();
    }
  }
}

final lectorFotosProvider = Provider<LectorFotos>((ref) => LectorFotosMlKit());

enum _Fase { elegir, leyendo, revisar, error }

const _letrasDias = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
const _nombresDias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];

String nombreDiaSemana(int dia) => _nombresDias[dia - 1];

class FotoHorarioPage extends ConsumerStatefulWidget {
  const FotoHorarioPage({super.key});

  @override
  ConsumerState<FotoHorarioPage> createState() => _FotoHorarioPageState();
}

class _FotoHorarioPageState extends ConsumerState<FotoHorarioPage> {
  var _fase = _Fase.elegir;
  String? _foto;
  LecturaHorario? _lectura;

  /// Lo que se ha entendido de cada texto leído (agrupados: "MAT" y "Mat." son lo mismo).
  final _interpretaciones = <String, Interpretacion>{};

  /// Casillas cambiadas a mano: (fila, día) → asignatura (null = vacía).
  final _casillas = <(int, int), String?>{};
  var _usarHoras = true;
  var _guardando = false;

  List<Asignatura> get _tuyas => ref.read(asignaturasProvider).value ?? const [];

  Future<void> _empezar({required bool camara}) async {
    final lector = ref.read(lectorFotosProvider);
    final String? ruta;
    try {
      ruta = await lector.elegir(camara: camara);
    } on Object {
      _aviso(camara ? 'No se ha podido abrir la cámara.' : 'No se ha podido abrir la galería.');
      return;
    }
    if (ruta == null || !mounted) return;
    setState(() {
      _fase = _Fase.leyendo;
      _foto = ruta;
    });
    LecturaHorario? lectura;
    try {
      lectura = leerHorario(await lector.leer(ruta));
    } on Object {
      lectura = null;
    }
    if (!mounted) return;
    if (lectura == null || lectura.casillasLlenas == 0) {
      setState(() => _fase = _Fase.error);
      return;
    }
    _interpretaciones.clear();
    _casillas.clear();
    final tuyas = _tuyas;
    for (final f in lectura.clases) {
      for (final texto in f.celdas.values) {
        _interpretaciones.putIfAbsent(claveLeida(texto), () => interpretar(texto, tuyas));
      }
    }
    setState(() {
      _lectura = lectura;
      _usarHoras = lectura!.horas != null;
      _fase = _Fase.revisar;
    });
  }

  void _aviso(String texto) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(texto)));
  }

  /// La asignatura que va en una casilla (null = vacía).
  String? _nombreEn(int fila, int dia) {
    if (_casillas.containsKey((fila, dia))) return _casillas[(fila, dia)];
    final texto = _lectura!.filas[fila].celdas[dia];
    return texto == null ? null : _interpretaciones[claveLeida(texto)]?.nombre;
  }

  /// Color de cada asignatura: el suyo si ya la tienes, y uno libre si es nueva.
  Map<String, String> _colores() {
    final tuyas = _tuyas;
    final porNombre = {for (final a in tuyas) normalizar(a.nombre).trim(): a.colorId};
    final usadas = [...tuyas];
    final colores = <String, String>{};
    for (final (i, f) in _lectura!.filas.indexed) {
      for (final dia in _lectura!.dias) {
        final nombre = _nombreEn(i, dia);
        if (nombre == null || f.esRecreo || colores.containsKey(nombre)) continue;
        final color = porNombre[normalizar(nombre).trim()] ?? colorLibre(usadas);
        usadas.add(Asignatura(id: nombre, nombre: nombre, colorId: color));
        colores[nombre] = color;
      }
    }
    return colores;
  }

  Future<void> _aclararGrupo(String clave, String leido) async {
    final elegido = await _preguntar(leido, _interpretaciones[clave]?.nombre);
    if (elegido == null) return;
    setState(() {
      _interpretaciones[clave] = _interpretaciones[clave]!.conNombre(elegido.nombre);
      // Las casillas cambiadas a mano con este texto vuelven a seguir al grupo.
      _casillas.removeWhere((k, _) => switch (_lectura!.filas[k.$1].celdas[k.$2]) {
            final t? => claveLeida(t) == clave,
            null => false,
          });
    });
  }

  Future<void> _aclararCasilla(int fila, int dia) async {
    final leido = _lectura!.filas[fila].celdas[dia];
    final elegido = await _preguntar(leido ?? '', _nombreEn(fila, dia), casilla: (fila, dia));
    if (elegido == null) return;
    setState(() => _casillas[(fila, dia)] = elegido.nombre);
  }

  Future<({String? nombre})?> _preguntar(String leido, String? actual, {(int, int)? casilla}) {
    return showModalBottomSheet<({String? nombre})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _HojaAclarar(
        leido: leido,
        actual: actual,
        tuyas: _tuyas,
        titulo: casilla == null
            ? null
            : '${_nombresDia(casilla.$2)}, ${_franjaTexto(casilla.$1)}',
      ),
    );
  }

  String _nombresDia(int dia) => capitalizar(nombreDiaSemana(dia));

  String _franjaTexto(int fila) {
    final f = _lectura!.filas[fila];
    final n = _lectura!.filas.take(fila + 1).where((x) => !x.esRecreo).length;
    return f.inicio == null ? '$nª clase' : 'a las ${hora(f.inicio!)}';
  }

  Future<void> _guardar() async {
    final lectura = _lectura!;
    final colores = _colores();
    final clases = <(int, int, String, String?)>[];
    var franja = 0;
    for (final (i, f) in lectura.filas.indexed) {
      if (f.esRecreo) continue;
      for (final dia in lectura.dias) {
        final nombre = _nombreEn(i, dia);
        if (nombre == null) continue;
        final texto = f.celdas[dia];
        clases.add((dia, franja, nombre, texto == null ? null : separarAula(texto).$2));
      }
      franja++;
    }
    if (clases.isEmpty) {
      _aviso('No hay ninguna clase para poner.');
      return;
    }
    final tenias = (ref.read(filasClasesProvider).value ?? const []).isNotEmpty;
    if (tenias) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          icon: const Icon(Symbols.swap_horiz_rounded),
          title: const Text('¿Cambiar tu horario por este?'),
          content: const Text(
            'Las clases de ahora se cambiarán por las de la foto. Tus asignaturas, '
            'notas y tareas no se tocan.',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
            TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cambiar')),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _guardando = true);
    final actual = ref.read(jornadaProvider);
    final horas = lectura.horas;
    final jornada = (_usarHoras && horas != null
            ? actual.conNormal(horas)
            : actual.copyWith(numClases: franja > actual.numClases ? franja : actual.numClases))
        .copyWith(diasLectivos: {...actual.diasLectivos, ...lectura.dias});
    try {
      await importarHorario(
        ref.read(baseDatosProvider),
        HorarioCompartido(
          de: null,
          asignaturas: [for (final MapEntry(key: n, value: c) in colores.entries) Asignatura(id: n, nombre: n, colorId: c)],
          clases: clases,
          jornada: jornada,
        ),
      );
      ref.read(jornadaProvider.notifier).cambiar(jornada);
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      Navigator.of(context).pop();
      messenger.showSnackBar(const SnackBar(content: Text('¡Horario puesto! Toca una clase para cambiarla.')));
    } on Object catch (e) {
      _aviso('No se ha podido guardar el horario ($e)');
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(asignaturasProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Horario desde una foto'),
        actions: [
          if (_fase == _Fase.revisar)
            IconButton(
              tooltip: 'Otra foto',
              icon: const Icon(Symbols.add_a_photo_rounded),
              onPressed: () => setState(() => _fase = _Fase.elegir),
            ),
        ],
      ),
      body: switch (_fase) {
        _Fase.elegir => _Elegir(alElegir: _empezar),
        _Fase.leyendo => const _Leyendo(),
        _Fase.error => _Elegir(alElegir: _empezar, error: true),
        _Fase.revisar => _revision(context),
      },
      bottomNavigationBar: _fase != _Fase.revisar
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                child: FilledButton.icon(
                  onPressed: _guardando ? null : _guardar,
                  icon: const Icon(Symbols.check_rounded),
                  label: const Text('Poner este horario'),
                ),
              ),
            ),
    );
  }

  Widget _revision(BuildContext context) {
    final c = context.colores;
    final lectura = _lectura!;
    final horas = lectura.horas;
    final colores = _colores();
    // Los textos leídos, agrupados, con los dudosos primero.
    final grupos = <String, ({String ejemplo, int veces})>{};
    for (final f in lectura.clases) {
      for (final t in f.celdas.values) {
        final k = claveLeida(t);
        final g = grupos[k];
        grupos[k] = (ejemplo: g?.ejemplo ?? separarAula(t).$1, veces: (g?.veces ?? 0) + 1);
      }
    }
    final orden = grupos.keys.toList()
      ..sort((a, b) {
        final sa = _interpretaciones[a]!.seguro ? 1 : 0;
        final sb = _interpretaciones[b]!.seguro ? 1 : 0;
        return sa != sb ? sa - sb : grupos[b]!.veces - grupos[a]!.veces;
      });
    final dudosos = orden.where((k) => !_interpretaciones[k]!.seguro).length;
    final dias = lectura.dias;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Tarjeta(
          child: Row(
            children: [
              if (_foto != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 56,
                    height: 56,
                    child: Image.file(
                      File(_foto!),
                      fit: BoxFit.cover,
                      cacheWidth: 200,
                      errorBuilder: (_, _, _) => ColoredBox(
                        color: c.superficie2,
                        child: Icon(Symbols.image_rounded, color: c.textoSecundario),
                      ),
                    ),
                  ),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'He leído ${cuantos(lectura.casillasLlenas, 'clase')}',
                      style: context.textos.titleMedium,
                    ),
                    Text(
                      dias.length == 1
                          ? 'Del ${nombreDiaSemana(dias.first)}'
                          : 'De ${nombreDiaSemana(dias.first)} a ${nombreDiaSemana(dias.last)}'
                              '${dudosos == 0 ? '' : ' · $dudosos por aclarar'}',
                      style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (horas != null) ...[
          const SizedBox(height: 10),
          Tarjeta(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: SwitchListTile(
              secondary: const Icon(Symbols.schedule_rounded),
              title: const Text('Usar las horas de la foto'),
              subtitle: Text(_resumenHoras(horas)),
              value: _usarHoras,
              onChanged: (v) => setState(() => _usarHoras = v),
            ),
          ),
        ],
        const SizedBox(height: 20),
        const TituloSeccion('Aclara lo que he leído'),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            'Toca una para cambiarla. Las que tienen interrogación son las que no tengo claras.',
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
        ),
        Tarjeta(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (final k in orden)
                _FilaAclarar(
                  leido: grupos[k]!.ejemplo,
                  veces: grupos[k]!.veces,
                  interpretacion: _interpretaciones[k]!,
                  color: colores[_interpretaciones[k]!.nombre],
                  alTocar: () => _aclararGrupo(k, grupos[k]!.ejemplo),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        const TituloSeccion('Así queda tu semana'),
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Text(
            'Toca una casilla para cambiar solo esa.',
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
        ),
        Tarjeta(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 12),
          child: Column(
            children: [
              Row(
                children: [
                  const SizedBox(width: 42),
                  for (final d in dias)
                    Expanded(
                      child: Center(
                        child: Text(
                          _letrasDias[d - 1],
                          style: context.textos.labelLarge!.copyWith(color: c.textoSecundario),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              for (final (i, f) in lectura.filas.indexed)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 42,
                        child: Text(
                          f.inicio == null ? '' : hora(f.inicio!),
                          style: context.textos.labelSmall!.copyWith(color: c.textoSecundario),
                        ),
                      ),
                      if (f.esRecreo)
                        Expanded(
                          child: Container(
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: c.superficie2,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Recreo',
                              style: context.textos.labelSmall!.copyWith(color: c.textoSecundario),
                            ),
                          ),
                        )
                      else
                        for (final d in dias)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: _Casilla(
                                nombre: _nombreEn(i, d),
                                colorId: colores[_nombreEn(i, d)],
                                cambiada: _casillas.containsKey((i, d)),
                                alTocar: () => _aclararCasilla(i, d),
                              ),
                            ),
                          ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Entrada a las 8:30 · clases de 55 min · recreo de 30 min tras la 3.ª".
String _resumenHoras(HorasDia h) => [
      'Entrada a las ${hora(h.entrada)}',
      '${cuantos(h.numClases, 'clase')} de ${h.duracionClase} min',
      for (final r in h.recreos) 'recreo de ${r.duracion} min tras la ${r.despuesDeClase}.ª',
    ].join(' · ');

/// Paso 1: elegir la foto (también cuando no se ha podido leer).
class _Elegir extends StatelessWidget {
  const _Elegir({required this.alElegir, this.error = false});

  final Future<void> Function({required bool camara}) alElegir;
  final bool error;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    Widget consejo(IconData icono, String texto) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icono, size: 20, color: c.acentoTexto),
              const SizedBox(width: 10),
              Expanded(child: Text(texto, style: context.textos.bodyMedium)),
            ],
          ),
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        if (error) ...[
          Tarjeta(
            color: c.superficie2,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Symbols.sentiment_dissatisfied_rounded, color: c.acentoTexto),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'No he encontrado un horario en la foto: me hacen falta los días '
                    '(Lunes, Martes… o L, M, X…) y las clases debajo. Prueba con otra más recta y con más luz.',
                    style: context.textos.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        Tarjeta(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Symbols.document_scanner_rounded, size: 36, color: c.acentoTexto),
              const SizedBox(height: 12),
              Text('Tu horario desde una foto', style: context.textos.titleLarge),
              const SizedBox(height: 6),
              Text(
                'Hazle una foto al horario (o elige una que ya tengas). Lo leo aquí mismo, '
                'sin internet, y te enseño lo que he entendido para que aclares lo que no esté bien.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
              const SizedBox(height: 8),
              consejo(Symbols.calendar_view_week_rounded, 'Que se vea entero: los días arriba y las horas a un lado.'),
              consejo(Symbols.light_mode_rounded, 'Recta, con buena luz y sin sombras.'),
              consejo(Symbols.screenshot_rounded, 'También vale una captura del horario que te mandaron.'),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => alElegir(camara: true),
                  icon: const Icon(Symbols.photo_camera_rounded),
                  label: const Text('Hacer una foto'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: () => alElegir(camara: false),
                  icon: const Icon(Symbols.photo_library_rounded),
                  label: const Text('Elegir de la galería'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Leyendo extends StatelessWidget {
  const _Leyendo();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text('Leyendo tu horario…', style: context.textos.titleMedium),
        ],
      ),
    );
  }
}

/// "MAT → Matemáticas" (con interrogación si no está claro).
class _FilaAclarar extends StatelessWidget {
  const _FilaAclarar({
    required this.leido,
    required this.veces,
    required this.interpretacion,
    required this.color,
    required this.alTocar,
  });

  final String leido;
  final int veces;
  final Interpretacion interpretacion;
  final String? color;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final nombre = interpretacion.nombre;
    final marca = color == null ? null : Paletas.colorAsignatura(color!).resolver(Theme.of(context).brightness).marca;
    return Semantics(
      button: true,
      label: 'Leído $leido: ${nombre ?? 'no es una clase'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
          child: Row(
            children: [
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 110),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: c.superficie2, borderRadius: BorderRadius.circular(10)),
                  child: Text(
                    leido,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textos.labelLarge!.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Symbols.arrow_forward_rounded, size: 18, color: c.textoSecundario),
              ),
              if (marca != null) ...[
                Container(width: 10, height: 10, decoration: BoxDecoration(color: marca, shape: BoxShape.circle)),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      nombre ?? 'No es una clase',
                      style: nombre == null
                          ? context.textos.bodyMedium!.copyWith(color: c.textoSecundario, fontStyle: FontStyle.italic)
                          : context.textos.bodyLarge!.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(
                      veces == 1 ? '1 casilla' : '$veces casillas',
                      style: context.textos.labelSmall!.copyWith(color: c.textoSecundario),
                    ),
                  ],
                ),
              ),
              Icon(
                interpretacion.seguro ? Symbols.edit_rounded : Symbols.help_rounded,
                fill: interpretacion.seguro ? 0 : 1,
                size: interpretacion.seguro ? 18 : 22,
                color: interpretacion.seguro ? c.textoSecundario : c.acentoTexto,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Una casilla de la semana, con el color de su asignatura.
class _Casilla extends StatelessWidget {
  const _Casilla({required this.nombre, required this.colorId, required this.cambiada, required this.alTocar});

  final String? nombre;
  final String? colorId;
  final bool cambiada;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final colores = colorId == null ? null : Paletas.colorAsignatura(colorId!).resolver(Theme.of(context).brightness);
    return Semantics(
      button: true,
      label: nombre ?? 'Casilla vacía',
      excludeSemantics: true,
      child: Material(
        color: colores?.fondo ?? Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: nombre == null
              ? BorderSide(color: c.textoSecundario.withValues(alpha: 0.25))
              : (cambiada ? BorderSide(color: c.acentoTexto, width: 1.5) : BorderSide.none),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alTocar,
          child: SizedBox(
            height: 40,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: nombre == null
                    ? Icon(Symbols.add_rounded, size: 14, color: c.textoSecundario.withValues(alpha: 0.6))
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          nombreCorto(nombre!),
                          maxLines: 1,
                          style: context.textos.labelSmall!.copyWith(color: colores!.texto, fontWeight: FontWeight.w800),
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "¿Qué pone en «MAT»?": elegir una asignatura, escribirla o decir que no es una clase.
class _HojaAclarar extends StatefulWidget {
  const _HojaAclarar({required this.leido, required this.actual, required this.tuyas, this.titulo});

  final String leido;
  final String? actual;
  final List<Asignatura> tuyas;

  /// Para una sola casilla: "Martes, a las 9:25".
  final String? titulo;

  @override
  State<_HojaAclarar> createState() => _HojaAclararState();
}

class _HojaAclararState extends State<_HojaAclarar> {
  late final _texto = TextEditingController(text: widget.actual ?? '');

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  void _elegir(String? nombre) => Navigator.of(context).pop((nombre: nombre));

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final b = Theme.of(context).brightness;
    final ideas = widget.leido.trim().isEmpty
        ? const <String>[]
        : sugerencias(widget.leido, widget.tuyas).where((s) => !widget.tuyas.any((a) => a.nombre == s)).toList();
    Widget chip(String nombre, {String? colorId}) {
      final marca = colorId == null ? null : Paletas.colorAsignatura(colorId).resolver(b).marca;
      return ActionChip(
        avatar: marca == null
            ? null
            : Container(width: 10, height: 10, decoration: BoxDecoration(color: marca, shape: BoxShape.circle)),
        label: Text(nombre),
        onPressed: () => _elegir(nombre),
      );
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.titulo != null)
                Text(widget.titulo!, style: context.textos.labelLarge!.copyWith(color: c.acentoTexto)),
              Text(
                widget.leido.trim().isEmpty ? '¿Qué clase va aquí?' : '¿Qué pone en «${widget.leido.trim()}»?',
                style: context.textos.titleLarge,
              ),
              const SizedBox(height: 4),
              Text(
                'Elige la asignatura o escribe bien su nombre.',
                style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _texto,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Nombre de la asignatura',
                  suffixIcon: IconButton(
                    tooltip: 'Usar este nombre',
                    icon: const Icon(Symbols.check_rounded),
                    onPressed: () => _texto.text.trim().isEmpty ? null : _elegir(_texto.text.trim()),
                  ),
                ),
                onSubmitted: (t) => t.trim().isEmpty ? null : _elegir(t.trim()),
              ),
              if (widget.tuyas.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Tus asignaturas', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [for (final a in widget.tuyas) chip(a.nombre, colorId: a.colorId)],
                ),
              ],
              if (ideas.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text('¿Puede ser…?', style: context.textos.labelLarge!.copyWith(color: c.textoSecundario)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 4, children: [for (final s in ideas) chip(s)]),
              ],
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => _elegir(null),
                  icon: const Icon(Symbols.block_rounded),
                  label: Text(widget.titulo == null ? 'No es una clase' : 'Dejar la casilla vacía'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
