// Ajustes › Sincronizar aparatos: juntar los datos del móvil, la tablet y el PC
// por la Wi-Fi de casa (ver lib/datos/sincronizacion.dart).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../comunes/componentes.dart';
import '../../core/formato.dart';
import '../../core/icono_app.dart';
import '../../core/plataforma.dart';
import '../../core/preferencias.dart';
import '../../core/reloj.dart';
import '../../datos/repositorio.dart';
import '../../datos/sinc_automatica.dart';
import '../../datos/sincronizacion.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import 'ajustes_page.dart';
import 'sinc_automatica_provider.dart';
import '../apuntes/archivos.dart';
import '../apuntes/compartir_apuntes.dart';

const _claveUltimoAparato = 'sinc.ultimoAparato';

/// Crea el servidor de "Enseñar mi código" (en los tests se cambia por uno de mentira).
final servidorSincProvider = Provider<ServidorSinc Function(String nombre)>(
  (ref) => (nombre) => ServidorSinc(
        ref.read(baseDatosProvider),
        ref.read(preferenciasProvider),
        nombre: nombre,
        archivos: ref.read(almacenArchivosProvider),
      ),
);

enum _Fase { inicio, ensenando, conectando, hecho, error }

class SincPage extends ConsumerStatefulWidget {
  const SincPage({super.key, this.desdeBienvenida = false});

  /// Abierta desde la bienvenida de un aparato nuevo: traer los datos del otro.
  final bool desdeBienvenida;

  @override
  ConsumerState<SincPage> createState() => _SincPageState();
}

class _SincPageState extends ConsumerState<SincPage> {
  var _fase = _Fase.inicio;
  ServidorSinc? _servidor;
  ConexionSinc? _conexion;
  ResultadoSinc? _resultado;
  String? _error;

  /// Archivos pasados de los que hay que pasar (al sincronizar Apuntes).
  (int, int)? _progreso;
  final _escuchas = <StreamSubscription<Object>>[];

  String get _nombre => nombreAparato(ladoCorto: MediaQuery.sizeOf(context).shortestSide);

  @override
  void dispose() {
    _cerrarServidor();
    super.dispose();
  }

  void _cerrarServidor() {
    for (final e in _escuchas) {
      e.cancel();
    }
    _escuchas.clear();
    _servidor?.dispose();
    _servidor = null;
  }

  Future<void> _ensenar() async {
    final servidor = ref.read(servidorSincProvider)(_nombre);
    try {
      final conexion = await servidor.abrir();
      if (!mounted) {
        await servidor.dispose();
        return;
      }
      _servidor = servidor;
      _escuchas
        ..add(servidor.resultados.listen(_terminado))
        ..add(servidor.errores.listen((e) => _mostrarError(e, cerrar: false)));
      setState(() {
        _conexion = conexion;
        _fase = _Fase.ensenando;
      });
    } on ErrorSinc catch (e) {
      await servidor.dispose();
      _mostrarError(e.motivo);
    } on Object catch (e) {
      await servidor.dispose();
      _mostrarError('No se ha podido empezar ($e)');
    }
  }

