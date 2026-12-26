// Pasar apuntes a otros alumnos y recibir los suyos:
//  - Por QR, en la misma Wi-Fi: tu Glaux enseña un QR y quien lo escanea se
//    descarga el paquete (pueden escanearlo varios a la vez).
//  - Como archivo .glaux por WhatsApp, Drive, correo...
import '../../config/app_info.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/componentes.dart';
import '../../core/compartir.dart';
import '../../core/plataforma.dart';
import '../../datos/repositorio.dart';
import '../../datos/sincronizacion.dart';
import '../../theme/colores_comfy.dart';
import '../ajustes/sinc_page.dart';
import '../horario/horario_provider.dart';
import '../horario/modelos.dart';
import '../perfil/perfil_provider.dart';
import 'acciones.dart';
import 'apuntes_provider.dart';
import 'archivos.dart';
import 'elegir_sitio.dart';
import 'paquetes.dart';

/// Entrega un paquete .lucero a quien tenga la clave (mientras esté abierto).
class ServidorPaquete {
  ServidorPaquete(this.archivo, {required this.nombre, this.de, Random? azar}) : _azar = azar ?? Random.secure();

  final File archivo;
  final String nombre;
  final String? de;
  final Random _azar;
  HttpServer? _servidor;
  late String _clave;
  final _entregas = StreamController<int>.broadcast();
  var _veces = 0;

  /// Cuántas veces se ha descargado (cada compañero que lo recibe).
  Stream<int> get entregas => _entregas.stream;

  Future<ConexionSinc> abrir({bool soloEsteAparato = false}) async {
    _clave = List.generate(6, (_) => _azar.nextInt(10)).join();
    final s = await HttpServer.bind(soloEsteAparato ? InternetAddress.loopbackIPv4 : InternetAddress.anyIPv4, 0);
    _servidor = s;
    s.listen((p) async {
      final r = p.response;
      try {
        if (claveDe(p.headers.value) != _clave) {
          r.statusCode = HttpStatus.forbidden;
        } else if (p.method == 'GET' && p.uri.path == '/paquete') {
          r.headers.contentType = ContentType.binary;
          await r.addStream(archivo.openRead());
          _entregas.add(++_veces);
        } else {
          r.statusCode = HttpStatus.notFound;
        }
      } on Object {
        r.statusCode = HttpStatus.internalServerError;
      } finally {
        await r.close();
      }
    }, onError: (_) {});
    final ips = soloEsteAparato ? ['127.0.0.1'] : await direccionesWifi();
    if (ips.isEmpty) {
      await cerrar();
      throw const ErrorSinc('Este aparato no está conectado a ninguna Wi-Fi.');
    }
    return ConexionSinc(ips: ips, puerto: s.port, clave: _clave, nombre: de, paquete: nombre);
  }

  Future<void> cerrar() async {
    await _servidor?.close(force: true);
    _servidor = null;
  }

  Future<void> dispose() async {
    await cerrar();
    await _entregas.close();
  }
}

/// Descarga el paquete que enseña otro aparato.
Future<Uint8List> descargarPaquete(ConexionSinc c) async {
  final cliente = HttpClient()..connectionTimeout = const Duration(seconds: 4);
  try {
    for (final ip in c.ips) {
      try {
        final p = await cliente.get(ip, c.puerto, '/paquete');
        p.headers
          ..set(kCabeceraClave, c.clave)
          ..set(kCabeceraClaveVieja, c.clave);
        final r = await p.close().timeout(const Duration(seconds: 20));
        if (r.statusCode == HttpStatus.forbidden) throw const ErrorSinc('La clave no es la buena.');
        final bytes = await r.fold<BytesBuilder>(BytesBuilder(copy: false), (b, d) => b..add(d)).timeout(const Duration(minutes: 5));
        if (r.statusCode == HttpStatus.ok) return bytes.takeBytes();
      } on ErrorSinc {
        rethrow;
      } on Object {
        // Se prueba la siguiente dirección.
      }
    }
  } finally {
    cliente.close(force: true);
  }
  throw const ErrorSinc('No encuentro el otro aparato. ¿Estáis en la misma Wi-Fi y tiene el QR en pantalla?');
}

