// Glaux fase B: cartera de minutos, planificador y llevar los hábitos a Kosmia.
import 'dart:convert';

import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/cartera/cartera.dart';
import 'package:app_estudios/features/habitos/llevar_a_kosmia.dart';
import 'package:app_estudios/features/habitos/modelos.dart';
import 'package:app_estudios/features/planificador/planificador.dart';
import 'package:flutter_test/flutter_test.dart';

import 'ayuda.dart';

void main() {
  const r = ReglasCartera(); // 3 min → 1, tope 60, caduca 7 días, regalo 10
  final ahora = DateTime(2026, 12, 23, 18, 0); // miércoles

  MovimientoCartera gasto(DateTime f, int min, {String app = 'com.instagram.android'}) =>
      MovimientoCartera(id: '$f', fecha: f, tipo: TipoMovimiento.gastado, minutos: min, app: app);

  group('cartera', () {
    test('estudiar da minutos con tope diario y regalo', () {
      final e = Cartera.estado([SesionGanada(fin: DateTime(2026, 12, 23, 17), minutos: 50)], const [], r, ahora);
      expect(e.ganadoHoy, 16); // 50 / 3
      expect(e.saldo, 26); // + 10 de regalo
      expect(e.regaloQueda, 10);
      final mucho = Cartera.estado([
        for (var i = 0; i < 5; i++) SesionGanada(fin: DateTime(2026, 12, 23, 9 + i), minutos: 60),
      ], const [], r, ahora);
      expect(mucho.ganadoHoy, 60); // 100 → tope 60
      expect(mucho.puedeGanarHoy, 0);
    });

    test('se gasta primero el regalo y luego lo más viejo', () {
      final sesiones = [
        SesionGanada(fin: DateTime(2026, 12, 20, 10), minutos: 30), // 10, caduca el 27
        SesionGanada(fin: DateTime(2026, 12, 23, 10), minutos: 30), // 10, caduca el 30
      ];
      final e = Cartera.estado(sesiones, [gasto(DateTime(2026, 12, 23, 12), 15)], r, ahora);
      expect(e.regaloQueda, 0);
      expect(e.saldo, 15); // 30 - 15
      expect(e.gastadoHoy, 15);
    });

    test('caducidad exacta', () {
      final viejo = Cartera.estado([SesionGanada(fin: DateTime(2026, 12, 15, 19), minutos: 30)], const [], r, ahora);
      expect(viejo.saldo, 10); // solo el regalo
      final casi = Cartera.estado([SesionGanada(fin: DateTime(2026, 12, 17, 9), minutos: 30)], const [], r, ahora);
      expect(casi.saldo, 20);
      expect(casi.caducaPronto, 10); // caduca el 24 a las 9
    });

    test('un castigo sin saldo deja deuda y se paga con lo siguiente', () {
      final castigo = MovimientoCartera(id: 'c', fecha: DateTime(2026, 12, 22, 20), tipo: TipoMovimiento.castigo, minutos: 5);
      final conDeuda = Cartera.estado(const [], [castigo], r, ahora);
      expect(conDeuda.deuda, 5);
      expect(Cartera.puedeGastar(conDeuda, 1), isFalse);
      expect(Cartera.frase(conDeuda, r), contains('Debes 5 min'));
      final pagada = Cartera.estado([SesionGanada(fin: DateTime(2026, 12, 23, 10), minutos: 30)], [castigo], r, ahora);
      expect(pagada.deuda, 0);
      expect(pagada.saldo, 5 + 10);
    });

    test('desbloqueos activos y lo que falta estudiar', () {
      final movs = [gasto(DateTime(2026, 12, 23, 17, 50), 15), gasto(DateTime(2026, 12, 23, 12), 5, app: 'com.zhiliaoapp.musically')];
      final d = Cartera.desbloqueadas(movs, ahora);
      expect(d.single.app, 'com.instagram.android');
      expect(d.single.hasta, DateTime(2026, 12, 23, 18, 5));
      final e = Cartera.estado(const [], const [], r, ahora);
      expect(Cartera.faltaEstudiar(e, 15, r), 15); // faltan 5 min libres → 15 de estudio
      expect(Cartera.faltaEstudiar(e, 5, r), 0);
    });

    test('reglas desde JSON con límites', () {
      final x = ReglasCartera.deJson({'minutosPorCredito': 0, 'topeDiario': 9999, 'caducaDias': 3});
      expect(x.minutosPorCredito, 1);
      expect(x.topeDiario, 600);
      expect(x.caducaDias, 3);
      expect(x.regaloDiario, 10);
    });
  });

  group('planificador', () {
    Plan plan(String tipo, String clave, String texto, {bool hecho = false, int orden = 0, int? valor, Map<String, Object?> datos = const {}}) =>
        Plan(id: '$tipo$clave$texto', tipo: tipo, clave: clave, texto: texto, hecho: hecho, orden: orden, valor: valor, datos: datos, creado: ahora);

    test('claves de día, semana ISO y mes', () {
      expect(claveDia(DateTime(2026, 12, 3)), '2026-12-03');
      expect(claveSemana(DateTime(2026, 12, 23)), '2026-W52');
      expect(claveSemana(DateTime(2027, 1, 1)), '2026-W53'); // viernes: aún semana 53 de 2026
      expect(claveSemana(DateTime(2027, 1, 4)), '2027-W01');
      expect(claveMes(DateTime(2026, 2, 1)), '2026-02');
      expect(lunesDe(DateTime(2026, 12, 27)), DateTime(2026, 12, 21));
    });

    test('top 3: como mucho tres y lo pendiente se ofrece, no se arrastra', () {
      final planes = [
        plan(TipoPlan.top3, '2026-12-22', 'Física tema 4', hecho: true),
        plan(TipoPlan.top3, '2026-12-22', 'Llamar a la abuela', orden: 1),
        plan(TipoPlan.top3, '2026-12-22', 'Ordenar el cuarto', orden: 2),
        plan(TipoPlan.top3, '2026-12-23', 'Ordenar el cuarto'),
      ];
      expect(Top3.cabe(planes, ahora), isTrue);
      expect(Top3.pendientes(planes, ahora).map((p) => p.texto), ['Llamar a la abuela']);
      expect(Top3.cumplidos(planes, DateTime(2026, 12, 21), DateTime(2026, 12, 27)), (1, 4));
    });

    test('vaciar la cabeza: trocea y sugiere', () {
      expect(Vaciado.trocear('comprar regalo\n- examen de mates el lunes; llamar a Pablo y luego sacar al perro'), [
        'comprar regalo',
        'examen de mates el lunes',
        'llamar a Pablo',
        'sacar al perro',
      ]);
      expect(Vaciado.sugerencia('Examen de mates el lunes'), DestinoIdea.tarea);
      expect(Vaciado.sugerencia('Llamar a Pablo hoy'), DestinoIdea.top3);
      expect(Vaciado.sugerencia('Limpiar la bici el finde'), DestinoIdea.semana);
    });

    test('tu año en días', () {
      final c = AnoEnDias.celdas(2026, {DateTime(2026, 12, 1): 4}, {DateTime(2026, 12, 1): 120, DateTime(2026, 12, 2): 30}, ahora);
      expect(c.length, 365);
      final dic1 = c.firstWhere((x) => x.fecha == DateTime(2026, 12, 1));
      expect(dic1.nivel, 4);
      expect(dic1.animo, 4);
      expect(c.firstWhere((x) => x.fecha == DateTime(2026, 12, 2)).nivel, 1);
      expect(c.last.nivel, -1);
      expect(AnoEnDias.animoPorMes({DateTime(2026, 12, 1): 4, DateTime(2026, 12, 9): 2}, 2026)[11], 3);
    });

    test('rueda de la vida', () {
      final nov = plan(TipoPlan.rueda, '2026-11', '', datos: {'Estudios': 5, 'Salud': 7, 'Deporte': 8, 'Amigos': 6});
      final dic = plan(TipoPlan.rueda, '2026-12', '', datos: {'Estudios': 7, 'Salud': 4, 'Deporte': 8, 'Amigos': 6, 'Descanso': 15});
      final n = RuedaVida.notas(dic);
      expect(n['Descanso'], 10); // se recorta a 10
      expect(RuedaVida.masFloja(n), 'Salud');
      expect(RuedaVida.cambios(RuedaVida.notas(nov), n), {'Estudios': 2, 'Salud': -3});
      expect(RuedaVida.media(n), closeTo((7 + 4 + 8 + 6 + 10) / 5, 1e-9));
    });

    test('metas de la semana: progreso por partes y pasar a la siguiente', () {
      final planes = [
        plan(TipoPlan.semana, '2026-W51', 'Leer 50 páginas', valor: 50, datos: {'llevas': 20}),
        plan(TipoPlan.semana, '2026-W51', 'Terminar el trabajo de Historia', hecho: true),
        plan(TipoPlan.semana, '2026-W52', 'Ir 3 días al gym'),
      ];
      final pasada = MetasSemana.de(planes, DateTime(2026, 12, 16));
      expect(MetasSemana.progreso(pasada), closeTo((0.4 + 1) / 2, 1e-9));
      final paraPasar = MetasSemana.paraPasar(planes, ahora);
      expect(paraPasar.map((p) => p.texto), ['Leer 50 páginas']);
      final nueva = MetasSemana.pasar(paraPasar.single, ahora, 'n', ahora);
      expect(nueva.clave, '2026-W52');
      expect(nueva.datos['llevas'], 0);
      expect(nueva.datos['viene'], '2026-W51');
    });

    test('carta del domingo', () {
      final c = Carta.escribir(DatosSemana(
        lunes: DateTime(2026, 12, 14),
        minutosEstudio: 310,
        minutosSemanaAnterior: 240,
        minutosPorDia: {DateTime(2026, 12, 16): 120, DateTime(2026, 12, 14): 60},
        tareasHechas: 4,
        top3: (5, 7),
        metas: [plan(TipoPlan.semana, '2026-W51', 'a', hecho: true), plan(TipoPlan.semana, '2026-W51', 'b')],
        habitosCumplidos: 9,
        habitosTocaban: 12,
        animos: [4, 5, 4],
        gimnasio: 3,
        examenesProximos: [('el examen de Física', DateTime(2026, 12, 22))],
        cartaAnterior: '  Esta semana, menos móvil.  ',
      ));
      expect(c.titulo, 'Tu semana del 14 al 20');
      expect(c.lineas.first, 'Estudiaste 5 h 10 min, 1 h 10 min más que la semana pasada.');
      expect(c.lineas, contains('Tu mejor día fue el miércoles (2 h).'));
      expect(c.lineas, contains('Cumpliste 5 de 7 cosas de tus Top 3.'));
      expect(c.lineas, contains('Lograste 1 de 2 metas de la semana.'));
      expect(c.lineas, contains('Hábitos: 75 % de los que tocaban.'));
      expect(c.lineas, contains('El martes 22 tienes el examen de Física.'));
      expect(c.deTiMismo, 'Esta semana, menos móvil.');
      expect(Carta.tocaEnsenar(DateTime(2026, 12, 20, 18)), isTrue);
      expect(Carta.tocaEnsenar(DateTime(2026, 12, 23, 18)), isFalse);
      expect(Carta.semanaQueResume(DateTime(2026, 12, 21, 9)), DateTime(2026, 12, 14));
      expect(Carta.semanaQueResume(DateTime(2026, 12, 20, 18)), DateTime(2026, 12, 14));
    });
  });

  group('llevar a Kosmia', () {
    test('el JSON que entiende Kosmia', () {
      final h = Habito(
        id: 'h1',
        nombre: 'Beber agua',
        icono: 'agua',
        dias: {7, 1, 3},
        hora: 1110,
        hechos: {DateTime(2026, 12, 20), DateTime(2026, 12, 19)},
      );
      final sinHora = Habito(id: 'h2', nombre: 'Leer', icono: 'leer', dias: {1, 2, 3, 4, 5, 6, 7});
      final j = jsonDecode(textoParaKosmia([h, sinHora])) as Map<String, dynamic>;
      expect(j['formato'], 'glaux.habitos');
      final hs = j['habitos'] as List;
      expect(hs[0], {'id': 'h1', 'nombre': 'Beber agua', 'icono': 'agua', 'dias': [1, 3, 7], 'hora': 1110, 'aviso': true, 'orden': 0});
      expect((hs[1] as Map)['aviso'], isFalse); // sin hora no hay aviso
      expect(j['registros'], [
        {'habito': 'h1', 'fecha': '2026-12-19'},
        {'habito': 'h1', 'fecha': '2026-12-20'},
      ]);
    });
  });

  group('base de datos (esquema 12)', () {
    test('planes y movimientos se guardan, se leen y se borran', () async {
      final db = baseDatosDePrueba();
      addTearDown(db.close);
      final repo = Repositorio(db);
      await repo.guardarPlan(Plan(
        id: 'p1',
        tipo: TipoPlan.rueda,
        clave: '2026-12',
        datos: {'Estudios': 7},
        creado: ahora,
      ));
      await repo.guardarPlan(Plan(id: 'p2', tipo: TipoPlan.top3, clave: '2026-12-23', texto: '  Física  ', creado: ahora));
      final todos = await repo.verPlanes().first;
      expect(todos.length, 2);
      final top = await repo.verPlanes(tipo: TipoPlan.top3).first;
      expect(top.single.texto, 'Física');
      expect((await repo.verPlanes(tipo: TipoPlan.rueda).first).single.datos['Estudios'], 7);
      await repo.borrarPlan('p2');
      expect(await repo.verPlanes(tipo: TipoPlan.top3).first, isEmpty);

      await repo.guardarMovimiento(MovimientoCartera(id: 'm1', fecha: ahora, tipo: TipoMovimiento.castigo, minutos: 5, motivo: 'Instagram'));
      final movs = await repo.verMovimientos().first;
      expect(movs.single.tipo, TipoMovimiento.castigo);
      expect(movs.single.motivo, 'Instagram');
      expect(await repo.verSesionesParaCartera().first, isEmpty);
    });
  });
}
