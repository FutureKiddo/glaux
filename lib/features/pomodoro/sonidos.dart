// Sonidos de fondo para concentrarse. Se fabrican en el propio móvil (ruido
// filtrado), así que funcionan sin internet y no ocupan espacio en la app.
// Suenan mientras dura un bloque de concentración del Pomodoro.
import 'dart:convert';
import 'dart:io' show Platform;
import 'dart:math' as math;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/preferencias.dart';
import 'modelos.dart';
import 'pomodoro_provider.dart';

enum SonidoFondo {
  lluvia('Lluvia', Symbols.rainy_rounded),
  olas('Olas', Symbols.waves_rounded),
  ruidoBlanco('Ruido blanco', Symbols.graphic_eq_rounded),
  tormenta('Tormenta lejana', Symbols.thunderstorm_rounded);

  const SonidoFondo(this.nombre, this.icono);
  final String nombre;
  final IconData icono;
}

/// Un archivo WAV (mono, 16 bits) de unos segundos que se repite sin cortes.
Uint8List generarSonido(SonidoFondo tipo, {int frecuencia = 22050, int segundos = 16}) {
  final n = frecuencia * segundos;
  final rnd = math.Random(tipo.index + 7);
  final m = Float64List(n);
  double blanco() => rnd.nextDouble() * 2 - 1;

  switch (tipo) {
    case SonidoFondo.ruidoBlanco:
      for (var i = 0; i < n; i++) {
        m[i] = blanco();
      }
    case SonidoFondo.lluvia:
      // Ruido rosa (filtro de Paul Kellet) con gotas sueltas por encima.
      var b0 = 0.0, b1 = 0.0, b2 = 0.0, b3 = 0.0, b4 = 0.0, b5 = 0.0, b6 = 0.0;
      for (var i = 0; i < n; i++) {
        final w = blanco();
        b0 = 0.99886 * b0 + w * 0.0555179;
        b1 = 0.99332 * b1 + w * 0.0750759;
        b2 = 0.96900 * b2 + w * 0.1538520;
        b3 = 0.86650 * b3 + w * 0.3104856;
        b4 = 0.55000 * b4 + w * 0.5329522;
        b5 = -0.7616 * b5 - w * 0.0168980;
        m[i] = b0 + b1 + b2 + b3 + b4 + b5 + b6 + w * 0.5362;
        b6 = w * 0.115926;
      }
      for (var g = 0; g < segundos * 14; g++) {
        final inicio = rnd.nextInt(n - 400);
        final fuerza = 0.6 + rnd.nextDouble() * 1.4;
        for (var k = 0; k < 400; k++) {
          m[inicio + k] += fuerza * math.exp(-k / 60) * blanco();
        }
      }
    case SonidoFondo.tormenta:
    case SonidoFondo.olas:
      // Ruido marrón (grave).
      var ultimo = 0.0;
      for (var i = 0; i < n; i++) {
        ultimo = (ultimo + 0.02 * blanco()) / 1.02;
        m[i] = ultimo * 3.5;
      }
      if (tipo == SonidoFondo.olas) {
        // Sube y baja como las olas (2 olas en el bucle, para que encaje).
        for (var i = 0; i < n; i++) {
          final t = i / n;
          m[i] *= 0.3 + 0.7 * (0.5 - 0.5 * math.cos(2 * math.pi * 2 * t));
        }
      }
  }

  // Fundido entre el final y el principio: así el bucle no "salta".
  final fundido = frecuencia ~/ 2;
  final largo = n - fundido;
  for (var i = 0; i < fundido; i++) {
    final a = i / fundido;
    m[i] = m[i] * a + m[largo + i] * (1 - a);
  }
  return _wav(m, largo, frecuencia);
}

/// Campana de la alarma del Pomodoro, para cuando no la puede tocar el móvil
/// (en el ordenador, o sin permiso de avisos): dos veces «ding-dong» y un
/// silencio. Se repite en bucle.
Uint8List generarCampana({int frecuencia = 22050}) {
  const notas = [(0.0, 880.0), (0.38, 659.25), (1.05, 880.0), (1.43, 659.25)]; // La y Mi
  final n = frecuencia * 3;
  final m = Float64List(n);
  for (final (inicio, f) in notas) {
    final desde = (inicio * frecuencia).round();
    for (var i = 0; desde + i < n; i++) {
      final t = i / frecuencia;
      // Golpe rápido y se apaga poco a poco, con dos armónicos para que suene a campana.
      final envolvente = math.exp(-t * 3) * math.min(1.0, t * 200);
      final w = 2 * math.pi * f * t;
      m[desde + i] += envolvente * (math.sin(w) + 0.35 * math.sin(2 * w) + 0.12 * math.sin(3 * w));
    }
  }
  return _wav(m, n, frecuencia, volumen: 0.9);
}

