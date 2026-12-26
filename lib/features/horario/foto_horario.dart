// Horario desde una foto: el móvil lee el texto (ML Kit, sin internet) y aquí
// se ordena en días, horas y clases, y se adivina qué asignatura es cada
// abreviatura ("MAT", "LCL", "FyQ"...). Lo que no esté claro se "aclara"
// después en la pantalla de revisión (foto_horario_page.dart).
import 'dart:math';
import 'dart:ui' show Offset, Rect;

import '../examenes/analizador_recordatorios.dart' show normalizar;
import 'jornada.dart';
import 'modelos.dart';

/// Una palabra leída en la foto, con su sitio.
class PalabraLeida {
  const PalabraLeida(this.texto, this.caja);

  final String texto;
  final Rect caja;

  double get cx => caja.center.dx;
  double get cy => caja.center.dy;
}

/// Una fila del horario leído: una clase (o un recreo) para cada día.
class FilaLeida {
  FilaLeida({this.inicio, this.fin, this.esRecreo = false, Map<int, String>? celdas}) : celdas = celdas ?? {};

  /// Minutos desde medianoche (null si no se ha leído la hora).
  final int? inicio;
  final int? fin;
  final bool esRecreo;

  /// { día de la semana (1 = lunes): texto leído en esa casilla }.
  final Map<int, String> celdas;
}

/// Todo lo leído en la foto.
class LecturaHorario {
  const LecturaHorario({required this.dias, required this.filas});

  /// Días de la semana encontrados (1 = lunes), de izquierda a derecha.
  final List<int> dias;
  final List<FilaLeida> filas;

  /// Las filas de clase (sin los recreos), en orden: su posición es la franja.
  List<FilaLeida> get clases => filas.where((f) => !f.esRecreo).toList();

  int get casillasLlenas => clases.fold(0, (n, f) => n + f.celdas.length);

  /// Las horas leídas, como las de Ajustes › Horas (null si no se han leído bien).
  HorasDia? get horas {
    final clases = this.clases;
    if (clases.isEmpty || clases.first.inicio == null) return null;
    // Duración de cada clase: con su hora de fin o hasta la siguiente fila.
    final duraciones = <int>[];
    for (final (i, f) in filas.indexed) {
      if (f.esRecreo || f.inicio == null) continue;
      final fin = f.fin ?? (i + 1 < filas.length ? filas[i + 1].inicio : null);
      if (fin != null && fin > f.inicio!) duraciones.add(fin - f.inicio!);
    }
    if (duraciones.isEmpty) return null;
    final duracion = _masRepetido(duraciones);
    final recreos = <RecreoJornada>[];
    var clasesAntes = 0;
    for (final (i, f) in filas.indexed) {
      if (!f.esRecreo) {
        clasesAntes++;
        continue;
      }
      if (clasesAntes == 0) continue;
      int? dura;
      if (f.inicio != null && f.fin != null) {
        dura = f.fin! - f.inicio!;
      } else {
        // Entre el final de la clase de antes y el inicio de la de después.
        final antes = filas.sublist(0, i).lastWhere((x) => !x.esRecreo);
        final despues = filas.skip(i + 1).where((x) => !x.esRecreo).firstOrNull;
        final finAntes = antes.fin ?? (antes.inicio == null ? null : antes.inicio! + duracion);
        if (finAntes != null && despues?.inicio != null) dura = despues!.inicio! - finAntes;
      }
      recreos.add(RecreoJornada(despuesDeClase: clasesAntes, duracion: (dura == null || dura <= 0) ? 30 : dura));
    }
    return HorasDia(entrada: clases.first.inicio!, duracionClase: duracion, numClases: clases.length, recreos: recreos);
  }
}

int _masRepetido(List<int> valores) {
  final cuenta = <int, int>{};
  for (final v in valores) {
    cuenta[v] = (cuenta[v] ?? 0) + 1;
  }
  return cuenta.entries.reduce((a, b) => b.value > a.value || (b.value == a.value && b.key < a.key) ? b : a).key;
}

// ============================================================================
// Días, horas y recreos
// ============================================================================

