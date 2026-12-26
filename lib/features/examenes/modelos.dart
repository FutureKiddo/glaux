import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/pasos.dart';

/// Tipos de cosas pendientes (los recordatorios de clase mezclan de todo).
enum TipoTarea {
  examen('Examen', 'Exámenes', Symbols.quiz_rounded),
  entrega('Entrega', 'Entregas', Symbols.assignment_turned_in_rounded),
  tarea('Tarea', 'Tareas', Symbols.edit_note_rounded),
  estudio('Estudiar', 'Estudiar', Symbols.menu_book_rounded),
  otro('Recordatorio', 'Recordatorios', Symbols.push_pin_rounded);

  const TipoTarea(this.nombre, this.plural, this.icono);
  final String nombre;
  final String plural;
  final IconData icono;

  /// Examen y estudio se preparan con el Pomodoro.
  bool get conPomodoro => this == examen || this == estudio;

  static TipoTarea desde(String nombre) =>
      values.where((t) => t.name == nombre).firstOrNull ?? TipoTarea.tarea;
}

/// Algo pendiente: un examen, una entrega, deberes, estudiar o un recordatorio.
class Tarea {
  const Tarea({
    required this.id,
    required this.tipo,
    required this.titulo,
    this.asignaturaId,
    this.detalle,
    this.fecha,
    this.hecha = false,
    this.origen = 'manual',
    this.pasos = const [],
    this.sensacion,
    this.notaEsperada,
    this.notaReal,
  });

  final String id;
  final TipoTarea tipo;
  final String titulo;
  final String? asignaturaId;
  final String? detalle;

  /// Solo importa el día. Puede no tener fecha.
  final DateTime? fecha;
  final bool hecha;

  /// 'manual' o 'whatsapp' (pegada desde un mensaje).
  final String origen;

  /// Subtareas (p. ej. trabajo de Física → buscar información, redactar, imprimir).
  final List<Paso> pasos;

  /// Tras el examen: qué tal te ha salido (1 = fatal … 5 = genial).
  final int? sensacion;

  /// La nota que crees que vas a sacar y la que has sacado.
  final double? notaEsperada;
  final double? notaReal;

  Tarea copyWith({
    TipoTarea? tipo,
    String? titulo,
    String? Function()? asignaturaId,
    String? Function()? detalle,
    DateTime? Function()? fecha,
    bool? hecha,
    List<Paso>? pasos,
    int? Function()? sensacion,
    double? Function()? notaEsperada,
    double? Function()? notaReal,
  }) {
    return Tarea(
      id: id,
      tipo: tipo ?? this.tipo,
      titulo: titulo ?? this.titulo,
      asignaturaId: asignaturaId != null ? asignaturaId() : this.asignaturaId,
      detalle: detalle != null ? detalle() : this.detalle,
      fecha: fecha != null ? fecha() : this.fecha,
      hecha: hecha ?? this.hecha,
      origen: origen,
      pasos: pasos ?? this.pasos,
      sensacion: sensacion != null ? sensacion() : this.sensacion,
      notaEsperada: notaEsperada != null ? notaEsperada() : this.notaEsperada,
      notaReal: notaReal != null ? notaReal() : this.notaReal,
    );
  }
}

/// Cuenta atrás especial configurable (por ejemplo, la EBAU).
class CuentaAtras {
  const CuentaAtras({required this.id, required this.nombre, required this.fecha});

  final String id;
  final String nombre;
  final DateTime fecha;
}
