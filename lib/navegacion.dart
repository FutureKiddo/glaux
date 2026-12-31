import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'comunes/animaciones.dart';
import 'comunes/expresivo.dart';
import 'core/icono_app.dart';
import 'core/plataforma.dart';
import 'datos/puente_navegador.dart';
import 'features/ecosistema/casa_elysium.dart';
import 'features/ecosistema/eco_provider.dart';
import 'features/ecosistema/modelos.dart' show nombreGlauxPorDefecto;
import 'datos/sinc_automatica.dart';
import 'features/ajustes/ajustes_page.dart' show recargarAjustesGuardados;
import 'features/ajustes/sinc_automatica_provider.dart';
import 'core/avisos.dart';
import 'core/compartir.dart';
import 'core/silencio.dart';
import 'features/examenes/pegar_recordatorios_page.dart';
import 'core/reloj.dart';
import 'features/avisos/planificador.dart';
import 'features/horario/semana_page.dart';
import 'features/pomodoro/alarma_page.dart';
import 'features/pomodoro/pomodoro_page.dart';
import 'features/pomodoro/pomodoro_provider.dart';
import 'widgets_android/widgets_android.dart';
import 'features/hoy/hoy_page.dart';
import 'features/yo/yo_page.dart';
import 'datos/repositorio.dart';
import 'features/examenes/editor_tarea.dart';
import 'features/examenes/modelos.dart';
import 'datos/copia_automatica.dart';
import 'features/apuntes/acciones.dart';
import 'features/apuntes/archivos.dart';

import 'dart:io';

import 'features/apuntes/compartir_apuntes.dart';
import 'features/apuntes/paquetes.dart';
import 'escritorio/marco.dart';
import 'escritorio/secciones_pc.dart';
import 'features/asignaturas/asignaturas_page.dart';
import 'features/perfil/imagenes_perfil.dart';

/// Las secciones de Glaux. En el móvil, Hoy es la portada (un hub sin barra de abajo) y
/// las demás se abren encima, con su flecha para volver. En tablet y ordenador están
/// en la barra lateral del marco (escritorio/marco.dart).
enum Seccion { hoy, semana, asignaturas, tu }

/// La pantalla de cada sección.
Widget paginaDe(Seccion s) => switch (s) {
  Seccion.hoy => const HoyPage(),
  Seccion.semana => const SemanaPage(),
  Seccion.asignaturas => const AsignaturasPage(),
  Seccion.tu => const YoPage(),
};

/// Abre una sección: en la barra lateral la elige; en el móvil la abre encima de Hoy
/// (cerrando lo que hubiera). [vista]: en Semana, qué parte (horario, tareas, exámenes...).
void abrirSeccion(BuildContext context, WidgetRef ref, Seccion s, {VistaSemana? vista}) {
  if (vista != null) ref.read(vistaSemanaProvider.notifier).ir(vista);
  final navegador = claveNavegador.currentState ?? Navigator.of(context);
  if (ConBarraLateral.en(context)) {
    navegador.popUntil((r) => r.isFirst);
    ref.read(pestanaProvider.notifier).ir(s.index);
    return;
  }
  navegador.popUntil((r) => r.isFirst);
  if (s == Seccion.hoy) return;
  navegador.push(MaterialPageRoute<void>(builder: (_) => PaginaSeccion(seccion: s)));
}

/// Una sección abierta encima de Hoy (en el móvil): su flecha para volver y la sección.
class PaginaSeccion extends StatelessWidget {
  const PaginaSeccion({super.key, required this.seccion});

  final Seccion seccion;

  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(toolbarHeight: 52), body: paginaDe(seccion));
}

/// Sección elegida en la barra lateral (0 Hoy, 1 Semana, 2 Asignaturas, 3 Tú).
class PestanaNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void ir(int pestana) => state = pestana;
}

final pestanaProvider = NotifierProvider<PestanaNotifier, int>(PestanaNotifier.new);