const _nombresDias = {
  'lunes': 1, 'lun': 1, 'lu': 1,
  'martes': 2, 'mar': 2, 'ma': 2,
  'miercoles': 3, 'mie': 3, 'mier': 3, 'mi': 3,
  'jueves': 4, 'jue': 4, 'ju': 4,
  'viernes': 5, 'vie': 5, 'vi': 5,
  'sabado': 6, 'sab': 6,
};
const _letrasDias = {'l': 1, 'm': 2, 'x': 3, 'j': 4, 'v': 5};

String _limpia(String s) => normalizar(s).replaceAll(RegExp(r'\s+'), ' ').trim();

/// El día que es esa palabra (null si no es un día). Admite un error de
/// lectura en los nombres largos ("MIERC0LES").
int? _dia(String palabra, {required bool letras}) {
  final p = _limpia(palabra).replaceAll(' ', '');
  if (p.isEmpty) return null;
  if (_nombresDias[p] case final d?) return d;
  if (letras && _letrasDias[p] != null) return _letrasDias[p];
  if (p.length >= 5) {
    for (final MapEntry(key: nombre, value: d) in _nombresDias.entries) {
      if (nombre.length >= 5 && distancia(p, nombre) <= 1 + nombre.length ~/ 6) return d;
    }
  }
  return null;
}

final _reHora = RegExp(r"(\d{1,2})\s*[:.,h'´]\s*(\d{2})");

/// Las horas que hay en un texto ("8:30-9:25" → [510, 565]).
List<int> _horas(String texto) => [
      for (final m in _reHora.allMatches(texto))
        if (int.parse(m[1]!) < 24 && int.parse(m[2]!) < 60) int.parse(m[1]!) * 60 + int.parse(m[2]!),
    ];

bool _esRecreo(String texto) => RegExp(r'recreo|descanso|patio|almuerzo|comida').hasMatch(_limpia(texto));

/// Rayas de la tabla y manchas que el lector confunde con letras.
bool _esRuido(String texto) {
  final t = texto.trim();
  if (t.isEmpty) return true;
  if (RegExp(r'^[|_\-–—=:;.,·•/\\]+$').hasMatch(t)) return true;
  return t.length == 1 && RegExp(r'[Il|!]').hasMatch(t);
}

double _mediana(Iterable<double> v) {
  final l = v.toList()..sort();
  if (l.isEmpty) return 0;
  return l[l.length ~/ 2];
}

/// Agrupa por altura (las que están en la misma línea).
List<List<T>> _porFilas<T>(List<T> cosas, double Function(T) y, double tolerancia) {
  final ordenadas = [...cosas]..sort((a, b) => y(a).compareTo(y(b)));
  final grupos = <List<T>>[];
  for (final c in ordenadas) {
    if (grupos.isNotEmpty && (y(c) - y(grupos.last.last)).abs() <= tolerancia) {
      grupos.last.add(c);
    } else {
      grupos.add([c]);
    }
  }
  return grupos;
}

/// Ordena las palabras leídas en un horario. null si no encuentra los días.
LecturaHorario? leerHorario(List<PalabraLeida> palabras) => _leer(palabras, enderezada: false);

