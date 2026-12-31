// La conexión de este Lucero con el ecosistema (tus apps conectadas).
//
// Al abrir la app y al volver a ella: dice "aquí sigo", aplica los eventos que
// hayan llegado (de Cristal, el bloqueador, Jarvis...) y, si es el Lucero
// principal, publica el resumen. Mientras la app está abierta escucha en
// tiempo real, y vuelve a publicar el resumen cuando cambian tus datos.
//
// Todo lo que se guarda en las preferencias empieza por "eco.": es de este
// aparato y no entra en la copia de seguridad ni se pasa a otro al sincronizar.
import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/nube.dart';
import '../../core/preferencias.dart';
import '../../core/reloj.dart';
import '../avisos/planificador.dart' show hoyProvider;
import '../examenes/examenes_provider.dart';
import '../habitos/habitos_provider.dart';
import '../horario/actividades.dart';
import '../horario/horario_provider.dart';
import '../pomodoro/pomodoro_provider.dart';
import '../../theme/seleccion_colores.dart';
import 'aplicar_eco.dart';
import 'casa_elysium.dart';
import 'castigos.dart';
import 'modelos.dart';
import 'resumen_eco.dart';
import 'servicio_eco.dart';

const _kConectado = 'eco.conectado';
const _kCasa = 'eco.casa';
const _kCursor = 'eco.cursor';
const _kNombre = 'eco.nombre';
const _kPrincipal = 'eco.principal';
const _kUltima = 'eco.ultima';
const _kRegistro = 'eco.registro';

/// Se desconectó a mano (o lo quitaron desde otro aparato): ya no entra solo con Elysium Móvil.
const _kSinUnirseSolo = 'eco.sinUnirseSolo';

/// Cuándo puede volver a probar solo a entrar con Elysium Móvil (ms).
const _kProximoSolo = 'eco.proximoSolo';

final servicioEcoProvider = Provider<ServicioEco>(
  (ref) => ServicioEcoSupabase(() => servidorGuardado(ref.read(preferenciasProvider))),
);

/// Qué ha pasado al probar a entrar con Elysium Móvil ([EcoNotifier.unirseConElysium]).
enum ResultadoElysium {
  /// Ha entrado en la casa de Elysium Móvil.
  conectado,

  /// Ya estaba en esa misma casa.
  yaEsta,

  /// Está en otra casa: no se cambia solo ([ConexionEco.otraCasa]).
  otraCasa,

  /// No tocaba probar (se desconectó a mano, ya está en una casa o lo probó hace poco).
  noToca,

  /// Elysium Móvil no está instalado (o no lleva su firma de publicación).
  sinElysium,

  /// Elysium Móvil aún no está en ninguna casa: se puede abrir «Enlaza tu PC».
  sinCasa,

  /// Elysium Móvil no ha contestado o no tiene red.
  sinRespuesta,

  /// Elysium Móvil ha dicho que no (no reconoce la firma, el tipo o la versión de Glaux).
  rechazado,

  /// Hay que esperar un poco antes de volver a pedir.
  espera,

  /// Tenía el código, pero el servidor no lo ha aceptado ([ConexionEco.error] dice por qué).
  fallo,
}

/// Algo que ha llegado de otro aparato y qué ha hecho Lucero con ello.
class LlegadaEco {
  const LlegadaEco({required this.en, required this.desde, required this.texto, this.error = false});

  final DateTime en;

  /// Nombre del aparato que lo mandó ("PC del usuario").
  final String desde;
  final String texto;
  final bool error;

  Map<String, Object?> toJson() =>
      {'en': en.millisecondsSinceEpoch, 'desde': desde, 'texto': texto, if (error) 'error': true};

  static LlegadaEco? fromJson(Object? j) => j is Map && j['en'] is int
      ? LlegadaEco(
          en: DateTime.fromMillisecondsSinceEpoch(j['en'] as int),
          desde: '${j['desde'] ?? ''}',
          texto: '${j['texto'] ?? ''}',
          error: j['error'] == true,
        )
      : null;
}

