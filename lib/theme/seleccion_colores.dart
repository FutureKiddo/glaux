import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../core/icono_app.dart';
import '../core/preferencias.dart';
import 'colores_comfy.dart';
import 'paleta_propia.dart';

/// Qué opción de cada paleta ha elegido la persona (solo guarda los ids).
class SeleccionColores {
  const SeleccionColores({
    this.acentoId = Paletas.acentoPorDefecto,
    this.fondoId = Paletas.fondoPorDefecto,
    this.tarjetaClasesId = Paletas.tarjetaClasesPorDefecto,
    this.tarjetaMediaId = Paletas.tarjetaMediaPorDefecto,
    this.tarjetaExamenesId = Paletas.tarjetaExamenesPorDefecto,
    this.semilla,
    this.estilo = EstiloColor.pastel,
  });

  SeleccionColores.de(Combinacion c)
      : acentoId = c.acento,
        fondoId = c.fondo,
        tarjetaClasesId = c.clases,
        tarjetaMediaId = c.media,
        tarjetaExamenesId = c.examenes,
        semilla = null,
        estilo = EstiloColor.pastel;

  final String acentoId;
  final String fondoId;
  final String tarjetaClasesId;
  final String tarjetaMediaId;
  final String tarjetaExamenesId;

  /// "Tu color" (ARGB): si lo hay, toda la paleta sale de él y los ids no se usan
  /// (salvo [acentoId], el preparado más parecido, para el icono de la app).
  final int? semilla;
  final EstiloColor estilo;

  bool get propio => semilla != null;

  /// Con tu color: el acento preparado más parecido queda para el icono de la app.
  SeleccionColores conSemilla(int semilla, EstiloColor estilo) {
    final matiz = matizDe(Color(semilla)).matiz;
    double distancia(OpcionAcento a) {
      final d = (matizDe(a.noche).matiz - matiz).abs() % 360;
      return d > 180 ? 360 - d : d;
    }

    final cercano = Paletas.acentos.reduce((a, b) => distancia(a) <= distancia(b) ? a : b);
    return SeleccionColores(
      acentoId: cercano.id,
      fondoId: fondoId,
      tarjetaClasesId: tarjetaClasesId,
      tarjetaMediaId: tarjetaMediaId,
      tarjetaExamenesId: tarjetaExamenesId,
      semilla: semilla,
      estilo: estilo,
    );
  }

  /// Cambia una opción de las paletas preparadas (y deja de usar tu color).
  SeleccionColores copyWith({
    String? acentoId,
    String? fondoId,
    String? tarjetaClasesId,
    String? tarjetaMediaId,
    String? tarjetaExamenesId,
  }) {
    return SeleccionColores(
      acentoId: acentoId ?? this.acentoId,
      fondoId: fondoId ?? this.fondoId,
      tarjetaClasesId: tarjetaClasesId ?? this.tarjetaClasesId,
      tarjetaMediaId: tarjetaMediaId ?? this.tarjetaMediaId,
      tarjetaExamenesId: tarjetaExamenesId ?? this.tarjetaExamenesId,
    );
  }

  /// ¿Coincide con una combinación ya preparada?
  bool esIgualA(Combinacion c) =>
      !propio &&
      acentoId == c.acento &&
      fondoId == c.fondo &&
      tarjetaClasesId == c.clases &&
      tarjetaMediaId == c.media &&
      tarjetaExamenesId == c.examenes;

  /// Convierte los ids elegidos en colores reales para el tema de noche o de día.
  ColoresComfy resolver(Brightness brillo) {
    if (semilla case final s?) return coloresDeSemilla(s, estilo, brillo);
    final fondo = Paletas.fondo(fondoId);
    final acento = Paletas.acento(acentoId);
    return ColoresComfy(
      brillo: brillo,
      fondo: fondo.fondo(brillo),
      superficie: fondo.superficie(brillo),
      superficie2: fondo.superficie2(brillo),
      texto: Paletas.texto(brillo),
      textoSecundario: Paletas.textoSecundario(brillo),
      acento: acento.relleno(brillo),
      acentoTexto: acento.comoTexto(brillo),
      sobreAcento: Paletas.sobreAcento,
      tarjetaClases: Paletas.tonal(tarjetaClasesId).par(brillo),
      tarjetaMedia: Paletas.tonal(tarjetaMediaId).par(brillo),
      tarjetaExamenes: Paletas.tonal(tarjetaExamenesId).par(brillo),
    );
  }
}

/// Guarda la selección de colores y la recuerda al volver a abrir la app.
class SeleccionColoresNotifier extends Notifier<SeleccionColores> {
  static const _prefijo = 'colores.';

  @override
  SeleccionColores build() {
    final p = ref.watch(preferenciasProvider);
    const d = SeleccionColores();
    return SeleccionColores(
      acentoId: p.getString('${_prefijo}acento') ?? d.acentoId,
      fondoId: p.getString('${_prefijo}fondo') ?? d.fondoId,
      tarjetaClasesId: p.getString('${_prefijo}clases') ?? d.tarjetaClasesId,
      tarjetaMediaId: p.getString('${_prefijo}media') ?? d.tarjetaMediaId,
      tarjetaExamenesId: p.getString('${_prefijo}examenes') ?? d.tarjetaExamenesId,
      // 0 = sin color propio (ver cambiar()).
      semilla: switch (p.getInt('${_prefijo}semilla')) { null || 0 => null, final s => s },
      estilo: EstiloColor.deNombre(p.getString('${_prefijo}estilo')),
    );
  }

  void cambiar(SeleccionColores nueva) {
    state = nueva;
    final p = ref.read(preferenciasProvider);
    p.setString('${_prefijo}acento', nueva.acentoId);
    p.setString('${_prefijo}fondo', nueva.fondoId);
    p.setString('${_prefijo}clases', nueva.tarjetaClasesId);
    p.setString('${_prefijo}media', nueva.tarjetaMediaId);
    p.setString('${_prefijo}examenes', nueva.tarjetaExamenesId);
    // Sin color propio se guarda 0 (no se borra): la sincronización entre aparatos
    // conserva lo que solo tiene uno, y un borrado haría volver el color del otro.
    p.setInt('${_prefijo}semilla', nueva.semilla ?? 0);
    p.setString('${_prefijo}estilo', nueva.estilo.name);
    // El icono de la app lleva el color de acento.
    ServicioIcono.actualizarPronto();
  }

  void restablecer() => cambiar(const SeleccionColores());
}

final seleccionColoresProvider =
    NotifierProvider<SeleccionColoresNotifier, SeleccionColores>(SeleccionColoresNotifier.new);