LecturaHorario? _leer(List<PalabraLeida> palabras, {required bool enderezada}) {
  palabras = palabras.where((p) => !_esRuido(p.texto)).toList();
  if (palabras.isEmpty) return null;
  final alto = _mediana(palabras.map((p) => p.caja.height));

  // ---- 1. La fila con los días (la que más días distintos tiene) ----
  List<(PalabraLeida, int)>? cabecera;
  for (final letras in [false, true]) {
    final candidatas = [
      for (final p in palabras)
        if (_dia(p.texto, letras: letras) case final d?) (p, d),
    ];
    for (final grupo in _porFilas(candidatas, (c) => c.$1.cy, alto * 0.8)) {
      final distintos = grupo.map((c) => c.$1.texto.toLowerCase()).toSet().length;
      if (distintos >= 2 && grupo.length >= 3 || (!letras && distintos >= 2)) {
        if (cabecera == null || grupo.length > cabecera.length) cabecera = grupo;
      }
    }
    if (cabecera != null) break;
  }
  if (cabecera == null) return null;
  cabecera.sort((a, b) => a.$1.cx.compareTo(b.$1.cx));
  // Foto un poco torcida: la fila de los días dice cuánto. Se endereza y se vuelve a leer.
  if (!enderezada && cabecera.length >= 3) {
    final xs = [for (final (p, _) in cabecera) p.cx];
    final ys = [for (final (p, _) in cabecera) p.cy];
    final mx = xs.reduce((a, b) => a + b) / xs.length;
    final my = ys.reduce((a, b) => a + b) / ys.length;
    var arriba = 0.0, abajo = 0.0;
    for (var i = 0; i < xs.length; i++) {
      arriba += (xs[i] - mx) * (ys[i] - my);
      abajo += (xs[i] - mx) * (xs[i] - mx);
    }
    final pendiente = abajo == 0 ? 0.0 : arriba / abajo;
    if (pendiente.abs() > 0.01 && pendiente.abs() < 0.3) {
      final angulo = -atan(pendiente);
      final (c, s) = (cos(angulo), sin(angulo));
      return _leer([
        for (final p in palabras)
          PalabraLeida(
            p.texto,
            Rect.fromCenter(
              center: Offset(mx + (p.cx - mx) * c - (p.cy - my) * s, my + (p.cx - mx) * s + (p.cy - my) * c),
              width: p.caja.width,
              height: p.caja.height,
            ),
          ),
      ], enderezada: true);
    }
  }
  // Con letras sueltas ("L M M J V") el segundo martes es el miércoles.
  final dias = <int>[];
  for (final (_, d) in cabecera) {
    dias.add(dias.isNotEmpty && d <= dias.last ? dias.last + 1 : d);
  }
  final centros = [for (final (p, _) in cabecera) p.cx];
  final ancho = centros.length > 1
      ? _mediana([for (var i = 1; i < centros.length; i++) centros[i] - centros[i - 1]])
      : cabecera.first.$1.caja.width * 3;
  final bordes = [
    centros.first - ancho / 2,
    for (var i = 1; i < centros.length; i++) (centros[i - 1] + centros[i]) / 2,
    centros.last + ancho / 2,
  ];
  int? columna(double x) {
    for (var i = 0; i < centros.length; i++) {
      if (x >= bordes[i] && x < bordes[i + 1]) return i;
    }
    return null;
  }

  final debajo = cabecera.map((c) => c.$1.caja.bottom).reduce(max) - alto * 0.2;
  final resto = palabras.where((p) => p.cy > debajo && !cabecera!.any((c) => identical(c.$1, p))).toList();

  // ---- 2. Las horas (a un lado de la tabla) y los recreos ----
  final fuera = resto.where((p) => columna(p.cx) == null).toList();
  final conHora = fuera.where((p) => _horas(p.texto).isNotEmpty).toList();
  final dentro = resto.where((p) => columna(p.cx) != null).toList();

  // Cada fila de la tabla: su altura y sus horas.
  final anclas = <({double y, List<int> horas, bool recreo})>[];
  final gruposHora = _porFilas(conHora, (p) => p.cy, alto * 0.7);
  final soloUna = gruposHora.where((g) => _horas(g.map((p) => p.texto).join(' ')).length == 1).length;
  if (gruposHora.length >= 2 && soloUna > gruposHora.length / 2) {
    // Horas una encima de otra ("8:30" y debajo "9:25"): ¿van por parejas?
    final ys = [for (final g in gruposHora) _mediana(g.map((p) => p.cy))];
    final huecos = [for (var i = 1; i < ys.length; i++) ys[i] - ys[i - 1]];
    final pares = [for (var i = 0; i < huecos.length; i += 2) huecos[i]];
    final impares = [for (var i = 1; i < huecos.length; i += 2) huecos[i]];
    final porParejas =
        ys.length.isEven && impares.isNotEmpty && _mediana(pares) < _mediana(impares) * 0.65;
    if (porParejas) {
      for (var i = 0; i + 1 < gruposHora.length; i += 2) {
        final textos = [...gruposHora[i], ...gruposHora[i + 1]].map((p) => p.texto).join(' ');
        anclas.add((y: (ys[i] + ys[i + 1]) / 2, horas: _horas(textos), recreo: _esRecreo(textos)));
      }
    }
  }
  if (anclas.isEmpty) {
    for (final g in gruposHora) {
      final textos = g.map((p) => p.texto).join(' ');
      anclas.add((y: _mediana(g.map((p) => p.cy)), horas: _horas(textos), recreo: _esRecreo(textos)));
    }
  }
  // Recreos escritos sin hora (una franja "RECREO" de lado a lado).
  final palabrasRecreo = [...dentro, ...fuera].where((p) => _esRecreo(p.texto)).toList();
  for (final g in _porFilas(palabrasRecreo, (p) => p.cy, alto)) {
    final y = _mediana(g.map((p) => p.cy));
    final cerca = anclas.indexWhere((a) => (a.y - y).abs() < alto * 0.9);
    if (cerca >= 0) {
      anclas[cerca] = (y: anclas[cerca].y, horas: anclas[cerca].horas, recreo: true);
    } else {
      anclas.add((y: y, horas: const [], recreo: true));
    }
  }
  final celdas = dentro.where((p) => !_esRecreo(p.texto)).toList();
  if (anclas.where((a) => !a.recreo).length < 2) {
    // Sin horas: las filas salen de cómo se agrupan las palabras de las casillas.
    final sinRecreos = anclas.where((a) => a.recreo).toList();
    anclas
      ..clear()
      ..addAll(sinRecreos);
    final lineas = _porFilas(celdas, (p) => p.cy, alto * 0.6);
    final filas = <List<List<PalabraLeida>>>[];
    for (final l in lineas) {
      final arriba = l.map((p) => p.caja.top).reduce(min);
      final previa = filas.isEmpty ? null : filas.last.last.expand((p) => [p.caja.bottom]).reduce(max);
      if (previa != null && arriba - previa < alto * 0.9) {
        filas.last.add(l);
      } else {
        filas.add([l]);
      }
    }
    for (final f in filas) {
      final ys = f.expand((l) => l).map((p) => p.cy);
      final y = (ys.reduce(min) + ys.reduce(max)) / 2;
      if (!anclas.any((a) => (a.y - y).abs() < alto)) anclas.add((y: y, horas: const [], recreo: false));
    }
  }
  if (anclas.isEmpty) return null;
  anclas.sort((a, b) => a.y.compareTo(b.y));

  // ---- 3. Cada palabra a su casilla ----
  final limites = [
    debajo,
    for (var i = 1; i < anclas.length; i++) (anclas[i - 1].y + anclas[i].y) / 2,
    double.infinity,
  ];
  final porCasilla = <(int, int), List<PalabraLeida>>{};
  for (final p in celdas) {
    final col = columna(p.cx);
    final fila = Iterable<int>.generate(anclas.length).where((i) => p.cy >= limites[i] && p.cy < limites[i + 1]).firstOrNull;
    if (col == null || fila == null || anclas[fila].recreo) continue;
    porCasilla.putIfAbsent((fila, col), () => []).add(p);
  }
  final filas = [
    for (final (i, a) in anclas.indexed)
      FilaLeida(
        inicio: a.horas.isEmpty ? null : a.horas.reduce(min),
        fin: a.horas.length < 2 ? null : a.horas.reduce(max),
        esRecreo: a.recreo,
        celdas: {
          for (var col = 0; col < dias.length; col++)
            if (porCasilla[(i, col)] case final ps?) dias[col]: _juntar(ps, alto),
        },
      ),
  ];
  // Fuera las filas vacías del principio y del final (títulos, notas al pie...).
  while (filas.isNotEmpty && filas.first.celdas.isEmpty && filas.first.inicio == null) {
    filas.removeAt(0);
  }
  while (filas.isNotEmpty && filas.last.celdas.isEmpty && (filas.last.inicio == null || filas.last.esRecreo)) {
    filas.removeLast();
  }
  if (filas.isEmpty) return null;
  return LecturaHorario(dias: dias, filas: filas);
}

