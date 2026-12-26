// Exportar e importar POR PARTES: solo los hábitos, solo el horario, las extraescolares (y clases
// particulares), las tareas, los días sin clase o el plan de estudio. A diferencia de la copia de
// seguridad, importar no borra nada: se SUMA a lo que ya tienes.
//
//  - Lo que tiene el mismo nombre que algo tuyo (un hábito «Ir al gym», la asignatura «Física», la
//    extraescolar «Clases de inglés») se actualiza en vez de salir repetido.
//  - Se lee también la copia de seguridad entera (eliges qué partes traer de ella) y lo que exporta
//    Kosmia («glaux.habitos»), así los hábitos van y vuelven entre las dos apps.
//  - Lo importado cuenta como cambiado ahora: si lo vuelves a sincronizar con otro aparato, gana.
import '../config/app_info.dart';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/formato.dart';
import 'base_datos.dart';
import 'copia_seguridad.dart';
import 'sincronizacion.dart';

enum Parte {
  habitos('Hábitos', 'Con lo que llevas hecho de cada uno', ['habitos', 'registros_habito']),
  horario('Horario', 'Asignaturas, clases y las horas de tu jornada', ['asignaturas', 'clases'], ajustes: ['horario.']),
  extraescolares('Extraescolares', 'Academias, deporte, clases particulares…', ['actividades']),
  tareas('Tareas y exámenes', 'Con su asignatura y su fecha', ['tareas']),
  sinClase('Días sin clase', 'Festivos, puentes y vacaciones', ['dias_sin_clase']),
  plan('Plan de estudio', 'Bloques de estudio, Top 3 y metas', ['planes', 'metas']);

  const Parte(this.nombre, this.detalle, this.tablas, {this.ajustes = const []});

  final String nombre;
  final String detalle;
  final List<String> tablas;

  /// Prefijos de los ajustes que van con esta parte.
  final List<String> ajustes;

  /// Para las tareas y el plan hacen falta las asignaturas (para que sigan siendo «de Física»).
  bool get necesitaAsignaturas => this == horario || this == tareas || this == plan;

  static Parte? porId(String id) => Parte.values.where((p) => p.name == id).firstOrNull;
}

/// Lo que trae un archivo, listo para importar.
class Paquete {
  const Paquete({required this.tablas, required this.ajustes, required this.cuantos, this.fecha, this.deKosmia = false});

  /// tabla → filas (columna → valor, como en la base de datos).
  final Map<String, List<Map<String, Object?>>> tablas;
  final Map<String, Object?> ajustes;

  /// Cuántas cosas visibles trae de cada parte (solo las partes que trae).
  final Map<Parte, int> cuantos;
  final DateTime? fecha;

  /// Viene de Kosmia (solo hábitos).
  final bool deKosmia;

  Set<Parte> get partes => cuantos.keys.toSet();

  /// «12 hábitos, 6 asignaturas y 2 extraescolares».
  String describir(Parte p) {
    final n = cuantos[p] ?? 0;
    return switch (p) {
      Parte.habitos => cuantos2(n, 'hábito', 'hábitos'),
      Parte.horario => '${cuantos2(_visibles('asignaturas'), 'asignatura', 'asignaturas')} y ${cuantos2(_visibles('clases'), 'clase', 'clases')}',
      Parte.extraescolares => cuantos2(n, 'extraescolar', 'extraescolares'),
      Parte.tareas => cuantos2(n, 'tarea o examen', 'tareas y exámenes'),
      Parte.sinClase => cuantos2(n, 'día sin clase', 'días sin clase'),
      Parte.plan => cuantos2(n, 'pieza del plan', 'piezas del plan'),
    };
  }

  int _visibles(String tabla) => (tablas[tabla] ?? const []).where((f) => !_borrada(f)).length;
}

String cuantos2(int n, String uno, String varios) => n == 1 ? '1 $uno' : '$n $varios';

bool _borrada(Map<String, Object?> f) => f['borrado'] == 1 || f['borrado'] == true;

/// Lo que se ha importado.
class ResultadoImportar {
  const ResultadoImportar({required this.nuevas, required this.actualizadas, required this.partes});
  final int nuevas;
  final int actualizadas;
  final Set<Parte> partes;