/// Estructura principal: Hoy (el hub) en el móvil; las cuatro secciones en tablet y ordenador.
class Navegacion extends ConsumerStatefulWidget {
  const Navegacion({super.key});

  @override
  ConsumerState<Navegacion> createState() => _NavegacionState();
}

class _NavegacionState extends ConsumerState<Navegacion> {
  static var _arranqueAtendido = false;
  late final AppLifecycleListener _ciclo;
  late final SincAutomatica _sinc;
  Timer? _esperaAvisos;
  Timer? _esperaWidgets;
  Timer? _esperaCopia;
  Timer? _esperaMinutos;
  StreamSubscription<Uri?>? _enlacesWidgets;
  StreamSubscription<void>? _avisosElysium;

  @override
  void initState() {
    super.initState();
    // Tu icono y tu banner se leen ya, para que «Tú» salga con tus fotos desde el primer momento.
    ref.read(imagenesPerfilProvider);
    _sinc = ref.read(sincAutomaticaProvider);
    _ciclo = AppLifecycleListener(
      // En el móvil, al salir de la app se para la sincronización automática (Android cortaría
      // la red igualmente); en el PC sigue mientras Lucero esté abierto.
      onPause: () {
        if (!esEscritorio) _sinc.parar();
        // Tus apps conectadas: en el móvil deja de escuchar en tiempo real.
        if (!esEscritorio) ref.read(ecoProvider.notifier).callar();
      },
      // Al volver a la app (desde segundo plano): actualiza la hora, pone al día
      // el Pomodoro, vuelve a programar los avisos y busca a los aparatos emparejados.
      onResume: () {
        unawaited(_sinc.empezar());
        ref.read(relojProvider.notifier).actualizar();
        ref.read(pomodoroProvider.notifier).ponerseAlDia();
        _mirarAlarma();
        _aplicarHabitosDelWidget();
        _aplicarTareasDelWidget();
        // Por si ha dado permiso de "No molestar" en Ajustes de Android.
        ref.invalidate(permisoNoMolestarProvider);
        // Por si ha instalado o quitado Elysium Móvil.
        ref.invalidate(elysiumListoProvider);
        _programarAvisos();
        _ponerEcoAlDia();
      },
    );
    Future.microtask(_iniciarAvisos);
    Future.microtask(_empezarSincAutomatica);
    // En el ordenador: el puente con la extensión del navegador (Lucero Enfoque).
    if (esEscritorio && !_enTests) unawaited(ref.read(puenteNavegadorProvider).arrancar());
    // Tus apps conectadas (Cristal, el bloqueador...): lo que haya llegado y el resumen.
    Future.microtask(_ponerEcoAlDia);
    // Si cambia algo de lo que ven las otras apps, se vuelve a publicar (al rato).
    ref.listenManual(firmaResumenProvider, (_, _) => ref.read(ecoProvider.notifier).publicarPronto());
    // Elysium Móvil acaba de entrar en una casa (con Glaux abierta): Glaux entra también.
    _avisosElysium = ref.read(enlaceElysiumProvider).avisos.listen((_) => _entrarConElysium());
  }

  /// Aplica lo que hayan mandado tus otras apps y escucha lo que llegue (si está conectado). Si no
  /// está en ninguna casa y está Elysium Móvil, entra en la suya sin escribir el código.
  void _ponerEcoAlDia() {
    if (!mounted) return;
    final eco = ref.read(ecoProvider.notifier);
    unawaited(
      eco.ponerseAlDia().then((_) async {
        if (!mounted) return;
        eco.escuchar();
        await _entrarConElysium();
      }),
    );
  }