/// Las palabras de una casilla en orden de lectura.
String _juntar(List<PalabraLeida> ps, double alto) => _porFilas(ps, (p) => p.cy, alto * 0.6)
    .map((l) => (l..sort((a, b) => a.cx.compareTo(b.cx))).map((p) => p.texto).join(' '))
    .join(' ')
    .trim();

// ============================================================================
// Qué asignatura es cada texto ("aclarar")
// ============================================================================

/// Qué asignatura se ha entendido en un texto leído.
class Interpretacion {
  const Interpretacion({required this.nombre, this.aula, this.seguro = true});

  /// Nombre de la asignatura (null = no es una clase, se ignora).
  final String? nombre;
  final String? aula;

  /// false si no está claro: se pide que lo aclares.
  final bool seguro;

  Interpretacion conNombre(String? nombre) => Interpretacion(nombre: nombre, aula: aula);
}

/// Abreviaturas habituales de los horarios de ESO y Bachillerato.
const abreviaturas = <String, String>{
  'mat': 'Matemáticas', 'mate': 'Matemáticas', 'mates': 'Matemáticas', 'matem': 'Matemáticas',
  'matematicas': 'Matemáticas',
  'macs': 'Matemáticas Aplicadas a las CCSS', 'mat ccss': 'Matemáticas Aplicadas a las CCSS',
  'ccss': 'Matemáticas Aplicadas a las CCSS', 'mat cc ss': 'Matemáticas Aplicadas a las CCSS',
  'lcl': 'Lengua Castellana y Literatura', 'lyl': 'Lengua Castellana y Literatura',
  'lcyl': 'Lengua Castellana y Literatura', 'lengua': 'Lengua Castellana y Literatura',
  'len': 'Lengua Castellana y Literatura', 'leng': 'Lengua Castellana y Literatura',
  'lengua castellana': 'Lengua Castellana y Literatura',
  'ing': 'Inglés', 'ingl': 'Inglés', 'ingles': 'Inglés', 'eng': 'Inglés', 'english': 'Inglés',
  'fra': 'Francés', 'fran': 'Francés', 'frances': 'Francés', 'fr': 'Francés',
  'ale': 'Alemán', 'alem': 'Alemán', 'aleman': 'Alemán',
  'fyq': 'Física y Química', 'f y q': 'Física y Química', 'fq': 'Física y Química',
  'fis y qui': 'Física y Química', 'fisica y quimica': 'Física y Química',
  'fis': 'Física', 'fisica': 'Física',
  'qui': 'Química', 'quim': 'Química', 'quimica': 'Química',
  'bio': 'Biología', 'biol': 'Biología', 'biologia': 'Biología',
  'byg': 'Biología y Geología', 'b y g': 'Biología y Geología', 'bg': 'Biología y Geología',
  'biologia y geologia': 'Biología y Geología',
  'geo': 'Geografía', 'geog': 'Geografía', 'geografia': 'Geografía',
  'gh': 'Geografía e Historia', 'gyh': 'Geografía e Historia', 'g e h': 'Geografía e Historia',
  'geografia e historia': 'Geografía e Historia',
  'his': 'Historia', 'hist': 'Historia', 'historia': 'Historia',
  'hes': 'Historia de España', 'he': 'Historia de España', 'h espana': 'Historia de España',
  'ha espana': 'Historia de España', 'hist espana': 'Historia de España', 'historia espana': 'Historia de España',
  'historia de espana': 'Historia de España',
  'hmc': 'Historia del Mundo Contemporáneo', 'hmundo': 'Historia del Mundo Contemporáneo',
  'hfil': 'Historia de la Filosofía', 'hf': 'Historia de la Filosofía', 'h filosofia': 'Historia de la Filosofía',
  'hda': 'Historia del Arte', 'h arte': 'Historia del Arte', 'harte': 'Historia del Arte',
  'fil': 'Filosofía', 'filo': 'Filosofía', 'filosofia': 'Filosofía',
  'ef': 'Educación Física', 'edf': 'Educación Física', 'e f': 'Educación Física', 'efis': 'Educación Física',
  'ed fisica': 'Educación Física', 'educacion fisica': 'Educación Física', 'gimnasia': 'Educación Física',
  'tec': 'Tecnología', 'tecno': 'Tecnología', 'tecnologia': 'Tecnología',
  'tin': 'Tecnología Industrial', 'tind': 'Tecnología Industrial', 'tec ind': 'Tecnología Industrial',
  'dt': 'Dibujo Técnico', 'dib': 'Dibujo Técnico', 'dibujo': 'Dibujo Técnico', 'dibujo tecnico': 'Dibujo Técnico',
  'da': 'Dibujo Artístico', 'dibujo artistico': 'Dibujo Artístico',
  'eco': 'Economía', 'econ': 'Economía', 'economia': 'Economía',
  'eee': 'Economía de la Empresa', 'empr': 'Economía de la Empresa', 'empresa': 'Economía de la Empresa',
  'lat': 'Latín', 'latin': 'Latín',
  'gri': 'Griego', 'gr': 'Griego', 'griego': 'Griego',
  'mus': 'Música', 'musica': 'Música',
  'epv': 'Educación Plástica y Visual', 'epva': 'Educación Plástica y Visual', 'plastica': 'Educación Plástica y Visual',
  'tut': 'Tutoría', 'tuto': 'Tutoría', 'tutoria': 'Tutoría',
  'rel': 'Religión', 'relig': 'Religión', 'religion': 'Religión',
  'vet': 'Valores Éticos', 'valores': 'Valores Éticos', 'valores eticos': 'Valores Éticos',
  'ae': 'Atención Educativa', 'at ed': 'Atención Educativa', 'atencion educativa': 'Atención Educativa',
  'psi': 'Psicología', 'psico': 'Psicología', 'psicologia': 'Psicología',
  'tic': 'TIC', 'dig': 'Digitalización', 'digit': 'Digitalización', 'digitalizacion': 'Digitalización',
  'prog': 'Programación', 'programacion': 'Programación',
  'cc': 'Cultura Científica', 'ccc': 'Cultura Científica', 'cult cient': 'Cultura Científica',
  'cultura cientifica': 'Cultura Científica',
  'ctm': 'Ciencias de la Tierra y Medioambiente',
  'lu': 'Literatura Universal', 'lit univ': 'Literatura Universal', 'literatura universal': 'Literatura Universal',
  'ora': 'Oratoria', 'oratoria': 'Oratoria',
};