  String get descripcion {
    final cosas = [
      if (nuevas > 0) cuantos2(nuevas, 'cosa nueva', 'cosas nuevas'),
      if (actualizadas > 0) cuantos2(actualizadas, 'actualizada', 'actualizadas'),
    ];
    return cosas.isEmpty ? 'Ya lo tenías todo igual' : cosas.join(' y ');
  }
}

abstract final class Partes {
  static const tipo = 'partes';

  /// Las partes elegidas en un mapa listo para pasar a JSON (sin lo borrado).
  static Future<Map<String, Object?>> exportar(BaseDatos db, SharedPreferences prefs, Set<Parte> partes, {DateTime? ahora}) async {
    final todo = await CopiaSeguridad.exportar(db, prefs, ahora: ahora);
    final tablasTodas = todo['tablas']! as Map<String, Object?>;
    final quiero = {
      for (final p in partes) ...p.tablas,
      if (partes.any((p) => p.necesitaAsignaturas)) 'asignaturas',
    };
    final prefijos = [for (final p in partes) ...p.ajustes];
    return {
      ...todo,
      'tipo': tipo,
      'partes': [for (final p in Parte.values) if (partes.contains(p)) p.name],
      'tablas': {
        for (final t in quiero)
          t: [
            for (final f in (tablasTodas[t] as List? ?? const []).cast<Map<String, Object?>>())
              if (!_borrada(f)) f,
          ],
      },
      'ajustes': {
        for (final MapEntry(:key, :value) in (todo['ajustes']! as Map<String, Object?>).entries)
          if (prefijos.any(key.startsWith)) key: value,
      },
    };
  }

  static Future<String> exportarTexto(BaseDatos db, SharedPreferences prefs, Set<Parte> partes, {DateTime? ahora}) async =>
      const JsonEncoder.withIndent(' ').convert(await exportar(db, prefs, partes, ahora: ahora));

  /// Nombre del archivo: «glaux-habitos-y-horario-2026-12-24.json».
  static String nombreArchivo(Set<Parte> partes, DateTime ahora) {
    final nombres = [for (final p in Parte.values) if (partes.contains(p)) sinTildes(p.nombre.toLowerCase()).replaceAll(' ', '-')];
    final que = nombres.length > 3 ? 'varias-partes' : nombres.join('-y-');
    final f = '${ahora.year}-${ahora.month.toString().padLeft(2, '0')}-${ahora.day.toString().padLeft(2, '0')}';
    return 'glaux-$que-$f.json';
  }

  /// Lee un archivo de partes, una copia entera de Glaux o los hábitos de Kosmia.
  /// Lanza [CopiaInvalida] si no es nada de eso.
  static Paquete leer(String texto) {
    final Object? json;
    try {
      json = jsonDecode(texto);
    } on FormatException {
      throw const CopiaInvalida('Ese archivo no es de Glaux ni de Kosmia.');
    }
    if (json is Map && json['formato'] == 'glaux.habitos') return _deKosmia(json);
    if (json is! Map || !esFirmaGlaux(json['app']) || json['tablas'] is! Map) {
      throw const CopiaInvalida('Ese archivo no es de Glaux ni de Kosmia.');
    }
    if (json['formato'] is int && (json['formato'] as int) > CopiaSeguridad.formato) {
      throw const CopiaInvalida('El archivo es de una versión más nueva de Glaux. Actualiza la app primero.');
    }
    final tablas = <String, List<Map<String, Object?>>>{
      for (final MapEntry(:key, :value) in (json['tablas'] as Map).entries)
        if (value is List) '$key': [for (final f in value.whereType<Map>()) f.cast<String, Object?>()],
    };
    final ajustes = json['ajustes'] is Map ? (json['ajustes'] as Map).cast<String, Object?>() : <String, Object?>{};
    int visibles(String t) => (tablas[t] ?? const []).where((f) => !_borrada(f)).length;
    final cuantos = <Parte, int>{
      for (final p in Parte.values)
        if (p.tablas.any((t) => visibles(t) > 0)) p: switch (p) {
          Parte.habitos => visibles('habitos'),
          Parte.horario => visibles('clases'),
          Parte.plan => visibles('planes') + visibles('metas'),
          _ => visibles(p.tablas.first),
        },
    };
    return Paquete(tablas: tablas, ajustes: ajustes, cuantos: cuantos, fecha: DateTime.tryParse('${json['fecha']}'));
  }

