import 'dart:convert';

/// Un recreo: después de qué clase va y cuánto dura.
class RecreoJornada {
  const RecreoJornada({required this.despuesDeClase, required this.duracion});

  /// 1 = después de la primera clase.
  final int despuesDeClase;

  /// Minutos.
  final int duracion;

  Map<String, Object> toJson() => {'despues': despuesDeClase, 'duracion': duracion};

  static RecreoJornada fromJson(Map<String, dynamic> j) =>
      RecreoJornada(despuesDeClase: j['despues'] as int, duracion: j['duracion'] as int);
}

/// Un hueco del horario: una clase o un recreo, con su hora de inicio y fin.
class Franja {
  const Franja({required this.inicio, required this.fin, this.clase});

  final int inicio;
  final int fin;

  /// Número de clase (0 = la primera). null si es un recreo.
  final int? clase;

  bool get esRecreo => clase == null;
}

/// Las horas de un día de clase: entrada, duración de las clases, cuántas hay
/// y los recreos. Con esto se calculan las horas de cada clase.
class HorasDia {
  const HorasDia({
    required this.entrada,
    required this.duracionClase,
    required this.numClases,
    required this.recreos,
  });

  /// Minutos desde medianoche (8:30 → 510).
  final int entrada;
  final int duracionClase;
  final int numClases;
  final List<RecreoJornada> recreos;

  /// Todas las franjas del día en orden (clases y recreos).
  List<Franja> franjas() {
    final lista = <Franja>[];
    var t = entrada;
    for (var i = 0; i < numClases; i++) {
      lista.add(Franja(inicio: t, fin: t + duracionClase, clase: i));
      t += duracionClase;
      for (final r in recreos.where((r) => r.despuesDeClase == i + 1)) {
        if (i + 1 < numClases) {
          lista.add(Franja(inicio: t, fin: t + r.duracion));
          t += r.duracion;
        }
      }
    }
    return lista;
  }

  /// Solo las clases (sin recreos).
  List<Franja> get clases => franjas().where((f) => !f.esRecreo).toList();

  int get salida => franjas().isEmpty ? entrada : franjas().last.fin;

  HorasDia copyWith({int? entrada, int? duracionClase, int? numClases, List<RecreoJornada>? recreos}) => HorasDia(
        entrada: entrada ?? this.entrada,
        duracionClase: duracionClase ?? this.duracionClase,
        numClases: numClases ?? this.numClases,
        recreos: recreos ?? this.recreos,
      );

  Map<String, Object> toJson() => {
        'entrada': entrada,
        'duracionClase': duracionClase,
        'numClases': numClases,
        'recreos': [for (final r in recreos) r.toJson()],
      };

  static HorasDia fromJson(Map<String, dynamic> j) => HorasDia(
        entrada: j['entrada'] as int,
        duracionClase: j['duracionClase'] as int,
        numClases: j['numClases'] as int,
        recreos: [
          for (final r in j['recreos'] as List) RecreoJornada.fromJson(r as Map<String, dynamic>),
        ],
      );
}

/// Cómo son los días de clase: las horas normales, qué días hay clase y los
/// días que tienen otro horario (por ejemplo, los martes con clases más cortas).
class Jornada {
  const Jornada({
    this.entrada = 8 * 60 + 30,
    this.duracionClase = 55,
    this.numClases = 6,
    this.recreos = const [RecreoJornada(despuesDeClase: 3, duracion: 30)],
    this.diasLectivos = const {1, 2, 3, 4, 5},
    this.especiales = const {},
  });

  // ---- Horario normal (el de los días que no tienen uno especial) ----

  /// Minutos desde medianoche (8:30 → 510).
  final int entrada;
  final int duracionClase;
  final int numClases;
  final List<RecreoJornada> recreos;

  /// 1 = lunes … 7 = domingo.
  final Set<int> diasLectivos;

  /// Días con otro horario: { día de la semana (1 = lunes): sus horas }.
  final Map<int, HorasDia> especiales;

  /// Las horas normales.
  HorasDia get normal =>
      HorasDia(entrada: entrada, duracionClase: duracionClase, numClases: numClases, recreos: recreos);

  /// Las horas de ese día de la semana (las especiales, si las tiene).
  HorasDia horasDe(int dia) => especiales[dia] ?? normal;

  bool esEspecial(int dia) => especiales.containsKey(dia);

  /// Las franjas (clases y recreos) de ese día, o las normales si no se dice el día.
  List<Franja> franjas([int? dia]) => (dia == null ? normal : horasDe(dia)).franjas();

  /// Solo las clases del horario normal.
  List<Franja> get clases => normal.clases;

  int get salida => normal.salida;

  /// Cambia las horas normales.
  Jornada conNormal(HorasDia h) => copyWith(
        entrada: h.entrada,
        duracionClase: h.duracionClase,
        numClases: h.numClases,
        recreos: h.recreos,
      );

  /// Pone (o quita, con null) un horario especial para ese día.
  Jornada conEspecial(int dia, HorasDia? horas) => copyWith(
        especiales: {
          for (final e in especiales.entries)
            if (e.key != dia) e.key: e.value,
          dia: ?horas,
        },
      );

  Jornada copyWith({
    int? entrada,
    int? duracionClase,
    int? numClases,
    List<RecreoJornada>? recreos,
    Set<int>? diasLectivos,
    Map<int, HorasDia>? especiales,
  }) {
    return Jornada(
      entrada: entrada ?? this.entrada,
      duracionClase: duracionClase ?? this.duracionClase,
      numClases: numClases ?? this.numClases,
      recreos: recreos ?? this.recreos,
      diasLectivos: diasLectivos ?? this.diasLectivos,
      especiales: especiales ?? this.especiales,
    );
  }

  String toJson() => jsonEncode({
        ...normal.toJson(),
        'dias': diasLectivos.toList()..sort(),
        'especiales': {for (final e in especiales.entries) '${e.key}': e.value.toJson()},
      });

  static Jornada fromJson(String texto) {
    final j = jsonDecode(texto) as Map<String, dynamic>;
    final normal = HorasDia.fromJson(j);
    final especiales = j['especiales'];
    return Jornada(
      entrada: normal.entrada,
      duracionClase: normal.duracionClase,
      numClases: normal.numClases,
      recreos: normal.recreos,
      diasLectivos: {for (final d in j['dias'] as List) d as int},
      especiales: {
        if (especiales is Map)
          for (final e in especiales.entries)
            int.parse('${e.key}'): HorasDia.fromJson(e.value as Map<String, dynamic>),
      },
    );
  }
}
