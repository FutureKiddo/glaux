import 'package:material_ui/material_ui.dart';

import 'palettes.dart';

// Quien usa los colores del tema casi siempre necesita también las paletas.
export 'palettes.dart';

/// Los colores que está usando la app ahora mismo (en el tema actual).
///
/// Se guardan dentro del tema (ThemeExtension) para que cualquier pantalla
/// los lea con `context.colores`.
class ColoresComfy extends ThemeExtension<ColoresComfy> {
  const ColoresComfy({
    required this.brillo,
    required this.fondo,
    required this.superficie,
    required this.superficie2,
    required this.texto,
    required this.textoSecundario,
    required this.acento,
    required this.acentoTexto,
    required this.sobreAcento,
    required this.tarjetaClases,
    required this.tarjetaMedia,
    required this.tarjetaExamenes,
  });

  /// Brightness.dark = tema de noche, Brightness.light = tema de día.
  final Brightness brillo;
  final Color fondo;
  final Color superficie;
  final Color superficie2;
  final Color texto;
  final Color textoSecundario;

  /// Acento para RELLENAR (botones, indicador de la barra inferior...).
  final Color acento;

  /// Acento para TEXTO o ICONOS encima de fondos y tarjetas.
  /// De noche es el mismo que [acento]; de día es una versión más oscura.
  final Color acentoTexto;

  /// Texto encima de [acento].
  final Color sobreAcento;
  final ParTonal tarjetaClases;
  final ParTonal tarjetaMedia;
  final ParTonal tarjetaExamenes;

  bool get esOscuro => brillo == Brightness.dark;

  /// Colores de una asignatura en el tema actual.
  ColoresAsignatura asignatura(String colorId) => Paletas.colorAsignatura(colorId).resolver(brillo);

  @override
  ColoresComfy copyWith({
    Brightness? brillo,
    Color? fondo,
    Color? superficie,
    Color? superficie2,
    Color? texto,
    Color? textoSecundario,
    Color? acento,
    Color? acentoTexto,
    Color? sobreAcento,
    ParTonal? tarjetaClases,
    ParTonal? tarjetaMedia,
    ParTonal? tarjetaExamenes,
  }) {
    return ColoresComfy(
      brillo: brillo ?? this.brillo,
      fondo: fondo ?? this.fondo,
      superficie: superficie ?? this.superficie,
      superficie2: superficie2 ?? this.superficie2,
      texto: texto ?? this.texto,
      textoSecundario: textoSecundario ?? this.textoSecundario,
      acento: acento ?? this.acento,
      acentoTexto: acentoTexto ?? this.acentoTexto,
      sobreAcento: sobreAcento ?? this.sobreAcento,
      tarjetaClases: tarjetaClases ?? this.tarjetaClases,
      tarjetaMedia: tarjetaMedia ?? this.tarjetaMedia,
      tarjetaExamenes: tarjetaExamenes ?? this.tarjetaExamenes,
    );
  }

  /// Mezcla dos juegos de colores: así el paso de día a noche es una transición suave.
  @override
  ColoresComfy lerp(ColoresComfy? other, double t) {
    if (other == null) return this;
    return ColoresComfy(
      brillo: t < 0.5 ? brillo : other.brillo,
      fondo: Color.lerp(fondo, other.fondo, t)!,
      superficie: Color.lerp(superficie, other.superficie, t)!,
      superficie2: Color.lerp(superficie2, other.superficie2, t)!,
      texto: Color.lerp(texto, other.texto, t)!,
      textoSecundario: Color.lerp(textoSecundario, other.textoSecundario, t)!,
      acento: Color.lerp(acento, other.acento, t)!,
      acentoTexto: Color.lerp(acentoTexto, other.acentoTexto, t)!,
      sobreAcento: Color.lerp(sobreAcento, other.sobreAcento, t)!,
      tarjetaClases: ParTonal.lerp(tarjetaClases, other.tarjetaClases, t),
      tarjetaMedia: ParTonal.lerp(tarjetaMedia, other.tarjetaMedia, t),
      tarjetaExamenes: ParTonal.lerp(tarjetaExamenes, other.tarjetaExamenes, t),
    );
  }
}

/// Atajo: `context.colores.acento` en vez de `Theme.of(context).extension...`.
extension ContextoColores on BuildContext {
  ColoresComfy get colores => Theme.of(this).extension<ColoresComfy>()!;
  TextTheme get textos => Theme.of(this).textTheme;
}
