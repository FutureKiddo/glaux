// Ajustes › Tus apps conectadas: une este Lucero con Cristal, el bloqueador,
// el launcher, Jarvis... por la base de datos común (ver eco_provider.dart).
import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../comunes/componentes.dart';
import '../../comunes/expresivo.dart';
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../theme/colores_comfy.dart';
import '../../theme/tema_app.dart';
import 'casa_elysium.dart';
import 'castigos.dart';
import 'eco_provider.dart';
import 'modelos.dart';

class EcosistemaPage extends ConsumerStatefulWidget {
  const EcosistemaPage({super.key});

  @override
  ConsumerState<EcosistemaPage> createState() => _EcosistemaPageState();
}

class _EcosistemaPageState extends ConsumerState<EcosistemaPage> {
  var _trabajando = false;

  /// Elysium Móvil ha dicho que aún no está en ninguna casa: se ofrece «Enlazar con tu PC».
  var _sinCasa = false;

  /// Elysium Móvil no ha contestado (una versión sin CASA, sin red...): queda el código de 8 letras.
  var _sinRespuesta = false;
  CodigoEco? _codigo;
  Timer? _caduca;
  Future<(List<AparatoEco>, String?)>? _aparatos;

  @override
  void initState() {
    super.initState();
    if (ref.read(ecoProvider).conectado) {
      _cargarAparatos();
      unawaited(ref.read(ecoProvider.notifier).ponerseAlDia());
    }
  }

  @override
  void dispose() {
    _caduca?.cancel();
    super.dispose();
  }

  void _cargarAparatos() {
    final f = _leerAparatos();
    setState(() {
      _aparatos = f;
    });
  }

  /// Los aparatos de la casa y cuál es este.
  Future<(List<AparatoEco>, String?)> _leerAparatos() async {
    final n = ref.read(ecoProvider.notifier);
    return (await n.aparatos(), await n.yo());
  }