  Future<void> _conectar(ConexionSinc conexion) async {
    if (conexion.esPaquete) {
      // Es el QR de unos apuntes que comparte un compañero.
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RecibirPaquetePage(conexion: conexion)));
      return;
    }
    setState(() {
      _fase = _Fase.conectando;
      _progreso = null;
    });
    try {
      final r = await Sincronizacion.conectar(
        conexion,
        ref.read(baseDatosProvider),
        ref.read(preferenciasProvider),
        nombre: _nombre,
        archivos: ref.read(almacenArchivosProvider),
        emparejar: true,
        alProgreso: (hechos, total) {
          if (mounted) setState(() => _progreso = (hechos, total));
        },
      );
      _terminado(r);
    } on ErrorSinc catch (e) {
      _mostrarError(e.motivo);
    } on Object catch (e) {
      _mostrarError('No se ha podido sincronizar ($e)');
    }
  }

  void _terminado(ResultadoSinc r) {
    if (!mounted) return;
    _cerrarServidor();
    final prefs = ref.read(preferenciasProvider);
    if (r.otro != null) prefs.setString(_claveUltimoAparato, r.otro!);
    // Los ajustes pueden haber cambiado: que se vuelvan a leer (colores, horario...).
    recargarAjustesGuardados(ref);
    ServicioIcono.actualizarPronto();
    setState(() {
      _resultado = r;
      _fase = _Fase.hecho;
    });
    // Ya están emparejados: desde ahora se pasan los cambios solos.
    unawaited(ref.read(sincAutomaticaProvider).empezar());
  }

  void _mostrarError(String motivo, {bool cerrar = true}) {
    if (!mounted) return;
    if (!cerrar) {
      // El código sigue en pantalla: solo se avisa.
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(motivo)));
      return;
    }
    _cerrarServidor();
    setState(() {
      _error = motivo;
      _fase = _Fase.error;
    });
  }

  Future<void> _escanear() async {
    final texto = await Navigator.of(context).push<String>(
      MaterialPageRoute(builder: (_) => const EscanearCodigoPage()),
    );
    if (texto == null || !mounted) return;
    final conexion = ConexionSinc.leer(texto);
    if (conexion == null) {
      _mostrarError('Ese QR no es el de «Sincronizar aparatos» de Glaux.');
      return;
    }
    await _conectar(conexion);
  }

  Future<void> _escribir() async {
    final texto = await showDialog<String>(context: context, builder: (_) => const _DialogoCodigo());
    if (texto == null || !mounted) return;
    final conexion = ConexionSinc.leer(texto);
    if (conexion == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Ese código no vale. Cópialo tal cual del otro aparato: «¿Sin cámara? Código para escribir a mano».'),
      ));
      return;
    }
    await _conectar(conexion);
  }

  void _volver() {
    _cerrarServidor();
    setState(() => _fase = _Fase.inicio);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _fase != _Fase.conectando,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.desdeBienvenida ? 'Traer tus datos' : 'Sincronizar aparatos')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: switch (_fase) {
            _Fase.inicio => _inicio(context),
            _Fase.ensenando => _ensenando(context),
            _Fase.conectando => [
                _Esperando(switch (_progreso) {
                  (final h, final t) => 'Pasando archivos de Apuntes: $h de $t…',
                  null => 'Juntando vuestros datos…',
                }),
              ],
            _Fase.hecho => _hecho(context),
            _Fase.error => _fallo(context),
          },
        ),
      ),
    );
  }

  List<Widget> _inicio(BuildContext context) {
    final c = context.colores;
    final prefs = ref.watch(preferenciasProvider);
    final ultima = DateTime.tryParse(prefs.getString(claveUltimaSinc) ?? '');
    final con = prefs.getString(_claveUltimoAparato);
    final hoy = soloFecha(ref.watch(ahoraProvider));
    final parejas = Parejas.leer(prefs);
    return [
      if (parejas.isNotEmpty && !widget.desdeBienvenida) ...[
        TarjetaSincAutomatica(parejas: parejas, alCambiar: () => setState(() {})),
        const SizedBox(height: 16),
      ],
      Tarjeta(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Symbols.devices_rounded, size: 36, color: c.acentoTexto),
            const SizedBox(height: 12),
            Text(
              widget.desdeBienvenida ? '¿Ya usas Glaux en otro aparato?' : 'Tus datos en el móvil, la tablet y el PC',
              style: context.textos.titleLarge,
            ),
            const SizedBox(height: 6),
            Text(
              'Junta lo de este aparato con lo de otro por la Wi-Fi de casa. No hace falta internet '
              'ni cuenta: los datos van directamente de uno a otro, y en cada cosa se queda el cambio más nuevo.',
              style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _ensenar,
                icon: const Icon(Symbols.qr_code_2_rounded),
                label: const Text('Enseñar mi código'),
              ),
            ),
            if (tieneCamara) ...[
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _escanear,
                  icon: const Icon(Symbols.qr_code_scanner_rounded),
                  label: const Text('Escanear el código del otro'),
                ),
              ),
            ],
            const SizedBox(height: 4),
            Center(
              child: TextButton.icon(
                onPressed: _escribir,
                icon: const Icon(Symbols.keyboard_rounded),
                label: const Text('Escribir el código a mano'),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      for (final (icono, texto) in [
        (Symbols.wifi_rounded, 'Los dos tienen que estar en la misma Wi-Fi.'),
        (Symbols.qr_code_2_rounded, 'Uno enseña su código y el otro lo escanea (el ordenador no tiene cámara: que lo enseñe él).'),
        if (esEscritorio)
          (Symbols.shield_rounded, 'Si el ordenador pregunta, deja que Glaux use la red local (redes privadas en Windows).'),
        if (esIOS)
          (Symbols.shield_rounded, 'Si el iPhone pregunta, deja que Glaux busque aparatos en tu red local.'),
      ])
        Padding(
          padding: const EdgeInsets.only(bottom: 10, left: 4, right: 4),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icono, size: 20, color: c.textoSecundario),
              const SizedBox(width: 10),
              Expanded(child: Text(texto, style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario))),
            ],
          ),
        ),
      if (ultima != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(
            'Última vez: ${cuandoEs(diasEntre(hoy, soloFecha(ultima)))}${con == null ? '' : ', con $con'}.',
            textAlign: TextAlign.center,
            style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
          ),
        ),
    ];
  }

  List<Widget> _ensenando(BuildContext context) {
    final c = context.colores;
    final conexion = _conexion!;
    return [
      Tarjeta(
        padding: const EdgeInsets.all(22),
        child: Column(
          children: [
            Text('Escanéalo desde el otro aparato', style: context.textos.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 4),
            Text(
              'En su Glaux: Ajustes › Sincronizar aparatos › Escanear el código del otro.',
              textAlign: TextAlign.center,
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 18),
            CodigoConexion(conexion: conexion),
            const SizedBox(height: 18),
            const _Esperando('Esperando al otro aparato…', pequeno: true),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Center(child: TextButton(onPressed: _volver, child: const Text('Cancelar'))),
    ];
  }

  List<Widget> _hecho(BuildContext context) {
    final c = context.colores;
    final r = _resultado!;
    return [
      const SizedBox(height: 24),
      Icon(Symbols.check_circle_rounded, fill: 1, size: 72, color: c.acentoTexto),
      const SizedBox(height: 16),
      Text(
        r.otro == null ? '¡Sincronizado!' : '¡Sincronizado con ${r.otro}!',
        textAlign: TextAlign.center,
        style: context.textos.headlineSmall,
      ),
      const SizedBox(height: 8),
      Text(
        '${r.descripcion} Ahora los dos aparatos tienen lo mismo.',
        textAlign: TextAlign.center,
        style: context.textos.bodyLarge!.copyWith(color: c.textoSecundario),
      ),
      const SizedBox(height: 20),
      Tarjeta(
        color: c.tarjetaMedia.fondo,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Symbols.sync_rounded, color: c.tarjetaMedia.texto),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Ya estáis emparejados: a partir de ahora, cuando los dos tengáis Glaux abierto en la misma Wi-Fi, '
                'los cambios se pasarán solos. Lo puedes apagar aquí, en Sincronizar aparatos.',
                style: context.textos.bodyMedium!.copyWith(color: c.tarjetaMedia.texto),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 28),
      Center(
        child: FilledButton(
          onPressed: () => Navigator.of(context).maybePop(),
          child: const Text('Listo'),
        ),
      ),
    ];
  }

  List<Widget> _fallo(BuildContext context) {
    final c = context.colores;
    return [
      Tarjeta(
        color: c.superficie2,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Symbols.wifi_off_rounded, color: c.acentoTexto),
            const SizedBox(width: 12),
            Expanded(child: Text(_error ?? 'Algo ha fallado.', style: context.textos.bodyMedium)),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Center(
        child: FilledButton.icon(
          onPressed: _volver,
          icon: const Icon(Symbols.refresh_rounded),
          label: const Text('Probar otra vez'),
        ),
      ),
    ];
  }
}

class _Esperando extends StatelessWidget {
  const _Esperando(this.texto, {this.pequeno = false});

  final String texto;
  final bool pequeno;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    if (pequeno) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2.5)),
          const SizedBox(width: 10),
          Text(texto, style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario)),
        ],
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: 80),
      child: Column(
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 16),
          Text(texto, style: context.textos.titleMedium),
        ],
      ),
    );
  }
}

