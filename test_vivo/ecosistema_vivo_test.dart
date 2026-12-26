// ignore_for_file: invalid_use_of_visible_for_testing_member
// Prueba EN VIVO del ecosistema contra el Supabase de verdad (necesita internet y
// una casa de prueba con eventos de los otros aparatos). No va con los tests normales:
//   set ECO_CODIGO=ABCD2345 && flutter test test_vivo/ecosistema_vivo_test.dart
//
// Este Lucero se une a la casa (sin ser el principal), lee los eventos que
// mandaron Enfoque, Cristal y Jarvis, los aplica en una base de datos en
// memoria y apunta el resultado; luego se manda uno a sí mismo para ver que
// llega al momento (tiempo real) y que EcoNotifier lo aplica solo.
import 'dart:async';
import 'dart:io';

import 'package:app_estudios/core/avisos.dart';
import 'package:app_estudios/core/preferencias.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/ecosistema/aplicar_eco.dart';
import 'package:app_estudios/features/ecosistema/castigos.dart';
import 'package:app_estudios/features/ecosistema/eco_provider.dart';
import 'package:app_estudios/features/ecosistema/servicio_eco.dart';
import 'package:app_estudios/features/habitos/modelos.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../test/ayuda.dart';

void main() {
  test('Ecosistema en vivo: unirse, leer y aplicar lo de los otros, tiempo real', () async {
    final codigo = Platform.environment['ECO_CODIGO'];
    if (codigo == null) {
      markTestSkipped('Falta ECO_CODIGO');
      return;
    }
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = baseDatosDePrueba();
    final repo = Repositorio(db);
    await repo.guardarHabito(const Habito(id: 'agua', nombre: 'Beber agua', icono: 'agua', dias: {1, 2, 3, 4, 5, 6, 7}), nuevo: true);
    final fq = await repo.guardarAsignatura(nombre: 'Física y Química', colorId: 'tonal:menta');
    final s = ServicioEcoSupabase();
    final contenedor = ProviderContainer(overrides: [
      preferenciasProvider.overrideWithValue(prefs),
      baseDatosProvider.overrideWithValue(db),
      avisosProvider.overrideWithValue(ServicioAvisosNulo()),
      servicioEcoProvider.overrideWithValue(s),
    ]);
    addTearDown(contenedor.dispose);

    // ---- unirse (sin ser el principal: el principal es el Lucero simulado)
    await contenedor.read(ecoProvider.notifier).unirse(codigo, 'Lucero (prueba en vivo)');
    final hola = await s.hola();
    expect(hola.conectado, isTrue);
    expect(hola.soyPrincipal, isFalse);
    expect(contenedor.read(ecoProvider).conectado, isTrue);
    final nombres = [for (final a in await s.aparatos()) a.tipo];
    expect(nombres, containsAll(['lucero', 'bloqueador', 'cristal', 'jarvis']));

    // ---- lo que mandaron antes de unirse: leerlo de verdad y aplicarlo
    final eventos = await s.eventosDesde(0);
    final tipos = {for (final e in eventos) '${e.origen}:${e.tipo}'};
    expect(tipos, containsAll(['jarvis:tarea.nueva', 'bloqueador:estudio.castigo', 'cristal:habito.hecho']));
    final aplicador = contenedor.read(Provider<AplicadorEco>(AplicadorEco.new));
    for (final e in eventos) {
      final r = await aplicador.aplicar(e);
      await s.hecho(e.id, r);
      // ignore: avoid_print
      print('${e.id} ${e.aparato} ${e.tipo} -> $r');
    }
    final tareas = await repo.verTareas().first;
    final examen = tareas.firstWhere((t) => t.titulo == 'Examen de Física');
    expect((examen.tipo.name, examen.asignaturaId, examen.fecha), ('examen', fq, DateTime(2026, 11, 26)));
    expect(tareas.any((t) => t.titulo.startsWith('Recordatorio: Examen de Física') && t.fecha == DateTime(2026, 11, 25)), isTrue);
    expect(contenedor.read(castigoHoyProvider), 5);
    final hoy = DateTime.now();
    expect((await repo.verRegistrosHabito().first)['agua'], contains(DateTime(hoy.year, hoy.month, hoy.day)));

    // ---- tiempo real: un evento nuevo llega solo y EcoNotifier lo aplica
    contenedor.read(ecoProvider.notifier).escuchar();
    await Future<void>.delayed(const Duration(seconds: 3)); // que se suscriba
    await Supabase.instance.client.rpc<dynamic>('eco_enviar', params: {
      'para': 'lucero',
      'tipo': 'tarea.nueva',
      'datos': {'titulo': 'Llevar la bata', 'tipo': 'otro', 'fecha': '2026-11-30'},
    });
    final limite = DateTime.now().add(const Duration(seconds: 20));
    while (DateTime.now().isBefore(limite) && !(await repo.verTareas().first).any((t) => t.titulo == 'Llevar la bata')) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    expect((await repo.verTareas().first).any((t) => t.titulo == 'Llevar la bata'), isTrue, reason: 'no ha llegado en tiempo real');
    expect(contenedor.read(ecoProvider).llegadas.first.texto, 'Nueva tarea: Llevar la bata');
    contenedor.read(ecoProvider.notifier).callar();
  }, timeout: const Timeout(Duration(minutes: 2)));
}
