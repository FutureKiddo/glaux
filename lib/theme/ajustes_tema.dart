import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/icono_app.dart';
import '../core/preferencias.dart';

/// Cómo elige la app entre el tema claro y el oscuro.
enum ModoTema {
  automatico('Automático', 'Claro de día y oscuro de noche, según tu horario'),
  claro('Siempre claro', 'Día comfy a todas horas'),
  oscuro('Siempre oscuro', 'Noche comfy a todas horas'),
  sistema('Como el móvil', 'Sigue el modo oscuro de Android');

  const ModoTema(this.titulo, this.descripcion);
  final String titulo;
  final String descripcion;
}

/// Dibujo del icono de la app (cada uno con su versión de noche y de día).
/// El nombre lo lee la parte nativa (IconoApp.kt): no lo cambies.
enum EstiloIcono {
  luna('Luna y sol'),
  estrella('Estrella'),
  planeta('Planeta');

  const EstiloIcono(this.titulo);
  final String titulo;
}

/// Tamaño de las letras de toda la app (se suma al que tengas en Android).
enum TamanoTexto {
  pequeno('Pequeño', 0.9),
  normal('Normal', 1),
  grande('Grande', 1.12),
  muyGrande('Muy grande', 1.25);

  const TamanoTexto(this.titulo, this.escala);
  final String titulo;
  final double escala;
}

/// Un horario ya preparado para elegir con un toque.
class HorarioPreparado {
  const HorarioPreparado(this.nombre, this.inicioDia, this.inicioNoche);

  final String nombre;
  final int inicioDia;
  final int inicioNoche;
}

/// Ajustes del tema y del horario de día y noche.
///
/// El horario también decide cuándo la pantalla Hoy pasa al plan de noche
/// y cuándo el icono cambia de sol a luna, aunque el tema sea siempre claro u oscuro.
class AjustesTema {
  const AjustesTema({
    this.modo = ModoTema.automatico,
    this.inicioDia = 7 * 60,
    this.inicioNoche = 20 * 60,
    this.iconoCambia = true,
    this.estiloIcono = EstiloIcono.luna,
    this.tamanoTexto = TamanoTexto.normal,
  });

  final ModoTema modo;

  /// Minutos desde medianoche en que empieza el día (7:00 → 420).
  final int inicioDia;

  /// Minutos desde medianoche en que empieza la noche (20:00 → 1200).
  final int inicioNoche;

  /// Si el icono de la app cambia con el tema (sol de día, luna de noche).
  /// Si no, se queda siempre la luna (en tu color de acento).
  final bool iconoCambia;

  /// Dibujo del icono: luna y sol, estrella o planeta.
  final EstiloIcono estiloIcono;

  final TamanoTexto tamanoTexto;

  /// Separación mínima entre el inicio del día y el de la noche.
  static const int minimoEntreCambios = 60;

  static const horariosPreparados = [
    HorarioPreparado('Madrugador', 6 * 60, 21 * 60),
    HorarioPreparado('Equilibrado', 7 * 60, 20 * 60),
    HorarioPreparado('Noctámbulo', 9 * 60, 23 * 60),
  ];

  /// ¿Es de noche a esta hora? Funciona aunque la noche empiece después de medianoche.
  bool esDeNoche(DateTime t) {
    final m = t.hour * 60 + t.minute;
    return inicioDia < inicioNoche
        ? (m >= inicioNoche || m < inicioDia)
        : (m >= inicioNoche && m < inicioDia);
  }

  /// Minutos que faltan para el próximo cambio (de día a noche o al revés).
  int minutosHastaCambio(DateTime t) {
    final m = t.hour * 60 + t.minute;
    final objetivo = esDeNoche(t) ? inicioDia : inicioNoche;
    return (objetivo - m) % (24 * 60);
  }

  /// Qué tema debe usar la app ahora.
  ThemeMode temaPara(DateTime ahora) => switch (modo) {
        ModoTema.automatico => esDeNoche(ahora) ? ThemeMode.dark : ThemeMode.light,
        ModoTema.claro => ThemeMode.light,
        ModoTema.oscuro => ThemeMode.dark,
        ModoTema.sistema => ThemeMode.system,
      };

