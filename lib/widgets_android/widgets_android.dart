// Widgets de la pantalla de inicio de Android.
//
// La parte Dart prepara los datos (colores, plan del día por tramos, hábitos,
// próximo examen y Pomodoro) y se los pasa a la parte nativa
// (android/.../widgets/*.kt), que los dibuja con Jetpack Glance.
//
// El plan se calcula para los próximos 7 días y por TRAMOS (de una hora a
// otra): así el widget sabe qué enseñar en cada momento aunque la app esté
// cerrada, y Android lo actualiza al empezar y acabar cada clase.
import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:home_widget/home_widget.dart';
import 'package:material_ui/material_ui.dart';

import '../core/formato.dart';
import '../features/avisos/planificador.dart';
import '../features/examenes/examenes_provider.dart';
import '../features/examenes/modelos.dart';
import '../features/habitos/habitos_provider.dart';
import '../features/habitos/modelos.dart';
import '../features/horario/horario_provider.dart';
import '../features/horario/modelos.dart';
import '../features/hoy/resumen_hoy.dart';
import '../features/notas/modelos.dart';
import '../features/notas/notas_provider.dart';
import '../features/pomodoro/modelos.dart';
import '../features/pomodoro/pomodoro_provider.dart';
import '../theme/ajustes_tema.dart';
import '../theme/colores_comfy.dart';
import '../theme/seleccion_colores.dart';
import '../core/silencio.dart';
import '../features/horario/actividades.dart';
import '../core/preferencias.dart';

/// Nombres de los receptores de Android (android/.../widgets/).
/// Los widgets que se ofrecen (los demás siguen en el código, desactivados en el manifiesto).
const _receptores = [
  'com.nocheconfy.glaux.widgets.ReceptorWidgetHorario',
  'com.nocheconfy.glaux.widgets.ReceptorWidgetTareas',
  'com.nocheconfy.glaux.widgets.ReceptorWidgetTiempo',
  'com.nocheconfy.glaux.widgets.ReceptorWidgetAlarma',
];

/// Color → "#AARRGGBB" (así lo entiende Android).
String hex(Color c) => '#${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';

