import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/preferencias.dart';

/// Datos de la persona que usa la app. Se guardan solo en este móvil,
/// así que cada persona que instale la APK empieza con su propio perfil.
class Perfil {
  const Perfil({required this.nombre, required this.bienvenidaCompletada});

  final String nombre;
  final bool bienvenidaCompletada;
}

class PerfilNotifier extends Notifier<Perfil> {
  static const _claveNombre = 'perfil.nombre';
  static const _claveBienvenida = 'perfil.bienvenidaCompletada';

  @override
  Perfil build() {
    final prefs = ref.watch(preferenciasProvider);
    return Perfil(
      nombre: prefs.getString(_claveNombre) ?? '',
      bienvenidaCompletada: prefs.getBool(_claveBienvenida) ?? false,
    );
  }

  /// Último paso de la bienvenida: guarda el nombre y entra en la app.
  Future<void> completarBienvenida(String nombre) async {
    final limpio = nombre.trim();
    state = Perfil(nombre: limpio, bienvenidaCompletada: true);
    final prefs = ref.read(preferenciasProvider);
    await prefs.setString(_claveNombre, limpio);
    await prefs.setBool(_claveBienvenida, true);
  }

  Future<void> cambiarNombre(String nombre) async {
    final limpio = nombre.trim();
    state = Perfil(nombre: limpio, bienvenidaCompletada: state.bienvenidaCompletada);
    await ref.read(preferenciasProvider).setString(_claveNombre, limpio);
  }

  /// Borra todo lo guardado: la app vuelve a la bienvenida como recién instalada.
  /// (En la fase 2 también vaciará la base de datos.)
  Future<void> borrarTodo() async {
    state = const Perfil(nombre: '', bienvenidaCompletada: false);
    await ref.read(preferenciasProvider).clear();
  }
}

final perfilProvider = NotifierProvider<PerfilNotifier, Perfil>(PerfilNotifier.new);
