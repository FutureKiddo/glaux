// Todas las paletas cerradas del estilo "Noche comfy" (y su versión de día, "Día comfy").
//
// Cada opción tiene dos versiones: la de noche (tema oscuro) y la de día
// (tema claro). Para añadir una opción basta con añadir una línea a la lista
// que toque. El test `test/paletas_test.dart` comprueba que TODAS las
// combinaciones tengan buen contraste (≥ 4.5:1) en los dos temas, así que si
// añades un color que no se lee bien, el test te avisará.
import 'package:material_ui/material_ui.dart';

/// Pareja fondo/texto (tarjetas tonales, colores de asignatura...).
class ParTonal {
  const ParTonal(this.fondo, this.texto);

  final Color fondo;
  final Color texto;

  static ParTonal lerp(ParTonal a, ParTonal b, double t) =>
      ParTonal(Color.lerp(a.fondo, b.fondo, t)!, Color.lerp(a.texto, b.texto, t)!);
}

/// Un color de acento (botones, indicador de la barra inferior, números grandes).
class OpcionAcento {
  const OpcionAcento(this.id, this.nombre, {required this.noche, required this.dia, required this.oscuro});

  final String id;
  final String nombre;

  /// Relleno en el tema oscuro (y también color de texto sobre oscuro).
  final Color noche;

  /// Relleno en el tema claro: un poco más intenso para que destaque sobre crema.
  final Color dia;

  /// Versión oscura para texto e iconos sobre fondos claros.
  final Color oscuro;

  /// Color para rellenar (botones, indicador...).
  Color relleno(Brightness brillo) => brillo == Brightness.dark ? noche : dia;

  /// Color para texto o iconos encima de las superficies de la app.
  Color comoTexto(Brightness brillo) => brillo == Brightness.dark ? noche : oscuro;
}

/// Un fondo: color de la pantalla + color de las tarjetas, de noche y de día.
///
/// La "superficie 2" (botones dentro de tarjetas) no se escribe a mano:
/// de noche se calcula aclarando un poco la superficie, y de día oscureciendo
/// un poco el fondo.
class OpcionFondo {
  OpcionFondo(
    this.id,
    this.nombre, {
    required this.fondoNoche,
    required this.superficieNoche,
    required this.nombreDia,
    required this.fondoDia,
    required this.superficieDia,
  })  : superficie2Noche = aclarar(superficieNoche, 0.04),
        superficie2Dia = aclarar(fondoDia, -0.035);

  final String id;
  final String nombre;
  final Color fondoNoche;
  final Color superficieNoche;
  final Color superficie2Noche;

  /// Nombre de la versión clara (Carbón cálido → Crema).
  final String nombreDia;
  final Color fondoDia;
  final Color superficieDia;
  final Color superficie2Dia;

  Color fondo(Brightness b) => b == Brightness.dark ? fondoNoche : fondoDia;
  Color superficie(Brightness b) => b == Brightness.dark ? superficieNoche : superficieDia;
  Color superficie2(Brightness b) => b == Brightness.dark ? superficie2Noche : superficie2Dia;
}

/// Una tarjeta tonal: fondo de color + texto del mismo tono, de noche y de día.
class OpcionTonal {
  const OpcionTonal(this.id, this.nombre, {required this.noche, required this.dia});

  final String id;
  final String nombre;
  final ParTonal noche;
  final ParTonal dia;

  ParTonal par(Brightness b) => b == Brightness.dark ? noche : dia;
}

/// Colores ya resueltos de una asignatura para un tema.
class ColoresAsignatura {
  const ColoresAsignatura({required this.fondo, required this.texto, required this.marca});

  /// Relleno de etiquetas y tarjetas de la asignatura.
  final Color fondo;

  /// Texto que va encima de [fondo].
  final Color texto;

  /// Color vivo para puntos y barritas sobre las tarjetas de la app.
  final Color marca;
}

/// Color de una asignatura: sale de una tarjeta tonal o de un acento.
class OpcionColorAsignatura {
  const OpcionColorAsignatura._(this.id, this.nombre, this._tonal, this._acento);

  /// Por ejemplo `tonal:menta` o `acento:cielo`.
  final String id;
  final String nombre;
  final OpcionTonal? _tonal;
  final OpcionAcento? _acento;

  ColoresAsignatura resolver(Brightness b) {
    if (_tonal case final t?) {
      final par = t.par(b);
      return ColoresAsignatura(fondo: par.fondo, texto: par.texto, marca: par.texto);
    }
    final a = _acento!;
    return ColoresAsignatura(fondo: a.relleno(b), texto: Paletas.sobreAcento, marca: a.comoTexto(b));
  }
}

