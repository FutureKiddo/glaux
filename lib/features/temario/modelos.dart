// Temario de cada asignatura y repaso espaciado.
//
// Repaso espaciado: lo que se repasa al día siguiente, a los 3 días y a la
// semana de estudiarlo se olvida mucho menos. Al marcar un tema como
// "estudiado", la app calcula cuándo toca cada repaso y te lo recuerda.
import '../../core/formato.dart';

enum EstadoTema {
  pendiente('Sin empezar'),
  estudiado('Estudiado'),
  repasado('Repasado');

  const EstadoTema(this.nombre);
  final String nombre;

  static EstadoTema desde(String n) => values.where((e) => e.name == n).firstOrNull ?? pendiente;
}

class Tema {
  const Tema({
    required this.id,
    required this.asignaturaId,
    required this.titulo,
    this.carpetaId,
    this.orden = 0,
    this.estado = EstadoTema.pendiente,
    this.estudiadoEn,
    this.repasosHechos = 0,
    this.proximoRepaso,
  });

  /// Días después de estudiarlo en que toca cada repaso.
  static const diasRepaso = [1, 3, 7];

  final String id;
  final String asignaturaId;

  /// Bloque o carpeta donde está (null = suelto en la asignatura).
  final String? carpetaId;
  final String titulo;
  final int orden;
  final EstadoTema estado;
  final DateTime? estudiadoEn;
  final int repasosHechos;
  final DateTime? proximoRepaso;

  /// ¿Toca repasarlo hoy (o se quedó atrasado)?
  bool tocaRepasar(DateTime hoy) => proximoRepaso != null && !proximoRepaso!.isAfter(soloFecha(hoy));

  /// "1.er repaso", "2.º repaso", "3.er repaso".
  String get siguienteRepaso => switch (repasosHechos) {
        0 => '1.er repaso',
        1 => '2.º repaso',
        _ => '3.er repaso',
      };

  /// Lo has estudiado hoy: empiezan los repasos.
  Tema marcarEstudiado(DateTime hoy) {
    final dia = soloFecha(hoy);
    return _con(
      estado: EstadoTema.estudiado,
      estudiadoEn: dia,
      repasosHechos: 0,
      proximoRepaso: DateTime(dia.year, dia.month, dia.day + diasRepaso.first),
    );
  }

  /// Has hecho el repaso que tocaba. Tras el último, el tema queda "repasado".
  Tema registrarRepaso(DateTime hoy) {
    final dia = soloFecha(hoy);
    final hechos = repasosHechos + 1;
    if (hechos >= diasRepaso.length) {
      return _con(estado: EstadoTema.repasado, repasosHechos: hechos, proximoRepaso: null);
    }
    // El siguiente, contando desde el día que lo estudiaste (y nunca antes de mañana).
    final base = estudiadoEn ?? dia;
    var proximo = DateTime(base.year, base.month, base.day + diasRepaso[hechos]);
    final manana = DateTime(dia.year, dia.month, dia.day + 1);
    if (proximo.isBefore(manana)) proximo = manana;
    return _con(repasosHechos: hechos, proximoRepaso: proximo);
  }

  /// Vuelve a "sin empezar" (sin repasos).
  Tema reiniciar() => _con(estado: EstadoTema.pendiente, estudiadoEn: null, repasosHechos: 0, proximoRepaso: null);

  /// Lo das por dominado sin más repasos.
  Tema marcarRepasado(DateTime hoy) => _con(
        estado: EstadoTema.repasado,
        estudiadoEn: estudiadoEn ?? soloFecha(hoy),
        proximoRepaso: null,
      );

  Tema conTitulo(String titulo) => Tema(
        id: id,
        asignaturaId: asignaturaId,
        carpetaId: carpetaId,
        titulo: titulo,
        orden: orden,
        estado: estado,
        estudiadoEn: estudiadoEn,
        repasosHechos: repasosHechos,
        proximoRepaso: proximoRepaso,
      );

  Tema _con({
    EstadoTema? estado,
    Object? estudiadoEn = _igual,
    int? repasosHechos,
    Object? proximoRepaso = _igual,
  }) =>
      Tema(
        id: id,
        asignaturaId: asignaturaId,
        carpetaId: carpetaId,
        titulo: titulo,
        orden: orden,
        estado: estado ?? this.estado,
        estudiadoEn: identical(estudiadoEn, _igual) ? this.estudiadoEn : estudiadoEn as DateTime?,
        repasosHechos: repasosHechos ?? this.repasosHechos,
        proximoRepaso: identical(proximoRepaso, _igual) ? this.proximoRepaso : proximoRepaso as DateTime?,
      );
}

/// Lo mismo, en otra asignatura o carpeta (o en otro puesto de la lista).
extension TemaMovido on Tema {
  Tema conOrden(int orden) => Tema(
        id: id,
        asignaturaId: asignaturaId,
        carpetaId: carpetaId,
        titulo: titulo,
        orden: orden,
        estado: estado,
        estudiadoEn: estudiadoEn,
        repasosHechos: repasosHechos,
        proximoRepaso: proximoRepaso,
      );

  Tema movidoA({required String asignaturaId, String? carpetaId}) => Tema(
        id: id,
        asignaturaId: asignaturaId,
        carpetaId: carpetaId,
        titulo: titulo,
        orden: orden,
        estado: estado,
        estudiadoEn: estudiadoEn,
        repasosHechos: repasosHechos,
        proximoRepaso: proximoRepaso,
      );
}

const _igual = Object();

/// Cómo va el temario de una asignatura.
class ProgresoTemario {
  const ProgresoTemario({required this.total, required this.estudiados, required this.repasados});

  final int total;

  /// Estudiados (incluye los ya repasados).
  final int estudiados;
  final int repasados;

  double get fraccion => total == 0 ? 0 : estudiados / total;

  static ProgresoTemario de(Iterable<Tema> temas) => ProgresoTemario(
        total: temas.length,
        estudiados: temas.where((t) => t.estado != EstadoTema.pendiente).length,
        repasados: temas.where((t) => t.estado == EstadoTema.repasado).length,
      );
}

/// Convierte lo escrito en el cuadro de "añadir temas" en títulos: uno por
/// línea, sin viñetas ni líneas vacías.
List<String> titulosDesdeTexto(String texto) => [
      for (final l in texto.split('\n'))
        if (l.trim().replaceFirst(RegExp(r'^[-•*·]\s*'), '').trim().isNotEmpty)
          l.trim().replaceFirst(RegExp(r'^[-•*·]\s*'), '').trim(),
    ];