const _romanos = {'1': 'I', '2': 'II', '3': 'III', 'i': 'I', 'ii': 'II', 'iii': 'III'};

/// Distancia de edición (cuántas letras hay que cambiar para pasar de una a otra).
int distancia(String a, String b) {
  if (a == b) return 0;
  if (a.isEmpty) return b.length;
  if (b.isEmpty) return a.length;
  var previa = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final actual = List<int>.filled(b.length + 1, 0)..[0] = i;
    for (var j = 1; j <= b.length; j++) {
      final coste = a[i - 1] == b[j - 1] ? 0 : 1;
      actual[j] = min(min(actual[j - 1] + 1, previa[j] + 1), previa[j - 1] + coste);
    }
    previa = actual;
  }
  return previa[b.length];
}

double _parecido(String a, String b) => 1 - distancia(a, b) / max(a.length, b.length);

const _sinPeso = {'de', 'del', 'la', 'las', 'el', 'los', 'y', 'e', 'a'};

Set<String> _palabras(String limpio) => limpio.split(' ').where((p) => p.isNotEmpty && !_sinPeso.contains(p)).toSet();

/// Cuántas palabras comparten dos nombres (de 0 a 1).
double _coinciden(Set<String> a, Set<String> b) =>
    a.isEmpty || b.isEmpty ? 0 : a.intersection(b).length / a.union(b).length;

