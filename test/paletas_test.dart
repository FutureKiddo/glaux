import 'package:app_estudios/core/preferencias.dart';
import 'package:app_estudios/theme/paleta_propia.dart';
import 'package:app_estudios/theme/palettes.dart';
import 'package:app_estudios/theme/seleccion_colores.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Contraste mínimo para texto normal (WCAG AA).
const double kMinimo = 4.5;

const temas = [Brightness.dark, Brightness.light];

String nombreTema(Brightness b) => b == Brightness.dark ? 'noche' : 'día';

void comprobar(String que, Color texto, Color fondo) {
  final ratio = contraste(texto, fondo);
  expect(ratio, greaterThanOrEqualTo(kMinimo), reason: '$que: ${ratio.toStringAsFixed(2)}:1');
}

void main() {
  test('La superficie 2 por defecto de noche es exactamente #2C2836', () {
    expect(Paletas.fondo('carbon').superficie2Noche, const Color(0xFF2C2836));
  });

  test('Los ids no se repiten', () {
    for (final ids in [
      Paletas.acentos.map((o) => o.id),
      Paletas.fondos.map((o) => o.id),
      Paletas.tonales.map((o) => o.id),
      Paletas.coloresAsignatura.map((o) => o.id),
    ]) {
      expect(ids.toSet().length, ids.length);
    }
  });

  test('Ningún color de las paletas es blanco o negro puro', () {
    const prohibidos = [Color(0xFFFFFFFF), Color(0xFF000000)];
    final todos = [
      Paletas.textoNoche, Paletas.textoSecundarioNoche, Paletas.textoDia, Paletas.textoSecundarioDia,
      Paletas.sobreAcento,
      for (final a in Paletas.acentos) ...[a.noche, a.dia, a.oscuro],
      for (final f in Paletas.fondos)
        for (final b in temas) ...[f.fondo(b), f.superficie(b), f.superficie2(b)],
      for (final t in Paletas.tonales)
        for (final b in temas) ...[t.par(b).fondo, t.par(b).texto],
    ];
    for (final c in todos) {
      expect(prohibidos, isNot(contains(c)));
    }
  });

  for (final b in temas) {
    group('Tema de ${nombreTema(b)}', () {
      test('Texto principal y secundario se leen en todos los fondos', () {
        for (final f in Paletas.fondos) {
          for (final (nombre, color) in [
            ('fondo', f.fondo(b)),
            ('superficie', f.superficie(b)),
            ('superficie 2', f.superficie2(b)),
          ]) {
            comprobar('Texto sobre ${f.nombre} ($nombre)', Paletas.texto(b), color);
            comprobar('Texto secundario sobre ${f.nombre} ($nombre)', Paletas.textoSecundario(b), color);
          }
        }
      });

      test('Cada acento: su texto encima se lee y él se lee sobre cada fondo', () {
        for (final a in Paletas.acentos) {
          comprobar('Texto sobre acento ${a.nombre}', Paletas.sobreAcento, a.relleno(b));
          for (final f in Paletas.fondos) {
            for (final superficie in [f.fondo(b), f.superficie(b), f.superficie2(b)]) {
              comprobar('Acento ${a.nombre} como texto sobre ${f.nombre}', a.comoTexto(b), superficie);
            }
          }
        }
      });

      test('Cada tarjeta tonal tiene buen contraste', () {
        for (final t in Paletas.tonales) {
          comprobar('Tarjeta ${t.nombre}', t.par(b).texto, t.par(b).fondo);
        }
      });

      test('Cada color de asignatura tiene buen contraste', () {
        for (final o in Paletas.coloresAsignatura) {
          final c = o.resolver(b);
          comprobar('Asignatura ${o.id}', c.texto, c.fondo);
        }
      });

      test('Todas las combinaciones preparadas usan ids que existen', () {
        for (final comb in Paletas.combinaciones) {
          expect(Paletas.acentos.map((o) => o.id), contains(comb.acento), reason: comb.nombre);
          expect(Paletas.fondos.map((o) => o.id), contains(comb.fondo), reason: comb.nombre);
          for (final t in [comb.clases, comb.media, comb.examenes]) {
            expect(Paletas.tonales.map((o) => o.id), contains(t), reason: comb.nombre);
          }
          // Y se pueden resolver a colores sin errores.
          SeleccionColores.de(comb).resolver(b);
        }
      });
    });
  }

  // "Tu color": con cualquier color que elijas, todo tiene que leerse bien.
  group('Tu color', () {
    test('Cualquier matiz, croma y estilo se lee bien de día y de noche', () {
      for (var matiz = 0.0; matiz < 360; matiz += 15) {
        for (final croma in [4.0, 40.0, 100.0]) {
          final semilla = colorDeRueda(matiz, croma, tono: 50).toARGB32();
          for (final estilo in EstiloColor.values) {
            for (final b in temas) {
              final c = coloresDeSemilla(semilla, estilo, b);
              final donde = '${matiz.round()}°/${croma.round()} ${estilo.name} ${nombreTema(b)}';
              for (final (nombre, fondo) in [('fondo', c.fondo), ('superficie', c.superficie), ('superficie 2', c.superficie2)]) {
                comprobar('Texto sobre $nombre ($donde)', c.texto, fondo);
                comprobar('Texto secundario sobre $nombre ($donde)', c.textoSecundario, fondo);
              }
              comprobar('Acento como texto sobre el fondo ($donde)', c.acentoTexto, c.fondo);
              comprobar('Acento como texto sobre la superficie ($donde)', c.acentoTexto, c.superficie);
              comprobar('Texto sobre el acento ($donde)', c.sobreAcento, c.acento);
              for (final (nombre, par) in [
                ('clases', c.tarjetaClases),
                ('media', c.tarjetaMedia),
                ('exámenes', c.tarjetaExamenes),
              ]) {
                comprobar('Tarjeta de $nombre ($donde)', par.texto, par.fondo);
              }
            }
          }
        }
      }
    });
  });

  test('Tu color se guarda, se recuerda y se puede quitar', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    ProviderContainer nuevo() {
      final c = ProviderContainer(overrides: [preferenciasProvider.overrideWithValue(prefs)]);
      addTearDown(c.dispose);
      return c;
    }

    final antes = nuevo();
    final azul = colorDeRueda(250, 50, tono: 50).toARGB32();
    antes
        .read(seleccionColoresProvider.notifier)
        .cambiar(antes.read(seleccionColoresProvider).conSemilla(azul, EstiloColor.vivo));
    // Al volver a abrir la app sigue igual.
    final despues = nuevo().read(seleccionColoresProvider);
    expect(despues.semilla, azul);
    expect(despues.estilo, EstiloColor.vivo);
    expect(despues.resolver(Brightness.dark).acento, coloresDeSemilla(azul, EstiloColor.vivo, Brightness.dark).acento);
    // El icono de la app se queda con el acento preparado más parecido (un azul).
    expect(['cielo', 'pervinca', 'agua', 'lavanda'], contains(despues.acentoId));

    // Volver a una paleta preparada quita tu color (y queda 0, no se borra).
    final c = nuevo();
    c.read(seleccionColoresProvider.notifier).cambiar(c.read(seleccionColoresProvider).copyWith(acentoId: 'lima'));
    expect(prefs.getInt('colores.semilla'), 0);
    expect(nuevo().read(seleccionColoresProvider).propio, isFalse);
  });
}