  /// Los hábitos de Kosmia, pasados a filas de Glaux.
  static Paquete _deKosmia(Map<dynamic, dynamic> json) {
    final habitos = <Map<String, Object?>>[];
    final ids = <String>{};
    for (final (i, o) in (json['habitos'] as List? ?? const []).whereType<Map>().indexed) {
      final id = '${o['id'] ?? ''}';
      if (id.isEmpty) continue;
      ids.add(id);
      final dias = [for (final d in (o['dias'] as List? ?? const [1, 2, 3, 4, 5, 6, 7])) if (d is num && d >= 1 && d <= 7) d.toInt()]..sort();
      final hora = switch (o['hora']) {
        final num n when n >= 0 && n < 24 * 60 => n.toInt(),
        final String s => _hhmm(s),
        _ => null,
      };
      habitos.add({
        'id': id,
        'borrado': 0,
        'nombre': '${o['nombre'] ?? 'Hábito'}',
        'icono': '${o['icono'] ?? 'check'}',
        'dias': (dias.isEmpty ? const [1, 2, 3, 4, 5, 6, 7] : dias).join(','),
        'hora': hora,
        'aviso': (o['aviso'] == true && hora != null) ? 1 : 0,
        'orden': (o['orden'] as num?)?.toInt() ?? i,
      });
    }
    final registros = <Map<String, Object?>>[];
    for (final o in (json['registros'] as List? ?? const []).whereType<Map>()) {
      final h = '${o['habito'] ?? ''}';
      final f = DateTime.tryParse('${o['fecha'] ?? ''}');
      if (!ids.contains(h) || f == null) continue;
      final dia = DateTime(f.year, f.month, f.day);
      registros.add({'id': 'kosmia-$h-${o['fecha']}', 'borrado': 0, 'habito_id': h, 'fecha': dia.millisecondsSinceEpoch ~/ 1000});
    }
    return Paquete(
      tablas: {'habitos': habitos, 'registros_habito': registros},
      ajustes: const {},
      cuantos: {if (habitos.isNotEmpty) Parte.habitos: habitos.length},
      deKosmia: true,
    );
  }

  static int? _hhmm(String s) {
    final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(s.trim());
    if (m == null) return null;
    final h = int.parse(m.group(1)!), min = int.parse(m.group(2)!);
    return h < 24 && min < 60 ? h * 60 + min : null;
  }

  static String _clave(Object? nombre) => sinTildes('${nombre ?? ''}'.trim().toLowerCase()).replaceAll(RegExp(r'\s+'), ' ');

