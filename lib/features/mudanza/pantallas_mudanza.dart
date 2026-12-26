// Las pantallas de la mudanza de Android (lib/datos/mudanza_android.dart). Van ANTES de la app
// normal, en su propia MaterialApp: sin ajustes, sin base de datos, sin Supabase y sin Wi-Fi, para
// que nada se quede con lo de antes en memoria ni gaste la sesión de la otra Glaux.
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/glaux.dart' show LechuzaG, tituloG;
import '../../config/app_info.dart';
import '../../datos/mudanza_android.dart';
import '../../theme/marmol.dart';
import '../../theme/tema_app.dart';

/// La app de la mudanza. [alSeguir] arranca la app normal (después de «Empezar de cero» o de la guía).
class MudanzaApp extends StatelessWidget {
  const MudanzaApp({super.key, required this.estado, required this.mudanza, required this.alSeguir});

  final EstadoMudanza estado;
  final Mudanza mudanza;
  final Future<void> Function() alSeguir;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: kNombreApp,
    debugShowCheckedModeBanner: false,
    theme: construirTema(coloresMarmol),
    themeMode: ThemeMode.dark,
    locale: const Locale('es', 'ES'),
    supportedLocales: const [Locale('es', 'ES')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: PantallaMudanza(estado: estado, mudanza: mudanza, alSeguir: alSeguir),
  );
}

enum _Paso { pregunta, trayendo, listo, fallo }

class PantallaMudanza extends StatefulWidget {
  const PantallaMudanza({super.key, required this.estado, required this.mudanza, required this.alSeguir});

  final EstadoMudanza estado;
  final Mudanza mudanza;
  final Future<void> Function() alSeguir;

  @override
  State<PantallaMudanza> createState() => _PantallaMudanzaState();
}

class _PantallaMudanzaState extends State<PantallaMudanza> {
  late EstadoMudanza _estado = widget.estado;
  _Paso _paso = _Paso.pregunta;
  int _bytes = 0;
  int _total = 0;
  String? _motivo;
  ResultadoMudanza? _resultado;
  bool _ocupado = false;

  Future<void> _traer() async {
    setState(() {
      _paso = _Paso.trayendo;
      _bytes = 0;
      _total = 0;
    });
    final r = await widget.mudanza.traer(
      alAvanzar: (b, t) {
        if (!mounted) return;
        setState(() {
          _bytes = b;
          _total = t;
        });
      },
    );
    if (!mounted) return;
    if (!r.ok) {
      setState(() {
        _paso = _Paso.fallo;
        _motivo = r.motivo;
      });
      return;
    }
    setState(() {
      _paso = _Paso.listo;
      _resultado = r;
    });
    // Un momento para leer «¡Ya está!» y se reinicia (la app vuelve sola, ya con todo).
    await Future<void>.delayed(const Duration(milliseconds: 1600));
    await widget.mudanza.reiniciar();
  }

