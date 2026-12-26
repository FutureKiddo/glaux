// Notificaciones del móvil: avisos de exámenes y tareas, hábitos y Pomodoro.
//
// La app calcula QUÉ avisar (features/avisos/planificador.dart) y este
// servicio se encarga de pedírselo a Android. En los tests se usa
// ServicioAvisosNulo, que no hace nada.
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest_all.dart' as tz_datos;
import 'package:timezone/timezone.dart' as tz;
import 'plataforma.dart';

/// Canales de notificación (Android deja al usuario silenciar cada uno por separado).
enum CanalAviso {
  tareas('tareas', 'Exámenes y tareas', 'Avisos de exámenes, entregas y lo que tienes para mañana', Importance.high),
  habitos('habitos', 'Hábitos', 'Recordatorios de tus hábitos a su hora', Importance.high),
  pomodoroFin('pomodoro_fin', 'Fin del Pomodoro', 'Aviso al acabar cada bloque de concentración o descanso', Importance.max),
  pomodoroAlarma('pomodoro_alarma', 'Alarma del Pomodoro',
      'Suena como un despertador al acabar cada bloque o descanso, hasta que la paras', Importance.max),
  pomodoroCurso('pomodoro_curso', 'Pomodoro en marcha', 'Cuenta atrás mientras estudias', Importance.low);

  const CanalAviso(this.id, this.nombre, this.descripcion, this.importancia);
  final String id;
  final String nombre;
  final String descripcion;
  final Importance importancia;
}

/// Un aviso para una fecha y hora concretas.
class AvisoProgramado {
  const AvisoProgramado({
    required this.id,
    required this.cuando,
    required this.titulo,
    required this.texto,
    required this.canal,
    this.destino,
  });

  final int id;
  final DateTime cuando;
  final String titulo;
  final String texto;
  final CanalAviso canal;

  /// A dónde lleva al tocarlo: 'examenes', 'tareas', 'habitos', 'pomodoro' o 'alarma'.
  final String? destino;

  AvisoProgramado conId(int nuevo) =>
      AvisoProgramado(id: nuevo, cuando: cuando, titulo: titulo, texto: texto, canal: canal, destino: destino);

  @override
  String toString() => 'Aviso($id, $cuando, $titulo)';
}

/// Ids fijos del Pomodoro; los planificados van del 1000 en adelante.
const int kIdPomodoroCurso = 1;
const int kIdPomodoroFinPrimero = 2;
const int kIdPomodoroFinUltimo = 40;

/// La alarma que suena al momento (cuando la programada no ha llegado a saltar).
const int kIdPomodoroAlarmaAhora = 41;
const int kIdPlanificadosDesde = 1000;

/// Cuánto suena la alarma del Pomodoro si nadie la para.
const Duration kDuracionAlarma = Duration(minutes: 3);

/// Destinos de la alarma al tocarla (o al salir sola a pantalla completa).
const String kDestinoAlarma = 'alarma';
const String kDestinoAlarmaPrueba = 'alarma_prueba';

/// Botones de los avisos con la app cerrada: ninguno tiene que hacer nada aquí
/// (el «Parar» de la alarma lo atiende AlarmaPomodoro.kt). Tiene que ser una
/// función suelta para que Android la pueda llamar con la app cerrada.
@pragma('vm:entry-point')
void accionAvisoEnSegundoPlano(NotificationResponse respuesta) {}

/// Un número estable a partir de un texto (para que cada aviso tenga siempre el mismo id).
int idEstable(String clave) {
  var h = 0x811c9dc5;
  for (final c in clave.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0x7fffffff;
  }
  return kIdPlanificadosDesde + h % (0x7fffffff - kIdPlanificadosDesde);
}

abstract class ServicioAvisos {
  /// Prepara las notificaciones. [alTocar] recibe el destino del aviso tocado.
  Future<void> iniciar({required void Function(String? destino) alTocar});

  /// Destino del aviso con el que se abrió la app (si se abrió así).
  Future<String?> destinoDeArranque();
  Future<bool> tienePermiso();
  Future<bool> pedirPermiso();

  /// Sustituye todos los avisos planificados por estos.
  Future<void> programar(List<AvisoProgramado> avisos);

  /// Cuenta atrás fija en la barra de notificaciones (Pomodoro en marcha).
  Future<void> mostrarCuentaAtras({required DateTime fin, required String titulo, required String texto});