/// Escribir el código del otro aparato (en el PC, que no tiene cámara).
class _DialogoCodigo extends StatefulWidget {
  const _DialogoCodigo();

  @override
  State<_DialogoCodigo> createState() => _DialogoCodigoState();
}

class _DialogoCodigoState extends State<_DialogoCodigo> {
  final _texto = TextEditingController();

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Symbols.keyboard_rounded),
      title: const Text('Código del otro aparato'),
      content: TextField(
        controller: _texto,
        autofocus: true,
        decoration: InputDecoration(
          hintText: 'El código del otro aparato',
          // pegado tal cual, desde el otro aparato o un mensaje
          suffixIcon: IconButton(
            tooltip: 'Pegar',
            icon: const Icon(Symbols.content_paste_rounded),
            onPressed: () async {
              final datos = await Clipboard.getData(Clipboard.kTextPlain);
              final texto = datos?.text?.trim();
              if (texto != null && texto.isNotEmpty) _texto.text = texto;
            },
          ),
        ),
        onSubmitted: (t) => Navigator.pop(context, t),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        TextButton(onPressed: () => Navigator.pop(context, _texto.text), child: const Text('Conectar')),
      ],
    );
  }
}

/// El QR de una conexión (sincronizar o pasar apuntes) y su código para escribirlo a mano.
/// El código lleva la dirección del aparato en la Wi-Fi: va plegado, solo para quien no tiene cámara
/// (ninguna pantalla enseña direcciones ni puertos a la vista).
class CodigoConexion extends StatefulWidget {
  const CodigoConexion({super.key, required this.conexion});

