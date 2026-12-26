// El ecosistema (tus apps conectadas) con un servidor de mentira: aplicar lo
// que mandan Cristal, el bloqueador o Jarvis, publicar el resumen y la pantalla
// de Ajustes.
import 'package:app_estudios/core/avisos.dart';
import 'package:app_estudios/core/formato.dart';
import 'package:app_estudios/core/preferencias.dart';
import 'package:app_estudios/core/reloj.dart';
import 'package:app_estudios/datos/base_datos.dart';
import 'package:app_estudios/datos/copia_seguridad.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/ecosistema/aplicar_eco.dart';
import 'package:app_estudios/features/ecosistema/castigos.dart';
import 'package:app_estudios/features/ecosistema/eco_provider.dart';
import 'package:app_estudios/features/ecosistema/modelos.dart';
import 'package:app_estudios/features/examenes/modelos.dart';
import 'package:app_estudios/features/habitos/modelos.dart';
import 'package:app_estudios/features/pomodoro/modelos.dart';
import 'package:app_estudios/features/pomodoro/pomodoro_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_test.dart' show arrancar;
import 'ayuda.dart';
import 'eco_falso.dart';

/// Lunes 23 de noviembre de 2026, 18:30.
final _ahora = DateTime(2026, 11, 23, 18, 30);

