// Estilo «Mármol» (la familia Dylancius de Elysium y Apolus): negro de verdad,
// paneles grises sin borde, títulos muy negros y grandes en Inter Tight,
// botones en píldora. Cada app de la familia pone su propio color donde Elysium
// pone el blanco del mármol: el de Glaux es el Olivo (el árbol de Atenea, la de la lechuza).
import 'package:material_ui/material_ui.dart';

import 'colores_comfy.dart';

/// Los colores de Glaux. Solo hay tema oscuro: el mármol negro de los templos.
abstract final class Marmol {
  static const fondo = Color(0xFF000000);
  static const panel = Color(0xFF141416);
  static const panel2 = Color(0xFF1C1C1F);
  static const panel3 = Color(0xFF26262A);
  static const texto = Color(0xFFFFFFFF);
  static const texto2 = Color(0xFF9A9AA0);
  static const tonalTexto = Color(0xFFF2F2F2);
  static const plata = Color(0xFFBDBDC2);

  /// El color de Glaux: la tarjeta de lo de ahora, el botón grande, lo que avanza.
  static const olivo = Color(0xFFB5D98A);

  /// Olivo apagado (lo que falta de un anillo, el fondo de un chip elegido).
  static const olivoApagado = Color(0xFF34402A);

  /// Texto encima del olivo: casi negro, con un punto verde.
  static const sobreOlivo = Color(0xFF0B1006);

  /// Texto secundario encima del olivo.
  static const sobreOlivo2 = Color(0xFF3A4A28);

  /// Fuente de los títulos (la del texto normal es Inter).
  static const titulos = 'InterTight';
  static const cuerpo = 'Inter';
}

/// Los colores de la app con el estilo Mármol de Glaux.
const coloresMarmol = ColoresComfy(
  brillo: Brightness.dark,
  fondo: Marmol.fondo,
  superficie: Marmol.panel,
  superficie2: Marmol.panel2,
  texto: Marmol.texto,
  textoSecundario: Marmol.texto2,
  acento: Marmol.olivo,
  acentoTexto: Marmol.olivo,
  sobreAcento: Marmol.sobreOlivo,
  // Lo de ahora (la clase, el próximo bloque): la tarjeta de olivo.
  tarjetaClases: ParTonal(Marmol.olivo, Marmol.sobreOlivo),
  tarjetaMedia: ParTonal(Marmol.panel2, Marmol.tonalTexto),
  tarjetaExamenes: ParTonal(Marmol.panel2, Marmol.tonalTexto),
);
