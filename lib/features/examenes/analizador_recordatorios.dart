// Convierte un mensaje de "RECORDATORIOS" (como los del grupo de clase de
// WhatsApp) en tareas: examen, entrega, deberes, estudiar o recordatorio,
// con su asignatura y su fecha.
//
// Funciona con reglas (sin internet ni inteligencia artificial de pago):
//  - separa los puntos "1. … 2. … 3. …" aunque vayan en la misma línea,
//  - reconoce palabras clave aunque tengan erratas ("exmane" → examen),
//  - busca tus asignaturas también abreviadas ("mates", "tecno", "fyq"...),
//  - entiende fechas: "mañana", "el lunes", "19 de octubre", "15/10"...
//  - y cambios: "el examen de física se pasa al jueves" (mueve la tarea que ya tienes).
// Siempre se revisa antes de guardar, así que si se equivoca se corrige a mano.
import '../../core/formato.dart';
import '../horario/modelos.dart';
import 'modelos.dart';

/// Una tarea encontrada en el mensaje (se puede editar antes de guardarla).
class RecordatorioDetectado {
  RecordatorioDetectado({
    required this.titulo,
    required this.tipo,
    required this.textoOriginal,
    this.asignaturaId,
    this.asignaturaSugerida,
    this.fecha,
    this.fechaSupuesta = false,
    this.detalle,
    this.esCambio = false,
    this.fechaAnterior,
  });

  String titulo;
  TipoTarea tipo;
  String? asignaturaId;

  /// Si el mensaje nombra una asignatura que aún no tienes (p. ej. "Tecnología").
  String? asignaturaSugerida;
  DateTime? fecha;

  /// La fecha no venía en el mensaje: se ha puesto el próximo día de clase.
  bool fechaSupuesta;
  String? detalle;
  final String textoOriginal;

  /// Es un cambio de fecha de algo que ya estaba ("se pasa al jueves").
  final bool esCambio;

  /// La fecha de antes, si el mensaje la dice ("el del martes se pasa al jueves").
  final DateTime? fechaAnterior;

  /// La tarea que ya tienes y que cambia de fecha (la busca la pantalla de revisar).
  String? tareaQueCambia;
}

/// Lo que se ha encontrado al analizar un texto pegado.
class ResultadoAnalisis {
  const ResultadoAnalisis(this.recordatorios, {this.fechaMensaje});

  final List<RecordatorioDetectado> recordatorios;

  /// Fecha del mensaje si venía en el texto copiado de WhatsApp ("[28/9/26, 21:03] ...").
  final DateTime? fechaMensaje;
}

/// Analiza el texto. [fechaMensaje] es el día en que se escribió (para
/// entender "mañana" o "el lunes"); si el texto trae la fecha de WhatsApp, se usa esa.
ResultadoAnalisis analizarRecordatorios(
  String texto, {
  required DateTime fechaMensaje,
  required List<Asignatura> asignaturas,
  bool Function(DateTime dia)? esDiaLectivo,
}) {
  final lectivo = esDiaLectivo ?? (DateTime d) => d.weekday <= DateTime.friday;
  final buscador = _BuscadorAsignaturas(asignaturas);
  final resultado = <RecordatorioDetectado>[];
  DateTime? fechaDeWhatsApp;

  for (final mensaje in _separarMensajes(texto.replaceAll('\r\n', '\n'))) {
    final base = soloFecha(mensaje.fecha ?? fechaMensaje);
    fechaDeWhatsApp ??= mensaje.fecha;
    var cuerpo = mensaje.texto.trim();

    // Quita "Nombre: " delante de RECORDATORIOS y la propia palabra.
    cuerpo = cuerpo.replaceFirst(
      RegExp(r'^[^\n:]{1,30}:\s*(?=recordatorio)', caseSensitive: false),
      '',
    );
    final cabecera = RegExp(r'^\s*recordatorios?\b([^\n]*?)(?=\s*\d{1,2}\s*[.)]\s|\n|$)', caseSensitive: false)
        .firstMatch(cuerpo);
    DateTime? fechaCabecera;
    if (cabecera != null) {
      // "RECORDATORIOS PARA MAÑANA:" → fecha para todos los puntos.
      fechaCabecera = _buscarFecha(cabecera.group(1)!, base)?.fecha;
      cuerpo = cuerpo.substring(cabecera.end);
    }
    cuerpo = cuerpo.replaceFirst(RegExp(r'^[\s:;.,\-–—]+'), '');

    for (final punto in _separarPuntos(cuerpo)) {
      final r = _analizarPunto(punto, base: base, buscador: buscador);
      if (r == null) continue;
      if (r.fecha == null && fechaCabecera != null) r.fecha = fechaCabecera;
      if (r.fecha == null && r.tipo != TipoTarea.examen) {
        r.fecha = _siguienteDiaLectivo(base, lectivo);
        r.fechaSupuesta = true;
      }
      resultado.add(r);
    }
  }
  return ResultadoAnalisis(resultado, fechaMensaje: fechaDeWhatsApp);
}