/// Una combinación ya preparada (se aplica con un toque en Ajustes → Colores).
class Combinacion {
  const Combinacion(this.nombre, {
    required this.acento,
    required this.fondo,
    required this.clases,
    required this.media,
    required this.examenes,
  });

  final String nombre;
  final String acento;
  final String fondo;
  final String clases;
  final String media;
  final String examenes;
}

abstract final class Paletas {
  // ---------- Textos (no se personalizan). Nunca blanco ni negro puro ----------

  static const Color textoNoche = Color(0xFFF3EFE8);
  static const Color textoSecundarioNoche = Color(0xFFA8A1B3);
  static const Color textoDia = Color(0xFF221F2A);
  static const Color textoSecundarioDia = Color(0xFF5C5566);

  /// Texto encima del color de acento (en los dos temas).
  static const Color sobreAcento = Color(0xFF17151C);

  static Color texto(Brightness b) => b == Brightness.dark ? textoNoche : textoDia;
  static Color textoSecundario(Brightness b) =>
      b == Brightness.dark ? textoSecundarioNoche : textoSecundarioDia;

  // ---------- Acentos (ordenados por tono, como un arcoíris suave) ----------

  static const List<OpcionAcento> acentos = [
    OpcionAcento('lima', 'Lima', noche: Color(0xFFD6F27C), dia: Color(0xFFC3E35A), oscuro: Color(0xFF4A650A)),
    OpcionAcento('limon', 'Limón', noche: Color(0xFFF6E58D), dia: Color(0xFFF0D45A), oscuro: Color(0xFF6E5A00)),
    OpcionAcento('melocoton', 'Melocotón', noche: Color(0xFFFFD59A), dia: Color(0xFFFBC173), oscuro: Color(0xFF85500A)),
    OpcionAcento('coral', 'Coral', noche: Color(0xFFFFB8A6), dia: Color(0xFFFF9E87), oscuro: Color(0xFF9A3A22)),
    OpcionAcento('rosa', 'Rosa', noche: Color(0xFFFFC4E1), dia: Color(0xFFF8A6CD), oscuro: Color(0xFF962C62)),
    OpcionAcento('orquidea', 'Orquídea', noche: Color(0xFFEBC0F5), dia: Color(0xFFDCA3EE), oscuro: Color(0xFF7D2E92)),
    OpcionAcento('lavanda', 'Lavanda', noche: Color(0xFFC9C2FF), dia: Color(0xFFB2A8FA), oscuro: Color(0xFF4D42B0)),
    OpcionAcento('pervinca', 'Pervinca', noche: Color(0xFFB4C3FF), dia: Color(0xFF98AAFA), oscuro: Color(0xFF2F45A8)),
    OpcionAcento('cielo', 'Cielo', noche: Color(0xFFA8D8FF), dia: Color(0xFF8CC5F4), oscuro: Color(0xFF1D5A87)),
    OpcionAcento('agua', 'Agua', noche: Color(0xFF92E3DA), dia: Color(0xFF6FD3C8), oscuro: Color(0xFF11675F)),
    OpcionAcento('menta', 'Menta', noche: Color(0xFF8EDDB0), dia: Color(0xFF6FCD98), oscuro: Color(0xFF1C6942)),
    OpcionAcento('salvia', 'Salvia', noche: Color(0xFFC8DCB0), dia: Color(0xFFB3CD94), oscuro: Color(0xFF48612C)),
  ];

  // ---------- Fondos (noche: fondo / superficie · día: fondo / superficie) ----------

