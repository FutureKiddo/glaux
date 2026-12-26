// Datos propios de la sección Asignaturas.

/// Una entrada del diario de clase: lo que se dio en una clase de una asignatura
/// ("Tema 4: leyes de Newton, ejercicios 3 a 7").
class EntradaClase {
  const EntradaClase({required this.id, required this.asignaturaId, required this.fecha, required this.texto});

  final String id;
  final String asignaturaId;

  /// El día de la clase (sin hora).
  final DateTime fecha;
  final String texto;

  EntradaClase copyWith({DateTime? fecha, String? texto}) =>
      EntradaClase(id: id, asignaturaId: asignaturaId, fecha: fecha ?? this.fecha, texto: texto ?? this.texto);
}