  /// Hace [accion] enseñando que está trabajando, y cuenta el error si falla.
  Future<bool> _hacer(Future<void> Function() accion) async {
    setState(() => _trabajando = true);
    try {
      await accion();
      return true;
    } on ErrorEco catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.motivo), persist: false));
      }
      return false;
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  String _nombrePorDefecto() => nombreGlauxPorDefecto(ladoCorto: MediaQuery.sizeOf(context).shortestSide);

  Future<void> _empezar({required bool conCodigo}) async {
    final resultado = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _DialogoConectar(conCodigo: conCodigo, nombre: _nombrePorDefecto()),
    );
    if (resultado == null) return;
    final (nombre, codigo) = resultado;
    final n = ref.read(ecoProvider.notifier);
    final ok = await _hacer(() => conCodigo ? n.unirse(codigo, nombre) : n.crear(nombre));
    if (!ok || !mounted) return;
    n.escuchar();
    _cargarAparatos();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(conCodigo ? 'Conectado. Ya compartes tus datos con tus otras apps.' : 'Listo. Ahora añade tus otras apps con un código.'),
      persist: false,
    ));
  }

  /// Entra en la casa de Elysium Móvil (o se pasa a ella) sin escribir el código.
  Future<void> _entrarConElysium() async {
    final n = ref.read(ecoProvider.notifier);
    setState(() => _trabajando = true);
    ResultadoElysium? r;
    String? texto;
    try {
      r = await n.unirseConElysium(_nombrePorDefecto(), aMano: true);
    } on ErrorEco catch (e) {
      texto = e.motivo;
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
    if (!mounted) return;
    setState(() {
      _sinCasa = r == ResultadoElysium.sinCasa;
      _sinRespuesta = r == ResultadoElysium.sinRespuesta;
    });
    if (r == ResultadoElysium.conectado) {
      n.escuchar();
      _cargarAparatos();
    }
    texto ??= switch (r) {
      ResultadoElysium.conectado => 'Conectado. Ya compartes tus datos con tus otras apps.',
      ResultadoElysium.yaEsta => 'Ya estás en la casa de Elysium Móvil.',
      ResultadoElysium.espera => 'Elysium Móvil pide esperar un momento. Vuelve a probar en un minuto.',
      ResultadoElysium.sinRespuesta => 'Elysium Móvil no ha contestado. Ábrelo, mira que tiene internet y vuelve a probar.',
      ResultadoElysium.rechazado => 'Elysium Móvil no ha dejado entrar a Glaux. Pon al día las dos apps y vuelve a probar.',
      ResultadoElysium.sinElysium => 'Hace falta Elysium en este móvil.',
      ResultadoElysium.fallo => ref.read(ecoProvider).error,
      _ => null,
    };
    if (texto != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto), persist: false));
    }
  }

  /// Abre «Enlaza tu PC» en Elysium Móvil.
  Future<void> _abrirEnlazar() async {
    final r = await ref.read(ecoProvider.notifier).abrirEnlazar();
    if (r == 'falta' && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('No se ha podido abrir Elysium Móvil. Ábrelo tú y entra en «Enlaza tu PC».'),
        persist: false,
      ));
    }
  }

  /// Elysium Móvil está en otra casa: pasarse a la suya, si él quiere.
  Future<void> _cambiarDeCasa() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Symbols.swap_horiz_rounded),
        title: const Text('¿Cambiar a la casa de Elysium Móvil?'),
        content: const Text(
          'Este Glaux saldrá de su casa de ahora y entrará en la de Elysium Móvil, la de tu PC. '
          'No se borra nada de Glaux.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cambiar')),
        ],
      ),
    );
    if (ok == true) await _entrarConElysium();
  }

  Future<void> _pedirCodigo() async {
    final n = ref.read(ecoProvider.notifier);
    CodigoEco? nuevo;
    if (!await _hacer(() async => nuevo = await n.nuevoCodigo())) return;
    _caduca?.cancel();
    setState(() => _codigo = nuevo);
    // Al caducar se quita, y al volver se ve quién ha entrado.
    _caduca = Timer(nuevo!.caducaEn.difference(ref.read(ahoraProvider)), () {
      if (mounted) setState(() => _codigo = null);
    });
  }

  Future<void> _quitar(AparatoEco a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(a.icono),
        title: Text('¿Quitar «${a.nombre}»?'),
        content: const Text('Dejará de recibir y de mandar nada. Para volver, hará falta un código nuevo.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Quitar')),
        ],
      ),
    );
    if (ok != true) return;
    if (await _hacer(() => ref.read(ecoProvider.notifier).quitar(a.usuario))) _cargarAparatos();
  }

  Future<void> _desconectar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Symbols.link_off_rounded),
        title: const Text('¿Desconectar este Glaux?'),
        content: const Text(
          'Tus otras apps dejarán de ver tus tareas y tu horario desde aquí, y lo que manden ya no llegará. '
          'No se borra nada de Glaux.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Desconectar')),
        ],
      ),
    );
    if (ok != true) return;
    await _hacer(() => ref.read(ecoProvider.notifier).desconectar());
    if (mounted) setState(() => _aparatos = null);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    final eco = ref.watch(ecoProvider);
    final castigo = ref.watch(castigoHoyProvider);
    final porElysium = ref.watch(casaPorElysiumProvider);
    // Si entra solo (Elysium Móvil avisa con la pantalla abierta), se ven ya sus aparatos.
    ref.listen(ecoProvider.select((e) => e.conectado), (antes, ahora) {
      if (ahora && antes == false) _cargarAparatos();
    });

    return ConAurora(
      child: Scaffold(
        appBar: AppBar(title: const Text('Tus apps conectadas')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Tarjeta(
              color: c.tarjetaClases.fondo,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  IconoEnForma(
                    icono: Symbols.hub_rounded,
                    color: c.tarjetaClases.fondo,
                    fondo: c.tarjetaClases.texto,
                    tamano: 52,
                    lobulos: 12,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Todo junto', style: textoGrande(context).copyWith(fontSize: 26, color: c.tarjetaClases.texto)),
                        const SizedBox(height: 6),
                        Text(
                          'Glaux comparte tu horario, tus tareas y tus hábitos con tus otras apps (Elysium en el PC, '
                          'el bloqueador, el launcher, Jarvis…), y ellas le mandan cosas: un botón del Stream Deck '
                          'marca «Beber agua», el bloqueador suma minutos de castigo…',
                          style: context.textos.bodyMedium!.copyWith(color: c.tarjetaClases.texto),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_trabajando) const LinearProgressIndicator(),
            if (eco.conectado)
              ..._conectado(eco, castigo)
            else if (porElysium)
              ..._sinConectarConElysium(eco)
            else
              ..._sinConectar(eco),
          ],
        ),
      ),
    );
  }

  /// Lo que salió mal la última vez (sin internet, lo quitaron desde otro aparato...).
  List<Widget> _error(ConexionEco eco) {
    final c = context.colores;
    if (eco.error == null) return const [];
    return [
      Tarjeta(
        child: Row(children: [
          Icon(Symbols.info_rounded, color: c.textoSecundario),
          const SizedBox(width: 12),
          Expanded(child: Text(eco.error!, style: context.textos.bodyMedium)),
        ]),
      ),
      const SizedBox(height: 12),
    ];
  }

  /// En Android: la casa la enlaza Elysium Móvil, con el QR del PC; Glaux entra solo.
  List<Widget> _sinConectarConElysium(ConexionEco eco) {
    final c = context.colores;
    final listo = ref.watch(elysiumListoProvider).value ?? false;
    return [
      ..._error(eco),
      Tarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(Symbols.desktop_windows_rounded, color: c.acentoTexto),
              const SizedBox(width: 12),
              Expanded(child: Text('Tu PC', style: context.textos.titleMedium)),
            ]),
            const SizedBox(height: 6),
            Text(
              !listo
                  ? 'Para enlazar Glaux con tu PC hace falta Elysium en este móvil.'
                  : _sinRespuesta
                      ? 'Elysium Móvil no ha contestado. Si es una versión de antes, actualízalo; mientras, '
                          'entra con el código de 8 letras que saca Elysium en el PC (Conexiones).'
                      : _sinCasa
                      ? 'Elysium Móvil aún no está enlazado con tu PC. Enlázalo allí con el QR que enseña '
                          'Elysium en el PC: después Glaux entra solo.'
                      : 'Se enlaza una vez en Elysium Móvil, con el QR que enseña Elysium en el PC. '
                          'Después Glaux entra solo en tu casa, y tus tareas y tu horario salen en el PC.',
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
            if (listo) ...[
              const SizedBox(height: 12),
              if (_sinCasa)
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    FilledButton.icon(
                      onPressed: _trabajando ? null : _abrirEnlazar,
                      icon: const Icon(Symbols.qr_code_scanner_rounded),
                      label: const Text('Enlazar con tu PC'),
                    ),
                    TextButton(
                      onPressed: _trabajando ? null : _entrarConElysium,
                      child: const Text('Ya está, entrar'),
                    ),
                  ],
                )
              else
                FilledButton.icon(
                  onPressed: _trabajando ? null : _entrarConElysium,
                  icon: const Icon(Symbols.link_rounded),
                  label: const Text('Entrar con Elysium Móvil'),
                ),
              // Siempre queda el código a mano: nunca sin forma de entrar.
              const SizedBox(height: 4),
              TextButton.icon(
                onPressed: _trabajando ? null : () => _empezar(conCodigo: true),
                icon: const Icon(Symbols.password_rounded),
                label: const Text('Tengo un código'),
              ),
            ],
          ],
        ),
      ),
      const SizedBox(height: 12),
      Text(
        'Hace falta internet. Lo que se comparte va a tu casa en el servidor, y solo lo pueden leer tus '
        'aparatos conectados.',
        style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
      ),
    ];
  }

  List<Widget> _sinConectar(ConexionEco eco) {
    final c = context.colores;
    return [
      ..._error(eco),
      Tarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('¿Es tu primer aparato?', style: context.textos.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Empieza en el móvil: será el principal, el que cuenta tus datos a las demás apps. '
              'Luego, desde aquí, sacas un código para cada una.',
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _trabajando ? null : () => _empezar(conCodigo: false),
              icon: const Icon(Symbols.add_link_rounded),
              label: const Text('Empezar aquí'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Tarjeta(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('¿Ya lo tienes en otro aparato?', style: context.textos.titleMedium),
            const SizedBox(height: 4),
            Text(
              'En ese aparato: Ajustes › Tus apps conectadas › «Añadir otra app», y escribe aquí el código.',
              style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _trabajando ? null : () => _empezar(conCodigo: true),
              icon: const Icon(Symbols.password_rounded),
              label: const Text('Tengo un código'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Text(
        'Hace falta internet. Lo que se comparte va a tu espacio en el servidor de Glaux, '
        'que solo pueden leer tus aparatos conectados.',
        style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
      ),
    ];
  }

  List<Widget> _conectado(ConexionEco eco, int castigo) {
    final c = context.colores;
    final ultima = eco.ultimaVez;
    return [
      // ---------- Elysium Móvil está en otra casa ----------
      if (eco.otraCasa != null) ...[
        Tarjeta(
          child: Row(
            children: [
              Icon(Symbols.swap_horiz_rounded, color: c.acentoTexto),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Elysium está en otra casa', style: context.textos.titleMedium),
                    Text(
                      'Elysium Móvil se ha enlazado con otro PC. Este Glaux sigue en su casa de antes.',
                      style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                    ),
                  ],
                ),
              ),
              TextButton(onPressed: _trabajando ? null : _cambiarDeCasa, child: const Text('Cambiar')),
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
      // ---------- Estado ----------
      Tarjeta(
        child: Row(
          children: [
            Icon(
              eco.error == null ? Symbols.check_circle_rounded : Symbols.cloud_off_rounded,
              fill: 1,
              color: eco.error == null ? c.acentoTexto : c.textoSecundario,
              size: 30,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(eco.error == null ? 'Conectado como «${eco.nombre}»' : 'Sin conexión ahora mismo',
                      style: context.textos.titleMedium),
                  Text(
                    eco.error ??
                        (ultima == null
                            ? 'Poniéndose al día…'
                            : 'Al día: ${fechaCorta(ultima)} a las ${hora(ultima.hour * 60 + ultima.minute)}.'),
                    style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Ponerse al día',
              onPressed: _trabajando
                  ? null
                  : () => _hacer(() async {
                        await ref.read(ecoProvider.notifier).ponerseAlDia();
                        _cargarAparatos();
                      }),
              icon: const Icon(Symbols.sync_rounded),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Tarjeta(
        child: Row(
          children: [
            Icon(eco.soyPrincipal ? Symbols.star_rounded : Symbols.star_outline_rounded,
                fill: eco.soyPrincipal ? 1 : 0, color: c.acentoTexto),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                eco.soyPrincipal
                    ? 'Este es el Glaux principal: sus datos son los que ven tus otras apps.'
                    : 'Tus otras apps ven los datos de otro Glaux (el principal). Este recibe lo que le manden.',
                style: context.textos.bodyMedium,
              ),
            ),
            if (!eco.soyPrincipal)
              TextButton(
                onPressed: _trabajando ? null : () => _hacer(ref.read(ecoProvider.notifier).hacerPrincipal),
                child: const Text('Que sea este'),
              ),
          ],
        ),
      ),
      if (castigo > 0) ...[
        const SizedBox(height: 12),
        Tarjeta(
          child: Row(children: [
            Icon(Symbols.timer_rounded, color: c.acentoTexto),
            const SizedBox(width: 14),
            Expanded(
              child: Text('Hoy llevas $castigo min de castigo: se suman a tu objetivo de estudio.',
                  style: context.textos.bodyMedium),
            ),
          ]),
        ),
      ],
      const SizedBox(height: 22),
      // ---------- Añadir ----------
      const TituloSeccion('Añadir otra app'),
      Tarjeta(
        child: _codigo == null
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Saca un código y escríbelo en la otra app (Elysium: «Conexiones»). '
                    'Vale 10 minutos y una sola vez.',
                    style: context.textos.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _trabajando ? null : _pedirCodigo,
                    icon: const Icon(Symbols.qr_code_2_rounded),
                    label: const Text('Sacar un código'),
                  ),
                ],
              )
            : _VerCodigo(
                codigo: _codigo!,
                alCerrar: () {
                  _caduca?.cancel();
                  setState(() => _codigo = null);
                  _cargarAparatos();
                },
              ),
      ),
      const SizedBox(height: 22),
      // ---------- Aparatos ----------
      const TituloSeccion('Conectados'),
      Tarjeta(
        padding: EdgeInsets.zero,
        child: FutureBuilder<(List<AparatoEco>, String?)>(
          future: _aparatos,
          builder: (context, s) {
            if (s.hasError) {
              return ListTile(
                leading: const Icon(Symbols.cloud_off_rounded),
                title: Text('${s.error}'),
                trailing: IconButton(onPressed: _cargarAparatos, icon: const Icon(Symbols.refresh_rounded)),
              );
            }
            if (!s.hasData) {
              return const Padding(padding: EdgeInsets.all(20), child: Center(child: CircularProgressIndicator()));
            }
            final (lista, yo) = s.data!;
            return Column(
              children: [
                for (final a in lista)
                  ListTile(
                    leading: Icon(a.icono),
                    title: Text(a.nombre),
                    subtitle: Text([
                      a.queEs,
                      if (a.usuario == yo) 'este aparato' else if (a.vistoEn != null) _visto(a.vistoEn!),
                    ].join(' · ')),
                    trailing: a.usuario == yo
                        ? null
                        : IconButton(
                            tooltip: 'Quitar',
                            onPressed: _trabajando ? null : () => _quitar(a),
                            icon: const Icon(Symbols.close_rounded),
                          ),
                  ),
              ],
            );
          },
        ),
      ),
      if (eco.llegadas.isNotEmpty) ...[
        const SizedBox(height: 22),
        const TituloSeccion('Lo último que ha llegado'),
        Tarjeta(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              for (final l in eco.llegadas.take(8))
                ListTile(
                  dense: true,
                  leading: Icon(l.error ? Symbols.error_rounded : Symbols.done_rounded,
                      color: l.error ? c.textoSecundario : c.acentoTexto),
                  title: Text(l.texto),
                  subtitle: Text('${l.desde} · ${_visto(l.en)}'),
                ),
            ],
          ),
        ),
      ],
      const SizedBox(height: 16),
      Center(
        child: TextButton.icon(
          onPressed: _trabajando ? null : _desconectar,
          icon: const Icon(Symbols.link_off_rounded),
          label: const Text('Desconectar este Glaux'),
        ),
      ),
    ];
  }

  /// "hace 5 min", "hoy a las 18:30", "12 nov."
  String _visto(DateTime t) {
    final d = DateTime.now().difference(t);
    if (d.inMinutes < 1) return 'ahora mismo';
    if (d.inMinutes < 60) return 'hace ${d.inMinutes} min';
    if (soloFecha(t) == soloFecha(DateTime.now())) return 'hoy a las ${hora(t.hour * 60 + t.minute)}';
    return fechaCorta(t);
  }
}

/// El código grande, con su QR y el botón de copiar.
class _VerCodigo extends StatelessWidget {
  const _VerCodigo({required this.codigo, required this.alCerrar});

  final CodigoEco codigo;
  final VoidCallback alCerrar;

  @override
  Widget build(BuildContext context) {
    final c = context.colores;
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: const Color(0xFFFFFBF5), borderRadius: BorderRadius.circular(Radios.tarjetaPequena)),
          child: QrImageView(
            data: 'glaux-eco:${codigo.codigo}',
            size: 160,
            padding: EdgeInsets.zero,
            eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.circle, color: Color(0xFF17151C)),
            dataModuleStyle: const QrDataModuleStyle(dataModuleShape: QrDataModuleShape.circle, color: Color(0xFF17151C)),
          ),
        ),
        const SizedBox(height: 12),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: SelectableText(
            codigo.legible,
            style: numeroGrande(context).copyWith(fontSize: 44, letterSpacing: 3),
            semanticsLabel: 'Código ${codigo.codigo.split('').join(' ')}',
          ),
        ),
        Text(
          'Vale hasta las ${hora(codigo.caducaEn.hour * 60 + codigo.caducaEn.minute)} y una sola vez.',
          style: context.textos.bodySmall!.copyWith(color: c.textoSecundario),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            FilledButton.tonalIcon(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: codigo.codigo));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Código copiado'), persist: false),
                );
              },
              icon: const Icon(Symbols.content_copy_rounded),
              label: const Text('Copiar'),
            ),
            TextButton(onPressed: alCerrar, child: const Text('Ya está')),
          ],
        ),
      ],
    );
  }
}