/// "Compartir con otros alumnos": por QR (misma Wi-Fi) o como archivo.
Future<void> compartirApuntes(BuildContext context, WidgetRef ref, {required Asignatura asignatura, String? carpetaId, String? temaId}) {
  final arbol = ref.read(arbolApuntesProvider);
  final parte = partePara(arbol, asignatura, carpetaId: carpetaId, temaId: temaId);
  final mensajero = ScaffoldMessenger.of(context);
  return menuOpciones(
    context,
    titulo: 'Compartir «${parte.nombre}»',
    subtitulo: 'Con sus temas y archivos. A quien lo reciba le llega ya organizado.',
    opciones: [
      OpcionMenu(Symbols.qr_code_2_rounded, 'Por QR', subtitulo: 'En la misma Wi-Fi; pueden escanearlo varios a la vez', () {
        Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => CompartirApuntesPage(asignatura: asignatura, carpetaId: carpetaId, temaId: temaId),
        ));
      }),
      OpcionMenu(Symbols.attach_file_rounded, 'Como archivo', subtitulo: 'Para mandarlo por WhatsApp, Drive o correo', () async {
        try {
          final f = await crearPaquete(
            arbol: arbol,
            servicio: ref.read(servicioArchivosProvider),
            asignatura: asignatura,
            carpetaId: carpetaId,
            temaId: temaId,
            de: ref.read(perfilProvider).nombre,
          );
          await ref.read(compartirProvider).compartirArchivo(
                f.path,
                nombre: '${parte.nombre}.$extensionPaquete',
                mime: 'application/octet-stream',
                titulo: 'Mandar «${parte.nombre}»',
              );
          if (esEscritorio) {
            mensajero.showSnackBar(SnackBar(content: Text('Guardado en Descargas › Glaux: ${parte.nombre}.$extensionPaquete')));
          }
        } on Object catch (e) {
          mensajero.showSnackBar(SnackBar(content: Text('No se ha podido preparar ($e)')));
        }
      }),
    ],
  );
}

/// Enseña el QR para que otros alumnos se descarguen los apuntes.
class CompartirApuntesPage extends ConsumerStatefulWidget {
  const CompartirApuntesPage({super.key, required this.asignatura, this.carpetaId, this.temaId});

  final Asignatura asignatura;
  final String? carpetaId;
  final String? temaId;

  @override
  ConsumerState<CompartirApuntesPage> createState() => _CompartirApuntesPageState();
}

class _CompartirApuntesPageState extends ConsumerState<CompartirApuntesPage> {
  ServidorPaquete? _servidor;
  ConexionSinc? _conexion;
  ContenidoPaquete? _contenido;
  String? _error;
  var _entregas = 0;
  StreamSubscription<int>? _escucha;

  @override
  void initState() {
    super.initState();
    _preparar();
  }

  Future<void> _preparar() async {
    try {
      final f = await crearPaquete(
        arbol: ref.read(arbolApuntesProvider),
        servicio: ref.read(servicioArchivosProvider),
        asignatura: widget.asignatura,
        carpetaId: widget.carpetaId,
        temaId: widget.temaId,
        de: ref.read(perfilProvider).nombre,
      );
      final contenido = revisarPaquete(await f.readAsBytes());
      final servidor = ServidorPaquete(f, nombre: contenido.nombre, de: contenido.de);
      final conexion = await servidor.abrir();
      if (!mounted) {
        await servidor.dispose();
        return;
      }
      _escucha = servidor.entregas.listen((n) => setState(() => _entregas = n));
      setState(() {
        _servidor = servidor;
        _conexion = conexion;
        _contenido = contenido;
      });
    } on ErrorSinc catch (e) {
      if (mounted) setState(() => _error = e.motivo);
    } on Object catch (e) {
      if (mounted) setState(() => _error = 'No se ha podido preparar ($e)');
    }
  }