// ============================================================================
// Mensajes y puntos
// ============================================================================

class _Mensaje {
  const _Mensaje(this.texto, this.fecha);

  final String texto;
  final DateTime? fecha;
}

/// Si se copian varios mensajes, WhatsApp pone delante "[28/9/26, 21:03] Dorina: ".
List<_Mensaje> _separarMensajes(String texto) {
  final cabecera = RegExp(
    r'^\[?(\d{1,2})/(\d{1,2})/(\d{2,4}),?\s+\d{1,2}:\d{2}(?::\d{2})?\]?\s*(?:-\s*)?[^:\n]{1,40}:\s*',
    multiLine: true,
  );
  final marcas = cabecera.allMatches(texto).toList();
  if (marcas.isEmpty) return [_Mensaje(texto, null)];
  final mensajes = <_Mensaje>[];
  for (var i = 0; i < marcas.length; i++) {
    final m = marcas[i];
    final fin = i + 1 < marcas.length ? marcas[i + 1].start : texto.length;
    var anio = int.parse(m.group(3)!);
    if (anio < 100) anio += 2000;
    mensajes.add(_Mensaje(
      texto.substring(m.end, fin),
      DateTime(anio, int.parse(m.group(2)!), int.parse(m.group(1)!)),
    ));
  }
  return mensajes;
}

/// Separa "1. … 2. … 3. …" (aunque vaya todo en una línea). Si no hay números,
/// separa por líneas o viñetas.
List<String> _separarPuntos(String texto) {
  // Un número de 1-2 cifras seguido de "." o ")" y un espacio, que no forme
  // parte de otro número ("8,9", "10.5", "n13").
  final marca = RegExp(r'(?<![\d,./\w])(\d{1,2})\s?[.)](?=\s|$)');
  final elegidas = <RegExpMatch>[];
  var siguiente = 1;
  for (final m in marca.allMatches(texto)) {
    if (int.parse(m.group(1)!) == siguiente) {
      elegidas.add(m);
      siguiente++;
    }
  }
  if (elegidas.isNotEmpty) {
    return [
      for (var i = 0; i < elegidas.length; i++)
        texto.substring(elegidas[i].end, i + 1 < elegidas.length ? elegidas[i + 1].start : texto.length),
    ];
  }
  return texto
      .split(RegExp(r'\n|(?:^|\s)[-•*·]\s'))
      .map((l) => l.trim())
      .where((l) => l.isNotEmpty)
      .toList();
}

// ============================================================================
// Un punto: tipo, asignatura, fecha, título y notas
// ============================================================================