  /// Avisos de fin de fase del Pomodoro (sustituye a los anteriores).
  Future<void> programarPomodoro(List<AvisoProgramado> avisos);
  Future<void> cancelarPomodoro();

  /// Hace sonar ya la alarma del Pomodoro, si no está sonando la programada.
  /// Devuelve si suena en el móvil (si no, la app pone su propio sonido).
  Future<bool> sonarAlarma({required String titulo, required String texto});

  /// Calla la alarma (y quita los avisos de fin de fase que se estén viendo).
  Future<void> pararAlarma();

  /// ¿Está sonando ahora la alarma del Pomodoro? (Para enseñar su pantalla al volver a la app.)
  Future<bool> alarmaSonando();

  /// Alarma de prueba dentro de [dentroDe] (para probarla con el móvil bloqueado).
  Future<void> probarAlarma({Duration dentroDe = const Duration(seconds: 10)});

  /// ¿Puede la alarma salir a pantalla completa con el móvil bloqueado? (Android 14 o más nuevo lo pide aparte.)
  Future<bool> puedePantallaCompleta();
  Future<void> pedirPantallaCompleta();
  Future<void> probar();
}

/// En los tests y donde no hay notificaciones: no hace nada.
class ServicioAvisosNulo implements ServicioAvisos {
  final programados = <AvisoProgramado>[];

  @override
  Future<void> iniciar({required void Function(String? destino) alTocar}) async {}
  @override
  Future<String?> destinoDeArranque() async => null;
  @override
  Future<bool> tienePermiso() async => true;
  @override
  Future<bool> pedirPermiso() async => true;
  @override
  Future<void> programar(List<AvisoProgramado> avisos) async => programados
    ..clear()
    ..addAll(avisos);
  @override
  Future<void> mostrarCuentaAtras({required DateTime fin, required String titulo, required String texto}) async {}
  @override
  Future<void> programarPomodoro(List<AvisoProgramado> avisos) async {}
  @override
  Future<void> cancelarPomodoro() async {}
  @override
  Future<bool> sonarAlarma({required String titulo, required String texto}) async => false;
  @override
  Future<void> pararAlarma() async {}
  @override
  Future<bool> alarmaSonando() async => false;
  @override
  Future<void> probarAlarma({Duration dentroDe = const Duration(seconds: 10)}) async {}
  @override
  Future<bool> puedePantallaCompleta() async => true;
  @override
  Future<void> pedirPantallaCompleta() async {}
  @override
  Future<void> probar() async {}
}

/// Avisos de verdad en Android y en iPhone/iPad.
class ServicioAvisosMovil implements ServicioAvisos {
  final _plugin = FlutterLocalNotificationsPlugin();
  bool _listo = false;

  /// La parte de Android de la alarma (MainActivity.kt y AlarmaPomodoro.kt): en
  /// Android la alarma la suena la app, no el aviso (el sonido de un aviso lo
  /// calla el modo silencio, aunque sea "de alarma"); y la pantalla de bloqueo.
  static const _canalAlarma = MethodChannel('glaux/alarma');

