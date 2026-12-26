// Recorridos de la app para los vídeos tutoriales: en cada paso guarda una captura
// y dónde se toca (para dibujar el dedo en el vídeo). No forma parte de los tests normales.
//
// Uso:  flutter test test_redes/tutoriales_test.dart --update-goldens
// Quedan en test_redes/tutoriales/<vídeo>/: 01_<paso>.png, 02_<paso>.png... y pasos.json.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_estudios/app.dart';
import 'package:app_estudios/features/apuntes/archivos.dart';
import 'package:app_estudios/features/apuntes/modelos.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/datos/sincronizacion.dart';
import 'package:app_estudios/features/ajustes/sinc_page.dart';
import 'package:app_estudios/features/horario/foto_horario_page.dart';
import 'package:app_estudios/features/pomodoro/modelos.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

import 'package:shared_preferences/shared_preferences.dart';

import '../test/ayuda.dart';
import '../test/foto_simulada.dart';
import '../test_capturas/capturas_test.dart' show arrancar, cargarFuentes, irAPestana, volver;

/// Va guardando los pasos de un vídeo: la captura de la pantalla y, si se toca algo, dónde.
class Grabacion {
  Grabacion(this.tester, this.video) {
    final dir = Directory('test_redes/tutoriales/$video');
    if (dir.existsSync()) {
      for (final f in dir.listSync().whereType<File>()) {
        f.deleteSync();
      }
    }
  }

  final WidgetTester tester;
  final String video;
  final _pasos = <Map<String, Object?>>[];

  Future<void> _capturar(String paso, Rect? toque) async {
    final archivo = '${(_pasos.length + 1).toString().padLeft(2, '0')}_$paso.png';
    await expectLater(find.byType(AppEstudios), matchesGoldenFile('tutoriales/$video/$archivo'));
    // La captura va a 2 píxeles por punto.
    _pasos.add({
      'paso': paso,
      'captura': archivo,
      if (toque != null) 'toque': [toque.left * 2, toque.top * 2, toque.right * 2, toque.bottom * 2],
    });
  }

  /// La pantalla tal cual.
  Future<void> foto(String paso) => _capturar(paso, null);