@immutable
class ConexionEco {
  const ConexionEco({
    this.conectado = false,
    this.soyPrincipal = false,
    this.nombre = 'Glaux',
    this.ultimaVez,
    this.error,
    this.llegadas = const [],
    this.otraCasa,
  });

  final bool conectado;
  final bool soyPrincipal;

  /// Cómo se llama este aparato en la casa.
  final String nombre;

  /// La última vez que se habló bien con la nube.
  final DateTime? ultimaVez;

  /// Lo que falló la última vez (sin internet...), o null.
  final String? error;

  /// Lo último que ha llegado (lo más nuevo primero).
  final List<LlegadaEco> llegadas;

  /// Si Elysium Móvil está en una casa que no es la de este Glaux, cuál (no se cambia solo).
  final String? otraCasa;

  ConexionEco copyWith({
    bool? conectado,
    bool? soyPrincipal,
    String? nombre,
    DateTime? ultimaVez,
    String? Function()? error,
    List<LlegadaEco>? llegadas,
    String? Function()? otraCasa,
  }) =>
      ConexionEco(
        conectado: conectado ?? this.conectado,
        soyPrincipal: soyPrincipal ?? this.soyPrincipal,
        nombre: nombre ?? this.nombre,
        ultimaVez: ultimaVez ?? this.ultimaVez,
        error: error == null ? this.error : error(),
        llegadas: llegadas ?? this.llegadas,
        otraCasa: otraCasa == null ? this.otraCasa : otraCasa(),
      );
}

class EcoNotifier extends Notifier<ConexionEco> {
  ServicioEco get _s => ref.read(servicioEcoProvider);
  SharedPreferences get _p => ref.read(preferenciasProvider);

  StreamSubscription<void>? _escucha;
  Timer? _esperaPublicar;
  var _alDiaEnMarcha = false;
  var _otraVez = false;
  var _conElysiumEnMarcha = false;
  var _conElysiumOtraVez = false;

  @override
  ConexionEco build() {
    ref.onDispose(() {
      _escucha?.cancel();
      _esperaPublicar?.cancel();
    });
    final p = ref.read(preferenciasProvider);
    final ultima = p.getInt(_kUltima);
    List<LlegadaEco> llegadas;
    try {
      llegadas = [for (final x in jsonDecode(p.getString(_kRegistro) ?? '[]') as List) ?LlegadaEco.fromJson(x)];
    } on Object {
      llegadas = const [];
    }
    return ConexionEco(
      conectado: p.getBool(_kConectado) ?? false,
      soyPrincipal: p.getBool(_kPrincipal) ?? false,
      nombre: p.getString(_kNombre) ?? 'Glaux',
      ultimaVez: ultima == null ? null : DateTime.fromMillisecondsSinceEpoch(ultima),
      llegadas: llegadas,
    );
  }

  // ------------------------------------------------------------ conectar

  /// Crea la casa con este Lucero dentro (el primero: se queda como principal).
  Future<void> crear(String nombre) async {
    await _s.preparar();
    await _s.crearCasa(nombre);
    await _alConectar(nombre);
  }

  /// Une este Lucero a una casa con el código de otro aparato.
  Future<void> unirse(String codigo, String nombre) async {
    await _s.preparar();
    await _s.unirse(codigo, nombre);
    await _alConectar(nombre);
  }

  Future<void> _alConectar(String nombre) async {
    // Lo que se mandó antes de conectar no se aplica (ya no viene a cuento).
    await _p.setInt(_kCursor, await _s.ultimoEvento());
    await _p.setString(_kNombre, nombre);
    await _p.setBool(_kConectado, true);
    await _p.remove(_kSinUnirseSolo);
    state = state.copyWith(conectado: true, nombre: nombre, error: () => null, otraCasa: () => null);
    await ponerseAlDia();
  }

  /// Sale de la casa (los demás aparatos siguen conectados entre ellos). Desde aquí ya no vuelve a
  /// entrar solo con Elysium Móvil: solo con un código o con el botón.
  Future<void> desconectar() async {
    await _salir();
    await _p.setBool(_kSinUnirseSolo, true);
  }

