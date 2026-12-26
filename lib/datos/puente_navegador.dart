// Puente con la extensión del navegador (Lucero Enfoque) y con Cristal.
//
// En el ordenador, Lucero abre un pequeño servidor SOLO para este aparato
// (127.0.0.1, no se ve desde la Wi-Fi). Con él la extensión:
//  - ve el Pomodoro de Lucero (para bloquear las webs mientras te concentras),
//  - lo maneja (empezar, pausar, saltar, sumar los minutos de castigo),
//  - y le pasa las sesiones que hizo sin Lucero abierto.
// Y Cristal (el programa de escritorio) además añade tareas desde su
// calendario, las marca como hechas y las borra.
// Así todo queda en Lucero y llega al móvil con la sincronización de siempre.
//
// Para hablar con él hace falta una clave larga, que la extensión consigue una
// sola vez con el código de 6 cifras de Ajustes › Extensión del navegador.
// Las claves son de este ordenador: no van en la copia ni se sincronizan.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../app.dart' show modoTemaActualProvider;
import '../config/app_info.dart';
import '../core/preferencias.dart';
import '../features/examenes/modelos.dart';
import '../features/horario/horario_provider.dart';
import '../features/pomodoro/modelos.dart';
import '../features/pomodoro/pomodoro_provider.dart';
import '../theme/seleccion_colores.dart';
import 'buscar_por_nombre.dart';
import 'repositorio.dart';
import 'sincronizacion.dart' show Parejas;

/// Puerto fijo (la extensión lo busca aquí).
const kPuertoPuente = 47613;

class PuenteNavegador {
  PuenteNavegador(this._ref);

  final Ref _ref;
  static const _claveClaves = 'navegador.claves';
  HttpServer? _servidor;
  var _fallos = 0;

  /// El código de 6 cifras para emparejar (cambia tras cada uso y tras 5 fallos).
  final codigo = ValueNotifier<String>(_nuevoCodigo());

  /// Cuándo habló la extensión por última vez (para enseñar «Conectada»).
  final ultimaVez = ValueNotifier<DateTime?>(null);

  static String _nuevoCodigo() => (Random.secure().nextInt(900000) + 100000).toString();

  bool get abierto => _servidor != null;
  int? get puerto => _servidor?.port;

  List<String> get _claves => _ref.read(preferenciasProvider).getStringList(_claveClaves) ?? const [];

  bool get emparejado => _claves.isNotEmpty;

  /// Se olvida de todas las extensiones emparejadas.
  Future<void> olvidar() async {
    await _ref.read(preferenciasProvider).remove(_claveClaves);
    ultimaVez.value = null;
    // Código nuevo (y así quien enseña el estado se entera del cambio).
    codigo.value = _nuevoCodigo();
  }

  Future<void> arrancar({int puerto = kPuertoPuente}) async {
    if (_servidor != null) return;
    try {
      final s = await HttpServer.bind(InternetAddress.loopbackIPv4, puerto);
      _servidor = s;
      s.listen((r) => unawaited(_atender(r)));
    } on SocketException catch (e) {
      // Otro Lucero abierto ya tiene el puerto: no pasa nada.
      debugPrint('Puente del navegador: $e');
    }
  }

  Future<void> parar() async {
    await _servidor?.close(force: true);
    _servidor = null;
  }

