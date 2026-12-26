// Copia de seguridad: TODO lo que guarda la app (base de datos + ajustes)
// en un archivo JSON, y recuperarlo después (en este móvil o en otro).
//
// Se copian las tablas tal cual (columna a columna), así sirve para cualquier
// tabla nueva que se añada en el futuro sin tocar este archivo.
import '../config/app_info.dart';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'base_datos.dart';

/// Ajustes que entran en la copia (no los internos, como el estado del Pomodoro).
const _ajustesGuardados = [
  'perfil.',
  'colores.',
  'tema.',
  'icono.',
  'horario.',
  'notas.',
  'ebau.',
  'bienestar.',
  'silencio.',
  'examenes.',
  'avisos.ajustes',
  'pomodoro.ajustes',
];

/// ¿Entra este ajuste en la copia (y en la sincronización)?
bool seGuardaEnCopia(String clave) => _ajustesGuardados.any(clave.startsWith);

class CopiaInvalida implements Exception {
  const CopiaInvalida(this.motivo);

  final String motivo;

  @override
  String toString() => motivo;
}

/// Qué hay en una copia (para enseñarlo antes y después de recuperarla).
class ResumenCopia {
  const ResumenCopia({required this.filas, required this.fecha, this.nombre, this.cuantos = const {}});

  /// Filas de todas las tablas.
  final int filas;
  final DateTime? fecha;

  /// Nombre de la persona de la copia.
  final String? nombre;

  /// Cuántas cosas "visibles" hay de cada tipo (asignaturas, tareas...).
  final Map<String, int> cuantos;

  /// "6 asignaturas, 12 tareas y 3 hábitos".
  String get descripcion {
    final partes = [
      for (final MapEntry(key: tabla, value: (uno, varios)) in _nombresTablas.entries)
        if ((cuantos[tabla] ?? 0) > 0) cuantos[tabla] == 1 ? '1 $uno' : '${cuantos[tabla]} $varios',
    ];
    if (partes.isEmpty) return 'Sin datos guardados, solo ajustes';
    if (partes.length == 1) return partes.single;
    return '${partes.sublist(0, partes.length - 1).join(', ')} y ${partes.last}';
  }
}

const _nombresTablas = {
  'asignaturas': ('asignatura', 'asignaturas'),
  'tareas': ('tarea o examen', 'tareas y exámenes'),
  'notas': ('nota', 'notas'),
  'habitos': ('hábito', 'hábitos'),
  'sesiones_estudio': ('sesión de estudio', 'sesiones de estudio'),
  'entradas_diario': ('día del diario', 'días del diario'),
  'libros': ('libro', 'libros'),
  'metas': ('meta', 'metas'),
  'planes': ('pieza del planificador', 'piezas del planificador'),
};

abstract final class CopiaSeguridad {
  static const formato = 1;

  /// Todo en un mapa listo para pasar a JSON.
  static Future<Map<String, Object?>> exportar(BaseDatos db, SharedPreferences prefs, {DateTime? ahora}) async {
    final tablas = <String, Object?>{};
    for (final t in db.allTables) {
      final filas = await db.customSelect('SELECT * FROM "${t.actualTableName}"').get();
      tablas[t.actualTableName] = [for (final f in filas) f.data];
    }
    final ajustes = <String, Object?>{
      for (final clave in prefs.getKeys().where(seGuardaEnCopia)) clave: prefs.get(clave),
    };
    return {
      'app': kFirmaApp,
      'formato': formato,
      'esquema': db.schemaVersion,
      'fecha': (ahora ?? DateTime.now()).toIso8601String(),
      'tablas': tablas,
      'ajustes': ajustes,
    };
  }

  static Future<String> exportarTexto(BaseDatos db, SharedPreferences prefs) async =>
      const JsonEncoder.withIndent(' ').convert(await exportar(db, prefs));

  static Map<dynamic, dynamic> _leer(String texto) {
    final Object? json;
    try {
      json = jsonDecode(texto);
    } on FormatException {
      throw const CopiaInvalida('Ese archivo no es una copia de Glaux.');
    }
    if (json is! Map || !esFirmaGlaux(json['app']) || json['tablas'] is! Map) {
      throw const CopiaInvalida('Ese archivo no es una copia de Glaux.');
    }
    if (json['formato'] is int && (json['formato'] as int) > formato) {
      throw const CopiaInvalida('La copia es de una versión más nueva de Glaux. Actualiza la app primero.');
    }
    return json;
  }

  /// Mira qué hay en una copia sin tocar nada. Lanza [CopiaInvalida] si no vale.
  static ResumenCopia revisar(String texto) {
    final json = _leer(texto);
    final tablas = json['tablas'] as Map;
    final ajustes = json['ajustes'];
    var filas = 0;
    final cuantos = <String, int>{};
    for (final MapEntry(key: tabla, value: lista) in tablas.entries) {
      if (lista is! List) continue;
      filas += lista.length;
      cuantos['$tabla'] = lista.whereType<Map>().where((f) => f['borrado'] != 1 && f['borrado'] != true).length;
    }
    return ResumenCopia(
      filas: filas,
      fecha: DateTime.tryParse('${json['fecha']}'),
      nombre: switch (ajustes) {
        {'perfil.nombre': final String n} when n.isNotEmpty => n,
        _ => null,
      },
      cuantos: cuantos,
    );
  }

  /// Sustituye TODOS los datos por los de la copia. Si la copia no es válida
  /// lanza [CopiaInvalida] y no toca nada.
  static Future<ResumenCopia> importar(BaseDatos db, SharedPreferences prefs, String texto) async {
    final json = _leer(texto);
    final resumen = revisar(texto);
    final tablas = json['tablas'] as Map;
    var filas = 0;

    await db.transaction(() async {
      for (final t in db.allTables) {
        await db.delete(t).go();
      }
      for (final t in db.allTables) {
        final lista = tablas[t.actualTableName];
        if (lista is! List) continue;
        final columnas = {for (final c in t.$columns) c.name};
        for (final fila in lista.whereType<Map>()) {
          // Solo las columnas que existen ahora (por si la copia es de otra versión).
          final datos = {
            for (final e in fila.entries)
              if (columnas.contains(e.key)) e.key as String: e.value,
          };
          if (datos.isEmpty) continue;
          final nombres = datos.keys.map((n) => '"$n"').join(', ');
          final huecos = List.filled(datos.length, '?').join(', ');
          await db.customInsert(
            'INSERT OR REPLACE INTO "${t.actualTableName}" ($nombres) VALUES ($huecos)',
            variables: [for (final v in datos.values) _variable(v)],
            updates: {t},
          );
          filas++;
        }
      }
    });

    // Ajustes: se quitan los actuales y se ponen los de la copia.
    for (final clave in prefs.getKeys().where(seGuardaEnCopia).toList()) {
      await prefs.remove(clave);
    }
    final ajustes = json['ajustes'];
    if (ajustes is Map) {
      for (final e in ajustes.entries) {
        final clave = e.key as String;
        if (!seGuardaEnCopia(clave)) continue;
        switch (e.value) {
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
    }
    return ResumenCopia(filas: filas, fecha: resumen.fecha, nombre: resumen.nombre, cuantos: resumen.cuantos);
  }

  static Variable<Object> _variable(Object? v) => switch (v) {
        null => const Variable(null),
        final int x => Variable<int>(x),
        final double x => Variable<double>(x),
        final bool x => Variable<bool>(x),
        final String x => Variable<String>(x),
        _ => Variable<String>('$v'),
      };
}
