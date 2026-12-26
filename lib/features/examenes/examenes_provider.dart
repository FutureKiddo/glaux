import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../datos/repositorio.dart';
import 'modelos.dart';

final _tareasStreamProvider = StreamProvider<List<Tarea>>((ref) => ref.watch(repositorioProvider).verTareas());

/// Todas las tareas guardadas (exámenes, entregas, deberes, estudiar, recordatorios).
final tareasProvider = Provider<List<Tarea>>((ref) => ref.watch(_tareasStreamProvider).value ?? const []);

final _cuentaAtrasStreamProvider =
    StreamProvider<CuentaAtras?>((ref) => ref.watch(repositorioProvider).verCuentaAtras());

/// Cuenta atrás especial (EBAU). Puede no haber ninguna.
final cuentaAtrasProvider = Provider<CuentaAtras?>((ref) => ref.watch(_cuentaAtrasStreamProvider).value);