void main() {
  setUpAll(() => initializeDateFormatting(kLocale));

  late ProviderContainer contenedor;
  late ServicioEcoMemoria servidor;
  late BaseDatos db;
  late Repositorio repo;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    db = baseDatosDePrueba();
    repo = Repositorio(db);
    servidor = ServicioEcoMemoria(reloj: () => _ahora);
    contenedor = ProviderContainer(overrides: [
      preferenciasProvider.overrideWithValue(prefs),
      baseDatosProvider.overrideWithValue(db),
      avisosProvider.overrideWithValue(ServicioAvisosNulo()),
      ahoraProvider.overrideWithValue(_ahora),
      servicioEcoProvider.overrideWithValue(servidor),
    ]);
  });

  tearDown(() async {
    contenedor.dispose();
    await db.close();
  });

  EventoEco evento(String tipo, Map<String, Object?> datos, {int id = 1, DateTime? en}) =>
      EventoEco(id: id, tipo: tipo, datos: datos, creadoEn: en ?? _ahora, aparato: 'PC de casa');

  // Un proveedor solo para tener un Ref con el que crear el aplicador.
  final aplicadorProvider = Provider<AplicadorEco>(AplicadorEco.new);
  Future<String> aplicar(EventoEco e) => contenedor.read(aplicadorProvider).aplicar(e);

  group('Aplicar lo que llega', () {
    test('habito.hecho: lo busca por icono o por el nombre (sin tildes) y lo marca', () async {
      await repo.guardarHabito(const Habito(id: 'agua', nombre: 'Beber agua', icono: 'agua', dias: {1, 2, 3, 4, 5, 6, 7}), nuevo: true);
      await repo.guardarHabito(const Habito(id: 'est', nombre: 'Estudiar Física', icono: 'estudiar', dias: {1}), nuevo: true);

      expect(await aplicar(evento('habito.hecho', {'buscar': 'AGUA'})), 'Beber agua');
      expect(await aplicar(evento('habito.hecho', {'buscar': 'fisica', 'fecha': '2026-11-22'})), 'Estudiar Física');
      expect(await aplicar(evento('habito.hecho', {'icono': 'agua', 'buscar': 'nada'})), 'Beber agua');
      final registros = await repo.verRegistrosHabito().first;
      expect(registros['agua'], {DateTime(2026, 11, 23)});
      expect(registros['est'], {DateTime(2026, 11, 22)});
      // Por id (el launcher), aunque el nombre no encaje.
      expect(await aplicar(evento('habito.hecho', {'id': 'est', 'buscar': 'otro nombre'})), 'Estudiar Física');

      // Desmarcar.
      await aplicar(evento('habito.hecho', {'buscar': 'agua', 'hecho': false}));
      expect((await repo.verRegistrosHabito().first)['agua'] ?? const <DateTime>{}, isEmpty);

      await expectLater(aplicar(evento('habito.hecho', {'buscar': 'natación'})), throwsA(isA<ErrorEco>()));

      // Varios con el mismo icono: el que toca ese día (el 23 es lunes; el 24, martes).
      await repo.guardarHabito(const Habito(id: 'm', nombre: 'Estudiar el martes', icono: 'libro', dias: {2}), nuevo: true);
      await repo.guardarHabito(const Habito(id: 'l', nombre: 'Estudiar entre semana', icono: 'libro', dias: {1, 3}), nuevo: true);
      expect(await aplicar(evento('habito.hecho', {'icono': 'libro'})), 'Estudiar entre semana');
      expect(await aplicar(evento('habito.hecho', {'icono': 'libro', 'fecha': '2026-11-24'})), 'Estudiar el martes');
      await expectLater(aplicar(evento('habito.hecho', {})), throwsA(isA<ErrorEco>()));
    });

    test('tarea.nueva: con su asignatura y fecha, y repetirla no la duplica', () async {
      final fq = await repo.guardarAsignatura(nombre: 'Física y Química', colorId: 'tonal:menta');
      await repo.guardarAsignatura(nombre: 'Matemáticas I', colorId: 'tonal:lavanda');

      final e = evento('tarea.nueva',
          {'titulo': 'Examen de Física', 'tipo': 'examen', 'fecha': '2026-11-26T09:30', 'asignatura': 'fisica', 'detalle': 'Temas 3 y 4'},
          id: 41);
      expect(await aplicar(e), 'id:eco-41');
      expect(await aplicar(e), 'id:eco-41');
      final tareas = await repo.verTareas().first;
      expect(tareas, hasLength(1));
      final t = tareas.single;
      expect((t.id, t.tipo, t.titulo, t.asignaturaId, t.detalle, t.fecha, t.origen),
          ('eco-41', TipoTarea.examen, 'Examen de Física', fq, 'Temas 3 y 4', DateTime(2026, 11, 26), 'eco'));

      // Sin tipo: una tarea normal; tipo raro, también.
      await aplicar(evento('tarea.nueva', {'titulo': 'Traer la bata', 'tipo': 'raro'}, id: 42));
      expect((await repo.verTareas().first).firstWhere((x) => x.id == 'eco-42').tipo, TipoTarea.tarea);

      await aplicar(evento('tarea.hecha', {'id': 'eco-41'}));
      expect((await repo.verTareas().first).firstWhere((x) => x.id == 'eco-41').hecha, isTrue);

      await expectLater(aplicar(evento('tarea.nueva', {'titulo': '  '})), throwsA(isA<ErrorEco>()));
      await expectLater(aplicar(evento('tarea.hecha', {'id': "x'; drop"})), throwsA(isA<ErrorEco>()));
    });

    test('estudio.castigo: suma al objetivo de hoy (una vez por castigo) y alarga el Pomodoro', () async {
      expect(contenedor.read(objetivoHoyProvider), 60);
      expect(await aplicar(evento('estudio.castigo', {'minutos': 5, 'motivo': 'Reels de Instagram'}, id: 7)),
          '+5 min (hoy: 5 de castigo)');
      // El mismo castigo otra vez (p. ej. desde otro aparato): no cuenta.
      await aplicar(evento('estudio.castigo', {'minutos': 5}, id: 7));
      expect(contenedor.read(castigoHoyProvider), 5);
      expect(contenedor.read(objetivoHoyProvider), 65);

      // Con el Pomodoro de concentración en marcha, se alarga.
      final p = contenedor.read(pomodoroProvider.notifier)..empezar();
      final fin = contenedor.read(pomodoroProvider).fin!;
      expect(await aplicar(evento('estudio.castigo', {'minutos': '3'}, id: 8)), '+3 min (hoy: 8 de castigo)');
      expect(contenedor.read(pomodoroProvider).fin, fin.add(const Duration(minutes: 3)));
      // Un castigo de hace una hora cuenta para hoy, pero no alarga el Pomodoro.
      await aplicar(evento('estudio.castigo', {'minutos': 2}, id: 9, en: _ahora.subtract(const Duration(hours: 1))));
      expect(contenedor.read(pomodoroProvider).fin, fin.add(const Duration(minutes: 3)));
      expect(contenedor.read(objetivoHoyProvider), 70);
      p.reiniciar();

      // Uno de ayer no cuenta para hoy.
      await aplicar(evento('estudio.castigo', {'minutos': 4}, id: 10, en: _ahora.subtract(const Duration(days: 1))));
      expect(contenedor.read(castigoHoyProvider), 10);

      await expectLater(aplicar(evento('estudio.castigo', {'minutos': 0}, id: 11)), throwsA(isA<ErrorEco>()));
      await expectLater(aplicar(evento('estudio.castigo', {'minutos': 31}, id: 12)), throwsA(isA<ErrorEco>()));
      await expectLater(aplicar(evento('estudio.castigo', {'minutos': 2.5}, id: 13)), throwsA(isA<ErrorEco>()));

      // Los castigos son de este aparato: ni en la copia ni en la sincronización.
      expect(seGuardaEnCopia('eco.castigos'), isFalse);
    });

    test('estudio.sesion: apunta minutos estudiados fuera del Pomodoro', () async {
      final fq = await repo.guardarAsignatura(nombre: 'Física y Química', colorId: 'tonal:menta');
      expect(await aplicar(evento('estudio.sesion', {'minutos': 30, 'asignatura': 'Física'}, id: 3)), '30 min de Física y Química');
      expect(await aplicar(evento('estudio.sesion', {'minutos': 30, 'asignatura': 'Física'}, id: 3)), '30 min de Física y Química');
      final sesiones = await repo.verSesiones(desde: DateTime(2026, 11, 1)).first;
      expect(sesiones, hasLength(1));
      expect((sesiones.single.minutos, sesiones.single.asignaturaId, sesiones.single.inicio), (30, fq, DateTime(2026, 11, 23, 18)));
      await expectLater(aplicar(evento('estudio.sesion', {'minutos': 500})), throwsA(isA<ErrorEco>()));
    });

    test('pomodoro.accion: solo si es de ahora mismo', () async {
      expect(await aplicar(evento('pomodoro.accion', {'accion': 'empezar'}, en: _ahora.subtract(const Duration(minutes: 30)))),
          'caducado');
      expect(contenedor.read(pomodoroProvider).enMarcha, isFalse);
      expect(await aplicar(evento('pomodoro.accion', {'accion': 'empezar'})), 'ok');
      expect(contenedor.read(pomodoroProvider).enMarcha, isTrue);
      expect(await aplicar(evento('pomodoro.accion', {'accion': 'pausar'})), 'ok');
      expect(contenedor.read(pomodoroProvider).enPausa, isTrue);
      await expectLater(aplicar(evento('pomodoro.accion', {'accion': 'bailar'})), throwsA(isA<ErrorEco>()));
      contenedor.read(pomodoroProvider.notifier).reiniciar();
    });

    test('Lo que no entiende lo deja para otro (no lo marca)', () async {
      await expectLater(aplicar(evento('luces.encender', {})), throwsA(isA<EventoDesconocido>()));
    });

    test('Las fechas: día, día y hora, o milisegundos', () {
      expect(fechaEco('2026-11-26'), DateTime(2026, 11, 26));
      expect(fechaEco('2026-11-26T18:30'), DateTime(2026, 11, 26, 18, 30));
      expect(fechaEco(DateTime(2026, 11, 26, 9).millisecondsSinceEpoch), DateTime(2026, 11, 26, 9));
      expect(fechaEco('mañana'), isNull);
      expect(fechaEco(null), isNull);
    });
  });

  group('La conexión', () {
    EcoNotifier eco() => contenedor.read(ecoProvider.notifier);

    test('Empezar aquí: se conecta como principal y publica el resumen', () async {
      servidor.mandar('habito.hecho', {'buscar': 'agua'}); // de antes de conectar: no se aplica
      await repo.guardarHabito(const Habito(id: 'agua', nombre: 'Beber agua', icono: 'agua', dias: {1, 2, 3, 4, 5}), nuevo: true);

      await eco().crear('Galaxy A57');
      final estado = contenedor.read(ecoProvider);
      expect((estado.conectado, estado.soyPrincipal, estado.nombre, estado.error), (true, true, 'Galaxy A57', null));
      expect(estado.ultimaVez, isNotNull);
      expect(servidor.hechos, isEmpty);
      expect((await repo.verRegistrosHabito().first)['agua'], isNull);
      final resumen = servidor.publicados['glaux.resumen']!;
      expect(resumen['aparato'], 'Galaxy A57');
      expect(resumen['hoy'], '2026-11-23');

      // Lo que llega después, sí.
      final id = servidor.mandar('habito.hecho', {'buscar': 'agua'});
      await eco().ponerseAlDia();
      expect(servidor.hechos[id], 'Beber agua');
      expect((await repo.verRegistrosHabito().first)['agua'], {DateTime(2026, 11, 23)});
      final llegada = contenedor.read(ecoProvider).llegadas.first;
      expect((llegada.texto, llegada.desde, llegada.error), ('Hábito hecho: Beber agua', 'PC de casa', false));

      // Los errores se cuentan al que lo mandó; lo desconocido se deja; lo de otros no se toca.
      final malo = servidor.mandar('habito.hecho', {'buscar': 'natación'});
      final raro = servidor.mandar('luces.encender', {});
      final otro = servidor.mandar('pantalla.bloquear', {}, para: 'bloqueador');
      await eco().ponerseAlDia();
      expect(servidor.hechos[malo], 'error: no hay ningún hábito que se llame así');
      expect(servidor.hechos.containsKey(raro), isFalse);
      expect(servidor.hechos.containsKey(otro), isFalse);
      expect(contenedor.read(ecoProvider).llegadas.first.error, isTrue);
    });

    test('Un Glaux que se unió como «lucero» pasa a «glaux» una vez, y lo de «lucero» ya no lo lee', () async {
      await eco().crear('Galaxy A57');
      servidor.tipo = 'lucero'; // como si se hubiera unido con una versión de antes del cambio de nombre
      await eco().ponerseAlDia();
      expect((servidor.tipo, servidor.cambiosDeTipo), ('glaux', 1));
      await eco().ponerseAlDia();
      expect(servidor.cambiosDeTipo, 1);
      // El servidor ya copia lo de 'lucero' a 'glaux': si leyera los dos, lo aplicaría dos veces.
      final viejo = servidor.mandar('estudio.castigo', {'minutos': 5}, para: 'lucero');
      final nuevo = servidor.mandar('estudio.castigo', {'minutos': 3});
      await eco().ponerseAlDia();
      expect(servidor.hechos.containsKey(viejo), isFalse);
      expect(servidor.hechos.containsKey(nuevo), isTrue);
      expect(contenedor.read(castigoHoyProvider), 3);
    });

    test('Un evento que ya aplicó otro Glaux también se aplica aquí, sin pisar su resultado', () async {
      await eco().crear('Tablet');
      final id = servidor.mandar('estudio.castigo', {'minutos': 5});
      servidor.hechos[id] = '+5 min (desde el móvil)';
      await eco().ponerseAlDia();
      expect(contenedor.read(castigoHoyProvider), 5);
      expect(servidor.hechos[id], '+5 min (desde el móvil)');
    });

    test('Con un código, y sin ser el principal no publica hasta que se lo pides', () async {
      servidor
        ..enCasa = true
        ..principal = false;
      await servidor.nuevoCodigo();
      servidor.enCasa = false;
      await expectLater(eco().unirse('zzzz-2222', 'PC'), throwsA(isA<ErrorEco>()));
      expect(contenedor.read(ecoProvider).conectado, isFalse);
      await eco().unirse('abcd-2345', 'PC');
      expect(contenedor.read(ecoProvider).conectado, isTrue);
      expect(contenedor.read(ecoProvider).soyPrincipal, isFalse);
      expect(servidor.publicaciones, 0);
      await eco().publicarResumen();
      expect(servidor.publicaciones, 0);

      await eco().hacerPrincipal();
      expect(contenedor.read(ecoProvider).soyPrincipal, isTrue);
      expect(servidor.publicaciones, 1);
    });

    test('Sin internet no se rompe nada: lo cuenta y lo aplica más tarde', () async {
      await eco().crear('Galaxy A57');
      final id = servidor.mandar('estudio.castigo', {'minutos': 5});
      servidor.sinRed = true;
      await eco().ponerseAlDia();
      expect(contenedor.read(ecoProvider).error, 'Sin conexión a internet.');
      expect(contenedor.read(castigoHoyProvider), 0);
      servidor.sinRed = false;
      await eco().ponerseAlDia();
      expect(contenedor.read(ecoProvider).error, isNull);
      expect(servidor.hechos[id], '+5 min (hoy: 5 de castigo)');
    });

    test('Si lo quitan desde otro aparato, se da cuenta y se desconecta', () async {
      await eco().crear('Galaxy A57');
      servidor.enCasa = false;
      await eco().ponerseAlDia();
      final e = contenedor.read(ecoProvider);
      expect(e.conectado, isFalse);
      expect(e.error, contains('ya no está conectado'));
      expect(contenedor.read(preferenciasProvider).getBool('eco.conectado'), isNull);
    });

    test('Desconectar: sale de la casa y olvida todo', () async {
      await eco().crear('Galaxy A57');
      await eco().desconectar();
      expect(servidor.enCasa, isFalse);
      expect(contenedor.read(ecoProvider).conectado, isFalse);
      expect(contenedor.read(preferenciasProvider).getKeys().where((k) => k.startsWith('eco.') && k != 'eco.nombre'), isEmpty);
    });

    test('Escucha en tiempo real: lo que llega se aplica solo', () async {
      await repo.guardarHabito(const Habito(id: 'gym', nombre: 'Ir al gym', icono: 'gimnasio', dias: {1}), nuevo: true);
      await eco().crear('Galaxy A57');
      eco().escuchar();
      servidor.mandar('habito.hecho', {'icono': 'gimnasio'}, aparato: 'Stream Deck');
      await pumpEventQueue();
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect((await repo.verRegistrosHabito().first)['gym'], {DateTime(2026, 11, 23)});
      eco().callar();
    });
  });

  test('El resumen: la semana de clases, lo pendiente, los hábitos y el estudio', () async {
    final fq = await repo.guardarAsignatura(nombre: 'Física y Química', colorId: 'tonal:menta');
    await repo.ponerClase(diaSemana: 1, franja: 0, asignaturaId: fq, aula: 'B12');
    await repo.guardarTarea(Tarea(id: 't1', tipo: TipoTarea.examen, titulo: 'Examen', fecha: DateTime(2026, 11, 26), asignaturaId: fq));
    await repo.guardarTarea(Tarea(id: 't2', tipo: TipoTarea.tarea, titulo: 'Hecha', fecha: DateTime(2026, 11, 24), hecha: true));
    await repo.guardarTarea(Tarea(id: 't3', tipo: TipoTarea.tarea, titulo: 'Muy vieja', fecha: DateTime(2026, 10, 1)));
    await repo.guardarTarea(const Tarea(id: 't4', tipo: TipoTarea.otro, titulo: 'Sin fecha'));
    await repo.guardarHabito(const Habito(id: 'agua', nombre: 'Beber agua', icono: 'agua', dias: {1, 3}, hora: 18 * 60 + 30), nuevo: true);
    await repo.marcarHabito('agua', DateTime(2026, 11, 23), hecho: true);
    await repo.marcarHabito('agua', DateTime(2026, 10, 1), hecho: true);
    await repo.anadirSesion(SesionEstudio(id: 's1', inicio: DateTime(2026, 11, 23, 17), minutos: 25));
    await contenedor.read(castigosProvider.notifier).anadir(Castigo(id: 'eco-1', fecha: DateTime(2026, 11, 23), minutos: 5));

    final eco = contenedor.read(ecoProvider.notifier);
    await eco.crear('Galaxy A57');
    final r = servidor.publicados['glaux.resumen']!;
    expect(r['v'], 1);
    expect(r['asignaturas'], [
      {'id': fq, 'nombre': 'Física y Química', 'color': isA<String>()},
    ]);
    expect(r['clases'], [
      {'dia': 1, 'inicio': '08:30', 'fin': '09:25', 'asignatura': fq, 'aula': 'B12'},
    ]);
    expect((r['recreos'] as List).first, {'dia': 1, 'inicio': '11:15', 'fin': '11:45'});
    expect([for (final t in r['tareas'] as List) (t as Map)['id']], ['t1', 't4']);
    expect((r['tareas'] as List).first, {
      'id': 't1',
      'tipo': 'examen',
      'titulo': 'Examen',
      'fecha': '2026-11-26',
      'asignatura': fq,
      'hecha': false,
    });
    expect(r['habitos'], [
      {
        'id': 'agua',
        'nombre': 'Beber agua',
        'icono': 'agua',
        'dias': [1, 3],
        'hora': '18:30',
        'hechos': ['2026-11-23'],
      },
    ]);
    expect(r['estudio'], {'fecha': '2026-11-23', 'minutosHoy': 25, 'objetivo': 60, 'castigo': 5, 'minutosSemana': 25});
    expect((r['pomodoro'] as Map)['enMarcha'], false);
    expect((r['colores'] as Map)['acento'], matches(RegExp(r'^#[0-9a-f]{6}$')));
  });

  group('La pantalla', () {
    testWidgets('Sin conectar invita a empezar; al empezar se ve conectado, con su código', (tester) async {
      final s = ServicioEcoMemoria(reloj: () => DateTime(2026, 11, 23, 18, 30));
      await arrancar(tester, ahora: DateTime(2026, 11, 23, 18, 30), alto: 2400, mas: [servicioEcoProvider.overrideWithValue(s)]);
      // Sin conectar no habla con el servidor.
      expect(s.preparados, 0);
      // Ajustes está en el menú de Glaux.
      await tester.tap(find.byTooltip('Menú'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(RegExp('^Ajustes')).last);
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Tus apps conectadas'), 300, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text('Tus apps conectadas'));
      await tester.pumpAndSettle();
      expect(find.text('Empezar aquí'), findsOneWidget);
      expect(find.text('Tengo un código'), findsOneWidget);

      await tester.tap(find.text('Empezar aquí'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Nombre de este aparato'), 'Galaxy A57');
      await tester.pump();
      await tester.tap(find.text('Conectar'));
      // Publicar el resumen lee la base de datos (E/S de verdad): hay que darle tiempo real.
      for (var i = 0; i < 10; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expect(find.text('Conectado como «Galaxy A57»'), findsOneWidget);
      expect(find.textContaining('Este es el Glaux principal'), findsOneWidget);
      expect(s.publicados.containsKey('glaux.resumen'), isTrue);

      await tester.scrollUntilVisible(find.text('Sacar un código'), 300, scrollable: find.byType(Scrollable).last);
      await tester.tap(find.text('Sacar un código'));
      await tester.pumpAndSettle();
      expect(find.text('ABCD 2345'), findsOneWidget);
      expect(find.textContaining('Vale hasta las 18:40'), findsOneWidget);
      await tester.tap(find.text('Ya está'));
      await tester.pumpAndSettle();
      expect(find.text('ABCD 2345'), findsNothing);
      expect(find.text('este aparato'), findsNothing); // el subtítulo lleva más cosas
      expect(find.textContaining('este aparato'), findsOneWidget);
    });
  });
}
