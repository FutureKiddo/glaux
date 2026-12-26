// Recorrido automático de Lucero: entra en cada apartado, toca cada botón,
// tarjeta, casilla u opción (y lo que se abra, hasta [Config.niveles] niveles)
// y apunta todo lo que va mal:
//  - errores y textos que no caben (overflow),
//  - avisos (SnackBar) que no se van solos,
//  - ruedas de "cargando" que se quedan girando,
//  - pantallas, diálogos y hojas que no se cierran con Atrás (o Esc en el PC).
// Guarda una captura de cada pantalla nueva y un informe por apartado.
//
// Uso:  flutter test test_recorrido --update-goldens
// Deja las capturas en test_recorrido/capturas/<config>/ y los informes en test_recorrido/informe/.
// ignore_for_file: invalid_use_of_visible_for_testing_member, invalid_use_of_protected_member
import 'dart:io';

import 'package:app_estudios/escritorio/barras.dart';
import 'package:app_estudios/app.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import '../test_capturas/capturas_test.dart' show arrancar, cargarFuentes;

import 'apuntes_llenos.dart';

const _perfil = {'perfil.nombre': 'Lucía', 'perfil.bienvenidaCompletada': true};

/// Un aparato y unos ajustes con los que recorrer la app.
class Config {
  const Config(
    this.nombre, {
    this.ancho = 360,
    this.alto = 1600,
    this.plataforma = TargetPlatform.android,
    this.guardado = const {},
    this.ahora,
    this.niveles = 3,
    this.maxToques = 700,
    this.conApuntes = false,
  });

  final String nombre;
  final double ancho;
  final double alto;
  final TargetPlatform plataforma;
  final Map<String, Object> guardado;
  final DateTime? ahora;
  final int niveles;
  final int maxToques;

  /// Con bloques, temas y archivos en Apuntes (el ejemplo normal no tiene).
  final bool conApuntes;

  bool get esPc => plataforma == TargetPlatform.windows || plataforma == TargetPlatform.macOS;
}

/// Por dónde se empieza: una pestaña (o Ajustes, que está dentro de Yo).
enum Inicio {
  hoy('Hoy'),
  semana('Semana'),
  apuntes('Apuntes'),
  notas('Notas'),
  yo('Yo'),
  ajustes('Ajustes');

  const Inicio(this.titulo);
  final String titulo;
}

const _pestanas = {'HoyPage', 'SemanaPage', 'ApuntesPage', 'NotasPage', 'YoPage'};

/// Lo que no se toca: navegación (se prueba aparte) y botones de la ventana.
const _saltar = {'Atrás', 'Cerrar', 'Minimizar', 'Maximizar', 'Restaurar', 'Back', 'Close'};

void probarConfig(Config c, {List<Inicio> inicios = Inicio.values}) {
  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
    // Los iconos de Flutter (calendario, flechas...), que en los tests no vienen cargados.
    // flutter_tester está en .../bin/cache/artifacts/engine/windows-x64/.
    final artefactos = File(Platform.resolvedExecutable).parent.parent.parent.path;
    final iconos = File('$artefactos/material_fonts/materialicons-regular.otf');
    if (iconos.existsSync()) {
      await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(iconos.readAsBytesSync())))).load();
    }
  });
  for (final inicio in inicios) {
    testWidgets('${c.nombre} · ${inicio.titulo}', (tester) async {
      await _Recorrido(tester, c, inicio).hacer();
    }, timeout: const Timeout(Duration(minutes: 45)));
  }
}

class _Paso {
  const _Paso(this.etiqueta, this.n);
  final String etiqueta;
  final int n; // la n-ésima con esa etiqueta (de arriba abajo)

  @override
  String toString() => n == 0 ? etiqueta : '$etiqueta (#${n + 1})';
}

class _Tocable {
  _Tocable(this.etiqueta, this.rect);
  final String etiqueta;
  final Rect rect;
}

