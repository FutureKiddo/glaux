// Aplica en Lucero los eventos que llegan de otros aparatos del ecosistema
// (Cristal, el bloqueador, Jarvis...). El formato de cada uno está en
// supabase/ECOSISTEMA.md.
//
// Todo lo que se crea lleva un id sacado del evento ("eco-123"), así que
// aplicar el mismo evento dos veces (o en el móvil y en la tablet) no duplica
// nada, y la sincronización por Wi-Fi junta lo mismo en el mismo sitio.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../datos/buscar_por_nombre.dart';
import '../../datos/repositorio.dart';
import '../examenes/modelos.dart';
import '../pomodoro/modelos.dart';
import '../pomodoro/pomodoro_provider.dart';
import 'castigos.dart';
import 'modelos.dart';

/// Un evento que esta versión de Lucero no entiende: se deja sin marcar para
/// que lo aplique otro aparato con una versión más nueva.
class EventoDesconocido implements Exception {
  const EventoDesconocido(this.tipo);
  final String tipo;
}

class AplicadorEco {
  AplicadorEco(this._ref);

  final Ref _ref;

  Repositorio get _repo => _ref.read(repositorioProvider);
  DateTime get _ahora => _ref.read(ahoraProvider);

  /// Aplica [e] y devuelve qué ha hecho (se lo cuenta al que lo mandó).
  /// Lanza [ErrorEco] si los datos no valen y [EventoDesconocido] si no lo entiende.
  Future<String> aplicar(EventoEco e) async => switch (e.tipo) {
        'habito.hecho' => _habito(e),
        'tarea.nueva' => _tareaNueva(e),
        'tarea.hecha' => _tareaHecha(e),
        'estudio.castigo' => _castigo(e),
        'estudio.sesion' => _sesion(e),
        'pomodoro.accion' => _pomodoro(e),
        _ => throw EventoDesconocido(e.tipo),
      };

  Future<String> _habito(EventoEco e) async {
    final d = e.datos;
    final habitos = await _repo.verHabitos().first;
    // Por su id (lo manda el launcher, que lo saca del resumen) o, si no, por icono o nombre.
    final dia = fechaEco(d['fecha']) ?? _ahora;
    final porId = habitos.where((h) => h.id == _texto(d['id'])).firstOrNull;
    final habito = porId ?? buscarHabito(habitos, icono: _texto(d['icono']), buscar: _texto(d['buscar']), dia: dia);
    if (habito == null) throw const ErrorEco('no hay ningún hábito que se llame así');
    await _repo.marcarHabito(habito.id, dia, hecho: d['hecho'] != false);
    return habito.nombre;
  }

  Future<String> _tareaNueva(EventoEco e) async {
    final d = e.datos;
    final titulo = _texto(d['titulo']);
    if (titulo.isEmpty || titulo.length > 200) throw const ErrorEco('la tarea necesita un título');
    final detalle = _texto(d['detalle']);
    final asignatura = buscarAsignatura(await _repo.verAsignaturas().first, _texto(d['asignatura']));
    final fecha = fechaEco(d['fecha']);
    final id = 'eco-${e.id}';
    await _repo.guardarTarea(Tarea(
      id: id,
      tipo: TipoTarea.desde(_texto(d['tipo'])),
      titulo: titulo,
      asignaturaId: asignatura?.id,
      detalle: detalle.isEmpty ? null : detalle,
      fecha: fecha == null ? null : soloFecha(fecha),
      origen: 'eco',
    ));
    return 'id:$id';
  }

  Future<String> _tareaHecha(EventoEco e) async {
    final id = _texto(e.datos['id']);
    if (!RegExp(r'^[A-Za-z0-9-]{1,64}$').hasMatch(id)) throw const ErrorEco('id de tarea no válido');
    await _repo.marcarHecha(id, e.datos['hecha'] != false);
    return 'ok';
  }

  Future<String> _castigo(EventoEco e) async {
    final minutos = _entero(e.datos['minutos']);
    if (minutos == null || minutos < 1 || minutos > 30) throw const ErrorEco('minutos de castigo no válidos (1 a 30)');
    final motivo = _texto(e.datos['motivo']);
    final hoy = soloFecha(_ahora);
    final total = await _ref.read(castigosProvider.notifier).anadir(Castigo(
          id: 'eco-${e.id}',
          // Cuenta el día en que pasó (si llega tarde, no se pasa al día siguiente).
          fecha: soloFecha(e.creadoEn).isAfter(hoy) ? hoy : soloFecha(e.creadoEn),
          minutos: minutos,
          motivo: motivo.isEmpty ? null : motivo,
        ));
    // Si estás en pleno Pomodoro de concentración (y el castigo es de ahora), también se alarga.
    final p = _ref.read(pomodoroProvider);
    if (_fresco(e) && !p.fase.esDescanso && (p.enMarcha || p.enPausa)) {
      _ref.read(pomodoroProvider.notifier).alargar(Duration(minutes: minutos));
    }
    return '+$minutos min (hoy: $total de castigo)';
  }

  Future<String> _sesion(EventoEco e) async {
    final minutos = _entero(e.datos['minutos']);
    if (minutos == null || minutos < 1 || minutos > 240) throw const ErrorEco('minutos no válidos (1 a 240)');
    final inicio = fechaEco(e.datos['inicio']) ?? e.creadoEn.subtract(Duration(minutes: minutos));
    final asignatura = buscarAsignatura(await _repo.verAsignaturas().first, _texto(e.datos['asignatura']));
    await _repo.anadirSesion(SesionEstudio(
      id: 'eco-${e.id}',
      inicio: inicio,
      minutos: minutos,
      asignaturaId: asignatura?.id,
    ));
    return '$minutos min${asignatura == null ? '' : ' de ${asignatura.nombre}'}';
  }

  Future<String> _pomodoro(EventoEco e) async {
    // "Empieza el Pomodoro" de hace una hora ya no vale.
    if (!_fresco(e)) return 'caducado';
    final n = _ref.read(pomodoroProvider.notifier);
    switch (_texto(e.datos['accion'])) {
      case 'empezar':
        n.empezar();
      case 'pausar':
        n.pausar();
      case 'reiniciar':
        n.reiniciar();
      case 'saltar':
        n.saltar();
      case 'alargar':
        n.alargar(Duration(minutes: (_entero(e.datos['minutos']) ?? 0).clamp(0, 60)));
      default:
        throw const ErrorEco('acción del Pomodoro desconocida');
    }
    return 'ok';
  }

  /// ¿Es de hace menos de 2 minutos?
  bool _fresco(EventoEco e) => _ahora.difference(e.creadoEn).abs() < const Duration(minutes: 2);

  static String _texto(Object? v) => v == null ? '' : '$v'.trim();

  static int? _entero(Object? v) => switch (v) {
        int() => v,
        double() when v == v.roundToDouble() => v.toInt(),
        String() => int.tryParse(v.trim()),
        _ => null,
      };
}

/// Una fecha del ecosistema: "2026-11-26", "2026-11-26T18:30" (hora de aquí) o milisegundos.
DateTime? fechaEco(Object? v) => switch (v) {
      num() => DateTime.fromMillisecondsSinceEpoch(v.toInt()),
      String() when v.trim().isNotEmpty => DateTime.tryParse(v.trim())?.toLocal(),
      _ => null,
    };
