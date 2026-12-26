import 'dart:convert';

import 'package:app_estudios/core/datos_ejemplo.dart';
import 'package:app_estudios/datos/copia_seguridad.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/yo/modelos.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda.dart';
import 'package:app_estudios/core/compartir.dart';
import 'package:app_estudios/core/preferencias.dart';
import 'package:app_estudios/core/reloj.dart';
import 'package:app_estudios/datos/copia_automatica.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  test('Exportar, borrar todo y recuperar deja los datos como estaban', () async {
    SharedPreferences.setMockInitialValues({
      'perfil.nombre': 'Lucía',
      'colores.acento': 'agua',
      'tema.inicioNoche': 21 * 60,
      'notas.objetivo': 8.5,
      'pomodoro.estado': '{"interno": true}', // no entra en la copia
    });
    final prefs = await SharedPreferences.getInstance();
    final db = baseDatosDePrueba();
    final repo = Repositorio(db);
    await DatosEjemplo.cargarEnBaseDatos(repo, hoy: DateTime(2026, 10, 14));
    await repo.guardarEntrada(EntradaDiario(id: 'd1', fecha: DateTime(2026, 10, 14), texto: 'Buen día', animo: Animo.bien));
    await repo.guardarLibro(const Libro(id: 'l1', titulo: 'Nada', autor: 'Carmen Laforet', estado: EstadoLibro.leyendo, paginas: 300, pagina: 120));
    await repo.guardarMeta(const Meta(id: 'm1', titulo: 'Aprobar todo', pasos: [PasoMeta('Estudiar', hecho: true), PasoMeta('Repasar')]));

    Future<Map<String, int>> contar() async => {
          for (final t in db.allTables) t.actualTableName: (await db.select(t).get()).length,
        };
    final antes = await contar();
    final texto = await CopiaSeguridad.exportarTexto(db, prefs);
    expect(jsonDecode(texto)['ajustes'], isNot(contains('pomodoro.estado')));

    // Se borra todo...
    await repo.borrarTodo();
    await prefs.clear();
    expect((await contar()).values.every((n) => n == 0), isTrue);

    // ...y se recupera.
    final resumen = await CopiaSeguridad.importar(db, prefs, texto);
    expect(await contar(), antes);
    expect(resumen.filas, antes.values.reduce((a, b) => a + b));
    expect(prefs.getString('perfil.nombre'), 'Lucía');
    expect(prefs.getString('colores.acento'), 'agua');
    expect(prefs.getInt('tema.inicioNoche'), 21 * 60);
    expect(prefs.getDouble('notas.objetivo'), 8.5);

    final libro = (await repo.verLibros().first).single;
    expect((libro.titulo, libro.autor, libro.pagina, libro.progreso), ('Nada', 'Carmen Laforet', 120, 0.4));
    final meta = (await repo.verMetas().first).single;
    expect(meta.progreso, 0.5);
    final entrada = (await repo.verDiario().first).single;
    expect((entrada.texto, entrada.animo, entrada.fecha), ('Buen día', Animo.bien, DateTime(2026, 10, 14)));
    await db.close();
  });

  test('Un archivo que no es una copia de Lucero no toca nada', () async {
    SharedPreferences.setMockInitialValues({'perfil.nombre': 'Lucía'});
    final prefs = await SharedPreferences.getInstance();
    final db = baseDatosDePrueba();
    await Repositorio(db).guardarAsignatura(nombre: 'Física', colorId: 'tonal:menta');

    expect(() => CopiaSeguridad.importar(db, prefs, 'hola'), throwsA(isA<CopiaInvalida>()));
    expect(() => CopiaSeguridad.importar(db, prefs, '{"app": "Otra"}'), throwsA(isA<CopiaInvalida>()));
    expect(await db.select(db.asignaturas).get(), hasLength(1));
    expect(prefs.getString('perfil.nombre'), 'Lucía');
    await db.close();
  });

  test('Copia automática: una vez por semana, en Descargas/Lucero', () async {
    SharedPreferences.setMockInitialValues({'perfil.nombre': 'Lucía'});
    final prefs = await SharedPreferences.getInstance();
    final db = baseDatosDePrueba();
    final compartir = _CompartirFalso();
    var ahora = DateTime(2026, 10, 14, 18);
    ProviderContainer contenedor() => ProviderContainer(overrides: [
          preferenciasProvider.overrideWithValue(prefs),
          baseDatosProvider.overrideWithValue(db),
          compartirProvider.overrideWithValue(compartir),
          ahoraProvider.overrideWithValue(ahora),
        ]);

    // La primera vez se hace al momento.
    expect(await contenedor().read(copiaAutomaticaAccionProvider)(), isTrue);
    expect(compartir.guardadas.single.$1, 'glaux-copia-auto-2026-10-14.json');
    expect(CopiaSeguridad.revisar(compartir.guardadas.single.$2).nombre, 'Lucía');
    expect(compartir.guardadas.single.$3, copiasGuardadas);

    // A los 3 días no toca; a la semana, sí.
    ahora = DateTime(2026, 10, 17, 18);
    expect(await contenedor().read(copiaAutomaticaAccionProvider)(), isFalse);
    ahora = DateTime(2026, 10, 21, 18);
    expect(await contenedor().read(copiaAutomaticaAccionProvider)(), isTrue);
    expect(compartir.guardadas, hasLength(2));

    // Desactivada, nunca.
    ahora = DateTime(2026, 11, 30);
    final c = contenedor();
    c.read(copiaAutomaticaProvider.notifier).cambiar(false);
    expect(await c.read(copiaAutomaticaAccionProvider)(), isFalse);
    expect(compartir.guardadas, hasLength(2));
    await db.close();
  });

  test('Si el móvil no puede guardar en Descargas, no se marca como hecha', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = baseDatosDePrueba();
    final c = ProviderContainer(overrides: [
      preferenciasProvider.overrideWithValue(prefs),
      baseDatosProvider.overrideWithValue(db),
      compartirProvider.overrideWithValue(_CompartirFalso(disponible: false)),
      ahoraProvider.overrideWithValue(DateTime(2026, 10, 14)),
    ]);
    expect(await c.read(copiaAutomaticaAccionProvider)(), isFalse);
    expect(prefs.getString(claveUltimaAutomatica), isNull);
    await db.close();
  });
}

class _CompartirFalso extends ServicioCompartir {
  _CompartirFalso({this.disponible = true});

  final bool disponible;

  /// (nombre, texto, cuántas se guardan).
  final guardadas = <(String, String, int)>[];

  @override
  Future<bool> copiaDisponible() async => disponible;

  @override
  Future<bool> guardarCopia(String texto, {required String nombre, int guardar = 4}) async {
    guardadas.add((nombre, texto, guardar));
    return true;
  }
}
