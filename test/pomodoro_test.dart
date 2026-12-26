import 'package:app_estudios/core/avisos.dart';
import 'package:app_estudios/core/preferencias.dart';
import 'package:app_estudios/datos/repositorio.dart';
import 'package:app_estudios/features/pomodoro/alarma_page.dart';
import 'package:app_estudios/features/pomodoro/modelos.dart';
import 'package:app_estudios/features/pomodoro/pomodoro_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ayuda.dart';

void main() {
  ProviderContainer? creado;
  late PomodoroNotifier pomodoro;
  late DateTime ahora;
  final db = baseDatosDePrueba();

  Future<void> preparar({AjustesPomodoro ajustes = const AjustesPomodoro()}) async {
    SharedPreferences.setMockInitialValues({'pomodoro.ajustes': ajustes.toJson()});
    final prefs = await SharedPreferences.getInstance();
    await db.delete(db.sesionesEstudio).go();
    creado = ProviderContainer(overrides: [
      preferenciasProvider.overrideWithValue(prefs),
      baseDatosProvider.overrideWithValue(db),
      avisosProvider.overrideWithValue(ServicioAvisosNulo()),
    ]);
    ahora = DateTime(2026, 10, 14, 17);
    pomodoro = creado!.read(pomodoroProvider.notifier)..ahora = () => ahora;
  }

  EstadoPomodoro estado() => creado!.read(pomodoroProvider);

  tearDown(() {
    creado?.dispose();
    creado = null;
  });

  test('Después de 4 bloques toca el descanso largo y luego se vuelve a empezar', () {
    const a = AjustesPomodoro();
    expect(siguienteFase(FasePomodoro.concentracion, 1, a), (FasePomodoro.descansoCorto, 1));
    expect(siguienteFase(FasePomodoro.descansoCorto, 1, a), (FasePomodoro.concentracion, 2));
    expect(siguienteFase(FasePomodoro.concentracion, 4, a), (FasePomodoro.descansoLargo, 4));
    expect(siguienteFase(FasePomodoro.descansoLargo, 4, a), (FasePomodoro.concentracion, 1));
  });

  test('Un bloque terminado se guarda y espera a que empieces el descanso', () async {
    await preparar();
    pomodoro.elegirAsignatura('fis');
    pomodoro.empezar();
    expect(estado().fin, DateTime(2026, 10, 14, 17, 25));

    ahora = DateTime(2026, 10, 14, 17, 26);
    pomodoro.ponerseAlDia();
    expect(estado().fase, FasePomodoro.descansoCorto);
    expect(estado().sinEmpezar, isTrue);
    expect(estado().asignaturaId, 'fis');

    final sesiones = await db.select(db.sesionesEstudio).get();
    expect(sesiones.single.minutos, 25);
    expect(sesiones.single.asignaturaId, 'fis');
  });

  test('Pausar guarda lo que queda y seguir lo respeta', () async {
    await preparar();
    pomodoro.empezar();
    ahora = ahora.add(const Duration(minutes: 10));
    pomodoro.pausar();
    expect(estado().restante, const Duration(minutes: 15));
    ahora = ahora.add(const Duration(hours: 1)); // en pausa no corre el tiempo
    pomodoro.empezar();
    expect(estado().fin, ahora.add(const Duration(minutes: 15)));
  });

  test('"Seguir solo": al volver a la app avanza las fases que hayan pasado', () async {
    await preparar(ajustes: const AjustesPomodoro(autoContinuar: true));
    pomodoro.empezar(); // 17:00 concentración (hasta 17:25)
    ahora = DateTime(2026, 10, 14, 17, 57); // pasaron: concentración, descanso, concentración
    pomodoro.ponerseAlDia();
    expect(estado().fase, FasePomodoro.descansoCorto);
    expect(estado().ronda, 2);
    expect(estado().fin, DateTime(2026, 10, 14, 18, 0));
    expect(await db.select(db.sesionesEstudio).get(), hasLength(2));
  });

  test('Saltar no cuenta como estudiado y reiniciar vuelve al principio', () async {
    await preparar();
    pomodoro.empezar();
    pomodoro.saltar();
    expect(estado().fase, FasePomodoro.descansoCorto);
    expect(await db.select(db.sesionesEstudio).get(), isEmpty);
    pomodoro.reiniciar();
    expect((estado().fase, estado().ronda, estado().sinEmpezar), (FasePomodoro.concentracion, 1, true));
  });

  test('Estadísticas de hoy y de la semana', () {
    final sesiones = [
      SesionEstudio(id: '1', asignaturaId: 'fis', inicio: DateTime(2026, 10, 14, 17), minutos: 25),
      SesionEstudio(id: '2', asignaturaId: 'fis', inicio: DateTime(2026, 10, 14, 18), minutos: 25),
      SesionEstudio(id: '3', asignaturaId: 'qui', inicio: DateTime(2026, 10, 12, 18), minutos: 50),
      SesionEstudio(id: '4', inicio: DateTime(2026, 10, 9, 18), minutos: 25), // semana pasada
    ];
    final e = calcularEstadisticas(sesiones, DateTime(2026, 10, 14, 20));
    expect((e.minutosHoy, e.bloquesHoy, e.minutosSemana), (50, 2, 100));
    expect(e.porAsignatura, [('fis', 50), ('qui', 50)]);
  });

  test('Alarma: suena al acabar una fase con la app abierta, no al saltarla ni horas después', () async {
    await preparar();
    pomodoro.empezar();
    ahora = DateTime(2026, 10, 14, 17, 25, 1);
    pomodoro.ponerseAlDia();
    final fin = creado!.read(finDeFaseProvider);
    expect(fin?.terminada, FasePomodoro.concentracion);
    expect(fin?.cuando, DateTime(2026, 10, 14, 17, 25));
    // Lo que dice: el descanso no ha empezado solo, así que el botón grande lo empieza.
    final t = textosAlarma(estado(), const AjustesPomodoro(), ahora);
    expect(t.titulo, 'Bloque terminado');
    expect(t.empezar, FasePomodoro.descansoCorto);

    // Saltar no es acabar.
    pomodoro.empezar();
    final antes = creado!.read(finDeFaseProvider);
    pomodoro.saltar();
    expect(creado!.read(finDeFaseProvider), same(antes));

    // Al volver a la app mucho después, ya ha avisado el móvil: la app no la repite.
    pomodoro.empezar();
    ahora = ahora.add(const Duration(hours: 2));
    pomodoro.ponerseAlDia();
    expect(creado!.read(finDeFaseProvider), same(antes));
  });

  test('Alarma con «seguir solo»: dice lo que ya está en marcha', () async {
    await preparar(ajustes: const AjustesPomodoro(autoContinuar: true));
    pomodoro.empezar();
    ahora = DateTime(2026, 10, 14, 17, 25, 1);
    pomodoro.ponerseAlDia();
    final t = textosAlarma(estado(), const AjustesPomodoro(autoContinuar: true), ahora);
    expect(t.titulo, 'Bloque terminado');
    expect(t.texto, startsWith('Ya va el descanso de 5 min, hasta las 17:30.'));
    expect(t.empezar, isNull);
  });
}
