import 'package:intl/intl.dart';

/// Idioma y región: español de España.
const String kLocale = 'es_ES';

/// Quita la hora y deja solo el día (00:00).
DateTime soloFecha(DateTime d) => DateTime(d.year, d.month, d.day);

/// Días de calendario entre dos fechas (mañana = 1, ayer = -1).
/// Se calcula en UTC para que los cambios de hora no den un día de más o de menos.
int diasEntre(DateTime desde, DateTime hasta) {
  final a = DateTime.utc(desde.year, desde.month, desde.day);
  final b = DateTime.utc(hasta.year, hasta.month, hasta.day);
  return b.difference(a).inDays;
}

/// "martes, 13 de octubre"
String fechaLarga(DateTime d) => DateFormat("EEEE, d 'de' MMMM", kLocale).format(d);

/// "13 oct"
String fechaCorta(DateTime d) => DateFormat('d MMM', kLocale).format(d).replaceAll('.', '');

/// "lunes"
String nombreDia(DateTime d) => DateFormat('EEEE', kLocale).format(d);

/// Minutos desde medianoche → "8:30".
String hora(int minutos) => '${minutos ~/ 60}:${(minutos % 60).toString().padLeft(2, '0')}';

/// "1 tema", "3 temas" (el plural, si no es añadir una s: cuantos(2, 'día', 'días')).
/// El texto sin tildes ni diéresis (para comparar y buscar).
String sinTildes(String s) {
  const de = 'áàäâéèëêíìïîóòöôúùüûÁÀÄÂÉÈËÊÍÌÏÎÓÒÖÔÚÙÜÛ';
  const a = 'aaaaeeeeiiiioooouuuuAAAAEEEEIIIIOOOOUUUU';
  final b = StringBuffer();
  for (final ch in s.split('')) {
    final i = de.indexOf(ch);
    b.write(i < 0 ? ch : a[i]);
  }
  return b.toString();
}

/// Compara textos como una persona: sin mayúsculas ni tildes, y los números por su valor
/// ("Tema 2" va antes que "Tema 10").
int compararNatural(String a, String b) {
  final trozos = RegExp(r'(\d+)|(\D+)');
  final x = trozos.allMatches(sinTildes(a.toLowerCase())).toList();
  final y = trozos.allMatches(sinTildes(b.toLowerCase())).toList();
  for (var i = 0; i < x.length && i < y.length; i++) {
    final p = x[i][0]!;
    final q = y[i][0]!;
    final np = int.tryParse(p);
    final nq = int.tryParse(q);
    final r = np != null && nq != null ? np.compareTo(nq) : p.compareTo(q);
    if (r != 0) return r;
  }
  return x.length.compareTo(y.length);
}

String cuantos(int n, String uno, [String? varios]) => '$n ${n == 1 ? uno : varios ?? '${uno}s'}';

/// Nota o media con coma decimal: 7.8 → "7,8".
String numero(double valor, {int decimales = 1}) {
  final patron = decimales == 0 ? '0' : '0.${'0' * decimales}';
  return NumberFormat(patron, kLocale).format(valor);
}

/// "hoy", "mañana", "en 3 días", "hace 2 días".
String cuandoEs(int dias) {
  if (dias == 0) return 'hoy';
  if (dias == 1) return 'mañana';
  if (dias == -1) return 'ayer';
  if (dias > 1) return 'en $dias días';
  return 'hace ${-dias} días';
}

/// Fecha de una tarea vista desde hoy: "hoy", "mañana", "el jueves" (esta
/// semana), "lun 19 oct" (más adelante) o "hace 2 días".
String fechaRelativa(DateTime fecha, DateTime hoy) {
  final dias = diasEntre(hoy, fecha);
  if (dias >= -1 && dias <= 1) return cuandoEs(dias);
  if (dias < 0) return cuandoEs(dias);
  if (dias < 7) return 'el ${nombreDia(fecha)}';
  return DateFormat('EEE d MMM', kLocale).format(fecha).replaceAll('.', '');
}

/// Primera letra en mayúscula: "martes" → "Martes".
String capitalizar(String texto) =>
    texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);