  @override
  void dispose() {
    _escucha?.cancel();
    _servidor?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final conexion = _conexion;
    return Scaffold(
      appBar: AppBar(title: const Text('Compartir apuntes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (_error != null)
            Tarjeta(color: c.superficie2, child: Text(_error!, style: context.textos.bodyMedium))
          else if (conexion == null)
            const Padding(padding: EdgeInsets.only(top: 80), child: Center(child: CircularProgressIndicator()))
          else ...[
            Tarjeta(
              padding: const EdgeInsets.all(22),
              child: Column(
                children: [
                  Text('«${_contenido!.nombre}»', style: context.textos.titleLarge, textAlign: TextAlign.center),
                  const SizedBox(height: 4),
                  Text(_contenido!.descripcion,
                      textAlign: TextAlign.center, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
                  const SizedBox(height: 18),
                  CodigoConexion(conexion: conexion),
                  const SizedBox(height: 16),
                  Text(
                    _entregas == 0
                        ? 'Esperando a tus compañeros…'
                        : _entregas == 1
                            ? '1 compañero ya los tiene'
                            : '$_entregas compañeros ya los tienen',
                    style: context.textos.titleSmall!.copyWith(color: _entregas == 0 ? c.textoSecundario : c.acentoTexto),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'En su Glaux: Estudiar › Apuntes › Recibir apuntes › Escanear. Tenéis que estar en la misma Wi-Fi '
              'y esta pantalla, abierta. Le llegan sin estudiar: cada uno lleva su repaso.',
              textAlign: TextAlign.center,
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
          ],
        ],
      ),
    );
  }
}

/// "Recibir apuntes": escanear el QR de un compañero, escribir su código o abrir un .lucero.
Future<void> recibirApuntes(BuildContext context, WidgetRef ref) => menuOpciones(
      context,
      titulo: 'Recibir apuntes',
      subtitulo: 'De un compañero que te los comparte desde su Glaux.',
      opciones: [
        if (tieneCamara)
          OpcionMenu(Symbols.qr_code_scanner_rounded, 'Escanear su QR', () async {
            final texto = await Navigator.of(context).push<String>(
              MaterialPageRoute(builder: (_) => const EscanearCodigoPage()),
            );
            if (texto != null && context.mounted) await _abrirCodigo(context, texto);
          }),
        OpcionMenu(Symbols.keyboard_rounded, 'Escribir su código', () async {
          final texto = await escribirCodigo(context);
          if (texto != null && context.mounted) await _abrirCodigo(context, texto);
        }),
        OpcionMenu(Symbols.folder_zip_rounded, 'Abrir un archivo .glaux', () async {
          final mensajero = ScaffoldMessenger.of(context);
          final List<Uint8List> leidos;
          try {
            final elegidos = await FilePicker.pickFiles(dialogTitle: 'Elige el archivo .glaux (o .lucero, de antes)');
            leidos = [if (elegidos.isNotEmpty) await elegidos.first.readAsBytes()];
          } on Object catch (e) {
            mensajero.showSnackBar(SnackBar(content: Text('No se ha podido abrir el archivo ($e)')));
            return;
          }
          if (leidos.isEmpty || !context.mounted) return;
          final bytes = leidos.single;
          if (!context.mounted) return;
          await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RecibirPaquetePage(bytes: bytes)));
        }),
      ],
    );

Future<void> _abrirCodigo(BuildContext context, String texto) async {
  final conexion = ConexionSinc.leer(texto);
  if (conexion == null) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ese código no es de unos apuntes de Glaux.')));
    return;
  }
  await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RecibirPaquetePage(conexion: conexion)));
}

