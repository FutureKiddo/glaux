import 'dart:convert';

/// Un bloque de concentración terminado (para las estadísticas de estudio).
class SesionEstudio {
  const SesionEstudio({required this.id, required this.inicio, required this.minutos, this.asignaturaId});

  final String id;
  final String? asignaturaId;
  final DateTime inicio;
  final int minutos;
}

enum FasePomodoro {
  concentracion('Concentración'),
  descansoCorto('Descanso corto'),
  descansoLargo('Descanso largo');

  const FasePomodoro(this.nombre);
  final String nombre;

  bool get esDescanso => this != concentracion;
}

/// Tiempos del Pomodoro (configurables).
class AjustesPomodoro {
  const AjustesPomodoro({
    this.concentracion = 25,
    this.descansoCorto = 5,
    this.descansoLargo = 15,
    this.rondas = 4,
    this.autoContinuar = false,
    this.objetivoDiario = 60,
  });

  /// Minutos.
  final int concentracion;
  final int descansoCorto;
  final int descansoLargo;

  /// Bloques de concentración antes del descanso largo.
  final int rondas;

  /// Empezar la siguiente fase sola al acabar una.
  final bool autoContinuar;

  /// Minutos de estudio que quieres hacer cada día (0 = sin objetivo).
  final int objetivoDiario;

  Duration duracion(FasePomodoro f) => Duration(
        minutes: switch (f) {
          FasePomodoro.concentracion => concentracion,
          FasePomodoro.descansoCorto => descansoCorto,
          FasePomodoro.descansoLargo => descansoLargo,
        },
      );

  AjustesPomodoro copyWith({
    int? concentracion,
    int? descansoCorto,
    int? descansoLargo,
    int? rondas,
    bool? autoContinuar,
    int? objetivoDiario,
  }) =>
      AjustesPomodoro(
        concentracion: concentracion ?? this.concentracion,
        descansoCorto: descansoCorto ?? this.descansoCorto,
        descansoLargo: descansoLargo ?? this.descansoLargo,
        rondas: rondas ?? this.rondas,
        autoContinuar: autoContinuar ?? this.autoContinuar,
        objetivoDiario: objetivoDiario ?? this.objetivoDiario,
      );

  String toJson() => jsonEncode({
        'concentracion': concentracion,
        'descansoCorto': descansoCorto,
        'descansoLargo': descansoLargo,
        'rondas': rondas,
        'auto': autoContinuar,
        'objetivo': objetivoDiario,
      });

  static AjustesPomodoro fromJson(String texto) {
    final j = jsonDecode(texto) as Map<String, dynamic>;
    return AjustesPomodoro(
      concentracion: j['concentracion'] as int,
      descansoCorto: j['descansoCorto'] as int,
      descansoLargo: j['descansoLargo'] as int,
      rondas: j['rondas'] as int,
      autoContinuar: j['auto'] as bool,
      objetivoDiario: j['objetivo'] as int? ?? 60,
    );
  }
}

/// Estado del temporizador. Si está en marcha se guarda la HORA DE FIN (no los
/// segundos que quedan): así sigue siendo correcto aunque la app se cierre.
class EstadoPomodoro {
  const EstadoPomodoro({
    this.fase = FasePomodoro.concentracion,
    this.ronda = 1,
    this.fin,
    this.restante,
    this.asignaturaId,
    this.inicioFase,
    this.tareaId,
  });

  final FasePomodoro fase;

  /// Bloque de concentración actual (1 … rondas).
  final int ronda;

  /// Cuándo acaba la fase (solo si está en marcha).
  final DateTime? fin;

  /// Tiempo que queda (solo si está en pausa). null = fase sin empezar.
  final Duration? restante;
  final String? asignaturaId;

  /// Cuándo empezó la fase actual (para guardar la sesión de estudio).
  final DateTime? inicioFase;

  /// La tarea en la que estás (si empezaste el Pomodoro desde una).
  final String? tareaId;

  bool get enMarcha => fin != null;
  bool get enPausa => fin == null && restante != null;
  bool get sinEmpezar => fin == null && restante == null;

