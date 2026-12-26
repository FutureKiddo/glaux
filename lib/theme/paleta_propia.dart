// "Tu color" (Ajustes › Colores): toda la paleta a partir de cualquier color.
//
// Usa HCT, el espacio de color de Material You (matiz, croma y tono): con el
// mismo tono, dos colores se ven igual de claros, así que el contraste no
// depende del color que elijas. Del color sale el acento; el fondo y las
// superficies llevan un poco de su matiz; las tres tarjetas, matices vecinos.
// test/paletas_test.dart comprueba que todo se lea bien con cualquier color.
import 'package:material_color_utilities/material_color_utilities.dart';
import 'package:material_ui/material_ui.dart';

import 'colores_comfy.dart';

enum EstiloColor {
  pastel('Pastel'),
  vivo('Vivo'),
  uno('Un solo color');

  const EstiloColor(this.nombre);
  final String nombre;

  static EstiloColor deNombre(String? n) => values.firstWhere((e) => e.name == n, orElse: () => pastel);
}

/// Los colores de la app a partir de [semilla] (ARGB).
ColoresComfy coloresDeSemilla(int semilla, EstiloColor estilo, Brightness brillo) {
  final hct = Hct.fromInt(semilla);
  final matiz = hct.hue;
  final oscuro = brillo == Brightness.dark;
  // Croma de las tarjetas, giro de sus matices y cuánto color lleva el fondo.
  final (double cromaTarjetas, List<double> giros, double cromaNeutro) = switch (estilo) {
    EstiloColor.pastel => (30, [55, 170, -65], 5),
    EstiloColor.vivo => (50, [55, 170, -65], 9),
    EstiloColor.uno => (26, [0, 22, -22], 8),
  };
  final primario = TonalPalette.of(matiz, hct.chroma.clamp(6.0, 120.0));
  final neutro = TonalPalette.of(matiz, cromaNeutro);
  final neutroVariante = TonalPalette.of(matiz, cromaNeutro * 2);
  Color tono(TonalPalette p, int t) => Color(p.get(t));
  ParTonal tarjeta(double giro) {
    final p = TonalPalette.of((matiz + giro) % 360, cromaTarjetas);
    return oscuro ? ParTonal(tono(p, 25), tono(p, 88)) : ParTonal(tono(p, 91), tono(p, 28));
  }

  // El acento rellena (botones, la barra...) con el texto oscuro encima, en los dos temas.
  final tonoAcento = estilo == EstiloColor.vivo ? 82 : 87;
  return ColoresComfy(
    brillo: brillo,
    fondo: oscuro ? tono(neutro, 6) : tono(neutro, 95),
    superficie: oscuro ? tono(neutro, 12) : tono(neutro, 99),
    superficie2: oscuro ? tono(neutro, 19) : tono(neutro, 90),
    texto: oscuro ? tono(neutro, 93) : tono(neutro, 12),
    textoSecundario: oscuro ? tono(neutroVariante, 74) : tono(neutroVariante, 38),
    acento: tono(primario, tonoAcento),
    acentoTexto: oscuro ? tono(primario, tonoAcento) : tono(primario, 36),
    sobreAcento: tono(primario, 12),
    tarjetaClases: tarjeta(giros[0]),
    tarjetaMedia: tarjeta(giros[1]),
    tarjetaExamenes: tarjeta(giros[2]),
  );
}

/// Un color para la rueda: el matiz [matiz] con [croma], ya listo para verse.
Color colorDeRueda(double matiz, double croma, {double tono = 70}) => Color(Hct.from(matiz, croma, tono).toInt());

/// Matiz y croma de un color (para colocar la rueda donde está).
({double matiz, double croma}) matizDe(Color c) {
  final h = Hct.fromInt(c.toARGB32());
  return (matiz: h.hue, croma: h.chroma);
}