  /// Suma al móvil las [partes] elegidas de [p]. No borra nada.
  static Future<ResultadoImportar> importar(BaseDatos db, SharedPreferences prefs, Paquete p, Set<Parte> partes, {DateTime? ahora}) async {
    final elegidas = partes.intersection(p.partes);
    final quiero = {
      for (final x in elegidas) ...x.tablas,
      if (elegidas.any((x) => x.necesitaAsignaturas)) 'asignaturas',
    };
    final momento = (ahora ?? DateTime.now()).millisecondsSinceEpoch ~/ 1000;

    // 1. Lo que ya tienes con el mismo nombre (o el mismo día) se queda con TU id.
    final cambioId = <String, String>{};
    Future<void> porClave(String tabla, List<String> columnas, String Function(List<Object?>) clave) async {
      final sql = 'SELECT id, ${columnas.map((c) => '"$c"').join(', ')} FROM "$tabla" WHERE borrado = 0';
      final mias = <String, String>{
        for (final f in await db.customSelect(sql).get()) clave([for (final c in columnas) f.data[c]]): '${f.data['id']}',
      };
      for (final f in p.tablas[tabla] ?? const <Map<String, Object?>>[]) {
        if (_borrada(f)) continue;
        final mia = mias[clave([for (final c in columnas) f[c]])];
        if (mia != null && mia != f['id']) cambioId['${f['id']}'] = mia;
      }
    }

    String porNombre(List<Object?> v) => _clave(v.first);
    if (quiero.contains('habitos')) await porClave('habitos', const ['nombre'], porNombre);
    if (quiero.contains('asignaturas')) await porClave('asignaturas', const ['nombre'], porNombre);
    if (quiero.contains('actividades')) await porClave('actividades', const ['nombre'], porNombre);
    if (quiero.contains('dias_sin_clase')) await porClave('dias_sin_clase', const ['fecha'], (v) => '${v.first}');
    // Una clase ocupa su hueco (día y franja): la que traes sustituye a la tuya, no se pone encima.
    if (quiero.contains('clases')) await porClave('clases', const ['dia_semana', 'franja'], (v) => v.join('|'));

    String nuevoId(Object? id) => cambioId['$id'] ?? '$id';

    // 2. Las filas, con los ids cambiados también donde se nombran (la asignatura de una clase,
    //    el hábito de un registro, la asignatura dentro de los datos de un bloque).
    final tablas = <String, List<Map<String, Object?>>>{};
    for (final t in quiero) {
      final filas = <Map<String, Object?>>[];
      for (final f in p.tablas[t] ?? const <Map<String, Object?>>[]) {
        final g = Map<String, Object?>.of(f);
        g['id'] = nuevoId(g['id']);
        for (final col in const ['asignatura_id', 'habito_id']) {
          if (g[col] != null) g[col] = nuevoId(g[col]);
        }
        if (t == 'planes' && g['datos'] is String) {
          try {
            final datos = (jsonDecode(g['datos']! as String) as Map).cast<String, Object?>();
            if (datos['asignatura'] != null) datos['asignatura'] = nuevoId(datos['asignatura']);
            g['datos'] = jsonEncode(datos);
          } on Object {
            // Datos raros: se dejan como venían.
          }
        }
        g['actualizado_en'] = momento;
        filas.add(g);
      }
      tablas[t] = filas;
    }

    // Cada día hecho lleva el id que le daría Glaux al marcarlo («r-hábito-año-mes-día»), así se
    // puede desmarcar; y si ya lo tenías marcado (con otro id), se queda en ese.
    if (tablas['registros_habito'] case final registros?) {
      final hechos = {
        for (final f in await db.customSelect('SELECT id, habito_id, fecha FROM registros_habito').get())
          '${f.data['habito_id']}|${f.data['fecha']}': '${f.data['id']}',
      };
      for (final r in registros) {
        if (r['fecha'] case final num segundos) {
          final d = DateTime.fromMillisecondsSinceEpoch(segundos.toInt() * 1000);
          r['id'] = 'r-${r['habito_id']}-${d.year}-${d.month}-${d.day}';
        }
        final ya = hechos['${r['habito_id']}|${r['fecha']}'];
        if (ya != null) r['id'] = ya;
      }
    }

    // 3. Cuántas son nuevas y cuántas ya estaban (para decírtelo), y a juntar.
    var nuevas = 0, actualizadas = 0;
    for (final MapEntry(key: t, value: filas) in tablas.entries) {
      final mias = {for (final f in await db.customSelect('SELECT id FROM "$t"').get()) '${f.data['id']}'};
      for (final f in filas) {
        if (_borrada(f)) continue;
        mias.contains(f['id']) ? actualizadas++ : nuevas++;
      }
    }
    await Sincronizacion.fusionarTablas(db, tablas);

    // 4. Los ajustes de esas partes (las horas de la jornada, con el horario).
    final prefijos = [for (final x in elegidas) ...x.ajustes];
    for (final MapEntry(key: clave, value: valor) in p.ajustes.entries) {
      if (!prefijos.any(clave.startsWith) || !seGuardaEnCopia(clave)) continue;
      switch (valor) {
        case final bool v:
          await prefs.setBool(clave, v);
        case final int v:
          await prefs.setInt(clave, v);
        case final double v:
          await prefs.setDouble(clave, v);
        case final String v:
          await prefs.setString(clave, v);
        case final List v:
          await prefs.setStringList(clave, v.map((x) => '$x').toList());
      }
    }
    return ResultadoImportar(nuevas: nuevas, actualizadas: actualizadas, partes: elegidas);
  }
}