  /// Entra en la casa de Elysium Móvil si toca (contrato CASA v1; solo en Android).
  Future<void> _entrarConElysium() async {
    if (!mounted) return;
    final nombre = nombreGlauxPorDefecto(ladoCorto: MediaQuery.sizeOf(context).shortestSide);
    final eco = ref.read(ecoProvider.notifier);
    try {
      if (await eco.unirseConElysium(nombre) == ResultadoElysium.conectado && mounted) eco.escuchar();
    } on Object catch (e) {
      debugPrint('Ecosistema: no se ha podido entrar con Elysium Móvil: $e');
    }
  }

  static final _enTests = Platform.environment.containsKey('FLUTTER_TEST');

  /// La sincronización automática con los aparatos emparejados (si hay alguno).
  void _empezarSincAutomatica() {
    if (!mounted) return;
    _sinc
      ..nombre = nombreAparato(ladoCorto: MediaQuery.sizeOf(context).shortestSide)
      ..alCambiarAjustes = () {
        if (!mounted) return;
        recargarAjustesGuardados(ref);
        ServicioIcono.actualizarPronto();
      };
    unawaited(_sinc.empezar());
  }

  @override
  void dispose() {
    _ciclo.dispose();
    _esperaAvisos?.cancel();
    _esperaWidgets?.cancel();
    _esperaCopia?.cancel();
    _esperaMinutos?.cancel();
    _enlacesWidgets?.cancel();
    _avisosElysium?.cancel();
    super.dispose();
  }

  Future<void> _iniciarAvisos() async {
    final avisos = ref.read(avisosProvider);
    // El aviso o widget con el que se abrió la app solo cuenta una vez (si
    // Navegacion se vuelve a crear, p. ej. tras borrar los datos, no se repite).
    final primeraVez = !_arranqueAtendido;
    _arranqueAtendido = true;
    // Si los avisos fallan, que al menos los widgets sigan funcionando.
    try {
      await avisos.iniciar(alTocar: _irA);
      // ¿Se ha abierto la app tocando un aviso o un widget?
      if (primeraVez) _irA(await avisos.destinoDeArranque());
      await _mirarAlarma();
    } on Object catch (e, pila) {
      FlutterError.reportError(FlutterErrorDetails(exception: e, stack: pila, library: 'avisos'));
    }
    // Después de cada espera la pantalla puede haberse cerrado (p. ej. al borrar
    // los datos): entonces ya no se puede usar ref.
    if (!mounted) return;
    final widgets = ref.read(widgetsProvider);
    await _aplicarHabitosDelWidget();
    if (!mounted) return;
    await _aplicarTareasDelWidget();
    if (!mounted) return;
    if (primeraVez) _irAEnlace(await widgets.enlaceDeArranque());
    if (!mounted) return;
    // "Compartir → Lucero" desde WhatsApp: abre "Pegar recordatorios" con el texto.
    final compartir = ref.read(compartirProvider);
    compartir.alRecibir(_abrirCompartido, alLlegarArchivos: _guardarArchivosCompartidos);
    if (primeraVez) {
      final texto = await compartir.textoInicial();
      if (texto != null) _abrirCompartido(texto);
      final archivos = await compartir.archivosIniciales();
      if (archivos.isNotEmpty) _guardarArchivosCompartidos(archivos);
    }
    if (!mounted) return;
    _enlacesWidgets = widgets.enlaces.listen(_irAEnlace);
    _programarAvisos();
    _actualizarWidgets();
    // La copia automática semanal, un rato después de abrir (para no frenar el arranque).
    _esperaCopia = Timer(const Duration(seconds: 8), () {
      if (mounted) ref.read(copiaAutomaticaAccionProvider)();
    });
  }

  /// Pasa los datos a los widgets de la pantalla de inicio (esperando un momento
  /// por si llegan varios cambios seguidos).
  void _actualizarWidgets() {
    _esperaWidgets?.cancel();
    _esperaWidgets = Timer(const Duration(seconds: 1), () {
      if (mounted) ref.read(widgetsProvider).guardar(ref.read(datosWidgetsProvider));
    });
  }