  Future<void> _salir() async {
    try {
      await _s.preparar();
      final e = await _s.hola();
      if (e.conectado && e.yo != null) await _s.quitar(e.yo!);
    } finally {
      await _olvidar();
      state = const ConexionEco();
    }
  }

  Future<void> _olvidar() async {
    await _escucha?.cancel();
    _escucha = null;
    _esperaPublicar?.cancel();
    for (final k in [_kConectado, _kCasa, _kCursor, _kPrincipal, _kUltima, _kRegistro]) {
      await _p.remove(k);
    }
  }

  Future<void> cambiarNombre(String nombre) async {
    final n = nombre.trim();
    if (n.isEmpty) return;
    await _p.setString(_kNombre, n);
    state = state.copyWith(nombre: n);
    await ponerseAlDia();
  }

  // ------------------------------------------------------------ con Elysium Móvil

  /// Entra en la casa de Elysium Móvil sin escribir el código (contrato CASA v1).
  ///
  /// Solo (sin [aMano]): si este Glaux no está en ninguna casa, no se desconectó a mano y toca
  /// probar (cada 30 minutos, o al momento si Elysium Móvil avisa de que acaba de entrar en una casa).
  /// Si ya está en una casa y Elysium Móvil avisa, solo mira si es la misma; si no, lo apunta en
  /// [ConexionEco.otraCasa] y no se cambia solo.
  /// Con [aMano] (un botón): lo prueba ya, también para pasarse de otra casa a la de Elysium Móvil.
  Future<ResultadoElysium> unirseConElysium(String nombre, {bool aMano = false}) async {
    if (_conElysiumEnMarcha) {
      // Un aviso de Elysium Móvil mientras se prueba: se vuelve a mirar al acabar.
      if (!aMano) _conElysiumOtraVez = true;
      return ResultadoElysium.noToca;
    }
    if (!aMano && (_p.getBool(_kSinUnirseSolo) ?? false)) return ResultadoElysium.noToca;
    _conElysiumEnMarcha = true;
    try {
      return await _conElysium(nombre, aMano);
    } finally {
      _conElysiumEnMarcha = false;
      if (_conElysiumOtraVez) {
        _conElysiumOtraVez = false;
        unawaited(_otraVezConElysium(nombre));
      }
    }
  }

  Future<void> _otraVezConElysium(String nombre) async {
    try {
      if (await unirseConElysium(nombre) == ResultadoElysium.conectado) escuchar();
    } on Object catch (e) {
      debugPrint('Ecosistema: no se ha podido entrar con Elysium Móvil: $e');
    }
  }