  static final List<OpcionFondo> fondos = [
    OpcionFondo('carbon', 'Carbón cálido',
        fondoNoche: const Color(0xFF17151C), superficieNoche: const Color(0xFF221F2A),
        nombreDia: 'Crema', fondoDia: const Color(0xFFF4EFE7), superficieDia: const Color(0xFFFFFBF5)),
    OpcionFondo('grafito', 'Grafito',
        fondoNoche: const Color(0xFF18181B), superficieNoche: const Color(0xFF232326),
        nombreDia: 'Niebla', fondoDia: const Color(0xFFF1F0EE), superficieDia: const Color(0xFFFBFBFA)),
    OpcionFondo('noche_azul', 'Noche azul',
        fondoNoche: const Color(0xFF141821), superficieNoche: const Color(0xFF1E2330),
        nombreDia: 'Bruma', fondoDia: const Color(0xFFEDF0F5), superficieDia: const Color(0xFFFAFBFD)),
    OpcionFondo('oceano', 'Océano',
        fondoNoche: const Color(0xFF12191B), superficieNoche: const Color(0xFF1B2528),
        nombreDia: 'Espuma', fondoDia: const Color(0xFFEBF2F1), superficieDia: const Color(0xFFF9FCFB)),
    OpcionFondo('bosque', 'Bosque',
        fondoNoche: const Color(0xFF141A17), superficieNoche: const Color(0xFF1D2621),
        nombreDia: 'Hoja', fondoDia: const Color(0xFFEDF2EB), superficieDia: const Color(0xFFFAFCF8)),
    OpcionFondo('ciruela', 'Ciruela',
        fondoNoche: const Color(0xFF1C1520), superficieNoche: const Color(0xFF281E2D),
        nombreDia: 'Lila', fondoDia: const Color(0xFFF3EEF4), superficieDia: const Color(0xFFFCF9FC)),
    OpcionFondo('vino', 'Vino',
        fondoNoche: const Color(0xFF1D1418), superficieNoche: const Color(0xFF2A1D22),
        nombreDia: 'Rosado', fondoDia: const Color(0xFFF6EEEF), superficieDia: const Color(0xFFFDF9F9)),
    OpcionFondo('cafe', 'Café',
        fondoNoche: const Color(0xFF1B1714), superficieNoche: const Color(0xFF27211C),
        nombreDia: 'Avena', fondoDia: const Color(0xFFF3EEE5), superficieDia: const Color(0xFFFCF9F3)),
    OpcionFondo('sakura', 'Sakura',
        fondoNoche: const Color(0xFF1E1519), superficieNoche: const Color(0xFF2B1F25),
        nombreDia: 'Pétalo', fondoDia: const Color(0xFFF8EEF1), superficieDia: const Color(0xFFFFFAFB)),
    OpcionFondo('otono', 'Otoño',
        fondoNoche: const Color(0xFF1E1612), superficieNoche: const Color(0xFF2C2019),
        nombreDia: 'Calabaza', fondoDia: const Color(0xFFF7EDE4), superficieDia: const Color(0xFFFFF9F3)),
    OpcionFondo('desierto', 'Desierto',
        fondoNoche: const Color(0xFF1C1912), superficieNoche: const Color(0xFF29241A),
        nombreDia: 'Duna', fondoDia: const Color(0xFFF5F0E2), superficieDia: const Color(0xFFFDFAF1)),
    OpcionFondo('tinta', 'Tinta',
        fondoNoche: const Color(0xFF111522), superficieNoche: const Color(0xFF1A2031),
        nombreDia: 'Papel', fondoDia: const Color(0xFFEFF1F6), superficieDia: const Color(0xFFFAFBFD)),
  ];

  // ---------- Tarjetas tonales (noche: fondo / texto · día: fondo / texto) ----------

  static const List<OpcionTonal> tonales = [
    OpcionTonal('melocoton', 'Melocotón',
        noche: ParTonal(Color(0xFF3A2A26), Color(0xFFFFD3B8)), dia: ParTonal(Color(0xFFFFE4D4), Color(0xFF7A3A1E))),
    OpcionTonal('coral', 'Coral',
        noche: ParTonal(Color(0xFF3B2523), Color(0xFFFFC2B3)), dia: ParTonal(Color(0xFFFFE0D9), Color(0xFF8A2E1C))),
    OpcionTonal('rosa', 'Rosa',
        noche: ParTonal(Color(0xFF3A2230), Color(0xFFFFC4E1)), dia: ParTonal(Color(0xFFFFDFEE), Color(0xFF8A2457))),
    OpcionTonal('orquidea', 'Orquídea',
        noche: ParTonal(Color(0xFF33243B), Color(0xFFEBC6F5)), dia: ParTonal(Color(0xFFF5E1FA), Color(0xFF6E2A82))),
    OpcionTonal('lavanda', 'Lavanda',
        noche: ParTonal(Color(0xFF2A2740), Color(0xFFC9C2FF)), dia: ParTonal(Color(0xFFE6E2FF), Color(0xFF463C9E))),
    OpcionTonal('cielo', 'Cielo',
        noche: ParTonal(Color(0xFF1E2E3D), Color(0xFFB8DCFF)), dia: ParTonal(Color(0xFFDAECFF), Color(0xFF1E4F7A))),
    OpcionTonal('agua', 'Agua',
        noche: ParTonal(Color(0xFF1B3133), Color(0xFFA8EDE5)), dia: ParTonal(Color(0xFFD6F3EF), Color(0xFF145E57))),
    OpcionTonal('menta', 'Menta',
        noche: ParTonal(Color(0xFF1F3229), Color(0xFFB5EBCB)), dia: ParTonal(Color(0xFFD9F1E3), Color(0xFF1F5C3C))),
    OpcionTonal('salvia', 'Salvia',
        noche: ParTonal(Color(0xFF283024), Color(0xFFD2E6BA)), dia: ParTonal(Color(0xFFE6EFDA), Color(0xFF44592A))),
    OpcionTonal('arena', 'Arena',
        noche: ParTonal(Color(0xFF36301F), Color(0xFFF2DFA6)), dia: ParTonal(Color(0xFFF6EBC8), Color(0xFF6B5414))),
  ];