  final ConexionSinc conexion;

  @override
  State<CodigoConexion> createState() => _CodigoConexionState();
}

class _CodigoConexionState extends State<CodigoConexion> {
  var _abierto = false;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final conexion = widget.conexion;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFFFFFBF5), borderRadius: BorderRadius.circular(Radios.tarjetaPequena)),
          child: QrImageView(
            data: conexion.qr,
            size: 220,
            padding: EdgeInsets.zero,
            eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.circle, color: Color(0xFF17151C)),
            dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.circle, color: Color(0xFF17151C)),
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () => setState(() => _abierto = !_abierto),
          icon: Icon(_abierto ? Symbols.expand_less_rounded : Symbols.expand_more_rounded),
          label: const Text('¿Sin cámara? Código para escribir a mano'),
        ),
        if (_abierto) ...[
          Text('Escríbelo en el otro aparato: «Escribir el código a mano».',
              textAlign: TextAlign.center, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: SelectableText(conexion.codigo, style: context.textos.titleLarge, maxLines: 1),
          ),
          const SizedBox(height: 6),
          TextButton.icon(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: conexion.codigo));
              ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('Código copiado')));
            },
            icon: const Icon(Symbols.content_copy_rounded),
            label: const Text('Copiar el código'),
          ),
        ],
      ],
    );
  }
}

/// Pide el código de otro aparato escrito a mano (el de «¿Sin cámara? Código para escribir a mano»).
Future<String?> escribirCodigo(BuildContext context) =>
    showDialog<String>(context: context, builder: (_) => const _DialogoCodigo());

/// La cámara, para escanear el QR de otro aparato (sincronizar o recibir apuntes).
class EscanearCodigoPage extends StatefulWidget {
  const EscanearCodigoPage({super.key});

