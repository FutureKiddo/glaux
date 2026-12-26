import 'package:app_estudios/datos/base_datos.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';

/// Base de datos vacía en memoria para los tests (no toca el móvil ni el PC).
BaseDatos baseDatosDePrueba() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  return BaseDatos(DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true));
}