  /// Espera un momento por si llegan varios cambios seguidos y programa los avisos.
  void _programarAvisos() {
    _esperaAvisos?.cancel();
    _esperaAvisos = Timer(const Duration(seconds: 2), () {
      if (mounted) ref.read(avisosProvider).programar(ref.read(planAvisosProvider));
    });
  }

  /// Los hábitos marcados en el widget pasan a la app (y se borran de la cola).
  Future<void> _aplicarHabitosDelWidget() async {
    final widgets = ref.read(widgetsProvider);
    final repo = ref.read(repositorioProvider);
    final pendientes = await widgets.habitosPendientes();
    if (pendientes.isEmpty) return;
    for (final MapEntry(key: dia, value: habitos) in pendientes.entries) {
      final fecha = DateTime.tryParse(dia);
      if (fecha == null) continue;
      for (final MapEntry(key: id, value: hecho) in habitos.entries) {
        await repo.marcarHabito(id, fecha, hecho: hecho);
      }
    }
    await widgets.borrarHabitosPendientes();
  }

  /// Las tareas marcadas en el widget de tareas pasan a la app (y se borran de la cola).
  Future<void> _aplicarTareasDelWidget() async {
    final widgets = ref.read(widgetsProvider);
    final repo = ref.read(repositorioProvider);
    final pendientes = await widgets.tareasPendientes();
    if (pendientes.isEmpty) return;
    for (final MapEntry(key: id, value: hecha) in pendientes.entries) {
      await repo.marcarHecha(id, hecha);
    }
    await widgets.borrarTareasPendientes();
  }