  Future<bool> _alarmaAndroid(String metodo, [Map<String, Object?>? datos]) async {
    try {
      await _canalAlarma.invokeMethod<void>(metodo, datos);
      return true;
    } on Object catch (e) {
      debugPrint('Alarma ($metodo): $e');
      return false;
    }
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  IOSFlutterLocalNotificationsPlugin? get _ios =>
      _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();

  @override
  Future<void> iniciar({required void Function(String? destino) alTocar}) async {
    if (_listo) return;
    tz_datos.initializeTimeZones();
    try {
      final zona = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zona.identifier));
    } on Object {
      tz.setLocalLocation(tz.getLocation('Europe/Madrid'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notificacion'),
        // En iPhone el permiso se pide después, con su tarjeta (como en Android).
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => alTocar(r.payload),
      onDidReceiveBackgroundNotificationResponse: accionAvisoEnSegundoPlano,
    );
    _listo = true;
  }

  @override
  Future<String?> destinoDeArranque() async {
    final d = await _plugin.getNotificationAppLaunchDetails();
    return d?.didNotificationLaunchApp ?? false ? d!.notificationResponse?.payload : null;
  }

  @override
  Future<bool> tienePermiso() async {
    if (_ios case final ios?) return (await ios.checkPermissions())?.isEnabled ?? false;
    return await _android?.areNotificationsEnabled() ?? false;
  }

  @override
  Future<bool> pedirPermiso() async {
    if (_ios case final ios?) return await ios.requestPermissions(alert: true, sound: true) ?? false;
    return await _android?.requestNotificationsPermission() ?? false;
  }

  NotificationDetails _detalles(CanalAviso canal, {bool cuentaAtras = false, DateTime? fin}) {
    if (canal == CanalAviso.pomodoroAlarma) return _detallesAlarma;
    return NotificationDetails(
      android: AndroidNotificationDetails(
        canal.id,
        canal.nombre,
        channelDescription: canal.descripcion,
        importance: canal.importancia,
        priority: canal == CanalAviso.pomodoroCurso ? Priority.low : Priority.high,
        icon: 'ic_notificacion',
        color: const Color(0xFFD6F27C),
        category: canal == CanalAviso.pomodoroFin ? AndroidNotificationCategory.alarm : AndroidNotificationCategory.reminder,
        ongoing: cuentaAtras,
        autoCancel: !cuentaAtras,
        silent: cuentaAtras,
        onlyAlertOnce: cuentaAtras,
        // Cuenta atrás en directo hasta [fin] (sin que la app tenga que hacer nada).
        usesChronometer: cuentaAtras,
        chronometerCountDown: cuentaAtras,
        when: fin?.millisecondsSinceEpoch,
        // La hora se ve siempre, como en los avisos de las demás apps (en la cuenta
        // atrás es el cronómetro; en el resto, la hora a la que llegó el aviso).
        showWhen: true,
        timeoutAfter: fin?.difference(DateTime.now()).inMilliseconds.clamp(1000, 1 << 31),
      ),
      iOS: DarwinNotificationDetails(threadIdentifier: canal.id, presentSound: !cuentaAtras),
    );
  }

  /// La alarma en iPhone: un aviso con sonido. (En Android la suena la app:
  /// AlarmaPomodoro.kt, con su propio aviso a pantalla completa.)
  static final _detallesAlarma = NotificationDetails(
    iOS: DarwinNotificationDetails(threadIdentifier: CanalAviso.pomodoroAlarma.id, presentSound: true),
  );

  Future<void> _programarUno(AvisoProgramado a) async {
    if (!a.cuando.isAfter(DateTime.now())) return;
    var canal = a.canal;
    if (esAndroid && canal == CanalAviso.pomodoroAlarma) {
      final ok = await _alarmaAndroid('programar', {
        'id': a.id,
        'cuando': a.cuando.millisecondsSinceEpoch,
        'titulo': a.titulo,
        'texto': a.texto,
        'destino': a.destino ?? kDestinoAlarma,
      });
      if (ok) return;
      // Si no se pudo, al menos el aviso de siempre.
      canal = CanalAviso.pomodoroFin;
    }
    Future<void> programar(AndroidScheduleMode modo) => _plugin.zonedSchedule(
          id: a.id,
          scheduledDate: tz.TZDateTime.from(a.cuando, tz.local),
          notificationDetails: _detalles(canal),
          androidScheduleMode: modo,
          title: a.titulo,
          body: a.texto,
          payload: a.destino,
        );
    try {
      await programar(AndroidScheduleMode.exactAllowWhileIdle);
    } on PlatformException {
      // Sin permiso de alarmas exactas: aviso normal (puede llegar unos minutos tarde).
      await programar(AndroidScheduleMode.inexactAllowWhileIdle);
    }
  }

  @override
  Future<void> programar(List<AvisoProgramado> avisos) async {
    if (!_listo) return;
    try {
      final pendientes = await _plugin.pendingNotificationRequests();
      for (final p in pendientes.where((p) => p.id >= kIdPlanificadosDesde)) {
        await _plugin.cancel(id: p.id);
      }
      for (final a in avisos) {
        await _programarUno(a);
      }
    } on Object catch (e) {
      debugPrint('No se pudieron programar los avisos: $e');
    }
  }

  @override
  Future<void> mostrarCuentaAtras({required DateTime fin, required String titulo, required String texto}) async {
    // En iPhone no hay notificaciones fijas con cuenta atrás (sí avisa al acabar cada fase).
    if (!_listo || esIOS) return;
    await _plugin.show(
      id: kIdPomodoroCurso,
      title: titulo,
      body: texto,
      notificationDetails: _detalles(CanalAviso.pomodoroCurso, cuentaAtras: true, fin: fin),
      payload: 'pomodoro',
    );
  }

  /// Avisos de fin de fase que se están viendo ahora mismo (p. ej. la alarma sonando).
  Future<Set<int>> _finesALaVista() async {
    try {
      return {
        for (final a in await _plugin.getActiveNotifications())
          if (a.id case final id? when id >= kIdPomodoroFinPrimero && id <= kIdPomodoroAlarmaAhora) id,
      };
    } on Object {
      return const {};
    }
  }

  /// Quita los avisos de fin de fase que aún no han saltado. Los que ya se ven se
  /// quedan: al acabar una fase la app reprograma todo, y antes eso cortaba el
  /// aviso (o la alarma) que acababa de salir.
  Future<List<int>> _quitarPendientesPomodoro() async {
    if (esAndroid) await _alarmaAndroid('cancelarPendientes');
    final aLaVista = await _finesALaVista();
    final libres = <int>[];
    for (var id = kIdPomodoroFinPrimero; id <= kIdPomodoroFinUltimo; id++) {
      if (aLaVista.contains(id)) continue;
      await _plugin.cancel(id: id);
      libres.add(id);
    }
    return libres;
  }

  @override
  Future<void> programarPomodoro(List<AvisoProgramado> avisos) async {
    if (!_listo) return;
    final libres = await _quitarPendientesPomodoro();
    for (final (i, a) in avisos.take(libres.length).indexed) {
      await _programarUno(a.conId(libres[i]));
    }
  }

  @override
  Future<void> cancelarPomodoro() async {
    if (!_listo) return;
    await _plugin.cancel(id: kIdPomodoroCurso);
    await _quitarPendientesPomodoro();
  }

  @override
  Future<bool> sonarAlarma({required String titulo, required String texto}) async {
    if (!_listo) return false;
    if (await alarmaSonando()) return true;
    if (esAndroid) return _alarmaAndroid('sonar', {'titulo': titulo, 'texto': texto, 'destino': kDestinoAlarma});
    if (!await tienePermiso()) return false;
    await _plugin.show(
      id: kIdPomodoroAlarmaAhora,
      title: titulo,
      body: texto,
      notificationDetails: _detallesAlarma,
      payload: kDestinoAlarma,
    );
    return true;
  }

  @override
  Future<void> pararAlarma() async {
    if (!_listo) return;
    if (esAndroid) await _alarmaAndroid('parar');
    for (final id in await _finesALaVista()) {
      await _plugin.cancel(id: id);
    }
    // Si la alarma abrió la app encima de la pantalla de bloqueo, vuelve a quedar detrás.
    if (esAndroid) {
      try {
        await _canalAlarma.invokeMethod<void>('soltarBloqueo');
      } on Object catch (e) {
        debugPrint('No se pudo soltar la pantalla de bloqueo: $e');
      }
    }
  }

  @override
  Future<bool> alarmaSonando() async {
    // En iPhone los avisos no tienen canal: allí no se sabe (ni suena en bucle).
    if (!_listo || !esAndroid) return false;
    try {
      return await _canalAlarma.invokeMethod<bool>('sonando') ?? false;
    } on Object {
      return false;
    }
  }

  @override
  Future<void> probarAlarma({Duration dentroDe = const Duration(seconds: 10)}) => _programarUno(AvisoProgramado(
        id: kIdPomodoroAlarmaAhora,
        cuando: DateTime.now().add(dentroDe),
        titulo: 'Así suena la alarma',
        texto: 'Toca «Parar» para callarla.',
        canal: CanalAviso.pomodoroAlarma,
        destino: kDestinoAlarmaPrueba,
      ));

  @override
  Future<bool> puedePantallaCompleta() async {
    if (!esAndroid) return true;
    try {
      return await _canalAlarma.invokeMethod<bool>('puedePantallaCompleta') ?? true;
    } on Object {
      return true;
    }
  }

  @override
  Future<void> pedirPantallaCompleta() async {
    await _android?.requestFullScreenIntentPermission();
  }

  @override
  Future<void> probar() async {
    if (!_listo) return;
    await _plugin.show(
      id: 999,
      title: 'Así se verán tus avisos',
      body: 'Te avisaré de exámenes, tareas y hábitos.',
      notificationDetails: _detalles(CanalAviso.tareas),
    );
  }
}

/// El servicio de avisos. En Android y iPhone, el de verdad; en el ordenador y en
/// los tests (que simulan Android pero no tienen notificaciones), el nulo.
final avisosProvider = Provider<ServicioAvisos>((ref) {
  final enTests = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
  return esMovil && !enTests ? ServicioAvisosMovil() : ServicioAvisosNulo();
});