  Future<ResultadoElysium> _conElysium(String nombre, bool aMano) async {
    final enlace = ref.read(enlaceElysiumProvider);
    if (!await enlace.listo()) return ResultadoElysium.sinElysium;
    final avisado = await enlace.aviso();
    // Una respuesta que llegó tarde (Elysium Móvil tardó más de 15 s): si el código aún vale, se usa
    // sin volver a pedir (y aunque tocara esperar: se pidió cuando tocaba).
    final guardada = await enlace.guardada();
    final ahora = ref.read(ahoraProvider);
    if (guardada == null && !aMano && !avisado) {
      if (state.conectado) return ResultadoElysium.noToca;
      final proximo = _p.getInt(_kProximoSolo) ?? 0;
      if (ahora.millisecondsSinceEpoch < proximo) return ResultadoElysium.noToca;
    }
    Future<void> volverEn(Duration d) => _p.setInt(_kProximoSolo, ahora.add(d).millisecondsSinceEpoch);
    const rato = Duration(minutes: 30);

    final r = guardada ?? await enlace.pedirCodigo();
    switch (r?.estado) {
      case null || EstadoCasa.sinRed:
        await volverEn(rato);
        return ResultadoElysium.sinRespuesta;
      case EstadoCasa.no:
        await volverEn(rato);
        return ResultadoElysium.rechazado;
      case EstadoCasa.sinCasa:
        // Cuando entre en una casa, Elysium Móvil avisa (CASA_LISTA).
        await volverEn(rato);
        return ResultadoElysium.sinCasa;
      case EstadoCasa.espera:
        final d = r!.reintentar ?? const Duration(minutes: 1);
        await volverEn(d < const Duration(minutes: 1) ? const Duration(minutes: 1) : d);
        return ResultadoElysium.espera;
      case EstadoCasa.ok:
        break;
    }
    final servidor = r!.srv == null ? servidorDeDentro : ServidorNube(r.srv!, r.k!);
    final anterior = servidorGuardado(_p);
    // El mismo proyecto aunque traiga otra clave pública: es el mismo servidor.
    final otroServidor = servidor.url != anterior.url;

    final estaba = state.conectado;
    if (estaba) {
      if (r.casa == _p.getString(_kCasa) && !otroServidor) {
        state = state.copyWith(otraCasa: () => null);
        return ResultadoElysium.yaEsta;
      }
      if (!aMano) {
        state = state.copyWith(otraCasa: () => r.casa);
        return ResultadoElysium.otraCasa;
      }
    }

    // Primero se entra en la casa nueva: si el código no vale (caducado, sin red...), todo se queda
    // como estaba, también el servidor y la casa de antes. El servicio lee el servidor al prepararse.
    callar();
    await _apuntarServidor(servidor);
    try {
      await _s.preparar();
      await _s.unirse(r.codigo!, nombre);
    } on Object catch (e) {
      await _apuntarServidor(anterior);
      if (estaba) unawaited(_volverAEscuchar());
      await volverEn(rato);
      if (e is ErrorEco) {
        state = state.copyWith(error: () => e.motivo);
        return ResultadoElysium.fallo;
      }
      rethrow;
    }
    // Estaba en una casa de otro servidor: sale de ella allí, con la sesión de allí. En el mismo
    // servidor no hace falta: eco_unirse ya lo ha sacado de la de antes.
    if (estaba && otroServidor) await _salirDeAntes(anterior, servidor);
    await _olvidar();
    state = state.copyWith(soyPrincipal: false, llegadas: const []);
    await _alConectar(nombre);
    await _p.remove(_kProximoSolo);
    return ResultadoElysium.conectado;
  }

  /// El servidor con el que trabaja el servicio (eco.srv y eco.k; sin ellos, el de dentro).
  Future<void> _apuntarServidor(ServidorNube s) async {
    if (s == servidorDeDentro) {
      await _p.remove(kSrvEco);
      await _p.remove(kClaveEco);
    } else {
      await _p.setString(kSrvEco, s.url);
      await _p.setString(kClaveEco, s.clave);
    }
  }

  /// Sale de la casa de [anterior] (con su sesión, que se guarda por servidor) y vuelve a [nuevo].
  /// Si no se puede (sin red...), se queda allí apuntado; desde la otra casa se le puede quitar.
  Future<void> _salirDeAntes(ServidorNube anterior, ServidorNube nuevo) async {
    try {
      await _apuntarServidor(anterior);
      await _s.preparar();
      final e = await _s.hola();
      if (e.conectado && e.yo != null) await _s.quitar(e.yo!);
    } on Object catch (e) {
      debugPrint('Ecosistema: no se ha podido salir de la casa de antes: $e');
    } finally {
      await _apuntarServidor(nuevo);
      try {
        await _s.preparar();
      } on Object catch (_) {
        // La próxima vuelta lo vuelve a preparar.
      }
    }
  }

  Future<void> _volverAEscuchar() async {
    try {
      await _s.preparar();
      escuchar();
    } on Object catch (_) {
      // Sin red: ya escuchará al volver a la app.
    }
  }

  /// Abre «Enlaza tu PC» en Elysium Móvil ('enlazar', 'abrir' o 'falta').
  Future<String> abrirEnlazar() => ref.read(enlaceElysiumProvider).abrirEnlazar();

  // ------------------------------------------------------------ la casa