/// Separa el aula del nombre: "Mat. II Aula 12" → ("Mat. II", "Aula 12").
(String, String?) separarAula(String texto) {
  var t = texto.replaceAll(RegExp(r'\([^)]*\)'), ' ').trim();
  String? aula;
  final m = RegExp(r'\b(aula|lab\.?|laboratorio|gimnasio|gim|taller|sala|pabell[oó]n)\s*[\w\-.]*', caseSensitive: false)
      .firstMatch(t);
  if (m != null) {
    aula = m[0]!.trim();
    t = t.replaceRange(m.start, m.end, ' ');
  } else {
    // Un código al final: "A12", "B-3", "1.4", "12" (un 1, 2 o 3 suelto es el curso: "Lat. 1").
    final codigo = RegExp(r'\s([A-Za-z]-?\d{1,3}|\d{2,3}|\d\.\d)$').firstMatch(t);
    if (codigo != null) {
      aula = codigo[1];
      t = t.substring(0, codigo.start);
    }
  }
  return (t.replaceAll(RegExp(r'\s+'), ' ').trim(), aula);
}

/// La clave para agrupar textos iguales ("Mat.", "MAT" y "mat" son lo mismo).
String claveLeida(String texto) => _limpia(separarAula(texto).$1);

/// Adivina qué asignatura es un texto leído, mirando primero las tuyas.
Interpretacion interpretar(String texto, List<Asignatura> tuyas) {
  final (nombre, aula) = separarAula(texto);
  final clave = _limpia(nombre);
  if (clave.isEmpty || _esRecreo(clave) || RegExp(r'^\d+$').hasMatch(clave.replaceAll(' ', ''))) {
    return Interpretacion(nombre: null, aula: aula, seguro: false);
  }
  // "Mat II" → "mat" + " II".
  var base = clave;
  var numero = '';
  final m = RegExp(r'^(.*\S)\s+(i{1,3}|[123])$').firstMatch(clave);
  if (m != null && m[1]!.length >= 2) {
    base = m[1]!;
    numero = ' ${_romanos[m[2]]!}';
  }
  final tuyasLimpias = [for (final a in tuyas) (a, _limpia(a.nombre))];
  Asignatura? deLasTuyas(String completo) {
    final c = _limpia(completo);
    for (final (a, n) in tuyasLimpias) {
      if (n == c) return a;
    }
    // "Mat" o "Matemáticas" → "Matemáticas II"; "Matemáticas II" → "Matemáticas".
    // ("Física y Química" no es "Física": solo vale si lo que sobra es un número).
    final empiezan = [
      for (final (a, n) in tuyasLimpias)
        if (c.length >= 3 &&
            (n.startsWith(c) || (c.startsWith(n) && RegExp(r'^ (i{1,3}|[123])$').hasMatch(c.substring(n.length)))))
          a,
    ];
    if (empiezan.length == 1) return empiezan.single;
    // "Lengua Castellana y Literatura" ↔ "Lengua y Literatura": casi las mismas palabras.
    final palabras = _palabras(c);
    final parecidas = [
      for (final (a, n) in tuyasLimpias)
        if (_coinciden(palabras, _palabras(n)) >= 0.6) a,
    ];
    return parecidas.length == 1 ? parecidas.single : null;
  }

  // 1. Escrito igual (o casi) que una de las tuyas.
  if (deLasTuyas(clave) case final a?) return Interpretacion(nombre: a.nombre, aula: aula);
  // 2. Una abreviatura conocida.
  if (abreviaturas[base] case final completo?) {
    final conNumero = '$completo$numero';
    final tuya = deLasTuyas(conNumero) ?? (numero.isEmpty ? null : deLasTuyas(completo));
    return Interpretacion(nombre: tuya?.nombre ?? conNumero, aula: aula);
  }
  // 3. Parecida (el lector se ha equivocado en alguna letra).
  var mejor = (nombre: '', parecido: 0.0);
  for (final (a, n) in tuyasLimpias) {
    final p = _parecido(clave, n);
    if (p > mejor.parecido) mejor = (nombre: a.nombre, parecido: p);
  }
  for (final MapEntry(key: abrev, value: completo) in abreviaturas.entries) {
    if (abrev.length < 4) continue;
    final p = _parecido(base, abrev);
    if (p > mejor.parecido) mejor = (nombre: '$completo$numero', parecido: p);
  }
  if (mejor.parecido >= 0.75) return Interpretacion(nombre: mejor.nombre, aula: aula, seguro: mejor.parecido >= 0.9);
  // 4. No la conozco: se queda como está (con mayúscula) y se pide aclararla.
  final limpio = nombre.replaceAll(RegExp(r'[.]+$'), '');
  return Interpretacion(
    nombre: limpio.isEmpty ? null : limpio[0].toUpperCase() + limpio.substring(1),
    aula: aula,
    seguro: false,
  );
}

/// Sugerencias para aclarar un texto: tus asignaturas y nombres completos parecidos.
List<String> sugerencias(String texto, List<Asignatura> tuyas, {int cuantas = 4}) {
  final clave = claveLeida(texto);
  final tuyasNombres = {for (final a in tuyas) a.nombre};
  final candidatos = {...tuyasNombres, ...abreviaturas.values};
  double puntos(String nombre) {
    final n = _limpia(nombre);
    final iniciales = n.split(' ').where((p) => p.length > 2).map((p) => p[0]).join();
    return [
          _parecido(clave, n),
          if (clave.length >= 2 && n.startsWith(clave)) 0.9,
          if (clave.replaceAll(' ', '') == iniciales) 0.85,
        ].reduce(max) +
        (tuyasNombres.contains(nombre) ? 0.05 : 0); // las tuyas, primero
  }

  final ordenados = candidatos.toList()..sort((a, b) => puntos(b).compareTo(puntos(a)));
  return ordenados.take(cuantas).toList();
}
