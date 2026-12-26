import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Acceso a los ajustes pequeños guardados en el móvil (nombre, bienvenida...).
///
/// Se carga una vez en `main()` y se "inyecta" aquí con `overrideWithValue`,
/// así el resto de la app puede leerlo sin esperar.
final preferenciasProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('Se carga en main() con overrideWithValue'),
);
