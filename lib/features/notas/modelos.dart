// Notas y todos los cálculos de medias. Son funciones "puras" (sin pantallas),
// así se pueden comprobar con tests: test/notas_test.dart.
import 'dart:math' as math;

/// Bachillerato tiene 3 evaluaciones (trimestres).
const int kEvaluaciones = 3;

/// Una nota con su peso dentro de su evaluación.
class Nota {
  const Nota({
    required this.id,
    required this.asignaturaId,
    required this.descripcion,
    required this.valor,
    required this.peso,
    this.evaluacion = 1,
    this.fecha,
  });

  final String id;
  final String asignaturaId;
  final String descripcion;

  /// De 0 a 10.
  final double valor;

  /// Porcentaje dentro de la evaluación (40 = 40 %).
  /// 0 = "vale lo mismo que las demás" (no se sabe cuánto cuenta exactamente).
  final double peso;

  /// Vale lo mismo que las demás notas sin peso.
  bool get sinPeso => peso <= 0;

  /// 1, 2 o 3.
  final int evaluacion;
  final DateTime? fecha;
}

/// Evaluación que toca según la fecha: sept–dic 1.ª, ene–mar 2.ª, abr–ago 3.ª.
int evaluacionPorFecha(DateTime d) {
  if (d.month >= 9) return 1;
  if (d.month <= 3) return 2;
  return 3;
}

/// Cómo cuentan las notas de una asignatura en una evaluación:
///  - Las que tienen peso (40 %) cuentan su porcentaje.
///  - Las que "valen lo mismo" (sin peso) cuentan igual entre ellas y se
///    reparten lo que dejan las de peso (si todas son así: media de toda la vida).
/// Con notas sin peso, la evaluación sigue "abierta": puede haber más exámenes
/// que valgan lo mismo, así que lo que se calcula es el próximo examen.
class DesgloseNotas {
  DesgloseNotas(Iterable<Nota> notas) {
    for (final n in notas) {
      if (n.sinPeso) {
        sumaIguales += n.valor;
        iguales++;
      } else {
        sumaFijas += n.valor * n.peso;
        pesoFijas += n.peso;
        fijas++;
      }
    }
  }

  double sumaFijas = 0;
  double pesoFijas = 0;
  int fijas = 0;
  double sumaIguales = 0;
  int iguales = 0;

  /// Hay notas que valen lo mismo: pueden venir más exámenes así.
  bool get abierta => iguales > 0;

  double get mediaIguales => iguales == 0 ? 0 : sumaIguales / iguales;

  /// Lo que cuentan, juntas, las notas sin peso: lo que no tienen las de peso
  /// (si las de peso ya llegan al 100 %, cada una como una de peso normal).
  double get bloque {
    if (!abierta) return 0;
    if (pesoFijas < 100) return 100 - pesoFijas;
    return pesoFijas / fijas * iguales;
  }

  double get suma => sumaFijas + mediaIguales * bloque;
  double get peso => pesoFijas + bloque;
  double? get media => peso == 0 ? null : suma / peso;

  /// La media si el próximo examen (que vale lo mismo que los demás) sale [nota].
  double conOtra(double nota) {
    final b = abierta ? bloque : (pesoFijas < 100 ? 100 - pesoFijas : 100);
    final nuevas = (sumaIguales + nota) / (iguales + 1);
    return (sumaFijas + nuevas * b) / (pesoFijas + b);
  }

  /// Nota que hace falta en el próximo examen para llegar a [objetivo].
  double necesariaProximo(double objetivo) {
    final base = conOtra(0);
    final porPunto = conOtra(1) - base;
    return porPunto <= 0 ? 0 : (objetivo - base) / porPunto;
  }
}

/// Media de unas notas: cada una cuenta según su peso (las sin peso, lo mismo).
/// Si los pesos aún no suman 100 %, es la media de lo evaluado hasta ahora.
double? mediaPonderada(Iterable<Nota> notas) => DesgloseNotas(notas).media;

