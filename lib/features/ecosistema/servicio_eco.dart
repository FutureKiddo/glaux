// Habla con la base de datos común (Supabase) del ecosistema. Va detrás de una
// interfaz para poder probar la app sin internet (ver test/eco_falso.dart).
import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' show ClientException;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/nube.dart';
import 'casa_elysium.dart' show servidorValido;
import 'modelos.dart';

/// El servidor de la casa de este aparato, si no es el de dentro: lo pasa Elysium Móvil con el
/// código (contrato CASA v1). Es de este aparato: no va en la copia ni se sincroniza.
const kSrvEco = 'eco.srv';
const kClaveEco = 'eco.k';

/// El servidor que usa este aparato: el guardado si vale, y si no, el de dentro.
ServidorNube servidorGuardado(SharedPreferences p) {
  final url = servidorValido(p.getString(kSrvEco));
  final clave = p.getString(kClaveEco);
  if (url == null || clave == null || clave.isEmpty) return servidorDeDentro;
  return ServidorNube(url, clave);
}

abstract class ServicioEco {
  /// Abre la sesión anónima si aún no la hay.
  Future<void> preparar();

  /// "Aquí sigo" (y de paso, cómo está la casa).
  Future<EstadoEco> hola({String? nombre});

  /// Cambia el tipo de este aparato a [nuevo] (solo a su gemelo: 'lucero' → 'glaux').
  Future<void> cambiarTipo(String nuevo);

  /// Crea una casa nueva con este Lucero dentro (como principal).
  Future<void> crearCasa(String nombre);

  /// Un código para unir otro aparato.
  Future<CodigoEco> nuevoCodigo();

  /// Une este Lucero a la casa del código.
  Future<void> unirse(String codigo, String nombre);

  Future<List<AparatoEco>> aparatos();

  /// Saca un aparato de la casa (también este mismo, para desconectarse).
  Future<void> quitar(String usuario);

  Future<void> hacerPrincipal();

  /// El id del último evento de la casa (0 si no hay ninguno).
  Future<int> ultimoEvento();

  /// Los eventos para Lucero (o para todos) posteriores a [id], del más viejo al más nuevo.
  Future<List<EventoEco>> eventosDesde(int id);

  /// Apunta que un evento ya está aplicado.
  Future<void> hecho(int id, String resultado);

  Future<void> publicar(String clave, Map<String, Object?> datos);

  /// Avisa cuando llega un evento nuevo a la casa (mientras se escucha).
  Stream<void> avisos(String casa);
}

/// La de verdad, con Supabase.
class ServicioEcoSupabase implements ServicioEco {
  /// [servidor] dice a qué servidor hablar; se mira cada vez que se prepara.
  ServicioEcoSupabase([ServidorNube Function()? servidor]) : _servidor = servidor ?? (() => servidorDeDentro);

  final ServidorNube Function() _servidor;

  SupabaseClient get _db => Supabase.instance.client;

  @override
  Future<void> preparar() => _intentar(() => prepararNube(_servidor()));

  @override
  Future<EstadoEco> hola({String? nombre}) => _intentar(() async {
        final r = await _db.rpc<Map<String, dynamic>>('eco_hola', params: {'mi_nombre': nombre});
        return EstadoEco.deJson(r);
      });

  @override
  Future<void> cambiarTipo(String nuevo) => _intentar(() async {
        final r = await _db.rpc<Map<String, dynamic>>('eco_cambiar_tipo', params: {'nuevo': nuevo});
        if (r['ok'] != true) throw ErrorEco(r['error'] as String? ?? 'No se ha podido cambiar el tipo.');
      });

  @override
  Future<void> crearCasa(String nombre) =>
      _intentar(() => _db.rpc<dynamic>('eco_crear_casa', params: {'mi_tipo': tipoGlaux, 'mi_nombre': nombre}));

  @override
  Future<CodigoEco> nuevoCodigo() => _intentar(() async {
        final r = await _db.rpc<Map<String, dynamic>>('eco_codigo');
        return CodigoEco(r['codigo'] as String, DateTime.parse(r['caduca_en'] as String).toLocal());
      });

  @override
  Future<void> unirse(String codigo, String nombre) => _intentar(() async {
        final r = await _db.rpc<Map<String, dynamic>>(
          'eco_unirse',
          params: {'codigo': codigo, 'mi_tipo': tipoGlaux, 'mi_nombre': nombre},
        );
        if (r['ok'] != true) throw ErrorEco(r['error'] as String? ?? 'No se ha podido conectar.');
      });

  @override
  Future<List<AparatoEco>> aparatos() => _intentar(() async {
        final filas = await _db
            .from('eco_aparatos')
            .select('usuario, tipo, nombre, visto_en')
            .order('unido_en', ascending: true);
        return [for (final f in filas) AparatoEco.deJson(f)];
      });

  @override
  Future<void> quitar(String usuario) => _intentar(() => _db.from('eco_aparatos').delete().eq('usuario', usuario));

  @override
  Future<void> hacerPrincipal() => _intentar(() => _db.rpc<dynamic>('eco_hacer_principal'));

  @override
  Future<int> ultimoEvento() => _intentar(() async {
        final filas = await _db.from('eco_eventos').select('id').order('id', ascending: false).limit(1);
        return filas.isEmpty ? 0 : (filas.first['id'] as num).toInt();
      });

  @override
  Future<List<EventoEco>> eventosDesde(int id) => _intentar(() async {
        final filas = await _db
            .from('eco_eventos')
            .select()
            .inFilter('para', [tipoGlaux, 'todos'])
            .gt('id', id)
            .order('id', ascending: true)
            .limit(100);
        return [for (final f in filas) EventoEco.deJson(f)];
      });

  @override
  Future<void> hecho(int id, String resultado) =>
      _intentar(() => _db.rpc<dynamic>('eco_hecho', params: {'evento': id, 'resultado': resultado}));

  @override
  Future<void> publicar(String clave, Map<String, Object?> datos) =>
      _intentar(() => _db.rpc<dynamic>('eco_publicar', params: {'clave': clave, 'datos': datos}));

  @override
  Stream<void> avisos(String casa) {
    late final RealtimeChannel canal;
    late final StreamController<void> salida;
    salida = StreamController<void>(
      onListen: () {
        canal = _db
            .channel('eco-$casa')
            .onPostgresChanges(
              event: PostgresChangeEvent.insert,
              schema: 'public',
              table: 'eco_eventos',
              filter: PostgresChangeFilter(type: PostgresChangeFilterType.eq, column: 'casa_id', value: casa),
              callback: (_) => salida.add(null),
            )
            .subscribe();
      },
      onCancel: () => _db.removeChannel(canal),
    );
    return salida.stream;
  }

  /// Hace [accion] y cambia los errores por un motivo entendible.
  Future<T> _intentar<T>(Future<T> Function() accion) async {
    try {
      return await accion().timeout(const Duration(seconds: 20));
    } on ErrorEco {
      rethrow;
    } on Object catch (e) {
      throw _traducir(e);
    }
  }

  static ErrorEco _traducir(Object e) => switch (e) {
        ErrorEco() => e,
        SocketException() || TimeoutException() || ClientException() => const ErrorEco('Sin conexión a internet.'),
        AuthException(:final message) => ErrorEco('No se ha podido entrar ($message).'),
        // Los errores de las funciones del servidor ya vienen en castellano.
        PostgrestException(:final message, :final code) when code == 'P0001' => ErrorEco(message),
        PostgrestException(:final message) => ErrorEco('El servidor ha dicho que no ($message).'),
        _ => ErrorEco('Algo ha fallado ($e).'),
      };
}