RecordatorioDetectado? _analizarPunto(String original, {required DateTime base, required _BuscadorAsignaturas buscador}) {
  var texto = original.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (texto.replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '').isEmpty) return null;

  // Lo que va entre paréntesis es una nota ("parejas", "3 min MÍNIMO").
  // Si el paréntesis no se cierra (mensaje cortado), se toma hasta el final.
  final notas = <String>[];
  texto = texto.replaceAllMapped(RegExp(r'\(([^)]*)(?:\)|$)'), (m) {
    final nota = m.group(1)!.trim();
    if (nota.isNotEmpty) notas.add(nota);
    return ' ';
  });
  texto = texto.replaceAll(RegExp(r'\s+'), ' ').trim();

  final normal = normalizar(texto);
  final palabras = RegExp(r'[a-z0-9]+').allMatches(normal).toList();

  // ---- Tipo ----
  final encontrados = <TipoTarea>{};
  final correcciones = <(int, int, String)>[]; // erratas a corregir en el título
  for (final p in palabras) {
    final palabra = p.group(0)!;
    for (final (tipo, claves) in _palabrasClave) {
      for (final clave in claves) {
        if (_parecidas(palabra, clave)) {
          encontrados.add(tipo);
          if (palabra != clave && tipo == TipoTarea.examen) correcciones.add((p.start, p.end, clave));
        }
      }
    }
  }
  final asignatura = buscador.buscar(normal);

  TipoTarea tipo;
  if (encontrados.contains(TipoTarea.examen)) {
    tipo = TipoTarea.examen;
  } else if (encontrados.contains(TipoTarea.estudio)) {
    tipo = TipoTarea.estudio;
  } else if (encontrados.contains(TipoTarea.entrega)) {
    tipo = TipoTarea.entrega;
  } else if (encontrados.contains(TipoTarea.tarea)) {
    tipo = TipoTarea.tarea;
  } else if (encontrados.contains(TipoTarea.otro)) {
    tipo = TipoTarea.otro;
  } else {
    // Sin palabras clave: si nombra una asignatura ("Tecnología 8,9 y 10"), son deberes.
    tipo = asignatura != null ? TipoTarea.tarea : TipoTarea.otro;
  }
  // "Mandar el trabajo por correo" es una entrega, no un recordatorio.
  if (tipo == TipoTarea.tarea && RegExp(r'\b(mandar|enviar|subir|entregar)').hasMatch(normal)) {
    tipo = TipoTarea.entrega;
  }

  // Corrige erratas de "examen" ("exmane" → "examen") cuando miden lo mismo,
  // así las posiciones del texto no se mueven.
  for (final (inicio, fin, clave) in correcciones) {
    if (fin - inicio != clave.length) continue;
    final escrita = texto.substring(inicio, fin);
    final buena = escrita[0] == escrita[0].toUpperCase() ? capitalizar(clave) : clave;
    texto = texto.replaceRange(inicio, fin, buena);
  }

  // ---- Fecha (y si es un cambio de fecha) ----
  var titulo = texto;
  _FechaEncontrada? fecha;
  DateTime? fechaAnterior;
  final cambio = _palabrasCambio.firstMatch(normal);
  if (cambio != null && RegExp(r'^en (vez|lugar)').hasMatch(cambio.group(0)!)) {
    // "…el jueves en vez del martes": la nueva va delante; la de antes, detrás.
    final antes = _buscarFecha(texto.substring(0, cambio.start), base);
    fechaAnterior = _buscarFecha(texto.substring(cambio.end), base)?.fecha;
    fecha = antes;
    titulo = texto.substring(0, antes?.inicio ?? cambio.start);
  } else if (cambio != null && cambio.group(0)!.startsWith('ya no es')) {
    // "El examen de física ya no es el martes, es el jueves": detrás van las dos.
    final detras = texto.substring(cambio.end);
    final primera = _buscarFecha(detras, base);
    final segunda = primera == null ? null : _buscarFecha(detras.substring(primera.fin), base);
    if (segunda != null) {
      fechaAnterior = primera!.fecha;
      final inicio = cambio.end + primera.fin + segunda.inicio;
      fecha = _FechaEncontrada(segunda.fecha, inicio, inicio + segunda.fin - segunda.inicio);
    }
    titulo = texto.substring(0, cambio.start);
  } else if (cambio != null) {
    // "El examen (del martes) se pasa al jueves": la nueva va detrás; la de antes, delante.
    final despues = _buscarFecha(texto.substring(cambio.end), base);
    final delante = texto.substring(0, cambio.start);
    final antes = _buscarFecha(delante, base);
    fechaAnterior = antes?.fecha;
    if (despues != null) {
      fecha = _FechaEncontrada(despues.fecha, cambio.end + despues.inicio, cambio.end + despues.fin);
    }
    titulo = antes == null ? delante : '${delante.substring(0, antes.inicio)} ${delante.substring(antes.fin)}';
  } else {
    fecha = _buscarFecha(texto, base);
    if (fecha != null) {
      titulo = '${titulo.substring(0, fecha.inicio)} ${titulo.substring(fecha.fin)}';
    }
  }

  return RecordatorioDetectado(
    titulo: _limpiarTitulo(titulo),
    tipo: tipo,
    textoOriginal: original.trim(),
    asignaturaId: asignatura?.asignatura?.id,
    asignaturaSugerida: asignatura?.asignatura == null ? asignatura?.sugerida : null,
    fecha: fecha?.fecha,
    detalle: notas.isEmpty ? null : notas.map(_limpiarNota).join(' · '),
    esCambio: cambio != null && fecha != null,
    fechaAnterior: fechaAnterior,
  );
}