  // ---------- Colores de asignatura (todas las tonales + todos los acentos) ----------

  static final List<OpcionColorAsignatura> coloresAsignatura = [
    for (final t in tonales) OpcionColorAsignatura._('tonal:${t.id}', t.nombre, t, null),
    for (final a in acentos) OpcionColorAsignatura._('acento:${a.id}', a.nombre, null, a),
  ];

  // ---------- Combinaciones ya preparadas ----------

  static const List<Combinacion> combinaciones = [
    Combinacion('Noche comfy', acento: 'lima', fondo: 'carbon', clases: 'melocoton', media: 'menta', examenes: 'lavanda'),
    Combinacion('Océano', acento: 'agua', fondo: 'oceano', clases: 'cielo', media: 'salvia', examenes: 'lavanda'),
    Combinacion('Atardecer', acento: 'coral', fondo: 'vino', clases: 'arena', media: 'rosa', examenes: 'orquidea'),
    Combinacion('Bosque', acento: 'salvia', fondo: 'bosque', clases: 'arena', media: 'menta', examenes: 'agua'),
    Combinacion('Lavanda', acento: 'lavanda', fondo: 'ciruela', clases: 'rosa', media: 'cielo', examenes: 'orquidea'),
    Combinacion('Cafetería', acento: 'melocoton', fondo: 'cafe', clases: 'coral', media: 'salvia', examenes: 'arena'),
    Combinacion('Medianoche', acento: 'pervinca', fondo: 'noche_azul', clases: 'lavanda', media: 'agua', examenes: 'rosa'),
    Combinacion('Minimal', acento: 'limon', fondo: 'grafito', clases: 'arena', media: 'salvia', examenes: 'cielo'),
    Combinacion('Sakura', acento: 'rosa', fondo: 'sakura', clases: 'melocoton', media: 'menta', examenes: 'orquidea'),
    Combinacion('Otoño', acento: 'melocoton', fondo: 'otono', clases: 'coral', media: 'arena', examenes: 'salvia'),
    Combinacion('Desierto', acento: 'limon', fondo: 'desierto', clases: 'arena', media: 'coral', examenes: 'cielo'),
    Combinacion('Tinta', acento: 'cielo', fondo: 'tinta', clases: 'lavanda', media: 'agua', examenes: 'rosa'),
    Combinacion('Pradera', acento: 'lima', fondo: 'bosque', clases: 'menta', media: 'arena', examenes: 'cielo'),
    Combinacion('Uva', acento: 'orquidea', fondo: 'ciruela', clases: 'lavanda', media: 'rosa', examenes: 'agua'),
  ];

  // ---------- Valores por defecto ----------

  static const String acentoPorDefecto = 'lima';
  static const String fondoPorDefecto = 'carbon';
  static const String tarjetaClasesPorDefecto = 'melocoton';
  static const String tarjetaMediaPorDefecto = 'menta';
  static const String tarjetaExamenesPorDefecto = 'lavanda';

  // ---------- Búsquedas por id (si el id no existe, usa la primera opción) ----------

  static OpcionAcento acento(String id) =>
      acentos.firstWhere((o) => o.id == id, orElse: () => acentos.first);

  static OpcionFondo fondo(String id) =>
      fondos.firstWhere((o) => o.id == id, orElse: () => fondos.first);

  static OpcionTonal tonal(String id) =>
      tonales.firstWhere((o) => o.id == id, orElse: () => tonales.first);

  static OpcionColorAsignatura colorAsignatura(String id) => coloresAsignatura
      .firstWhere((o) => o.id == id, orElse: () => coloresAsignatura.first);
}

/// Cambia la luminosidad (en HSL) la [cantidad] indicada: positiva aclara, negativa oscurece.
Color aclarar(Color color, double cantidad) {
  final hsl = HSLColor.fromColor(color);
  return hsl.withLightness((hsl.lightness + cantidad).clamp(0.0, 1.0)).toColor();
}

/// Relación de contraste WCAG entre dos colores (de 1:1 a 21:1).
double contraste(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final claro = la > lb ? la : lb;
  final oscuro = la > lb ? lb : la;
  return (claro + 0.05) / (oscuro + 0.05);
}