  Future<void> _deCero() async {
    final si = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Empezar de cero?'),
        content: const Text(
          'Esta Glaux empieza vacía y no te lo vuelve a ofrecer. Tus datos siguen en la de antes: '
          'puedes traerlos después con una copia de seguridad (en la de antes, Ajustes › Copia de seguridad › Exportar).',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Empezar de cero')),
        ],
      ),
    );
    if (si != true) return;
    await widget.mudanza.descartar();
    await widget.alSeguir();
  }

  Future<void> _comprobar() async {
    setState(() => _ocupado = true);
    final e = await widget.mudanza.estado();
    if (!mounted) return;
    setState(() => _ocupado = false);
    if (e == null) return;
    if (e.que == QueMudanza.nada) {
      await widget.alSeguir();
      return;
    }
    if (e.que == _estado.que) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('La de antes aún no es la 2.2.1: instálala encima y vuelve a probar.')),
      );
    }
    setState(() => _estado = e);
  }

  Future<void> _desinstalar() async {
    final ok = await widget.mudanza.desinstalar();
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No se pudo abrir. Hazlo desde Ajustes de Android › Aplicaciones.')),
      );
    }
  }

  Future<void> _irAGlaux() async {
    await widget.mudanza.guiaVista();
    await widget.alSeguir();
  }

  @override
  Widget build(BuildContext context) {
    final (titulo, cuerpo, botones) = switch (_estado.que) {
      QueMudanza.traer || QueMudanza.nada => _traerDatos(context),
      QueMudanza.actualizarVieja => _actualizarVieja(context),
      QueMudanza.guia => _guia(context),
      QueMudanza.yaMudada => _yaMudada(context),
    };
    return Scaffold(
      backgroundColor: Marmol.fondo,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
                    children: [
                      const Align(alignment: AlignmentDirectional.centerStart, child: LechuzaG(tamano: 44, color: Marmol.olivo)),
                      const SizedBox(height: 28),
                      Semantics(header: true, child: Text(titulo, style: tituloG(context, 38))),
                      const SizedBox(height: 14),
                      ...cuerpo,
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: botones),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------ las cuatro pantallas

  (String, List<Widget>, List<Widget>) _traerDatos(BuildContext context) => switch (_paso) {
    _Paso.pregunta => (
      'Trae tus datos',
      [
        const _Texto(
          'Tienes la Glaux de antes en este móvil. Con un toque se vienen aquí tus asignaturas, el horario, '
          'las tareas y los exámenes, los apuntes, tus notas, tus ajustes y tu conexión con Elysium.',
        ),
        const SizedBox(height: 12),
        const _Texto('En la de antes no se borra nada: se queda quieta hasta que la desinstales.'),
        if (_estado.tieneDatos) ...[
          const SizedBox(height: 18),
          const _Aviso(
            icono: Symbols.warning_rounded,
            texto: 'Esta Glaux ya tiene cosas puestas: se sustituyen por las de la de antes.',
          ),
        ],
      ],
      [
        _BotonGrande('Traer mis datos', alTocar: _traer),
        TextButton(onPressed: _deCero, child: const Text('Empezar de cero')),
      ],
    ),
    _Paso.trayendo => (
      'Trayendo tus datos…',
      [
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            minHeight: 12,
            value: _total > 0 ? (_bytes / _total).clamp(0.0, 1.0) : null,
            color: Marmol.olivo,
            backgroundColor: Marmol.panel3,
          ),
        ),
        const SizedBox(height: 14),
        _Texto(_total > 0 ? '${megas(_bytes)} de ${megas(_total)}' : 'Preparando…'),
        const SizedBox(height: 12),
        const _Texto('No cierres Glaux hasta que acabe.'),
      ],
      const [],
    ),
    _Paso.listo => (
      '¡Ya está!',
      [
        _Texto(
          'Han llegado ${_resultado?.archivos ?? 0} archivos (${megas(_resultado?.bytes ?? 0)}). '
          'Glaux se cierra y se vuelve a abrir, ya con todo.',
        ),
      ],
      const [],
    ),
    _Paso.fallo => (
      'No ha salido',
      [
        _Texto(_motivo ?? 'No se pudieron traer los datos.'),
        const SizedBox(height: 12),
        const _Texto('Tu Glaux de antes sigue como estaba.'),
      ],
      [
        _BotonGrande('Volver a probar', alTocar: _traer),
        TextButton(onPressed: _deCero, child: const Text('Empezar de cero')),
      ],
    ),
  };

  (String, List<Widget>, List<Widget>) _actualizarVieja(BuildContext context) => (
    'Primero, actualiza la Glaux de antes',
    const [
      _Texto(
        'Para traer tus datos con un toque, la Glaux de antes tiene que ser la versión 2.2.1. '
        'Instálala encima de la que tienes, como una actualización normal, y vuelve aquí.',
      ),
      SizedBox(height: 18),
      _Aviso(
        icono: Symbols.save_rounded,
        texto: 'Otra forma: en la de antes, Ajustes › Copia de seguridad › Exportar. Aquí, «Empezar de cero» '
            'y luego Ajustes › Copia de seguridad › Importar.',
      ),
    ],
    [
      _BotonGrande(_ocupado ? 'Mirando…' : 'Ya la he actualizado', alTocar: _ocupado ? null : _comprobar),
      TextButton(onPressed: _deCero, child: const Text('Empezar de cero')),
    ],
  );

  (String, List<Widget>, List<Widget>) _guia(BuildContext context) => (
    'Tus datos ya están aquí',
    [
      const _Texto('Cinco cosas, una vez:'),
      const SizedBox(height: 14),
      const _Paso1(1, 'Los avisos', 'En Hoy te saldrá «Activar los avisos»: tócalo para que vuelvan los de exámenes, tareas y el Foco.'),
      const _Paso1(2, '«No molestar» del Foco', 'Si lo usabas, vuelve a darle permiso la primera vez que estudies.'),
      const _Paso1(3, 'Los widgets', 'Quita los de la Glaux de antes y pon los nuevos: mantén pulsada la pantalla de inicio › Widgets › Glaux.'),
      const _Paso1(
        4,
        'Tus otros aparatos',
        'Si usas Glaux en el PC o en la tablet, actualízala allí también: las versiones de antes no entienden a la nueva por la Wi-Fi.',
      ),
      _Paso1(
        5,
        'La Glaux de antes',
        'Ya no hace nada (ni avisos ni internet). Desinstálala cuando quieras.',
        extra: _estado.vieja == 'no'
            ? null
            : OutlinedButton.icon(onPressed: _desinstalar, icon: const Icon(Symbols.delete_rounded), label: const Text('Desinstalar la de antes')),
      ),
    ],
    [_BotonGrande('Ir a Glaux', alTocar: _irAGlaux)],
  );

  (String, List<Widget>, List<Widget>) _yaMudada(BuildContext context) => (
    'Ya usas Glaux nueva',
    [
      const _Texto(
        'Tus datos se fueron a la Glaux nueva. Esta ya no hace nada: ni avisos, ni internet, ni la Wi-Fi con tus otros aparatos.',
      ),
      const SizedBox(height: 12),
      _Texto(
        _estado.nuevaInstalada
            ? 'Puedes desinstalarla: en la nueva está todo.'
            : 'No encuentro la Glaux nueva en el móvil. Si la quitaste, vuelve a instalarla: te traerá otra vez todo desde aquí.',
      ),
    ],
    [
      _BotonGrande('Desinstalar esta', alTocar: _desinstalar),
      if (_estado.nuevaInstalada) TextButton(onPressed: widget.mudanza.abrirGlauxNueva, child: const Text('Abrir Glaux nueva')),
    ],
  );
}