/// Frases que dicen que algo cambia de fecha (en el texto normalizado, sin tildes).
final _palabrasCambio = RegExp(
  r'(?:en vez|en lugar)\s+del?\b|'
  r'\b(?:se\s+(?:pasa|cambia|aplaza|retrasa|adelanta|mueve|traslada|pospone)|'
  r'(?:ha\s+sido\s+|queda\s+|esta\s+)?(?:pasado|cambiado|aplazado|retrasado|adelantado|movido|trasladado|pospuesto)|'
  r'pasa a ser|cambia de fecha|cambio de fecha|ya no es)\b(?:\s+(?:al|a|para el|para|hasta el|hasta|el))*',
);

/// Quita restos ("para el", "de", comas...) y arregla las MAYÚSCULAS.
String _limpiarTitulo(String t) {
  var s = t.replaceAll(RegExp(r'\s+'), ' ').trim();
  for (var i = 0; i < 3; i++) {
    s = s
        .replaceAll(RegExp(r'\s+(para el|para la|para|el|la|de|del|en|y)\s*$', caseSensitive: false), '')
        .replaceAll(RegExp(r'^(para el|para|el)\s+', caseSensitive: false), '')
        .replaceAll(RegExp(r'^[\s,;:.\-–—]+|[\s,;:\-–—]+$'), '')
        .trim();
  }
  s = s.replaceAll(RegExp(r'\s+([,.;:!?])'), r'$1');
  final letras = s.replaceAll(RegExp(r'[^\p{L}]', unicode: true), '');
  final mayusculas = letras.replaceAll(RegExp(r'[^\p{Lu}]', unicode: true), '').length;
  if (letras.length > 3 && mayusculas / letras.length > 0.6) s = s.toLowerCase();
  return capitalizar(s);
}

String _limpiarNota(String n) {
  final s = n.replaceAll(RegExp(r'\s+'), ' ').trim();
  return capitalizar(s);
}

DateTime _siguienteDiaLectivo(DateTime base, bool Function(DateTime) lectivo) {
  var d = base;
  for (var i = 0; i < 30; i++) {
    d = DateTime(d.year, d.month, d.day + 1);
    if (lectivo(d)) return d;
  }
  return DateTime(base.year, base.month, base.day + 1);
}

// ============================================================================
// Palabras clave (sin tildes y en minúscula)
// ============================================================================

const _palabrasClave = [
  (TipoTarea.examen, [
    'examen', 'examenes', 'control', 'controles', 'prueba', 'pruebas', 'recuperacion', 'test', 'parcial', 'global', 'oral',
  ]),
  (TipoTarea.estudio, ['estudiar', 'estudio', 'repasar', 'repaso', 'memorizar']),
  (TipoTarea.entrega, ['entregar', 'entrega', 'presentar', 'presentacion', 'exposicion', 'exponer']),
  (TipoTarea.tarea, [
    'tarea', 'tareas', 'deberes', 'ejercicio', 'ejercicios', 'hacer', 'trabajo', 'trabajos', 'texto', 'redaccion',
    'comentario', 'video', 'resumen', 'esquema', 'actividad', 'actividades', 'ficha', 'fichas', 'pagina', 'paginas',
    'pag', 'lectura', 'leer', 'libro', 'proyecto', 'problemas', 'cuestionario', 'informe', 'practica', 'practicas',
    'escribir', 'terminar', 'acabar',
  ]),
  (TipoTarea.otro, [
    'traer', 'llevar', 'dinero', 'euros', 'firmar', 'autorizacion', 'elegir', 'apuntarse', 'comprar', 'pagar',
    'mandar', 'enviar', 'correo', 'email', 'recoger', 'excursion', 'orla', 'banda',
  ]),
];