String _fechaClave(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Los colores del tema en sus dos versiones (el widget elige según la hora).
Map<String, Object> coloresParaWidgets(SeleccionColores sel) {
  Map<String, String> de(Brightness b) {
    final c = sel.resolver(b);
    return {
      'fondo': hex(c.fondo),
      'superficie': hex(c.superficie),
      'superficie2': hex(c.superficie2),
      'texto': hex(c.texto),
      'textoSecundario': hex(c.textoSecundario),
      'acento': hex(c.acento),
      'acentoTexto': hex(c.acentoTexto),
      'sobreAcento': hex(c.sobreAcento),
      'clasesFondo': hex(c.tarjetaClases.fondo),
      'clasesTexto': hex(c.tarjetaClases.texto),
      'examenesFondo': hex(c.tarjetaExamenes.fondo),
      'examenesTexto': hex(c.tarjetaExamenes.texto),
    };
  }

  return {'claro': de(Brightness.light), 'oscuro': de(Brightness.dark)};
}

/// Plan de los próximos [dias] días, por tramos de tiempo.
Map<String, Object> planParaWidgets({
  required DateTime hoy,
  required Horario horario,
  required List<Tarea> tareas,
  required List<Nota> notas,
  required double? objetivo,
  required List<Habito> habitos,
  required AjustesTema horarioDia,
  List<Actividad> actividades = const [],
  int dias = 7,
}) {
  final resultado = <String, Object>{};
  for (var i = 0; i < dias; i++) {
    final dia = DateTime(hoy.year, hoy.month, hoy.day + i);
    final clases = horario.clasesDelDia(dia);
    // Momentos en que cambia lo que hay que enseñar.
    final fronteras = <int>{0, 1440, horarioDia.inicioDia, horarioDia.inicioNoche};
    for (final c in clases) {
      fronteras
        ..add(c.inicio)
        ..add(c.fin);
    }
    if (clases.isNotEmpty) {
      for (final r in horario.recreosDe(dia.weekday)) {
        fronteras
          ..add(r.inicio)
          ..add(r.fin);
      }
    }
    final ordenadas = fronteras.where((m) => m >= 0 && m <= 1440).toList()..sort();
    final tramos = <Map<String, Object?>>[];
    for (var k = 0; k + 1 < ordenadas.length; k++) {
      final desde = ordenadas[k];
      final hasta = ordenadas[k + 1];
      final r = calcularResumen(
        ahora: DateTime(dia.year, dia.month, dia.day, desde ~/ 60, desde % 60),
        horario: horario,
        tareas: tareas,
        cuentaAtras: null,
        notas: notas,
        mediaObjetivo: objetivo,
        habitos: const [],
        horarioDia: horarioDia,
      );
      tramos.add({'desde': desde, 'hasta': hasta, ..._contenidoTramo(r)});
    }
    resultado[_fechaClave(dia)] = {
      'tramos': tramos,
      'habitos': [
        for (final h in habitos.where((h) => h.tocaEl(dia))) {'id': h.id, 'nombre': h.nombre, 'hecho': h.hechoEl(dia)},
      ],
      // Para el widget de "Mañana": lo que hay que tener hecho para ese día.
      'tareas': [
        for (final t in tareas.where((t) => !t.hecha && t.fecha == dia))
          {
            'titulo': t.titulo,
            'tipo': t.tipo.nombre,
            'asignatura': t.asignaturaId == null ? null : horario.asignatura(t.asignaturaId!).nombre,
          },
      ],
      // Para el widget del horario (4×4): las clases del día con su color.
      'nombre': capitalizar(fechaLarga(dia)),
      'clases': [
        for (final c in clases)
          {
            'inicio': c.inicio,
            'fin': c.fin,
            'nombre': horario.asignatura(c.asignaturaId).nombre,
            'aula': c.aula,
            ..._colorAsignatura(horario.asignatura(c.asignaturaId)),
          },
        // Las extraescolares, después de las clases (si hay clase ese día).
        if (clases.isNotEmpty)
          for (final a in actividades.where((a) => a.tocaEl(dia) && a.inicio >= clases.last.fin))
            {
              'inicio': a.inicio,
              'fin': a.fin,
              'nombre': a.nombre,
              'aula': a.lugar,
              'colorClaro': hex(Paletas.colorAsignatura(a.colorId).resolver(Brightness.light).marca),
              'colorOscuro': hex(Paletas.colorAsignatura(a.colorId).resolver(Brightness.dark).marca),
            },
      ],
      'recreos': [
        if (clases.isNotEmpty)
          for (final r in horario.recreosDe(dia.weekday)) {'inicio': r.inicio, 'fin': r.fin},
      ],
    };
  }
  return resultado;
}

/// El color de una asignatura, ya resuelto para el tema claro y el oscuro.
Map<String, Object?> _colorAsignatura(Asignatura? a) => a == null
    ? const {}
    : {
        'colorClaro': hex(Paletas.colorAsignatura(a.colorId).resolver(Brightness.light).marca),
        'colorOscuro': hex(Paletas.colorAsignatura(a.colorId).resolver(Brightness.dark).marca),
      };

/// Qué enseña el widget grande en un tramo: etiqueta, título, detalle y lo siguiente.
Map<String, Object?> _contenidoTramo(ResumenHoy r) {
  const colorDe = _colorAsignatura;
  final inicio = r.proximoInicio;
  final siguienteDia = inicio == null
      ? null
      : '${inicio.titulo.replaceAll('…', '')} ${inicio.primera.asignatura.nombre} · ${hora(inicio.primera.clase.inicio)}';

  if (r.modo == ModoHoy.noche) {
    final principal = r.repasos.firstOrNull;
    return {
      'noche': true,
      'etiqueta': 'Para esta noche',
      'titulo': principal?.titulo ?? 'Noche libre',
      'detalle': principal?.detalle ?? 'Nada pendiente: descansa o lee un rato.',
      'siguiente': siguienteDia,
      ...colorDe(principal?.asignatura),
    };
  }
  if (r.sinHorario) {
    return {'noche': false, 'etiqueta': 'Glaux', 'titulo': 'Pon tu horario', 'detalle': 'Abre la app para empezar.'};
  }
  final despues = r.siguientes.firstOrNull;
  final sig = despues == null ? null : 'Después: ${despues.asignatura.nombre} · ${hora(despues.clase.inicio)}';
  return switch (r.estado) {
    EnClase(:final actual) => {
      'noche': false,
      'etiqueta': 'Ahora',
      'titulo': actual.asignatura.nombre,
      'detalle': [?actual.clase.aula, 'hasta las ${hora(actual.clase.fin)}'].join(' · '),
      'siguiente': sig,
      ...colorDe(actual.asignatura),
    },
    EnRecreo(:final recreo) => {
      'noche': false,
      'etiqueta': 'Recreo',
      'titulo': 'Toca descansar',
      'detalle': 'Vuelves a clase a las ${hora(recreo.fin)}',
      'siguiente': sig,
    },
    AntesDeClase(:final siguiente, :final primeraDelDia) => {
      'noche': false,
      'etiqueta': primeraDelDia ? 'Hoy empiezas con' : 'Siguiente clase',
      'titulo': siguiente.asignatura.nombre,
      'detalle': ['a las ${hora(siguiente.clase.inicio)}', ?siguiente.clase.aula].join(' · '),
      'siguiente': sig,
      ...colorDe(siguiente.asignatura),
    },
    ClasesTerminadas() => {
      'noche': false,
      'etiqueta': 'Clases terminadas',
      'titulo': 'Has terminado por hoy',
      'detalle': siguienteDia ?? 'Sin clases a la vista',
    },
    SinClaseHoy() => {
      'noche': false,
      'etiqueta': 'Hoy no hay clase',
      'titulo': 'Día libre',
      'detalle': siguienteDia ?? 'Sin clases a la vista',
    },
  };
}

/// Próximos exámenes y entregas (el widget cuenta los días que faltan).
List<Map<String, Object?>> examenesParaWidgets(List<Tarea> tareas, Horario horario, DateTime hoy) {
  final proximos =
      tareas
          .where(
            (t) =>
                !t.hecha &&
                t.fecha != null &&
                (t.tipo == TipoTarea.examen || t.tipo == TipoTarea.entrega) &&
                !t.fecha!.isBefore(hoy),
          )
          .toList()
        ..sort((a, b) => a.fecha!.compareTo(b.fecha!));
  return [
    for (final t in proximos.take(10))
      {
        'titulo': t.titulo,
        'asignatura': t.asignaturaId == null ? null : horario.asignatura(t.asignaturaId!).nombre,
        'fecha': _fechaClave(t.fecha!),
        'tipo': t.tipo.nombre,
      },
  ];
}

/// Lo que queda por hacer, para el widget de tareas (exámenes incluidos): primero lo que tiene
/// fecha, lo atrasado arriba; luego lo que no tiene fecha.
Map<String, Object?> tareasParaWidgets(List<Tarea> tareas) {
  final pendientes = tareas.where((t) => !t.hecha).toList()
    ..sort((a, b) {
      final fa = a.fecha, fb = b.fecha;
      final porFecha = fa == null
          ? (fb == null ? 0 : 1)
          : fb == null
              ? -1
              : fa.compareTo(fb);
      return porFecha != 0 ? porFecha : a.id.compareTo(b.id);
    });
  return {
    'total': pendientes.length,
    'lista': [
      for (final t in pendientes.take(8))
        {
          'id': t.id,
          'titulo': t.titulo,
          'fecha': t.fecha == null ? null : _fechaClave(t.fecha!),
          'tipo': t.tipo.name,
        },
    ],
  };
}

Map<String, Object?> pomodoroParaWidgets(EstadoPomodoro e, AjustesPomodoro a, Horario horario) => {
  'estado': e.enMarcha ? 'marcha' : (e.enPausa ? 'pausa' : 'parado'),
  'fase': e.fase.nombre,
  'fin': e.fin?.millisecondsSinceEpoch,
  'minutos': (e.restante ?? a.duracion(e.fase)).inMinutes,
  'asignatura': e.asignaturaId == null ? null : horario.asignatura(e.asignaturaId!).nombre,
};

/// Todo lo que necesitan los widgets, ya en texto JSON.
class DatosWidgets {
  const DatosWidgets(this.porClave);

  /// { clave en las preferencias de los widgets: JSON }.
  final Map<String, String> porClave;

  @override
  bool operator ==(Object other) => other is DatosWidgets && mapEquals(other.porClave, porClave);

  @override
  int get hashCode => Object.hashAll(porClave.values);
}

final datosWidgetsProvider = Provider<DatosWidgets>((ref) {
  final horario = ref.watch(horarioProvider);
  final hoy = ref.watch(hoyProvider);
  final tareas = ref.watch(tareasProvider);
  return DatosWidgets({
    'glaux.colores': jsonEncode(coloresParaWidgets(ref.watch(seleccionColoresProvider))),
    'glaux.plan': jsonEncode(
      planParaWidgets(
        hoy: hoy,
        horario: horario,
        tareas: tareas,
        notas: ref.watch(notasProvider),
        objetivo: ref.watch(mediaObjetivoProvider),
        habitos: ref.watch(habitosVisiblesProvider),
        horarioDia: ref.watch(ajustesTemaProvider),
        actividades: ref.watch(actividadesProvider),
      ),
    ),
    'glaux.examenes': jsonEncode(examenesParaWidgets(tareas, horario, hoy)),
    'glaux.habitos': jsonEncode(habitosParaWidgets(ref.watch(habitosVisiblesProvider), hoy)),
    'glaux.tareas': jsonEncode(tareasParaWidgets(tareas)),
    'glaux.pomodoro': jsonEncode(
      pomodoroParaWidgets(ref.watch(pomodoroProvider), ref.watch(ajustesPomodoroProvider), horario),
    ),
    'glaux.silencio': jsonEncode({
      'activo': ref.watch(ajustesSilencioProvider).enClase,
      'tramos': [
        for (final (desde, hasta) in tramosSilencio(horario, hoy))
          [desde.millisecondsSinceEpoch, hasta.millisecondsSinceEpoch],
      ],
    }),
    'glaux.notifClase': '${ref.watch(ajustesAvisosProvider).claseFija}',
    'glaux.cuenta': switch (ref.watch(cuentaAtrasProvider)) {
      null => 'null',
      final c => jsonEncode({'nombre': c.nombre, 'fecha': _fechaClave(c.fecha)}),
    },
    'glaux.coloresWidget': ref.watch(widgetsCromoProvider)
        ? 'cromo'
        : ref.watch(widgetsColoresFondoProvider)
            ? 'fondo'
            : 'app',
  });
});

/// Todos los hábitos (para el widget de un solo hábito, que se elige al ponerlo), con el día en que
/// se calculó la racha (si el widget lo lee otro día, sabe que la racha puede haber cambiado).
Map<String, Object?> habitosParaWidgets(List<Habito> habitos, DateTime hoy) => {
      'fecha': _fechaClave(hoy),
      'lista': [
        for (final h in habitos)
          {
            'id': h.id,
            'nombre': h.nombre,
            'icono': h.icono,
            'racha': h.racha(hoy),
            'hechoHoy': h.hechoEl(hoy),
          },
      ],
    };

/// Widgets con los colores del fondo de pantalla (Material You, Android 12+).
class WidgetsColoresFondoNotifier extends Notifier<bool> {
  static const _clave = 'colores.widgetsFondo';

  @override
  bool build() => ref.watch(preferenciasProvider).getBool(_clave) ?? false;

  void cambiar(bool v) {
    state = v;
    ref.read(preferenciasProvider).setBool(_clave, v);
  }
}

final widgetsColoresFondoProvider = NotifierProvider<WidgetsColoresFondoNotifier, bool>(
  WidgetsColoresFondoNotifier.new,
);

/// Widgets de cristal oscuro con filo y letras de plata (los del resto del móvil). Es lo de por defecto.
class WidgetsCromoNotifier extends Notifier<bool> {
  static const _clave = 'colores.widgetsCromo';

  @override
  bool build() => ref.watch(preferenciasProvider).getBool(_clave) ?? true;

  void cambiar(bool v) {
    state = v;
    ref.read(preferenciasProvider).setBool(_clave, v);
  }
}

final widgetsCromoProvider = NotifierProvider<WidgetsCromoNotifier, bool>(WidgetsCromoNotifier.new);

/// Pasa los datos a Android y pide que se redibujen los widgets.
abstract class ServicioWidgets {
  Future<void> guardar(DatosWidgets datos);

  /// Enlace con el que se abrió la app desde un widget (glaux://pomodoro...).
  Future<Uri?> enlaceDeArranque();
  Stream<Uri?> get enlaces;

  /// Hábitos marcados desde el widget: { "2026-10-14": { idHábito: hecho } }.
  Future<Map<String, Map<String, bool>>> habitosPendientes();
  Future<void> borrarHabitosPendientes();

  /// Tareas marcadas desde el widget de tareas: { idTarea: hecha }.
  Future<Map<String, bool>> tareasPendientes();
  Future<void> borrarTareasPendientes();
}

Map<String, bool> _leerTareasPendientes(String? texto) {
  if (texto == null || texto.isEmpty) return const {};
  try {
    return {for (final e in (jsonDecode(texto) as Map).entries) '${e.key}': e.value as bool};
  } on Object {
    return const {};
  }
}

/// Los hábitos marcados en el widget con la clave de antes y con la nueva: por día, y lo nuevo manda.
Map<String, Map<String, bool>> juntarPendientes(Map<String, Map<String, bool>> viejos, Map<String, Map<String, bool>> nuevos) => {
      for (final dia in {...viejos.keys, ...nuevos.keys}) dia: {...?viejos[dia], ...?nuevos[dia]},
    };

Map<String, Map<String, bool>> _leerPendientes(String? texto) {
  if (texto == null || texto.isEmpty) return const {};
  try {
    return {
      for (final e in (jsonDecode(texto) as Map).entries)
        '${e.key}': {for (final h in (e.value as Map).entries) '${h.key}': h.value as bool},
    };
  } on Object {
    return const {};
  }
}

class ServicioWidgetsNulo implements ServicioWidgets {
  DatosWidgets? ultimo;

  @override
  Future<void> guardar(DatosWidgets datos) async => ultimo = datos;
  /// En los tests: el enlace con el que «se abre» la app y los que llegan con ella abierta.
  Uri? arranque;
  final enlacesPrueba = StreamController<Uri?>.broadcast();

  @override
  Future<Uri?> enlaceDeArranque() async => arranque;
  @override
  Stream<Uri?> get enlaces => enlacesPrueba.stream;

  /// En los tests se pueden poner aquí hábitos "marcados en el widget".
  String? pendientes;

  @override
  Future<Map<String, Map<String, bool>>> habitosPendientes() async => _leerPendientes(pendientes);

  @override
  Future<void> borrarHabitosPendientes() async => pendientes = null;

  /// En los tests se pueden poner aquí tareas "marcadas en el widget".
  String? tareas;

  @override
  Future<Map<String, bool>> tareasPendientes() async => _leerTareasPendientes(tareas);

  @override
  Future<void> borrarTareasPendientes() async => tareas = null;
}

class ServicioWidgetsAndroid implements ServicioWidgets {
  static const _elysium = MethodChannel('glaux/elysium');

  @override
  Future<void> guardar(DatosWidgets datos) async {
    try {
      for (final e in datos.porClave.entries) {
        await HomeWidget.saveWidgetData<String>(e.key, e.value);
      }
      for (final r in _receptores) {
        await HomeWidget.updateWidget(qualifiedAndroidName: r);
      }
      // Y a Elysium Móvil, que dibuja los widgets de la familia (android/.../Elysium.kt).
      await _elysium.invokeMethod<void>('enviar');
      // El silencio en clase y la notificación fija usan estos mismos datos.
      await ServicioSilencio().actualizar();
    } on Object catch (e) {
      debugPrint('No se pudieron actualizar los widgets: $e');
    }
  }

  @override
  Future<Uri?> enlaceDeArranque() async {
    try {
      return await HomeWidget.initiallyLaunchedFromHomeWidget();
    } on Object {
      return null;
    }
  }

  @override
  Stream<Uri?> get enlaces => HomeWidget.widgetClicked;

  // Lo marcado en los widgets se apunta con la clave nueva (glaux.*); lo de antes de actualizar o
  // mudarse (lucero.*) también se lee, y al apuntarlo se borran las dos.
  static const _clavePendientes = 'glaux.habitosPendientes';
  static const _clavePendientesVieja = 'lucero.habitosPendientes';

  @override
  Future<Map<String, Map<String, bool>>> habitosPendientes() async {
    try {
      final viejos = _leerPendientes(await HomeWidget.getWidgetData<String>(_clavePendientesVieja));
      final nuevos = _leerPendientes(await HomeWidget.getWidgetData<String>(_clavePendientes));
      return juntarPendientes(viejos, nuevos);
    } on Object {
      return const {};
    }
  }

  @override
  Future<void> borrarHabitosPendientes() async {
    try {
      await HomeWidget.saveWidgetData<String>(_clavePendientes, null);
      await HomeWidget.saveWidgetData<String>(_clavePendientesVieja, null);
    } on Object {
      // Nada.
    }
  }

  static const _claveTareas = 'glaux.tareasPendientes';
  static const _claveTareasVieja = 'lucero.tareasPendientes';

  @override
  Future<Map<String, bool>> tareasPendientes() async {
    try {
      final viejas = _leerTareasPendientes(await HomeWidget.getWidgetData<String>(_claveTareasVieja));
      final nuevas = _leerTareasPendientes(await HomeWidget.getWidgetData<String>(_claveTareas));
      return {...viejas, ...nuevas};
    } on Object {
      return const {};
    }
  }

  @override
  Future<void> borrarTareasPendientes() async {
    try {
      await HomeWidget.saveWidgetData<String>(_claveTareas, null);
      await HomeWidget.saveWidgetData<String>(_claveTareasVieja, null);
    } on Object {
      // Nada.
    }
  }
}

final widgetsProvider = Provider<ServicioWidgets>((ref) {
  final enTests = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
  return defaultTargetPlatform == TargetPlatform.android && !kIsWeb && !enTests
      ? ServicioWidgetsAndroid()
      : ServicioWidgetsNulo();
});