  Future<void> _atender(HttpRequest r) async {
    final res = r.response;
    // Solo las extensiones (y no cualquier web) pueden leer las respuestas.
    final origen = r.headers.value('origin') ?? '';
    if (origen.startsWith('chrome-extension://') || origen.startsWith('moz-extension://')) {
      res.headers
        ..set('Access-Control-Allow-Origin', origen)
        ..set('Access-Control-Allow-Headers', 'content-type, $kCabeceraClave, $kCabeceraClaveVieja')
        ..set('Access-Control-Allow-Methods', 'GET, POST');
    }
    try {
      if (r.method == 'OPTIONS') return await _responder(res, 204, null);
      final ruta = r.uri.path;
      if (ruta == '/hola') return await _responder(res, 200, {'app': kFirmaApp, 'version': kVersionApp});
      if (ruta == '/emparejar' && r.method == 'POST') return await _emparejar(r);
      final clave = claveDe(r.headers.value);
      if (clave == null || !_claves.contains(clave)) return await _responder(res, 401, {'error': 'sin emparejar'});
      ultimaVez.value = DateTime.now();
      switch ((r.method, ruta)) {
        case ('GET', '/estado'):
          return await _responder(res, 200, _estado());
        case ('POST', '/accion'):
          final cuerpo = await _cuerpo(r);
          _accion(cuerpo['accion'] as String? ?? '', (cuerpo['minutos'] as num?)?.toInt() ?? 0);
          return await _responder(res, 200, _estado());
        case ('POST', '/sesiones'):
          final cuerpo = await _cuerpo(r);
          final n = await _guardarSesiones(cuerpo['sesiones'] as List? ?? const []);
          return await _responder(res, 200, {'guardadas': n});
        case ('POST', '/tarea'):
          final id = await _nuevaTarea(await _cuerpo(r));
          return await _responder(res, 200, {'id': id});
        case ('POST', '/tarea/hecha'):
          final cuerpo = await _cuerpo(r);
          await _ref.read(repositorioProvider).marcarHecha(_idTarea(cuerpo), cuerpo['hecha'] == true);
          return await _responder(res, 200, {'ok': true});
        case ('POST', '/tarea/borrar'):
          await _ref.read(repositorioProvider).borrarTarea(_idTarea(await _cuerpo(r)));
          return await _responder(res, 200, {'ok': true});
        case ('POST', '/habito/hecho'):
          final nombre = await _marcarHabito(await _cuerpo(r));
          return await _responder(res, 200, {'ok': true, 'habito': nombre});
        default:
          return await _responder(res, 404, {'error': 'no existe'});
      }
    } on Object catch (e) {
      debugPrint('Puente del navegador: $e');
      await _responder(res, 400, {'error': '$e'});
    }
  }

  Future<Map<String, Object?>> _cuerpo(HttpRequest r) async {
    final texto = await utf8.decodeStream(r);
    if (texto.isEmpty) return const {};
    return (jsonDecode(texto) as Map).cast<String, Object?>();
  }

  Future<void> _responder(HttpResponse res, int estado, Object? datos) async {
    res.statusCode = estado;
    if (datos != null) {
      res.headers.contentType = ContentType.json;
      res.write(jsonEncode(datos));
    }
    await res.close();
  }

  Future<void> _emparejar(HttpRequest r) async {
    final cuerpo = await _cuerpo(r);
    if ('${cuerpo['codigo']}'.trim() != codigo.value) {
      // Con 5 fallos seguidos el código cambia (nadie puede ir probando).
      if (++_fallos >= 5) {
        _fallos = 0;
        codigo.value = _nuevoCodigo();
      }
      return _responder(r.response, 403, {'error': 'código incorrecto'});
    }
    _fallos = 0;
    final clave = Parejas.nuevoSecreto();
    await _ref.read(preferenciasProvider).setStringList(_claveClaves, [..._claves, clave]);
    codigo.value = _nuevoCodigo();
    ultimaVez.value = DateTime.now();
    return _responder(r.response, 200, {'clave': clave, 'app': kFirmaApp, 'version': kVersionApp});
  }