  Future<CodigoEco> nuevoCodigo() async {
    await _s.preparar();
    return _s.nuevoCodigo();
  }

  Future<List<AparatoEco>> aparatos() async {
    await _s.preparar();
    return _s.aparatos();
  }

  /// Quién es este aparato en la casa (para no dejar que se quite a sí mismo desde la lista).
  Future<String?> yo() async {
    await _s.preparar();
    return (await _s.hola()).yo;
  }

  Future<void> quitar(String usuario) async {
    await _s.preparar();
    await _s.quitar(usuario);
  }

  Future<void> hacerPrincipal() async {
    await _s.preparar();
    await _s.hacerPrincipal();
    await _p.setBool(_kPrincipal, true);
    state = state.copyWith(soyPrincipal: true);
    await publicarResumen();
  }

  // ------------------------------------------------------------ al día

  /// Dice "aquí sigo", aplica lo que haya llegado y publica el resumen.
  /// Si ya está en marcha, se repite al acabar (por si ha llegado algo mientras).
  Future<void> ponerseAlDia() async {
    if (!state.conectado) return;
    if (_alDiaEnMarcha) {
      _otraVez = true;
      return;
    }
    _alDiaEnMarcha = true;
    try {
      do {
        _otraVez = false;
        await _vuelta();
      } while (_otraVez && state.conectado);
    } on ErrorEco catch (e) {
      state = state.copyWith(error: () => e.motivo);
    } finally {
      _alDiaEnMarcha = false;
    }
  }

  Future<void> _vuelta() async {
    await _s.preparar();
    final e = await _s.hola(nombre: state.nombre);
    // Se unió con una versión de antes del cambio de nombre: pasa a 'glaux' (una vez; el servidor
    // ya copia lo de 'lucero' a 'glaux' y al revés).
    if (e.conectado && e.tipo == 'lucero') await _s.cambiarTipo(tipoGlaux);
    if (!e.conectado) {
      // Lo han quitado de la casa desde otro aparato: tampoco vuelve a entrar solo.
      await _olvidar();
      await _p.setBool(_kSinUnirseSolo, true);
      state = const ConexionEco().copyWith(
        nombre: state.nombre,
        error: () => 'Este aparato ya no está conectado: lo han quitado desde otro. Vuelve a conectarlo con un código.',
      );
      return;
    }
    if (e.casa != null) await _p.setString(_kCasa, e.casa!);
    await _p.setBool(_kPrincipal, e.soyPrincipal);
    state = state.copyWith(soyPrincipal: e.soyPrincipal);
    await _aplicarPendientes();
    if (e.soyPrincipal) await _publicar();
    final ahora = DateTime.now();
    await _p.setInt(_kUltima, ahora.millisecondsSinceEpoch);
    state = state.copyWith(ultimaVez: ahora, error: () => null);
  }

  Future<void> _aplicarPendientes() async {
    final aplicador = AplicadorEco(ref);
    var cursor = _p.getInt(_kCursor) ?? 0;
    for (var tandas = 0; tandas < 10; tandas++) {
      final lista = await _s.eventosDesde(cursor);
      for (final ev in lista) {
        String? resultado;
        var error = false;
        try {
          resultado = await aplicador.aplicar(ev);
        } on EventoDesconocido {
          // Lo deja sin marcar: quizá otro aparato con un Lucero más nuevo lo entiende.
        } on ErrorEco catch (x) {
          resultado = 'error: ${x.motivo}';
          error = true;
        } on Object catch (x) {
          debugPrint('Ecosistema: el evento ${ev.id} (${ev.tipo}) ha fallado: $x');
          resultado = 'error: $x';
          error = true;
        }
        if (resultado != null) {
          if (ev.hechoEn == null) await _s.hecho(ev.id, resultado);
          _apuntar(LlegadaEco(en: ev.creadoEn, desde: ev.aparato, texto: describirEvento(ev, resultado), error: error));
        }
        cursor = ev.id;
        await _p.setInt(_kCursor, cursor);
      }
      if (lista.length < 100) break;
    }
  }