  @override
  State<EscanearCodigoPage> createState() => _EscanearCodigoPageState();
}

class _EscanearCodigoPageState extends State<EscanearCodigoPage> {
  final _control = MobileScannerController(formats: const [BarcodeFormat.qrCode]);
  var _hecho = false;

  @override
  void dispose() {
    _control.dispose();
    super.dispose();
  }

  void _detectado(BarcodeCapture captura) {
    if (_hecho) return;
    final texto = captura.barcodes.map((b) => b.rawValue).whereType<String>().firstOrNull;
    if (texto == null || ConexionSinc.leer(texto) == null) return;
    _hecho = true;
    Navigator.of(context).pop(texto);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Scaffold(
      appBar: AppBar(title: const Text('Escanear el código')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Text(
              'Apunta al QR que enseña el otro aparato (el de «Sincronizar aparatos» o el de unos apuntes compartidos).',
              style: context.textos.bodyMedium!.copyWith(color: c.textoSecundario),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(Radios.tarjetaGrande),
                child: MobileScanner(controller: _control, onDetect: _detectado),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// La sincronización automática: si está encendida, cómo va y con qué aparatos (y olvidarlos).
class TarjetaSincAutomatica extends ConsumerWidget {
  const TarjetaSincAutomatica({super.key, required this.parejas, required this.alCambiar});

  final List<Pareja> parejas;
  final VoidCallback alCambiar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colores;
    final sinc = ref.watch(sincAutomaticaProvider);
    final hoy = soloFecha(ref.watch(ahoraProvider));
    return Tarjeta(
      padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
      child: ValueListenableBuilder<EstadoAuto>(
        valueListenable: sinc.estado,
        builder: (context, estado, _) {
          final encendida = sinc.activada;
          final texto = !encendida
              ? 'Apagada: solo cuando sincronices a mano.'
              : switch (estado.fase) {
                  FaseAuto.alDia => 'Al día${estado.con == null ? '' : ' con ${estado.con}'} · hace un momento',
                  FaseAuto.sincronizando => 'Pasando los cambios…',
                  FaseAuto.buscando => 'Buscando a ${parejas.length == 1 ? (parejas.single.nombre ?? 'tu otro aparato') : 'tus aparatos'} en la Wi-Fi…',
                  FaseAuto.apagada => 'Se pondrá en marcha al abrir Glaux.',
                };
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Symbols.sync_rounded, color: c.acentoTexto),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Sincronización automática', style: context.textos.titleMedium)),
                  Switch(
                    value: encendida,
                    onChanged: (si) async {
                      await sinc.activar(si);
                      alCambiar();
                    },
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(left: 36, right: 8),
                child: Text(texto, style: context.textos.bodySmall!.copyWith(color: c.textoSecundario)),
              ),
              const SizedBox(height: 8),
              for (final p in parejas)
                Padding(
                  padding: const EdgeInsets.only(left: 24),
                  child: Row(
                    children: [
                      Icon(Symbols.devices_rounded, size: 18, color: c.textoSecundario),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          [
                            capitalizar(p.nombre ?? 'Otro aparato'),
                            if (p.ultima != null) 'última vez ${cuandoEs(diasEntre(hoy, soloFecha(p.ultima!)))}',
                          ].join(' · '),
                          style: context.textos.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          final si = await showDialog<bool>(
                            context: context,
                            builder: (d) => AlertDialog(
                              title: Text('¿Olvidar ${p.nombre ?? 'este aparato'}?'),
                              content: const Text(
                                'Dejaréis de sincronizaros solos. Los datos de los dos se quedan como están, '
                                'y podéis volver a emparejaros sincronizando a mano.',
                              ),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancelar')),
                                TextButton(onPressed: () => Navigator.pop(d, true), child: const Text('Olvidar')),
                              ],
                            ),
                          );
                          if (si == true) {
                            await sinc.olvidar(p.id);
                            alCambiar();
                          }
                        },
                        child: const Text('Olvidar'),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