/// Lo que te pasan: qué trae, y dónde guardarlo.
class RecibirPaquetePage extends ConsumerStatefulWidget {
  const RecibirPaquetePage({super.key, this.conexion, this.bytes});

  final ConexionSinc? conexion;
  final Uint8List? bytes;

  @override
  ConsumerState<RecibirPaquetePage> createState() => _RecibirPaquetePageState();
}

class _RecibirPaquetePageState extends ConsumerState<RecibirPaquetePage> {
  Uint8List? _bytes;
  ContenidoPaquete? _contenido;
  String? _error;
  var _guardando = false;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final bytes = widget.bytes ?? await descargarPaquete(widget.conexion!);
      final contenido = revisarPaquete(bytes);
      if (mounted) {
        setState(() {
          _bytes = bytes;
          _contenido = contenido;
        });
      }
    } on ErrorSinc catch (e) {
      if (mounted) setState(() => _error = e.motivo);
    } on PaqueteInvalido catch (e) {
      if (mounted) setState(() => _error = e.motivo);
    } on Object catch (e) {
      if (mounted) setState(() => _error = 'No se han podido recibir ($e)');
    }
  }

  Future<void> _guardar() async {
    final contenido = _contenido!;
    final destino = await elegirSitio(context, titulo: '¿Dónde guardo «${contenido.nombre}»?', soloCarpetas: true);
    if (destino == null || destino.asignaturaId == null || !mounted) return;
    setState(() => _guardando = true);
    final mensajero = ScaffoldMessenger.of(context);
    final navegador = Navigator.of(context);
    try {
      await importarPaquete(_bytes!, destino,
          repo: ref.read(repositorioProvider), servicio: ref.read(servicioArchivosProvider));
      mensajero.showSnackBar(SnackBar(content: Text('¡Guardados en ${nombreSitio(ref, destino)}! ${contenido.descripcion}')));
      navegador.pop();
    } on Object catch (e) {
      mensajero.showSnackBar(SnackBar(content: Text('No se han podido guardar ($e)')));
      if (mounted) setState(() => _guardando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final contenido = _contenido;
    final asignaturas = ref.watch(horarioProvider).asignaturas;
    return Scaffold(
      appBar: AppBar(title: const Text('Recibir apuntes')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          if (_error != null)
            Tarjeta(
              color: c.superficie2,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Symbols.error_rounded, color: c.acentoTexto),
                  const SizedBox(width: 12),
                  Expanded(child: Text(_error!, style: context.textos.bodyMedium)),
                ],
              ),
            )
          else if (contenido == null)
            Padding(
              padding: const EdgeInsets.only(top: 80),
              child: Column(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(widget.conexion == null ? 'Abriendo…' : 'Recibiendo los apuntes…', style: context.textos.titleMedium),
                ],
              ),
            )
          else ...[
            Tarjeta(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    switch (contenido.tipo) {
                      'tema' => Symbols.article_rounded,
                      _ => Symbols.folder_rounded,
                    },
                    fill: 1,
                    size: 36,
                    color: c.acentoTexto,
                  ),
                  const SizedBox(height: 12),
                  Text(contenido.nombre, style: context.textos.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    [
                      if (contenido.de != null && contenido.de!.isNotEmpty) 'De ${contenido.de}',
                      contenido.descripcion,
                    ].join(' · '),
                    style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _guardando || asignaturas.isEmpty ? null : _guardar,
                      icon: const Icon(Symbols.download_rounded),
                      label: const Text('Guardar en mis apuntes'),
                    ),
                  ),
                  if (asignaturas.isEmpty) ...[
                    const SizedBox(height: 8),
                    Text('Primero crea tus asignaturas en Semana › Horario.',
                        style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Te preguntaré en qué asignatura (y carpeta) lo pongo. Los temas te llegan sin empezar.',
              textAlign: TextAlign.center,
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
          ],
        ],
      ),
    );
  }
}