  void _apuntar(LlegadaEco l) {
    final lista = [l, ...state.llegadas].take(20).toList();
    state = state.copyWith(llegadas: lista);
    unawaited(_p.setString(_kRegistro, jsonEncode([for (final x in lista) x.toJson()])));
  }

  /// Escucha en tiempo real (mientras la app está abierta).
  void escuchar() {
    final casa = _p.getString(_kCasa);
    if (!state.conectado || casa == null || _escucha != null) return;
    try {
      _escucha = _s.avisos(casa).listen((_) => unawaited(ponerseAlDia()), onError: (Object _) {});
    } on Object catch (e) {
      debugPrint('Ecosistema: no se puede escuchar en tiempo real: $e');
    }
  }

  /// Deja de escuchar (al salir de la app en el móvil).
  void callar() {
    unawaited(_escucha?.cancel());
    _escucha = null;
  }

  // ------------------------------------------------------------ resumen

  /// Publica el resumen dentro de un rato (si hay más cambios seguidos, solo una vez).
  void publicarPronto() {
    if (!state.conectado || !state.soyPrincipal) return;
    _esperaPublicar?.cancel();
    _esperaPublicar = Timer(const Duration(seconds: 8), () => unawaited(publicarResumen()));
  }

  Future<void> publicarResumen() async {
    if (!state.conectado || !state.soyPrincipal) return;
    try {
      await _s.preparar();
      await _publicar();
    } on ErrorEco catch (e) {
      state = state.copyWith(error: () => e.motivo);
    }
  }

  Future<void> _publicar() async {
    _esperaPublicar?.cancel();
    await _s.publicar(claveResumenGlaux, await resumenEco(ref, aparato: state.nombre));
  }
}

final ecoProvider = NotifierProvider<EcoNotifier, ConexionEco>(EcoNotifier.new);

/// Cambia cuando cambia algo de lo que va en el resumen (para volver a publicarlo).
final firmaResumenProvider = Provider<Object>((ref) => (
      ref.watch(tareasProvider),
      ref.watch(habitosProvider),
      ref.watch(horarioProvider),
      ref.watch(actividadesProvider),
      ref.watch(estadisticasProvider.select((e) => e.minutosHoy)),
      ref.watch(castigosProvider),
      ref.watch(ajustesPomodoroProvider.select((a) => a.objetivoDiario)),
      ref.watch(pomodoroProvider.select((p) => (p.fase, p.enMarcha, p.enPausa, p.fin))),
      ref.watch(seleccionColoresProvider),
      ref.watch(hoyProvider),
    ));

/// "Beber agua ✓" (para la lista de lo último que ha llegado).
String describirEvento(EventoEco e, String resultado) {
  if (resultado.startsWith('error: ')) return '${_nombreTipo(e)}: ${resultado.substring(7)}';
  final d = e.datos;
  return switch (e.tipo) {
    'habito.hecho' => d['hecho'] == false ? 'Hábito desmarcado: $resultado' : 'Hábito hecho: $resultado',
    'tarea.nueva' => 'Nueva tarea: ${d['titulo']}',
    'tarea.hecha' => d['hecha'] == false ? 'Tarea sin hacer' : 'Tarea hecha',
    'estudio.castigo' => 'Castigo: $resultado${d['motivo'] == null ? '' : ' · ${d['motivo']}'}',
    'estudio.sesion' => 'Estudio apuntado: $resultado',
    'pomodoro.accion' => resultado == 'caducado' ? 'Pomodoro: la orden llegó tarde' : 'Pomodoro: ${d['accion']}',
    _ => e.tipo,
  };
}

String _nombreTipo(EventoEco e) => switch (e.tipo) {
      'habito.hecho' => 'Hábito',
      'tarea.nueva' || 'tarea.hecha' => 'Tarea',
      'estudio.castigo' => 'Castigo',
      'estudio.sesion' => 'Estudio',
      'pomodoro.accion' => 'Pomodoro',
      _ => e.tipo,
    };
