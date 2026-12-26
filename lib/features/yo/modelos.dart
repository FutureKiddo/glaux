import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import '../../comunes/pasos.dart';

export '../../comunes/pasos.dart';

/// Cómo te sentiste un día (para el diario).
enum Animo {
  muyMal(1, 'Fatal', Symbols.sentiment_very_dissatisfied_rounded),
  mal(2, 'Mal', Symbols.sentiment_dissatisfied_rounded),
  normal(3, 'Normal', Symbols.sentiment_neutral_rounded),
  bien(4, 'Bien', Symbols.sentiment_satisfied_rounded),
  genial(5, 'Genial', Symbols.sentiment_very_satisfied_rounded);

  const Animo(this.valor, this.nombre, this.icono);
  final int valor;
  final String nombre;
  final IconData icono;

  static Animo? desde(int? valor) => values.where((a) => a.valor == valor).firstOrNull;
}

class EntradaDiario {
  const EntradaDiario({required this.id, required this.fecha, required this.texto, this.animo});

  final String id;
  final DateTime fecha;
  final String texto;
  final Animo? animo;
}

enum EstadoLibro {
  leyendo('Leyendo'),
  terminado('Terminados'),
  pendiente('Quiero leer');

  const EstadoLibro(this.nombre);
  final String nombre;

  static EstadoLibro desde(String n) => values.where((e) => e.name == n).firstOrNull ?? EstadoLibro.pendiente;
}

class Libro {
  const Libro({
    required this.id,
    required this.titulo,
    required this.estado,
    this.autor,
    this.paginas,
    this.pagina = 0,
    this.valoracion,
    this.notas,
    this.inicio,
    this.fin,
  });

  final String id;
  final String titulo;
  final String? autor;
  final EstadoLibro estado;
  final int? paginas;

  /// Página por la que vas.
  final int pagina;

  /// 1 … 5 estrellas.
  final int? valoracion;
  final String? notas;
  final DateTime? inicio;
  final DateTime? fin;

  /// De 0 a 1 (null si no sabes cuántas páginas tiene).
  double? get progreso {
    final total = paginas;
    if (estado == EstadoLibro.terminado) return 1;
    if (total == null || total <= 0) return null;
    return (pagina / total).clamp(0.0, 1.0);
  }

  Libro copyWith({
    String? titulo,
    String? Function()? autor,
    EstadoLibro? estado,
    int? Function()? paginas,
    int? pagina,
    int? Function()? valoracion,
    String? Function()? notas,
    DateTime? Function()? inicio,
    DateTime? Function()? fin,
  }) =>
      Libro(
        id: id,
        titulo: titulo ?? this.titulo,
        autor: autor != null ? autor() : this.autor,
        estado: estado ?? this.estado,
        paginas: paginas != null ? paginas() : this.paginas,
        pagina: pagina ?? this.pagina,
        valoracion: valoracion != null ? valoracion() : this.valoracion,
        notas: notas != null ? notas() : this.notas,
        inicio: inicio != null ? inicio() : this.inicio,
        fin: fin != null ? fin() : this.fin,
      );
}

/// Un paso de una meta (es el mismo [Paso] que usan las subtareas).
typedef PasoMeta = Paso;

class Meta {
  const Meta({
    required this.id,
    required this.titulo,
    this.descripcion,
    this.fechaLimite,
    this.conseguida = false,
    this.pasos = const [],
  });

  final String id;
  final String titulo;
  final String? descripcion;
  final DateTime? fechaLimite;
  final bool conseguida;
  final List<PasoMeta> pasos;

  /// De 0 a 1 según los pasos hechos (1 si está conseguida).
  double get progreso {
    if (conseguida) return 1;
    if (pasos.isEmpty) return 0;
    return pasos.where((p) => p.hecho).length / pasos.length;
  }

  String pasosJson() => Paso.listaAJson(pasos);

  static List<PasoMeta> pasosDesde(String json) => Paso.listaDesde(json);

  Meta copyWith({
    String? titulo,
    String? Function()? descripcion,
    DateTime? Function()? fechaLimite,
    bool? conseguida,
    List<PasoMeta>? pasos,
  }) =>
      Meta(
        id: id,
        titulo: titulo ?? this.titulo,
        descripcion: descripcion != null ? descripcion() : this.descripcion,
        fechaLimite: fechaLimite != null ? fechaLimite() : this.fechaLimite,
        conseguida: conseguida ?? this.conseguida,
        pasos: pasos ?? this.pasos,
      );
}