/// Pide el nombre de este aparato (y el código, si se une a una casa que ya existe).
class _DialogoConectar extends StatefulWidget {
  const _DialogoConectar({required this.conCodigo, required this.nombre});

  final bool conCodigo;
  final String nombre;

  @override
  State<_DialogoConectar> createState() => _DialogoConectarState();
}

class _DialogoConectarState extends State<_DialogoConectar> {
  late final _nombre = TextEditingController(text: widget.nombre);
  final _codigo = TextEditingController();

  @override
  void dispose() {
    _nombre.dispose();
    _codigo.dispose();
    super.dispose();
  }

  bool get _vale =>
      _nombre.text.trim().isNotEmpty &&
      (!widget.conCodigo || _codigo.text.replaceAll(RegExp('[^A-Za-z0-9]'), '').length == 8);

  void _aceptar() {
    if (_vale) Navigator.pop(context, (_nombre.text.trim(), _codigo.text.trim()));
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: Icon(widget.conCodigo ? Symbols.password_rounded : Symbols.add_link_rounded),
      title: Text(widget.conCodigo ? 'Conectar con un código' : 'Empezar aquí'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.conCodigo) ...[
            TextField(
              controller: _codigo,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: InputDecoration(
                labelText: 'Código (8 letras y números)',
                suffixIcon: IconButton(
                  tooltip: 'Pegar',
                  onPressed: () async {
                    final t = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
                    if (t != null) setState(() => _codigo.text = t.trim());
                  },
                  icon: const Icon(Symbols.content_paste_rounded),
                ),
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => _aceptar(),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _nombre,
            maxLength: 40,
            decoration: const InputDecoration(labelText: 'Nombre de este aparato', helperText: 'Así lo verás en tus otras apps'),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _aceptar(),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
        FilledButton(onPressed: _vale ? _aceptar : null, child: const Text('Conectar')),
      ],
    );
  }
}