/// ¿Es la misma palabra o una errata cercana? (Las palabras cortas, exactas.)
bool _parecidas(String a, String b) {
  if (a == b) return true;
  if (b.length < 5 || a.length < 4) return false;
  // Letras cambiadas de sitio: "exmane" tiene las mismas letras que "examen".
  if (a.length == b.length && a[0] == b[0] && _ordenadas(a) == _ordenadas(b)) return true;
  final limite = b.length >= 7 ? 2 : 1;
  if ((a.length - b.length).abs() > limite) return false;
  return _distancia(a, b) <= limite;
}

String _ordenadas(String s) => (s.split('')..sort()).join();

/// Distancia de edición contando también letras cambiadas de sitio ("exmane" ↔ "examen" = 2).
int _distancia(String a, String b) {
  final d = List.generate(a.length + 1, (i) => List.filled(b.length + 1, 0));
  for (var i = 0; i <= a.length; i++) {
    d[i][0] = i;
  }
  for (var j = 0; j <= b.length; j++) {
    d[0][j] = j;
  }
  for (var i = 1; i <= a.length; i++) {
    for (var j = 1; j <= b.length; j++) {
      final coste = a[i - 1] == b[j - 1] ? 0 : 1;
      var v = [d[i - 1][j] + 1, d[i][j - 1] + 1, d[i - 1][j - 1] + coste].reduce((x, y) => x < y ? x : y);
      if (i > 1 && j > 1 && a[i - 1] == b[j - 2] && a[i - 2] == b[j - 1]) {
        v = v < d[i - 2][j - 2] + 1 ? v : d[i - 2][j - 2] + 1;
      }
      d[i][j] = v;
    }
  }
  return d[a.length][b.length];
}

/// Minúsculas, sin tildes y sin signos, CON LA MISMA LONGITUD que el original
/// (así las posiciones encontradas sirven para recortar el texto original).
String normalizar(String s) {
  const conTilde = 'áàâäãéèêëíìîïóòôöõúùûüñç';
  const sinTilde = 'aaaaaeeeeiiiiooooouuuunc';
  final b = StringBuffer();
  for (final c in s.toLowerCase().split('')) {
    final i = conTilde.indexOf(c);
    if (i >= 0) {
      b.write(sinTilde[i]);
    } else if (RegExp(r'[a-z0-9]').hasMatch(c)) {
      b.write(c);
    } else {
      b.write(' ');
    }
  }
  return b.toString();
}

// ============================================================================
// Fechas
// ============================================================================

class _FechaEncontrada {
  const _FechaEncontrada(this.fecha, this.inicio, this.fin);

  final DateTime fecha;
  final int inicio;
  final int fin;
}

const _meses = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];
const _dias = ['lunes', 'martes', 'miercoles', 'jueves', 'viernes', 'sabado', 'domingo'];

