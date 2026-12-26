// El resumen que publica el Lucero principal ("lucero.resumen"): la semana
// entera de clases, las tareas pendientes, los hábitos y el estudio de hoy.
// Lo leen el launcher, el bloqueador, Cristal y Jarvis. Formato en
// supabase/ECOSISTEMA.md (súbele la "v" si cambias algo que ya usan).
//
// Los datos se leen directamente de la base de datos (y no de los providers),
// para no publicar un resumen vacío si se pide justo al abrir la app.
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app.dart' show modoTemaActualProvider;
import '../../core/formato.dart';
import '../../core/reloj.dart';
import '../../datos/repositorio.dart';
import '../../theme/seleccion_colores.dart';
import '../horario/horario_provider.dart';
import '../pomodoro/pomodoro_provider.dart';
import 'castigos.dart';

/// "08:30".
String horaEco(int minutos) =>
    '${(minutos ~/ 60).toString().padLeft(2, '0')}:${(minutos % 60).toString().padLeft(2, '0')}';

Future<Map<String, Object?>> resumenEco(Ref ref, {required String aparato}) async {
  final repo = ref.read(repositorioProvider);
  final ahora = ref.read(ahoraProvider);
  final hoy = soloFecha(ahora);

  final asignaturas = await repo.verAsignaturas().first;
  final diasSinClase = await repo.verDiasSinClase().first;
  final horario = construirHorario(
    asignaturas: asignaturas,
    filas: await repo.verClases().first,
    jornada: ref.read(jornadaProvider),
    diasSinClase: diasSinClase.keys.toSet(),
  );
  final tareas = await repo.verTareas().first;
  final habitos = await repo.verHabitos().first;
  final registros = await repo.verRegistrosHabito().first;
  final actividades = await repo.verActividades().first;
  final lunes = DateTime(hoy.year, hoy.month, hoy.day - (hoy.weekday - 1));
  final sesiones = await repo.verSesiones(desde: lunes).first;

  // Colores: los de Lucero ahora mismo (para que el launcher vaya a juego).
  final modo = ref.read(modoTemaActualProvider);
  final brillo = switch (modo) {
    ThemeMode.light => Brightness.light,
    ThemeMode.dark => Brightness.dark,
    ThemeMode.system => PlatformDispatcher.instance.platformBrightness,
  };
  final c = ref.read(seleccionColoresProvider).resolver(brillo);
  String hex(Color x) => '#${(x.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  final desde = hoy.subtract(const Duration(days: 14));
  final hasta = hoy.add(const Duration(days: 60));
  final pendientes = [
    for (final t in tareas)
      if (!t.hecha && (t.fecha == null || (!t.fecha!.isBefore(desde) && !t.fecha!.isAfter(hasta)))) t,
  ]..sort((a, b) => (a.fecha ?? hasta).compareTo(b.fecha ?? hasta));

  final minutosHoy = sesiones.where((s) => soloFecha(s.inicio) == hoy).fold(0, (t, s) => t + s.minutos);
  final p = ref.read(pomodoroProvider);
  final hace14 = hoy.subtract(const Duration(days: 13));

  return {
    'v': 1,
    'generado': DateTime.now().toUtc().toIso8601String(),
    'aparato': aparato,
    'hoy': diaIso(hoy),
    'asignaturas': [
      for (final a in asignaturas) {'id': a.id, 'nombre': a.nombre, 'color': hex(c.asignatura(a.colorId).marca)},
    ],
    'jornada': {'diasLectivos': horario.jornada.diasLectivos.toList()..sort()},
    'clases': [
      for (final x in horario.clases)
        {
          'dia': x.diaSemana,
          'inicio': horaEco(x.inicio),
          'fin': horaEco(x.fin),
          'asignatura': x.asignaturaId,
          if (x.aula != null && x.aula!.isNotEmpty) 'aula': x.aula,
        },
    ],
    'recreos': [
      for (final d in horario.jornada.diasLectivos)
        for (final f in horario.jornada.franjas(d))
          if (f.esRecreo) {'dia': d, 'inicio': horaEco(f.inicio), 'fin': horaEco(f.fin)},
    ],
    'diasSinClase': [
      for (final e in diasSinClase.entries)
        if (!e.key.isBefore(hoy) && !e.key.isAfter(hasta)) {'fecha': diaIso(e.key), 'motivo': e.value},
    ],
    'actividades': [
      for (final a in actividades)
        {
          'nombre': a.nombre,
          'dias': a.dias.toList()..sort(),
          'inicio': horaEco(a.inicio),
          'fin': horaEco(a.fin),
          if (a.lugar != null && a.lugar!.isNotEmpty) 'lugar': a.lugar,
        },
    ],
    'tareas': [
      for (final t in pendientes.take(150))
        {
          'id': t.id,
          'tipo': t.tipo.name,
          'titulo': t.titulo,
          'fecha': t.fecha == null ? null : diaIso(t.fecha!),
          'asignatura': t.asignaturaId,
          if (t.detalle != null && t.detalle!.isNotEmpty) 'detalle': t.detalle,
          'hecha': t.hecha,
        },
    ],
    'habitos': [
      for (final h in habitos)
        {
          'id': h.id,
          'nombre': h.nombre,
          'icono': h.icono,
          'dias': h.dias.toList()..sort(),
          'hora': h.hora == null ? null : horaEco(h.hora!),
          'hechos': [
            for (final d in (registros[h.id] ?? const <DateTime>{}).toList()..sort())
              if (!d.isBefore(hace14)) diaIso(d),
          ],
        },
    ],
    'estudio': {
      'fecha': diaIso(hoy),
      'minutosHoy': minutosHoy,
      'objetivo': ref.read(ajustesPomodoroProvider).objetivoDiario,
      'castigo': minutosDe(ref.read(castigosProvider), hoy),
      'minutosSemana': sesiones.fold(0, (t, s) => t + s.minutos),
    },
    'pomodoro': {
      'fase': p.fase.name,
      'enMarcha': p.enMarcha,
      'enPausa': p.enPausa,
      'fin': p.fin?.toUtc().toIso8601String(),
    },
    'colores': {
      'acento': hex(c.acento),
      'sobreAcento': hex(c.sobreAcento),
      'acentoTexto': hex(c.acentoTexto),
      'fondo': hex(c.fondo),
      'superficie': hex(c.superficie),
      'texto': hex(c.texto),
      'textoSecundario': hex(c.textoSecundario),
      'esOscuro': c.esOscuro,
    },
  };
}