/// Media de cada asignatura: { asignaturaId: media }.
Map<String, double> mediasPorAsignatura(Iterable<Nota> notas) {
  final porAsignatura = <String, List<Nota>>{};
  for (final n in notas) {
    porAsignatura.putIfAbsent(n.asignaturaId, () => []).add(n);
  }
  return {
    // El "?" omite las asignaturas cuya media no se puede calcular.
    for (final e in porAsignatura.entries) e.key: ?mediaPonderada(e.value),
  };
}

/// Media general: la media de las medias de cada asignatura.
double? mediaGeneral(Iterable<Nota> notas) {
  final medias = mediasPorAsignatura(notas).values;
  if (medias.isEmpty) return null;
  return medias.reduce((a, b) => a + b) / medias.length;
}

/// Nota que hace falta en lo que queda por evaluar para acabar con [objetivo].
///   media final = (lo que llevas + nota × % que queda) / 100
/// Devuelve null si ya no queda nada por evaluar.
double? notaNecesaria({required double sumaPonderada, required double pesoEvaluado, required double objetivo}) {
  final queda = 100 - pesoEvaluado;
  if (queda <= 0) return null;
  return (objetivo * 100 - sumaPonderada) / queda;
}

/// Media que tendrías si sacas [nota] en algo que vale [peso] %.
/// (Para el simulador "¿y si saco un 7 en el examen que queda?".)
double mediaSiSaco({
  required double sumaPonderada,
  required double pesoEvaluado,
  required double nota,
  required double peso,
}) {
  final total = pesoEvaluado + peso;
  return total == 0 ? nota : (sumaPonderada + nota * peso) / total;
}

/// Cómo va una asignatura (en una evaluación o en el curso).
class ResultadoAsignatura {
  const ResultadoAsignatura({
    required this.asignaturaId,
    required this.media,
    required this.progreso,
    required this.necesaria,
    required this.maxima,
    this.sumaPonderada = 0,
    this.pesoEvaluado = 0,
    this.numNotas = 0,
    this.desglose,
  });

  final String asignaturaId;

  /// Media de lo evaluado hasta ahora.
  final double? media;

  /// Cuánto está ya evaluado, de 0 a 1 (60 % → 0,6; 2 de 3 evaluaciones → 0,67).
  final double progreso;

  /// Nota necesaria en lo que queda para el objetivo (null: no queda nada o no hay objetivo).
  final double? necesaria;

  /// Media máxima posible sacando un 10 en todo lo que queda.
  final double? maxima;
  final double sumaPonderada;
  final double pesoEvaluado;
  final int numNotas;

  /// Cómo cuentan sus notas (solo en una evaluación).
  final DesgloseNotas? desglose;

  /// Tiene notas que valen lo mismo: "necesaria" es para el próximo examen.
  bool get abierta => desglose?.abierta ?? false;
}

/// Resumen de una evaluación o del curso: cada asignatura y la media general.
class ResumenNotas {
  const ResumenNotas({
    required this.asignaturas,
    required this.media,
    required this.necesaria,
    required this.maxima,
  });

  final Map<String, ResultadoAsignatura> asignaturas;

  /// Media general (media de las medias de cada asignatura).
  final double? media;

  /// Nota media que necesitas en todo lo que queda para llegar al objetivo.
  final double? necesaria;

  /// Media general máxima posible (sacando un 10 en todo lo que queda).
  final double? maxima;

  static const vacio = ResumenNotas(asignaturas: {}, media: null, necesaria: null, maxima: null);
}

