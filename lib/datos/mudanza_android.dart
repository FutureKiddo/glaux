// La mudanza de Android (26-12-2026): Glaux cambió de paquete (com.nocheconfy.app_estudios →
// com.nocheconfy.glaux), así que para Android es OTRA app y no ve los datos de la de antes.
//
//  - La de antes se actualiza a la 2.2.1 «puente», que trae un ContentProvider protegido por la firma
//    (android/.../mudanza/PuenteMudanza.kt).
//  - La nueva, al abrirse por primera vez, lo ve y ofrece «Traer mis datos» (MudanzaGlaux.kt): la de
//    antes se retira, la nueva se trae todo comprobado y se reinicia.
//  - Después, una guía de una vez: permisos, widgets y desinstalar la de antes.
//  - La de antes, ya retirada, solo enseña «Ya usas Glaux nueva» (ni internet, ni Wi-Fi, ni avisos).
//
// Esto se mira en main.dart ANTES de leer los ajustes y de abrir la base de datos.
import 'dart:io';

import 'package:flutter/services.dart';

/// Lo que hay que enseñar antes de la app.
enum QueMudanza {
  /// Nada: la app normal.
  nada,

  /// La nueva, con la de antes (puente) en el móvil: «Trae tus datos».
  traer,

  /// La nueva, con la de antes SIN puente (2.2.0 o antes): primero hay que actualizar la de antes.
  actualizarVieja,

  /// La nueva, recién mudada: la guía de después (permisos, widgets, desinstalar la de antes).
  guia,

  /// La de antes, ya mudada: «Ya usas Glaux nueva · Desinstalar esta».
  yaMudada,
}

class EstadoMudanza {
  const EstadoMudanza({
    this.puente = false,
    this.mudado = false,
    this.vieja = 'no',
    this.nuevaInstalada = false,
    this.hecha = false,
    this.descartada = false,
    this.guia = false,
    this.tieneDatos = false,
  });

  factory EstadoMudanza.de(Map<Object?, Object?> m) => EstadoMudanza(
    puente: m['puente'] == true,
    mudado: m['mudado'] == true,
    vieja: m['vieja'] as String? ?? 'no',
    nuevaInstalada: m['nuevaInstalada'] == true,
    hecha: m['hecha'] == true,
    descartada: m['descartada'] == true,
    guia: m['guia'] == true,
    tieneDatos: m['tieneDatos'] == true,
  );

  /// ¿Es esta la Glaux de antes, versión puente?
  final bool puente;

  /// (En la de antes) ¿ya se llevó la nueva sus datos?
  final bool mudado;

  /// (En la nueva) la de antes: 'no' (no está), 'sinPuente' (2.2.0 o antes) o 'puente' (2.2.1).
  final String vieja;

  /// (En la de antes) ¿está instalada la nueva?
  final bool nuevaInstalada;

  /// (En la nueva) ya se trajeron los datos / se dijo «Empezar de cero» / falta la guía de después.
  final bool hecha;
  final bool descartada;
  final bool guia;

  /// (En la nueva) ¿ya tiene una base de datos? Entonces, al traer, se sustituye.
  final bool tieneDatos;

  QueMudanza get que {
    if (puente) return mudado ? QueMudanza.yaMudada : QueMudanza.nada;
    if (hecha) return guia ? QueMudanza.guia : QueMudanza.nada;
    if (descartada) return QueMudanza.nada;
    return switch (vieja) {
      'puente' => QueMudanza.traer,
      'sinPuente' => QueMudanza.actualizarVieja,
      _ => QueMudanza.nada,
    };
  }
}

/// Cómo acabó «Traer mis datos».
class ResultadoMudanza {
  const ResultadoMudanza({required this.ok, this.motivo, this.archivos = 0, this.bytes = 0});

  factory ResultadoMudanza.de(Map<Object?, Object?> m) => ResultadoMudanza(
    ok: m['ok'] == true,
    motivo: m['motivo'] as String?,
    archivos: (m['archivos'] as num?)?.toInt() ?? 0,
    bytes: (m['bytes'] as num?)?.toInt() ?? 0,
  );

  final bool ok;
  final String? motivo;
  final int archivos;
  final int bytes;
}

/// Lo nativo de la mudanza (en las pruebas, una falsa: test/mudanza_test.dart).
abstract class Mudanza {
  /// Null fuera de Android o si no contesta: entonces no hay nada que mudar.
  Future<EstadoMudanza?> estado();

  /// Trae los datos de la de antes; [alAvanzar] recibe los bytes que van y el total.
  Future<ResultadoMudanza> traer({void Function(int bytes, int total)? alAvanzar});

  /// «Empezar de cero»: no se vuelve a ofrecer.
  Future<void> descartar();

  /// La guía de después ya se vio.
  Future<void> guiaVista();

  /// Cierra la app y la vuelve a abrir (para leer los datos que acaban de llegar).
  Future<void> reiniciar();

  /// Abre la pregunta de Android para desinstalar la de antes (o esta, si es la de antes ya mudada).
  Future<bool> desinstalar();

  /// (En la de antes) abre la Glaux nueva.
  Future<bool> abrirGlauxNueva();
}

class MudanzaNativa implements Mudanza {
  const MudanzaNativa();

  static const _canal = MethodChannel('glaux/mudanza');

  @override
  Future<EstadoMudanza?> estado() async {
    if (!Platform.isAndroid) return null;
    try {
      final m = await _canal.invokeMapMethod<Object?, Object?>('estado');
      return m == null ? null : EstadoMudanza.de(m);
    } on Object {
      return null; // sin el canal (p. ej. en pruebas) o si falla: la app arranca normal
    }
  }

  @override
  Future<ResultadoMudanza> traer({void Function(int bytes, int total)? alAvanzar}) async {
    _canal.setMethodCallHandler((llamada) async {
      if (llamada.method == 'progreso' && alAvanzar != null) {
        final a = (llamada.arguments as Map).cast<String, Object?>();
        alAvanzar((a['bytes'] as num).toInt(), (a['total'] as num).toInt());
      }
    });
    try {
      final m = await _canal.invokeMapMethod<Object?, Object?>('traer');
      return m == null ? const ResultadoMudanza(ok: false, motivo: 'No contesta.') : ResultadoMudanza.de(m);
    } on PlatformException catch (e) {
      return ResultadoMudanza(ok: false, motivo: e.message ?? e.code);
    } finally {
      _canal.setMethodCallHandler(null);
    }
  }

  @override
  Future<void> descartar() => _canal.invokeMethod<void>('descartar');

  @override
  Future<void> guiaVista() => _canal.invokeMethod<void>('guiaVista');

  @override
  Future<void> reiniciar() => _canal.invokeMethod<void>('reiniciar');

  @override
  Future<bool> desinstalar() async => await _canal.invokeMethod<bool>('desinstalar') ?? false;

  @override
  Future<bool> abrirGlauxNueva() async => await _canal.invokeMethod<bool>('abrirGlauxNueva') ?? false;
}

/// «34 MB», «1,2 GB» (para el progreso).
String megas(int bytes) {
  if (bytes >= 1024 * 1024 * 1024) return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} GB';
  final mb = bytes / (1024 * 1024);
  return mb < 10 ? '${mb.toStringAsFixed(1).replaceAll('.', ',')} MB' : '${mb.round()} MB';
}