  /// Lo que queda ahora mismo.
  Duration queda(DateTime ahora, AjustesPomodoro ajustes) {
    if (fin != null) {
      final d = fin!.difference(ahora);
      return d.isNegative ? Duration.zero : d;
    }
    return restante ?? ajustes.duracion(fase);
  }

  EstadoPomodoro copyWith({
    FasePomodoro? fase,
    int? ronda,
    DateTime? Function()? fin,
    Duration? Function()? restante,
    String? Function()? asignaturaId,
    DateTime? Function()? inicioFase,
    String? Function()? tareaId,
  }) =>
      EstadoPomodoro(
        fase: fase ?? this.fase,
        ronda: ronda ?? this.ronda,
        fin: fin != null ? fin() : this.fin,
        restante: restante != null ? restante() : this.restante,
        asignaturaId: asignaturaId != null ? asignaturaId() : this.asignaturaId,
        inicioFase: inicioFase != null ? inicioFase() : this.inicioFase,
        tareaId: tareaId != null ? tareaId() : this.tareaId,
      );

  String toJson() => jsonEncode({
        'fase': fase.name,
        'ronda': ronda,
        'fin': fin?.toIso8601String(),
        'restante': restante?.inSeconds,
        'asignatura': asignaturaId,
        'inicio': inicioFase?.toIso8601String(),
        'tarea': tareaId,
      });

  static EstadoPomodoro fromJson(String texto) {
    final j = jsonDecode(texto) as Map<String, dynamic>;
    return EstadoPomodoro(
      fase: FasePomodoro.values.byName(j['fase'] as String),
      ronda: j['ronda'] as int,
      fin: j['fin'] == null ? null : DateTime.parse(j['fin'] as String),
      restante: j['restante'] == null ? null : Duration(seconds: j['restante'] as int),
      asignaturaId: j['asignatura'] as String?,
      inicioFase: j['inicio'] == null ? null : DateTime.parse(j['inicio'] as String),
      tareaId: j['tarea'] as String?,
    );
  }
}

/// Qué viene después de una fase.
(FasePomodoro, int) siguienteFase(FasePomodoro fase, int ronda, AjustesPomodoro a) {
  if (fase == FasePomodoro.concentracion) {
    return (ronda >= a.rondas ? FasePomodoro.descansoLargo : FasePomodoro.descansoCorto, ronda);
  }
  // Tras el descanso largo se vuelve a empezar la vuelta.
  return (FasePomodoro.concentracion, fase == FasePomodoro.descansoLargo ? 1 : ronda + 1);
}

/// Ideas para aprovechar los descansos (sin mirar el móvil).
const ideasDescanso = [
  ('agua', 'Bebe un vaso de agua: el cerebro también tiene sed.'),
  ('estirar', 'Ponte de pie y estira la espalda y los brazos hacia arriba.'),
  ('vista', 'Mira por la ventana algo lejano durante 20 segundos: descansa la vista.'),
  ('caminar', 'Date un paseo por casa o sube y baja unas escaleras.'),
  ('respirar', 'Respira hondo 5 veces: 4 segundos dentro, 6 fuera.'),
  ('cuello', 'Gira el cuello despacio hacia los dos lados.'),
  ('ventana', 'Abre la ventana un momento: aire fresco para seguir.'),
  ('fruta', 'Come algo ligero, como una pieza de fruta o unos frutos secos.'),
  ('manos', 'Abre y cierra las manos y mueve las muñecas.'),
  ('sentadillas', 'Haz 10 sentadillas para activar la circulación.'),
  ('ordenar', 'Ordena un poco la mesa para el siguiente bloque.'),
  ('repasar', 'Sin mirar los apuntes: ¿qué es lo más importante que acabas de estudiar?'),
];

/// La idea que toca en un descanso (cambia con cada bloque y cada día).
(String, String) ideaParaDescanso(int ronda, DateTime dia, {int salto = 0}) =>
    ideasDescanso[(dia.day * 3 + ronda + salto) % ideasDescanso.length];