// ------------------------------------------------------------------ piezas

class _Texto extends StatelessWidget {
  const _Texto(this.texto);
  final String texto;

  @override
  Widget build(BuildContext context) =>
      Text(texto, style: Theme.of(context).textTheme.bodyLarge!.copyWith(color: Marmol.texto2, height: 1.4));
}

class _Aviso extends StatelessWidget {
  const _Aviso({required this.icono, required this.texto});
  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(color: Marmol.panel2, borderRadius: BorderRadius.circular(20)),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icono, color: Marmol.olivo, size: 22),
        const SizedBox(width: 12),
        Expanded(child: Text(texto, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: Marmol.texto, height: 1.35))),
      ],
    ),
  );
}

/// Un paso de la guía de después: número, título y qué hacer.
class _Paso1 extends StatelessWidget {
  const _Paso1(this.numero, this.titulo, this.texto, {this.extra});
  final int numero;
  final String titulo;
  final String texto;
  final Widget? extra;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 16, 14),
      decoration: BoxDecoration(color: Marmol.panel, borderRadius: BorderRadius.circular(20)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: const BoxDecoration(color: Marmol.panel3, shape: BoxShape.circle),
            child: Text('$numero', style: tituloG(context, 15, color: Marmol.olivo)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: tituloG(context, 18)),
                const SizedBox(height: 4),
                Text(texto, style: Theme.of(context).textTheme.bodyMedium!.copyWith(color: Marmol.texto2, height: 1.35)),
                if (extra case final e?) ...[const SizedBox(height: 10), e],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _BotonGrande extends StatelessWidget {
  const _BotonGrande(this.texto, {required this.alTocar});
  final String texto;
  final VoidCallback? alTocar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: FilledButton(
      onPressed: alTocar,
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(56),
        backgroundColor: Marmol.olivo,
        foregroundColor: Marmol.sobreOlivo,
        textStyle: tituloG(context, 18),
      ),
      child: Text(texto),
    ),
  );
}