  /// PDF, fotos... que llegan de otra app: a Apuntes, preguntando dónde.
  Future<void> _guardarArchivosCompartidos(List<String> rutas) async {
    if (!mounted) return;
    // A Apuntes, sin lo que hubiera abierto encima (si no, se cambia de pestaña por detrás).
    Navigator.of(context).popUntil((r) => r.isFirst);
    _irAApuntes();
    // Apuntes que comparte un compañero (paquete .lucero).
    final paquetes = rutas.where(esPaquete).toList();
    for (final p in paquetes) {
      final bytes = await File(p).readAsBytes();
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => RecibirPaquetePage(bytes: bytes)));
    }
    final resto = rutas.where((r) => !paquetes.contains(r)).toList();
    if (resto.isEmpty || !mounted) return;
    await guardarEn(context, ref, [
      for (final r in resto) ArchivoNuevo(nombre: r.split(RegExp(r'[/\\]')).last, ruta: r),
    ]);
  }

  void _abrirCompartido(String texto) {
    if (!mounted || texto.trim().isEmpty) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
    abrirPegarRecordatorios(context, ref, textoInicial: texto);
  }

  /// Si está sonando la alarma del Pomodoro (p. ej. al volver a la app), su pantalla para pararla.
  Future<void> _mirarAlarma() async {
    if (await ref.read(avisosProvider).alarmaSonando() && mounted) abrirAlarma(context);
  }

  /// Al tocar un aviso: lleva a su sitio.
  /// Un enlace de un widget, de un atajo o de Elysium: glaux://ruta, y en el Pomodoro a veces
  /// con ?accion=empezar|pausar|parar (los botones del widget de Elysium, android/.../Elysium.kt).
  void _irAEnlace(Uri? enlace) {
    if (enlace == null || !mounted) return;
    _irA(enlace.host);
    if (enlace.host == 'pomodoro' && mounted) {
      final pomodoro = ref.read(pomodoroProvider.notifier);
      final enMarcha = ref.read(pomodoroProvider).enMarcha;
      switch (enlace.queryParameters['accion']) {
        case 'empezar' when !enMarcha:
          pomodoro.empezar();
        case 'pausar':
          pomodoro.pausar();
        case 'parar':
          pomodoro.reiniciar();
      }
    }
  }

  void _irA(String? destino) {
    if (destino == null || !mounted) return;
    // La alarma sale encima de lo que estuvieras haciendo (al pararla, vuelves ahí).
    if (destino == kDestinoAlarma || destino == kDestinoAlarmaPrueba) {
      // Al tocar el aviso se quita (y se calla); con el móvil bloqueado sigue sonando hasta «Parar».
      abrirAlarma(context, prueba: destino == kDestinoAlarmaPrueba, sonar: false);
      return;
    }
    final navegador = Navigator.of(context);
    navegador.popUntil((r) => r.isFirst);
    // En minúsculas: Uri las pasa así (glaux://nuevaTarea llega como «nuevatarea»).
    switch (destino.toLowerCase()) {
      case 'pomodoro':
        navegador.push(MaterialPageRoute<void>(builder: (_) => const PomodoroPage()));
      case 'tareas':
        abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.tareas);
      case 'examenes':
        abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.examenes);
      case 'notas':
        abrirSeccion(context, ref, Seccion.asignaturas);
        navegador.push(MaterialPageRoute<void>(builder: (_) => const PaginaNotas()));
      case 'pegar':
        abrirPegarRecordatorios(context, ref);
      case 'nuevatarea':
        abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.tareas);
        mostrarEditorTarea(context);
      case 'nuevoexamen':
        abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.examenes);
        mostrarEditorTarea(context, tipoInicial: TipoTarea.examen);
      case 'temario':
        _irAApuntes();
      case 'horario':
        abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.horario);
      case 'habitos':
        // Con los hábitos en Ethia, esto abre el horario (VistaSemanaNotifier.ir lo cambia).
        abrirSeccion(context, ref, Seccion.semana, vista: VistaSemana.habitos);
      case 'hoy':
        abrirSeccion(context, ref, Seccion.hoy);
    }
  }

  /// Asignaturas (donde están los apuntes).
  void _irAApuntes() => abrirSeccion(context, ref, Seccion.asignaturas);

  @override
  Widget build(BuildContext context) {
    final pestana = ref.watch(pestanaProvider).clamp(0, Seccion.values.length - 1);
    // Si cambian las tareas, los hábitos o los ajustes de avisos, se reprograman.
    ref.listen(planAvisosProvider, (_, _) => _programarAvisos());
    // Y lo mismo con los widgets de la pantalla de inicio.
    ref.listen(datosWidgetsProvider, (_, _) => _actualizarWidgets());
    // Al acabar un bloque o un descanso con la app delante: la pantalla de la alarma.
    ref.listen(finDeFaseProvider, (_, fin) {
      final ajustes = ref.read(ajustesAvisosProvider);
      final ciclo = WidgetsBinding.instance.lifecycleState;
      final delante = ciclo == AppLifecycleState.resumed || ciclo == AppLifecycleState.inactive;
      if (fin != null && ajustes.pomodoro && ajustes.alarmaPomodoro && delante) abrirAlarma(context);
    });
    // Tablet y ordenador: las secciones están en la barra lateral del marco (escritorio/marco.dart).
    // IndexedStack mantiene cada sección "viva" al cambiar (no pierde el scroll).
    if (ConBarraLateral.en(context)) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        body: IndexedStack(
          index: pestana,
          children: [
            for (final s in Seccion.values)
              TickerMode(
                // Las secciones que no se ven no animan nada (no gastan batería).
                enabled: s.index == pestana,
                // En el ordenador, sus pantallas de PC (escritorio/secciones_pc.dart).
                child: PestanaAnimada(activa: s.index == pestana, child: esEscritorio ? SeccionPc(seccion: s) : paginaDe(s)),
              ),
          ],
        ),
      );
    }
    // Móvil: Hoy es la portada, sin barra de abajo (las demás secciones se abren desde ahí).
    return const Scaffold(body: FondoAurora(child: HoyPage()));
  }
}
