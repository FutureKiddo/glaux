import '../../core/formato.dart';
import 'modelos.dart';

/// "3 notas que cuentan igual" o "40 % con peso · 2 notas que cuentan igual".
String textoAbierta(DesgloseNotas d) {
  final iguales = d.iguales == 1 ? '1 nota que cuenta igual' : '${d.iguales} notas que cuentan igual';
  return d.fijas == 0 ? iguales : '${numero(d.pesoFijas, decimales: 0)} % con peso · $iguales';
}

/// Redondea hacia arriba a una décima: si necesitas 7,43, necesitas un 7,5
/// (con un 7,4 no llegarías).
double redondearArriba(double v) => (v * 10 - 1e-9).ceil() / 10;

enum EstadoObjetivo { sinObjetivo, conseguido, asegurado, posible, imposible, quedado }

EstadoObjetivo estadoObjetivo({double? media, double? necesaria, double? objetivo}) {
  if (objetivo == null || media == null) return EstadoObjetivo.sinObjetivo;
  if (necesaria == null) return media >= objetivo - 1e-9 ? EstadoObjetivo.conseguido : EstadoObjetivo.quedado;
  if (necesaria <= 0) return EstadoObjetivo.asegurado;
  if (necesaria > 10) return EstadoObjetivo.imposible;
  return EstadoObjetivo.posible;
}

/// Frase que explica cómo vas respecto a tu objetivo.
/// [curso]: true si "lo que queda" son evaluaciones enteras.
String? mensajeObjetivo({
  double? media,
  double? necesaria,
  double? maxima,
  double? objetivo,
  bool curso = false,
  bool proximoExamen = false,
}) {
  if (media == null) return null;
  final queda = curso ? 'en las evaluaciones que quedan' : 'en lo que queda';
  // Notas que valen lo mismo: lo que cuenta es el próximo examen.
  if (proximoExamen) {
    return switch (estadoObjetivo(media: media, necesaria: necesaria, objetivo: objetivo)) {
      EstadoObjetivo.sinObjetivo => 'Fija tu objetivo para saber qué nota necesitas.',
      EstadoObjetivo.asegurado || EstadoObjetivo.conseguido =>
        'Vas por encima de tu objetivo: aunque el próximo examen salga mal, sigues llegando.',
      EstadoObjetivo.imposible =>
        'Con un 10 en el próximo examen te quedarías en un ${numero(maxima ?? 10)}: '
            'para tu objetivo harán falta varios exámenes buenos.',
      EstadoObjetivo.posible => 'Necesitas un ${numero(redondearArriba(necesaria!))} en el próximo examen.',
      EstadoObjetivo.quedado => 'Te has quedado a ${numero(objetivo! - media)} de tu objetivo.',
    };
  }
  return switch (estadoObjetivo(media: media, necesaria: necesaria, objetivo: objetivo)) {
    EstadoObjetivo.sinObjetivo => 'Fija tu objetivo para saber qué nota necesitas.',
    EstadoObjetivo.conseguido => 'Objetivo conseguido.',
    EstadoObjetivo.quedado => 'Te has quedado a ${numero(objetivo! - media)} de tu objetivo.',
    EstadoObjetivo.asegurado => 'Objetivo asegurado: lo tienes pase lo que pase.',
    EstadoObjetivo.imposible =>
      'Ni con dieces llegas a tu objetivo: como mucho, un ${numero(maxima ?? 10)}.',
    EstadoObjetivo.posible => 'Necesitas un ${numero(redondearArriba(necesaria!))} de media $queda.',
  };
}