/// Resumen de UNA evaluación: los pesos de cada asignatura suman hasta 100 %.
ResumenNotas resumirEvaluacion(Iterable<Nota> notas, {double? objetivo}) {
  final porAsignatura = <String, List<Nota>>{};
  for (final n in notas) {
    porAsignatura.putIfAbsent(n.asignaturaId, () => []).add(n);
  }
  final resultados = <String, ResultadoAsignatura>{};
  var sumaTotal = 0.0;
  var quedaTotal = 0.0;
  var maximaTotal = 0.0;
  for (final e in porAsignatura.entries) {
    final d = DesgloseNotas(e.value);
    final suma = d.suma;
    final peso = d.peso;
    // Con notas que valen lo mismo no se sabe lo que queda: se mira el próximo examen.
    final queda = d.abierta ? 0.0 : math.max(0.0, 100 - peso);
    sumaTotal += d.abierta ? (d.media ?? 0) * 100 : suma;
    quedaTotal += queda;
    final maxima = d.abierta
        ? d.conOtra(10)
        : peso >= 100
            ? suma / peso
            : (suma + 10 * queda) / 100;
    maximaTotal += maxima;
    resultados[e.key] = ResultadoAsignatura(
      asignaturaId: e.key,
      media: d.media,
      progreso: d.abierta ? 1.0 : (peso / 100).clamp(0.0, 1.0),
      necesaria: objetivo == null
          ? null
          : d.abierta
              ? d.necesariaProximo(objetivo)
              : notaNecesaria(sumaPonderada: suma, pesoEvaluado: peso, objetivo: objetivo),
      maxima: maxima,
      sumaPonderada: suma,
      pesoEvaluado: peso,
      numNotas: e.value.length,
      desglose: d,
    );
  }
  final medias = [for (final r in resultados.values) ?r.media];
  final n = resultados.length;
  return ResumenNotas(
    asignaturas: resultados,
    media: medias.isEmpty ? null : medias.reduce((a, b) => a + b) / medias.length,
    // Misma nota en todo lo que queda de todas las asignaturas para que la media general llegue.
    necesaria: objetivo == null || quedaTotal == 0 || n == 0 ? null : (n * objetivo * 100 - sumaTotal) / quedaTotal,
    maxima: n == 0 ? null : maximaTotal / n,
  );
}

/// Resumen del CURSO: la nota de cada asignatura es la media de sus evaluaciones.
ResumenNotas resumirCurso(Iterable<Nota> notas, {double? objetivo}) {
  // Media de cada asignatura en cada evaluación.
  final porEvaluacion = <int, Map<String, double>>{
    for (var ev = 1; ev <= kEvaluaciones; ev++) ev: mediasPorAsignatura(notas.where((n) => n.evaluacion == ev)),
  };
  final ids = {for (final m in porEvaluacion.values) ...m.keys};
  final resultados = <String, ResultadoAsignatura>{};
  var sumaTotal = 0.0;
  var quedanTotal = 0;
  for (final id in ids) {
    final medias = [for (final m in porEvaluacion.values) ?m[id]];
    final suma = medias.fold(0.0, (s, m) => s + m);
    final quedan = math.max(0, kEvaluaciones - medias.length);
    sumaTotal += suma;
    quedanTotal += quedan;
    resultados[id] = ResultadoAsignatura(
      asignaturaId: id,
      media: suma / medias.length,
      progreso: medias.length / kEvaluaciones,
      // Media que necesitas en las evaluaciones que quedan.
      necesaria: objetivo == null || quedan == 0 ? null : (kEvaluaciones * objetivo - suma) / quedan,
      maxima: (suma + 10 * quedan) / kEvaluaciones,
      numNotas: notas.where((n) => n.asignaturaId == id).length,
    );
  }
  final medias = [for (final r in resultados.values) ?r.media];
  final n = resultados.length;
  return ResumenNotas(
    asignaturas: resultados,
    media: medias.isEmpty ? null : medias.reduce((a, b) => a + b) / medias.length,
    necesaria: objetivo == null || quedanTotal == 0 ? null : (n * kEvaluaciones * objetivo - sumaTotal) / quedanTotal,
    maxima: n == 0 ? null : resultados.values.fold(0.0, (s, r) => s + r.maxima!) / n,
  );
}