class _Estado {
  _Estado(this.pantalla, this.etiquetas);
  final String pantalla;
  final Set<String> etiquetas;

  String get clave => '$pantalla#${(etiquetas.toList()..sort()).join('|')}';

  /// Cuánto se parecen (0 = nada, 1 = igual).
  double parecido(_Estado o) {
    final union = etiquetas.union(o.etiquetas).length;
    return union == 0 ? 1 : etiquetas.intersection(o.etiquetas).length / union;
  }
}

class _Recorrido {
  _Recorrido(this.tester, this.c, this.inicio);

  final WidgetTester tester;
  final Config c;
  final Inicio inicio;

  /// problema → dónde ha pasado (las primeras veces).
  final _problemas = <String, List<String>>{};
  final _notas = <String, List<String>>{};
  final _vistos = <String>{};
  final _exploradas = <String, int>{};
  final _capturadas = <String>{};
  var _toques = 0;
  var _donde = 'arranque';

  String get _carpeta => 'test_recorrido';

  Future<void> hacer() async {
    final previo = FlutterError.onError;
    // Se apunta y se pasa al de los tests (si no, falla al acabar); se limpia con takeException.
    FlutterError.onError = (d) {
      _error(d);
      previo?.call(d);
    };
    final inicioReloj = DateTime.now();
    // Sombras de verdad en las capturas (en los tests se cambian por una raya negra).
    debugDisableShadows = false;
    try {
      await _arrancar();
      await _explorar(const [], 0, const []);
    } on Object catch (e, s) {
      _problema('El recorrido se ha parado: $e', '$_donde\n${s.toString().split('\n').take(6).join('\n')}');
    } finally {
      // Se cierra la app y se deja acabar lo que estuviera a medias (imágenes, archivos...).
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump();
      tester.takeException();
      FlutterError.onError = previo;
      debugDefaultTargetPlatformOverride = null;
      debugDisableShadows = true;
      _escribirInforme(DateTime.now().difference(inicioReloj));
    }
  }

  // ---------------------------------------------------------------- arrancar

  Future<void> _arrancar() async {
    debugDefaultTargetPlatformOverride = c.plataforma;
    final ahora = c.ahora ?? DateTime(2026, 10, 13, 10, 40);
    await arrancar(
      tester,
      ahora: ahora,
      guardado: {..._perfil, ...c.guardado},
      ancho: c.ancho,
      alto: c.alto,
      antes: c.conApuntes ? llenarApuntes : null,
      mas: [
        if (c.conApuntes) ...archivosDePrueba,
      ],
    );
    await _asentar();
    final barra = find.byWidgetPredicate((w) => w is BarraNavegacion || w is BarraLateral);
    // A Ajustes se entra con el engranaje de Hoy.
    // Apuntes y Notas van dentro de Estudiar; Yo es "Tú".
    final pestana = switch (inicio) {
      Inicio.ajustes => 'Hoy',
      Inicio.apuntes || Inicio.notas => 'Estudiar',
      Inicio.yo => 'Tú',
      _ => inicio.titulo,
    };
    await tester.tap(find.descendant(of: barra, matching: find.text(pestana)).first, warnIfMissed: false);
    await _asentar();
    if (inicio == Inicio.apuntes || inicio == Inicio.notas) {
      await tester.tap(find.text(inicio.titulo).first, warnIfMissed: false);
      await _asentar();
    }
    if (inicio == Inicio.ajustes) {
      await tester.tap(find.byTooltip('Ajustes').first, warnIfMissed: false);
      await _asentar();
    }
  }