_FechaEncontrada? _buscarFecha(String texto, DateTime base) {
  final n = normalizar(texto);
  DateTime mas(int dias) => DateTime(base.year, base.month, base.day + dias);

  // "19 de octubre" / "19 de octubre de 2026" / "el 19 de octubre"
  final conMes = RegExp(r'(?:\b(?:el|para el|dia)\s+)?\b(\d{1,2})\s+de\s+(' + _meses.join('|') + r')(?:\s+de\s+(\d{4}))?\b')
      .firstMatch(n);
  if (conMes != null) {
    final dia = int.parse(conMes.group(1)!);
    final mes = _meses.indexOf(conMes.group(2)!) + 1;
    var anio = conMes.group(3) != null ? int.parse(conMes.group(3)!) : base.year;
    var f = DateTime(anio, mes, dia);
    if (conMes.group(3) == null && diasEntre(base, f) < -60) f = DateTime(++anio, mes, dia);
    if (f.month == mes) return _FechaEncontrada(f, conMes.start, conMes.end);
  }

  // "15/10" o "15-10-2026"
  final numerica = RegExp(r'(?:\b(?:el|para el|dia)\s+)?(?<![\d])(\d{1,2})[/-](\d{1,2})(?:[/-](\d{2,4}))?(?![\d])')
      .firstMatch(texto.toLowerCase());
  if (numerica != null) {
    final dia = int.parse(numerica.group(1)!);
    final mes = int.parse(numerica.group(2)!);
    if (mes >= 1 && mes <= 12 && dia >= 1 && dia <= 31) {
      var anio = base.year;
      if (numerica.group(3) != null) {
        anio = int.parse(numerica.group(3)!);
        if (anio < 100) anio += 2000;
      }
      var f = DateTime(anio, mes, dia);
      if (numerica.group(3) == null && diasEntre(base, f) < -60) f = DateTime(anio + 1, mes, dia);
      if (f.month == mes) return _FechaEncontrada(f, numerica.start, numerica.end);
    }
  }

  // "pasado mañana", "mañana" (no "por la mañana"), "hoy"
  final pasado = RegExp(r'\bpasado manana\b').firstMatch(n);
  if (pasado != null) return _FechaEncontrada(mas(2), pasado.start, pasado.end);
  final manana = RegExp(r'(?:\bpara\s+)?\bmanana\b').firstMatch(n);
  if (manana != null && !RegExp(r'\b(por|de|esta) la\s+$').hasMatch(n.substring(0, manana.start))) {
    return _FechaEncontrada(mas(1), manana.start, manana.end);
  }
  final hoy = RegExp(r'(?:\bpara\s+)?\bhoy\b').firstMatch(n);
  if (hoy != null) return _FechaEncontrada(base, hoy.start, hoy.end);

  // "el lunes", "para el jueves", "el próximo martes", "el viernes que viene"
  final dia = RegExp(
    r'(?:\b(?:para\s+)?(?:el|este)\s+(?:proximo\s+)?)?\b(' + _dias.join('|') + r')\b(?:\s+que viene)?',
  ).firstMatch(n);
  if (dia != null) {
    final objetivo = _dias.indexOf(dia.group(1)!) + 1;
    var falta = (objetivo - base.weekday) % 7;
    if (falta == 0) falta = 7;
    return _FechaEncontrada(mas(falta), dia.start, dia.end);
  }
  return null;
}

// ============================================================================
// Asignaturas
// ============================================================================

/// Formas de nombrar cada asignatura (sin tildes, en minúscula).
const _sinonimos = <String, (String, List<String>)>{
  'matematicas': ('Matemáticas', ['matematicas', 'matematica', 'mates', 'mate', 'mat']),
  'fisica y quimica': ('Física y Química', ['fisica y quimica', 'fisica quimica', 'fyq', 'fq']),
  'fisica': ('Física', ['fisica', 'fis']),
  'quimica': ('Química', ['quimica', 'quimi']),
  'lengua': ('Lengua', ['lengua castellana', 'lengua y literatura', 'lengua', 'castellano', 'literatura']),
  'ingles': ('Inglés', ['ingles', 'english']),
  'historia': ('Historia', ['historia de espana', 'historia']),
  'filosofia': ('Filosofía', ['historia de la filosofia', 'filosofia', 'filo']),
  'tecnologia': ('Tecnología', ['tecnologia e ingenieria', 'tecnologia', 'tecno']),
  'biologia': ('Biología', ['biologia y geologia', 'biologia', 'bio', 'byg']),
  'geografia': ('Geografía', ['geografia', 'geo']),
  'dibujo': ('Dibujo Técnico', ['dibujo tecnico', 'dibujo', 'dt']),
  'economia': ('Economía', ['economia de la empresa', 'economia', 'empresa', 'eco']),
  'educacion fisica': ('Educación Física', ['educacion fisica', 'ed fisica', 'gimnasia', 'ef']),
  'latin': ('Latín', ['latin']),
  'griego': ('Griego', ['griego']),
  'frances': ('Francés', ['frances']),
  'aleman': ('Alemán', ['aleman']),
  'religion': ('Religión', ['religion']),
  'musica': ('Música', ['musica']),
  'informatica': ('Informática', ['informatica', 'tic']),
  'psicologia': ('Psicología', ['psicologia', 'psico']),
  'arte': ('Historia del Arte', ['historia del arte', 'arte']),
};