  Map<String, Object?> _estado() {
    final e = _ref.read(pomodoroProvider);
    final a = _ref.read(ajustesPomodoroProvider);
    final horario = _ref.read(horarioProvider);
    final asignatura = e.asignaturaId == null ? null : horario.asignaturas.where((x) => x.id == e.asignaturaId).firstOrNull;
    final modo = _ref.read(modoTemaActualProvider);
    final brillo = switch (modo) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => PlatformDispatcher.instance.platformBrightness,
    };
    final c = _ref.read(seleccionColoresProvider).resolver(brillo);
    String hex(Color x) => '#${(x.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
    return {
      'app': kFirmaApp,
      'version': kVersionApp,
      'fase': e.fase.name,
      'nombreFase': e.fase.nombre,
      'esDescanso': e.fase.esDescanso,
      'enMarcha': e.enMarcha,
      'enPausa': e.enPausa,
      'fin': e.fin?.millisecondsSinceEpoch,
      'restante': e.restante?.inMilliseconds,
      'duracion': a.duracion(e.fase).inMilliseconds,
      'ronda': e.ronda,
      'rondas': a.rondas,
      'minutos': {'concentracion': a.concentracion, 'descansoCorto': a.descansoCorto, 'descansoLargo': a.descansoLargo},
      'asignatura': asignatura == null
          ? null
          : {'nombre': asignatura.nombre, 'color': hex(c.asignatura(asignatura.colorId).marca)},
      'hoyMinutos': _ref.read(estadisticasProvider).minutosHoy,
      'objetivo': a.objetivoDiario,
      'colores': {
        'acento': hex(c.acento),
        'sobreAcento': hex(c.sobreAcento),
        'acentoTexto': hex(c.acentoTexto),
        'fondo': hex(c.fondo),
        'superficie': hex(c.superficie),
        'texto': hex(c.texto),
        'textoSecundario': hex(c.textoSecundario),
        'esOscuro': c.esOscuro,
      },
    };
  }

  void _accion(String accion, int minutos) {
    final n = _ref.read(pomodoroProvider.notifier);
    switch (accion) {
      case 'empezar':
        n.empezar();
      case 'pausar':
        n.pausar();
      case 'reiniciar':
        n.reiniciar();
      case 'saltar':
        n.saltar();
      case 'alargar':
        n.alargar(Duration(minutes: minutos.clamp(0, 60)));
      default:
        throw ArgumentError('acción desconocida: $accion');
    }
  }

  /// Una tarea que llega desde el calendario de Cristal:
  /// {titulo, tipo (examen, entrega, tarea, estudio u otro), fecha (ms, opcional), detalle (opcional)}.
  Future<String> _nuevaTarea(Map<String, Object?> c) async {
    final titulo = '${c['titulo'] ?? ''}'.trim();
    if (titulo.isEmpty || titulo.length > 200) throw ArgumentError('la tarea necesita un título');
    final fecha = c['fecha'];
    final detalle = '${c['detalle'] ?? ''}'.trim();
    final id = nuevoId();
    await _ref.read(repositorioProvider).guardarTarea(Tarea(
          id: id,
          tipo: TipoTarea.desde('${c['tipo'] ?? 'tarea'}'),
          titulo: titulo,
          detalle: detalle.isEmpty ? null : detalle,
          fecha: fecha is num ? DateTime.fromMillisecondsSinceEpoch(fecha.toInt()) : null,
        ));
    return id;
  }

  /// Cristal (cuando Gym Tracker le cuenta que terminaste un entreno) marca hecho el hábito del gimnasio ese día:
  /// {icono (el del hábito, «gimnasio»), buscar (si no, uno cuyo nombre lo contenga: «gym»), fecha (ms)}.
  Future<String> _marcarHabito(Map<String, Object?> c) async {
    final fecha = c['fecha'];
    if (fecha is! num) throw ArgumentError('falta la fecha');
    final repo = _ref.read(repositorioProvider);
    final habito = buscarHabito(
      await repo.verHabitos().first,
      icono: '${c['icono'] ?? ''}',
      buscar: '${c['buscar'] ?? ''}',
      dia: DateTime.fromMillisecondsSinceEpoch(fecha.toInt()),
    );
    if (habito == null) throw StateError('no hay ningún hábito del gimnasio');
    await repo.marcarHabito(habito.id, DateTime.fromMillisecondsSinceEpoch(fecha.toInt()), hecho: true);
    return habito.nombre;
  }

  /// El id de una tarea que ya existe (solo letras, números y guiones, como los de Lucero).
  String _idTarea(Map<String, Object?> c) {
    final id = '${c['id'] ?? ''}';
    if (!RegExp(r'^[A-Za-z0-9-]{1,64}$').hasMatch(id)) throw ArgumentError('id de tarea no válido');
    return id;
  }

  /// Sesiones hechas con la extensión sin Lucero abierto: {id, inicio (ms), minutos}.
  /// El id hace que reenviar la misma no la duplique.
  Future<int> _guardarSesiones(List<Object?> lista) async {
    final repo = _ref.read(repositorioProvider);
    var n = 0;
    for (final x in lista.whereType<Map>()) {
      final id = x['id'];
      final inicio = x['inicio'];
      final minutos = x['minutos'];
      if (id is! String || inicio is! num || minutos is! num || minutos <= 0 || minutos > 240) continue;
      await repo.anadirSesion(SesionEstudio(
        id: 'navegador-${id.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '')}',
        inicio: DateTime.fromMillisecondsSinceEpoch(inicio.toInt()),
        minutos: minutos.toInt(),
      ));
      n++;
    }
    return n;
  }
}

final puenteNavegadorProvider = Provider<PuenteNavegador>((ref) {
  final p = PuenteNavegador(ref);
  ref.onDispose(p.parar);
  return p;
});