  /// Deja pasar el tiempo hasta que no haya animaciones (como mucho 4 s).
  Future<void> _asentar() async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      _recogerExcepcion();
      if (!tester.binding.hasScheduledFrame) break;
    }
  }

  void _recogerExcepcion() {
    // Ya se ha apuntado en FlutterError.onError: solo se limpia.
    tester.takeException();
  }

  // ---------------------------------------------------------------- explorar

  /// [pila]: las pantallas por las que se ha pasado para llegar aquí.
  Future<void> _explorar(List<_Paso> ruta, int nivel, List<String> pila) async {
    final estado = _estado();
    final pilaAqui = [...pila, estado.pantalla];
    if (!_vistos.add(estado.clave)) return;
    // Cada clase de pantalla (sin contar el título: Física, Química...) se explora como mucho dos veces.
    final veces = _exploradas.update(_generica(estado.pantalla), (v) => v + 1, ifAbsent: () => 1);
    if (veces > 2) return;
    await _capturar(estado.pantalla);

    final pasos = _pasos(_tocables());
    for (final paso in pasos) {
      if (_toques >= c.maxToques) return;
      if (_saltar.contains(paso.etiqueta)) continue;
      if (!await _volverA(ruta, estado)) {
        _nota('No se ha podido volver a «${estado.pantalla}» (la ruta cambia al repetirla)', _texto(ruta));
        return;
      }
      final antes = _estado();
      _donde = _texto([...ruta, paso]);
      if (!await _tocar(paso)) continue;
      _toques++;
      await _asentar();
      await _comprobarAvisos();
      await _comprobarCargas();
      final despues = _estado();

      // Se ha cerrado lo que había abierto (Cancelar, Guardar...): se ha vuelto atrás.
      final vuelta = pilaAqui.contains(despues.pantalla) || antes.pantalla.startsWith('${despues.pantalla} › ');
      if (despues.pantalla != antes.pantalla && !vuelta) {
        if (_pestanas.contains(_tipo(despues.pantalla)) && _tipo(despues.pantalla) != _tipo(antes.pantalla)) {
          _nota('Lleva a otra pestaña: ${_tipo(despues.pantalla)}', _donde);
          continue;
        }
        await _capturar(despues.pantalla);
        await _probarAtras(antes, despues);
        if (nivel + 1 < c.niveles) {
          if (!await _volverA([...ruta, paso], despues)) continue;
          await _explorar([...ruta, paso], nivel + 1, pilaAqui);
        }
      } else if (despues.parecido(antes) < 0.6 && nivel + 1 < c.niveles) {
        // Misma pantalla con otro contenido (otra vista, otra evaluación...).
        await _explorar([...ruta, paso], nivel + 1, pila);
      }
    }
  }

  /// Rearranca la app y repite la ruta, si no se está ya en ese estado.
  Future<bool> _volverA(List<_Paso> ruta, _Estado objetivo) async {
    if (_estado().clave == objetivo.clave) return true;
    final donde = _donde;
    await _arrancar();
    for (final p in ruta) {
      _donde = 'repitiendo: ${_texto(ruta)}';
      if (!await _tocar(p)) return false;
      await _asentar();
      if (find.byType(SnackBar).evaluate().isNotEmpty) {
        await tester.pump(const Duration(seconds: 8));
        await _asentar();
      }
    }
    _donde = donde;
    return _estado().pantalla == objetivo.pantalla;
  }

  Future<bool> _tocar(_Paso paso) async {
    final mismos = _tocables().where((t) => t.etiqueta == paso.etiqueta).toList();
    if (paso.n >= mismos.length) return false;
    await tester.tapAt(mismos[paso.n].rect.center);
    // Lo que tarda de verdad (hacer una imagen, leer un archivo...) necesita un poco de tiempo real.
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 40)));
    return true;
  }

  /// Atrás (Android) o Esc (PC) tiene que cerrar lo que se ha abierto.
  Future<void> _probarAtras(_Estado antes, _Estado abierto) async {
    for (var intento = 0; intento < 2; intento++) {
      if (c.esPc) {
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      } else {
        await tester.binding.handlePopRoute();
      }
      await _asentar();
      final ahora = _estado();
      if (ahora.pantalla == antes.pantalla || antes.pantalla.startsWith('${ahora.pantalla} › ')) return;
      if (ahora.pantalla != abierto.pantalla) {
        _nota('${c.esPc ? 'Esc' : 'Atrás'} en «${abierto.pantalla}» lleva a «${ahora.pantalla}»', _donde);
        return;
      }
    }
    _problema('${c.esPc ? 'Esc' : 'Atrás'} no cierra «${abierto.pantalla}»', _donde);
  }

  // ------------------------------------------------- cosas que deben irse

  Future<void> _comprobarAvisos() async {
    final avisos = find.byType(SnackBar);
    if (avisos.evaluate().isEmpty) return;
    final texto = _textosDe(avisos.evaluate().first).join(' · ');
    await tester.pump(const Duration(seconds: 6));
    await _asentar();
    await tester.pump(const Duration(seconds: 6));
    await _asentar();
    if (find.byType(SnackBar).evaluate().isNotEmpty) {
      _problema('Aviso que no se va solo: «$texto»', _donde);
    } else {
      _nota('Aviso (se va solo): «$texto»', _donde);
    }
  }

  Future<void> _comprobarCargas() async {
    bool girando() => find
        .byWidgetPredicate((w) =>
            (w is CircularProgressIndicator && w.value == null) || (w is LinearProgressIndicator && w.value == null))
        .evaluate()
        .isNotEmpty;
    if (!girando()) return;
    await tester.pump(const Duration(seconds: 5));
    await _asentar();
    if (girando()) _nota('Rueda de «cargando» que sigue a los 5 s en «${_estado().pantalla}»', _donde);
  }

  // ---------------------------------------------------------- qué hay en pantalla

  _Estado _estado() => _Estado(_pantalla(), _tocables().map((t) => t.etiqueta).toSet());

  /// "NotasPage «Notas» › hoja «Nueva nota»"
  String _pantalla() {
    var pagina = 'Inicio';
    bool esPagina(Widget w) => w.runtimeType.toString().endsWith('Page');
    for (final e in find.byWidgetPredicate(esPagina).evaluate()) {
      var dentro = false;
      e.visitAncestorElements((a) => !(dentro = esPagina(a.widget)));
      if (dentro) continue;
      pagina = e.widget.runtimeType.toString();
      final titulo = find.descendant(of: find.byElementPredicate((x) => x == e), matching: find.byType(AppBar));
      final t = titulo.evaluate().isEmpty ? '' : _textosDe(titulo.evaluate().first).take(1).join();
      if (t.isNotEmpty) pagina = '$pagina «$t»';
    }
    final partes = [pagina];
    for (final h in find.byType(BottomSheet).evaluate()) {
      partes.add('hoja «${_textosDe(h).take(1).join()}»');
    }
    for (final d in find.byType(Dialog).evaluate()) {
      partes.add('diálogo «${_textosDe(d).take(1).join()}»');
    }
    if (find.byWidgetPredicate((w) => w is PopupMenuItem || w is MenuItemButton).evaluate().isNotEmpty) {
      partes.add('menú');
    }
    return partes.join(' › ');
  }

  static String _tipo(String pantalla) => pantalla.split(' ').first;

  /// La pantalla sin los títulos: "AsignaturaNotasPage «» › hoja «»".
  static String _generica(String pantalla) => pantalla.replaceAll(RegExp('«[^»]*»'), '«»');

  List<_Tocable> _tocables() {
    final tamano = tester.view.physicalSize / tester.view.devicePixelRatio;
    final pantalla = Offset.zero & tamano;
    final lista = <_Tocable>[];
    final candidatos = find.byWidgetPredicate((w) =>
        (w is InkResponse && w.onTap != null) ||
        (w is GestureDetector && w.onTap != null) ||
        (w is Switch && w.onChanged != null) ||
        (w is Checkbox && w.onChanged != null));
    for (final e in candidatos.hitTestable().evaluate()) {
      if (_enNavegacion(e)) continue;
      final caja = e.renderObject;
      if (caja is! RenderBox || !caja.hasSize || !caja.attached) continue;
      final rect = caja.localToGlobal(Offset.zero) & caja.size;
      if (!pantalla.contains(rect.center)) continue;
      // El InkWell y su GestureDetector de dentro son el mismo botón.
      if (lista.any((t) => (t.rect.center - rect.center).distance < 2)) continue;
      lista.add(_Tocable(_etiqueta(e), rect));
    }
    lista.sort((a, b) {
      final fila = (a.rect.top / 8).round().compareTo((b.rect.top / 8).round());
      return fila != 0 ? fila : a.rect.left.compareTo(b.rect.left);
    });
    return lista;
  }

  bool _enNavegacion(Element e) {
    var dentro = false;
    e.visitAncestorElements((a) {
      final w = a.widget;
      if (w is BarraNavegacion || w is BarraLateral) {
        dentro = true;
        return false;
      }
      return true;
    });
    return dentro;
  }

  static List<_Paso> _pasos(List<_Tocable> tocables) {
    final cuantos = <String, int>{};
    return [
      for (final t in tocables) _Paso(t.etiqueta, (cuantos[t.etiqueta] = (cuantos[t.etiqueta] ?? -1) + 1)),
    ];
  }

  String _etiqueta(Element e) {
    String? consejo;
    // El Tooltip de un IconButton queda bastante más arriba que su GestureDetector;
    // se para al llegar a otro botón que lo contenga.
    var n = 0;
    e.visitAncestorElements((a) {
      final w = a.widget;
      if (w is Tooltip) consejo = w.message;
      if (w is IconButton) consejo ??= w.tooltip;
      if (w is PopupMenuButton) consejo ??= w.tooltip ?? 'Menú';
      if (consejo != null) return false;
      if (++n > 3 && w is InkResponse) return false;
      return n < 40;
    });
    if (consejo == null) {
      void buscar(Element x) {
        if (consejo != null) return;
        if (x.widget is Tooltip) {
          consejo = (x.widget as Tooltip).message;
          return;
        }
        x.visitChildren(buscar);
      }

      e.visitChildren(buscar);
    }
    final textos = _textosDe(e);
    var r = [?consejo, if (textos.isNotEmpty) textos.join(' · ')].join(' | ');
    if (r.isEmpty) {
      int? icono;
      void buscarIcono(Element x) {
        if (icono != null) return;
        if (x.widget is Icon) icono = (x.widget as Icon).icon?.codePoint;
        x.visitChildren(buscarIcono);
      }

      e.visitChildren(buscarIcono);
      final w = e.widget;
      r = w is Switch
          ? 'interruptor'
          : w is Checkbox
              ? 'casilla'
              : icono != null
                  ? 'icono ${icono!.toRadixString(16)}'
                  : 'sin texto';
    }
    return r.length > 70 ? '${r.substring(0, 70)}…' : r;
  }

  /// Los textos que hay dentro (sin los iconos, que son letras de la fuente de iconos).
  static List<String> _textosDe(Element e) {
    final textos = <String>[];
    void ver(Element x) {
      final w = x.widget;
      if (w is RichText) {
        final t = String.fromCharCodes(w.text.toPlainText().runes.where((r) => !(r >= 0xE000 && r <= 0xF8FF) && r < 0xF0000))
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim();
        if (t.isNotEmpty) textos.add(t);
      } else if (w is EditableText) {
        textos.add('[campo]');
        return;
      }
      x.visitChildren(ver);
    }

    ver(e);
    return textos;
  }

  // ------------------------------------------------------------- capturas

  Future<void> _capturar(String pantalla) async {
    // Dos de cada clase (la de Física y la de Química son iguales).
    if (_capturadas.where((p) => _generica(p) == _generica(pantalla)).length >= 2) return;
    if (!_capturadas.add(pantalla)) return;
    final n = _capturadas.length.toString().padLeft(3, '0');
    final nombre = '${inicio.name}_${n}_${_slug(pantalla)}';
    try {
      await expectLater(find.byType(AppEstudios), matchesGoldenFile('capturas/${c.nombre}/$nombre.png'));
    } on Object catch (e) {
      _nota('No se ha podido capturar «$pantalla»: $e', _donde);
    }
  }

  static String _slug(String s) {
    final limpio = s
        .toLowerCase()
        .replaceAll(RegExp('[áà]'), 'a')
        .replaceAll(RegExp('[éè]'), 'e')
        .replaceAll(RegExp('[íì]'), 'i')
        .replaceAll(RegExp('[óò]'), 'o')
        .replaceAll(RegExp('[úùü]'), 'u')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp('[^a-z0-9]+'), '_')
        .replaceAll(RegExp('^_+|_+\$'), '');
    return limpio.length > 60 ? limpio.substring(0, 60) : limpio;
  }

  // -------------------------------------------------------------- informe

  void _error(FlutterErrorDetails d) {
    final texto = '$d ${d.stack ?? ''}';
    _problema(_resumir(d.exceptionAsString(), texto), _donde);
  }

  /// Primera línea del error + dónde está en el código de la app.
  static String _resumir(String excepcion, String completo) {
    final primera = excepcion.split('\n').firstWhere((l) => l.trim().isNotEmpty, orElse: () => excepcion).trim();
    final sitios = RegExp(r'app_estudios/(?:lib/)?((?:features|comunes|core|datos|escritorio|theme|widgets_android|navegacion|app)[\w/]*\.dart):(\d+)')
        .allMatches(completo)
        .map((m) => '${m.group(1)}:${m.group(2)}')
        .toSet()
        .take(3)
        .join(', ');
    final tipo = excepcion.contains('MissingPluginException') ? '[plataforma] ' : '';
    return '$tipo$primera${sitios.isEmpty ? '' : '  ($sitios)'}';
  }

  void _problema(String que, String donde) => _apuntar(_problemas, que, donde);
  void _nota(String que, String donde) => _apuntar(_notas, que, donde);

  static void _apuntar(Map<String, List<String>> mapa, String que, String donde) {
    final lista = mapa.putIfAbsent(que, () => []);
    if (lista.length < 3 && !lista.contains(donde)) lista.add(donde);
  }

  static String _texto(List<_Paso> ruta) => ruta.isEmpty ? '(inicio)' : ruta.join(' › ');

  void _escribirInforme(Duration duracion) {
    final b = StringBuffer()
      ..writeln('RECORRIDO ${c.nombre} · ${inicio.titulo}')
      ..writeln('${c.ancho.toInt()}x${c.alto.toInt()} · ${c.plataforma.name} · ${c.guardado}')
      ..writeln('$_toques toques · ${_capturadas.length} pantallas · ${duracion.inSeconds} s')
      ..writeln()
      ..writeln('PROBLEMAS (${_problemas.length})');
    for (final MapEntry(key: que, value: donde) in _problemas.entries) {
      b.writeln('- $que');
      for (final d in donde) {
        b.writeln('    en: $d');
      }
    }
    b
      ..writeln()
      ..writeln('NOTAS (${_notas.length})');
    for (final MapEntry(key: que, value: donde) in _notas.entries) {
      b.writeln('- $que');
      for (final d in donde) {
        b.writeln('    en: $d');
      }
    }
    b
      ..writeln()
      ..writeln('PANTALLAS')
      ..writeAll(_capturadas.map((p) => '- $p\n'));
    final carpeta = Directory('$_carpeta/informe')..createSync(recursive: true);
    File('${carpeta.path}/${c.nombre}_${inicio.name}.txt').writeAsStringSync(b.toString());
  }
}