class _AsignaturaEncontrada {
  const _AsignaturaEncontrada({this.asignatura, this.sugerida});

  final Asignatura? asignatura;
  final String? sugerida;
}

class _BuscadorAsignaturas {
  _BuscadorAsignaturas(List<Asignatura> asignaturas) {
    for (final a in asignaturas) {
      final nombre = normalizar(a.nombre).replaceAll(RegExp(r'\s+'), ' ').trim();
      // "matematicas ii" → también "matematicas"
      final sinNumero = nombre.replaceAll(RegExp(r'\s+(i{1,3}|iv|v|[1-4])$'), '');
      final formas = <String>{nombre, sinNumero};
      final clave = _claveDe(sinNumero);
      if (clave != null) formas.addAll(_sinonimos[clave]!.$2);
      for (final f in formas) {
        _patrones.add((f, a));
      }
      if (clave != null) _clavesUsadas.add(clave);
    }
    // "Física y Química" también responde a "física" o "química" sueltas
    // si no tienes esas asignaturas por separado.
    for (final (forma, a) in List.of(_patrones)) {
      if (forma == 'fisica y quimica') {
        if (!_clavesUsadas.contains('fisica')) _patrones.add(('fisica', a));
        if (!_clavesUsadas.contains('quimica')) _patrones.add(('quimica', a));
      }
    }
    // Las formas más largas primero ("historia de la filosofia" antes que "historia").
    _patrones.sort((x, y) => y.$1.length.compareTo(x.$1.length));
  }

  final _patrones = <(String, Asignatura)>[];
  final _clavesUsadas = <String>{};

  static String? _claveDe(String nombre) {
    String? mejor;
    var largo = 0;
    for (final e in _sinonimos.entries) {
      for (final s in e.value.$2) {
        if (s.length > largo && RegExp('\\b${RegExp.escape(s)}\\b').hasMatch(nombre)) {
          mejor = e.key;
          largo = s.length;
        }
      }
    }
    return mejor;
  }

  _AsignaturaEncontrada? buscar(String textoNormalizado) {
    final t = ' ${textoNormalizado.replaceAll(RegExp(r'\s+'), ' ')} ';
    for (final (forma, a) in _patrones) {
      if (t.contains(' $forma ')) return _AsignaturaEncontrada(asignatura: a);
    }
    // No es ninguna de las tuyas: ¿se parece a alguna conocida?
    String? sugerida;
    var largo = 0;
    for (final e in _sinonimos.values) {
      for (final s in e.$2) {
        if (s.length > largo && s.length >= 3 && t.contains(' $s ')) {
          sugerida = e.$1;
          largo = s.length;
        }
      }
    }
    return sugerida == null ? null : _AsignaturaEncontrada(sugerida: sugerida);
  }
}

/// La tarea que ya tienes y que un "cambio de fecha" mueve: misma asignatura y
/// tipo; si el mensaje dice la fecha de antes, la de ese día; si no, la próxima.
Tarea? buscarTareaQueCambia(RecordatorioDetectado r, List<Tarea> tareas, DateTime base) {
  if (!r.esCambio || r.asignaturaId == null) return null;
  final candidatas = tareas
      .where((t) => !t.hecha && t.asignaturaId == r.asignaturaId && t.tipo == r.tipo && t.fecha != null)
      .where((t) => t.fecha != r.fecha)
      .toList()
    ..sort((a, b) => a.fecha!.compareTo(b.fecha!));
  if (r.fechaAnterior != null) {
    return candidatas.where((t) => t.fecha == r.fechaAnterior).firstOrNull;
  }
  return candidatas.where((t) => diasEntre(base, t.fecha!) >= -1).firstOrNull;
}