  /// La pantalla con [donde] marcado y luego lo toca (si [hacer]). Con [asentar] = false no espera a que
  /// se acaben las animaciones (por si lo que se abre está cargando algo de verdad).
  /// Con [alinear] (0 arriba, 1 abajo) coloca el botón a esa altura de la pantalla.
  Future<void> tocar(Finder donde, String paso, {bool hacer = true, bool asentar = true, double? alinear}) async {
    // Si está más abajo, la lista aún no lo ha construido: se baja hasta él.
    if (donde.evaluate().isEmpty) {
      await tester.scrollUntilVisible(donde, 300,
          scrollable: find.byWidgetPredicate((w) => w is Scrollable && w.axisDirection == AxisDirection.down).first);
      await tester.pumpAndSettle();
    }
    final f = donde.first;
    // Solo se desplaza la pantalla si el botón no se ve entero.
    final pantalla = Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
    if (alinear != null) {
      Scrollable.ensureVisible(tester.element(f), alignment: alinear, duration: const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
    } else if (!pantalla.contains(tester.getRect(f).topLeft) || !pantalla.contains(tester.getRect(f).bottomRight)) {
      await tester.ensureVisible(f);
      await tester.pumpAndSettle();
    }
    await _capturar(paso, tester.getRect(f));
    if (!hacer) return;
    await tester.tap(f);
    if (asentar) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  /// Desplaza la pantalla hasta [que] (más o menos en el centro) y la captura.
  Future<void> ver(Finder que, String paso) async {
    // Lo encuentra aunque esté más abajo (las listas largas no lo construyen hasta que se acerca).
    await tester.scrollUntilVisible(que, 300, scrollable: find.byType(Scrollable).first);
    Scrollable.ensureVisible(tester.element(que.first), alignment: 0.4, duration: const Duration(milliseconds: 1));
    await tester.pumpAndSettle();
    await foto(paso);
  }

  /// Toca un campo de texto y escribe en él.
  Future<void> escribir(Finder campo, String texto, String paso) async {
    await tocar(campo, paso);
    await tester.enterText(campo.first, texto);
    await tester.pumpAndSettle();
  }

  void guardar() {
    File('test_redes/tutoriales/$video/pasos.json')
      ..createSync(recursive: true)
      ..writeAsStringSync(const JsonEncoder.withIndent('  ').convert(_pasos));
  }
}

const _perfil = {'perfil.nombre': 'Lucía', 'perfil.bienvenidaCompletada': true};

const _apuntesFisica = '''
Tema 3. El campo eléctrico

La carga eléctrica es una propiedad de la materia que se mide en culombios.
Las cargas del mismo signo se repelen y las cargas de signo contrario se atraen.
La ley de Coulomb dice que la fuerza entre dos cargas es proporcional al producto de las cargas e inversamente proporcional al cuadrado de la distancia.
El campo eléctrico es la región del espacio donde una carga eléctrica nota una fuerza.
La intensidad del campo eléctrico es la fuerza que actúa sobre la unidad de carga positiva colocada en ese punto.
Las líneas de campo salen de las cargas positivas y entran en las cargas negativas.
El potencial eléctrico es la energía potencial por unidad de carga en un punto del campo.
Superficies equipotenciales: zonas del campo en las que todos los puntos tienen el mismo potencial.
Un condensador es un dispositivo que almacena energía eléctrica entre dos placas separadas.
La capacidad de un condensador se mide en faradios y depende de la forma de las placas y de la distancia entre ellas.
El trabajo para mover una carga entre dos puntos depende de la diferencia de potencial entre ellos.
Dentro de un conductor en equilibrio el campo eléctrico es nulo y la carga se reparte por la superficie.
''';

const _mensajeClase = 'RECORDATORIOS: 1. Examen de física 19 de octubre  2. trabajo de química ( parejas)  '
    '3. Traer para el lunes el dinero de la banda para la orla 7 euros  4. Estudiar biología';

void main() {
  setUpAll(() async {
    await initializeDateFormatting(kLocale);
    await cargarFuentes();
  });

  final martesManana = DateTime(2026, 10, 13, 10, 40);
  final martesNoche = DateTime(2026, 10, 13, 21, 30);

  testWidgets('tutorial: personaliza colores e icono', (tester) async {
    final g = Grabacion(tester, 'colores');
    // Como en la app instalada (en las pruebas el icono es fijo y lo dice).
    const canalIcono = MethodChannel('lucero/icono');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(canalIcono, (llamada) async => llamada.method == 'disponible' ? true : null);
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(canalIcono, null));
    await arrancar(tester, ahora: martesNoche);
    await g.foto('hoy');
    await g.tocar(find.byTooltip('Ajustes'), 'ajustes');
    await g.tocar(find.text('Colores'), 'colores');
    await g.foto('colores_ver');
    await tester.scrollUntilVisible(find.bySemanticsLabel('Combinación Sakura'), 300,
        scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await g.tocar(find.bySemanticsLabel('Combinación Sakura'), 'sakura');
    await g.foto('sakura_ver');
    await g.tocar(find.text('A mano'), 'a_mano');
    await tester.scrollUntilVisible(find.bySemanticsLabel('Acento Cielo'), 300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    await g.tocar(find.bySemanticsLabel('Acento Cielo'), 'acento_cielo');
    await g.foto('cielo_ver');
    volver(tester);
    await tester.pumpAndSettle();
    await g.tocar(find.text('Tema y horario'), 'tema');
    await tester.scrollUntilVisible(find.bySemanticsLabel('Icono: Planeta'), 300);
    await tester.pumpAndSettle();
    await g.tocar(find.bySemanticsLabel('Icono: Planeta'), 'planeta');
    await g.foto('planeta_ver');
    g.guardar();
  });

  testWidgets('tutorial: importar tareas del grupo de clase', (tester) async {
    final g = Grabacion(tester, 'tareas');
    // Lo que hay "copiado" en el móvil: el mensaje del grupo de clase.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (llamada) async {
      if (llamada.method == 'Clipboard.getData') return {'text': _mensajeClase};
      if (llamada.method == 'Clipboard.hasStrings') return {'value': true};
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await arrancar(tester, ahora: martesManana, guardado: _perfil);
    await irAPestana(tester, 'Semana');
    await g.tocar(find.text('Tareas'), 'tareas');
    await g.tocar(find.text('Pegar recordatorios'), 'pegar_recordatorios');
    await g.tocar(find.text('Pegar'), 'pegar');
    await g.foto('detectado');
    await g.tocar(find.textContaining('Añadir'), 'anadir');
    await g.foto('tareas_nuevas');
    g.guardar();
  });

  testWidgets('tutorial: apuntes', (tester) async {
    final g = Grabacion(tester, 'apuntes');
    final raiz = Directory.systemTemp.createTempSync('lucero_tutorial');
    addTearDown(() {
      try {
        raiz.deleteSync(recursive: true);
      } on FileSystemException {
        // En Windows puede seguir abierto: ya lo borrará el sistema.
      }
    });
    await arrancar(tester, ahora: martesNoche, guardado: _perfil, mas: [
      servicioArchivosProvider.overrideWith((ref) => ServicioArchivos(ref.watch(repositorioProvider), raiz: () async => raiz)),
    ], antes: (repo) async {
      final servicio = ServicioArchivos(repo, raiz: () async => raiz);
      final r = await servicio.guardar(
        [ArchivoNuevo(nombre: 'Tema 3 - Campo eléctrico.txt', bytes: Uint8List.fromList(utf8.encode(_apuntesFisica)))],
        const Sitio(asignaturaId: 'fis'),
      );
      await servicio.texto(r.guardados.single); // deja el texto ya leído
      for (final a in [
        Archivo(id: 'a1', nombre: 'Ejercicios campo eléctrico', extension: 'pdf', tamano: 1800000, asignaturaId: 'fis',
            paginas: 4, abiertoEn: DateTime(2026, 10, 12, 18)),
        const Archivo(id: 'a2', nombre: 'Pizarra 13-10', extension: 'jpg', tamano: 1300000, asignaturaId: 'fis'),
        const Archivo(id: 'a3', nombre: 'Tema 2 - Formulación', extension: 'pdf', tamano: 2600000, asignaturaId: 'qui', paginas: 12),
        const Archivo(id: 'a4', nombre: 'Comentario de texto - guía', extension: 'pdf', tamano: 900000, asignaturaId: 'len', paginas: 3),
      ]) {
        await repo.guardarArchivo(a);
      }
    });
    await irAPestana(tester, 'Apuntes');
    await g.foto('apuntes');
    await g.tocar(find.text('Física'), 'fisica');
    await g.tocar(find.byType(FloatingActionButton), 'anadir');
    await g.foto('anadir_ver');
    volver(tester);
    await tester.pumpAndSettle();
    // Las opciones del Tema 3.
    final tema3 = find.ancestor(of: find.text('Tema 3 - Campo eléctrico'), matching: find.byType(InkWell)).first;
    await g.tocar(find.descendant(of: tema3, matching: find.byTooltip('Opciones')), 'opciones');
    await g.foto('opciones_ver');
    g.guardar();
  });

  testWidgets('tutorial: horario desde una foto', (tester) async {
    final g = Grabacion(tester, 'horario');
    final casillas = [for (final f in clasesFoto) f == null ? null : [...f]];
    casillas[4]![4] = 'PROY';
    casillas[2]![0] = 'Fsica';
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 17), guardado: _perfil, mas: [
      lectorFotosProvider.overrideWithValue(LectorFalso(foto(casillas: casillas, horas: horasFoto))),
    ]);
    await irAPestana(tester, 'Semana');
    await g.foto('semana');
    await g.tocar(find.byTooltip('Más opciones'), 'mas');
    await g.tocar(find.text('Horario desde una foto'), 'desde_foto');
    await g.tocar(find.text('Elegir de la galería'), 'galeria');
    await g.foto('revisar');
    await g.tocar(find.bySemanticsLabel(RegExp('^Leído PROY')), 'aclarar');
    await g.escribir(find.byType(TextField), 'Proyecto de investigación', 'nombre');
    await g.tocar(find.byTooltip('Usar este nombre'), 'usar');
    await g.tocar(find.text('Poner este horario'), 'poner');
    await g.tocar(find.text('Cambiar'), 'cambiar');
    await g.foto('nueva_semana');
    g.guardar();
  });

  testWidgets('tutorial: notas, media y EBAU', (tester) async {
    final g = Grabacion(tester, 'notas');
    await arrancar(tester, ahora: martesManana, guardado: {
      ..._perfil,
      'notas.objetivo': 8.5,
      'ebau.datos': '{"mediaBachillerato":8.2,"acceso":{"lengua":7.5,"historia":7,"idioma":8.5,"modalidad":8},'
          '"nombreModalidad":"Matemáticas II","especificas":{"Física":7.5,"Química":8.25},'
          '"carreras":[{"id":"a","nombre":"Ingeniería Aeroespacial","universidad":"UPM","corte":12.9,'
          '"ponderaciones":{"Matemáticas II":0.2,"Física":0.2,"Química":0.1}},'
          '{"id":"b","nombre":"Física","universidad":"UCM","corte":12.1,'
          '"ponderaciones":{"Matemáticas II":0.2,"Física":0.2,"Química":0.2}}]}',
    });
    await irAPestana(tester, 'Notas');
    await g.foto('notas');
    await g.tocar(find.text('Física'), 'fisica');
    await g.foto('fisica_ver');
    await g.tocar(find.byTooltip('Nueva nota'), 'nueva');
    await g.foto('nueva_ver');
    volver(tester);
    await tester.pumpAndSettle();
    volver(tester);
    await tester.pumpAndSettle();
    await g.tocar(find.text('Calculadora EBAU'), 'ebau');
    await g.foto('ebau_ver');
    await g.ver(find.text('Ingeniería Aeroespacial'), 'carreras');
    g.guardar();
  });

  testWidgets('tutorial: pomodoro, progreso y medallas', (tester) async {
    final g = Grabacion(tester, 'pomodoro');
    await arrancar(tester, ahora: DateTime(2026, 10, 14, 17), guardado: _perfil, antes: (repo) async {
      // Meses de estudio con días sueltos (para que el progreso tenga algo que enseñar).
      final ids = ['fis', 'mat', 'qui', 'his', 'ing', null];
      var n = 0;
      for (var i = 1; i < 120; i++) {
        final d = DateTime(2026, 10, 14 - i);
        if ((i * 7) % 5 == 0 || (i % 11 == 3)) continue;
        for (var b = 0; b < 1 + (i * 13) % 4; b++) {
          await repo.anadirSesion(SesionEstudio(id: 'h${n++}', asignaturaId: ids[(i + b) % ids.length],
              inicio: DateTime(d.year, d.month, d.day, 17 + b), minutos: 25));
        }
      }
    });
    await g.tocar(find.text('Pomodoro'), 'pomodoro');
    await g.tocar(find.text('Elegir asignatura'), 'elegir');
    await g.tocar(find.text('Física').last, 'fisica');
    await g.tocar(find.bySemanticsLabel('Empezar'), 'empezar', asentar: false);
    for (var i = 0; i < 64; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await g.foto('contando');
    await g.tocar(find.bySemanticsLabel('Pausar'), 'pausar', asentar: false);
    await tester.pump(const Duration(seconds: 1));
    volver(tester);
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await irAPestana(tester, 'Yo');
    await g.tocar(find.text('Tu progreso'), 'progreso');
    await g.foto('progreso_ver');
    await g.ver(find.textContaining('medallas'), 'medallas');
    await g.tocar(find.textContaining('medallas'), 'abrir_logros');
    await g.foto('logros');
    g.guardar();
  });

  testWidgets('tutorial: sincronizar con el PC', (tester) async {
    final g = Grabacion(tester, 'sinc');
    await arrancar(tester, ahora: martesNoche, guardado: _perfil, mas: [
      servidorSincProvider.overrideWithValue((nombre) => _ServidorFalso(nombre)),
    ]);
    await g.tocar(find.byTooltip('Ajustes'), 'ajustes');
    // Abajo del todo, para que no se vean los ajustes de pruebas (solo existen al programar).
    await g.tocar(find.text('Sincronizar aparatos'), 'sinc', alinear: 0.92);
    await g.foto('sinc_ver');
    // "Esperando al otro aparato…" gira sin parar: se avanza el reloj a mano.
    await g.tocar(find.text('Enseñar mi código'), 'ensenar', asentar: false);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await g.foto('codigo');
    _ServidorFalso.ultimo!.terminar(const ResultadoSinc(filas: 14, ajustes: 2, otro: 'el PC'));
    await tester.pumpAndSettle();
    await g.foto('hecho');
    g.guardar();
  });
}

/// Un "servidor" de sincronizar que no abre nada: enseña un código fijo y termina cuando se le dice.
class _ServidorFalso extends ServidorSinc {
  _ServidorFalso(String nombre) : super(baseDatosDePrueba(), _PrefsVacias(), nombre: nombre) {
    ultimo = this;
  }

  static _ServidorFalso? ultimo;
  final _hecho = StreamController<ResultadoSinc>.broadcast();

  @override
  Stream<ResultadoSinc> get resultados => _hecho.stream;

  @override
  Future<ConexionSinc> abrir({bool soloEsteAparato = false, int puerto = 0}) async =>
      const ConexionSinc(ips: ['192.168.1.37'], puerto: 53123, clave: '482193', nombre: 'el PC');

  void terminar(ResultadoSinc r) => _hecho.add(r);

  @override
  Future<void> dispose() async {}
}

class _PrefsVacias implements SharedPreferences {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