/// WAV mono de 16 bits con las [largo] primeras muestras de [m] (el pico, a [volumen]).
Uint8List _wav(Float64List m, int largo, int frecuencia, {double volumen = 0.8}) {
  var pico = 0.0;
  for (var i = 0; i < largo; i++) {
    pico = math.max(pico, m[i].abs());
  }
  final escala = pico == 0 ? 0.0 : volumen / pico;

  final datos = ByteData(44 + largo * 2);
  void texto(int pos, String t) {
    for (var i = 0; i < t.length; i++) {
      datos.setUint8(pos + i, t.codeUnitAt(i));
    }
  }

  texto(0, 'RIFF');
  datos.setUint32(4, 36 + largo * 2, Endian.little);
  texto(8, 'WAVE');
  texto(12, 'fmt ');
  datos.setUint32(16, 16, Endian.little);
  datos.setUint16(20, 1, Endian.little); // PCM
  datos.setUint16(22, 1, Endian.little); // mono
  datos.setUint32(24, frecuencia, Endian.little);
  datos.setUint32(28, frecuencia * 2, Endian.little);
  datos.setUint16(32, 2, Endian.little);
  datos.setUint16(34, 16, Endian.little);
  texto(36, 'data');
  datos.setUint32(40, largo * 2, Endian.little);
  for (var i = 0; i < largo; i++) {
    datos.setInt16(44 + i * 2, (m[i] * escala * 32767).round().clamp(-32768, 32767), Endian.little);
  }
  return datos.buffer.asUint8List();
}

Uint8List _generarEnSegundoPlano(int indice) => generarSonido(SonidoFondo.values[indice]);

class EstadoSonido {
  const EstadoSonido({this.tipo, this.volumen = 0.6});

  final SonidoFondo? tipo;
  final double volumen;
}

class SonidoNotifier extends Notifier<EstadoSonido> {
  static const _clave = 'pomodoro.sonido';
  AudioPlayer? _reproductor;
  SonidoFondo? _sonando;
  final _cache = <SonidoFondo, Uint8List>{};

  bool get _enTests => !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

  @override
  EstadoSonido build() {
    ref.onDispose(() => _reproductor?.dispose());
    ref.listen(pomodoroProvider, (_, e) => _sincronizar(e));
    final texto = ref.read(preferenciasProvider).getString(_clave);
    var estado = const EstadoSonido();
    if (texto != null) {
      try {
        final j = jsonDecode(texto) as Map<String, dynamic>;
        estado = EstadoSonido(
          tipo: SonidoFondo.values.where((s) => s.name == j['tipo']).firstOrNull,
          volumen: (j['volumen'] as num?)?.toDouble() ?? 0.6,
        );
      } on Object {
        // Se queda sin sonido.
      }
    }
    Future.microtask(() => _sincronizar(ref.read(pomodoroProvider)));
    return estado;
  }

  void _guardar(EstadoSonido e) {
    state = e;
    ref.read(preferenciasProvider).setString(_clave, jsonEncode({'tipo': e.tipo?.name, 'volumen': e.volumen}));
    _sincronizar(ref.read(pomodoroProvider));
  }

  void elegir(SonidoFondo? tipo) => _guardar(EstadoSonido(tipo: tipo, volumen: state.volumen));

  void volumen(double v) {
    state = EstadoSonido(tipo: state.tipo, volumen: v);
    _reproductor?.setVolume(v);
  }

  /// Guarda el volumen al soltar el deslizador.
  void guardarVolumen() => _guardar(state);

  Future<void> _sincronizar(EstadoPomodoro e) async {
    if (_enTests) return;
    final tipo = state.tipo;
    final debeSonar = tipo != null && e.enMarcha && e.fase == FasePomodoro.concentracion;
    try {
      if (!debeSonar) {
        if (_sonando != null) await _reproductor?.stop();
        _sonando = null;
        return;
      }
      if (_sonando == tipo) return;
      _sonando = tipo;
      final bytes = _cache[tipo] ??= await compute(_generarEnSegundoPlano, tipo.index);
      final r = _reproductor ??= AudioPlayer();
      await r.setReleaseMode(ReleaseMode.loop);
      await r.setVolume(state.volumen);
      await r.play(BytesSource(bytes, mimeType: 'audio/wav'));
    } on Object catch (error) {
      debugPrint('No se pudo reproducir el sonido: $error');
      _sonando = null;
    }
  }
}

final sonidoProvider = NotifierProvider<SonidoNotifier, EstadoSonido>(SonidoNotifier.new);