  AjustesTema copyWith({
    ModoTema? modo,
    int? inicioDia,
    int? inicioNoche,
    bool? iconoCambia,
    EstiloIcono? estiloIcono,
    TamanoTexto? tamanoTexto,
  }) =>
      AjustesTema(
        modo: modo ?? this.modo,
        inicioDia: inicioDia ?? this.inicioDia,
        inicioNoche: inicioNoche ?? this.inicioNoche,
        iconoCambia: iconoCambia ?? this.iconoCambia,
        estiloIcono: estiloIcono ?? this.estiloIcono,
        tamanoTexto: tamanoTexto ?? this.tamanoTexto,
      );
}

/// Distancia en minutos entre dos horas del reloj de 24 h (la más corta).
int distanciaEnReloj(int a, int b) {
  final d = (a - b).abs() % (24 * 60);
  return d > 12 * 60 ? 24 * 60 - d : d;
}

class AjustesTemaNotifier extends Notifier<AjustesTema> {
  static const _claveModo = 'tema.modo';
  static const _claveDia = 'tema.inicioDia';
  static const _claveNoche = 'tema.inicioNoche';
  // La parte nativa (IconoApp.kt) lee estas mismas claves: no las cambies.
  static const _claveIcono = 'icono.cambia';
  static const _claveEstilo = 'icono.estilo';
  static const _claveTexto = 'tema.tamanoTexto';

  @override
  AjustesTema build() {
    final p = ref.watch(preferenciasProvider);
    const d = AjustesTema();
    return AjustesTema(
      modo: ModoTema.values.where((m) => m.name == p.getString(_claveModo)).firstOrNull ?? d.modo,
      inicioDia: p.getInt(_claveDia) ?? d.inicioDia,
      inicioNoche: p.getInt(_claveNoche) ?? d.inicioNoche,
      iconoCambia: p.getBool(_claveIcono) ?? d.iconoCambia,
      estiloIcono: EstiloIcono.values.where((e) => e.name == p.getString(_claveEstilo)).firstOrNull ?? d.estiloIcono,
      tamanoTexto: TamanoTexto.values.where((t) => t.name == p.getString(_claveTexto)).firstOrNull ?? d.tamanoTexto,
    );
  }

  void cambiarEstiloIcono(EstiloIcono estilo) {
    state = state.copyWith(estiloIcono: estilo);
    ref.read(preferenciasProvider).setString(_claveEstilo, estilo.name);
    ServicioIcono.actualizarPronto();
  }

  void cambiarTamanoTexto(TamanoTexto tamano) {
    state = state.copyWith(tamanoTexto: tamano);
    ref.read(preferenciasProvider).setString(_claveTexto, tamano.name);
  }

  void cambiarIcono(bool cambia) {
    state = state.copyWith(iconoCambia: cambia);
    ref.read(preferenciasProvider).setBool(_claveIcono, cambia);
    ServicioIcono.actualizarPronto();
  }

  void cambiarModo(ModoTema modo) {
    state = state.copyWith(modo: modo);
    ref.read(preferenciasProvider).setString(_claveModo, modo.name);
    ServicioIcono.actualizarPronto();
  }

  /// Cambia el horario. Devuelve false si las dos horas quedan demasiado juntas.
  bool cambiarHorario({int? inicioDia, int? inicioNoche}) {
    final nuevo = state.copyWith(inicioDia: inicioDia, inicioNoche: inicioNoche);
    if (distanciaEnReloj(nuevo.inicioDia, nuevo.inicioNoche) < AjustesTema.minimoEntreCambios) {
      return false;
    }
    state = nuevo;
    final p = ref.read(preferenciasProvider);
    p.setInt(_claveDia, nuevo.inicioDia);
    p.setInt(_claveNoche, nuevo.inicioNoche);
    ServicioIcono.actualizarPronto();
    return true;
  }
}

final ajustesTemaProvider = NotifierProvider<AjustesTemaNotifier, AjustesTema>(AjustesTemaNotifier.new);
